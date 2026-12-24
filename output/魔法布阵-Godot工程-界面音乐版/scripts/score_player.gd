# Two imported loops from the clean update trailer score. This node lives outside
# the rebuilt page tree: dealing a card or paging through a book must not restart it.
extends Node

const FOLIO := 0
const DUEL := 1
const SILENT := -1
const TRACKS := [preload("res://assets/music/folio.ogg"), preload("res://assets/music/duel.ogg")]
const LEVELS := [0.54, 0.58]
var players: Array[AudioStreamPlayer] = []
var current := SILENT
var _fade: Tween

func _ready() -> void:
	for track in TRACKS:
		var player := AudioStreamPlayer.new()
		player.stream = track
		player.volume_linear = 0.0
		add_child(player)
		players.append(player)

func select(in_duel: bool, enabled: bool) -> void:
	var target := (DUEL if in_duel else FOLIO) if enabled else SILENT
	if target == current: return
	current = target
	# Reverse a running transition from its actual levels, including rapid replay.
	if _fade != null: _fade.kill()
	_fade = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i in players.size():
		var player := players[i]
		if i == target:
			if player.stream_paused: player.stream_paused = false
			elif not player.playing: player.play()
		elif not player.playing or player.stream_paused:
			continue
		_fade.tween_property(player, "volume_linear", LEVELS[i] if i == target else 0.0,
				0.18 if target == SILENT else 0.9)
	_fade.chain().tween_callback(_pause_inactive)

func _pause_inactive() -> void:
	for i in players.size():
		if i != current and players[i].playing:
			players[i].stream_paused = true

func _exit_tree() -> void:
	for player in players:
		player.stop()
