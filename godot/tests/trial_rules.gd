extends SceneTree

const CARD_DATA = "res://data/cards.json"
var cards: Array = []
var by_id: Dictionary = {}
var failures := 0
var checks := 0

func _initialize() -> void:
	_run()
	if failures == 0:
		print("Trial rules: %d/%d checks passed" % [checks, checks])
		quit(0)
	else:
		printerr("FAIL: %d / %d checks failed" % [failures, checks])
		quit(1)

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAILED: " + message)

func _battle(stage_index: int, house_id := "gryffindor", seed_value := 987321) -> BattleEngine:
	var battle := BattleEngine.new()
	battle.setup(cards, GameEconomy.INITIAL_DECK, seed_value, GameTrials.battle_options(stage_index, house_id))
	return battle

func _neutral(seed_value: int) -> BattleEngine:
	var battle := BattleEngine.new()
	battle.setup(cards, GameEconomy.INITIAL_DECK, seed_value, {"environment": "none", "ai_style": "none", "academy": "none"})
	return battle

func _run() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARD_DATA))
	cards = parsed
	by_id = GameEconomy.card_map(cards)
	_check_data()
	_check_progress_and_rewards()
	_check_engine_stage_one()
	_check_engine_stage_two()
	_check_engine_stage_three()
	_check_engine_stage_four()
	_check_engine_stage_five()
	_check_ai_drives_trial_decks()

func _check_data() -> void:
	_check(GameTrials.STAGE_COUNT == 5 and GameTrials.STAGES.size() == 5, "five trial stages")
	_check(GameTrials.HOUSES.size() == 4, "four house passives")
	var expected_names := ["禁林边缘", "满月之夜", "魔药课教室", "决斗俱乐部", "密室回响"]
	for i in 5:
		var info: Dictionary = GameTrials.stage(i)
		_check(str(info.name) == expected_names[i], "stage name %d" % (i + 1))
		_check(GameTrials.valid_enemy_deck(i, by_id), "fixed AI deck valid for stage %d" % (i + 1))
		_check(GameTrials.battle_options(i, "gryffindor").trial, "trial options for stage %d" % (i + 1))
	_check(str(GameTrials.stage(0).environment) == "禁林" and str(GameTrials.stage(0).ai_style) == "快攻铺场", "stage 1 metadata")
	_check(str(GameTrials.stage(0).rule) == "我方神奇动物 HP +1", "stage 1 rule")
	_check(str(GameTrials.stage(1).rule) == "夜骐攻击巫师伤害 +1；狼人 C13 攻击 +2；狼毒药剂费用 -1", "stage 2 rule")
	_check(str(GameTrials.stage(2).rule) == "每回合第一张魔药卡费用 -1", "stage 3 rule")
	_check(str(GameTrials.stage(3).rule) == "每回合第一张伤害型咒语伤害 +1", "stage 4 rule")
	_check(str(GameTrials.stage(4).environment) == "无" and str(GameTrials.stage(4).ai_style) == "Boss 混合", "stage 5 metadata")
	_check(str(GameTrials.stage(4).rule) == "Boss 巫师 HP 30；每回合第一张咒语费用 -1；我方不可饶恕咒反噬 +1", "stage 5 rule")
	var gold := [80, 100, 120, 150, 200]
	var rewards := ["C04", "C06", "M05", "S01", ""]
	for i in 5:
		_check(int(GameTrials.stage(i).reward_gold) == gold[i], "first-clear gold %d" % (i + 1))
		_check(str(GameTrials.stage(i).reward_card) == rewards[i], "first-clear card %d" % (i + 1))
	_check(bool(GameTrials.stage(4).random_three_cost), "stage 5 random three-cost card")
	var three_cost := 0
	for card in cards:
		if GameEconomy.is_collectible(card) and int(card.cost) == 3:
			three_cost += 1
	var expected_three_cost := cards.filter(func(c): return GameEconomy.is_collectible(c) and int(c.cost) == 3).size()
	_check(three_cost == expected_three_cost and three_cost >= 15, "random pool has every collectible three-cost card")
	for i in GameTrials.HOUSES.size():
		var house_info: Dictionary = GameTrials.HOUSES[i]
		_check(str(house_info.academy) in GameRules.ACADEMIES, "house maps to shared academy %d" % (i + 1))
		_check(GameTrials.house_description(str(house_info.id)) == str(GameRules.ACADEMY_DESCRIPTIONS[house_info.academy]), "house description matches shared rules %d" % (i + 1))
	var probe_options := GameTrials.battle_options(0, "hufflepuff")
	_check(str(probe_options.academy) == "赫奇帕奇" and str(probe_options.environment) == "none", "trial passes academy and owns its stage-rule channel")
	_check(str(probe_options.ai_style) == "快攻铺场", "trial passes the fixed AI style")

func _check_progress_and_rewards() -> void:
	var save := GameEconomy.new_save(cards)
	GameEconomy.sync_daily(save, cards)
	var starting := int(save.currency)
	_check(GameTrials.is_unlocked(save, 0) and not GameTrials.is_unlocked(save, 1), "linear unlock starts at stage one")
	_check(GameTrials.remaining_repeats(save) == 3, "three daily repeats initially")
	var blocked := GameTrials.record_result(save, 1, true, 4, by_id)
	_check(not bool(blocked.ok) and save.currency == starting, "locked stage cannot record a reward")
	var lost := GameTrials.record_result(save, 0, false, 3, by_id)
	_check(bool(lost.ok) and not bool(lost.won) and int(lost.gold) == 0, "loss returns no reward")
	_check(save.currency == starting and not GameTrials.is_cleared(save, 0), "loss has no penalty and no clear")
	_check(GameTrials.best_turns(save, 0) == 0 and GameTrials.remaining_repeats(save) == 3, "loss does not alter best or repeat count")
	_check(save.matches.is_empty() and int(save.stats.wins) == 0 and int(save.daily.duels) == 0, "trial stays out of normal duel stats")

	var rng := RandomNumberGenerator.new()
	rng.seed = 20261224
	var first := GameTrials.record_result(save, 0, true, 8, by_id, rng)
	_check(bool(first.first_clear) and int(first.gold) == 80 and bool(first.is_new_best), "stage one first clear")
	_check(save.currency == starting + 80, "stage one gold 80")
	_check(str(first.cards[0].id) == "C04" and bool(first.cards[0].gain.added), "stage one owl C04 granted")
	_check(GameEconomy.collection_count(save, "C04") == 1, "owl stored in the player's collection")
	_check(GameEconomy.is_collectible(by_id.C04), "owl is a normal collectible reward card")
	_check(GameTrials.is_cleared(save, 0) and GameTrials.is_unlocked(save, 1), "clearing stage one unlocks stage two")
	_check(GameTrials.best_turns(save, 0) == 8, "first clear records best turns")
	_check(int(first.unlocked_next) == 2, "next unlocked stage returned")

	var repeat_loss := GameTrials.record_result(save, 0, false, 4, by_id)
	_check(not bool(repeat_loss.won) and int(repeat_loss.gold) == 0 and int(repeat_loss.repeat_count) == 0, "repeat loss does not consume a reward")
	var balance := int(save.currency)
	var second := GameTrials.record_result(save, 0, true, 10, by_id)
	_check(bool(second.repeat) and not bool(second.first_clear) and int(second.gold) == 20, "repeat win pays 20 G")
	_check(int(second.repeat_count) == 1 and GameTrials.remaining_repeats(save) == 2, "first repeat tracked")
	_check(save.currency == balance + 20 and GameTrials.best_turns(save, 0) == 8, "repeat win keeps the lower best")
	var third := GameTrials.record_result(save, 0, true, 6, by_id)
	_check(int(third.gold) == 20 and int(third.best_turns) == 6 and bool(third.is_new_best), "faster repeat updates best turns")
	var fourth := GameTrials.record_result(save, 0, true, 5, by_id)
	_check(int(fourth.gold) == 20 and int(fourth.repeat_count) == 3 and GameTrials.remaining_repeats(save) == 0, "third daily repeat is allowed")
	balance = int(save.currency)
	var capped := GameTrials.record_result(save, 0, true, 4, by_id)
	_check(bool(capped.repeat_limited) and int(capped.gold) == 0 and save.currency == balance, "fourth daily repeat is capped")
	_check(GameTrials.best_turns(save, 0) == 4, "best turns still improve after the gold cap")
	# A new local day resets the repeat ledger.
	save.trials["repeat_date"] = "2000-01-01"
	save.trials["repeat_count"] = 3
	var next_day := GameTrials.record_result(save, 0, true, 9, by_id)
	_check(int(next_day.gold) == 20 and int(next_day.repeat_count) == 1 and GameTrials.remaining_repeats(save) == 2, "repeat count resets on a new day")

	# Stage two trophy and unlock.
	var r2 := GameTrials.record_result(save, 1, true, 7, by_id)
	_check(bool(r2.first_clear) and int(r2.gold) == 100 and GameEconomy.collection_count(save, "C06") == 1, "stage two grants C06 and 100 G")
	_check(GameTrials.is_unlocked(save, 2) and int(r2.unlocked_next) == 3, "stage two unlocks stage three")
	# Stage three: M05 starts at one owned copy from the initial deck, so the reward reaches two.
	var r3 := GameTrials.record_result(save, 2, true, 9, by_id)
	_check(GameEconomy.collection_count(save, "M05") == 2 and bool(r3.cards[0].gain.added), "stage three grants M05")
	_check(int(r3.gold) == 120 and GameTrials.is_unlocked(save, 3), "stage three gold and unlock")
	# Stage four: S01 is already at the two-copy cap in the starting collection, so it converts to dust.
	balance = int(save.currency)
	var r4 := GameTrials.record_result(save, 3, true, 8, by_id)
	_check(str(r4.cards[0].id) == "S01" and not bool(r4.cards[0].gain.added) and int(r4.cards[0].gain.dust) == 10, "stage four duplicate converts to dust")
	_check(save.currency == balance + 150 + 10 and int(r4.gold) == 150, "stage four gold plus duplicate dust")
	_check(GameTrials.is_unlocked(save, 4), "stage four unlocks the final trial")
	# Stage five: seeded random three-cost collectible.
	var r5_rng := RandomNumberGenerator.new()
	r5_rng.seed = 73571
	var r5 := GameTrials.record_result(save, 4, true, 11, by_id, r5_rng)
	_check(int(r5.gold) == 200 and bool(r5.first_clear), "final trial first clear gold 200")
	_check(r5.cards.size() == 1, "final trial grants one random card")
	var rolled: Dictionary = by_id[str(r5.cards[0].id)]
	_check(GameEconomy.is_collectible(rolled) and int(rolled.cost) == 3, "final reward is a collectible three-cost card")
	_check(int(r5.unlocked_next) == 0, "final stage has no next unlock")
	_check(GameTrials.is_cleared(save, 4) and bool(save.trials.cleared.all(func(v): return v)), "all five first-clear flags recorded")
	_check(save.matches.is_empty() and int(save.stats.wins) == 0, "trial rewards never record a normal duel")

	# Round-trip local save keeps trials and fixed reward cards, and drops unknown entries.
	save.collection["BAD"] = 1
	var cleaned := GameEconomy.normalize_save(JSON.parse_string(JSON.stringify(save)), cards)
	_check(int(cleaned.trials.unlocked) == 5 and cleaned.trials.cleared == save.trials.cleared, "normalize keeps cleared stages")
	_check(cleaned.trials.best_turns == save.trials.best_turns, "normalize keeps best turns")
	_check(GameEconomy.collection_count(cleaned, "C04") == 1 and GameEconomy.collection_count(cleaned, "C06") == 1, "normalize keeps reward cards")
	_check(not cleaned.collection.has("BAD"), "normalize still drops unknown collection keys")
	# Legacy save migration.
	var legacy := GameEconomy.new_save(cards)
	legacy.erase("trials")
	var migrated := GameEconomy.normalize_save(legacy, cards)
	_check(int(migrated.trials.unlocked) == 1 and migrated.trials.cleared == [false, false, false, false, false], "legacy save gets a fresh trial state")
	_check(migrated.trials.best_turns == [0, 0, 0, 0, 0] and int(migrated.trials.repeat_count) == 0, "legacy save defaults are empty")

func _check_engine_stage_one() -> void:
	var b := _battle(0, "gryffindor")
	var s: Dictionary = b.state
	_check(int(s.heroes.enemy) == 20 and int(s.hero_max.enemy) == 20, "stage one enemy has normal HP")
	_check(s.decks.enemy.size() + s.hands.enemy.size() == 15, "fixed AI deck has 15 cards")
	_check(s.hands.enemy.count("P09") + s.decks.enemy.count("P09") == 2, "AI deck uses the fixed aggressive list")
	s.hands.player = ["C04", "C02", "C09"]
	s.boards.player.clear()
	s.boards.enemy.clear()
	s.mana.player = 10
	var animal := b.play_card("player", 0, 0, 0)
	_check(bool(animal.ok), "creature card can be played")
	_check(int(b.get_unit("player", 0, 0).hp) == 2 and int(b.get_unit("player", 0, 0).max_hp) == 2, "stage one gives player magical creatures +1 HP")
	var enemy_animal := b.summon_creature("enemy", "C04", 0)
	_check(int(enemy_animal.hp) == 1 and int(enemy_animal.max_hp) == 1, "stage one HP bonus applies only to the player")
	var h := _battle(0, "hufflepuff")
	h.state.hands.player = ["C04"]
	h.state.boards.player.clear()
	h.state.mana.player = 5
	h.play_card("player", 0, 0, 0)
	_check(int(h.get_unit("player", 0, 0).hp) == 3, "Hufflepuff creature passive stacks with stage one")
	var normal := _neutral(41)
	normal.state.hands.player = ["C04"]
	normal.state.boards.player.clear()
	normal.state.mana.player = 5
	normal.play_card("player", 0, 0, 0)
	_check(int(normal.get_unit("player", 0, 0).hp) == 1, "normal duels do not receive trial bonuses")

func _check_engine_stage_two() -> void:
	var b := _battle(1, "gryffindor")
	var s: Dictionary = b.state
	s.boards.player.clear()
	s.boards.enemy.clear()
	s.heroes.player = 20
	s.boards.enemy.append(b._new_unit("C09", 0, 0, "enemy"))
	b._begin_attacks("enemy")
	var strike := b._next_attack("enemy")
	_check(not strike.is_empty() and str(strike.target.id) == "hero" and int(strike.damage) == 4, "stage two Thestral deals 4 to the wizard (2 + 1 ability + 1 rule)")
	var normal := _neutral(42)
	normal.state.boards.player.clear()
	normal.state.boards.enemy.clear()
	normal.state.boards.enemy.append(normal._new_unit("C09", 0, 0, "enemy"))
	normal._begin_attacks("enemy")
	var normal_strike := normal._next_attack("enemy")
	_check(int(normal_strike.damage) == 3, "normal Thestral keeps its 3 wizard damage")
	_check(b.card_cost("player", "M04") == 2 and b.card_cost("enemy", "M04") == 2, "Wolfsbane Potion costs 2 for both sides in stage two")
	s.hands.player = ["M04", "M04"]
	s.mana.player = 5
	_check(b.play_card("player", 0, 0).ok and s.mana.player == 3, "discounted Wolfsbane spends 2 mana")
	_check(b.play_card("player", 0, 0).ok and s.mana.player == 1, "every Wolfsbane copy has its discount")
	_check(s.hands.enemy.count("C09") + s.decks.enemy.count("C09") == 2, "two Thestrals are present in the fixed enemy deck")

func _check_engine_stage_three() -> void:
	var b := _battle(2, "gryffindor")
	var s: Dictionary = b.state
	s.mana.player = 10
	s.hands.player = ["M03", "M05", "S01", "M01"]
	_check(b.card_cost("player", "M03") == 0, "first potion discount applies to M03 (1 -> 0)")
	_check(b.card_cost("player", "M05") == 1 and b.card_cost("player", "S01") == 2, "first potion previews discount for other potions only")
	_check(b.play_card("player", 0, 0).ok and s.mana.player == 10, "zero-cost first potion spends nothing")
	_check(bool(s.first_potion_used.player), "first potion flag consumed")
	_check(b.card_cost("player", "M05") == 2 and b.card_cost("player", "M01") == 2, "later potions cost full price")
	_check(b.play_card("player", 0, 0).ok and s.mana.player == 8, "second potion pays full price")
	s.hands.player = ["M03"]
	b._start_turn("player")
	_check(b.card_cost("player", "M03") == 0 and not bool(s.first_potion_used.player), "first potion discount refreshes on the next turn")
	s.active = "enemy"
	s.turn_phase = "ai"
	s.hands.enemy = ["M04", "S01"]
	s.mana.enemy = 10
	_check(b.card_cost("enemy", "M04") == 2, "stage rule also discounts the AI's first potion")
	var ai_play := b.commit_card("enemy", 0, 0)
	_check(bool(ai_play.ok) and s.mana.enemy == 8 and b.card_cost("enemy", "S01") == 2, "AI first potion uses the discount once")

func _check_engine_stage_four() -> void:
	var b := _battle(3, "gryffindor")
	var s: Dictionary = b.state
	s.boards.enemy.clear()
	s.boards.player.clear()
	s.hands.player = ["S06", "S01", "S01", "S03"]
	s.mana.player = 10
	var dummy := b._new_unit("P02", 0, 0, "enemy")
	dummy.hp = 12
	dummy.max_hp = 12
	dummy.attack = 0
	s.boards.enemy.append(dummy)
	_check(b.play_card("player", 0, 0).ok and not bool(s.first_damage_used.player), "non-damage spell does not consume the first damage bonus")
	_check(b.play_card("player", 0, 0).ok and dummy.hp == 7, "first damage spell gets stage +1 and Gryffindor +1 (3 + 2 = 5)")
	_check(bool(s.first_damage_used.player), "first damage spell flag consumed")
	_check(b.play_card("player", 0, 0).ok and dummy.hp == 4, "second damage spell has no trial bonus (3 damage)")
	# Every target of the first AoE damage spell gets the bonus.
	var aoe := _battle(3, "slytherin")
	var aoe_state: Dictionary = aoe.state
	aoe_state.boards.enemy.clear()
	aoe_state.boards.player.clear()
	aoe_state.hands.player = ["S03", "S03"]
	aoe_state.mana.player = 10
	for col in 2:
		var target := aoe._new_unit("P02", 0, col, "enemy")
		target.hp = 10
		target.max_hp = 10
		aoe_state.boards.enemy.append(target)
	_check(aoe.play_card("player", 0, 0).ok and int(aoe.get_unit("enemy", 0, 0).hp) == 7 and int(aoe.get_unit("enemy", 0, 1).hp) == 7, "first AoE damage spell adds +1 to each target")
	_check(aoe.play_card("player", 0, 0).ok and int(aoe.get_unit("enemy", 0, 0).hp) == 4 and int(aoe.get_unit("enemy", 0, 1).hp) == 4, "second AoE damage spell gets only the shared second-spell chain +1")
	# The stage rule applies to both sides, but the house passive only to the player.
	var ai := _battle(3, "gryffindor")
	var ai_state: Dictionary = ai.state
	ai_state.active = "enemy"
	ai_state.turn_phase = "ai"
	ai_state.boards.player.clear()
	ai_state.boards.enemy.clear()
	ai_state.hands.enemy = ["S01"]
	ai_state.mana.enemy = 10
	var player_dummy := ai._new_unit("P02", 0, 0, "player")
	player_dummy.hp = 12
	player_dummy.max_hp = 12
	ai_state.boards.player.append(player_dummy)
	var ai_action := ai.commit_card("enemy", 0, 0)
	ai.resolve_action(ai_action)
	_check(player_dummy.hp == 8, "AI's first damage spell receives only the stage +1 (3 + 1 = 4)")
	var normal := _neutral(43)
	normal.state.boards.enemy.clear()
	normal.state.hands.player = ["S01"]
	normal.state.mana.player = 10
	var normal_dummy := normal._new_unit("P02", 0, 0, "enemy")
	normal_dummy.hp = 12
	normal_dummy.max_hp = 12
	normal.state.boards.enemy.append(normal_dummy)
	normal.play_card("player", 0, 0)
	_check(normal_dummy.hp == 9, "normal first spell does 3 damage")

func _check_engine_stage_five() -> void:
	var b := _battle(4, "gryffindor")
	var s: Dictionary = b.state
	_check(int(s.heroes.enemy) == 30 and int(s.hero_max.enemy) == 30, "final Boss wizard has 30 HP")
	_check(s.decks.enemy.size() + s.hands.enemy.size() == 15, "final Boss uses a fixed 15-card deck")
	_check(s.hands.enemy.filter(func(id): return id == "P11").size() >= 1 or s.decks.enemy.filter(func(id): return id == "P11").size() >= 1, "Boss deck includes its legendary mix")
	s.boards.player.clear()
	s.boards.enemy.clear()
	s.mana.player = 2
	s.hands.player = ["S01", "S01"]
	_check(b.card_cost("player", "S01") == 1, "first spell costs 1 less in the final trial")
	_check(b.play_card("player", 0, 0).ok and s.mana.player == 1, "first spell pays the discounted 1 mana")
	_check(b.card_cost("player", "S01") == 2 and not b.can_play("player", 0, 0).ok, "second spell returns to full price and is unaffordable")
	s.mana.player = 10
	_check(b.play_card("player", 0, 0).ok and s.mana.player == 8, "second spell costs full 2 mana")
	# Ravenclaw's first-spell discount stacks with the stage rule on the player only.
	var raven := _battle(4, "ravenclaw")
	var raven_state: Dictionary = raven.state
	raven_state.mana.player = 1
	raven_state.hands.player = ["S01"]
	_check(raven.card_cost("player", "S01") == 0, "Ravenclaw stacks a second first-spell discount")
	_check(raven.play_card("player", 0, 0).ok and raven_state.mana.player == 1, "stacked first spell can be free")
	_check(raven.card_cost("enemy", "S01") == 1, "Ravenclaw does not discount the Boss")
	# Curse backlash: base 1 + Boss rule 1 = 2. Slytherin uses the shared control discount.
	var curse := _battle(4, "gryffindor")
	var cs: Dictionary = curse.state
	cs.heroes.player = 20
	cs.boards.enemy.clear()
	cs.boards.player.clear()
	cs.boards.enemy.append(curse._new_unit("P02", 0, 0, "enemy"))
	cs.hands.player = ["S13", "S13"]
	cs.mana.player = 10
	_check(bool(cs.trial.curse_backlash_bonus) and int(cs.trial.curse_backlash_bonus) == 1, "final rule adds +1 curse backlash")
	_check(curse.play_card("player", 0, 0).ok and int(cs.heroes.player) == 18, "unforgivable curse backlash becomes 2 in the final trial")
	_check(curse.play_card("player", 0, 0).ok and int(cs.heroes.player) == 16, "backlash applies to each unforgivable curse")
	var sly := _battle(4, "slytherin")
	var ss: Dictionary = sly.state
	ss.heroes.player = 20
	ss.boards.enemy.clear()
	ss.boards.player.clear()
	ss.boards.enemy.append(sly._new_unit("P02", 0, 0, "enemy"))
	ss.hands.player = ["S13", "S13"]
	ss.mana.player = 10
	_check(int(ss.trial.curse_backlash_bonus) == 1 and str(ss.academy) == "斯莱特林", "Slytherin keeps the Boss backlash rule and uses its shared academy passive")
	_check(sly.play_card("player", 0, 0).ok and int(ss.heroes.player) == 18, "Slytherin still takes 2 curse backlash in the final trial")
	_check(sly.play_card("player", 0, 0).ok and int(ss.heroes.player) == 16, "final trial curse backlash applies to every curse")
	var normal := _neutral(44)
	normal.state.heroes.player = 20
	normal.state.boards.enemy.clear()
	normal.state.boards.player.clear()
	normal.state.boards.enemy.append(normal._new_unit("P02", 0, 0, "enemy"))
	normal.state.hands.player = ["S13"]
	normal.state.mana.player = 10
	normal.play_card("player", 0, 0)
	_check(normal.state.heroes.player == 19, "normal unforgivable curse backlash stays 1")

	# Verify an entire turn rolls the discount flags cleanly for both sides.
	var turn_b := _battle(4, "gryffindor")
	var ts: Dictionary = turn_b.state
	_check(int(ts.turn) == 1 and int(ts.mana.player) == 2, "final trial starts on turn one with normal opening mana")
	ts.hands.player = ["S01"]
	ts.boards.enemy.clear()
	ts.boards.player.clear()
	ts.mana.player = 1
	_check(turn_b.play_card("player", 0, 0).ok, "turn test opens with a discounted spell")
	ts.hands.player.clear()
	var finished := turn_b.finish_player_turn()
	_check(bool(finished.ok) and int(ts.turn) == 2, "turn advances after the AI settles")
	_check(not bool(ts.first_spell_used.player) and not bool(ts.first_spell_used.enemy), "first-spell flags reset at the new turn")
	_check(turn_b.card_cost("player", "S01") == 1, "next turn again receives the first-spell discount")

func _check_ai_drives_trial_decks() -> void:
	for stage_index in 5:
		var b := _battle(stage_index, "gryffindor", 13579 + stage_index)
		b.state.mana.player = 0
		b.state.hands.player.clear()
		var settled := 0
		var all_ok := true
		for turn in 3:
			if b.state.winner != "": break
			var outcome := b.finish_player_turn()
			if not bool(outcome.ok):
				all_ok = false
				break
			settled += 1
		_check(all_ok and settled >= 1, "fixed trial AI deck completes a full turn for stage %d" % (stage_index + 1))
