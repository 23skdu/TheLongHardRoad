extends GutTest

## Bus layout, mixing, and settings application for the audio manager.

var am: Node
var music_index := -1
var sfx_index := -1


func before_each() -> void:
	am = load("res://scripts/autoload/audio_manager.gd").new()
	add_child_autofree(am)
	music_index = AudioServer.get_bus_index(am.MUSIC_BUS)
	sfx_index = AudioServer.get_bus_index(am.SFX_BUS)
	_reset_volumes()


func after_each() -> void:
	_reset_volumes()


func _reset_volumes() -> void:
	for index in [music_index, sfx_index]:
		if index != -1:
			AudioServer.set_bus_volume_db(index, 0.0)


func test_bus_layout_present() -> void:
	assert_ne(music_index, -1)
	assert_ne(sfx_index, -1)
	assert_ne(music_index, sfx_index)


func test_players_assigned_to_their_buses() -> void:
	assert_eq(am.music_player.bus, am.MUSIC_BUS)
	assert_eq(am.sfx_player.bus, am.SFX_BUS)


func test_set_music_volume() -> void:
	am.set_music_volume(0.5)
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), linear_to_db(0.5), 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_index), 0.0, 0.001)


func test_set_sfx_volume() -> void:
	am.set_sfx_volume(0.25)
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_index), linear_to_db(0.25), 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), 0.0, 0.001)


func test_volume_is_clamped() -> void:
	am.set_music_volume(-3.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), -80.0, 0.001)
	am.set_music_volume(999.0)
	# Gain is capped at 4x, which is +12.04 dB (well inside the 24 dB limit).
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), linear_to_db(4.0), 0.001)


func test_apply_settings() -> void:
	am.apply_settings({"music_volume": 0.25, "sfx_volume": 0.75})
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), linear_to_db(0.25), 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_index), linear_to_db(0.75), 0.001)


func test_apply_settings_ignores_non_numeric_values() -> void:
	am.apply_settings({"music_volume": "loud", "sfx_volume": {}})
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), 0.0, 0.001)
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx_index), 0.0, 0.001)


func test_apply_settings_missing_keys_keep_current_volume() -> void:
	am.set_music_volume(0.5)
	am.apply_settings({})
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), linear_to_db(0.5), 0.001)


func test_volume_to_db_bounds() -> void:
	var cls = load("res://scripts/autoload/audio_manager.gd")
	assert_almost_eq(cls.volume_to_db(1.0), 0.0, 0.001)
	assert_almost_eq(cls.volume_to_db(0.0), -80.0, 0.001)
	assert_almost_eq(cls.volume_to_db(-1.0), -80.0, 0.001)
	assert_almost_eq(cls.volume_to_db(100.0), linear_to_db(4.0), 0.001)


func test_set_bus_volume_ignores_unknown_bus() -> void:
	am.set_music_volume(0.5)
	am._set_bus_volume("NoSuchBus", 0.25)
	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), linear_to_db(0.5), 0.001)


func test_assign_buses_is_idempotent() -> void:
	am._assign_buses()
	am._assign_buses()
	assert_eq(am.music_player.bus, am.MUSIC_BUS)
	assert_eq(am.sfx_player.bus, am.SFX_BUS)
