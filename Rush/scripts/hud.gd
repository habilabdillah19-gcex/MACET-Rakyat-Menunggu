extends Control
var route_map:Dictionary={}
signal control_changed(key: String, pressed: bool)
signal action_pressed(key: String)
signal glance_changed(amount: float)
signal steering_changed(amount: float)
var role:String="warga"
var play_style:String="civilian"
var warning_available:=false
var camera_mode:int=0
var steering_id:int=-999
var steer_value:float=0.0
var steer_visual:float=0.0
var sound_on:bool=true
var fx_available:=false
var reduced_motion:=false
var fx_intensity:float=1.0
var fx_quality:int=0
var glyphs:Dictionary={}
var speed_instrument:bool=false
var celebration_title:String="REKOR BARU!"
var celebration_value:String=""
var glance_active:=false
var glance_id:int=-999
var glance_start:Vector2=Vector2.ZERO

var state := {"distance":0.0,"speed":0.0,"safety":100.0,"stress":0.0,"condition":100.0,"level":1,"left":false,"right":false,"paused":false,"best":0.0,"warning":false,"done":false}
var buttons := {}
var touches := {}
var title_font:Font
var safe:=Rect2()
var portrait:=true
var help_open:=false
var celebration_time:float=0
var celebration_count:int=0
var confetti:Array[Dictionary]=[]
var celebration_distance:float=0
var rng:=RandomNumberGenerator.new()
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_font=ThemeDB.fallback_font
	for key in ["left","right","gas","brake","throttle","lever","sign_l","sign_r","horn","warning","pause","play","rotate","sound","mute","help","menu","camera","restart","route","clock","shield","cup","handlebar","steering_wheel"]:
		glyphs[key]=load("res://assets/icons/"+key+".svg")
	resized.connect(_layout)
	_layout()

func _layout()->void:
	var w:float=size.x
	var h:float=size.y
	if w<10 or h<10:return
	portrait=h>w
	var m:float=clampf(minf(w,h)*.025,12,24)
	safe=Rect2(m,m,w-2*m,h-2*m)
	var r:float=clampf(minf(w,h)*.066,30,52)
	var by:float=h-m-r-17
	var sr:float=r*.68
	var tx:float=w-m-19
	buttons={"steer":Vector3(m+1.37*r,by-.25*r,1.37*r),
		"gas":Vector3(w-m-r,by-2.18*r,r),"brake":Vector3(w-m-r,by,r),
		"sign_l":Vector3(w*.5-.84*r,by,sr),"sign_r":Vector3(w*.5+.84*r,by,sr),
		"horn":Vector3(w*.5-(.82*r if warning_available else 0.0),by-1.76*r,sr),
		"pause":Vector3(tx,m+20,19),"rotate":Vector3(tx-45,m+20,19),
		"sound":Vector3(tx-90,m+20,19),"help":Vector3(tx-135,m+20,19),
		"menu":Vector3(tx-180,m+20,19),"camera":Vector3(tx-225,m+20,19)}
	if warning_available:buttons["warning"]=Vector3(w*.5+.82*r,by-1.76*r,sr)
	if state.get("done",false):
		buttons["restart"]=Vector3(w*.5-42 if state.get("stage_result","")=="completed" else w*.5,h*.50,35)
		if state.get("stage_result","")=="completed" and state.level<20 and state.get("saved",false):buttons["next"]=Vector3(w*.5+42,h*.50,35)
	if not portrait:
		buttons["gas"]=Vector3(w-m-r,by,r)
		buttons["brake"]=Vector3(w-m-3.12*r,by,r)
	queue_redraw()

func celebrate(distance:float)->void:
	celebration_distance=distance
	celebration_title="REKOR BARU!"
	celebration_value="%d m" % distance
	celebration_count+=1
	celebration_time=2.6
	confetti.clear()
	rng.seed=473+celebration_count
	for i in range(92):
		confetti.append({"p":Vector2(size.x*.5+float(rng.randf_range(-70,70)),size.y*.29),"v":Vector2(rng.randf_range(-470,470),rng.randf_range(-410,-160)),"c":[Color("ffdb63"),Color("f6855d"),Color("59e6c0"),Color("f5f3dc")][i%4],"angle":rng.randf_range(0.0,TAU)})
	queue_redraw()
func celebrate_mission(seconds:float,is_record:bool)->void:
	celebrate(seconds)
	celebration_title="REKOR MISI!" if is_record else "MISI SELESAI!"
	celebration_value="%.1f detik" % seconds

func _process(dt:float)->void:
	if celebration_time>0:
		celebration_time=maxf(0,celebration_time-dt)
		for part in confetti:
			part.p+=part.v*dt
			part.v+=Vector2(0,380)*dt
			part.angle+=dt*3
		queue_redraw()
func _draw()->void:
	if safe.size.x<=0:return
	var w:=size.x
	var h:=size.y
	var m:=safe.position.x
	var ivory:=Color("f8f6ed")
	var amber:=Color("ffd56b")
	var mint:=Color("a0efc6")
	var sky_text:Color=ivory if state.get("night",false) or (portrait and role=="warga") else Color("18313a")
	var sky_best:Color=amber if state.get("night",false) or (portrait and role=="warga") else Color("7c4804")
	var sky_safe:Color=mint if state.get("night",false) or (portrait and role=="warga") else Color("075e48")
	# Destination service HUD has non-overlapping fixed baselines; legacy
	# screens retain their own layout. World incident label stays 3D.
	if state.has("destination"):
		_draw_service_telemetry(w,h,m,sky_text,sky_best,sky_safe,ivory,amber,mint)
	else:
		# Compact telemetry; main speed readout belongs to the physical instrument in bike POV.
		var hero:Color=sky_text
		if play_style=="ambulance":
			_glyph("route",Vector2(m+11,m+12),19,hero)
			_label(Vector2(m+27,m+21),("TIBA" if state.get("destination_arrived",false) else "%d m lagi" % state.destination_remaining) if state.has("destination") else "%d / %d m" % [state.distance,state.get("target",120)],25,hero)
			_glyph("clock",Vector2(m+10,m+43),18,sky_best)
			_label(Vector2(m+25,m+49),"%02d:%02d" % [int(state.get("remaining",60))/60,int(state.get("remaining",60))%60],15,sky_best)
			var patient_color:Color=Color("ff9383") if state.get("patient_stability",100)<35 else mint
			_label(Vector2(m+103,m+49),"PASIEN %d%%" % state.get("patient_stability",100),14,patient_color)
			if state.has("comfort"):
				_label(Vector2(m+2,m+89),"NYAMAN %d%%" % state.comfort,14,mint if state.comfort>70 else amber)
				if state.get("rough_active",false):_label(Vector2(m+112,m+89),"GUNCANGAN",13,Color("ff9383"))
			if state.get("mission","running")=="failed":_center(Vector2(w*.5,h*.32),"WAKTU PASIEN HABIS" if state.get("patient_stability",100)<=0 else "MISI GAGAL",24,amber)
			elif state.get("mission","running")=="completed":_center(Vector2(w*.5,h*.34),"PASIEN TIBA · %d POIN" % state.get("mission_score",0),20,mint)
		elif play_style=="arcade":
			_glyph("cup",Vector2(m+11,m+12),21,sky_best)
			_label(Vector2(m+27,m+21),"POS %d/%d" % [state.get("race_rank",1),state.get("race_total",1)],25,hero)
			_label(Vector2(m+2,m+47),"%d / %d m" % [state.distance,state.get("target",140)],16,sky_safe)
			_label(Vector2(m+124,m+47),"%02d:%02d" % [int(state.get("remaining",95))/60,int(state.get("remaining",95))%60],15,sky_best)
			_center(Vector2(w*.5,h*.15),"ARCADE · ARENA TERTUTUP",12,ivory)
			if state.get("mission","running")=="failed":_center(Vector2(w*.5,h*.32),"DI LUAR PODIUM / GAGAL",23,amber)
			elif state.get("mission","running")=="completed":_center(Vector2(w*.5,h*.34),"PODIUM %d · %d POIN" % [state.get("race_rank",1),state.get("mission_score",0)],20,mint)
		elif role=="patwal":
			_glyph("route",Vector2(m+11,m+12),19,hero)
			_label(Vector2(m+27,m+21),("TIBA" if state.get("destination_arrived",false) else "%d m lagi" % state.destination_remaining) if state.has("destination") else "%d / %d m" % [state.distance,state.get("target",280)],25,hero)
			_glyph("clock",Vector2(m+10,m+43),18,sky_best)
			_label(Vector2(m+25,m+49),"%02d:%02d" % [int(state.get("remaining",80))/60,int(state.get("remaining",80))%60],15,sky_best)
			_glyph("shield",Vector2(m+103,m+43),18,sky_safe)
			_label(Vector2(m+117,m+49),"%d%%" % state.safety,15,sky_safe)
			if state.get("mission","running")=="failed":_center(Vector2(w*.5,h*.30),"MISI GAGAL",24,amber)
			elif state.get("mission","running")=="completed":
				_center(Vector2(w*.5,h*.34),"SKOR %d" % state.get("mission_score",0),20,mint)
				_center(Vector2(w*.5,h*.37),"Kendaraan umum dilalui: %d" % state.get("ordinary_passed",0),15,ivory)
		else:
			if state.get("done",false):_center(Vector2(w*.5,h*.36),"LEVEL GAGAL" if state.get("stage_result","")=="failed" else "RUN SELESAI",24,amber)
			_glyph("route",Vector2(m+11,m+12),22,hero)
			_label(Vector2(m+28,m+24),("%d / %d m" % [state.get("valid_distance",state.distance),state.level_target]) if state.has("level_target") else ("%d m" % state.get("valid_distance",state.distance)),25,hero)
			_glyph("cup",Vector2(m+11,m+44),18,sky_best)
			_label(Vector2(m+26,m+50),"%d m" % state.best,15,sky_best)
			_glyph("shield",Vector2(m+104,m+44),18,sky_safe)
			_label(Vector2(m+118,m+50),"%d%%" % state.safety,15,sky_safe)
		if play_style in ["service","ambulance"] and not state.get("done",false):
			var rush_time:float=float(state.get("remaining",100))
			if rush_time<15:
				_label(Vector2(m+205,m+49),"WAKTU KRITIS",13,Color("ff885e"))
			if state.warning and state.has("courtesy"):
				var c:Dictionary=state.courtesy
				var line_y:float=m+(93 if camera_mode==0 and speed_instrument else 127)
				if play_style=="ambulance":line_y+=15
				_label(Vector2(m+2,line_y),"RUANG %d  ·  TETAP %d  ·  DILEWATI %d" % [c.yielded,c.stayed,state.get("ordinary_passed",0)],12,sky_safe)
				_label(Vector2(m+2,line_y+17),"MEMBERI RUANG…" if c.moving>0 else ("MENUNGGU RUANG" if c.waiting>0 else "STROBO AKTIF"),11,sky_best)
		if state.has("destination"):
			if not state.get("done",false):
				var et:float=float(state.get("elapsed",0))
				var bt:float=float(state.get("best_time",0))
				_label(Vector2(m+2,m+65),"TEMPO %.1f s" % et + (" · BEST %.1f s" % bt if bt>0 else ""),12,sky_best)
			var dest_y:float=m+(130 if camera_mode==0 and speed_instrument else 166)
			if play_style=="ambulance":dest_y+=14
			_label(Vector2(m+2,dest_y),"%s  ·  %d m" % [state.destination,state.destination_remaining],16,sky_safe)
			_label(Vector2(m+2,dest_y+20),str(state.destination_guidance),13,sky_best)
			if not str(state.destination_failure).is_empty():_center(Vector2(w*.5,h*.27),str(state.destination_failure),18,Color("ff9383"))
		if state.has("incident") and not state.incident.is_empty() and not state.get("done",false):
			_center(Vector2(w*.5,h*.18),str(state.incident.kind)+" · "+str(int(state.incident.distance))+" m",16,amber)
		if route_map.has("forward") and state.has("station"):
			_draw_route_inset(w,m,ivory,mint,amber)
		if state.has("stage_result"):
			_label(Vector2(m+2,m+79 if state.has("destination") else m+70),"LV %02d" % state.level,14,hero)
			if state.stage_result!="running":
				var medal_text:String=["GAGAL","PERUNGGU","PERAK","EMAS"][int(state.get("medal",0))]
				_center(Vector2(w*.5,h*.41),medal_text,23,ivory if state.medal==2 else (amber if state.medal>0 else Color("ff8e85")))
				if state.stage_result=="completed" and not state.get("saved",false):_center(Vector2(w*.5,h*.45),"PROGRES BELUM TERSIMPAN",14,Color("ff8e85"))
		# Exterior views have no physical dash; small speed readout stays in upper telemetry.
		if not (camera_mode==0 and speed_instrument):
			_label(Vector2(m+2,m+104 if state.has("stage_result") else m+85),"%d" % state.speed,32,hero)
			var sw:float=title_font.get_string_size("%d" % state.speed,HORIZONTAL_ALIGNMENT_LEFT,-1,32).x
			_label(Vector2(m+sw+8,m+104 if state.has("stage_result") else m+85),"km/h",12,hero)
	if state.condition<100:
		var crack:=Vector2(w*.82,h*.34)
		for i in range(5):
			var dir:=Vector2.from_angle(float(i)*TAU/5+.38)
			draw_polyline(PackedVector2Array([crack,crack+dir*30,crack+dir.rotated(.22)*65,crack+dir*100]),Color(.91,.96,1,.35),1,true)
	for k in buttons:
		var p:Vector3=buttons[k]
		var c:=Vector2(p.x,p.y)
		var on:bool=(k=="steer" and steering_id!=-999) or touches.values().has(k) or (k=="sign_l" and state.left) or (k=="sign_r" and state.right) or (k=="warning" and state.warning)
		var top:bool=k in ["pause","rotate","sound","help","menu","camera"]
		var active_color:Color=Color("77ded1") if k in ["gas","steer"] else (Color("ff8e85") if k=="brake" else amber)
		var icon_color:Color=active_color if on else ivory
		var visual_radius:float=p.z*.78
		var box:=StyleBoxFlat.new()
		box.bg_color=Color(.04,.08,.11,.56 if not top else .40) if not on else Color(active_color.r*.20,active_color.g*.20,active_color.b*.20,.82)
		box.set_corner_radius_all(roundi(visual_radius*.50))
		draw_style_box(box,Rect2(c-Vector2.ONE*visual_radius,Vector2.ONE*visual_radius*2))
		var key:String="right" if k=="next" else k
		if k=="gas" and role=="patwal":key="throttle"
		if k=="brake" and role=="patwal":key="lever"
		if k=="pause" and state.paused:key="play"
		if k=="sound" and not sound_on:key="mute"
		if k=="steer":
			key="handlebar" if role=="patwal" else "steering_wheel"
			# A single analog control: the visible glyph rotates while the touch area stays fixed.
			draw_set_transform(c,steer_visual*.68)
			_glyph(key,Vector2.ZERO,visual_radius*1.48,icon_color)
			draw_set_transform(Vector2.ZERO)
		else:_glyph(key,c,visual_radius*1.27,icon_color)
		if k=="camera":
			for i in range(3):draw_circle(c+Vector2((i-1)*6,visual_radius+4),1.8,ivory if i==camera_mode else Color(ivory.r,ivory.g,ivory.b,.28))
	_center(Vector2(w*.5,h-4),"© OpenStreetMap contributors · ODbL",10,ivory)
	if help_open:
		draw_rect(Rect2(0,0,w,h),Color(.02,.027,.035,.92))
		_center(Vector2(w*.5,h*(.15 if fx_available else .23)),"KONTROL",30,amber)
		var lines:Array[Array]=[["throttle" if role=="patwal" else "gas","Gas — tambah kecepatan"],["lever" if role=="patwal" else "brake","Rem — perlambat / berhenti"],["handlebar" if role=="patwal" else "steering_wheel","Geser atau tahan kemudi"],["sign_l","Sein kiri / kanan"],["horn","Klakson"],["rotate","Rotasi layar"],["camera","Kamera: POV / dekat / jauh"],["sound","Suara on/off"]]
		if warning_available:lines.append(["warning","Lampu peringatan fiktif"])
		else:lines.append(["route","Hijau: lajur saat ini; kuning: lajur samping terisi"])
		for i in range(lines.size()):
			var yy:float=h*(.21 if fx_available else .29)+i*minf(38,h*.044)
			_glyph(str(lines[i][0]),Vector2(w*.5-118,yy+4),24,ivory)
			_label(Vector2(w*.5-97,yy+10),str(lines[i][1]),16,ivory)
		_center(Vector2(w*.5,h*(.65 if fx_available else .73)),"Geser layar untuk menengok spion",15,ivory)
		if fx_available:
			_center(Vector2(w*.5,h*.71),"MOTION  ·  "+("RINGAN" if reduced_motion else "PENUH"),15,mint)
			_center(Vector2(w*.5,h*.77),"INTENSITAS FX  ·  %d%%" % int(fx_intensity*100),15,mint)
			_center(Vector2(w*.5,h*.83),"KUALITAS FX  ·  "+["AUTO","RENDAH","SEDANG","TINGGI"][fx_quality],15,mint)
		_center(Vector2(w*.5,h*(.92 if fx_available else .82)),"Ketuk untuk kembali",18,amber)
	if celebration_time>0:
		var a:float=minf(1.0,celebration_time/.6)
		var age:float=2.6-celebration_time
		var scale:float=1.0+maxf(0.0,.25-age)*1.3
		var origin:=Vector2(w*.5,h*.27)
		draw_arc(origin,80+age*125,0,TAU,64,Color(1,.82,.26,a*.65),4,true)
		for part in confetti:
			var c:Color=part.c;c.a=a
			var p:Vector2=part.p
			var dir:=Vector2.from_angle(part.angle)*7
			draw_line(p-dir,p+dir,c,4,true)
		_center(origin+Vector2(0,8),celebration_title,int(38*scale),Color(1,.82,.25,a))
		_center(origin+Vector2(0,42),celebration_value,25,Color(1,1,.95,a))
func _draw_service_telemetry(w:float,h:float,m:float,hero:Color,amber_text:Color,safe_text:Color,ivory:Color,amber:Color,mint:Color)->void:
	var is_ambulance:bool=play_style=="ambulance"
	var dark:bool=state.get("night",false) or (portrait and role=="warga" and camera_mode==0)
	hero=ivory if dark else Color("18313a")
	amber_text=amber if dark else Color("754504")
	safe_text=mint if dark else Color("075240")
	_glyph("route",Vector2(m+11,m+13),20,hero)
	_label(Vector2(m+27,m+23),"TIBA" if state.get("destination_arrived",false) else "%d m lagi" % state.destination_remaining,25,hero)
	_glyph("clock",Vector2(m+10,m+44),18,amber_text)
	var t:int=maxi(0,int(state.get("remaining",0)))
	_label(Vector2(m+25,m+49),"%02d:%02d" % [t/60,t%60],15,amber_text)
	if is_ambulance:
		_label(Vector2(m+102,m+49),"PASIEN %d%%" % state.get("patient_stability",100),14,Color("ff9383") if state.get("patient_stability",100)<35 else safe_text)
	else:
		_glyph("shield",Vector2(m+101,m+42),17,safe_text)
		_label(Vector2(m+113,m+49),"%d%%" % state.safety,15,safe_text)
	_label(Vector2(m+2,m+68),"TEMPO %.1f s" % float(state.get("elapsed",0)),12,amber_text)
	_label(Vector2(m+133,m+68),"LV %02d" % int(state.get("level",1)),13,hero)
	var row:float=m+87
	if is_ambulance and state.has("comfort"):
		_label(Vector2(m+2,row),"NYAMAN %d%%" % state.comfort,13,safe_text if state.comfort>70 else amber_text)
		if state.get("rough_active",false):_label(Vector2(m+112,row),"GUNCANGAN",12,Color("df6958"))
		row+=19
	if not (camera_mode==0 and speed_instrument):
		row+=14
		var speed_text:String="%d" % state.speed
		_label(Vector2(m+2,row),speed_text,30,hero)
		var sw:float=title_font.get_string_size(speed_text,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x
		_label(Vector2(m+sw+8,row),"km/h",12,hero)
		row+=22
	_label(Vector2(m+2,row),str(state.destination),16,safe_text)
	row+=17
	_label(Vector2(m+2,row),str(state.destination_guidance),12,amber_text)
	row+=18
	if state.warning and state.has("courtesy") and not state.get("done",false):
		var c:Dictionary=state.courtesy
		_label(Vector2(m+2,row),"RUANG %d  ·  TETAP %d  ·  LEWAT %d" % [c.yielded,c.stayed,state.get("ordinary_passed",0)],11,safe_text)
		row+=16
	if t<15 and not state.get("done",false):_label(Vector2(m+2,row),"WAKTU KRITIS",13,Color("df6958"))
	if route_map.has("forward") and state.has("station"):_draw_route_inset(w,m,ivory,mint,amber)
	if not str(state.get("destination_failure","")).is_empty():_center(Vector2(w*.5,h*.27),str(state.destination_failure),18,Color("ff9383"))
	if state.get("mission","running")!="running":
		var completed:bool=state.mission=="completed"
		_center(Vector2(w*.5,h*.32),("PASIEN TIBA" if is_ambulance else "MISI SELESAI")+" · %d POIN" % int(state.get("mission_score",0)) if completed else "MISI GAGAL",23,mint if completed else amber)
		if state.get("stage_result","running")!="running":
			var medal_text:String=["GAGAL","PERUNGGU","PERAK","EMAS"][int(state.get("medal",0))]
			_center(Vector2(w*.5,h*.41),medal_text,23,ivory if state.medal==2 else (amber if state.medal>0 else Color("ff8e85")))
			if completed and not state.get("saved",false):_center(Vector2(w*.5,h*.45),"PROGRES BELUM TERSIMPAN",14,Color("ff8e85"))

func _glyph(key:String,at:Vector2,diameter:float,col:Color)->void:
	if glyphs.has(key) and glyphs[key]!=null:
		draw_texture_rect(glyphs[key],Rect2(at-Vector2.ONE*diameter*.5,Vector2.ONE*diameter),false,col)
func _label(at:Vector2,t:String,sz:int,col:Color)->void:draw_string(title_font,at,t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)
func _center(at:Vector2,t:String,sz:int,col:Color)->void:
	var tw:=title_font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	_label(at-Vector2(tw*.5,0),t,sz,col)
func _input(ev:InputEvent)->void:
	if ev is InputEventScreenTouch:
		if ev.pressed and not ev.canceled:_press(ev.index,ev.position)
		else:_release(ev.index)
	elif ev is InputEventScreenDrag and ev.index==steering_id:
		_update_steering(ev.position)
		get_viewport().set_input_as_handled()
	elif ev is InputEventScreenDrag and ev.index==glance_id:
		glance_changed.emit(clampf((ev.position.x-glance_start.x)/120.0,-1.0,1.0))
	elif ev is InputEventMouseMotion and steering_id==-1 and ev.device!=InputEvent.DEVICE_ID_EMULATION:
		_update_steering(ev.position)
	elif ev is InputEventMouseMotion and glance_active and glance_id==-1 and ev.device!=InputEvent.DEVICE_ID_EMULATION:
		glance_changed.emit(clampf((ev.position.x-glance_start.x)/120.0,-1.0,1.0))
	elif ev is InputEventMouseButton and ev.button_index==MOUSE_BUTTON_LEFT and not OS.has_feature("mobile") and ev.device!=InputEvent.DEVICE_ID_EMULATION:
		if ev.pressed:_press(-1,ev.position)
		else:_release(-1)
func _press(id:int,at:Vector2)->void:
	if help_open:
		if fx_available:
			for entry in [["motion_fx",.68],["fx_intensity",.74],["fx_quality",.80]]:
				if Rect2(0,size.y*float(entry[1]),size.x,size.y*.06).has_point(at):
					action_pressed.emit(str(entry[0]))
					queue_redraw();get_viewport().set_input_as_handled();return
		help_open=false
		action_pressed.emit("help_close")
		queue_redraw();get_viewport().set_input_as_handled();return
	for k in buttons:
		var p:Vector3=buttons[k]
		if at.distance_to(Vector2(p.x,p.y))<=p.z:
			if (state.get("paused",false) or state.get("done",false)) and k in ["steer","gas","brake","sign_l","sign_r","horn","warning"]:
				get_viewport().set_input_as_handled();return
			if k=="steer":
				if steering_id==-999:
					steering_id=id
					_update_steering(at)
			elif k in ["gas","brake"]:
				touches[id]=k;control_changed.emit(k,true)
			else:action_pressed.emit(k)
			queue_redraw();get_viewport().set_input_as_handled();return
	if not state.get("paused",false) and not state.get("done",false) and at.y>size.y*.10 and at.y<size.y*.65 and not glance_active:
		glance_active=true;glance_id=id;glance_start=at
func _update_steering(at:Vector2)->void:
	var b:Vector3=buttons.steer
	var value:float=clampf((at.x-b.x)/(b.z*.78),-1.0,1.0)
	steer_value=0.0 if absf(value)<.07 else value
	steering_changed.emit(steer_value)
	queue_redraw()
func _release(id:int)->void:
	if id==steering_id:
		steering_id=-999
		steer_value=0.0
		steering_changed.emit(0.0)
		queue_redraw()
	if glance_active and id==glance_id:
		glance_active=false;glance_id=-999;glance_changed.emit(0.0)
	if touches.has(id):
		var key:String=touches[id]
		touches.erase(id)
		if not touches.values().has(key):control_changed.emit(key,false)
		queue_redraw()
func clear_controls()->void:
	steering_id=-999;steer_value=0.0;steer_visual=0.0
	steering_changed.emit(0.0)
	for key in touches.values():control_changed.emit(key,false)
	touches.clear()
	glance_active=false;glance_id=-999;glance_changed.emit(0.0)
	queue_redraw()

func _draw_route_inset(w:float,m:float,ivory:Color,mint:Color,amber:Color)->void:
	var r:float=42 if portrait else 48
	var c:=Vector2(w-m-r-4,m+104)
	draw_circle(c,r,Color(.05,.09,.10,.78))
	var py:float=float(state.station)
	var px:float=float(state.get("map_x",0))
	# Local projection centered around player; actual OSM polylines clipped approximately.
	for key in ["forward","reverse","branch_osm","branch"]:
		var pts:Array=route_map.get(key,[])
		for i in range(pts.size()-1):
			var a:Array=pts[i];var b:Array=pts[i+1]
			if key=="branch" and float(b[1])<=float(route_map.private_forecourt_start_station):continue
			var lo:float=maxf(py-75,float(a[1]));var hi:float=minf(py+75,float(b[1]))
			if hi<=lo:continue
			var ax:float=lerpf(float(a[0]),float(b[0]),(lo-float(a[1]))/(float(b[1])-float(a[1])))
			var bx:float=lerpf(float(a[0]),float(b[0]),(hi-float(a[1]))/(float(b[1])-float(a[1])))
			var p1:=c+Vector2(clampf((ax-px)*.5,-r+4,r-4),-(lo-py)*.48)
			var p2:=c+Vector2(clampf((bx-px)*.5,-r+4,r-4),-(hi-py)*.48)
			draw_line(p1,p2,mint if key=="branch_osm" else (amber if key=="branch" else Color(.65,.72,.72,.8)),2.3,true)
	draw_circle(c,4.5,ivory)
	draw_arc(c,r,0,TAU,44,Color(.72,.82,.79,.8),1.2,true)
