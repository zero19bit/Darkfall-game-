extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var a = root.get_node("AudioManager")
	var phase := OS.get_cmdline_user_args()
	if phase.has("write"):
		for i in a.BUSES.size():
			a.set_level(a.BUSES[i],17+i*9)
		a.set_muted(true)
		a.save_settings()
		print("Preferences written")
		quit()
		return
	if phase.has("read"):
		for i in a.BUSES.size():
			assert(a.levels[a.BUSES[i]]==17+i*9)
		assert(a.muted)
		print("Fresh process preferences PASS")
		quit()
		return
	var repeats := 0
	for id in a.BANK:
		if not a.BANK[id][1]:
			continue
		var stream:AudioStream = a.samples[id]
		var decoder := stream.instantiate_playback()
		decoder.start(stream.get_length()-.06)
		var chunk := decoder.mix_audio(1,12000)
		assert(chunk.size()==12000 and decoder.is_playing() and decoder.get_loop_count()>0,id)
		var power := 0.0
		for i in range(5400,11400):
			power += chunk[i].length_squared()
		assert(power>0.1,id)
		decoder.stop()
		repeats+=1
	print("Loop boundaries PASS ",repeats)
	var lab = preload("res://tests/sound_lab.tscn").instantiate()
	root.add_child(lab)
	var tested := 0
	for page in ceili(a.BANK.size()/float(lab.PAGE)):
		await process_frame
		await process_frame
		for id in lab.zones:
			if not a.BANK.has(id):
				continue
			var touch := InputEventScreenTouch.new()
			touch.index = 1
			touch.pressed = true
			touch.position = lab.zones[id].get_center()
			root.push_input(touch,true)
			touch.pressed = false
			root.push_input(touch,true)
			await process_frame
			assert(a.audition.stream==a.samples[id],id)
			tested+=1
		lab.choose(">")
	lab.choose("stop")
	assert(tested==82 and not a.audition.playing)
	print("Preview UI PASS ",tested)
	quit()
