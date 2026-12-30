extends RefCounted

var forward: Array[Vector2] = []
var reverse: Array[Vector2] = []

func _init() -> void:
	var source: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/osm_road.json"))
	var ways := {}
	for way in source.ways:
		ways[way.id] = way.nodes
	var points: Array = ways["28190908"]
	var origin: Dictionary = points[6]
	var next: Dictionary = points[7]
	var v: Vector2 = _en(next, origin).normalized()
	for p in points:
		forward.append(_project(p, origin, v))
	for k in ["749982040", "749982039", "28196656"]:
		for p in ways[k]:
			var xy: Vector2 = _project(p, origin, v)
			if not reverse.has(xy):
				reverse.append(xy)
	forward.sort_custom(func(a: Vector2,b: Vector2):return a.y < b.y)
	reverse.sort_custom(func(a: Vector2,b: Vector2):return a.y < b.y)

func load_projected_network(data:Dictionary)->void:
	forward.clear();reverse.clear()
	for p in data.forward:forward.append(Vector2(float(p[0]),float(p[1])))
	for p in data.reverse:reverse.append(Vector2(float(p[0]),float(p[1])))

func _en(p: Dictionary, o: Dictionary) -> Vector2:
	return Vector2((float(p.lon)-float(o.lon))*111195.0*cos(deg_to_rad(float(o.lat))), (float(p.lat)-float(o.lat))*111195.0)

func _project(p: Dictionary,o: Dictionary,v: Vector2) -> Vector2:
	var e: Vector2 = _en(p,o)
	return Vector2(e.x*v.y-e.y*v.x,e.dot(v))

func center(y: float, opposite: bool=false) -> float:
	var line: Array[Vector2] = reverse if opposite else forward
	for i in range(line.size()-1):
		var a: Vector2 = line[i]
		var b: Vector2 = line[i+1]
		if y>=a.y and y<=b.y:
			return lerpf(a.x,b.x,(y-a.y)/(b.y-a.y))
	return line[0].x if y<line[0].y else line[-1].x

func pos(y: float, offset: float=0.0, opposite: bool=false) -> Vector3:
	return Vector3(center(y,opposite)+offset,0,-y)

func heading(y: float, opposite: bool=false) -> float:
	return -atan2(center(y+0.2,opposite)-center(y-0.2,opposite),0.4)+(PI if opposite else 0.)
