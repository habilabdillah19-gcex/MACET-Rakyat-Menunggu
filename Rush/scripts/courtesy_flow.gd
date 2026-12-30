extends RefCounted
## Arcade-only NPC personalities in the fictional service scene.
## One decision per NPC per run; voluntary movement checks existing game-space bounds.
## No real dispatch, enforcement, priority, or convoy behavior data.
const YieldEvent=preload("res://scripts/yield_event.gd")
var rng:=RandomNumberGenerator.new()
var responded:int=0
var stayed:int=0
var yielded:int=0
var waiting:int=0
var moving:int=0

func configure(actors:Array[Dictionary],level:int,seed_value:int)->void:
	rng.seed=seed_value
	var eligible:Array[Dictionary]=[]
	for a in actors:
		if not a.opp and not a.fictional and not a.get("incident",false):
			eligible.append(a)
			a.courtesy_state="idle"
			a.courtesy_willing=rng.randf()<lerpf(.72,.42,float(level-1)/19.0)
			a.courtesy_delay=rng.randf_range(.65,2.4)
			a.courtesy_clock=0.0
			a.courtesy_target=clampf(float(a.lane)+(3.5 if rng.randf()<.5 else -3.5),-3.5,3.5)
			if is_equal_approx(float(a.courtesy_target),float(a.lane)):
				a.courtesy_target=0.0
	# Ensure varied personalities in small populations without fixing any lane outcome.
	if eligible.size()>1:
		var first:int=rng.randi_range(0,eligible.size()-1)
		var second:int=(first+rng.randi_range(1,eligible.size()-1))%eligible.size()
		eligible[first].courtesy_willing=true
		eligible[second].courtesy_willing=false

func step(actors:Array[Dictionary],warning:bool,dt:float,player:Dictionary)->void:
	waiting=0;moving=0
	for a in actors:
		if not a.get("active",false) or not a.has("courtesy_state"):continue
		var state:String=a.courtesy_state
		var nearby:bool=absf(float(a.y)-float(player.y))<65.0
		if state=="idle" and warning and nearby:
			a.courtesy_state="pending"
			state="pending"
		if state=="pending":
			# Turning off the game cue pauses an uncommitted response; toggling never re-rolls.
			if not warning:continue
			a.courtesy_clock+=dt
			if float(a.courtesy_clock)>=float(a.courtesy_delay):
				responded+=1
				if not a.courtesy_willing:
					a.courtesy_state="stay"
					stayed+=1
					continue
				a.courtesy_state="waiting"
				state="waiting"
		if state=="waiting":
			waiting+=1
			if not warning:continue
			if YieldEvent.may_move(a,actors,float(a.courtesy_target),player):
				a.courtesy_state="moving"
				state="moving"
		if state=="moving":
			moving+=1
			# Finish the voluntary animation even after the cue is switched off, provided
			# the shared collision-space gate still permits movement.
			if not YieldEvent.may_move(a,actors,float(a.courtesy_target),player):continue
			a.lane=move_toward(float(a.lane),float(a.courtesy_target),1.2*dt)
			if is_equal_approx(float(a.lane),float(a.courtesy_target)):
				a.courtesy_state="yielded"
				yielded+=1

func metrics()->Dictionary:
	return {"responded":responded,"stayed":stayed,"yielded":yielded,"waiting":waiting,"moving":moving}
