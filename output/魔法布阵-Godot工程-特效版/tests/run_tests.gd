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
	_check(typeof(parsed) == TYPE_ARRAY and parsed.size() == 63, "51 main cards plus 12 creature tokens load")
	var cards: Array = parsed
	var by_id: Dictionary = GameEconomy.card_map(cards)
	var s: Dictionary = GameEconomy.new_save(cards)
	GameEconomy.sync_daily(s, cards)
	_check(int(s.currency) == 200, "initial balance 200 G")
	_check(s.deck.size() == 15, "initial deck has 15 cards")
	_check(s.shop.size() == 3 and s.shop_bought.size() == 3, "daily shop has 3 offers")
	_check(str(s.shop[0]) != str(s.shop[1]) and str(s.shop[1]) != str(s.shop[2]) and str(s.shop[0]) != str(s.shop[2]), "daily shop offers unique cards")
	_check(GameEconomy.price(by_id["P11"]) == 300 and GameEconomy.price(by_id["I06"]) == 300, "legendary card prices")
	_check(GameEconomy.price(by_id["P01"]) == 60, "3 cost card price")
	_check(GameEconomy.price(by_id["I02"]) == 40, "2 cost card price")
	var common_five: Dictionary = by_id["P11"].duplicate(); common_five["legend"] = false; common_five["cost"] = 5
	_check(GameEconomy.price(common_five) == 120, "ordinary 5 cost price")
	_check(GameEconomy.dust_value(by_id["P11"]) == 100, "legendary dust value")
	_check(GameEconomy.dust_value(by_id["P01"]) == 15, "3 cost dust value")
	var d1 := GameEconomy.add_card(s, "P01", by_id)
	_check(not bool(d1.added) and int(d1.dust) == 15 and GameEconomy.collection_count(s,"P01") == 2, "third copy auto-dismantles")
	var d2 := GameEconomy.add_card(s,"P02",by_id)
	_check(bool(d2.added) and GameEconomy.collection_count(s,"P02") == 2, "second copy is collected")
	_check(int(s.currency) == 215, "dust is credited once")
	var legend_save := GameEconomy.new_save(cards)
	GameEconomy.add_card(legend_save,"P11",by_id); GameEconomy.add_card(legend_save,"P11",by_id)
	var d3 := GameEconomy.add_card(legend_save,"P11",by_id)
	_check(not bool(d3.added) and int(d3.dust) == 100, "legend duplicate returns 100 G")
	var purchase_save := GameEconomy.new_save(cards); GameEconomy.sync_daily(purchase_save,cards)
	# Start at the two-copy limit so this purchase is a duplicate, not a second copy.
	purchase_save.collection["P03"] = 2
	purchase_save.shop = ["P03", "P01", "P02"]; purchase_save.shop_bought = [false,false,false]
	var buy := GameEconomy.buy_shop_card(purchase_save,0,by_id)
	_check(bool(buy.ok) and int(buy.price) == 80 and not bool(buy.gain.added) and int(buy.gain.dust) == 25, "shop purchase and duplicate conversion")
	_check(int(purchase_save.currency) == 145, "shop deducts price before duplicate refund")
	var match_save := GameEconomy.new_save(cards); GameEconomy.sync_daily(match_save,cards)
	match_save.first_win_date = GameEconomy.local_date()
	var reward := GameEconomy.record_match(match_save,true)
	_check(int(reward.total) == 60 and int(match_save.currency) == 260, "normal win reward")
	_check(GameEconomy.task_complete(match_save,0), "one duel task progress")
	for i in 5: GameEconomy.record_spell(match_save)
	_check(GameEconomy.task_complete(match_save,1), "five spells task progress")
	var claim := GameEconomy.claim_task(match_save,0)
	_check(bool(claim.ok) and int(match_save.currency) == 290, "task rewards 30 G")
	_check(not bool(GameEconomy.claim_task(match_save,0).ok), "task cannot be claimed twice")
	var pack_save := GameEconomy.new_save(cards); pack_save.currency = 500
	var rng := RandomNumberGenerator.new(); rng.seed = 123456
	var pack := GameEconomy.open_pack(pack_save,true,cards,by_id,rng)
	_check(bool(pack.ok) and pack.cards.size() == 5, "premium pack yields five cards")
	var guaranteed := false
	for outcome in pack.cards:
		if int(by_id[str(outcome.id)].cost) >= 4: guaranteed = true
	_check(guaranteed, "premium pack guarantees a 4+ cost card")
	_check(int(pack_save.currency) >= 250 and int(pack_save.currency) <= 750, "pack balance remains nonnegative and applies dust")
	var deck_counts := {}
	for id in INITIAL_DECK: deck_counts[id] = int(deck_counts.get(id,0))+1
	for id in deck_counts: _check(int(deck_counts[id])<=2, "initial deck duplicate limit: %s" % id)
	var battle := BattleEngine.new(); battle.setup(cards,INITIAL_DECK,4242)
	_check(battle.state.hands.player.size()==4 and int(battle.state.mana.player)==1, "battle setup draws opening hand and sets mana")
	battle.state.hands.player=["P01"]; battle.state.mana.player=10
	var deployed := battle.play_card("player",0,0,0)
	_check(bool(deployed.ok) and int(battle.get_unit("player",0,0).hp)==5, "partner deploys to an empty slot")
	battle.state.boards.enemy.append({"id":"TOKEN","name":"测试目标","col":0,"row":0,"attack":1,"hp":3,"max_hp":3,"shield":0,"ability":"TOKEN","status":{},"equipped":[],"moved":false})
	battle.state.hands.player=["S01"]
	var cast := battle.play_card("player",0,0,0)
	_check(bool(cast.ok) and battle.get_unit("enemy",0,0).is_empty(), "Expelliarmus spell damages enemy front")
	_check_pool(cards, by_id)
	_check_summons(cards)
	_check_combat(cards)
	_check_token_interactions(cards)

func _check_pool(cards: Array, by_id: Dictionary) -> void:
	var main := cards.filter(GameEconomy.is_collectible)
	var tokens := cards.filter(func(c): return c.type == "creature")
	_check(main.size() == 51 and tokens.size() == 12 and by_id.size() == 63, "Separate, unique card pools")
	var stats := [[1,1,1],[1,1,1],[1,2,0],[1,1,1],[2,2,2],[2,3,1],[2,1,2],[3,2,3],[3,3,2],[3,3,3],[4,4,3],[4,3,3]]
	var save := GameEconomy.new_save(cards)
	GameEconomy.sync_daily(save, cards)
	var ordinary := GameEconomy.new_save(main)
	GameEconomy.sync_daily(ordinary, main)
	_check(save.shop == ordinary.shop, "Same daily shop as the 51-card pool")
	for i in 12:
		var id := "C%02d" % (i + 1)
		var card: Dictionary = by_id[id]
		_check(card.isToken and card.isMagicalCreature and not card.collectible and not card.artPrompt.is_empty(), id + " metadata")
		_check([int(card.cost),int(card.health),int(card.attack)] == stats[i], id + " cost / HP / ATK")
		_check(GameEconomy.price(card) == 0 and GameEconomy.dust_value(card) == 0, id + " zero value")
		var gain := GameEconomy.add_card(save,id,by_id)
		_check(not gain.added and gain.dust == 0 and not save.collection.has(id), id + " unavailable to collect")
	save.shop[0] = "C12"
	save.collection.C12 = 2
	save.deck.append("C12")
	_check(not GameEconomy.buy_shop_card(save,0,by_id).ok and not save.shop_bought[0], "Reject stale token offer")
	_check(GameEconomy.add_card(save,"C12",by_id).dust == 0 and save.currency == 200, "No duplicate reward")
	var cleaned := GameEconomy.normalize_save(save,cards)
	_check(cleaned.deck == INITIAL_DECK and not cleaned.collection.has("C12") and cleaned.shop == ordinary.shop, "Clean old save without changing valid cards")
	var rng := RandomNumberGenerator.new()
	rng.seed = 206
	for premium in [false,true]:
		cleaned.currency = 500
		_check(not GameEconomy.open_pack(cleaned,premium,tokens,by_id,rng).ok and cleaned.currency == 500, "No token-only pack")
		var valid := true
		for i in 80:
			cleaned.currency = 500
			var pack := GameEconomy.open_pack(cleaned,premium,cards,by_id,rng)
			valid = valid and pack.ok and pack.cards.all(func(o): return GameEconomy.is_collectible(by_id[o.id]))
			if premium: valid = valid and pack.cards.any(func(o): return by_id[o.id].cost >= 4)
		_check(valid,"No tokens in pack rolls or guarantee, premium = " + str(premium))

func _match(cards: Array) -> BattleEngine:
	var battle := BattleEngine.new()
	battle.setup(cards,INITIAL_DECK,231)
	battle.state.mana.player = 10
	return battle

func _check_summons(cards: Array) -> void:
	var b := _match(cards)
	b.setup(cards,INITIAL_DECK + ["C01"],231)
	for side in ["player","enemy"]:
		_check(not "C01" in b.state.decks[side] and not "C01" in b.state.hands[side], "Filter both initial decks")
	var drawn := {}
	for trial in 60:
		b.state.boards.player.clear()
		b.state.hands.player = ["P05"]
		b.state.mana.player = 4
		b.play_card("player",0,0,0)
		if b.state.hands.player.size() == 1: drawn[b.state.hands.player[0]] = true
	_check(drawn.size() == 4 and drawn.has_all(["C01","C02","C03","C04"]), "Luna generates exactly the four one-cost options")
	_check(b.get_units("player").size() == 1 and b.state.mana.player == 1, "Luna adds to hand without deploying")
	_check(b.play_card("player",0,0,0).ok and b.state.mana.player == 0 and b.get_unit("player",0,1).isMagicalCreature, "Hand summon pays once and falls back to rear")
	b.state.hands.player = ["C01","S12","P09","S10"]
	b.state.last_spell = "S12"
	b.state.free_next.player = true
	var before := b.state.duplicate(true)
	for i in 4: _check(not b.play_card("player",i,0,1).ok, "Full lane refuses summon before spending resources")
	_check(before == b.state, "No hand, mana, discount or board changes on failure")
	_check(b.summon_creature("player","C12",0).is_empty() and b.summon_creature("player","C12",3).is_empty(), "Effect summon validates column")
	var direct := b.summon_creature("player","C11",2)
	_check(direct.row == 0 and direct.hp == 4 and b.state.mana.player == 0 and b.state.free_next.player and b.state.hands.player.size() == 4, "Effect summon ignores cost and discounts")
	b = _match(cards)
	b.state.hands.player = ["C01","P08","C04"]
	b.play_card("player",0,0,1)
	b.play_card("player",0,0,1)
	b.play_card("player",0,1,0)
	_check(b.get_unit("player",0,0).hp == 3 and b.get_unit("player",0,0).max_hp == 3 and b.get_unit("player",1,0).hp == 1, "Hagrid only buffs magical creatures in his column")
	_check(b.summon_row("player",1) == -1, "Wizard occupies rear center")
	b = _match(cards)
	b.state.hands.player = ["P08","C02"]
	b.play_card("player",0,0,0)
	b.play_card("player",0,0,0)
	_check(b.get_unit("player",0,1).hp == 4, "Hagrid plus Bowtruckle entry stack")
	b.summon_creature("player","C01",2)
	_check(b.summon_creature("player","C02",2).hp == 1, "Other creatures do not count as a partner")
	b = _match(cards)
	b.state.hands.player = ["S12","P08"]
	b.play_card("player",0,2,1)
	b.play_card("player",0,2,1)
	var patronus := b.get_unit("player",2,0)
	_check(patronus.isToken and not patronus.isMagicalCreature and patronus.hp == 4, "Patronus is not magical wildlife")
	b = _match(cards)
	b.state.hands.player = ["P09"]
	b.play_card("player",0,2,1)
	_check(b.get_units("player").size() == 2 and b.get_units("player").all(func(u): return u.isToken and not u.isMagicalCreature and u.hp == 2), "Twins summon two ordinary tokens")
	b.state.hands.enemy = ["P05"]
	b.state.mana.enemy = 4
	b._ai_play()
	_check(b.state.hands.enemy.is_empty() and b.get_units("enemy").size() == 2 and b.state.mana.enemy == 0, "AI can use the Luna token")

func _check_combat(cards: Array) -> void:
	var b := _match(cards)
	b.summon_creature("player","C01",0)
	b.summon_creature("player","C04",0)
	var front := b.summon_creature("enemy","C01",0)
	var back := b.summon_creature("enemy","C05",0)
	b._attack_phase("player")
	b._attack_phase("player")
	_check(front.hp == 0 and back.hp == 2 and b.state.heroes.enemy == 19, "Both rows attack once, front dies then wizard takes damage")
	b._start_turn("player")
	b._attack_phase("player")
	_check(back.hp == 2 and b.state.heroes.enemy == 17, "Attack resets next turn, rear unit stays protected")
	b._apply_card_effect("player","S01",0)
	_check(b.get_units("enemy").is_empty(), "Spell targeting is independent of ordinary attacks")
	b = _match(cards)
	b.summon_creature("player","C03",0)
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 20, "Zero attack remains zero")
	for id in ["C03","C11"]:
		b = _match(cards)
		b.summon_creature("player","C01",0)
		front = b.summon_creature("enemy","C06",0)
		back = b.summon_creature("enemy",id,0)
		b._attack_phase("player")
		_check(front.hp == 3 and back.hp == back.max_hp - 1, id + " forced interception")
		b._start_turn("player")
		b.state.boards.player.clear()
		b.summon_creature("player","C07",0)
		b._attack_phase("player")
		_check(front.hp == 1 and back.hp == back.max_hp - 1, "Snowy owl ignores taunt")
	b = _match(cards)
	var calf := b.summon_creature("player","C06",2)
	calf.shield = 1
	b._damage_unit("player",0,1)
	b._attack_phase("player")
	_check(calf.hp == 4 and calf.max_hp == 4, "Blocked damage allows Mooncalf growth")
	b._start_turn("player")
	b._damage_unit("player",0,1)
	b._attack_phase("player")
	_check(calf.hp == 3 and calf.max_hp == 4, "HP loss prevents growth")
	b = _match(cards)
	b.summon_creature("player","C08",1)
	for col in [0,2]: b.summon_creature("enemy","C05",col)
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 17 and b.get_units("enemy").all(func(u): return u.hp == 1), "Thunderbird splashes both adjacent columns")
	b = _match(cards)
	b.summon_creature("player","C09",2)
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 17, "Thestral gets a bonus against wizard")
	b = _match(cards)
	b.state.hands.player = ["P01"]
	b.play_card("player",0,0,1)
	_check(b.summon_creature("player","C10",0).hp == 4, "Hippogriff enters with a partner")
	b = _match(cards)
	b.summon_creature("player","C12",0)
	b._damage_unit("player",0,3)
	_check(b.get_unit("player",0,1).hp == 1 and b.state.grave.player.is_empty(), "Phoenix returns once at one HP")
	b._damage_unit("player",0,1)
	b.summon_creature("player","C12",2)
	b._damage_unit("player",0,3)
	_check(b.get_units("player").is_empty(), "Phoenix limit persists for the match")
	b = _match(cards)
	b.summon_creature("player","C12",2)
	b.summon_creature("player","C05",2)
	b._damage_unit("player",0,3)
	_check(b.get_units("player").size() == 1 and b.get_unit("player",2,1).id == "C05", "Phoenix cannot displace a rear unit")
	_check(b.state.phoenix_used.player, "Blocked first death consumes the Phoenix revival")
	b = _match(cards)
	var bird := b.summon_creature("player","C12",0)
	bird.hp = 1
	bird.status.burn = 2
	b._start_turn("player")
	_check(bird.hp == 1 and bird.row == 1 and bird.status.is_empty(), "Phoenix survives lethal burn without inheriting the status")

func _check_token_interactions(cards: Array) -> void:
	var b := _match(cards)
	b.state.hands.player = ["P08", "P09"]
	b.play_card("player",0,0,0)
	b.play_card("player",0,0,1)
	var twin := b.get_unit("player",0,1)
	_check(twin.isSummon and not twin.isMagicalCreature and twin.hp == 2, "Twins fill the last free cell without Hagrid's bonus")
	b = _match(cards)
	b.state.hands.player = ["P08", "S12"]
	b.play_card("player",0,0,0)
	b.play_card("player",0,0,0)
	var guardian := b.get_unit("player",0,1)
	_check(guardian.isSummon and guardian.hp == 4, "Patronus can fill the rear without Hagrid's bonus")
	b._attack_phase("player")
	b._start_turn("player")
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 12 and b.summon_row("player",0) < 0, "Guardian and partner each attack in both rounds")
	b._start_turn("player")
	_check(b.summon_row("player",0) == 1, "Guardian releases its slot after two rounds")
	b = _match(cards)
	b.state.hands.enemy = ["P04"]
	b.state.mana.enemy = 10
	b.play_card("enemy",0,0,1)
	b._attack_phase("enemy")
	var rear := b.get_unit("enemy",0,1)
	var hp_before := int(rear.hp)
	b.summon_creature("player","C01",0)
	b.summon_creature("player","C07",0)
	b._attack_phase("player")
	_check(rear.taunt and rear.hp == hp_before - 1 and b.state.heroes.enemy == 18, "Rear taunt draws ordinary attack while Snowy Owl reaches the wizard")
	b = _match(cards)
	b.summon_creature("player","C09",0)
	var blocker := b.summon_creature("enemy","C11",0)
	b._attack_phase("player")
	_check(blocker.hp == 2 and b.state.heroes.enemy == 20, "Thestral has no bonus against a unit")
	b = _match(cards)
	b.summon_creature("player","C12",1)
	b._damage_unit("player",0,3)
	_check(b.get_units("player").is_empty(), "Phoenix cannot revive on the wizard")
	b.summon_creature("enemy","C12",0)
	b._damage_unit("enemy",0,3)
	_check(b.get_unit("enemy",0,1).hp == 1, "Each side has its own Phoenix allowance")
	b = _match(cards)
	b.state.hands.player = ["C12"]
	b.state.mana.player = 3
	_check(not b.play_card("player",0,2).ok and b.state.hands.player == ["C12"] and b.state.mana.player == 3, "Hand creature requires its listed cost")
	b.state.mana.player = 4
	_check(b.play_card("player",0,2).ok and b.state.mana.player == 0 and b.get_unit("player",2,0).hp == 3, "Four-cost hand creature pays only once")
