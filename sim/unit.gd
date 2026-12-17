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

func setup(uid:int, side:int, type:int, track:int, at:Vector2, champion:int=-1):
	id = uid
	team = side
	lane = track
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
