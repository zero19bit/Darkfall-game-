extends Node2D
const Field = preload("res://sim/battlefield.gd")
const Unit = preload("res://sim/unit.gd")
var sim
var center := Vector2.ZERO
var camera := Camera2D.new()
var effects := []
var alpha := 1.0

func _ready():
	add_child(camera)
	camera.enabled = false

func start(value):
	sim = value
	visible = sim!=null
	camera.enabled = visible
	effects.clear()
	if visible:
		center = sim.player.pos
		camera.position = center

func refresh(dt:float,blend:float):
	alpha = blend
	var half := get_viewport_rect().size*0.5
	var p:Vector2 = sim.player.previous.lerp(sim.player.pos,alpha)
	center = p.clamp(half-Vector2.ONE*50,Vector2.ONE*Field.SIZE-half+Vector2.ONE*50).round()
	camera.position = center
	for i in range(effects.size()-1,-1,-1):
		effects[i][4] += dt
		if effects[i][4]>0.72:
			effects.remove_at(i)
	for event in sim.events:
		if center.distance_squared_to(event[1])<240000:
			effects.append(event+[0.0])
	sim.events.clear()
	queue_redraw()

func _draw():
	if not sim:
		return
	for y in Field.CELLS:
		for x in Field.CELLS:
			if not sim.field.grid.is_point_solid(Vector2i(x,y)):
				draw_rect(Rect2(x*32,y*32,32,32),Color("253241"))
	for path in sim.field.lanes:
		draw_polyline(path,Color("514352"),72)
	for u in sim.units:
		if u.hp>0:
			draw_circle(u.pos,10+u.radius(),Color.CYAN if u.team==0 else Color.ORANGE)
