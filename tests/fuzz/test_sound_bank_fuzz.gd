extends GutTest

const SoundBank := preload("res://scripts/audio/sound_bank.gd")


func test_fuzz_sound_bank_queries_never_crash() -> void:
	var bank := SoundBank.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var names := bank.available_sfx()
	for i in range(60):
		var s := rng.randi_range(-3, 7)
		var is_boss := rng.randi_range(0, 1) == 1
		var m := bank.get_music_stream(s, is_boss)
		assert_not_null(m)
		assert_gt(m.data.size(), 0)
		if i % 3 == 0:
			var picked := names[rng.randi_range(0, names.size() - 1)]
			assert_not_null(bank.get_sfx_stream(picked))
		else:
			assert_null(bank.get_sfx_stream("unknown_%d" % i))
	bank.clear_cache()
