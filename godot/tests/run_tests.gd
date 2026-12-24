extends SceneTree

const CARD_DATA = "res://data/cards.json"
const INITIAL_DECK = ["P01", "P01", "P02", "P03", "P04", "P05", "S01", "S01", "S04", "S06", "M01", "M01", "M05", "I02", "I02"]
var failures := 0
var checks := 0

func _initialize() -> void:
	_run()
	if failures == 0:
		print("PASS: %d checks" % checks)
		quit(0)
	else:
		printerr("FAIL: %d / %d checks failed" % [failures, checks])
		quit(1)

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAILED: " + message)

func _run() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARD_DATA))
	_check(typeof(parsed) == TYPE_ARRAY and parsed.size() >= 65, "Catalog loads the 65-card base set")
	var cards: Array = parsed
	var by_id: Dictionary = GameEconomy.card_map(cards)
	_check_catalog(cards, by_id)
	_check_economy(cards, by_id)
	_check_battle(cards)

func _check_catalog(cards: Array, by_id: Dictionary) -> void:
	var prices := {1: 20, 2: 40, 3: 60, 4: 80}
	for i in 12:
		var id := "C%02d" % (i + 1)
		var card: Dictionary = by_id[id]
		_check(str(card.type) == "creature" and bool(card.collectible) and not bool(card.isToken), id + " is collectible")
		_check(bool(card.isMagicalCreature) and not str(card.artPrompt).is_empty(), id + " metadata and art prompt")
		_check(GameEconomy.is_collectible(card), id + " collectible predicate")
		_check(GameEconomy.price(card) == prices[int(card.cost)], id + " priced by cost")
		_check(GameEconomy.dust_value(card) > 0, id + " can be dismantled when duplicate")
	_check(int(by_id.C12.cost) == 4 and GameEconomy.price(by_id.C12) == 80, "Phoenix is 4-cost / 80 G")
	_check(str(by_id.P13.name) == "纽特·斯卡曼德" and int(by_id.P13.cost) == 5, "P13 cost and identity")
	_check(bool(by_id.P13.legend) and GameEconomy.price(by_id.P13) == 300, "P13 legendary 300 G")
	_check(int(by_id.P13.deckLimit) == 1, "P13 has a one-copy deck limit")
	_check(str(by_id.I13.name) == "神奇动物皮箱" and int(by_id.I13.cost) == 2 and str(by_id.I13.target) == "global", "I13 data")
	_check(GameEconomy.price(by_id.I13) == 40, "I13 price 40 G")
	var controls := ["S02", "S04", "S05", "S13", "S14", "M04", "M10", "M11", "M12"]
	for id in controls: _check(bool(by_id[id].isControl), "isControl: " + id)
	var expected := {"P01": 60, "P11": 300, "I06": 300, "I02": 40, "I13": 40}
	for id in expected: _check(GameEconomy.price(by_id[id]) == int(expected[id]), "price " + id)
	var common_five: Dictionary = by_id.P11.duplicate()
	common_five["legend"] = false
	common_five["cost"] = 5
	_check(GameEconomy.price(common_five) == 120, "ordinary 5-cost price")
	_check(GameEconomy.dust_value(by_id.P11) == 100 and GameEconomy.dust_value(by_id.P01) == 15, "dust values")

func _check_economy(cards: Array, by_id: Dictionary) -> void:
	var s: Dictionary = GameEconomy.new_save(cards)
	GameEconomy.sync_daily(s, cards)
	_check(int(s.currency) == 200 and s.deck.size() == 15, "new save has 200 G and 15 cards")
	_check(s.shop.size() == 3 and s.shop_bought.size() == 3, "daily shop has 3 offers")
	_check(str(s.shop[0]) != str(s.shop[1]) and str(s.shop[1]) != str(s.shop[2]) and str(s.shop[0]) != str(s.shop[2]), "daily shop offers are distinct")
	_check(s.shop.all(func(id): return GameEconomy.is_collectible(by_id[id])), "shop only offers collectible cards")
	var d1 := GameEconomy.add_card(s, "P01", by_id)
	_check(not bool(d1.added) and int(d1.dust) == 15 and GameEconomy.collection_count(s, "P01") == 2, "third copy auto-dismantles")
	var d2 := GameEconomy.add_card(s, "P02", by_id)
	_check(bool(d2.added) and GameEconomy.collection_count(s, "P02") == 2, "second copy is collected")
	_check(int(s.currency) == 215, "dust is credited once")
	var legend_save := GameEconomy.new_save(cards)
	GameEconomy.add_card(legend_save, "P11", by_id)
	GameEconomy.add_card(legend_save, "P11", by_id)
	var d3 := GameEconomy.add_card(legend_save, "P11", by_id)
	_check(not bool(d3.added) and int(d3.dust) == 100, "legendary duplicate returns 100 G")
	var purchase_save := GameEconomy.new_save(cards)
	GameEconomy.sync_daily(purchase_save, cards)
	purchase_save.collection["P03"] = 2
	purchase_save.currency = 1000
	purchase_save.shop = ["C12", "P13", "C05"]
	purchase_save.shop_bought = [false, false, false]
	var buy_phoenix := GameEconomy.buy_shop_card(purchase_save, 0, by_id)
	_check(bool(buy_phoenix.ok) and int(buy_phoenix.price) == 80 and GameEconomy.collection_count(purchase_save, "C12") == 1, "buy a creature from the shop")
	var buy_newt := GameEconomy.buy_shop_card(purchase_save, 1, by_id)
	_check(bool(buy_newt.ok) and int(buy_newt.price) == 300 and GameEconomy.collection_count(purchase_save, "P13") == 1, "buy legendary P13 for 300 G")
	var buy_cat := GameEconomy.buy_shop_card(purchase_save, 2, by_id)
	_check(bool(buy_cat.ok) and int(buy_cat.price) == 40, "buy a 2-cost creature for 40 G")
	_check(int(purchase_save.currency) == 1000 - 80 - 300 - 40, "shop deducts all three prices")
	var duplicate_buy_save := GameEconomy.new_save(cards)
	duplicate_buy_save.shop = ["P03", "P01", "P02"]
	duplicate_buy_save.shop_bought = [false, false, false]
	duplicate_buy_save.collection["P03"] = 2
	var duplicate_buy := GameEconomy.buy_shop_card(duplicate_buy_save, 0, by_id)
	_check(bool(duplicate_buy.ok) and int(duplicate_buy.price) == 80 and not bool(duplicate_buy.gain.added) and int(duplicate_buy.gain.dust) == 25, "duplicate shop purchase converts to dust")
	_check(int(duplicate_buy_save.currency) == 145, "duplicate purchase balance")
	var match_save := GameEconomy.new_save(cards)
	GameEconomy.sync_daily(match_save, cards)
	match_save.first_win_date = GameEconomy.local_date()
	var reward := GameEconomy.record_match(match_save, true)
	_check(int(reward.total) == 60 and int(match_save.currency) == 260, "normal win reward")
	_check(GameEconomy.task_complete(match_save, 0), "one duel task progress")
	for i in 5: GameEconomy.record_spell(match_save)
	_check(GameEconomy.task_complete(match_save, 1), "five spells task progress")
	var claim := GameEconomy.claim_task(match_save, 0)
	_check(bool(claim.ok) and int(match_save.currency) == 290, "task rewards 30 G")
	_check(not bool(GameEconomy.claim_task(match_save, 0).ok), "task cannot be claimed twice")
	var pack_save := GameEconomy.new_save(cards)
	pack_save.currency = 500
	var rng := RandomNumberGenerator.new()
	rng.seed = 123456
	var pack := GameEconomy.open_pack(pack_save, true, cards, by_id, rng)
	_check(bool(pack.ok) and pack.cards.size() == 5, "premium pack yields five cards")
	_check(pack.cards.any(func(outcome): return int(by_id[str(outcome.id)].cost) >= 4), "premium pack guarantees a 4+ cost card")
	_check(int(pack_save.currency) >= 250 and int(pack_save.currency) <= 750, "pack balance remains valid and applies dust")
	var pack_has_creature := false
	var only_collectible := true
	for i in 120:
		var trial_save := GameEconomy.new_save(cards)
		trial_save.currency = 500
		var opened := GameEconomy.open_pack(trial_save, i % 2 == 1, cards, by_id, rng)
		_check(opened.ok, "pack roll succeeds")
		for outcome in opened.cards:
			var oid := str(outcome.id)
			only_collectible = only_collectible and GameEconomy.is_collectible(by_id[oid])
			if oid.begins_with("C") and oid != "C14": pack_has_creature = true
	_check(only_collectible, "packs only roll collectible cards")
	_check(pack_has_creature, "creature cards can appear in packs")
	var deck_c := ["C01", "C01", "C02", "C02", "C03", "C05", "C05", "C06", "C07", "C08", "C08", "C11", "C12", "P13", "I13"]
	_check(BattleEngine.valid_deck(deck_c, by_id), "creature deck with P13 once is legal")
	var duplicate_newt := deck_c.duplicate()
	duplicate_newt[13] = "P13"
	duplicate_newt[14] = "P13"
	_check(not BattleEngine.valid_deck(duplicate_newt, by_id), "two P13 copies are illegal")
	var three_same := INITIAL_DECK.duplicate()
	three_same[2] = "P01"
	_check(not BattleEngine.valid_deck(three_same, by_id), "three same-name cards are illegal")
	var normalized := GameEconomy.normalize_save({"schema": 1, "currency": 42, "collection": {"C05": 2, "NOPE": 9}, "deck": ["C05"], "matches": []}, cards)
	_check(int(normalized.currency) == 42 and int(normalized.collection.C05) == 2 and not normalized.collection.has("NOPE"), "normalize keeps valid creature collections and removes unknown ids")
	_check(normalized.has("academy") and normalized.has("daily_best") and normalized.has("trials"), "normalize adds new save sections")

func _check_battle(cards: Array) -> void:
	var by_id := GameEconomy.card_map(cards)
	var battle := BattleEngine.new()
	battle.setup(cards, INITIAL_DECK, 4242, {"environment": "none", "ai_style": "none", "academy": "none"})
	_check(battle.state.hands.player.size() == 5 and int(battle.state.mana.player) == 2, "battle setup draws opening hand and sets mana")
	battle.state.hands.player = ["P01"]
	battle.state.mana.player = 10
	var deployed := battle.play_card("player", 0, 0, 0)
	_check(bool(deployed.ok) and int(battle.get_unit("player", 0, 0).hp) == 5, "partner deploys to an empty slot")
	battle.state.boards.enemy.append({"id": "TOKEN", "name": "测试目标", "side": "enemy", "col": 0, "row": 0, "attack": 1, "hp": 3, "max_hp": 3, "shield": 0, "ability": "TOKEN", "status": {}, "equipped": [], "moved": false, "isToken": true, "type": "summon"})
	battle.state.hands.player = ["S01"]
	battle.state.mana.player = 10
	var cast := battle.play_card("player", 0, 0, 0)
	_check(bool(cast.ok) and battle.get_unit("enemy", 0, 0).is_empty(), "Expelliarmus spell damages enemy front")
	battle = BattleEngine.new()
	var creature_deck := ["C01", "C01", "C02", "C02", "C03", "C03", "C04", "C04", "C05", "C05", "C06", "C06", "C07", "C07", "C08"]
	battle.setup(cards, creature_deck, 5512, {"environment": "none", "ai_style": "none", "academy": "none"})
	_check(battle.state.decks.player.size() + battle.state.hands.player.size() == 15, "all-creature deck loads")
	battle.state.hands.player = ["C05"]
	battle.state.mana.player = 10
	var animal := battle.play_card("player", 0, 0, 1)
	_check(bool(animal.ok) and int(battle.get_unit("player", 0, 1).row) == 1 and not battle.get_unit("player", 0, 1).isToken, "collectible creature can deploy directly to rear")
