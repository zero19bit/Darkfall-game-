extends Node2D

const Field = preload("res://sim/battlefield.gd")
const Match = preload("res://sim/match.gd")
var sim := Match.new()
var field := sim.field
var camera := Camera2D.new()
var accumulator := 0.0

func _ready():
	add_child(camera)
	camera.position = sim.player.pos

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		var slot := [KEY_Q,KEY_W,KEY_E,KEY_R].find(event.keycode)
		if slot>=0:
			sim.combat.cast(sim,sim.player,slot,sim.direction)
	if event is InputEventMouseButton and event.pressed:
		sim.navigate(get_global_mouse_position())

func _process(dt):
	sim.direction = Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	sim.attacking = Input.is_key_pressed(KEY_SPACE)
	accumulator += minf(dt,0.2)
	while accumulator >= Match.STEP:
		sim.step()
		accumulator -= Match.STEP
	camera.position = sim.player.pos.round()
	queue_redraw()

func _draw():
	for y in Field.CELLS:
		for x in Field.CELLS:
			if not field.grid.is_point_solid(Vector2i(x,y)):
				draw_rect(Rect2(x*32,y*32,32,32),Color("253241"))
	for path in field.lanes:
		draw_polyline(path,Color("514352"),72)
	for team in 2:
		draw_circle(Field.base(team),32,Color.CYAN if team == 0 else Color.ORANGE)
	for u in sim.units:
		draw_circle(u.pos,10,Color.GOLD)
