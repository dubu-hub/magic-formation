# Godot CanvasItem motifs. Positions are in the same landscape design space as FolioUI.
extends Control

const Specs := preload("res://scripts/feedback_specs.gd")
const INK := Specs.INK
const GOLD := Specs.GOLD
const PAPER := Color("#FFF1CA")
const WHITE := Color("#fffdf4")
const S := 1920.0 / 1152.0
const COLS := [590,960,1330]
const BODY := preload("res://assets/fonts.otf")
const SERIF := preload("res://assets/ui/formation.ttf")
var face := FontVariation.new()
var bold := FontVariation.new()
var chip := StyleBoxFlat.new()
var gold_chip := StyleBoxFlat.new()

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 1
	size = Vector2(1920,1080)
	face.base_font = SERIF
	face.fallbacks = [BODY]
	bold.base_font = SERIF
	bold.fallbacks = [BODY]
	chip.bg_color = PAPER
	chip.border_color = INK
	chip.set_corner_radius_all(13)
	chip.set_border_width_all(2)
	gold_chip.bg_color = Color("#35210fee")
	gold_chip.border_color = Color("#ffd466")
	gold_chip.set_corner_radius_all(14)
	gold_chip.set_border_width_all(3)

static func cell(side: String, col: int, row: int) -> Vector2:
	return Vector2(COLS[col],339-183*row if side == "enemy" else 521+183*row)

static func center(u: Dictionary) -> Vector2:
	return cell(u.side,u.col,u.row) + Vector2(0,6 if u.id == "hero" else 0)

static func rise(t: float) -> float:
	return 1.0-pow(1.0-clampf(t,0,1),3)

func lettering(at: Vector2, text: String, pts: int, color: Color, outline := 0, font: Font = face) -> void:
	var pos := at + Vector2(-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x*.5,(font.get_ascent(pts)-font.get_descent(pts))*.5)
	if outline:
		var ink := Color(INK,color.a)
		draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,outline,ink)
		if pts >= 18:
			for i in 8: draw_string(font,pos+Vector2.RIGHT.rotated(i*PI*.25)*2.5,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,ink)
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts,color)

func pill(at: Vector2, text: String, color := INK, pts := 21) -> void:
	var w := bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x+36
	draw_style_box(chip,Rect2(at-Vector2(w,38)*.5,Vector2(w,38)))
	lettering(at,text,pts,color,0,bold)

func gold_pill(at: Vector2, text: String, pts := 30) -> void:
	var w := bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,pts).x+76
	draw_style_box(gold_chip,Rect2(at-Vector2(w,54)*.5,Vector2(w,54)))
	draw_arc(at-Vector2(w*.5-7,0),15,-1.5,1.5,12,Color("#ffe38d"),3,true)
	draw_arc(at+Vector2(w*.5-7,0),15,PI-1.5,PI+1.5,12,Color("#ffe38d"),3,true)
	lettering(at+Vector2(0,-1),text,pts,Color("#ffd76f"),0,bold)

func segment(a: Vector2,b: Vector2,c: Color,w := 2.0) -> void:
	draw_line(a,b,c,w,true)

func halo(p: Vector2,c: Color,r: float) -> void:
	for i in range(5,0,-1): draw_circle(p,r*i*.2,Color(c,c.a*(.27-i*.042)))
	draw_circle(p,r*.14,Color(WHITE,c.a))

func ray(a: Vector2,b: Vector2,c: Color,w := 12.0) -> void:
	segment(a,b,Color(c,c.a*.19),w*2.2)
	segment(a,b,c,w)
	segment(a,b,Color(WHITE,c.a*.9),w*.29)

func ring(p: Vector2,r: float,c: Color,w := 2.5) -> void:
	draw_arc(p,maxf(r,.5),0,TAU,44,c,w,true)

func flake(p: Vector2,r: float,c: Color) -> void:
	for i in 6:
		var v := Vector2.UP.rotated(i*PI/3)*r
		segment(p,p+v,c,maxf(1.3,r*.085))
		for d in [-1,1]: segment(p+v*.57,p+v*.57+v.rotated(d*.85)*.35,c,maxf(1.2,r*.06))

func stag(p: Vector2,k: float,c: Color) -> void:
	for d in [-1,1]:
		var x: float = k*d
		var joint := p+Vector2(35*x,-42*k)
		segment(p+Vector2(9*x,-9*k),joint,c,4*k)
		segment(joint,p+Vector2(41*x,-74*k),c,3*k)
		segment(joint,p+Vector2(24*x,-67*k),c,3*k)
		segment(p+Vector2(24*x,-28*k),p+Vector2(61*x,-49*k),c,4*k)
		segment(p+Vector2(49*x,-42*k),p+Vector2(57*x,-64*k),c,3*k)
		segment(p+Vector2(10*x,-8*k),p+Vector2(37*x,-12*k),c,5*k)
		segment(p+Vector2(37*x,-12*k),p+Vector2(14*x,2*k),c,3*k)
		segment(p+Vector2(15*x,-6*k),p+Vector2(7*x,29*k),c,4*k)
		segment(p+Vector2(7*x,29*k),p+Vector2(0,33*k),c,4*k)
		draw_circle(p+Vector2(8*x,6*k),k*2.7,c)
		segment(p+Vector2(14*x,11*k),p+Vector2(31*x,57*k),c,3*k)
	segment(p+Vector2(-14,-6)*k,p+Vector2(14,-6)*k,c,4*k)

# Normalized 16 px badges, drawn without textures. The outer transform accounts for DPI.
func glyph(id: String, c: Color) -> void:
	match id:
		"shield","immune_direct":
			draw_colored_polygon(PackedVector2Array([Vector2(-5,-3.5),Vector2(0,-5),Vector2(5,-3.5),Vector2(4,2),Vector2(0,5.5),Vector2(-4,2)]),c)
			segment(Vector2(0,-3),Vector2(0,3),Color(WHITE,c.a),1)
			if id == "immune_direct": stag(Vector2.ZERO,.075,Color(INK,c.a))
		"burn":
			draw_circle(Vector2(0,1.2),4,c)
			draw_colored_polygon(PackedVector2Array([Vector2(-4,1),Vector2(-1,-6),Vector2(1,-2),Vector2(3,-4),Vector2(4,1)]),c)
			draw_circle(Vector2(0,2),2,Color("#FFDA62",c.a))
		"slow": flake(Vector2.ZERO,5.5,c)
		"bind":
			for d in [-1,1]: ring(Vector2(d*2,0),3,c,1.4)
			segment(Vector2(-4,4),Vector2(4,-4),c,1.2)
		"taunt","delayed","sleep","stun":
			if id == "taunt": draw_circle(Vector2.ZERO,5,c)
			if id == "delayed":
				for d in [-1,1]:
					segment(Vector2(-4,d*5),Vector2(4,d*5),c,1.4)
					segment(Vector2(-3,d*4),Vector2(3,-d*4),c,1.4)
			elif id == "stun":
				for i in 5: segment(Vector2.UP.rotated(i*TAU/5)*5,Vector2.UP.rotated((i+2)*TAU/5)*5,c,1.3)
			else: lettering(Vector2.ZERO,"!" if id == "taunt" else "Z",10,Color(WHITE,c.a) if id == "taunt" else c)
		"disguise","intent_visible":
			draw_colored_polygon(PackedVector2Array([Vector2(-6,0),Vector2(-2,-3),Vector2(2,-3),Vector2(6,0),Vector2(1,3),Vector2(-1,3)]),c)
			if id == "disguise":
				for d in [-1,1]: draw_circle(Vector2(2.4*d,0),1.2,Color(INK,c.a))
			else: draw_circle(Vector2.ZERO,1.7,Color(INK,c.a))
		"atk_up","atk_down","atk_halved","no_move","no_attack":
			if id == "no_move":
				draw_circle(Vector2(0,-2),2.8,c)
				draw_circle(Vector2(-1,3),2,c)
			else:
				segment(Vector2(-4,4),Vector2(4,-4),c,2.2)
				segment(Vector2(-4,0),Vector2(0,4),c,1.4)
			if id.begins_with("no_"): segment(Vector2(-4,-4),Vector2(4,4),Color("#ff806c",c.a),1.8)
			else:
				var d := -1 if id == "atk_up" else 1
				for x in [-2,2]: segment(Vector2(x,d*2),Vector2(0,d*5),Color(WHITE,c.a),1.4)
		"untargetable_spell":
			draw_colored_polygon(PackedVector2Array([Vector2(0,-5),Vector2(5,4),Vector2(0,2),Vector2(-5,4)]),Color(c,c.a*.85))
		"patronus": stag(Vector2(0,.5),.096,c)
		"magical_creature":
			draw_circle(Vector2(0,2),2.7,c)
			for i in 4: draw_circle(Vector2((i-1.5)*2.8,absf(i-1.5)*2-4.8),1.3,c)
		"dark_curse":
			segment(Vector2(3,-5),Vector2(-2,0),c,2.5)
			segment(Vector2(-2,0),Vector2(2,0),c,2.5)
			segment(Vector2(2,0),Vector2(-3,5),c,2.5)
		"regen":
			segment(Vector2(-4,0),Vector2(4,0),c,3)
			segment(Vector2(0,-4),Vector2(0,4),c,3)
		"puppet":
			segment(Vector2(-4,-4),Vector2(4,-4),c,2)
			for i in 3: segment(Vector2((i-1)*3,-4),Vector2((i-1)*2,4),c,1.4)
		"field":
			for i in 3: segment(Vector2((i-1)*3,-4),Vector2((i-1)*3,4),c,1.5)
		_:
			draw_circle(Vector2.ZERO,4,c)
			segment(Vector2(-2,2),Vector2(2,-2),Color(INK,c.a),1.4)

func badge(p: Vector2,b: Dictionary,scale_factor: float,alpha: float,flash: float,show_value := true) -> void:
	draw_set_transform(p,0,Vector2.ONE*scale_factor)
	draw_circle(Vector2.ZERO,8.5,Color(INK,alpha))
	ring(Vector2.ZERO,7.3,Color(GOLD,alpha),1.0)
	glyph(b.id,Color(b.color,alpha))
	if show_value and b.maxDuration > 0:
		segment(Vector2(-5,5.5),Vector2(5,5.5),Color(INK,alpha),2)
		segment(Vector2(-5,5.5),Vector2(-5+10.0*b.duration/b.maxDuration,5.5),Color(b.color,alpha),2)
	if show_value and b.value and alpha > .5:
		var prefix := "+" if b.id == "atk_up" else ("-" if b.id == "atk_down" else "")
		lettering(Vector2(6,-4),prefix+str(b.value),9,WHITE,2)
	if flash > 0: draw_circle(Vector2.ZERO,8,Color(WHITE,flash))
	
	draw_set_transform(Vector2.ZERO)

func paint_spell(f: Dictionary, now: float) -> void:
	var age := now-float(f.start)
	if age < 0 or age >= f.ms: return
	var c: Color = f.color
	var a: Vector2 = f.origin
	var p: Vector2 = f.dest
	var travel := clampf((age-f.wind)/(f.hit-f.wind),0,1)
	var elapsed := age-float(f.hit)
	var impact := clampf(elapsed/f.spread,0,1)
	var fan := rise(impact)
	var tail := 1-impact
	var q := a.lerp(p,travel)
	var d := 1 if f.side == "player" else -1
	if age < f.wind:
		halo(a,c,18+38*age/f.wind)
		return
	var glow := Color(c,tail)
	var white := Color(WHITE,tail*.9)
	if f.id == "S10":
		for i in range(1,4): ring(q+Vector2(-17*i,8*i),25+fan*57,Color(c,tail*.46),3)
		glow.a *= .66
		white.a *= .74
	if elapsed < 10: halo(q,c,37)
	if elapsed >= 0 and tail > 0:
		halo(p,glow,85+32*fan)
		ring(p,19+85*fan,Color(glow,tail*.8),4)
		ring(p,16+70*fan,Color(white,tail*.52),2)
	if tail <= 0: return
	match str(f.shape):
		"beam","curse":
			ray(a.lerp(q,fan*.84),q,glow,14 if f.shape == "curse" else 10)
			if elapsed >= 0 and f.shape == "beam":
				var wand := p+Vector2(104*fan,-94*fan)
				var v := Vector2(23,-18).rotated(fan*5)
				segment(wand-v,wand+v,Color(INK,tail),8)
				segment(wand-v,wand+v,Color(GOLD,tail),3)
				halo(wand+v,white,13)
			if elapsed >= 0 and elapsed < 120 and f.shape == "curse":
				draw_rect(Rect2(p.x-174,76,348,715),Color(c,.14*(1-elapsed/120)))
		"wave":
			for i in 3:
				var wave := q+Vector2(0,i*d*26)
				var mid := -d*PI*.5
				draw_arc(wave,42+fan*94,mid-1.3,mid+1.3,26,glow,9-i*2,true)
				draw_arc(wave,39+fan*94,mid-1.3,mid+1.3,26,white,2,true)
			if elapsed > 0:
				for i in 3: ring(p-Vector2(0,d*(i+1)*35*fan),56,Color(c,tail*.48),4)
		"fire":
			var floor_y := 421 if d == 1 else 451
			var height := 330*travel
			draw_rect(Rect2(p.x-173,minf(floor_y,floor_y-d*height),346,height),Color(c,.16*travel*tail))
			for i in 11:
				var base := Vector2(p.x+(i-5)*30,floor_y)
				var tip := base+Vector2(sin(age*.03+i)*24,-d*height*(.62+.35*absf(cos(i*3.8+age*.016))))
				draw_colored_polygon(PackedVector2Array([base-Vector2(20,0),tip,base+Vector2(20,0)]), Color(c,.48*tail))
				ray(base,base.lerp(tip,.54),Color("#FFD171",tail),4.0)
		"ice":
			for i in range(-3,4):
				var v := Vector2(0,-d).rotated(i*.32)
				var b := q+v*(22+fan*72)
				var ortho := v.orthogonal()*10
				draw_colored_polygon(PackedVector2Array([b-v*25,b-ortho,b+v*37,b+ortho]),glow)
				segment(b-v*23,b+v*30,white,2)
			if elapsed >= 0: flake(p+Vector2(0,44),68,white)
		"rope":
			for strand in [-1,1]:
				var last := a
				for i in range(1,25):
					var t := i/24.0*travel
					var point := a.lerp(p,t)+Vector2(56*strand*sin(t*TAU+age*.019),-43*sin(t*PI))
					segment(last,point,glow,5)
					last = point
			if elapsed >= 0:
				draw_set_transform(p+Vector2(0,44),0,Vector2(1,.34))
				for i in 3: ring(Vector2(0,i*19),108-45*fan,glow,6)
				draw_set_transform(Vector2.ZERO)
		"dome":
			var r := 44+66*(travel*.7+fan*.3)
			for pos in f.points:
				draw_circle(pos,r,Color(c,tail*.18))
				ring(pos,r,glow,5)
				draw_arc(pos,r-9,3.5,5.2,24,white,4,true)
		"cut":
			for pos in f.points:
				var cut := Vector2(105,-71*d)
				ray(pos-cut,pos-cut+cut*2*travel,glow,9)
				segment(pos-Vector2(32,0),pos+Vector2(73,-68*d),white,2)
			if elapsed >= 0: lettering(p+Vector2(-95,-36),"穿透",23,glow,3)
		"orb","speed":
			var hand := Vector2(960,803) if d == 1 else Vector2(1480,205)
			var t := q.lerp(hand,fan)
			if f.shape == "orb":
				halo(t,glow,62)
				ring(t,23,white,2)
			else:
				for i in range(-3,4):
					var offset := Vector2(i*19,0)
					segment(t+offset,t+offset+Vector2(25,-d*(57+i*7)),glow,4)
			if elapsed >= 0: halo(hand,Color(c,tail*.75),105)
		"blast":
			for i in 12:
				var v := Vector2.UP.rotated(i*TAU/12)
				ray(q+v*fan*36,q+v*(28+fan*(115 if i%2 == 0 else 73)),glow,6)
			if elapsed >= 0:
				for pos in f.points:
					var splash := p.lerp(pos,fan)
					halo(splash,glow,42)
					ring(splash,28,white,3)
		"stag":
			halo(q,glow,112)
			stag(q+Vector2(0,6),.6+travel*.8+fan*.45,Color(c,glow.a*.85))
		"strings":
			for i in range(-2,3):
				var tip := q+Vector2(i*31,-87*d)
				segment(a,tip,glow,2.3)
				ray(tip,q+Vector2(i*22,15),glow,3.5)
			for dir in [-1,1]: halo(q+Vector2(dir*14,-7),Color("#cb8aff",tail),20)
		"bolt":
			for strand in [-1,1]:
				var last := a
				for i in range(1,13):
					var tip := a.lerp(q,i/12.0)
					if i < 12: tip.x += strand*(11+23*sin(i*4.6+age*.083))
					ray(last,tip,glow,8.0)
					last = tip
		"voice":
			for i in 3: ring(q,30+i*25+fan*87,glow,5-i)
			for dir in [-1,1]:
				var mid := q+Vector2(dir*(22+fan*56),-30*fan)
				draw_rect(Rect2(mid-Vector2(21,28),Vector2(42,56)),glow)
				segment(mid+Vector2(20*dir,-26),mid+Vector2(-19*dir,5),white,3)
		"strike":
			ray(q.lerp(a,.24),q,glow,6)
			if elapsed >= 0:
				for dir in [-1,1]: ray(p-Vector2(38,37*dir),p+Vector2(38,37*dir),glow,5)
