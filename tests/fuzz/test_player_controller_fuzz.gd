extends GutTest

const PlayerController := preload("res://scripts/world/player_controller.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")


func test_fuzz_player_controller_inputs_and_damage() -> void:
	var gm := GameManagerScript.new()
	var player := PlayerController.new()
	add_child_autofree(gm)
	add_child_autofree(player)
	player.setup_controller(gm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	for i in range(60):
		player.apply_look(rng.randf_range(-2.0, 2.0), rng.randf_range(-3.0, 3.0))
		assert_gte(player.pitch, -1.35)
		assert_lte(player.pitch, 1.35)
		player.compute_step_velocity(Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)), i % 2 == 0, i % 3 == 0, i % 5 == 0, 0.016)
		player.cycle_active_weapon(rng.randi_range(-1, 1))
		player.perform_attack([])
		player.apply_incoming_damage(rng.randf_range(-5.0, 10.0))
		assert_gte(gm.vitals.health, 0.0)
