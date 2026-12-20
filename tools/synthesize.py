"""Build Darkfall's original audio bank with Python, NumPy and FFmpeg."""
import hashlib
import os
from pathlib import Path
import subprocess
import wave
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/audio"
FF = os.getenv("FFMPEG", "ffmpeg")
RATE = 32000
TAU = np.pi*2
rng = np.random.default_rng(7619)
bank = {}
hashes = set()
rows = []

def seconds(d):
    return np.arange(round(d*RATE))/RATE

def noise(t, low, high):
    f = np.fft.rfftfreq(len(t), 1/RATE)
    curve = (1-np.exp(-(f/low)**4))*np.exp(-(f/high)**2)
    a = np.fft.irfft(np.fft.rfft(rng.normal(size=len(t)))*curve, len(t))
    return a/a.std()

def env(t, attack, decay):
    return (1-np.exp(-t/attack))*np.exp(-t/decay)*np.clip((t[-1]-t)/.034,0,1)

def glide(t, a, b, speed=.12):
    return np.sin(TAU*(b*t+(a-b)*speed*(1-np.exp(-t/speed))))

def save(folder, key, x, use, loop=False):
    path = OUT/folder
    path.mkdir(parents=True,exist_ok=True)
    x = x-x.mean(axis=0)
    if not loop:
        x[:64] *= np.linspace(0,1,64).reshape((-1,)+(1,)*(x.ndim-1))
        x[-256:] *= np.linspace(1,0,256).reshape((-1,)+(1,)*(x.ndim-1))
    target = .092 if folder=="music" else .069 if folder=="ambient" else .106
    x *= target/np.sqrt(np.mean(x*x))
    x = .82*np.tanh(x/.82)
    raw = (x*32767).round().astype("<i2").tobytes()
    if x.ndim==2:
        file = path/(key+".ogg")
        subprocess.run([FF,"-v","error","-y","-f","s16le","-ar",str(RATE),"-ac","2","-i","pipe:0",
                        "-c:a","libvorbis","-q:a","5",str(file)],input=raw,check=True)
        data = subprocess.check_output([FF,"-v","error","-i",str(file),"-f","f32le","pipe:1"])
        x = np.frombuffer(data,"<f4").reshape(-1,2)
    else:
        file = path/(key+".wav")
        with wave.open(str(file),"wb") as w:
            w.setparams((1,2,RATE,0,"NONE","NONE"))
            w.writeframes(raw)
    db = 20*np.log10(np.sqrt(np.mean(x*x)))
    peak = 20*np.log10(abs(x).max())
    assert -29<db<-17 and peak<-.7 and len(x)>2000,(key,db,peak)
    digest = hashlib.sha256(file.read_bytes()).digest()
    assert digest not in hashes and key not in bank
    hashes.add(digest)
    if loop:
        assert abs(x[0]-x[-1]).max()<.06,(key,x[0],x[-1])
    bank[key] = (file.relative_to(ROOT).as_posix(),loop)
    rows.append(f"| {folder}/{file.name} | {len(x)/RATE:.2f} | {db:.1f} | {peak:.1f} | {'Loop' if loop else 'Once'} | {use} |")

def note(freq, duration, voice):
    t = seconds(duration)
    ph = TAU*freq*t
    if voice=="bell":
        return sum(a*np.sin(ph*r)*env(t,.004,duration/k) for r,a,k in
                   [(1,1,4),(2.01,.38,6),(3.97,.18,11),(5.44,.09,14)])
    if voice=="lute":
        return sum(np.sin(ph*n+.12*n)*env(t,.003,duration/(4+n)) / n for n in range(1,8))
    if voice=="reed":
        vibrato=.16*np.sin(TAU*t*4.7)*np.minimum(1,t*2)
        return (np.sin(ph+vibrato)+.24*np.sin(2*ph)+.11*np.sin(3*ph))*env(t,.075,duration*.62)
    return sum(np.sin(ph*ratio+.3*np.sin(t*3+ratio*21))+ .19*np.sin(ph*ratio*2)
               for ratio in [.997,1.002])*np.sin(np.pi*t/duration)**1.8

def place(mix, at, sample, gain, pan=0):
    start = int(round(at*RATE))%len(mix)
    pair = sample[:,None]*gain*np.sqrt([1-pan,1+pan])
    n = min(len(mix)-start,len(pair))
    mix[start:start+n] += pair[:n]
    if n<len(pair):
        mix[:len(pair)-n] += pair[n:]

def score(name,bpm,root,changes,melody,lead,use,ending=False):
    beat = 60/bpm
    dur = len(changes)*4*beat
    mix = np.zeros((round(dur*RATE),2))
    def pitch(n):
        return root*2**(n/12)
    for bar,(bass,third) in enumerate(changes):
        time = bar*4*beat
        chord = [bass,bass+third,bass+7,bass+14]
        for j,n in enumerate(chord):
            length = 5.9*beat if not ending else min(4.8*beat,dur-time)
            place(mix,time,note(pitch(n),length,"bow"),.088,[-.3,.52,-.55,.3][j])
        place(mix,time,note(pitch(bass-12),beat*3.9,"reed"),.34)
        if name in ("menu","explore","boss"):
            for j,step in enumerate([0,2,1,2,3,2,1,2]):
                if name=="menu" and j%3==2:
                    continue
                place(mix,time+j*.5*beat,note(pitch(chord[step]+12),beat*1.8,"lute"),
                      .18 if j%2==0 else .11,(-1)**j*.45)
        if name in ("boss","explore","victory"):
            for j in ([0,.75,1.5,2,2.5,3.25] if name=="boss" else [0,2.5]):
                t=seconds(.47)
                drum=glide(t,161,62,.032)*env(t,.002,.126)+noise(t,200,2300)*env(t,.001,.027)*.25
                place(mix,time+j*beat,drum,.35 if name=="boss" else .16)
        for j,tone in enumerate(melody[bar%len(melody)]):
            if tone is None:
                continue
            length=beat*(1.85 if lead=="bell" else 1.18)
            if ending:
                length=min(length,dur-time-j*beat)
            place(mix,time+j*beat,note(pitch(tone+12),length,lead),.36 if j==0 else .28,.17*np.cos(bar))
    for delay,level in [(.27,.19),(.55,.125),(.88,.08)]:
        echo=np.roll(mix[:,::-1],int(delay*RATE),axis=0)
        if ending:
            echo[:int(delay*RATE)]=0
        mix+=level*echo
    if ending:
        mix[-RATE:]*=np.linspace(1,0,RATE)[:,None]
    save("music",name,mix,use,not ending)

D=(0,3)
Bb=(-4,4)
C=(-2,4)
G=(5,3)
A=(-5,4)
F=(3,4)
score("menu",80,146.832,[D,Bb,F,C,D,G,Bb,A],
      [[7,None,10,9],[5,3,None,0],[3,7,12,None],[10,None,5,2],
       [7,10,14,15],[12,None,10,5],[3,5,3,None],[2,None,-1,None]],"bell","Cinder Crown · hero select")
score("explore",96,146.832,[D,C,Bb,F,G,D,C,A],
      [[0,3,7,None],[5,2,None,5],[8,None,7,3],[7,5,3,None],
       [5,8,12,10],[7,None,3,0],[2,5,7,5],[2,None,-1,None]],"reed","The Three Roads · normal match")
score("mystery",64,110,[D,(1,4),D,(-2,3),(-4,4),(1,4),G,A],
      [[12,None,None,13],[8,None,5,None],[7,None,3,None],[1,None,None,None]],"bell","Veil Water · river and forest")
score("story",72,146.832,[Bb,F,C,D,G,D,Bb,A],
      [[8,7,3,None],[0,3,7,10],[5,None,2,0],[-2,None,0,None]],"reed","Ashes Remember · respawn wait")
score("boss",128,110,[D,D,(1,4),A,D,Bb,G,A],
      [[0,7,12,7],[3,0,7,10],[13,8,5,1],[-1,2,7,8]],"lute","The Hollow King · Eclipse siege")
score("victory",100,146.832,[D,Bb,C,(0,4)],[[0,7,12,None],[8,12,15,12],[10,14,17,None],[16,19,24,None]],"bell","Dawn Unbroken · win",True)
score("defeat",72,110,[G,Bb,A,D],[[12,None,10,8],[7,5,3,None],[2,None,-1,None],[0,None,None,None]],"reed","Last Ember · loss",True)

for key,lo,hi,root,use in [
    ("wind",65,510,83,"Forest wind"),("distance",29,195,73,"Distant valley horns"),
    ("ruins",120,760,110,"Hollow stone and air near bases"),
    ("islands",170,990,220,"Floating islands · preview"),
    ("river",250,2850,147,"River current")]:
    t=seconds(12)
    bed=np.zeros((len(t),2))
    for j in range(2):
        bed[:,j]=noise(t,lo,hi)*(.27+.12*np.sin(TAU*t/6+j))
        for n in (1,1.5,2.002):
            bed[:,j]+=.15*np.sin(TAU*round(root*n*12+j)*t/12)*(.5+.5*np.sin(TAU*t/12+j))
    if key in ("islands","distance","ruins"):
        for i in range(4):
            place(bed,1+2.73*i,note(root*[2,3,4,1.5][i],2.7,"bell" if key!="distance" else "reed"),.17,(-1)**i*.7)
    # Circular overlap makes the noise floor continuous at the buffer edge.
    k=RATE
    ramp=np.linspace(0,1,k)[:,None]
    bed[:k]=bed[-k:]*(1-ramp)+bed[:k]*ramp
    save("ambient",key,bed[:-k],use,True)

def fx(folder,key,d,a,b,texture,use,style="hit",tones=()):
    t=seconds(d)
    pitch=glide(t,a,b,d*.16)
    air=noise(t,max(42,texture*.14),texture)
    if style=="rise":
        y=(pitch+.38*np.sin(TAU*(a*t+(b-a)*t*t/(2*d)))+.18*air)*np.sin(np.pi*t/d)**.75
    elif style=="rush":
        y=(.31*pitch+air)*env(t,d*.18,d*.25)
    elif style=="pulse":
        y=(pitch+.42*glide(t,a*1.5,b*1.49,d*.18)+.17*air)*(1+.55*np.sin(44*t+54*t*t))*env(t,.014,d*.42)
    elif style=="stone":
        y=(pitch*.65+air)*env(t,.002,d*.19)
        for j in range(7):
            at=int(len(t)*rng.uniform(.08,.74))
            y[at:]+=air[at:]*env(t[:len(t)-at],.001,.032)*.46
    elif style=="bell":
        y=.86*note(b,d,"bell")+.13*air*env(t,.0008,.013)
    else:
        y=pitch*env(t,.002,d*.21)+air*env(t,.001,d*.087)*.74
    for i,ratio in enumerate(tones):
        offset=int(len(t)*(.07+.13*i))
        y[offset:]+=note(b*ratio,(len(t)-offset)/RATE,"bell")*.65
    # Give repeated melee hits a shorter contact transient, body and steel tail.
    if folder=="combat" and key.startswith(("impact","strike")):
        metal=sum(np.sin(TAU*t*f*(a/510)**.16)*env(t,.002,.042+i*.022)/(i+1)
                  for i,f in enumerate([947,1570,2263,4021]))
        swing=key.startswith("strike")
        body=glide(t,182 if swing else 279,67,.021)*env(t,.003,.066)
        y=.38*y+body*.78+metal*(.14 if swing else .32)+air*env(t,.0006,.016)
        if swing:
            y+=air*np.exp(-((t-.103)/.045)**2)
    if key in ("energy","siege"):
        y=.37*y+air*env(t,.027,.085)+.38*glide(t,440,86,.037)*env(t,.002,.063)
    save(folder,key,y,use)

for i in range(3):
    fx("characters",f"walk{i}",.23,160+i*19,78+i*5,1200+i*189,"Walking on stone","stone")
    fx("characters",f"run{i}",.18,238+i*15,92+i*7,1880+i*230,"Running stride")
    fx("combat",f"strike{i}",.29,510+i*48,113+i*22,2500+i*430,"Melee weapon sweep","rush")
    fx("combat",f"impact{i}",.25,230+i*31,60+i*8,1570+i*401,"Physical hit")
for folder,specs in {
    "characters":[
        ("jump",.38,160,470,1580,"Jump · preview","rise"),
        ("land",.46,152,69,1660,"Landing · preview","stone"),
        ("fall",1.1,870,72,2400,"Falling · preview","rush"),
        ("interact",.4,134,298,1660,"Return home order","bell",[1.5]),
        ("vanquish",1.12,320,63,920,"Hero down","pulse"),
        ("revive",1.24,107,262,1450,"Hero respawn","rise",[1.5,2,3])],
    "abilities":[
        ("cleave",.46,620,104,3400,"Varkan Q · Iron Split","rush",[3.2]),
        ("aegis",.89,170,352,3100,"Varkan W · Bulwark","bell",[1.5,2.01]),
        ("gravity",.94,189,43,730,"Varkan E · gravity slam","pulse",[2]),
        ("sunder",1.24,850,75,2250,"Varkan R · Kingsbane","stone",[2,3,4]),
        ("release",.64,1040,144,3500,"Nyxara Q · energy release","pulse"),
        ("glyph",.92,179,622,2900,"Nyxara W · star glyph drawing","rise",[1.5,1.333]),
        ("distortion",.61,714,162,4060,"Nyxara E · reality distortion","pulse",[3]),
        ("charge",1.26,112,471,980,"Nyxara R · storm charging","rise",[1.49,2]),
        ("dash",.35,753,224,3600,"Kael Q · Dusk Lunge","rush",[2]),
        ("vanish",.76,408,77,5200,"Kael W · Vanish","rush"),
        ("rend",.51,530,171,2850,"Kael E · Rend","pulse"),
        ("execute",1.1,1040,110,3050,"Kael R · Death Mark","hit",[4.1,2,1]),
        ("levitate",.86,130,221,1460,"Object manipulation · preview","pulse",[1.49,1.99])],
    "combat":[
        ("critical",.46,460,96,4200,"Critical impact","hit",[5.1]),
        ("explosion",.71,166,58,1190,"Magic area burst","stone"),
        ("energy",.34,950,274,2500,"Ranged basic launch","hit"),
        ("siege",.63,450,108,1950,"Tower and core projectile","pulse"),
        ("boss_attack",1.55,134,49,715,"Boss attack · preview","stone",[2,3])],
    "environment":[
        ("collapse",2.15,175,54,1840,"Tower or core destruction","stone"),
        ("shards",.64,820,480,5950,"Breakable debris · preview","stone",[1.25,2])],
    "ui":[
        ("click",.11,710,370,3800,"Button tap","hit"),
        ("change",.31,622,349,2290,"Panel transition","rush"),
        ("notice",.68,440,587,2300,"Level notification","bell",[1.5,2]),
        ("select",.39,392,440,2400,"Hero selection","bell",[1.5]),
        ("purchase",.48,350,740,3180,"Equipment or vial bought","bell",[1.25,1.5]),
        ("deny",.26,270,156,760,"Rejected action","pulse")],
    "cinematic":[
        ("eclipse",2.42,330,73,670,"Eclipse begins","pulse",[2,3,4]),
        ("arrival",1.66,164,294,1690,"Battle start","bell",[1.5,2,2.5])]
}.items():
    for spec in specs:
        fx(folder,*spec)

# Different materials, tunings and rhythms distinguish the six kits.
kits=[
    ("Liora",[["briar","Briar fan"],["backstep","Backstep"],["pin","Pin shot"],["sunlance","Sun lance"]]),
    ("Sola",[["glimmer","Glimmer"],["sanctuary","Sanctuary"],["thread","Sun thread"],["daybreak","Daybreak"]]),
    ("Bram",[["anchor","Anchor"],["rampart","Rampart"],["ram","Ram"],["undertow","Undertow"]]),
    ("Eira",[["rime","Rime"],["iceveil","Ice veil"],["shatter","Shatter"],["whiteout","Whiteout"]]),
    ("Rivena",[["reap","Reap"],["bloodprice","Blood price"],["crosscut","Crosscut"],["redvow","Red vow"]]),
    ("Pip",[["arcspark","Arc spark"],["smokebomb","Smoke bomb"],["tripmine","Trip mine"],["barrage","Sky barrage"]]),
]
for k,(hero,skills) in enumerate(kits):
    for s,(key,title) in enumerate(skills):
        d=[.57,.84,.73,1.46][s]
        t=seconds(d)
        f=[196,293.66,73.416,392,110,146.83][k]*[1,1.335,1.5,.75][s]
        air=noise(t,320,5400)
        dust=noise(t,49,650)
        y=.19*dust*env(t,.016,d*.23)
        for j in range([1,2,2,3][s]):
            delay=round(RATE*([.0,.178,.087,.217][s]*j))
            q=t[:len(t)-delay]
            n=air[delay:]
            p=f*[1,1.5,2][j]
            tap=env(q,.001,.018)
            if k==0:  # feather rush, string snap and resonant wood
                x=n*np.exp(-((q-.088)/.044)**2)+.52*note(p,len(q)/RATE,"lute")
                x+=glide(q,p*2,p*.48,.016)*env(q,.001,.052)
            elif k==1:  # rising choir with glass overtones
                x=.6*note(p,len(q)/RATE,"bell")+note(p*.5,len(q)/RATE,"pad")*.35
                x+=.23*n*env(q,.08,.12)
            elif k==2:  # chain links over a low drum
                x=glide(q,172,p*.74,.039)*env(q,.002,.17)+n*tap*.6
                for ratio in [4.21,7.87,10.1,15.43]:
                    x+=.22*np.sin(TAU*q*p*ratio)*env(q,.001,.107)
            elif k==3:  # brittle ice, staggered crackles
                x=.32*note(p,len(q)/RATE,"bell")+.51*n*env(q,.003,.12)
                for i in range(8):
                    z=np.maximum(0,q-i*.024)
                    x+=.24*(np.sin(TAU*z*p*(1.65+i*.39))+n)*env(z,.001,.031)
            elif k==4:  # curved blade and heartbeat
                x=.72*glide(q,210,p*.72,.023)*env(q,.003,.108)
                x+=n*np.exp(-((q-.074)/.033)**2)+.35*glide(q,920,p*1.3,.071)*env(q,.01,.097)
            else:  # coil buzz with a mechanical ratchet
                x=np.tanh(1.8*glide(q,p*3,p,.04))*env(q,.003,.081)
                x+=n*np.maximum(0,np.cos(TAU*q*22))**5*env(q,.002,.16)
            y[delay:]+=x/(1+j*.35)
        if s==3:
            y+=.64*glide(t,145,50,.079)*env(t,.004,.32)+.56*dust*env(t,.09,.31)
        for lag,gain in [(.059,.13),(.108,.08),(.167,.06)]:
            a=int(RATE*lag)
            y[a:]+=gain*y[:-a]
        save("abilities",key,y,f"{hero} {'QWER'[s]} · {title}")

catalog = ["# Generated by tools/synthesize.py","extends RefCounted","const FILES = {"]
for key,(path,loop) in bank.items():
    catalog.append(f'\t"{key}": ["res://{path}", {str(loop).lower()}],')
(ROOT/"game/audio_bank.gd").write_text("\n".join(catalog+["}",""]),encoding="utf8",newline="\n")
(ROOT/"docs/Audio-library.md").write_text("# Darkfall audio library\n\nGenerated from seed 7619. Signal levels are decoded dBFS before gameplay mixing.\n\n| File under assets/audio | Seconds | RMS | Peak | Play | Purpose |\n| --- | --- | --- | --- | --- | --- |\n"+"\n".join(rows)+"\n",encoding="utf8",newline="\n")
print(len(bank),"unique, non-silent assets checked, including decoded Vorbis loops")
