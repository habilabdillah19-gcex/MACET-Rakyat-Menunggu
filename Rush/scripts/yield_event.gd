extends RefCounted
## Optional fictional traffic courtesy animation. Never forces a vehicle through.
## Only an already-assigned scripted NPC may choose to shift into a clear game lane.
## Uses abstract collision bounds, not real-world traffic/escort procedures.
static func may_move(candidate:Dictionary,actors:Array[Dictionary],destination:float,player:Dictionary)->bool:
	if not candidate.active or candidate.opp or candidate.fictional:return false
	# Check swept lateral body extents, not just centre points. Also reserve
	# a moving NPC's committed corridor so two animations cannot converge.
	var lo:float=minf(float(candidate.lane),destination)
	var hi:float=maxf(float(candidate.lane),destination)
	var cw:float=float(candidate.get("width",1.85))
	for other in actors:
		if other.id==candidate.id or not other.active or other.opp:continue
		var ow:float=float(other.get("width",1.85))
		var margin:float=(cw+ow)*.5+.18
		var other_lo:float=float(other.lane)
		var other_hi:float=other_lo
		if other.get("courtesy_state","")=="moving":
			other_lo=minf(other_lo,float(other.get("courtesy_target",other_lo)))
			other_hi=maxf(other_hi,float(other.get("courtesy_target",other_hi)))
		if other_hi<lo-margin or other_lo>hi+margin:continue
		var relative:float=absf(float(candidate.get("speed",0))-float(other.get("speed",0)))
		if absf(float(other.y)-float(candidate.y))<(float(other.length)+float(candidate.length))*.5+2.5+relative*.6:return false
	if not player.is_empty():
		var p_margin:float=(cw+float(player.get("width",1.675)))*.5+.18
		if float(player.lane)>=lo-p_margin and float(player.lane)<=hi+p_margin:
			var relative:float=absf(float(candidate.get("speed",0))-float(player.get("speed",0)))
			if absf(float(player.y)-float(candidate.y))<(float(player.length)+float(candidate.length))*.5+3.0+relative*.7:return false
	return true
