extends RefCounted
const Unit = preload("res://sim/unit.gd")
const Roster = preload("res://sim/roster.gd")
const PHYSICAL = 0
const MAGIC = 1
const PURE = 2

class Bolt:
	var source:Unit
	var target:Unit
	var source_id:int
	var target_id:int
	var team:int
	var pos:Vector2
	var damage:float
	var school:int
	var critical:bool
	var speed:float
	var frost:bool

var bolts: Array[Bolt] = []
var reserve: Array[Bolt] = []
var spells := []

# Strong focus preference for manual locks. Towers start on creeps, then hold aggro.
func target(sim,u:Unit,reach:float,spell:bool=false,preferred:int=-1) -> Unit:
	var best:Unit
	var high := -INF
	for v in sim.nearby(u):
		if not v.visible_to(u) or (spell and v.kind>=Unit.TOWER) or not u.in_range(v,reach):
			continue
		var score := -u.pos.distance_squared_to(v.pos)
		if v.id == preferred:
			return v
		if u.kind == Unit.HERO:
			if v.kind == Unit.HERO:
				score += 90000
			score -= 4200*v.hp/v.max_hp
		elif v.kind == Unit.MELEE or v.kind == Unit.RANGED:
			score += 65000
		if score > high:
			high = score
			best = v
	return best

func hit(sim, src:Unit, victim:Unit, raw:float, school:int, critical:bool=false):
	if victim.hp <= 0 or sim.winner >= 0 or src.team == victim.team:
		return
	var resist := victim.armor if school == PHYSICAL else victim.ward
	var amount := raw if school == PURE else raw*100.0/(100.0+resist)
	if victim.kind >= Unit.TOWER:
		amount *= 2.2 if sim.time>=sim.ECLIPSE and school!=PURE else 1.0
	if victim.hero==5 and victim.shield>0 and school!=PURE:
		amount *= .88
	if victim.shield > 0:
		var used := minf(amount,victim.shield)
		victim.shield -= used
		amount -= used
	victim.hurt = 0.13
	victim.last_hit = sim.time
	src.last_dealt = sim.time
	if src.kind == Unit.HERO:
		victim.contributors[src.id] = sim.time
		if src.hero == 0 and src.hp > 0 and src.hp < src.max_hp*0.5 and victim.kind<Unit.TOWER:
			src.hp += minf(victim.hp,amount)*0.22
	victim.hp = maxf(0,victim.hp-amount)
	sim.fx("crit" if critical else "hit",victim.pos,src.team,roundi(amount))
	if victim.hp <= 0:
		sim.die(victim,src)

func shoot(u:Unit,v:Unit,amount:float,school:int,crit:bool,frost:bool=false):
	var b:Bolt = Bolt.new() if reserve.is_empty() else reserve.pop_back()
	b.source = u
	b.target = v
	b.source_id = u.id
	b.target_id = v.id
	b.pos = u.pos
	b.team = u.team
	b.damage = amount
	b.school = school
	b.critical = crit
	b.speed = 365 if u.kind != Unit.TOWER else 305
	b.frost = frost
	bolts.append(b)

func basic(sim,u:Unit,v:Unit) -> bool:
	if not v or u.hp<=0 or u.stun>0 or u.basic_cd>0 or not v.visible_to(u) or not u.in_range(v,u.reach):
		return false
	u.facing = u.pos.direction_to(v.pos)
	u.basic_cd = u.interval
	u.cast_slot = -1
	u.cast_time = 0.24
	var crit:bool = v.kind<Unit.TOWER and u.crit>0 and sim.rng.randf()<u.crit
	var raw := u.ad * (1.8 if crit else 1.0)
	var school := PHYSICAL
	if u.hero == 1:
		u.mp = minf(u.max_mp,u.mp+9)
		raw += u.ap * 0.37
		school = MAGIC
	if u.hero == 2 and (u.stealth>0 or sim.time-u.last_dealt>4):
		raw += 42 + u.ad*0.48
	if u.hero==3 and u.pos.distance_to(v.pos)>140:
		raw *= 1.2
	if u.hero==4:
		mend(sim,u,weakest(sim,u),14+u.ap*.08)
	if u.hero==6 and v.slow>0:
		raw += 23+u.ap*.45
		school = MAGIC
	if u.hero==7:
		u.basic_cd *= .65+.35*u.hp/u.max_hp
	if u.hero==8:
		u.shots += 1
		if u.shots%3==0:
			shoot(u,v,raw*.72+u.ap*.23,MAGIC,false)
	u.stealth = 0
	if u.reach>90:
		shoot(u,v,raw,school,crit)
		sim.fx("launch",u.pos,u.team,u.kind)
	else:
		hit(sim,u,v,raw,school,crit)
		sim.fx("slash",u.pos+u.facing*21,u.team,23)
	return true

func area(sim,u:Unit,at:Vector2,radius:float,power:float,school:int,stun:float=0.0) -> int:
	var count := 0
	for v in sim.units:
		if v.team!=u.team and v.hp>0 and v.kind<Unit.TOWER and at.distance_squared_to(v.pos)<=radius*radius:
			v.stun = maxf(v.stun,stun)
			hit(sim,u,v,power,school)
			count += 1
	sim.fx("nova" if school==MAGIC else "quake",at,u.team,radius,u.hero)
	return count

func cast(sim,u:Unit,slot:int,aim:=Vector2.ZERO,preferred:int=-1) -> bool:
	if u.hp<=0 or u.stun>0 or slot<0 or slot>3 or u.kind!=Unit.HERO or sim.winner>=0:
		return false
	var skill:Array = Roster.HEROES[u.hero].skills[slot]
	if u.cooldowns[slot]>0 or u.mp<skill[2] or (slot==3 and u.level<3):
		return false
	var v:Unit = target(sim,u,skill[3],true,preferred)
	var free_cast := (slot==1 and u.hero!=1) or (u.hero==1 and slot==2) or (u.hero==4 and slot==3)
	if not v and not free_cast:
		return false
	if v and not free_cast:
		u.facing = u.pos.direction_to(v.pos)
	u.cooldowns[slot] = skill[1]
	u.mp -= skill[2]
	u.cast_time = 0.32
	u.cast_slot = slot
	var ambush:bool = u.stealth>0 or sim.time-u.last_dealt>4
	u.stealth = 0
	var rank := u.level * 6.0
	match u.hero:
		0:
			match slot:
				0:
					hit(sim,u,v,60+rank+u.ad*1.32,PHYSICAL)
					area(sim,u,v.pos,52,u.ad*0.54,PHYSICAL)
				1:
					u.shield = 65+u.max_hp*0.15+rank
					u.guard = 4
					sim.fx("shield",u.pos,u.team,32)
				2: area(sim,u,u.pos,109,88+u.ad*0.6+rank,PHYSICAL,0.9)
				3:
					var n := area(sim,u,u.pos,130,172+u.ad*1.65+rank,PHYSICAL,0.45)
					u.hp = minf(u.max_hp,u.hp+minf(n,4)*62)
		1:
			match slot:
				0: shoot(u,v,90+u.ap*1.1+rank,MAGIC,false,true)
				1: area(sim,u,v.pos,76,92+u.ap*0.82+rank,MAGIC,1.1)
				2:
					var dir:Vector2 = u.facing if aim.length_squared()<0.05 else aim.normalized()
					blink(sim,u,dir*126)
				3:
					spells.append({"unit":u,"at":v.pos,"left":6,"delay":0.0,"power":46+u.ap*0.41+rank*0.4})
		2:
			match slot:
				0:
					blink(sim,u,(v.pos-u.pos)*0.88)
					hit(sim,u,v,54+rank+u.ad*(1.63 if ambush else 1.0),PURE)
				1:
					u.stealth = 3.0
					sim.fx("smoke",u.pos,u.team,38)
				2:
					spells.append({"unit":u,"victim":v,"id":v.id,"left":3,"delay":0.0,"power":22+u.ad*0.63+rank*0.3})
				3: hit(sim,u,v,80+rank+u.ad*1.4+(v.max_hp-v.hp)*0.32,PURE)
		3:
			match slot:
				0:
					var volley := [v]
					for other in sim.units:
						if volley.size()<3 and other!=v and other.kind<Unit.TOWER and other.visible_to(u) and u.in_range(other,215):
							volley.append(other)
					for foe in volley:
						shoot(u,foe,53+rank+u.ad*.97,PHYSICAL,false)
				1:
					var threat := target(sim,u,278,true,preferred)
					var away := threat.pos.direction_to(u.pos) if threat else -u.facing
					blink(sim,u,away*93)
					u.basic_cd = 0
				2:
					push(sim,v,u.facing*83)
					hit(sim,u,v,46+rank+u.ad,PHYSICAL)
				3:
					var end := u.pos+u.facing*295
					trace(sim,u,u.pos,end)
					for foe in foes(sim,u,u.pos,315):
						if Geometry2D.get_closest_point_to_segment(foe.pos,u.pos,end).distance_to(foe.pos)<26:
							hit(sim,u,foe,139+u.ad*1.65+rank,PHYSICAL)
		4:
			match slot:
				0:
					hit(sim,u,v,80+rank+u.ap*.94,MAGIC)
					trace(sim,u,u.pos,v.pos)
					mend(sim,u,weakest(sim,u),45+u.ap*.3)
				1,3:
					for ally in sim.heroes:
						if ally.team!=u.team or ally.hp<=0 or (slot==1 and not u.in_range(ally,182)):
							continue
						if slot==1:
							ally.slow = 0
							ally.stun = 0
						mend(sim,u,ally,(92 if slot==1 else 209)+rank+u.ap*.72)
				2:
					v.stun = 1.0
					hit(sim,u,v,58+rank+u.ap*.51,MAGIC)
					ward(sim,weakest(sim,u),97+u.ap*.58)
		5:
			match slot:
				0:
					trace(sim,u,u.pos,v.pos)
					push(sim,v,v.pos.direction_to(u.pos)*maxf(0,v.pos.distance_to(u.pos)-32))
					v.stun = .45
					hit(sim,u,v,53+rank+u.ad,PHYSICAL)
				1:
					for ally in sim.heroes:
						if ally.team==u.team and ally.hp>0 and u.in_range(ally,145):
							ward(sim,ally,61+u.max_hp*.12)
				2:
					blink(sim,u,(v.pos-u.pos)*.85)
					push(sim,v,u.facing*65)
					v.stun = .68
					hit(sim,u,v,74+rank+u.ad*.9,PHYSICAL)
				3:
					for foe in foes(sim,u,u.pos,144):
						push(sim,foe,(u.pos-foe.pos)*.7)
						foe.stun = 1.36
						hit(sim,u,foe,93+rank+u.max_hp*.11,PHYSICAL)
					sim.fx("quake",u.pos,u.team,144)
		6:
			match slot:
				0,1:
					var at := v.pos if slot==0 else u.pos
					var radius := 67 if slot==0 else 121
					for foe in foes(sim,u,at,radius):
						foe.slow = 2.6
					if slot==1:
						ward(sim,u,115+rank+u.ap*.72)
					area(sim,u,at,radius,(74 if slot==0 else 27)+rank+u.ap*.63,MAGIC)
				2:
					var power := (62+rank+u.ap*.86)*(1.78 if v.slow>0 else 1.0)
					trace(sim,u,u.pos,v.pos)
					hit(sim,u,v,power,MAGIC)
					v.slow = 0
				3: delayed(sim,u,v.pos,115,.62,183+rank+u.ap*1.27,1.58)
		7:
			match slot:
				0:
					for foe in foes(sim,u,u.pos,83):
						if u.facing.dot(u.pos.direction_to(foe.pos))>=-.05:
							hit(sim,u,foe,39+rank+u.ad*1.07,PHYSICAL)
							mend(sim,u,u,25+u.ad*.19)
					sim.fx("slash",u.pos+u.facing*30,u.team,49)
				1:
					u.hp *= .92
					ward(sim,u,62+u.max_hp*.22)
				2:
					trace(sim,u,u.pos,v.pos+u.facing*35)
					blink(sim,u,v.pos-u.pos+u.facing*35)
					u.basic_cd = 0
					hit(sim,u,v,56+rank+u.ad,PHYSICAL)
				3:
					hit(sim,u,v,82+u.ad*1.41+minf(295,(u.max_hp-u.hp)*.22),PURE)
					sim.fx("slash",v.pos,u.team,56)
		8:
			match slot:
				0:
					var last := u.pos
					var chain := [v]
					for i in 3:
						var cur:Unit = chain.back()
						trace(sim,u,last,cur.pos)
						last = cur.pos
						hit(sim,u,cur,(80+rank+u.ap)*pow(.78,i),MAGIC)
						var options := foes(sim,u,last,114)
						for prev in chain:
							options.erase(prev)
						if options.is_empty():
							break
						chain.append(options[0])
				1:
					u.stealth = 1.6
					for foe in foes(sim,u,u.pos,99):
						foe.slow = 2.1
					sim.fx("smoke",u.pos,u.team,99)
				2: delayed(sim,u,v.pos,71,.46,102+rank+u.ap*.89,1.04)
				3:
					for i in 3:
						delayed(sim,u,v.pos+u.facing*(i-1)*48,83,.26+i*.37,78+rank*.48+u.ap*.6,.12)
	sim.fx("cast",u.pos,u.team,slot,u.hero)
	return true

func weakest(sim,u:Unit) -> Unit:
	var result := u
	for ally in sim.heroes:
		if ally.hp>0 and ally.team==u.team and u.in_range(ally,215) and ally.hp/ally.max_hp<result.hp/result.max_hp:
			result = ally
	return result

func mend(sim,u:Unit,ally:Unit,amount:float):
	var actual := minf(ally.max_hp-ally.hp,amount)
	if actual>0 and ally.hp>0:
		ally.hp += actual
		sim.fx("heal",ally.pos,u.team,actual)

func ward(sim,ally:Unit,strength:float):
	ally.guard = 4
	ally.shield = maxf(strength,ally.shield)
	sim.fx("shield",ally.pos,ally.team,29)

func foes(sim,u:Unit,at:Vector2,radius:float) -> Array[Unit]:
	var result:Array[Unit] = []
	for foe in sim.units:
		if foe.team!=u.team and foe.hp>0 and foe.kind<Unit.TOWER and at.distance_squared_to(foe.pos)<=radius*radius:
			result.append(foe)
	return result

func trace(sim,u:Unit,start:Vector2,end:Vector2):
	if sim.events.size()<160:
		sim.events.append(["beam",start,u.team,0,0.0,u.hero,end])

func delayed(sim,u:Unit,at:Vector2,radius:int,delay:float,power:float,stun:float):
	spells.append({"unit":u,"at":at,"radius":radius,"power":power,"delay":delay,"stun":stun,"left":1})

func push(sim,u:Unit,delta:Vector2):
	var from := u.pos
	for i in range(1,13):
		var point := from+delta*i/12.0
		if not sim.field.walkable(point):
			break
		u.pos = point
	u.path.clear()

func blink(sim,u:Unit,delta:Vector2):
	var old := u.pos
	for i in range(12,0,-1):
		var p := old+delta*i/12.0
		if sim.field.walkable(p):
			u.pos = p
			break
	u.path.clear()
	sim.fx("smoke",old,u.team,26)
	sim.fx("smoke",u.pos,u.team,26)

func advance(sim,dt:float):
	for i in range(bolts.size()-1,-1,-1):
		var b:Bolt = bolts[i]
		if b.source.id==b.source_id and b.target.id==b.target_id and b.target.hp>0:
			b.pos = b.pos.move_toward(b.target.pos,b.speed*dt)
			if b.pos.distance_squared_to(b.target.pos)>12:
				continue
			hit(sim,b.source,b.target,b.damage,b.school,b.critical)
			if b.frost:
				b.target.slow = 2.3
		bolts.remove_at(i)
		b.source = null
		b.target = null
		reserve.append(b)
	for i in range(spells.size()-1,-1,-1):
		var s:Dictionary = spells[i]
		s.delay -= dt
		if s.delay>0:
			continue
		if s.has("radius"):
			area(sim,s.unit,s.at,s.radius,s.power,MAGIC,s.stun)
		elif s.has("victim"):
			if s.victim.id==s.id and s.victim.hp>0 and s.unit.hp>0 and s.unit.in_range(s.victim,126):
				hit(sim,s.unit,s.victim,s.power,PHYSICAL)
				sim.fx("slash",s.victim.pos,s.unit.team,34)
			s.delay = 0.15
		else:
			area(sim,s.unit,s.at,105,s.power,MAGIC)
			s.delay = 0.5
		s.left -= 1
		if s.left==0:
			spells.remove_at(i)
