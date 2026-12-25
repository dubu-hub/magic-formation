extends SceneTree

const INITIAL_DECK = ["P01", "P01", "P02", "P03", "P04", "P05", "S01", "S01", "S04", "S06", "M01", "M01", "M05", "I02", "I02"]
const Rules := preload("res://scripts/game_rules.gd")
const Daily := preload("res://scripts/daily_challenge.gd")

var cards: Array = []
var by_id: Dictionary = {}
var checks := 0
var failures := 0

func _initialize() -> void:
	_run()
	print("Features: %d/%d checks passed" % [checks - failures, checks])
	quit(1 if failures else 0)

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAILED: " + message)

func _fresh(academy := "", environment := "none", style := "none") -> BattleEngine:
	var b := BattleEngine.new()
	b.setup(cards, INITIAL_DECK, 6101, {"academy": academy, "environment": environment, "ai_style": style})
	b.state.mana.player = 10
	b.state.mana.enemy = 10
	return b

func _play(b: BattleEngine, id: String, col := 0, row := 0) -> Dictionary:
	b.state.hands.player = [id]
	b.state.mana.player = 10
	return b.play_card("player", 0, col, row)

func _run() -> void:
	cards = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	by_id = GameEconomy.card_map(cards)
	_check_catalog()
	_check_economy()
	_check_i04_attack_map()
	_check_creature_deployment()
	_check_generated_tokens()
	_check_new_cards()
	_check_academies()
	_check_environments()
	_check_spell_chain()
	_check_ai_styles()
	_check_daily()

func _check_catalog() -> void:
	var prices := {1: 20, 2: 40, 3: 60, 4: 80}
	for i in 12:
		var id := "C%02d" % (i + 1)
		var card: Dictionary = by_id[id]
		_check(card.type == "creature" and bool(card.collectible) and not bool(card.isToken), id + " is a collectible creature")
		_check(bool(card.isMagicalCreature), id + " is magical")
		_check(GameEconomy.is_collectible(card), id + " collectible predicate")
		_check(GameEconomy.price(card) == prices[int(card.cost)], id + " price by mana cost")
		_check(not card.art.is_empty() and not card.artPrompt.is_empty(), id + " art metadata")
	_check(GameEconomy.price(by_id.C12) == 80 and int(by_id.C12.cost) == 4, "Phoenix is 4-cost / 80 G")
	var p13: Dictionary = by_id.P13
	_check(p13.name == "纽特·斯卡曼德" and int(p13.cost) == 5 and p13.target == "ally_column", "P13 cost and target")
	_check(bool(p13.legend) and p13.rarity == "legendary" and GameEconomy.price(p13) == 300, "P13 legendary 300 G")
	_check(int(p13.deckLimit) == 1 and p13.type == "character", "P13 one copy per deck")
	var i13: Dictionary = by_id.I13
	_check(i13.name == "神奇动物皮箱" and int(i13.cost) == 2 and i13.target == "global", "I13 cost and target")
	_check(i13.type == "item" and GameEconomy.price(i13) == 40, "I13 40 G item")
	var i04: Dictionary = by_id.I04
	_check(i04.name == "活点地图" and int(i04.cost) == 3 and i04.target == "global", "I04 cost and target")
	_check(i04.type == "item" and GameEconomy.price(i04) == 60 and "当前攻击目标" in str(i04.effect) and "下回合" not in str(i04.effect), "I04 shows live attack targets for 60 G")
	var expected_control := ["S02", "S04", "S05", "S13", "S14", "M04", "M10", "M11", "M12"]
	for id in by_id:
		_check(bool(by_id[id].get("isControl", false)) == (id in expected_control), "isControl data: " + id)
	for id in ["S01", "S02", "S03", "S04", "S07", "S11", "S14"]:
		_check(bool(by_id[id].isDamage), "damage spell metadata: " + id)
	_check("1~2" in str(by_id.P05.effect) and "后排空格" in str(by_id.P08.effect), "P05/P08 text revised")
	_check("角色卡或神奇动物" in str(by_id.M07.effect), "M07 text revised")
	_check(by_id.P13.get("isToken", true) == false and by_id.I13.get("isToken", true) == false, "New cards are not tokens")

func _check_economy() -> void:
	var save := GameEconomy.new_save(cards)
	GameEconomy.sync_daily(save, cards)
	_check(GameEconomy.add_card(save, "C08", by_id).added, "Creature can be collected")
	_check(GameEconomy.add_card(save, "P13", by_id).added, "P13 can be collected")
	_check(GameEconomy.add_card(save, "I13", by_id).added, "I13 can be collected")
	save.currency = 1000
	save.shop = ["C12", "P13", "C05"]
	save.shop_bought = [false, false, false]
	var buy_phoenix := GameEconomy.buy_shop_card(save, 0, by_id)
	_check(buy_phoenix.ok and int(buy_phoenix.price) == 80 and int(save.collection.C12) == 1, "Phoenix purchasable for 80 G")
	var buy_newt := GameEconomy.buy_shop_card(save, 1, by_id)
	_check(buy_newt.ok and int(buy_newt.price) == 300 and int(save.collection.P13) == 2, "Newt purchasable for 300 G")
	var buy_cat := GameEconomy.buy_shop_card(save, 2, by_id)
	_check(buy_cat.ok and int(buy_cat.price) == 40, "Creature purchasable for 40 G")
	var rng := RandomNumberGenerator.new()
	rng.seed = 787
	var seen_creature := false
	for i in 120:
		var pack_save := GameEconomy.new_save(cards)
		pack_save.currency = 500
		var pack := GameEconomy.open_pack(pack_save, false, cards, by_id, rng)
		if pack.ok:
			for outcome in pack.cards:
				if str(outcome.id).begins_with("C"): seen_creature = true
	_check(seen_creature, "Creature cards appear in packs")
	var deck_c := ["C01", "C01", "C02", "C02", "C03", "C05", "C05", "C06", "C07", "C08", "C08", "C11", "C12", "P13", "I13"]
	_check(BattleEngine.valid_deck(deck_c, by_id), "Creature deck with P13 once is legal")
	var two_newt := deck_c.duplicate()
	two_newt[13] = "P13"
	two_newt[14] = "P13"
	_check(not BattleEngine.valid_deck(two_newt, by_id), "Two P13 copies are illegal")
	var three_same := INITIAL_DECK.duplicate()
	three_same[2] = "P01"
	_check(not BattleEngine.valid_deck(three_same, by_id), "Three same-name cards are illegal")
	var token_card := {"id": "C01", "name": "嗅嗅", "type": "creature", "isToken": true, "collectible": false, "cost": 1}
	_check(GameEconomy.price(token_card) == 0 and GameEconomy.dust_value(token_card) == 0, "Runtime tokens have no price or dust")
	_check(not GameEconomy.add_card(save, token_card.id, {"C01": token_card}).added, "Runtime token cannot be collected")
	var raw := GameEconomy.new_save(cards)
	raw.academy = "拉文克劳"
	raw.daily_best = {"2026-12-24": 8}
	raw.daily_best_turns = 8
	var normalized := GameEconomy.normalize_save(raw, cards)
	_check(normalized.academy == "拉文克劳" and GameEconomy.daily_best(normalized, "2026-12-24") == 8, "Academy and daily records survive normalization")

func _check_i04_attack_map() -> void:
	var b := _fresh()
	var ally := b._new_unit("P02", 0, 0, "player")
	b.state.boards.player.append(ally)
	var sword_enemy := b._new_unit("C01", 0, 0, "enemy")
	var wizard_enemy := b._new_unit("C02", 1, 0, "enemy")
	var blocked_enemy := b._new_unit("C14", 2, 0, "enemy")
	var bound_enemy := b._new_unit("C01", 0, 1, "enemy")
	bound_enemy.status["root"] = 1
	b.state.boards.enemy.append(sword_enemy)
	b.state.boards.enemy.append(wizard_enemy)
	b.state.boards.enemy.append(blocked_enemy)
	b.state.boards.enemy.append(bound_enemy)
	b.state.hands.player = ["I04"]
	b.state.mana.player = 10
	_check(b.play_card("player", 0, 0, 0).ok, "I04 can be played as a global field")
	_check(b.i04_is_visible(), "I04 markers are visible during the player's action phase")
	_check(b.i04_target_marker(sword_enemy).kind == "sword", "I04 marks a front-row unit target with a red sword")
	_check(b.i04_target_marker(wizard_enemy).kind == "wizard", "I04 marks an open column direct hit with a golden wizard")
	_check(b.i04_target_marker(blocked_enemy).kind == "blocked" and b.i04_target_marker(bound_enemy).kind == "blocked", "I04 marks zero-attack and bound units with a gray slash")
	ally.col = 1
	_check(b.i04_target_marker(sword_enemy).kind == "wizard" and b.i04_target_marker(wizard_enemy).kind == "sword", "I04 recalculates after a live position change")
	b.begin_turn_end()
	_check(b.i04_attack_target_markers().is_empty() and not b.i04_is_visible(), "I04 markers disappear as soon as the player ends the turn")
	var with_persistent_field := _fresh()
	_check(_play(with_persistent_field, "I13").ok and _play(with_persistent_field, "I04").ok and with_persistent_field.state.global_fields.player == "I13", "I04 does not replace the persistent I13 field")

func _check_creature_deployment() -> void:
	var b := _fresh()
	_check(_play(b, "C05", 0, 1).ok, "Creature can be played directly to the rear while front is empty")
	var rear := b.get_unit("player", 0, 1)
	_check(rear.id == "C05" and not rear.isToken and rear.hp == 2 and b.state.mana.player == 8, "Physical creature keeps card stats and pays its cost")
	_check("C05" not in b.state.discard.player and b.state.grave.player.is_empty(), "A living creature stays on the board, not in discard")
	_check(b.get_unit("player", 0, 0).is_empty(), "Choosing rear does not auto-fill the front")
	_check(_play(b, "C04", 0, 0).ok, "Second creature may fill the other slot of the column")
	_check(not _play(b, "C01", 0, 0).ok and not _play(b, "C01", 0, 1).ok, "A full two-slot column cannot receive a third creature")
	_check(not _play(b, "C01", 1, 1).ok, "Wizard's center-rear cell is not a creature slot")
	_check(b.play_card("player", 0, 2, 0).ok, "Another column still accepts a creature")
	b = _fresh()
	_check(_play(b, "C05", 2, 0).ok and _play(b, "C04", 2, 1).ok, "Front and rear creatures in the same column")
	_check(not _play(b, "C01", 2, 0).ok, "Full column check holds for non-creature cost cards too")
	# Death returns a physical creature to discard and the grave, then M07 can revive it.
	b = _fresh()
	_play(b, "C05", 0, 0)
	b._damage_unit("player", 0, 99)
	_check("C05" in b.state.discard.player and b.state.grave.player.size() == 1, "Fallen physical creature enters discard and grave")
	_check(_play(b, "M07", 1).ok, "Mandrake restorative can target a fallen creature")
	var revived := b.get_unit("player", 1, 0)
	_check(revived.id == "C05" and revived.hp == 2 and bool(revived.isMagicalCreature), "M07 revives a creature at 2 HP")
	_check(b.state.grave.player.is_empty() and "C05" not in b.state.discard.player, "Revival removes the creature from discard/grave")
	b = _fresh()
	_play(b, "P01", 0, 0)
	b._damage_unit("player", 0, 99)
	_check(_play(b, "M07", 0).ok and b.get_unit("player", 0, 0).id == "P01", "M07 still revives character cards")
	b = _fresh()
	b.state.hands.player = ["C01"]
	b.state.mana.player = 1
	_check(b.can_play("player", 0, 0, 1).ok, "A creature can be selected for rear row")
	# Direct physical creature selected as rear must respect actual occupied cell.
	b.state.boards.player.append(b._new_unit("P02", 0, 1, "player"))
	_check(not b.can_play("player", 0, 0, 1).ok, "Occupied rear row rejects direct creature before spending")
	# Non-collectible behavior of the old creature roster still uses the same card abilities.
	b = _fresh()
	_check(_play(b, "C12", 0, 0).ok, "Collectible Phoenix deploys")
	b._damage_unit("player", 0, 99)
	var reborn := b.get_unit("player", 0, 1)
	_check(not reborn.is_empty() and reborn.id == "C12" and reborn.hp == 1, "Collectible Phoenix revives once in the rear")
	_check("C12" not in b.state.discard.player and b.state.grave.player.is_empty() and b.state.phoenix_used.player, "Phoenix card stays out of discard while temporarily reborn")
	b._damage_unit("player", 0, 99)
	_check(b.get_units("player").is_empty() and "C12" in b.state.discard.player and b.state.grave.player.size() == 1, "Phoenix's second death discards its card and grave record")
	b = _fresh()
	_play(b, "P01", 0, 0)
	_check(_play(b, "C02", 0, 1).ok, "Doxie deploys behind a character")
	_check(b.get_unit("player", 0, 1).hp == 2, "Doxie keeps its character-ally +1 HP effect")

func _check_generated_tokens() -> void:
	var b := _fresh()
	var seen := {}
	var all_valid := true
	for i in 90:
		b.state.boards.player.clear()
		b.state.hands.player = ["P05"]
		b.state.mana.player = 10
		b.state.hands.player = ["P05"]
		b.play_card("player", 0, 0, 0)
		if b.state.hands.player.size() != 1: all_valid = false; continue
		var token_id := str(b.state.hands.player[0])
		var token_c := b.get_card(token_id)
		var base: Dictionary = by_id[token_c.baseId]
		seen[token_c.baseId] = true
		all_valid = all_valid and bool(token_c.isToken) and not bool(token_c.collectible)
		all_valid = all_valid and int(base.cost) in [1, 2] and int(token_c.cost) == maxi(0, int(base.cost) - 1)
	_check(all_valid, "Luna generates only 1-2 cost temporary tokens with cost -1")
	_check(seen.size() >= 6 and seen.has("C01") and seen.has("C05"), "Luna samples both 1-cost and 2-cost creatures")
	b = _fresh()
	b.state.hands.player = ["P05"]
	b.state.mana.player = 10
	var luna_action := b.play_card("player", 0, 0, 0)
	_check(luna_action.ok and b.state.mana.player == 8, "Luna action resolves and the generated card grants its mana bonus")
	var luna_token := str(b.state.hands.player[0])
	var token_cost := int(b.get_card(luna_token).cost)
	var before := int(b.state.mana.player)
	_check(b.play_card("player", 0, 0, 1).ok, "Luna's token can be played to any own empty slot")
	_check(b.state.mana.player == before - token_cost and b.get_unit("player", 0, 1).isToken, "Luna's generated token uses its discounted cost")
	var unit := b.get_unit("player", 0, 1)
	b._damage_unit("player", b._find_by_ref("player", unit), 99)
	_check(b.state.grave.player.is_empty() and not (str(unit.id) in b.state.discard.player), "A temporary creature vanishes after leaving the board")
	# Same-name temporary tokens cap at two per side; physical copies are not counted.
	b = _fresh()
	var token_c01 := b.token_id("C01")
	b.summon_creature("player", token_c01, 0)
	b.summon_creature("player", token_c01, 2)
	_check(b.token_name_count("player", "嗅嗅") == 2, "Two same-name temporary tokens can be present")
	b.state.hands.player = [token_c01]
	b.state.mana.player = 10
	var cap_try := b.can_play("player", 0, 0, 0)
	_check(not cap_try.ok and int(b.state.mana.player) == 10, "Third same-name temporary token is rejected before cost")
	_check(b.summon_creature("player", token_c01, 1).is_empty(), "Effect summon also respects the temporary-token cap")
	b.state.hands.player = ["C01"]
	_check(b.can_play("player", 0, 1, 0).ok, "A collectible C01 does not count toward the temporary-token cap")
	# Hagrid: rear summon, only magical creatures receive +2, and the new token gets the aura.
	b = _fresh()
	b.state.hands.player = ["P08"]
	b.state.mana.player = 10
	_check(b.play_card("player", 0, 0, 0).ok, "Hagrid resolves")
	var summoned := b.get_unit("player", 0, 1)
	_check(not summoned.is_empty() and summoned.isToken and int(summoned.row) == 1, "Hagrid summons a 1-cost temporary creature to the rear")
	_check(by_id[summoned.baseId].cost == 1 and summoned.hp == int(by_id[summoned.baseId].health) + 2, "Hagrid's summoned creature receives +2 HP")
	b = _fresh()
	_play(b, "C05", 0, 0)
	_play(b, "P08", 0, 1)
	var buffed := b.get_unit("player", 0, 0)
	_check(buffed.hp == 4 and buffed.max_hp == 4, "Hagrid buffs an already present magical creature in his column")
	_check(b.get_unit("player", 0, 1).id == "P08", "No rear creature is summoned when the rear is occupied by Hagrid")
	b = _fresh()
	_play(b, "P01", 0, 0)
	_play(b, "P08", 0, 1)
	_check(b.get_unit("player", 0, 0).hp == 5, "Hagrid does not buff a non-magical character")
	b = _fresh()
	_play(b, "S12", 0, 1)
	# Move the patronus away so Hagrid can occupy the rear legally; guardian does not get +2.
	var guard := b.get_unit("player", 0, 0)
	_play(b, "P08", 0, 1)
	_check(guard.hp == 4, "Hagrid's +2 HP does not affect a non-creature summon")

func _check_new_cards() -> void:
	# Newt.
	var b := _fresh()
	b.state.hands.player = ["P13"]
	b.state.mana.player = 10
	_check(b.play_card("player", 0, 1, 0).ok and b.state.mana.player == 5, "Newt costs 5 mana")
	var left := b.get_unit("player", 0, 0)
	var right := b.get_unit("player", 2, 0)
	_check(not left.is_empty() and not right.is_empty(), "Newt summons one creature into each adjacent column")
	_check(left.isToken and right.isToken and by_id[left.baseId].cost == 2 and by_id[right.baseId].cost == 2, "Newt summons 2-cost temporary creatures")
	_check(b.get_unit("player", 1, 0).id == "P13" and b.state.mana.player == 5, "Newt remains in the chosen column")
	b = _fresh()
	b.state.boards.player.append(b._new_unit("P02", 0, 0, "player"))
	b.state.boards.player.append(b._new_unit("P03", 0, 1, "player"))
	b.state.boards.player.append(b._new_unit("P02", 2, 0, "player"))
	b.state.hands.player = ["P13"]
	b.state.mana.player = 10
	_check(b.play_card("player", 0, 1, 0).ok, "Newt with occupied adjacent columns")
	var behind := b.get_unit("player", 2, 1)
	_check(b.get_unit("player", 0, 0).id == "P02" and b.get_unit("player", 0, 1).id == "P03", "Full adjacent column is not displaced")
	_check(not behind.is_empty() and behind.isToken and int(behind.row) == 1, "Newt falls back to the adjacent rear cell when front is full")
	b = _fresh()
	b.state.hands.player = ["P13"]
	b.state.mana.player = 10
	b.play_card("player", 0, 0, 0)
	_check(b.get_unit("player", 1, 0).isToken and b.get_unit("player", 1, 1).is_empty() and b.get_units("player").size() == 2, "At the edge Newt uses the single available adjacent front slot; the center rear is the wizard")
	b = _fresh()
	b.state.boards.player.append(b._new_unit("P02", 0, 0, "player"))
	b.state.boards.player.append(b._new_unit("P03", 0, 1, "player"))
	b.state.hands.player = ["P13"]
	b.state.mana.player = 10
	b.play_card("player", 0, 1, 0)
	_check(b.get_unit("player", 2, 0).isToken and b.get_unit("player", 2, 1).isToken, "With one adjacent column full, Newt summons two into the other column's front and rear")
	# I13: global persistent field with once-per-turn trigger.
	b = _fresh()
	b.state.hands.player = ["I13"]
	b.state.mana.player = 10
	_check(b.play_card("player", 0, 0, 0).ok and b.state.global_fields.player == "I13", "I13 becomes a global field")
	_check("I13" not in b.state.discard.player and b.state.mana.player == 8, "I13 stays in play and paid 2")
	b.state.boards.player.clear()
	b.state.hands.player.clear()
	b.state.decks.player = ["P02"]
	b.state.mana.player = 0
	b.state.turn = 2
	var hand_before := 0
	b._start_turn("player")
	var generated: Array = b.state.hands.player.duplicate()
	var found_i13: Array = generated.filter(func(id): return str(id).begins_with("T:") and b.get_card(str(id)).isToken)
	_check(found_i13.size() == 1, "I13 adds one 1-cost temporary creature at turn start")
	if found_i13.size() == 1:
		var gen_card := b.get_card(str(found_i13[0]))
		_check(int(gen_card.cost) == 1 and int(by_id[gen_card.baseId].cost) == 1, "I13 generates a 1-cost creature")
	_check(int(b.state.mana.player) >= 4, "I13's generated card grants the usual hand-entry mana")
	var hand_after: Array = b.state.hands.player.duplicate()
	b._start_turn("player")
	_check(b.state.hands.player == hand_after, "I13 triggers at most once per side per turn")
	b.state.hands.player.clear()
	b.state.decks.player.clear()
	b.state.discard.player.clear()
	b.state.boards.player.clear()
	b.state.global_field_turn.player = -1
	for i in 8:
		b.state.hands.player.append("I06")
	b.state.turn = 3
	b.state.mana.player = 0
	b._start_turn("player")
	_check(b.state.hands.player.size() == 8 and b.state.discard.player.size() == 1 and str(b.state.discard.player[0]).begins_with("T:"), "I13 puts its generated card into discard when hand is full")

func _check_academies() -> void:
	# Gryffindor: only player's first actual unit attack each turn.
	var b := _fresh("格兰芬多")
	b.summon_creature("player", b.token_id("C01"), 0)
	b.summon_creature("player", b.token_id("C05"), 2)
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 16, "Gryffindor adds +1 to the first unit attack only (1->2, 2 stays 2)")
	_check(b.state.gryffindor_used.player, "Gryffindor first-attack flag is consumed")
	b.state.turn += 1
	b._start_turn("player")
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 12, "Gryffindor bonus resets on the next turn")
	b = _fresh("格兰芬多")
	b.summon_creature("enemy", "C05", 0)
	b._attack_phase("enemy")
	_check(b.state.heroes.player == 18, "Gryffindor does not buff enemy attacks")
	# Slytherin discount and floors.
	b = _fresh("斯莱特林")
	b.state.hands.player = ["S05", "S04", "S01"]
	_check(b.card_cost("player", "S05") == 1 and b.card_cost("player", "S04") == 2, "Slytherin first control cards preview at cost -1")
	_check(b.card_cost("player", "S01") == 2, "Slytherin does not discount non-control spells")
	_check(b.play_card("player", 0, 0).ok and b.state.mana.player == 9, "Slytherin discount applies to first control card")
	_check(b.state.mana.player == 9 and b.state.academy_discount_used.player, "Slytherin consumes its first-control flag")
	b.state.mana.player = 10
	_check(b.card_cost("player", "S04") == 3, "Second control card in a turn is full price")
	_check(b.can_play("player", 0, 0).ok and b.state.mana.player == 10, "Cost preview does not mutate resources")
	b = _fresh("斯莱特林")
	b.state.hands.player = ["S05"]
	b.state.mana.player = 1
	_check(b.card_cost("player", "S05") == 1 and b.can_play("player", 0, 0).ok, "Slytherin floor is 1 mana")
	b = _fresh("斯莱特林")
	for id in Rules.CONTROL_IDS:
		b.state.academy_discount_used.player = false
		b.state.hands.player = [id]
		var base_cost := int(by_id[id].cost)
		_check(b.card_cost("player", id) == maxi(1, base_cost - 1), "Slytherin discount for " + id)
	# Ravenclaw first spell (including 1-cost floor at 0).
	b = _fresh("拉文克劳")
	b.state.hands.player = ["S08", "S01"]
	b.state.mana.player = 0
	_check(b.card_cost("player", "S08") == 0 and b.can_play("player", 0, 0).ok, "Ravenclaw makes first spell cost -1 to a floor of 0")
	_check(b.play_card("player", 0, 0).ok and b.state.academy_discount_used.player, "Ravenclaw flag consumed after first spell")
	b.state.mana.player = 10
	_check(b.card_cost("player", "S01") == 2, "Later spells in the turn are not discounted by Ravenclaw")
	b = _fresh("拉文克劳")
	b.state.hands.player = ["P01"]
	_check(b.card_cost("player", "P01") == 3, "Ravenclaw does not discount partner cards")
	# Hufflepuff: player's magical creatures and summons +1 max/current HP; characters and enemy unaffected.
	b = _fresh("赫奇帕奇")
	b.state.hands.player = ["C01"]
	b.state.mana.player = 10
	b.play_card("player", 0, 0, 0)
	_check(b.get_unit("player", 0, 0).hp == 2 and b.get_unit("player", 0, 0).max_hp == 2, "Hufflepuff gives friendly creatures +1 HP")
	b.summon_creature("player", b.token_id("C05"), 2)
	_check(b.get_unit("player", 2, 0).hp == 3, "Hufflepuff applies to temporary magical creatures")
	b.summon_creature("enemy", "C01", 0)
	_check(b.get_unit("enemy", 0, 0).hp == 1, "Hufflepuff does not buff enemy creatures")
	b = _fresh("赫奇帕奇")
	b.state.hands.player = ["P09"]
	b.state.mana.player = 10
	b.play_card("player", 0, 2, 0)
	_check(b.get_units("player").filter(func(u): return u.name == "把戏坊烟花").all(func(u): return u.hp == 3), "Hufflepuff gives summons +1 HP")
	b.state.mana.player = 10
	b.state.hands.player = ["P01"]
	b.play_card("player", 0, 0, 0)
	var char := b.get_unit("player", 0, 0)
	_check(char.id == "P01" and char.hp == 5 and char.max_hp == 5, "Hufflepuff leaves character cards unchanged")

func _check_environments() -> void:
	# Random defaults and fixed options.
	var b := BattleEngine.new()
	b.setup(cards, INITIAL_DECK, 911)
	_check(str(b.state.environment) in Rules.ENVIRONMENTS, "A real duel randomly selects one environment")
	_check(str(b.state.ai_style) in Rules.AI_STYLES, "A real duel randomly selects one AI style")
	_check(b.state.decks.enemy.size() + b.state.hands.enemy.size() == 15, "AI gets a full 15-card deck")
	var expected_ai: Array = Rules.AI_DECKS[b.state.ai_style].duplicate()
	expected_ai.sort()
	var actual_ai: Array = b.state.hands.enemy + b.state.decks.enemy
	actual_ai.sort()
	_check(actual_ai == expected_ai, "AI deck matches its selected style")
	var seen_env := {}; var seen_style := {}
	for seed_value in range(1, 61):
		var sample := BattleEngine.new()
		sample.setup(cards, INITIAL_DECK, seed_value)
		seen_env[sample.state.environment] = true
		seen_style[sample.state.ai_style] = true
	_check(seen_env.size() == 4, "All four environments can be rolled")
	_check(seen_style.size() == 3, "All three AI styles can be rolled")
	# Forbidden Forest.
	b = _fresh("", "禁林")
	b.summon_creature("player", b.token_id("C01"), 0)
	_check(b.get_unit("player", 0, 0).hp == 2, "Forbidden Forest gives magical creatures +1 HP")
	b = _fresh("", "禁林")
	_play(b, "P01", 0, 0)
	_check(b.get_unit("player", 0, 0).hp == 5, "Forbidden Forest does not buff characters")
	# Full Moon.
	b = _fresh("", "满月")
	b.summon_creature("player", "C09", 0)
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 16, "Full Moon Thestral deals 4 to the wizard (2 base +1 C09 +1 environment)")
	b = _fresh("", "满月")
	b.summon_creature("player", "C09", 0)
	b.summon_creature("enemy", "C11", 0)
	b._attack_phase("player")
	_check(b.get_unit("enemy", 0, 0).hp == 2 and b.state.heroes.enemy == 20, "Full Moon Thestral gets no bonus against a unit")
	b = _fresh("", "满月")
	b.state.hands.player = ["M04"]
	_check(b.card_cost("player", "M04") == 2, "Full Moon discounts Wolfsbane Potion by 1")
	b = _fresh("", "none")
	b.state.hands.player = ["M04"]
	_check(b.card_cost("player", "M04") == 3, "Wolfsbane is full price outside Full Moon")
	# Dueling Club.
	b = _fresh("", "决斗俱乐部")
	b.summon_creature("enemy", "C11", 0)
	b.state.hands.player = ["S01", "S01", "S01"]
	b.state.mana.player = 10
	_check(b.play_card("player", 0, 0).ok, "First damage spell under Dueling Club")
	_check(b.get_unit("enemy", 0, 0).is_empty(), "Dueling Club adds +1 only to the first damage spell (3+1)")
	b.summon_creature("enemy", "C11", 0)
	b.state.mana.player = 10
	b.state.spells_played.player = 0
	_check(b.play_card("player", 0, 0).ok, "Second damage spell")
	_check(b.get_unit("enemy", 0, 0).hp == 1, "Later damage spells do not repeat Dueling Club bonus")
	b = _fresh("", "决斗俱乐部")
	b.summon_creature("enemy", "C11", 0)
	b.state.hands.player = ["S06", "S01"]
	b.state.mana.player = 10
	b.play_card("player", 0, 0)
	_check(not b.state.duel_damage_used.player, "Non-damage spell does not consume the first damage spell flag")
	b.play_card("player", 0, 0)
	_check(b.get_unit("enemy", 0, 0).is_empty() and b.state.duel_damage_used.player, "First damage spell still gets the environment bonus after a utility spell (plus chain)")
	# Potions classroom.
	b = _fresh("", "魔药课教室")
	b.state.hands.player = ["M05", "M05", "M01"]
	_check(b.card_cost("player", "M05") == 1, "Potions classroom discounts first potion by 1")
	b.state.mana.player = 10
	_check(b.play_card("player", 0, 0).ok and b.state.mana.player == 9, "First potion costs 1 in Potions classroom")
	b.state.mana.player = 10
	_check(b.card_cost("player", "M05") == 2, "Second potion in same turn is full price")
	_check(b.card_cost("player", "M01") == 2, "First potion discount is already spent")
	b.state.academy = "拉文克劳"
	b._start_turn("enemy")
	_check(b.card_cost("enemy", "M05") == 1, "Environment potion discount also applies to the AI")
	b = _fresh("", "魔药课教室")
	b.state.global_fields.player = "I13"
	b.state.global_field_turn.player = -1
	b.state.turn = 4
	b.state.decks.player = ["P02"]
	b.state.hands.player.clear()
	b.state.mana.player = 0
	b._start_turn("player")
	_check(b.state.hands.player.size() == 2, "Turn-start field trigger runs after natural draw")

func _check_spell_chain() -> void:
	var b := _fresh()
	b.summon_creature("enemy", "C11", 0)
	b.state.hands.player = ["S06", "S01", "S01"]
	b.state.mana.player = 10
	var first := b.play_card("player", 0, 0)
	_check(first.ok and not first.get("spell_chain", false), "First spell never chains")
	var second := b.play_card("player", 0, 0)
	_check(second.ok and bool(second.get("spell_chain", false)) and int(second.get("rule_damage_bonus", 0)) == 1, "Second spell of the turn chains when it is damage-type")
	_check(b.get_unit("enemy", 0, 0).is_empty(), "Chained damage spell deals +1 (4 damage)")
	var third := b.play_card("player", 0, 0)
	_check(third.ok and not third.get("spell_chain", false) and int(third.get("rule_damage_bonus", 0)) == 0, "Chain triggers at most once per turn")
	# If the second spell is not damage, no chain bonus is granted.
	b = _fresh()
	b.state.hands.player = ["S06", "S06", "S01"]
	b.state.mana.player = 10
	b.play_card("player", 0, 0)
	b.play_card("player", 0, 0)
	b.summon_creature("enemy", "C11", 0)
	var later := b.play_card("player", 0, 0)
	_check(not later.get("spell_chain", false), "A later damage spell does not chain after a non-damage second spell")
	_check(b.get_unit("enemy", 0, 0).hp == 1, "Later third spell does not receive the chain bonus")
	# Reset on the next player turn, and enemy gets an independent counter.
	b = _fresh()
	b.state.turn += 1
	b._start_turn("player")
	b.state.hands.player = ["S06", "S01"]
	b.state.mana.player = 10
	b.play_card("player", 0, 0)
	second = b.play_card("player", 0, 0)
	_check(bool(second.get("spell_chain", false)), "Chain counter resets on the next player turn")
	b._start_turn("enemy")
	b.state.hands.enemy = ["S06", "S01"]
	b.state.mana.enemy = 10
	b.play_card("enemy", 0, 0)
	var enemy_second := b.commit_card("enemy", 0, 0)
	_check(bool(enemy_second.get("spell_chain", false)), "Enemy spell chain is tracked independently")
	# Non-damage second spell card type checks through S10's copied effect.
	b = _fresh()
	b.state.hands.player = ["S06", "S05", "S10"]
	b.state.mana.player = 10
	b.summon_creature("enemy", "C11", 0)
	b.play_card("player", 0, 0)
	b.play_card("player", 0, 0)
	var copy_action := b.commit_card("player", 0, 0)
	_check(not bool(copy_action.get("spell_chain", false)), "S10 copying a non-damage spell does not chain")
	b.state.last_spell = "S01"
	b.state.spells_played.player = 1
	b.state.chain_used.player = false
	b.state.mana.player = 10
	b.state.hands.player = ["S10"]
	var copy_damage := b.commit_card("player", 0, 0)
	_check(bool(copy_damage.get("spell_chain", false)), "S10 copying a damage spell can be the second damaging spell for chain")

func _check_ai_styles() -> void:
	_check(Rules.AI_STYLES.size() == 3 and Rules.AI_DECKS.size() == 3, "Three fixed AI styles exist")
	var signatures := {}
	for style in Rules.AI_STYLES:
		var deck: Array = Rules.AI_DECKS[style]
		_check(deck.size() == 15 and BattleEngine.valid_deck(deck, by_id), "AI deck valid: " + style)
		var counts := {}
		for id in deck:
			counts[id] = int(counts.get(id, 0)) + 1
			_check(counts[id] <= (1 if id == "P13" else 2), "AI deck copy limit: %s %s" % [style, id])
		var signature := deck.duplicate()
		signature.sort()
		signatures[str(signature)] = true
	_check(signatures.size() == 3, "AI style decks are distinct")
	# A styled AI acts using its own legal deck and manages all turns without errors.
	var b := BattleEngine.new()
	b.setup(cards, INITIAL_DECK, 8821, {"environment": "none", "ai_style": "神奇动物召唤"})
	_check(b.state.ai_style == "神奇动物召唤" and int(b.state.mana.player) == 2, "Explicit AI style setup")
	b.state.mana.player = 0
	b.state.hands.player.clear()
	for turn in 4:
		var result := b.finish_player_turn()
		_check(result.ok, "Styled AI completes turn %d" % (turn + 1))
		if b.state.winner != "": break
	_check(b.state.hands.enemy.size() <= 8, "Styled AI respects hand limit")

func _check_daily() -> void:
	var one := Daily.for_date("2026-12-24")
	var again := Daily.for_date("2026-12-24")
	_check(one == again, "Daily challenge is deterministic for the same local date")
	_check(one.environment in Rules.ENVIRONMENTS and one.ai_style in Rules.AI_STYLES and int(one.seed) != 0, "Daily gives environment + AI style + nonzero seed")
	var different := false
	for day in range(20, 30):
		var other := Daily.for_date("2026-12-%02d" % day)
		if other.environment != one.environment or other.ai_style != one.ai_style or other.seed != one.seed: different = true
	_check(different, "Different dates produce different challenge setups")
	var b := BattleEngine.new()
	b.setup(cards, INITIAL_DECK, int(one.seed), {"environment": one.environment, "ai_style": one.ai_style, "academy": "赫奇帕奇"})
	_check(str(b.state.environment) == str(one.environment) and str(b.state.ai_style) == str(one.ai_style) and b.state.academy == "赫奇帕奇", "Daily seeds the fixed environment and AI style")
	var b2 := BattleEngine.new()
	b2.setup(cards, INITIAL_DECK, int(one.seed), {"environment": one.environment, "ai_style": one.ai_style, "academy": "赫奇帕奇"})
	_check(b.state.decks == b2.state.decks and b.state.hands == b2.state.hands, "Same daily seed reproduces the shuffled deal")
	# Rewards and local best.
	var save := GameEconomy.new_save(cards)
	GameEconomy.sync_daily(save, cards)
	var today := GameEconomy.local_date()
	var reward := GameEconomy.record_match(save, true, true, 9)
	_check(int(reward.base) == 60 and int(reward.first_win) == 80 and int(reward.daily_bonus) == 80 and int(reward.total) == 220, "Daily win pays normal + first-win + extra 80 G")
	_check(int(save.currency) == 420 and GameEconomy.daily_best(save, today) == 9 and GameEconomy.daily_best_all_time(save) == 9, "Daily reward and best turns are saved")
	_check(bool(reward.new_best), "First daily win sets a new best")
	var slow := GameEconomy.record_match(save, true, true, 12)
	_check(int(slow.total) == 140 and GameEconomy.daily_best(save, today) == 9 and not bool(slow.new_best), "Slower daily win does not overwrite the best")
	var fast := GameEconomy.record_match(save, true, true, 7)
	_check(int(fast.total) == 140 and GameEconomy.daily_best(save, today) == 7 and bool(fast.new_best), "Faster daily win updates the best")
	var loss := GameEconomy.record_match(save, false, true, 4)
	_check(int(loss.daily_bonus) == 0 and int(loss.total) == 20 and GameEconomy.daily_best(save, today) == 7, "Daily loss does not give the win bonus or change best")
	_check(str(save.matches[0].date) == today and bool(save.matches[0].daily), "Daily match history records the mode")
	# A non-daily win must not get the extra daily reward.
	var normal_save := GameEconomy.new_save(cards)
	var normal_reward := GameEconomy.record_match(normal_save, true, false, 5)
	_check(int(normal_reward.daily_bonus) == 0 and GameEconomy.daily_best(normal_save) == 0, "Normal win does not receive daily bonus")
