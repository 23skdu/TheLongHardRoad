extends CharacterBody3D

## 3D runtime actor wrapping either a regular Enemy (Set 1 Ghosts or Set 2-3
## Demons) or a multi-phase campaign Boss, with distinct 3D silhouettes, AI
## movement/attack execution, hit feedback, coin drops, and boss-defeat rewards.

const Enemy := preload("res://scripts/gameplay/enemy.gd")
const Boss := preload("res://scripts/gameplay/boss.gd")
const Pickup := preload("res://scripts/gameplay/pickup.gd")
const HellMaterials := preload("res://scripts/world/hell_materials.gd")

signal enemy_defeated(actor: Node, coin_value: int)
signal boss_defeated(actor: Node, reward: Dictionary)
signal boss_phase_changed(actor: Node, phase: int)

var is_boss_actor: bool = false
var enemy_model: RefCounted = null
var boss_model: RefCounted = null
var archetype_id: String = "ghost"
var body_mesh: MeshInstance3D = null
var rng := RandomNumberGenerator.new()
var attack_cooldown_timer: float = 0.0
var patrol_angle: float = 0.0


func _ready() -> void:
	rng.seed = int(abs(get_instance_id())) % 100000 + 17


func setup_enemy(type_name: String, custom_rng: RandomNumberGenerator = null) -> void:
	is_boss_actor = false
	boss_model = null
	var use_rng := custom_rng if custom_rng != null else rng
	enemy_model = Enemy.create_type(type_name, use_rng)
	archetype_id = enemy_model.type_id
	name = "Enemy_%s" % archetype_id
	_ensure_collider(0.55, 1.8)
	_build_visual_for_type(archetype_id, false)


func setup_boss(boss_spec: Dictionary, set_num: int, level_num: int) -> void:
	is_boss_actor = true
	enemy_model = null
	boss_model = Boss.new()
	boss_model.configure(boss_spec, set_num, level_num)
	archetype_id = "boss_s%d_l%d" % [set_num, level_num]
	name = "Boss_%d_%d" % [set_num, level_num]
	_ensure_collider(0.95, 2.8)
	_build_visual_for_type("boss", true)


func is_alive() -> bool:
	if is_boss_actor and boss_model != null:
		return not boss_model.is_defeated()
	if enemy_model != null:
		return enemy_model.is_alive
	return false


func current_health() -> float:
	if is_boss_actor and boss_model != null:
		return boss_model.health
	if enemy_model != null:
		return enemy_model.health
	return 0.0


func max_health_value() -> float:
	if is_boss_actor and boss_model != null:
		return boss_model.max_health
	if enemy_model != null:
		return enemy_model.max_health
	return 1.0


func display_label() -> String:
	if is_boss_actor and boss_model != null:
		return "%s — %s" % [boss_model.boss_name, boss_model.boss_title]
	if enemy_model != null:
		return enemy_model.display_name
	return "Demon"


func receive_damage(amount: float, gm: Object = null) -> Dictionary:
	if not is_alive():
		return {"alive": false, "reward": {}, "coin": 0}
	var dmg := maxf(0.0, amount)
	if is_boss_actor and boss_model != null:
		var prev_phase: int = boss_model.current_phase()
		boss_model.take_damage(dmg)
		if boss_model.current_phase() != prev_phase:
			boss_phase_changed.emit(self, boss_model.current_phase())
		if boss_model.is_defeated():
			var reward: Dictionary = boss_model.claim_reward(gm)
			_hide_on_death()
			boss_defeated.emit(self, reward)
			return {"alive": false, "reward": reward, "coin": 0}
		return {"alive": true, "reward": {}, "coin": 0}

	if enemy_model != null:
		enemy_model.take_damage(dmg)
		if not enemy_model.is_alive:
			var coin_val: int = enemy_model.coin_drop_value(rng)
			if gm != null:
				var coin_pickup := Pickup.new(Pickup.Type.COIN, coin_val)
				coin_pickup.apply_to(gm)
			_hide_on_death()
			enemy_defeated.emit(self, coin_val)
			return {"alive": false, "reward": {}, "coin": coin_val}
	return {"alive": true, "reward": {}, "coin": 0}


func step_actor(player_pos: Vector3, delta: float, player_node: Object = null) -> String:
	if not is_alive():
		return "dead"
	var dt := maxf(0.0, delta)
	var flat_delta := Vector3(player_pos.x - global_position.x, 0.0, player_pos.z - global_position.z)
	var dist := flat_delta.length()
	var move_dir := flat_delta.normalized() if dist > 0.01 else Vector3.ZERO

	if is_boss_actor and boss_model != null:
		attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - dt)
		var desired_speed: float = boss_model.move_speed * (1.25 if boss_model.current_phase() == Boss.Phase.PHASE_2 else 1.0)
		if dist > 2.8 and dist < 24.0:
			global_position += move_dir * desired_speed * dt
		if dist <= 16.0 and attack_cooldown_timer <= 0.0:
			var atk: Dictionary = boss_model.next_attack(dist)
			attack_cooldown_timer = 1.1 if boss_model.current_phase() == Boss.Phase.PHASE_2 else 1.5
			if player_node != null and dist <= float(atk["range"]) and player_node.has_method("apply_incoming_damage"):
				var res: Dictionary = player_node.apply_incoming_damage(float(atk["damage"]))
				if float(res.get("reflected", 0.0)) > 0.0:
					receive_damage(float(res["reflected"]))
			return str(atk["kind"])
		return "chase"

	if enemy_model != null:
		var intent: String = enemy_model.step_ai(dist, dt)
		match intent:
			"patrol":
				patrol_angle += dt * 0.9
				global_position += Vector3(cos(patrol_angle), 0.0, sin(patrol_angle)) * (enemy_model.move_speed * 0.25) * dt
			"chase":
				if dist > 1.6:
					global_position += move_dir * enemy_model.move_speed * dt
			"attack":
				var hit_dmg: float = enemy_model.attack()
				if player_node != null and player_node.has_method("apply_incoming_damage"):
					var res: Dictionary = player_node.apply_incoming_damage(hit_dmg)
					if float(res.get("reflected", 0.0)) > 0.0:
						receive_damage(float(res["reflected"]))
		return intent
	return "idle"


func _ensure_collider(radius: float, height: float) -> void:
	var existing := get_node_or_null("Collider")
	if existing != null:
		return
	var col := CollisionShape3D.new()
	col.name = "Collider"
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	col.position = Vector3(0.0, height * 0.5, 0.0)
	add_child(col)


func _build_visual_for_type(kind: String, boss_scale: bool) -> void:
	if body_mesh != null and is_instance_valid(body_mesh):
		body_mesh.queue_free()
	body_mesh = MeshInstance3D.new()
	body_mesh.name = "Visual"

	var mesh: Mesh
	var mat: StandardMaterial3D
	match kind:
		"ghost":
			var cap := CapsuleMesh.new()
			cap.radius = 0.4
			cap.height = 1.6
			mesh = cap
			var coin_tint := Color(0.85, 0.92, 1.0)
			if enemy_model != null and enemy_model.ghost_profile != null:
				if enemy_model.ghost_profile.coin_value >= 25:
					coin_tint = Color(1.0, 0.85, 0.2)
				elif enemy_model.ghost_profile.coin_value >= 5:
					coin_tint = Color(0.85, 0.90, 0.98)
			mat = HellMaterials.create_emissive_material(Color(0.7, 0.85, 0.95), coin_tint, 1.4, 0.55)
		"flame_imp":
			var cap := CapsuleMesh.new()
			cap.radius = 0.38
			cap.height = 1.45
			mesh = cap
			mat = HellMaterials.create_emissive_material(Color(0.65, 0.14, 0.05), Color(1.0, 0.35, 0.05), 1.6)
		"bone_stalker":
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.32
			cyl.bottom_radius = 0.28
			cyl.height = 1.85
			mesh = cyl
			mat = HellMaterials.create_emissive_material(Color(0.82, 0.74, 0.62), Color(0.4, 0.08, 0.04), 0.7)
		"hellhound":
			var box := BoxMesh.new()
			box.size = Vector3(0.7, 0.85, 1.35)
			mesh = box
			mat = HellMaterials.create_emissive_material(Color(0.32, 0.04, 0.04), Color(1.0, 0.22, 0.02), 1.4)
		"cacodemon":
			var sph := SphereMesh.new()
			sph.radius = 0.75
			sph.height = 1.5
			mesh = sph
			mat = HellMaterials.create_emissive_material(Color(0.75, 0.08, 0.12), Color(0.95, 0.15, 0.25), 1.8)
		"obsidian_golem":
			var box := BoxMesh.new()
			box.size = Vector3(1.2, 2.2, 1.1)
			mesh = box
			mat = HellMaterials.create_emissive_material(Color(0.12, 0.10, 0.15), Color(1.0, 0.32, 0.04), 1.1)
		"arch_fiend":
			var prism := CylinderMesh.new()
			prism.top_radius = 0.65
			prism.bottom_radius = 0.45
			prism.height = 2.15
			mesh = prism
			mat = HellMaterials.create_emissive_material(Color(0.45, 0.04, 0.28), Color(1.0, 0.18, 0.45), 2.0)
		_:
			var cap := CapsuleMesh.new()
			cap.radius = 0.85 if boss_scale else 0.45
			cap.height = 2.75 if boss_scale else 1.7
			mesh = cap
			mat = HellMaterials.create_emissive_material(Color(0.52, 0.03, 0.03), Color(1.0, 0.35, 0.05), 2.4)

	body_mesh.mesh = mesh
	body_mesh.material_override = mat
	body_mesh.position = Vector3(0.0, 1.4 if boss_scale else 0.95, 0.0)
	add_child(body_mesh)


func _hide_on_death() -> void:
	visible = false
	var col := get_node_or_null("Collider") as CollisionShape3D
	if col != null:
		col.disabled = true
