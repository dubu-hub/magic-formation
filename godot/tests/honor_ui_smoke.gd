# Windowed UI smoke for 荣誉室. Run from godot/:
# godot --path . --resolution 1920x1080 --script res://tests/honor_ui_smoke.gd -- <screenshot directory>
# Input uses real viewport mouse events; all state stays in memory and never touches the local save.
extends SceneTree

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
		push_error("HONOR UI FAILED: " + message)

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
	print("SHOT ", title, " ", image.get_size())

func _wait_notices_done() -> void:
	for i in 420:
		if not game.honor_ui._notice_active and not is_instance_valid(game.honor_ui.notice_node):
			return
		await process_frame
	_check(false, "Honor unlock toast did not finish")

func _run() -> void:
	create_timer(120).timeout.connect(func(): push_error("Honor UI smoke timed out"); quit(2))
	if OS.get_cmdline_user_args().size():
		output = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(output)
	game = PreviewGame.new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await process_frame

	# The starter collection unlocks 收藏家 on the first evaluation and shows the required gold toast.
	_check(is_instance_valid(game.honor_ui.notice_node), "First evaluation announces its unlock immediately")
	_check(_has_text("获得嘉奖：收藏家", game.honor_ui.notice_node), "Unlock toast uses 获得嘉奖：XXX")
	var notice_gold := false
	if is_instance_valid(game.honor_ui.notice_node):
		for label in game.honor_ui.notice_node.find_children("*", "Label", true, false):
			if label.text == "获得嘉奖：收藏家" and label.get_theme_color("font_color").is_equal_approx(Color("#ffd86b")):
				notice_gold = true
	_check(notice_gold, "Unlock toast text is gold")
	_check(_find("荣誉室") != null, "Main menu exposes the Honor Room entry")
	await _shot("01-主界面-荣誉室入口与解锁提示")
	await _wait_notices_done()
	await _shot("02-主界面-五入口")
	_check(int(game.save_data.currency) == 250 and int(game.save_data.honors.housePoints) == 15, "Initial 收藏家 reward is already credited")

	await _click("荣誉室")
	_check(game.current_screen == "honors", "Honor Room entry opens the full page")
	_check(_find("学院嘉奖") != null and _find("收藏嘉奖") != null and _find("对角巷嘉奖") != null and _find("禁林试炼嘉奖") != null and _find("每日挑战嘉奖") != null and _find("梅林勋章") != null, "Six grouped category tabs are visible")
	_check(_has_text("学院分：15") and _has_text("已获得 1 / 28 枚徽章"), "Top summary shows house points and total unlocked count")
	_check(_find("徽章_B01") != null and _find("徽章_B12") != null and _find("徽章_M01") == null, "Academy group draws exactly its badge set")
	_check(_find("徽章_B01").get_meta("earned") == false and _find("徽章_B04").get_theme_stylebox("normal").shadow_size == 0, "Locked badge is unglowing")
	_check(_has_text("获得嘉奖") == false, "Old toast is gone once faded")
	_check(_has_text("条件") and _has_text("赢得第一场对局") and _has_text("加隆 +30") and _has_text("学院分 +10"), "Detail sheet shows name condition reward and current progress section")
	_check(_has_text("当前进度") and _has_text("0 / 1"), "Detail sheet shows locked badge progress")
	await _shot("03-荣誉室-学院嘉奖锁态")

	await _click("对角巷嘉奖")
	_check(game.honor_ui.group_index == 2 and _find("徽章_B18") != null and _find("徽章_B20") != null, "Diagon Alley group shows its three badges")
	await _shot("10-荣誉室-对角巷嘉奖")
	await _click("禁林试炼嘉奖")
	_check(game.honor_ui.group_index == 3 and _find("徽章_B21") != null and _find("徽章_B23") != null, "Trial group shows its three badges")
	await _shot("11-荣誉室-禁林试炼嘉奖")
	await _click("每日挑战嘉奖")
	_check(game.honor_ui.group_index == 4 and _find("徽章_B24") != null and _find("徽章_B25") != null and _find("徽章_B25").get_theme_stylebox("normal").shadow_size == 0, "Daily group shows its two locked badges")
	await _shot("12-荣誉室-每日挑战嘉奖")

	await _click("收藏嘉奖")
	_check(game.honor_ui.group_index == 1 and game.honor_ui.selected_id == "B13", "Category tab switches group and selects its first badge")
	_check(_find("徽章_B13").get_meta("earned") == true, "收藏家 is earned from the starter collection")
	var earned_style: StyleBoxFlat = _find("徽章_B13").get_theme_stylebox("normal")
	_check(earned_style.shadow_size > 0 and earned_style.border_color == Color("#dca638"), "Earned ordinary badge has a gold border and glow")
	_check(_has_text("收集10种不同卡牌") and _has_text("加隆 +50") and _has_text("学院分 +15"), "Earned badge detail shows collection condition and reward")
	await _shot("04-收藏嘉奖-已获徽章")

	await _click("徽章_B14")
	_check(game.honor_ui.selected_id == "B14", "Clicking a badge tile selects it")
	_check(_has_text("卡池探索者") and _has_text("收集30种不同卡牌"), "Detail updates to locked collection badge")
	_check(_has_text("11 / 30") and _has_text("已收集不同卡牌"), "Locked detail shows live progress and its scope")
	_check(_has_text("加隆 +100") and _has_text("学院分 +30") and _has_text("未获得"), "Locked detail shows reward and state")
	await _shot("05-徽章详情-未获得与进度")

	# A real evaluation + announce path drives the queue for a new unlock.
	game.save_data.honors.stats.cardsPurchasedTotal = 10
	var newly := GameHonors.evaluate(game.save_data, game.cards_by_id)
	game.honor_ui.announce(newly)
	await process_frame
	_check(newly == ["B19"], "Ten recorded shop purchases unlock only 商店常客 here")
	_check(is_instance_valid(game.honor_ui.notice_node) and _has_text("获得嘉奖：商店常客", game.honor_ui.notice_node), "Actual unlock queues a 获得嘉奖：XXX toast")
	await _shot("06-解锁提示-获得嘉奖")
	var notice_width := 0.0
	if is_instance_valid(game.honor_ui.notice_node):
		notice_width = game.honor_ui.notice_node.size.x
	_check(notice_width == 760.0, "Unlock toast is laid out at the top without stealing the page")
	# 1.5 s hold + 0.6 s fade-out, followed by the queue's next-state cleanup.
	await create_timer(1.7).timeout
	if is_instance_valid(game.honor_ui.notice_node):
		_check(game.honor_ui.notice_node.modulate.a < 1.0, "Unlock toast starts its fade after the hold")
	await create_timer(0.7).timeout
	_check(not game.honor_ui._notice_active and not is_instance_valid(game.honor_ui.notice_node), "Unlock toast frees itself after the 600 ms fade")

	# A staged rich save demonstrates mixed earned/locked tiles and all three Merlin metals.
	var rich := GameHonors.new_state()
	rich.housePoints = 200
	for id in ["B01", "B02", "B03", "B08", "B09", "B10", "B13"]:
		rich.badges[id] = true
	for id in ["M01", "M02", "M03"]:
		rich.merlinMedals[id] = true
	rich.stats.wins = 3
	rich.stats.winStreak = 3
	rich.stats.houseWins = {"gryffindor": 5, "slytherin": 2, "ravenclaw": 0, "hufflepuff": 4}
	game.save_data.honors = rich
	game.honor_ui.selected_id = "B01"
	game.honor_ui.open(0)
	await process_frame
	_check(_has_text("已获得 10 / 28 枚徽章") and _has_text("学院分：200"), "Summary follows the richer saved state")
	_check(_find("徽章_B01").get_meta("earned") == true and _find("徽章_B04").get_meta("earned") == false, "Group view shows earned and locked badges together")
	_check(_find("徽章_B01").get_theme_stylebox("normal").shadow_size > 0 and _find("徽章_B04").get_theme_stylebox("normal").shadow_size == 0, "Gold glow distinguishes earned rows from gray-brown silhouettes")
	_check(_find("徽章_M01") == null, "Merlin medals are not listed under ordinary academy badges")
	await _shot("07-荣誉室-学院嘉奖混合态")

	await _click("梅林勋章")
	_check(game.honor_ui.group_index == 5 and _find("徽章_M01") != null and _find("徽章_M02") != null and _find("徽章_M03") != null, "Merlin group shows all three tier badges")
	_check(_find("徽章_M01").get_meta("rim") == "bronze" and _find("徽章_M02").get_meta("rim") == "silver" and _find("徽章_M03").get_meta("rim") == "gold", "Merlin tiles carry distinct metal rims")
	_check(_find("徽章_M01").get_theme_stylebox("normal").border_color == Color("#bd7038") and _find("徽章_M02").get_theme_stylebox("normal").border_color == Color("#d7e0ec") and _find("徽章_M03").get_theme_stylebox("normal").border_color == Color("#f0c84a"), "Copper / silver / gold border colours render on Merlin tiles")
	_check(_has_text("梅林勋章是荣誉室最高级徽章"), "Merlin wall explains the highest-tier medals")
	_check(_has_text("梅林勋章·三级") and _has_text("通关禁林试炼全部5关") and _has_text("加隆 +150") and _has_text("学院分 +50"), "Merlin detail uses the full tier name and appendix reward")
	_check(_has_text("铜边徽章") and _has_text("已获得"), "Merlin detail states its copper metal and earned state")
	await _shot("08-荣誉室-梅林勋章三色")
	await _click("徽章_M02")
	_check(game.honor_ui.selected_id == "M02" and _has_text("梅林勋章·二级") and _has_text("用3个不同学院各赢5场对局"), "Merlin tier detail switches to M02")
	_check(_has_text("银边徽章") and _has_text("已达标学院（各 5 胜）"), "M02 detail explains its silver rim and multi-house progress")
	await _shot("09-徽章详情-梅林勋章二级")

	await _click("返回")
	_check(game.current_screen == "menu", "Back returns from Honor Room to the main menu")
	_check(_find("荣誉室") != null, "Honor Room entry remains available after returning")

	game.queue_free()
	await process_frame
	await process_frame
	print("Honor UI: %d/%d checks passed" % [checks - failures, checks])
	quit(1 if failures else 0)
