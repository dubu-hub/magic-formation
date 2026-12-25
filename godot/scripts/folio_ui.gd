# Common 1920 x 1080 design space. Coordinates are the centres in the print layouts.
extends Control

const CREAM := Color("#ffedbc")
const GOLD := Color("#f6d28a")
const INK := Color("#45291c")
const SEPIA := Color("#704120")
const RED := Color("#80261b")
const TEAL := Color("#194e47")
const DISPLAY := preload("res://assets/ui/formation.ttf")
const BODY := preload("res://assets/ui/formation_text.ttf")
const FALLBACK := preload("res://assets/fonts.otf")

var content: Control
var dialog: Control
var toast: Control
var sounds_on := true
var muted := false
var chime: AudioStreamPlayer
var _fonts := {}
var _focus_before_dialog: Control

func _setup_ui() -> void:
	theme = Theme.new()
	theme.default_font = _typeface(0, true)
	theme.default_font_size = 22
	chime = AudioStreamPlayer.new()
	chime.stream = preload("res://assets/ui/chime.wav")
	chime.volume_db = -8
	add_child(chime)
	_setup_display()

# The sky/desk can bleed beyond the edges. All gameplay stays in one uniformly
# scaled coordinate system, with the two wings moving out into the extra space.
const DESIGN := Vector2(1920,1080)
var stage: Control
var left_area: Control
var right_area: Control
var header_left: Control
var header_right: Control
var _backdrop: TextureRect
var _frame: NinePatchRect
var _shade: ColorRect
var _layers: Dictionary
var _view: JavaScriptObject
var _resize_listener: JavaScriptObject
var _page_art := ""

func _setup_display() -> void:
	_layers = JSON.parse_string(FileAccess.get_file_as_string("res://data/layers.json"))
	stage = _group(self,960,540,1920,1080)
	resized.connect(_layout_display)
	if OS.has_feature("web"):
		_view = JavaScriptBridge.get_interface("FormationView")
		if _view != null:
			_resize_listener = JavaScriptBridge.create_callback(_on_web_resize)
			_view.bindResize(_resize_listener)

func _on_web_resize(_args: Array) -> void:
	_layout_display()

func _layout_display() -> void:
	if not is_instance_valid(content) or size.x <= 0 or size.y <= 0: return
	# Rotate the entire canvas hierarchy, including its hit tests, on a locked phone.
	var rotated := OS.has_feature("web") and size.x < size.y
	var screen := Vector2(size.y,size.x) if rotated else size
	var start := Vector2.ZERO
	var end := Vector2.ZERO
	if _view != null:
		var margins := Vector4(_view.left, _view.top, _view.right, _view.bottom)
		if rotated: margins = Vector4(margins.y,margins.z,margins.w,margins.x)
		start = screen * Vector2(margins.x, margins.y)
		end = screen * Vector2(margins.z, margins.w)
	var available := screen-start-end
	var ratio := minf(available.x/DESIGN.x, available.y/DESIGN.y)
	if ratio <= 0: return
	var center := start + available*0.5
	stage.rotation = PI*0.5 if rotated else 0.0
	stage.position = (Vector2(size.x-center.y,center.x) if rotated else center) - DESIGN*0.5
	stage.scale = Vector2.ONE*ratio
	var half_extra := (available/ratio-DESIGN).max(Vector2.ZERO)*0.5
	var scene_size := screen/ratio
	var origin := DESIGN*0.5-center/ratio
	_backdrop.position = origin
	_backdrop.size = scene_size
	_frame.position = origin
	_frame.size = scene_size
	if is_instance_valid(_shade):
		_shade.position = origin
		_shade.size = scene_size
	var drift := minf(half_extra.x, 630.0) * (0.60 if _page_art=="battle" else 0.48)
	left_area.position.x = -drift
	right_area.position.x = drift
	var edges := Vector2(minf(half_extra.x,830.0), minf(half_extra.y,200.0))
	header_left.position = -edges
	header_right.position = Vector2(edges.x,-edges.y)

func _layer(parent: Control, key: String) -> void:
	if not _layers.has(key): return
	var offset: Array = _layers[key]
	var pic := _image(parent,"wide/"+key,0,0)
	pic.position = Vector2(offset[0],offset[1])

func _page(art: String) -> void:
	_close_dialog()
	if is_instance_valid(toast):
		toast.hide()
		toast.queue_free()
	if is_instance_valid(content):
		content.hide()
		content.queue_free()
	_page_art = art
	content = _group(stage,960,540,1920,1080)
	var env := str({"home":"sky", "guide":"desk", "album":"desk", "battle":"desk", "daily":"desk", "trial_detail":"trials_bg"}.get(art,art+"_bg"))
	_backdrop = _image(content,"pack" if art=="pack" else "wide/"+env,960,540)
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_layer(content,art+"_center")
	left_area = _group(content,960,540,1920,1080)
	right_area = _group(content,960,540,1920,1080)
	_layer(left_area, "title" if art=="home" else art+"_left")
	_layer(right_area,art+"_right")
	_frame = NinePatchRect.new()
	_frame.texture = preload("res://assets/ui/frame.webp")
	_frame.patch_margin_left = 366
	_frame.patch_margin_right = 366
	_frame.patch_margin_top = 308
	_frame.patch_margin_bottom = 308
	_frame.draw_center = false
	_place(content,_frame,960,540,1920,1080)
	header_left = _group(content,960,540,1920,1080)
	header_right = _group(content,960,540,1920,1080)
	_layout_display()


func _place(parent: Node, control: Control, x: float, y: float, w: float, h: float) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.size = Vector2(w, h)
	control.pivot_offset = control.size / 2
	control.position = Vector2(x,y) - control.pivot_offset
	parent.add_child(control)

func _group(parent: Node, x: float, y: float, w: float, h: float) -> Control:
	var group := Control.new()
	_place(parent, group, x,y,w,h)
	return group

func _image(parent: Node, art: String, x: float, y: float, w := 0.0, h := 0.0) -> TextureRect:
	var pic := TextureRect.new()
	var path := art if art.begins_with("res://") else "res://assets/ui/%s.webp" % art
	pic.texture = load(path)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	if w == 0: w = pic.texture.get_width()
	if h == 0: h = w * pic.texture.get_height() / pic.texture.get_width()
	_place(parent, pic, x,y,w,h)
	return pic

func _typeface(tracking: int, body := false) -> Font:
	var key := Vector2i(tracking, int(body))
	if not _fonts.has(key):
		var face := FontVariation.new()
		face.base_font = BODY if body else DISPLAY
		face.fallbacks = [FALLBACK]
		face.spacing_glyph = tracking
		_fonts[key] = face
	return _fonts[key]

func _text(parent: Node, caption: String, x: float, y: float, points: int, color := CREAM,
		tracking := 0, shadow := false, max_width := 0.0, body := false) -> Label:
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _typeface(tracking, body))
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color",color)
	if shadow:
		label.add_theme_color_override("font_shadow_color",Color("#2a101bdc"))
		label.add_theme_constant_override("shadow_offset_x",0)
		label.add_theme_constant_override("shadow_offset_y",maxi(1,roundi(points/16.0)))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	while max_width > 0 and label.get_minimum_size().x > max_width and points > 14:
		points -= 1
		label.add_theme_font_size_override("font_size",points)
	label.reset_size()
	label.position = (Vector2(x,y) - label.size/2).round()
	return label

func _left(parent: Node, caption: String, x: float, y: float, points: int, color := INK,
		max_width := 0.0, body := false) -> Label:
	var label := _text(parent,caption,x,y,points,color,1,false,max_width,body)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.position.x = x
	return label

func _box(color: Color, border: Color, thickness := 2, radius := 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(thickness)
	style.set_corner_radius_all(radius)
	return style

func _fill(parent: Control, style: StyleBox) -> Panel:
	var pane := Panel.new()
	pane.add_theme_stylebox_override("panel",style)
	_place(parent,pane,parent.size.x/2,parent.size.y/2,parent.size.x,parent.size.y)
	return pane

# Measurements describe the printed area, not the shadow/transparent bleed of the texture.
func _paper(parent: Node, x: float, y: float, w: float, h: float) -> TextureRect:
	return _image(parent,"paper",x,y,w*1000.0/928.0,h*780.0/700.0)

func _rule(parent: Node, x: float, y: float, w: float, vertical := false) -> void:
	var line := ColorRect.new()
	line.color = Color("#88502265")
	_place(parent,line,x,y,1.5 if vertical else w,w if vertical else 1.5)
	var jewel := ColorRect.new()
	jewel.color = Color("#935921")
	_place(parent,jewel,x,y,8,8)
	jewel.rotation = PI/4

func _section(parent: Node, caption: String, x: float, y: float, width: float, points := 28) -> void:
	var title := _text(parent,caption,x,y,points,SEPIA,3,false,width-90)
	var length := (width-title.size.x)*0.5-16
	for side in [-1,1]:
		var wing := _image(parent,"wing",x+side*(width-length)/2,y+1,length,22)
		wing.flip_h = side < 0
		wing.modulate = Color("#955b2e")

func _landscape(parent: Node, index: int, x: float, y: float, w: float) -> void:
	var h := w*0.625
	var frame := _group(parent,x,y,w+20,h+20)
	var wood := _box(Color("#48241b"),Color("#865024"),2,5)
	wood.shadow_color = Color("#4c210d65")
	wood.shadow_size = 10
	wood.shadow_offset = Vector2(0,4)
	_fill(frame,wood)
	_fill(_group(frame,w/2+10,h/2+10,w+10,h+10),_box(Color.TRANSPARENT,GOLD,2,2))
	_image(frame,"trial_env_%d" % (index+1),w/2+10,h/2+10,w,h)

func _seal(parent: Node, house: Dictionary, x: float, y: float, w: float) -> void:
	_image(parent,"trial_house_"+str(house.id),x,y,w,w)
	_text(parent,str(house.seal),x,y-2,roundi(w*0.35),CREAM,0,true)

func _plate(parent: Node, x: float, y: float, w: float, h: float, skin: String) -> void:
	if skin.begins_with("trim_"):
		_image(parent,skin,x,y,w*480/440.0,h*134/94.0)
		return
	# Stretch only the centre strip, not the gold corners on long notifications.
	var plate := NinePatchRect.new()
	plate.texture = load("res://assets/ui/plate_%s.webp" % skin)
	plate.patch_margin_left = 54
	plate.patch_margin_right = 54
	var ratio := h / 80.0
	_place(parent,plate,x,y,w/ratio+40,120)
	plate.scale = Vector2.ONE*ratio

func _banner(parent: Node, title: String, x: float, y: float, w: float, h: float,
		points: int, skin := "trim_wine", tracking := 4) -> void:
	_plate(parent,x,y,w,h,skin)
	var text_width := w * (0.62 if skin.begins_with("trim_") else 0.86)
	_text(parent,title,x,y-2,points,CREAM,tracking,true,text_width)

func _click() -> void:
	if sounds_on and not muted: chime.play()

func _button_state(button: Button) -> void:
	if button.disabled: return
	var over := button.is_hovered() or button.has_focus()
	var down := button.button_pressed
	button.modulate = Color(0.83,0.76,0.70) if down else (Color(1.19,1.14,1.07) if over else Color.WHITE)
	button.scale = Vector2.ONE * (0.975 if down else (1.035 if over else 1.0))

func _hit(parent: Node, title: String, x: float, y: float, w: float, h: float,
		callback: Callable, feedback := true) -> Button:
	var button := Button.new()
	button.accessibility_name = title
	button.set_meta("action",title)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var blank := StyleBoxEmpty.new()
	for state in ["normal","hover","pressed","disabled","hover_pressed"]:
		button.add_theme_stylebox_override(state,blank)
	button.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,Color("#ffe69e"),2,9))
	_place(parent,button,x,y,w,h)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	if feedback:
		var update := _button_state.bind(button)
		for event in [button.mouse_entered,button.mouse_exited,button.button_down,button.button_up,button.focus_entered,button.focus_exited]:
			event.connect(update)
	button.pressed.connect(_click)
	button.pressed.connect(callback)
	return button

func _disable(button: Button) -> void:
	button.disabled = true
	button.mouse_default_cursor_shape = Control.CURSOR_ARROW
	button.modulate = Color(0.67,0.63,0.61,0.84)

func _action(parent: Node, title: String, x: float, y: float, w: float, h: float,
		callback: Callable, points := 30, skin := "red", tracking := 3) -> Button:
	var button := _hit(parent,title,x,y,w,h,callback)
	_banner(button,title,w/2,h/2,w,h,points,skin,tracking)
	return button

func _icon(parent: Node, art: String, title: String, x: float, y: float, callback: Callable) -> Button:
	var button := _hit(parent,title,x,y,84,84,callback)
	button.add_theme_stylebox_override("focus",_box(Color.TRANSPARENT,Color("#ffe69e"),2,42))
	_image(button,art,42,42)
	return button

func _back(title: String, callback: Callable) -> void:
	var w := 102.0 + title.length()*32.0
	var button := _hit(header_left,title,62+w/2,104,w,82,callback)
	_image(button,"arrow",42,41)
	var label := _text(button,title,102,40,30,CREAM,2,true)
	label.position.x = 102

func _balance(amount: int, x := 1713, y := 105) -> void:
	_image(header_right,"balance",x,y)
	_amount(header_right,str(amount),x+27,y-3,38,CREAM,true,110)

func _amount(parent: Node, value: String, x: float, y: float, points: int, color: Color, shadow := false, width := 0.0) -> void:
	var number := _text(parent,value,x,y,points,color,2,shadow,width/1.1)
	number.pivot_offset = number.size/2
	number.scale = Vector2(1.1,0.83)
	number.add_theme_color_override("font_outline_color",color)
	number.add_theme_constant_override("outline_size",1)

func _heading(title: String, x := 960, y := 103, points := 60, wing := 236, parent: Control = null) -> void:
	if parent == null: parent = content
	var label := _text(parent,title,x,y-4,points,Color.WHITE if points > 50 else CREAM,8,true)
	if points > 50:
		var gilt := ShaderMaterial.new()
		gilt.shader = preload("res://scripts/gold_title.gdshader")
		gilt.set_shader_parameter("text_bounds",Vector2((label.size.y-points)/2.0,points))
		label.material = gilt
	for side in [-1,1]:
		var offset: float = (label.size.x/2 + wing/2.0 + 16)*side
		_image(parent,"wing",x+offset,y,wing).flip_h = side < 0

func _card(parent: Node, id: String, x: float, y: float, w: float, callback := Callable(),
		angle := 0.0, dim := false, selected := false) -> Control:
	var h := w*1.5
	var holder: Control
	if callback.is_valid():
		holder = _hit(parent,id,x,y,w,h,callback)
	else:
		holder = _group(parent,x,y,w,h)
	holder.rotation_degrees = angle
	var edge := _box(Color("#210f1b99"),Color("#fff2a7") if selected else Color.TRANSPARENT,3 if selected else 0,roundi(w*.052))
	edge.shadow_color = Color("#ffd350ed") if selected else Color("#120910cc")
	edge.shadow_size = int(clampf(w*.075,7,22))
	edge.shadow_offset = Vector2.ZERO if selected else Vector2(2,w*.024)
	var pad := 3 if selected else -1
	var outline := Panel.new()
	outline.add_theme_stylebox_override("panel",edge)
	_place(holder,outline,w/2,h/2,w+2*pad,h+2*pad)
	var art := _image(holder,GameEconomy.art_path(id),w/2,h/2,w,h)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if dim: art.modulate = Color(0.54,0.50,0.52)
	return holder

func _pager(parent: Node, x: float, y: float, page: int, pages: int, change: Callable, ratio := 1.0) -> void:
	var strip := _group(parent,x,y,340,69)
	strip.scale = Vector2.ONE*ratio
	_plate(strip,170,34,340,69,"wine")
	_text(strip,"%02d  /  %02d" % [page+1,pages],170,32,29,CREAM,2,true)
	for step in [-1,1]:
		var arrow := _hit(strip,"上一页" if step < 0 else "下一页",170+116*step,34,91,68,change.bind(page+step))
		_image(arrow,"chevron",45,34,66).flip_h = step > 0
		if page+step < 0 or page+step >= pages: _disable(arrow)

func _popup(title: String, w: int, h: int, dismissible := true) -> Control:
	_close_dialog()
	_focus_before_dialog = get_viewport().gui_get_focus_owner()
	content.process_mode = Node.PROCESS_MODE_DISABLED
	dialog = _group(stage,960,540,1920,1080)
	dialog.z_index = 100
	dialog.set_meta("modal_lock", not dismissible)
	var shade := ColorRect.new()
	shade.color = Color(0.025,0.012,0.049,0.77)
	_place(dialog,shade,960,540,1920,1080)
	_shade = shade
	_layout_display()
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	if dismissible:
		shade.gui_input.connect(func(event: InputEvent):
			if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
				_close_dialog())
	var panel := _group(dialog,960,550,w,h)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_paper(panel,w/2,h/2,w,h)
	_banner(panel,title,w/2,20,minf(w-170,480),86,36)
	var exit := _icon(panel,"x","关闭",w-52,48,_close_dialog)
	if dismissible:
		exit.grab_focus()
	else:
		exit.hide()
	return panel

func _close_dialog() -> void:
	if not is_instance_valid(dialog): return
	dialog.hide()
	dialog.queue_free()
	dialog = null
	_shade = null
	content.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(_focus_before_dialog): _focus_before_dialog.grab_focus()

func _toast(message: String, tone := "normal", y := 985) -> void:
	if is_instance_valid(toast):
		toast.hide()
		toast.queue_free()
	toast = _group(stage,960,y,730,72)
	toast.z_index = 90
	_banner(toast,message,365,36,730,72,25,"red" if tone=="bad" else "teal",1)
	var tween := toast.create_tween()
	tween.tween_interval(2.0)
	tween.tween_property(toast,"modulate:a",0.0,0.35)
	tween.tween_callback(toast.queue_free)
