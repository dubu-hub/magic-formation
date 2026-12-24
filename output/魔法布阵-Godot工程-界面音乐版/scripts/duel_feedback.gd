# One time source for the live duel, the card-book preview and deterministic tests.
extends "res://scripts/feedback_paint.gd"

signal board_changed
signal finished
const LIMIT := 3
const MAX_BIRTHS := 8
const FLASH := preload("res://scripts/hit_flash.gdshader")
var engine: BattleEngine
var flash := ShaderMaterial.new()
var now := 0.0
var frame_ms := 16.6
var weak_device := OS.get_processor_count() <= 4 or OS.has_feature("mobile")
var low_fps := false
var births := 0
var pending := 0
var closing := false
var winner_at := -1.0
var effects: Array = []
var transforms: Array = []
var last_lane := [-800.0,-800.0,-800.0]
var tokens: Array = []
var ghosts: Array = []
var particles: Array = []
var bursts: Array = []
var numbers: Array = []
var tips: Array = []
var fading: Array = []
var curse_at := -2000.0
var curse_pos := Vector2.ZERO
var curse_amount := 1
var lock_at := -2000.0
var chain_until := -1.0
var reshuffle_until := {"player":-1.0, "enemy":-1.0}
var exhaustion_until := -1.0
var exhaustion_text := ""
var right_area: Control
var current: Dictionary = {}
var rng := RandomNumberGenerator.new()
var icons_drawn := 0
var active_effects := 0
var page: Control

func setup(battle: BattleEngine) -> void:
	engine = battle
	flash.shader = FLASH
	engine.feedback.connect(_on_feedback)
	rng.randomize()
	for i in 120: particles.append({"until":-1.0})
	for i in 36:
		bursts.append({"until":-1.0})
		tips.append({"until":-1.0})
	for i in 24: numbers.append({"until":-1.0, "values":{}})
	for i in 40: fading.append({"until":-1.0})

func attach(unit: Dictionary,token: Control) -> void:
	tokens.append({"unit":unit,"node":token,"pos":token.position})
	queue_redraw()

func _free_slot(pool: Array) -> Dictionary:
	for item in pool:
		if item.until <= now: return item
	return {}

func _target(action: Dictionary) -> Vector2:
	var side := str(action.side)
	var other := engine._other(side)
	var col := int(action.col)
	match action.effect:
		"attack": return center(action.target)
		"S12": return cell(side,col,action.row)
		"S06","S08":
			var ally := engine._first_ally(side,col)
			return cell(side,col,0) if ally.is_empty() else center(ally)
		"S09": return Vector2(960,705 if side == "player" else 160)
		"S15":
			var victim := engine._companion(other,col)
			if not victim.is_empty(): return center(victim)
	var target := engine._first_enemy(side,col)
	if target.is_empty() and action.effect == "S07": return center(engine.heroes[other])
	return cell(other,col,0) if target.is_empty() else center(target)

func play(action: Dictionary) -> void:
	if not Specs.SPELLS.has(action.id):
		engine.resolve_action(action)
		return
	var spec: Array = Specs.SPELLS[action.id]
	var original: Array = Specs.SPELLS[action.effect]
	var ms := float(spec[2])
	var wind := clampf(ms*.2,80,120)
	var hit := wind+clampf(ms*.32,120,260)
	var col := int(action.col)
	var side := str(action.side)
	var other := engine._other(side)
	var start := maxf(now,float(last_lane[col])+80)
	last_lane[col] = start
	var a := center(engine.heroes[side])+Vector2(48,-43 if side == "player" else 43)
	if action.id == "attack": a = center(action.unit)
	var p := _target(action)
	var points := []
	match action.effect:
		"S06","S07":
			var owner := side if action.effect == "S06" else other
			for unit in engine.get_units(owner):
				if unit.col == col: points.append(center(unit))
			if action.effect == "S07" and col == 1: points.append(center(engine.heroes[other]))
		"S11":
			for adj in [col-1,col+1]:
				if adj in [0,1,2]: points.append(cell(other,adj,0))
	if points.is_empty(): points.append(p)
	var cap := mini(36,int(spec[3]))
	if weak_device or low_fps or effects.size() >= LIMIT: cap = maxi(1,cap>>1)
	var fx := {"action":action,"id":action.id,"side":side,"start":start,"wind":wind,"hit":hit,"ms":ms,
		"spread":minf(ms-hit,clampf(ms*.44,180,260)),"shape":original[1],"color":spec[0],"origin":a,"dest":p,
		"points":points,"cap":cap,"left":cap,"landed":false,"visible":false,"spent":0}
	effects.append(fx)
	pending += 1
	if action.effect in ["S13","S14","S15"]:
		curse_at = now
		curse_pos = center(engine.heroes[side])
		if action.effect == "S15": lock_at = now
		_burst(curse_pos,Color("#6d26ac"),10,300,"dark",fx)
	queue_redraw()

func end_turn() -> void:
	if closing or not engine.begin_turn_end(): return
	closing = true

func _process(delta: float) -> void:
	if not is_instance_valid(page) or page.can_process(): advance(delta*1000.0)

func advance(dt: float) -> void:
	frame_ms = lerpf(frame_ms,minf(dt,100),.15)
	low_fps = frame_ms > 25.0
	now += dt
	births = 0
	var changed := false
	var state := engine.state
	# Only three spell drawings are active. Even a hidden/dropped cast keeps its hit deadline.
	active_effects = 0
	for i in range(effects.size()-1,-1,-1):
		var f: Dictionary = effects[i]
		f.visible = now >= f.start and now < f.start+f.ms and active_effects < LIMIT
		if f.visible: active_effects += 1
	for f in effects:
		if f.landed or now < f.start+f.hit: continue
		f.landed = true
		pending -= 1
		if state.winner != "": continue
		current = f
		engine.resolve_action(f.action)
		current = {}
		if f.visible and not low_fps:
			_burst(f.dest,f.color,f.left,minf(340,f.ms-f.hit),"dust",f)
		changed = true
	for i in range(effects.size()-1,-1,-1):
		var f: Dictionary = effects[i]
		if now >= f.start+f.ms: effects.remove_at(i)
	for i in range(transforms.size()-1,-1,-1):
		var t: Dictionary = transforms[i]
		if now >= float(t.start)+float(t.ms): transforms.remove_at(i)
	while closing and pending == 0 and state.winner == "":
		var next := engine.next_turn_action()
		changed = true
		if next.is_empty():
			closing = false
			break
		play(next)
	if state.winner != "":
		if winner_at < 0: winner_at = now
		if now-winner_at >= 400 and now >= exhaustion_until and now >= maxf(reshuffle_until.player,reshuffle_until.enemy):
			set_process(false)
			finished.emit()
			return
	if changed: board_changed.emit()
	_emit_particles()
	_animate_units()
	queue_redraw()

func _animate_units() -> void:
	for link in tokens:
		var token: Control = link.node
		if not is_instance_valid(token): continue
		var u: Dictionary = link.unit
		var age := now-float(u.get("hit_at",-999))
		var back := 4*S*sin(PI*minf(1,age/120))*(1 if u.side == "player" else -1)
		var shake := 0.0
		if now < u.get("shake_end",-1): shake = sin(now*.24)*5
		token.position = link.pos+Vector2(shake,back)
		if bool(link.get("lit",false)) != (age < 80):
			link.lit = age < 80
			for child in token.get_children():
				if child is TextureRect: child.material = flash if age < 80 else null
	for i in range(ghosts.size()-1,-1,-1):
		var g: Dictionary = ghosts[i]
		var token: Control = g.node
		token.modulate.a = clampf((g.until-now)/240,0,1)
		if g.until <= now:
			token.queue_free()
			ghosts.remove_at(i)

func _on_feedback(kind: String,u: Dictionary,amount: int,b: Dictionary) -> void:
	if not u.has("side"): return
	match kind:
		"spell_chain":
			chain_until = now + 600.0
		"reshuffle":
			reshuffle_until[u.side] = now+600
		"exhaustion":
			exhaustion_text = b.text
			exhaustion_until = now+1000
			_number(u,kind,amount)
		"buff","refresh":
			if kind == "refresh": b.flash_at = now
			else: b.applied_at = now
			_tip(u,b)
		"remove":
			var v := _free_slot(fading)
			var index: int = u.buffs.find(b)
			if v.is_empty() or index >= 4: return
			v.until = now+200
			v.p = _badge_pos(u,index)
			v.b = b
		"death":
			for link in tokens:
				if is_same(link.unit,u) and is_instance_valid(link.node) and link.node.get_parent() != self:
					link.node.reparent(self,false)
					link.node.z_index = 0
					link.node.show_behind_parent = true
					ghosts.append({"node":link.node,"until":now+240})
					break
		"transform":
			transforms.append({
				"unit":u, "side":str(u.side), "col":int(u.col), "row":int(u.row),
				"start":now, "ms":float(b.get("duration", Specs.TRANSFORM_MS)),
				"original_id":str(b.get("original_id", ""))
			})
			u.hit_at = now
			_burst(center(u),Color("#fff3c2"),10,260,"transform",{})
		_:
			if not Specs.NUMBERS.has(kind): return
			if kind == "curse": curse_amount = amount
			_number(u,kind,amount)
			if kind in ["damage","loss","burn","curse"]:
				u.hit_at = now
				if not current.is_empty() and current.action.effect == "S14": u.shake_end = now+200
				var shield := kind == "loss"
				if not shield and u.get("shield_hit",-1) == now: return
				if shield: u.shield_hit = now
				_burst(center(u),Specs.NUMBERS[kind],8 if shield else 5,200,"hex" if shield else "hurt",current)

func _burst(p: Vector2,c: Color,count: int,ms: float,kind: String,f: Dictionary) -> void:
	if count <= 0: return
	var row := _free_slot(bursts)
	if row.is_empty(): return
	if kind != "dust" and (low_fps or weak_device): count = maxi(1,count>>1)
	if not f.is_empty():
		count = mini(count,int(f.left))
		if count <= 0: return
		f.left -= count
		f.spent += count
	row.until = now+ms
	row.start = now
	row.count = count
	row.pos = p
	row.color = c
	row.kind = kind

func _emit_particles() -> void:
	# Defer expensive dust in favor of shield/hit feedback. Each slot is reused.
	for priority in [true,false]:
		for row in bursts:
			if row.until <= now or priority == (row.kind == "dust"): continue
			if row.kind == "dust" and low_fps:
				row.until = now
				continue
			while row.count > 0:
				if births >= MAX_BIRTHS: return
				var pt := _free_slot(particles)
				if pt.is_empty(): return
				births += 1
				row.count -= 1
				pt.start = row.start
				pt.until = row.until
				pt.kind = row.kind
				pt.pos = row.pos
				pt.color = row.color
				pt.radius = rng.randf_range(3,7)
				pt.dir = Vector2.RIGHT.rotated(rng.randf_range(0,TAU))*rng.randf_range(61,146)
			row.until = now

func _paint_particles() -> void:
	for pt in particles:
		if pt.until <= now or (low_fps and pt.kind == "dust"): continue
		var t := (now-float(pt.start))/(float(pt.until)-float(pt.start))
		var p: Vector2 = pt.pos + pt.dir*(.32+.68*rise(t))+Vector2(0,t*t*32)
		var c := Color(pt.color,1-t)
		var r := float(pt.radius)*(1-t*.68)
		match pt.kind:
			"hex": draw_arc(p,r+3,t*4,TAU+t*4,7,c,3,true)
			"dark":
				draw_circle(p,r*1.5,Color("#27152b",1-t))
				draw_circle(p,r,c)
			"hurt": segment(p,p-pt.dir*.09,c,r)
			_: draw_circle(p,r,c)

func _number(u: Dictionary,kind: String,amount: int) -> void:
	var mask := 0
	var top: Dictionary = {}
	for v in numbers:
		if v.until <= now or not is_same(u,v.unit): continue
		if v.values.has(kind) and kind != "burn" and now-v.stamp < 120:
			v.values[kind] += amount
			v.stamp = now
			v.until = now+650
			return
		mask |= 1 << int(v.row)
		if top.is_empty() or v.row > top.row: top = v
	if mask == 7:
		top.values[kind] = int(top.values.get(kind,0))+amount
		top.until = now+650
		top.stamp = now
		return
	var item := _free_slot(numbers)
	if item.is_empty(): return
	item.until = now+650
	item.stamp = now
	item.unit = u
	item.p = center(u)
	item.row = 0 if not mask&1 else (1 if not mask&2 else 2)
	item.dx = rng.randf_range(-6,6)*S
	item.values.clear()
	item.values[kind] = amount

func _tip(u: Dictionary,b: Dictionary) -> void:
	var mask := 0
	var top: Dictionary = {}
	for v in tips:
		if v.until <= now or not is_same(u,v.unit): continue
		mask |= 1 << int(v.row)
		if top.is_empty() or v.row > top.row: top = v
	if mask == 7:
		top.extra += 1
		top.until = now+800
		return
	var item := _free_slot(tips)
	if item.is_empty(): return
	item.until = now+800
	item.unit = u
	item.b = b
	item.extra = 1
	item.row = 0 if not mask&1 else (1 if not mask&2 else 2)

func _has_tip(u: Dictionary) -> bool:
	for v in tips:
		if v.until > now and is_same(u,v.unit): return true
	return false

func _paint_numbers() -> void:
	for item in numbers:
		if item.until <= now: continue
		var remain := float(item.until)-now
		var t := 1-remain/650
		var alpha := minf(remain/150,1)
		var k := lerpf(1.2,1,t/.28) if t < .28 else lerpf(1,.9,(t-.28)/.72)
		var p: Vector2 = item.p + Vector2(float(item.dx)+(18*S if _has_tip(item.unit) else 0.0)+8*item.row,-(36+28*rise(t)+14*item.row)*S)
		for earlier in numbers:
			if is_same(earlier,item): break
			if earlier.until > now and earlier.unit.col == item.unit.col and not is_same(earlier.unit,item.unit):
				p.y -= 14*S
				break
		p.y = clampf(p.y,48+26*(2-item.row),748)
		var i := 0
		for kind in item.values:
			var value := int(item.values[kind])
			var text := ("+" if kind in ["heal","revive","shield"] else "-")+str(value)
			if kind == "immune": text = "免疫"
			var suffix := "盾" if kind in ["loss","shield"] else ("反噬" if kind == "curse" else "")
			var at := p+Vector2(68*i,0)
			var color := Color(Specs.NUMBERS[kind],alpha)
			var pts := roundi(18*S*k)
			lettering(at,text,pts,color,3)
			if suffix: lettering(at+Vector2(pts*.94,4),suffix,18,color,2,bold)
			i += 1

func _paint_tips() -> void:
	for item in tips:
		if item.until <= now: continue
		var age := 800-(float(item.until)-now)
		var k := 1.3-.3*rise(age/180)
		var alpha := clampf((800-age)/200,0,1)
		var p := center(item.unit)+Vector2(-78,-(40+24*rise(age/430)+18*item.row)*S)
		p.y = maxf(34+30*(2-item.row),p.y)
		var text: String = item.b.name if item.extra == 1 else "+%d 效果" % item.extra
		var w := bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+42
		p.x = maxf(413+w*.5,p.x)
		chip.bg_color = Color(PAPER,alpha*.97)
		chip.border_color = Color(INK,alpha)
		draw_style_box(chip,Rect2(p-Vector2(w*.5,15),Vector2(w,30)))
		lettering(p+Vector2(12,0),text,20,Color(INK,alpha),0,bold)
		badge(p+Vector2(9-w*.5,0),item.b,k*1.25*S,alpha,0,false)
	chip.bg_color = PAPER
	chip.border_color = INK

func _badge_pos(u: Dictionary,index: int) -> Vector2:
	var total := mini(5,u.buffs.size())
	return center(u)+Vector2((index-(total-1)*.5)*30,-44)

func _paint_badges() -> void:
	icons_drawn = 0
	for link in tokens:
		var u: Dictionary = link.unit
		var list: Array = u.get("buffs",[])
		for i in mini(list.size(),5):
			if icons_drawn >= 40: return
			var p := _badge_pos(u,i)
			if i == 4:
				draw_circle(p,14,INK)
				ring(p,13,GOLD,1.7)
				lettering(p,"+%d" % (list.size()-4),15,PAPER)
			else:
				var b: Dictionary = list[i]
				var flash_amount := clampf(1-(now-float(b.get("flash_at",-999)))/120,0,1)
				var age := now-float(b.get("applied_at",-999))
				var settle := .8+.2*rise((age-600)/180) if age < 780 and flash_amount == 0 else 1.0
				badge(p,b,S*settle,1,flash_amount)
			icons_drawn += 1
	for item in fading:
		if item.until <= now or icons_drawn >= 40: continue
		var alpha := (float(item.until)-now)/200
		badge(item.p-Vector2(0,6*S*(1-alpha)),item.b,S,alpha,0)
		icons_drawn += 1

func _paint_cat_outline(p: Vector2, r: float, c: Color, strength: float) -> void:
	# A small traditional tabby-head silhouette used during the shrink and landing.
	var head := p + Vector2(0, r * .18)
	var fill := Color(c.r, c.g, c.b, .20 * strength)
	for side in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([
			head + Vector2(side * r * .68, -r * .26),
			head + Vector2(side * r * .70, -r * 1.06),
			head + Vector2(side * r * .22, -r * .68)
		]), fill)
	draw_circle(head, r * .70, fill)
	var width := maxf(2.2, r * .072)
	var line := Color(c, c.a * strength)
	draw_arc(head, r * .70, 0, TAU, 36, line, width, true)
	for side in [-1, 1]:
		draw_polyline(PackedVector2Array([
			head + Vector2(side * r * .67, -r * .23),
			head + Vector2(side * r * .70, -r * 1.06),
			head + Vector2(side * r * .22, -r * .68)
		]), line, width, true)
		var eye := head + Vector2(side * r * .27, -r * .07)
		draw_arc(eye, r * .12, PI * .08, PI * .92, 10, line, width * .7, true)
		segment(eye + Vector2(-r * .05, 0), eye + Vector2(r * .05, 0), line, width * .65)
		for whisker in [-1, 1]:
			segment(head + Vector2(side * r * .36, r * .24),
				head + Vector2(side * r * 1.02, r * (.16 + whisker * .18)),
				Color(line, line.a * .80), maxf(1.4, width * .48))
	draw_colored_polygon(PackedVector2Array([
		head + Vector2(-r * .085, r * .17), head + Vector2(r * .085, r * .17), head + Vector2(0, r * .27)
	]), line)
	segment(head + Vector2(0, r * .28), head + Vector2(0, r * .40), line, width * .62)
	for side in [-1, 1]:
		draw_arc(head + Vector2(side * r * .17, r * .29), r * .25, .15, PI - .15, 10, line, width * .58, true)

func _paint_transforms() -> void:
	var flash_ms := float(Specs.TRANSFORM_FLASH_MS)
	var shrink_ms := float(Specs.TRANSFORM_SHRINK_MS)
	var landed_ms := flash_ms + shrink_ms
	for t in transforms:
		var total := float(t.ms)
		var age := now - float(t.start)
		if age < 0 or age >= total: continue
		var p := cell(str(t.side), int(t.col), int(t.row))
		if age < flash_ms:
			var k := age / flash_ms
			halo(p, Color("#fff6d8"), 66 + 18 * rise(k))
			draw_circle(p, 57, Color(WHITE, .62 * (1 - k * .72)))
			ring(p, 36 + 35 * k, Color(WHITE, .94 * (1 - k * .48)), 5)
			for i in 8:
				var tip := p + Vector2.RIGHT.rotated(i * TAU / 8 + k * .35) * (64 + 28 * k)
				ray(p, tip, Color(WHITE, .40 * (1 - k)), 4)
		elif age < landed_ms:
			var k := (age - flash_ms) / shrink_ms
			var r := lerpf(68, 34, rise(k))
			_paint_cat_outline(p, r, Color("#FFE7A6"), 1.0)
			ring(p, r + 13 + 18 * k, Color("#FFF5D6", .42 * (1 - k)), 2)
		else:
			var k := clampf((age - landed_ms) / maxf(1, total - landed_ms), 0, 1)
			var r := lerpf(34, 47, rise(k))
			_paint_cat_outline(p, r, Color("#FFF0BD"), 1.0 - k * .58)
			draw_set_transform(p + Vector2(0, 43), 0, Vector2(1, .28))
			draw_arc(Vector2.ZERO, r + 18 + 25 * k, 0, TAU, 36, Color("#FFF1C2", .66 * (1 - k)), 3, true)
			draw_arc(Vector2.ZERO, r + 7 + 34 * k, 0, TAU, 36, Color(WHITE, .38 * (1 - k)), 2, true)
			draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for fx in effects:
		if fx.visible: paint_spell(fx,now)
	_paint_particles()
	_paint_transforms()
	var age := now-curse_at
	if age < 200:
		for i in 5: draw_rect(Rect2(6+i*12,6+i*12,1908-i*24,1068-i*24),Color("#7B2CBF",.12*(1-i*.2)*sin(PI*age/200)),false,12)
	_paint_numbers()
	_paint_tips()
	if age < 800: pill(curse_pos+Vector2(0,-132 if curse_pos.y > 300 else -122),"黑魔法反噬：巫师 -%d HP" % curse_amount,Color("#4B2066"))
	_paint_badges()
	if now < chain_until: gold_pill(Vector2(960,512),"咒语连锁！",30)
	if now-lock_at < 600: pill(Vector2(960,760),"本回合不能再出牌",Color("#552047"),23)
	if now < exhaustion_until: pill(Vector2(960,436),exhaustion_text,Color("#69587B"),21)
	var shelf_x := 1711.0 + (right_area.position.x if is_instance_valid(right_area) else 0.0)
	if now < reshuffle_until.player: pill(Vector2(shelf_x,784),"牌库已洗回")
	if now < reshuffle_until.enemy: pill(Vector2(shelf_x,369),"牌库已洗回")
