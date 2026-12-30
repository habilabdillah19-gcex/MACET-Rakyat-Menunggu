extends Node
const Progress=preload("res://scripts/level_progress.gd")
var mode:String="warga"
var menu_selected:bool=false
var sound_enabled:bool=true
var reduce_motion:=false
var fx_intensity:float=1.0
var fx_quality:int=0
var switch_stage:int=0
var selected_level:int=1
var config:Dictionary={}
var levels:Array=[]
var progress:RefCounted
var legacy_audit:=false
var level_audit:=false
func _ready()->void:
	# Prevent summed siren, engine, traffic and impact transients from digitally clipping.
	var limiter:=AudioEffectHardLimiter.new()
	limiter.pre_gain_db=-3.0
	limiter.ceiling_db=-1.2
	limiter.release=.12
	AudioServer.add_bus_effect(0,limiter)
	config=JSON.parse_string(FileAccess.get_file_as_string("res://data/game_modes.json"))
	levels=JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json")).levels
	var args:=OS.get_cmdline_user_args()
	level_audit=args.has("--level-audit")
	for key in ["--smoke","--gameplay-audit","--dual-mode-audit","--camera-audit","--hud-audit","--switch-audit"]:
		if args.has(key):legacy_audit=true
	var path:String="user://test_lvl_progress.cfg" if legacy_audit or level_audit else "user://totwuk_level_progress.cfg"
	if legacy_audit or level_audit:DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	progress=Progress.new(path)
	if not legacy_audit and not level_audit:
		var fx_cfg:=ConfigFile.new()
		if fx_cfg.load("user://rush_fx_settings.cfg")==OK:
			reduce_motion=bool(fx_cfg.get_value("effects","reduced_motion",false))
			sound_enabled=bool(fx_cfg.get_value("effects","sound_enabled",true))
			fx_intensity=clampf(float(fx_cfg.get_value("effects","intensity",1.0)),.4,1.0)
			fx_quality=clampi(int(fx_cfg.get_value("effects","quality",0)),0,3)
func select_mode(key:String)->bool:
	if not config.has(key):return false
	if not (legacy_audit or level_audit) and key not in ["ambulans","patwal"]:return false
	mode=key
	selected_level=1
	menu_selected=true
	return true
func select_level(id:int)->bool:
	if not progress.can_select(mode,id):return false
	selected_level=id
	return true
func profile()->Dictionary:
	return levels[selected_level-1]
func style()->String:
	return str(config.get(mode,{}).get("scenario","service" if mode=="patwal" else "civilian"))
func driver_role()->String:
	return "patwal" if mode in ["patwal","arcade_patwal"] else "warga"
func use_destination()->bool:
	return mode in ["ambulans","patwal"] and not legacy_audit and (not level_audit or OS.get_cmdline_user_args().has("--destination-audit"))
func current()->Dictionary:
	var c:Dictionary=config.get(mode,config.get("warga",{})).duplicate(true)
	if not legacy_audit:
		var p:Dictionary=profile()
		match style():
			"ambulance":
				c["target_distance"]=float(p.ambulance_distance_m)
				c["mission_time_budget"]=float(p.ambulance_budget_seconds)
			"arcade":
				c["target_distance"]=float(p.arcade_distance_m)
				c["mission_time_budget"]=float(p.arcade_budget_seconds)
				c["race_npcs"]=int(p.race_npcs)
			"service":
				c["target_distance"]=float(p.patwal_distance_m)
				c.mission_distance=float(p.patwal_distance_m)
				c.mission_time_budget=float(p.patwal_budget_seconds)
			_:
				c["target_distance"]=float(p.rakyat_distance_m)
	if use_destination():
		var dest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/destinations_osm.json"))
		c["main_target_distance"]=float(c.target_distance)
		c["spawn_station"]=float(dest.junction_station)-float(c.target_distance)
		c["target_distance"]=float(c.target_distance)+float(dest.access_length_m)
		c["mission_distance"]=c.target_distance
		c["mission_time_budget"]=float(c.mission_time_budget)+float(dest.extra_budget_seconds)
		c["destination"]=dest[mode].name
	return c


func save_fx_settings()->void:
	if legacy_audit or level_audit:return
	var cfg:=ConfigFile.new()
	cfg.set_value("effects","reduced_motion",reduce_motion)
	cfg.set_value("effects","intensity",fx_intensity)
	cfg.set_value("effects","quality",fx_quality)
	cfg.set_value("effects","sound_enabled",sound_enabled)
	var err:=cfg.save("user://rush_fx_settings.cfg")
	if err!=OK:push_warning("FX settings could not be saved: "+error_string(err))
