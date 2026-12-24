# Exercise the same turn iterator used by the interactive board and combat simulator.
extends SceneTree

var cards: Array = []
var checks := 0
var failures := 0

func _initialize() -> void:
	cards = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	_opening()
	_mana_curve()
	_extra_cards()
	_overflow()
	_draw_and_reshuffle()
	_exhaustion()
	_discard_zones()
	_equipment_and_revival()
	_rewind()
	_settlement()
	_unlimited_plays()
	print("Turn rules: %d/%d checks passed" % [checks-failures,checks])
	quit(1 if failures else 0)

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _battle() -> BattleEngine:
	var b := BattleEngine.new()
	b.setup(cards,GameEconomy.INITIAL_DECK,643,{"environment":"none","ai_style":"none","academy":"none"})
	return b

func _opening() -> void:
	var b := _battle()
	var s := b.state
	var invalid := GameEconomy.INITIAL_DECK.duplicate()
	invalid[2] = "P01"
	_check(not BattleEngine.valid_deck(invalid,b.by_id),"A third copy cannot enter a duel")
	_check(not BattleEngine.valid_deck(invalid.slice(1),b.by_id),"A 14-card deck cannot enter a duel")
	_check(s.turn == 1 and s.active == "player" and s.mana.player == 2 and s.mana_cap.player == 10 and s.mana_cap.enemy == 10,"Both caps are ten before the second player acts")
	_check(s.hands.player.size()==5 and s.decks.player.size()==10,"First player got four opening cards plus one draw")
	_check(s.hands.enemy.size()==5 and s.decks.enemy.size()==10 and s.mana.enemy==0,"Second player was dealt five and has not started yet")
	_check(not b.can_play("enemy",0,0,0).ok,"Cannot act during opposing deployment")
	for side in ["player","enemy"]:
		var actual: Array = s.hands[side]+s.decks[side]
		var expected := GameEconomy.INITIAL_DECK.duplicate()
		actual.sort()
		expected.sort()
		_check(actual==expected,"Each side starts with exactly its 15 cards")
	b._start_turn("enemy")
	_check(s.hands.enemy.size()==6 and s.decks.enemy.size()==9 and s.mana.enemy==2 and s.mana_cap.enemy==10,"Second player starts with five plus one draw and two mana")

func _mana_curve() -> void:
	var b := _battle()
	var s := b.state
	# These cards require a partner on the field. Neither side has one, so the AI passes.
	for pile in [s.hands.enemy,s.decks.enemy]: pile.fill("S15")
	# Leave one mana for the player and two for the AI, bank until capped, then spend it all.
	var player_totals := [2,4,8,10,6,7,8,9,10,10,10,10]
	var enemy_totals := [2,5,9,10,6,7,8,9,10,10,10,10]
	for turn in range(1,13):
		_check(s.turn == turn and s.mana.player == player_totals[turn-1] and s.mana_cap.player == 10,"Player mana at turn %d" % turn)
		if turn == 1: s.mana.player = 1
		if turn >= 4: s.mana.player = 0
		var forecast := b.mana_for_turn("player",turn+1)
		var result := b.finish_player_turn()
		_check(result.ok and result.winner == "" and s.active=="player", "One complete round %d" % turn)
		_check(forecast == s.mana.player,"Next-turn forecast matches real mana on turn %d" % (turn+1))
		_check(s.mana.enemy == enemy_totals[turn-1] and s.mana_cap.enemy == 10,"AI mana at turn %d" % turn)
		_check(s.hands.player.size()<=8 and s.hands.enemy.size()<=8,"Eight-card limit on both sides")
		if turn >= 4: s.mana.enemy = 0
	_check(s.heroes.player==18 and s.heroes.enemy==18,"Round 12 and 13 exhaustion only")
	_check(s.discard.player.size()==3 and s.decks.player.size()==4 and s.discard.enemy.size()==2 and s.decks.enemy.size()==5,"Both full hands have cycled seven excess cards twice")

func _extra_cards() -> void:
	var b := _battle()
	var s := b.state
	s.hands.player = ["S08","S10"]
	b.summon_creature("player","C01",0)
	var action := b.commit_card("player",0,0)
	_check(action.ok and s.mana.player==1 and s.decks.player.size()==10,"Direct summon gives no mana and cast only pays cost")
	b.resolve_action(action)
	_check(s.mana.player==3 and s.hands.player.size()==3 and s.decks.player.size()==8,"Two cards give two mana at impact")
	b.resolve_action(action)
	_check(s.mana.player==3 and s.hands.player.size()==3,"Resolving the same hit twice cannot duplicate mana")
	_check(b.play_card("player",0,0).ok and s.mana.player==2 and s.hands.player.size()==4,"Bonus pays for a replay that also draws two")
	s.mana.player = 9
	b._apply_card_effect("player","S08",0)
	_check(s.hands.player.size()==6 and s.mana.player==10,"Both cards enter even when the first reaches the mana cap")
	b._on_character_enter("player",b._new_unit("P05",0,0,"player"))
	_check(s.hands.player.size()==7 and s.mana.player==10,"A generated card cannot exceed the cap")
	b._start_turn("enemy")
	s.hands.enemy = ["I11","M03"]
	_check(b.play_card("enemy",0,0).ok and s.mana.enemy==3 and s.hands.enemy.size()==3,"AI gains mana once per extra item draw")
	_check(s.mana.player==10,"Mana pools are independent")

func _overflow() -> void:
	var b := _battle()
	var s := b.state
	s.hands.player = ["I11","M03","P01","M09","S01","P05","P06","S06"]
	s.decks.player = ["P10","I01"]
	s.mana.player = 6
	_check(b.play_card("player",0,0).ok,"Draw two by playing an item")
	_check(s.hands.player.size()==8 and s.hands.player.back()=="I01" and s.discard.player==["P10","I11"],"Draw into last slot, discard overflow, then the resolved item")
	_check(s.grave.player.is_empty() and s.decks.player.is_empty() and s.mana.player==6,"One accepted card refunds one mana and the discarded card grants none")
	var old_hand: Array = s.hands.player.duplicate()
	s.decks.player = ["P03"]
	b._start_turn("player")
	_check(s.hands.player==old_hand and s.decks.player.is_empty() and s.discard.player==["P10","I11","P03"],"Full opening draw still consumes deck card")
	_check(s.heroes.player==20 and s.mana.player==8,"A full hand still recovers base mana")
	b._on_character_enter("player",b._new_unit("P05",0,0,"player"))
	var capped: String = str(s.discard.player.back())
	_check(s.mana.player==8 and s.hands.player==old_hand and s.discard.player.size()==4 and (capped.begins_with("T:C") or capped.begins_with("C")),"Generated cards also obey hand cap")
	_check(s.discard.enemy.is_empty(),"Discard piles are independent")

func _draw_and_reshuffle() -> void:
	var b := _battle()
	var s := b.state
	for turn in [1,5,6,11,12,16]:
		s.turn = turn
		for side in ["player","enemy"]:
			s.hands[side].clear()
			s.decks[side] = ["S01","P02","I06"]
			s.mana[side] = 0
			b._start_turn(side)
			var expected := ["I06"] if turn < 6 else ["I06","P02"]
			_check(s.hands[side]==expected and s.mana[side]==mini(turn+1,10),"Natural draw count without extra mana, %s round %d" % [side,turn])
	b = _battle()
	s = b.state
	s.decks.player.clear()
	s.mana.player = 0
	var hand: Array = s.hands.player.duplicate()
	b._start_turn("player")
	b._apply_card_effect("player","S08",0)
	_check(s.heroes.player==20 and s.mana.player==2 and s.hands.player==hand,"Both piles empty skips natural and bonus draws without HP or mana effects")
	s.turn = 6
	s.hands.player.clear()
	s.decks.player = ["P01"]
	s.discard.player = ["I02","M08","S04","S04"]
	s.discard.enemy = ["P11"]
	var events := []
	b.feedback.connect(func(kind,u,_amount,_info):
		if kind=="reshuffle": events.append(u.side))
	b._start_turn("player")
	var all_cards: Array = s.hands.player + s.decks.player
	all_cards.sort()
	_check(events==["player"] and s.hands.player.front()=="P01" and s.hands.player.size()==2 and s.discard.player.is_empty(),"Second natural draw continues after a shuffle")
	_check(all_cards==["I02","M08","P01","S04","S04"] and s.discard.enemy==["P11"],"Every discarded copy moves exactly once and no opponent cards move")
	s.hands.player = ["S08","S10"]
	s.decks.player.clear()
	s.discard.player = ["P02"]
	var spell := b.commit_card("player",0,0)
	var echo := b.commit_card("player",0,0)
	_check(s.discard.player==["P02"],"Both committed spells remain outside discard")
	b.summon_creature("player","C01",0)
	b.resolve_action(spell)
	_check(s.hands.player==["P02"] and s.discard.player==["S08"],"A resolving draw spell cannot redraw itself or a pending spell")
	b.resolve_action(echo)
	b.resolve_action(echo)
	_check(s.hands.player==["P02","S08"] and s.discard.player==["S10"],"The copy discards only itself, once, after both draws")
	s.hands.player = ["S01","P01","P02","S05","S06","M01","M02","I05"]
	s.decks.player = ["I04"]
	s.discard.player.clear()
	b._start_turn("player")
	_check(s.hands.player.size()==8 and s.discard.player==["I04"] and s.decks.player.is_empty(),"Overflow is immediately eligible for the next draw")

func _exhaustion() -> void:
	var b := _battle()
	var s := b.state
	for side in ["player","enemy"]:
		b._buff(b.heroes[side],"immune_direct",2)
		b.heroes[side].shield = 7
		b._buff(b.heroes[side],"shield",2,7)
	var events := []
	b.feedback.connect(func(kind,u,amount,_info): events.append([kind,u.side,amount]))
	for turn in range(11,18):
		s.turn = turn
		var hp := int(s.heroes.player)
		var loss := 0 if turn==11 else (1 if turn < 16 else 2)
		events.clear()
		for side in ["player","enemy"]:
			s.hands[side].clear()
			s.decks[side] = ["P02","M01"]
			b._start_turn(side)
			_check(s.heroes.player==hp-loss and s.heroes.enemy==hp-loss,"One simultaneous loss per numbered round %d, %s" % [turn,side])
		var expected := [] if loss==0 else [["exhaustion","player",loss],["exhaustion","enemy",loss]]
		_check(events==expected and b.heroes.player.shield==7 and b.heroes.enemy.shield==7,"Exhaustion bypasses protection, damage, backlash and heal triggers")
	for loser in ["player","enemy"]:
		b = _battle()
		s = b.state
		s.turn = 16
		s.heroes[loser] = 1
		s.mana.player = 0
		b._start_turn("player")
		_check(s.winner==b._other(loser) and s.heroes[loser]==0 and s.heroes[s.winner]==18 and s.decks.player.size()==10 and s.mana.player==0,"Lethal exhaustion precedes draws and recovery for "+loser)

func _cast(b: BattleEngine, id: String, col := 0) -> void:
	b.state.hands.player.append(id)
	b.state.mana.player = 10
	_check(b.play_card("player",b.state.hands.player.size()-1,col).ok,"Play "+id)

func _discard_zones() -> void:
	var b := _battle()
	var s := b.state
	s.hands.player.clear()
	s.decks.player.clear()
	for id in ["M01","I03","I04","I07","I09"]: _cast(b,id)
	b._draw("player")
	_check(s.discard.player.is_empty() and s.hands.player.is_empty(),"Active delayed and field cards stay out of circulation")
	_cast(b,"I12")
	_check(s.discard.player==["I09"] and s.fields.player[0]=="I12","Replacing a column field releases its previous card")
	b._attack_phase("player")
	_check(s.discard.player==["I09","I03","M01","I04"] and s.free_next.player,"Delay, map and rewind leave after resolving")
	_cast(b,"P01")
	_check(s.discard.player.back()=="I07" and not s.partner_discount.player,"Discount field leaves when consumed")
	_cast(b,"M05")
	_cast(b,"S06")
	_check(s.discard.player.slice(-2)==["M05","S06"],"Resolved potions and spells discard even with residual buffs")
	_cast(b,"P09",2)
	_cast(b,"M09",2)
	b._damage_unit("player",1,10)
	_check("P09" not in s.discard.player and "M09" not in s.discard.player,"A living twin keeps its character card and its pending potion")
	b._resolve_delayed("player")
	_check(s.discard.player.count("M09")==1,"Resolving the last delayed target releases the shared potion once")
	b._damage_unit("player",1,10)
	_check(s.discard.player.count("P09")==1 and "TOKEN" not in s.discard.player,"Two departing twins yield just one card")

func _equipment_and_revival() -> void:
	var b := _battle()
	var s := b.state
	s.decks.player.clear()
	s.hands.player.clear()
	_cast(b,"P01")
	var unit := b.get_unit("player",0,0)
	_cast(b,"I02")
	b._draw("player")
	_check(s.hands.player.is_empty() and s.discard.player.is_empty() and unit.attack==3 and unit.hp==4,"Unit and attached equipment never wash back")
	_cast(b,"I05")
	_check(s.discard.player==["I02"] and unit.equipped==["I05"] and unit.attack==2 and unit.hp==5,"Replacing the broom removes its modifiers and discards it")
	b._expire_defenses("player")
	_check(unit.status.has("spell_immune") and "I05" not in s.discard.player,"Cloak remains attached for the first defense")
	b._expire_defenses("player")
	_check(s.discard.player==["I02","I05"] and unit.equipped.is_empty(),"Expiring equipment is discarded once")
	_cast(b,"I06")
	b._damage_unit("player",0,99)
	_check(s.discard.player==["I02","I05","I06","P01"] and s.grave.player.size()==1,"Character and equipment enter the owner's discard on death")
	_cast(b,"M07")
	_check(s.discard.player==["I02","I05","I06","M07"] and b.get_unit("player",0,0).equipped.is_empty() and s.grave.player.is_empty(),"Revival takes one character out of discard without its equipment")
	b._damage_unit("player",0,99)
	b._draw("player")
	_cast(b,"M07")
	_check(s.grave.player.is_empty() and s.boards.player.is_empty() and (s.hands.player+s.decks.player).count("P01")==1,"A shuffled character cannot be resurrected a second time")

func _rewind() -> void:
	var b := _battle()
	var s := b.state
	_cast(b,"P01")
	_cast(b,"I06")
	b._snapshot("player")
	b._damage_unit("player",0,99)
	_cast(b,"I03")
	_cast(b,"P02")
	_cast(b,"I01")
	b._restore_rewind("player")
	_check(s.boards.player.size()==1 and b.get_unit("player",0,0).id=="P01" and s.grave.player.is_empty(),"Rewind reclaims the original character")
	_check(s.discard.player==["I06","I01","P02","I03"] and b.get_unit("player",0,0).equipped.is_empty(),"Rewind does not duplicate equipment or silently delete a new unit")

func _settlement() -> void:
	var b := _battle()
	var s := b.state
	var unit := b.summon_creature("player","C01",0)
	b._status(unit,"burn",2)
	b._apply_card_effect("player","M01",0)
	_check(not s.free_next.player and s.delayed_free.player,"Delayed discount cannot be used immediately")
	var order := []
	b.feedback.connect(func(kind,u,_amount,buff):
		if kind=="damage" and u.id=="hero": order.append("attack")
		if kind=="remove" and buff.id=="delayed": order.append("delay")
		if kind=="burn": order.append("burn"))
	b.begin_turn_end()
	_check(not b.can_play("player",0,0).ok,"Settlement closes deployment")
	var strike := b.next_turn_action()
	_check(strike.id=="attack" and unit.hp==1 and s.heroes.enemy==20,"Unit attacks before taking lethal burn")
	b.resolve_action(strike)
	b.next_turn_action()
	_check(order==["attack","delay","burn"] and s.free_next.player and b.get_units("player").is_empty(),"Attack, delayed effects, ongoing effects in sequence")
	b=_battle()
	s=b.state
	var ally := b._new_unit("P06",0,0,"player")
	s.boards.player.append(ally)
	ally.hp=1
	b._apply_card_effect("player","M05",0)
	b._apply_card_effect("player","M09",0)
	b._attack_phase("player")
	_check(ally.hp==4 and ally.status.has("no_attack") and not ally.status.has("attack_buff"),"Delayed restriction activates after the boosted attack")
	var hp := int(s.heroes.enemy)
	s.turn=2
	b._start_turn("player")
	_check(ally.hp==4,"No healing during the draw or mana phase")
	b._attack_phase("player")
	_check(s.heroes.enemy==hp and ally.hp==5 and not ally.status.has("no_attack"),"One skipped attack followed by healing")
	s.turn=3
	b._start_turn("player")
	b._attack_phase("player")
	_check(ally.hp==6 and not ally.status.has("regen") and s.heroes.enemy<hp,"Two healing ticks then expiry")

func _unlimited_plays() -> void:
	var b := _battle()
	var s := b.state
	s.hands.enemy = ["M08","S01","I01","I09","M05"]
	s.decks.enemy = ["S15"]
	s.turn = 9
	var result := b.finish_player_turn()
	_check(result.ok and s.hands.enemy==["S15"] and s.mana.enemy==0,"AI has no arbitrary four-card limit")
	s.hands.player = ["S08","S08","S08","S08","S08","S08"]
	for i in 6: _check(b.play_card("player",0,0).ok,"Legal consecutive play %d" % (i+1))
	_check(s.mana.player==10 and s.mana_cap.player==10,"Every one-cost spell draws a card and refunds one mana")
	s.hands.player = ["S08"]
	s.decks.player.clear()
	s.discard.player = ["S08"]
	for i in 15:
		_check(b.play_card("player",0,0).ok and s.hands.player==["S08"] and s.discard.player==["S08"],"No effect draw limit across repeated shuffles")
	s.active = "enemy"
	s.hands.enemy = ["S08"]
	s.decks.enemy.clear()
	s.discard.enemy = ["S08"]
	s.mana.enemy = 1
	for i in 6:
		var action := b._ai_choice()
		if action.is_empty(): break
		b.resolve_action(action)
	_check(b._ai_choice().is_empty(),"AI stops an identical, fully refunded draw cycle")
