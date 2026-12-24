extends RefCounted

# The Honor Room is a full-screen parchment prize wall. Rules and definitions
# live in GameHonors; this file handles layout, navigation and the gold toast.
const Honors := preload("res://scripts/honor_data.gd")
const Rules := preload("res://scripts/game_rules.gd")
const Trials := preload("res://scripts/trial_data.gd")
const UI := preload("res://scripts/folio_ui.gd")

const LAYOUTS := [
	# Columns, tile size, spacing, first row top.
	{"cols":4, "w":246, "h":172, "gx":16, "gy":13, "top":406},
	{"cols":3, "w":306, "h":216, "gx":30, "gy":30, "top":436},
	{"cols":3, "w":302, "h":296, "gx":38, "gy":0, "top":516},
	{"cols":3, "w":302, "h":296, "gx":38, "gy":0, "top":516},
	{"cols":2, "w":346, "h":296, "gx":56, "gy":0, "top":516},
	{"cols":3, "w":304, "h":272, "gx":36, "gy":0, "top":444}
]

var game
var group_index := 0
var selected_id := "B01"
var notice_node: Control
var _notice_queue: Array = []
var _notice_active := false

func _init(main_game) -> void:
	game = main_game

# ---------------------------------------------------------------- navigation
func open(group := -1) -> void:
	if group >= 0 and group < Honors.GROUPS.size():
		group_index = group
	if selected_id.is_empty() or _badge_group(selected_id) != Honors.GROUPS[group_index]:
		selected_id = _first_badge(group_index)
	var unlocked := Honors.evaluate(game.save_data, game.cards_by_id)
	game._save()
	_render()
	announce(unlocked)

func show_group(index: int) -> void:
	if index < 0 or index >= Honors.GROUPS.size():
		return
	group_index = index
	selected_id = _first_badge(index)
	_render()

func select_badge(id: String) -> void:
	if Honors.badge(id).is_empty():
		return
	selected_id = id
	var index := Honors.GROUPS.find(_badge_group(id))
	if index >= 0:
		group_index = index
	_render()

func _first_badge(index: int) -> String:
	for entry in Honors.group_badges(Honors.GROUPS[index]):
		return str(entry.id)
	return ""

func _badge_group(id: String) -> String:
	return str(Honors.badge(id).get("group", ""))

# ---------------------------------------------------------------- full page
func _render() -> void:
	var save: Dictionary = game.save_data
	var state := Honors.ensure_state(save)
	game._enter("honors", "荣誉室", true)
	var content: Control = game.content
	game._text(content, "已获得 %d / %d 枚徽章" % [Honors.unlocked_count(state), Honors.BADGES.size()],
		960, 168, 25, UI.CREAM, 2, true)
	for i in Honors.GROUPS.size():
		var active := i == group_index
		var tab: Button = game._action(content, Honors.GROUPS[i], 240 + i * 288, 237, 265, 62,
			show_group.bind(i), 26, "red" if active else "teal", 2)
		if active: game._image(tab, "twinkle", 232, 9, 42)
	game._paper(content, 646, 655, 1144, 688)
	game._paper(content, 1544, 655, 596, 688)
	_draw_wall(content, state)
	_draw_detail(content, state)

func _draw_wall(content: Control, state: Dictionary) -> void:
	var entries := Honors.group_badges(Honors.GROUPS[group_index])
	var earned := 0
	for entry in entries:
		if Honors.is_unlocked(state, str(entry.id)): earned += 1
	game._image(content, "honor_entry", 163, 358, 64)
	game._left(content, "本组已获得 %d / %d" % [earned,entries.size()], 206, 358, 25, UI.SEPIA)
	var academy := str(game.save_data.get("academy", ""))
	if academy in Rules.ACADEMIES:
		game._seal(content, Trials.HOUSES[Rules.ACADEMIES.find(academy)], 722, 358, 60)
		game._text(content, academy, 827, 358, 25, UI.INK, 2)
	game._text(content, "学院分：%d" % int(state.housePoints), 1042, 358, 27, UI.RED, 1, false, 216)
	game._rule(content,646,391,1010)
	var layout: Dictionary = LAYOUTS[group_index]
	var cols := int(layout.cols)
	var w := float(layout.w)
	var h := float(layout.h)
	var gx := float(layout.gx)
	var gy := float(layout.gy)
	var top := float(layout.top)
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var row := i / cols
		var column := i % cols
		var row_count := mini(cols, entries.size() - row * cols)
		var row_width := row_count * w + maxi(0, row_count - 1) * gx
		var cx := 646.0 - row_width / 2.0 + w / 2.0 + column * (w + gx)
		var cy := top + h / 2.0 + row * (h + gy)
		var id := str(entry.id)
		var is_earned := Honors.is_unlocked(state, id)
		_draw_badge_tile(content, entry, cx, cy, w, h, is_earned)

	if group_index == 5:
		game._text(content, "梅林勋章是荣誉室最高级徽章，不参与重复分解，不可购买。",
			646, 799, 24, UI.INK, 0, false, 1040)
		game._text(content, "只能通过条件解锁  ·  铜边三级 / 银边二级 / 金边一级",
			646, 852, 21, UI.SEPIA, 1, false, 1000)

func _draw_badge_tile(parent: Control, entry: Dictionary, cx: float, cy: float, w: float, h: float, earned: bool) -> void:
	var id := str(entry.id)
	var button: Button = game._hit(parent, "徽章_" + id, cx, cy, w, h, select_badge.bind(id))
	button.accessibility_name = "徽章：" + str(entry.name)
	button.tooltip_text = "%s\n%s\n%s" % [entry.name, entry.condition, Honors.reward_text(entry)]
	button.set_meta("honor_id", id)
	button.set_meta("earned", earned)
	button.set_meta("rim", str(entry.get("rim", "")))
	var selected := id == selected_id
	var palette := _tile_palette(entry, earned)
	var fill := Color(palette.fill, 0.67) if earned else Color("#fff2c82b")
	if selected: fill = Color("#fff0c6d9")
	var border: Color = palette.border if earned else (UI.TEAL if selected else Color("#9d6d3d69"))
	var style: StyleBoxFlat = game._box(fill, border, 3 if earned or selected else 1, 7)
	if earned:
		style.shadow_color = palette.glow
		style.shadow_size = 12
	for state_name in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state_name, style)
	button.add_theme_stylebox_override("focus", game._box(Color.TRANSPARENT, UI.TEAL, 2, 6))
	var icon_size := minf(w * 0.61, h * 0.56)
	game._image(button, "honor_badge_%s%s" % [id, "" if earned else "_locked"], w*0.5, h*0.335, icon_size)
	game._text(button, str(entry.name), w*0.5, h*0.795, 27 if h > 190 else 24, UI.INK, 1, false, w-24)
	if selected:
		game._image(button,"twinkle",w-22,22,40)
		game._rule(button,w*0.5,h-12,w*0.42)
	if earned: game._image(button, "check", 26, 24, 38)

func _tile_palette(entry: Dictionary, earned: bool) -> Dictionary:
	var rim := str(entry.get("rim", ""))
	if rim == "bronze":
		return {"fill": Color("#f4ddba"), "border": Color("#bd7038") if earned else Color("#92705a"),
			"glow": Color("#f0a15ba8"), "focus": Color("#ffe1b5")}
	if rim == "silver":
		return {"fill": Color("#eef0ee"), "border": Color("#d7e0ec") if earned else Color("#909097"),
			"glow": Color("#dfeaffa8"), "focus": Color("#f3f7ff")}
	if rim == "gold":
		return {"fill": Color("#fbeab8"), "border": Color("#f0c84a") if earned else Color("#b19458"),
			"glow": Color("#ffe176b8"), "focus": Color("#fff5c2")}
	if earned:
		return {"fill": Color("#fff0c4"), "border": Color("#dca638"), "glow": Color("#ffd968a8"), "focus": Color("#fff6cf")}
	return {"fill": Color("#dcc8a7"), "border": Color("#8c725a"), "glow": Color("#00000000"), "focus": Color("#f4e4bd")}

# ---------------------------------------------------------------- detail sheet
func _draw_detail(content: Control, state: Dictionary) -> void:
	var entry := Honors.badge(selected_id)
	if entry.is_empty():
		return
	var info := Honors.progress(game.save_data, selected_id, game.cards_by_id)
	var earned := bool(info.get("earned", false))
	game._section(content, "徽章详情",1544,363,416,25)
	if earned: game._image(content,"legend_aura",1544,476,240,236)
	game._image(content, "honor_badge_%s%s" % [selected_id, "" if earned else "_locked"], 1544, 474, 158)
	game._text(content,str(entry.name),1544,593,35,UI.INK,2,false,482)
	var rim := str(entry.get("rim", ""))
	var category := str(entry.group)
	if rim != "": category += " · " + str({"bronze":"铜边徽章", "silver":"银边徽章", "gold":"金边徽章"}[rim])
	game._banner(content,category,1544,654,362,49,22,"wine",2)
	game._left(content, "条件",1314,728,23,UI.SEPIA)
	game._text(content,entry.condition,1590,728,25,UI.INK,0,false,385,true)
	game._left(content, "奖励",1314,791,23,UI.SEPIA)
	game._text(content,"加隆 +%d" % int(entry.gold),1471,791,25,UI.RED,0,false,147)
	game._text(content,"学院分 +%d" % int(entry.points),1681,791,25,UI.TEAL,0,false,185)
	game._rule(content,1544,836,465)
	game._left(content,"当前进度",1314,876,22,UI.SEPIA)
	game._text(content,"%d / %d" % [int(info.current),int(info.target)],1555,876,25,UI.INK,1,false,189)
	game._text(content,"已获得" if earned else "未获得",1714,876,23,UI.TEAL if earned else UI.RED,1)
	_panel(content,1544,910,460,13,Color("#81533270"),Color("#845630"),1,6)
	if info.ratio > 0.0:
		var width := maxf(10,456*float(info.ratio))
		_panel(content,1316+width/2,910,width,9,UI.TEAL if earned else Color("#db952f"),Color.TRANSPARENT,0,4)
	game._text(content,str(info.note),1544,946,21,UI.SEPIA,1,false,450,true)

func _panel(parent: Control, x: float, y: float, w: float, h: float, fill: Color, border: Color,
		thickness: int = 1, radius: int = 10, glow: Color = Color.TRANSPARENT, glow_size: int = 0) -> Panel:
	var pane := Panel.new()
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = game._box(fill, border, thickness, radius)
	if glow.a > 0.0 and glow_size > 0:
		style.shadow_color = glow
		style.shadow_size = glow_size
	pane.add_theme_stylebox_override("panel", style)
	game._place(parent, pane, x, y, w, h)
	return pane

# ---------------------------------------------------------------- unlock toast
func announce(unlocked: Array) -> void:
	for raw_id in unlocked:
		var entry := Honors.badge(str(raw_id))
		if not entry.is_empty():
			_notice_queue.append(str(entry.name))
	if not _notice_active:
		_show_next_notice()

func _show_next_notice() -> void:
	if _notice_active or _notice_queue.is_empty() or not is_instance_valid(game):
		return
	_notice_active = true
	var badge_name := str(_notice_queue.pop_front())
	var holder: Control = game._group(game.stage, 1440 if game.current_screen == "menu" else 960, 302 if game.current_screen == "menu" else 163, 760, 68)
	holder.z_index = 150
	game._plate(holder,380,34,540,62,"wine")
	game._text(holder, "获得嘉奖：" + badge_name, 380, 32, 27, Color("#ffd86b"), 2, true, 478)
	notice_node = holder
	game.content.tree_exiting.connect(holder.hide, CONNECT_ONE_SHOT)
	var tween := holder.create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(holder, "modulate:a", 0.0, 0.6)
	tween.tween_callback(_notice_finished.bind(holder))

func _notice_finished(holder: Control) -> void:
	if holder == notice_node:
		notice_node = null
	if is_instance_valid(holder):
		holder.queue_free()
	_notice_active = false
	if not _notice_queue.is_empty():
		_show_next_notice()
