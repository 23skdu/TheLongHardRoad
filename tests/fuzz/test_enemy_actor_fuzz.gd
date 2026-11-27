extends GutTest

const EnemyActor := preload("res://scripts/world/enemy_actor.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const Enemy := preload("res://scripts/gameplay/enemy.gd")


func test_fuzz_enemy_actor_damage_and_ai_steps() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	var types := Enemy.available_types()
	for i in range(25):
		var actor := EnemyActor.new()
		add_child_autofree(actor)
		actor.setup_enemy(types[i % types.size()], rng)
		for _s in range(6):
			actor.step_actor(Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-20, 20)), rng.randf_range(0.0, 0.5))
			actor.receive_damage(rng.randf_range(-5.0, 40.0), gm)
			assert_gte(actor.current_health(), 0.0)
