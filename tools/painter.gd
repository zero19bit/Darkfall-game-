extends RefCounted
var im:Image
var rng := RandomNumberGenerator.new()
var ox := 0
var oy := 0

func canvas(w:int,h:int,seed_value:=652):
	im = Image.create(w,h,false,Image.FORMAT_RGBA8)
	rng.seed = seed_value
	ox = 0
	oy = 0

func save(filename:String):
	var err := im.save_png("res://art/"+filename+".png")
	print(filename,": ",error_string(err))

func roll(a:int,b:int) -> int:
	return rng.randi_range(a,b)

func rect(x:int,y:int,w:int,h:int,c):
	if w>0 and h>0:
		im.fill_rect(Rect2i(x+ox,y+oy,w,h),Color(c) if c is String else c)

func pix(x:int,y:int,c):
	rect(x,y,1,1,c)

func stroke(x:int,y:int,xx:int,yy:int,c,width:=1):
	var n := maxi(absi(xx-x),absi(yy-y))
	for i in n+1:
		var t := float(i)/maxi(n,1)
		rect(roundi(lerpf(x,xx,t))-width/2,roundi(lerpf(y,yy,t))-width/2,width,width,c)

func oval(x:int,y:int,w:int,h:int,c):
	for i in range(-h,h+1):
		var a := roundi(w*sqrt(maxf(0,1.0-float(i*i)/(h*h))))
		rect(x-a,y+i,a*2+1,1,c)

func gem(x:int,y:int,w:int,h:int,c):
	for i in range(-h,h+1):
		var a := roundi(w*(1.0-float(abs(i))/h))
		rect(x-a,y+i,a*2+1,1,c)

func tri(x:int,y:int,w:int,h:int,c):
	for i in h:
		var a := roundi(w*float(i)/h)
		rect(x-a,y+i,a*2+1,1,c)

func irregular(points:Array,c):
	var ymin := 99999
	var ymax := -99999
	for i in range(1,points.size(),2):
		ymin = mini(ymin,points[i])
		ymax = maxi(ymax,points[i])
	for y in range(ymin,ymax+1):
		var hits := []
		for i in range(0,points.size(),2):
			var a:int = points[i-1]
			var b:int = points[i+1]
			if (a<=y and b>y) or (a>y and b<=y):
				hits.append(roundi(lerpf(points[i-2],points[i],float(y-a)/(b-a))))
		hits.sort()
		for i in range(1,hits.size(),2):
			rect(hits[i-1],y,hits[i]-hits[i-1]+1,1,c)

func halo(x:int,y:int,r:int,tint:Color,strength:float):
	for yy in range(maxi(0,oy+y-r),mini(im.get_height(),oy+y+r+1)):
		for xx in range(maxi(0,ox+x-r),mini(im.get_width(),ox+x+r+1)):
			var d := Vector2(xx-ox-x,yy-oy-y).length()/r
			if d<1:
				im.set_pixel(xx,yy,im.get_pixel(xx,yy).lerp(tint,strength*(1-d)*(1-d)))
