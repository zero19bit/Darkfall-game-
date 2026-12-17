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

func frames():
	for i in 4:
		await process_frame

func run():
	game = preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	await frames()
	for i in [1,2,0]:
		tap("hero"+str(i))
		tap("diff"+str(i))
		tap("start")
		await frames()
		if not game.sim:
			printerr("Unable to start ",game.hud.zones)
			quit(1)
			return
		var sim = game.sim
		expect(game.mode=="play" and sim.player.hero==i and sim.difficulty==i,"selection")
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
	print("Interface: ",count," checks, ",failures," failed")
	quit(1 if failures else 0)
