extends SceneTree
var game: Game
var view: RoundView
var output := OS.get_environment("GALLERY")
var dry := DisplayServer.get_name() == "headless"
var part := OS.get_environment("PART").to_int()
var frame := -1
var launched := false
var place := [0,1,2,4,3,0]
const FPS := 15
const FRAMES := 150

func _initialize() -> void:
	run.call_deferred()

func capture() -> void:
	if dry:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_jpg(output.path_join("%03d.jpg" % frame), 0.965) != OK:
		quit(2)

func target() -> ThrowRound.Mover:
	for car in game.session.round.movers:
		if car.kind == ThrowRound.MoverKind.TARGET:
			return car
	return null

func shot(result: ThrowRound.Result) -> void:
	print("EVENT ",frame," impact ",result.outcome," points ",result.points)

func prep() -> void:
	seed(1979+part)
	Game.save_file = "user://reel_capture.json"
	var unlock := {}
	for j in Junction.all:
		unlock[j.id] = {"maxUnlockedLevel": 20}
	SaveStore.new(Game.save_file).save({"schemaVersion": 1, "maxUnlockedLevel": 20, "junctions": unlock, "settings":{"quality":1,"autoQuality":false}})
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	view = game.world.round_view
	var s := game.session
	s.choose_junction(place[part])
	s.start_level([6,8,7,4,6,2][part])
	s.choose_shoe(ShoeType.all[[0,4,2,1,5,0][part]].kind)
	s.begin()
	s.throw_resolved.connect(shot)
	view.set_distance(s.level.distance, true)
	game.hud.start_grid.dismiss()
	if part == 5:
		s.round.shoes_left = 1
	root.msaa_3d = Viewport.MSAA_2X
	RenderingServer.directional_shadow_atlas_set_size(2048,true)

func aim() -> void:
	var s := game.session
	if launched:
		return
	var car := target()
	if car == null:
		return
	var power := ThrowPhysics.power_for(s.level.distance,1.12)
	var lead := s.level.charge_seconds * power * s.shoe().charge_factor + ThrowPhysics.time_to(s.level.distance,power)
	if not s.round.charging and car.x * car.direction < 0.0 and absf(car.x) <= s.level.speed * lead:
		s.press()
		print("EVENT ",frame," charge")
	if s.round.charging and s.round.will_hit():
		s.release()
		launched = true
		print("EVENT ",frame," throw")

func run() -> void:
	prep()
	var tracking := part in [1,2]
	var s := game.session
	var ui: CanvasLayer = game.get_node("Interface")
	var cockpit: Node3D = view.get_node("Cockpit")
	var cam := view.camera
	var lead := [10.6,12.0,12.0,12.0,13.5,10.7]
	for f in 720:
		game.step(1.0/60.0)
		var car := target()
		if car != null and car.x*car.direction >= -float(lead[part]):
			break
	if not dry:
		for i in 4:
			await RenderingServer.frame_post_draw
	for k in range(int([66,0,0,82,88,80][part])):
		frame = k
		var t: float = k / float(FRAMES)
		if tracking:
			ui.hide()
			var dt := 0.5 / FPS
			for sub in 2:
				game.step(dt/2.0)
			cockpit.hide()
			var car := target()
			var x := car.x if car != null else 10.0
			var sign_x := float(car.direction) if car != null else 1.0
			if part == 1:
				if k < 56:
					cam.lens = 56.0
					cam.look_at_from_position(Vector3(-1.6+3.1*t,1.5,view.distance-0.55),Vector3(0.0,1.05,1.0))
				else:
					cam.lens = 59.0
					cam.look_at_from_position(Vector3(x+sign_x*lerpf(5.8,2.5,t),1.4+0.35*t,6.1),Vector3(x,1.36,0))
			else:
				if k < 60:
					cam.lens = 55.0
					cam.look_at_from_position(Vector3(1.5,2.25-t,10.9),Vector3(x*0.36,1.2,0))
				else:
					cam.lens = 62.0
					cam.look_at_from_position(Vector3(x+sign_x*lerpf(8.5,-2.0,t),0.66+0.14*t,6.7),Vector3(x,0.77,0))
		else:
			for sub in 2:
				aim()
				game.step(1.0/60.0)
		if false:
			ui.hide()
			cockpit.hide()
			cam.lens = 54.0
			var slide := smoothstep(0.43,1.0,t)
			cam.look_at_from_position(Vector3(0.38,0.95+0.34*slide,8.1-2.3*slide),Vector3(-1.75,1.02,7.2))
		if false:
			if k==72:
				s.pause()
				s.open_menu()
			if k==92:
				s.open_junctions()
			if k==112:
				s.choose_junction(3)
				s.open_level_select()
			if k==130:
				s.start_level(6)
				s.choose_shoe(ShoeType.Kind.HEEL)
		if false:
			ui.hide()
			cockpit.hide()
			var hawker: Node3D = view.get_node("Hawkers").get_child(0)
			var focus := hawker.global_position
			hawker.show()
			cam.lens = 51.0
			cam.look_at_from_position(focus+Vector3(-0.7+1.5*smoothstep(0.5,1.0,t),1.16,-3.5),focus+Vector3.UP*0.96)
		if part == 5 and (s.phase == GameSession.Phase.RESULT or k == 131):
			s.pause()
			s.open_menu()
		if k%15==0:
			print("SHOT ",part," ",k," x ",target().x if target()!=null else 99," ",s.phase," ",view.outside)
		await capture()
	game.free()
	DirAccess.remove_absolute(Game.save_file)
	quit()
