extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var a = root.get_node("AudioManager")
	for bus in a.BUSES:
		assert(AudioServer.get_bus_index(bus)>=0,bus)
	assert(AudioServer.get_bus_effect(0,1) is AudioEffectHardLimiter)
	assert(AudioServer.get_bus_effect(0,0).volume_db==4.5)
	assert(a.samples.size()==82)
	for key in a.samples:
		var clip:AudioStream=a.samples[key]
		assert(clip.get_length()>.06,key)
		if clip is AudioStreamOggVorbis:
			assert(clip.loop==a.BANK[key][1],key)
		a.preview(key)
		assert(a.audition.stream==clip and a.audition.playing,key)
		a.audition.stop()
	a.speak(a.samples.interact)
	assert(a.dialogue.playing and a.dialogue.bus=="Dialogue")
	a.music.request("menu",a.samples)
	a.music.advance(2)
	a.music.request("explore",a.samples)
	a.music.advance(.6)
	assert(a.music.gains.min()>0 and a.music.gains.max()<1)
	a.set_paused(true)
	assert(a.music.voices[0].stream_paused and a.dialogue.stream_paused)
	a.set_paused(false)
	a.music.advance(2)
	assert(a.music.gains.min()==0 and a.music.gains.max()==1)
	for i in 40:
		a.spatial("impact",Vector2.ZERO)
	assert(a.counts.impact==1 and a.world.size()==16)
	a.stop_all()
	await create_timer(.32).timeout
	print("Mixer PASS: 82 clips, buses, transitions, pooling, pause and dialogue")
	quit()
