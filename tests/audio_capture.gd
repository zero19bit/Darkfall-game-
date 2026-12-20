extends SceneTree
# Run with --write-movie and 30 fps. Seek by stepping genuine seeded simulations.
var game
var frame := 0

func _initialize():
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)

func enter(idx,tick):
	game.hero = idx
	game.start_game()
	game.notice = ""
	game.sim.auto_player = true
	game.sim.rng.seed = 64+idx*11
	for i in tick:
		game.sim.step()
		game.sim.events.clear()

func _process(_dt):
	game.set_process(false)
	game.clock = frame/30.0
	if frame==1:
		game.hero = 0
		game.difficulty = 1
		game.sound = true
	match frame:
		125: enter(0,24)
		215: enter(0,1545)
		395: enter(2,912)
		575: enter(1,2390)
		800: game.audio.stop_all()
	if game.sim and frame<800:
		game.sim.step()
		game.soundscape.update(game.sim)
		game.view.refresh(1.0/30,1.0)
	game.hud.queue_redraw()
	frame+=1
	return frame>825
