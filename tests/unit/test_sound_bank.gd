extends GutTest

const SoundBank := preload("res://scripts/audio/sound_bank.gd")

var bank: RefCounted


func before_each() -> void:
	bank = SoundBank.new()


func test_music_streams_for_all_sets_and_boss_mode() -> void:
	for s in range(1, 4):
		var calm: AudioStreamWAV = bank.get_music_stream(s, false)
		var boss: AudioStreamWAV = bank.get_music_stream(s, true)
		assert_not_null(calm)
		assert_not_null(boss)
		assert_ne(calm, boss)
		assert_eq(calm.loop_mode, AudioStreamWAV.LOOP_FORWARD)
		assert_gt(calm.data.size(), 0)
		assert_gt(boss.data.size(), 0)
	# Caching returns identical stream instance.
	assert_eq(bank.get_music_stream(1, false), bank.get_music_stream(1, false))


func test_all_named_sfx_synthesize_valid_wav() -> void:
	var names: Array[String] = bank.available_sfx()
	assert_gt(names.size(), 20)
	for sfx_name in names:
		var stream: AudioStreamWAV = bank.get_sfx_stream(sfx_name)
		assert_not_null(stream, "Missing SFX: " + sfx_name)
		assert_gt(stream.data.size(), 0)
	assert_null(bank.get_sfx_stream(""))
	assert_null(bank.get_sfx_stream("nonexistent_sfx"))


func test_clear_cache_regenerates_streams() -> void:
	var first: AudioStreamWAV = bank.get_sfx_stream("punch")
	bank.clear_cache()
	var second: AudioStreamWAV = bank.get_sfx_stream("punch")
	assert_not_null(second)
	assert_ne(first, second)


func test_internal_synth_primitives_produce_bounded_pcm() -> void:
	bank._ensure_lut()
	assert_almost_eq(float(bank._lut_sin(0.25)), 1.0, 0.02)
	assert_gte(int(bank.prewarm(1)), 9)
	var buf := PackedByteArray()
	buf.resize(4)
	bank._pack_sample(buf, 0, 2.0)
	bank._pack_sample(buf, 1, -2.0)
	var wav: AudioStreamWAV = bank._make_wav(buf, false)
	assert_eq(wav.data.size(), 4)
	assert_not_null(bank._build_sfx("kick"))
	assert_not_null(bank._synth_drone(50.0, 0.05, false))
	assert_not_null(bank._synth_impact(200.0, 60.0, 0.05, 0.5))
	assert_not_null(bank._synth_sweep(500.0, 100.0, 0.05, 0.2, true))
	assert_not_null(bank._synth_chord([440.0, 660.0], 0.05))
	assert_not_null(bank._synth_ambience(0.05, 80.0, 0.6))
	assert_not_null(bank._synth_cat_meow(0.25))
	assert_not_null(bank._synth_theme({"root": 55.0, "steps": [110.0, 146.83], "duration": 0.5}))


func test_all_eight_theme_songs_synthesize_and_cache() -> void:
	var ids: Array[String] = SoundBank.available_theme_ids()
	assert_eq(ids.size(), 8)
	var seen_titles := {}
	for tid in ids:
		var title := SoundBank.get_theme_title(tid)
		assert_ne(title, "")
		assert_false(seen_titles.has(title))
		seen_titles[title] = true
		var wav: AudioStreamWAV = bank.get_theme_stream(tid)
		assert_not_null(wav)
		assert_eq(wav.loop_mode, AudioStreamWAV.LOOP_FORWARD)
		assert_gt(wav.data.size(), 0)
	assert_eq(bank.get_theme_stream(ids[0]), bank.get_theme_stream(ids[0]))
	assert_eq(SoundBank.get_theme_title("unknown_track"), SoundBank.get_theme_title(ids[0]))
	assert_not_null(bank.get_theme_stream("unknown_track"))
