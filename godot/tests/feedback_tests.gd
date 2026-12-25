# Deterministic Appendix D coverage. Optional argument supplies a directory for screenshots.
extends SceneTree

class Fixture extends "res://scripts/main.gd":
	func _load_progress() -> Dictionary:
		var save := GameEconomy.new_save(cards)
		save["features_unlocked"] = true
		return save
	func _save() -> void:
		if preview_spell != "": push_error("A preview wrote to the save")

var game: Fixture
var out := ""
var checks := 0
var fails := 0

func check(ok: bool,message: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		push_error(message)

func _initialize() -> void:
	_run.call_deferred()

func shot(key: String) -> void:
	await process_frame
	if out.is_empty(): return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(key+".png")) == OK,"Screenshot "+key)

func start(id: String) -> void:
	game._try_card(id)
	game.fx.set_process(false)
	game.fx.weak_device = false
	game.fx.rng.seed = 12345

func _run() -> void:
	if OS.get_cmdline_user_args().size():
		out = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(out)
	game = Fixture.new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	var saved := game.save_data.duplicate(true)
	game.show_album()
	game._choose_category(2)
	game._library_turn(3)
	await shot("album")
	game._show_card_detail("S15")
	await shot("detail")
	for i in 16:
		var id := "S%02d" % (i+1) if i < 15 else "I08"
		start(id)
		var f := game.fx
		var b := game.battle
		var s := b.state
		var effect: Dictionary = f.effects[0]
		var u := b.get_unit("enemy",0,0)
		var before := s.duplicate(true)
		f.advance(effect.hit-1)
		check(s == before and f.pending == 1,id+" before impact")
		if id == "S12": check(not b.slot_free("player",0,0),"Incoming summon reserves the slot")
		if id == "S15": check(s.locked.player and not b.can_play("player",0,0).ok,"Lock on cast")
		f.advance(1)
		check(effect.action.get("done",false) and not f.pending,id+" impact frame")
		match id:
			"S01": check(u.hp == u.max_hp-3,"Red beam damage")
			"S02": check(u.status.has("stun") and b.get_unit("enemy",0,1).status.has("stun"),"Both collision stuns")
			"S03": check(u.hp == u.max_hp-1 and u.shield == 0 and u.status.burn == 2,"Split shield and burn")
			"S04","S10": check(u.status.slow == 1 and effect.shape == "ice",id+" ice")
			"S05": check(u.status.root == 1,"Bind")
			"S06": check(b.get_unit("player",0,0).shield == 2,"Shield gain")
			"S07": check(b.get_unit("enemy",0,1).hp < b.get_unit("enemy",0,1).max_hp,"Penetration")
			"S08": check(s.hands.player.size() == 2,"Card draw")
			"S09": check(s.hand_discount.player == 1,"Discount")
			"S11": check(b.get_unit("enemy",1,0).hp < b.get_unit("enemy",1,0).max_hp,"Splash")
			"S12": check(b.get_unit("player",0,0).name == "守护神" and b.heroes.player.buffs.size()==1,"Guardian")
			"S13": check(u.status.confuse == 1,"Puppet")
			"S14": check(u.status.no_attack == 1,"No attack")
			"S15": check(u.hp == 0 and s.grave.enemy.size()==1,"Execute")
			"I08": check(u.hp == u.max_hp-1,"Letter damage")
		if id in ["S13","S14","S15"]: check(s.heroes.player == 19,"Backlash "+id)
		for j in 3: f.advance(12)
		await shot(id)
		var after := s.duplicate(true)
		f.advance(1100)
		check(s == after and f.effects.is_empty(),id+" settles exactly once")
	check(saved == game.save_data,"Preview isolated from progress")
	await budget()
	await play_turn()
	await chain_feedback()
	await round_notices()
	game.queue_free()
	await process_frame
	await process_frame
	print("Feedback: %d/%d checks passed" % [checks-fails,checks])
	quit(1 if fails else 0)

func budget() -> void:
	start("S06")
	var f := game.fx
	var b := game.battle
	var u := b.get_unit("player",0,0)
	f.advance(220)
	b._shield(u,6)
	b._shield(u,4)
	check(u.shield == 9 and u.buffs.size()==1 and u.buffs[0].value == 9,"Shield capped and one badge")
	check(f.numbers[0].values.shield == 9,"120 ms merge and actual delta")
	b._damage_unit("player",0,10)
	b._heal(u,1)
	b._damage_unit("player",0,1,"burn")
	for key in ["slow","sleep","root","burn","regen"]: b._status(u,key,2)
	check(u.buffs[0].type == "debuff" and u.buffs.size()==5,"Buff order and overflow")
	var count := 0
	for item in f.numbers:
		if item.until > f.now and is_same(item.unit,u): count += 1
	check(count == 3,"Number line cap")
	await shot("stack")
	f.advance(1000)
	b.state.hands.player = ["S08","S08","S08","S08","S08"]
	b.state.mana.player = 10
	for i in 5: f.play(b.commit_card("player",0,i%3))
	check(f.pending == 5 and f.effects[3].start == f.effects[0].start+80,"Overlapping casts and offset")
	for i in 40:
		f.advance(16)
		check(f.active_effects<=3 and f.births<=8 and f.particles.size()<=120 and f.icons_drawn<=40,"Per-frame caps")
		for e in f.effects: check(e.spent <= 36 and e.spent <= e.cap,"Per-effect cap")
	check(f.pending == 0 and b.state.hands.player.size() == 8 and b.state.discard.player.size() == 8 and b.state.discard.player.count("S08")==5,"Six actions settled and two draws overflowed")
	for i in 12: f.advance(40)
	b.state.hands.player = ["S03"]
	f.play(b.commit_card("player",0,0))
	check(f.low_fps and f.effects[0].cap==18,"Low FPS particle budget")
	f.advance(330)
	for pt in f.particles:
		if pt.until > f.now: check(pt.kind != "dust","Low FPS dust off")
	f.advance(1000)
	for id in f.Specs.BUFFS:
		b._buff(u,id,1)
		var first := b._get_buff(u,id)
		u.buffs.erase(first)
		u.buffs.push_front(first)
		f.advance(16)
		await process_frame

func play_turn() -> void:
	start("S05")
	var f := game.fx
	var b := game.battle
	b.state.hands.enemy.clear()
	b.state.decks.enemy = ["S15"]
	f.end_turn()
	f.advance(150)
	check(b.state.turn == 1 and f.pending == 1,"Turn waits for impact")
	f.advance(55)
	check(f.pending == 1 and f.effects.back().id == "attack","Attack starts before tail finishes")
	var hp := int(b.get_unit("enemy",0,0).hp)
	f.advance(150)
	check(b.get_unit("enemy",0,0).hp == hp,"Attack has no early damage")
	f.advance(60)
	check(b.get_unit("enemy",0,0).hp < hp,"Attack hits")
	for i in 80: f.advance(50)
	check(b.state.turn == 2 and not f.closing,"Round settled once")

func round_notices() -> void:
	game.start_battle("格兰芬多")
	var f := game.fx
	f.set_process(false)
	var b := game.battle
	var s := b.state
	s.turn = 11
	s.hands.enemy.clear()
	s.decks.enemy = ["S15","S15"]
	s.decks.player = ["P02"]
	s.discard.player = ["P04","M01","S06"]
	f.end_turn()
	f.advance(16)
	check(s.turn==12 and s.heroes.player==19 and s.heroes.enemy==19 and f.exhaustion_text=="魔法枯竭：巫师 -1 HP","Round twelve notice and simultaneous HP loss")
	check(f.reshuffle_until.player==f.now+600 and f.reshuffle_until.enemy<0,"Shuffle notice lasts 600 ms on the right side")
	f.advance(150)
	await shot("round12")
	f.advance(449)
	check(f.reshuffle_until.player>f.now,"Notice is visible at 599 ms")
	f.advance(1)
	check(f.reshuffle_until.player==f.now and f.exhaustion_until>f.now,"Shuffle expires independently at 600 ms")
	f.advance(500)
	s.turn = 15
	s.decks.enemy.clear()
	s.discard.enemy = ["S15","S15"]
	f.end_turn()
	f.advance(16)
	f.advance(150)
	check(s.turn==16 and f.exhaustion_text=="魔法枯竭：巫师 -2 HP" and f.reshuffle_until.enemy>f.now,"Round sixteen and opponent shuffle can appear together")
	await shot("round16")

func chain_feedback() -> void:
	start("S06")
	var f := game.fx
	var b := game.battle
	var s := b.state
	s.boards.enemy.clear()
	s.boards.enemy.append(b._new_unit("C11",0,0,"enemy"))
	f.advance(f.effects[0].hit + 1.0)
	check(f.chain_until < 0.0,"First spell does not start a chain")
	s.hands.player = ["S01"]
	s.mana.player = 10
	var second_action := b.commit_card("player",0,0)
	f.play(second_action)
	var echo: Dictionary = f.effects.back()
	f.advance(maxf(0.0,echo.start + echo.hit - f.now) + 1.0)
	check(f.chain_until == f.now + 600.0,"Spell chain queues a 600 ms golden notice")
	check(b.get_unit("enemy",0,0).is_empty(),"Second spell resolves with chain damage +1")
	await shot("chain")
	f.advance(599.0)
	check(f.now < f.chain_until,"Spell chain notice is still visible at 599 ms")
	f.advance(1.0)
	check(f.now == f.chain_until,"Spell chain notice ends exactly after 600 ms")
