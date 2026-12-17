extends SceneTree

const Field = preload("res://sim/battlefield.gd")
const Match = preload("res://sim/match.gd")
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
	for choice in 3:
		var sim := Match.new(choice)
		var start := sim.player.pos
		sim.direction = Vector2(1,-1)
		for i in 30:
			sim.step()
		check(is_equal_approx(start.distance_to(sim.player.pos),sim.player.speed) or absf(start.distance_to(sim.player.pos)-sim.player.speed)<0.02,"hero movement")
		sim.direction = Vector2.ZERO
		sim.navigate(Field.CENTER)
		for i in 410:
			sim.step()
		check(sim.player.pos.distance_to(Field.CENTER)<6,"path moving")
	print("Suite: %d checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)
