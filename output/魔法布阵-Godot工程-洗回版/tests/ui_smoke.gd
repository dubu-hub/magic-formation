# Run with --script res://tests/ui_smoke.gd [-- <absolute screenshot directory>].
# All input goes through the viewport; no real save is loaded or written.
extends SceneTree

class PreviewGame extends "res://scripts/main.gd":
	func _load_progress() -> Dictionary:
		return GameEconomy.new_save(cards)
	func _save() -> void:
		pass

var game: PreviewGame
var output := ""
var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(passed: bool, message: String) -> void:
	checks += 1
	if not passed:
		failures += 1
		push_error(message)

func _find(action: String, index := 0) -> Button:
	var scope := game.dialog if is_instance_valid(game.dialog) else game.content
	for button in scope.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.get_meta("action", "") == action:
			if index == 0: return button
			index -= 1
	return null

func _move(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)

func _click(action: String, index := 0) -> void:
	var button := _find(action, index)
	_check(button != null and not button.disabled, "Missing or disabled: " + action)
	if not button or button.disabled: return
	var pos := button.get_global_transform() * (button.size / 2)
	_move(pos)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = pos
		event.global_position = pos
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await process_frame

func _shot(title: String, cursor := Vector2(10,10)) -> void:
	_move(game.stage.get_global_transform() * cursor)
	await process_frame
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(output.path_join(title+".png")) != OK:
		_check(false,"Could not save " + title)
	print(title, " ", image.get_size())

func _run() -> void:
	create_timer(100).timeout.connect(func(): push_error("Smoke test timed out"); quit(2))
	if OS.get_cmdline_user_args().size():
		output = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(output.path_join("细节"))
	game = PreviewGame.new()
	root.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	await _shot("01-主菜单")
	await _click("设置")
	await _shot("细节/游戏设置")
	await _click("关闭音效")
	_check(not game.sounds_on, "Sound toggle")
	await _click("返回")
	_check(not is_instance_valid(game.dialog), "Close dialog")
	await _shop()
	await _library()
	await _ranking()
	await _battle()
	game.queue_free()
	await process_frame
	await process_frame
	print("UI: %d/%d checks passed" % [checks - failures, checks])
	quit(1 if failures else 0)

func _shop() -> void:
	var data := game.save_data
	data.currency = 370
	data.shop = ["S12","P11","I06"]
	await _click("对角巷商店")
	await _shot("02-对角巷商店")
	await _click("购买呼神护卫")
	_check(data.shop_bought[0] and data.currency == 290 and data.collection.S12 == 1, "Purchase")
	await _click("打开高级邮包")
	_check(game.active_pack_animation and _find("收入收藏").disabled, "Reveal must finish before collection")
	await create_timer(1.3).timeout
	_check(not game.active_pack_animation and game.current_screen == "pack", "Premium pack")
	# Use fixed awards for a repeatable comparison against the illustrated design.
	data.currency = 130
	var sample := [{"id":"I02","gain":{"count":2,"dust":0}}, {"id":"S04","gain":{"count":1,"dust":0}},
		{"id":"I06","gain":{"count":1,"dust":0}}, {"id":"S12","gain":{"count":1,"dust":0}},
		{"id":"M01","gain":{"count":2,"dust":10}}]
	game.show_pack_result({"premium":true,"cards":sample})
	await create_timer(1.3).timeout
	await _shot("03-高级邮包")
	await _click("I06")
	_check(is_instance_valid(game.dialog), "Pack card click")
	await _click("关闭")
	await _click("收入收藏")
	await _click("打开普通邮包")
	await create_timer(1.1).timeout
	await _shot("细节/普通邮包")
	await _click("返回商店")
	data.currency = 0
	await _click("打开高级邮包")
	_check(game.current_screen == "shop" and is_instance_valid(game.toast), "Insufficient funds")
	data.currency = 100
	await _click("打开普通邮包")
	await _click("返回商店")
	_check(not game.active_pack_animation and game.current_screen == "shop", "Leave during reveal")
	await _click("返回")
	data.currency = 370
	data.daily = {"duels":1,"spells":5,"claimed":[true,false,false]}
	await _click("每日任务")
	await _shot("04-每日任务")
	var before := int(data.currency)
	await _click("领取")
	_check(data.daily.claimed[1] and data.currency == before+30 and not _find("领取"), "Task claim")
	await _click("返回")

func _library() -> void:
	game.save_data.currency = 130
	await _click("收藏与组牌")
	_check(game._library_ids().size() == 51 and not _find("神奇动物"), "Deck shows only main cards")
	await _shot("05-收藏与组牌")
	await _click("P01",1)
	_check(game.save_data.deck.size() == 14, "Remove deck card")
	await _click("P01")
	_check(game.save_data.deck.size() == 15, "Restore deck card")
	await _click("咒语")
	await _click("下一页")
	_check(game.library_filter == 2 and game.library_page == 1, "Deck pagination")
	await _shot("细节/分类组牌")
	await _click("卡牌图鉴")
	var ids := game._library_ids()
	_check(ids.size() == 63 and game.cards_by_id.keys().all(func(id): return id in ids), "Full album")
	await _shot("06-卡牌图鉴")
	await _click("S12")
	await _shot("细节/卡牌详情")
	var saved := game.save_data.duplicate(true)
	await _click("试放")
	_check(game.preview_spell=="S12", "Open isolated card preview")
	await _click("下一张")
	_check(game.preview_spell=="S13", "Preview first new spell")
	await _click("再次试放")
	await _click("返回图鉴")
	_check(game.save_data==saved and game.current_screen=="album" and game.fx==null,"Preview returns without progress changes")
	game._library_turn(15)
	await process_frame
	_check(_find("S15") != null, "Final partial album page")
	game._library_turn(0)
	await process_frame
	await _click("S12")
	await _click("关闭",1)
	for id in ids:
		game._show_card_detail(id)
		await process_frame
		var fits := false
		for label in game.dialog.find_children("*","Label",true,false):
			if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
				fits = label.size.x <= 458 and label.size.y <= 186 and label.text == game.cards_by_id[id].effect
		_check(fits,"Effect overflow: "+id)
	game._close_dialog()
	await _click("下一页")
	await _click("神奇动物")
	var animals := game._library_ids()
	_check(game.library_page == 0 and animals.size() == 12 and animals.all(func(id): return id.begins_with("C")), "Animal pages only")
	await _shot("细节/神奇动物图鉴")
	await _click("C03")
	await _shot("细节/蒲绒绒详情")
	await _click("关闭",1)
	await _click("下一页")
	await _click("下一页")
	_check(game.library_page == 2 and _find("C12") != null, "Last token page")
	await _click("C12")
	await _shot("细节/凤凰详情")
	await _click("关闭",1)
	await _click("物品卡")
	_check(game.library_page == 0 and game._library_ids().size() == 12, "Album filter")
	await _click("返回")
	_check(game.current_screen == "deck", "Return to deck from album")
	await _click("恢复推荐卡组")
	await _click("保存卡组")
	await _click("玩法指南")
	await _shot("07-玩法指南")
	await _click("卡牌图鉴")
	await _click("返回")
	_check(game.current_screen == "guide", "Return to guide from album")
	await _click("返回")

func _ranking() -> void:
	await _click("排行榜")
	await _shot("细节/暂无排名")
	var data := game.save_data
	data.stats = {"wins":7,"losses":2}
	data.matches = [{"date":"2026-12-14","won":true,"reward":60}]
	for i in 6:
		data.matches.append({"won":true,"date":"2026-12-15","reward":60,"turns":11-i,"hp":13+i,"spells":4+i%3})
	game.show_ranking()
	await _shot("08-本地排行榜")
	await _click("下一页")
	_check(game.history_page == 1, "Rank pagination")
	await _click("最近对局")
	_check(game.recent_matches and game.history_page == 0, "Recent results with old save")
	await _shot("细节/最近对局")
	await _click("返回")

func _battle() -> void:
	game.save_data = GameEconomy.new_save(game.cards)
	GameEconomy.sync_daily(game.save_data,game.cards)
	await _click("开始决斗")
	_check(game.current_screen == "battle", "Start battle")
	_check(game.battle.state.hands.player.size() == 5 and game.battle.state.hands.enemy.size() == 5, "Opening hand counts")
	_check(game.battle.state.mana_cap.player == 10 and game.battle.state.mana.player == 2,"Opening mana")
	await _shot("细节/决斗开局")
	var s := game.battle.state
	s.hands.player = ["P05"]
	s.mana.player = 4
	game.refresh_battle()
	await process_frame
	await _click("P05")
	await _click("player_0_0")
	_check(s.hands.player.size() == 1 and s.hands.player[0] in ["C01","C02","C03","C04"], "Luna gives a one-cost animal to hand")
	var token := str(s.hands.player[0])
	await _click(token)
	await _shot("细节/卢娜生成手牌")
	await _click("enemy_0_0")
	_check(s.mana.player == 2 and game.selected_hand == 0, "Animal cannot be played into enemy columns")
	await _click("player_0_1")
	_check(s.mana.player == 1 and game.battle.get_unit("player",0,1).get("id") == token, "Animal paid for and sent to rear")
	s.hands.player = ["C03","C04","C08"]
	s.mana.player = 5
	game.refresh_battle()
	await process_frame
	await _click("C03")
	await _click("player_0_0")
	_check(s.mana.player == 5 and game.selected_hand == 0, "Full column rejected without spending mana")
	await _click("player_2_1")
	_check(game.battle.get_unit("player",2,0).get("id") == "C03", "Rear click chooses free front first")
	await _shot("细节/动物上场")
	s.boards.player.clear()
	s.hands.player = ["P01","S12","M01","I03"]
	s.mana.player = 7
	s.heroes = {"player":18,"enemy":14}
	s.turn = 6
	s.boards.enemy.append(game.battle._new_unit("P06",0,0,"enemy"))
	s.boards.enemy[0].hp = 4
	game.refresh_battle()
	await process_frame
	_move(game.stage.get_global_transform() * Vector2(853,924))
	await process_frame
	_check(_find("预览S12") != null, "Hover preview")
	await _click("P01")
	_check(game.selected_hand == 0, "Select character")
	await _click("enemy_0_0")
	_check(s.mana.player == 7 and s.boards.player.is_empty(), "Reject enemy deployment")
	await _click("player_0_0")
	_check(s.boards.player.size() == 1 and s.mana.player == 4, "Place character")
	s.boards.player[0].hp = 3
	s.hands.player = ["P01","S12","M01","I03"]
	game.refresh_battle()
	await process_frame
	await _click("S12")
	await _shot("09-决斗场",Vector2(960,527))
	await _click("player_1_0")
	_check(game.spells_cast == 1 and s.mana.player == 0, "Summon")
	await _click("结束回合")
	await _settle()
	_check(s.turn == 7 and s.mana.player == 8 and s.mana_cap.player == 10, "Recover eight mana on turn seven after spending all seven")
	await _click("暂停决斗")
	await _click("战况记录")
	_check(game.dialog.z_index > 3 and not game.content.can_process(), "Modal covers and blocks hand")
	await _shot("细节/战况记录")
	await _click("继续决斗")
	s.hands.player = ["P01","S12","M01","I03","P04","P09","S01","I04"]
	if game.battle.slot_free("enemy",2,1): s.boards.enemy.append(game.battle._new_unit("P07",2,1,"enemy"))
	var discarded := int(s.discard.player.size())
	game.battle._draw("player")
	game.refresh_battle()
	_check(s.hands.player.size() == 8 and s.discard.player.size() == discarded+1 and "S12" in s.discard.player,"Full hand discards one more card after the resolved spell")
	await _shot("细节/满手牌")
	s.heroes.enemy = 1
	s.heroes.player = 12
	s.turn = 9
	s.boards.enemy = []
	game.save_data.daily.spells = 5
	await _click("结束回合")
	await _settle()
	_check(game.current_screen == "result" and game.result_reward.total == 140, "First win")
	await _shot("10-首胜结算")
	await _click("再来一局")
	game.battle.state.heroes.player = 1
	game.battle.state.boards.enemy.append(game.battle._new_unit("P03",2,0,"enemy"))
	await _click("结束回合")
	await _settle()
	_check(game.current_screen == "result" and game.result_reward.total == 20, "Loss")
	await _shot("细节/败北结算")
	await _click("返回主菜单")
	await _click("开始决斗")
	await _click("暂停决斗")
	await _click("撤退回大厅")
	_check(game.current_screen == "menu" and game.save_data.matches.size() == 2, "Retreat without rewards")

func _settle() -> void:
	for i in 750:
		if game.current_screen != "battle" or (not game.fx.closing and game.fx.pending == 0 and game.battle.state.winner == ""): return
		game.fx.advance(16)
		await process_frame
	_check(false,"Turn failed to settle")
