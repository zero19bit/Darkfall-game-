extends SceneTree
const Match = preload("res://sim/match.gd")

func _initialize():
	var args := OS.get_cmdline_user_args()
	var count := 3 if not args else int(args[0])
	var failed := false
	for test in count:
		var sim := Match.new(test%Match.Roster.HEROES.size(),test%3,test*11+64)
		# Repeat each hero with the full bot, then with only player commands.
		sim.auto_player = test%18<9
		var start := Time.get_ticks_msec()
		var peak := 0
		var worst := 0
		var frames := 0
		var moves := 0
		var elapsed := 0
		for sec in 900:
			var a := Time.get_ticks_usec()
			for tick in 30:
				if not sim.auto_player and frames%9==0:
					moves += control(sim)
				sim.step()
				frames += 1
				peak = maxi(peak,sim.units.size())
				sim.events.clear()
				if sim.winner>=0:
					break
			var batch := Time.get_ticks_usec()-a
			worst = maxi(worst,batch)
			if sim.frame==0:
				failed = true
			elapsed += batch
			if sim.winner>=0:
				break
		print("Match ",test," winner ",sim.winner," clock ",int(sim.time),"s score ",sim.economy.score," peak ",peak," recycled ",sim.waves.reused," ticks ",frames," mean_us ",elapsed/frames," max_30_ticks_us ",worst," runtime_ms ",Time.get_ticks_msec()-start)
		if not sim.auto_player:
			print("Player commands ",moves," KDA ",sim.player.kills,"/",sim.player.deaths,"/",sim.player.assists," Level ",sim.player.level," Items ",sim.player.inventory)
			if moves<10 or sim.player.inventory.is_empty() or sim.player.level<2:
				failed = true
		if sim.winner==-1 or sim.structures[4 if sim.winner==0 else 0].hp>0:
			failed = true
			for u in sim.heroes+sim.structures:
				print(u.team," ",u.hero," lane ",u.lane," ",u.state," ",u.pos," HP ",int(u.hp)," ",u.decisions)
	quit(1 if failed else 0)

func control(sim:Match) -> int:
	var u := sim.player
	if u.hp<=0:
		return 0
	var build:Array = sim.Economy.BUILDS[u.hero]
	if u.inventory.size()<build.size():
		sim.economy.buy(u,build[u.inventory.size()])
	var target := sim.combat.target(sim,u,241)
	sim.attacking = target!=null
	if target:
		for slot in [3,0,1,2]:
			if slot==2 and u.hero==1:
				continue
			if sim.combat.cast(sim,u,slot,Vector2.ZERO,target.id):
				return 1
	elif u.path.is_empty():
		sim.navigate(sim.field.point(1,1.0))
		return 1
	return 0
