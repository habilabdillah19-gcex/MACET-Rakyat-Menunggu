extends RefCounted
## Fictional service-area extension of the rendered route; station coordinates are game-only.
var data:Dictionary
var origin_x:float
var junction:float
var bay:float
var branch:=false
var decision_made:=false
var arrived:=false
var missed:=false
var failure:String=""
var dwell:float=0
var name:String
var bay_name:String
var target:float
func _init(config:Dictionary,mode:String,target_distance:float)->void:
	data=config
	origin_x=float(data.terminal_origin_x);junction=float(data.junction_station);bay=float(data.bay_station)
	name=str(data[mode].name);bay_name=str(data[mode].bay);target=target_distance
func center(station:float)->float:
	if data.has("branch_points"):
		var pts:Array=data.branch_points
		for i in range(pts.size()-1):
			var a:Array=pts[i];var b:Array=pts[i+1]
			if station>=float(a[1]) and station<=float(b[1]):return lerpf(float(a[0]),float(b[0]),(station-float(a[1]))/(float(b[1])-float(a[1])))
		return float(pts[0][0]) if station<junction else float(pts[-1][0])
	var u:float=clampf((station-junction)/float(data.branch_curve_length_station),0,1)
	return origin_x+lerpf(float(data.branch_entry_offset),float(data.branch_final_offset),u*u*(3-2*u))
func heading(station:float)->float:
	return -atan2(center(station+.2)-center(station-.2),.4)
func scale(station:float)->float:
	var slope:float=(center(station+.2)-center(station-.2))/.4
	return sqrt(1+slope*slope)
func resolve_fork(previous:float,station:float,lateral:float)->float:
	if not decision_made and previous<junction and station>=junction:
		decision_made=true
		if lateral< -1.75:
			branch=true
			# Same world coordinate on commit; new lateral frame is based on branch center.
			return lateral-float(data.branch_entry_offset)
	return lateral
func update(station:float,lateral:float,speed:float,dt:float)->void:
	if arrived or missed:return
	if decision_made and not branch and station>junction+18:
		missed=true;failure="SALAH JALUR · TUJUAN TERLEWAT";return
	if branch and station>bay+float(data.bay_half_length):
		missed=true;failure="ZONA TIBA TERLEWAT";return
	if branch and absf(station-bay)<=float(data.bay_half_length) and absf(lateral)<=float(data.bay_half_width) and speed<.65:
		dwell+=dt
		if dwell>=.5:arrived=true
	else:dwell=0
func evaluate_distance(distance:float)->float:
	return target if arrived else minf(distance,target-.01)
func guidance(station:float)->String:
	if arrived:return "TIBA · "+bay_name
	if missed:return failure
	if branch:return "BERHENTI DI "+bay_name if station>bay-22 else "MENUJU "+bay_name
	return "BELOK KIRI · AKSES TUJUAN" if station>junction-42 else "MENUJU "+name
