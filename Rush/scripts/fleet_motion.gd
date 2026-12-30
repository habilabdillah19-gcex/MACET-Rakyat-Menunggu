extends RefCounted

const MODELS := ["sedan","van","truck","carry_pickup"]
const PALETTE := ["f4f3ef","384855","aab3ba","24292e","794038","e3e0d7"]
var front:Node3D
var rear:Node3D
var angle:=0.0

func _init(body:Node3D)->void:
	front=body.find_child("FrontAxle",true,false)
	rear=body.find_child("RearAxle",true,false)

func advance(meters:float)->void:
	if meters<=0.0:return
	# Forward is local -Z for both lanes. Axle height gives loaded tire radius.
	angle=wrapf(angle-meters/front.position.y,-PI,PI)
	front.rotation.x=angle
	rear.rotation.x=angle
