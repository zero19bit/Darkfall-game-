extends "res://ui/pixel.gd"
const Field = preload("res://sim/battlefield.gd")
const Unit = preload("res://sim/unit.gd")
const Roster = preload("res://sim/roster.gd")
const LAND = preload("res://art/vale.png")
const FORT = preload("res://art/bastions.png")
const SPRITES = preload("res://art/legion.png")
var sim
var center := Vector2.ZERO
var camera := Camera2D.new()
var listener := AudioListener2D.new()
var effects := []
var alpha := 1.0

func _ready():
	super()
	add_child(camera)
	add_child(listener)
	camera.enabled = false

func start(value):
	sim = value
	visible = sim!=null
	camera.enabled = visible
	effects.clear()
	if visible:
		center = sim.player.pos
		camera.position = center
		listener.position = center
		listener.make_current()
	else:
		listener.clear_current()

func refresh(dt:float,blend:float):
	alpha = blend
	var half := get_viewport_rect().size*0.5
	var p:Vector2 = sim.player.previous.lerp(sim.player.pos,alpha)
	center = p.clamp(half-Vector2.ONE*50,Vector2.ONE*Field.SIZE-half+Vector2.ONE*50).round()
	camera.position = center
	listener.position = p
	for i in range(effects.size()-1,-1,-1):
		effects[i][4] += dt
		if effects[i][4]>0.72:
			effects.remove_at(i)
	for event in sim.events:
		if event[0] not in ["launch","cast"] and center.distance_squared_to(event[1])<240000:
			effects.append(event)
	sim.events.clear()
	queue_redraw()

func _draw():
	if not sim:
		return
	draw_texture(LAND,Vector2(-128,-128))
	var half := get_viewport_rect().size*0.5
	var camera_rect := Rect2(center-half,half*2).grow(96)
	var time:float = sim.time
	# Water glints travel downstream. Bridge lamps flicker in place.
	for j in range(-20,21):
		var x := floorf(center.x/16)*16+j*16+fmod(time*8,16)
		var y := x+65*sin(j*27.7)+2*sin(time*3+j)
		if absf(center.y-y)<half.y+8 and absf(x+y-2048)>190 and absf(x+y-672)>190 and absf(x+y-3424)>190 and x>295 and x<1740:
			box(x,y,4+2*sin(time*3+j),1,Color("8febdf",.35+.31*sin(time*2+j)))
	for m in [336,1024,1712]:
		if camera_rect.has_point(Vector2(m,m)):
			for i in [-1,1]:
				for j in [-1,1]:
					var lamp := Vector2(m+i*60+j*45,m-i*60+j*45-27)
					draw_circle(lamp,12+sin(time*7+i+j)*2,Color("ffaf4614"))
					diamond(lamp.x,lamp.y-1,3+sin(time*9+i-j),Color("ffefac"))
	for i in 84:
		var x := floorf(center.x/160)*160-480+(i*101)%960
		var y := floorf(center.y/160)*160-320+(i*127)%640
		var glow := Color("f4cd6e")
		glow.a = maxf(0,sin(time*1.3+i*4.0))*0.68
		box(x+sin(i+time*0.8)*6,y+cos(i+time)*6,2,2,glow)
	for spell in sim.combat.spells:
		if spell.has("radius"):
			var col := RED if spell.unit.team else Color(Roster.HEROES[spell.unit.hero].color)
			draw_circle(spell.at,spell.radius,Color(col,.12))
			draw_circle(spell.at,spell.radius,col,false,1)
			draw_circle(spell.at,maxf(1,spell.radius*spell.delay),Color(col,.65),false,2)
	path_marker()
	for u in sim.structures:
		if not camera_rect.grow(200).has_point(u.pos):
			continue
		if u.hp<=0:
			for i in 9:
				var p:Vector2 = u.pos+Vector2.from_angle(i*2.4)*(3+i*2)
				box(p.x-5,p.y-5,10,10,INK)
				box(p.x-4,p.y-5,8,6,EDGE)
			continue
		var ally:bool = u.team==0
		var color := MINT if ally else RED
		var pos:Vector2 = u.pos.round()
		if not ally:
			var inside:bool = u.in_range(sim.player,u.reach)
			draw_circle(pos,u.reach,Color("ff44301e" if inside else "ff443009"))
			draw_circle(pos,u.reach,Color("fa7357aa" if inside else "fa73574d"),false,1.0)
		draw_texture_rect_region(FORT,Rect2(pos-Vector2(48,73),Vector2(96,96)),Rect2(96*u.team,96 if u.kind==Unit.CORE else 0,96,96))
		var halo := color
		halo.a = 0.11+0.04*sin(time*3)
		for i in 3:
			draw_circle(pos-Vector2(0,40),10+i*7,halo)
		bar(pos.x-31,pos.y-80,62,5,u.hp/u.max_hp,color)
		if u.id==sim.player.focus_id:
			draw_circle(pos,30,GOLD,false,2)
	var seen := []
	for u in sim.units:
		if u.kind<Unit.TOWER and u.hp>0 and (u.team==0 or u.stealth<=0) and camera_rect.has_point(u.pos):
			seen.append(u)
	seen.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	for u in seen:
		actor(u,time)
	for u in seen:
		if u.kind==Unit.HERO:
			status(u)
	for bolt in sim.combat.bolts:
		var tint := VIOLET if bolt.frost else (MINT if bolt.team==0 else RED)
		if bolt.source.hero>=3:
			tint = Color(Roster.HEROES[bolt.source.hero].color)
		var p:Vector2 = bolt.pos-Vector2(0,13)
		var trail:Vector2 = bolt.pos.direction_to(bolt.target.pos)*14
		draw_line(p-trail,p,tint.darkened(0.2),3)
		if bolt.source.hero==3:
			draw_line(p-trail,p,WHITE,1)
			diamond(p.x,p.y,3,tint)
			continue
		draw_circle(p,6,Color(tint,0.3))
		draw_circle(p,4,tint)
		draw_circle(p,2,WHITE)
	for effect in effects:
		vfx(effect)

func path_marker():
	var path:PackedVector2Array = sim.player.path
	if path.is_empty():
		return
	for i in range(0,mini(14,path.size()),2):
		diamond(path[i].x,path[i].y,2,GOLD)
	draw_circle(path[-1],11,GOLD,false,1.0)

func actor(u:Unit,t:float):
	var p := u.previous.lerp(u.pos,alpha).round()
	var hero := u.kind==Unit.HERO
	var color := RED if u.team else MINT
	var self_unit:bool = u==sim.player
	var frame := int(t*2+u.id)%2
	if u.moving:
		frame = (4 if u.speed>=110 else 2)+int(t*9)%2
	if u.cast_time>0:
		frame = 8 if u.cast_slot>=0 else (6 if u.cast_time>0.12 else 7)
	if u.hurt>0.085:
		frame = 9
	if u.arrival>0.6:
		frame = 11
	var row := u.hero if hero else 9+u.team+(2 if u.kind==Unit.RANGED else 0)
	var light := Color(1.7,1.4,1.4) if u.hurt>0.045 else Color.WHITE
	if u.stealth>0:
		light.a = 0.46
	draw_circle(p,14 if hero else 8,Color("080c1c96"))
	if self_unit or u.id==sim.player.focus_id:
		draw_circle(p,17,GOLD if self_unit else RED,false,1.5)
		if self_unit:
			diamond(p.x,p.y-60,4,GOLD)
	if u.facing.x<0:
		draw_set_transform(p,0,Vector2(-1,1))
	else:
		draw_set_transform(p)
	draw_texture_rect_region(SPRITES,Rect2(-24,-40,48,48),Rect2(frame*48,row*48,48,48),light)
	draw_set_transform(Vector2.ZERO)
	if u.shield>0:
		draw_circle(p-Vector2(0,17),25,Color("77dfff48"))
		draw_circle(p-Vector2(0,17),25,BLUE,false,1)
	if not hero:
		bar(p.x-10,p.y-25,20,2,u.hp/u.max_hp,color)
	if u.stun>0 or u.slow>0:
		for i in 3:
			diamond(p.x+sin(t*5+i*2.1)*10,p.y-36+cos(t*5+i*2.1)*3,2,GOLD if u.stun>0 else VIOLET)

func status(u:Unit):
	var p := u.previous.lerp(u.pos,alpha).round()
	var c := MINT if u.team==0 else RED
	if u==sim.player:
		c = GOLD
	bar(p.x-17,p.y-50,44,5,u.hp/u.max_hp,c)
	bar(p.x-17,p.y-44,44,2,u.mp/u.max_mp,BLUE)
	box(p.x-31,p.y-52,14,12,INK)
	label(p.x-24,p.y-49,u.level,c,1,1)

func vfx(e:Array):
	var p:Vector2 = e[1]
	var color := MINT if e[2]==0 else RED
	var t:float = e[4]/0.72
	var amount:float = e[3]
	match e[0]:
		"beam":
			if t<.48:
				var hue := Color(Roster.HEROES[e[5]].color)
				var end:Vector2 = e[6]
				draw_line(p-Vector2(0,16),end-Vector2(0,16),Color(hue,.6-t),6)
				draw_line(p-Vector2(0,16),end-Vector2(0,16),Color(WHITE,1-2*t),2)
				for j in 8:
					var q := p.lerp(end,j/8.0)
					diamond(q.x,q.y-16+sin(j*6.7)*t*28,3*(1-t),hue)
		"heal":
			label(p.x-29,p.y-36-t*25,"+"+str(roundi(amount)),Color(MINT,1-t))
			for j in 4:
				var x := p.x-15+j*10
				var y := p.y-9-t*(20+j*5)
				box(x-2,y,5,1,Color(MINT,1-t))
				box(x,y-2,1,5,Color(MINT,1-t))
		"hit","crit":
			if t<0.22:
				diamond(p.x,p.y-14,6-t*20,WHITE)
			if amount>0:
				var x := p.x+8+t*6
				var y := p.y-29-t*35
				var s := 2 if e[0]=="crit" else 1
				label(x+1,y+1,int(amount),INK,s)
				label(x,y,int(amount),Color(GOLD if s==2 else WHITE,1-t*t),s)
		"slash":
			if t<0.42:
				var v := Vector2(0,-16)
				draw_arc(p+v,amount,-2+t*4,1+t*4,14,Color(WHITE,1-t*2),3)
				draw_arc(p+v,amount+3,-1.9+t*4,1.1+t*4,14,color,1)
		"death":
			if amount>=Unit.TOWER:
				for i in 30:
					var q := p+Vector2.from_angle(i*2.4)*t*(30+i)-Vector2(0,46*sin(t*PI))
					diamond(q.x,q.y,7*(1-t),GOLD if i%2 else RED)
			elif amount==Unit.HERO:
				draw_texture_rect_region(SPRITES,Rect2(p-Vector2(24,40),Vector2(48,48)),Rect2(480,e[5]*48,48,48),Color(Color.WHITE,1-t))
		"level","rise":
			draw_circle(p,34*t,Color(GOLD,1-t),false,2)
			for i in 6:
				diamond(p.x+sin(i*2)*23,p.y-8-t*(30+i*8),4*(1-t),GOLD)
		"nova","quake","shield","smoke":
			var c := VIOLET if e[0]=="nova" else (GOLD if e[0]=="quake" else BLUE)
			if e[5]>=3:
				c = Color(Roster.HEROES[e[5]].color)
			var r := maxf(1.0,amount*(1.0-pow(1.0-t,4)))
			draw_circle(p,r,Color(c,(1-t)*0.14))
			draw_circle(p,r,Color(c,1-t),false,3)
			for i in 18:
				var q := p+Vector2.from_angle(i*TAU/18)*r*(0.7+0.26*sin(i))
				diamond(q.x,q.y-9*t,4*(1-t),Color(c,1-t))
