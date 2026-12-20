extends RefCounted
const Unit = preload("res://sim/unit.gd")
const Field = preload("res://sim/battlefield.gd")
const LIMIT = 6
const LEVEL_CAP = 12
const ITEMS = [
	["Rift axe",330,"+23 attack",{"ad":23}],
	["Duelist",465,"+18 ATK, 15% crit",{"ad":18,"crit":0.15}],
	["Voidglass",320,"+36 magic",{"ap":36}],
	["Night orb",470,"+46 AP, 75 mana",{"ap":46,"max_mp":75}],
	["Iron hide",290,"+27 armor",{"armor":27}],
	["Ash mantle",310,"+29 resist",{"ward":29}],
	["Oak heart",400,"+235 health",{"max_hp":235}],
	["Xyra boots",255,"+19 speed",{"speed":19}],
	["Fang ring",380,"+25% atk rate",{"haste":1.25}],
	["Sun guard",560,"+180 HP, 19 DEF",{"max_hp":180,"armor":19,"ward":19}],
	["Ember vial",110,"Heal 240 HP",{"heal":240}],
	["Moon vial",75,"Gain 170 mana",{"restore":170}]
]
const BUILDS = [
	[0,4,7,9,8,6], [2,7,3,6,9,8], [0,7,1,8,9,6],
	[0,8,1,7,9,6], [2,3,7,9,6,5], [4,6,7,9,5,0],
	[2,7,3,9,6,5], [0,8,6,7,1,9], [2,8,3,7,9,6]
]
var income_tick := 1.0
var score := [0,0]
var feed := []
var kill_events := 0

static func cost(level:int) -> int:
	return 95+level*42

func grant(sim,u:Unit,gold:int,xp:int):
	u.gold += gold
	if u.level==LEVEL_CAP:
		return
	u.xp += xp
	while u.level<LEVEL_CAP and u.xp>=cost(u.level):
		u.xp -= cost(u.level)
		u.level += 1
		u.max_hp += 76
		u.max_mp += 18
		if u.hp>0:
			u.hp += 76
			u.mp += 18
		u.ad += 5.5
		u.ap += 6 if sim.Roster.HEROES[u.hero].ap>0 else 0
		u.armor += 2
		u.ward += 1.5
		sim.fx("level",u.pos,u.team,u.level,u.id)
		if u==sim.player:
			announce("Ultimate ready" if u.level==3 else "Level %d" % u.level,u.team,sim.time)

func announce(message:String,team:int,at:float):
	feed.append([message,team,at])
	if feed.size()>4:
		feed.pop_front()

func reward(sim,v:Unit,killer:Unit):
	if v.kind==Unit.HERO:
		v.respawn = 6.0+minf(15,1.25*v.level)
		v.stealth = 0
		v.shield = 0
		v.path.clear()
		v.state = "Respawn"
		score[killer.team] += 1
		kill_events += 1
		if killer.kind==Unit.HERO:
			killer.kills += 1
		var source:String = sim.Roster.HEROES[killer.hero].name if killer.kind==Unit.HERO else ("Guard" if killer.kind>=Unit.TOWER else "Minion")
		announce("%s slew %s" % [source,sim.Roster.HEROES[v.hero].name],killer.team,sim.time)
		if sim.time >= sim.ECLIPSE:
			for core in sim.structures:
				if core.kind==Unit.CORE and core.team==v.team and core.hp>0:
					sim.combat.hit(sim,killer,core,375,2)
					announce("Eclipse   -375 core HP",killer.team,sim.time)
	elif v.kind==Unit.TOWER:
		announce("%s tower fell" % Field.LANES[v.lane],killer.team,sim.time)
	for u in sim.heroes:
		if u.team==v.team:
			continue
		var credited:bool = u==killer or sim.time-v.contributors.get(u.id,-100.0)<7
		if v.kind>=Unit.TOWER:
			grant(sim,u,145,115)
		elif v.kind==Unit.HERO and credited:
			if u!=killer:
				u.assists += 1
			grant(sim,u,156 if u==killer else 76,145 if u==killer else 90)
		elif (u.hp>0 and u.in_range(v,302)) or credited:
			grant(sim,u,35 if u==killer else 17,44 if v.kind==Unit.HERO else 38)
	v.contributors.clear()

func buy(u:Unit,index:int) -> String:
	if index<0 or index>=ITEMS.size() or u.hp<=0:
		return "Unavailable"
	var data:Array = ITEMS[index]
	if u.gold<data[1]:
		return "Need %d more gold" % (data[1]-u.gold)
	if index==10:
		if u.hp>=u.max_hp:
			return "Health full"
		u.hp = minf(u.max_hp,u.hp+data[3].heal)
	elif index==11:
		if u.mp>=u.max_mp:
			return "Mana full"
		u.mp = minf(u.max_mp,u.mp+data[3].restore)
	else:
		if index in u.inventory:
			return "Already equipped"
		if u.inventory.size()>=LIMIT:
			return "All slots full"
		for stat in data[3]:
			var amount:float = data[3][stat]
			if stat=="haste":
				u.interval /= amount
				continue
			u.set(stat,u.get(stat)+amount)
			if stat=="max_hp":
				u.hp += amount
			elif stat=="max_mp":
				u.mp += amount
		u.inventory.append(index)
	u.gold -= data[1]
	return "Purchased "+data[0]

func tick(sim,dt:float):
	var income:bool = sim.time>=income_tick
	if income:
		if income_tick==sim.ECLIPSE:
			announce("Eclipse! Deaths damage your core",1,sim.time)
		income_tick += 1.0
	for u in sim.heroes:
		if income:
			grant(sim,u,5,3)
		if u.hp<=0:
			u.respawn = maxf(0,u.respawn-dt)
			if u.respawn==0:
				u.hp = u.max_hp
				u.mp = u.max_mp
				u.lane = u.home_lane
				u.pos = sim.field.point(u.lane,0.026,u.team)
				u.previous = u.pos
				u.arrival = 1.0
				u.focus_id = -1
				u.cooldowns.fill(0.0)
				u.stun = 0
				u.slow = 0
				u.hurt = 0
				u.cast_time = 0
				u.retreating = false
				u.think = 0
				u.state = "Lane"
				sim.fx("rise",u.pos,u.team,40)
			continue
		var home:bool = u.pos.distance_squared_to(Field.base(u.team))<19044 and sim.time-u.last_hit>2.5
		u.hp = minf(u.max_hp,u.hp+dt*(u.max_hp*0.19 if home else (5.0 if sim.time-u.last_hit>5 else 1.0)))
		u.mp = minf(u.max_mp,u.mp+dt*(u.max_mp*0.28 if home else 4.8))
		if income and (u!=sim.player or sim.auto_player) and not sim.isolated and u.purchase<LIMIT:
			if buy(u,BUILDS[u.hero][u.purchase]).begins_with("Purchased"):
				u.purchase += 1
