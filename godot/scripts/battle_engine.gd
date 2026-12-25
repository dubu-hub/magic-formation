extends RefCounted
class_name BattleEngine

const Specs := preload("res://scripts/feedback_specs.gd")
const Rules := preload("res://scripts/game_rules.gd")
const TOKEN_PREFIX := "T:"
signal feedback(kind: String, unit: Dictionary, amount: int, detail: Dictionary)
var heroes := {}
var source := ""
var turn_phase := ""
var attackers: Array = []
var reserved := {"player": [], "enemy": []}
var ai_draw_states := {}

const DECK_SIZE := 15
const HAND_LIMIT := 8
const OPENING_HAND := {"player":4, "enemy":5}
const MAX_MANA := 10
const HERO_HP := 20
const UNFORGIVABLE_IDS := ["S13", "S14", "S15"]

var cards: Array = []
var by_id: Dictionary = {}
var state: Dictionary = {}
var rng := RandomNumberGenerator.new()
var trial: Dictionary = {}
var _active_damage_bonus := 0

static func valid_deck(deck: Array, lookup: Dictionary) -> bool:
	if deck.size() != DECK_SIZE: return false
	var copies := {}
	for id in deck:
		var card: Dictionary = lookup.get(id, {})
		if not GameEconomy.is_collectible(card): return false
		copies[card.name] = int(copies.get(card.name, 0)) + 1
		if copies[card.name] > 2 or copies[card.name] > int(card.get("deckLimit", 2)): return false
	return true

func setup(card_list: Array, player_deck: Array, seed_value: int = 0, options: Dictionary = {}) -> Dictionary:
	turn_phase = ""
	attackers.clear()
	ai_draw_states.clear()
	reserved = {"player": [], "enemy": []}
	heroes = {}
	_active_damage_bonus = 0
	trial = options.duplicate(true)
	trial["enabled"] = bool(options.get("trial", false))
	var trial_enabled := bool(trial.enabled)
	cards = card_list
	by_id = GameEconomy.card_map(cards)
	rng.randomize() if seed_value == 0 else null
	if seed_value != 0:
		rng.seed = seed_value
	var environment_name := str(options.get("environment", "" if not trial_enabled else "none"))
	if environment_name.is_empty():
		environment_name = Rules.ENVIRONMENTS[rng.randi_range(0, Rules.ENVIRONMENTS.size() - 1)]
	elif environment_name == "none" or not environment_name in Rules.ENVIRONMENTS:
		environment_name = ""
	var style_name := str(options.get("ai_style", "" if not trial_enabled else "none"))
	if style_name.is_empty():
		style_name = Rules.AI_STYLES[rng.randi_range(0, Rules.AI_STYLES.size() - 1)]
	elif style_name == "none" or not style_name in Rules.AI_STYLES:
		style_name = ""
	var academy_name := str(options.get("academy", ""))
	if not academy_name in Rules.ACADEMIES:
		academy_name = ""
	var pdeck := player_deck.filter(func(id): return GameEconomy.is_collectible(get_card(str(id))))
	if not valid_deck(pdeck, by_id):
		state = {}
		push_error("卡组必须包含 %d 张可组牌的卡，同名最多 2 张。" % DECK_SIZE)
		return state
	var edeck: Array = pdeck.duplicate()
	if trial_enabled and typeof(trial.get("enemy_deck", null)) == TYPE_ARRAY and trial.enemy_deck.size() > 0:
		edeck = []
		for enemy_id in trial.enemy_deck:
			if by_id.has(str(enemy_id)): edeck.append(str(enemy_id))
	elif not style_name.is_empty() and Rules.AI_DECKS.has(style_name):
		var styled_deck: Array = Rules.AI_DECKS[style_name].duplicate()
		if valid_deck(styled_deck, by_id):
			edeck = styled_deck
	var enemy_hp := HERO_HP
	if trial_enabled:
		enemy_hp = maxi(1, int(trial.get("enemy_hp", HERO_HP)))
	GameEconomy._shuffle_with_rng(pdeck, rng)
	GameEconomy._shuffle_with_rng(edeck, rng)
	state = {
		"turn": 1, "last_exhaustion": 0, "active": "player", "winner": "", "mana": {"player": 0, "enemy": 0},
		"mana_cap": {"player": MAX_MANA, "enemy": MAX_MANA}, "discard": {"player": [], "enemy": []},
		"delayed_free": {"player": false, "enemy": false},
		"heroes": {"player": HERO_HP, "enemy": enemy_hp},
		"hero_max": {"player": HERO_HP, "enemy": enemy_hp},
		"decks": {"player": pdeck, "enemy": edeck},
		"hands": {"player": [], "enemy": []}, "boards": {"player": [], "enemy": []},
		"locked": {"player": false, "enemy": false}, "grave": {"player": [], "enemy": []}, "last_spell": "", "free_next": {"player": false, "enemy": false},
		"partner_discount": {"player": false, "enemy": false}, "hand_discount": {"player": 0, "enemy": 0},
		"rewind_columns": {"player": [], "enemy": []}, "snapshots": {}, "fields": {"player": {}, "enemy": {}},
		"phoenix_used": {"player": false, "enemy": false},
		"attacks_done": {"player": false, "enemy": false},
		"trial": trial,
		"first_spell_used": {"player": false, "enemy": false},
		"first_potion_used": {"player": false, "enemy": false},
		"first_damage_used": {"player": false, "enemy": false},
		"environment": environment_name, "full_moon": environment_name == "满月",
		"academy": academy_name,
		"ai_style": style_name,
		"spells_played": {"player": 0, "enemy": 0},
		"chain_used": {"player": false, "enemy": false},
		"gryffindor_used": {"player": false, "enemy": false},
		"academy_discount_used": {"player": false, "enemy": false},
		"duel_damage_used": {"player": false, "enemy": false},
		"potion_room_used": {"player": false, "enemy": false},
		"global_fields": {"player": "", "enemy": ""},
		"i04_active": {"player": false, "enemy": false},
		"global_field_turn": {"player": -1, "enemy": -1},
		"revealed": false, "log": ["决斗开始！先手起手 4 张，后手起手 5 张。"],
		# Per-duel player feats. The Honor Room evaluates them once the duel ends.
		"honor_metrics": {"spells": 0, "creatures": 0, "potions": 0, "items": 0,
			"unforgivables": 0, "chain_triggers": 0, "polyjuice_cats": 0,
			"shields": 0, "partner_summons": 0}
	}
	for side in ["player", "enemy"]:
		heroes[side] = {"id":"hero", "side":side, "col":1, "row":1, "buffs":[], "status":{}}
		for i in OPENING_HAND[side]:
			_draw(side, false)
	var opening_notes: Array[String] = []
	if not environment_name.is_empty(): opening_notes.append("本局环境：%s。" % environment_name)
	if not academy_name.is_empty(): opening_notes.append("我方学院：%s。" % academy_name)
	if not style_name.is_empty(): opening_notes.append("对手流派：%s。" % style_name)
	if not opening_notes.is_empty(): _log(" ".join(opening_notes))
	_start_turn("player")
	return state

# Snapshot consumed by GameHonors.record_match() when the duel settles.
func honor_snapshot() -> Dictionary:
	return state.get("honor_metrics", {}).duplicate(true)

func _honor_add(key: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	if typeof(state.get("honor_metrics", null)) != TYPE_DICTIONARY:
		state["honor_metrics"] = {}
	var metrics: Dictionary = state["honor_metrics"]
	metrics[key] = int(metrics.get(key, 0)) + amount

func get_card(id: String) -> Dictionary:
	if by_id.has(id): return by_id[id]
	if not id.begins_with(TOKEN_PREFIX): return {}
	var parts := id.split(":")
	if parts.size() < 2 or not by_id.has(parts[1]): return {}
	var base: Dictionary = by_id[parts[1]]
	if str(base.get("type", "")) != "creature": return {}
	var token_card := base.duplicate(true)
	token_card["id"] = id
	token_card["baseId"] = str(parts[1])
	token_card["isToken"] = true
	token_card["collectible"] = false
	token_card["rarity"] = "token"
	if parts.size() >= 3 and str(parts[2]).is_valid_int():
		token_card["cost"] = maxi(0, int(parts[2]))
	by_id[id] = token_card
	return token_card

func token_id(base_id: String, cost_override: int = -1) -> String:
	var base: Dictionary = by_id.get(base_id, {})
	if base.is_empty() or str(base.get("type", "")) != "creature": return ""
	var cost := int(base.cost) if cost_override < 0 else cost_override
	var id := "%s%s:%d" % [TOKEN_PREFIX, base_id, cost]
	get_card(id)
	return id

func token_name_count(side: String, token_name: String) -> int:
	var count := 0
	for unit in get_units(side):
		if bool(unit.get("isToken", false)) and str(unit.get("name", "")) == token_name:
			count += 1
	return count

func _creature_pool(cost: int, side: String = "") -> Array:
	var pool: Array = []
	for entry in cards:
		if str(entry.get("type", "")) != "creature" or int(entry.cost) != cost: continue
		if not bool(entry.get("isMagicalCreature", false)): continue
		if not side.is_empty() and token_name_count(side, str(entry.name)) >= 2: continue
		pool.append(entry)
	return pool

func _random_creature_base(cost: int, side: String = "") -> String:
	var pool := _creature_pool(cost, side)
	if pool.is_empty(): return ""
	return str(pool[rng.randi_range(0, pool.size() - 1)].id)

# The environment is global and optional. Both a dedicated flag and an
# environment name are accepted so effects can be driven by data or by tests.
func set_environment(environment_name: String) -> void:
	var key := environment_name.strip_edges().to_lower()
	state["full_moon"] = key in ["full_moon", "full-moon", "fullmoon", "满月"]
	state["environment"] = "满月" if bool(state["full_moon"]) else environment_name

func set_full_moon(enabled: bool) -> void:
	state["full_moon"] = enabled
	state["environment"] = "满月" if enabled else ""

func is_full_moon() -> bool:
	if bool(state.get("full_moon", false)) or bool(state.get("fullMoon", false)):
		return true
	for key in ["environment", "weather", "moon", "active_environment"]:
		var value: Variant = state.get(key, "")
		if value is Dictionary:
			for field in ["id", "name", "key", "type"]:
				if _is_full_moon_name(str(value.get(field, ""))): return true
		elif _is_full_moon_name(str(value)):
			return true
	return false

func _is_full_moon_name(value: String) -> bool:
	return value.strip_edges().to_lower() in ["full_moon", "full-moon", "fullmoon", "满月"]

func effective_attack(unit: Dictionary) -> int:
	var value := int(unit.get("attack", 0)) + int(unit.get("status", {}).get("attack_buff", 0))
	if _unit_has_tag(unit, "isWerewolf") and _unit_card_id(unit) == "C13" and is_full_moon():
		value += 2
	return maxi(0, value)

func _unit_card_id(unit: Dictionary) -> String:
	var card_id := str(unit.get("baseId", ""))
	if card_id.is_empty(): card_id = str(unit.get("id", ""))
	if card_id.is_empty() or card_id == "TOKEN": card_id = str(unit.get("ability", ""))
	return card_id

func _unit_has_tag(unit: Dictionary, tag: String) -> bool:
	if bool(unit.get(tag, false)): return true
	return bool(get_card(_unit_card_id(unit)).get(tag, false))

func get_units(side: String) -> Array:
	return state.get("boards", {}).get(side, [])

func get_unit(side: String, col: int, row: int) -> Dictionary:
	for u in get_units(side):
		if int(u.col) == col and int(u.row) == row:
			return u
	return {}

func slot_free(side: String, col: int, row: int) -> bool:
	return side in state.boards and col in [0, 1, 2] and row in [0, 1] \
		and Vector2i(col,row) not in reserved[side] and not (col == 1 and row == 1) and get_unit(side, col, row).is_empty()

func summon_row(side: String, col: int) -> int:
	for row in [0, 1]:
		if slot_free(side, col, row): return row
	return -1

func is_summon(id: String) -> bool:
	return get_card(id).get("type") == "creature" or id in ["S12", "P09"] \
		or (id == "S10" and state.last_spell == "S12")

func _trial_active() -> bool:
	return bool(trial.get("enabled", false))

# Per-turn and per-card trial discounts. Applied after normal hand/partner discounts.
func _trial_cost_discount(side: String, card: Dictionary) -> int:
	if not _trial_active(): return 0
	var discount := 0
	var card_type := str(card.get("type", ""))
	if card_type == "spell" and not bool(state.first_spell_used[side]):
		discount += int(trial.get("first_spell_discount", 0))
	if card_type == "potion" and not bool(state.first_potion_used[side]):
		discount += int(trial.get("first_potion_discount", 0))
	if str(card.get("id", "")) == "M04":
		discount += int(trial.get("m04_discount", 0))
	return discount

func card_cost_breakdown(side: String, id: String) -> Dictionary:
	var card: Dictionary = get_card(id)
	var quote := {"cost": 0, "free": false, "hand": false, "partner": false,
		"academy": false, "potion_room": false, "full_moon": false}
	if card.is_empty(): return quote
	var cost := int(card.cost)
	if bool(state.free_next[side]):
		quote.free = true
		return quote
	if int(state.hand_discount[side]) > 0:
		quote.hand = true
		cost = maxi(0, cost - int(state.hand_discount[side]))
	if bool(state.partner_discount[side]) and str(card.type) == "character":
		quote.partner = true
		cost = maxi(0, cost - 1)
	cost = maxi(0, cost - _trial_cost_discount(side, card))
	if side == "player" and state.academy == "斯莱特林" \
			and not bool(state.academy_discount_used[side]) and Rules.is_control(card):
		quote.academy = true
		if cost > 0: cost = maxi(1, cost - 1)
	if side == "player" and state.academy == "拉文克劳" \
			and not bool(state.academy_discount_used[side]) and str(card.type) == "spell":
		quote.academy = true
		cost = maxi(0, cost - 1)
	if state.environment == "魔药课教室" and not bool(state.potion_room_used[side]) \
			and str(card.type) == "potion":
		quote.potion_room = true
		cost = maxi(0, cost - 1)
	if state.environment == "满月" and str(card.id) == "M04":
		quote.full_moon = true
		cost = maxi(0, cost - 1)
	quote.cost = cost
	return quote

# One source of truth for the hand cards, preview panel and affordability checks.
func card_cost(side: String, id: String) -> int:
	return int(card_cost_breakdown(side, id).cost)

func can_play(side: String, hand_index: int, col: int = -1, row: int = -1) -> Dictionary:
	if state.active != side or turn_phase not in ["", "ai"]:
		return {"ok":false, "reason":"请在己方出牌阶段行动。"}
	if state.locked[side]: return {"ok":false, "reason":"本回合不能再出牌"}
	if not state.winner.is_empty(): return {"ok":false, "reason":"决斗已结束"}
	var hand: Array = state.hands.get(side, [])
	if hand_index < 0 or hand_index >= hand.size():
		return {"ok": false, "reason": "这张牌已不在手牌中。"}
	var id := str(hand[hand_index])
	var card: Dictionary = get_card(id)
	if card.is_empty():
		return {"ok": false, "reason": "卡牌数据缺失。"}
	var quote := card_cost_breakdown(side, id)
	var cost := int(quote.cost)
	if int(state.mana[side]) < cost:
		return {"ok": false, "reason": "魔力不足，需要 %d 点。" % cost}
	if str(card.type) == "creature":
		if not slot_free(side, col, row):
			return {"ok": false, "reason": "请选择我方一个空位部署神奇动物。"}
		if bool(card.get("isToken", false)) and token_name_count(side, str(card.name)) >= 2:
			return {"ok": false, "reason": "同名临时衍生物最多 2 只。"}
	elif is_summon(id):
		if summon_row(side, col) < 0:
			return {"ok": false, "reason": "请选择有空位的我方列。"}
	elif card.type == "character" and not slot_free(side, col, row):
		return {"ok": false, "reason": "选择我方一个空位部署伙伴。"}
	if id == "S10" and str(state.last_spell).is_empty():
		return {"ok": false, "reason": "尚未施放过咒语，暂时无法闪回。"}
	var spell := str(state.last_spell) if id == "S10" else id
	if spell == "S15" and _companion(_other(side),col).is_empty():
		return {"ok":false, "reason":"请选择有敌方伙伴的一列。"}
	if spell in ["S13","S14"] and _first_enemy(side,col).is_empty():
		return {"ok":false, "reason":"请选择有敌方单位的一列。"}
	return {"ok": true, "id": id, "cost": cost, "quote": quote, "card": card, "effect":spell, "side":side, "col":col, "row":row}

func play_card(side: String, hand_index: int, col: int, row: int = 0) -> Dictionary:
	var action := commit_card(side,hand_index,col,row)
	if action.ok: resolve_action(action)
	return action

# Payment and targeting are committed immediately. Only the hit consumes a reserved slot.
func commit_card(side: String, hand_index: int, col: int, row: int = 0) -> Dictionary:
	var verdict := can_play(side, hand_index, col, row)
	if not bool(verdict.ok):
		return verdict
	var hand: Array = state.hands[side]
	var id := str(hand[hand_index])
	var card: Dictionary = get_card(id)
	var cost := int(verdict.cost)
	var quote: Dictionary = verdict.get("quote", {})
	state.mana[side] = int(state.mana[side]) - cost
	if bool(quote.get("free", false)):
		state.free_next[side] = false
		if bool(state.partner_discount[side]) and str(card.type) == "character":
			state.partner_discount[side] = false
			_discard(side,"I07")
	else:
		if bool(quote.get("hand", false)): state.hand_discount[side] = 0
		if bool(quote.get("partner", false)):
			state.partner_discount[side] = false
			_discard(side,"I07")
		if bool(quote.get("academy", false)):
			state.academy_discount_used[side] = true
		if bool(quote.get("potion_room", false)):
			state.potion_room_used[side] = true
	var trial_damage_bonus := 0
	if _trial_active():
		if str(card.type) == "spell":
			state.first_spell_used[side] = true
			if id in GameTrials.DAMAGE_SPELLS and not bool(state.first_damage_used[side]):
				trial_damage_bonus = int(trial.get("first_damage_bonus", 0))
				state.first_damage_used[side] = true
		elif str(card.type) == "potion":
			state.first_potion_used[side] = true
	verdict["trial_damage_bonus"] = trial_damage_bonus
	var rule_damage_bonus := 0
	if str(card.type) == "spell":
		state.spells_played[side] = int(state.spells_played[side]) + 1
		var damaging := Rules.deals_damage(str(verdict.effect))
		if damaging and state.environment == "决斗俱乐部" and not bool(state.duel_damage_used[side]):
			state.duel_damage_used[side] = true
			rule_damage_bonus += 1
			verdict["environment_bonus"] = true
		if damaging and int(state.spells_played[side]) == 2 and not bool(state.chain_used[side]):
			state.chain_used[side] = true
			verdict["spell_chain"] = true
			rule_damage_bonus += 1
			if side == "player":
				_honor_add("chain_triggers")
	verdict["rule_damage_bonus"] = rule_damage_bonus
	if side == "player":
		match str(card.type):
			"spell": _honor_add("spells")
			"potion": _honor_add("potions")
			"item": _honor_add("items")
		if id in UNFORGIVABLE_IDS:
			_honor_add("unforgivables")
	hand.remove_at(hand_index)
	if card.type == "spell" and id != "S10": state.last_spell = id
	if str(card.type) == "creature":
		reserved[side].append(Vector2i(col, row))
	elif verdict.effect == "S12":
		verdict.row = summon_row(side, col)
		reserved[side].append(Vector2i(col,verdict.row))
	if verdict.effect == "S15": state.locked[side] = true
	return verdict

func resolve_action(action: Dictionary) -> void:
	if action.get("done",false) or not state.winner.is_empty(): return
	action.done = true
	var side := str(action.side)
	var id := str(action.id)
	source = id
	_active_damage_bonus = int(action.get("trial_damage_bonus", 0)) + int(action.get("rule_damage_bonus", 0))
	if id == "attack":
		_hit_attack(action)
		_active_damage_bonus = 0
		_check_winner()
		return
	var col := int(action.col)
	var row := int(action.row)
	var card: Dictionary = action.card
	if card.type == "creature":
		reserved[side].erase(Vector2i(col,row))
	elif action.effect == "S12":
		reserved[side].erase(Vector2i(col,row))
	if card.type == "creature":
		summon_creature(side, id, col, row)
	elif id == "P09":
		# Both bodies share one physical character card until the last one leaves.
		var pair := {"in_play":false}
		for i in 2:
			var twin := _summon_token(side, col, "把戏坊烟花", 1, 2)
			if not twin.is_empty() and twin.hp > 0:
				twin.pair = pair
				pair.in_play = true
		if not pair.in_play: _discard(side,id)
	elif card.type == "character":
		var unit := _new_unit(id, col, row, side)
		state.boards[side].append(unit)
		_log("%s部署了%s。" % [_side_name(side), str(card.name)])
		_on_character_enter(side, unit)
		_trigger_trap(side, unit)
	else:
		# Only the actual card leaves the hand. A copied spell never creates a second card.
		var retained := _apply_card_effect(side, action.effect, col)
		if not retained: _discard(side,id)
		_log("%s施放了%s。" % [_side_name(side), str(card.name)])
		if bool(action.get("spell_chain", false)):
			_event("spell_chain", heroes[side], 0, {"text": "咒语连锁！"})
	_active_damage_bonus = 0
	_check_winner()

func begin_turn_end() -> bool:
	if state.winner != "" or state.active != "player" or turn_phase != "": return false
	turn_phase = "player_attack"
	return true

# The synchronous simulator and the live board drive this same action iterator.
func next_turn_action() -> Dictionary:
	while turn_phase != "" and state.winner == "":
		match turn_phase:
			"player_attack", "enemy_attack":
				var side := str(state.active)
				if not state.attacks_done[side]: _begin_attacks(side)
				var strike := _next_attack(side)
				if not strike.is_empty(): return strike
				_end_attacks(side)
				if side == "player":
					_start_turn("enemy")
					turn_phase = "ai"
				else:
					state.turn += 1
					_start_turn("player")
					turn_phase = ""
			"ai":
				var play := _ai_choice()
				if not play.is_empty(): return play
				turn_phase = "enemy_attack"
	return {}

func finish_player_turn() -> Dictionary:
	if not begin_turn_end(): return {"ok":false, "reason":"当前不能结束回合。"}
	while true:
		var action := next_turn_action()
		if action.is_empty(): break
		resolve_action(action)
	return {"ok":true, "winner":state.winner}

func _new_unit(id: String, col: int, row: int, side: String, token_name: String = "") -> Dictionary:
	var c: Dictionary = get_card(id)
	var token := id == "TOKEN" or bool(c.get("isToken", false))
	var base_id := str(c.get("baseId", id))
	var unit_type := str(c.get("type", "summon"))
	var magical := bool(c.get("isMagicalCreature", false))
	var hp: int = maxi(1, int(c.get("health", 2)))
	if side == "player" and state.get("academy", "") == "赫奇帕奇" and (magical or unit_type == "summon"):
		hp += 1
	if state.get("environment", "") == "禁林" and magical:
		hp += 1
	var name := token_name if not token_name.is_empty() else str(c.get("name", "召唤物"))
	var ability := base_id if base_id != "TOKEN" and by_id.has(base_id) else "TOKEN"
	return {"id": id, "baseId": base_id, "name": name, "side": side, "buffs":[], "col": col, "row": row, "attack": int(c.get("attack", 1)),
		"type": unit_type, "isToken": token, "isSummon": token,
		"isMagicalCreature": magical,
		"isBeast": bool(c.get("isBeast", false)), "isWerewolf": bool(c.get("isWerewolf", false)),
		"taunt": base_id in ["C03", "C11"],
		"hp": hp, "max_hp": hp, "shield": 0, "ability": ability, "status": {}, "equipped": [], "moved": false}

func _on_character_enter(side: String, unit: Dictionary) -> void:
	var col := int(unit.col)
	match str(unit.ability):
		"P02":
			var ally := get_unit(side, col, 0)
			if not ally.is_empty(): _shield(ally, 1)
		"P05":
			var pool := cards.filter(func(c): return str(c.type) == "creature" \
				and int(c.cost) >= 1 and int(c.cost) <= 2 and bool(c.get("isMagicalCreature", false)))
			if not pool.is_empty():
				var chosen: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
				var token := token_id(str(chosen.id), maxi(0, int(chosen.cost) - 1))
				if _add_to_hand(side, token):
					_log("%s获得了%s（费用 -1）。" % [_side_name(side), chosen.name])
		"P07":
			# Only the front row is eligible. An empty front leaves the rear alone
			# and lets McGonagall resolve as an ordinary partner deployment.
			var enemy := get_unit(_other(side), col, 0)
			if not enemy.is_empty():
				_transform_enemy_front(side, enemy)
		"P08":
			for ally in _allies_in_col(side, col):
				if ally.get("isMagicalCreature", false): _gain_hp(ally, 2)
			if slot_free(side, col, 1):
				var summoned: Dictionary = _summon_random_creature(side, 1, col, 1)
				if side == "player" and not summoned.is_empty():
					_honor_add("partner_summons")
		"P13":
			var summoned_count := _summon_newt_pair(side, col)
			if side == "player":
				_honor_add("partner_summons", summoned_count)
		"P10":
			for ally in get_units(side):
				if int(ally.col) == col: _heal(ally,2)
			_status(unit,"regen",1)
			unit.status.regen_after = state.turn
		"P11":
			_damage_column(side, col, 2, true)
			for enemy in get_units(_other(side)):
				if int(enemy.col) == col: _status(enemy,"slow",1)
		"P12":
			for next_col in [col - 1, col + 1]:
				if next_col >= 0 and next_col <= 2 and slot_free(side, next_col, int(unit.row)):
					unit.col = next_col
					break

func _transform_enemy_front(side: String, target: Dictionary) -> Dictionary:
	var other := _other(side)
	var index := _find_by_ref(other, target)
	if index < 0: return {}
	var cat_hp := mini(maxi(0, int(target.get("hp", 0))), 4)
	if cat_hp <= 0: return {}
	var original_id := str(target.get("id", ""))
	var original_name := str(target.get("name", ""))
	var cat := _new_unit("C14", int(target.col), 0, other)
	cat.hp = cat_hp
	cat.max_hp = cat_hp
	# Replace in place so the tabby lands in the original slot without ever
	# passing through the discard/death path or triggering a field trap again.
	state.boards[other][index] = cat
	_permanent_status(cat, "no_attack")
	_release_unit_card(other, target)
	_event("transform", cat, cat_hp, {
		"original": target, "original_id": original_id, "original_name": original_name,
		"duration": Specs.TRANSFORM_MS, "col": int(cat.col), "row": 0
	})
	_log("米勒娃·麦格将%s变形为虎斑猫（生命 %d）。" % [original_name, cat_hp])
	if side == "player":
		_honor_add("polyjuice_cats")
	return cat

func _trigger_trap(side: String, unit: Dictionary) -> void:
	var other := _other(side)
	if state.fields[other].get(unit.col) == "I09":
		var idx := _find_unit(side, int(unit.col), int(unit.row))
		if idx >= 0: _damage_unit(side, idx, 1)

# Return true only while the physical card occupies an equipment, field or delayed slot.
func _apply_card_effect(side: String, id: String, col: int) -> bool:
	var other := _other(side)
	var first_enemy := _first_enemy(side, col)
	var first_ally := _first_ally(side, col)
	var all_enemy := _enemies_in_col(side, col)
	var all_ally := _allies_in_col(side, col)
	source = id
	if id.begins_with("S"):
		for e in all_enemy.duplicate():
			if e.status.has("spell_immune"):
				all_enemy.erase(e)
				if id in ["S03","S04","S07"] or (id in ["S01","S02","S05","S13","S14"] and is_same(e,first_enemy)): _event("immune",e)
		if not first_enemy.is_empty() and first_enemy.status.has("spell_immune"): first_enemy = {}
	if id in ["S13","S14","S15"]:
		var backlash := 1
		if side == "player" and _trial_active():
			backlash = maxi(0, 1 + int(trial.get("curse_backlash_bonus", 0)))
		if backlash > 0:
			_damage_hero(side,backlash,"curse")
			_log("黑魔法反噬：%s方巫师 -%d HP" % [_side_name(side),backlash])
		else:
			_log("黑魔法反噬被学院被动抵消。")
	match id:
		"S01":
			if not first_enemy.is_empty():
				if int(first_enemy.get("shield", 0)) > 0:
					_event("loss",first_enemy,first_enemy.shield)
					first_enemy.shield = 0
					_remove(first_enemy,"shield")
				_remove(first_enemy,"atk_up")
				first_enemy.status["attack_buff"] = 0
				_damage_unit(other, _find_by_ref(other, first_enemy), 3 + _active_damage_bonus)
			else: _log("这一列没有敌方前排。")
		"S02":
			if not first_enemy.is_empty():
				var idx := _find_by_ref(other, first_enemy)
				_damage_unit(other, idx, 2 + _active_damage_bonus)
				idx = _find_by_ref(other, first_enemy)
				if idx >= 0:
					var rear := get_unit(other,col,1)
					if first_enemy.row == 0 and not first_enemy.status.has("slow") and not first_enemy.status.has("root"):
						if slot_free(other,col,1): first_enemy.row = 1
						elif not rear.is_empty():
							_status(first_enemy,"stun",1)
							_status(rear,"stun",1)
		"S03":
			for e in all_enemy:
				var idx := _find_by_ref(other, e)
				_damage_unit(other, idx, 2 + _active_damage_bonus)
				idx = _find_by_ref(other, e)
				if idx >= 0: _status(e,"burn",2)
		"S04":
			for e in all_enemy:
				var idx := _find_by_ref(other, e); _damage_unit(other, idx, 1 + _active_damage_bonus)
				idx = _find_by_ref(other, e)
				if idx >= 0: _status(e,"slow",1)
		"S05":
			if not first_enemy.is_empty(): _status(first_enemy,"root",1)
		"S06":
			for a in all_ally: _shield(a,2)
		"S07":
			var damage := 3 + _spell_bonus(side,col) + _active_damage_bonus
			for target in all_enemy:
				_damage_unit(other,_find_by_ref(other,target),damage)
			if col == 1 or _enemies_in_col(side,col).is_empty() and all_enemy.is_empty(): _damage_hero(other,damage,"spell")
		"S08":
			_draw(side)
			if not all_ally.is_empty(): _draw(side)
		"S09":
			state.hand_discount[side] = 1
			_log("你手中下一张牌本回合费用 -1。")
		"S10":
			var previous := str(state.last_spell)
			if not previous.is_empty(): _apply_card_effect(side, previous, col)
		"S11":
			_damage_column(side, col, 2 + _spell_bonus(side, col) + _active_damage_bonus, true, true)
			for adjacent in [col - 1, col + 1]:
				if adjacent >= 0 and adjacent <= 2:
					_damage_column(side, adjacent, 1 + _spell_bonus(side, adjacent) + _active_damage_bonus, true, true)
		"S12":
			var guardian := _summon_token(side, col, "守护神", 2, 4)
			if not guardian.is_empty() and guardian.hp > 0:
				_status(guardian,"guardian",2)
				_sync_guardian(side)
		"S13":
			if not first_enemy.is_empty(): _status(first_enemy,"confuse",1)
		"S14":
			if not first_enemy.is_empty():
				_damage_unit(other,_find_by_ref(other,first_enemy),2 + _active_damage_bonus)
				if first_enemy.hp > 0: _status(first_enemy,"no_attack",1)
		"S15":
			var victim := _companion(other,col)
			if victim.get("status",{}).has("spell_immune"): _event("immune",victim)
			elif not victim.is_empty():
				_damage_unit(other,_find_by_ref(other,victim),int(victim.hp)+int(victim.shield))
		"M01":
			if state.delayed_free[side]: _discard(side,id)
			state.delayed_free[side] = true
			_buff(heroes[side],"delayed",1)
			return true
		"M02":
			if not first_ally.is_empty(): _status(first_ally,"disguise",1)
		"M03":
			for a in all_ally:
				_gain_hp(a,3)
				_status(a,"no_attack",1)
		"M04":
			for e in all_enemy:
				if _unit_has_tag(e, "isBeast") or _unit_has_tag(e, "isWerewolf"):
					_status(e, "no_attack", 1)
				else:
					var badge := _get_buff(e, "atk_halved")
					if not badge.is_empty():
						_buff(e, "atk_halved", 1, int(badge.value))
					else:
						var reduced := floori(float(e.attack) * .5)
						var loss := int(e.attack) - reduced
						e.attack = reduced
						_buff(e, "atk_halved", 1, loss)
		"M05":
			for a in all_ally:
				_heal(a,3)
				_status(a,"regen",2)
				a.status.regen_after = state.turn
		"M06":
			if not first_ally.is_empty():
				first_ally.status.erase("regen_after")
				_status(first_ally,"regen",2)
		"M07":
			var dead: Array = state.grave[side]
			var row := summon_row(side, col)
			var index := dead.rfind_custom(func(u): return str(u.get("type", "")) in ["character", "creature"])
			if index >= 0 and row >= 0:
				var revived := _reclaim_character(side,index)
				revived.col = col; revived.row = row; revived.hp = mini(2, int(revived.max_hp)); revived.status = {}
				revived.buffs = []
				revived.shield = 0
				state.boards[side].append(revived)
				_event("revive",revived,revived.hp)
			else: _log("没有可复活的角色卡或神奇动物，或该列已满。")
		"M08":
			state.revealed = true
			var names: Array[String] = []
			for enemy_card in state.hands[other].slice(0, 2): names.append(str(get_card(str(enemy_card)).name))
			_log("吐真剂揭示敌方手牌：%s。" % ("、".join(names) if not names.is_empty() else "（空）"))
		"M09":
			# One potion can have two pending targets, and can only be discarded once.
			var boost := {"remaining":all_ally.size()}
			for a in all_ally:
				if not a.has("pending_boosts"): a.pending_boosts = []
				a.pending_boosts.append(boost)
				a.status["attack_buff"] = int(a.status.get("attack_buff",0))+2
				_buff(a,"atk_up",1,2)
				_status(a,"no_attack_next",1)
			return not all_ally.is_empty()
		"M10":
			if not first_enemy.is_empty():
				var idx := _find_by_ref(other, first_enemy); _damage_unit(other, idx, 1)
				idx = _find_by_ref(other, first_enemy)
				if idx >= 0: first_enemy.status["miss"] = 50
		"M11":
			if not first_enemy.is_empty(): _status(first_enemy,"confuse",1)
		"M12":
			for e in all_enemy: _status(e,"sleep",1)
		"I01","I02","I05","I06":
			if not first_ally.is_empty():
				_equip(first_ally,id)
				return true
		"I03":
			if col in state.rewind_columns[side]: _discard(side,id)
			else: state.rewind_columns[side].append(col)
			return true
		"I04":
			if bool(state.get("i04_active", {}).get(side, false)):
				_discard(side,id)
				return true
			state.i04_active[side] = true
			_log("%s展开了活点地图：本回合显示敌方单位的当前攻击目标。" % _side_name(side))
			return true
		"I07":
			if state.partner_discount[side]: _discard(side,id)
			state.partner_discount[side] = true
			return true
		"I08":
			if not first_enemy.is_empty():
				var damage := 2 if not bool(first_enemy.get("moved", false)) else 1
				_damage_unit(other, _find_by_ref(other, first_enemy), damage)
		"I09","I12":
			var fields: Dictionary = state.fields[side]
			if fields.has(col): _discard(side,fields[col])
			fields[col] = id
			return true
		"I13":
			var old_field := str(state.global_fields[side])
			if not old_field.is_empty(): _discard(side, old_field)
			state.global_fields[side] = id
			_log("%s展开了神奇动物皮箱，每回合都会迎来一只神奇动物。" % _side_name(side))
			return true
		"I10":
			if not first_ally.is_empty():
				if slot_free(side, col, 1) and not first_ally.status.has("slow") and not first_ally.status.has("root"): first_ally.row = 1
				_shield(first_ally,1)
		"I11":
			var has_potion := false
			for hand_id in state.hands[side]:
				if str(get_card(str(hand_id)).type) == "potion": has_potion = true; break
			_draw(side)
			if has_potion: _draw(side)
	return false

func _equip(unit: Dictionary, id: String) -> void:
	_unequip(unit)
	unit.equipped.append(id)
	_buff(unit,"equipment")
	match id:
		"I01": unit.status.move = true
		"I02":
			unit.attack += 1
			unit.status.broom_max_loss = mini(1,unit.max_hp-1)
			unit.status.broom_loss = mini(1,unit.hp-1)
			unit.max_hp -= unit.status.broom_max_loss
			unit.hp -= unit.status.broom_loss
			if unit.status.broom_loss > 0: _event("damage",unit,1)
		"I05": _status(unit,"spell_immune",2)
		"I06": unit.status.elder_wand = true

func _unequip(unit: Dictionary) -> void:
	if unit.equipped.is_empty(): return
	var id: String = unit.equipped.pop_back()
	match id:
		"I01": unit.status.erase("move")
		"I02":
			unit.attack -= 1
			unit.max_hp += int(unit.status.get("broom_max_loss",0))
			if unit.hp > 0: unit.hp = mini(unit.max_hp,unit.hp+int(unit.status.get("broom_loss",0)))
			unit.status.erase("broom_max_loss")
			unit.status.erase("broom_loss")
		"I05":
			unit.status.erase("spell_immune")
			_remove(unit,"untargetable_spell")
		"I06":
			unit.status.erase("elder_wand")
			unit.status.erase("used_wand")
	_remove(unit,"equipment")
	_discard(unit.side,id)

func _spell_bonus(side: String, col: int) -> int:
	var bonus := 0
	for u in get_units(side):
		if int(u.col) == col and str(u.ability) == "P01": bonus += 0
		if int(u.col) == col and bool(u.status.get("elder_wand", false)):
			if not bool(u.status.get("used_wand", false)):
				bonus += 2; u.status["used_wand"] = true
	for e in get_units(_other(side)):
		if int(e.col) == col and str(e.ability) == "P06": bonus += 1
	return bonus

func _gain_hp(unit: Dictionary, amount: int) -> void:
	unit.hp += amount
	unit.max_hp += amount
	_event("heal",unit,amount)

# Effect summons never spend mana, consume hand cards or use discounts.
func summon_creature(side: String, id: String, col: int, row: int = -1) -> Dictionary:
	var card := get_card(id)
	if card.is_empty() or str(card.get("type", "")) != "creature": return {}
	if bool(card.get("isToken", false)) and token_name_count(side, str(card.name)) >= 2: return {}
	var target_row := row
	if target_row < 0: target_row = summon_row(side, col)
	if target_row < 0 or not slot_free(side, col, target_row): return {}
	var unit := _new_unit(id, col, target_row, side)
	if side == "player" and unit.isMagicalCreature and _trial_active():
		var bonus := int(trial.get("creature_hp_bonus", 0))
		if bonus > 0:
			unit.hp += bonus
			unit.max_hp += bonus
	for ally in _allies_in_col(side, col):
		if ally.get("type") == "character" and str(unit.ability) in ["C02", "C10"]:
			_gain_hp(unit, 1)
		if ally.ability == "P08" and unit.isMagicalCreature:
			_gain_hp(unit, 2)
	var placed: Dictionary = _place_summon(side, unit)
	if side == "player" and str(unit.get("type", "")) == "creature":
		_honor_add("creatures")
	return placed

func _summon_random_creature(side: String, cost: int, col: int, row: int = -1) -> Dictionary:
	var base_id := _random_creature_base(cost, side)
	if base_id.is_empty(): return {}
	return summon_creature(side, token_id(base_id), col, row)

func _summon_newt_pair(side: String, col: int) -> int:
	var adjacent: Array = []
	for next_col in [col - 1, col + 1]:
		if next_col >= 0 and next_col <= 2: adjacent.append(next_col)
	var placed_count := 0
	for attempt in 2:
		var placed := false
		for target_col in adjacent:
			if slot_free(side, target_col, 0) \
					and not _summon_random_creature(side, 2, target_col, 0).is_empty():
				placed = true
				placed_count += 1
				break
		if not placed:
			for target_col in adjacent:
				if slot_free(side, target_col, 1) \
						and not _summon_random_creature(side, 2, target_col, 1).is_empty():
					placed = true
					placed_count += 1
					break
		if not placed: break
	return placed_count

func _summon_token(side: String, col: int, title: String, attack: int, hp: int) -> Dictionary:
	if token_name_count(side, title) >= 2: return {}
	var row := summon_row(side, col)
	if row < 0: return {}
	var unit := _new_unit("TOKEN", col, row, side, title)
	var summon_hp := hp
	if side == "player" and state.get("academy", "") == "赫奇帕奇":
		summon_hp += 1
	unit.attack = attack
	unit.hp = summon_hp
	unit.max_hp = summon_hp
	return _place_summon(side, unit)

func _place_summon(side: String, unit: Dictionary) -> Dictionary:
	state.boards[side].append(unit)
	if unit.taunt: _buff(unit,"taunt")
	if unit.isMagicalCreature: _buff(unit,"magical_creature")
	_log("%s召唤了%s。" % [_side_name(side), unit.name])
	_trigger_trap(side, unit)
	return unit

func _mana_after_gain(side: String, amount: int) -> int:
	return mini(int(state.mana_cap[side]), int(state.mana[side]) + amount)

# The board preview and the real turn start use the same carry and recovery rules.
func mana_for_turn(side: String, turn: int) -> int:
	return _mana_after_gain(side, mini(MAX_MANA, turn + 1))

static func natural_draws(turn: int) -> int:
	return 2 if turn >= 6 else 1

func _exhaust_magic() -> void:
	if state.turn < 12 or state.last_exhaustion == state.turn: return
	state.last_exhaustion = state.turn
	var amount := 2 if state.turn >= 16 else 1
	# Set both life totals before checking victory. This is independent of combat triggers.
	for side in ["player","enemy"]:
		state.heroes[side] = maxi(0,int(state.heroes[side])-amount)
	var text := "魔法枯竭：巫师 -%d HP" % amount
	_log(text)
	for side in ["player","enemy"]:
		_event("exhaustion",heroes[side],amount,{"text":text})
	_check_winner()

func _start_turn(side: String) -> void:
	if state.winner != "": return
	state.active = side
	state.first_spell_used[side] = false
	state.first_potion_used[side] = false
	state.first_damage_used[side] = false
	state.spells_played[side] = 0
	state.chain_used[side] = false
	state.gryffindor_used[side] = false
	state.academy_discount_used[side] = false
	state.duel_damage_used[side] = false
	state.potion_room_used[side] = false
	state.attacks_done[side] = false
	state.locked[side] = false
	state.last_spell = ""
	state.revealed = false
	# The player opens the numbered round. The AI's action shares the same round.
	if side == "player":
		_exhaust_magic()
		if state.winner != "": return
	else:
		ai_draw_states.clear()
	for i in natural_draws(state.turn): _draw(side, false)
	var carried := int(state.mana[side])
	state.mana[side] = mana_for_turn(side, state.turn)
	for unit in get_units(side): unit.status.erase("used_wand")
	_snapshot(side)
	_log("第 %d 回合 · %s结转 %d 点魔力，恢复 %d 点，现有 %d 点。" % [
		state.turn, _side_name(side), carried, state.mana[side] - carried, state.mana[side]])
	_trigger_global_field(side)

func _trigger_global_field(side: String) -> void:
	if str(state.get("global_fields", {}).get(side, "")) != "I13": return
	if int(state.get("global_field_turn", {}).get(side, -1)) == int(state.turn): return
	state.global_field_turn[side] = int(state.turn)
	var base_id := _random_creature_base(1)
	if base_id.is_empty(): return
	var id := token_id(base_id)
	var added := _add_to_hand(side, id)
	_log("%s的神奇动物皮箱带来了%s，%s。" % [
		_side_name(side), get_card(id).name, "已加入手牌" if added else "手牌已满，进入弃牌堆"])

func _resolve_delayed(side: String) -> void:
	_restore_rewind(side)
	if state.delayed_free[side]:
		state.delayed_free[side] = false
		state.free_next[side] = true
		_remove(heroes[side],"delayed")
		_discard(side,"M01")
		_log("%s的福灵剂生效，下一张牌免费。" % _side_name(side))
	for unit in get_units(side):
		if unit.status.has("no_attack_next"):
			_tick(unit,"no_attack_next")
			_status(unit,"no_attack",1)
			_finish_boosts(unit)

func _finish_boosts(unit: Dictionary) -> void:
	for boost in unit.get("pending_boosts",[]):
		boost.remaining -= 1
		if boost.remaining == 0: _discard(unit.side,"M09")
	unit.erase("pending_boosts")

# Ongoing effects resolve after this side's attacks and delayed actions.
func _resolve_ongoing(side: String) -> void:
	for i in range(get_units(side).size()-1,-1,-1):
		var unit: Dictionary = state.boards[side][i]
		var status: Dictionary = unit.status
		if int(status.get("burn",0)) > 0:
			_tick(unit,"burn")
			_damage_unit(side,i,1,"burn")
			# A revived Phoenix gets a clean status dictionary in a different slot.
			if unit.hp <= 0 or not is_same(status,unit.status): continue
		if int(status.get("regen",0)) > 0 and status.get("regen_after",-1) != state.turn:
			_heal(unit,1)
			_tick(unit,"regen")
			status.erase("regen_after")
		if unit.ability == "P04" and get_unit(side,unit.col,0).is_empty():
			_gain_hp(unit,1)
			if not unit.taunt: _buff(unit,"taunt")
			unit.taunt = true
		if unit.ability == "C06":
			if not unit.get("hurt",false): _gain_hp(unit,1)
			unit.hurt = false

# A defensive turn lasts through the opposing attack, including the turn of casting.
func _expire_defenses(side: String) -> void:
	for i in range(get_units(side).size()-1,-1,-1):
		var unit: Dictionary = state.boards[side][i]
		if unit.status.has("guardian"):
			_tick(unit,"guardian")
			if not unit.status.has("guardian"):
				_event("death",unit)
				state.boards[side].remove_at(i)
				_release_unit_card(side,unit)
				_log("守护神消散了。")
				continue
		if unit.shield > 0:
			unit.shield = 0
			_remove(unit,"shield")
		for key in ["disguise","spell_immune"]: _tick(unit,key)
		if "I05" in unit.equipped and not unit.status.has("spell_immune"): _unequip(unit)
	_sync_guardian(side)

func _snapshot(side: String) -> void:
	# Keep the actual unit reference so rewind never clones a discarded or replaced card.
	var board := []
	for unit in get_units(side):
		board.append({"unit":unit, "col":unit.col, "row":unit.row, "hp":unit.hp})
	state.snapshots[side] = {"board":board, "hero":int(state.heroes[side])}

# Ordinary attacks cannot pick a back-row unit. Taunt forces interception;
# ignoring it restores normal targeting rather than granting penetration.
func _attack_target(side: String, unit: Dictionary) -> Dictionary:
	var other := _other(side)
	var front := get_unit(other, unit.col, 0)
	if unit.ability != "C07":
		if front.get("taunt", false): return front
		var back := get_unit(other, unit.col, 1)
		if back.get("taunt", false): return back
	return {} if unit.ability == "P03" else front

# I04 only exposes the live attack target while the player can still change the board.
# It deliberately mirrors the existing attack target calculation and never mutates it.
func i04_is_visible() -> bool:
	return bool(state.get("i04_active", {}).get("player", false)) \
		and str(state.get("active", "")) == "player" \
		and turn_phase.is_empty()

func _i04_unit_can_attack(unit: Dictionary) -> bool:
	var status: Dictionary = unit.get("status", {})
	for key in ["root", "sleep", "stun", "no_attack"]:
		if status.has(key): return false
	return effective_attack(unit) > 0

func i04_target_marker(unit: Dictionary) -> Dictionary:
	var col := int(unit.get("col", -1))
	if unit.is_empty() or not _i04_unit_can_attack(unit):
		return {"kind": "blocked", "col": col}
	var target := _attack_target("enemy", unit)
	# Confusion is the one status that changes the real attack target after the
	# normal column lookup. It cannot be represented as a player-facing sword or
	# wizard marker, so use the neutral blocked mark without changing combat.
	var status: Dictionary = unit.get("status", {})
	if status.has("confuse"):
		target = _first_ally("enemy", col, unit)
		if target.is_empty(): target = unit
	if target.is_empty():
		return {"kind": "wizard", "col": 1}
	if str(target.get("side", "")) == "player":
		if str(target.get("id", "")) == "hero":
			return {"kind": "wizard", "col": 1}
		return {"kind": "sword", "col": int(target.get("col", col))}
	return {"kind": "blocked", "col": col}

func i04_attack_target_markers() -> Array:
	if not i04_is_visible(): return []
	var result: Array = []
	for unit in get_units("enemy"):
		var marker := i04_target_marker(unit)
		marker["unit"] = unit
		result.append(marker)
	return result

func _attack_phase(side: String) -> void:
	if state.attacks_done[side]: return
	_begin_attacks(side)
	while state.winner == "":
		var action := _next_attack(side)
		if action.is_empty(): break
		resolve_action(action)
	if state.winner == "": _end_attacks(side)

func _begin_attacks(side: String) -> void:
	state.attacks_done[side] = true
	attackers = state.boards[side].duplicate()

func _next_attack(side: String) -> Dictionary:
	while not attackers.is_empty():
		var unit: Dictionary = attackers.pop_front()
		if _find_by_ref(side,unit) < 0: continue
		var status: Dictionary = unit.status
		if status.has("stun") or status.has("sleep") or status.has("root") or status.has("no_attack"): continue
		var miss := int(status.get("miss",0))
		if state.fields[_other(side)].get(unit.col) == "I12": miss = maxi(miss,30)
		if miss > 0 and rng.randf() < float(miss)/100:
			_log("%s的攻击落空。" % unit.name)
			status.erase("miss")
			continue
		var damage := effective_attack(unit)
		if bool(status.get("elder_wand",false)):
			damage += int(status.get("wand_strike_bonus",0))
			status.wand_strike_bonus = 0
		if damage <= 0: continue
		var target := _attack_target(side,unit)
		if status.has("confuse"):
			target = _first_ally(side,unit.col,unit)
			if target.is_empty(): target = unit
		elif target.is_empty():
			target = heroes[_other(side)]
			if unit.ability == "C09":
				damage += 1
				if _trial_active(): damage += int(trial.get("thestral_hero_bonus", 0))
				if state.environment == "满月": damage += 1
		if side == "player" and state.academy == "格兰芬多" and not bool(state.gryffindor_used[side]):
			damage += 1
			state.gryffindor_used[side] = true
			_log("格兰芬多：本回合第一次单位攻击伤害 +1。")
		return {"id":"attack", "effect":"attack", "side":side, "col":unit.col, "unit":unit, "target":target, "damage":damage}
	return {}

func _hit_attack(action: Dictionary) -> void:
	var target: Dictionary = action.target
	var unit: Dictionary = action.unit
	if target.id == "hero": _damage_hero(target.side,action.damage)
	else: _damage_unit(target.side,_find_by_ref(target.side,target),action.damage)
	if unit.ability == "C08":
		for adjacent in [unit.col - 1, unit.col + 1]:
			if adjacent in [0, 1, 2]: _damage_column(action.side,adjacent,1,true)
	_log("%s的%s造成 %d 点攻击。" % [_side_name(action.side),unit.name,action.damage])

func _end_attacks(side: String) -> void:
	state.hand_discount[side] = 0
	for unit in get_units(side):
		for key in ["stun","slow","root","sleep","no_attack","confuse","miss"]: _tick(unit,key)
		if unit.status.has("attack_buff"):
			unit.status.erase("attack_buff")
			_remove(unit,"atk_up")
		var halving := _get_buff(unit, "atk_halved")
		if not halving.is_empty():
			unit.attack += int(halving.value)
			_remove(unit, "atk_halved")
		var reduction := _get_buff(unit,"atk_down")
		if not reduction.is_empty():
			unit.attack += int(reduction.value)
			_remove(unit,"atk_down")
	_resolve_delayed(side)
	_resolve_ongoing(side)
	_expire_defenses(_other(side))
	if bool(state.get("i04_active", {}).get(side, false)):
		state.i04_active[side] = false
		_discard(side,"I04")

func _restore_rewind(side: String) -> void:
	var columns: Array = state.rewind_columns[side]
	if columns.is_empty(): return
	var snapshot: Dictionary = state.snapshots.get(side, {})
	var old_board: Array = snapshot.get("board", [])
	var current: Array = state.boards[side]
	for i in range(current.size() - 1, -1, -1):
		var unit: Dictionary = current[i]
		if unit.col not in columns: continue
		if old_board.any(func(entry): return is_same(entry.unit,unit)): continue
		current.remove_at(i)
		_release_unit_card(side,unit)
	for entry in old_board:
		if entry.col not in columns: continue
		var unit: Dictionary = entry.unit
		if not current.any(func(u): return is_same(u,unit)):
			if _is_card_unit(unit):
				var index: int = state.grave[side].find_custom(func(u): return is_same(u,unit))
				if index < 0: continue # Already shuffled back into circulation.
				_reclaim_character(side,index)
			elif unit.has("pair") and not unit.pair.in_play:
				continue
			current.append(unit)
		unit.col = entry.col
		unit.row = entry.row
		unit.hp = mini(unit.max_hp,entry.hp)
	for col in columns:
		if int(col) == 1: state.heroes[side] = int(snapshot.get("hero", state.heroes[side]))
		_log("时间转换器倒转了第 %d 列的战局。" % (int(col) + 1))
		_discard(side,"I03")
	columns.clear()
	_sync_guardian(side)

func _ai_play() -> void:
	while state.winner == "":
		var action := _ai_choice()
		if action.is_empty(): break
		resolve_action(action)

func _ai_draw_key(hand: Array) -> int:
	return hash([hand,state.decks.enemy,state.discard.enemy,state.mana.enemy,
		state.free_next.enemy,state.hand_discount.enemy,state.last_spell])

func _ai_choice() -> Dictionary:
	if not str(state.get("ai_style", "")).is_empty():
		return _ai_choice_styled()
	return _ai_choice_generic()

func _ai_choice_generic() -> Dictionary:
	var hand: Array = state.hands.enemy
	# Refunded draws can cycle forever between two cards. Only pass up a draw if the
	# AI has already seen the same resources and piles in this chain of draws.
	var draw_state := _ai_draw_key(hand)
	var choice := -1
	var cell := Vector2i.ZERO
	for i in hand.size():
		var card := get_card(hand[i])
		if card.is_empty(): continue
		if card.id in ["S08","I11"] and ai_draw_states.has(draw_state): continue
		var deploy: bool = card.type == "character" or is_summon(hand[i])
		if choice >= 0 and not deploy: continue
		var start := 0 if deploy else rng.randi_range(0, 2)
		for pos in (6 if deploy else 3):
			var col := (pos + start) % 3
			var row := 0 if pos < 3 else 1
			if can_play("enemy", i, col, row).ok:
				choice = i
				cell = Vector2i(col, row)
				break
		if choice == i and deploy: break
	if choice < 0: return {}
	if hand[choice] in ["S08","I11"]: ai_draw_states[draw_state] = true
	else: ai_draw_states.clear()
	return commit_card("enemy", choice, cell.x, cell.y)

func _ai_choice_styled() -> Dictionary:
	var hand: Array = state.hands.enemy
	var draw_state := _ai_draw_key(hand)
	var choice := -1
	var cell := Vector2i.ZERO
	var best_score := -1.0e20
	for i in hand.size():
		var id := str(hand[i])
		var card := get_card(id)
		if card.is_empty(): continue
		if id in ["S08", "I11"] and ai_draw_states.has(draw_state): continue
		var deploy: bool = str(card.type) in ["character", "creature"] or is_summon(id)
		for pos in (6 if deploy else 3):
			var col := pos % 3
			var row := 0 if pos < 3 else 1
			var verdict := can_play("enemy", i, col, row)
			if not verdict.ok: continue
			var score := _ai_style_score(card, verdict)
			if deploy and row == 0: score += 0.25
			if score > best_score:
				best_score = score
				choice = i
				cell = Vector2i(col, row)
	if choice < 0: return {}
	if str(hand[choice]) in ["S08", "I11"]: ai_draw_states[draw_state] = true
	else: ai_draw_states.clear()
	return commit_card("enemy", choice, cell.x, cell.y)

func _ai_style_score(card: Dictionary, verdict: Dictionary) -> float:
	var id := str(card.get("id", ""))
	var kind := str(card.get("type", ""))
	var eff_cost := float(verdict.get("cost", card.get("cost", 0)))
	var score := 0.0
	match str(state.get("ai_style", "")):
		"快攻铺场":
			score = 30.0 - eff_cost * 2.0 + (5.0 - eff_cost) * 2.0
			if kind == "character": score += 55.0
			elif kind == "creature": score += 48.0
			elif id in ["S12", "P09"]: score += 42.0
			elif id in ["S01", "S11", "S03", "S14", "I08"]: score += 30.0
			elif kind == "potion": score += 15.0
			else: score += 12.0
		"咒语控制":
			score = 20.0 - eff_cost * 1.5
			if Rules.is_control(card): score += 65.0
			if Rules.deals_damage(id): score += 55.0
			if kind == "spell": score += 45.0
			elif kind == "potion": score += 25.0
			elif kind == "creature": score += 10.0
			elif kind == "character": score += 18.0
		"神奇动物召唤":
			if kind == "creature": score = 85.0 - eff_cost * 2.0
			elif id in ["P05", "P08", "P13", "S12"]: score = 82.0 - eff_cost * 2.0
			elif id == "I13": score = 68.0 - eff_cost * 2.0
			elif kind == "character": score = 30.0
			elif kind == "spell": score = 18.0
			else: score = 15.0
	return score

func _discard(side: String, id: String) -> void:
	state.discard[side].append(id)

func _is_card_unit(unit: Dictionary) -> bool:
	return str(unit.get("type", "")) in ["character", "creature"] and not bool(unit.get("isToken", false))

func _release_unit_card(side: String, unit: Dictionary) -> void:
	while not unit.equipped.is_empty(): _unequip(unit)
	_finish_boosts(unit)
	var unit_type := str(unit.get("type", ""))
	if unit_type.is_empty(): unit_type = str(get_card(str(unit.get("id", ""))).get("type", ""))
	var physical := unit_type == "character"
	if unit_type == "creature":
		physical = not bool(unit.get("isToken", false))
		var linked: Dictionary = get_card(str(unit.get("id", "")))
		if linked.has("isToken"): physical = not bool(linked.isToken)
	if physical:
		_discard(side,unit.id)
	elif unit.has("pair") and unit.pair.in_play:
		if get_units(side).any(func(u): return is_same(u.get("pair"),unit.pair)): return
		unit.pair.in_play = false
		_discard(side,"P09")

# The grave indexes fallen card-units in the discard pile, never an extra copy.
func _reclaim_character(side: String, index: int) -> Dictionary:
	var unit: Dictionary = state.grave[side].pop_at(index)
	var pile: Array = state.discard[side]
	pile.remove_at(pile.rfind(unit.id))
	return unit

func _draw(side: String, extra := true) -> void:
	if state.winner != "": return
	var deck: Array = state.decks[side]
	if deck.is_empty():
		var pile: Array = state.discard[side]
		if pile.is_empty(): return
		deck.append_array(pile)
		pile.clear()
		state.grave[side].clear()
		GameEconomy._shuffle_with_rng(deck,rng)
		_log("%s的牌库已洗回。" % _side_name(side))
		_event("reshuffle",heroes[side])
	# Draw from the deck first. A full hand never postpones the next draw.
	_add_to_hand(side, deck.pop_back(), extra)

# Extra draws and generated cards share the same bonus, only on successful hand entry.
func _add_to_hand(side: String, id: String, extra := true) -> bool:
	var hand: Array = state.hands[side]
	if hand.size() >= HAND_LIMIT:
		_discard(side,id)
		var label := "《%s》" % get_card(id).get("name",id) if side == "player" else "新牌"
		_log("%s手牌已满，%s进入弃牌堆。" % [_side_name(side),label])
		return false
	hand.append(id)
	if extra and state.mana[side] < state.mana_cap[side]:
		state.mana[side] = _mana_after_gain(side, 1)
		_log("%s额外获得 1 张手牌，恢复 1 点魔力。" % _side_name(side))
	return true

func _damage_unit(side: String, index: int, amount: int, kind := "damage") -> void:
	if index < 0 or index >= state.boards[side].size(): return
	var unit: Dictionary = state.boards[side][index]
	var shield := int(unit.get("shield", 0))
	var remaining := amount
	if shield > 0:
		var absorbed: int = mini(shield, remaining); unit.shield = shield - absorbed; remaining -= absorbed
		_event("loss",unit,absorbed)
		var badge := _get_buff(unit,"shield")
		if unit.shield <= 0: _remove(unit,"shield")
		elif not badge.is_empty(): badge.value = unit.shield
	if remaining <= 0: return
	if unit.ability == "C06": unit["hurt"] = true
	unit.status.erase("sleep")
	_remove(unit,"sleep")
	_event(kind,unit,mini(int(unit.hp),remaining))
	unit.hp = maxi(0,int(unit.hp)-remaining)
	if int(unit.hp) <= 0:
		_event("death",unit)
		state.boards[side].remove_at(index)
		for b in unit.get("buffs",[]).duplicate(): _remove(unit,b.id)
		_unequip(unit)
		_finish_boosts(unit)
		if unit.status.has("guardian"): _sync_guardian(side)
		if unit.ability == "C12" and not state.phoenix_used[side]:
			state.phoenix_used[side] = true
			if slot_free(side, unit.col, 1):
				unit.row = 1
				unit.hp = 1
				unit.status = {}
				state.boards[side].append(unit)
				_event("revive",unit,1)
				_buff(unit,"magical_creature")
				_log("凤凰在后排以 1 点生命复活。")
				return
		_release_unit_card(side,unit)
		if _is_card_unit(unit): state.grave[side].append(unit)
		_log("%s倒下了。" % unit.name)

func _damage_column(caster: String, col: int, amount: int, include_back: bool, spell := false) -> void:
	var target_side := _other(caster)
	var targets := _enemies_in_col(caster, col)
	for unit in targets:
		if not include_back and int(unit.row) != 0: continue
		if spell and unit.status.has("spell_immune"):
			_event("immune",unit)
			continue
		_damage_unit(target_side, _find_by_ref(target_side, unit), amount)

func _damage_hero(side: String, amount: int, kind := "damage") -> void:
	if kind == "damage" and not _get_buff(heroes[side],"immune_direct").is_empty():
		_event("immune",heroes[side])
		return
	var actual := mini(amount,int(state.heroes[side]))
	state.heroes[side] -= actual
	if actual > 0: _event("curse" if kind == "curse" else "damage",heroes[side],actual)

func _check_winner() -> bool:
	if state.winner != "": return true
	if int(state.heroes.player) <= 0:
		state.winner = "enemy"; _log("你方巫师倒下，决斗失败。"); return true
	if int(state.heroes.enemy) <= 0:
		state.winner = "player"; _log("敌方巫师倒下，决斗获胜！"); return true
	return false

func _first_enemy(side: String, col: int) -> Dictionary:
	var e := _other(side)
	var front := get_unit(e, col, 0)
	return front if not front.is_empty() else get_unit(e, col, 1)

func _first_ally(side: String, col: int, exclude: Dictionary = {}) -> Dictionary:
	var front := get_unit(side, col, 0)
	if not front.is_empty() and (exclude.is_empty() or front != exclude): return front
	var back := get_unit(side, col, 1)
	if not back.is_empty() and (exclude.is_empty() or back != exclude): return back
	return {}

func _enemies_in_col(side: String, col: int) -> Array:
	var result: Array = []
	for unit in get_units(_other(side)):
		if int(unit.col) == col: result.append(unit)
	return result

func _allies_in_col(side: String, col: int) -> Array:
	var result: Array = []
	for unit in get_units(side):
		if int(unit.col) == col: result.append(unit)
	return result

func _find_unit(side: String, col: int, row: int) -> int:
	for i in get_units(side).size():
		if int(state.boards[side][i].col) == col and int(state.boards[side][i].row) == row: return i
	return -1

func _find_by_ref(side: String, target: Dictionary) -> int:
	for i in get_units(side).size():
		if state.boards[side][i] == target: return i
	return -1

func _other(side: String) -> String:
	return "enemy" if side == "player" else "player"

func _side_name(side: String) -> String:
	return "你" if side == "player" else "对手"

func _log(line: String) -> void:
	var log: Array = state.get("log", [])
	log.push_front(line)
	if log.size() > 16: log.resize(16)
	state["log"] = log

func _event(kind: String, unit: Dictionary, amount := 0, detail: Dictionary = {}) -> void:
	feedback.emit(kind,unit,amount,detail)

func _companion(side: String, col: int) -> Dictionary:
	for row in 2:
		var unit := get_unit(side,col,row)
		if unit.get("type") == "character": return unit
	return {}

func _heal(unit: Dictionary, amount: int) -> void:
	var gain := mini(int(unit.max_hp)-int(unit.hp),amount)
	if gain <= 0: return
	unit.hp += gain
	_event("heal",unit,gain)

func _shield(unit: Dictionary, amount: int) -> void:
	var gain := mini(9-int(unit.shield),amount)
	unit.shield += gain
	_buff(unit,"shield",1,unit.shield)
	if gain > 0:
		_event("shield",unit,gain)
		if str(unit.get("side", "")) == "player":
			_honor_add("shields", gain)

func _get_buff(unit: Dictionary, id: String) -> Dictionary:
	for b in unit.get("buffs",[]):
		if b.id == id: return b
	return {}

func _buff(unit: Dictionary, id: String, duration := 0, value := 0) -> void:
	if not unit.has("buffs"): unit.buffs = []
	var b := _get_buff(unit,id)
	var refresh := not b.is_empty()
	if not refresh:
		var data: Array = Specs.BUFFS[id]
		b = {"id":id, "name":data[0], "type":data[1], "icon":id, "color":data[2], "value":0, "stacks":1,
			"hint":(("受到" if data[1] == "debuff" else "获得")+str(data[0])).left(8)}
		unit.buffs.append(b)
	b.value = value + (int(b.value) if id in ["atk_up","atk_down"] else 0)
	b.source = source
	b.duration = duration
	b.maxDuration = duration
	unit.buffs.sort_custom(Specs.before)
	_event("refresh" if refresh else "buff",unit,0,b)

func _remove(unit: Dictionary, id: String) -> void:
	var b := _get_buff(unit,id)
	if b.is_empty(): return
	_event("remove",unit,0,b)
	unit.buffs.erase(b)

func _status(unit: Dictionary, key: String, turns: int) -> void:
	# A negative turn count marks a permanent status, such as C14's inability to attack.
	if int(unit.status.get(key, 0)) < 0: return
	unit.status[key] = turns
	_buff(unit,Specs.ICONS.get(key,key),turns)

func _permanent_status(unit: Dictionary, key: String) -> void:
	unit.status[key] = -1
	_buff(unit, Specs.ICONS.get(key, key), 0)

func _tick(unit: Dictionary, key: String) -> void:
	if not unit.status.has(key): return
	if int(unit.status[key]) < 0: return
	var id: String = Specs.ICONS.get(key,key)
	unit.status[key] -= 1
	if unit.status[key] <= 0:
		unit.status.erase(key)
		_remove(unit,id)
	else:
		var badge := _get_buff(unit,id)
		if not badge.is_empty(): badge.duration = unit.status[key]

func _sync_guardian(side: String) -> void:
	var remaining := 0
	for u in get_units(side): remaining = maxi(remaining,int(u.status.get("guardian",0)))
	var current := _get_buff(heroes[side],"immune_direct")
	if remaining == 0: _remove(heroes[side],"immune_direct")
	elif current.is_empty() or remaining > int(current.duration): _buff(heroes[side],"immune_direct",remaining)
	else: current.duration = remaining
