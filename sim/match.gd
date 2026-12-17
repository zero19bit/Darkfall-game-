extends RefCounted

const Field = preload("res://sim/battlefield.gd")
const Unit = preload("res://sim/unit.gd")
const Roster = preload("res://sim/roster.gd")
const STEP = 1.0/30.0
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

func nearby(_u:Unit):
	return units

func fx(type:String,at:Vector2,team:int,value:float):
	if events.size()<160:
		events.append([type,at,team,value])

func die(u:Unit,_killer:Unit):
	u.deaths += 1
	fx("death",u.pos,u.team,u.kind)
	if u.kind == Unit.CORE:
		winner = 1-u.team

func _init(choice:int=0, difficulty_index:int=1, seed_value:int=444):
	rng.seed = seed_value
	difficulty = difficulty_index
	player = add_hero(0,1,choice)

func add_hero(team:int,lane:int,choice:int) -> Unit:
	uid += 1
	var u := Unit.new()
	u.setup(uid,team,Unit.HERO,lane,field.point(lane,0.027,team),choice)
	units.append(u)
	heroes.append(u)
	return u

func navigate(dest:Vector2):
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
	combat.advance(self,dt)
	for u in units:
		u.previous = u.pos
		u.moving = false
		u.tick(dt)
	if player.hp<=0 or player.stun>0:
		return
	if attacking and player.basic_cd<=0:
		combat.basic(self,player,combat.target(self,player,player.reach,false,player.focus_id))
	if direction.length_squared() > 0.01:
		player.path.clear()
		move(player,direction,dt)
	else:
		walk_path(player,dt)
