extends RefCounted

const Field = preload("res://sim/battlefield.gd")
const Unit = preload("res://sim/unit.gd")
const Roster = preload("res://sim/roster.gd")
const STEP = 1.0/30.0
const ECLIPSE = 240
var field := Field.new()
var units: Array[Unit] = []
var heroes: Array[Unit] = []
var player:Unit
var uid := 0
var time := 0.0
var difficulty:int
var direction := Vector2.ZERO
var rng := RandomNumberGenerator.new()
const Combat = preload("res://sim/combat.gd")
var combat := Combat.new()
var attacking := false
var events := []
var winner := -1

const Waves = preload("res://sim/waves.gd")
var waves := Waves.new()
var structures: Array[Unit] = []
var isolated := false
var buckets := []
var frame := 0
const Brain = preload("res://sim/brain.gd")
var brain := Brain.new()
var auto_player := false
var team_size := 3
const Economy = preload("res://sim/economy.gd")
var economy := Economy.new()

func nearby(u:Unit):
	if isolated or frame==0:
		return units
	return buckets[int(u.pos.y/320)*7+int(u.pos.x/320)]

func index_units():
	for bucket in buckets:
		bucket.clear()
	for u in units:
		if u.hp<=0:
			continue
		var x := int(u.pos.x/320)
		var y := int(u.pos.y/320)
		for j in range(maxi(0,y-1),mini(7,y+2)):
			for i in range(maxi(0,x-1),mini(7,x+2)):
				buckets[j*7+i].append(u)

func fx(type:String,at:Vector2,team:int,value:float,actor:int=-1):
	if events.size()<160:
		events.append([type,at,team,value,0.0,actor])

func die(u:Unit,killer:Unit):
	economy.reward(self,u,killer)
	u.deaths += 1
	if events.size()<160:
		events.append(["death",u.pos,u.team,u.kind,0.0,maxi(0,u.hero)])
	if u.kind == Unit.CORE:
		winner = 1-u.team

func _init(choice:int=0, difficulty_index:int=1, seed_value:int=444, empty:bool=false, size:int=3):
	team_size = clampi(size,3,5)
	isolated = empty
	for i in 49:
		buckets.append([])
	rng.seed = seed_value
	difficulty = difficulty_index
	player = add_hero(0,1,choice)
	if not isolated:
		waves.fortify(self)
		var tracks := [[1,0,2,0,2],[0,1,2,2,0]]
		var pool := range(Roster.HEROES.size())
		pool.erase(choice)
		var draft := RandomNumberGenerator.new()
		draft.seed = seed_value
		for side in 2:
			for i in range(1 if side==0 else 0,team_size):
				if pool.is_empty():
					pool.append(choice)
				var pick:int = pool.pop_at(draft.randi_range(0,pool.size()-1))
				var bot := add_hero(side,tracks[side][i],pick)
				if i>=3:
					bot.pos = field.point(bot.lane,0.014,side)
					bot.previous = bot.pos

func add_hero(team:int,lane:int,choice:int) -> Unit:
	uid += 1
	var u := Unit.new()
	u.setup(uid,team,Unit.HERO,lane,field.point(lane,0.027,team),choice)
	units.append(u)
	heroes.append(u)
	return u

func order_attack():
	if player.hp<=0 or player.stun>0:
		return
	# Retain a lock but prefer a foe already in reach before starting a new chase.
	var v:Unit
	if player.focus_id>=0:
		for unit in units:
			if unit.id==player.focus_id and unit.visible_to(player) and player.in_range(unit,320):
				v = unit
				break
	if not v:
		v = combat.target(self,player,player.reach)
	if not v and direction.is_zero_approx():
		v = combat.target(self,player,285)
	if v:
		player.focus_id = v.id
		if not player.in_range(v,player.reach):
			if direction.is_zero_approx() and (player.path.is_empty() or player.path[-1].distance_to(v.pos)>22):
				player.path = field.route(player.pos,v.pos)
			elif not direction.is_zero_approx() and attacking:
				combat.basic(self,player,combat.target(self,player,player.reach))
		else:
			player.path.clear()
			combat.basic(self,player,v)

func navigate(dest:Vector2):
	player.focus_id = -1
	player.path = field.route(player.pos,dest)

func move(u:Unit, heading:Vector2, dt:float):
	if heading.length_squared() < 0.002:
		return
	u.facing = heading.normalized()
	var factor := (0.55 if u.slow>0 else 1.0)*(1.42 if u.stealth>0 else 1.0)
	u.pos = field.slide(u.pos,heading.limit_length()*u.speed*factor*dt)
	u.moving = u.previous != u.pos

func walk_path(u:Unit,dt:float):
	while u.path.size() and u.pos.distance_squared_to(u.path[0]) < 25:
		u.path.remove_at(0)
	if u.path.size():
		move(u,u.pos.direction_to(u.path[0]),dt)

func step(dt:float=STEP):
	if winner>=0:
		return
	time += dt
	frame += 1
	economy.tick(self,dt)
	if not isolated:
		waves.update(self)
		if frame%3==1:
			index_units()
	combat.advance(self,dt)
	for u in units:
		u.previous = u.pos
		u.moving = false
		if u.hp<=0:
			if u.kind==Unit.HERO:
				u.state = "Respawn"
			continue
		u.tick(dt)
		if not isolated and u.kind==Unit.HERO and (u!=player or auto_player):
			brain.update(self,u,dt)
		if u.kind!=Unit.HERO and u.stun<=0:
			waves.control(self,u,dt)
	for i in range(units.size()-1,-1,-1):
		var u := units[i]
		if u.hp<=0 and u.kind in [Unit.MELEE,Unit.RANGED]:
			units.remove_at(i)
			waves.pool.append(u)
	if auto_player or player.hp<=0 or player.stun>0:
		return
	if attacking and frame%5==1:
		order_attack()
	if not attacking and player.focus_id>=0:
		var found := false
		for v in units:
			if v.id==player.focus_id and v.visible_to(player) and player.in_range(v,320):
				found = true
				if player.in_range(v,player.reach):
					player.path.clear()
					combat.basic(self,player,v)
				elif frame%9==0:
					player.path = field.route(player.pos,v.pos)
				break
		if not found:
			player.focus_id = -1
	if direction.length_squared() > 0.01:
		player.path.clear()
		if not attacking:
			player.focus_id = -1
		move(player,direction,dt)
	else:
		walk_path(player,dt)
