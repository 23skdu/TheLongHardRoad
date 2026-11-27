extends GutTest

const Projectile := preload("res://scripts/world/projectile.gd")
const EnemyActor := preload("res://scripts/world/enemy_actor.gd")
const PlayerController := preload("res://scripts/world/player_controller.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")


func test_projectile_configure_flight_and_splash_impact() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var e1 := EnemyActor.new()
	var e2 := EnemyActor.new()
	add_child_autofree(e1)
	add_child_autofree(e2)
	e1.setup_enemy("flame_imp")
	e2.setup_enemy("flame_imp")
	e1.global_position = Vector3(0, 0, -5)
	e2.global_position = Vector3(1.5, 0, -5)

	var proj := Projectile.new()
	add_child_autofree(proj)
	proj.configure(Vector3.FORWARD, 20.0, 50.0, 4.0, true, Color.ORANGE, false)
	assert_true(proj.step_flight(0.1))
	var hit := proj.resolve_impact(Vector3(0, 0, -5), [e1, e2], gm)
	assert_eq(hit.size(), 2)
	assert_true(proj.expired)


func test_enemy_projectile_hits_player_and_piercing_stays_alive() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var player := PlayerController.new()
	add_child_autofree(player)
	player.setup_controller(gm)
	player.global_position = Vector3.ZERO

	var proj := Projectile.new()
	add_child_autofree(proj)
	proj.configure(Vector3.FORWARD, 15.0, 12.0, 0.0, false, Color.RED, true)
	var hit := proj.resolve_impact(Vector3.ZERO, [player], gm)
	assert_eq(hit.size(), 1)
	assert_lt(gm.vitals.health, 100.0)
	assert_false(proj.expired)
	assert_false(proj.step_flight(10.0))
