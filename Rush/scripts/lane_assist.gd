extends Node3D
## Generic present-occupancy game HUD. No prediction, no vehicle target, no lane-change command.
## Amber indicators only show ordinary NPCs already beside the player; service group is not tracked.
## Green chevrons mark continuation of the player's current clear arcade lane, never another lane.
const ASSET:=preload("res://assets/models/lane_guide.glb")
const AMBER_ASSET:=preload("res://assets/models/amber_caution_chevron.glb")
const AMBER_MARKS:=[6.0,9.0,12.0,15.0]
const ADJACENT_LANE_OFFSET:=3.5
const MARKS:=[6.0,9.0,12.0,15.0,18.0,21.0]
var markers:Array[Node3D]=[]
var amber_left:Array[Node3D]=[]
var amber_right:Array[Node3D]=[]
var left:=false
var right:=false
var clear_lane:=false
func _ready()->void:
	name="LaneContinuityGuide"
	for pos in MARKS:markers.append(_make_marker(ASSET))
	for pos in AMBER_MARKS:
		amber_left.append(_make_marker(AMBER_ASSET))
		amber_right.append(_make_marker(AMBER_ASSET))
func _make_marker(asset:PackedScene)->Node3D:
	var m:Node3D=asset.instantiate()
	add_child(m)
	m.hide()
	for node in m.find_children("*","MeshInstance3D",true,false):
		var mesh:=node as MeshInstance3D
		mesh.layers=2 # main view, not extra mirror overlays
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
static func evaluate(y:float,offset:float,speed:float,vehicle_width:float,vehicle_length:float,vehicles:Array[Dictionary],enabled:bool)->Dictionary:
	var lane:float=clampf(roundf(offset/3.5)*3.5,-3.5,3.5)
	var clear:=enabled and speed>.2 and absf(offset-lane)<.75
	var l:=false
	var r:=false
	if not enabled:return {"lane":lane,"clear":false,"left":false,"right":false}
	for a in vehicles:
		if not a.get("active",false) or a.get("opp",false):continue
		var dx:float=float(a.lane)-offset
		var dy:float=float(a.y)-y
		var half_width:float=(vehicle_width+float(a.get("width",1.85)))*.5
		var half_length:float=(vehicle_length+float(a.length))*.5
		# Conservative current-occupancy cue only. No proposed lane changes.
		if absf(float(a.lane)-lane)<half_width+.3 and dy+half_length>=0 and dy-half_length<=23.0:clear=false
		# Ordinary already-adjacent traffic only, never a predicted or identified route.
		if a.get("fictional",false):continue
		if absf(dy)<half_length+1.0 and absf(dx)>half_width and absf(dx)<4.2:
			if dx<0:l=true
			else:r=true
	return {"lane":lane,"clear":clear,"left":l,"right":r}
func refresh(route:RefCounted,y:float,offset:float,speed:float,vehicle_width:float,vehicle_length:float,vehicles:Array[Dictionary],enabled:bool,limit:float)->void:
	var result:=evaluate(y,offset,speed,vehicle_width,vehicle_length,vehicles,enabled)
	left=result.left
	right=result.right
	clear_lane=result.clear
	var lane:float=result.lane
	for i in range(markers.size()):
		var distance:float=MARKS[i]
		var m:Node3D=markers[i]
		m.visible=clear_lane and y+distance<limit
		if m.visible:
			m.position=route.pos(y+distance,lane)+Vector3(0,.045,0)
			m.rotation.y=route.heading(y+distance)
	# Fixed rear-facing caution chevrons on an existing adjacent game lane.
	# Never reconstruct another vehicle path or recommend a lane change.
	var aligned:bool=enabled and absf(offset-lane)<.75
	for side in [-1,1]:
		var group:Array[Node3D]=amber_left if side==-1 else amber_right
		var adjacent_lane:float=lane+side*ADJACENT_LANE_OFFSET
		var lane_exists:bool=absf(adjacent_lane)<=3.5
		var show_side:bool=aligned and lane_exists and (left if side==-1 else right)
		for i in range(group.size()):
			var marker:Node3D=group[i]
			var distance:float=AMBER_MARKS[i]
			marker.visible=show_side and y+distance<limit
			if marker.visible:
				marker.position=route.pos(y+distance,adjacent_lane)+Vector3(0,.047,0)
				marker.rotation.y=route.heading(y+distance)
func hide_cues()->void:
	left=false;right=false;clear_lane=false
	for m in markers+amber_left+amber_right:m.hide()
