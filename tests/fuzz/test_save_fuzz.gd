extends GutTest

func test_fuzz_clue_uniqueness() -> void:
	var cj = load("res://scripts/gameplay/clue_journal.gd").new()
	var rng = RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(1000):
		var t = "clue_%d" % (rng.randi() % 50)
		cj.add_clue(t)
	assert_true(cj.count() <= 50)

func test_fuzz_save_roundtrip() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 6
	for i in range(200):
		var sd = load("res://scripts/gameplay/save_data.gd").new()
		sd.set_value("n", rng.randi())
		var d = sd.to_dict()
		var sd2 = load("res://scripts/gameplay/save_data.gd").new()
		sd2.from_dict(d)
		assert_eq(sd.get_value("n"), sd2.get_value("n"))