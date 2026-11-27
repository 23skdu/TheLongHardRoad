extends GutTest

var am: Node


func before_each() -> void:
	am = load("res://scripts/autoload/audio_manager.gd").new()
	add_child_autofree(am)


func test_replaying_music_replaces_stream() -> void:
	var first := AudioStreamGenerator.new()
	var second := AudioStreamGenerator.new()
	am.play_music(first)
	am.play_music(second)
	assert_eq(am.music_player.stream, second)


func test_music_and_sfx_are_independent() -> void:
	var music := AudioStreamGenerator.new()
	var sfx := AudioStreamGenerator.new()
	am.play_music(music)
	am.play_sfx(sfx)
	assert_eq(am.music_player.stream, music)
	assert_eq(am.sfx_player.stream, sfx)


func test_stopping_music_leaves_sfx_running() -> void:
	var sfx := AudioStreamGenerator.new()
	am.play_music(AudioStreamGenerator.new())
	am.play_sfx(sfx)
	am.stop_music()
	assert_false(am.music_player.playing)
	assert_eq(am.sfx_player.stream, sfx)


func test_stopped_music_can_restart() -> void:
	var music := AudioStreamGenerator.new()
	am.play_music(music)
	am.stop_music()
	am.play_music(music)
	assert_eq(am.music_player.stream, music)
