extends GutTest

var am: Node


func before_each() -> void:
	am = load("res://scripts/autoload/audio_manager.gd").new()
	add_child_autofree(am)


func test_nodes_created() -> void:
	assert_not_null(am.music_player)
	assert_not_null(am.sfx_player)
	assert_not_null(am.ambient_player)
	assert_ne(am.music_player, am.sfx_player)


func test_play_music_sets_stream() -> void:
	var gen := AudioStreamGenerator.new()
	am.play_music(gen)
	assert_eq(am.music_player.stream, gen)


func test_play_sfx_sets_stream() -> void:
	var gen := AudioStreamGenerator.new()
	am.play_sfx(gen)
	assert_eq(am.sfx_player.stream, gen)


func test_play_null_is_ignored() -> void:
	var gen := AudioStreamGenerator.new()
	am.play_music(gen)
	am.play_sfx(gen)
	am.play_music(null)
	am.play_sfx(null)
	assert_eq(am.music_player.stream, gen)
	assert_eq(am.sfx_player.stream, gen)


func test_stop_music() -> void:
	am.play_music(AudioStreamGenerator.new())
	am.stop_music()
	assert_false(am.music_player.playing)


func test_named_sfx_set_music_intensity_and_ambient() -> void:
	assert_gte(int(am.prewarm_set(1)), 9)
	assert_eq(am.sfx_pool.size(), am.SFX_POOL_SIZE)
	assert_eq(am.spatial_pool.size(), am.SPATIAL_POOL_SIZE)
	assert_not_null(am._next_sfx_voice())
	assert_true(am.play_named_sfx("punch"))
	assert_true(am.play_named_sfx("coin_pickup"))
	assert_false(am.play_named_sfx("unknown_sfx"))
	assert_true(am.play_spatial_sfx("flame_ambience", Vector3(4.0, 1.0, 4.0)))
	assert_false(am.play_spatial_sfx("unknown_sfx", Vector3.ZERO))
	assert_true(am.play_whisper(Vector3(2.0, 1.0, 2.0)))
	var near_db: float = am.meow_volume_db_for_distance(1.5)
	var far_db: float = am.meow_volume_db_for_distance(20.0)
	assert_gt(near_db, far_db)
	assert_almost_eq(float(am.meow_volume_db_for_distance(NAN)), -36.0, 0.01)
	var near_meow: Dictionary = am.play_cat_meow(Vector3(2.0, 0.0, 0.0), Vector3.ZERO, 1.05)
	var mid_meow: Dictionary = am.play_cat_meow(Vector3(14.0, 0.0, 0.0), Vector3.ZERO, 0.95)
	var out_meow: Dictionary = am.play_cat_meow(Vector3(80.0, 0.0, 0.0), Vector3.ZERO, 1.0)
	assert_true(bool(near_meow["played"]))
	assert_true(bool(mid_meow["played"]))
	assert_false(bool(out_meow["played"]))
	assert_gt(float(near_meow["volume_db"]), float(mid_meow["volume_db"]))
	am.play_set_music(2, am.Intensity.CALM)
	assert_not_null(am.music_player.stream)
	assert_almost_eq(am.music_player.pitch_scale, 1.0, 0.001)
	am.set_intensity(am.Intensity.COMBAT)
	assert_almost_eq(am.music_player.pitch_scale, 1.08, 0.001)
	am.set_intensity(am.Intensity.BOSS)
	assert_almost_eq(am.music_player.pitch_scale, 1.18, 0.001)
	am._apply_intensity_pitch()
	am._safe_play(null)
	am._safe_play(am.sfx_player)
	assert_true(am.start_ambient_sfx("flame_ambience"))
	assert_false(am.start_ambient_sfx("does_not_exist"))
	am.stop_ambient_sfx()
	assert_false(am.ambient_player.playing)
	am.stop_all()
	assert_null(am.music_player.stream)
	assert_null(am.ambient_player.stream)


func test_theme_song_catalog_playback_and_cycling() -> void:
	var themes: Array[String] = am.available_themes()
	assert_eq(themes.size(), 8)
	assert_true(am.play_theme(themes[0]))
	assert_eq(am.current_theme_title(), "Embers of the Nameless")
	assert_not_null(am.music_player.stream)
	var next_id: String = am.cycle_theme(1)
	assert_eq(next_id, themes[1])
	assert_eq(am.current_theme_title(), "Obsidian March")
	var prev_id: String = am.cycle_theme(-1)
	assert_eq(prev_id, themes[0])
	assert_false(am.play_theme("nonexistent_song"))
	am.apply_settings({"theme_song": themes[3]})
	assert_eq(am.current_theme_id, themes[3])
	am.stop_all()
