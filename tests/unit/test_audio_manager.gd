extends GutTest

var am: Node


func before_each() -> void:
	am = load("res://scripts/autoload/audio_manager.gd").new()
	add_child_autofree(am)


func test_nodes_created() -> void:
	assert_not_null(am.music_player)
	assert_not_null(am.sfx_player)


func test_play_null_safe() -> void:
	am.play_music(null)
	am.play_sfx(null)
	assert_true(true)


func test_stop_music() -> void:
	am.stop_music()
	assert_true(true)