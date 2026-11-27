extends GutTest

func test_fuzz_transitions_no_crash() -> void:
	var gs = load("res://scripts/gameplay/game_state.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 21
	for i in range(2000):
		var to = rng.randi() % 5
		gs.transition(to)
		assert_true(true)

func test_fuzz_settings() -> void:
	var ss = load("res://scripts/gameplay/settings_store.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 22
	for i in range(500):
		ss.set_setting("music_volume", rng.randf())
		assert_true(ss.get_setting("music_volume") >= 0.0)