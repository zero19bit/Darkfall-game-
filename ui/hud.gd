extends "res://ui/pixel.gd"

const Field = preload("res://sim/battlefield.gd")
const Unit = preload("res://sim/unit.gd")
const Roster = preload("res://sim/roster.gd")
const Economy = preload("res://sim/economy.gd")
const DIFFICULTY = ["Easy","Normal","Hard"]
const KEYS = ["Q","W","E","R"]
const SKY = preload("res://art/eclipse.png")
const LEGION = preload("res://art/legion.png")
const RUNES = preload("res://art/runes.png")
var game
var zones := {}
var joy:Vector2
var map_rect:Rect2
var w:float
var h:float
var pad := 0.0
var offset := Vector2.ZERO

var notices:RichTextLabel

func credits(open:bool):
	if not open:
		if notices:
			notices.queue_free()
			notices = null
		return
	notices = RichTextLabel.new()
	add_child(notices)
	notices.add_theme_font_size_override("normal_font_size",11)
	notices.size = Vector2(475,220)
	notices.selection_enabled = true
	notices.position = (get_viewport_rect().size-notices.size)/2
	var lines := PackedStringArray(["Darkfall    /    Godot Engine",Engine.get_license_text(),"Components"])
	for record in Engine.get_copyright_info():
		lines.append(record.name)
		for part in record.parts:
			lines.append("   "+", ".join(part.copyright)+" ("+part.license+")")
	var licenses := Engine.get_license_info()
	for key in licenses:
		lines.append(key)
		lines.append(licenses[key])
	notices.text = "\n".join(lines)

func pick(p:Vector2) -> String:
	for key in zones:
		if zones[key].has_point(p):
			return key
	return ""

func region(id:String,x:float,y:float,sx:float,sy:float):
	zones[id] = Rect2(Vector2(x,y)+offset,Vector2(sx,sy))

func button(id:String,x:float,y:float,sx:float,sy:float,text:String,active:=false,big:=false):
	region(id,x,y,sx,sy)
	var over:bool = zones[id].has_point(get_viewport().get_mouse_position()) and not OS.has_feature("mobile")
	var fill := Color("aa492a") if big else (Color("463443") if active else Color("202b42"))
	var line := GOLD if active or big or over else EDGE
	plate(x,y+2,sx,sy,INK,INK)
	plate(x,y,sx,sy,fill.lightened(0.13) if over else fill,line)
	box(x+3,y+2,sx-6,1,Color("ef9449") if big else fill.lightened(0.10))
	box(x+3,y+sy-4,sx-6,2,fill.darkened(0.27))
	if big:
		diamond(x+16,y+sy/2,5,GOLD)
		diamond(x+sx-16,y+sy/2,5,GOLD)
	label(x+sx/2,y+(sy-(14 if big else 7))/2,text,WHITE if big or over else (GOLD if active else SILVER),2 if big else 1,1)

func _draw():
	if not game:
		return
	var size := get_viewport_rect().size
	w = size.x
	h = size.y
	zones.clear()
	offset = Vector2.ZERO
	if OS.has_feature("android"):
		var safe := DisplayServer.get_display_safe_area()
		var screen := DisplayServer.screen_get_size()
		pad = clampf(maxi(safe.position.x,screen.x-safe.end.x)*w/screen.x,0,38)
	if game.mode=="play":
		match_hud()
	else:
		if game.mode=="menu" or (game.mode=="audio" and not game.sim):
			background()
		else:
			box(0,0,w,h,Color("060918cf"))
		offset = ((size-Vector2(640,360))*0.5).floor()
		draw_set_transform(offset)
		match game.mode:
			"menu": menu()
			"guide","help": guide()
			"credits":
				panel(56,24,528,312)
				label(320,41,"Engine credits",GOLD,2,1)
				button("back",210,296,220,28,"Return",true)
			"audio": audio_settings()
			"shop": shop()
			"score","result": scoreboard()
			"pause","confirm": pause_screen()
		draw_set_transform(Vector2.ZERO)
	if game.notice!="":
		var tw:float = game.notice.length()*6+20
		var y:float = 45 if game.mode=="play" else h-28
		plate(w*0.5-tw/2,y,tw,19,INK,EDGE)
		label(w*0.5,y+6,game.notice,GOLD,1,1)

func background():
	box(0,0,w,h,INK)
	var pos := (Vector2(w,h)*0.5-SKY.get_size()*0.5).floor()
	draw_texture(SKY,pos)
	for i in 54:
		var t:float = game.clock*(14+i%12)
		var x:float = pos.x+175+fmod(i*31.0+sin((t+i)*0.05)*8.0,270)
		var y:float = pos.y+342-fmod(t+57*i,238.0)
		box(roundf(x),roundf(y),1+i%2,1+i%3,Color("ffac58").lerp(Color.TRANSPARENT,0.42+0.4*sin(i+t*0.07)))

func portrait(idx:int,x:int,y:int,s:int):
	var frame := 0
	if s>60:
		frame = int(game.clock*2.1)%2
		draw_texture_rect_region(LEGION,Rect2(x-96,89,192,192),Rect2(frame*48,idx*48,48,48))
	else:
		draw_texture_rect_region(LEGION,Rect2(x-42,y-30,84,58),Rect2(3,idx*48+1,42,29))

func icon(idx:int,x:float,y:float,r:float,c:Color):
	var size := roundf(r*2)
	if idx>=13 and idx<26:
		c = [RED,GOLD,VIOLET,VIOLET,BLUE,MINT,RED,MINT,GOLD,BLUE,RED,BLUE][idx-13]
	draw_texture_rect_region(RUNES,Rect2(x-roundf(size/2),y-roundf(size/2),size,size),Rect2(idx%13*24,(idx/13)*24,24,24),c)

func skill_icon(hero:int,slot:int) -> int:
	return hero*4+slot+(14 if hero>=3 else 0)

func menu():
	var data:Dictionary = Roster.HEROES[game.hero]
	var color := Color(data.color)
	label(158,31,"Darkfall",Color("6c2c36"),5,1)
	label(157,28,"Darkfall",GOLD,5,1)
	label(157,26,"Darkfall",WHITE,5,1)
	for i in [-1,1]:
		box(157+minf(i*101,i*13),77,88,1,Color("a05843"))
		diamond(157+i*105,77,3,GOLD)
	diamond(157,77,6,GOLD)
	diamond(157,77,3,RED)
	portrait(game.hero,157,194,120)
	label(157,270,data.name,color,2,1,2)
	label(157,290,data.title,WHITE,1,1,2)
	button("guide",57,307,98,28,"How to play")
	button("audio",162,307,95,28,"Audio" if game.sound else "Audio off",game.sound)
	panel(296,15,322,330)
	label(313,27,"Select your hero",GOLD,1,0,2)
	label(601,27,"3 v 3",SILVER,1,2)
	for i in Roster.HEROES.size():
		var x := 311+(i%3)*99
		var y := 42+(i/3)*39
		var selected:bool = game.hero==i
		var accent := Color(Roster.HEROES[i].color)
		plate(x,y,95,36,accent.darkened(.69 if selected else .88),accent if selected else EDGE)
		region("hero"+str(i),x,y,95,36)
		draw_texture_rect_region(LEGION,Rect2(x+2,y+2,44,32),Rect2(2,i*48+1,44,32))
		label(x+69,y+15,Roster.HEROES[i].name,accent if selected else SILVER,1,1)
		if selected:
			box(x+46,y+28,45,1,accent)
	label(313,163,data.role,color,1)
	label(601,163,"%d HP   %d MP   %d ATK   %d DEF" % [data.hp,data.mp,data.ad,data.armor],WHITE,1,2)
	for i in 4:
		var x := 312+i*38
		var active:bool = game.preview==i
		plate(x,180,34,33,INK,color if active else EDGE)
		region("skill"+str(i),x,180,34,33)
		icon(skill_icon(game.hero,i),x+17,195,11,color)
		label(x+4,202,KEYS[i],WHITE)
	var skill:Array = data.skills[game.preview]
	label(472,184,skill[0],color)
	label(472,200,"%d MP   /   %d SEC" % [skill[2],skill[1]],SILVER)
	label(313,220,skill[4],WHITE)
	box(313,237,287,1,EDGE)
	label(313,259,"Enemy AI",SILVER)
	for i in 3:
		button("diff"+str(i),378+i*76,248,71,28,DIFFICULTY[i],game.difficulty==i)
	button("start",312,288,290,41,"Battle",true,true)

func audio_settings():
	var mixer = game.audio
	panel(90,18,460,324)
	label(320,38,"Audio",GOLD,2,1,2)
	label(320,64,"Drag to adjust",SILVER,1,1)
	for i in mixer.BUSES.size():
		var bus:String = mixer.BUSES[i]
		var value:int = mixer.levels[bus]
		var y:int = 91+32*i
		var c := GOLD if i==0 else MINT
		if mixer.muted:
			c = SILVER
		label(124,y-3,bus,WHITE,1,0,2)
		bar(266,y-3,204,7,value*.01,c)
		var x := 266+roundi(value*2.04)
		diamond(x,y,8,INK)
		diamond(x,y,6,c)
		label(520,y-3,str(value)+"%",c,1,2)
		region("volume/"+bus,252,y-15,232,31)
	button("mute",113,286,120,36,"Unmute" if mixer.muted else "Mute",mixer.muted)
	button("defaults",244,286,120,36,"Defaults")
	button("back",375,286,151,36,"Done",true)

func guide():
	panel(56,24,528,312)
	label(320,41,"Field manual",GOLD,2,1)
	button("menu" if game.mode=="guide" else "pause",534,34,36,30,"X")
	var lines := [
		["Objective","Push with the wave. Destroy the red core in the northeast."],
		["Move","Left stick, arrows, IJKL or tap terrain. Tap the map to route."],
		["Attack","Hold sword or Space to chase. Tap a foe to lock. Move to cancel."],
		["Spells","Q W E R or 1-4. Auto aim favors heroes. R unlocks at level 3."],
		["Recovery","Walk home with H or the home button. Heal after leaving combat."],
		["Shop","Spend gold anywhere. Tap an item to buy. Vials apply instantly."],
		["Safety","Let minions draw tower fire. Cores also shoot. Avoid red rings."],
		["Eclipse","At 4 min siege hits x2.2 and deaths cost your core 375 HP."],
		["Menus","B opens shop. Tab shows scores. Esc pauses. Menus freeze play."]
	]
	for i in lines.size():
		label(74,79+19*i,lines[i][0],MINT)
		label(144,79+19*i,lines[i][1],WHITE)
	var data:Dictionary = Roster.HEROES[game.hero]
	label(74,262,data.name+"   /   "+data.passive,Color(data.color))
	label(74,276,data.trait,WHITE)
	button("credits",110,294,194,28,"Engine credits")
	button("back",333,294,194,28,"Return",true)

func match_hud():
	var sim = game.sim
	var u:Unit = sim.player
	var cx := roundf(w/2)
	var right := w-pad
	map_rect = Rect2(pad+9,9,94,94)
	minimap(sim)
	var x := minf(pad+112,cx-204)
	plate(x,8,139,34,Color("101524e9"),EDGE)
	diamond(x+18,25,15,GOLD)
	diamond(x+18,25,13,INK)
	label(x+18,22,u.level,GOLD,1,1)
	bar(x+36,14,96,10,u.hp/u.max_hp,Color("39b490"))
	var hp_text := "%d/%d"%[ceili(u.hp),u.max_hp]
	box(x+84-3*hp_text.length()-2,15,hp_text.length()*6+4,9,Color("101423e0"))
	label(x+84,16,hp_text,WHITE,1,1)
	bar(x+36,27,96,5,u.mp/u.max_mp,BLUE)
	bar(x+36,35,96,2,float(u.xp)/Economy.cost(u.level),GOLD)
	var score:Array = sim.economy.score
	plate(cx-59,6,118,32,INK,EDGE)
	region("score",cx-60,4,120,38)
	label(cx-43,15,score[0],MINT,1,1)
	label(cx+43,15,score[1],RED,1,1)
	label(cx,13,time_text(sim.time),WHITE,1,1)
	label(cx,26,"Eclipse" if sim.time>=sim.ECLIPSE else "Score",RED if sim.time>=sim.ECLIPSE else SILVER,1,1)
	for core in sim.structures:
		if core.kind==Unit.CORE:
			bar(cx+(-53 if core.team==0 else 29),28,24,3,core.hp/core.max_hp,MINT if core.team==0 else RED)
	button("shop",right-145,8,95,32,"%d G  Shop"%u.gold,true)
	button("pause",right-44,8,36,32,"| |")
	button("home",pad+8,113,57,29,"Home")
	if sim.economy.feed.size() and game.notice=="":
		var info:Array = sim.economy.feed[-1]
		if sim.time-info[2]<2.6:
			var width:float = info[0].length()*6+16
			plate(cx-width/2,45,width,18,INK,EDGE)
			label(cx,51,info[0],RED if info[1] else MINT,1,1)
	joy = Vector2(pad+77,h-74)
	draw_circle(joy,49,Color("080c1b94"))
	draw_circle(joy,46,Color("7b91b99e"),false,1)
	draw_circle(joy,37,Color("6477987b"),false,1)
	for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		var pt:Vector2 = joy+d*41
		diamond(pt.x,pt.y,3,SILVER)
	var thumb:Vector2 = joy+game.axis*32
	draw_circle(thumb,22,INK)
	draw_circle(thumb,20,Color("273348e5"))
	draw_circle(thumb,19,Color("9aaec8"),false,1)
	diamond(thumb.x,thumb.y,7,Color("5b759a"))
	var attack := Vector2(right-67,h-64)
	action_circle("attack",attack,35,GOLD,12,0,"")
	var slots := [Vector2(-94,21),Vector2(-84,-32),Vector2(-49,-76),Vector2(8,-95)]
	for i in 4:
		var skill:Array = Roster.HEROES[u.hero].skills[i]
		var locked := i==3 and u.level<3
		var c := Color(Roster.HEROES[u.hero].color)
		var cooldown:float = u.cooldowns[i]
		if u.mp<skill[2] or locked or cooldown>0:
			c = Color("687899")
		action_circle("cast"+str(i),attack+slots[i],25 if i==3 else 23,c,skill_icon(u.hero,i),cooldown,"L3" if locked else KEYS[i])
	if u.hp<=0:
		plate(cx-101,h/2-19,202,38,INK,RED)
		label(cx,h/2-7,"Rise in "+str(ceili(u.respawn)),WHITE,2,1)
	elif u.stun>0:
		label(cx,h/2+38,"Stunned",GOLD,1,1)

func action_circle(id:String,p:Vector2,r:int,color:Color,idx:int,cooldown:float,text:String):
	region(id,p.x-r-2,p.y-r-2,r*2+4,r*2+4)
	draw_circle(p+Vector2.DOWN*2,r+2,INK)
	draw_circle(p,r,color)
	draw_circle(p,r-2,INK)
	draw_circle(p,r-4,color.darkened(0.72 if idx!=12 or game.held==-100 else 0.4))
	icon(idx,p.x,p.y,r*0.61,color)
	if cooldown>0:
		draw_circle(p,r-2,Color("080a19bb"))
		label(p.x,p.y-7,ceili(cooldown),WHITE,2,1)
	if text!="":
		box(p.x-8,p.y+r-9,16,10,INK)
		label(p.x,p.y+r-8,text,GOLD if text=="L3" else WHITE,1,1)

func minimap(sim):
	var m := map_rect
	plate(m.position.x-3,m.position.y-3,100,100,INK,GOLD)
	var scale_map := m.size/Field.SIZE
	for lane in sim.field.lanes:
		for i in range(1,lane.size()):
			draw_line(m.position+lane[i-1]*scale_map,m.position+lane[i]*scale_map,EDGE,5)
	draw_line(m.position+Vector2(14,14),m.end-Vector2(14,14),Color("305669"),2)
	for u in sim.units:
		if u.hp<=0 or (u.stealth>0 and u.team==1):
			continue
		var p:Vector2 = (m.position+u.pos*scale_map).round()
		var color := MINT if u.team==0 else RED
		if u.kind==Unit.HERO:
			draw_circle(p,3,color)
		elif u.kind>=Unit.TOWER:
			diamond(p.x,p.y,4 if u.kind==Unit.CORE else 3,color)
		else:
			box(p.x,p.y,2,2,color)
	draw_rect(Rect2(m.position+(game.view.center-Vector2(w,h)/2)*scale_map,Vector2(w,h)*scale_map),Color("a9c5d4ac"),false,1)
	draw_circle((m.position+sim.player.pos*scale_map).round(),3,WHITE)

func time_text(seconds:float) -> String:
	return "%02d:%02d"%[int(seconds/60),int(seconds)%60]

func shop():
	var u:Unit = game.sim.player
	panel(38,18,564,310)
	label(59,35,"Armory",GOLD,2)
	label(214,39,"Tap to buy",SILVER)
	label(531,39,"%d gold"%u.gold,GOLD,1,2)
	button("back",548,27,38,29,"X")
	for i in Economy.ITEMS.size():
		var data:Array = Economy.ITEMS[i]
		var x := 54+i%3*179
		var y := 65+int(i/3)*51
		var owned := u.inventory.has(i)
		var c := MINT if owned else (GOLD if u.gold>=data[1] else SILVER)
		plate(x,y,172,46,INK,EDGE)
		region("buy"+str(i),x,y,172,46)
		icon(i+13,x+20,y+22,13,c)
		label(x+39,y+10,data[0],WHITE)
		label(x+162,y+10,"Held" if owned else str(data[1]),c,1,2)
		label(x+39,y+27,data[2],SILVER)
	label(58,288,"Equipped",GOLD)
	for i in 6:
		plate(124+i*37,275,31,31,INK,EDGE)
		if i<u.inventory.size():
			icon(u.inventory[i]+13,140+i*37,290,11,MINT)
	label(359,280,"HP %d   MP %d   ATK %d"%[u.max_hp,u.max_mp,u.ad],WHITE)
	label(359,298,"AP %d   DEF %d   RES %d"%[u.ap,u.armor,u.ward],SILVER)

func scoreboard():
	var sim = game.sim
	var end:bool = game.mode=="result"
	panel(78,20,484,320)
	var title := "Scoreboard"
	if end:
		title = "Victory" if sim.winner==0 else "Defeat"
	label(320,41,title,RED if end and sim.winner==1 else GOLD,2,1,2)
	label(320,67,"%d   /   %s   /   %d"%[sim.economy.score[0],time_text(sim.time),sim.economy.score[1]],WHITE,1,1)
	for team in 2:
		var y := 91+team*97
		var c := RED if team else MINT
		label(100,y,"Dusk" if team else "Dawn",c)
		label(203,y,"LV    K    D    A   Gold    Gear",SILVER)
		var spacing := mini(24,80/sim.team_size)
		for i in range(sim.team_size):
			var u:Unit = sim.heroes[i+team*sim.team_size]
			var row := y+15+i*spacing
			var mid := row+spacing/2-1
			box(98,row,444,spacing-2,INK)
			label(104,mid-3,Roster.HEROES[u.hero].name+("  YOU" if u==sim.player else ""),c)
			label(203,mid-3,"%2d   %2d   %2d   %2d   %4d"%[u.level,u.kills,u.deaths,u.assists,u.gold],WHITE)
			for j in u.inventory.size():
				icon(13+u.inventory[j],379+j*25,mid,mini(8,(spacing-1)/2),GOLD)
	if end:
		button("menu",116,291,188,32,"Hero select")
		button("start",326,291,188,32,"Play again",true)
	else:
		button("back",212,291,216,32,"Return",true)

func pause_screen():
	panel(182,40,276,280)
	if game.mode=="confirm":
		label(320,92,"Leave match?",RED,2,1)
		label(320,138,"Match progress will be lost",SILVER,1,1)
		button("menu",210,187,220,40,"Leave match")
		button("pause",210,241,220,40,"Cancel",true)
	else:
		label(320,61,"Paused",GOLD,2,1)
		button("back",210,96,220,40,"Resume",true,true)
		button("help",210,147,220,34,"Field manual")
		button("audio",210,191,220,34,"Audio" if game.sound else "Audio off",game.sound)
		button("confirm",210,255,220,34,"Leave match")
