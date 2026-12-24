extends RefCounted
class_name GameHonors

# The Honor Room is entirely local. Badge definitions mirror Appendix E exactly:
# IDs, names, conditions and rewards are data, so UI and rules stay in lockstep.
const GROUPS := ["学院嘉奖", "收藏嘉奖", "对角巷嘉奖", "禁林试炼嘉奖", "每日挑战嘉奖", "梅林勋章"]
const UNFORGIVABLE_IDS := ["S13", "S14", "S15"]
# B16 names the twelve original magical-creature cards explicitly. Later cards
# (such as the collectible C13 wolf) stay part of the collection counts and M03.
const CREATURE_BADGE_IDS := ["C01", "C02", "C03", "C04", "C05", "C06", "C07", "C08", "C09", "C10", "C11", "C12"]

const HOUSE_KEYS := {
	"格兰芬多": "gryffindor",
	"斯莱特林": "slytherin",
	"拉文克劳": "ravenclaw",
	"赫奇帕奇": "hufflepuff",
	"gryffindor": "gryffindor",
	"slytherin": "slytherin",
	"ravenclaw": "ravenclaw",
	"hufflepuff": "hufflepuff"
}
const HOUSE_NAMES := {
	"gryffindor": "格兰芬多",
	"slytherin": "斯莱特林",
	"ravenclaw": "拉文克劳",
	"hufflepuff": "赫奇帕奇"
}

const BADGES := [
	{"id":"B01","name":"首胜嘉奖","group":"学院嘉奖","condition":"赢得第一场对局","gold":30,"points":10,"target":1,"metric":"wins","glyph":"胜"},
	{"id":"B02","name":"三连胜","group":"学院嘉奖","condition":"连续赢得3场对局","gold":50,"points":15,"target":3,"metric":"win_streak","glyph":"连"},
	{"id":"B03","name":"咒语课代表","group":"学院嘉奖","condition":"单局打出5张咒语卡","gold":40,"points":10,"target":5,"metric":"best_spells","glyph":"咒"},
	{"id":"B04","name":"神奇动物学家","group":"学院嘉奖","condition":"单局打出或召唤3只神奇动物","gold":40,"points":10,"target":3,"metric":"best_creatures","glyph":"兽"},
	{"id":"B05","name":"魔药课代表","group":"学院嘉奖","condition":"单局打出3张魔药卡","gold":40,"points":10,"target":3,"metric":"best_potions","glyph":"药"},
	{"id":"B06","name":"装备收藏家","group":"学院嘉奖","condition":"单局装备2张物品卡","gold":40,"points":10,"target":2,"metric":"best_items","glyph":"装"},
	{"id":"B07","name":"黑魔法研究者","group":"学院嘉奖","condition":"单局使用1张不可饶恕咒","gold":50,"points":15,"target":1,"metric":"best_unforgivables","glyph":"黑"},
	{"id":"B08","name":"无伤胜利","group":"学院嘉奖","condition":"以20点以上巫师HP获胜","gold":60,"points":20,"target":20,"metric":"best_win_hp","glyph":"伤"},
	{"id":"B09","name":"连锁大师","group":"学院嘉奖","condition":"累计触发3次咒语连锁","gold":50,"points":15,"target":3,"metric":"chain_triggers","glyph":"链"},
	{"id":"B10","name":"变形术实践","group":"学院嘉奖","condition":"用麦格将2个单位变成猫","gold":40,"points":10,"target":2,"metric":"polyjuice_cats","glyph":"猫"},
	{"id":"B11","name":"护盾专家","group":"学院嘉奖","condition":"单局获得5点以上护盾","gold":40,"points":10,"target":5,"metric":"best_shields","glyph":"盾"},
	{"id":"B12","name":"神奇动物伙伴","group":"学院嘉奖","condition":"单局用海格或纽特召唤2只神奇动物","gold":40,"points":10,"target":2,"metric":"best_partner_summons","glyph":"伴"},
	{"id":"B13","name":"收藏家","group":"收藏嘉奖","condition":"收集10种不同卡牌","gold":50,"points":15,"target":10,"metric":"distinct_cards","glyph":"藏"},
	{"id":"B14","name":"卡池探索者","group":"收藏嘉奖","condition":"收集30种不同卡牌","gold":100,"points":30,"target":30,"metric":"distinct_cards","glyph":"探"},
	{"id":"B15","name":"传说收藏","group":"收藏嘉奖","condition":"获得1张传说卡","gold":80,"points":20,"target":1,"metric":"legendary_cards","glyph":"传"},
	{"id":"B16","name":"神奇动物图鉴","group":"收藏嘉奖","condition":"收集全部12张神奇动物卡","gold":120,"points":35,"target":12,"metric":"creature_cards","glyph":"图"},
	{"id":"B17","name":"黑魔法档案","group":"收藏嘉奖","condition":"收集全部3张不可饶恕咒","gold":100,"points":30,"target":3,"metric":"unforgivable_cards","glyph":"档"},
	{"id":"B18","name":"第一桶金","group":"对角巷嘉奖","condition":"累计获得500加隆","gold":30,"points":10,"target":500,"metric":"gold_earned","glyph":"金"},
	{"id":"B19","name":"商店常客","group":"对角巷嘉奖","condition":"购买10张单卡","gold":50,"points":15,"target":10,"metric":"cards_purchased","glyph":"购"},
	{"id":"B20","name":"猫头鹰邮差","group":"对角巷嘉奖","condition":"开10个卡包","gold":50,"points":15,"target":10,"metric":"packs_opened","glyph":"包"},
	{"id":"B21","name":"禁林初探","group":"禁林试炼嘉奖","condition":"通关禁林试炼第1关","gold":40,"points":10,"target":1,"metric":"trial_clear_count","glyph":"林"},
	{"id":"B22","name":"禁林行者","group":"禁林试炼嘉奖","condition":"通关禁林试炼第3关","gold":80,"points":20,"target":3,"metric":"trial_clear_count","glyph":"行"},
	{"id":"B23","name":"禁林征服者","group":"禁林试炼嘉奖","condition":"通关禁林试炼第5关","gold":150,"points":40,"target":5,"metric":"trial_clear_count","glyph":"王"},
	{"id":"B24","name":"每日首胜","group":"每日挑战嘉奖","condition":"完成1次每日挑战胜利","gold":50,"points":15,"target":1,"metric":"daily_wins","glyph":"日"},
	{"id":"B25","name":"每日达人","group":"每日挑战嘉奖","condition":"累计完成7次每日挑战胜利","gold":100,"points":30,"target":7,"metric":"daily_wins","glyph":"达"},
	{"id":"M01","name":"梅林勋章·三级","group":"梅林勋章","condition":"通关禁林试炼全部5关","gold":150,"points":50,"target":5,"metric":"trial_clear_count","glyph":"梅","rim":"bronze","tier":"III"},
	{"id":"M02","name":"梅林勋章·二级","group":"梅林勋章","condition":"用3个不同学院各赢5场对局","gold":200,"points":60,"target":3,"metric":"merlin_houses","glyph":"梅","rim":"silver","tier":"II"},
	{"id":"M03","name":"梅林勋章·一级","group":"梅林勋章","condition":"收集全部可收藏卡牌各至少1张","gold":300,"points":80,"target":0,"metric":"all_collectible_cards","glyph":"梅","rim":"gold","tier":"I"}
]

const STAT_INT_KEYS := [
	"wins", "lossStreak", "winStreak", "spellsPlayedTotal", "creaturesPlayedTotal",
	"potionsPlayedTotal", "itemsPlayedTotal", "unforgivableUsedTotal", "chainTriggersTotal",
	"polyjuiceCatCount", "shieldGainedTotal", "goldEarnedTotal", "cardsPurchasedTotal",
	"packsOpenedTotal", "dailyWinsTotal"
]
const BEST_MATCH_KEYS := ["spells", "creatures", "potions", "items", "unforgivables", "shields", "partner_summons", "win_hp"]
const COLLECTION_METRICS := ["distinct_cards", "legendary_cards", "creature_cards", "unforgivable_cards", "all_collectible_cards"]

static func new_stats() -> Dictionary:
	return {
		"wins": 0, "lossStreak": 0, "winStreak": 0,
		"spellsPlayedTotal": 0, "creaturesPlayedTotal": 0, "potionsPlayedTotal": 0,
		"itemsPlayedTotal": 0, "unforgivableUsedTotal": 0, "chainTriggersTotal": 0,
		"polyjuiceCatCount": 0, "shieldGainedTotal": 0, "goldEarnedTotal": 0,
		"cardsPurchasedTotal": 0, "packsOpenedTotal": 0,
		"trialCleared": [false, false, false, false, false], "dailyWinsTotal": 0,
		"houseWins": {"gryffindor": 0, "slytherin": 0, "ravenclaw": 0, "hufflepuff": 0},
		# A single-duel condition still needs a persistent "current progress" for its detail page.
		"bestMatch": {"spells": 0, "creatures": 0, "potions": 0, "items": 0,
			"unforgivables": 0, "shields": 0, "partner_summons": 0, "win_hp": 0}
	}

static func new_state() -> Dictionary:
	var badge_state := {}
	for badge in BADGES:
		if str(badge.id).begins_with("B"):
			badge_state[badge.id] = false
	return {
		"badges": badge_state,
		"housePoints": 0,
		"merlinMedals": {"M01": false, "M02": false, "M03": false},
		"stats": new_stats()
	}

static func badge(id: String) -> Dictionary:
	for entry in BADGES:
		if str(entry.id) == id:
			return entry
	return {}

static func group_badges(group: String) -> Array:
	return BADGES.filter(func(entry): return str(entry.group) == group)

static func reward_text(entry: Dictionary) -> String:
	return "加隆 +%d  ·  学院分 +%d" % [int(entry.get("gold", 0)), int(entry.get("points", 0))]

static func unlock_text(entry: Dictionary) -> String:
	return "获得嘉奖：" + str(entry.get("name", ""))

static func house_key(academy: String) -> String:
	return str(HOUSE_KEYS.get(academy, ""))

static func house_name(key: String) -> String:
	return str(HOUSE_NAMES.get(key, key))

static func _is_collectible(card: Dictionary) -> bool:
	if card.is_empty() or bool(card.get("isToken", false)):
		return false
	return bool(card.get("collectible", true))

static func _as_bool(value: Variant) -> bool:
	if typeof(value) == TYPE_BOOL:
		return value
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return float(value) != 0.0
	return false

# Old saves predate the Honor Room. Preserve whatever valid progress exists, add
# every missing field, and mirror the five trial flags so old clears count.
static func ensure_state(save: Dictionary) -> Dictionary:
	var raw: Variant = save.get("honors", null)
	var state: Dictionary
	if typeof(raw) == TYPE_DICTIONARY:
		state = raw
	else:
		state = new_state()
		save["honors"] = state
	if typeof(state.get("badges", null)) != TYPE_DICTIONARY:
		state["badges"] = {}
	if typeof(state.get("merlinMedals", null)) != TYPE_DICTIONARY:
		state["merlinMedals"] = {}
	var old_badges: Dictionary = state["badges"]
	var old_medals: Dictionary = state["merlinMedals"]
	var clean_badges := {}
	var clean_medals := {}
	for entry in BADGES:
		var id := str(entry.id)
		if id.begins_with("M"):
			clean_medals[id] = _as_bool(old_medals.get(id, false)) or _as_bool(old_badges.get(id, false))
		else:
			clean_badges[id] = _as_bool(old_badges.get(id, false)) or _as_bool(old_medals.get(id, false))
	state["badges"] = clean_badges
	state["merlinMedals"] = clean_medals
	state["housePoints"] = maxi(0, int(state.get("housePoints", 0)))
	if typeof(state.get("stats", null)) != TYPE_DICTIONARY:
		state["stats"] = new_stats()
	var stats: Dictionary = state["stats"]
	for key in STAT_INT_KEYS:
		stats[key] = maxi(0, int(stats.get(key, 0)))
	var cleared: Array = [false, false, false, false, false]
	var raw_cleared: Variant = stats.get("trialCleared", [])
	if typeof(raw_cleared) == TYPE_ARRAY:
		for i in mini(5, raw_cleared.size()):
			cleared[i] = _as_bool(raw_cleared[i])
	# Existing trial progress earned before this feature must count retroactively.
	if typeof(save.get("trials", null)) == TYPE_DICTIONARY:
		var trial_cleared: Variant = save.trials.get("cleared", [])
		if typeof(trial_cleared) == TYPE_ARRAY:
			for i in mini(5, trial_cleared.size()):
				if _as_bool(trial_cleared[i]):
					cleared[i] = true
	stats["trialCleared"] = cleared
	var house_wins: Dictionary = stats.get("houseWins", {}) if typeof(stats.get("houseWins", null)) == TYPE_DICTIONARY else {}
	var clean_houses := {}
	for key in ["gryffindor", "slytherin", "ravenclaw", "hufflepuff"]:
		clean_houses[key] = maxi(0, int(house_wins.get(key, 0)))
	stats["houseWins"] = clean_houses
	var best: Dictionary = stats.get("bestMatch", {}) if typeof(stats.get("bestMatch", null)) == TYPE_DICTIONARY else {}
	var clean_best := {}
	for key in BEST_MATCH_KEYS:
		clean_best[key] = maxi(0, int(best.get(key, 0)))
	stats["bestMatch"] = clean_best
	state["stats"] = stats
	save["honors"] = state
	return state

static func is_unlocked(state: Dictionary, id: String) -> bool:
	if id.begins_with("M"):
		return bool(state.get("merlinMedals", {}).get(id, false))
	return bool(state.get("badges", {}).get(id, false))

static func is_earned(save: Dictionary, id: String) -> bool:
	return is_unlocked(ensure_state(save), id)

static func _mark_unlocked(state: Dictionary, id: String, value: bool = true) -> void:
	if id.begins_with("M"):
		if typeof(state.get("merlinMedals", null)) != TYPE_DICTIONARY:
			state["merlinMedals"] = {}
		state["merlinMedals"][id] = value
	else:
		if typeof(state.get("badges", null)) != TYPE_DICTIONARY:
			state["badges"] = {}
		state["badges"][id] = value

static func unlocked_count(state: Dictionary) -> int:
	var total := 0
	for entry in BADGES:
		if is_unlocked(state, str(entry.id)):
			total += 1
	return total

# Every currency gain goes through here, so "累计获得加隆" counts rewards,
# duplicate refunds, tasks, trial gold and Honor Room payouts, but not the
# starting purse or money shuffled between places.
static func add_currency(save: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var state := ensure_state(save)
	state.stats["goldEarnedTotal"] = int(state.stats.get("goldEarnedTotal", 0)) + amount
	save["currency"] = int(save.get("currency", 0)) + amount

static func record_shop_purchase(save: Dictionary) -> void:
	var state := ensure_state(save)
	state.stats["cardsPurchasedTotal"] = int(state.stats.get("cardsPurchasedTotal", 0)) + 1

static func record_pack_opened(save: Dictionary) -> void:
	var state := ensure_state(save)
	state.stats["packsOpenedTotal"] = int(state.stats.get("packsOpenedTotal", 0)) + 1

static func _distinct_cards(save: Dictionary, cards_by_id: Dictionary) -> int:
	var count := 0
	for id in cards_by_id:
		if not _is_collectible(cards_by_id[id]):
			continue
		if int(save.get("collection", {}).get(id, 0)) > 0:
			count += 1
	return count

static func _count_collection_where(save: Dictionary, cards_by_id: Dictionary, predicate: Callable) -> int:
	var count := 0
	for id in cards_by_id:
		var card: Dictionary = cards_by_id[id]
		if not _is_collectible(card):
			continue
		if int(save.get("collection", {}).get(id, 0)) > 0 and bool(predicate.call(card)):
			count += 1
	return count

static func _collectible_total(cards_by_id: Dictionary) -> int:
	var total := 0
	for id in cards_by_id:
		if _is_collectible(cards_by_id[id]):
			total += 1
	return total

static func current_value(save: Dictionary, state: Dictionary, entry: Dictionary, cards_by_id: Dictionary) -> int:
	var stats: Dictionary = state.get("stats", {})
	var best: Dictionary = stats.get("bestMatch", {})
	match str(entry.get("metric", "")):
		"wins": return int(stats.get("wins", 0))
		"win_streak": return int(stats.get("winStreak", 0))
		"best_spells": return int(best.get("spells", 0))
		"best_creatures": return int(best.get("creatures", 0))
		"best_potions": return int(best.get("potions", 0))
		"best_items": return int(best.get("items", 0))
		"best_unforgivables": return int(best.get("unforgivables", 0))
		"best_win_hp": return int(best.get("win_hp", 0))
		"chain_triggers": return int(stats.get("chainTriggersTotal", 0))
		"polyjuice_cats": return int(stats.get("polyjuiceCatCount", 0))
		"best_shields": return int(best.get("shields", 0))
		"best_partner_summons": return int(best.get("partner_summons", 0))
		"distinct_cards": return _distinct_cards(save, cards_by_id)
		"legendary_cards": return _count_collection_where(save, cards_by_id, func(card): return bool(card.get("legend", false)))
		"creature_cards":
			var total := 0
			for id in CREATURE_BADGE_IDS:
				if cards_by_id.has(id) and _is_collectible(cards_by_id[id]) and int(save.get("collection", {}).get(id, 0)) > 0:
					total += 1
			return total
		"unforgivable_cards": return _count_collection_where(save, cards_by_id, func(card): return str(card.get("id", "")) in UNFORGIVABLE_IDS)
		"gold_earned": return int(stats.get("goldEarnedTotal", 0))
		"cards_purchased": return int(stats.get("cardsPurchasedTotal", 0))
		"packs_opened": return int(stats.get("packsOpenedTotal", 0))
		"trial_clear_count":
			var cleared: Array = stats.get("trialCleared", [])
			var total := 0
			for value in cleared:
				if bool(value): total += 1
			return total
		"daily_wins": return int(stats.get("dailyWinsTotal", 0))
		"merlin_houses":
			var houses: Dictionary = stats.get("houseWins", {})
			var total := 0
			for key in ["gryffindor", "slytherin", "ravenclaw", "hufflepuff"]:
				if int(houses.get(key, 0)) >= 5: total += 1
			return total
		"all_collectible_cards":
			if cards_by_id.is_empty(): return 0
			var total := _collectible_total(cards_by_id)
			return total if _distinct_cards(save, cards_by_id) >= total else _distinct_cards(save, cards_by_id)
	return 0

static func _badge_target(entry: Dictionary, cards_by_id: Dictionary) -> int:
	if str(entry.get("metric", "")) == "all_collectible_cards":
		return maxi(1, _collectible_total(cards_by_id))
	return maxi(1, int(entry.get("target", 1)))

static func progress(save: Dictionary, id: String, cards_by_id: Dictionary) -> Dictionary:
	var state := ensure_state(save)
	var entry := badge(id)
	if entry.is_empty():
		return {}
	var earned := is_unlocked(state, id)
	var target := _badge_target(entry, cards_by_id)
	var value := target if earned else clampi(current_value(save, state, entry, cards_by_id), 0, target)
	return {
		"id": id, "current": value, "target": target, "earned": earned,
		"ratio": float(value) / float(maxi(1, target)),
		"note": progress_note(str(entry.get("metric", "")))
	}

static func progress_note(metric: String) -> String:
	match metric:
		"wins": return "累计对局胜利"
		"win_streak": return "当前连续胜场"
		"best_spells", "best_creatures", "best_potions", "best_items", "best_unforgivables", "best_shields", "best_partner_summons": return "单局最佳"
		"best_win_hp": return "获胜时巫师生命"
		"chain_triggers": return "累计触发连锁"
		"polyjuice_cats": return "累计变形单位"
		"distinct_cards": return "已收集不同卡牌"
		"legendary_cards": return "已收集传说卡"
		"creature_cards": return "已收集神奇动物"
		"unforgivable_cards": return "已收集不可饶恕咒"
		"gold_earned": return "累计获得加隆"
		"cards_purchased": return "累计购买单卡"
		"packs_opened": return "累计开启卡包"
		"trial_clear_count": return "已通关试炼"
		"daily_wins": return "每日挑战累计胜利"
		"merlin_houses": return "已达标学院（各 5 胜）"
		"all_collectible_cards": return "已收集可收藏卡牌"
	return "当前进度"

static func evaluate(save: Dictionary, cards_by_id: Dictionary) -> Array:
	var state := ensure_state(save)
	var unlocked: Array = []
	var changed := true
	var passes := 0
	# A badge payout can itself satisfy B18; repeat until no condition flips.
	while changed and passes < 8:
		changed = false
		passes += 1
		for entry in BADGES:
			var id := str(entry.id)
			if is_unlocked(state, id):
				continue
			# With no catalog (e.g. a task payout helper) skip only catalog lookups.
			if cards_by_id.is_empty() and str(entry.metric) in COLLECTION_METRICS:
				continue
			if current_value(save, state, entry, cards_by_id) < _badge_target(entry, cards_by_id):
				continue
			_mark_unlocked(state, id, true)
			state["housePoints"] = int(state.get("housePoints", 0)) + int(entry.points)
			add_currency(save, int(entry.gold))
			unlocked.append(id)
			changed = true
	return unlocked

static func _sync_trial_cleared(save: Dictionary, stats: Dictionary) -> void:
	var cleared: Array = stats.get("trialCleared", [false, false, false, false, false])
	if typeof(save.get("trials", null)) == TYPE_DICTIONARY:
		var current: Variant = save.trials.get("cleared", [])
		if typeof(current) == TYPE_ARRAY:
			for i in mini(5, current.size()):
				if bool(current[i]): cleared[i] = true
	stats["trialCleared"] = cleared

# Call once when a duel ends (normal, daily or trial), win or loss. context:
# won: bool, daily: bool, trial: bool, academy: Chinese academy name,
# hp: player wizard HP, metrics: BattleEngine.honor_snapshot().
static func record_match(save: Dictionary, context: Dictionary, cards_by_id: Dictionary) -> Array:
	var state := ensure_state(save)
	var stats: Dictionary = state.stats
	var won := bool(context.get("won", false))
	if won:
		stats["wins"] = int(stats.get("wins", 0)) + 1
		stats["winStreak"] = int(stats.get("winStreak", 0)) + 1
		stats["lossStreak"] = 0
		if bool(context.get("daily", false)):
			stats["dailyWinsTotal"] = int(stats.get("dailyWinsTotal", 0)) + 1
		var key := house_key(str(context.get("academy", "")))
		if not key.is_empty():
			stats.houseWins[key] = int(stats.houseWins.get(key, 0)) + 1
	else:
		stats["lossStreak"] = int(stats.get("lossStreak", 0)) + 1
		stats["winStreak"] = 0
	var raw_metrics: Variant = context.get("metrics", {})
	var metrics: Dictionary = raw_metrics if typeof(raw_metrics) == TYPE_DICTIONARY else {}
	var totals := {
		"spells": "spellsPlayedTotal", "creatures": "creaturesPlayedTotal",
		"potions": "potionsPlayedTotal", "items": "itemsPlayedTotal",
		"unforgivables": "unforgivableUsedTotal", "chain_triggers": "chainTriggersTotal",
		"polyjuice_cats": "polyjuiceCatCount", "shields": "shieldGainedTotal"
	}
	for key in totals:
		var amount := maxi(0, int(metrics.get(key, 0)))
		stats[totals[key]] = int(stats.get(totals[key], 0)) + amount
	var best: Dictionary = stats.bestMatch
	for key in ["spells", "creatures", "potions", "items", "unforgivables", "shields", "partner_summons"]:
		best[key] = maxi(int(best.get(key, 0)), maxi(0, int(metrics.get(key, 0))))
	if won:
		best["win_hp"] = maxi(int(best.get("win_hp", 0)), maxi(0, int(context.get("hp", 0))))
	_sync_trial_cleared(save, stats)
	return evaluate(save, cards_by_id)
