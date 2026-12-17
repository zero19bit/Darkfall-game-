extends SceneTree

const Field = preload("res://sim/battlefield.gd")
var checks := 0
var failures := 0

func check(ok:bool, message:String):
	checks += 1
	if not ok:
		failures += 1
		if failures < 16:
			printerr("FAIL ",message)

func _initialize():
	var field := Field.new()
	for lane in 3:
		for i in 101:
			var p := field.point(lane,i*0.01)
			check(field.walkable(p),"lane %d at %s" % [lane,p])
			check(absf(field.progress(p,lane,0)-i*0.01)<0.001,"progress")
	for y in Field.CELLS:
		for x in Field.CELLS:
			var p := Vector2(x+0.5,y+0.5)*Field.TILE
			check(field.walkable(p)==field.walkable(Vector2.ONE*Field.SIZE-p),"symmetry")
			if field.walkable(p):
				check(field.route(Field.HOME,p).size()>0,"accessible at %s" % p)
	print("Suite: %d checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)
