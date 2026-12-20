extends "res://ui/pixel.gd"
@onready var audio = get_node("/root/AudioManager")
var names := []
var page := 0
var current := ""
var zones := {}
var original_mute:bool
const PAGE = 20

func _ready():
	super()
	audio.stop_all()
	audio.set_paused(false)
	original_mute = audio.muted
	names = audio.BANK.keys()

func _exit_tree():
	audio.audition.stop()
	audio.set_muted(original_mute)

func _process(_dt):
	queue_redraw()

func tile(id:String,x:int,y:int,width:int,text:String,lit:bool=false):
	zones[id] = Rect2(origin+Vector2(x,y),Vector2(width,23))
	plate(x,y,width,23,Color("20334a") if lit else NAVY,GOLD if lit else EDGE)
	label(x+width/2,y+8,text,GOLD if lit else WHITE,1,1)

func _draw():
	zones.clear()
	origin = ((get_viewport_rect().size-Vector2(640,360))/2).floor()
	draw_set_transform(origin)
	label(18,13,"Sound library",GOLD,2)
	label(619,16,"%d clips   /   %d of %d"%[names.size(),page+1,ceili(names.size()/float(PAGE))],SILVER,1,2)
	for i in PAGE:
		var n := page*PAGE+i
		if n>=names.size():
			break
		var id:String = names[n]
		var category:String = audio.BANK[id][0].get_slice("/",4)
		tile(id,16+(i/10)*307,40+i%10*25,300,category+" / "+id+("  +" if audio.BANK[id][1] else ""),id==current)
	var status := "Choose a sound     + Loop"
	if current!="":
		status = "%s    %.2f s    %s"%[current,audio.samples[current].get_length(),audio.audition.bus]
	label(320,300,status,MINT,1,1)
	tile("<",16,322,115,"Previous")
	tile(">",138,322,115,"Next")
	tile("stop",273,322,150,"Stop")
	tile("mute",444,322,179,"Unmute" if audio.muted else "Mute",audio.muted)

func _input(e):
	if e is InputEventScreenTouch or e is InputEventMouseButton:
		if e.pressed:
			for id in zones:
				if zones[id].has_point(e.position):
					choose(id)
					return
	if e is InputEventKey and e.pressed:
		if e.keycode==KEY_SPACE:
			choose("stop")
		elif e.keycode in [KEY_LEFT,KEY_RIGHT]:
			choose("<" if e.keycode==KEY_LEFT else ">")

func choose(id:String):
	var pages := ceili(names.size()/float(PAGE))
	match id:
		"<": page = posmod(page-1,pages)
		">": page = (page+1)%pages
		"mute": audio.set_muted(not audio.muted)
		"stop":
			audio.audition.stop()
			current = ""
		_:
			current = id
			audio.preview(id)
