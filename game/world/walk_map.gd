class_name WalkMap
extends RefCounted
## Where people can walk in one junction: ways round poles, hedges and parked cars, the height of the ground, and the
## zebra crossings. The map comes from tools/build_walk.gd.

const FOLDER := "res://world/walk/%s.res"
const CELL := 0.15
const CELL_HEIGHT := 0.05
## Further than this from any path nobody can stand, in metres.
const NEAR := 0.6
## Metres between a corner and those who walk round it.
const ROOM := 0.25
## Heights in the map lie this far above the ground, because it is made of steps, and the pavement of the city model.
const ABOVE := 0.10
const PAVEMENT := 0.165


class Crossing:
	var from: Vector2
	var to: Vector2
	## The official's convoy comes along here.
	var convoy := false

	## Metres from the start, and to the side of the middle.
	func along(p: Vector2) -> Vector2:
		var way := (to - from).normalized()
		return Vector2((p - from).dot(way), (p - from).dot(way.orthogonal()))

	func length() -> float:
		return from.distance_to(to)

	func holds(p: Vector2, margin := 0.0) -> bool:
		var at := along(p)
		return at.x > -margin and at.x < length() + margin and absf(at.y) < 1.4 + margin


var crossings: Array[Crossing] = []
## The far kerb, where most people stand. The road is on the side of the player.
var kerb := -39.0

var _map: RID
var _region: RID


## null when nobody worked out the ways of this junction yet.
static func open(id: String) -> WalkMap:
	var file := FOLDER % id
	return WalkMap.new(load(file)) if ResourceLoader.exists(file) else null


func _init(mesh: NavigationMesh) -> void:
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, CELL)
	NavigationServer3D.map_set_cell_height(_map, CELL_HEIGHT)
	NavigationServer3D.map_set_use_async_iterations(_map, false)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(_region, false)
	NavigationServer3D.region_set_map(_region, _map)
	NavigationServer3D.region_set_navigation_mesh(_region, mesh)
	NavigationServer3D.map_force_update(_map)
	kerb = mesh.get_meta(&"kerb")
	for given: Dictionary in mesh.get_meta(&"crossings"):
		var crossing := Crossing.new()
		crossing.from = given.from
		crossing.to = given.to
		crossing.convoy = given.convoy
		crossings.append(crossing)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		NavigationServer3D.free_rid(_region)
		NavigationServer3D.free_rid(_map)


## The corners of the shortest way, without the start. Empty when there is none.
func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var way := NavigationServer3D.map_get_path(_map, _at(from), _at(to), true)
	if way.is_empty() or _flat(way[-1]).distance_to(to) > NEAR:
		return out
	var last := from
	for i in range(1, way.size()):
		var here := _flat(way[i])
		# Most corners are only seams of the map.
		if i < way.size() - 1 and Geometry2D.get_closest_point_to_segment(here, last, _flat(way[i + 1])).distance_to(here) < 0.04:
			continue
		out.append(here)
		last = here
	# The shortest way scrapes along every corner. People leave some room.
	for i in out.size() - 1:
		var before := from if i == 0 else out[i - 1]
		var aside := (before.direction_to(out[i]) - out[i].direction_to(out[i + 1])).normalized() * ROOM
		if inside(out[i] + aside):
			out[i] += aside
	return out


## The nearest place where somebody can stand: x and z, and its height in y.
func ground(p: Vector2) -> Vector3:
	var at := NavigationServer3D.map_get_closest_point(_map, _at(p))
	at.y = clampf((at.y - ABOVE) / 0.15, 0.0, 1.0) * PAVEMENT
	return at


func height(p: Vector2) -> float:
	return ground(p).y


func nearest(p: Vector2) -> Vector2:
	return _flat(ground(p))


func inside(p: Vector2, margin := 0.05) -> bool:
	return nearest(p).distance_to(p) <= margin


## The crossing at this place, or null.
func crossing_at(p: Vector2, margin := 0.0) -> Crossing:
	for crossing in crossings:
		if crossing.holds(p, margin):
			return crossing
	return null


static func _at(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.1, p.y)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
