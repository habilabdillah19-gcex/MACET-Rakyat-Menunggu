class_name LevelCard
extends Control
## One level on the level list: a round button with the best score below it.

signal chosen

@onready var button: Button = %Button


func _ready() -> void:
	button.pressed.connect(chosen.emit)


func show_level(id: int, unlocked: bool, best: int) -> void:
	button.text = str(id)
	button.disabled = not unlocked
	%Best.write("Terkunci" if not unlocked else str(best) if best > 0 else "Belum main")
	%Best.modulate.a = 1.0 if unlocked else 0.6
