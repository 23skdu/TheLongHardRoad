extends GutTest

const TEST_SETTINGS_PATH: String = "user://test_settings_unit.json"

var ss


func before_each() -> void:
	ss = load("res://scripts/gameplay/settings_store.gd").new()


func after_each() -> void:
	var abs_path := ProjectSettings.globalize_path(TEST_SETTINGS_PATH)
	if FileAccess.file_exists(abs_path):
		DirAccess.remove_absolute(abs_path)


func test_default_music() -> void:
	assert_eq(ss.get_setting("music_volume"), 1.0)
	assert_eq(ss.get_setting("text_scale"), 1.0)


func test_set_get() -> void:
	ss.set_setting("music_volume", 0.5)
	ss.set_setting("text_scale", 2.5)
	assert_eq(ss.get_setting("music_volume"), 0.5)
	assert_eq(ss.get_setting("text_scale"), 1.5)


func test_missing_default() -> void:
	assert_eq(ss.get_setting("nope", 9), 9)


func test_reset() -> void:
	ss.set_setting("music_volume", 0.1)
	ss.reset_defaults()
	assert_eq(ss.get_setting("music_volume"), 1.0)


func test_to_dict_is_a_copy() -> void:
	var snapshot: Dictionary = ss.to_dict()
	snapshot["music_volume"] = 0.1
	assert_eq(ss.get_setting("music_volume"), 1.0)
	assert_eq(snapshot["sfx_volume"], 1.0)


func test_apply_to_audio_manager() -> void:
	var am = load("res://scripts/autoload/audio_manager.gd").new()
	add_child_autofree(am)
	ss.set_setting("music_volume", 0.5)
	ss.set_setting("sfx_volume", 0.25)
	ss.apply_to(am)
	var music_index := AudioServer.get_bus_index(am.MUSIC_BUS)
	var sfx_index := AudioServer.get_bus_index(am.SFX_BUS)
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), linear_to_db(0.5), 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_index), linear_to_db(0.25), 0.001)
	AudioServer.set_bus_volume_db(music_index, 0.0)
	AudioServer.set_bus_volume_db(sfx_index, 0.0)


func test_apply_to_ignores_targets_without_support() -> void:
	var journal = load("res://scripts/gameplay/clue_journal.gd").new()
	journal.add_clue("keep me")
	ss.apply_to(journal)
	ss.apply_to(null)
	assert_eq(journal.count(), 1)
	assert_true(journal.has_clue("keep me"))


func test_save_and_load_file_roundtrip() -> void:
	ss.set_setting("music_volume", 0.7)
	ss.set_setting("colorblind", true)
	ss.set_setting("fullscreen", true)
	ss.set_setting("text_scale", 1.25)
	ss.set_setting("theme_song", "obsidian_march")
	assert_true(ss.save_to_file(TEST_SETTINGS_PATH))
	var other = load("res://scripts/gameplay/settings_store.gd").new()
	assert_true(other.load_from_file(TEST_SETTINGS_PATH))
	assert_almost_eq(float(other.get_setting("music_volume")), 0.7, 0.001)
	assert_true(bool(other.get_setting("colorblind")))
	assert_true(bool(other.get_setting("fullscreen")))
	assert_almost_eq(float(other.get_setting("text_scale")), 1.25, 0.001)
	assert_eq(str(other.get_setting("theme_song")), "obsidian_march")

	# Security: reject traversal/non-user paths and clamp out-of-range/NaN values.
	var script = load("res://scripts/gameplay/settings_store.gd")
	assert_true(script.apply_fullscreen(true))
	assert_false(script.apply_fullscreen(false))
	assert_true(script.is_safe_settings_path(TEST_SETTINGS_PATH))
	assert_false(script.is_safe_settings_path("/etc/settings.json"))
	assert_false(script.is_safe_settings_path("user://../escape.json"))
	assert_false(script.is_safe_settings_path("user://not_json.txt"))
	assert_false(ss.save_to_file("/tmp/escape.json"))
	assert_false(ss.load_from_file("user://../escape.json"))
	ss.set_setting("music_volume", -5.0)
	assert_almost_eq(float(ss.get_setting("music_volume")), 0.0, 0.001)
	ss.set_setting("sfx_volume", 99.0)
	assert_almost_eq(float(ss.get_setting("sfx_volume")), 1.5, 0.001)
	ss.set_setting("music_volume", NAN)
	assert_almost_eq(float(ss.get_setting("music_volume")), 0.0, 0.001)
