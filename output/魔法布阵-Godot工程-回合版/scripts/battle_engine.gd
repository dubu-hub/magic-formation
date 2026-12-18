extends RefCounted
class_name BattleEngine

const Specs := preload("res://scripts/feedback_specs.gd")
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

var cards: Array = []
var by_id: Dictionary = {}
var state: Dictionary = {}
var rng := RandomNumberGenerator.new()

static func valid_deck(deck: Array, lookup: Dictionary) -> bool:
	if deck.size() != DECK_SIZE: return false
	var copies := {}
	for id in deck:
		var card: Dictionary = lookup.get(id, {})
		if not GameEconomy.is_collectible(card): return false
		copies[card.name] = int(copies.get(card.name, 0)) + 1
		if copies[card.name] > 2: return false
	return true

func setup(card_list: Array, player_deck: Array, seed_value: int = 0) -> Dictionary:
	turn_phase = ""
	attackers.clear()
	ai_draw_states.clear()
	reserved = {"player": [], "enemy": []}
	heroes = {}
	cards = card_list
	by_id = GameEconomy.card_map(cards)
	rng.randomize() if seed_value == 0 else null
	if seed_value != 0:
		rng.seed = seed_value
	var pdeck := player_deck.filter(func(id): return GameEconomy.is_collectible(get_card(str(id))))
	if not valid_deck(pdeck, by_id):
		state = {}
		push_error("卡组必须包含 %d 张可组牌的卡，同名最多 2 张。" % DECK_SIZE)
		return state
	var edeck := pdeck.duplicate()
	GameEconomy._shuffle_with_rng(pdeck, rng)
	GameEconomy._shuffle_with_rng(edeck, rng)
	state = {
		"turn": 1, "last_exhaustion": 0, "active": "player", "winner": "", "mana": {"player": 0, "enemy": 0},
		"mana_cap": {"player": MAX_MANA, "enemy": MAX_MANA}, "discard": {"player": [], "enemy": []},
		"delayed_free": {"player": false, "enemy": false},
		"heroes": {"player": HERO_HP, "enemy": HERO_HP}, "decks": {"player": pdeck, "enemy": edeck},
		"hands": {"player": [], "enemy": []}, "boards": {"player": [], "enemy": []},
		"locked": {"player": false, "enemy": false}, "grave": {"player": [], "enemy": []}, "last_spell": "", "free_next": {"player": false, "enemy": false},
		"partner_discount": {"player": false, "enemy": false}, "hand_discount": {"player": 0, "enemy": 0},
		"rewind_columns": {"player": [], "enemy": []}, "snapshots": {}, "fields": {"player": {}, "enemy": {}},
		"phoenix_used": {"player": false, "enemy": false},
		"attacks_done": {"player": false, "enemy": false},
		"revealed": false, "log": ["决斗开始！先手起手 4 张，后手起手 5 张。"]
	}
	for side in ["player", "enemy"]:
		heroes[side] = {"id":"hero", "side":side, "col":1, "row":1, "buffs":[], "status":{}}
		for i in OPENING_HAND[side]:
			_draw(side, false)
	_start_turn("player")
	return state

func get_card(id: String) -> Dictionary:
	return by_id.get(id, {})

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
	var cost := int(card.cost)
	if bool(state.free_next[side]):
		cost = 0
	elif int(state.hand_discount[side]) > 0:
		cost = max(0, cost - int(state.hand_discount[side]))
	if bool(state.partner_discount[side]) and str(card.type) == "character":
		cost = max(0, cost - 1)
	if int(state.mana[side]) < cost:
		return {"ok": false, "reason": "魔力不足，需要 %d 点。" % cost}
	if is_summon(id):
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
	return {"ok": true, "id": id, "cost": cost, "card": card, "effect":spell, "side":side, "col":col, "row":row}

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
	state.mana[side] = int(state.mana[side]) - cost
	if bool(state.free_next[side]):
		state.free_next[side] = false
	elif int(state.hand_discount[side]) > 0:
		state.hand_discount[side] = 0
	if bool(state.partner_discount[side]) and str(card.type) == "character":
		state.partner_discount[side] = false
		_discard(side,"I07")
	hand.remove_at(hand_index)
	if card.type == "spell" and id != "S10": state.last_spell = id
	if verdict.effect == "S12":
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
	if id == "attack":
		_hit_attack(action)
		_check_winner()
		return
	var col := int(action.col)
	var row := int(action.row)
	var card: Dictionary = action.card
	if action.effect == "S12": reserved[side].erase(Vector2i(col,row))
	if card.type == "creature":
		summon_creature(side, id, col)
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
	var hp: int = maxi(1, int(c.get("health", 2)))
	var name := token_name if not token_name.is_empty() else str(c.get("name", "召唤物"))
	var ability := id if by_id.has(id) else "TOKEN"
	return {"id": id, "name": name, "side": side, "buffs":[], "col": col, "row": row, "attack": int(c.get("attack", 1)),
		"type": c.get("type", "summon"), "isToken": token, "isSummon": token,
		"isMagicalCreature": bool(c.get("isMagicalCreature", false)), "taunt": id in ["C03", "C11"],
		"hp": hp, "max_hp": hp, "shield": 0, "ability": ability, "status": {}, "equipped": [], "moved": false}

func _on_character_enter(side: String, unit: Dictionary) -> void:
	var col := int(unit.col)
	match str(unit.ability):
		"P02":
			var ally := get_unit(side, col, 0)
			if not ally.is_empty(): _shield(ally, 1)
		"P05":
			var pool := cards.filter(func(c): return c.type == "creature" and c.cost == 1 \
				and c.get("isToken", false) and c.get("isMagicalCreature", false))
			if not pool.is_empty():
				var chosen: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
				if _add_to_hand(side,chosen.id):
					_log("%s获得了%s。" % [_side_name(side), chosen.name])
		"P07":
			var enemy := _first_enemy(side, col)
			if not enemy.is_empty():
				enemy.name = "虎斑猫"; enemy.attack = 1; enemy.max_hp = 1; enemy.hp = 1
				_status(enemy,"stun",1)
				_log("麦格教授将%s变成了猫。" % _side_name(_other(side)))
		"P08":
			for ally in _allies_in_col(side, col):
				if ally.get("isMagicalCreature", false): _gain_hp(ally, 2)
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
		_damage_hero(side,1,"curse")
		_log("黑魔法反噬：%s方巫师 -1 HP" % _side_name(side))
	match id:
		"S01":
			if not first_enemy.is_empty():
				if int(first_enemy.get("shield", 0)) > 0:
					_event("loss",first_enemy,first_enemy.shield)
					first_enemy.shield = 0
					_remove(first_enemy,"shield")
				_remove(first_enemy,"atk_up")
				first_enemy.status["attack_buff"] = 0
				_damage_unit(other, _find_by_ref(other, first_enemy), 3)
			else: _log("这一列没有敌方前排。")
		"S02":
			if not first_enemy.is_empty():
				var idx := _find_by_ref(other, first_enemy)
				_damage_unit(other, idx, 2)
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
				_damage_unit(other, idx, 2)
				idx = _find_by_ref(other, e)
				if idx >= 0: _status(e,"burn",2)
		"S04":
			for e in all_enemy:
				var idx := _find_by_ref(other, e); _damage_unit(other, idx, 1)
				idx = _find_by_ref(other, e)
				if idx >= 0: _status(e,"slow",1)
		"S05":
			if not first_enemy.is_empty(): _status(first_enemy,"root",1)
		"S06":
			for a in all_ally: _shield(a,2)
		"S07":
			var damage := 3 + _spell_bonus(side,col)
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
			_damage_column(side, col, 2 + _spell_bonus(side, col), true, true)
			for adjacent in [col - 1, col + 1]:
				if adjacent >= 0 and adjacent <= 2:
					_damage_column(side, adjacent, 1 + _spell_bonus(side, adjacent), true, true)
		"S12":
			var guardian := _summon_token(side, col, "守护神", 2, 4)
			if not guardian.is_empty() and guardian.hp > 0:
				_status(guardian,"guardian",2)
				_sync_guardian(side)
		"S13":
			if not first_enemy.is_empty(): _status(first_enemy,"confuse",1)
		"S14":
			if not first_enemy.is_empty():
				_damage_unit(other,_find_by_ref(other,first_enemy),2)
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
				var loss := floori(float(e.attack)*.5)
				e.attack -= loss
				if loss: _buff(e,"atk_down",1,loss)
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
			var index := dead.rfind_custom(func(u): return u.get("type") == "character")
			if index >= 0 and row >= 0:
				var revived := _reclaim_character(side,index)
				revived.col = col; revived.row = row; revived.hp = mini(2, int(revived.max_hp)); revived.status = {}
				revived.buffs = []
				revived.shield = 0
				state.boards[side].append(revived)
				_event("revive",revived,revived.hp)
			else: _log("没有可复活的伙伴或该列已满。")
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
			if not _get_buff(heroes[other],"intent_visible").is_empty(): _discard(side,id)
			state.revealed = true
			_buff(heroes[other],"intent_visible",1)
			_log("活点地图显示：敌方单位将在本回合结束时攻击同列。")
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
func summon_creature(side: String, id: String, col: int) -> Dictionary:
	var row := summon_row(side, col)
	if row < 0 or get_card(id).get("type") != "creature": return {}
	var unit := _new_unit(id, col, row, side)
	for ally in _allies_in_col(side, col):
		if ally.get("type") == "character" and id in ["C02", "C10"]:
			_gain_hp(unit, 1)
		if ally.ability == "P08" and unit.isMagicalCreature:
			_gain_hp(unit, 2)
	return _place_summon(side, unit)

func _summon_token(side: String, col: int, title: String, attack: int, hp: int) -> Dictionary:
	var row := summon_row(side, col)
	if row < 0: return {}
	var unit := _new_unit("TOKEN", col, row, side, title)
	unit.attack = attack
	unit.hp = hp
	unit.max_hp = hp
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
		var damage := maxi(0,int(unit.attack)+int(status.get("attack_buff",0)))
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
			if unit.ability == "C09": damage += 1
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
		var reduction := _get_buff(unit,"atk_down")
		if not reduction.is_empty():
			unit.attack += int(reduction.value)
			_remove(unit,"atk_down")
	_resolve_delayed(side)
	_resolve_ongoing(side)
	_expire_defenses(_other(side))
	var opponent: Dictionary = heroes[_other(side)]
	if not _get_buff(opponent,"intent_visible").is_empty():
		_remove(opponent,"intent_visible")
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
			if unit.type == "character":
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

func _ai_choice() -> Dictionary:
	var hand: Array = state.hands.enemy
	# Refunded draws can cycle forever between two cards. Only pass up a draw if the
	# AI has already seen the same resources and piles in this chain of draws.
	var draw_state := hash([hand,state.decks.enemy,state.discard.enemy,state.mana.enemy,
		state.free_next.enemy,state.hand_discount.enemy,state.last_spell])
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

func _discard(side: String, id: String) -> void:
	state.discard[side].append(id)

func _release_unit_card(side: String, unit: Dictionary) -> void:
	_unequip(unit)
	_finish_boosts(unit)
	if unit.get("type") == "character":
		_discard(side,unit.id)
	elif unit.has("pair") and unit.pair.in_play:
		if get_units(side).any(func(u): return is_same(u.get("pair"),unit.pair)): return
		unit.pair.in_play = false
		_discard(side,"P09")

# The grave indexes fallen characters in the discard pile, never an extra copy.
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
		_release_unit_card(side,unit)
		for b in unit.get("buffs",[]).duplicate(): _remove(unit,b.id)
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
		if unit.get("type") == "character": state.grave[side].append(unit)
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
	if gain > 0: _event("shield",unit,gain)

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
	unit.status[key] = turns
	_buff(unit,Specs.ICONS.get(key,key),turns)

func _tick(unit: Dictionary, key: String) -> void:
	if not unit.status.has(key): return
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
