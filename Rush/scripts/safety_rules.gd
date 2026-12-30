extends RefCounted
## Arcade scoring and bounding-box contact checks, not physical road-safety calculations.
static func overlaps(player_x:float,player_y:float,player_width:float,player_length:float,actor_x:float,actor_y:float,actor_width:float,actor_length:float)->bool:
	return absf(player_x-actor_x)<(player_width+actor_width)*.5 and absf(player_y-actor_y)<(player_length+actor_length)*.5
static func closing_risk(speed:float,other_speed:float,edge_gap:float)->bool:
	# Stationary or paced queue movement must not drain the score.
	return speed>1.0 and speed>other_speed+.65 and edge_gap>=0 and edge_gap<maxf(2.0,speed*.70)
