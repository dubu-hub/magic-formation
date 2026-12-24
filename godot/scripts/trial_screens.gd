extends RefCounted

# All Forbidden Forest trial screens live here. main.gd keeps only a few routing
# hooks, so regular duels, the daily challenge and the shared UI helpers stay clean.
const Trials := preload("res://scripts/trial_data.gd")
const UI := preload("res://scripts/folio_ui.gd")
const MAP_LOCAL := [Vector2(224, 503), Vector2(528, 335), Vector2(826, 495), Vector2(1123, 320), Vector2(1422, 445)]
const MAP_ORIGIN := Vector2(120, 186)
const MAP_CENTER := Vector2(966, 597)
const MAP_SIZE := Vector2(1720, 860)
var game
var stage_index := -1
var detail_index := 0
var trial_house := Trials.DEFAULT_HOUSE
var last_result: Dictionary = {}

func _init(main_game) -> void:
	game = main_game

# ---------------------------------------------------------------- small helpers
func _map_pos(index: int) -> Vector2:
	return MAP_ORIGIN + MAP_LOCAL[index]

func _cleared_count(state: Dictionary) -> int:
	var count := 0
	for cleared in state.cleared:
		if bool(cleared): count += 1
	return count

func _node_state(index: int, state: Dictionary) -> String:
	if bool(state.cleared[index]): return "cleared"
	if index < int(state.unlocked): return "available"
	return "locked"

func is_in_trial() -> bool:
	return stage_index >= 0

# ---------------------------------------------------------------- parchment map
func open_map() -> void:
	Trials.sync_daily(game.save_data)
	game._save()
	stage_index = -1
	game.battle_mode = "normal"
	game._enter("trials", "禁林试炼", true)
	var content: Control = game.content
	var state := Trials.ensure_state(game.save_data)
	var cleared_count := _cleared_count(state)
	var deck_size: int = game.save_data.deck.size()
	var legal := BattleEngine.valid_deck(game.save_data.deck, game.cards_by_id)

	game._image(content, "trial_map", MAP_CENTER.x, MAP_CENTER.y, MAP_SIZE.x, MAP_SIZE.y)
	game._banner(content, "试炼进度 %d / %d" % [cleared_count, Trials.STAGE_COUNT], 960, 207, 448, 76, 32)
	game._text(content, "当前卡组 %d / 15" % deck_size, 363, 269, 26, UI.TEAL if legal else UI.RED, 2)
	game._text(content, "今日重复奖励 %d / 3" % int(state.repeat_count), 1533, 269, 26, UI.SEPIA, 1)
	var hint := "依次通关，解锁下一道试炼" if cleared_count < Trials.STAGE_COUNT else "五关已通，重返禁林刷新最佳回合"
	game._text(content, hint, 960, 291, 25, UI.INK, 2)
	for i in Trials.STAGE_COUNT:
		_draw_map_node(i, state)
	game._section(content, "重复获胜 +20 G，每日最多 3 次    ·    失败无惩罚", 960, 927, 1060, 22)

func _draw_map_node(index: int, state: Dictionary) -> void:
	var info := Trials.stage(index)
	var pos := _map_pos(index)
	var kind := _node_state(index, state)
	var button: Button = game._hit(game.content, "试炼关卡%d" % (index + 1), pos.x, pos.y + 36, 272, 278,
		_node_pressed.bind(index))
	button.tooltip_text = "第%d关 · %s" % [index + 1, info.name]
	# The wax impression masks the path; a smaller seal records completion.
	game._image(button, "trial_node_" + kind, 136, 103, 220)
	var inset: TextureRect = game._image(button, "trial_inset_%d" % (index+1), 136, 103, 121)
	if kind == "locked": inset.modulate = Color("#b9a58e")
	game._image(button, "trial_node_" + kind, 201, 49, 82)
	if kind == "available":
		game._image(button, "twinkle", 70, 47, 63)
		game._image(button, "twinkle", 208, 142, 42)
	var skin := "teal" if kind == "cleared" else ("red" if kind == "available" else "wine")
	game._banner(button, info.name, 136, 202, 229, 54, 27, skin, 2)
	var status := "未解锁"
	var color := UI.SEPIA
	if kind == "cleared":
		var best := int(state.best_turns[index])
		status = "已首通 · 最佳 %d 回合" % best if best > 0 else "已首通"
		color = UI.TEAL
	elif kind == "available":
		status = "可挑战 · 尚未首通"
		color = UI.RED
	game._text(button, status, 136, 254, 21, color, 1, false, 264)

func _node_pressed(index: int) -> void:
	var state := Trials.ensure_state(game.save_data)
	if index >= int(state.unlocked):
		game._toast("尚未解锁 · 先通关上一关", "bad", 1003)
		return
	open_detail(index)

# ---------------------------------------------------------------- stage dossier
func open_detail(index: int) -> void:
	if index < 0 or index >= Trials.STAGE_COUNT:
		return
	var state := Trials.ensure_state(game.save_data)
	if index >= int(state.unlocked):
		game._toast("尚未解锁 · 先通关上一关", "bad", 1003)
		return
	detail_index = index
	stage_index = -1
	game.battle_mode = "normal"
	var remembered := str(state.get("house", Trials.DEFAULT_HOUSE))
	trial_house = remembered if Trials.valid_house(remembered) else Trials.DEFAULT_HOUSE
	_render_detail()

func _choose_house(house_id: String) -> void:
	if not Trials.valid_house(house_id):
		return
	trial_house = house_id
	Trials.set_house(game.save_data, house_id)
	game._save()
	_render_detail()

func _render_detail() -> void:
	var index := detail_index
	var info := Trials.stage(index)
	var state := Trials.ensure_state(game.save_data)
	var cleared := bool(state.cleared[index])
	var best := int(state.best_turns[index])
	var repeat_count := int(state.repeat_count)
	var legal := BattleEngine.valid_deck(game.save_data.deck, game.cards_by_id)
	var deck_size: int = game.save_data.deck.size()
	game._enter("trial_detail", "", true)
	var content: Control = game.content
	game._heading("第%d关 · %s" % [index + 1, info.name], 960, 103, 56)
	game._back("返回地图", Callable(self, "open_map"))

	game._paper(content, 637, 596, 1122, 814)
	game._paper(content, 1530, 596, 622, 814)
	game._banner(content, "环境 · %s" % info.environment, 637, 205, 510, 76, 34)
	game._banner(content, "开局学院被动", 1530, 205, 436, 76, 34)
	game._rule(content, 631, 605, 638, true)

	# One illustration and one record; keep rule and prize information on a single axis.
	game._landscape(content, index, 354, 438, 450)
	game._section(content, "AI 流派 · %s" % info.ai_style, 354, 650, 474, 27)
	game._text(content, info.hint, 354, 711, 22, UI.INK, 0, false, 463, true)
	game._action(content, "查看 AI 卡组", 354, 792, 327, 63, show_enemy_deck_popup.bind(index), 25, "trim_teal", 2)
	game._rule(content, 354, 866, 410)
	game._text(content, "最佳回合   ·   %s" % (("%d 回合" % best) if best > 0 else "尚未通关"),
		354, 922, 26, UI.TEAL if best > 0 else UI.SEPIA, 1)

	game._section(content, "特殊规则", 906, 309, 414)
	var rule := Trials.stage_rule_lines(index)
	game._text(content, rule, 906, 407, 26 if rule.contains("\n") else 29, UI.INK, 0, false, 473, true)
	game._section(content, "首通奖励", 906, 523, 414)
	game._image(content, "coin", 696, 623, 58)
	game._amount(content, "+%d G" % int(info.reward_gold), 790, 622, 32, UI.RED, false, 127)
	var reward_card := str(info.reward_card)
	if reward_card.is_empty():
		game._image(content, "back", 1097, 624, 88)
	else:
		game._card(content, reward_card, 1097, 624, 88)
	game._text(content, "随机 3 费卡" if reward_card.is_empty() else str(info.reward_card_name), 952, 606, 23, UI.INK, 0, false, 192)
	game._text(content, "获得 1 张", 952, 648, 21, UI.TEAL, 1)
	game._rule(content, 906, 728, 461)
	game._text(content, Trials.next_stage_text(index, cleared), 906, 779, 24, UI.INK, 1, false, 470)
	game._text(content, "重复获胜 +20 G   ·   今日已领 %d / 3" % repeat_count, 906, 849, 23,
		UI.TEAL if repeat_count < Trials.REPEAT_DAILY_LIMIT else UI.RED, 0, false, 472)
	game._text(content, "已首通 · 可刷新最佳回合" if cleared else "失败无惩罚，不消耗挑战次数", 906, 917, 21, UI.SEPIA, 1, false, 474, true)

	for i in Trials.HOUSES.size():
		_draw_house_row(content, Trials.HOUSES[i], 334 + i*128)
	var chosen_house := Trials.house(trial_house)
	game._text(content, "已选：%s · %s" % [chosen_house.name, chosen_house.trait], 1530, 821, 23, UI.TEAL, 1)
	var start_button: Button = game._action(content, "再次挑战" if cleared else "开始试炼", 1530, 893, 426, 77,
		_start_from_detail, 34, "trim_red", 4)
	if not legal: game._disable(start_button)
	var deck_note := "当前卡组 %d / 15" % deck_size
	if not legal: deck_note += " · 请先调整卡组"
	game._text(content, deck_note, 1530, 960, 21, UI.SEPIA if legal else UI.RED, 1)

func _draw_house_row(parent: Control, house: Dictionary, cy: float) -> void:
	var house_id := str(house.id)
	var selected := house_id == trial_house
	var button: Button = game._hit(parent, "选择学院·" + str(house.name), 1530, cy, 531, 116,
		_choose_house.bind(house_id))
	button.tooltip_text = Trials.house_description(house_id)
	if selected:
		game._plate(button, 265.5, 58, 536, 117, "teal")
		game._image(button, "twinkle", 489, 30, 39)
	else:
		game._fill(button, game._box(Color("#fff4d437"), Color("#94653c63"), 1, 6))
	game._seal(button, house, 64, 58, 93)
	game._left(button, "%s · %s" % [house.name, house.trait], 125, 28, 26, UI.GOLD if selected else UI.INK)
	game._left(button, Trials.house_detail(house_id), 125, 78, 20, UI.CREAM if selected else UI.SEPIA, 380, true)

func _start_from_detail() -> void:
	start_trial(detail_index, trial_house)

func show_enemy_deck_popup(index: int) -> void:
	var info := Trials.stage(index)
	if info.is_empty():
		return
	var panel: Control = game._popup("AI 卡组 · %s" % info.ai_style, 1180, 804)
	var deck: Array = info.enemy_deck
	game._text(panel, "%d 张固定卡组 · 本关 AI 始终使用同一套牌" % deck.size(), 590, 709,
		22, UI.SEPIA, 0, false, 1080, true)
	for i in deck.size():
		var cx := 150.0 + (i % 5) * 220.0
		var cy := 178.0 + floori(i / 5.0) * 205.0
		game._card(panel, str(deck[i]), cx, cy, 124)
	game._action(panel, "关闭", 590, 755, 262, 52, Callable(game, "_close_dialog"), 26, "trim_red", 2)

# ---------------------------------------------------------------- starting a trial
func start_trial(index: int, house_id: String) -> void:
	if index < 0 or index >= Trials.STAGE_COUNT:
		return
	var state := Trials.ensure_state(game.save_data)
	if index >= int(state.unlocked):
		game._toast("尚未解锁 · 先通关上一关", "bad", 1003)
		return
	if not BattleEngine.valid_deck(game.save_data.deck, game.cards_by_id):
		game._toast("卡组必须正好 15 张且符合组牌规则，请先调整卡组。", "bad")
		return
	if not Trials.valid_house(house_id):
		house_id = Trials.DEFAULT_HOUSE
	trial_house = house_id
	Trials.set_house(game.save_data, house_id)
	game._close_dialog()
	game.selected_hand = -1
	game.battle_finished = false
	game.spells_cast = 0
	game.preview_spell = ""
	stage_index = index
	detail_index = index
	last_result = {}
	game.battle_mode = "trial"
	var seed_value := int(Time.get_ticks_usec() % 2147483646) + 1
	var battle := BattleEngine.new()
	battle.setup(game.cards, game.save_data.deck, seed_value, Trials.battle_options(index, house_id))
	if battle.state.is_empty():
		stage_index = -1
		game.battle_mode = "normal"
		game._toast("试炼初始化失败，请检查当前卡组。", "bad")
		return
	game.battle = battle
	game._setup_feedback()
	game.refresh_battle()

func replay() -> void:
	start_trial(stage_index, trial_house)

# Called by main._finish_battle() once the battle animation is complete.
func finish_battle(won: bool, turns: int) -> void:
	if stage_index < 0:
		return
	var state := Trials.ensure_state(game.save_data)
	if stage_index >= int(state.unlocked):
		return
	last_result = Trials.record_result(game.save_data, stage_index, won, turns, game.cards_by_id)
	var context := {
		"won": won, "daily": false, "trial": true,
		"academy": str(game.battle.state.get("academy", "")) if game.battle != null else "",
		"hp": int(game.battle.state.heroes.player) if game.battle != null else 0,
		"metrics": game.battle.honor_snapshot() if game.battle != null else {}
	}
	var unlocked := GameHonors.record_match(game.save_data, context, game.cards_by_id)
	last_result["honors_unlocked"] = unlocked
	game.result_reward = last_result
	game._save()
	game.show_result(won)

# ---------------------------------------------------------------- trial result
func render_result(won: bool) -> void:
	var index := stage_index
	if index < 0 or index >= Trials.STAGE_COUNT:
		return
	var info := Trials.stage(index)
	var result := last_result
	var first_clear := bool(result.get("first_clear", false))
	var gold := int(result.get("gold", 0))
	var best := int(result.get("best_turns", Trials.best_turns(game.save_data, index)))
	var cards_out: Array = result.get("cards", [])
	var repeat_count := int(result.get("repeat_count", Trials.ensure_state(game.save_data).repeat_count))
	var repeat_limited := bool(result.get("repeat_limited", false))
	var turns := int(game.battle.state.turn) if game.battle != null else 0
	var hp := int(game.battle.state.heroes.player) if game.battle != null else 0
	var max_hp := 20
	if game.battle != null:
		max_hp = int(game.battle.state.get("hero_max", {}).get("player", 20))
	game._enter("result", "", true)
	game._back("返回试炼地图", Callable(self, "open_map"))
	# The regular result page bakes coin rows into result_right. Trial rewards have
	# their own layout, so hide that layer and paint a clean parchment instead.
	for child in game.right_area.get_children():
		if child is TextureRect: child.visible = false
	if not won:
		var muted: Control = game._group(game.left_area, 535, 528, 940, 946)
		var fade: StyleBoxFlat = game._box(Color("#17132965"), Color.TRANSPARENT, 0, 420)
		fade.shadow_size = 56
		fade.shadow_color = Color("#17132930")
		game._fill(muted, fade)
	game._text(game.left_area, "第%d关 · %s" % [index + 1, info.name], 548, 710, 26, UI.CREAM, 2, true, 920)
	game._banner(game.left_area, "试炼胜利" if won else "试炼败北", 548, 794, 580, 126, 65,
		"trim_red" if won else "trim_wine", 9)
	game._text(game.left_area, "%d 回合%s    ·    剩余生命 %d / %d" % [turns, "获胜" if won else "结束", hp, max_hp],
		548, 938, 30, UI.CREAM, 2, true, 920)
	if won:
		var record_text := "最佳回合：%d 回合" % best
		if bool(result.get("is_new_best", false)): record_text = "最佳回合更新：%d 回合" % best
		game._text(game.left_area, record_text, 548, 987, 24, UI.GOLD, 2, true, 920)
	else:
		game._text(game.left_area, "失败不扣加隆 · 不消耗今日挑战次数", 548, 987, 24, UI.GOLD, 2, true, 920)

	game._paper(game.right_area, 1370, 564, 690, 726)
	game._banner(game.right_area, "试炼奖励" if won else "试炼结算", 1370, 243, 418, 88, 39)
	if won:
		var gold_label := "首通奖励"
		if not first_clear:
			gold_label = "今日重复奖励已满" if repeat_limited else "重复挑战奖励"
		game._image(game.right_area, "coin", 1096, 336, 46)
		game._left(game.right_area, gold_label, 1142, 336, 31, UI.INK)
		game._amount(game.right_area, "+%d G" % gold, 1592, 334, 39, UI.RED if gold > 0 else UI.SEPIA)
		game._rule(game.right_area, 1370, 385, 548)
		if first_clear and not cards_out.is_empty():
			_draw_reward_card_row(cards_out[0], index, info)
		elif first_clear:
			game._text(game.right_area, "首通奖励已发放", 1370, 470, 33, UI.TEAL, 2, false, 560, true)
			game._text(game.right_area, "可再次挑战刷新最佳回合", 1370, 531, 24, UI.SEPIA, 1, false, 560, true)
		else:
			game._text(game.right_area, "再次凯旋", 1370, 470, 37, UI.TEAL, 2, false, 560, true)
			var repeat_note := "今日剩余 %d 次重复奖励机会" % int(result.get("remaining_repeats", 0))
			if repeat_limited: repeat_note = "今日 3 次重复奖励已领满，明日刷新"
			game._text(game.right_area, repeat_note, 1370, 531, 24, UI.SEPIA, 1, false, 580, true)
		game._left(game.right_area, "最佳回合", 1110, 610, 29, UI.SEPIA)
		var best_text := "%d 回合" % best
		if bool(result.get("is_new_best", false)): best_text += " · 新纪录"
		game._text(game.right_area, best_text, 1500, 608, 34, UI.RED, 2, false, 360, true)
		game._text(game.right_area, "今日重复奖励  %d / 3" % repeat_count, 1370, 664, 26,
			UI.TEAL if repeat_count < Trials.REPEAT_DAILY_LIMIT else UI.RED, 1, false, 560, true)
		var next_text := "再次挑战可继续刷新本关最佳回合"
		if first_clear and int(result.get("unlocked_next", 0)) > 0:
			next_text = "已解锁：第%d关 · %s" % [index + 2, Trials.stage(index + 1).name]
		elif first_clear and index == Trials.STAGE_COUNT - 1:
			next_text = "五关试炼已全部首通"
		game._text(game.right_area, next_text, 1370, 713, 25, UI.TEAL, 1, false, 580, true)
		game._text(game.right_area, "失败无惩罚 · 不消耗次数 · 每日重复奖励最多 3 次", 1370, 769, 20,
			UI.SEPIA, 1, false, 600, true)
	else:
		game._text(game.right_area, "无惩罚", 1370, 430, 47, UI.TEAL, 3, false)
		game._text(game.right_area, "不扣加隆 · 不消耗今日次数", 1370, 507, 29, UI.INK, 1, false, 560, true)
		var best_note := ("最佳回合仍为 %d 回合" % best) if best > 0 else "尚未创下最佳回合"
		game._text(game.right_area, best_note, 1370, 580, 29, UI.SEPIA, 1, false, 560, true)
		game._text(game.right_area, "今日重复奖励  %d / 3" % repeat_count, 1370, 649, 26, UI.TEAL, 1, false, 560, true)
		game._text(game.right_area, "调整学院被动或卡组后，随时可以再试一次。", 1370, 712, 23, UI.SEPIA, 1, false, 580, true)
		game._text(game.right_area, "失败不占用每日重复奖励次数", 1370, 768, 20, UI.SEPIA, 1, false, 560, true)

	var show_next := won and first_clear and int(result.get("unlocked_next", 0)) > 0
	if show_next:
		game._action(game.right_area, "下一关", 1214, 833, 270, 77, Callable(self, "open_detail").bind(index + 1), 31, "trim_teal", 3)
	else:
		game._action(game.right_area, "返回地图", 1214, 833, 270, 77, Callable(self, "open_map"), 31, "trim_teal", 3)
	game._action(game.right_area, "再次挑战", 1521, 833, 270, 77, Callable(self, "replay"), 31, "trim_red", 3)

func _draw_reward_card_row(outcome: Dictionary, index: int, info: Dictionary) -> void:
	var outcome_id := str(outcome.get("id", ""))
	var card: Dictionary = game.cards_by_id.get(outcome_id, {})
	if card.is_empty():
		game._text(game.right_area, "首通奖励已发放", 1370, 470, 33, UI.TEAL, 2, false, 560, true)
		return
	var gain: Dictionary = outcome.get("gain", {})
	game._card(game.right_area, outcome_id, 1176, 498, 88)
	var heading := "首通卡牌"
	if bool(info.get("random_three_cost", false)): heading += " · 随机 3 费"
	game._left(game.right_area, heading, 1252, 426, 22, UI.SEPIA)
	game._left(game.right_area, "%s  %s" % [str(card.name), outcome_id], 1252, 461, 28, UI.INK, 410, true)
	var gain_text := "已收入收藏（%d / 2）" % int(gain.get("count", 0))
	var gain_color := UI.TEAL
	if int(gain.get("dust", 0)) > 0:
		gain_text = "收藏已满，自动分解 +%d G" % int(gain.dust)
		gain_color = UI.RED
	elif bool(gain.get("added", false)):
		gain_text = "已收入收藏（%d / 2）" % int(gain.get("count", 0))
	game._left(game.right_area, gain_text, 1252, 505, 22, gain_color, 410, true)
	game._left(game.right_area, "首通奖励：" + str(info.reward_text), 1252, 547, 20, UI.SEPIA, 410, true)
