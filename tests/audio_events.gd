extends SceneTree

const Match = preload("res://sim/match.gd")
const Soundscape = preload("res://game/audio.gd")
var a
var director
var checks := 0
var failures := 0

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	checks += 1
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func consume(sim):
	director.update(sim)
	sim.events.clear()

func run():
	a = root.get_node("AudioManager")
	director = Soundscape.new(a)
	director.enter("menu",null)
	check(a.music.key=="menu" and a.ambience.key=="distance","menu")
	for h in Match.Roster.HEROES.size():
		for slot in 4:
			a.stop_all()
			var sim := Match.new(h,1,64,true)
			var u := sim.player
			u.level = 4
			var v := sim.add_hero(1,1,0)
			v.pos = u.pos+Vector2(25,-25)
			var id:String = Soundscape.CASTS[h][slot]
			var before:int = a.counts.get(id,0)
			check(sim.combat.cast(sim,u,slot),"cast "+id)
			sim.step()
			consume(sim)
			check(a.counts.get(id,0)==before+1,id)
			check(not sim.combat.cast(sim,u,slot),"blocked "+id)
			consume(sim)
			check(a.counts.get(id,0)==before+1,"duplicate "+id)
			await physics_frame
	a.stop_all()
	var fight := Match.new(0,1,100,true)
	director.enter("play",fight)
	consume(fight)
	check(a.music.key=="explore" and a.ambience.key=="ruins","home")
	for pair in [[Vector2(1024,1024),"river"],[Vector2(512,736),"wind"],[Vector2(224,980),"distance"]]:
		fight.player.pos = pair[0]
		for i in 28:
			fight.step()
			consume(fight)
		check(a.ambience.key==pair[1],pair[1])
	fight.direction = Vector2.UP
	for speed in [100,135]:
		fight.player.speed = speed
		for i in 15:
			fight.step()
			consume(fight)
	check(a.counts.has("walk") and a.counts.has("run"),"locomotion")
	fight.time = 241
	consume(fight)
	check(a.music.key=="boss" and a.counts.eclipse==1,"eclipse")
	var foe := fight.add_hero(1,1,0)
	foe.pos = fight.player.pos+Vector2(12,0)
	foe.crit = 1
	fight.combat.basic(fight,foe,fight.player)
	consume(fight)
	check(a.counts.has("critical") and a.counts.has("strike"),"melee")
	fight.combat.hit(fight,foe,fight.player,9999,2)
	consume(fight)
	check(a.music.key=="story" and a.counts.has("vanquish"),"death")
	fight.player.respawn = 0.01
	fight.step()
	consume(fight)
	check(a.counts.has("revive"),"rise")
	fight.economy.grant(fight,fight.player,25,200)
	consume(fight)
	check(a.counts.has("notice"),"level")
	fight.waves.fortify(fight)
	var tower = fight.structures[5]
	fight.player.pos = tower.pos-Vector2(64,0)
	fight.combat.basic(fight,tower,fight.player)
	fight.combat.hit(fight,fight.player,tower,9999,2)
	consume(fight)
	check(a.counts.has("siege") and a.counts.has("collapse"),"tower")
	for win in 2:
		fight.winner = win
		director.enter("result",fight)
		check(a.music.key==("victory" if win==0 else "defeat"),"result")
	a.stop_all()
	print("Gameplay audio: ",checks," checks, ",failures," failed")
	quit(1 if failures else 0)
