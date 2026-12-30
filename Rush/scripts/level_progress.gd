extends RefCounted
const MAX_LEVEL:=20
var path:String
var cfg:=ConfigFile.new()
func _init(file_path:String="user://totwuk_level_progress.cfg")->void:
	path=file_path
	cfg.load(path)
func unlocked(role:String)->int:
	return clampi(int(cfg.get_value(role,"unlocked",1)),1,MAX_LEVEL)
func can_select(role:String,id:int)->bool:
	return role in ["warga","patwal","ambulans","arcade_rakyat","arcade_patwal"] and id>=1 and id<=unlocked(role)
func medal(role:String,id:int)->int:
	return clampi(int(cfg.get_value(role,"level_%d_medal" % id,0)),0,3)
func complete(role:String,id:int,grade:int)->bool:
	if not can_select(role,id) or grade<1 or grade>3:return false
	var snapshot:String=cfg.encode_to_text()
	cfg.set_value(role,"level_%d_medal" % id,maxi(medal(role,id),grade))
	cfg.set_value(role,"unlocked",maxi(unlocked(role),mini(MAX_LEVEL,id+1)))
	if cfg.save(path)==OK:return true
	var restored:=ConfigFile.new()
	restored.parse(snapshot)
	cfg=restored
	return false
static func grade(role:String,passed:bool,safety:float,condition:float,elapsed:float,budget:float)->int:
	if role not in ["warga","patwal","ambulans","arcade_rakyat","arcade_patwal"] or not passed or not is_finite(safety) or not is_finite(condition) or not is_finite(elapsed) or not is_finite(budget) or elapsed<0 or safety<80 or condition<75:return 0
	if role in ["patwal","ambulans"] and elapsed>=budget:return 0
	if safety>=95 and condition>=99.9 and (role not in ["patwal","ambulans"] or elapsed<=budget*.85):return 3
	if safety>=90 and condition>=90 and (role not in ["patwal","ambulans"] or elapsed<=budget*.95):return 2
	return 1
