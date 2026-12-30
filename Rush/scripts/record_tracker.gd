extends RefCounted
var path:String
var best:float=0.0
var prior:float=0.0
var announced:bool=false
var qualified:bool=false
var record_count:int=0
func _init(file_path:String="user://totwuk_records.cfg")->void:
	path=file_path
	var c:=ConfigFile.new()
	if c.load(path)==OK:
		best=float(c.get_value("records","safe_distance_m",0.0))
		record_count=int(c.get_value("records","count",0))
	prior=best
func update(distance:float,safety:float,condition:float)->bool:
	# record is a safe-distance personal best, not obstruction or unsafe driving.
	if safety<80.0 or condition<75.0:return false
	qualified=true
	if distance>best:best=distance
	if not announced and distance>=25.0 and distance>prior+0.5:
		announced=true
		record_count+=1
		save()
		return true
	return false
func save()->void:
	var c:=ConfigFile.new()
	c.set_value("records","safe_distance_m",best)
	c.set_value("records","count",record_count)
	c.save(path)
