extends RefCounted
const Roster = preload("res://sim/roster.gd")
enum { HERO, MELEE, RANGED, TOWER, CORE }
var id:int
var team:int
var kind:int
var hero := -1
var lane:int
var pos:Vector2
var previous:Vector2
var facing := Vector2.RIGHT
var moving := false
var path := PackedVector2Array()
var hp := 0.0
var mp := 0.0
var max_hp := 0.0
var max_mp := 0.0
var ad := 0.0
var ap := 0.0
var armor := 0.0
var ward := 0.0
var speed := 0.0
var reach := 0.0
var interval := 0.0
var crit := 0.0
var basic_cd := 0.0
var shots := 0
var cooldowns := [0.0,0.0,0.0,0.0]
var cast_time := 0.0
var cast_slot := -1
var hurt := 0.0
var stun := 0.0
var slow := 0.0
var stealth := 0.0
var shield := 0.0
var guard := 0.0
var last_hit := -100.0
var last_dealt := -100.0
var focus_id := -1
var respawn := 0.0
var arrival := 0.0
var level := 1
var gold := 350
var xp := 0
var kills := 0
var deaths := 0
var assists := 0
var inventory := []
var contributors := {}
var offset := 0.0
var think := 0.0
var heading := Vector2.ZERO
var state := "Lane"
var home_lane:int
var retreating := false
var decisions := {}
var last_route := -10.0
var purchase := 0

func tick(dt:float):
	basic_cd = maxf(0,basic_cd-dt)
	hurt = maxf(0,hurt-dt)
	cast_time = maxf(0,cast_time-dt)
	stun = maxf(0,stun-dt)
	slow = maxf(0,slow-dt)
	if kind != HERO:
		return
	for i in 4:
		cooldowns[i] = maxf(0,cooldowns[i]-dt)
	guard = maxf(0,guard-dt)
	if guard == 0:
		shield = 0
	arrival = maxf(0,arrival-dt)
	stealth = maxf(0,stealth-dt)

func visible_to(enemy) -> bool:
	return hp>0 and team!=enemy.team and (stealth<=0 or (enemy.kind>=TOWER and pos.distance_squared_to(enemy.pos)<10816))

func radius() -> float:
	return 26.0 if kind == CORE else (16.0 if kind == TOWER else 0.0)

func in_range(other, reach_value:float) -> bool:
	var distance:float = reach_value + other.radius()
	return pos.distance_squared_to(other.pos) <= distance*distance

func setup(uid:int, side:int, type:int, track:int, at:Vector2, champion:int=-1):
	last_dealt = -100.0
	last_hit = -100.0
	moving = false
	cast_slot = -1
	id = uid
	team = side
	lane = track
	home_lane = track
	stun = 0
	slow = 0
	cast_time = 0
	basic_cd = 0
	hurt = 0
	deaths = 0
	focus_id = -1
	think = 0
	heading = Vector2.ZERO
	contributors.clear()
	kind = type
	hero = champion
	pos = at
	previous = at
	facing = Vector2(1,-1).normalized() * (1 if side == 0 else -1)
	if kind == HERO:
		var data:Dictionary = Roster.HEROES[hero]
		max_hp = data.hp
		max_mp = data.mp
		ad = data.ad
		ap = data.ap
		armor = data.armor
		ward = data.ward
		speed = data.speed
		reach = data.reach
		interval = data.interval
		crit = data.crit
	hp = max_hp
	mp = max_mp
	return self
