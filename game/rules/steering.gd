class_name Steering
extends RefCounted
## Keeps people out of each other's way. Both sides of an encounter step aside by half, as people do (optimal reciprocal
## collision avoidance, van den Berg and others 2011). Who stands leaves all of it to the one who walks.

## Seconds ahead that people look after others.
const AHEAD := 2.4
const MOST := 6


class Other:
	var place: Vector2
	var velocity := Vector2.ZERO
	var radius := 0.25
	## Share of the way round that is ours: a half, or all of it when the other one stands still.
	var ours := 0.5


## point and direction: allowed is everything to the left of it.
class Edge:
	var point: Vector2
	var way: Vector2


## The velocity nearest to the wanted one that runs into nobody.
static func clear(place: Vector2, velocity: Vector2, wanted: Vector2, radius: float, top: float, others: Array[Other], dt: float) -> Vector2:
	var edges: Array[Edge] = []
	for other in others:
		edges.append(_edge(place, velocity, radius, other, dt))
	var out := [Vector2.ZERO]
	var fails := _best(edges, top, wanted, false, out)
	if fails < edges.size():
		_least_bad(edges, fails, top, out)
	return out[0]


static func _edge(place: Vector2, velocity: Vector2, radius: float, other: Other, dt: float) -> Edge:
	var way := other.place - place
	var closing := velocity - other.velocity
	var both := radius + other.radius
	var edge := Edge.new()
	var push: Vector2
	if way.length_squared() > both * both:
		var w := closing - way / AHEAD
		var dot := w.dot(way)
		if dot < 0.0 and dot * dot > both * both * w.length_squared():
			var out := w.normalized()
			edge.way = Vector2(out.y, -out.x)
			push = out * (both / AHEAD - w.length())
		else:
			var leg := sqrt(way.length_squared() - both * both)
			if way.cross(w) > 0.0:
				edge.way = Vector2(way.x * leg - way.y * both, way.x * both + way.y * leg) / way.length_squared()
			else:
				edge.way = -Vector2(way.x * leg + way.y * both, -way.x * both + way.y * leg) / way.length_squared()
			push = edge.way * closing.dot(edge.way) - closing
	else:
		# Too close already: apart again, but over half a second and not with a jump.
		var soon := maxf(dt, 0.5)
		var w := closing - way / soon
		var out := w.normalized() if w.length() > 1e-5 else -way.normalized()
		edge.way = Vector2(out.y, -out.x)
		push = out * (both / soon - w.length())
	edge.point = velocity + push * other.ours
	return edge


static func _along(edges: Array[Edge], at: int, top: float, wanted: Vector2, by_way: bool, out: Array) -> bool:
	var edge := edges[at]
	var dot := edge.point.dot(edge.way)
	var room := dot * dot + top * top - edge.point.length_squared()
	if room < 0.0:
		return false
	var left := -dot - sqrt(room)
	var right := -dot + sqrt(room)
	for i in at:
		var bottom := edge.way.cross(edges[i].way)
		var over := edges[i].way.cross(edge.point - edges[i].point)
		if absf(bottom) < 1e-5:
			if over < 0.0:
				return false
			continue
		var t := over / bottom
		if bottom >= 0.0:
			right = minf(right, t)
		else:
			left = maxf(left, t)
		if left > right:
			return false
	var t := (right if wanted.dot(edge.way) > 0.0 else left) if by_way else clampf(edge.way.dot(wanted - edge.point), left, right)
	out[0] = edge.point + edge.way * t
	return true


static func _best(edges: Array[Edge], top: float, wanted: Vector2, by_way: bool, out: Array) -> int:
	out[0] = wanted * top if by_way else wanted.limit_length(top)
	for i in edges.size():
		if edges[i].way.cross(edges[i].point - out[0]) > 0.0:
			var before: Vector2 = out[0]
			if not _along(edges, i, top, wanted, by_way, out):
				out[0] = before
				return i
	return edges.size()


## In a dense crowd nothing is free: the velocity that comes least close to anybody.
static func _least_bad(edges: Array[Edge], from: int, top: float, out: Array) -> void:
	var worst := 0.0
	for i in range(from, edges.size()):
		if edges[i].way.cross(edges[i].point - out[0]) <= worst:
			continue
		var between: Array[Edge] = []
		for j in i:
			var edge := Edge.new()
			var bottom := edges[i].way.cross(edges[j].way)
			if absf(bottom) < 1e-5:
				if edges[i].way.dot(edges[j].way) > 0.0:
					continue
				edge.point = (edges[i].point + edges[j].point) / 2.0
			else:
				edge.point = edges[i].point + edges[i].way * (edges[j].way.cross(edges[i].point - edges[j].point) / bottom)
			edge.way = (edges[j].way - edges[i].way).normalized()
			between.append(edge)
		var before: Vector2 = out[0]
		if _best(between, top, Vector2(-edges[i].way.y, edges[i].way.x), true, out) < between.size():
			out[0] = before
		worst = edges[i].way.cross(edges[i].point - out[0])
