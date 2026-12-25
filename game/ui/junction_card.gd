class_name JunctionCard
extends Button
## One place on the junction screen: a picture, what its convoy is like, and how far the player got.


func setup(junction: Junction) -> void:
	%Picture.texture = load(junction.picture())
	%Name.write(junction.name)
	%Place.write(junction.place)
	%Note.write(junction.note)


func mark(chosen: bool, passed: int, levels: int) -> void:
	theme_type_variation = &"ChosenCard" if chosen else &"Card"
	%Progress.write("Belum dimainkan" if passed == 0 else "%d dari %d level selesai" % [passed, levels])
