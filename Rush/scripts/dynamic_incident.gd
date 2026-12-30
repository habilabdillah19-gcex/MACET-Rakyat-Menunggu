extends RefCounted
## Randomized invented traffic incidents within the simulated road. The road itself is OSM.
var rng:=RandomNumberGenerator.new()
var entries:Array[Dictionary]=[]
func _init(seed_value:int)->void:rng.seed=seed_value
func plan(actors:Array[Dictionary],spawn:float,junction:float,level:int)->Array[Dictionary]:
	var span:float=junction-spawn
	var count:int=2 if level>=12 else 1
	for i in range(count):
		var base:float=spawn+span*(.37+.29*float(i))+rng.randf_range(-5,5)
		var kind:String="KENDARAAN MOGOK" if rng.randf()<.5 else "PEKERJAAN JALAN"
		var start_lane:int=rng.randi_range(0,2)
		var placed:=false
		for trial in range(12):
			var lane:float=[-3.5,0.0,3.5][(start_lane+trial)%3]
			var station:float=clampf(base+float(trial/3)*5,spawn+22,junction-24)
			var clear:=true
			for a in actors:
				if a.active and not a.opp and absf(float(a.lane)-lane)<2.2 and absf(float(a.y)-station)<12:clear=false
			for old in entries:
				if absf(float(old.station)-station)<22:clear=false
			if clear:
				entries.append({"kind":kind,"lane":lane,"station":station,"model":"van" if kind=="KENDARAAN MOGOK" else "truck"})
				placed=true;break
		if not placed:continue
	return entries
func upcoming(station:float)->Dictionary:
	var next:Dictionary={};var best:float=INF
	for e in entries:
		var delta:float=float(e.station)-station
		if delta>=-5 and delta<best and delta<90:
			best=delta;next={"kind":e.kind,"distance":maxf(delta,0)}
	return next
