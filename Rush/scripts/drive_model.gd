extends RefCounted
## Arcade tuning, NOT vehicle-spec driving advice. SI units throughout.
const MAX_SPEED_MPS:=22.0
const THROTTLE_MPS2:=2.0
const BRAKE_MPS2:=6.7
const COAST_MPS2:=0.24

static func next_speed(current:float,gas:bool,brake:bool,condition:float,dt:float)->float:
	var v:=maxf(0.0,current)
	var t:=maxf(dt,0.0)
	var health:=clampf(condition/100.0,0.0,1.0)
	if brake:
		# Brake always wins, including simultaneous touches.
		return maxf(0.0,v-BRAKE_MPS2*t)
	if not gas:
		return maxf(0.0,v-COAST_MPS2*t)
	var vmax:=MAX_SPEED_MPS*(.55+.45*health)
	var accel:=THROTTLE_MPS2*(.35+.65*health)
	if v>vmax:
		# No instantaneous drop and no per-tick speed multiplier.
		return move_toward(v,vmax,COAST_MPS2*t)
	return minf(vmax,v+accel*t)

static func distance_step(before:float,after:float,dt:float)->float:
	return 0.5*(maxf(0.0,before)+maxf(0.0,after))*maxf(dt,0.0)

## Presentation telemetry from committed gameplay. The original kinematic model
## has no wheel rigid-body/torque solver, so grip/slip and impact impulses are
## explicitly game estimates, never measured vehicle performance.
static func effect_telemetry(before:float,after:float,dt:float,steer:float,gas:bool,brake:bool,wetness:float,surface:String,road_hit:float)->Dictionary:
	var accel:float=(after-before)/maxf(dt,.001)
	var grip:float=(.82 if surface=="concrete" else 1.0)*(1.0-.48*clampf(wetness,0.0,1.0))
	var normalized_speed:float=clampf(after/MAX_SPEED_MPS,0.0,1.0)
	var brake_load:float=clampf(-accel/BRAKE_MPS2,0.0,1.0) if brake else 0.0
	var yaw_load:float=absf(steer)*normalized_speed*.66
	var slip:float=clampf((yaw_load+brake_load*normalized_speed*.7+float(gas and not brake)*normalized_speed*.15)/maxf(grip,.3)-.32,0,1)
	return {"acceleration":accel,"grip":grip,"slip":slip,"braking":brake_load,"surface":surface,"road_hit":road_hit,"wetness":wetness,"throttle":1.0 if gas and not brake else 0.0}

static func impact_event(relative_speed:float,player_mass:float,actor_mass:float,material:String,dt:float)->Dictionary:
	var reduced_mass:float=player_mass*actor_mass/maxf(player_mass+actor_mass,1.0)
	var impulse:float=reduced_mass*maxf(relative_speed,0.0)
	# Estimated collision impulse of abstract rigid-body pair. Base damage is unchanged.
	var force:float=impulse/maxf(dt,.0167)
	var severity:float=clampf(.45*relative_speed/16.0+.55*force/maxf(player_mass*500.0,1.0),.08,1.0)
	return {"relative_speed":relative_speed,"impulse_ns":impulse,"force_n":force,"material":material,"severity":severity}
