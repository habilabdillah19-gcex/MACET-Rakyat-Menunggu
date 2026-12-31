extends TestSuite
## The polluted late afternoon in the street: low sun in the haze, exhaust smoke, dust behind the convoy.


func _world() -> World:
	var world: World = load("res://world/world.tscn").instantiate()
	tree.root.add_child(world)
	return world


func test_the_sun_is_low_and_warm_behind_the_haze() -> void:
	var world := _world()
	var sun: DirectionalLight3D = world.get_node("Sun")
	var way := sun.global_basis.z.normalized()
	var height := rad_to_deg(asin(way.y))
	check(height > 12.0 and height < 35.0, "sun stands %.0f degrees high" % height)
	check(way.z < -0.8, "it stands ahead, where dust and smoke light up")
	check(sun.light_color.r > sun.light_color.b * 1.4, "warm light")
	var air: Environment = world.get_node("Environment").environment
	check(air.fog_enabled and air.fog_density >= 0.45, "the city fades into the haze")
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


## Engines that work hard blow more smoke, and it belongs to the car: it starts at the back.
func test_the_convoy_smokes_when_its_engines_work() -> void:
	var mover := ThrowRound.Mover.new()
	mover.kind = ThrowRound.MoverKind.CONVOY
	mover.direction = 1
	mover.x = -10.0
	var car := Vehicle.new(mover, true)
	tree.root.add_child(car)
	var smoke: CPUParticles3D = car.find_child("Fumes", true, false)
	check(smoke != null and smoke.position.z < -1.5, "a tail pipe at the back")
	car.motor.load = 0.0
	car.smoke(1.0, Vector3.ZERO)
	var idle := smoke.color.a
	check(smoke.emitting and idle > 0.0, "a little while it rolls or waits")
	car.motor.load = 1.0
	car.smoke(1.0, Vector3.ZERO)
	check(smoke.color.a > idle, "more under load")
	car.smoke(0.0, Vector3.ZERO)
	check(not smoke.emitting, "none when far away")
	car.free()


## The mirror picture is taken once and shows only the street, so people in the puddles need a second pass.
func test_puddles_mirror_people_unless_the_phone_is_slow() -> void:
	var world := _world()
	var road: ShaderMaterial = load("res://materials/Asphalt.tres")
	world.apply_quality(2)
	var pass_on := road.next_pass as ShaderMaterial
	check(pass_on != null, "mirrors at high quality")
	if pass_on != null:
		var heat: Material = (world.get_node("Heat") as MeshInstance3D).mesh.surface_get_material(0)
		var rays: Material = (world.get_node("Rays") as MeshInstance3D).mesh.surface_get_material(0)
		check(pass_on.render_priority > heat.render_priority and pass_on.render_priority < rays.render_priority, "after the hot air, before the light in the air")
	world.thin_out(0.8, 0.5, 3)
	check(road.next_pass == null, "gives up when the phone cannot keep up")
	world.apply_quality(0)
	check(road.next_pass == null, "not at low quality")
	for name: String in ["ground", "wet"]:
		check(FileAccess.get_file_as_string("res://materials/%s.gdshader" % name).contains("puddles.gdshaderinc"), "%s knows the same puddles" % name)
	world.free()


func test_junction_weather_drives_both_water_passes_and_resets() -> void:
	var world := _world()
	var sun: DirectionalLight3D = world.get_node("Sun")
	world.show_street(Junction.all[0], true)
	var starting_light := sun.light_energy
	var starting_dryness := world.round_view.reactor.weather.dryness
	for junction in Junction.all:
		world.show_street(junction, true)
		var weather := world.round_view.reactor.weather
		check(World.AFTERNOON.has(world.street_id()), world.street_id())
		for material in World.ROADS:
			near(material.get_shader_parameter(&"damp"), 1.0 - weather.dryness, 0.001)
		near(World.PUDDLES.get_shader_parameter(&"damp"), 1.0 - weather.dryness, 0.001)
		if world.street_id() == "simatupang":
			check(weather.dryness < 0.3 and weather.heat < 0.4)
			check(sun.light_energy < starting_light)
	world.show_street(Junction.all[0], true)
	near(sun.light_energy, starting_light, 0.001)
	near(world.round_view.reactor.weather.dryness, starting_dryness, 0.001)
	world.free()


func test_release_spin_uses_speed_and_mass() -> void:
	for shoe in ShoeType.all:
		var slow := RoundView.release_spin(shoe, ThrowPhysics.MIN_SPEED)
		var fast := RoundView.release_spin(shoe, ThrowPhysics.MAX_SPEED)
		check(fast.is_finite() and fast.x < 0.0 and fast.length() > slow.length(), shoe.model)
	var sandal := RoundView.release_spin(ShoeType.all[ShoeType.Kind.SANDAL], 16.0)
	var boot := RoundView.release_spin(ShoeType.all[ShoeType.Kind.BOOT], 16.0)
	check(sandal.length() > boot.length())


func test_reduced_motion_stops_breathing_without_camera_drift() -> void:
	var world := _world()
	var view := world.round_view
	view.tick(0.0, true)
	var rest := view.camera.transform
	view.tick(0.5, false)
	check(not view.camera.transform.is_equal_approx(rest))
	view.tick(0.2, true)
	check(view.camera.transform.is_equal_approx(rest))
	world.free()
