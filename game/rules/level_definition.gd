class_name LevelDefinition
extends RefCounted
## One level, as written in data/levels.json.

var id := 1
var row_label := ""
var new_threat := ""
var plays_story := false
## Metres from the player to the target's lane. Also places the camera in the queue.
var distance := 12.0
## Target speed in metres per second.
var speed := 4.0
## How much the speed swings around its average, 0 to 0.6.
var speed_change := 0.0
var both_directions := false
## Black escort cars that drive in the same row as the official.
var convoy := 0
## Escort motorbikes that ride between the player and the target.
var escorts := 0
## Share of the time a guard's umbrella covers the roof, 0 to 0.8.
var umbrella_share := 0.0
## Seconds for the power meter to go from empty to full.
var charge_seconds := 1.5
var shoes := 5
var passes := 5
var required_hits := 2


static func from_json(data: Dictionary) -> LevelDefinition:
	var l := LevelDefinition.new()
	l.id = int(data.id)
	l.row_label = data.rowLabel
	l.new_threat = data.newThreat
	l.plays_story = data.playsStory
	l.distance = data.distance
	l.speed = data.speed
	l.speed_change = data.speedChange
	l.both_directions = data.bothDirections
	l.convoy = int(data.convoy)
	l.escorts = int(data.escorts)
	l.umbrella_share = data.umbrellaShare
	l.charge_seconds = data.chargeSeconds
	l.shoes = int(data.shoes)
	l.passes = int(data.passes)
	l.required_hits = int(data.requiredHits)
	return l


## Says why this level cannot be played, or "" when it is fine.
func problem() -> String:
	if required_hits < 1 or required_hits > shoes:
		return "has an impossible objective"
	if passes < 1 or speed <= 0.0 or charge_seconds <= 0.0:
		return "never moves"
	if convoy < 0 or escorts < 0:
		return "has an unknown convoy"
	if ThrowPhysics.power_for(distance, 1.0) < 0.0:
		return "is out of throwing range"
	return ""
