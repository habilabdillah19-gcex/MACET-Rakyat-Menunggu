class_name StreetSound
extends Node
## The noise of a blocked junction, and the convoy's siren that swells as it comes closer.

const STREET_VOLUME := 0.85
const MENU_SHARE := 0.4
const CONVOY_VOLUME := 0.6
const FADE_PER_SECOND := 1.6

var enabled := true

@onready var _street: AudioStreamPlayer = $Street
@onready var _convoy: AudioStreamPlayer = $Convoy


func _ready() -> void:
	_street.volume_linear = 0.0
	_convoy.volume_linear = 0.0


## nearness is 0 when the convoy is out of sight and 1 when it is right in front.
func tick(phase: GameSession.Phase, nearness: float, dt: float) -> void:
	var in_street := phase == GameSession.Phase.PLAYING or phase == GameSession.Phase.STORY
	var share := 1.0 if in_street or phase == GameSession.Phase.READY else MENU_SHARE
	if phase == GameSession.Phase.PAUSED or not enabled:
		share = 0.0
	_street.volume_linear = move_toward(_street.volume_linear, STREET_VOLUME * share, FADE_PER_SECOND * dt)
	var siren := CONVOY_VOLUME * nearness * nearness if in_street and enabled else 0.0
	_convoy.volume_linear = move_toward(_convoy.volume_linear, siren, FADE_PER_SECOND * dt)
