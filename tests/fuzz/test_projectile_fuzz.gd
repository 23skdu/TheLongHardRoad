extends GutTest

const Projectile := preload("res://scripts/world/projectile.gd")


func test_fuzz_projectile_flight_and_impact_safe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	for i in range(40):
		var proj := Projectile.new()
		add_child_autofree(proj)
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		proj.configure(dir, rng.randf_range(-5.0, 50.0), rng.randf_range(-10.0, 100.0), rng.randf_range(-2.0, 6.0), i % 2 == 0)
		proj.step_flight(rng.randf_range(0.0, 5.0))
		var res := proj.resolve_impact(Vector3.ZERO, [null], null)
		assert_eq(res.size(), 0)
