# Windowed UI smoke for the pre-battle environment reel and academy picker.
# Run from godot/:
# godot --path . --resolution 1920x1080 --script res://tests/prebattle_ui_smoke.gd -- <screenshot directory>
# Input uses real viewport mouse events; all state stays in memory and never touches the local save.
extends SceneTree

const Rules := preload("res://scripts/game_rules.gd")
const Daily := preload("res://scripts/daily_challenge.gd")
const REEL_ITEM_HEIGHT := 150.0

class PreviewGame extends "res://scripts/main.gd":
	func _load_progress() -> Dictionary:
		var save := GameEconomy.new_save(cards)
		save["features_unlocked"] = true
		return save
	func _save() -> void:
		pass

var game: PreviewGame
var output := ""
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(passed: bool, message: String) -> void:
	checks += 1
	if not passed:
		failures += 1
		push_error("PREBATTLE UI FAILED: " + message)

func _find(action: String, index := 0) -> Button:
	var scope: Node = game.dialog if is_instance_valid(game.dialog) else game.content
	for button in scope.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.get_meta("action", "") == action:
			if index == 0:
				return button
			index -= 1
	return null

func _has_text(fragment: String, scope: Node = null) -> bool:
	if scope == null:
		scope = game.dialog if is_instance_valid(game.dialog) else game.content
	for label in scope.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and fragment in label.text:
			return true
	return false

func _move(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)

func _click(action: String, index := 0) -> void:
	var button := _find(action, index)
	_check(button != null and not button.disabled, "Missing or disabled: " + action)
	if button == null or button.disabled:
		return
	var pos := button.get_global_transform() * (button.size / 2)
	_move(pos)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.global_position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await process_frame

func _shot(title: String) -> void:
	_move(game.stage.get_global_transform() * Vector2(10, 10))
	await process_frame
	if output.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(output.path_join(title + ".png")) != OK:
		_check(false, "Could not save " + title)
	print("PREBATTLE SHOT ", title, " ", image.get_size())

func _wait_roll_finished() -> void:
	for i in 900:
		if not game.prebattle_ui.rolling:
			return
		await process_frame
	_check(false, "Environment reel did not land in time")

func _run() -> void:
	create_timer(130).timeout.connect(func(): push_error("Prebattle UI smoke timed out"); quit(2))
	if OS.get_cmdline_user_args().size():
		output = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(output)
	game = PreviewGame.new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame
	# The starter collection announces 收藏家 on first load; let it fade so the
	# layout shots below are not covered by the honor notice.
	await create_timer(2.4).timeout
	await process_frame

	await _menu_layout()
	await _normal_duel_flow()
	await _memory_and_cancel()
	await _rules_checks()
	await _daily_flow()

	game.queue_free()
	await process_frame
	await process_frame
	print("Prebattle UI: %d/%d checks passed" % [checks - failures, checks])
	quit(1 if failures else 0)

func _menu_layout() -> void:
	var daily := _find("每日挑战")
	var settings := _find("设置")
	_check(daily != null and settings != null, "Menu exposes the daily challenge and settings buttons")
	if daily == null or settings == null:
		return
	_check(daily.get_parent() == game.header_right, "Daily challenge belongs to the right header group")
	var drect := Rect2(daily.position, daily.size)
	var srect := Rect2(settings.position, settings.size)
	_check(drect.position.y >= srect.end.y, "Daily challenge sits below the settings button")
	_check(absf(drect.end.x - srect.end.x) <= 0.5, "Daily challenge is right-aligned with the settings button")
	_check(drect.position.x < srect.position.x, "Daily challenge extends left from the shared right edge")
	_check(drect.end.x <= 1920.0 and drect.position.x > 1400.0, "Daily challenge stays inside the right frame edge")
	_check(not drect.intersects(srect), "Daily challenge does not overlap settings")
	_check(daily.tooltip_text.begins_with("今日环境："), "Daily button tooltip still previews today's environment")
	await _shot("01-主界面-每日挑战位于设置下方")

func _normal_duel_flow() -> void:
	await _click("开始决斗")
	_check(is_instance_valid(game.dialog) and game.prebattle_ui.rolling and not game.prebattle_ui.landed, "Start duel opens the environment reel")
	_check(_has_text("第 1 步 / 共 2 步") and _has_text("正在随机刷新本局环境"), "Reel screen explains step one")
	var target: String = game.prebattle_ui.environment
	_check(target in Rules.ENVIRONMENTS, "Reel target is a valid environment")
	var strip: Control = game.prebattle_ui.reel_strip
	var reel_names := {}
	for label in strip.get_children():
		if label is Label:
			reel_names[label.text] = true
	_check(Rules.ENVIRONMENTS.all(func(name): return reel_names.has(name)), "Reel strip contains all four environments")
	_check(str(strip.get_child(strip.get_child_count() - 1).text) == target, "Reel strip ends on the rolled environment")
	var next_button := _find("选择学院")
	_check(next_button != null and next_button.disabled, "Academy step stays locked until the reel lands")
	var start_y := strip.position.y
	await create_timer(0.3).timeout
	_check(strip.position.y < start_y - 10.0, "Reel scrolls during the animation")
	_check(game.prebattle_ui.rolling, "Reel is still rolling mid-animation")
	_check(_find("选择学院").disabled, "Academy button stays disabled mid-roll")
	await _shot("02-环境滚动中")
	await _wait_roll_finished()
	_check(game.prebattle_ui.landed and not game.prebattle_ui.rolling, "Reel lands after its animation")
	var expected_y := -float(game.prebattle_ui._final_index) * REEL_ITEM_HEIGHT
	_check(absf(strip.position.y - expected_y) < 0.05, "Reel rests exactly on the rolled environment")
	_check(game.prebattle_ui.result_label.text == target, "Landed name matches the rolled environment")
	_check(not _find("选择学院").disabled, "Academy step unlocks after landing")
	_check(_has_text(Rules.ENVIRONMENT_DETAILS[target].split("\n")[0]), "Landed screen explains the environment effect")
	await _shot("03-环境揭晓")
	await _click("选择学院")
	for house in Rules.ACADEMIES:
		_check(_find("选择" + house) != null, "Academy passive offered: " + house)
	_check(_has_text("第 2 步 / 共 2 步") and _has_text(target), "Academy screen keeps the rolled environment visible")
	_check(_has_text(Rules.ENVIRONMENT_DESCRIPTIONS[target].split("\n")[0]), "Academy screen repeats the environment effect")
	await _shot("04-选择学院-本局环境")
	await _click("选择赫奇帕奇")
	_check(game.current_screen == "battle" and game.battle_mode == "normal", "Choosing an academy starts the duel")
	_check(game.battle.state.environment == target, "Duel uses the environment from the reel")
	_check(game.battle.state.academy == "赫奇帕奇" and game.save_data.academy == "赫奇帕奇", "Chosen academy passive is applied and remembered")
	_check(game.save_data.deck.size() == 15, "Deck is untouched")
	await _shot("05-决斗开局-环境与学院")
	await _click("暂停决斗")
	await _click("撤退回大厅")
	_check(game.current_screen == "menu", "Retreat returns to the menu")

func _memory_and_cancel() -> void:
	await _click("开始决斗")
	_check(game.prebattle_ui.rolling, "Starting another duel opens a fresh reel")
	game.prebattle_ui.finish_roll()
	await process_frame
	_check(not game.prebattle_ui.rolling and game.prebattle_ui.landed, "finish_roll fast-forwards the reel")
	await _click("选择学院")
	_check(_has_text("上次"), "Academy picker marks the last choice")
	var focus: Control = game.get_viewport().gui_get_focus_owner()
	_check(focus != null and str(focus.get_meta("action", "")) == "选择赫奇帕奇", "Last academy receives keyboard focus")
	await _shot("06-学院记忆")
	await _click("返回")
	_check(not is_instance_valid(game.dialog) and game.current_screen == "menu", "Back closes the academy picker without starting")
	await _click("开始决斗")
	_check(is_instance_valid(game.dialog) and game.prebattle_ui.rolling, "Reopening starts a new reel")
	await _click("返回")
	_check(not is_instance_valid(game.dialog) and game.current_screen == "menu", "Back cancels the environment reel")
	await _click("开始决斗")
	_check(is_instance_valid(game.dialog) and game.prebattle_ui.rolling, "Third duel starts its reel")
	await _click("返回")
	await create_timer(2.5).timeout
	_check(not is_instance_valid(game.dialog) and game.current_screen == "menu" and not game.prebattle_ui.landed, "Cancelling the reel leaves no late landing state")

func _rules_checks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	var seen := {}
	for i in 240:
		seen[Rules.roll_environment(rng)] = true
	_check(seen.size() == 4, "Rolled environments cover all four options")
	for name in Rules.ENVIRONMENTS:
		var probe := BattleEngine.new()
		probe.setup(game.cards, game.save_data.deck, 12345, {"academy": "格兰芬多", "environment": name, "ai_style": "none"})
		_check(str(probe.state.environment) == name, "BattleEngine accepts the explicit environment " + name)

func _daily_flow() -> void:
	var today := Daily.for_today()
	await _click("每日挑战")
	_check(game.current_screen == "daily", "Daily page still opens from the right header")
	await _click("开始挑战")
	_check(game.prebattle_ui.mode == "daily" and game.prebattle_ui.environment == today.environment, "Daily reel targets today's fixed environment")
	_check(_has_text("今日固定环境"), "Daily reel is labelled as today's fixed environment")
	await create_timer(0.3).timeout
	await _shot("07-每日挑战-固定环境滚动中")
	game.prebattle_ui.finish_roll()
	await process_frame
	_check(game.prebattle_ui.result_label.text == today.environment, "Daily reel reveals today's environment")
	await _shot("08-每日挑战-固定环境揭晓")
	await _click("选择学院")
	_check(_has_text("今日固定环境") and _has_text(today.environment), "Daily academy screen shows today's fixed environment")
	await _shot("09-每日挑战-选择学院")
	await _click("选择拉文克劳")
	_check(game.current_screen == "battle" and game.battle_mode == "daily", "Daily battle starts after the two steps")
	_check(game.battle.state.environment == today.environment and game.battle.state.ai_style == today.ai_style and game.battle.state.academy == "拉文克劳", "Daily battle matches the reveal and chosen academy")
	await _shot("10-每日挑战-开局")
