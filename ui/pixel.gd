extends Node2D

const INK = Color("090c19")
const NAVY = Color("141b2d")
const EDGE = Color("394661")
const SILVER = Color("9daec6")
const WHITE = Color("fff0cd")
const GOLD = Color("efb661")
const MINT = Color("60e7c8")
const RED = Color("ff7566")
const BLUE = Color("65bbff")
const VIOLET = Color("c29bff")

# A compact hand-lettered uppercase bitmap font, one 5-bit number per row.
const LETTERS = {
"A":[14,17,17,31,17,17,17],"B":[30,17,17,30,17,17,30],"C":[15,16,16,16,16,16,15],
"D":[30,17,17,17,17,17,30],"E":[31,16,16,30,16,16,31],"F":[31,16,16,30,16,16,16],
"G":[15,16,16,23,17,17,15],"H":[17,17,17,31,17,17,17],"I":[14,4,4,4,4,4,14],
"J":[7,2,2,2,2,18,12],"K":[17,18,20,24,20,18,17],"L":[16,16,16,16,16,16,31],
"M":[17,27,21,21,17,17,17],"N":[17,25,21,21,19,17,17],"O":[14,17,17,17,17,17,14],
"P":[30,17,17,30,16,16,16],"Q":[14,17,17,17,21,18,13],"R":[30,17,17,30,20,18,17],
"S":[15,16,16,14,1,1,30],"T":[31,4,4,4,4,4,4],"U":[17,17,17,17,17,17,14],
"V":[17,17,17,17,17,10,4],"W":[17,17,17,21,21,27,17],"X":[17,17,10,4,10,17,17],
"Y":[17,17,10,4,4,4,4],"Z":[31,1,2,4,8,16,31],
"0":[14,17,19,21,25,17,14],"1":[4,12,4,4,4,4,14],"2":[14,17,1,2,4,8,31],
"3":[30,1,1,14,1,1,30],"4":[2,6,10,18,31,2,2],"5":[31,16,16,30,1,1,30],
"6":[14,16,16,30,17,17,14],"7":[31,1,2,4,8,8,8],"8":[14,17,17,14,17,17,14],
"9":[14,17,17,15,1,1,14],"+":[0,4,4,31,4,4,0],"-":[0,0,0,31,0,0,0],
".":[0,0,0,0,0,6,6],":":[0,6,6,0,6,6,0],"/":[1,1,2,4,8,16,16],
"!":[4,4,4,4,4,0,4],"%":[25,25,2,4,8,19,19],",":[0,0,0,0,6,6,4],
"<":[2,4,8,16,8,4,2],">":[8,4,2,1,2,4,8],"=":[0,31,0,31,0,0,0],
"?":[14,17,1,2,4,0,4],"'":[4,4,8,0,0,0,0],"|":[4,4,4,4,4,4,4]
}
var atlas:ImageTexture
var origin := Vector2.ZERO

func _ready():
	var image := Image.create(768,7,false,Image.FORMAT_RGBA8)
	for letter in LETTERS:
		for y in 7:
			for x in 5:
				if LETTERS[letter][y] & (16>>x):
					image.set_pixel(letter.unicode_at(0)*6+x,y,Color.WHITE)
	atlas = ImageTexture.create_from_image(image)

func label(x:float,y:float,value,color:Color=WHITE,scale_factor:int=1,align:int=0,spacing:int=1):
	var s := str(value).to_upper()
	var pitch := (5+spacing)*scale_factor
	if align!=0:
		x -= (s.length()*pitch-spacing*scale_factor)*(0.5 if align==1 else 1.0)
	x = roundf(x)
	for i in s.length():
		var n := s.unicode_at(i)
		if n>32 and n<128:
			draw_texture_rect_region(atlas,Rect2(x+i*pitch,roundf(y),5*scale_factor,7*scale_factor),Rect2(n*6,0,5,7),color)

func box(x:float,y:float,w:float,h:float,c:Color):
	draw_rect(Rect2(x,y,w,h),c)

func diamond(x:float,y:float,r:float,c:Color):
	# A fading particle below one pixel can collapse to a degenerate polygon.
	if r<1.0:
		return
	draw_colored_polygon(PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)]),c)

func plate(x:float,y:float,w:float,h:float,c:Color,border:Color):
	box(x+3,y,w-6,h,border)
	box(x,y+3,w,h-6,border)
	box(x+1,y+1,w-2,h-2,border)
	box(x+2,y+2,w-4,h-4,c)
	box(x+4,y+1,w-8,h-2,c)
	box(x+1,y+4,w-2,h-8,c)

func panel(x:float,y:float,w:float,h:float):
	plate(x-2,y-2,w+4,h+5,INK,INK)
	plate(x,y,w,h,NAVY,Color("866749"))
	box(x+4,y+4,w-8,1,EDGE)
	for i in [x+4,x+w-4]:
		for j in [y+4,y+h-4]:
			diamond(i,j,3,GOLD)

func bar(x:float,y:float,w:float,h:float,fraction:float,c:Color):
	box(x-1,y-1,w+2,h+2,INK)
	box(x,y,w,h,Color("342338"))
	var filled := floorf(w*clampf(fraction,0,1))
	box(x,y,filled,h,c)
	if h>=4:
		box(x,y,filled,1,c.lightened(0.4))
		box(x,y+h-1,filled,1,c.darkened(0.3))
