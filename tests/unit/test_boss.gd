extends GutTest

var b

func before_each() -> void:
	b = load("res://scripts/gameplay/boss.gd").new()

func test_initial_phase() -> void:
	assert_eq(b.current_phase(), b.Phase.PHASE_1)

func test_phase_transition() -> void:
	b.take_damage(60.0)
	assert_eq(b.current_phase(), b.Phase.PHASE_2)

func test_defeated() -> void:
	b.take_damage(200.0)
	assert_true(b.is_defeated())
	assert_eq(b.current_phase(), b.Phase.DEFEATED)

func test_dead_no_damage() -> void:
	b.take_damage(200.0)
	var h = b.health
	b.take_damage(50.0)
	assert_eq(b.health, h)