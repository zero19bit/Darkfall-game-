extends RefCounted
const Unit = preload("res://sim/unit.gd")
const Field = preload("res://sim/battlefield.gd")
const PERIOD = 17.0
var next := 1.5
var count := 0
var pool: Array[Unit] = []
var reused := 0

func fortify(sim):
	for team in 2:
		build(sim,team,Unit.CORE,1,Field.base(team))
		for lane in 3:
			for tier in Field.TOWER_TIERS:
				build(sim,team,Unit.TOWER,lane,sim.field.point(lane,tier,team))

func build(sim,team:int,type:int,lane:int,at:Vector2):
	var u := Unit.new()
	sim.uid += 1
	u.setup(sim.uid,team,type,lane,at)
	u.max_hp = 2240 if type == Unit.TOWER else 3300
	u.hp = u.max_hp
	u.reach = 188 if type == Unit.TOWER else 158
	u.ad = 132 if type == Unit.TOWER else 98
	u.armor = 26
	u.ward = 26
	u.interval = 0.98
	sim.structures.append(u)
	sim.units.append(u)

func spawn(sim,team:int,lane:int,index:int) -> Unit:
	var u:Unit
	if pool.is_empty():
		u = Unit.new()
	else:
		u = pool.pop_back()
		reused += 1
	sim.uid += 1
	var ranged := index%3==2
	var pos:Vector2 = sim.field.point(lane,(80-index*15)/sim.field.lengths[lane],team)
	var right:Vector2 = pos.direction_to(sim.field.point(lane,0.1,team)).orthogonal()
	var offset:float = [-18.0,18.0,0.0][index%3]
	u.setup(sim.uid,team,Unit.RANGED if ranged else Unit.MELEE,lane,pos+right*offset)
	u.offset = offset
	var scale := 1.0 + minf(count,35)*0.042
	u.max_hp = (177 if ranged else 274)*scale
	u.hp = u.max_hp
	u.ad = (28 if ranged else 23)*scale
	u.interval = 1.07
	u.reach = 111 if ranged else 32
	u.speed = 82
	sim.units.append(u)
	return u

func update(sim):
	if sim.time<next:
		return
	next += PERIOD
	count += 1
	for team in 2:
		for lane in 3:
			for i in (6 if count>=14 else 3):
				spawn(sim,team,lane,i)

func control(sim,u:Unit,dt:float):
	u.think -= dt
	if u.think<=0:
		u.think = 0.12 + 0.01*(u.id%5)
		var tower := u.kind>=Unit.TOWER
		var v:Unit = sim.combat.target(sim,u,u.reach if tower else 139.0,false,u.focus_id)
		if v:
			u.focus_id = v.id
			if u.in_range(v,u.reach):
				sim.combat.basic(sim,u,v)
				u.heading = Vector2.ZERO
			else:
				u.heading = u.pos.direction_to(v.pos)
		elif not tower:
			u.focus_id = -1
			var progress:float = sim.field.progress(u.pos,u.lane,u.team)
			var target:Vector2 = sim.field.point(u.lane,progress+0.024,u.team)
			var tangent:Vector2 = sim.field.point(u.lane,progress,u.team).direction_to(target)
			u.heading = u.pos.direction_to(target+tangent.orthogonal()*u.offset)
		else:
			u.focus_id = -1
	if u.kind<Unit.TOWER:
		sim.move(u,u.heading,dt)
		# Keep clustered squads legible without running a physics body for every creep.
		if u.think>=0.12:
			var shift := Vector2.ZERO
			for v in sim.nearby(u):
				if v==u or v.hp<=0 or v.kind>=Unit.TOWER:
					continue
				var d:Vector2 = u.pos-v.pos
				var size := 22.0 if v.kind==Unit.HERO else 17.0
				if d.length_squared()<size*size:
					if d.is_zero_approx():
						d = Vector2.from_angle(u.id*2.4)
					shift += d.normalized()*(size-d.length())*0.42
			if not shift.is_zero_approx():
				u.pos = sim.field.slide(u.pos,shift.limit_length(4.0))
