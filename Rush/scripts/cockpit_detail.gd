extends RefCounted

# Added meshes are either in cockpit space or authored relative to the
# steering pivot. Inherit the motorcycle's 0.72 horizontal scale exactly once.
var bike:bool
var wheel:Node3D
var speed_rig:Node3D
var pointer:Node3D
var tach:Node3D
var normal:=Vector3.BACK
var up:=Vector3.UP
var right:=Vector3.RIGHT
var sleeves:Array[Node3D]=[]
var elbows:Array[Vector3]=[]
var wrists:Array[Vector3]=[]
var speed_center:=Vector3.ZERO
var rpm_center:=Vector3.ZERO

func install(cab:Node3D, motorcycle:bool)->void:
	bike=motorcycle
	wheel=cab.find_child("SteeringWheelRig",true,false)
	speed_rig=cab.find_child("SpeedNeedleRig",true,false)
	pointer=speed_rig.find_child("Speed needle",true,false)
	speed_center=speed_rig.position
	if bike:
		tach=cab.find_child("Tachometer needle",true,false)
		normal=(Vector3(0,1.62,.56)-speed_center).normalized()
		up=normal.cross(Vector3.RIGHT).normalized()
		right=up.cross(normal).normalized()
		# Source marks were laid out along global X rather than the inclined face.
		for mark in cab.get_children():
			var tag:=String(mark.name)
			if tag.begins_with("Speed tick") or tag.begins_with("Speed number") or tag.begins_with("Tachometer tick"):
				var origin:=speed_center
				if tag.begins_with("Tachometer"):origin.x+=.25
				var depth:=.039 if tag.begins_with("Speed number") else (.037 if tag.begins_with("Tachometer") else .036)
				var offset:Vector3=mark.position-origin-normal*depth
				mark.position+=(right-Vector3.RIGHT)*offset.x
		speed_center+=normal*.049
		rpm_center=speed_center+Vector3.RIGHT*.25
	for child in wheel.get_children():
		var part:=String(child.name)
		if part.begins_with("Forearm") or part.begins_with("Rider sleeve"):
			var side:=signf(child.position.x)
			sleeves.append(child)
			elbows.append(Vector3(side*.34,1.17,.48) if bike else Vector3(.367+side*.288,.80,.43))
			wrists.append(Vector3(side*.545,.063,.36) if bike else Vector3(side*.185,-.038,.087))
		elif part.begins_with("Finger") or part.begins_with("Thumb") or part.begins_with("Palm") or part.begins_with("Gloved palm") or part.begins_with("Knuckle glove"):
			child.hide()
	var path:="res://assets/models/bike_controls.glb" if bike else "res://assets/models/cab_controls.glb"
	var model:Node3D=load(path).instantiate()
	cab.add_child(model)
	for obj in model.find_children("*","MeshInstance3D",true,false):
		if String(obj.name).begins_with("Grip"):
			obj.reparent(wheel,false)
	steer(0.0)
	instruments(0.0,1100.0)

# The existing rod meshes are unit-height cylinders along local Y.
static func span(mesh:Node3D, a:Vector3, b:Vector3, diameter:float)->void:
	var delta:=b-a
	var basis:=Basis(Quaternion(Vector3.UP,delta.normalized()))
	mesh.transform=Transform3D(basis*Basis.from_scale(Vector3(diameter,delta.length(),diameter)),(a+b)*.5)

func steer(value:float)->void:
	if bike:
		wheel.rotation=Vector3(0,-value*.35,-value*.09)
	else:
		wheel.basis=Basis(Vector3(0,sin(deg_to_rad(16.0)),cos(deg_to_rad(16.0))),-value*.68)
	var inverse:=wheel.transform.affine_inverse()
	for i in range(sleeves.size()):
		span(sleeves[i],inverse*elbows[i],wrists[i],.118 if bike else .088)

func direction(fraction:float)->Vector3:
	var angle:=deg_to_rad(lerpf(-130.0,130.0,clampf(fraction,0,1)))
	return right*sin(angle)+up*cos(angle)

func instruments(kmh:float, rpm:float)->void:
	# Retain the common input rig convention. Resolve the visible needle
	# in its own calibrated dial plane, including the inclined bike cluster.
	var inv:=speed_rig.transform.affine_inverse()
	var tip:=speed_center+direction(kmh/(150.0 if bike else 160.0))*(.078 if bike else .055)
	span(pointer,inv*speed_center,inv*tip,.0048)
	if bike:
		span(tach,rpm_center,rpm_center+direction(rpm/8000.0)*.072,.0048)
