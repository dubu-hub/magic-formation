extends RefCounted
class_name GameEconomy

const Rules := preload("res://scripts/game_rules.gd")
const STARTING_GALLEONS := 200
const INITIAL_DECK := ["P01", "P01", "P02", "P03", "P04", "P05", "S01", "S01", "S04", "S06", "M01", "M01", "M05", "I02", "I02"]
const LEGENDARY_IDS := ["P11", "I06"]
const SHOP_PRICES := {1: 20, 2: 40, 3: 60, 4: 80, 5: 120}
const DUST_PRICES := {1: 5, 2: 10, 3: 15, 4: 25, 5: 40}
const TASKS := ["完成 1 场决斗", "累计打出 5 张卡牌", "完成 2 场决斗"]

static func is_token(card: Dictionary) -> bool:
	return bool(card.get("isToken", false))

static func is_collectible(card: Dictionary) -> bool:
	if card.is_empty() or is_token(card): return false
	return bool(card.get("collectible", true))

static func local_date() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d.year, d.month, d.day]

static func base_card_id(id: String) -> String:
	if id.begins_with("T:"):
		return id.get_slice(":", 1)
	return id

static func art_path(id: String) -> String:
	return "res://assets/cards/%s.webp" % base_card_id(id)

static func card_map(cards: Array) -> Dictionary:
	var result := {}
	for c in cards:
		result[str(c.id)] = c
	return result

static func price(card: Dictionary) -> int:
	if not is_collectible(card):
		return 0
	if bool(card.get("legend", false)):
		return 300
	return int(SHOP_PRICES.get(int(card.get("cost", 1)), 20))

static func dust_value(card: Dictionary) -> int:
	if not is_collectible(card):
		return 0
	if bool(card.get("legend", false)):
		return 100
	return int(DUST_PRICES.get(int(card.get("cost", 1)), 5))

static func new_save(cards: Array) -> Dictionary:
	var collection := {}
	for id in INITIAL_DECK:
		collection[id] = int(collection.get(id, 0)) + 1
	return {
		"schema": 1,
		"currency": STARTING_GALLEONS,
		"collection": collection,
		"deck": INITIAL_DECK.duplicate(),
		"shop_date": "",
		"shop": [],
		"shop_bought": [],
		"tasks_date": "",
		"daily": {"duels": 0, "spells": 0, "claimed": [false, false, false]},
		"first_win_date": "",
		"stats": {"wins": 0, "losses": 0},
		"matches": [],
		"trials": GameTrials.new_state(),
		"honors": GameHonors.new_state(),
		"academy": "",
		# New installs stay at the follow gate until the player confirms the unlock.
		"features_unlocked": false,
		"daily_best": {},
		"daily_best_turns": 0
	}

static func normalize_save(raw: Variant, cards: Array) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY or int(raw.get("schema", 0)) != 1:
		return new_save(cards)
	var s: Dictionary = raw.duplicate(true)
	s["currency"] = max(0, int(s.get("currency", STARTING_GALLEONS)))
	if typeof(s.get("collection", null)) != TYPE_DICTIONARY:
		s["collection"] = {}
	if typeof(s.get("deck", null)) != TYPE_ARRAY:
		s["deck"] = INITIAL_DECK.duplicate()
	if typeof(s.get("stats", null)) != TYPE_DICTIONARY:
		s["stats"] = {"wins": 0, "losses": 0}
	if typeof(s.get("matches", null)) != TYPE_ARRAY:
		s["matches"] = []
	if not str(s.get("academy", "")) in Rules.ACADEMIES:
		s["academy"] = ""
	s["features_unlocked"] = bool(s.get("features_unlocked", false))
	if typeof(s.get("daily_best", null)) != TYPE_DICTIONARY:
		s["daily_best"] = {}
	else:
		var cleaned_best := {}
		for key in s.daily_best:
			var turns := int(s.daily_best[key])
			if turns > 0: cleaned_best[str(key)] = turns
		s["daily_best"] = cleaned_best
	s["daily_best_turns"] = max(0, int(s.get("daily_best_turns", 0)))
	var known := card_map(cards)
	for key in s.collection.keys():
		if not is_collectible(known.get(key, {})): s.collection.erase(key)
	s.deck = s.deck.filter(func(id): return is_collectible(known.get(id, {})))
	GameTrials.ensure_state(s)
	GameHonors.ensure_state(s)
	sync_daily(s, cards)
	return s

static func _shuffle_with_rng(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = t

static func sync_daily(save: Dictionary, cards: Array) -> void:
	var today := local_date()
	var ids: Array = []
	for card in cards:
		if is_collectible(card): ids.append(str(card.id))
	var new_day := str(save.get("shop_date", "")) != today
	var stale: bool = typeof(save.get("shop")) != TYPE_ARRAY or save.shop.size() != 3
	if new_day or stale or save.shop.any(func(id): return id not in ids):
		var rng := RandomNumberGenerator.new()
		rng.seed = absi(hash(today))
		_shuffle_with_rng(ids, rng)
		save["shop"] = ids.slice(0, 3)
		if new_day: save["shop_bought"] = [false, false, false]
		save["shop_date"] = today
	if str(save.get("tasks_date", "")) != today:
		save["daily"] = {"duels": 0, "spells": 0, "claimed": [false, false, false]}
		save["tasks_date"] = today
	if typeof(save.get("daily", null)) != TYPE_DICTIONARY:
		save["daily"] = {"duels": 0, "spells": 0, "claimed": [false, false, false]}
	var daily: Dictionary = save["daily"]
	if typeof(daily.get("claimed", null)) != TYPE_ARRAY or daily.claimed.size() != 3:
		daily["claimed"] = [false, false, false]
	if typeof(save.get("shop_bought", null)) != TYPE_ARRAY or save.shop_bought.size() != 3:
		save["shop_bought"] = [false, false, false]

static func collection_count(save: Dictionary, id: String) -> int:
	return int(save.get("collection", {}).get(id, 0))

static func deck_count(save: Dictionary, id: String) -> int:
	var n := 0
	for entry in save.get("deck", []):
		if str(entry) == id:
			n += 1
	return n

static func add_card(save: Dictionary, id: String, cards_by_id: Dictionary) -> Dictionary:
	if not cards_by_id.has(id) or not is_collectible(cards_by_id[id]):
		return {"added": false, "dust": 0, "count": 0}
	var collection: Dictionary = save.get("collection", {})
	var count := int(collection.get(id, 0))
	if count < 2:
		collection[id] = count + 1
		save["collection"] = collection
		return {"added": true, "dust": 0, "count": count + 1}
	var dust := dust_value(cards_by_id[id])
	GameHonors.add_currency(save, dust)
	return {"added": false, "dust": dust, "count": count}

static func buy_shop_card(save: Dictionary, index: int, cards_by_id: Dictionary) -> Dictionary:
	if index < 0 or index >= 3 or index >= save.get("shop", []).size():
		return {"ok": false, "message": "这件商品已离开货架。"}
	if bool(save.get("shop_bought", [])[index]):
		return {"ok": false, "message": "这张卡今天已经售出。"}
	var id := str(save.shop[index])
	if not cards_by_id.has(id):
		return {"ok": false, "message": "商品数据无效。"}
	if not is_collectible(cards_by_id[id]):
		return {"ok": false, "message": "这张卡牌不可购买。"}
	var cost := price(cards_by_id[id])
	if int(save.currency) < cost:
		return {"ok": false, "message": "加隆不足，还差 %d G。" % (cost - int(save.currency))}
	save["currency"] = int(save.currency) - cost
	save["shop_bought"][index] = true
	var gain := add_card(save, id, cards_by_id)
	GameHonors.record_shop_purchase(save)
	return {"ok": true, "id": id, "price": cost, "gain": gain}

static func open_pack(save: Dictionary, premium: bool, cards: Array, cards_by_id: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	var cost := 250 if premium else 100
	if int(save.get("currency", 0)) < cost:
		return {"ok": false, "message": "加隆不足，还差 %d G。" % (cost - int(save.currency))}
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var pool := cards.filter(is_collectible)
	var high_cost := pool.filter(func(c): return c.cost >= 4) if premium else []
	if pool.is_empty() or (premium and high_cost.is_empty()):
		return {"ok": false, "message": "当前没有符合邮包条件的卡牌。"}
	var rolled: Array[String] = []
	for i in (5 if premium else 3):
		rolled.append(pool[rng.randi_range(0, pool.size() - 1)].id)
	if premium and not rolled.any(func(id): return cards_by_id[id].cost >= 4):
		rolled[0] = high_cost[rng.randi_range(0, high_cost.size() - 1)].id
	save["currency"] = int(save.currency) - cost
	var outcomes: Array = []
	for id in rolled:
		outcomes.append({"id": id, "gain": add_card(save, id, cards_by_id)})
	GameHonors.record_pack_opened(save)
	return {"ok": true, "premium": premium, "cards": outcomes}

static func record_spell(save: Dictionary) -> void:
	save["daily"]["spells"] = int(save.daily.get("spells", 0)) + 1

static func record_match(save: Dictionary, won: bool, daily: bool = false, turns: int = 0) -> Dictionary:
	save["daily"]["duels"] = int(save.daily.get("duels", 0)) + 1
	var reward := 60 if won else 20
	var first_bonus := 0
	var today := local_date()
	if won and str(save.get("first_win_date", "")) != today:
		first_bonus = 80
		save["first_win_date"] = today
	var daily_bonus := 80 if daily and won else 0
	var best_turns := daily_best(save, today)
	var new_best := false
	if daily and won and turns > 0:
		if best_turns == 0 or turns < best_turns:
			save["daily_best"][today] = turns
			best_turns = turns
			new_best = true
		var all_time := int(save.get("daily_best_turns", 0))
		if all_time == 0 or turns < all_time:
			save["daily_best_turns"] = turns
	var total := reward + first_bonus + daily_bonus
	GameHonors.add_currency(save, total)
	var stats: Dictionary = save.get("stats", {})
	if won:
		stats["wins"] = int(stats.get("wins", 0)) + 1
	else:
		stats["losses"] = int(stats.get("losses", 0)) + 1
	save["stats"] = stats
	var history: Array = save.get("matches", [])
	history.push_front({
		"date": today, "won": won, "reward": total,
		"daily": daily, "daily_bonus": daily_bonus
	})
	if history.size() > 50:
		history.resize(50)
	save["matches"] = history
	return {
		"base": reward, "first_win": first_bonus, "daily_bonus": daily_bonus,
		"total": total, "best_turns": best_turns, "new_best": new_best
	}

static func daily_best(save: Dictionary, date: String = "") -> int:
	if date.is_empty(): date = local_date()
	return int(save.get("daily_best", {}).get(date, 0))

static func daily_best_all_time(save: Dictionary) -> int:
	return int(save.get("daily_best_turns", 0))

static func task_progress(save: Dictionary, index: int) -> Dictionary:
	var duels := int(save.daily.get("duels", 0))
	var spells := int(save.daily.get("spells", 0))
	match index:
		0: return {"current": min(duels, 1), "target": 1}
		1: return {"current": min(spells, 5), "target": 5}
		2: return {"current": min(duels, 2), "target": 2}
	return {"current": 0, "target": 1}

static func task_complete(save: Dictionary, index: int) -> bool:
	return int(task_progress(save, index).current) >= int(task_progress(save, index).target)

static func claim_task(save: Dictionary, index: int) -> Dictionary:
	if index < 0 or index >= 3:
		return {"ok": false}
	if bool(save.daily.claimed[index]) or not task_complete(save, index):
		return {"ok": false}
	save.daily.claimed[index] = true
	GameHonors.add_currency(save, 30)
	return {"ok": true, "reward": 30}
