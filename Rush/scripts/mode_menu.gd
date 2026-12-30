extends Control
var buttons:Dictionary={}
var covers:Dictionary={}
var heading:Label
var subtitle:Label
var info:Label
var copyright:Label
var menu_keys:Array=[]

func _label(text:String,sz:int,color:Color)->Label:
	var l:=Label.new()
	l.text=text
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading=_label("TOT-TOT WUK-WUK",34,Color("ffd27a"))
	subtitle=_label("PILIH SUDUT PANDANG",15,Color("b8c9cd"))
	info=_label("SATU KOTA. DUA MISI LAYANAN.",12,Color("93a6ad"))
	copyright=_label("© OpenStreetMap contributors · ODbL",10,Color("97a9af"))
	var args:=OS.get_cmdline_user_args()
	var is_previous_test:bool=Session.legacy_audit or (Session.level_audit and not (args.has("--ambulans") or args.has("--arcade-rakyat") or args.has("--arcade-patwal")))
	var arcade_regression:bool=Session.level_audit and (args.has("--arcade-rakyat") or args.has("--arcade-patwal"))
	menu_keys=["warga","patwal"] if is_previous_test and not args.has("--rush-audit") and not args.has("--destination-audit") else (["ambulans","patwal","arcade_rakyat","arcade_patwal"] if arcade_regression else ["ambulans","patwal"])
	for key in menu_keys:
		var button:=Button.new()
		button.name="Mode_"+key
		button.focus_mode=Control.FOCUS_ALL
		button.text=""
		var normal:=StyleBoxFlat.new()
		normal.bg_color=Color("18252b")
		normal.border_color=Color("40565b")
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(22)
		var hover:StyleBoxFlat=normal.duplicate()
		hover.border_color=Color("ffd27a")
		hover.set_border_width_all(3)
		button.add_theme_stylebox_override("normal",normal)
		button.add_theme_stylebox_override("hover",hover)
		button.add_theme_stylebox_override("pressed",hover)
		button.pressed.connect(func():_choose(key))
		add_child(button)
		buttons[key]=button
		var cover:=TextureRect.new()
		var cover_key:String=key if key in ["warga","patwal","ambulans"] else ("warga" if key=="arcade_rakyat" else "patwal")
		var cover_path:String="res://assets/menu/"+cover_key+".jpg"
		cover.texture=load(cover_path if ResourceLoader.exists(cover_path) else "res://assets/menu/warga.jpg")
		cover.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		cover.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cover.mouse_filter=Control.MOUSE_FILTER_IGNORE
		button.add_child(cover)
		covers[key]=cover
		var title:=Label.new()
		title.name="ModeTitle"
		title.text=str(Session.config[key].label)
		title.add_theme_font_size_override("font_size",24)
		title.add_theme_color_override("font_color",Color("f8f9ef"))
		title.mouse_filter=Control.MOUSE_FILTER_IGNORE
		button.add_child(title)
		var desc:=Label.new()
		desc.name="Desc"
		desc.text={"warga":"Rekor jarak aman","patwal":"Misi layanan aman","ambulans":"Antar pasien kritis","arcade_rakyat":"Duel arena tertutup","arcade_patwal":"Duel arena tertutup"}.get(key,"")
		desc.add_theme_font_size_override("font_size",13)
		desc.add_theme_color_override("font_color",Color("9fc9c7") if key=="warga" else Color("9abaff"))
		desc.mouse_filter=Control.MOUSE_FILTER_IGNORE
		button.add_child(desc)
		var go:=Label.new()
		go.name="Go"
		go.text="MULAI  ›"
		go.add_theme_font_size_override("font_size",13)
		go.add_theme_color_override("font_color",Color("ffd27a"))
		go.mouse_filter=Control.MOUSE_FILTER_IGNORE
		button.add_child(go)
	resized.connect(_layout)
	_layout()
	if args.has("--rush-menu-audit"):
		assert(menu_keys==["ambulans","patwal"] and buttons.size()==2 and covers.size()==2 and buttons.has("ambulans") and buttons.has("patwal"))
		assert(not Session.select_mode("arcade_rakyat") and not Session.select_mode("arcade_patwal") and not Session.select_mode("warga"))
		print("RUSH_MENU_OK ambulans patwal only; arcade hidden and rejected")
		get_tree().quit(0)
		return
	# Existing CLI tests still use the actual menu selection path.
	if args.has("--switch-audit"):
		call_deferred("_automation_select","warga" if Session.switch_stage==1 else "patwal")
	elif args.has("--smoke") or args.has("--gameplay-audit") or args.has("--dual-mode-audit") or args.has("--camera-audit") or args.has("--hud-audit") or args.has("--level-audit"):
		var key:String="ambulans" if args.has("--ambulans") else ("arcade_rakyat" if args.has("--arcade-rakyat") else ("arcade_patwal" if args.has("--arcade-patwal") else ("patwal" if args.has("--patwal") else "warga")))
		call_deferred("_automation_select",key)
func _automation_select(key:String)->void:
	assert(buttons.has(key))
	assert(buttons.size()==menu_keys.size() and covers.size()==menu_keys.size())
	buttons[key].pressed.emit()
func _choose(key:String)->void:
	if Session.select_mode(key):
		print("MODE_SELECTED ",key)
		get_tree().change_scene_to_file("res://scenes/main.tscn" if Session.legacy_audit else "res://scenes/levels.tscn")
func _layout()->void:
	var w:=size.x
	var h:=size.y
	if w<50 or h<50:return
	var portrait:bool=h>w
	heading.position=Vector2(22,20)
	subtitle.position=Vector2(24,63)
	info.position=Vector2(24,h-52)
	copyright.position=Vector2(24,h-28)
	var m:float=24.0
	var gap:float=16.0
	var cols:int=1 if menu_keys.size()==2 and portrait else 2
	var rows:int=ceili(float(menu_keys.size())/cols)
	for i in range(menu_keys.size()):
		var key:String=menu_keys[i]
		var b:Button=buttons[key]
		var top:float=100
		var bh:float=(h-top-78-(rows-1)*gap)/rows
		var bw:float=(w-2*m-(cols-1)*gap)/cols
		b.position=Vector2(m+(i%cols)*(bw+gap),top+floori(float(i)/cols)*(bh+gap))
		b.size=Vector2(bw,bh)
		var thumb:TextureRect=covers[key]
		thumb.position=Vector2(10,10)
		thumb.size=Vector2(bw-20,maxf(48,bh-90))
		var title:Label=b.get_node("ModeTitle")
		title.position=Vector2(17,bh-78)
		(b.get_node("Desc") as Label).position=Vector2(18,bh-43)
		(b.get_node("Go") as Label).position=Vector2(bw-86,bh-43)
	queue_redraw()
func _draw()->void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("11191d"))
	draw_rect(Rect2(Vector2.ZERO,Vector2(size.x,4)),Color("ffc96d"))
