extends RefCounted
class_name GameTrials

# Forbidden Forest trials: static stage data, player-facing rules and local progress helpers.
const STAGE_COUNT := 5
const REPEAT_REWARD := 20
const REPEAT_DAILY_LIMIT := 3
const DEFAULT_HOUSE := "gryffindor"
const DAMAGE_SPELLS := ["S01", "S02", "S03", "S04", "S07", "S11", "S14"]
const Rules := preload("res://scripts/game_rules.gd")

const STAGES := [
	{
		"name": "禁林边缘",
		"environment": "禁林",
		"ai_style": "快攻铺场",
		"rule": "我方神奇动物 HP +1",
		"reward_gold": 80,
		"reward_card": "C04",
		"reward_card_name": "猫头鹰 C04",
		"random_three_cost": false,
		"reward_text": "80 G + 猫头鹰 C04",
		"enemy_deck": ["P01", "P01", "P02", "P02", "P04", "P04", "P05", "P05", "P09", "P09", "S01", "S01", "S04", "S04", "I02"],
		"hint": "低费伙伴接连登场，别让铺场滚起雪球。"
	},
	{
		"name": "满月之夜",
		"environment": "满月",
		"ai_style": "神奇动物召唤",
		"rule": "夜骐攻击巫师伤害 +1；狼人 C13 攻击 +2；狼毒药剂费用 -1",
		"reward_gold": 100,
		"reward_card": "C06",
		"reward_card_name": "月痴兽 C06",
		"random_three_cost": false,
		"reward_text": "100 G + 月痴兽 C06",
		"enemy_deck": ["C09", "C09", "C06", "C06", "C04", "C04", "C01", "C01", "P05", "P05", "P08", "P08", "S08", "S08", "M04"],
		"hint": "月圆时狼人与神奇动物一同出动，夜骐会盯紧巫师。"
	},
	{
		"name": "魔药课教室",
		"environment": "魔药课教室",
		"ai_style": "咒语控制",
		"rule": "每回合第一张魔药卡费用 -1",
		"reward_gold": 120,
		"reward_card": "M05",
		"reward_card_name": "白鲜香精 M05",
		"random_three_cost": false,
		"reward_text": "120 G + 白鲜香精 M05",
		"enemy_deck": ["P01", "P01", "P05", "P05", "S01", "S01", "S05", "S05", "S07", "S07", "S08", "S08", "M04", "M05", "M10"],
		"hint": "第一瓶魔药抢下节奏，魔药也能扭转战局。"
	},
	{
		"name": "决斗俱乐部",
		"environment": "决斗俱乐部",
		"ai_style": "咒语控制",
		"rule": "每回合第一张伤害型咒语伤害 +1",
		"reward_gold": 150,
		"reward_card": "S01",
		"reward_card_name": "除你武器 S01",
		"random_three_cost": false,
		"reward_text": "150 G + 除你武器 S01",
		"enemy_deck": ["P01", "P01", "P06", "P06", "P07", "S01", "S01", "S02", "S02", "S03", "S03", "S04", "S04", "S07", "S07"],
		"hint": "第一张伤害咒语更痛，留好解牌应对。"
	},
	{
		"name": "密室回响",
		"environment": "无",
		"ai_style": "Boss 混合",
		"rule": "Boss 巫师 HP 30；每回合第一张咒语费用 -1；我方不可饶恕咒反噬 +1",
		"reward_gold": 200,
		"reward_card": "",
		"reward_card_name": "随机 3 费卡 1 张",
		"random_three_cost": true,
		"reward_text": "200 G + 随机 3 费卡 1 张",
		"enemy_deck": ["P01", "P01", "P05", "P05", "P06", "P06", "P11", "P11", "S03", "S04", "S07", "S07", "S11", "S13", "S14"],
		"hint": "Boss 巫师 30 点生命，混合攻势考验解牌。"
	}
]

const HOUSES := [
	{"id": "gryffindor", "name": "格兰芬多", "academy": "格兰芬多", "trait": "英勇", "seal": "狮", "color": "#8b2a22"},
	{"id": "slytherin", "name": "斯莱特林", "academy": "斯莱特林", "trait": "野心", "seal": "蛇", "color": "#215640"},
	{"id": "ravenclaw", "name": "拉文克劳", "academy": "拉文克劳", "trait": "睿智", "seal": "鹰", "color": "#304d78"},
	{"id": "hufflepuff", "name": "赫奇帕奇", "academy": "赫奇帕奇", "trait": "忠诚", "seal": "獾", "color": "#8a661f"}
]

static func stage(stage_index: int) -> Dictionary:
	if stage_index < 0 or stage_index >= STAGES.size():
		return {}
	return STAGES[stage_index]

static func house(house_id: String) -> Dictionary:
	for entry in HOUSES:
		if str(entry.id) == house_id:
			return entry
	return HOUSES[0]

static func valid_house(house_id: String) -> bool:
	for entry in HOUSES:
		if str(entry.id) == house_id:
			return true
	return false

static func house_description(house_id: String) -> String:
	return str(Rules.ACADEMY_DESCRIPTIONS.get(str(house(house_id).academy), ""))

static func house_detail(house_id: String) -> String:
	return str(Rules.ACADEMY_DETAILS.get(str(house(house_id).academy), ""))

static func new_state(today := "") -> Dictionary:
	return {
		"unlocked": 1,
		"cleared": [false, false, false, false, false],
		"best_turns": [0, 0, 0, 0, 0],
		"repeat_date": today if not today.is_empty() else GameEconomy.local_date(),
		"repeat_count": 0,
		"house": DEFAULT_HOUSE
	}

static func _refresh_daily(state: Dictionary, today: String = "") -> void:
	var current := today if not today.is_empty() else GameEconomy.local_date()
	if str(state.get("repeat_date", "")) != current:
		state["repeat_date"] = current
		state["repeat_count"] = 0

static func sync_daily(save: Dictionary, today: String = "") -> void:
	_refresh_daily(ensure_state(save), today)

# Old saves predate the trials. Rebuild every field defensively while keeping valid progress.
static func ensure_state(save: Dictionary) -> Dictionary:
	var raw: Variant = save.get("trials", null)
	# Reuse the existing dictionary so callers holding a reference never go stale.
	var state: Dictionary
	if typeof(raw) == TYPE_DICTIONARY:
		state = raw
	else:
		state = new_state()
		save["trials"] = state
	var cleared: Array = [false, false, false, false, false]
	var best: Array = [0, 0, 0, 0, 0]
	var raw_cleared: Variant = state.get("cleared", [])
	var raw_best: Variant = state.get("best_turns", [])
	if typeof(raw_cleared) == TYPE_ARRAY:
		for i in mini(STAGE_COUNT, raw_cleared.size()):
			cleared[i] = bool(raw_cleared[i])
	if typeof(raw_best) == TYPE_ARRAY:
		for i in mini(STAGE_COUNT, raw_best.size()):
			best[i] = maxi(0, int(raw_best[i]))
	for i in STAGE_COUNT:
		if not bool(cleared[i]):
			best[i] = 0
	var unlocked := 1
	for i in STAGE_COUNT:
		if bool(cleared[i]) and unlocked == i + 1:
			unlocked = mini(STAGE_COUNT, i + 2)
	state["cleared"] = cleared
	state["best_turns"] = best
	state["unlocked"] = unlocked
	state["repeat_date"] = str(state.get("repeat_date", ""))
	state["repeat_count"] = clampi(int(state.get("repeat_count", 0)), 0, REPEAT_DAILY_LIMIT)
	var chosen := str(state.get("house", DEFAULT_HOUSE))
	state["house"] = chosen if valid_house(chosen) else DEFAULT_HOUSE
	save["trials"] = state
	_refresh_daily(state)
	return state

static func unlocked_stage(save: Dictionary) -> int:
	return int(ensure_state(save).unlocked)

static func is_unlocked(save: Dictionary, stage_index: int) -> bool:
	return stage_index >= 0 and stage_index < unlocked_stage(save)

static func is_cleared(save: Dictionary, stage_index: int) -> bool:
	if stage_index < 0 or stage_index >= STAGE_COUNT:
		return false
	return bool(ensure_state(save).cleared[stage_index])

static func best_turns(save: Dictionary, stage_index: int) -> int:
	if stage_index < 0 or stage_index >= STAGE_COUNT:
		return 0
	return int(ensure_state(save).best_turns[stage_index])

static func remaining_repeats(save: Dictionary) -> int:
	var state := ensure_state(save)
	return maxi(0, REPEAT_DAILY_LIMIT - int(state.repeat_count))

static func set_house(save: Dictionary, house_id: String) -> void:
	if not valid_house(house_id):
		return
	var state := ensure_state(save)
	state["house"] = house_id

static func stage_rule_lines(stage_index: int) -> String:
	var data := stage(stage_index)
	if data.is_empty():
		return ""
	var rule := str(data.rule)
	if rule.length() <= 20:
		return rule
	return rule.replace("；", "；\n")

static func next_stage_text(stage_index: int, cleared: bool) -> String:
	if stage_index >= STAGE_COUNT - 1:
		return "已是最终试炼"
	var next_data := stage(stage_index + 1)
	if cleared:
		return "已解锁：第%d关 · %s" % [stage_index + 2, next_data.name]
	return "首通后解锁：第%d关 · %s" % [stage_index + 2, next_data.name]

# Reward text for the result panel and detail page. Cards are granted by record_result().
static func _grant_reward_card(save: Dictionary, id: String, cards_by_id: Dictionary) -> Dictionary:
	var gain := GameEconomy.add_card(save, id, cards_by_id)
	return {"id": id, "gain": gain}

static func _random_three_cost(cards_by_id: Dictionary, rng: RandomNumberGenerator) -> String:
	var pool: Array = []
	for card in cards_by_id.values():
		if GameEconomy.is_collectible(card) and int(card.get("cost", 0)) == 3:
			pool.append(str(card.id))
	pool.sort()
	if pool.is_empty():
		return ""
	return str(pool[rng.randi_range(0, pool.size() - 1)])

# Called once after a trial duel. Losses never mutate progress, currency or repeat counts.
static func record_result(save: Dictionary, stage_index: int, won: bool, turns: int,
		cards_by_id: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	var state := ensure_state(save)
	if stage_index < 0 or stage_index >= STAGE_COUNT:
		return {"ok": false, "reason": "未知的试炼关卡。"}
	if not is_unlocked(save, stage_index):
		return {"ok": false, "reason": "尚未解锁，请先通关上一关。"}
	var stage_info: Dictionary = stage(stage_index)
	var old_best := int(state.best_turns[stage_index])
	if not won:
		return {
			"ok": true, "won": false, "first_clear": false, "repeat": false,
			"gold": 0, "cards": [], "repeat_limited": false,
			"best_turns": old_best, "is_new_best": false, "unlocked_next": 0,
			"repeat_count": int(state.repeat_count), "remaining_repeats": remaining_repeats(save),
			"message": "试炼败北 · 不扣加隆，不耗次数"
		}
	var result := {
		"ok": true, "won": true, "first_clear": not bool(state.cleared[stage_index]),
		"repeat": bool(state.cleared[stage_index]), "gold": 0, "cards": [],
		"repeat_limited": false, "best_turns": old_best, "is_new_best": false,
		"unlocked_next": 0, "repeat_count": int(state.repeat_count),
		"remaining_repeats": remaining_repeats(save)
	}
	var safe_turns := maxi(1, turns)
	var new_best := old_best <= 0 or safe_turns < old_best
	if new_best:
		state.best_turns[stage_index] = safe_turns
		result.best_turns = safe_turns
		result.is_new_best = true
	if result.first_clear:
		state.cleared[stage_index] = true
		state.unlocked = maxi(int(state.unlocked), mini(STAGE_COUNT, stage_index + 2))
		result.unlocked_next = mini(STAGE_COUNT, stage_index + 2) if stage_index < STAGE_COUNT - 1 else 0
		var gold := int(stage_info.reward_gold)
		result.gold = gold
		GameHonors.add_currency(save, gold)
		var outcomes: Array = []
		var reward_card := str(stage_info.reward_card)
		if not reward_card.is_empty():
			outcomes.append(_grant_reward_card(save, reward_card, cards_by_id))
		if bool(stage_info.random_three_cost):
			if rng == null:
				rng = RandomNumberGenerator.new()
				rng.randomize()
			var rolled := _random_three_cost(cards_by_id, rng)
			if not rolled.is_empty():
				outcomes.append(_grant_reward_card(save, rolled, cards_by_id))
		result.cards = outcomes
		result.message = "首次通关 · 第%d关" % (stage_index + 1)
	else:
		var used := int(state.repeat_count)
		if used < REPEAT_DAILY_LIMIT:
			used += 1
			state.repeat_count = used
			result.gold = REPEAT_REWARD
			GameHonors.add_currency(save, REPEAT_REWARD)
		else:
			result.repeat_limited = true
		result.repeat_count = used
		result.remaining_repeats = remaining_repeats(save)
		result.message = "今日重复奖励已满" if result.repeat_limited else "重复挑战奖励"
	return result

# The fixed enemy decks are part of the trial, so they may contain creature-token cards.
static func valid_enemy_deck(stage_index: int, cards_by_id: Dictionary) -> bool:
	var data := stage(stage_index)
	if data.is_empty():
		return false
	var deck: Array = data.enemy_deck
	if deck.size() != 15:
		return false
	var copies := {}
	for id in deck:
		var card: Dictionary = cards_by_id.get(str(id), {})
		if card.is_empty():
			return false
		var allowed := GameEconomy.is_collectible(card) or (str(card.get("type", "")) == "creature" and bool(card.get("isToken", false)))
		if not allowed:
			return false
		var key := str(card.name)
		copies[key] = int(copies.get(key, 0)) + 1
		if int(copies[key]) > 2:
			return false
	return true

# Options consumed by BattleEngine.setup(). Stage rules stay on the trial channel
# (instead of the generic environment channel) so the player-only wording of the
# forest rule is respected. House passives reuse the shared academy rules.
static func battle_options(stage_index: int, house_id: String) -> Dictionary:
	var info := stage(stage_index)
	var chosen := house_id if valid_house(house_id) else DEFAULT_HOUSE
	var chosen_house := house(chosen)
	var style_name := str(info.get("ai_style", "none"))
	if not style_name in Rules.AI_STYLES:
		style_name = "none"
	var options := {
		"trial": true,
		"stage": stage_index,
		"house": chosen,
		"academy": str(chosen_house.academy),
		"ai_style": style_name,
		"environment": "none",
		"enemy_deck": info.enemy_deck.duplicate() if not info.is_empty() else [],
		"enemy_hp": 20,
		"creature_hp_bonus": 0,
		"thestral_hero_bonus": 0,
		"first_potion_discount": 0,
		"first_damage_bonus": 0,
		"first_spell_discount": 0,
		"m04_discount": 0,
		"curse_backlash_bonus": 0
	}
	match stage_index:
		0: options.creature_hp_bonus = 1
		1:
			options.thestral_hero_bonus = 1
			options.m04_discount = 1
		2: options.first_potion_discount = 1
		3: options.first_damage_bonus = 1
		4:
			options.enemy_hp = 30
			options.first_spell_discount = 1
			options.curse_backlash_bonus = 1
	return options
