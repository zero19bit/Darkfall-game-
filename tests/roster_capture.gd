extends SceneTree
# At 30 fps each segment shows the hero, then four seconds of a seeded AI match.
const Match = preload("res://sim/match.gd")
var game
var frame := 0

func _initialize():
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)

func battle(h:int):
	var seed_value := 64+h*11
	var scan := Match.new(h,1,seed_value)
	scan.auto_player = true
	var best := -1
	var tick := 295
	var quality := 0
	var scores := []
	for i in 3600:
		scan.step()
		var u := scan.player
		var score := -300 if u.hp<=0 else 0
		for e in scan.events:
			if e[0]=="cast" and e[5]==h:
				score += 200 if e[3]==3 else 55
			if e[0]=="hit" and u.pos.distance_to(e[1])<175:
				score += 2
		scan.events.clear()
		scores.append(score)
		quality += score
		if i>=105:
			quality -= scores[i-105]
			if quality>best:
				best = quality
				tick = maxi(0,i-114)
	print("Hero ",h," starts at ",tick," score ",best)
	game.sim = Match.new(h,1,seed_value)
	game.sim.auto_player = true
	game.view.start(game.sim)
	game.scene("play")
	for i in tick:
		game.sim.step()
		game.sim.events.clear()

func _process(_dt):
	game.set_process(false)
	game.clock = frame/30.0
	if frame==1:
		game.sound = true
		game.difficulty = 1
	if frame>=1 and frame<=936:
		var h := 3+(frame-1)/156
		var moment := (frame-1)%156
		if moment==0:
			game.scene("menu")
			game.hero = h
			game.preview = 3
			game.audio.play("select")
		if moment==36:
			battle(h)
		if game.sim:
			game.sim.step()
			game.soundscape.update(game.sim)
			game.view.refresh(1.0/30,1.0)
	elif frame==937:
		game.audio.stop_all()
	game.hud.queue_redraw()
	frame += 1
	return frame>953
