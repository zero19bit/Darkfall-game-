extends Node

const Match = preload("res://sim/match.gd")
const Field = preload("res://sim/battlefield.gd")
@onready var view = $View
@onready var hud = $Layer/HUD
var sim
var mode := "menu"
var hero := 0
var difficulty := 1
var preview := 0
var accumulator := 0.0
var clock := 0.0
var stick := -100
var held := -100
var axis := Vector2.ZERO
var sound := true
var notice := ""
var notice_until := 0.0
var session_seed := 0

func _ready():
	hud.game = self
	view.start(null)
	var file := ConfigFile.new()
	if file.load("user://darkfall.cfg")==OK:
		sound = file.get_value("menu","sound",true)
		hero = clampi(file.get_value("menu","hero",0),0,2)
		difficulty = clampi(file.get_value("menu","difficulty",1),0,2)

func save_settings():
	var file := ConfigFile.new()
	file.set_value("menu","sound",sound)
	file.set_value("menu","hero",hero)
	file.set_value("menu","difficulty",difficulty)
	file.save("user://darkfall.cfg")

func scene(next:String):
	mode = next
	stick = -100
	held = -100
	axis = Vector2.ZERO
	notice = ""
	if sim:
		sim.direction = axis
		sim.attacking = false
	if next=="menu":
		sim = null
		view.start(null)
	hud.queue_redraw()

func start_game():
	save_settings()
	session_seed = randi()
	sim = Match.new(hero,difficulty,session_seed)
	accumulator = 0
	view.start(sim)
	scene("play")
	view.refresh(0,1)
	toast("Break the red core   /   Mid lane",3)

func toast(message:String,seconds:=1.6):
	notice = message
	notice_until = clock+seconds

func _process(dt):
	clock += dt
	if clock>notice_until:
		notice = ""
	if mode=="play":
		var keys := Vector2(int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_L))-int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_J)),
			int(Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_K))-int(Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_I)))
		sim.direction = axis if stick!=-100 else keys.limit_length()
		sim.attacking = held!=-100 or Input.is_key_pressed(KEY_SPACE)
		accumulator += minf(dt,0.2)
		while accumulator>=Match.STEP and sim.winner<0:
			sim.step()
			accumulator -= Match.STEP
		view.refresh(dt,clampf(accumulator/Match.STEP,0,1))
		if sim.winner>=0:
			scene("result")
	hud.queue_redraw()

func _notification(what):
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT] and mode=="play":
		scene("pause")
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode=="menu":
			get_tree().quit()
		else:
			back()

func back():
	match mode:
		"play": scene("pause")
		"pause","score","shop": scene("play")
		"guide","result": scene("menu")
		"confirm","help": scene("pause")

func action(id:String):
	if id.begins_with("hero"):
		hero = int(id.right(1))
		preview = 0
	elif id.begins_with("diff"):
		difficulty = int(id.right(1))
	elif id.begins_with("skill"):
		preview = int(id.right(1))
	elif id.begins_with("buy"):
		toast(sim.economy.buy(sim.player,int(id.substr(3))))
	elif id.begins_with("cast"):
		cast(int(id.right(1)))
	elif id=="start":
		start_game()
	elif id=="back":
		back()
	elif id=="sound":
		sound = not sound
		save_settings()
	elif id=="home":
		sim.navigate(Field.base(0))
		toast("Returning to the fountain")
	else:
		scene(id)

func cast(slot:int):
	var u = sim.player
	var aim:Vector2 = axis if stick!=-100 else sim.direction
	if sim.combat.cast(sim,u,slot,aim,u.focus_id):
		notice = ""
	elif u.hp<=0:
		toast("Respawning")
	elif slot==3 and u.level<3:
		toast("Ultimate at level 3")
	elif u.cooldowns[slot]>0:
		toast("Cooling down",0.6)
	elif u.mp<sim.Roster.HEROES[hero].skills[slot][2]:
		toast("Need mana")
	elif u.stun>0:
		toast("Stunned")
	else:
		toast("No foe in range",0.9)

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			back()
		elif mode=="menu":
			match event.keycode:
				KEY_ENTER,KEY_SPACE: start_game()
				KEY_RIGHT: action("hero"+str((hero+1)%3))
				KEY_LEFT: action("hero"+str((hero+2)%3))
		elif mode=="play":
			var idx := [KEY_Q,KEY_W,KEY_E,KEY_R,KEY_1,KEY_2,KEY_3,KEY_4].find(event.keycode)
			if idx>=0:
				cast(idx%4)
			match event.keycode:
				KEY_B: scene("shop")
				KEY_TAB: scene("score")
				KEY_H: action("home")
				KEY_P: scene("pause")
		elif (mode=="shop" and event.keycode==KEY_B) or (mode=="score" and event.keycode==KEY_TAB) or (mode=="pause" and event.keycode==KEY_P):
			back()
	if event is InputEventScreenTouch:
		pointer(event.index,event.position,event.pressed)
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
		pointer(-1,event.position,event.pressed)
	elif event is InputEventScreenDrag and event.index==stick:
		axis = ((event.position-hud.joy)/33).limit_length()
	elif event is InputEventMouseMotion and stick==-1:
		axis = ((event.position-hud.joy)/33).limit_length()

func pointer(id:int,p:Vector2,down:bool):
	if not down:
		if id==stick:
			stick = -100
			axis = Vector2.ZERO
		if id==held:
			held = -100
		return
	var key:String = hud.pick(p)
	if key=="attack":
		held = id
		sim.order_attack()
	elif key!="":
		action(key)
	elif mode=="play" and p.distance_to(hud.joy)<60:
		stick = id
		axis = ((p-hud.joy)/33).limit_length()
		sim.player.path.clear()
	elif mode=="play":
		if hud.map_rect.has_point(p):
			var dest:Vector2 = (p-hud.map_rect.position)/hud.map_rect.size*Field.SIZE
			for r in [0,32,64,96,128]:
				for a in 8:
					var point:Vector2 = dest+Vector2.RIGHT.rotated(a*PI/4.0)*r
					if sim.field.walkable(point):
						sim.navigate(point)
						return
		else:
			var at:Vector2 = p+view.center-get_viewport().get_visible_rect().size*0.5
			var nearest = null
			var d := 30.0
			for u in sim.units:
				if u.visible_to(sim.player) and u.pos.distance_to(at)<d:
					d = u.pos.distance_to(at)
					nearest = u
			if nearest:
				sim.player.focus_id = nearest.id
				sim.order_attack()
			elif sim.field.walkable(at):
				sim.navigate(at)
			else:
				toast("Blocked",0.6)
