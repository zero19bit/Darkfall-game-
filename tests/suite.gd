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
		var sim := Match.new(choice,1,1,true)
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
	test_combat()
	test_waves()
	test_bots()
	test_economy()
	print("Suite: %d checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)

func test_combat():
	for hero in 3:
		for slot in 4:
			var sim := Match.new(hero,1,1,true)
			var u := sim.player
			var v := sim.add_hero(1,1,0)
			v.pos = u.pos+Vector2(30,-20)
			var old := u.pos
			if slot==3:
				check(not sim.combat.cast(sim,u,3),"ult lock")
			u.level = 3
			check(sim.combat.cast(sim,u,slot,Vector2(1,-1)),"cast")
			check(u.mp<u.max_mp and u.cooldowns[slot]>0 and not sim.combat.cast(sim,u,slot),"mana/cooldown")
			for i in 24:
				sim.step()
			if hero==0 and slot==1:
				check(u.shield>0,"shield")
			elif hero==2 and slot==1:
				check(not u.visible_to(v),"stealth")
			elif hero==1 and slot==2:
				check(u.pos.distance_to(old)>100,"blink")
			else:
				check(v.hp<v.max_hp,"damage %d %d" % [hero,slot])
		var duel := Match.new(hero,1,1,true)
		var dummy := duel.add_hero(1,0,1)
		dummy.pos = duel.player.pos+Vector2.RIGHT*35
		duel.attacking = true
		for i in 20:
			duel.step()
		check(dummy.hp<dummy.max_hp,"basic")

func test_waves():
	var sim := Match.new()
	check(sim.structures.size()==8,"fortifications")
	for i in 270:
		sim.step()
	var lanes := [0,0,0,0,0,0]
	for u in sim.units:
		if u.kind in [1,2] and sim.field.progress(u.pos,u.lane,u.team)>0.14:
			lanes[u.team*3+u.lane]+=1
	check(lanes==[3,3,3,3,3,3],"first waves")
	sim = Match.new(0,1,1,true)
	sim.waves.fortify(sim)
	var tower := sim.structures[1]
	var minion := sim.waves.spawn(sim,1,0,0)
	minion.pos = tower.pos+Vector2.DOWN*80
	sim.player.pos = Field.HOME
	var enemy = sim.add_hero(1,0,1)
	enemy.pos = tower.pos+Vector2.DOWN*74
	sim.index_units()
	for i in 17:
		sim.step()
	check(enemy.hp==enemy.max_hp,"hero shielded by creep")
	check(tower.focus_id==minion.id and minion.hp<minion.max_hp,"tower hits creep before hero")
	sim.combat.hit(sim,tower,minion,9999,2)
	sim.step()
	check(sim.waves.spawn(sim,0,0,0)==minion and minion.hp>0,"creep pool")
	sim.combat.hit(sim,sim.player,sim.structures[4],9999,2)
	check(sim.winner==0,"core ends game")

func test_bots():
	var sim := Match.new()
	check(sim.heroes.size()==6,"3v3")
	for i in 620:
		sim.step()
	for u in sim.heroes:
		if u!=sim.player:
			check(u.decisions.has("Lane") and u.decisions.has("Attack"),"lane and attack %s" % u.decisions)
	var bot := sim.heroes[1]
	bot.hp = 10
	sim.brain.decide(sim,bot,1)
	check(bot.state=="Retreat" and bot.path.size()>0,"retreat")
	bot.hp = bot.max_hp
	sim.heroes[3].pos = Field.HOME
	sim.brain.decide(sim,bot,1)
	check(bot.state=="Defend","defend")

func test_economy():
	var sim := Match.new(1,1,1,true)
	var u := sim.player
	var v := sim.add_hero(1,0,0)
	var gold := u.gold
	sim.combat.hit(sim,u,v,6000,2)
	check(u.gold>gold and u.level>1 and u.kills==1 and v.deaths==1,"kill rewards")
	for i in 221:
		sim.step()
	check(v.hp==v.max_hp and v.arrival>0,"respawn")
	u.gold = 9999
	for i in 12:
		u.inventory.clear()
		u.hp = 40
		u.mp = 2
		check(sim.economy.buy(u,i).begins_with("Purchased"),"buy %d"%i)
	check(u.hp==40 and u.mp==172,"mana vial")
	u.inventory = [0,1,2,3,4,5]
	check(sim.economy.buy(u,6)=="All slots full","slots")
