extends SceneTree
const Match = preload("res://sim/match.gd")

func _initialize():
	var args := OS.get_cmdline_user_args()
	var count := 3 if not args else int(args[0])
	var failed := false
	for test in count:
		var sim := Match.new(test%3,test%3,test*11+64)
		sim.auto_player = true
		var start := Time.get_ticks_msec()
		var peak := 0
		var worst := 0
		var frames := 0
		var batches := 0
		var elapsed := 0
		for sec in 900:
			var a := Time.get_ticks_usec()
			for tick in 30:
				sim.step()
				frames += 1
				peak = maxi(peak,sim.units.size())
				sim.events.clear()
				if sim.winner>=0:
					break
			var batch := Time.get_ticks_usec()-a
			worst = maxi(worst,batch)
			batches += 1
			elapsed += batch
			if sim.winner>=0:
				break
		print("Match ",test," winner ",sim.winner," clock ",int(sim.time),"s score ",sim.economy.score," peak ",peak," recycled ",sim.waves.reused," ticks ",frames," mean_us ",elapsed/frames," max_30_ticks_us ",worst," runtime_ms ",Time.get_ticks_msec()-start)
		if sim.winner==-1:
			failed = true
			for u in sim.heroes+sim.structures:
				print(u.team," ",u.hero," lane ",u.lane," ",u.state," ",u.pos," HP ",int(u.hp)," ",u.decisions)
	quit(1 if failed else 0)
