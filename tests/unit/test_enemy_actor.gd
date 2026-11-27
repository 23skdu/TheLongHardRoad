extends GutTest

const EnemyActor := preload("res://scripts/world/enemy_actor.gd")
const PlayerController := preload("res://scripts/world/player_controller.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")
const Enemy := preload("res://scripts/gameplay/enemy.gd")


func test_all_enemy_archetypes_setup_ai_corridor_pathing_and_drop_coins() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var player := PlayerController.new()
	add_child_autofree(player)
	player.setup_controller(gm)
	var maze := MazeGenerator.generate(1, 1)

	# Verify corridor BFS step never steps into a wall.
	var next_cell := EnemyActor.compute_next_corridor_step(maze, maze["spawn"], maze["boss_cell"])
	assert_ne(MazeGenerator.cell_at(maze, next_cell.x, next_cell.y), MazeGenerator.CELL_WALL)
	assert_eq(EnemyActor.compute_next_corridor_step({}, Vector2i(1, 1), Vector2i(2, 2)), Vector2i(1, 1))

	for t in Enemy.available_types():
		var actor := EnemyActor.new()
		add_child_autofree(actor)
		actor.setup_enemy(t)
		assert_true(actor.is_alive())
		assert_gt(actor.max_health_value(), 0.0)
		assert_ne(actor.display_label(), "")
		if t == "ghost":
			assert_not_null(actor.ghost_rig)
			assert_not_null(actor.ghost_rig.get_node_or_null("Head"))
			assert_not_null(actor.ghost_rig.get_node_or_null("LeftEye"))
			assert_not_null(actor.ghost_rig.get_node_or_null("LeftHand"))
			assert_not_null(actor.ghost_rig.get_node_or_null("RightThigh"))
			assert_not_null(actor.ghost_rig.get_node_or_null("Accent"))
		actor.step_actor(Vector3(0, 0, 1.5), 0.1, player, maze, 4.0, true)
		actor._apply_planar_move(Vector3(1.0, 0.0, 0.0), 0.05)
		var before_coins := gm.coin_count()
		var res := actor.receive_damage(500.0, gm)
		assert_false(bool(res["alive"]))
		assert_gt(gm.coin_count(), before_coins)
		assert_eq(actor.step_actor(Vector3.ZERO, 0.1, player), "dead")


func test_boss_actor_phases_and_reward_claiming() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var spec := CampaignData.get_level_spec(1, 1)
	var boss := EnemyActor.new()
	add_child_autofree(boss)
	boss.setup_boss(spec["boss"], 1, 1)
	assert_true(boss.is_alive())
	assert_eq(boss.current_health(), boss.max_health_value())
	boss.step_actor(Vector3(0, 0, 2.0), 0.2, null)
	boss.receive_damage(boss.max_health_value() * 0.6, gm)
	assert_true(boss.is_alive())
	var defeat := boss.receive_damage(boss.max_health_value(), gm)
	assert_false(bool(defeat["alive"]))
	assert_true(gm.has_part(gm.BodyPart.LEG_LEFT))
	boss._ensure_collider(0.5, 1.8)
	boss._build_visual_for_type("ghost", false)
	boss._build_humanoid_ghost_visual(Color.GOLD)
	var tmp_part: MeshInstance3D = boss._add_ghost_part(boss.ghost_rig, "TmpPart", BoxMesh.new(), null, Vector3.ZERO)
	assert_not_null(tmp_part)
	for s in range(1, 4):
		for l in range(1, 7):
			var th: Dictionary = boss._boss_theme(s, l)
			assert_true(th.has("weapon"))
			boss._build_boss_visual(s, l)
			assert_not_null(boss.ghost_rig)
	boss._hide_on_death()
	assert_false(boss.visible)
