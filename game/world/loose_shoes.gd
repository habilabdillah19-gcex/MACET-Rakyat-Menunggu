class_name LooseShoes
extends Node3D
## Shoes after they hit something: they spring off, tumble over the road and lie there for a while.

## A hard knock against a car or the road.
signal knocked(speed: float, place: Vector3, on_car: bool)

const MOST := 14
const LIES_SECONDS := 4.0
const LONGEST_SECONDS := 9.0
const SHRINK_SECONDS := 0.3
## A knock harder than this leaves the print of the sole.
const PRINT_SPEED := 5.0
const PRINT := preload("res://textures/Print.png")
## The picture meets the real bodywork a few centimetres from where the rules saw the hit; it slides over this fast.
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


## Lets go of a shoe that was drawn at `drawn` and touches something at `place`. A soft thing without a model of its own
## is given by the direction it faces.
func add(type: ShoeType, model: Node3D, drawn: Vector3, place: Vector3, velocity: Vector3, spin: Vector3, soft := Vector3.ZERO) -> void:
	var shoe := Shoe.new()
	shoe.model = model
	shoe.size = model.scale.x
	shoe.aside = drawn - place
	shoe.body = ShoeTumble.new(type, place, velocity, model.quaternion, spin, shoe.size)
	if soft != Vector3.ZERO:
		shoe.body.bump(soft, 0.35)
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
	knocked.emit(speed, place, solid != null)
	if solid == null:
		return
	var vehicle := solid.owner as Vehicle
	var back := vehicle.basis.inverse()
	var spot := back * (place - vehicle.position)
	vehicle.springs.knock(spot, back * (-normal * speed * shoe.body.mass * 1.4))
	if speed > PRINT_SPEED and not shoe.printed:
		shoe.printed = true
		vehicle.leave_print(PRINT, spot, back * normal, shoe.size)
