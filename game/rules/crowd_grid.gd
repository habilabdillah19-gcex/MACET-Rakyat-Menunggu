class_name CrowdGrid
extends RefCounted
## The street in squares, so that nobody has to look at everybody to know who is near.

const SIZE := 2.5

var _cells: Dictionary[Vector2i, PackedInt32Array] = {}
var _where: Dictionary[int, Vector2i] = {}


func put(who: int, place: Vector2) -> void:
	var cell := Vector2i((place / SIZE).floor())
	if _where.get(who, Vector2i.MAX) == cell:
		return
	take(who)
	_where[who] = cell
	var inside: PackedInt32Array = _cells.get(cell, PackedInt32Array())
	inside.append(who)
	_cells[cell] = inside


func take(who: int) -> void:
	if not _where.has(who):
		return
	var cell := _where[who]
	var inside := _cells[cell]
	inside.remove_at(inside.find(who))
	_cells[cell] = inside
	_where.erase(who)


## Everybody in the squares that this circle touches, themselves included.
func around(place: Vector2, radius: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var from := Vector2i(((place - Vector2(radius, radius)) / SIZE).floor())
	var to := Vector2i(((place + Vector2(radius, radius)) / SIZE).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var cell := Vector2i(x, y)
			if _cells.has(cell):
				out.append_array(_cells[cell])
	return out


func clear() -> void:
	_cells.clear()
	_where.clear()
