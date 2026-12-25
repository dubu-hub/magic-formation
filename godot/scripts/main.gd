extends "res://scripts/folio_ui.gd"

const CATEGORIES := ["全部", "伙伴", "咒语", "魔药", "物品", "神奇动物"]
const TYPES := ["", "character", "spell", "potion", "item", "creature"]
const TAB_SKINS := ["red", "wine", "blue", "teal", "plum", "gold"]
const TARGETS := {
	"enemy_column": "敌方一列", "ally_column": "我方一列", "self_column": "我方一列",
	"any_column": "任意一列", "global": "全场"
}
const Rules := preload("res://scripts/game_rules.gd")
const Daily := preload("res://scripts/daily_challenge.gd")
const TrialScreens := preload("res://scripts/trial_screens.gd")
const HonorScreens := preload("res://scripts/honor_screens.gd")
const PrebattleScreens := preload("res://scripts/prebattle_screens.gd")
const DUEL := preload("res://scripts/duel_view.gd")
const BILIBILI_UID := "388214644"
const BILIBILI_URL := "https://space.bilibili.com/%s" % BILIBILI_UID

var cards: Array = []
var cards_by_id: Dictionary = {}
var save_data: Dictionary = {}
var current_screen := "menu"
const Feedback := preload("res://scripts/duel_feedback.gd")
var fx: Feedback
var preview_spell := ""
var battle: BattleEngine
var selected_hand := -1
var battle_finished := false
var spells_cast := 0
var result_reward: Dictionary = {}
var active_pack_animation := false
var library_filter := 0
var library_page := 0
var album_origin := "guide"
var history_page := 0
var recent_matches := false
var battle_mode := "normal"
var trial_ui: TrialScreens
var honor_ui: HonorScreens
var prebattle_ui: PrebattleScreens
var score := preload("res://scripts/score_player.gd").new()
var music_on := true
var speaker: TextureRect
var current_version := "0.1.1"

func _ready() -> void:
	_setup_ui()
	current_version = str(ProjectSettings.get_setting("application/config/version", current_version))
	cards = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	cards_by_id = GameEconomy.card_map(cards)
	save_data = _load_progress()
	music_on = bool(save_data.get("music_on", true))
	sounds_on = bool(save_data.get("sounds_on", true))
	muted = bool(save_data.get("muted", false))
	add_child(score)
	trial_ui = TrialScreens.new(self)
	honor_ui = HonorScreens.new(self)
	prebattle_ui = PrebattleScreens.new(self)
	show_menu()

func _load_progress() -> Dictionary:
	return GamePersistence.load_save(cards)

func _save() -> void:
	GamePersistence.save(save_data)

func _enter(screen: String, title := "", money := false) -> void:
	if screen != "battle":
		_clear_feedback()
		preview_spell = ""
	current_screen = screen
	_sync_music()
	active_pack_animation = false
	_page("home" if screen == "menu" else screen)
	if not title.is_empty():
		_heading(title)
		_back("返回",show_menu)
	if money: _balance(int(save_data.currency))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(dialog):
			if bool(dialog.get_meta("modal_lock", false)):
				return
			_close_dialog()
			return
		match current_screen:
			"menu": _settings()
			"battle":
				if preview_spell != "": _render_album()
				elif selected_hand >= 0: _select_hand(selected_hand)
				else: _pause_battle()
			"album": _leave_album()
			"pack": show_shop()
			"daily": show_menu()
			"trials": show_menu()
			"trial_detail": trial_ui.open_map()
			"honors": show_menu()
			"result":
				if battle_mode == "trial": trial_ui.open_map()
				else: show_menu()
			_: show_menu()
	elif not is_instance_valid(dialog) and current_screen in ["deck","album"]:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: _library_turn(library_page+1)
			if event.button_index == MOUSE_BUTTON_WHEEL_UP: _library_turn(library_page-1)

func show_menu() -> void:
	selected_hand = -1
	GameEconomy.sync_daily(save_data,cards)
	var unlocked := GameHonors.evaluate(save_data,cards_by_id)
	_save()
	_enter("menu")
	_balance(int(save_data.currency),1499,106)
	_text(left_area,"学家多酒团队 · v%s" % current_version,490,662,21,GOLD,1,true,650,true)
	var audio := _icon(header_right,"music","切换声音",1684,106,_toggle_mute)
	speaker = audio.get_child(0)
	_update_speaker()
	_icon(header_right,"settings","设置",1780,106,_settings)
	var daily := Daily.for_today()
	# Right-aligned to the settings icon above it: both right edges land at x=1822.
	var daily_button := _action(header_right,"每日挑战",1720,200,204,62,show_daily_challenge,27,"gold",3)
	var daily_note := "今日环境：%s" % daily.environment
	var best_today := GameEconomy.daily_best(save_data, daily.date)
	if best_today > 0: daily_note += " · 最佳 %d 回合" % best_today
	daily_button.tooltip_text = daily_note
	_action(left_area,"开始决斗",226,731,276,102,start_battle,40,"red",5)
	_action(left_area,"对角巷商店",510,731,252,92,show_shop,33,"teal",3)
	var trial_button := _action(left_area,"禁林试炼",779,731,244,92,trial_ui.open_map,33,"teal",4)
	trial_button.tooltip_text = "禁林试炼 · 五关羊皮纸地图"
	_image(left_area,"twinkle",340,682,54)
	var entries := [
		["收藏与组牌","cards",show_deck], ["每日任务","letter",show_tasks],
		["排行榜","cup",show_ranking], ["玩法指南","book",show_guide],
		["荣誉室","honor_medal",show_honors]
	]
	for i in entries.size():
		var item: Array = entries[i]
		var button := _hit(left_area,item[0],157+i*167,913,162,148,item[2])
		_image(button,item[1],81,49,85,85)
		_text(button,item[0],81,120,26,CREAM,2,true,158)
		if i == 1 and _claimable() > 0:
			_image(button,"twinkle",117,24,42)
	if bool(save_data.get("features_unlocked", false)):
		honor_ui.announce(unlocked)
	_show_feature_gate()

func _show_feature_gate() -> void:
	if bool(save_data.get("features_unlocked", false)):
		return
	var p := _popup("关注解锁全部功能",860,560,false)
	_text(p,"关注 UP 主，解锁全部功能",430,145,36,INK,2,true,700,true)
	_text(p,"学家多酒团队",430,205,27,SEPIA,2,false,700,true)
	_text(p,"B站 ID：%s" % BILIBILI_UID,430,255,28,TEAL,1,true,700,true)
	_text(p,"请先打开主页完成关注，再点击解锁。\n游戏无法直接读取 B 站关注状态。",430,326,23,INK,1,false,700,true)
	_text(p,"不上传任何游戏数据，仅在本机保存解锁状态。",430,386,19,SEPIA,1,false,700,true)
	_action(p,"打开 B 站主页",220,475,280,72,_open_bilibili,28,"teal",2)
	_action(p,"我已关注，解锁全部功能",640,475,380,72,_unlock_features,24,"red",2)

func _open_bilibili() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.open('%s', '_blank')" % BILIBILI_URL)
	else:
		var result := OS.shell_open(BILIBILI_URL)
		if result != OK:
			_toast("无法打开 B 站主页，请手动搜索 ID：%s" % BILIBILI_UID,"bad")

func _unlock_features() -> void:
	save_data["features_unlocked"] = true
	_save()
	_close_dialog()
	_toast("已解锁全部功能，祝你决斗愉快！")

func show_trials() -> void:
	trial_ui.open_map()

func show_trial_detail(index: int) -> void:
	trial_ui.open_detail(index)

func show_honors() -> void:
	honor_ui.open()

func _sync_music() -> void:
	score.select(current_screen == "battle" and preview_spell.is_empty(), music_on and not muted)

func _update_speaker() -> void:
	if not is_instance_valid(speaker): return
	var quiet := muted or not (music_on or sounds_on)
	speaker.texture = preload("res://assets/ui/muted.webp") if quiet else preload("res://assets/ui/music.webp")
	speaker.get_parent().tooltip_text = "恢复声音" if quiet else "全部静音"

func _save_audio() -> void:
	save_data.merge({"music_on":music_on, "sounds_on":sounds_on, "muted":muted}, true)
	_save()
	_sync_music()
	_update_speaker()
	if is_instance_valid(dialog): _settings()

func _toggle_mute() -> void:
	if not (music_on or sounds_on):
		music_on = true
		sounds_on = true
		muted = false
	else:
		muted = not muted
	_save_audio()
	if not muted: _click()

func _set_channel(music: bool) -> void:
	if muted:
		music_on = music
		sounds_on = not music
		muted = false
	elif music: music_on = not music_on
	else: sounds_on = not sounds_on
	_save_audio()
	if not music and sounds_on: _click()

func _settings() -> void:
	var p := _popup("游戏设置",800,616)
	var windowed := get_window().mode == Window.MODE_WINDOWED
	var rows := [
		["背景音乐", "关闭音乐" if music_on and not muted else "开启音乐", _set_channel.bind(true)],
		["操作音效", "关闭音效" if sounds_on and not muted else "开启音效", _set_channel.bind(false)],
		["画面显示", "全屏显示" if windowed else "窗口显示", _toggle_window]
	]
	for i in rows.size():
		var y := 146+i*119
		_left(p,rows[i][0],122,y,31,INK)
		_action(p,rows[i][1],556,y,246,65,rows[i][2],27,"teal" if not rows[i][1].begins_with("开启") else "wine")
		if i < 2: _rule(p,400,y+60,568)
	_action(p,"返回",400,515,276,76,_close_dialog,31,"trim_red")

func _toggle_window() -> void:
	if _view != null:
		_view.fullscreen()
		_close_dialog()
		return
	var window := get_window()
	window.mode = Window.MODE_FULLSCREEN if window.mode == Window.MODE_WINDOWED else Window.MODE_WINDOWED
	_settings()

# Daily shop and mail ----------------------------------------------------------
func _price(parent: Control, x: float, y: float, amount: int, callback: Callable, name_text: String, skin := "red") -> void:
	var w := 222 if skin == "red" else 190
	var h := 77 if skin == "red" else 66
	var button := _hit(parent,name_text,x,y,w,h,callback)
	if skin == "red": _image(button,"price",w/2.0,h/2.0)
	else: _plate(button,w/2.0,h/2.0,w,h,skin)
	_image(button,"coin",w/2.0-(35 if amount>=100 else 25),h/2.0-3,h*.87)
	_amount(button,str(amount),w/2.0+32,h/2.0-3,roundi(h*.46),CREAM,true)

func show_shop() -> void:
	GameEconomy.sync_daily(save_data,cards)
	_save()
	_enter("shop","对角巷商店",true)
	_heading("今日单卡",642,241,43,256,left_area)
	for i in 3:
		var id := str(save_data.shop[i])
		var card: Dictionary = cards_by_id[id]
		var x := 300+i*342
		var bought := bool(save_data.shop_bought[i])
		if card.legend and not bought: _image(left_area,"legend_aura",x,532)
		var holder := _card(left_area,id,x,532,280,_show_card_detail.bind(id),0,bought)
		if card.legend:
			if not bought:
				_image(holder,"twinkle",11,25,73)
				_image(holder,"twinkle",273,388,93)
			_image(holder,"ribbon",226,47)
			_text(holder,"传",226,14,25,CREAM,0,true)
			_text(holder,"说",226,44,25,CREAM,0,true)
		if bought:
			_banner(left_area,"已售出",x,844,222,77,30,"wine")
		else:
			_price(left_area,x,844,GameEconomy.price(card),_buy_shop_card.bind(i),"购买"+str(card.name))
	_text(left_area,"每日 00:00 更新 3 张 · 1–4 费 20/40/60/80 G · 普通 5 费 120 G",642,943,23,GOLD,2,true)
	_text(left_area,"传说卡 300 G · 神奇动物 20–80 G · P13 每套卡组限 1 张",642,978,22,GOLD,1,true)
	_banner(right_area,"猫头鹰邮局",1514,234,412,82,36)
	_text(right_area,"普通邮包",1636,339,37,INK,4)
	_text(right_area,"随机获得 3 张卡牌",1636,400,24,INK,0,false,282,true)
	_price(right_area,1636,498,100,_open_pack.bind(false),"打开普通邮包","teal")
	_text(right_area,"高级邮包",1636,623,37,INK,4)
	_text(right_area,"随机获得 5 张卡牌",1636,684,24,INK,0,false,282,true)
	_text(right_area,"至少 1 张不低于 4 费",1636,722,23,INK,0,false,282,true)
	_price(right_area,1636,794,250,_open_pack.bind(true),"打开高级邮包","plum")
	_text(right_area,"收藏同名最多 2 张，超出自动分解为加隆",1514,897,23,SEPIA,0,false,490)

func _buy_shop_card(index: int) -> void:
	var r := GameEconomy.buy_shop_card(save_data,index,cards_by_id)
	if not r.ok:
		_toast(r.message,"bad")
		return
	var unlocked := GameHonors.evaluate(save_data,cards_by_id)
	show_shop()
	if int(r.gain.dust)>0: _toast("重复卡已分解，获得 +%d 加隆" % int(r.gain.dust))
	else: _toast("已购入 %s，收藏数量 %d / 2" % [cards_by_id[r.id].name,int(r.gain.count)])
	honor_ui.announce(unlocked)

func _open_pack(premium: bool) -> void:
	if active_pack_animation: return
	var r := GameEconomy.open_pack(save_data,premium,cards,cards_by_id)
	if not r.ok:
		_toast(r.message,"bad")
		return
	var unlocked := GameHonors.evaluate(save_data,cards_by_id)
	r["honors_unlocked"] = unlocked
	_save()
	show_pack_result(r)
	honor_ui.announce(unlocked)

func show_pack_result(result: Dictionary) -> void:
	_enter("pack","",true)
	active_pack_animation = true
	_heading("高级邮包" if result.premium else "普通邮包")
	_back("返回商店",show_shop)
	var envelope := "royal_" if result.premium else "normal_"
	_image(content,envelope+"back",960,720)
	var outcomes: Array = result.cards
	var dust := 0
	var spread := 319 if result.premium else 382
	var order := [0,4,1,3,2] if result.premium else [0,2,1]
	for index in order:
		var id := str(outcomes[index].id)
		var gain: Dictionary = outcomes[index].gain
		var offset: int = index - (outcomes.size() >> 1)
		var distance := absi(offset)
		var w := [280,260,246][distance] as int
		var dest := Vector2(960+offset*spread,[390,420,479][distance])
		var card := _card(content,id,960,740,w,_show_card_detail.bind(id),0,false,cards_by_id[id].legend) as Button
		var badge := "新卡"
		var tint := "red"
		if gain.dust > 0:
			badge = "分解 +%d G" % int(gain.dust)
			tint = "plum"
			dust += int(gain.dust)
		elif cards_by_id[id].legend:
			badge = "传说"
			tint = "gold"
		elif gain.count > 1:
			badge = "收藏 ×2"
			tint = "teal"
		_banner(card,badge,w/2.0,w*1.5+19,180 if badge.length()>3 else 144,52,24,tint,1)
		if cards_by_id[id].legend:
			_image(card,"twinkle",13,11,85)
			_image(card,"twinkle",w-9,w*1.5-25,82)
			if tint == "gold":
				for side in [-1,1]: _image(card,"twinkle",w/2.0+side*47,w*1.5+17,38)
		card.scale = Vector2.ONE*.37
		card.modulate.a = 0
		card.disabled = true
		var fly := card.create_tween()
		fly.tween_interval(0.12*index+0.10)
		fly.set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		fly.tween_property(card,"position",dest-card.size/2,0.52)
		fly.tween_property(card,"rotation_degrees",offset*6.0,0.52)
		fly.tween_property(card,"scale",Vector2.ONE,0.52)
		fly.tween_property(card,"modulate:a",1.0,0.24)
		fly.chain().tween_callback(card.set_disabled.bind(false))
	_image(content,envelope+"front",960,720)
	var collect := _action(content,"收入收藏",960,970,322,74,show_shop,34,"trim_red",5)
	_disable(collect)
	# Tie callbacks to the page, so backing out never updates a freed button.
	var reveal := content.create_tween()
	reveal.tween_interval(0.66+0.12*(outcomes.size()-1))
	reveal.tween_callback(func():
		active_pack_animation = false
		collect.disabled = false
		collect.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		collect.modulate = Color.WHITE
		if dust > 0:
			_banner(content,"重复卡已分解，获得 +%d 加隆" % dust,1440,868,672,65,23,"teal",1)
			_image(content,"coin",1162,868,56))

func _claimable() -> int:
	var count := 0
	for i in 3:
		if GameEconomy.task_complete(save_data,i) and not save_data.daily.claimed[i]: count += 1
	return count

func show_tasks() -> void:
	GameEconomy.sync_daily(save_data,cards)
	_enter("tasks","每日任务",true)
	_text(left_area,"本地 00:00 刷新",448,978,27,GOLD,4,true)
	_banner(right_area,"今日委托",1303,231,449,91,40)
	for i in 3:
		var y := 382+i*185
		var progress := GameEconomy.task_progress(save_data,i)
		var title := "累计打出 5 张咒语卡" if i==1 else str(GameEconomy.TASKS[i])
		_left(right_area,title,1043,y-27,33,INK,410)
		_left(right_area,"进度",1044,y+38,25,SEPIA)
		_left(right_area,"%d / %d" % [progress.current,progress.target],1117,y+38,26)
		_left(right_area,"+30",1311,y+36,29,RED)
		if save_data.daily.claimed[i]:
			var stamp := _group(right_area,1584,y,226,102)
			stamp.rotation_degrees = -7
			_image(stamp,"stamp",113,51)
			_text(stamp,"已领取",113,51,30,TEAL,4)
		elif GameEconomy.task_complete(save_data,i):
			_action(right_area,"领取",1583,y,204,74,_claim_task.bind(i),32)
		else:
			_text(right_area,"·  进行中  ·",1584,y,29,SEPIA,3)
	_action(right_area,"前往决斗",1303,879,332,79,start_battle,33,"trim_teal",5)

func _claim_task(index: int) -> void:
	var r := GameEconomy.claim_task(save_data,index)
	if not r.ok: return
	var unlocked := GameHonors.evaluate(save_data,cards_by_id)
	_save()
	show_tasks()
	_toast("任务完成，获得 +%d 加隆" % int(r.reward))
	honor_ui.announce(unlocked)

func show_daily_challenge() -> void:
	GameEconomy.sync_daily(save_data,cards)
	_enter("daily","每日挑战",true)
	var info := Daily.for_today()
	var best := GameEconomy.daily_best(save_data,info.date)
	_text(content,"%s   ·   每日 00:00 刷新" % info.date,960,170,24,GOLD,2,true)
	_paper(content,533,613,846,736)
	_paper(content,1387,613,846,736)
	_banner(content,"今日固定环境",533,250,444,80,34)
	_banner(content,"对手固定流派",1387,250,444,80,34)
	_landscape(content,GameTrials.STAGES.map(func(stage): return stage.environment).find(info.environment),533,514,564)
	_section(content,info.environment,533,772,584,43)
	_text(content,Rules.ENVIRONMENT_DETAILS[info.environment],533,864,28,INK,0,false,692,true)
	_section(content,info.ai_style,1387,369,608,41)
	_text(content,Rules.AI_STYLE_DESCRIPTIONS[info.ai_style],1387,440,26,INK,0,false,694,true)
	_rule(content,1387,510,654)
	_left(content,"挑战奖励",1086,583,28,SEPIA)
	_image(content,"coin",1395,583,62)
	_text(content,"胜利额外 +80 G",1550,581,32,RED,1)
	_left(content,"今日最佳",1086,671,28,SEPIA)
	_text(content,"%d 回合" % best if best > 0 else "尚未通关",1534,668,32,INK,2)
	_rule(content,1387,733,654)
	_text(content,"当前卡组  %d / 15 张" % save_data.deck.size(),1387,794,25,TEAL,2)
	_action(content,"开始挑战",1387,883,408,86,request_daily_battle,37,"trim_red",5)

# Collection, deck and illustrated index ------------------------------------
func _library_ids() -> Array:
	var ids := []
	if current_screen == "album" and library_filter == 0:
		# The bound spreads start with the four art-direction samples, then one of each type.
		for page in 12:
			var item := [3,1,2][page] as int if page < 3 else page+1
			ids.append_array(["P%02d" % (page+1),"S%02d" % (12 if page==0 else page),
				"M%02d" % (page+1),"I%02d" % item])
		# Keep the original wildlife spreads intact, then group the expansion
		# cards by theme. The last spread holds the chest, wolf and transformed cat.
		for card in cards:
			if card.type == "creature" and card.id != "C14": ids.append(card.id)
		for id in ["S13", "S14", "S15", "P13", "I13", "C13", "C14"]:
			if cards_by_id.has(id) and id not in ids: ids.append(id)
		for card in cards:
			if card.id not in ids: ids.append(card.id)
	else:
		var unowned := []
		for card in cards:
			if current_screen == "deck" and not GameEconomy.is_collectible(card): continue
			if library_filter and card.type != TYPES[library_filter]: continue
			if current_screen == "deck" and not GameEconomy.collection_count(save_data,card.id):
				unowned.append(card.id)
			else:
				ids.append(card.id)
		ids.append_array(unowned)
	return ids

func _library_turn(page: int) -> void:
	var per_page := 3 if current_screen == "deck" else 4
	if page < 0 or page*per_page >= _library_ids().size(): return
	library_page = page
	if current_screen == "deck": _render_deck()
	else: _render_album()

func _choose_category(index: int) -> void:
	library_filter = index
	_library_turn(0)

func _tabs(compact: bool) -> void:
	for i in CATEGORIES.size():
		var selected := i == library_filter
		var title := str(CATEGORIES[i]) + ("卡" if not compact and i>0 and TYPES[i] != "creature" else "")
		var tab: Button
		if compact:
			tab = _action(content,title,[137,225,313,401,489,599][i],341 if selected else 346,124 if i==5 else 80,44,_choose_category.bind(i),22,"red" if selected else "teal",1)
		else:
			tab = _action(content,title,960+(i-2.5)*253,185 if selected else 192,231,75,_choose_category.bind(i),31,TAB_SKINS[i],2)
		if selected and compact:
			_image(tab,"twinkle",tab.size.x-10,5,32)
		elif selected:
			for side in [-1,1]:
				_image(tab,"twinkle",tab.size.x*(0.5+side*.34),tab.size.y*.47,40)
		else:
			tab.self_modulate = Color(0.85,0.78,0.65)
			tab.get_child(0).modulate = Color(0.82,0.78,0.73)

func show_deck() -> void:
	library_filter = 0
	library_page = 0
	_render_deck()

func _render_deck() -> void:
	_enter("deck","收藏与组牌",true)
	_banner(content,"我的收藏",376,213,378,74,35)
	_banner(content,"当前决斗卡组",1289,213,506,74,35)
	_text(content,"%d 种可收藏卡  ·  点选加入卡组" % cards.filter(GameEconomy.is_collectible).size(),376,288,23,SEPIA,1)
	_tabs(true)
	var ids := _library_ids()
	var start := library_page*3
	for i in mini(3,ids.size()-start):
		var id := str(ids[start+i])
		var count := GameEconomy.collection_count(save_data,id)
		var x := 183+193*i
		var action := _add_to_deck.bind(id) if count else _show_card_detail.bind(id)
		var holder := _card(content,id,x,515,171,action,2*(i-1),count==0)
		holder.tooltip_text = str(cards_by_id[id].name) + (" · 加入卡组" if count else " · 尚未收藏")
		var skin := str(TAB_SKINS[TYPES.find(cards_by_id[id].type)])
		_banner(content,"收藏 %d / 2" % count,x,681,155,42,21,skin,1)
	_pager(content,376,753,library_page,ceili(ids.size()/3.0),_library_turn,.8)
	_action(content,"卡牌图鉴",376,830,265,60,show_album,26,"teal")
	var deck: Array = save_data.deck
	_text(content,"点选卡牌移出卡组",1190,285,23,SEPIA,1)
	_text(content,"%d / 15 张" % deck.size(),1446,285,24,TEAL if deck.size()==15 else RED,1)
	for i in 15:
		var x := 870+210*(i%5)
		var y := 395+165*floori(i/5.0)
		if i >= deck.size():
			var empty := _group(content,x,y,100,150)
			_fill(empty,_box(Color("#75432623"),Color("#89512077")))
			_text(empty,"空位",50,75,22,SEPIA,2)
			continue
		var id := str(deck[i])
		var holder := _card(content,id,x,y,100,_remove_from_deck.bind(i))
		holder.tooltip_text = str(cards_by_id[id].name)+" · 移出卡组"
		if GameEconomy.deck_count(save_data,id) > 1:
			_banner(holder,"×2",98,15,49,30,18,"teal",0)
	_action(content,"恢复推荐卡组",1097,842,344,61,_reset_deck,25,"trim_teal",2)
	_action(content,"保存卡组",1481,842,328,61,show_menu,26,"trim_red")
	_text(content,"卡组 15 张   ·   同名卡最多收藏、携带 2 张，P13 每套限 1 张   ·   超出收藏上限自动分解",960,951,23,CREAM,1)
	_text(content,"分解返还",207,997,24,GOLD,2)
	var values := ["1 费 · 5 G","2 费 · 10 G","3 费 · 15 G","4 费 · 25 G","普通 5 费 · 40 G","传说 5 费 · 100 G"]
	for i in values.size(): _text(content,values[i],456+i*255,995,21,CREAM,1)

func _add_to_deck(id: String) -> void:
	if not GameEconomy.is_collectible(cards_by_id.get(id, {})):
		_toast("这张卡不能加入卡组。","bad")
		return
	var have := GameEconomy.collection_count(save_data,id)
	var n := GameEconomy.deck_count(save_data,id)
	var limit := int(cards_by_id[id].get("deckLimit", 2))
	if have <= 0:
		_toast("还没有这张卡，去商店获取吧。","bad")
	elif save_data.deck.size()>=15:
		_toast("卡组已满，请先点选右边的一张卡移除。","bad")
	elif n>=limit:
		_toast("这张卡每套卡组最多 %d 张。" % limit,"bad")
	elif n>=2 or n>=have:
		_toast("同名卡最多 2 张，且不能超过收藏数量。","bad")
	else:
		save_data.deck.append(id)
		_save()
		_render_deck()

func _remove_from_deck(index: int) -> void:
	if index<0 or index>=save_data.deck.size(): return
	save_data.deck.remove_at(index)
	_save()
	_render_deck()

func _reset_deck() -> void:
	save_data.deck = GameEconomy.INITIAL_DECK.duplicate()
	_save()
	show_deck()

func show_album() -> void:
	album_origin = current_screen
	library_page = 0
	library_filter = 0
	_render_album()

func _leave_album() -> void:
	if album_origin == "deck": show_deck()
	else: show_guide()

func _render_album() -> void:
	_enter("album")
	_back("返回",_leave_album)
	_heading("卡牌图鉴",960,89,57)
	var ids := _library_ids()
	_text(header_right,"共 %d 张" % ids.size(),1682,100,29,CREAM,3,true)
	_tabs(false)
	for side in 2:
		var title := "伙伴与咒语" if side==0 else "魔药与物品"
		var first: Dictionary = cards_by_id[ids[library_page*4]]
		if library_filter:
			title = CATEGORIES[library_filter] + ("卡" if side == 0 else "图鉴")
		elif first.type == "creature":
			title = "神奇动物" if side == 0 and library_page == 12 else ("变形衍生物" if side == 0 else "对局衍生物")
		elif library_page >= 12 and first.id == "S13":
			title = "不可饶恕咒" if side == 0 else "扩充伙伴与咒语"
		elif library_page >= 12 and first.id == "I13":
			title = "神奇道具与衍生物" if side == 0 else "狼人与变形猫"
		_text(content,title,530+860*side,298,30,SEPIA,6)
	for i in mini(4,ids.size()-library_page*4):
		var id := str(ids[library_page*4+i])
		_card(content,id,[348,724,1196,1572][i],600,340,_show_card_detail.bind(id))
	_pager(content,960,917,library_page,ceili(ids.size()/4.0),_library_turn)

func _card_info(id: String) -> Dictionary:
	if cards_by_id.has(id): return cards_by_id[id]
	if is_instance_valid(battle) and battle != null:
		var runtime := battle.get_card(id)
		if not runtime.is_empty(): return runtime
	return {}

func _show_card_detail(id: String) -> void:
	var card: Dictionary = _card_info(id)
	if card.is_empty(): return
	var p := _popup("卡牌详情",1120,806)
	_card(p,id,296,424,434)
	_text(p,card.name,801,184,42,INK,2,false,474)
	var summary := "%s  ·  %d 费%s" % [card.category,int(card.cost),"  ·  传说" if card.legend else ""]
	_banner(p,summary,801,270,392,65,24,"wine",1)
	var target := "我方空位" if card.type == "character" and id != "P09" else str(TARGETS.get(card.target, "我方一列"))
	if card.type == "creature": target = "我方任意空位（前排 / 后排）"
	elif id in ["P09", "S12"]: target = "我方一列，前排优先"
	_text(p,"目标："+target,801,352,25,SEPIA,2)
	# Size the paragraph before a long effect can set a single-line minimum width.
	var description := _text(p,"",0,0,28,INK,0,false,0,true)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size = Vector2(458,186)
	description.position = Vector2(572,384)
	description.text = card.effect
	# Long rules (P07, M04) may use five lines; keep the paragraph inside its box.
	var body_size := 28
	while description.get_line_count() > 4 and body_size > 21:
		body_size -= 1
		description.add_theme_font_size_override("font_size", body_size)
	if card.type == "creature":
		_text(p,"攻击 %d   ·   生命 %d" % [card.attack,card.health],801,576,27,TEAL,2)
		if card.get("isToken", false):
			_text(p,"临时衍生物   ·   不可收藏   ·   对局结束消失",801,621,22,SEPIA,1)
		else:
			_text(p,"已收藏  %d / 2   ·   可直接部署到前排或后排" % GameEconomy.collection_count(save_data,id),801,621,22,SEPIA,1)
	else:
		var owned_line := "已收藏  %d / 2" % GameEconomy.collection_count(save_data,id)
		if id == "P13": owned_line += "   ·   每套卡组最多 1 张"
		_text(p,owned_line,801,607,24,TEAL,1)
	if current_screen == "album" and (card.type == "spell" or id == "I08"):
		_action(p,"试放",687,700,203,68,_try_card.bind(id),28,"trim_teal")
		_action(p,"关闭",913,700,203,68,_close_dialog,28,"trim_red")
	else: _action(p,"关闭",801,700,260,68,_close_dialog,28,"trim_red")

func show_guide() -> void:
	_enter("guide","玩法指南")
	_action(header_right,"卡牌图鉴",1690,103,235,64,show_album,27,"teal")
	_action(header_right,"学院与环境",1392,103,260,64,_show_rules_digest,26,"teal")
	_text(content,"战场与站位",533,283,40,INK,5)
	_text(content,"回合流程",1385,283,40,INK,5)
	var lines := ["神奇动物可部署到任意我方空位；同名临时衍生物限 2 只。","驻场单位每回合普攻一次，优先打同列前排。","开局先随机刷新环境，再选学院被动；第 2 张伤害咒语可连锁。","点沙漏后依次结算攻击、延迟和持续效果。"]
	for i in lines.size(): _text(content,lines[i],527,751+i*48,27,INK,1)
	var steps := [
		["开局与抽牌","卡组 15 张。先手起手 4 张，后手 5 张。","前 5 回合各抽 1 张，第 6 回合起各抽 2 张。"],
		["手牌与弃牌","手牌上限 8 张，满手时新抽的牌直接弃掉。","牌库空时，先把弃牌洗回牌库再抽牌。"],
		["魔力与施法","魔力结转，依次恢复 2、3、4…点，上限 10 点。","每额外获得 1 张手牌补 1 点魔力，可连续出牌。"],
		["魔法枯竭","第 12 回合起，双方巫师每回合各失 1 点生命。","第 16 回合起各失 2 点，生命归零即落败。"]]
	for i in steps.size():
		var y := 370+128*i
		_left(content,steps[i][0],1173,y,31,SEPIA)
		for j in 2: _left(content,steps[i][j+1],1173,y+41+j*32,23,INK,548,true)
	_action(content,"开始决斗",1387,892,305,73,start_battle,31,"trim_red",4)

func _show_rules_digest() -> void:
	var p := _popup("规则进阶",1320,820)
	_text(p,"四大学院被动",330,105,32,TEAL,4)
	for i in Rules.ACADEMIES.size():
		var house: String = Rules.ACADEMIES[i]
		var y := 152.0 + i * 112.0
		_text(p,house,330,y,28,INK,3)
		_text(p,Rules.ACADEMY_DETAILS[house],330,y+50,21,SEPIA,0,false,520,true)
	_text(p,"每局开始先随机刷新环境，再四选一学院被动，本地记住上次学院。",330,632,21,INK,1,false,540,true)
	_text(p,"每局随机环境",990,105,32,TEAL,4)
	for i in Rules.ENVIRONMENTS.size():
		var env: String = Rules.ENVIRONMENTS[i]
		var y := 150.0 + i * 82.0
		_text(p,env,990,y,26,INK,3)
		_text(p,Rules.ENVIRONMENT_DETAILS[env].replace("\n"," "),990,y+30,20,SEPIA,0,false,520,true)
	_text(p,"咒语连锁",990,502,30,TEAL,4)
	_text(p,"同回合第 2 张咒语若为伤害型，伤害 +1，每回合限 1 次。",990,541,21,INK,0,false,530,true)
	_text(p,"AI 流派与每日挑战",990,613,30,TEAL,4)
	_text(p,"每局随机一个 AI 流派，使用固定 15 张卡组。\n每日挑战固定环境、AI 流派与随机种子；胜利额外 +80 G，并本地记录最佳回合数。",990,652,21,INK,0,false,530,true)
	_action(p,"关闭",660,758,260,62,_close_dialog,27,"trim_red")

# Rank completed victories; old saves without round details remain in the history view.
func show_ranking() -> void:
	recent_matches = false
	_history_turn(0)

func _switch_history() -> void:
	recent_matches = not recent_matches
	_history_turn(0)

func _history_turn(page: int) -> void:
	history_page = page
	_enter("ranking","本地排行榜")
	_action(header_right,"最佳战绩" if recent_matches else "最近对局",1682,100,235,64,_switch_history,26,"teal")
	var history: Array = save_data.matches
	var wins := history.filter(func(match_data): return match_data.won and match_data.has("turns"))
	wins.sort_custom(func(a,b):
		if a.turns != b.turns: return a.turns < b.turns
		return a.hp > b.hp)
	_banner(left_area,"最佳战绩",485,789,444,91,40,"trim_red",6)
	var best := "尚无获胜记录" if wins.is_empty() else "%d 回合获胜  ·  剩余 %d 生命" % [wins[0].turns,wins[0].hp]
	_text(left_area,best,485,893,30,CREAM,2,true)
	var victories := int(save_data.stats.get("wins",0))
	var losses := int(save_data.stats.get("losses",0))
	_text(left_area,"%d 胜  /  %d 负     胜率 %.0f%%" % [victories,losses,100.0*victories/maxi(1,victories+losses)],485,956,24,GOLD,1,true)
	_banner(right_area,"最近对局" if recent_matches else "决斗荣誉册",1306,213,416,84,39)
	var titles := ["序号","日期","胜负","奖励"] if recent_matches else ["名次","获胜回合","剩余生命","施放咒语"]
	var xs := [987,1163,1392,1614]
	for i in 4: _text(right_area,titles[i],xs[i],310,29,SEPIA,2)
	var rows: Array = history if recent_matches else wins
	if rows.is_empty():
		_text(right_area,"尚无对局记录" if recent_matches else "赢得决斗后，战绩将记入荣誉册。",1306,503,29,SEPIA,1)
		_action(right_area,"开始决斗",1306,690,310,74,start_battle,30,"trim_red")
	for i in mini(5,rows.size()-page*5):
		var index := page*5+i
		var entry: Dictionary = rows[index]
		var y := 407+96*i
		if index<3 and not recent_matches: _image(right_area,"medal"+str(index),987,y)
		_text(right_area,str(index+1),987,y,27,CREAM if index<3 and not recent_matches else SEPIA)
		var values: Array
		if recent_matches:
			values = [entry.date,"胜利" if entry.won else "败北","+%d G" % entry.reward]
		else:
			values = ["%d 回合" % entry.turns,"%d / 20" % entry.hp,"%d 次" % entry.spells]
		for j in 3: _text(right_area,values[j],xs[j+1],y,28,RED if index==0 else INK,1,false,200)
	if rows.size()>5: _pager(right_area,1306,905,page,ceili(rows.size()/5.0),_history_turn,.78)
	else: _text(right_area,"仅记录本机的对局" if recent_matches else "仅记录本机的获胜对局",1306,906,24,SEPIA,2)

# Match actions remain delegated to BattleEngine. --------------------------------
func _clear_feedback() -> void:
	if is_instance_valid(fx):
		fx.hide()
		fx.set_process(false)
		fx.queue_free()
		fx = null

func _setup_feedback() -> void:
	_clear_feedback()
	fx = Feedback.new()
	stage.add_child(fx)
	fx.setup(battle)
	fx.board_changed.connect(refresh_battle)
	fx.finished.connect(_finish_battle)

# One isolated board per preview. It uses the same commit, impact and render paths.
func _try_card(id: String) -> void:
	preview_spell = id
	selected_hand = -1
	battle_finished = false
	battle = BattleEngine.new()
	battle.setup(cards,GameEconomy.INITIAL_DECK,431,{"environment":"none","ai_style":"none","academy":"none"})
	var s := battle.state
	s.hands.player = [id]
	s.mana.player = s.mana_cap.player
	s.last_spell = "S04"
	for side in ["player","enemy"]:
		for col in 3:
			if side == "player" and id == "S12" and col == 0: continue
			var roster := ["P02","P04","P08"] if side == "player" else ["P06","P03","P11"]
			var unit := battle._new_unit(roster[col],col,0,side)
			s.boards[side].append(unit)
		s.boards[side].append(battle._new_unit("P01" if side == "player" else "P10",0,1,side))
	if id in ["I08","S03","S07","S11","S14"]: battle._shield(battle.get_unit("enemy",0,0),1)
	_setup_feedback()
	refresh_battle()
	fx.play(battle.commit_card("player",0,0))

func _deck_is_legal() -> bool:
	if BattleEngine.valid_deck(save_data.deck,cards_by_id): return true
	_toast("卡组必须正好 15 张，同名最多 2 张，P13 每套限 1 张。","bad")
	return false

func start_battle(academy_choice: String = "") -> void:
	_request_battle("normal",academy_choice)

func request_daily_battle() -> void:
	_request_battle("daily")

func _request_battle(mode: String, academy_choice := "") -> void:
	if not _deck_is_legal(): return
	if academy_choice in Rules.ACADEMIES:
		# Direct-start shortcut (used by tests): skip the reel but still make the
		# environment explicit, exactly as the animated pre-battle does.
		var environment := Rules.roll_environment() if mode != "daily" else str(Daily.for_today()["environment"])
		_launch_battle(academy_choice,mode,environment)
		return
	prebattle_ui.begin(mode)

func _launch_battle(academy: String, mode: String, environment := "") -> void:
	_close_dialog()
	if not _deck_is_legal(): return
	if is_instance_valid(trial_ui): trial_ui.stage_index = -1
	selected_hand = -1
	battle_finished = false
	spells_cast = 0
	battle_mode = mode
	var options := {"academy":academy}
	var seed_value := int(Time.get_ticks_usec() % 2147483646) + 1
	if mode == "daily":
		var info := Daily.for_today()
		options["environment"] = info.environment
		options["ai_style"] = info.ai_style
		seed_value = int(info.seed)
	elif environment in Rules.ENVIRONMENTS:
		# Use the environment the pre-battle reel landed on; never re-roll here.
		options["environment"] = environment
	battle = BattleEngine.new()
	battle.setup(cards,save_data.deck,seed_value,options)
	if battle.state.is_empty():
		_toast("卡组必须正好 15 张，同名最多 2 张。","bad")
		battle_mode = "normal"
		return
	preview_spell = ""
	_setup_feedback()
	refresh_battle()

func refresh_battle() -> void:
	if battle == null: return
	_enter("battle")
	fx.tokens.clear()
	fx.page = content
	fx.right_area = right_area
	DUEL.new().draw(self)

func _pause_battle() -> void:
	if battle_mode == "trial":
		var tp := _popup("试炼暂停",680,516)
		_action(tp,"继续试炼",340,151,330,74,_close_dialog,30,"trim_teal")
		_action(tp,"战况记录",340,258,330,74,_battle_log,30,"wine")
		_action(tp,"撤退回试炼地图",340,365,330,74,trial_ui.open_map,30)
		_text(tp,"撤退不结算奖励，不扣次数。",340,441,21,SEPIA,1)
		return
	var p := _popup("决斗暂停",680,516)
	_action(p,"继续决斗",340,151,330,74,_close_dialog,30,"trim_teal")
	_action(p,"战况记录",340,258,330,74,_battle_log,30,"wine")
	_action(p,"撤退回大厅",340,365,330,74,show_menu,30)
	_text(p,"撤退不会结算本局奖励。",340,441,21,SEPIA,1)

func _battle_log() -> void:
	var p := _popup("战况记录",940,836)
	var logs: Array = battle.state.log
	for i in logs.size():
		_left(p,logs[i],70,117+i*39,23,RED if i==0 else INK,800,true)
	_action(p,"继续决斗",470,755,286,68,_close_dialog,27,"teal")

func _select_hand(index: int) -> void:
	if battle==null or battle_finished or preview_spell != "" or fx.closing or battle.state.winner != "" or str(battle.state.active)!="player": return
	selected_hand = -1 if selected_hand==index else index
	refresh_battle()

func _battle_cell_clicked(col: int,row: int,board_side: String) -> void:
	if battle==null or battle_finished or preview_spell != "" or fx.closing or battle.state.winner != "" or str(battle.state.active)!="player": return
	if selected_hand<0:
		var unit := battle.get_unit(board_side,col,row)
		if not unit.is_empty() and not battle.get_card(str(unit.id)).is_empty(): _show_card_detail(unit.id)
		else: _toast("先选择下方的手牌，再点选目标。","normal",436)
		return
	var hand: Array = battle.state.hands.player
	if selected_hand>=hand.size():
		selected_hand = -1
		refresh_battle()
		return
	var card: Dictionary = battle.get_card(str(hand[selected_hand]))
	if board_side != "player" and (card.type == "character" or battle.is_summon(card.id)):
		_toast("请选择我方空位或目标。","bad",436)
		return
	var r := battle.commit_card("player",selected_hand,col,row)
	if not r.ok:
		_toast(r.reason,"bad",436)
		return
	fx.play(r)
	if card.type=="spell":
		GameEconomy.record_spell(save_data)
		spells_cast += 1
	selected_hand = -1
	_save()
	refresh_battle()

func _end_battle_turn() -> void:
	if battle==null or battle_finished or preview_spell != "" or fx.closing or battle.state.winner != "": return
	selected_hand = -1
	fx.end_turn()
	refresh_battle()

func _finish_battle() -> void:
	if battle_finished or preview_spell != "": return
	battle_finished = true
	var won := str(battle.state.winner)=="player"
	var turns := int(battle.state.turn)
	if battle_mode == "trial":
		trial_ui.finish_battle(won,turns)
		honor_ui.announce(trial_ui.last_result.get("honors_unlocked", []))
		return
	var is_daily := battle_mode == "daily"
	result_reward = GameEconomy.record_match(save_data,won,is_daily,turns)
	result_reward["honors_unlocked"] = GameHonors.record_match(save_data, {
		"won": won, "daily": is_daily, "trial": false,
		"academy": str(battle.state.academy), "hp": int(battle.state.heroes.player),
		"metrics": battle.honor_snapshot()
	}, cards_by_id)
	# Optional presentation fields: existing entries still appear under 最近对局.
	save_data.matches[0].merge({
		"turns": turns,"hp": battle.state.heroes.player,"spells": spells_cast,
		"daily": is_daily,"environment": battle.state.environment,
		"ai_style": battle.state.ai_style,"academy": battle.state.academy
	})
	_save()
	show_result(won)
	honor_ui.announce(result_reward.get("honors_unlocked", []))

func _replay_battle() -> void:
	if battle_mode == "trial": trial_ui.replay()
	elif battle_mode == "daily": request_daily_battle()
	else: start_battle()

func show_result(won: bool) -> void:
	if battle_mode == "trial":
		trial_ui.render_result(won)
		return
	_enter("result","",true)
	_back("返回主菜单",show_menu)
	if not won:
		var loss_shade := _group(left_area,535,528,940,946)
		var fade := _box(Color("#17132965"),Color.TRANSPARENT,0,420)
		fade.shadow_size = 56
		fade.shadow_color = Color("#17132930")
		_fill(loss_shade,fade)
	_banner(left_area,"决斗胜利" if won else "决斗败北",548,794,580,126,65,"trim_red" if won else "trim_wine",9)
	var turns := int(battle.state.turn)
	var hp := int(battle.state.heroes.player)
	_text(left_area,"%d 回合%s    ·    剩余生命 %d / 20" % [turns,"获胜" if won else "结束",hp],548,938,30,CREAM,2,true)
	if battle_mode == "daily":
		_text(left_area,"每日挑战 · %s  /  %s" % [battle.state.environment,battle.state.ai_style],548,660,25,CREAM,2,true,900)
		var best_turns := GameEconomy.daily_best(save_data)
		if best_turns > 0:
			var record_text := "今日最佳 %d 回合" % best_turns
			if bool(result_reward.get("new_best",false)): record_text += "  ·  新纪录！"
			_text(left_area,record_text,548,988,24,GOLD,2,true,900)
	_banner(right_area,"决斗奖励",1370,243,418,88,39)
	var reward_rows := [
		["获胜奖励" if won else "对局奖励",int(result_reward.get("base",0))],
		["每日首胜",int(result_reward.get("first_win",0))]
	]
	if battle_mode == "daily":
		reward_rows.append(["每日挑战奖励",int(result_reward.get("daily_bonus",0))])
	var row_y := 332.0 if reward_rows.size() == 3 else 368.0
	var row_gap := 80.0 if reward_rows.size() == 3 else 105.0
	for i in reward_rows.size():
		var y := row_y + i * row_gap
		_left(right_area,str(reward_rows[i][0]),1168,y,31)
		_amount(right_area,"+%d" % int(reward_rows[i][1]),1613,y,34,SEPIA)
	_left(right_area,"本局共获",1089,623,36,RED)
	_amount(right_area,"+%d" % result_reward.total,1580,621,52,RED)
	var count := _claimable()
	var tasks := _hit(right_area,"每日任务",1370,724,538,62,show_tasks)
	if count>0: _image(tasks,"check",74,31)
	_text(tasks,"%d 项任务奖励可领取" % count if count else "查看每日任务",269,31,28,TEAL,1)
	_image(tasks,"chevron",460,31,57).flip_h = true
	tasks.get_child(-1).modulate = TEAL
	_text(right_area,"败北 +20 G  ·  胜利 +60 G" + ("  ·  每日挑战胜 +80 G" if battle_mode == "daily" else ""),1370,769,21,SEPIA,2)
	_action(right_area,"对角巷商店",1214,824,270,79,show_shop,31,"teal",2)
	_action(right_area,"再来一局",1521,824,270,79,_replay_battle,32)
