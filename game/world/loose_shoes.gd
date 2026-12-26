class_name LooseShoes
extends Node3D
## Shoes after they hit something: they spring off, tumble over the road and lie there for a while.

## It struck something, with everything there is to know about it.
signal knocked(knock: Knock)

const MOST := 14
const LIES_SECONDS := 4.0
const LONGEST_SECONDS := 9.0
const SHRINK_SECONDS := 0.3
## A knock harder than this leaves the print of the sole.
const PRINT_SPEED := 5.0
const PRINT := preload("res://textures/Print.png")
## The picture meets the real bodywork a few centimetres from where the rules saw the hit; it slides over this fast.
const SOFT_BOUNCE := 0.35
const EASE := 16.0


class Shoe:
	var body: ShoeTumble
	var model: Node3D
	var size: float
	## Where it was drawn before it struck, seen from where the bodywork is.
	var aside: Vector3
	var age := 0.0
	var lain := 0.0
	var printed := false


static var _shapes: Dictionary[ShoeType.Kind, PackedVector3Array] = {}

var _shoes: Array[Shoe] = []


func count() -> int:
	return _shoes.size()


## How many have come to rest.
func lying() -> int:
	return _shoes.reduce(func(sum: int, shoe: Shoe) -> int: return sum + int(shoe.body.resting), 0)


func clear() -> void:
	for shoe in _shoes:
		shoe.model.queue_free()
	_shoes.clear()


func bodies() -> Array[ShoeTumble]:
	var all: Array[ShoeTumble] = []
	for shoe in _shoes:
		all.append(shoe.body)
	return all


## The points of a shoe that can touch something, in its own axes. Found once for every type.
static func shape(type: ShoeType, model: Node3D) -> PackedVector3Array:
	if not _shapes.has(type.kind):
		var points := PackedVector3Array()
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var pose := part.transform
			var above := part.get_parent() as Node3D
			while above != model:
				pose = above.transform * pose
				above = above.get_parent() as Node3D
			for i in part.mesh.get_surface_count():
				points.append_array(pose * (part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		_shapes[type.kind] = ShoeTumble.outline(points)
	return _shapes[type.kind]


## Lets go of a shoe that was drawn at `drawn` and touches something at `place`. Something without a model
## of its own, such as an umbrella, is given by the direction it faces and what it is made of.
func add(type: ShoeType, model: Node3D, drawn: Vector3, place: Vector3, velocity: Vector3, spin: Vector3, soft := Vector3.ZERO, stuff := Knock.Stuff.CLOTH) -> void:
	var shoe := Shoe.new()
	shoe.model = model
	shoe.size = model.scale.x
	shoe.aside = drawn - place
	shoe.body = ShoeTumble.new(type, place, velocity, model.quaternion, spin, shoe.size, shape(type, model))
	if soft != Vector3.ZERO:
		var push := shoe.body.mass * -velocity.dot(soft) * (1.0 + SOFT_BOUNCE)
		shoe.body.bump(soft, SOFT_BOUNCE)
		knocked.emit(Knock.new(stuff, place, soft, push, 0.0, shoe.body.mass))
	shoe.body.struck.connect(_strike.bind(shoe))
	model.position = drawn
	_shoes.append(shoe)
	if _shoes.size() > MOST:
		_shoes[0].model.queue_free()
		_shoes.remove_at(0)


## The last shoe that was let go, or nothing.
func latest() -> Node3D:
	return null if _shoes.is_empty() else _shoes[-1].model


func tick(dt: float, vehicles: Array[Vehicle]) -> void:
	var solids: Array[ShoeTumble.Solid] = []
	for vehicle in vehicles:
		if vehicle.solid != null:
			solids.append(vehicle.solid)
	for i in range(_shoes.size() - 1, -1, -1):
		var shoe := _shoes[i]
		shoe.age += dt
		shoe.body.tick(dt, solids)
		shoe.aside *= exp(-EASE * dt)
		if shoe.body.resting:
			shoe.lain += dt
		var over := maxf(shoe.lain - LIES_SECONDS, shoe.age - LONGEST_SECONDS)
		if over > SHRINK_SECONDS:
			shoe.model.queue_free()
			_shoes.remove_at(i)
			continue
		shoe.model.position = shoe.body.drawn_place() + shoe.aside
		shoe.model.quaternion = shoe.body.drawn_turn()
		shoe.model.scale = Vector3.ONE * shoe.size * (1.0 - clampf(over / SHRINK_SECONDS, 0.0, 0.98))


func _strike(speed: float, place: Vector3, normal: Vector3, solid: ShoeTumble.Solid, shoe: Shoe) -> void:
	var vehicle := solid.owner as Vehicle if solid != null else null
	var stuff := Knock.Stuff.ROAD if vehicle == null else vehicle.stuff_at(vehicle.basis.inverse() * (place - vehicle.position))
	knocked.emit(Knock.new(stuff, place, normal, shoe.body.impulse, shoe.body.slip, shoe.body.mass))
	if vehicle == null:
		return
	var back := vehicle.basis.inverse()
	var spot := back * (place - vehicle.position)
	vehicle.springs.knock(spot, back * (-normal * shoe.body.impulse))
	if speed > PRINT_SPEED and stuff == Knock.Stuff.PAINT and not shoe.printed:
		shoe.printed = true
		vehicle.leave_print(PRINT, spot, back * normal, shoe.size)
