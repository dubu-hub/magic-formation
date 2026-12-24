extends SceneTree

# Headless rules coverage for 荣誉室. Run:
# godot --headless --path . --script res://tests/honor_rules.gd
const CARD_DATA := "res://data/cards.json"
const INITIAL_DECK := ["P01", "P01", "P02", "P03", "P04", "P05", "S01", "S01", "S04", "S06", "M01", "M01", "M05", "I02", "I02"]
var cards: Array = []
var by_id: Dictionary = {}
var failures := 0
var checks := 0

func _initialize() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARD_DATA))
	cards = parsed
	by_id = GameEconomy.card_map(cards)
	_run()
	if failures == 0:
		print("Honor rules: %d/%d checks passed" % [checks, checks])
		quit(0)
	else:
		printerr("FAIL: %d / %d checks failed" % [failures, checks])
		quit(1)

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAILED: " + message)

func _clean_save() -> Dictionary:
	var save := GameEconomy.new_save(cards)
	# Keep the starter collection from satisfying B13 before a collection test.
	save.collection = {"P01": 1}
	save.honors = GameHonors.new_state()
	return save

func _win(save: Dictionary, academy := "格兰芬多", daily := false, hp := 15, metrics := {}) -> Array:
	return GameHonors.record_match(save, {
		"won": true, "daily": daily, "trial": false,
		"academy": academy, "hp": hp, "metrics": metrics
	}, {})

func _lose(save: Dictionary, academy := "格兰芬多", daily := false, hp := 0) -> Array:
	return GameHonors.record_match(save, {
		"won": false, "daily": daily, "trial": false,
		"academy": academy, "hp": hp, "metrics": {}
	}, {})

func _run() -> void:
	_check_catalog()
	_check_state_and_migration()
	_check_match_badges()
	_check_collection_badges()
	_check_diagon_and_merlin()
	_check_trial_and_daily()
	_check_battle_metrics()

func _check_catalog() -> void:
	_check(GameHonors.GROUPS == ["学院嘉奖", "收藏嘉奖", "对角巷嘉奖", "禁林试炼嘉奖", "每日挑战嘉奖", "梅林勋章"], "six Honor Room groups in appendix order")
	_check(GameHonors.BADGES.size() == 28, "25 ordinary badges plus 3 Merlin medals")
	var expected := [
		["B01", "首胜嘉奖", "学院嘉奖", "赢得第一场对局", 30, 10],
		["B02", "三连胜", "学院嘉奖", "连续赢得3场对局", 50, 15],
		["B03", "咒语课代表", "学院嘉奖", "单局打出5张咒语卡", 40, 10],
		["B04", "神奇动物学家", "学院嘉奖", "单局打出或召唤3只神奇动物", 40, 10],
		["B05", "魔药课代表", "学院嘉奖", "单局打出3张魔药卡", 40, 10],
		["B06", "装备收藏家", "学院嘉奖", "单局装备2张物品卡", 40, 10],
		["B07", "黑魔法研究者", "学院嘉奖", "单局使用1张不可饶恕咒", 50, 15],
		["B08", "无伤胜利", "学院嘉奖", "以20点以上巫师HP获胜", 60, 20],
		["B09", "连锁大师", "学院嘉奖", "累计触发3次咒语连锁", 50, 15],
		["B10", "变形术实践", "学院嘉奖", "用麦格将2个单位变成猫", 40, 10],
		["B11", "护盾专家", "学院嘉奖", "单局获得5点以上护盾", 40, 10],
		["B12", "神奇动物伙伴", "学院嘉奖", "单局用海格或纽特召唤2只神奇动物", 40, 10],
		["B13", "收藏家", "收藏嘉奖", "收集10种不同卡牌", 50, 15],
		["B14", "卡池探索者", "收藏嘉奖", "收集30种不同卡牌", 100, 30],
		["B15", "传说收藏", "收藏嘉奖", "获得1张传说卡", 80, 20],
		["B16", "神奇动物图鉴", "收藏嘉奖", "收集全部12张神奇动物卡", 120, 35],
		["B17", "黑魔法档案", "收藏嘉奖", "收集全部3张不可饶恕咒", 100, 30],
		["B18", "第一桶金", "对角巷嘉奖", "累计获得500加隆", 30, 10],
		["B19", "商店常客", "对角巷嘉奖", "购买10张单卡", 50, 15],
		["B20", "猫头鹰邮差", "对角巷嘉奖", "开10个卡包", 50, 15],
		["B21", "禁林初探", "禁林试炼嘉奖", "通关禁林试炼第1关", 40, 10],
		["B22", "禁林行者", "禁林试炼嘉奖", "通关禁林试炼第3关", 80, 20],
		["B23", "禁林征服者", "禁林试炼嘉奖", "通关禁林试炼第5关", 150, 40],
		["B24", "每日首胜", "每日挑战嘉奖", "完成1次每日挑战胜利", 50, 15],
		["B25", "每日达人", "每日挑战嘉奖", "累计完成7次每日挑战胜利", 100, 30],
		["M01", "梅林勋章·三级", "梅林勋章", "通关禁林试炼全部5关", 150, 50],
		["M02", "梅林勋章·二级", "梅林勋章", "用3个不同学院各赢5场对局", 200, 60],
		["M03", "梅林勋章·一级", "梅林勋章", "收集全部可收藏卡牌各至少1张", 300, 80]
	]
	for i in expected.size():
		var e: Array = expected[i]
		var badge: Dictionary = GameHonors.BADGES[i]
		_check(str(badge.id) == str(e[0]) and str(badge.name) == str(e[1]), "badge ID/name %d" % i)
		_check(str(badge.group) == str(e[2]) and str(badge.condition) == str(e[3]), "badge group/condition %d" % i)
		_check(int(badge.gold) == int(e[4]) and int(badge.points) == int(e[5]), "badge reward %d" % i)
	_check(GameHonors.group_badges("收藏嘉奖").size() == 5, "collection group has five badges")
	_check(str(GameHonors.badge("M01").rim) == "bronze" and str(GameHonors.badge("M02").rim) == "silver" and str(GameHonors.badge("M03").rim) == "gold", "Merlin metals are copper / silver / gold")
	_check(GameHonors.reward_text(GameHonors.badge("B01")) == "加隆 +30  ·  学院分 +10", "reward copy uses required wording")
	_check(GameHonors.unlock_text(GameHonors.badge("B01")) == "获得嘉奖：首胜嘉奖", "unlock copy uses required wording")
	_check(GameHonors.unlock_text(GameHonors.badge("M01")) == "获得嘉奖：梅林勋章·三级", "Merlin uses the full badge name in unlock copy")
	var normal_gold := 0
	var normal_points := 0
	var merlin_gold := 0
	var merlin_points := 0
	for badge in GameHonors.BADGES:
		if str(badge.id).begins_with("M"):
			merlin_gold += int(badge.gold); merlin_points += int(badge.points)
		else:
			normal_gold += int(badge.gold); normal_points += int(badge.points)
	_check(normal_gold == 1520 and normal_points == 430, "ordinary table rewards total 1520 gold / 430 points")
	_check(merlin_gold == 650 and merlin_points == 190, "Merlin table rewards total 650 gold / 190 points")

func _check_state_and_migration() -> void:
	var save := GameEconomy.new_save(cards)
	_check(typeof(save.honors) == TYPE_DICTIONARY, "new saves contain honors")
	_check(save.honors.badges.size() == 25 and save.honors.merlinMedals.size() == 3, "honors stores 25 badges and 3 Merlin medals")
	_check(bool(save.honors.badges.values().all(func(value): return value == false)), "all normal badges start locked")
	_check(int(save.honors.housePoints) == 0 and save.honors.badges.has("B01") and not save.honors.badges.has("M01"), "normal badges and Merlin medals stay in their own maps")
	var required_stats := ["wins", "lossStreak", "winStreak", "spellsPlayedTotal", "creaturesPlayedTotal",
		"potionsPlayedTotal", "itemsPlayedTotal", "unforgivableUsedTotal", "chainTriggersTotal",
		"polyjuiceCatCount", "shieldGainedTotal", "goldEarnedTotal", "cardsPurchasedTotal",
		"packsOpenedTotal", "trialCleared", "dailyWinsTotal", "houseWins"]
	_check(required_stats.all(func(key): return save.honors.stats.has(key)), "all appendix stats fields exist")
	_check(save.honors.stats.houseWins == {"gryffindor": 0, "slytherin": 0, "ravenclaw": 0, "hufflepuff": 0}, "four house win counters start at zero")

	var legacy := GameEconomy.new_save(cards)
	legacy.erase("honors")
	legacy.trials.cleared = [true, false, false, false, false]
	var migrated := GameEconomy.normalize_save(legacy, cards)
	_check(typeof(migrated.get("honors", null)) == TYPE_DICTIONARY, "legacy save gets honors")
	_check(bool(migrated.honors.stats.trialCleared[0]) and not bool(migrated.honors.stats.trialCleared[1]), "legacy trial clears are mirrored into honors stats")
	_check(migrated.honors.stats.houseWins.gryffindor == 0 and migrated.honors.housePoints == 0, "missing honor fields default safely")
	var parsed: Variant = JSON.parse_string(JSON.stringify(migrated))
	var roundtrip := GameEconomy.normalize_save(parsed, cards)
	_check(bool(roundtrip.honors.stats.trialCleared[0]) and int(roundtrip.trials.unlocked) == 2, "JSON round trip keeps honors and trials")
	# Invalid values are repaired without dropping earned badges.
	var corrupted: Dictionary = roundtrip.duplicate(true)
	corrupted.honors.badges.B01 = true
	corrupted.honors.stats.wins = -6
	corrupted.honors.stats.houseWins = "bad"
	corrupted.honors.stats.trialCleared = [true, "yes"]
	corrupted.honors.merlinMedals.M01 = true
	var fixed := GameEconomy.normalize_save(corrupted, cards)
	_check(bool(fixed.honors.badges.B01) and bool(fixed.honors.merlinMedals.M01), "normalization keeps earned flags")
	_check(int(fixed.honors.stats.wins) == 0 and int(fixed.honors.stats.houseWins.slytherin) == 0, "normalization repairs numeric corruption")
	_check(len(fixed.honors.stats.trialCleared) == 5, "trialCleared is always five entries")

	# A fresh starter collection has 11 distinct cards: B13 unlocks exactly once.
	var fresh := GameEconomy.new_save(cards)
	var currency_before := int(fresh.currency)
	var unlocked := GameHonors.evaluate(fresh, by_id)
	_check(unlocked == ["B13"], "starter collection unlocks only 收藏家 on first evaluation")
	_check(int(fresh.currency) == currency_before + 50 and int(fresh.honors.housePoints) == 15, "badge payout is credited to gold and house points")
	var again := GameHonors.evaluate(fresh, by_id)
	_check(again.is_empty() and int(fresh.currency) == currency_before + 50 and int(fresh.honors.housePoints) == 15, "reward cannot be claimed twice")

func _check_match_badges() -> void:
	var save := _clean_save()
	var unlocked := _win(save)
	_check("B01" in unlocked and GameHonors.is_earned(save, "B01"), "first win unlocks 首胜嘉奖")
	_check(int(save.honors.housePoints) == 10 and int(save.honors.stats.wins) == 1 and int(save.honors.stats.winStreak) == 1, "first win updates stats and points")
	_check(int(save.honors.stats.houseWins.gryffindor) == 1, "academy win is recorded under the appendix's house key")
	_win(save)
	unlocked = _win(save)
	_check("B02" in unlocked and GameHonors.is_earned(save, "B02"), "three consecutive wins unlock 三连胜")
	_check(int(save.honors.stats.winStreak) == 3, "win streak reaches three")
	_lose(save)
	_check(int(save.honors.stats.winStreak) == 0 and int(save.honors.stats.lossStreak) == 1, "a loss resets the win streak")
	_check(not ("B02" in _win(save)), "already-earned badge does not unlock again after a loss")

	# Single-duel badges: a split across games must not add up.
	var cases := [
		["B03", "spells", 5], ["B04", "creatures", 3], ["B05", "potions", 3],
		["B06", "items", 2], ["B07", "unforgivables", 1], ["B11", "shields", 5],
		["B12", "partner_summons", 2]
	]
	for c in cases:
		var one := _clean_save()
		var metric := str(c[1])
		var target := int(c[2])
		var split: Dictionary = {metric: target - 1}
		var first := _win(one, "格兰芬多", false, 20, split)
		_check(not (str(c[0]) in first), str(c[0]) + " does not unlock below threshold")
		_win(one, "格兰芬多", false, 20, split)
		_check(not GameHonors.is_earned(one, str(c[0])), str(c[0]) + " is per-duel, not cumulative")
		_win(one, "格兰芬多", false, 20, {metric: target})
		_check(GameHonors.is_earned(one, str(c[0])), str(c[0]) + " unlocks at its single-duel threshold")
		_check(int(one.honors.stats.bestMatch[metric]) >= target, str(c[0]) + " keeps best-match progress")

	var perfect := _clean_save()
	var perfect_unlocked := _win(perfect, "格兰芬多", false, 20, {})
	_check("B08" in perfect_unlocked, "full-health win unlocks 无伤胜利")
	var hurt := _clean_save()
	var hurt_unlocked := _win(hurt, "格兰芬多", false, 19, {})
	_check(not ("B08" in hurt_unlocked), "a 19 HP win does not unlock 无伤胜利")
	_check(int(hurt.honors.stats.bestMatch.win_hp) == 19, "best winning HP is stored for detail progress")
	_lose(hurt, "格兰芬多", false, 20)
	_check(int(hurt.honors.stats.bestMatch.win_hp) == 19, "a loss never improves the winning HP record")

	var chain := _clean_save()
	_win(chain, "格兰芬多", false, 15, {"chain_triggers": 2})
	_check(not GameHonors.is_earned(chain, "B09") and int(chain.honors.stats.chainTriggersTotal) == 2, "spell chains accumulate for B09")
	var chain_unlocked := _win(chain, "格兰芬多", false, 15, {"chain_triggers": 1})
	_check("B09" in chain_unlocked and int(chain.honors.stats.chainTriggersTotal) == 3, "three total spell chains unlock 连锁大师")

	var poly := _clean_save()
	_win(poly, "格兰芬多", false, 15, {"polyjuice_cats": 1})
	_check(not GameHonors.is_earned(poly, "B10") and int(poly.honors.stats.polyjuiceCatCount) == 1, "McGonagall transformations accumulate")
	var poly_unlocked := _win(poly, "格兰芬多", false, 15, {"polyjuice_cats": 1})
	_check("B10" in poly_unlocked and int(poly.honors.stats.polyjuiceCatCount) == 2, "two transformed units unlock 变形术实践")

	# Totals also accumulate on losses; only win streak resets.
	var totals := _clean_save()
	GameHonors.record_match(totals, {"won": false, "academy": "赫奇帕奇", "hp": 0,
		"metrics": {"spells": 4, "creatures": 2, "potions": 1, "items": 1, "unforgivables": 1, "shields": 2}}, {})
	_check(int(totals.honors.stats.spellsPlayedTotal) == 4 and int(totals.honors.stats.lossStreak) == 1, "loss still records lifetime feat totals")
	_check(int(totals.honors.stats.bestMatch.spells) == 4 and GameHonors.is_earned(totals, "B07"), "loss can complete non-win feat badges")

func _check_collection_badges() -> void:
	var collectible := cards.filter(func(card): return GameEconomy.is_collectible(card))
	var plain: Array = collectible.filter(func(card): return not bool(card.get("legend", false)) and str(card.type) != "creature" and str(card.id) not in GameHonors.UNFORGIVABLE_IDS)
	var save := _clean_save()
	save.collection = {}
	for i in 10: save.collection[str(plain[i].id)] = 1
	var ten := GameHonors.evaluate(save, by_id)
	_check("B13" in ten and not ("B14" in ten), "10 distinct cards unlock 收藏家")
	_check(GameHonors.progress(save, "B13", by_id).current == 10, "collection progress counts distinct collected cards")
	save.collection = {}
	for i in 30: save.collection[str(plain[i].id)] = 1
	var thirty := GameHonors.evaluate(save, by_id)
	_check("B14" in thirty and GameHonors.is_earned(save, "B13"), "30 distinct cards unlock 卡池探索者")

	var legend := _clean_save()
	legend.collection = {"P11": 1}
	_check("B15" in GameHonors.evaluate(legend, by_id), "owning a legendary unlocks 传说收藏")

	var beasts := _clean_save()
	beasts.collection = {}
	for i in 12: beasts.collection["C%02d" % (i + 1)] = 1
	var beast_unlocked := GameHonors.evaluate(beasts, by_id)
	_check("B16" in beast_unlocked, "all twelve magical creatures unlock 神奇动物图鉴")
	_check(not ("B15" in beast_unlocked), "creature set is not a substitute for a legendary")
	var not_all_beasts := _clean_save()
	not_all_beasts.collection = {"C02": 1, "C03": 1, "C04": 1, "C05": 1, "C06": 1, "C07": 1,
		"C08": 1, "C09": 1, "C10": 1, "C11": 1, "C12": 1, "C13": 1}
	_check(not ("B16" in GameHonors.evaluate(not_all_beasts, by_id)), "C13 cannot substitute for one of the twelve named creature cards")

	var dark := _clean_save()
	dark.collection = {"S13": 1, "S14": 1, "S15": 1}
	var dark_unlocked := GameHonors.evaluate(dark, by_id)
	_check("B17" in dark_unlocked, "all three Unforgivable Curses unlock 黑魔法档案")

	# M03 covers all collectible cards, including the C14 cat card if present in the catalog.
	var all := _clean_save()
	all.collection = {}
	for card in cards:
		if GameEconomy.is_collectible(card): all.collection[str(card.id)] = 1
	var all_unlocked := GameHonors.evaluate(all, by_id)
	_check("M03" in all_unlocked and GameHonors.is_unlocked(all.honors, "M03"), "all collectible cards unlock 梅林勋章·一级")
	_check("B18" in all_unlocked, "collection payouts cascade into the 500-gold badge in the same evaluation")
	_check(not ("M01" in all_unlocked) and not ("M02" in all_unlocked), "Merlin tiers are independent")

func _check_diagon_and_merlin() -> void:
	var gold := _clean_save()
	GameHonors.add_currency(gold, 450)
	_check(GameHonors.evaluate(gold, {}).is_empty(), "450 earned gold is not enough for 第一桶金")
	GameHonors.add_currency(gold, 50)
	var gold_unlocked := GameHonors.evaluate(gold, {})
	_check("B18" in gold_unlocked and int(gold.honors.stats.goldEarnedTotal) == 530, "500 earned gold unlocks 第一桶金 and its payout also counts as earnings")
	var purchase := _clean_save()
	for i in 9:
		GameHonors.record_shop_purchase(purchase)
		GameHonors.evaluate(purchase, {})
	_check(not GameHonors.is_earned(purchase, "B19"), "nine shop purchases are not enough")
	GameHonors.record_shop_purchase(purchase)
	_check("B19" in GameHonors.evaluate(purchase, {}) and int(purchase.honors.stats.cardsPurchasedTotal) == 10, "ten shop card purchases unlock 商店常客")
	var packs := _clean_save()
	for i in 9:
		GameHonors.record_pack_opened(packs)
		GameHonors.evaluate(packs, {})
	GameHonors.record_pack_opened(packs)
	_check("B20" in GameHonors.evaluate(packs, {}) and int(packs.honors.stats.packsOpenedTotal) == 10, "ten opened packs unlock 猫头鹰邮差")

	# B19 and B20 are also wired into the real economy operations.
	var shop := GameEconomy.new_save(cards)
	shop.currency = 100000
	shop.shop = ["C01", "C02", "C03"]
	shop.shop_bought = [false, false, false]
	GameEconomy.buy_shop_card(shop, 0, by_id)
	_check(int(shop.honors.stats.cardsPurchasedTotal) == 1, "buy_shop_card counts toward 商店常客")
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	GameEconomy.open_pack(shop, false, cards, by_id, rng)
	_check(int(shop.honors.stats.packsOpenedTotal) == 1, "open_pack counts toward 猫头鹰邮差")

	# M02: three different academies each need five wins.
	var m2 := _clean_save()
	var academies := ["格兰芬多", "斯莱特林", "拉文克劳"]
	var got_m2 := false
	for academy in academies:
		for i in 4:
			var early := _win(m2, academy)
			if "M02" in early: got_m2 = true
		_check(not got_m2 and int(m2.honors.stats.houseWins[GameHonors.house_key(academy)]) == 4, "four wins in " + academy + " are not enough")
		var fifth := _win(m2, academy)
		if "M02" in fifth: got_m2 = true
		if academy != "拉文克劳":
			_check(not got_m2, "M02 stays locked before three houses each reach five wins")
	_check(got_m2 and int(m2.honors.stats.houseWins.hufflepuff) == 0, "three schools with five wins unlock 梅林勋章·二级")
	_check(GameHonors.progress(m2, "M02", {}).earned, "M02 progress reflects completion")

func _check_trial_and_daily() -> void:
	var trial := _clean_save()
	trial.trials.cleared = [true, false, false, false, false]
	var t1 := GameHonors.record_match(trial, {"won": true, "trial": true, "academy": "斯莱特林", "hp": 12, "metrics": {}}, {})
	_check("B21" in t1 and not ("B22" in t1), "first trial clear unlocks 禁林初探")
	trial.trials.cleared = [true, true, true, false, false]
	var t3 := GameHonors.record_match(trial, {"won": true, "trial": true, "academy": "斯莱特林", "hp": 12, "metrics": {}}, {})
	_check("B22" in t3 and not ("B23" in t3), "third trial clear unlocks 禁林行者")
	trial.trials.cleared = [true, true, true, true, true]
	var t5 := GameHonors.record_match(trial, {"won": true, "trial": true, "academy": "斯莱特林", "hp": 12, "metrics": {}}, {})
	_check("B23" in t5 and "M01" in t5, "fifth trial clear unlocks 禁林征服者 and 梅林勋章·三级")
	_check(GameHonors.progress(trial, "M01", {}).earned, "M01 progress reflects completed trials")

	var daily := _clean_save()
	for i in 6:
		var u := _win(daily, "拉文克劳", true)
		if i == 0: _check("B24" in u, "first daily win unlocks 每日首胜")
		_check(not GameHonors.is_earned(daily, "B25"), "B25 stays locked before seven daily wins")
	var seventh := _win(daily, "拉文克劳", true)
	_check("B25" in seventh and int(daily.honors.stats.dailyWinsTotal) == 7, "seven daily wins unlock 每日达人")
	_check(int(daily.honors.stats.wins) == 7 and int(daily.honors.stats.houseWins.ravenclaw) == 7, "daily wins also count as wins and house wins")

	# Old trials records are respected by the normalized save and its stats mirror.
	var legacy := _clean_save()
	legacy.erase("honors")
	legacy.trials.cleared = [true, true, true, true, true]
	var migrated := GameEconomy.normalize_save(legacy, cards)
	var migrated_unlocked := GameHonors.evaluate(migrated, by_id)
	_check("B21" in migrated_unlocked and "B23" in migrated_unlocked and "M01" in migrated_unlocked, "retroactive trial clears unlock their badges on evaluation")

func _battle() -> BattleEngine:
	var battle := BattleEngine.new()
	battle.setup(cards, INITIAL_DECK, 987321, {"environment": "none", "ai_style": "none", "academy": "none"})
	return battle

func _check_battle_metrics() -> void:
	var b := _battle()
	var s: Dictionary = b.state
	_check(b.honor_snapshot().has("spells") and b.honor_snapshot().spells == 0, "battle starts with empty honor metrics")
	s.hands.player = ["S01"]
	s.mana.player = 10
	var first_spell := b.commit_card("player", 0, 0, 0)
	_check(bool(first_spell.ok) and int(b.honor_snapshot().spells) == 1, "committed spell increments the per-duel spell count")
	s.hands.player = ["S01"]
	s.mana.player = 10
	var second_spell := b.commit_card("player", 0, 0, 0)
	_check(bool(second_spell.get("spell_chain", false)) and int(b.honor_snapshot().chain_triggers) == 1, "second damaging spell records a spell chain")
	s.hands.player = ["S13"]
	s.mana.player = 10
	s.boards.enemy.append(b._new_unit("P01", 0, 0, "enemy"))
	# P01 was not resolved, so it is still a valid front target in column 0.
	var curse := b.commit_card("player", 0, 0, 0)
	_check(bool(curse.ok) and int(b.honor_snapshot().unforgivables) == 1, "Unforgivable Curse increments its own metric")
	s.hands.player = ["S01", "S01"]
	for i in 2:
		s.mana.player = 10
		b.commit_card("player", 0, 0, 0)
	_check(int(b.honor_snapshot().spells) == 5, "five spell plays are counted in one duel")
	s.hands.player = ["M01", "M01", "M05"]
	for i in 3:
		s.mana.player = 10
		b.commit_card("player", 0, 0, 0)
	_check(int(b.honor_snapshot().potions) == 3, "three potion plays are counted")
	s.hands.player = ["I02", "I03"]
	for i in 2:
		s.mana.player = 10
		b.commit_card("player", 0, 0, 0)
	_check(int(b.honor_snapshot().items) == 2, "two item plays are counted")
	# Verify the threshold crosses into the actual badge through a real match record.
	var save := _clean_save()
	var unlocked := _win(save, "格兰芬多", false, 15, b.honor_snapshot())
	_check("B03" in unlocked and "B05" in unlocked and "B06" in unlocked and "B07" in unlocked, "battle metric snapshot completes spell / potion / item / dark-arts badges")

	# Creatures: direct play or effect summon both count.
	var beasts := _battle()
	beasts.summon_creature("player", "C01", 0, 0)
	beasts.summon_creature("player", "C05", 1, 0)
	beasts.summon_creature("player", "C06", 2, 0)
	_check(int(beasts.honor_snapshot().creatures) == 3, "three magical creatures played or summoned are counted once each")
	beasts.state.hands.player = ["C04"]
	beasts.state.mana.player = 10
	beasts.play_card("player", 0, 0, 1)
	_check(int(beasts.honor_snapshot().creatures) == 4, "a creature played from hand counts toward 神奇动物学家")

	# Hagrid and Newt: count successful creature summons from their entry effects.
	var newt := _battle()
	newt.state.hands.player = ["P13"]
	newt.state.mana.player = 10
	newt.state.boards.player.clear()
	newt.state.boards.enemy.clear()
	newt.play_card("player", 0, 1, 0)
	_check(int(newt.honor_snapshot().partner_summons) == 2, "Newt's two successful creature summons are counted")
	_check(int(newt.honor_snapshot().creatures) == 2, "Newt's summons also count as magical creatures")
	var newt_save := _clean_save()
	_check("B12" in _win(newt_save, "格兰芬多", false, 18, newt.honor_snapshot()), "two Newt summons complete 神奇动物伙伴 in one duel")
	var hagrid := _battle()
	hagrid.state.hands.player = ["P08"]
	hagrid.state.mana.player = 10
	hagrid.state.boards.player.clear()
	hagrid.state.boards.enemy.clear()
	hagrid.play_card("player", 0, 0, 0)
	_check(int(hagrid.honor_snapshot().partner_summons) == 1, "Hagrid counts one successful creature summon")
	_check(int(hagrid.honor_snapshot().creatures) == 1, "Hagrid's summon counts toward creature total")

	# McGonagall transforms an enemy front unit; each success is tracked.
	var mag := _battle()
	mag.state.boards.player.clear()
	mag.state.boards.enemy.clear()
	mag.state.boards.enemy.append(mag._new_unit("P01", 0, 0, "enemy"))
	mag.state.hands.player = ["P07"]
	mag.state.mana.player = 10
	var poly := mag.play_card("player", 0, 0, 0)
	_check(bool(poly.ok) and int(mag.honor_snapshot().polyjuice_cats) == 1, "McGonagall transforming one unit increments the cat count")
	_check(str(mag.get_unit("enemy", 0, 0).get("id", "")) == "C14", "the transformation leaves a cat on the board")

	# Shields: all sources route through _shield, cap at 9 and count actual gain.
	var shield := _battle()
	shield.state.boards.player.clear()
	shield.state.boards.enemy.clear()
	var ally0 := shield._new_unit("C01", 0, 0, "player")
	var ally1 := shield._new_unit("C02", 0, 1, "player")
	shield.state.boards.player.append(ally0)
	shield.state.boards.player.append(ally1)
	shield._shield(ally0, 2)
	shield._shield(ally1, 3)
	_check(int(shield.honor_snapshot().shields) == 5, "shield points gained in one duel accumulate")
	shield._shield(ally0, 20)
	_check(int(shield.honor_snapshot().shields) == 12 and int(ally0.shield) == 9, "shield count records actual gain after the 9-point cap")

	# Only the player's actions count; enemy commitments and losses stay out of player metrics.
	var enemy := _battle()
	enemy.state.hands.enemy = ["S01"]
	enemy.state.mana.enemy = 10
	enemy.state.active = "enemy"
	enemy.commit_card("enemy", 0, 0, 0)
	_check(int(enemy.honor_snapshot().spells) == 0, "enemy spell plays never count toward the player's badges")
