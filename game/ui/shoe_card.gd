class_name ShoeCard
extends Button
## One choice on the ready screen.

var shoe: ShoeType


func setup(type: ShoeType) -> void:
	shoe = type
	%Picture.texture = load("res://ui/shoes/%s.png" % type.model.to_lower())
	%Name.write(type.name)
	%Note.write(type.note)


func mark(chosen: bool) -> void:
	theme_type_variation = &"ChosenCard" if chosen else &"Card"
