class_name Mood
extends RefCounted
## What one person feels now. Feelings come from what happens, fade with time, push each other away, and jump over to
## the people next to them.

enum Feeling { JOY, ANGER, FEAR }

## Seconds until half of a feeling is gone.
const HALF: Array[float] = [4.0, 9.0, 2.2]
## Share of the difference to the neighbours that goes over in a second, for the most sociable.
const CATCHES := 0.25
## Seconds of brisk walking that tire somebody without any stamina, and how much faster rest helps.
const TIRES := 90.0
const RESTS := 2.5

var joy := 0.0
var anger := 0.0
var fear := 0.0
## 0 fresh, 1 worn out.
var tired := 0.0

var _persona: Persona


func _init(persona: Persona) -> void:
	_persona = persona


func copy() -> Mood:
	var other := Mood.new(_persona)
	other.joy = joy
	other.anger = anger
	other.fear = fear
	other.tired = tired
	return other


func feel(feeling: Feeling, strength: float) -> void:
	match feeling:
		Feeling.JOY:
			joy = minf(1.0, joy + strength)
			anger *= 1.0 - 0.7 * strength
			fear *= 1.0 - 0.5 * strength
		Feeling.ANGER:
			anger = minf(1.0, anger + strength * lerpf(0.5, 1.3, _persona.temper))
			joy *= 1.0 - 0.8 * strength
		Feeling.FEAR:
			fear = minf(1.0, fear + strength * lerpf(1.3, 0.5, _persona.boldness))
			joy *= 1.0 - 0.6 * strength


## effort: 0 standing, 1 walking briskly, more when they run. heat: 0 to 1.
func tick(dt: float, effort: float, heat := 0.5) -> void:
	joy *= pow(0.5, dt / HALF[Feeling.JOY])
	anger *= pow(0.5, dt / HALF[Feeling.ANGER])
	fear *= pow(0.5, dt / HALF[Feeling.FEAR])
	var last := TIRES * lerpf(1.0, 4.0, _persona.stamina)
	if effort > 0.05:
		tired = minf(1.0, tired + dt * effort * effort * lerpf(0.7, 1.3, heat) / last)
	else:
		tired = maxf(0.0, tired - dt * RESTS / last)


## The feelings of those who stand next to them, on average: joy, anger and fear.
func catch_from(around: Vector3, dt: float) -> void:
	var share := 1.0 - exp(-CATCHES * lerpf(0.2, 1.0, _persona.sociable) * dt)
	joy = lerpf(joy, maxf(joy, around.x), share)
	anger = lerpf(anger, maxf(anger, around.y), share)
	fear = lerpf(fear, maxf(fear, around.z), share)


func strongest() -> Vector3:
	return Vector3(joy, anger, fear)
