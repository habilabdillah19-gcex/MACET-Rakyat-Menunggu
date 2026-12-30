extends RefCounted
## Fictional game countdown, not a medical survival or treatment model.
var target:float
var budget:float
var state:String="running"
var stability:float=100.0
var comfort:float=100.0
var comfort_enabled:=false
var rough_events:int=0
var rough_time:float=0
var rough_active:=false
var score:int=0
var best_time:float=0.0
var new_record:=false
var path:String
func _init(distance:float,time_budget:float,file_path:String)->void:
	target=distance;budget=time_budget;path=file_path
	var c:=ConfigFile.new()
	if c.load(path)==OK:best_time=float(c.get_value("ambulance","best_time",0))
func update_comfort(dt:float,before:float,after:float,steer:float,wetness:float)->void:
	if not comfort_enabled or state!="running" or dt<=0:return
	# Invented game scoring only, not a clinical or real driving model.
	var usage:float=maxf(0.0,absf(after-before)/dt-3.0)*.85+maxf(0.0,absf(steer)*after-4.5)*.35
	usage+=wetness*.12 if after>4 else 0.0
	comfort=clampf(comfort-dt*usage+(dt*.12 if usage<.2 else 0),0,100)
	if usage>1.0:
		rough_time+=dt
		if not rough_active:rough_events+=1;rough_active=true
	else:rough_active=false

func evaluate(distance:float,elapsed:float,safety:float,condition:float)->void:
	if state!="running":return
	stability=clampf(100.0*(1.0-elapsed/maxf(budget,.01))-(100.0-comfort)*.35 if comfort_enabled else 100.0*(1.0-elapsed/maxf(budget,.01)),0,100)
	if elapsed>=budget or stability<=0 or safety<80 or condition<75:
		state="failed"
		return
	if distance>=target:
		state="completed"
		score=roundi(maxf(0,safety*8+condition*4+stability*4-((100-comfort)*2 if comfort_enabled else 0)))
		if best_time<=0 or elapsed<best_time:
			var c:=ConfigFile.new()
			c.set_value("ambulance","best_time",elapsed)
			if c.save(path)==OK:best_time=elapsed;new_record=true
func medal(safety:float,condition:float)->int:
	if state!="completed" or safety<80 or condition<75 or stability<=0:return 0
	if safety>=95 and condition>=99.9 and stability>=50 and (not comfort_enabled or comfort>=85):return 3
	if safety>=90 and condition>=90 and stability>=25:return 2
	return 1
