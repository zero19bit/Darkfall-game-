extends SceneTree
var game

func _initialize():
	run.call_deferred()

func shot(id:String):
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if not image:
		quit(1)
		return
	var file := "res://build/"+id+".png"
	print(file," ",image.get_size()," ",error_string(image.save_png(file)))

func run():
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.hero = 0
	game.difficulty = 1
	game.sound = true
	await shot("select")
	for i in range(3,9):
		game.hero = i
		game.preview = i%4
		await shot("hero"+str(i))
	game.preview = 0
	game.hero = 3
	game.scene("audio")
	await shot("audio-settings")
	game.scene("menu")
	game.scene("guide")
	await shot("guide")
	game.start_game()
	await shot("spawn")
	game.scene("shop")
	await shot("armory")
	game.scene("score")
	await shot("scoreboard")
	game.scene("play")
	game.sim.auto_player = true
	game.sim.rng.seed = 75
	for i in 650:
		game.sim.step()
		if i%3==0:
			game.view.refresh(0.1,1)
		if i==378:
			await shot("fight")
	await shot("lane")
	game.sim.combat.hit(game.sim,game.sim.player,game.sim.structures[4],99999,2)
	await shot("victory")
	game.hero = 1
	game.start_game()
	game.sim.auto_player = true
	for i in 412:
		game.sim.step()
		if i%2==0:
			game.view.refresh(0.066,1)
	await shot("mage")
	game.hero = 2
	game.scene("menu")
	await shot("kael")
	game.sound = false
	game.audio.stop_all()
	await create_timer(0.35).timeout
	quit()
