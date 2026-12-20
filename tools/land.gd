extends "res://tools/painter.gd"
const Field = preload("res://sim/battlefield.gd")
var field := Field.new()
const STONE = ["393747","423f4c","363646","424250","4c4651"]
const GRASS = ["1a3438","1c383b","213b3f","253e40","253b41"]
const WATER = ["174456","194959","193f54","1c4f5e","204b60"]
const DARK = ["0e1727","121c2a","152131"]
const FIR = ["0d1926","142e35","1b4144","276057","47806a"]

const AMBER = ["1a1829","3c2333","703045","a84b43","ef9457"]
const AZURE = ["111629","182840","244868","35768a","68b8ac"]
const PLUM = ["191529","2c1e39","553058","89436c","dc7992"]

func bake():
	title()
	terrain()

func terrain():
	canvas(2304,2304)
	ox = 128
	oy = 128
	rect(-128,-128,2304,2304,DARK[0])
	for y in range(-128,2176,8):
		for x in range(-128,2176,16):
			var xx:int = x+((y/8)%2)*8
			var p := Vector2(xx+8,y+4)
			var river := absf(p.x-p.y)+7*sin((x+y)*0.02)
			var lane := Field.distance(p,field.lanes)
			var open := field.walkable(p)
			var road := lane+roll(-5,5)
			var riverbed := river<102 and road>48
			var palette:Array = GRASS if open else DARK
			if riverbed and open:
				palette = WATER
			elif road<63:
				palette = STONE
			var c := Color(palette[roll(0,palette.size()-1)])
			if road<63:
				rect(xx,y,16,8,"292839")
				tile(xx,y,15,7,c)
				if road>50 and road<60:
					rect(xx+2,y+2,11,1,"766049")
				if roll(0,7)==0:
					stroke(xx+6,y,xx+10,y+3,"292839")
					stroke(xx+10,y+3,xx+7,y+7,"292839")
				if road<6 and roll(0,5)==0:
					gem(xx+6,y+4,4,2,"796653")
			else:
				rect(xx,y,16,8,c)
				for k in 2:
					var q := xx+roll(1,14)
					var yy := y+roll(0,6)
					rect(q,yy,roll(2,7),1,c.lightened(0.06))
					if open and riverbed:
						rect(q,yy+1,roll(4,13),1,"337285" if river<81 else "639594")
					elif open and roll(0,1):
						stroke(q,yy,q-2,yy-3,"376450")
						stroke(q,yy,q+1,yy-4,"578153")
	for y in range(-64,2150,16):
		for x in range(-96,2140,24):
			var xx := x+roll(-7,7)
			var yy := y+roll(-6,6)
			var p := Vector2(xx,yy)
			if not field.walkable(p):
				if field.walkable(p+Vector2.UP*24) or roll(0,4)==0:
					rock(xx,yy,roll(8,18))
				else:
					var biome := sin(xx*.014)+cos(yy*.017)+.71*sin((xx+yy)*.025)
					var leaves := FIR
					if biome>.47:
						leaves = AMBER if xx>yy else AZURE
					elif biome< -1.14:
						leaves = PLUM
					fir(xx,yy,roll(32,68),leaves)
			elif Field.distance(p,field.lanes)>68 and absf(xx-yy)>112:
				if roll(0,12)==0:
					flower(xx,yy)
				elif roll(0,5)==0:
					rock(xx,yy,roll(3,6))
				elif roll(0,4)==0:
					for j in 5:
						gem(xx+roll(-6,6),yy+roll(-4,4),2,2,"8f67ae" if j%2 else "b88ac9")
	for i in 530:
		var x := roll(260,1780)
		var y := x+roll(-98,98)
		if field.walkable(Vector2(x,y)) and Field.distance(Vector2(x,y),field.lanes)>71:
			if abs(x-y)>53:
				oval(x,y,6,3,"133343")
				oval(x,y-1,5,2,"30776b")
				rect(x-3,y-2,4,1,"74a47b")
				if i%4==0:
					gem(x,y-4,3,3,"e9a2b4")
					pix(x,y-5,"fbe9bd")
			else:
				rect(x,y,roll(3,10),1,"438b99")
	for pos in [336,1024,1712]:
		bridge(pos)
	for lane in 3:
		for side in [-1,1]:
			for i in range(2,19,2):
				var p := field.point(lane,i*0.05)
				var dir := p.direction_to(field.point(lane,i*0.05+0.01))
				p += dir.orthogonal()*side*74
				if field.walkable(p) and absf(p.x-p.y)>145:
					obelisk(int(p.x),int(p.y),i%4==0)
	for team in 2:
		var home := Field.base(team)
		var hue := Color("2dd4c0" if team==0 else "ef6455")
		halo(home.x,home.y,168,hue,.23)
		for j in 8:
			var v := Vector2.from_angle(j*PI/4)
			crest(home+v*78,11,hue)
		for sign_x in [-1,1]:
			banner(home.x+sign_x*94,home.y-69,hue)
		ring(home,114,team)
		for lane in 3:
			ring(field.point(lane,Field.TOWER_TIERS[0],team),48,team)
	save("vale")

func crest(p:Vector2,r:int,hue:Color):
	var x := int(p.x)
	var y := int(p.y)
	gem(x,y,r,r,"25243b")
	gem(x,y,r-2,r-2,"977245")
	gem(x,y,r-4,r-4,"36354d")
	gem(x,y,r/3,r/2,hue)
	gem(x,y,r/6,r/4,"fff5be")

func banner(x:int,y:int,c:Color):
	oval(x,y,14,4,"111a29")
	oval(x,y-3,8,4,"484358")
	rect(x-2,y-58,4,54,"201a26")
	rect(x-1,y-58,1,54,"d6a35c")
	rect(x-14,y-52,29,3,"d6a35c")
	irregular([x-10,y-49,x+11,y-49,x+9,y-24,x,y-15,x-10,y-24],c.darkened(.47))
	irregular([x,y-49,x+10,y-49,x+8,y-25,x,y-17],c.darkened(.24))
	gem(x,y-35,6,10,"ffdf94")
	gem(x,y-35,4,7,c.darkened(.59))
	gem(x,y-35,2,4,c)
	gem(x,y-59,4,6,"f4bd6f")

func bridge(m:int):
	# Diamond paving. Local coordinates follow and cross the lane.
	for a in range(-139,140):
		for b in range(-91,92):
			var x := m+(a+b)/2
			var y := m+(b-a)/2
			var u := posmod(a+12,24)
			var v := posmod(b+((a+156)/24%2)*16,32)
			var edge := absi(b)
			var color:String = ["424058","47455b","50485c","444056"][posmod((a+156)/24+(b+96)/32,4)]
			if u<=1 or v<=1:
				color = "28283c"
			elif u==2 or v==2:
				color = "696279"
			if edge>78:
				color = "232435" if edge<85 else "121f30"
			if edge in [66,67,77,78] or absi(a) in [129,130]:
				color = "b28a52"
			elif edge>67 and edge<77:
				color = "523c47" if u>5 else "916145"
			pix(x,y,color)
	for sign_b in [-1,1]:
		for j in range(-6,7):
			var x:int = m+j*10+sign_b*42
			var y:int = m-j*10+sign_b*42
			oval(x,y+2,8,6,"152032")
			gem(x,y-2,9,8,"6d6273")
			gem(x,y-2,7,6,"373447")
			gem(x,y-2,3,3,"bd9051")
		for sign_a in [-1,1]:
			var x:int = m+sign_a*60+sign_b*45
			var y:int = m-sign_a*60+sign_b*45
			obelisk(x,y,true)
			halo(x,y-24,66,Color("ff912f"),.22)
	var hue := Color("58d6c7" if m==1024 else "efa956")
	for i in 8:
		var p := Vector2.from_angle(i*PI*.25)
		var q := p*37
		stroke(m,m,m+q.x,m+q.y,"a87e51",2)
		crest(Vector2(m,m)+q,7,hue)
	for i in 168:
		var p := Vector2.from_angle(i*TAU/168)*30
		rect(m+p.x,m+p.y,2,2,"967451")
	crest(Vector2(m,m),24,hue)
	halo(m,m,61,hue,.21)

func tile(x:int,y:int,w:int,h:int,c:Color):
	rect(x+1,y,w-2,h,c)
	rect(x,y+1,w,h-2,c)
	rect(x+1,y,w-2,1,c.lightened(0.1))
	rect(x+1,y+h-1,w-2,1,c.darkened(0.2))
	rect(x+roll(1,w-4),y+roll(1,h-2),2,1,c.lightened(0.05))

func ring(p:Vector2,r:int,team:int):
	var c := "4ca497" if team==0 else "ba635c"
	for i in 120:
		var a := i*TAU/120
		var v := p+Vector2.from_angle(a)*r
		var x := int(v.x)
		var y := int(v.y)
		oval(x,y,6,6,"27273b")
		oval(x,y,5,5,"585168")
		oval(x,y,4,4,"36364b")
		gem(x,y,2,2,c if i%3==0 else "766947")
	for i in 8:
		var v := p+Vector2.from_angle(i*PI/4)*r
		gem(v.x,v.y,8,12,"252637")
		gem(v.x,v.y,6,9,"aa8556")
		gem(v.x,v.y,5,7,"2c2f45")
		gem(v.x,v.y,3,5,c)

func flower(x:int,y:int):
	for i in 7:
		var xx := x+roll(-7,7)
		gem(xx,y-roll(1,9),roll(1,3),roll(3,7),"4e7aae" if i%2 else "9d8bfe")
	halo(x,y-5,20,Color("ac69ff"),0.45)

func rock(x:int,y:int,r:int):
	oval(x,y,r+3,r/2+1,"101525")
	oval(x,y-r/3,r,r*2/3+1,"212838")
	oval(x-2,y-r/2,r-1,r/2,"36394b")
	irregular([x-r,y-r/2,x-r/2,y-r,x+1,y-r-2,x+r-2,y-r/2,x+1,y-r/2+2],"4b5361")
	rect(x-r/2,y-r,r/2,2,"62716a")

func fir(x:int,y:int,s:int,pal:Array):
	oval(x,y,s/3,5,pal[0])
	rect(x-3,y-s/2,6,s/2,pal[0])
	for layer in range(4,0,-1):
		var breadth:int = s*(layer+3)/21
		var mid:int = y-s+s*(layer-1)/6
		for side in [-1,1]:
			for i in range(breadth,0,-1):
				var dy := int(mid+i*0.92)+roll(-2,2)
				var xx:int = x+i*side
				var h:int = s*0.26-i*0.25
				rect(xx,dy,2,h,pal[0])
				rect(xx,dy,1,h-3,pal[1])
				rect(xx,dy,1,roll(3,7),pal[2 if side>0 else 3])
				if roll(0,4)==0:
					rect(xx,dy,2,2,pal[4])
		rect(x-2,mid,4,s/5,pal[2])

func obelisk(x:int,y:int,lit:bool):
	oval(x,y,12,4,"101625")
	for i in 3:
		tile(x-8+i,y-6-i*7,16-2*i,7,Color("48445a"))
	rect(x-8,y-23,16,4,"25253a")
	rect(x-8,y-24,16,2,"817257")
	gem(x,y-12,2,4,"a38456")
	if lit:
		gem(x,y-28,5,8,"e45a36")
		gem(x-1,y-27,2,5,"ffdf86")
		halo(x,y-26,44,Color("ff9d49"),0.53)

func title():
	canvas(960,500,1918)
	ox = 160
	oy = 70
	for y in range(-70,430):
		var t := clampf((y+5)/220.0,0,1)
		var c := Color("100e28").lerp(Color("753050"),minf(t*1.42,1)).lerp(Color("f37650"),maxf(0,(t-0.58)*2.3))
		rect(-160,y,960,1,c)
	for i in 750:
		var x := roll(-160,790)
		var y := roll(-70,170)
		pix(x,y,"a48187")
		if i%23==0:
			stroke(x-2,y,x+2,y,"efb884")
			stroke(x,y-2,x,y+2,"ffe6ab")
	halo(155,149,165,Color("ff593e"),0.95)
	oval(155,149,80,80,"fb7447")
	oval(155,149,78,78,"ffbf6a")
	oval(155,149,75,75,"f1603e")
	for i in 280:
		var x := roll(86,224)
		var y := roll(79,221)
		if Vector2(x-155,y-149).length()<67:
			rect(x,y,roll(1,9),roll(1,3),"ef5539")
	oval(161,142,66,66,"551f42")
	oval(162,141,65,65,"2c1834")
	for i in 120:
		var x := roll(-150,710)
		var y := roll(75,218)
		if abs(x-156)<52 and y<120:
			continue
		var c := Color("402043").lerp(Color("e45945"),(y-75)/153.0)
		for k in 8:
			oval(x+roll(-40,40),y+roll(-6,6),roll(10,43),roll(1,4),c)
		rect(x-33,y+6,52,1,c.lightened(0.23))
	for layer in 3:
		var shade:String = ["67284c","412041","251936"][layer]
		for i in 38:
			var peak := roll(133,203)+layer*24
			tri(roll(-220,780),peak,roll(32,112),roll(90,188),shade)
	for i in 40:
		var x := roll(-170,760)
		if x<116 or x>213:
			spire(x,roll(152,228),roll(4,12),roll(24,68),"311832","854252")
	for side in [-1,1]:
		var x:int = 153+side*123
		for i in 6:
			spire(x+roll(-55,46),roll(119,202),roll(5,15),roll(35,82),"211730","753947")
		spire(x,104,12,64,"18152b","663442")
		stroke(x,104,x,77,"110f22",2)
		irregular([x,78,x+24,84,x+14,87,x+21,92,x,89],"a83137")
		for i in 12:
			fir(x+roll(-130,66),roll(230,288),roll(48,117),["0b0c1c","101025","141129","261731","46203b"])
	for y in range(262,430):
		rect(-160,y,960,1,"090d1e")
	for y in range(262,335,11):
		for x in range(-160,620,33):
			var xx:int = x+roll(-6,6)
			var c := Color("38273d").lerp(Color("101225"),clampf((y-258)/52.0,0,1))
			tile(xx,y,roll(27,35),10,c)
	for i in 4:
		oval(157,271-i*5,119-i*7,15,["0c0c1e","453147","1a142d","805051"][i])
	oval(157,254,95,13,"31223a")
	oval(157,253,68,9,"151428")
	for x in [36,269]:
		for y in range(210,270,9):
			tile(x-9,y,18,9,Color("3d2b43"))
		rect(x-15,205,30,6,"130f20")
		rect(x-15,205,30,1,"cc7546")
		for i in 5:
			var xx:int = x+roll(-10,10)
			gem(xx,194,6,roll(11,24),"e74325")
		gem(x,194,8,15,"ff913f")
		gem(x+1,197,4,10,"ffec96")
		halo(x,197,65,Color("ff7c26"),0.71)
	for x in range(284,800):
		for y in range(-70,430):
			var c := im.get_pixel(x+ox,y+oy)
			im.set_pixel(x+ox,y+oy,c.lerp(Color("0d1121"),minf((x-284)/174.0,0.86)))
	save("eclipse")

func spire(x:int,y:int,r:int,roof:int,c,edge):
	rect(x-r,y+roof,r*2,146,c)
	tri(x,y,r+3,roof,c)
	stroke(x,y,x+r+2,y+roof,edge)
	rect(x+r-2,y+roof,2,139,edge)
	for i in 6:
		rect(x-r-2,y+roof+i*21,2*r+4,3,c)
		rect(x-r+1,y+roof+i*21,r*2+2,1,edge)
		for j in [-1,0,1]:
			var xx:int = x+j*r/2
			rect(xx,y+roof+4+i*21,2,8,"100e22")
			if roll(0,3)==0:
				rect(xx,y+roof+4+i*21,1,7,"f4874e")
