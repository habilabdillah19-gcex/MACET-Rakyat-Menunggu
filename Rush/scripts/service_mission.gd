extends RefCounted
## Fictional game service mission. No real patrol tactics, vehicle targeting or forceful passage.
var path:String
var target:float
var budget:float
var state:String="running"
var best_time:float=0.0
var score:int=0
var new_record:=false
var safe_yields:int=0
func _init(distance:float=280.0,time_budget:float=80.0,file_path:String="user://totwuk_service_records.cfg")->void:
	target=distance;budget=time_budget;path=file_path
	var c:=ConfigFile.new()
	if c.load(path)==OK:best_time=float(c.get_value("service","best_safe_time",0.0))
func evaluate(distance:float,elapsed:float,safety:float,condition:float)->void:
	if state!="running":return
	if safety<80 or condition<75:
		state="failed"
		return
	if elapsed>=budget:
		state="failed"
		return
	if distance>=target:
		state="completed"
		score=roundi(safety*10.0+condition*5.0+maxf(0.0,budget-elapsed)*2.0)
		if best_time<=0.0 or elapsed<best_time:
			var c:=ConfigFile.new()
			c.set_value("service","best_safe_time",elapsed)
			if c.save(path)==OK:best_time=elapsed;new_record=true
