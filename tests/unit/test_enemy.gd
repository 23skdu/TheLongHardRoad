extends GutTest

var e


func before_each() -> void:
	e = load("res://scripts/gameplay/enemy.gd").new()


func test_alive_initial() -> void:
	assert_true(e.is_alive)


func test_take_damage() -> void:
	e.take_damage(10.0)
	assert_eq(e.health, 20.0)
	assert_true(e.is_alive)


func test_death() -> void:
	e.take_damage(50.0)
	assert_false(e.is_alive)
	assert_eq(e.health, 0.0)


func test_dead_no_damage() -> void:
	e.take_damage(50.0)
	e.take_damage(10.0)
	assert_eq(e.health, 0.0)


func test_attack() -> void:
	assert_eq(e.attack(), 5.0)
	e.take_damage(50.0)
	assert_eq(e.attack(), 0.0)


func test_archetypes_ai_and_coin_drops() -> void:
	var EnemyCls = load("res://scripts/gameplay/enemy.gd")
	var types: Array[String] = EnemyCls.available_types()
	assert_gte(types.size(), 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for t in types:
		var inst = EnemyCls.create_type(t, rng)
		assert_gt(inst.max_health, 0.0)
		assert_eq(inst.step_ai(50.0, 0.1), "patrol")
		assert_eq(inst.step_ai(inst.sight_range - 1.0, 0.1), "chase")
		assert_eq(inst.step_ai(1.0, 0.1), "attack")
		assert_gt(inst.coin_drop_value(rng), 0)
		inst.take_damage(999.0)
		assert_eq(inst.step_ai(1.0, 0.1), "dead")
