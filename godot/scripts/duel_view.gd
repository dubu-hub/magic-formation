# One render of the duel. The engine uses row 0 for the front of BOTH sides.
extends Node

const UI := preload("res://scripts/folio_ui.gd")
const TARGET_ICON := preload("res://scripts/attack_target_icon.gd")
const COLS := [590,960,1330]
const TOKEN_ART := {"守护神":"S12", "把戏坊烟花":"I09"}
const ENV_SHORT := {
	"禁林":"神奇动物 HP +1",
	"满月":"夜骐对巫师 +1 · 狼人攻击 +2 · 狼毒药剂 -1",
	"决斗俱乐部":"首张伤害咒语 +1",
	"魔药课教室":"首张魔药费用 -1"
}
var game
var ui: UI
var root: Control
var engine: BattleEngine
var state: Dictionary
var selected: int
var preview: Control

func draw(main: UI) -> void:
	game = main
	ui = main
	root = ui.content
	# Keep the hand's hover callbacks alive exactly as long as this battle page.
	root.add_child(self)
	engine = game.battle
	state = engine.state
	selected = game.selected_hand
	if game.preview_spell != "":
		_preview_scene()
		return
	ui._icon(ui.left_area,"pause","暂停决斗",109,101,game._pause_battle)
	ui._text(ui.left_area,"第 %d 回合" % state.turn,237,100,32,UI.CREAM,1,true,182)
	var academy := str(state.get("academy",""))
	if not academy.is_empty():
		ui._text(ui.left_area,"学院 · "+academy,212,143,21,UI.GOLD,1,true,330)
	if game.battle_mode == "trial" and game.trial_ui != null and game.preview_spell == "":
		_trial_banner()
	var environment := str(state.get("environment",""))
	if not environment.is_empty():
		ui._banner(root,"环境 · %s：%s" % [environment,ENV_SHORT.get(environment,"")],960,66,840,43,22,"trim_teal",2)
	var phase := "我方行动"
	if state.active == "enemy": phase = "对方结算" if engine.turn_phase == "enemy_attack" else "对方行动"
	elif game.fx.closing: phase = "我方结算"
	ui._banner(ui.left_area,phase,212,202,251,59,30,"red",5)
	_draw_preview(maxi(0,selected))
	var next_mana := engine.mana_for_turn("player", state.turn + 1)
	ui._text(ui.left_area,"魔力  ·  下回合 %d 点" % next_mana,210,824,24,UI.GOLD,1,true)
	var cap := int(state.mana_cap.player)
	ui._text(ui.left_area,"%d / %d" % [state.mana.player,cap],210,883,47,UI.CREAM,2,true)
	for i in cap:
		ui._image(ui.left_area,"mana1" if i<state.mana.player else "mana0",210+(i-(cap-1)*.5)*29,951)
	var count: int = state.hands.player.size()
	ui._text(ui.left_area,"手牌  %d / %d" % [count,BattleEngine.HAND_LIMIT],210,1005,23,UI.GOLD if count >= BattleEngine.HAND_LIMIT else UI.CREAM,1,true)
	for col in 3:
		for row in 2:
			_cell("enemy",col,row,345-183*row)
			_cell("player",col,row,527+183*row)
	_opponent()
	var end := ui._hit(ui.right_area,"结束回合",1711,581,259,354,game._end_battle_turn)
	ui._image(end,"hourglass",129,127)
	ui._banner(end,"结束回合",129,311,249,73,32,"red",3)
	if state.active!="player" or game.battle_finished or game.fx.closing or state.winner!="": ui._disable(end)
	var log_button := ui._hit(ui.right_area,"战况记录",1711,911,254,216,game._battle_log)
	ui._image(log_button,"stock",127,73)
	ui._text(log_button,"牌库  %d    弃牌  %d" % [state.decks.player.size(),state.discard.player.size()],127,178,23,UI.CREAM,1,true,245)
	log_button.tooltip_text = "战况记录"
	_hand()

func _opponent() -> void:
	var count: int = state.hands.enemy.size()
	ui._text(ui.right_area,"对手手牌  %d / %d" % [count,BattleEngine.HAND_LIMIT],1652,99,28,UI.CREAM,2,true,215)
	ui._icon(ui.right_area,"settings","设置",1817,99,game._settings)
	for i in count:
		var t := (i - (count-1)*0.5) / maxf(1.5,(count-1)*0.5)
		var card := ui._image(ui.right_area,"back",1711+t*85,231+absf(t)*22)
		card.rotation_degrees = t*16.5
	if not count: ui._text(ui.right_area,"暂无手牌",1711,238,25,UI.GOLD)

func _hand() -> void:
	var hand: Array = state.hands.player
	if hand.is_empty():
		ui._text(root,"暂无手牌  ·  点击沙漏结束回合",960,940,31,UI.CREAM,2,true)
	var step := minf(213,966.0/maxi(1,hand.size()-1))
	for i in hand.size():
		var id := str(hand[i])
		var dx := step*(i-(hand.size()-1)*.5)
		var active := i == selected
		var width := 170 if active else 150
		var y := 904 if active else 924
		var holder := ui._card(root,id,960+dx,y,width,game._select_hand.bind(i),dx/43,false,active)
		holder.z_index = 4 if active else 3
		if state.locked.player: holder.modulate = Color(.54,.51,.55)
		holder.accessibility_name = "手牌"+str(engine.by_id[id].name)
		holder.mouse_entered.connect(_draw_preview.bind(i))
		holder.mouse_exited.connect(_draw_preview.bind(maxi(0,selected)))
		var cost := _cost(id)
		var card_info: Dictionary = engine.get_card(id)
		var printed_cost := int(card_info.cost)
		var base_key := str(card_info.get("baseId", id))
		if engine.by_id.has(base_key): printed_cost = int(engine.by_id[base_key].cost)
		if cost != printed_cost:
			ui._banner(holder,"%d 费" % cost,28,20,68,35,18,"teal",0)

func _cost(id: String) -> int:
	return engine.card_cost("player",id)

func _draw_preview(index: int) -> void:
	if not is_instance_valid(root) or not root.is_visible_in_tree() or root.is_queued_for_deletion(): return
	if is_instance_valid(preview):
		preview.hide()
		preview.queue_free()
	preview = ui._group(ui.left_area,212,482,280,500)
	var hand: Array = state.hands.player
	if index >= hand.size():
		ui._image(preview,"back",140,195,278)
		ui._text(preview,"下回合抽 %d 张" % BattleEngine.natural_draws(state.turn+1),140,445,25,UI.INK)
		return
	var id := str(hand[index])
	var card: Dictionary = engine.get_card(id)
	var large_card := ui._card(preview,id,140,196,224,game._show_card_detail.bind(id))
	large_card.set_meta("action","预览"+id)
	large_card.accessibility_name = "预览"+str(card.name)
	var tips := ["点击手牌选择","点击大图看详情"]
	if index == selected:
		if state.locked.player: tips = ["本回合不能再出牌","点击沙漏结束回合"]
		elif _cost(id) > int(state.mana.player): tips = ["魔力不足","点击沙漏结束回合"]
		elif card.type == "creature": tips = ["选择我方空位","可直接放前排或后排"]
		elif engine.is_summon(id): tips = ["选择我方一列","优先召唤到前排"]
		elif card.type == "character": tips = ["选择我方空位","部署伙伴"]
		elif card.target == "global": tips = ["点选任意位置","施放此牌"]
		else: tips = ["选择"+str(game.TARGETS[card.target]),"施放此牌"]
	elif selected < 0 and not hand.any(func(key): return _cost(key) <= state.mana.player):
		tips = ["魔力不足","点击沙漏结束回合"]
	for j in 2: ui._text(preview,tips[j],140,432+35*j,24,UI.INK,1,false,242)

func _cell(side: String, col: int, row: int, y: int) -> void:
	var x: int = COLS[col]
	var unit := engine.get_unit(side,col,row)
	var hero := col==1 and row==1
	var cell := ui._hit(root,"%s_%d_%d" % [side,col,row],x,y,359,174,game._battle_cell_clicked.bind(col,row,side),false)
	if selected >= 0:
		var card: Dictionary = engine.get_card(str(state.hands.player[selected]))
		var appropriate := true
		if card.type == "creature": appropriate = side == "player"
		elif engine.is_summon(card.id): appropriate = side=="player" and row == engine.summon_row(side,col)
		elif card.type=="character": appropriate = side=="player"
		elif card.target=="enemy_column": appropriate = side=="enemy"
		elif card.target in ["ally_column","self_column"]: appropriate = side=="player"
		if appropriate and engine.can_play("player",selected,col,row).ok:
			var light := ui._image(cell,"aim",179,87)
			light.hide()
			cell.mouse_entered.connect(light.show)
			cell.mouse_exited.connect(light.hide)
			cell.focus_entered.connect(light.show)
			cell.focus_exited.connect(light.hide)
			cell.add_theme_stylebox_override("normal",ui._box(Color("#ffe69a0f"),Color("#ffdc866b"),2))
	if hero:
		var boss := side == "enemy" and int(state.get("hero_max",{}).get("enemy",20)) > 20
		var label := "我方" if side=="player" else ("Boss 巫师" if boss else "对手")
		var tip_name := "我方巫师" if side=="player" else ("Boss 巫师" if boss else "对手巫师")
		var hp_max := int(state.get("hero_max",{}).get(side,20))
		var plate_w := 132 if boss else 92
		var plate_x := x - 137 if not boss else x - 157
		_token(engine.heroes[side],side,x,y,.98,int(state.heroes[side]))
		ui._banner(root,label,plate_x,y-2,plate_w,47,20 if boss else 21,"red" if side=="player" else "teal",3 if not boss else 1)
		cell.tooltip_text = "%s  生命 %d / %d" % [tip_name,int(state.heroes[side]),hp_max]
	if not unit.is_empty():
		var art := str(unit.id)
		if unit.id == "TOKEN": art = str(TOKEN_ART.get(unit.name,"S12"))
		elif bool(unit.get("isToken",false)): art = str(unit.get("baseId",unit.id))
		var cx := x
		_token(unit,side,cx,y-6,.84,int(unit.hp),art)
		var attack := engine.effective_attack(unit)
		var summary := "攻击 %d" % attack
		if unit.get("taunt",false): ui._banner(root,"嘲讽",cx-89,y-44,76,35,18,"gold",1)
		if unit.shield>0: summary += " · 护盾 %d" % unit.shield
		ui._banner(root,summary,cx,y+62,152 if unit.shield>0 else 101,34,17,"wine" if side=="player" else "teal",0)
		if not cell.tooltip_text.is_empty(): cell.tooltip_text += "\n"
		cell.tooltip_text += "%s  ·  %s  ·  生命 %d" % [unit.name,summary,unit.hp]

	if side == "enemy" and not unit.is_empty() and engine.i04_is_visible():
		_attack_target_marker(engine.i04_target_marker(unit), x, y)

	for b in (engine.heroes[side] if hero else unit).get("buffs",[]):
		cell.tooltip_text += "\n"+str(b.name)+(" · 剩余 %d 回合" % b.duration if b.duration else "")

func _attack_target_marker(marker: Dictionary, x: int, y: int) -> void:
	var icon := TARGET_ICON.new()
	var kind := str(marker.get("kind", "blocked"))
	var descriptions := {
		"sword": "活点地图：当前攻击目标为我方单位所在列",
		"wizard": "活点地图：当前攻击目标为我方巫师",
		"blocked": "活点地图：该单位当前不能攻击"
	}
	icon.set_kind(kind, str(descriptions.get(kind, descriptions.blocked)))
	icon.z_index = 8
	ui._place(root, icon, x, maxf(34.0, float(y) - 124.0), 58, 58)

func _token(unit: Dictionary,side: String, x: int, y: int, ratio: float, hp: int, portrait := "") -> void:
	var token := ui._group(root,x,y,320,222)
	token.scale = Vector2.ONE*ratio
	if portrait.is_empty():
		ui._image(token,"hero_"+side,160,111)
	else:
		ui._image(token,"unit_"+side,160,111)
		ui._image(token,"face_"+portrait,160,111,135)
	ui._image(token,"hp_"+side,244,150)
	ui._text(token,str(hp),244,150,29,UI.CREAM,0,true)
	game.fx.attach(unit,token)

func _trial_banner() -> void:
	var index := int(game.trial_ui.stage_index)
	if index < 0 or index >= GameTrials.STAGE_COUNT:
		return
	var info := GameTrials.stage(index)
	var strip := ui._group(root,960,61,1196,50)
	strip.z_index = 6
	ui._plate(strip,598,25,1196,51,"teal")
	ui._text(strip,"第%d关 · %s" % [index + 1,info.name],190,23,24,UI.GOLD,2,true,344)
	var divider := Panel.new()
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line_style := StyleBoxFlat.new()
	line_style.bg_color = Color("#d2aa6499")
	divider.add_theme_stylebox_override("panel",line_style)
	ui._place(strip,divider,376,24,2,28)
	ui._text(strip,"特殊规则｜" + str(info.rule),785,23,21,UI.CREAM,1,true,800)

func _preview_scene() -> void:
	var id := str(game.preview_spell)
	var spell: Dictionary = engine.by_id[id]
	ui._action(ui.left_area,"返回图鉴",211,103,246,65,game._render_album,28,"teal")
	ui._banner(ui.left_area,"咒语试放" if id != "I08" else "物品试放",212,202,251,59,29,"red",4)
	ui._card(ui.left_area,id,212,478,244)
	ui._text(ui.left_area,spell.name,211,700,28,UI.INK,1,false,254)
	ui._text(ui.left_area,"试放不消耗卡牌",211,884,24,UI.GOLD,1,true)
	ui._text(ui.left_area,"不计入战绩",211,936,24,UI.CREAM,2,true)
	for col in 3:
		for row in 2:
			_cell("enemy",col,row,345-183*row)
			_cell("player",col,row,527+183*row)
	ui._image(ui.right_area,"hourglass",1710,434)
	ui._action(ui.right_area,"再次试放",1711,653,246,75,game._try_card.bind(id),28,"trim_red")
	var ids := ["S01","S02","S03","S04","S05","S06","S07","S08","S09","S10","S11","S12","S13","S14","S15","I08"]
	var index := ids.find(id)
	ui._action(root,"上一张",637,935,230,68,game._try_card.bind(ids[posmod(index-1,ids.size())]),28,"teal")
	ui._action(root,"下一张",1283,935,230,68,game._try_card.bind(ids[(index+1)%ids.size()]),28,"teal")
	ui._banner(root,"%02d   /   %02d" % [index+1,ids.size()],960,935,265,75,29,"wine",1)
	if id == "S10": ui._text(ui.right_area,"闪回冰冻咒",1711,832,24,UI.CREAM,1,true)
