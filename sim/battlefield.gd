extends RefCounted

# One coordinate system for navigation, terrain baking, AI and the minimap.
const SIZE = 2048
const TILE = 32
const CELLS = SIZE / TILE
const HOME = Vector2(160,1888)
const CENTER = Vector2(1024,1024)
const LANES = ["Top", "Mid", "Bottom"]
const TOWER_TIERS = [0.374]

var lanes: Array[PackedVector2Array] = []
var lengths: Array[float] = []
var routes: Array[PackedVector2Array] = []
var grid := AStarGrid2D.new()

func _init():
	var top := PackedVector2Array([HOME, Vector2(224,1568), Vector2(224,448),
		Vector2(448,224), Vector2(1568,224), base(1)])
	lanes = [top, PackedVector2Array([HOME, base(1)]), reflect(top)]
	for lane in lanes:
		var length := 0.0
		for i in range(1,lane.size()):
			length += lane[i-1].distance_to(lane[i])
		lengths.append(length)
	var west := PackedVector2Array([Vector2(224,736),Vector2(512,736),
		Vector2(736,960),Vector2(736,1312),Vector2(512,1536),Vector2(224,1536)])
	var cross := PackedVector2Array([Vector2(224,1120),Vector2(512,1120),
		Vector2(896,736),Vector2(1120,736),Vector2(1312,736)])
	for way in [west, cross]:
		for path in [way,reflect(way)]:
			routes.append(path)
			var reverse := PackedVector2Array()
			for p in path:
				reverse.append(Vector2.ONE * SIZE - p)
			routes.append(reverse)
	routes.append(PackedVector2Array([Vector2(320,320),Vector2(1728,1728)]))
	grid.region = Rect2i(0,0,CELLS,CELLS)
	grid.cell_size = Vector2.ONE*TILE
	grid.offset = Vector2.ONE*TILE/2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in CELLS:
		for x in CELLS:
			var p := Vector2(x+0.5,y+0.5)*TILE
			if minf(p.distance_to(HOME), p.distance_to(base(1))) > 162 and distance(p,lanes) > 102 and distance(p,routes) > 66:
				grid.set_point_solid(Vector2i(x,y))

static func reflect(path: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in path:
		result.append(Vector2(SIZE-p.y,SIZE-p.x))
	return result

static func base(team:int) -> Vector2:
	return HOME if team == 0 else Vector2.ONE*SIZE - HOME

static func distance(p:Vector2, paths:Array) -> float:
	var d := INF
	for path in paths:
		for i in range(1,path.size()):
			d = minf(d, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])))
	return sqrt(d)

func point(lane:int, fraction:float, team:int=0) -> Vector2:
	var d := clampf(fraction if team == 0 else 1.0-fraction,0,1) * lengths[lane]
	var path := lanes[lane]
	for i in range(1,path.size()):
		var span := path[i-1].distance_to(path[i])
		if d <= span:
			return path[i-1].lerp(path[i],d/span)
		d -= span
	return path[-1]

func progress(p:Vector2, lane:int, team:int) -> float:
	var path := lanes[lane]
	var best := INF
	var d := 0.0
	var offset := 0.0
	for i in range(1,path.size()):
		var q := Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i])
		if q.distance_squared_to(p) < best:
			d = offset + q.distance_to(path[i-1])
			best = q.distance_squared_to(p)
		offset += path[i-1].distance_to(path[i])
	var t := d / lengths[lane]
	return t if team == 0 else 1.0-t

func walkable(p:Vector2) -> bool:
	var cell := Vector2i((p/TILE).floor())
	return grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)

func slide(p:Vector2, motion:Vector2) -> Vector2:
	if walkable(p+motion):
		return p+motion
	if walkable(p+Vector2(motion.x,0)):
		return p+Vector2(motion.x,0)
	if walkable(p+Vector2(0,motion.y)):
		return p+Vector2(0,motion.y)
	return p

func route(p:Vector2, dest:Vector2) -> PackedVector2Array:
	if not walkable(dest) or not walkable(p):
		return []
	var path := grid.get_point_path(Vector2i(p/TILE),Vector2i(dest/TILE))
	if path.size() > 1:
		path.remove_at(0)
	path.append(dest)
	return path
