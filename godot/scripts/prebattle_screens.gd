extends RefCounted

# The pre-battle sequence shared by normal duels and the daily challenge:
# 1. refresh this duel's environment with a vertical slot-reel animation
# 2. pick one of the four academy passives, then enter the duel
const Rules := preload("res://scripts/game_rules.gd")
const Daily := preload("res://scripts/daily_challenge.gd")
const UI := preload("res://scripts/folio_ui.gd")

const ITEM_HEIGHT := 150.0
const WINDOW_WIDTH := 760.0
const WINDOW_HEIGHT := 150.0
const ROLL_CYCLES := 4
const ROLL_SECONDS := 2.4

var game
var mode := "normal"
var environment := ""
var rolling := false
var landed := false

var panel: Control
var reel_window: Control
var reel_strip: Control
var result_label: Label
var _status: Label
var _detail: Label
var _next: Button
var _tween: Tween
var _token := 0
var _final_index := 0

func _init(main_game) -> void:
	game = main_game

# Called from main._request_battle(). Daily keeps today's fixed environment;
# a normal duel gets a fresh uniform roll. The result is then passed to
# BattleEngine.setup() explicitly so it always matches what the reel showed.
func begin(next_mode: String) -> void:
	mode = next_mode if next_mode == "daily" else "normal"
	if mode == "daily":
		environment = str(Daily.for_today()["environment"])
	else:
		environment = Rules.roll_environment()
	_show_roll()

func _show_roll() -> void:
	_token += 1
	rolling = true
	landed = false
	panel = game._popup("本局环境", 1180, 836)
	var step_text := "第 1 步 / 共 2 步 · 每局开始前随机刷新，整局生效"
	if mode == "daily":
		step_text = "第 1 步 / 共 2 步 · 今日固定环境，整局生效"
	game._text(panel, step_text, 590, 107, 25, UI.SEPIA, 2, false, 1040, true)

	# Dark inlaid board behind the slot window.
	var board := Panel.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var board_style: StyleBoxFlat = game._box(Color("#0f211fee"), Color("#d2aa64"), 3, 22)
	board_style.shadow_color = Color("#351905a0")
	board_style.shadow_size = 12
	board_style.shadow_offset = Vector2(0, 5)
	board.add_theme_stylebox_override("panel", board_style)
	game._place(panel, board, 590, 303, 886, 238)
	var inner := Panel.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel", game._box(Color.TRANSPARENT, Color("#b68c4b80"), 1, 14))
	game._place(panel, inner, 590, 303, 858, 210)

	_slot_line(226, 219, 728)
	_slot_line(226, 387, 728)
	game._image(panel, "twinkle", 140, 303, 36)
	game._image(panel, "twinkle", 1040, 303, 36)

	reel_window = Control.new()
	reel_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reel_window.clip_contents = true
	game._place(panel, reel_window, 590, 303, WINDOW_WIDTH, WINDOW_HEIGHT)
	reel_strip = Control.new()
	reel_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reel_window.add_child(reel_strip)

	var sequence := _reel_sequence(environment)
	reel_strip.size = Vector2(WINDOW_WIDTH, sequence.size() * ITEM_HEIGHT)
	_final_index = sequence.size() - 1
	for i in sequence.size():
		var label: Label = game._text(reel_strip, str(sequence[i]), WINDOW_WIDTH / 2.0,
				i * ITEM_HEIGHT + ITEM_HEIGHT / 2.0, 68, UI.CREAM, 6, true)
		if i == _final_index:
			result_label = label
			label.add_theme_color_override("font_color", UI.GOLD)
	reel_strip.position = Vector2.ZERO
	_fade_edge(true)
	_fade_edge(false)

	_status = game._text(panel, "正在随机刷新本局环境…" if mode != "daily" else "正在揭晓今日固定环境…",
			590, 465, 25, UI.SEPIA, 2, false, 960, true)
	_detail = game._text(panel, Rules.ENVIRONMENT_DETAILS[environment], 590, 542, 28, UI.INK, 1, false, 980, true)
	_detail.modulate.a = 0.0
	game._rule(panel, 590, 607, 728)

	_next = game._action(panel, "选择学院", 590, 679, 360, 82, _show_academy, 34, "trim_red", 5)
	game._disable(_next)
	game._action(panel, "返回", 590, 770, 220, 56, _cancel, 25, "teal", 2)

	var tween := reel_window.create_tween()
	_tween = tween
	tween.tween_property(reel_strip, "position:y", -float(_final_index) * ITEM_HEIGHT, ROLL_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_on_roll_landed.bind(_token))

func _fade_edge(top: bool) -> void:
	var gradient := Gradient.new()
	if top:
		gradient.set_color(0, Color("#0f211fee"))
		gradient.set_color(1, Color("#0f211f00"))
	else:
		gradient.set_color(0, Color("#0f211f00"))
		gradient.set_color(1, Color("#0f211fee"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 64
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	var fade := TextureRect.new()
	fade.texture = texture
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game._place(reel_window, fade, WINDOW_WIDTH / 2.0, 16 if top else WINDOW_HEIGHT - 16, WINDOW_WIDTH, 32)

func _slot_line(left: float, y: float, width: float) -> void:
	var line := Panel.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_stylebox_override("panel", game._box(Color("#d2aa6499"), Color.TRANSPARENT, 0, 1))
	game._place(panel, line, left + width / 2.0, y, width, 2)

# Build a shuffled strip of repeated environment names, ending on this duel's
# rolled environment. Neighbouring entries never repeat so the reel always moves.
func _reel_sequence(target: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var names: Array = Rules.ENVIRONMENTS
	var seq: Array = []
	var count: int = ROLL_CYCLES * names.size()
	for i in count:
		var choices: Array = []
		for name in names:
			if not seq.is_empty() and str(seq[seq.size() - 1]) == str(name):
				continue
			if i == count - 1 and str(name) == target:
				continue
			choices.append(name)
		if choices.is_empty():
			choices = names.duplicate()
		seq.append(str(choices[rng.randi_range(0, choices.size() - 1)]))
	seq.append(target)
	return seq

func _on_roll_landed(token: int) -> void:
	if token != _token or landed or not is_instance_valid(reel_window):
		return
	_land()

# Fast-forward the reel without waiting. UI tests call this so every flow stays
# instant; the real screen always uses the tween above.
func finish_roll() -> void:
	if landed or not is_instance_valid(reel_window) or reel_strip == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	reel_strip.position.y = -float(_final_index) * ITEM_HEIGHT
	_land()

func _land() -> void:
	rolling = false
	landed = true
	_status.text = "本局环境已刷新" if mode != "daily" else "今日固定环境已揭晓"
	_status.reset_size()
	_status.position.x = roundf((panel.size.x-_status.size.x)*0.5)
	_detail.modulate.a = 1.0
	_next.disabled = false
	_next.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_next.modulate = Color.WHITE
	_next.grab_focus()
	game._click()
	if is_instance_valid(reel_window):
		var pulse := reel_window.create_tween()
		pulse.tween_property(reel_window, "scale", Vector2.ONE * 1.045, 0.10) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		pulse.tween_property(reel_window, "scale", Vector2.ONE, 0.20) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _cancel() -> void:
	_token += 1
	rolling = false
	landed = false
	game._close_dialog()

func _show_academy() -> void:
	if not landed:
		return
	_token += 1
	var p: Control = game._popup("选择学院", 1280, 836)
	game._text(p, "第 2 步 / 共 2 步 · 选择一所学院的被动，本地会记住上次选择。", 640, 104, 24, UI.SEPIA, 2, false, 1040, true)

	# Keep the rolled environment visible next to the house passives.
	var chip := Panel.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", game._box(Color("#f3dfb5"), Color("#b28c60"), 1, 14))
	game._place(p, chip, 640, 153, 1040, 60)
	var env_text := "本局环境 · %s ｜ %s" % [environment, Rules.ENVIRONMENT_DESCRIPTIONS[environment]]
	if mode == "daily":
		env_text = "今日固定环境 · %s ｜ %s" % [environment, Rules.ENVIRONMENT_DESCRIPTIONS[environment]]
	game._text(p, env_text, 640, 151, 23, UI.TEAL, 1, false, 1000, true)

	var skins := {"格兰芬多":"red","斯莱特林":"teal","拉文克劳":"blue","赫奇帕奇":"gold"}
	var last := str(game.save_data.get("academy",""))
	var focus: Button = null
	for i in Rules.ACADEMIES.size():
		var house: String = Rules.ACADEMIES[i]
		var x := 335.0 + (i % 2) * 610.0
		var y := 311.0 + (i / 2) * 224.0
		var button: Button = game._hit(p, "选择" + house, x, y, 540, 200, _choose_academy.bind(house))
		game._plate(button, 270, 100, 510, 178, skins[house])
		game._seal(button, GameTrials.HOUSES[i], 89, 100, 100)
		var focus_style: StyleBoxFlat = game._box(Color.TRANSPARENT, Color("#ffe69e"), 2, 22)
		focus_style.expand_margin_left = -22
		focus_style.expand_margin_right = -22
		focus_style.expand_margin_top = -20
		focus_style.expand_margin_bottom = -20
		button.add_theme_stylebox_override("focus", focus_style)
		game._text(button, house, 311, 56, 36, UI.CREAM, 4, true, 339)
		game._text(button, Rules.ACADEMY_DETAILS[house], 311, 126, 22, UI.CREAM, 0, true, 339, true)
		if house == last:
			game._banner(button, "上次", 450, 30, 90, 40, 20, "wine", 1)
			focus = button
		if focus == null:
			focus = button
	game._action(p, "返回", 640, 742, 240, 60, _cancel, 26, "teal")
	if is_instance_valid(focus):
		focus.grab_focus()

func _choose_academy(house: String) -> void:
	if not house in Rules.ACADEMIES or not landed:
		return
	game.save_data["academy"] = house
	game._save()
	var chosen_mode := mode
	var chosen_environment := environment
	game._launch_battle(house, chosen_mode, chosen_environment)
