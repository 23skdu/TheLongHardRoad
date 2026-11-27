extends GutTest

var ha

func before_each() -> void:
	ha = load("res://scripts/gameplay/health_armor.gd").new()

func test_initial() -> void:
	assert_eq(ha.health, 100.0)
	assert_eq(ha.armor, 0.0)

func test_heal() -> void:
	ha.health = 50.0
	ha.heal(30.0)
	assert_eq(ha.health, 80.0)

func test_heal_cap() -> void:
	ha.health = 90.0
	ha.heal(30.0)
	assert_eq(ha.health, 100.0)

func test_armor_absorbs() -> void:
	ha.add_armor(20.0)
	var rem = ha.take_damage(15.0)
	assert_eq(ha.armor, 5.0)
	assert_eq(rem, 0.0)
	assert_eq(ha.health, 100.0)

func test_damage_through_armor() -> void:
	ha.add_armor(10.0)
	ha.take_damage(25.0)
	assert_eq(ha.armor, 0.0)
	assert_eq(ha.health, 85.0)

func test_death() -> void:
	ha.take_damage(200.0)
	assert_false(ha.is_alive())
	assert_eq(ha.health, 0.0)

func test_reset() -> void:
	ha.take_damage(50.0)
	ha.add_armor(10.0)
	ha.reset()
	assert_eq(ha.health, 100.0)
	assert_eq(ha.armor, 0.0)