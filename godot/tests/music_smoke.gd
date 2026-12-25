extends SceneTree

class TestGame extends "res://scripts/main.gd":
	func _load_progress() -> Dictionary:
		var save := GameEconomy.new_save(cards)
		save["features_unlocked"] = true
		return save
	func _save() -> void: pass

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var game := TestGame.new()
	root.add_child(game)
	var score := game.score
	var lobby := score.players[0]
	var duel := score.players[1]
	assert(lobby.stream.loop and duel.stream.loop and lobby.stream != duel.stream)
	await create_timer(1.1).timeout
	assert(lobby.playing and lobby.volume_linear > 0.4 and not duel.playing)
	var t := lobby.get_playback_position()
	game.show_deck()
	game.show_honors()
	assert(lobby.get_playback_position() >= t)
	game._try_card("S01")
	assert(score.current == score.FOLIO)
	game.show_menu()
	game.start_battle("格兰芬多")
	await create_timer(1.1).timeout
	assert(duel.playing and duel.volume_linear > 0.4 and lobby.stream_paused)
	t = duel.get_playback_position()
	game.refresh_battle()
	assert(duel.get_playback_position() >= t)
	game._settings()
	game._set_channel(true)
	await create_timer(0.35).timeout
	assert(duel.stream_paused and not game.save_data.music_on and game.sounds_on)
	game._set_channel(true)
	game._close_dialog()
	game.show_menu()
	game.trial_ui.start_trial(0,"gryffindor")
	assert(score.current == score.DUEL)
	game.trial_ui.open_map()
	await create_timer(1.1).timeout
	assert(score.current == score.FOLIO and duel.stream_paused and not lobby.stream_paused)
	game._toggle_mute()
	await create_timer(0.3).timeout
	assert(lobby.stream_paused and game.save_data.muted)
	game._toggle_mute()
	assert(not lobby.stream_paused)
	game.queue_free()
	await create_timer(0.2).timeout
	print("Music transitions passed")
	quit()
