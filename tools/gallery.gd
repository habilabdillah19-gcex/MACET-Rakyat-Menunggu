extends SceneTree

var game: Game
var view: RoundView
var output := OS.get_environment("GALLERY")
var dry := DisplayServer.get_name() == "headless"

func _initialize() -> void:
	run.call_deferred()

func shoot(label: String) -> void:
	print("FRAME ", label)
	if dry:
		return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_jpg(output.path_join(label + ".jpg"), 0.95) != OK:
		quit(2)

func advance(n: int) -> void:
	for i in n:
		game.step(1.0 / 60.0)

func run() -> void:
	seed(1979)
	Game.save_file = "user://gallery_only.json"
	var unlock := {}
	for j in Junction.all:
		unlock[j.id] = {"maxUnlockedLevel": 20}
	SaveStore.new(Game.save_file).save({"schemaVersion": 1, "maxUnlockedLevel": 20, "junctions": unlock, "settings":{"quality":2, "autoQuality":false}})
	game = load("res://game.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	view = game.world.round_view
	var s := game.session
	var ui: CanvasLayer = game.get_node("Interface")
	var cockpit: Node3D = view.get_node("Cockpit")
	for index in 5:
		if index > 0:
			s.pause()
			s.open_level_select()
		s.choose_junction(index)
		s.start_level(6)
		s.choose_shoe(ShoeType.Kind.SNEAKER)
		s.begin()
		view.set_distance(s.level.distance, true)
		advance(45)
		var prefix := "%02d-%s-" % [index+1,game.world.street_id()]
		if not dry:
			for i in 4:
				await RenderingServer.frame_post_draw
		await shoot(prefix+"01-play")
		ui.hide()
		await shoot(prefix+"02-pov")
		for f in 720:
			advance(1)
			if view.convoy_nearness > 0.95:
				break
		await shoot(prefix+"03-konvoi")
		cockpit.hide()
		var cam := view.camera
		var pose := cam.transform
		var lens := cam.lens
		for a in [0,1,2,3]:
			var eyes := [Vector3(0,1.25,7.8),Vector3(4.9,1.45,6.0),Vector3(-4.8,0.64,5.5),Vector3(0,3.7,view.distance+1)]
			var aims := [Vector3(0,1.25,0),Vector3(0,1.05,0),Vector3(0,0.86,0),Vector3(0,1,0)]
			cam.lens = [53.0,58.0,62.0,61.0][a]
			cam.look_at_from_position(eyes[a],aims[a])
			await shoot(prefix+["04-target","05-kanan","06-aspal","07-simpang"][a])
		cam.transform = pose
		cam.lens = lens
		cockpit.show()
		ui.show()
		print("location ",s.junction().id," ",s.level.id," ",view.convoy_nearness)
	s.pause()
	s.open_level_select()
	s.choose_junction(0)
	s.start_level(2)
	for shoe in ShoeType.all:
		s.choose_shoe(shoe.kind)
		view.set_distance(s.level.distance, true)
		game.step(0.0)
		ui.hide()
		await shoot("06-sepatu-"+shoe.model)
	ui.show()
	s.choose_shoe(ShoeType.Kind.SNEAKER)
	s.begin()
	s.round.shoes_left = 1
	for f in 900:
		if not s.round.charging:
			s.press()
		advance(1)
		if s.round.will_hit():
			break
	print("aim ",s.round.will_hit())
	await shoot("07-01-aim")
	s.release()
	var n := 0
	for f in 380:
		advance(1)
		if not view.outside:
			break
		if f in [4,14,23,38,55,72,88,105,121,140,165,190,220,260,300,340]:
			n += 1
			await shoot("07-%02d-replay" % (n+1))
	game.free()
	DirAccess.remove_absolute(Game.save_file)
	quit()
