extends "res://scripts/folio_ui.gd"

const CATEGORIES := ["全部", "伙伴", "咒语", "魔药", "物品", "神奇动物"]
const TYPES := ["", "character", "spell", "potion", "item", "creature"]
const TAB_SKINS := ["red", "wine", "blue", "teal", "plum", "gold"]
const TARGETS := {
	"enemy_column": "敌方一列", "ally_column": "我方一列", "self_column": "我方一列",
	"any_column": "任意一列", "global": "全场"
}
const DUEL := preload("res://scripts/duel_view.gd")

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

func _ready() -> void:
	_setup_ui()
	cards = JSON.parse_string(FileAccess.get_file_as_string("res://data/cards.json"))
	cards_by_id = GameEconomy.card_map(cards)
	save_data = _load_progress()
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
			_: show_menu()
	elif not is_instance_valid(dialog) and current_screen in ["deck","album"]:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: _library_turn(library_page+1)
			if event.button_index == MOUSE_BUTTON_WHEEL_UP: _library_turn(library_page-1)

func show_menu() -> void:
	selected_hand = -1
	GameEconomy.sync_daily(save_data,cards)
	_save()
	_enter("menu")
	_balance(int(save_data.currency),1499,106)
	_icon(header_right,"music" if sounds_on else "muted","切换音效",1684,106,_toggle_sound)
	_icon(header_right,"settings","设置",1780,106,_settings)
	_action(left_area,"开始决斗",298,730,354,99,start_battle,42,"red",5)
	_action(left_area,"对角巷商店",684,730,354,99,show_shop,39,"teal")
	_image(left_area,"twinkle",412,681,64)
	var entries := [
		["收藏与组牌","cards",show_deck], ["每日任务","letter",show_tasks],
		["排行榜","cup",show_ranking], ["玩法指南","book",show_guide]
	]
	for i in entries.size():
		var item: Array = entries[i]
		var button := _hit(left_area,item[0],192+i*199,918,183,156,item[2])
		_image(button,item[1],91,55)
		_text(button,item[0],91,125,28,CREAM,2,true)
		if i == 1 and _claimable() > 0:
			_image(button,"twinkle",126,24,49)

func _toggle_sound() -> void:
	sounds_on = not sounds_on
	if sounds_on: _click()
	if is_instance_valid(dialog): _settings()
	else: show_menu()

func _settings() -> void:
	var p := _popup("游戏设置",680,470)
	_action(p,"关闭音效" if sounds_on else "开启音效",340,138,320,72,_toggle_sound,29,"teal")
	var windowed := get_window().mode == Window.MODE_WINDOWED
	_action(p,"全屏显示" if windowed else "窗口显示",340,240,320,72,_toggle_window,29,"teal")
	_action(p,"返回",340,370,266,70,_close_dialog)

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
	_text(left_area,"P11 邓布利多 / I06 老魔杖：传说 300 G",642,978,22,GOLD,1,true)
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
	show_shop()
	if int(r.gain.dust)>0: _toast("重复卡已分解，获得 +%d 加隆" % int(r.gain.dust))
	else: _toast("已购入 %s，收藏数量 %d / 2" % [cards_by_id[r.id].name,int(r.gain.count)])

func _open_pack(premium: bool) -> void:
	if active_pack_animation: return
	var r := GameEconomy.open_pack(save_data,premium,cards,cards_by_id)
	if not r.ok:
		_toast(r.message,"bad")
		return
	_save()
	show_pack_result(r)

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
	_save()
	show_tasks()
	_toast("任务完成，获得 +%d 加隆" % int(r.reward))

# Collection, deck and illustrated index ------------------------------------
func _library_ids() -> Array:
	var ids := []
	if current_screen == "album" and library_filter == 0:
		# The bound spreads start with the four art-direction samples, then one of each type.
		for page in 12:
			var item := [3,1,2][page] as int if page < 3 else page+1
			ids.append_array(["P%02d" % (page+1),"S%02d" % (12 if page==0 else page),
				"M%02d" % (page+1),"I%02d" % item])
		for card in cards:
			if card.type == "creature": ids.append(card.id)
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
		if compact and TYPES[i] == "creature": continue
		var selected := i == library_filter
		var title := str(CATEGORIES[i]) + ("卡" if not compact and i>0 and TYPES[i] != "creature" else "")
		var tab: Button
		if compact:
			tab = _action(content,title,147+i*116,348 if selected else 352,106,43,_choose_category.bind(i),21,TAB_SKINS[i],1)
		else:
			tab = _action(content,title,960+(i-2.5)*253,185 if selected else 192,231,75,_choose_category.bind(i),31,TAB_SKINS[i],2)
		if selected:
			for side in [-1,1]:
				_image(tab,"twinkle",tab.size.x*(0.5+side*.34),tab.size.y*.47,24 if compact else 40)
		else:
			tab.self_modulate = Color(0.85,0.78,0.65)
			tab.get_child(0).modulate = Color(0.82,0.78,0.73)

func show_deck() -> void:
	library_filter = 0
	library_page = 0
	_render_deck()

func _render_deck() -> void:
	_enter("deck","收藏与组牌",true)
	_banner(content,"我的收藏",377,226,376,75,34)
	_banner(content,"当前决斗卡组",1289,228,530,79,37)
	_text(content,"%d 种魔法卡  ·  点选加入卡组" % cards.filter(GameEconomy.is_collectible).size(),377,298,23,SEPIA,1)
	_tabs(true)
	var ids := _library_ids()
	var start := library_page*3
	for i in mini(3,ids.size()-start):
		var id := str(ids[start+i])
		var count := GameEconomy.collection_count(save_data,id)
		var x := 192+184*i
		var action := _add_to_deck.bind(id) if count else _show_card_detail.bind(id)
		var holder := _card(content,id,x,514,173,action,4*(i-1),count==0)
		holder.tooltip_text = str(cards_by_id[id].name) + (" · 加入卡组" if count else " · 尚未收藏")
		var skin := str(TAB_SKINS[TYPES.find(cards_by_id[id].type)])
		_banner(content,"收藏 %d / 2" % count,x,672,141,40,19,skin,1)
	_pager(content,376,751,library_page,ceili(ids.size()/3.0),_library_turn,.8)
	_action(content,"卡牌图鉴",376,830,229,56,show_album,24,"teal")
	var deck: Array = save_data.deck
	_banner(content,"%d / 15 张" % deck.size(),1717,291,177,49,22,"teal",1)
	_text(content,"点选卡组中的卡牌移除",938,286,21,SEPIA,1)
	for i in 15:
		var x := 862+207*(i%5)
		var y := 402+168*floori(i/5.0)
		if i >= deck.size():
			var empty := _group(content,x,y,106,158)
			_fill(empty,_box(Color("#75432623"),Color("#89512077")))
			_text(empty,"空位",53,79,22,SEPIA,2)
			continue
		var id := str(deck[i])
		var holder := _card(content,id,x,y,108,_remove_from_deck.bind(i))
		holder.tooltip_text = str(cards_by_id[id].name)+" · 移出卡组"
		if GameEconomy.deck_count(save_data,id) > 1:
			_banner(holder,"×2",95,14,44,30,17,"teal",0)
	_action(content,"恢复推荐卡组",1094,850,335,57,_reset_deck,23,"trim_teal",2)
	_action(content,"保存卡组",1481,850,282,57,show_menu,24,"trim_red")
	_text(content,"收藏同名最多 2 张   ·   卡组固定 15 张，同名最多 2 张",960,943,22,CREAM,1)
	_text(content,"重复分解返还",255,984,22,GOLD,1)
	var values := ["1 费 · 5 G","2 费 · 10 G","3 费 · 15 G","4 费 · 25 G","普通 5 费 · 40 G","传说 5 费 · 100 G"]
	for i in values.size(): _text(content,values[i],448+i*255,984,19)
	_text(content,"超出收藏上限立即自动分解；不升级、不闪卡、不增加额外战斗效果。",960,1019,19,GOLD,1)

func _add_to_deck(id: String) -> void:
	if not GameEconomy.is_collectible(cards_by_id.get(id, {})):
		_toast("衍生物不能加入卡组。","bad")
		return
	var have := GameEconomy.collection_count(save_data,id)
	var n := GameEconomy.deck_count(save_data,id)
	if have <= 0:
		_toast("还没有这张卡，去商店获取吧。","bad")
	elif save_data.deck.size()>=15:
		_toast("卡组已满，请先点选右边的一张卡移除。","bad")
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
		if cards_by_id[ids[library_page*4]].type == "creature":
			title = "神奇动物" if side == 0 else "对局衍生物"
		elif library_filter: title = CATEGORIES[library_filter]+"卡"
		elif library_page >= 12: title = "不可饶恕咒"
		_text(content,title,530+860*side,298,30,SEPIA,6)
	for i in mini(4,ids.size()-library_page*4):
		var id := str(ids[library_page*4+i])
		_card(content,id,[348,724,1196,1572][i],600,340,_show_card_detail.bind(id))
	_pager(content,960,917,library_page,ceili(ids.size()/4.0),_library_turn)

func _show_card_detail(id: String) -> void:
	var card: Dictionary = cards_by_id[id]
	var p := _popup("卡牌详情",1120,806)
	_card(p,id,296,424,434)
	_text(p,card.name,801,184,42,INK,2,false,474)
	var summary := "%s  ·  %d 费%s" % [card.category,card.cost,"  ·  传说" if card.legend else ""]
	_banner(p,summary,801,270,392,65,24,"wine",1)
	var target := "我方空位" if card.type == "character" and id != "P09" else str(TARGETS[card.target])
	if card.type == "creature" or id in ["P09", "S12"]: target = "我方一列，前排优先"
	_text(p,"目标："+target,801,352,25,SEPIA,2)
	# Size the paragraph before a long effect can set a single-line minimum width.
	var description := _text(p,"",0,0,28,INK,0,false,0,true)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.size = Vector2(458,186)
	description.position = Vector2(572,384)
	description.text = card.effect
	if card.type == "creature":
		_text(p,"攻击 %d   ·   生命 %d" % [card.attack,card.health],801,576,27,TEAL,2)
		var source := "卢娜可生成" if card.cost == 1 else "%d 费衍生池" % card.cost
		if card.rarity == "rare": source = "稀有衍生物"
		_text(p,source + "   ·   不可收藏",801,621,22,SEPIA,1)
	else:
		_text(p,"已收藏  %d / 2" % GameEconomy.collection_count(save_data,id),801,607,24,TEAL,1)
	if current_screen == "album" and (card.type == "spell" or id == "I08"):
		_action(p,"试放",687,700,203,68,_try_card.bind(id),28,"trim_teal")
		_action(p,"关闭",913,700,203,68,_close_dialog,28,"trim_red")
	else: _action(p,"关闭",801,700,260,68,_close_dialog,28,"trim_red")

func show_guide() -> void:
	_enter("guide","玩法指南")
	_action(header_right,"卡牌图鉴",1690,103,235,64,show_album,27,"teal")
	_text(content,"战场与站位",533,283,40,INK,5)
	_text(content,"回合流程",1385,283,40,INK,5)
	var lines := ["召唤优先占前排，中央后排由巫师占据。","驻场单位每回合普攻一次，优先打同列前排。","前排空时攻击巫师，嘲讽可替同列挡刀。"]
	for i in lines.size(): _text(content,lines[i],527,764+i*54,28,INK,1)
	var steps := [
		["抽牌与魔力","抽 1 张牌，魔力增加 1 点，上限为 10。"],
		["部署与施法","选择卡牌和目标列，魔力足够即可继续出牌。"],
		["结束回合","点击沙漏，结算同列对抗和延迟效果。"],
		["赢得决斗","先将对方巫师的生命值降至 0 即可获胜。"]]
	for i in steps.size():
		_left(content,steps[i][0],1173,386+128*i,33,SEPIA)
		_left(content,steps[i][1],1173,436+128*i,25,INK,552,true)
	_action(content,"开始决斗",1387,892,305,73,start_battle,31,"trim_red",4)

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
	battle.setup(cards,GameEconomy.INITIAL_DECK,431)
	var s := battle.state
	s.hands.player = [id]
	s.mana.player = 10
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

func start_battle() -> void:
	if save_data.deck.size() != 15 or not save_data.deck.all(func(id): return GameEconomy.is_collectible(cards_by_id.get(id, {}))):
		_toast("卡组必须正好 15 张才能开始决斗。","bad")
		return
	selected_hand = -1
	battle_finished = false
	spells_cast = 0
	battle = BattleEngine.new()
	battle.setup(cards,save_data.deck,Time.get_ticks_msec())
	preview_spell = ""
	_setup_feedback()
	refresh_battle()

func refresh_battle() -> void:
	if battle == null: return
	_enter("battle")
	fx.tokens.clear()
	fx.page = content
	DUEL.new().draw(self)

func _pause_battle() -> void:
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
		if not unit.is_empty() and cards_by_id.has(unit.id): _show_card_detail(unit.id)
		else: _toast("先选择下方的手牌，再点选目标。","normal",436)
		return
	var hand: Array = battle.state.hands.player
	if selected_hand>=hand.size():
		selected_hand = -1
		refresh_battle()
		return
	var card: Dictionary = cards_by_id[hand[selected_hand]]
	if board_side != "player" and (card.type == "character" or battle.is_summon(card.id)):
		_toast("请选择有空位的我方列。","bad",436)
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
	result_reward = GameEconomy.record_match(save_data,won)
	# Optional presentation fields: existing entries still appear under 最近对局.
	save_data.matches[0].merge({"turns": battle.state.turn,"hp": battle.state.heroes.player,"spells": spells_cast})
	_save()
	show_result(won)

func show_result(won: bool) -> void:
	_enter("result","",true)
	_back("返回主菜单",show_menu)
	if not won:
		var muted := _group(left_area,535,528,940,946)
		var fade := _box(Color("#17132965"),Color.TRANSPARENT,0,420)
		fade.shadow_size = 56
		fade.shadow_color = Color("#17132930")
		_fill(muted,fade)
	_banner(left_area,"决斗胜利" if won else "决斗败北",548,794,580,126,65,"trim_red" if won else "trim_wine",9)
	var turns := int(battle.state.turn)
	var hp := int(battle.state.heroes.player)
	_text(left_area,"%d 回合%s    ·    剩余生命 %d / 20" % [turns,"获胜" if won else "结束",hp],548,938,30,CREAM,2,true)
	_banner(right_area,"决斗奖励",1370,243,418,88,39)
	_left(right_area,"获胜奖励" if won else "对局奖励",1170,368,33)
	_left(right_area,"每日首胜",1170,473,33)
	_amount(right_area,"+%d" % result_reward.base,1613,368,35,SEPIA)
	_amount(right_area,"+%d" % result_reward.first_win,1613,473,35,SEPIA)
	_left(right_area,"本局共获",1089,623,36,RED)
	_amount(right_area,"+%d" % result_reward.total,1580,621,52,RED)
	var count := _claimable()
	var tasks := _hit(right_area,"每日任务",1370,724,538,62,show_tasks)
	if count>0: _image(tasks,"check",74,31)
	_text(tasks,"%d 项任务奖励可领取" % count if count else "查看每日任务",269,31,28,TEAL,1)
	_image(tasks,"chevron",460,31,57).flip_h = true
	tasks.get_child(-1).modulate = TEAL
	_text(right_area,"败北 +20 G  ·  胜利 +60 G",1370,769,22,SEPIA,2)
	_action(right_area,"对角巷商店",1214,824,270,79,show_shop,31,"teal",2)
	_action(right_area,"再来一局",1521,824,270,79,start_battle,32)
