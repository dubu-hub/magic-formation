# CLI input track for the unmodified main scene. No deck, save, seed, currency,
# opponent or match state is set here. The engine's MovieWriter captures the viewport.
extends SceneTree

class Pointer extends Node2D:
	var age := 100
	var spot := Vector2.ZERO
	var pressed := false
	func _process(_delta: float) -> void:
		age += 1
		queue_redraw()
	func _draw() -> void:
		if age < 16:
			var t := age / 16.0
			var anchor := spot - position
			draw_arc(anchor, 9+37*(1-pow(1-t,2)), 0, TAU, 80, Color(1,.83,.43,.94*(1-t)), 2.8, true)
			draw_circle(anchor, 18*(1-t)+4,Color(1,.78,.34,.26*(1-t)),true,-1,true)
		var s := .88 if pressed else 1.0
		var arrow := PackedVector2Array([Vector2(0,0),Vector2(23,20),Vector2(13,20),Vector2(8,29),Vector2(0,0)])
		for i in arrow.size(): arrow[i] *= s
		draw_polyline(arrow,Color('#371710'),5.5,true)
		draw_colored_polygon(arrow,Color('#ffe39e'))
		draw_polyline(arrow,Color('#fff5d1'),1.65,true)
		draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(13,20)*s,Vector2(8,29)*s]),Color('#bf7122'))

var pointer := Pointer.new()
var g
var folder: String
var trace: FileAccess
var seq := 1
func _initialize() -> void:
	folder = OS.get_cmdline_user_args()[0]
	trace = FileAccess.open(folder.path_join('marks.tsv'),FileAccess.WRITE)
	_run.call_deferred()

func mark(title: String) -> void:
	var line := '%d\t%s\t%s\t%s' % [Engine.get_frames_drawn(), g.current_screen, title, pointer.position.round()]
	trace.store_line(line)
	trace.flush()
	print(line)

func report() -> void:
	var message := 'cue %03d | %s | frame %d | %s G ' % [seq,g.current_screen,Engine.get_frames_drawn(),g.save_data.currency]
	if g.current_screen=='battle' or g.current_screen=='result':
		var state: Dictionary = g.battle.state
		message += '\nturn %d   hp %d vs %d    mana %d    selection %d    hand ' % [state.turn, state.heroes.player,state.heroes.enemy,state.mana.player,g.selected_hand]
		for id in state.hands.player:
			message += '%s:%s/%d ' % [id, g.cards_by_id[id].name,g.cards_by_id[id].cost]
		for side in ['enemy','player']:
			message += '\n%s: ' % side
			for u in state.boards[side]: message += '%s(%d,%d) A%d H%d+%d | ' % [u.name,u.col,u.row,u.attack,u.hp,u.shield]
		message += '\n' + ' / '.join(state.log.slice(0,5))
	var acts := PackedStringArray()
	var scope: Control = g.dialog if is_instance_valid(g.dialog) else g.content
	for b in scope.find_children('*','Button',true,false):
		if b.is_visible_in_tree() and not b.disabled: acts.append(b.get_meta('action',''))
	message += '\n'+', '.join(acts)+'\n'
	var img := root.get_texture().get_image()
	img.resize(1152,648,Image.INTERPOLATE_LANCZOS)
	img.save_jpg(folder.path_join('view%03d.jpg'%seq),.94)
	var f := FileAccess.open(folder.path_join('ready%03d.txt'%seq),FileAccess.WRITE)
	f.store_string(message)
	f.close()

func look(action: String, index: int) -> Vector2:
	var scope: Control = g.dialog if is_instance_valid(g.dialog) else g.content
	for b in scope.find_children('*','Button',true,false):
		if b.is_visible_in_tree() and not b.disabled and b.get_meta('action','')==action:
			if index==0: return b.get_global_transform()*(b.size/2.0)
			index -= 1
	return Vector2(-1,-1)

func move_to(p: Vector2, frames: int) -> void:
	var start := pointer.position
	var diff := p-start
	var curve := diff.orthogonal().normalized()*minf(60,diff.length()*.115)
	for j in frames:
		var t := float(j+1)/frames
		var u := t*t*(3.0-2.0*t)
		var prev := pointer.position
		pointer.position = start + diff*u + curve*sin(u*PI)
		var ev := InputEventMouseMotion.new()
		ev.position = pointer.position
		ev.global_position = ev.position
		ev.relative = ev.position-prev
		root.push_input(ev,true)
		await process_frame

func hold(n: int) -> void:
	for j in n: await process_frame

func tap(title: String) -> void:
	for down in [true,false]:
		var ev := InputEventMouseButton.new()
		ev.position = pointer.position
		ev.global_position = pointer.position
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		pointer.pressed = down
		if down:
			pointer.age = 0
			pointer.spot = pointer.position
		else: mark(title)
		root.push_input(ev,true)
		await hold(3 if down else 2)

func _run() -> void:
	print('Recording project: ',ProjectSettings.globalize_path('user://'))
	g = load('res://scenes/main.tscn').instantiate()
	root.add_child(g)
	current_scene = g
	var layer := CanvasLayer.new()
	layer.layer = 120
	root.add_child(layer)
	layer.add_child(pointer)
	pointer.position = Vector2(1432,869)
	await hold(8)
	while true:
		report()
		var file := folder.path_join('next%03d.txt'%seq)
		var start := Time.get_ticks_msec()
		# Between batches, stop advancing MovieWriter while I decide what to play.
		while not FileAccess.file_exists(file):
			DisplayServer.process_events()
			OS.delay_msec(35)
			if Time.get_ticks_msec()-start>900000:
				quit(); return
		var commands := FileAccess.get_file_as_string(file).strip_edges().split(';',false)
		seq += 1
		for line in commands:
			var a := line.strip_edges().split(' ',false)
			if a[0]=='end':
				mark('END'); trace.close(); quit(); return
			if a[0]=='wait':
				await hold(int(a[1])); continue
			if a[0]=='to':
				await move_to(Vector2(float(a[1]),float(a[2])),int(a[3]))
				continue
			var bits := a[1].split(':')
			var dest := look(bits[0],int(bits[1]) if bits.size()>1 else 0)
			if dest.x<0:
				mark('MISSING '+a[1]); break
			await move_to(dest,int(a[2]) if a.size()>2 else 18)
			await hold(int(a[3]) if a.size()>3 else 6)
			if a[0]=='tap': await tap(a[1])
			if a.size()>4: await hold(int(a[4]))
		await hold(2)
