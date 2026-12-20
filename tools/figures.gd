extends "res://tools/painter.gd"

const BLACK = "0a0c1e"
const ARMOR = "354263"
const STEEL = "667999"
const LIGHT = "b5c8d8"
const BONE = "fff1c8"
const GOLD = "e7a54b"
const RUST = "98432f"
const RED = "cb3636"
const FIRE = "ff7940"
const JADE = "42deca"
const AQUA = "a4fff3"
const LILAC = "cf9bff"

func bake():
	canvas(48*12,48*13)
	for kind in 13:
		for frame in 12:
			ox = frame*48
			oy = kind*48
			body(kind,frame)
	outline()
	save("legion")
	canvas(96*2,96*2)
	for team in 2:
		for core in 2:
			ox = team*96
			oy = core*96
			fort(team,core==1)
	outline()
	save("bastions")
	canvas(24*13,24*4)
	for i in 50:
		ox = (i%13)*24
		oy = (i/13)*24
		if i<26:
			rune(i)
		else:
			sigil(i-26)
	save("runes")
	canvas(432,432)
	for y in 432:
		rect(0,y,432,1,Color("141029").lerp(Color("843437"),y/431.0))
	halo(215,196,216,Color("ff8546"),0.95)
	for i in 3:
		oval(216,216,198-i*6,198-i*6,["ffc969","442134","14162c"][i])
	for y in 48:
		for x in 48:
			var c:Color = load_pixel(x,y)
			if c.a>0:
				rect(x*9+2,y*9-5,9,9,c)
	save("icon")
	canvas(432,432)
	for y in 432:
		rect(0,y,432,1,Color("16142c").lerp(Color("672538"),y/431.0))
	halo(215,196,180,Color("ff8546"),0.48)
	save("icon_background")
	canvas(432,432)
	for y in 48:
		for x in 48:
			rect(72+x*6,86+y*6,6,6,load_pixel(x,y))
	save("icon_foreground")

var icon_pixels := {}

func load_pixel(x:int,y:int) -> Color:
	return icon_pixels.get(Vector2i(x,y),Color.TRANSPARENT)

func outline():
	var edge := []
	for y in range(1,im.get_height()-1):
		for x in range(1,im.get_width()-1):
			if im.get_pixel(x,y).a==0 and (im.get_pixel(x-1,y).a>0 or im.get_pixel(x+1,y).a>0 or im.get_pixel(x,y-1).a>0 or im.get_pixel(x,y+1).a>0):
				edge.append(Vector2i(x,y))
	for p in edge:
		im.set_pixelv(p,Color("090a17"))
	if im.get_width()==576:
		for y in 48:
			for x in 48:
				icon_pixels[Vector2i(x,y)] = im.get_pixel(x,y)

func blade(x:int,y:int,dx:int,dy:int,main,edge,wide:=2):
	stroke(x,y,x+dx,y+dy,BLACK,wide+2)
	stroke(x,y,x+dx,y+dy,main,wide)
	stroke(x,y-1,x+dx,y+dy-1,edge)
	stroke(x-2,y+1,x+2,y-1,GOLD,2)
	pix(x,y,BONE)

func body(kind:int,f:int):
	var attack := f in [6,7]
	var cast := f==8
	var bob := 1 if f in [1,2,5,9] else 0
	var step:int = [0,0,2,-2,4,-4,1,2,0,-1,1,0][f]
	var lean := 2 if attack or f in [4,5] else (-2 if f==9 else 0)
	if f==10:
		oval(23,39,13,3,BLACK)
		oval(18,37,7,3,ARMOR)
		stroke(14,33,28,39,STEEL,2)
		stroke(27,38,41,34,LIGHT)
		rect(23,37,8,2,[RED,LILAC,JADE][kind%3])
		return
	if kind>=9:
		var team := (kind-9)%2
		var ranged := kind in [11,12]
		var hue := FIRE if team else JADE
		var dark := "7b2b42" if team else "1b5666"
		rect(19-step,37,4,4,ARMOR)
		rect(25+step,37,4,4,ARMOR)
		oy += bob
		irregular([21,28,27,27,31,38,16,38],dark)
		rect(20,31,8,4,STEEL)
		oval(24,27,6,5,ARMOR)
		if ranged:
			tri(24,17,7,13,dark)
			stroke(23,19,17,30,hue)
			stroke(31,38,34,22,GOLD,2)
			gem(34,21,3,4,hue)
		else:
			rect(19,23,11,4,STEEL)
			rect(21,22,7,2,LIGHT)
			rect(24,19,2,5,hue)
			blade(31,33,10 if attack else 3,-3 if attack else -10,STEEL,LIGHT)
			gem(18,34,5,6,ARMOR)
			gem(18,34,3,4,hue)
		rect(21,27,9,3,BLACK)
		rect(23,28,2,1,hue)
		rect(27,28,2,1,hue)
		return
	var tint:Array = [FIRE,LILAC,JADE,"b7f675","ffd978","ffa462","86dfff","ff6689","ffaf46"]
	for i in [-1,1]:
		var x:int = 22+i*(4+step)
		rect(x,33,5,7,ARMOR)
		rect(x,37,6,4,BLACK)
		rect(x,37,4,1,STEEL)
		rect(x+1,40,5,1,"46496a")
	ox += lean
	oy += bob
	if f==11:
		oy -= 3
	if kind>=3:
		champion(kind,attack,cast,bob,tint[kind])
	elif kind==0:
		# Varkan's split helm, red mantle and chipped greatsword.
		irregular([20,20,13,24,6,25,11,29,4,35-bob*2,16,34,14,39,30,32],"7c1f39")
		stroke(7,32,18,26,RED,3)
		stroke(8,25,17,24,FIRE)
		rect(16,21,16,14,"22273f")
		rect(19,25,12,7,ARMOR)
		for i in 3:
			stroke(19,25+i*3,25,28+i*3,STEEL)
			stroke(26,28+i*3,30,25+i*3,BLACK)
		rect(17,32,15,3,BLACK)
		rect(22,32,5,3,GOLD)
		rect(24,33,2,2,RED)
		for x in [14,31]:
			gem(x,24,6,6,ARMOR)
			stroke(x-5,23,x,19,STEEL,2)
			stroke(x,19,x+4,22,LIGHT)
			rect(x-5,25,10,2,"25273e")
			rect(x-2,28,5,5,STEEL)
			rect(x-2,30,5,3,ARMOR)
			pix(x-4,24,GOLD)
		var wy := 25 if cast else 31
		if attack:
			blade(31,wy,12,-5,FIRE,BONE,5)
		else:
			blade(35,wy,5,-20,STEEL,LIGHT,4)
			stroke(36,wy-4,39,wy-15,FIRE,2)
			stroke(35,wy-4,39,wy-17,BONE)
			stroke(31,wy-2,39,wy,GOLD,2)
		rect(32,wy,5,4,ARMOR)
		irregular([17,14,19,10,25,7,31,11,33,19,26,24,18,21],ARMOR)
		for i in [-1,1]:
			var x:int = 25+i*7
			stroke(x,14,x+i*4,10,ARMOR,4)
			stroke(x+i*4,10,x+i*6,4,STEEL,3)
			stroke(x+i*6,4,x+i*6,2,LIGHT)
			stroke(x+i*3,10,x+i*5,5,GOLD)
			stroke(x,15,x+i*4,11,RUST,2)
		irregular([19,13,26,8,31,12,26,16],STEEL)
		stroke(21,11,26,8,LIGHT)
		rect(20,15,13,5,BLACK)
		stroke(20,15,26,17,FIRE,2)
		stroke(28,17,32,15,FIRE,2)
		rect(23,16,3,1,BONE)
		rect(29,16,2,1,BONE)
		stroke(27,11,27,21,LIGHT,2)
		stroke(27,10,27,14,GOLD)
		stroke(19,20,26,24,RED,3)
		stroke(27,24,32,21,RED,2)
		stroke(18,19,24,22,FIRE)
		gem(21,25,2,2,GOLD)
	elif kind==1:
		# Nyxara's crescent staff and layered veil.
		irregular([24,7,15,13,12,23,5,33,18,30,14,37,29,33,34,23,32,12],"55388a")
		irregular([20,12,15,20,12,26,7,30,15,28,20,21],"956adc")
		stroke(16,15,11,26,LILAC,2)
		irregular([21,21,29,21,32,31,35,39,24,37,19,41,13,39,20,28],"2d2456")
		irregular([22,26,26,25,30,38,21,35],"7652b3")
		stroke(21,27,17,37,LILAC)
		stroke(26,27,32,37,"9a67df")
		stroke(20,22,13,30,"64429b",4)
		stroke(29,22,35,26,STEEL,4)
		rect(20,26,10,2,GOLD)
		gem(25,27,2,3,LILAC)
		rect(19,13,12,8,"dd96ad")
		rect(21,14,10,5,"ffdab9")
		rect(21,16,3,2,BLACK)
		rect(28,16,3,2,BLACK)
		rect(22,17,2,1,LILAC)
		rect(29,17,2,1,LILAC)
		irregular([16,22,17,11,22,7,29,7,33,12,34,20,30,15,28,11,20,16,19,24],"c092f1")
		stroke(19,13,26,9,"f3deff",2)
		stroke(26,9,31,11,"f3deff")
		stroke(15,6,21,11,GOLD,2)
		stroke(31,11,34,5,GOLD,2)
		gem(26,9,2,5,GOLD)
		gem(26,10,1,3,LILAC)
		var y := 8 if cast else 14-bob
		stroke(33,38,38,y+4,GOLD,2)
		stroke(38,y+5,34,y+1,GOLD,2)
		stroke(38,y+5,42,y+1,GOLD,2)
		gem(38,y,3 if attack else 2,4,LILAC)
		rect(37,y-1,2,2,BONE)
		gem(13,28,2,3,"dcc2ff")
	else:
		# Kael's hood, twin knives and wind-torn scarf.
		irregular([20,18,13,22,5,21,9,26,3,30,12,29,17,34,25,28],"175765")
		stroke(7,22,16,24,JADE,2)
		stroke(6,29,15,26,"299994")
		irregular([17,22,27,20,34,27,29,35,16,36,18,30],"263451")
		stroke(16,26,29,33,"946146",3)
		stroke(18,25,29,31,GOLD)
		rect(18,32,13,2,BLACK)
		rect(23,32,4,2,GOLD)
		stroke(20,23,14,31,ARMOR,5)
		stroke(30,23,35,29,STEEL,4)
		blade(15,31,-10,-6,JADE,AQUA,3)
		blade(34,30,9 if attack else 7,-6 if attack else -12,JADE,AQUA,3)
		irregular([15,20,16,12,20,9,28,6,32,10,35,20,27,24,20,24],"246978")
		irregular([18,18,22,13,28,11,34,18,28,23,21,22],BLACK)
		stroke(16,16,20,11,"50a9ac",2)
		stroke(21,11,28,7,JADE,2)
		stroke(20,16,27,11,"82ece0")
		stroke(27,11,33,16,JADE)
		rect(22,17,4,1,AQUA)
		rect(29,17,3,1,AQUA)
		stroke(21,19,26,21,STEEL,2)
		stroke(27,21,32,19,STEEL)
		stroke(18,22,27,25,"26adab",3)
		stroke(20,22,27,24,JADE)
	if cast:
		gem(12,25,4,6,tint[kind])
		gem(12,25,2,3,BONE)

func champion(k:int,attack:bool,cast:bool,bob:int,c:String):
	var dark:String = ["174738","673956","50343c","223c72","6c163e","733728"][k-3]
	var mid:String = ["459951","cc7642","a4603d","467fc1","cf274a","c9662e"][k-3]
	var hand := 21 if cast else (26 if attack else 31)
	var hair:String = ["ef9546","ffe5ab","843b32","aff6ff","f2c9d8","ae4629"][k-3]
	irregular([21,18,10,24,5,31+bob,12,30,7,37,20,34,27,38,31,20],dark)
	stroke(7,32,22,20,mid,2)
	irregular([16,22,31,21,34,36,15,36],dark)
	irregular([19,22,30,21,28,31,24,34,19,30],mid)
	for side in [-1,1]:
		var x:int = 24+side*8
		gem(x,25,5,5,ARMOR)
		stroke(x-4,24,x,20,c,2)
		stroke(x,20,x+4,24,STEEL,2)
	stroke(31,25,36,hand,ARMOR,4)
	rect(17,31,14,3,BLACK)
	rect(22,31,5,3,GOLD)
	gem(25,26,3,4,c)
	gem(25,25,1,2,BONE)
	oval(24,15,9,9,dark)
	oval(26,16,7,6,"c56d4c")
	rect(21,14,12,6,"ffbf84")
	for x in [23,29]:
		rect(x,15,3,4,BLACK)
		rect(x,16,2,2,c)
		pix(x,15,BONE)
	oval(24,11,9,5,hair)
	stroke(18,10,17,20,hair,4)
	stroke(26,11,20,17,hair,3)
	stroke(27,11,33,15,hair,2)
	if k in [3,4,6,7]:
		for x in [23,29]:
			rect(x,15,3,4,BLACK)
			rect(x,16,2,2,c)
			pix(x,15,BONE)
		rect(27,20,2,1,"9d4641")
		stroke(17,11,20,8,BONE)
		rect(28,10,2,1,BONE)
		stroke(18,29,23,31,STEEL)
		stroke(25,31,30,29,STEEL)
	match k:
		3: # feather hood and recurved bow
			irregular([10,13,16,6,25,4,34,10,24,9,15,20,15,14],mid)
			stroke(14,13,25,6,c,2)
			for i in 3:
				stroke(17,11,8+i*3,6-i,c if i==2 else mid,2)
			stroke(16,15,10,11,"ffbb77",2)
			stroke(16,20,26,23,mid,3)
			for s in [-1,1]:
				stroke(36,hand-4,40,hand-4+s*6,GOLD,3)
				stroke(40,hand-4+s*6,35,hand-4+s*12,c,2)
				stroke(35,hand-4+s*12,29 if attack else 34,hand-4,LIGHT)
			stroke(29,hand-4,42,hand-4,BONE)
			gem(42,hand-4,2,2,c)
		4: # winged circlet, sun standard
			for i in 4:
				stroke(16,29+i,4+i,16+i*5,LIGHT,4)
				stroke(16,28+i,4+i,15+i*5,BONE,2)
			oval(24,6,10,4,GOLD)
			oval(24,6,8,2,dark)
			rect(18,10,15,3,GOLD)
			gem(25,11,3,5,BONE)
			gem(25,11,2,3,FIRE)
			irregular([21,29,27,29,31,38,16,38],BONE)
			rect(23,30,3,9,GOLD)
			stroke(35,38,38,hand-13,GOLD,2)
			oval(38,hand-12,5,5,c)
			oval(38,hand-12,4,4,dark)
			gem(38,hand-12,3,6,BONE)
		5: # furnace visor and massive shield
			rect(14,9,20,12,ARMOR)
			rect(16,7,16,4,STEEL)
			rect(22,4,6,9,mid)
			rect(24,4,2,10,c)
			rect(17,13,17,5,BLACK)
			rect(19,14,13,2,FIRE)
			rect(23,13,5,9,STEEL)
			for i in 3:
				rect(20+5*i,18,2,4,BLACK)
			irregular([5,20,14,17,21,21,20,34,14,40,6,35],STEEL)
			irregular([7,22,14,19,19,22,18,33,14,37,8,33],ARMOR)
			gem(13,28,5,8,mid)
			gem(13,28,3,5,c)
			stroke(34,34,39,hand-9,GOLD,3)
			rect(33,hand-15,11,9,STEEL)
			rect(34,hand-15,9,2,LIGHT)
			rect(37,hand-14,3,8,c)
		6: # ice crown with orbiting shards
			for i in 5:
				var x := 16+i*4
				gem(x,10,3,8-abs(i-2)*2,mid)
				gem(x,9,2,6-abs(i-2)*2,AQUA)
			stroke(17,15,11,27,hair,4)
			stroke(16,17,10,27,BONE)
			for i in 3:
				gem(13+i*10,33,4,6,mid)
				gem(13+i*10,34,2,4,c)
				gem(35+i*4,hand-9+((i+bob)%2)*3,2,5,c)
				pix(35+i*4,hand-10+((i+bob)%2)*3,BONE)
		7: # swept horns and hooked red sabre
			stroke(15,10,9,27,hair,5)
			for i in [-1,1]:
				var x:int = 24+i*7
				stroke(x,11,x+i*4,7,mid,4)
				stroke(x+i*4,7,x+i*3,2,c,2)
			irregular([18,18,26,20,33,18,29,24,20,23],dark)
			stroke(17,22,7,19-bob*2,mid,3)
			stroke(8,19,4,22,c)
			blade(34,hand,8,-12,mid,c,4)
			stroke(42,hand-12,41,hand-18,c,2)
			stroke(35,hand-3,42,hand-13,BONE)
		8: # brass goggles and pressure cannon
			rect(8,16,8,18,mid)
			rect(9,13,5,11,STEEL)
			rect(8,12,7,3,GOLD)
			oval(24,11,11,6,mid)
			rect(13,10,21,3,GOLD)
			for x in [21,31]:
				oval(x,15,5,5,BLACK)
				oval(x,15,4,4,GOLD)
				oval(x,15,3,3,"1b6180")
				rect(x-2,13,3,2,AQUA)
			rect(27,hand-5,16,9,ARMOR)
			rect(28,hand-5,12,2,LIGHT)
			for i in 3:
				rect(31+4*i,hand-6,2,11,GOLD)
			rect(41,hand-4,3,7,AQUA if attack else BLACK)
			rect(17,7,10,1,GOLD)
			stroke(14,14,16,18,RUST,2)
			rect(21,23,9,1,dark)
			rect(24,22,3,1,BONE)
			for j in 3:
				rect(10,20+j*3,5,1,ARMOR)
	rect(33,hand,4,3,mid)

func sigil(i:int):
	var white := "ffffff"
	var dim := "888496"
	var slot := i%4
	match i:
		2: # pinned arrow
			oval(14,10,8,8,dim)
			oval(14,10,6,6,Color.TRANSPARENT)
			stroke(3,21,16,8,white,2)
			irregular([10,7,17,6,16,13],white)
			return
		4: # dawn rays
			for j in 8:
				var d := Vector2.from_angle(j*PI/4)
				stroke(12+6*d.x,12+6*d.y,12+10*d.x,12+10*d.y,white,2)
			oval(12,12,4,4,white)
			return
		7: # rising sun
			oval(12,15,8,8,white)
			rect(2,15,20,9,Color.TRANSPARENT)
			rect(2,16,20,2,dim)
			rect(6,20,12,1,white)
			for j in 3:
				gem(5+7*j,5-2*(j%2),1,2,white)
			return
		9,13,17:
			irregular([3,5,12,2,21,5,19,16,12,22,5,16],white)
			irregular([6,7,12,5,18,7,16,15,12,19,8,15],dim)
			if i==9:
				rect(8,9,9,3,white)
				rect(11,7,3,9,white)
			else:
				gem(12,12,3 if i==13 else 4,6,white)
				if i==17:
					oval(12,13,4,4,white)
			return
		10:
			for x in [3,11]:
				stroke(x,4,x+8,12,white,3)
				stroke(x+8,12,x,20,white,3)
			return
		12:
			for j in 3:
				gem(5+7*j,12,3,6 if j!=1 else 10,white)
			return
		14:
			for j in 5:
				var d := Vector2.from_angle(j*TAU/5)
				var p := Vector2(12,12)+d*9
				stroke(p.x,p.y,12+4*d.x,12+4*d.y,white,3)
			gem(12,12,3,4,dim)
			return
		16,21:
			oval(12,12,10,10,white)
			oval(15,9,9,9,Color.TRANSPARENT)
			if i==16:
				stroke(4,19,19,4,dim,2)
			else:
				oval(14,10,5,5,dim)
			return
		18:
			stroke(4,4,20,20,dim,4)
			stroke(20,4,4,20,white,4)
			return
		20:
			irregular([13,2,21,2,14,10,19,10,5,22,10,13,5,13],white)
			return
		23:
			for j in 3:
				oval(5+j*7,14+(j%2)*4,3,3,white)
				stroke(5+j*7,12+(j%2)*4,8+j*7,3,dim,2)
			return
	if slot==3:
		for x in [3,21]:
			gem(x,12,2,6,dim)
	match i/4:
		0:
			for j in [3,1,2,1][slot]:
				var y:int = 6+j*5 if slot in [0,2] else 12
				var a := -1 if slot==1 else 1
				stroke(12-a*8,y,12+a*7,y,white,2)
				for s in [-1,1]:
					stroke(12+a*3,y+s*3,12+a*8,y,white,2)
			if slot==3:
				gem(12,12,5,9,dim)
				stroke(12,3,12,21,white,2)
		1:
			oval(12,12,6+slot,6+slot,dim)
			oval(12,12,4+slot,4+slot,Color.TRANSPARENT)
			stroke(12,3,12,21,white,3)
			stroke(3,12-slot,21,12-slot,white,3)
			if slot==2:
				stroke(5,19,19,5,white,2)
		2:
			if slot==0:
				oval(12,5,3,3,white)
				stroke(12,6,12,20,white,2)
				for s in [-1,1]:
					stroke(12,20,12+s*8,13,white,3)
			else:
				for j in slot:
					gem(12+(j*2-slot+1)*4,12,5,9,white)
					gem(12+(j*2-slot+1)*4,12,3,6,dim)
		3:
			for j in 3+slot:
				var p := Vector2.from_angle(j*PI/(3+slot))*9
				stroke(12-p.x,12-p.y,12+p.x,12+p.y,white,2)
			gem(12,12,slot+2,slot+3,dim)
		4:
			for j in slot+1:
				var x := 4+j*4
				stroke(x,18,x+6,6,white,2)
			gem(15,14,4,7,dim)
			gem(16,15,2,3,white)
		5:
			for j in slot+3:
				var p := Vector2.from_angle(j*TAU/(slot+3))*8
				gem(12+p.x,12+p.y,3,3,white)
			irregular([14,2,6,13,12,13,10,22,18,10,12,10],white)

func fort(team:int,core:bool):
	var bright := FIRE if team else JADE
	var glow := BONE if team else AQUA
	var deep := "a32d44" if team else "1b7791"
	var width := 34 if core else 21
	for i in 4:
		oval(48,75-i*3,width-i*2,11-i,["191d35",STEEL,ARMOR,"1b1f36"][i])
	for i in [-1,1]:
		var x:int = 48+i*(22 if core else 11)
		rect(x-5,47,11,23,ARMOR)
		rect(x-4,48,3,21,STEEL)
		rect(x+2,49,3,19,"222740")
		for y in [50,61,68]:
			rect(x-6,y,13,3,BLACK)
			rect(x-5,y,11,1,STEEL)
		tri(x,27 if core else 22,8,23 if core else 28,ARMOR)
		stroke(x,29 if core else 24,x-7,48,LIGHT)
		stroke(x,32,x+5,48,BLACK,3)
		rect(x-2,53,4,6,deep)
		rect(x-1,54,2,4,bright)
		gem(x,35,2,4,GOLD)
	rect(41,45,15,27,"292e4a")
	stroke(40,49,48,62,GOLD,2)
	stroke(56,49,48,62,GOLD,2)
	gem(48,62,2,5,bright)
	var y := 33 if core else 32
	var r := 16 if core else 8
	gem(48,y,r+3,r+11,BLACK)
	gem(48,y,r+2,r+8,GOLD)
	gem(48,y,r+1,r+7,BLACK)
	gem(48,y,r,r+5,deep)
	irregular([48,y-r-5,48-r,y,48,y+4,52,y],bright)
	stroke(48,y-r-3,49-r,y,glow,2)
	stroke(48,y-r,48,y+3,glow)
	stroke(48+r,y,48,y+r+5,bright)
	gem(48,y,3,5,glow)

func rune(i:int):
	var c := "ffffff"
	var shade := "928ca4"
	match i:
		2:
			for k in 3:
				stroke(3,10+k*4,11,14+k*4,c,2)
				stroke(12,14+k*4,21,10+k*4,c,2)
			gem(12,7,3,5,c)
		4:
			stroke(3,20,16,6,shade,2)
			stroke(3,14,14,4,c)
			oval(15,9,6,6,c)
			oval(15,9,3,3,shade)
		8:
			for k in 3:
				stroke(2,7+k*5,12,7+k*5,shade,2)
			irregular([8,3,22,12,8,21,13,12],c)
		10:
			for k in 3:
				stroke(2+5*k,18,11+5*k,5,c,2)
		0,12,13,14,21:
			if i in [0,14]:
				stroke(6,4,18,17,shade,3)
				stroke(8,4,19,15,c)
				stroke(14,18,19,13,c,2)
			if i==21:
				gem(8,9,5,7,shade)
			stroke(5,19,18,6,c,3)
			stroke(8,16,20,4,c,2)
			stroke(5,12,12,19,c,2)
			stroke(8,16,18,6,shade)
			if i==13:
				irregular([6,7,13,3,20,6,21,13,15,12,13,8,10,12],c)
		1,17,18,22:
			irregular([4,6,12,3,20,6,19,14,12,21,5,14],c)
			irregular([12,6,18,8,17,14,12,18],shade)
			if i==18:
				gem(10,11,3,5,shade)
		5,7,11,16,25:
			gem(12,12,9,10,shade)
			gem(12,12,6,7,c)
			gem(12,12,4,5,shade)
			if i in [5,7,25]:
				stroke(12,1,12,22,c)
				stroke(1,12,22,12,c)
			if i==11:
				stroke(6,5,17,17,c,2)
		6,9:
			oval(11,12,8,8,c)
			oval(14,10,7,7,Color.TRANSPARENT)
			gem(16,11,3,5,c)
			if i==9:
				stroke(5,18,19,5,shade,2)
		15,3:
			gem(12,12,6,10,c)
			stroke(12,4,12,19,shade)
			for j in [4,20]:
				gem(j,10,2,5,c)
		19:
			for j in [8,16]:
				oval(j,9,5,5,c)
			irregular([3,10,12,21,21,10],c)
		20:
			rect(7,4,9,10,c)
			stroke(9,12,17,17,c,6)
			rect(5,16,16,3,c)
			rect(6,6,10,2,shade)
		23,24:
			oval(12,14,7,6,c)
			rect(10,4,5,8,c)
			rect(8,3,9,3,c)
			rect(7,12,11,3,shade)
			rect(9,16,4,2,shade)
