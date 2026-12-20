extends RefCounted
# Interpret simulation events in the presentation layer before View consumes them.
const Unit = preload("res://sim/unit.gd")
const Field = preload("res://sim/battlefield.gd")
const CASTS = [
	["cleave","aegis","gravity","sunder"],
	["release","glyph","distortion","charge"],
	["dash","vanish","rend","execute"],
	["briar","backstep","pin","sunlance"],
	["glimmer","sanctuary","thread","daybreak"],
	["anchor","rampart","ram","undertow"],
	["rime","iceveil","shatter","whiteout"],
	["reap","bloodprice","crosscut","redvow"],
	["arcspark","smokebomb","tripmine","barrage"]
]
var mixer
var eclipse := false
var stride := 0.0
var last_tick := -1
var zone := ""
var candidate := ""
var since := 0.0
var inspect_at := 0.0

func _init(manager):
	mixer = manager

func enter(mode:String,sim):
	mixer.set_paused(sim!=null and mode not in ["play","result"])
	if mode=="menu":
		mixer.silence_world()
		mixer.music.request("menu",mixer.samples)
		mixer.ambience.request("distance",mixer.samples)
	elif mode=="play" and sim.frame==0:
		eclipse = false
		last_tick = -1
		stride = 0
		zone = ""
		candidate = ""
		inspect_at = 0
		mixer.music.request("explore",mixer.samples)
		mixer.ambience.request("ruins",mixer.samples)
		mixer.play("arrival","SFX",-7)
	elif mode=="result":
		mixer.music.request("victory" if sim.winner==0 else "defeat",mixer.samples)
		mixer.ambience.request("",mixer.samples)

func environment(sim):
	var p:Vector2 = sim.player.pos
	if minf(p.distance_to(Field.HOME),p.distance_to(Field.base(1)))<235:
		return "ruins"
	if absf(p.x-p.y)<110:
		return "river"
	return "wind" if Field.distance(p,sim.field.lanes)>82 else "distance"

func update(sim):
	var u = sim.player
	if sim.frame!=last_tick:
		var ticks := clampi(sim.frame-last_tick,1,6)
		last_tick = sim.frame
		if u.hp>0 and u.moving and u.stun<=0:
			stride += minf(u.pos.distance_to(u.previous),7.0)*ticks
			if stride>=34:
				stride = fmod(stride,34)
				mixer.spatial("run" if u.speed>=110 else "walk",u.pos,-11,0.18)
		else:
			stride = 0
	if sim.time>=inspect_at:
		inspect_at = sim.time+.13
		var here:String = environment(sim)
		if here!=candidate:
			candidate = here
			since = sim.time
		if zone=="" or sim.time-since>.36:
			zone = here
			mixer.ambience.request(zone,mixer.samples)
	if sim.time>=sim.ECLIPSE and not eclipse:
		eclipse = true
		mixer.play("eclipse","SFX",-4)
	var cue := "mystery" if zone in ["wind","river"] else "explore"
	if eclipse:
		cue = "boss"
	if u.hp<=0:
		cue = "story"
	mixer.music.request(cue,mixer.samples)
	for e in sim.events:
		var pos:Vector2 = e[1]
		if e[0]=="death" and e[3]>=Unit.TOWER:
			mixer.play("collapse","SFX",-7)
			continue
		if pos.distance_squared_to(u.pos)>146689:
			continue
		match e[0]:
			"hit": mixer.spatial("impact",pos,-13,.135)
			"crit": mixer.spatial("critical",pos,-4,.11)
			"slash": mixer.spatial("strike",pos,-11,.125)
			"launch": mixer.spatial("siege" if e[3]>=Unit.TOWER else "energy",pos,-9 if e[3]>=Unit.TOWER else -15,.16)
			"nova": mixer.spatial("explosion",pos,-12,.32)
			"cast": mixer.spatial(CASTS[e[5]][int(e[3])],pos,-3,.07,true)
			"level":
				if e[5]==u.id:
					mixer.play("notice")
			"rise": mixer.spatial("revive",pos,-5,.3,true)
			"death":
				if e[3]==Unit.HERO:
					mixer.spatial("vanquish",pos,-5,.25,true)
