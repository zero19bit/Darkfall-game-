extends RefCounted
const Unit = preload("res://sim/unit.gd")
const Field = preload("res://sim/battlefield.gd")
# Difficulty changes the reaction time, risk tolerance and skill usage, never stats.
const REACTION = [0.49,0.26,0.15]
const FLEE = [0.17,0.24,0.29]
const CAST_CHANCE = [0.39,0.77,0.99]

func update(sim,u:Unit,dt:float):
	if u.hp<=0:
		u.state = "Respawn"
		return
	if u.stun>0:
		return
	u.think -= dt
	if u.think<=0:
		var skill:int = sim.difficulty if u.team==1 else 1
		u.think = REACTION[skill]+sim.rng.randf_range(0.0,0.04)
		decide(sim,u,skill)
		u.decisions[u.state] = u.decisions.get(u.state,0)+1
	if u.path.size():
		sim.walk_path(u,dt)
	else:
		sim.move(u,u.heading,dt)

func steer(sim,u:Unit,p:Vector2,state:String):
	if state!=u.state:
		u.path.clear()
	u.state = state
	var distance := u.pos.distance_to(p)
	if distance<15:
		u.path.clear()
		u.heading = Vector2.ZERO
		return
	u.heading = u.pos.direction_to(p)
	if distance>140 or not sim.field.walkable(u.pos+u.heading*28):
		if u.path.is_empty() or sim.time-u.last_route>1.45:
			u.path = sim.field.route(u.pos,p)
			u.last_route = sim.time
	else:
		u.path.clear()

func decide(sim,u:Unit,skill:int):
	var hp := u.hp/u.max_hp
	var mana := u.mp/u.max_mp
	var base := Field.base(u.team)
	var friends := 0
	var enemies := 0
	var screen := false
	var threat:Unit
	var own_tower:Unit
	var breach:Unit
	var backup:Unit
	var enemy_core:Unit
	var open_lane := true
	var rally := 0.0
	for obj in sim.structures:
		if obj.hp<=0:
			continue
		if obj.team==u.team and obj.lane==u.lane and obj.kind==Unit.TOWER:
			own_tower = obj
		if obj.team!=u.team:
			if obj.kind==Unit.CORE:
				enemy_core = obj
			elif obj.lane==u.lane:
				open_lane = false
			if u.in_range(obj,obj.reach+44-obj.radius()):
				threat = obj
	for ally in sim.heroes:
		if ally.hp>0 and ally.team==u.team and ally!=u:
			if ally.in_range(u,254):
				friends += 1
			if ally.hp>ally.max_hp*0.35 and ally.pos.distance_to(Field.base(1-u.team))<680:
				backup = ally
	for other in sim.units:
		if other.hp<=0 or other.kind>=Unit.TOWER:
			continue
		if other.team==u.team:
			if other.kind!=Unit.HERO and other.lane==u.lane and other.in_range(u,252):
				rally = maxf(rally,sim.field.progress(other.pos,u.lane,u.team))
				if threat and other.pos.distance_to(threat.pos)<threat.reach-7:
					screen = true
		elif other.visible_to(u):
			if other.kind==Unit.HERO and other.in_range(u,240):
				enemies += 1
			if other.pos.distance_squared_to(base)<94864:
				breach = other
	var low:bool = hp<FLEE[skill] or (mana<0.07 and hp<0.46) or (hp<0.47 and enemies>friends+1)
	if low and not (breach and hp>0.16):
		u.retreating = true
	if hp>0.91 and mana>0.55:
		u.retreating = false
	if u.retreating:
		if enemies>0:
			var slot := 2 if u.hero==1 else 1
			sim.combat.cast(sim,u,slot,u.pos.direction_to(base))
		steer(sim,u,base,"Retreat")
		return
	if u.hero==4:
		for ally in sim.heroes:
			if ally.team==u.team and ally.hp>0 and ally.hp<ally.max_hp*.45:
				if not (u.in_range(ally,182) and sim.combat.cast(sim,u,1)):
					sim.combat.cast(sim,u,3)
				break
	var v:Unit = sim.combat.target(sim,u,270)
	if breach and u.pos.distance_to(base)>300:
		steer(sim,u,base,"Defend")
		return
	if breach:
		v = breach
	var t:float = sim.field.progress(u.pos,u.lane,u.team)
	var defending:bool = breach!=null or (own_tower and v and v.in_range(own_tower,190))
	var lone:bool = threat and not screen and friends==0
	var overrun:bool = enemies>friends+1 and hp<0.78
	if (lone and threat.hp>u.ad*2.6) or (overrun and not defending):
		if threat and threat.focus_id==u.id and u.hero!=1:
			sim.combat.cast(sim,u,1)
		var fallback:Vector2 = sim.field.point(u.lane,maxf(0,t-0.05),u.team)
		steer(sim,u,fallback,"Regroup")
		return
	if v and v.kind>=Unit.TOWER and not screen and friends==0 and v.hp>u.ad*2.6:
		steer(sim,u,sim.field.point(u.lane,maxf(0,t-0.016),u.team),"Regroup")
		return
	if v:
		u.state = "Defend" if defending else "Attack"
		u.path.clear()
		u.heading = Vector2.ZERO
		var distance := u.pos.distance_to(v.pos)
		if v.kind<Unit.TOWER and sim.rng.randf()<CAST_CHANCE[skill]:
			if v.kind==Unit.HERO and hp<0.65 and u.hero!=1 and u.cooldowns[1]==0:
				if sim.combat.cast(sim,u,1):
					return
			if u.hero==1 and v.kind==Unit.HERO and distance<68:
				sim.combat.cast(sim,u,2,v.pos.direction_to(u.pos))
			var priority := [3,0,1,2] if u.hero==1 else [3,0,2]
			for slot in priority:
				if slot==3 and (u.hero==4 or v.kind!=Unit.HERO or (u.hero==2 and v.hp>v.max_hp*0.56) or (u.hero==7 and hp>.69)):
					continue
				if v.kind!=Unit.HERO and (mana<0.48 or slot!=0):
					continue
				if sim.combat.cast(sim,u,slot,u.pos.direction_to(v.pos),v.id):
					break
		if v.hp<=0:
			return
		if u.in_range(v,u.reach):
			sim.combat.basic(sim,u,v)
			if u.hero==1 and v.kind==Unit.HERO and distance<89 and not defending:
				u.heading = v.pos.direction_to(u.pos)
		else:
			steer(sim,u,v.pos,u.state)
		return
	if open_lane and backup and t>0.5 and enemy_core and u.pos.distance_to(enemy_core.pos)>380 and backup.lane!=u.lane:
		u.lane = backup.lane
		steer(sim,u,backup.pos,"Regroup")
		return
	if rally>t+0.043:
		steer(sim,u,sim.field.point(u.lane,rally,u.team),"Regroup")
		return
	steer(sim,u,sim.field.point(u.lane,t+0.036,u.team),"Lane")
