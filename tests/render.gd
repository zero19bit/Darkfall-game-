extends SceneTree
# Desktop renderer check. Does not extrapolate the GPU time to a phone.
func _initialize():
	run.call_deferred()

func run():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.hero = 1
	game.difficulty = 1
	game.start_game()
	game.sound = false
	game.sim.auto_player = true
	game.sim.rng.seed = 418
	for i in 335:
		game.sim.step()
		if i%3==0:
			game.view.refresh(0.1,1)
	game.notice = ""
	for side in 2:
		for lane in 3:
			for i in 12:
				game.sim.waves.spawn(game.sim,side,lane,i)
	var failed := false
	for size in [Vector2i(1280,720),Vector2i(1600,720),Vector2i(1024,768)]:
		root.size = size
		for i in 12:
			await process_frame
		var times := []
		var peak := 0
		var start := Time.get_ticks_usec()
		var last := start
		for i in 330:
			await process_frame
			var now := Time.get_ticks_usec()
			times.append(now-last)
			last = now
			peak = maxi(peak,game.sim.units.size())
		times.sort()
		var area := root.get_visible_rect()
		var zones:Dictionary = game.hud.zones
		for id in zones:
			if not area.encloses(zones[id]):
				printerr("Out of bounds: ",id," ",zones[id])
				failed = true
		if game.mode!="play" or not zones.has("attack"):
			printerr("Not in match: ",game.mode)
			failed = true
		print("Window ",size," viewport ",area.size," peak ",peak," median_us ",times[165]," p95_us ",times[313]," frames/s ",roundi(330000000.0/(last-start)))
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/layout-%d.png"%size.x)
	game.audio.stop_all()
	await create_timer(0.35).timeout
	quit(1 if failed else 0)
