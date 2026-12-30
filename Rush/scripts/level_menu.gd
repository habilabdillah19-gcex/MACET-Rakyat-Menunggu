extends Control
var level_buttons:Dictionary={}
var banner:Label
var detail:Label
var play_button:Button
var back_button:Button
var title:Label
var choice:int=1
func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	choice=Session.progress.unlocked(Session.mode)
	title=_label("PILIH LEVEL · "+str(Session.config[Session.mode].label),31,Color("f4f3eb"))
	banner=_label("",17,Color("a1d4cc"))
	detail=_label("",15,Color("c9d6d8"))
	for i in range(1,21):
		var b:=Button.new()
		b.name="Level_%02d" % i
		b.disabled=not Session.progress.can_select(Session.mode,i)
		b.pressed.connect(func():_choose(i))
		b.add_theme_font_size_override("font_size",23)
		add_child(b)
		level_buttons[i]=b
	play_button=Button.new()
	play_button.text="MULAI  ›"
	play_button.add_theme_font_size_override("font_size",21)
	play_button.add_theme_stylebox_override("normal",_style(Color("31564d"),Color("94d9be")))
	play_button.add_theme_stylebox_override("hover",_style(Color("3a7465"),Color("ffd27a")))
	play_button.add_theme_stylebox_override("pressed",_style(Color("26443e"),Color("ffd27a")))
	play_button.pressed.connect(_start)
	add_child(play_button)
	back_button=Button.new()
	back_button.text="‹"
	back_button.add_theme_font_size_override("font_size",24)
	back_button.pressed.connect(func():get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	add_child(back_button)
	resized.connect(_layout)
	_choose(choice)
	_layout()
	if Session.level_audit:call_deferred("_audit_menu")
func _label(t:String,sz:int,col:Color)->Label:
	var x:=Label.new()
	x.text=t
	x.add_theme_font_size_override("font_size",sz)
	x.add_theme_color_override("font_color",col)
	x.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(x)
	return x
func _style(bg:Color,border:Color)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(2)
	s.set_corner_radius_all(14)
	return s
func _choose(id:int)->void:
	if not Session.select_level(id):return
	choice=id
	var p:Dictionary=Session.profile()
	var target:int=int(Session.current().get("target_distance",p.rakyat_distance_m))
	var weather:String={"clear":"Cerah","cloudy":"Mendung","light_rain":"Hujan ringan","heavy_rain":"Hujan deras"}[p.weather]
	var day:String={"day":"Siang","dusk":"Sore","night":"Malam"}[p.time_of_day]
	banner.text="LEVEL %02d   •   %s" % [id,p.group]
	detail.text="%d m  ·  %s  ·  %s" % [target,day,weather]
	if Session.style()!="civilian":detail.text+="  ·  %d dtk" % int(Session.current().get("mission_time_budget",0))
	if Session.use_destination():detail.text+="  ·  "+str(Session.current().destination)
	for i in level_buttons:
		var b:Button=level_buttons[i]
		var med:int=Session.progress.medal(Session.mode,i)
		b.text="%02d\n%s" % [i,["–","PERUNGGU","PERAK","EMAS"][med] if not b.disabled else "TERKUNCI"]
		b.add_theme_font_size_override("font_size",19)
		var accent:Color=Color("ffd27a") if i==choice else (Color("758881") if not b.disabled else Color("29383e"))
		b.add_theme_stylebox_override("normal",_style(Color("23383e") if i==choice else Color("18252b"),accent))
		b.add_theme_stylebox_override("hover",_style(Color("30464a"),Color("ffd27a")))
		b.add_theme_stylebox_override("disabled",_style(Color("151f24"),Color("29383e")))
	play_button.disabled=false
	queue_redraw()
func _layout()->void:
	var w:float=size.x
	var h:float=size.y
	if w<50 or h<50:return
	var portrait:bool=h>w
	var m:float=22
	var cols:int=4 if portrait else 5
	var rows:int=5 if portrait else 4
	var top:float=116
	var bottom:float=h-106
	var gap:float=10
	var bw:float=(w-2*m-(cols-1)*gap)/cols
	var bh:float=(bottom-top-(rows-1)*gap)/rows
	title.position=Vector2(76,24)
	back_button.position=Vector2(m,22);back_button.size=Vector2(42,42)
	banner.position=Vector2(m,67)
	detail.position=Vector2(m,90)
	for i in range(1,21):
		var b:Button=level_buttons[i]
		b.position=Vector2(m+((i-1)%cols)*(bw+gap),top+floori(float(i-1)/cols)*(bh+gap))
		b.size=Vector2(bw,bh)
	play_button.position=Vector2(m,h-86)
	play_button.size=Vector2(w-2*m,58)
	queue_redraw()
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("11191d"))
	draw_rect(Rect2(Vector2.ZERO,Vector2(size.x,4)),Color("ffc96d"))
func _start()->void:
	if Session.select_level(choice):
		print("LEVEL_SELECTED ",Session.mode," ",choice)
		get_tree().change_scene_to_file("res://scenes/main.tscn")
func _audit_menu()->void:
	assert(level_buttons.size()==20)
	var old_size:=size
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	for dims in [Vector2(720,1280),Vector2(1280,720)]:
		size=dims;_layout()
		for i in level_buttons:
			var b:Button=level_buttons[i]
			assert(b.position.x>=0 and b.position.y>=0 and b.position.x+b.size.x<=size.x+.01 and b.position.y+b.size.y<=play_button.position.y)
	size=old_size;_layout()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	assert(not level_buttons[1].disabled and level_buttons[20].disabled)
	assert(not Session.select_level(20))
	var args:=OS.get_cmdline_user_args()
	var endpoint:int=20 if args.has("--level20") else (10 if args.has("--level10") else 1)
	for arg in args:
		if arg.begins_with("--level="):endpoint=clampi(int(arg.trim_prefix("--level=")),1,20)
	if endpoint>1:
		# Test fixture only: award completed levels via the same progress API.
		for i in range(1,endpoint):assert(Session.progress.complete(Session.mode,i,1))
		for i in level_buttons:level_buttons[i].disabled=not Session.progress.can_select(Session.mode,i)
		assert(not level_buttons[endpoint].disabled)
		level_buttons[endpoint].pressed.emit()
	else:level_buttons[1].pressed.emit()
	assert(choice==Session.selected_level)
	play_button.pressed.emit()
