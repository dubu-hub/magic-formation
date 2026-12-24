# Feature coverage for C13 / C14 / P07 / M04 and the beast / werewolf tags.
extends SceneTree

const Feedback := preload("res://scripts/duel_feedback.gd")
var cards: Array = []
var by_id: Dictionary = {}
var checks := 0
var failures := 0

func _initialize() -> void:
	cards = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	by_id = GameEconomy.card_map(cards)
	_check_metadata()
	_check_economy()
	_check_werewolf()
	_check_mcgonagall()
	_check_wolfsbane()
	_check_transform_feedback()
	print("Feature cards: %d/%d checks passed" % [checks - failures, checks])
	quit(1 if failures else 0)

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _battle() -> BattleEngine:
	var b := BattleEngine.new()
	b.setup(cards, GameEconomy.INITIAL_DECK, 7321, {"environment": "none", "ai_style": "none"})
	b.state.mana.player = 10
	b.state.boards.enemy.clear()
	b.state.boards.player.clear()
	b.state.hands.player.clear()
	b.state.decks.player.clear()
	b.state.discard.enemy.clear()
	b.state.grave.enemy.clear()
	return b

func _play(b: BattleEngine, id: String, col: int, row := 0) -> Dictionary:
	b.state.hands.player.append(id)
	b.state.mana.player = 10
	return b.play_card("player", b.state.hands.player.size() - 1, col, row)

func _check_metadata() -> void:
	_check(cards.size() == 67 and by_id.size() == 67, "67 unique cards load")
	var beasts := ["C05", "C06", "C08", "C09", "C10", "C11", "C12", "C13"]
	for card in cards:
		var id := str(card.id)
		_check(card.has("isBeast") and typeof(card.isBeast) == TYPE_BOOL, id + " has boolean isBeast")
		_check(card.has("isWerewolf") and typeof(card.isWerewolf) == TYPE_BOOL, id + " has boolean isWerewolf")
		_check(bool(card.isBeast) == (id in beasts), id + " beast tag")
		_check(bool(card.isWerewolf) == (id == "C13"), id + " werewolf tag")
	var wolf: Dictionary = by_id["C13"]
	_check(wolf.name == "狼人" and wolf.type == "creature" and wolf.category == "神奇动物", "C13 card identity")
	_check(int(wolf.cost) == 3 and int(wolf.attack) == 3 and int(wolf.health) == 3, "C13 is a 3/3/3")
	_check(bool(wolf.collectible) and not bool(wolf.isToken), "C13 is collectible, not a token")
	var cat: Dictionary = by_id["C14"]
	_check(cat.name == "猫" and cat.type == "creature" and cat.category == "临时衍生物", "C14 card identity")
	_check(int(cat.cost) == 0 and int(cat.attack) == 0 and int(cat.health) == 1, "C14 is a 0-cost 0/1")
	_check(bool(cat.isToken) and not bool(cat.collectible), "C14 is a non-collectible token")
	_check(not bool(cat.isBeast) and not bool(cat.isWerewolf) and not bool(cat.get("isMagicalCreature", false)), "C14 is neither beast nor werewolf nor magical creature")
	_check(not str(cat.art).is_empty() and not str(cat.artPrompt).is_empty(), "C14 has a tabby cat card face")
	_check(not str(wolf.art).is_empty() and not str(wolf.artPrompt).is_empty(), "C13 has card art")
	_check(str(by_id["P07"].effect).contains("永久") or str(by_id["P07"].effect).contains("直到猫死亡"), "P07 text describes permanent transformation")
	_check(str(by_id["M04"].effect).contains("不能攻击") and str(by_id["M04"].effect).contains("减半"), "M04 text describes both branches")

func _check_economy() -> void:
	_check(GameEconomy.is_collectible(by_id["C13"]), "C13 can be collected")
	_check(GameEconomy.price(by_id["C13"]) == 60, "C13 costs 60G")
	_check(GameEconomy.dust_value(by_id["C13"]) == 15, "C13 duplicate dust is 15G")
	_check(not GameEconomy.is_collectible(by_id["C14"]), "C14 cannot be collected")
	_check(GameEconomy.price(by_id["C14"]) == 0 and GameEconomy.dust_value(by_id["C14"]) == 0, "C14 has no price or dust")
	var save := GameEconomy.new_save(cards)
	GameEconomy.sync_daily(save, cards)
	var currency := int(save.currency)
	var token := GameEconomy.add_card(save, "C14", by_id)
	_check(not bool(token.added) and int(token.dust) == 0 and not save.collection.has("C14") and int(save.currency) == currency, "C14 cannot enter the collection or auto-dismantle")
	GameEconomy.add_card(save, "C13", by_id)
	GameEconomy.add_card(save, "C13", by_id)
	var third := GameEconomy.add_card(save, "C13", by_id)
	_check(not bool(third.added) and int(third.dust) == 15, "a third C13 becomes 15G")
	save.shop = ["C14", "C13", "P01"]
	save.shop_bought = [false, false, false]
	var blocked := GameEconomy.buy_shop_card(save, 0, by_id)
	_check(not bool(blocked.ok) and not save.shop_bought[0], "the shop rejects C14")
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var token_rolled := false
	for i in 40:
		save.currency = 500
		var pack := GameEconomy.open_pack(save, i % 2 == 1, cards, by_id, rng)
		for outcome in pack.cards:
			if outcome.id == "C14": token_rolled = true
	_check(not token_rolled, "C14 never appears in card packs")
	var deck := GameEconomy.INITIAL_DECK.duplicate()
	deck[0] = "C14"
	_check(not BattleEngine.valid_deck(deck, by_id), "C14 cannot enter a deck")
	deck[0] = "C13"
	_check(BattleEngine.valid_deck(deck, by_id), "C13 can enter a deck")

func _check_werewolf() -> void:
	var b := _battle()
	_check(_play(b, "C13", 0, 0).ok, "C13 deploys for 3 mana")
	var wolf := b.get_unit("player", 0, 0)
	_check(wolf.id == "C13" and wolf.attack == 3 and wolf.hp == 3 and wolf.max_hp == 3, "C13 enters with 3 ATK / 3 HP")
	_check(wolf.isBeast and wolf.isWerewolf, "C13 keeps beast and werewolf tags on the board")
	_check(b.state.mana.player == 7, "C13 pays its 3-cost price")
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 17, "C13 deals its normal 3 damage outside the full moon")
	b.state.attacks_done.player = false
	b.set_full_moon(true)
	_check(b.is_full_moon() and bool(b.state.full_moon) and str(b.state.environment) in ["满月", "full_moon"], "full moon can be enabled on the battle")
	_check(b.effective_attack(wolf) == 5, "full moon gives C13 +2 ATK")
	b._attack_phase("player")
	_check(b.state.heroes.enemy == 12, "C13 deals 5 damage under the full moon")
	b.state.attacks_done.player = false
	b.set_full_moon(false)
	_check(b.effective_attack(wolf) == 3, "turning the full moon off removes the bonus")
	b.state.environment = "满月"
	_check(b.is_full_moon() and b.effective_attack(wolf) == 5, "localized full moon environment name is accepted")
	b.state.environment = ""
	b.state.full_moon = true
	_check(b.is_full_moon() and b.effective_attack(wolf) == 5, "full_moon state flag alone enables the bonus")
	b.state.full_moon = false
	var beast := b.summon_creature("player", "C05", 1)
	b.set_full_moon(true)
	_check(b.effective_attack(beast) == 2, "other beasts gain no full-moon attack bonus")

func _check_mcgonagall() -> void:
	var b := _battle()
	var old := b._new_unit("P01", 0, 0, "enemy")
	b.state.boards.enemy.append(old)
	old.hp = 8
	old.max_hp = 8
	b._equip(old, "I02")
	b._status(old, "burn", 2)
	b._shield(old, 2)
	var rear := b._new_unit("C05", 0, 1, "enemy")
	rear.hp = 2
	rear.max_hp = 2
	b.state.boards.enemy.append(rear)
	var other_col := b._new_unit("P04", 1, 0, "enemy")
	b.state.boards.enemy.append(other_col)
	b.state.discard.enemy.clear()
	b.state.grave.enemy.clear()
	var events: Array = []
	b.feedback.connect(func(kind, u, amount, info): events.append({"kind": kind, "unit": u, "amount": amount, "info": info}))
	var played := _play(b, "P07", 0, 0)
	_check(played.ok and b.get_unit("player", 0, 0).id == "P07", "P07 occupies her own slot normally")
	_check(b.state.mana.player == 6, "P07 pays 4 mana")
	var cat := b.get_unit("enemy", 0, 0)
	_check(cat.id == "C14" and cat.name == "猫" and cat.attack == 0, "P07 turns the front enemy into C14 with 0 ATK")
	_check(cat.hp == 4 and cat.max_hp == 4, "C14 HP is the original remaining HP capped at 4")
	_check(cat.isToken and cat.isSummon and not cat.isBeast and not cat.isWerewolf and not cat.isMagicalCreature, "the transformed cat is a plain temporary token")
	_check(cat.status.get("no_attack", 0) < 0 and cat.buffs.any(func(buff): return buff.name == "不能攻击"), "C14 cannot attack and shows the 不能攻击 icon")
	_check(old.equipped.is_empty(), "the old unit's equipment was detached")
	_check(b.state.grave.enemy.is_empty(), "transformation is not a death and creates no grave record")
	_check(b.state.discard.enemy.count("P01") == 1 and b.state.discard.enemy.count("I02") == 1, "original unit and its equipment enter the discard pile")
	_check(not "C14" in b.state.discard.enemy, "the new cat token does not enter the discard pile")
	_check(b.get_unit("enemy", 0, 1) == rear and rear.hp == 2, "the rear unit in the same column is untouched")
	_check(b.get_unit("enemy", 1, 0) == other_col and other_col.hp == other_col.max_hp, "a front unit in another column is untouched")
	_check(events.any(func(e): return e.kind == "transform" and is_same(e.unit, cat) and e.amount == 4), "P07 emits one transform feedback with the new HP")
	_check(not events.any(func(e): return e.kind == "death" and is_same(e.unit, old)), "transform emits no death event")
	# Even if a later buff adds attack, C14 must never strike.
	cat.attack = 5
	var cat_index := b._find_by_ref("enemy", cat)
	rear.attack = 0
	other_col.attack = 0
	b.state.attacks_done.enemy = false
	b._attack_phase("enemy")
	_check(b.state.heroes.player == 20, "permanent no_attack stops the cat even with added ATK")
	b.state.attacks_done.enemy = false
	b._begin_attacks("enemy")
	b._next_attack("enemy")
	b._end_attacks("enemy")
	_check(b.get_unit("enemy", 0, 0) == cat and cat.id == "C14" and cat.status.get("no_attack", 0) < 0, "cat status does not tick down and never reverts")
	_check(cat.buffs.any(func(buff): return buff.name == "不能攻击"), "permanent no_attack icon survives turn cleanup")
	# Lower HP is kept, and killing the cat leaves the physical card/equipment in discard.
	b._damage_unit("enemy", cat_index, 4)
	_check(b.get_unit("enemy", 0, 0).is_empty() and b.state.grave.enemy.is_empty(), "a dead cat just leaves the board")

	# If the front row is empty, P07 must not fall through to the rear unit.
	b = _battle()
	rear = b._new_unit("C06", 0, 1, "enemy")
	b.state.boards.enemy.append(rear)
	events.clear()
	b.feedback.connect(func(kind, u, amount, info): events.append({"kind": kind, "unit": u, "amount": amount, "info": info}))
	_check(_play(b, "P07", 0, 0).ok, "P07 plays into an empty front column")
	_check(b.get_unit("enemy", 0, 1) == rear and rear.id == "C06" and b.get_unit("enemy", 0, 0).is_empty(), "no transform when the enemy front row is empty")
	_check(not events.any(func(e): return e.kind == "transform"), "empty front row emits no transform feedback")
	_check(b.state.discard.enemy.is_empty() and b.state.grave.enemy.is_empty(), "empty front row leaves discard and grave unchanged")

	# Remaining HP under 4 is carried exactly.
	b = _battle()
	var hurt := b._new_unit("C13", 1, 0, "enemy")
	hurt.hp = 3
	b.state.boards.enemy.append(hurt)
	_check(_play(b, "P07", 1, 0).ok, "P07 transforms a damaged beast")
	cat = b.get_unit("enemy", 1, 0)
	_check(cat.id == "C14" and cat.hp == 3 and cat.max_hp == 3 and not cat.isBeast and not cat.isWerewolf, "C14 keeps remaining HP 3 and drops the old tags")
	_check(b.state.discard.enemy == ["C13"], "C13 goes to discard, not to the grave")

	# A Phoenix does not revive because transformation is explicitly not a death.
	b = _battle()
	var phoenix := b._new_unit("C12", 2, 0, "enemy")
	b.state.boards.enemy.append(phoenix)
	var phoenix_events: Array = []
	b.feedback.connect(func(kind, u, amount, info): phoenix_events.append(kind))
	_check(_play(b, "P07", 2, 0).ok, "P07 transforms a Phoenix token")
	_check(b.get_unit("enemy", 2, 0).id == "C14" and b.get_unit("enemy", 2, 1).is_empty(), "Phoenix does not revive after being transformed")
	_check(not bool(b.state.phoenix_used.enemy) and not "revive" in phoenix_events and not "death" in phoenix_events, "no Phoenix death trigger was consumed")

func _check_wolfsbane() -> void:
	var b := _battle()
	var front := b._new_unit("P01", 0, 0, "enemy")
	b.state.boards.enemy.append(front)
	b._equip(front, "I02") # 3 ATK after the broom, so half must round down to 1.
	var rear := b._new_unit("P02", 0, 1, "enemy")
	b.state.boards.enemy.append(rear)
	var other := b._new_unit("P03", 1, 0, "enemy")
	b.state.boards.enemy.append(other)
	var friendly := b._new_unit("P01", 2, 0, "player")
	b.state.boards.player.append(friendly)
	var buff_names: Array = []
	b.feedback.connect(func(kind, u, amount, info):
		if kind in ["buff", "refresh"] and info.has("name"): buff_names.append(info.name))
	_check(_play(b, "M04", 0).ok, "M04 casts for 3 mana")
	_check(front.attack == 1 and rear.attack == 0 and other.attack == 2, "M04 halves ATK with floor and only in the chosen column")
	_check(friendly.attack == 2, "M04 does not affect friendly units")
	_check(b.state.heroes.enemy == 20 and b.state.heroes.player == 20, "M04 has no wizard damage or debuff")
	var halved := b._get_buff(front, "atk_halved")
	_check(not halved.is_empty() and halved.name == "攻击减半" and int(halved.value) == 2, "normal target shows the 攻击减半 buff icon")
	_check(not b._get_buff(rear, "atk_halved").is_empty() and int(b._get_buff(rear, "atk_halved").value) == 1, "0 ATK target still records the halving delta")
	_check(not buff_names.is_empty() and "攻击减半" in buff_names, "M04 emits 攻击减半 buff feedback")
	_check(b._get_buff(b.heroes.enemy, "atk_halved").is_empty() and b._get_buff(b.heroes.player, "atk_halved").is_empty(), "wizard heroes receive no halving buff")
	b._end_attacks("player")
	_check(front.attack == 1 and rear.attack == 0 and not b._get_buff(front, "atk_halved").is_empty(), "the debuff lasts through the rest of this turn")
	b.state.attacks_done.enemy = false
	b._attack_phase("enemy")
	_check(b.state.heroes.player == 17, "halved attacks deal 1 + 0 + 2 damage this turn")
	_check(front.attack == 3 and rear.attack == 1 and b._get_buff(front, "atk_halved").is_empty(), "ATK returns to normal after the affected side's attack phase")
	b.state.attacks_done.enemy = false
	b._attack_phase("enemy")
	_check(b.state.heroes.player == 11, "next turn the restored attacks deal 3 + 1 + 2 damage")
	# Recasting on the same turn cannot stack a second halving or overwrite the restore value.
	b = _battle()
	front = b._new_unit("P01", 0, 0, "enemy")
	front.attack = 3
	b.state.boards.enemy.append(front)
	_check(_play(b, "M04", 0).ok, "first M04")
	_check(_play(b, "M04", 0).ok, "second M04")
	_check(front.attack == 1 and int(b._get_buff(front, "atk_halved").value) == 2, "two M04 casts do not quarter ATK")
	b._end_attacks("enemy")
	_check(front.attack == 3 and b._get_buff(front, "atk_halved").is_empty(), "repeated M04 restores the original 3 ATK once")

	# Beast OR werewolf becomes unable to attack for this turn.
	for id in ["C05", "C13"]:
		b = _battle()
		var beast := b._new_unit(id, 0, 0, "enemy")
		beast.attack = 4
		b.state.boards.enemy.append(beast)
		var normal := b._new_unit("P03", 1, 0, "enemy")
		b.state.boards.enemy.append(normal)
		buff_names.clear()
		b.feedback.connect(func(kind, u, amount, info):
			if kind in ["buff", "refresh"] and info.has("name"): buff_names.append(info.name))
		_check(_play(b, "M04", 0).ok, "M04 on " + id)
		_check(beast.attack == 4, id + " keeps its ATK instead of being halved")
		_check(beast.status.get("no_attack", 0) == 1 and b._get_buff(beast, "no_attack").get("name", "") == "不能攻击", id + " gets the 不能攻击 buff")
		_check(b._get_buff(beast, "atk_halved").is_empty() and "不能攻击" in buff_names, id + " shows only the no-attack icon")
		_check(not normal.status.has("no_attack") and normal.attack == 2, "non-beast in another column is unaffected")
		b.state.attacks_done.enemy = false
		b._attack_phase("enemy")
		_check(b.state.heroes.player == 18, id + " skips its attack; only the normal 2 ATK unit hits")
		_check(not beast.status.has("no_attack") and b._get_buff(beast, "no_attack").is_empty(), id + " can attack again after turn cleanup")
		b.state.attacks_done.enemy = false
		b._attack_phase("enemy")
		_check(b.state.heroes.player == 12, id + " attacks again next turn for 4 + 2")

func _check_transform_feedback() -> void:
	var b := _battle()
	var old := b._new_unit("P01", 0, 0, "enemy")
	b.state.boards.enemy.append(old)
	var fx = Feedback.new()
	root.add_child(fx)
	fx.setup(b)
	fx.set_process(false)
	fx.weak_device = false
	b.state.hands.player.append("P07")
	b.state.mana.player = 10
	var action := b.commit_card("player", 0, 0, 0)
	fx.play(action)
	_check(fx.transforms.size() == 1 and float(fx.transforms[0].ms) == 400.0, "P07 creates one 400 ms transform effect")
	_check(fx.Specs.TRANSFORM_MS == 400 and fx.Specs.TRANSFORM_FLASH_MS + fx.Specs.TRANSFORM_SHRINK_MS + fx.Specs.TRANSFORM_SETTLE_MS == 400, "transform phases add up to 400 ms")
	_check(str(fx.transforms[0].original_id) == "P01", "transform effect remembers the original unit")
	fx.advance(99)
	_check(fx.transforms.size() == 1, "transform is still flashing before 100 ms")
	fx.advance(1)
	_check(fx.transforms.size() == 1, "transform enters shrink at 100 ms")
	fx.advance(180)
	_check(fx.transforms.size() == 1, "transform enters landing at 280 ms")
	fx.advance(119)
	_check(fx.transforms.size() == 1, "transform is still present at 399 ms")
	fx.advance(1)
	_check(fx.transforms.is_empty() and fx.effects.is_empty(), "the transform effect ends at exactly 400 ms")
	fx.queue_free()
