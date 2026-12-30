extends RefCounted
## Deterministic fictional game traffic. No real-world escort behavior model.
## All road users follow the same generic spacing constraints; ambient siren events
## have an independent cruise timeline and are not a target/obstruction objective.
const FRONT_LIMIT:=448.0
const REAR_LIMIT:=-256.0
const MIN_CLEARANCE:=0.8

static func direction(a:Dictionary)->float:
	return -1.0 if bool(a.get("opp",false)) else 1.0

static func advance(actors:Array[Dictionary], player_sample:Dictionary, dt:float, elapsed:float, front_limit:float=FRONT_LIMIT)->Dictionary:
	var snapshot:Dictionary={}
	for a in actors:
		var id:int=int(a.id)
		var dir:float=direction(a)
		snapshot[id]={"id":id,"s":dir*float(a.y),"v":absf(float(a.speed)),"lane":float(a.lane),
			"length":float(a.length),"width":float(a.get("width",1.85)),"dir":dir,"cruise":absf(float(a.cruise)),"phase":float(a.phase),
			"fictional":bool(a.fictional),"active":bool(a.get("active",true))}
	# Player is a generic road body, not an escort-specific obstacle or target.
	var pvalid:bool=not player_sample.is_empty()
	var ps:float=float(player_sample.get("previous_y",0.0))
	var pn:float=float(player_sample.get("next_y",ps))
	var pv:float=maxf(0.0,float(player_sample.get("speed",0.0)))
	var pl:float=float(player_sample.get("lane",0.0))
	var plen:float=float(player_sample.get("length",4.15))
	var pw:float=float(player_sample.get("width",1.675))
	var output:Dictionary={}
	var order:Array[Dictionary]=[]
	for item in snapshot.values():
		order.append(item)
	# Leading actor's committed next position is resolved before its followers.
	# Stable id tie-break -> result independent of array storage order.
	order.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		if a.dir!=b.dir:return a.dir>b.dir
		if is_equal_approx(a.s,b.s):return a.id<b.id
		return a.s>b.s)
	for a in order:
		var id:int=a.id
		var pos:float=a.s
		var old_v:float=a.v
		var dir:float=a.dir
		if not a.active:
			output[id]={"y":dir*pos,"speed":0.0,"active":false}
			continue
		var leader_id:int=-1
		var gap:float=INF
		var lead_v:float=old_v
		var lead_half:float=0.0
		var lead_next:float=INF
		for b in order:
			if a.id==b.id or not b.active or a.dir!=b.dir or absf(a.lane-b.lane)>(a.width+b.width)*.5+.12:continue
			var ds:float=b.s-pos
			if ds<=0.00001:continue
			var edge_gap:float=ds-(a.length+b.length)*.5
			if edge_gap<gap:
				gap=edge_gap;leader_id=b.id;lead_v=b.v;lead_half=b.length*.5
				lead_next=dir*float(output[b.id].y) if output.has(b.id) else b.s+b.v*dt
		if pvalid and dir>0 and absf(a.lane-pl)<(a.width+pw)*.5+.12 and ps>pos+0.00001:
			var pgap:float=ps-pos-(a.length+plen)*.5
			if pgap<gap:
				gap=pgap;leader_id=-2;lead_v=pv;lead_half=plen*.5;lead_next=pn
		# NPC cruise speed changes are purely abstract tuning. No tracking or
		# targeting of real escorts. All actors get the same collision-spacing rules.
		var target:float=a.cruise
		if not a.fictional:target*=.72+.28*cos(elapsed*.38+float(a.phase))
		if leader_id!=-1:
			var desired_gap:float=3.0+old_v*.65
			target=minf(target,maxf(0.0,lead_v+(gap-desired_gap)*.65))
		var next_v:float=move_toward(old_v,target,(2.0 if target>old_v else 6.5)*dt)
		var next_s:float=pos+(old_v+next_v)*.5*dt
		if leader_id!=-1:
			var ceiling:float=lead_next-a.length*.5-lead_half-MIN_CLEARANCE
			if next_s>ceiling:
				next_s=maxf(pos,ceiling)
				next_v=minf(next_v,maxf(0.0,(next_s-pos)/maxf(dt,.000001)))
		var yy:float=next_s*dir
		# Finite road slice: retire actors at boundary rather than wrapping into view.
		var active:bool=yy<=front_limit and yy>=REAR_LIMIT
		output[id]={"y":yy,"speed":next_v*dir if active else 0.0,"active":active}
	return output
