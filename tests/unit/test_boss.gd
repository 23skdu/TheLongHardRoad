extends GutTest

const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")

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


func test_configure_attack_patterns_and_claim_reward() -> void:
	var gm := GameManagerScript.new()
	add_child_autofree(gm)
	var spec := CampaignData.get_level_spec(1, 1)
	b.configure(spec["boss"], 1, 1)
	assert_eq(b.boss_name, str(spec["boss"]["name"]))
	var atk1: Dictionary = b.next_attack(2.0)
	assert_eq(str(atk1["kind"]), "slam")
	var atk2: Dictionary = b.next_attack(10.0)
	assert_eq(str(atk2["kind"]), "fireball")
	# Reward cannot be claimed before defeat.
	assert_true(b.claim_reward(gm).is_empty())
	# Enter phase 2 and test enraged attacks.
	b.take_damage(b.max_health * 0.6)
	var atk_p2: Dictionary = b.next_attack(2.0)
	assert_gt(float(atk_p2["damage"]), b.damage)
	# Defeat and claim Left Leg once.
	b.take_damage(b.max_health)
	var reward: Dictionary = b.claim_reward(gm)
	assert_eq(str(reward["reward_label"]), "Left Leg")
	assert_true(gm.has_part(gm.BodyPart.LEG_LEFT))
	# Second claim is idempotent no-op.
	assert_true(b.claim_reward(gm).is_empty())
	assert_eq(str(b.next_attack(1.0)["kind"]), "none")
