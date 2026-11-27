extends GutTest

const ProjectilePool := preload("res://scripts/world/projectile_pool.gd")
const EnemyActor := preload("res://scripts/world/enemy_actor.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")


func test_pool_lifecycle_reuse_and_collision() -> void:
	var host := Node3D.new()
	var gm := GameManagerScript.new()
	add_child_autofree(host)
	add_child_autofree(gm)

	var enemy := EnemyActor.new()
	host.add_child(enemy)
	enemy.setup_enemy("ghost")
	enemy.position = Vector3(0.0, 0.0, -2.0)

	var pool := ProjectilePool.new()
	pool.initialize(host, 4)
	assert_eq(pool.active_count(), 0)

	var p1 := pool.acquire(Vector3(0.0, 1.0, 0.0), Vector3.FORWARD, 20.0, 50.0, 0.0, true)
	assert_not_null(p1)
	assert_eq(pool.active_count(), 1)
	var hits := pool.step_all(0.1, [enemy], gm)
	assert_eq(hits, 1)
	assert_false(enemy.is_alive())
	assert_eq(pool.active_count(), 0)

	# Reuse pool when full (round-robin eviction without allocating new nodes).
	for _i in range(6):
		assert_not_null(pool.acquire(Vector3.ZERO, Vector3.FORWARD, 10.0, 5.0))
	assert_eq(pool.active_count(), 4)
	pool.release_all()
	assert_eq(pool.active_count(), 0)
	pool.clear()
	assert_null(pool.acquire(Vector3.ZERO, Vector3.FORWARD, 10.0, 5.0))
