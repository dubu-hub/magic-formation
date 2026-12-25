# Run with --path godot --resolution 1920x1080 --script res://tests/trial_ui_smoke.gd -- <screenshot directory>.
# All input goes through the viewport; the in-memory save never touches the real local save.
extends SceneTree

class PreviewGame extends "res://scripts/main.gd":
	func _load_progress() -> Dictionary:
		var save := GameEconomy.new_save(cards)
		save["features_unlocked"] = true
		return save
	func _save() -> void:
		pass

const Trials := preload("res://scripts/trial_data.gd")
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
		push_error("TRIAL UI FAILED: " + message)

func _find(action: String, index := 0) -> Button:
	var scope: Node = game.dialog if is_instance_valid(game.dialog) else game.content
	for button in scope.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.get_meta("action", "") == action:
			if index == 0: return button
			index -= 1
	return null

func _has_text(fragment: String, scope: Node = null) -> bool:
	if scope == null:
		scope = game.dialog if is_instance_valid(game.dialog) else game.content
	for label in scope.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text.contains(fragment):
			return true
	return false

func _count_exact_label(caption: String, scope: Node = null) -> int:
	if scope == null:
		scope = game.dialog if is_instance_valid(game.dialog) else game.content
	var count := 0
	for label in scope.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == caption: count += 1
	return count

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

func _shot(title: String, cursor := Vector2(10, 10)) -> void:
	_move(game.stage.get_global_transform() * cursor)
	await process_frame
	if output.is_empty():
		return
	var folder := output.path_join(title.get_base_dir())
	DirAccess.make_dir_recursive_absolute(folder)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(output.path_join(title + ".png")) != OK:
		_check(false, "Could not save " + title)
	print("SHOT ", title, " ", image.get_size())

func _settle() -> void:
	for i in 1200:
		if game.current_screen != "battle" or (not game.fx.closing and game.fx.pending == 0 and game.battle.state.winner == ""):
			return
		game.fx.advance(16)
		await process_frame
	_check(false, "Battle failed to settle")

func _enemy_card_count(id: String) -> int:
	var s: Dictionary = game.battle.state
	var count := 0
	for pile in [s.hands.enemy, s.decks.enemy, s.discard.enemy, s.grave.enemy]:
		count += pile.count(id)
	for unit in s.boards.enemy:
		if str(unit.get("baseId", unit.get("id", ""))) == id: count += 1
	return count

func _force_win() -> void:
	var s: Dictionary = game.battle.state
	s.boards.player.clear()
	s.boards.enemy.clear()
	s.boards.player.append(game.battle._new_unit("P01", 0, 0, "player"))
	s.heroes.enemy = 1
	s.heroes.player = 20
	s.hands.enemy.clear()
	s.decks.enemy.clear()
	s.discard.enemy.clear()
	s.first_spell_used.enemy = true
	game.refresh_battle()
	await process_frame
	await _click("结束回合")
	await _settle()

func _force_loss() -> void:
	var s: Dictionary = game.battle.state
	s.boards.player.clear()
	s.boards.enemy.clear()
	s.boards.enemy.append(game.battle._new_unit("P01", 0, 0, "enemy"))
	s.heroes.player = 1
	s.heroes.enemy = 50
	s.hands.player.clear()
	s.decks.player.clear()
	s.discard.player.clear()
	s.hands.enemy.clear()
	s.decks.enemy.clear()
	s.discard.enemy.clear()
	game.refresh_battle()
	await process_frame
	await _click("结束回合")
	await _settle()

func _run() -> void:
	create_timer(150).timeout.connect(func(): push_error("Trial UI smoke timed out"); quit(2))
	if OS.get_cmdline_user_args().size():
		output = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(output)
	game = PreviewGame.new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await _shot("01-主界面-禁林试炼入口")
	_check(_find("禁林试炼") != null, "Main menu exposes the forest trial entry")
	await _click("禁林试炼")
	_check(game.current_screen == "trials", "Trial entry opens the parchment map")
	_check(is_instance_valid(game.trial_ui) and game.current_screen == "trials", "Trial controller is connected")
	_check(_find("试炼关卡1") != null and _find("试炼关卡5") != null, "Map shows all five stage nodes")
	_check(_has_text("可挑战 · 尚未首通") and _has_text("未解锁"), "Initial map shows available and locked states")
	await _shot("02-禁林试炼-羊皮纸地图")

	await _click("试炼关卡2")
	_check(game.current_screen == "trials" and is_instance_valid(game.toast), "Locked node stays on the map and warns the player")
	await _shot("细节/未解锁提示")

	await _click("试炼关卡1")
	_check(game.current_screen == "trial_detail", "Unlocked node opens the stage dossier")
	_check(_has_text("第1关 · 禁林边缘"), "Detail title shows stage number and name")
	_check(_has_text("环境 · 禁林"), "Detail shows environment")
	_check(_has_text("AI 流派 · 快攻铺场"), "Detail shows AI style")
	_check(_has_text("我方神奇动物 HP +1"), "Detail shows special rule")
	_check(_has_text("80 G") and _has_text("猫头鹰 C04"), "Detail shows first-clear reward")
	_check(_has_text("尚未通关"), "Detail shows best-turn empty state")
	_check(_find("选择学院·格兰芬多") != null and _find("选择学院·赫奇帕奇") != null, "Four house passives are offered before battle")
	await _shot("03-关卡详情-禁林边缘")

	await _click("查看 AI 卡组")
	_check(is_instance_valid(game.dialog), "AI deck popup opens")
	_check(_has_text("15 张固定卡组"), "AI deck popup documents the fixed 15-card list")
	await _shot("04-AI固定卡组")
	await _click("关闭")
	_check(not is_instance_valid(game.dialog), "AI deck popup closes")

	await _click("选择学院·斯莱特林")
	_check(game.trial_ui.trial_house == "slytherin" and str(game.save_data.trials.house) == "slytherin", "House selection is remembered")
	await _shot("细节/已选斯莱特林")
	await _click("开始试炼")
	_check(game.current_screen == "battle" and game.battle_mode == "trial", "Stage starts in the shared battle screen")
	var s: Dictionary = game.battle.state
	_check(int(s.heroes.enemy) == 20 and int(s.hero_max.enemy) == 20, "Stage 1 keeps the regular enemy wizard")
	_check(str(s.trial.house) == "slytherin" and str(s.trial.academy) == "斯莱特林", "Battle state carries the selected house")
	_check(str(s.academy) == "斯莱特林", "Shared academy passive is active in the trial")
	_check(str(s.environment) == "", "Trial stage rules stay on the dedicated trial channel")
	_check(_enemy_card_count("P09") == 2 and _enemy_card_count("S04") == 2, "Stage 1 uses its fixed fast-swarm AI deck")
	_check(_has_text("第1关 · 禁林边缘") and _has_text("特殊规则｜我方神奇动物 HP +1"), "Battle top banner shows stage name and rule")
	_check(_has_text("学院 · 斯莱特林"), "Battle top area shows the chosen academy")
	await _shot("05-试炼战斗-顶部关卡名与规则横幅")

	await _force_win()
	_check(game.current_screen == "result", "Winning a trial settles on the result page")
	_check(bool(game.result_reward.first_clear) and int(game.result_reward.gold) == 80, "First clear reports 80 G")
	_check(int(game.save_data.currency) == 460 and GameEconomy.collection_count(game.save_data, "C04") == 1, "First clear credits C04, 80 G and live honor rewards")
	_check(GameHonors.is_earned(game.save_data, "B21") and GameHonors.is_earned(game.save_data, "B01"), "First trial win unlocks its trial badge and first-win badge")
	_check(int(game.save_data.trials.unlocked) == 2 and bool(game.save_data.trials.cleared[0]), "First clear unlocks stage 2")
	_check(int(game.save_data.trials.best_turns[0]) == 1, "First clear records best turns")
	_check(game.save_data.matches.is_empty() and int(game.save_data.stats.wins) == 0, "Trial is separate from ordinary duel history")
	_check(_has_text("试炼胜利") and _has_text("首通奖励") and _has_text("猫头鹰") and _has_text("已解锁：第2关"), "Victory panel explains reward, card and unlock")
	_check(_find("下一关") != null and _find("再次挑战") != null, "Victory offers next stage and replay")
	await _shot("06-首通奖励-猫头鹰")

	await _click("下一关")
	_check(game.current_screen == "trial_detail" and game.trial_ui.detail_index == 1, "Next stage opens its detail page")
	_check(_has_text("第2关 · 满月之夜"), "Stage 2 title")
	_check(_has_text("环境 · 满月") and _has_text("AI 流派 · 神奇动物召唤"), "Stage 2 environment and AI style")
	_check(_has_text("夜骐攻击巫师伤害 +1") and _has_text("狼毒药剂费用 -1"), "Stage 2 special rule")
	_check(_has_text("100 G") and _has_text("月痴兽 C06"), "Stage 2 first-clear reward")
	await _shot("07-关卡详情-满月之夜")
	await _click("开始试炼")
	_check(game.current_screen == "battle" and str(game.battle.state.academy) == "斯莱特林", "Stage 2 reuses the remembered house")
	_check(_enemy_card_count("C09") == 2 and _enemy_card_count("C06") == 2, "Stage 2 uses its fixed creature AI deck")
	await _force_loss()
	_check(game.current_screen == "result" and not bool(game.save_data.trials.cleared[1]), "Losing stage 2 does not clear it")
	_check(int(game.save_data.currency) == 460 and int(game.save_data.trials.unlocked) == 2, "Loss costs no gold and unlocks nothing")
	_check(int(game.save_data.trials.repeat_count) == 0, "Loss does not consume a daily repeat")
	_check(int(game.save_data.trials.best_turns[1]) == 0, "Loss does not set a best turn")
	_check(_has_text("试炼败北") and _has_text("无惩罚") and _has_text("不扣加隆"), "Loss panel explains the no-penalty rule")
	await _shot("08-试炼败北-无惩罚")
	await _click("返回地图")
	_check(game.current_screen == "trials", "Result returns to the map")
	_check(_has_text("已首通 · 最佳 1 回合") and _has_text("可挑战 · 尚未首通") and _has_text("未解锁"), "Map shows cleared, available and locked nodes together")
	await _shot("09-羊皮纸地图-三种节点状态")

	await _click("试炼关卡1")
	_check(game.current_screen == "trial_detail", "Cleared node opens again")
	_check(_has_text("已首通") and _has_text("1 回合") and _has_text("已解锁：第2关"), "Cleared detail shows first-clear state and best turns")
	_check(_find("再次挑战") != null, "Cleared stage offers replay")
	await _shot("10-关卡详情-已首通")
	await _click("再次挑战")
	_check(game.current_screen == "battle" and game.battle_mode == "trial", "Replay launches from the detail page")
	await _force_win()
	_check(game.current_screen == "result" and not bool(game.result_reward.first_clear), "Replay produces a repeat result")
	_check(int(game.result_reward.gold) == 20 and int(game.save_data.trials.repeat_count) == 1, "Repeat win grants +20 G and uses one daily repeat")
	_check(int(game.save_data.currency) == 480 and int(game.save_data.trials.best_turns[0]) == 1, "Repeat reward is credited and the faster best is kept")
	_check(_has_text("重复挑战奖励") and _has_text("再次凯旋") and _has_text("今日重复奖励  1 / 3"), "Repeat result explains the daily repeat ledger")
	await _shot("11-重复挑战奖励")
	await _click("返回地图")
	_check(game.current_screen == "trials" and _has_text("今日重复奖励 1 / 3"), "Map repeats count after the win")

	# Fast-forward a representative late-game save in memory for the remaining stage visuals.
	game.save_data.trials.unlocked = 5
	game.save_data.trials.cleared = [true, true, true, true, false]
	game.save_data.trials.best_turns = [6, 7, 8, 9, 0]
	game.trial_ui.open_map()
	_check(game.current_screen == "trials" and _has_text("试炼进度 4 / 5") and _has_text("可挑战 · 尚未首通"), "Late-game map shows four cleared stages and the final challenge")
	await _shot("12-羊皮纸地图-终关前")
	for idx in [2, 3, 4]:
		game.trial_ui.open_detail(idx)
		await process_frame
		await process_frame
		_check(game.current_screen == "trial_detail", "Detail opens for stage %d" % (idx + 1))
		var info: Dictionary = Trials.stage(idx)
		_check(_has_text("第%d关 · %s" % [idx + 1, info.name]), "Stage title %d" % (idx + 1))
		_check(_has_text("环境 · %s" % info.environment), "Stage environment %d" % (idx + 1))
		_check(_has_text("AI 流派 · %s" % info.ai_style), "Stage AI style %d" % (idx + 1))
		_check(_has_text(str(info.rule).split("；")[0]), "Stage rule %d" % (idx + 1))
		_check(_has_text("%d G" % int(info.reward_gold)), "Stage gold %d" % (idx + 1))
		await _shot("%02d-关卡详情-%s" % [13 + idx - 2, info.name])
	# Final stage uses the shared academy picker; choosing Ravenclaw stacks with the Boss rule.
	game.trial_ui.open_detail(4)
	await process_frame
	await _click("选择学院·拉文克劳")
	_check(game.trial_ui.trial_house == "ravenclaw" and _has_text("已选：拉文克劳 · 睿智"), "Ravenclaw can be selected before the final stage")
	await _shot("细节/第5关-已选拉文克劳")
	await _click("开始试炼")
	_check(game.current_screen == "battle" and game.battle_mode == "trial", "Boss trial starts")
	var boss_state: Dictionary = game.battle.state
	_check(int(boss_state.heroes.enemy) == 30 and int(boss_state.hero_max.enemy) == 30, "Boss wizard starts with 30 HP")
	_check(str(boss_state.academy) == "拉文克劳" and bool(boss_state.trial.first_spell_discount), "Ravenclaw and the final-stage rule are both active")
	_check(_has_text("第5关 · 密室回响"), "Boss battle banner shows the stage name")
	_check(_has_text("特殊规则｜Boss 巫师 HP 30；每回合第一张咒语费用 -1；我方不可饶恕咒反噬 +1"), "Boss battle banner shows the complete special rule")
	_check(_has_text("Boss 巫师"), "Boss wizard is labelled on the board")
	_check(_count_exact_label("Boss 巫师") >= 1, "Boss board plate uses the Boss title")
	# Put two spells in hand to verify the visible discounted cost badge (2 - 1 stage - 1 Ravenclaw = 0).
	boss_state.hands.player = ["S01", "S02"]
	boss_state.mana.player = 3
	game.refresh_battle()
	await process_frame
	_check(game.battle.card_cost("player", "S01") == 0, "Final stage + Ravenclaw make the first spell free")
	_check(_has_text("0 费"), "The hand shows the discounted 0-cost badge")
	_check(_has_text("结束回合"), "Shared battle controls are reused in the Boss fight")
	await _shot("16-第5关Boss-30生命与规则横幅")

	game.queue_free()
	await process_frame
	await process_frame
	print("Trial UI: %d/%d checks passed" % [checks - failures, checks])
	quit(1 if failures else 0)
