class_name ShoeCard
extends Button
## One choice on the ready screen.

var shoe: ShoeType


func setup(type: ShoeType) -> void:
	shoe = type
	%Picture.texture = load("res://ui/shoes/%s.png" % type.model.to_lower())
	%Name.write(type.name)
	%Note.write(type.note)


## A locked shoe shows what opens it. A lent one belongs to the daily challenge.
func mark(chosen: bool, locked: bool, lent: bool) -> void:
	disabled = not chosen and (locked or lent)
	%Note.write("Terbuka setelah %d kemenangan" % shoe.wins_needed if locked and not chosen else shoe.note)
	%Picture.modulate = Color(0.25, 0.2, 0.25, 0.7) if locked and not chosen else Color.WHITE
	theme_type_variation = &"ChosenCard" if chosen else &"Card"
