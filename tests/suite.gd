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
	for choice in Match.Roster.HEROES.size():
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
	test_champions()
	test_waves()
	test_bots()
	test_economy()
	test_edge_cases()
	print("Suite: %d checks, %d failed" % [checks,failures])
	quit(1 if failures else 0)

func test_champions():
	for h in range(3,9):
		var full := Match.new(h)
		var seen := []
		for hero in full.heroes:
			check(hero.hero not in seen,"unique draft")
			seen.append(hero.hero)
		for slot in 4:
			var sim := Match.new(h,1,99,true)
			var u := sim.player
			u.pos = Field.CENTER
			u.hp *= .56
			var v := sim.add_hero(1,1,0)
			var other := sim.add_hero(1,2,0)
			var ally := sim.add_hero(0,0,0)
			v.pos = u.pos+Vector2(54,0)
			other.pos = u.pos+Vector2(70,0)
			ally.pos = u.pos+Vector2(0,30)
			ally.hp = 110
			ally.slow = 1
			if h==4 and slot==3:
				ally.pos = Field.HOME
			if h==6 and slot==2:
				v.slow = 2
			if slot==3:
				check(not sim.combat.cast(sim,u,slot),"locked ultimate")
			u.level = 4
			var hp := u.hp
			var key := "%d/%d" % [h,slot]
			check(sim.combat.cast(sim,u,slot,Vector2.ZERO,v.id),"cast "+key)
			check(u.mp<u.max_mp and u.cooldowns[slot]>0,"cost "+key)
			if (h==8 and slot>=2) or (h==6 and slot==3):
				check(v.hp==v.max_hp and not sim.combat.spells.is_empty(),"telegraph "+key)
			for j in 40:
				sim.combat.advance(sim,Match.STEP)
			if slot!=1 and not (h==4 and slot==3):
				check(v.hp<v.max_hp,"damage "+key)
			match h*4+slot:
				12,15,32: check(other.hp<other.max_hp,"multi "+key)
				13: check(u.pos.x<Field.CENTER.x,"backstep")
				14,22: check(v.pos.x>Field.CENTER.x+60,"knockback")
				16,19: check(ally.hp>110,"ally heal")
				17: check(ally.slow==0 and ally.hp>110,"cleanse")
				18: check(ally.shield>0 and v.stun>0,"thread")
				20,23: check(v.pos.x<Field.CENTER.x+40 and v.stun>0,"pull")
				21: check(ally.shield>0 and u.shield>0,"team shield")
				24,25: check(v.slow>0,"chill")
				26: check(v.slow==0,"shatter")
				27,34,35: check(v.stun>0 and sim.combat.spells.is_empty(),"delayed hit")
				28: check(u.hp>hp,"leech")
				29: check(u.hp<hp and u.shield>0,"blood trade")
				30: check(u.pos.x>v.pos.x,"dash through")
				31: check(v.max_hp-v.hp>u.ad*2,"wounded strike")
				33: check(u.stealth>0 and v.slow>0,"escape")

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

func test_edge_cases():
	var expanded := Match.new(0,1,45,false,5)
	for i in 120:
		expanded.step()
	check(expanded.heroes.size()==10 and expanded.heroes[5].team==1,"5v5 roster")
	var sim := Match.new(0,1,4,true)
	var u := sim.player
	var v := sim.add_hero(1,0,0)
	v.pos = u.pos+Vector2.RIGHT*36
	u.crit = 1
	sim.order_attack()
	var expected := u.ad*1.8*100.0/(100.0+v.armor)
	check(absf(v.max_hp-v.hp-expected)<0.01,"critical and armor")
	var hp := v.hp
	sim.combat.hit(sim,u,v,100,1)
	check(absf(hp-v.hp-10000.0/(100+v.ward))<0.01,"magic resistance")
	sim.combat.hit(sim,u,u,5000,2)
	check(u.hp==u.max_hp,"friendly fire")
	u.hp = 50
	sim.combat.hit(sim,u,v,50,2)
	check(is_equal_approx(u.hp,61),"fighter passive")
	sim.combat.cast(sim,u,1)
	sim.combat.hit(sim,v,u,100,2)
	check(is_equal_approx(u.hp,61) and u.shield>0,"shield absorbs")
	u.mp = 0
	check(not sim.combat.cast(sim,u,0),"no mana")
	var mage := sim.add_hero(0,0,1)
	mage.pos = u.pos
	mage.mp = 0
	sim.combat.basic(sim,mage,v)
	check(mage.mp==9 and sim.combat.bolts.size()==1,"mage mana and projectile")
	sim.combat.advance(sim,1.0)
	check(sim.combat.bolts.is_empty() and sim.combat.reserve.size()==1,"projectile released")
	sim.combat.shoot(mage,v,10,1,false)
	check(sim.combat.reserve.is_empty(),"projectile reused")
	sim.combat.hit(sim,u,v,2000,2)
	check(mage.assists==1,"assist credit")
	var siege := Match.new(2,1,72)
	var core := siege.structures[0]
	siege.time = Match.ECLIPSE
	siege.combat.hit(siege,siege.heroes[3],siege.player,2000,2)
	check(core.hp==core.max_hp-375,"eclipse")
	siege.combat.hit(siege,siege.heroes[3],core,8888,2)
	var before := siege.time
	siege.step()
	check(siege.winner==1 and siege.time==before,"defeat stops time")
