class_name StreetSound
extends Node
## The noise of a blocked junction, and the convoy's siren that swells as it comes closer.

const STREET_VOLUME := 0.85
const MENU_SHARE := 0.4
const CONVOY_VOLUME := 0.62
## A siren carries far: it is heard well before the convoy is in front.
const CONVOY_CARRIES := 1.3
const FADE_PER_SECOND := 1.6
## The street steps back while the player honks, so the horn is heard over everything.
const HORN_SHARE := 0.35
const HORN_SECONDS := 0.55
const DUCK_PER_SECOND := 12.0

var enabled := true

var _honking := 0.0

@onready var _street: AudioStreamPlayer = $Street
@onready var _convoy: AudioStreamPlayer = $Convoy


func _ready() -> void:
	_street.volume_linear = 0.0
	_convoy.volume_linear = 0.0


func make_room() -> void:
	_honking = HORN_SECONDS


## nearness is 0 when the convoy is out of sight and 1 when it is right in front.
func tick(phase: GameSession.Phase, nearness: float, dt: float) -> void:
	var in_street := phase == GameSession.Phase.PLAYING or phase == GameSession.Phase.STORY
	var share := 1.0 if in_street or phase == GameSession.Phase.READY else MENU_SHARE
	if phase == GameSession.Phase.PAUSED or not enabled:
		share = 0.0
	_honking = maxf(0.0, _honking - dt)
	var room := HORN_SHARE if _honking > 0.0 else 1.0
	var fade := (DUCK_PER_SECOND if _honking > 0.0 else FADE_PER_SECOND) * dt
	_street.volume_linear = move_toward(_street.volume_linear, STREET_VOLUME * share * room, fade)
	var siren := room * CONVOY_VOLUME * pow(nearness, CONVOY_CARRIES) if in_street and enabled else 0.0
	_convoy.volume_linear = move_toward(_convoy.volume_linear, siren, fade)
