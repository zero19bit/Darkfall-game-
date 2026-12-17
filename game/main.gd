extends Node2D

const Field = preload("res://sim/battlefield.gd")
var field := Field.new()

func _ready():
	position = Vector2(160,-1600)

func _draw():
	for y in Field.CELLS:
		for x in Field.CELLS:
			if not field.grid.is_point_solid(Vector2i(x,y)):
				draw_rect(Rect2(x*32,y*32,32,32),Color("253241"))
	for path in field.lanes:
		draw_polyline(path,Color("514352"),72)
	for team in 2:
		draw_circle(Field.base(team),32,Color.CYAN if team == 0 else Color.ORANGE)
