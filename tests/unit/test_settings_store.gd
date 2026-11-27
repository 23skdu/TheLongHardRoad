extends GutTest

var ss

func before_each() -> void:
	ss = load("res://scripts/gameplay/settings_store.gd").new()

func test_default_music() -> void:
	assert_eq(ss.get_setting("music_volume"), 1.0)

func test_set_get() -> void:
	ss.set_setting("music_volume", 0.5)
	assert_eq(ss.get_setting("music_volume"), 0.5)

func test_missing_default() -> void:
	assert_eq(ss.get_setting("nope", 9), 9)

func test_reset() -> void:
	ss.set_setting("music_volume", 0.1)
	ss.reset_defaults()
	assert_eq(ss.get_setting("music_volume"), 1.0)