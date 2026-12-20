extends Node
const BANK = preload("res://game/audio_bank.gd").FILES
const BUSES = ["Master","Music","SFX","Ambient","Dialogue","UI"]
const DEFAULTS = [85,66,88,49,90,76]
const CONFIG = "user://audio.cfg"
const MAX_WORLD = 16
var levels := {}
var muted := false
var samples := {}
var groups := {}
var world: Array[AudioStreamPlayer2D] = []
var flat: Array[AudioStreamPlayer] = []
var dialogue:AudioStreamPlayer
var audition:AudioStreamPlayer
var music:Deck
var ambience:Deck
var paused := false
var suspended := false
var elapsed := 0.0
var blocked_until := {}
var counts := {}
var dropped := 0

# Each deck has exactly two decoders. Retarget from the current gains so a
# rapid reversal (e.g. crossing back over a river) doesn't restart either bed.
class Deck:
	var voices:Array[AudioStreamPlayer] = []
	var ids := ["",""]
	var gains := [0.0,0.0]
	var selected := -1
	var key := ""
	var gain:float
	var duration:float

	func _init(manager,bus:String,db:float,seconds:float):
		gain = db_to_linear(db)
		duration = seconds
		for i in 2:
			voices.append(manager.channel(bus))

	func request(id:String,bank:Dictionary):
		if id==key:
			return
		key = id
		selected = -1
		if id.is_empty():
			return
		selected = ids.find(id)
		if selected>=0 and voices[selected].playing:
			return
		selected = 0 if gains[0]<=gains[1] else 1
		var channel := voices[selected]
		channel.stop()
		channel.volume_db = -80
		channel.stream = bank[id]
		gains[selected] = 0.0
		ids[selected] = id
		channel.play()

	func advance(dt:float):
		for i in 2:
			if ids[i]=="":
				continue
			gains[i] = move_toward(gains[i],1.0 if i==selected else 0.0,dt/duration)
			voices[i].volume_db = linear_to_db(maxf(0.0001,gain*sin(gains[i]*PI*0.5)))
			if gains[i]==0 and selected!=i:
				voices[i].stop()
				ids[i] = ""

	func clear():
		for i in 2:
			voices[i].stop()
			voices[i].stream = null
			ids[i] = ""
			gains[i] = 0.0
		selected = -1
		key = ""

func channel(bus:String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in BANK:
		var stream := load(BANK[id][0]) as AudioStream
		assert(stream!=null,"Missing stream "+id)
		samples[id] = stream
	for group in ["walk","run","strike","impact"]:
		var random := AudioStreamRandomizer.new()
		random.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
		random.random_pitch = 1.055
		random.random_volume_offset_db = 1.25
		for i in 3:
			random.add_stream(i,samples[group+str(i)])
		groups[group] = random
	music = Deck.new(self,"Music",-4,1.35)
	ambience = Deck.new(self,"Ambient",-6,1.75)
	dialogue = channel("Dialogue")
	audition = channel("UI")
	for i in 6:
		flat.append(channel("UI"))
	for i in MAX_WORLD:
		var voice := AudioStreamPlayer2D.new()
		voice.bus = "SFX"
		voice.max_distance = 425
		voice.attenuation = 1.35
		voice.panning_strength = 0.84
		add_child(voice)
		world.append(voice)
	read_settings()

func read_settings():
	var cfg := ConfigFile.new()
	var old := ConfigFile.new()
	old.load("user://darkfall.cfg")
	cfg.load(CONFIG)
	for i in BUSES.size():
		set_level(BUSES[i],cfg.get_value("levels",BUSES[i],DEFAULTS[i]))
	set_muted(cfg.get_value("mix","mute",not old.get_value("menu","sound",true)))

func save_settings():
	var cfg := ConfigFile.new()
	for bus in BUSES:
		cfg.set_value("levels",bus,levels[bus])
	cfg.set_value("mix","mute",muted)
	var err := cfg.save(CONFIG)
	if err!=OK:
		push_error("Audio preferences: "+error_string(err))

func set_level(bus:String,value:int):
	levels[bus] = clampi(value,0,100)
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(index,linear_to_db(maxf(.0001,levels[bus]/100.0)))
	AudioServer.set_bus_mute(index,levels[bus]==0 or (bus=="Master" and muted))

func set_muted(value:bool):
	muted = value
	AudioServer.set_bus_mute(0,muted or levels.Master==0)

func _process(dt):
	if suspended:
		return
	elapsed += dt
	if not paused:
		music.advance(dt)
		ambience.advance(dt)

func _notification(what):
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_RESUMED]:
		suspended = what==NOTIFICATION_APPLICATION_PAUSED
		set_paused(paused)

func set_paused(value:bool):
	paused = value
	for voice in get_children():
		voice.stream_paused = suspended or (paused and voice.bus not in ["UI"])

func allowed(key:String,interval:float) -> bool:
	if suspended or elapsed<blocked_until.get(key,-1.0):
		dropped += 1
		return false
	blocked_until[key] = elapsed+interval
	return true

func play(id:String,bus:String="UI",db:float=-5):
	if (paused and bus!="UI") or not allowed(id,0.06):
		return
	for voice in flat:
		if not voice.playing:
			voice.bus = bus
			voice.stream_paused = false
			voice.stream = samples[id]
			voice.volume_db = db
			voice.play()
			counts[id] = counts.get(id,0)+1
			return
	dropped += 1

func spatial(id:String,at:Vector2,db:float=-6,interval:float=0.085,priority:bool=false):
	if paused or not allowed(id,interval):
		return
	# Reserve the last four channels for hero and objective events.
	for i in range(MAX_WORLD if priority else MAX_WORLD-4):
		var voice := world[i]
		if not voice.playing:
			voice.position = at
			voice.stream = groups[id] if groups.has(id) else samples[id]
			voice.volume_db = db
			voice.play()
			counts[id] = counts.get(id,0)+1
			return
	dropped += 1

func speak(clip:AudioStream):
	if paused or suspended or not clip:
		return
	dialogue.stop()
	dialogue.stream = clip
	dialogue.play()

func preview(id:String):
	audition.stop()
	var folder:String = BANK[id][0].get_slice("/",4)
	audition.bus = {"music":"Music","ambient":"Ambient","ui":"UI"}.get(folder,"SFX")
	audition.stream = samples[id]
	audition.volume_db = -5
	audition.play()

func silence_world():
	for voice in world:
		voice.stop()
	for voice in flat:
		if voice.bus!="UI":
			voice.stop()
	dialogue.stop()

func stop_all():
	music.clear()
	ambience.clear()
	for voice in get_children():
		voice.stop()
		voice.stream = null
	blocked_until.clear()

func _exit_tree():
	stop_all()
	# The headless dummy driver drains playback references on a real-time
	# thread even when a test advances virtual frames with --fixed-fps.
	if DisplayServer.get_name()=="headless":
		OS.delay_msec(150)
