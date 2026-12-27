extends TestSuite
## The dry afternoon in the street: sun from the side, exhaust smoke, dust behind the convoy.


func _world() -> World:
	var world: World = load("res://world/world.tscn").instantiate()
	tree.root.add_child(world)
	return world


func test_the_sun_shines_from_the_side() -> void:
	var world := _world()
	var sun: DirectionalLight3D = world.get_node("Sun")
	var way := sun.global_basis.z.normalized()
	var height := rad_to_deg(asin(way.y))
	check(height > 30.0 and height < 50.0, "sun stands %.0f degrees high" % height)
	check(absf(way.x) > 0.6 and way.z > 0.0, "it lights what the player sees from the side, not from behind")
	check(sun.light_color.r > sun.light_color.b, "a little warm")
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
		if part.name in ["Rays", "Heat"]:
			check(part.layers & mirror.cull_mask == 0, "%s belongs to the lens, not to the street" % part.name)
			continue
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
	car.speed = 8.0
	car.raise_dust(1.0, Vector3.ZERO)
	check(dust.emitting, "dust while driving")
	var fast := dust.initial_velocity_max
	car.speed = 3.0
	car.raise_dust(1.0, Vector3.ZERO)
	check(dust.initial_velocity_max < fast, "less when slower")
	car.raise_dust(0.0, Vector3.ZERO)
	check(not dust.emitting, "none when far away or on a wet road")
	car.speed = 0.0
	car.raise_dust(1.0, Vector3.ZERO)
	check(not dust.emitting, "none while standing")
	car.free()


## Leaves, grass and grit are drawn as instances. Built without a screen they would silently be empty.
func test_every_street_has_its_scattered_plants_and_grit() -> void:
	for junction in Junction.all:
		var street: Node3D = (load(junction.street()) as PackedScene).instantiate()
		var most := 0
		for part: MultiMeshInstance3D in street.find_children("*", "MultiMeshInstance3D", true, false):
			var many := part.multimesh
			check(many.instance_count > 0 and many.mesh != null, "%s: %s is empty" % [street.name, part.name])
			most += many.instance_count
		check(most > 2000, "%s has %d instances" % [street.name, most])
		street.free()


func test_the_film_grade_keeps_black_and_white_apart() -> void:
	var grade: Texture3D = load("res://textures/Grade.png")
	equal(Vector3i(grade.get_width(), grade.get_height(), grade.get_depth()), Vector3i(32, 32, 32))
	# Without a screen the texture itself has no pixels.
	var sheet := Image.load_from_file("res://textures/Grade.png")
	check(sheet.get_pixel(0, 0).get_luminance() < 0.1, "black stays dark")
	check(sheet.get_pixel(sheet.get_width() - 1, sheet.get_height() - 1).get_luminance() > 0.85, "white stays bright")
