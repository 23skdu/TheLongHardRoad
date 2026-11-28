extends GutTest

const ZagreusCat := preload("res://scripts/world/zagreus_cat.gd")
const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")


func test_fuzz_zagreus_cat_all_sets_deltas_and_invariants() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128
	for s in range(1, 4):
		var l := rng.randi_range(1, 6)
		var maze := MazeGenerator.generate(s, l)
		var cat := ZagreusCat.new()
		add_child_autofree(cat)
		assert_true(cat.setup_cat(maze, s, l, 4.0, 3.8))
		assert_false(cat.can_attack())
		assert_false(cat.can_be_attacked())

		# Fuzz normal, zero, negative, huge, NaN, and Inf delta values.
		for _step in range(80):
			var dt := rng.randf_range(-0.1, 0.4)
			var ppos := Vector3(rng.randf_range(-40.0, 120.0), 0.0, rng.randf_range(-40.0, 120.0))
			var res: Dictionary = cat.step_cat(dt, ppos, null)
			assert_true(cat.position.is_finite())
			assert_almost_eq(cat.basis.orthonormalized().determinant(), 1.0, 0.05)
			assert_lte(int(res["active_prints"]), ZagreusCat.MAX_PAW_PRINTS)

		var nan_res: Dictionary = cat.step_cat(NAN, Vector3.ZERO, null)
		assert_almost_eq(float(nan_res["moved"]), 0.0, 0.001)
		var inf_res: Dictionary = cat.step_cat(INF, Vector3.ZERO, null)
		assert_almost_eq(float(inf_res["moved"]), 0.0, 0.001)
