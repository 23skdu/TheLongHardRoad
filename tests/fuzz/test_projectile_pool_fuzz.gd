extends GutTest

const ProjectilePool := preload("res://scripts/world/projectile_pool.gd")


func test_fuzz_projectile_pool_rapid_acquire_and_step() -> void:
	var host := Node3D.new()
	add_child_autofree(host)
	var pool := ProjectilePool.new()
	pool.initialize(host, 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in range(50):
		var dir := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0))
		pool.acquire(Vector3.ZERO, dir, rng.randf_range(5.0, 30.0), rng.randf_range(1.0, 40.0), rng.randf_range(0.0, 4.0), i % 2 == 0)
		pool.step_all(rng.randf_range(0.05, 1.0), [], null)
		assert_lte(pool.active_count(), 6)
	pool.clear()
