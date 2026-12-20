extends SceneTree
var game
var failures := 0
var count := 0

func _initialize():
	run.call_deferred()

func expect(value:bool,what:String):
	count += 1
	if not value:
		failures += 1
		printerr("FAIL ",what)

func touch(id:int,p:Vector2,down:=true):
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = p
	e.pressed = down
	root.push_input(e,true)

func tap(id:String):
	if not game.hud.zones.has(id):
		expect(false,"missing "+id+" in "+game.mode)
		return
	var p:Vector2 = game.hud.zones[id].get_center()
	touch(9,p)
	touch(9,p,false)

func key_press(keycode:Key):
	var e := InputEventKey.new()
	e.keycode = keycode
	e.pressed = true
	root.push_input(e,true)
	e.pressed = false
	root.push_input(e,true)

func frames():
	for i in 4:
		await process_frame

func run():
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames()
	for key in game.audio.samples:
		var clip:AudioStream = game.audio.samples[key]
		expect(clip.get_length()>0.06 and (not clip is AudioStreamWAV or clip.data.size()>400),"audio "+key)
	var original = game.audio.levels.duplicate()
	var original_mute:bool = game.audio.muted
	tap("audio")
	await frames()
	expect(game.mode=="audio","audio menu")
	for bus in game.audio.BUSES:
		var p:Vector2 = game.hud.zones["volume/"+bus].get_center()
		touch(7,p)
		var drag := InputEventScreenDrag.new()
		drag.index = 7
		drag.position = p+Vector2(51,0)
		root.push_input(drag,true)
		touch(7,p,false)
		expect(game.audio.levels[bus]==75,bus+" drag")
	tap("mute")
	expect(game.audio.muted!=original_mute,"mute")
	game.audio.read_settings()
	expect(game.audio.levels.Music==75 and game.audio.muted!=original_mute,"audio saved")
	tap("defaults")
	for bus in original:
		game.audio.set_level(bus,original[bus])
	game.audio.set_muted(original_mute)
	tap("back")
	await frames()
	tap("guide")
	await frames()
	tap("credits")
	await frames()
	expect(game.hud.notices and game.hud.notices.text.contains("Godot"),"engine notices")
	tap("back")
	await frames()
	tap("back")
	await frames()
	for i in [3,4,5,6,7,8,1,2,0]:
		tap("hero"+str(i))
		tap("diff"+str(i%3))
		tap("start")
		await frames()
		if not game.sim:
			printerr("Unable to start ",game.hud.zones)
			quit(1)
			return
		var sim = game.sim
		expect(game.mode=="play" and sim.player.hero==i and sim.difficulty==i%3,"selection")
		var old:Vector2 = sim.player.pos
		touch(1,game.hud.joy+Vector2(30,-15))
		await frames()
		tap("cast2" if i==1 else "cast1")
		expect(game.stick==1 and sim.player.mp<sim.player.max_mp,"multitouch")
		touch(3,game.hud.zones.attack.get_center())
		expect(game.held==3 and game.stick==1,"attack held")
		touch(3,Vector2.ZERO,false)
		for j in 4:
			game._process(0.04)
		touch(1,Vector2.ZERO,false)
		expect(game.stick==-100 and game.held==-100 and old.distance_to(sim.player.pos)>5,"walk")
		tap("shop")
		await frames()
		tap("buy0")
		expect(sim.player.inventory==[0],"buy")
		tap("back")
		await frames()
		tap("score")
		await frames()
		expect(game.mode=="score","scoreboard")
		tap("back")
		await frames()
		tap("pause")
		await frames()
		tap("audio")
		await frames()
		expect(game.mode=="audio" and game.audio.paused,"paused mixer")
		tap("back")
		await frames()
		var prev:float = sim.time
		game._process(0.3)
		expect(game.mode=="pause" and sim.time==prev,"pause")
		tap("back")
		await frames()
		var win:bool = i!=1
		sim.combat.hit(sim,sim.heroes[0 if win else 3],sim.structures[4 if win else 0],99999,2)
		await frames()
		expect(game.mode=="result" and sim.winner==(0 if win else 1),"result")
		tap("menu")
		await frames()
		expect(game.mode=="menu" and not game.sim,"menu")
	key_press(KEY_ENTER)
	await frames()
	expect(game.mode=="play","keyboard start")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = game.sim.player.pos-game.view.center+root.get_visible_rect().size*0.5+Vector2(47,-47)
	click.pressed = true
	root.push_input(click,true)
	expect(game.sim.player.path.size()>0,"mouse navigation")
	key_press(KEY_B)
	await frames()
	expect(game.mode=="shop","keyboard shop")
	key_press(KEY_ESCAPE)
	await frames()
	var dest := game.hud.map_rect.get_center() as Vector2
	touch(1,dest)
	touch(1,dest,false)
	expect(game.sim.player.path.size()>0 and game.sim.player.path[-1].distance_to(Vector2(1024,1024))<1,"map route")
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	expect(game.mode=="pause","background pause")
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	expect(game.mode=="pause","resume requires explicit play")
	await frames()
	tap("confirm")
	await frames()
	tap("menu")
	await frames()
	expect(game.mode=="menu" and not game.sim,"leave match")
	game.sound = false
	game.audio.stop_all()
	await create_timer(0.35).timeout
	print("Interface: ",count," checks, ",failures," failed")
	quit(1 if failures else 0)
