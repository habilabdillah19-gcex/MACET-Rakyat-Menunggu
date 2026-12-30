extends RefCounted
## Fictional closed-course competition; ranking only, no obstruction or contact reward.
var target:float
var budget:float
var state:String="running"
var rank:int=1
var total:int=1
var score:int=0
var grade:int=0
var best_rank:int=0
var path:String
func _init(distance:float,time_budget:float,record_path:String)->void:
	target=distance;budget=time_budget;path=record_path
	var c:=ConfigFile.new()
	if c.load(path)==OK:best_rank=int(c.get_value("race","best_rank",0))
func evaluate(distance:float,elapsed:float,safety:float,condition:float,actors:Array[Dictionary])->void:
	if state!="running":return
	rank=1;total=1
	for a in actors:
		if not a.get("race_participant",false):continue
		total+=1
		if float(a.y)>distance+.02:rank+=1
	if elapsed>budget or safety<80 or condition<75:
		state="failed";return
	if distance>=target:
		if rank>3:state="failed";return
		state="completed";grade=4-rank
		score=(4-rank)*500+roundi(safety*4+condition*2)
		if best_rank==0 or rank<best_rank:
			var c:=ConfigFile.new();c.set_value("race","best_rank",rank)
			if c.save(path)==OK:best_rank=rank
