extends TestSuite
## The late afternoon in the street: low warm sun, exhaust smoke, dust behind the convoy.


func _world() -> World:
	var world: World = load("res://world/world.tscn").instantiate()
	tree.root.add_child(world)
	return world


func test_the_sun_is_low_and_warm() -> void:
	var world := _world()
	var sun: DirectionalLight3D = world.get_node("Sun")
	var height := rad_to_deg(asin(sun.global_basis.z.normalized().y))
	check(height > 12.0 and height < 35.0, "sun stands %.0f degrees high" % height)
	check(sun.light_color.r > sun.light_color.b * 1.4, "warm light")
	world.free()


func test_paint_and_glass_mirror_the_street() -> void:
	var world := _world()
	var mirror: ReflectionProbe = world.get_node("Mirror")
	check(mirror.update_mode == ReflectionProbe.UPDATE_ONCE, "taken once, not in every frame")
	var before := mirror.position
	world.show_street(Junction.all[0], true)
	check(mirror.position != before, "taken again when the street changes")
	before = mirror.position
	world.show_street(Junction.all[1], true)
	check(mirror.position != before, "and once more for the next street")
	for part: VisualInstance3D in world.find_children("*", "GeometryInstance3D", true, false):
		var in_street := not world.round_view.is_ancestor_of(part) and not world.story.is_ancestor_of(part)
		check((part.layers & mirror.cull_mask != 0) == in_street, "%s: only the street is in the mirror" % part.name)
	world.free()


func test_waiting_bikes_smoke_unless_the_quality_is_low() -> void:
	var world := _world()
	var smoke: Array[Node] = world.get_node("RoundView").find_children("Exhaust*", "CPUParticles3D")
	check(smoke.size() >= 2, "%d exhausts" % smoke.size())
	world.apply_quality(0)
	for puff: CPUParticles3D in smoke:
		check(not puff.emitting, "no smoke on low quality")
	world.apply_quality(1)
	for puff: CPUParticles3D in smoke:
		check(puff.emitting, "smoke on medium quality")
	world.free()


func test_cars_throw_up_dust_only_while_they_drive() -> void:
	var mover := ThrowRound.Mover.new()
	mover.kind = ThrowRound.MoverKind.CONVOY
	mover.direction = 1
	mover.x = -10.0
	var car := Vehicle.new(mover, true)
	tree.root.add_child(car)
	var dust: CPUParticles3D = car.find_child("Dust", true, false)
	check(dust != null, "has dust")
	if dust != null:
		mover.x += 0.2
		car.follow(mover, Vector3.ZERO, 0.0, 1.0 / 60.0, false, false)
		check(dust.emitting, "dust while driving")
		car.follow(mover, Vector3.ZERO, 0.0, 1.0 / 60.0, false, false)
		check(not dust.emitting, "none while standing")
		mover.x += 0.2
		car.follow(mover, Vector3.ZERO, 0.0, 1.0 / 60.0, true, false)
		check(not dust.emitting, "none with less motion")
	car.free()
