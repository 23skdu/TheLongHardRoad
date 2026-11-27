extends GutTest

const EnemyActor := preload("res://scripts/world/enemy_actor.gd")
const PlayerController := preload("res://scripts/world/player_controller.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const Enemy := preload("res://scripts/gameplay/enemy.gd")


func test_all_enemy_archetypes_setup_ai_and_drop_coins() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var player := PlayerController.new()
	add_child_autofree(player)
	player.setup_controller(gm)

	for t in Enemy.available_types():
		var actor := EnemyActor.new()
		add_child_autofree(actor)
		actor.setup_enemy(t)
		assert_true(actor.is_alive())
		assert_gt(actor.max_health_value(), 0.0)
		assert_ne(actor.display_label(), "")
		actor.step_actor(Vector3(0, 0, 1.5), 0.1, player)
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
	# Half damage enters Phase 2; remaining defeats boss and claims Left Leg.
	boss.receive_damage(boss.max_health_value() * 0.6, gm)
	assert_true(boss.is_alive())
	var defeat := boss.receive_damage(boss.max_health_value(), gm)
	assert_false(bool(defeat["alive"]))
	assert_true(gm.has_part(gm.BodyPart.LEG_LEFT))
	# Internal helper checks.
	boss._ensure_collider(0.5, 1.8)
	boss._build_visual_for_type("ghost", false)
	boss._hide_on_death()
	assert_false(boss.visible)
