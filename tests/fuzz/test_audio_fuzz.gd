extends GutTest

## Fuzz: arbitrary volume and settings input must never leave a bus out of
## the engine's valid decibel range or raise a type error.

var am: Node


func before_each() -> void:
	am = load("res://scripts/autoload/audio_manager.gd").new()
	add_child_autofree(am)


func after_each() -> void:
	for bus in [am.MUSIC_BUS, am.SFX_BUS]:
		var index := AudioServer.get_bus_index(bus)
		if index != -1:
			AudioServer.set_bus_volume_db(index, 0.0)


func test_fuzz_random_volumes_stay_in_range() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1337
	var music_index := AudioServer.get_bus_index(am.MUSIC_BUS)
	var sfx_index := AudioServer.get_bus_index(am.SFX_BUS)
	for i in range(500):
		var linear := rng.randf_range(-50.0, 50.0)
		am.set_music_volume(linear)
		am.set_sfx_volume(rng.randf_range(-50.0, 50.0))
		var music_db := AudioServer.get_bus_volume_db(music_index)
		var sfx_db := AudioServer.get_bus_volume_db(sfx_index)
		assert_true(music_db >= -80.0 and music_db <= 24.0)
		assert_true(sfx_db >= -80.0 and sfx_db <= 24.0)


func test_fuzz_apply_settings_ignores_garbage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1338
	var music_index := AudioServer.get_bus_index(am.MUSIC_BUS)
	for i in range(500):
		var value: Variant = null
		match rng.randi() % 5:
			0:
				value = null
			1:
				value = "loud"
			2:
				value = {}
			3:
				value = []
			4:
				value = rng.randf_range(-10.0, 10.0)
		am.apply_settings({"music_volume": value, "sfx_volume": value})
		var db := AudioServer.get_bus_volume_db(music_index)
		assert_true(db >= -80.0 and db <= 24.0)


func test_fuzz_play_random_streams() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1339
	for i in range(50):
		if rng.randi() % 2 == 0:
			am.play_music(null)
			am.play_sfx(AudioStreamGenerator.new())
		else:
			am.play_music(AudioStreamGenerator.new())
			am.play_sfx(null)
		am.stop_music()
	assert_not_null(am.music_player)
	assert_not_null(am.sfx_player)
