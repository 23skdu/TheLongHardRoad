extends CharacterBody3D

## 3D runtime actor wrapping either a regular Enemy (Set 1 Ghosts or Set 2-3
## Demons) or a multi-phase campaign Boss, with cached articulated 3D visuals,
## grid corridor pathfinding + move_and_slide(), squared-distance AI checks,
## hit feedback, under-tongue coin drops, and boss-defeat rewards.

const Enemy := preload("res://scripts/gameplay/enemy.gd")
const Boss := preload("res://scripts/gameplay/boss.gd")
const Pickup := preload("res://scripts/gameplay/pickup.gd")
const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")
const HellMaterials := preload("res://scripts/world/hell_materials.gd")

signal enemy_defeated(actor: Node, coin_value: int)
signal boss_defeated(actor: Node, reward: Dictionary)
signal boss_phase_changed(actor: Node, phase: int)

var is_boss_actor: bool = false
var enemy_model: RefCounted = null
var boss_model: RefCounted = null
var archetype_id: String = "ghost"
var body_mesh: MeshInstance3D = null
var accent_mesh: MeshInstance3D = null
var ghost_rig: Node3D = null
var rng := RandomNumberGenerator.new()
var attack_cooldown_timer: float = 0.0
var patrol_angle: float = 0.0
var auto_credit_loot: bool = true
var _cached_bfs_from: Vector2i = Vector2i(-1, -1)
var _cached_bfs_to: Vector2i = Vector2i(-1, -1)
var _cached_bfs_next: Vector2i = Vector2i(-1, -1)
var death_anim_active: bool = false
var death_anim_time: float = 0.0
var death_anim_duration: float = 0.85
var _death_start_pos: Vector3 = Vector3.ZERO
var _death_start_rot: Vector3 = Vector3.ZERO
var _death_start_scale: Vector3 = Vector3.ONE
var _death_spin: float = 2.2
var hit_react_timer: float = 0.0
var _hit_base_scale: Vector3 = Vector3.ONE
var boss_phase_pulse_timer: float = 0.0
var _pulse_rig_base_scale: Vector3 = Vector3.ONE


func _ready() -> void:
	rng.seed = int(abs(get_instance_id())) % 100000 + 17


func setup_enemy(type_name: String, custom_rng: RandomNumberGenerator = null) -> void:
	is_boss_actor = false
	boss_model = null
	_cached_bfs_from = Vector2i(-1, -1)
	var use_rng := custom_rng if custom_rng != null else rng
	enemy_model = Enemy.create_type(type_name, use_rng)
	archetype_id = enemy_model.type_id
	name = "Enemy_%s" % archetype_id
	_ensure_collider(0.55, 1.8)
	_build_visual_for_type(archetype_id, false)


func setup_boss(boss_spec: Dictionary, set_num: int, level_num: int) -> void:
	is_boss_actor = true
	enemy_model = null
	_cached_bfs_from = Vector2i(-1, -1)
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
			_trigger_boss_phase_pulse()
			boss_phase_changed.emit(self, boss_model.current_phase())
		if boss_model.is_defeated():
			var reward: Dictionary = boss_model.claim_reward(gm) if auto_credit_loot else {
				"set": boss_model.set_number,
				"level": boss_model.level_number,
				"boss_name": boss_model.boss_name,
				"defeat_line": boss_model.defeat_line,
			}
			_start_death_animation()
			boss_defeated.emit(self, reward)
			return {"alive": false, "reward": reward, "coin": 0}
		_trigger_hit_reaction()
		return {"alive": true, "reward": {}, "coin": 0}

	if enemy_model != null:
		enemy_model.take_damage(dmg)
		if not enemy_model.is_alive:
			var coin_val: int = enemy_model.coin_drop_value(rng)
			if auto_credit_loot and gm != null:
				var coin_pickup := Pickup.new(Pickup.Type.COIN, coin_val)
				coin_pickup.apply_to(gm)
			_start_death_animation()
			enemy_defeated.emit(self, coin_val)
			return {"alive": false, "reward": {}, "coin": coin_val}
		_trigger_hit_reaction()
	return {"alive": true, "reward": {}, "coin": 0}


## Deterministic corridor BFS returning the next walkable maze cell from
## `from_cell` toward `to_cell` so enemies navigate around flame walls.
static func compute_next_corridor_step(maze: Dictionary, from_cell: Vector2i, to_cell: Vector2i) -> Vector2i:
	if maze.is_empty() or from_cell == to_cell:
		return from_cell
	var queue: Array[Vector2i] = [from_cell]
	var came_from: Dictionary = {from_cell: from_cell}
	var head: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var found := false
	while head < queue.size() and head < 640:
		var cur: Vector2i = queue[head]
		head += 1
		if cur == to_cell:
			found = true
			break
		for d in dirs:
			var nxt := cur + d
			if not came_from.has(nxt) and MazeGenerator.cell_at(maze, nxt.x, nxt.y) != MazeGenerator.CELL_WALL:
				came_from[nxt] = cur
				queue.append(nxt)
	if not found:
		return from_cell
	var step := to_cell
	while came_from.get(step, from_cell) != from_cell:
		step = came_from[step]
	return step


func step_actor(
	player_pos: Vector3,
	delta: float,
	player_node: Object = null,
	maze: Dictionary = {},
	cell_size: float = 4.0,
	has_los: bool = true
) -> String:
	if not is_alive():
		return "dead"
	var dt := maxf(0.0, delta)
	var flat_delta := Vector3(player_pos.x - global_position.x, 0.0, player_pos.z - global_position.z)
	var dist_sq := flat_delta.length_squared()
	var dist := sqrt(dist_sq)
	var move_dir := flat_delta / dist if dist > 0.01 else Vector3.ZERO
	if dist > 0.05:
		rotation.y = atan2(flat_delta.x, flat_delta.z)

	if is_boss_actor and boss_model != null:
		attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - dt)
		var desired_speed: float = boss_model.move_speed * (1.25 if boss_model.current_phase() == Boss.Phase.PHASE_2 else 1.0)
		if dist_sq > 7.84 and dist_sq < 576.0:
			if not maze.is_empty():
				var my_cell := Vector2i(int(floor(global_position.x / cell_size)), int(floor(global_position.z / cell_size)))
				var p_cell := Vector2i(int(floor(player_pos.x / cell_size)), int(floor(player_pos.z / cell_size)))
				var next_cell := _cached_bfs_next
				if my_cell != _cached_bfs_from or p_cell != _cached_bfs_to:
					next_cell = compute_next_corridor_step(maze, my_cell, p_cell)
					_cached_bfs_from = my_cell
					_cached_bfs_to = p_cell
					_cached_bfs_next = next_cell
				if next_cell != my_cell:
					var wp := Vector3((float(next_cell.x) + 0.5) * cell_size, global_position.y, (float(next_cell.y) + 0.5) * cell_size)
					var to_wp := Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
					if to_wp.length_squared() > 0.001:
						move_dir = to_wp.normalized()
			_apply_planar_move(move_dir * desired_speed, dt)
		if has_los and dist_sq <= 256.0 and attack_cooldown_timer <= 0.0:
			var atk: Dictionary = boss_model.next_attack(dist)
			attack_cooldown_timer = 1.1 if boss_model.current_phase() == Boss.Phase.PHASE_2 else 1.5
			var atk_range := float(atk["range"])
			if player_node != null and dist_sq <= atk_range * atk_range and player_node.has_method("apply_incoming_damage"):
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
				_apply_planar_move(Vector3(cos(patrol_angle), 0.0, sin(patrol_angle)) * (enemy_model.move_speed * 0.25), dt)
			"chase":
				if dist_sq > 2.56:
					if not maze.is_empty() and dist_sq > 9.0:
						var my_cell := Vector2i(int(floor(global_position.x / cell_size)), int(floor(global_position.z / cell_size)))
						var p_cell := Vector2i(int(floor(player_pos.x / cell_size)), int(floor(player_pos.z / cell_size)))
						var next_cell := _cached_bfs_next
						if my_cell != _cached_bfs_from or p_cell != _cached_bfs_to:
							next_cell = compute_next_corridor_step(maze, my_cell, p_cell)
							_cached_bfs_from = my_cell
							_cached_bfs_to = p_cell
							_cached_bfs_next = next_cell
						if next_cell != my_cell:
							var wp := Vector3((float(next_cell.x) + 0.5) * cell_size, global_position.y, (float(next_cell.y) + 0.5) * cell_size)
							var to_wp := Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
							if to_wp.length_squared() > 0.001:
								move_dir = to_wp.normalized()
					_apply_planar_move(move_dir * enemy_model.move_speed, dt)
			"attack":
				if has_los:
					var hit_dmg: float = enemy_model.attack()
					if player_node != null and player_node.has_method("apply_incoming_damage"):
						var res: Dictionary = player_node.apply_incoming_damage(hit_dmg)
						if float(res.get("reflected", 0.0)) > 0.0:
							receive_damage(float(res["reflected"]))
		return intent
	return "idle"


func _apply_planar_move(planar_vel: Vector3, delta: float) -> void:
	velocity = Vector3(planar_vel.x, 0.0, planar_vel.z)
	if is_inside_tree():
		move_and_slide()
	else:
		global_position += velocity * delta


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
	if ghost_rig != null and is_instance_valid(ghost_rig):
		remove_child(ghost_rig)
		ghost_rig.free()
		ghost_rig = null
		body_mesh = null
		accent_mesh = null
	if body_mesh != null and is_instance_valid(body_mesh):
		remove_child(body_mesh)
		body_mesh.free()
		body_mesh = null
	if accent_mesh != null and is_instance_valid(accent_mesh):
		remove_child(accent_mesh)
		accent_mesh.free()
		accent_mesh = null

	if kind == "ghost":
		var coin_tint := Color(0.85, 0.52, 0.25)  # copper under tongue
		if enemy_model != null and enemy_model.ghost_profile != null:
			if enemy_model.ghost_profile.coin_value >= 25:
				coin_tint = Color(1.0, 0.85, 0.2)
			elif enemy_model.ghost_profile.coin_value >= 5:
				coin_tint = Color(0.85, 0.90, 0.98)
		_build_humanoid_ghost_visual(coin_tint)
		return
	if boss_scale:
		var s_num: int = boss_model.set_number if boss_model != null else 1
		var l_num: int = boss_model.level_number if boss_model != null else 1
		_build_boss_visual(s_num, l_num)
		return

	body_mesh = MeshInstance3D.new()
	body_mesh.name = "Visual"
	accent_mesh = MeshInstance3D.new()
	accent_mesh.name = "Accent"

	var mesh: Mesh
	var mat: StandardMaterial3D
	var accent_m: Mesh = HellMaterials.get_cached_sphere_mesh(0.24 if not boss_scale else 0.42)
	var accent_mat: StandardMaterial3D = HellMaterials.create_emissive_material(Color(0.95, 0.35, 0.05), Color(1.0, 0.45, 0.1), 2.4)
	var accent_y := 1.75 if not boss_scale else 2.75

	match kind:
		"flame_imp":
			mesh = HellMaterials.get_cached_capsule_mesh(0.38, 1.45)
			mat = HellMaterials.create_emissive_material(Color(0.65, 0.14, 0.05), Color(1.0, 0.35, 0.05), 1.6)
		"bone_stalker":
			mesh = HellMaterials.get_cached_cylinder_mesh(0.32, 0.28, 1.85)
			mat = HellMaterials.create_emissive_material(Color(0.82, 0.74, 0.62), Color(0.4, 0.08, 0.04), 0.7)
		"hellhound":
			mesh = HellMaterials.get_cached_box_mesh(Vector3(0.7, 0.85, 1.35))
			mat = HellMaterials.create_emissive_material(Color(0.32, 0.04, 0.04), Color(1.0, 0.22, 0.02), 1.4)
			accent_y = 1.0
		"cacodemon":
			mesh = HellMaterials.get_cached_sphere_mesh(0.75)
			mat = HellMaterials.create_emissive_material(Color(0.75, 0.08, 0.12), Color(0.95, 0.15, 0.25), 1.8)
			accent_y = 1.55
		"obsidian_golem":
			mesh = HellMaterials.get_cached_box_mesh(Vector3(1.2, 2.2, 1.1))
			mat = HellMaterials.create_emissive_material(Color(0.12, 0.10, 0.15), Color(1.0, 0.32, 0.04), 1.1)
			accent_y = 2.25
		"arch_fiend":
			mesh = HellMaterials.get_cached_cylinder_mesh(0.65, 0.45, 2.15)
			mat = HellMaterials.create_emissive_material(Color(0.45, 0.04, 0.28), Color(1.0, 0.18, 0.45), 2.0)
			accent_y = 2.2
		_:
			mesh = HellMaterials.get_cached_capsule_mesh(0.85 if boss_scale else 0.45, 2.75 if boss_scale else 1.7)
			mat = HellMaterials.create_emissive_material(Color(0.52, 0.03, 0.03), Color(1.0, 0.35, 0.05), 2.4)
			accent_m = HellMaterials.get_cached_cylinder_mesh(0.65, 0.55, 0.35)
			accent_mat = HellMaterials.create_emissive_material(Color(1.0, 0.75, 0.18), Color(1.0, 0.55, 0.05), 3.0)

	body_mesh.mesh = mesh
	body_mesh.material_override = mat
	body_mesh.visibility_range_end = 52.0
	body_mesh.position = Vector3(0.0, 1.4 if boss_scale else 0.95, 0.0)
	add_child(body_mesh)

	accent_mesh.mesh = accent_m
	accent_mesh.material_override = accent_mat
	accent_mesh.visibility_range_end = 52.0
	accent_mesh.position = Vector3(0.0, accent_y, 0.0)
	add_child(accent_mesh)


func _add_ghost_part(
	parent: Node3D,
	part_name: String,
	mesh_res: Mesh,
	mat: Material,
	pos: Vector3,
	rot: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh_res
	mi.material_override = mat
	mi.visibility_range_end = 48.0
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _build_humanoid_ghost_visual(coin_tint: Color) -> void:
	if ghost_rig != null and is_instance_valid(ghost_rig):
		remove_child(ghost_rig)
		ghost_rig.free()
	ghost_rig = Node3D.new()
	ghost_rig.name = "HumanoidGhostRig"
	add_child(ghost_rig)

	var body_mat := HellMaterials.create_emissive_material(Color(0.74, 0.88, 0.96), Color(0.38, 0.64, 0.88), 0.85, 0.62)
	var head_mat := HellMaterials.create_emissive_material(Color(0.84, 0.94, 1.0), Color(0.50, 0.76, 0.96), 0.98, 0.68)
	var limb_mat := HellMaterials.create_emissive_material(Color(0.66, 0.84, 0.94), Color(0.34, 0.58, 0.82), 0.78, 0.54)
	var hollow_mat := HellMaterials.create_emissive_material(Color(0.06, 0.10, 0.16), Color(0.14, 0.30, 0.48), 0.45, 0.92)
	var coin_mat := HellMaterials.create_emissive_material(coin_tint, coin_tint, 3.2)

	# Head, jaw, hollow eyes, open mouth, and gleaming coin under the tongue.
	_add_ghost_part(ghost_rig, "Head", HellMaterials.get_cached_sphere_mesh(0.165), head_mat, Vector3(0.0, 1.62, 0.0), Vector3.ZERO, Vector3(0.92, 1.08, 0.96))
	_add_ghost_part(ghost_rig, "Jaw", HellMaterials.get_cached_box_mesh(Vector3(0.14, 0.07, 0.12)), head_mat, Vector3(0.0, 1.49, 0.04))
	_add_ghost_part(ghost_rig, "LeftEye", HellMaterials.get_cached_sphere_mesh(0.028), hollow_mat, Vector3(-0.056, 1.64, 0.135))
	_add_ghost_part(ghost_rig, "RightEye", HellMaterials.get_cached_sphere_mesh(0.028), hollow_mat, Vector3(0.056, 1.64, 0.135))
	_add_ghost_part(ghost_rig, "Mouth", HellMaterials.get_cached_box_mesh(Vector3(0.082, 0.042, 0.045)), hollow_mat, Vector3(0.0, 1.51, 0.115))
	accent_mesh = _add_ghost_part(ghost_rig, "Accent", HellMaterials.get_cached_cylinder_mesh(0.045, 0.045, 0.016), coin_mat, Vector3(0.0, 1.50, 0.135))

	# Neck, tapered human chest/torso, and pelvis.
	_add_ghost_part(ghost_rig, "Neck", HellMaterials.get_cached_cylinder_mesh(0.056, 0.066, 0.14), body_mat, Vector3(0.0, 1.43, 0.0))
	body_mesh = _add_ghost_part(ghost_rig, "Visual", HellMaterials.get_cached_cylinder_mesh(0.21, 0.145, 0.54), body_mat, Vector3(0.0, 1.14, 0.0), Vector3.ZERO, Vector3(1.14, 1.0, 0.68))
	_add_ghost_part(ghost_rig, "Pelvis", HellMaterials.get_cached_cylinder_mesh(0.145, 0.165, 0.18), body_mat, Vector3(0.0, 0.82, 0.0), Vector3.ZERO, Vector3(1.08, 1.0, 0.72))

	# Articulated reaching human arms & hands (left and right).
	for side in [-1.0, 1.0]:
		var tag := "Left" if side < 0.0 else "Right"
		_add_ghost_part(ghost_rig, tag + "Shoulder", HellMaterials.get_cached_sphere_mesh(0.078), body_mat, Vector3(side * 0.25, 1.35, 0.0))
		_add_ghost_part(ghost_rig, tag + "UpperArm", HellMaterials.get_cached_capsule_mesh(0.048, 0.32), limb_mat, Vector3(side * 0.27, 1.20, 0.08), Vector3(0.55, 0.0, side * 0.14))
		_add_ghost_part(ghost_rig, tag + "Forearm", HellMaterials.get_cached_capsule_mesh(0.040, 0.30), limb_mat, Vector3(side * 0.25, 1.11, 0.28), Vector3(1.22, 0.0, side * 0.06))
		_add_ghost_part(ghost_rig, tag + "Hand", HellMaterials.get_cached_box_mesh(Vector3(0.072, 0.034, 0.092)), head_mat, Vector3(side * 0.24, 1.09, 0.44), Vector3(0.12, 0.0, 0.0))

	# Human legs & hovering spectral feet.
	for side in [-1.0, 1.0]:
		var tag := "Left" if side < 0.0 else "Right"
		_add_ghost_part(ghost_rig, tag + "Thigh", HellMaterials.get_cached_capsule_mesh(0.066, 0.42), limb_mat, Vector3(side * 0.105, 0.58, 0.0))
		_add_ghost_part(ghost_rig, tag + "Shin", HellMaterials.get_cached_cylinder_mesh(0.054, 0.034, 0.44), limb_mat, Vector3(side * 0.105, 0.24, -0.02))
		_add_ghost_part(ghost_rig, tag + "Foot", HellMaterials.get_cached_box_mesh(Vector3(0.074, 0.044, 0.145)), limb_mat, Vector3(side * 0.105, 0.05, 0.03))


func _boss_theme(set_num: int, level_num: int) -> Dictionary:
	var idx := clampi((set_num - 1) * 6 + (level_num - 1), 0, 17)
	var themes: Array[Dictionary] = [
		{"body": Color(0.45, 0.36, 0.30), "armor": Color(0.24, 0.16, 0.14), "glow": Color(1.0, 0.42, 0.08), "crown": "horns", "weapon": "cleaver", "wings": false, "shield": false, "scale": 1.00},
		{"body": Color(0.46, 0.18, 0.14), "armor": Color(0.28, 0.22, 0.20), "glow": Color(1.0, 0.28, 0.06), "crown": "ram", "weapon": "flail", "wings": false, "shield": false, "scale": 1.02},
		{"body": Color(0.24, 0.18, 0.30), "armor": Color(0.16, 0.12, 0.20), "glow": Color(0.65, 0.42, 1.0), "crown": "spikes", "weapon": "claws", "wings": false, "shield": false, "scale": 1.04},
		{"body": Color(0.56, 0.36, 0.18), "armor": Color(0.32, 0.18, 0.10), "glow": Color(1.0, 0.68, 0.18), "crown": "crest", "weapon": "sword", "wings": false, "shield": false, "scale": 1.05},
		{"body": Color(0.62, 0.14, 0.08), "armor": Color(0.20, 0.08, 0.06), "glow": Color(1.0, 0.32, 0.04), "crown": "horns", "weapon": "twin_cleavers", "wings": false, "shield": false, "scale": 1.12},
		{"body": Color(0.38, 0.06, 0.08), "armor": Color(0.74, 0.64, 0.52), "glow": Color(1.0, 0.16, 0.14), "crown": "halo", "weapon": "staff", "wings": false, "shield": false, "scale": 1.15},
		{"body": Color(0.50, 0.20, 0.08), "armor": Color(0.26, 0.24, 0.26), "glow": Color(1.0, 0.52, 0.08), "crown": "horns", "weapon": "hammer", "wings": false, "shield": false, "scale": 1.12},
		{"body": Color(0.28, 0.26, 0.30), "armor": Color(0.42, 0.38, 0.34), "glow": Color(0.95, 0.55, 0.14), "crown": "crest", "weapon": "hammer", "wings": false, "shield": true, "scale": 1.18},
		{"body": Color(0.52, 0.10, 0.16), "armor": Color(0.24, 0.20, 0.24), "glow": Color(1.0, 0.24, 0.22), "crown": "cyclops", "weapon": "staff", "wings": false, "shield": false, "scale": 1.14},
		{"body": Color(0.44, 0.16, 0.10), "armor": Color(0.58, 0.42, 0.26), "glow": Color(1.0, 0.44, 0.08), "crown": "crest", "weapon": "sword", "wings": false, "shield": false, "scale": 1.18},
		{"body": Color(0.26, 0.08, 0.08), "armor": Color(0.44, 0.22, 0.14), "glow": Color(1.0, 0.26, 0.06), "crown": "ram", "weapon": "claws", "wings": false, "shield": false, "scale": 1.16},
		{"body": Color(0.20, 0.12, 0.14), "armor": Color(0.76, 0.56, 0.20), "glow": Color(1.0, 0.84, 0.22), "crown": "crown", "weapon": "spear", "wings": true, "shield": true, "scale": 1.26},
		{"body": Color(0.26, 0.20, 0.14), "armor": Color(0.68, 0.50, 0.22), "glow": Color(1.0, 0.78, 0.24), "crown": "hood", "weapon": "staff", "wings": false, "shield": false, "scale": 1.18},
		{"body": Color(0.22, 0.16, 0.38), "armor": Color(0.48, 0.34, 0.62), "glow": Color(0.52, 0.78, 1.0), "crown": "halo", "weapon": "staff", "wings": true, "shield": false, "scale": 1.18},
		{"body": Color(0.58, 0.24, 0.08), "armor": Color(0.32, 0.16, 0.10), "glow": Color(1.0, 0.56, 0.12), "crown": "crown", "weapon": "halberd", "wings": false, "shield": false, "scale": 1.22},
		{"body": Color(0.32, 0.06, 0.12), "armor": Color(0.16, 0.12, 0.16), "glow": Color(1.0, 0.14, 0.28), "crown": "spikes", "weapon": "twin_cleavers", "wings": false, "shield": false, "scale": 1.22},
		{"body": Color(0.68, 0.52, 0.32), "armor": Color(0.84, 0.86, 0.92), "glow": Color(1.0, 0.86, 0.42), "crown": "halo", "weapon": "sword", "wings": true, "shield": true, "scale": 1.28},
		{"body": Color(0.16, 0.05, 0.08), "armor": Color(0.64, 0.14, 0.14), "glow": Color(1.0, 0.42, 0.12), "crown": "crown", "weapon": "greatsword", "wings": true, "shield": false, "scale": 1.36},
	]
	return themes[idx]


func _build_boss_visual(set_num: int, level_num: int) -> void:
	if ghost_rig != null and is_instance_valid(ghost_rig):
		remove_child(ghost_rig)
		ghost_rig.free()
	ghost_rig = Node3D.new()
	ghost_rig.name = "BossRig_%d_%d" % [set_num, level_num]
	add_child(ghost_rig)

	var t := _boss_theme(set_num, level_num)
	var sc := float(t["scale"])
	ghost_rig.scale = Vector3(sc, sc, sc)

	var body_col: Color = t["body"]
	var armor_col: Color = t["armor"]
	var glow_col: Color = t["glow"]
	var body_mat := HellMaterials.create_emissive_material(body_col, glow_col * 0.35, 0.85, 1.0)
	var armor_mat := HellMaterials.create_emissive_material(armor_col, glow_col * 0.45, 0.95, 1.0)
	var glow_mat := HellMaterials.create_emissive_material(glow_col, glow_col, 3.0, 1.0)
	var dark_mat := HellMaterials.create_emissive_material(Color(0.08, 0.04, 0.05), Color(0.18, 0.04, 0.04), 0.35, 1.0)

	# Armored demonic head, brow, glowing eyes, and chest/torso core.
	_add_ghost_part(ghost_rig, "Head", HellMaterials.get_cached_sphere_mesh(0.24), body_mat, Vector3(0.0, 2.28, 0.0), Vector3.ZERO, Vector3(0.95, 1.08, 1.0))
	_add_ghost_part(ghost_rig, "Jaw", HellMaterials.get_cached_box_mesh(Vector3(0.24, 0.12, 0.22)), armor_mat, Vector3(0.0, 2.08, 0.06))
	if str(t["crown"]) == "cyclops":
		_add_ghost_part(ghost_rig, "CenterEye", HellMaterials.get_cached_sphere_mesh(0.085), glow_mat, Vector3(0.0, 2.30, 0.20))
	else:
		_add_ghost_part(ghost_rig, "LeftEye", HellMaterials.get_cached_sphere_mesh(0.042), glow_mat, Vector3(-0.085, 2.31, 0.19))
		_add_ghost_part(ghost_rig, "RightEye", HellMaterials.get_cached_sphere_mesh(0.042), glow_mat, Vector3(0.085, 2.31, 0.19))

	_add_ghost_part(ghost_rig, "Neck", HellMaterials.get_cached_cylinder_mesh(0.11, 0.14, 0.18), body_mat, Vector3(0.0, 1.98, 0.0))
	body_mesh = _add_ghost_part(ghost_rig, "Visual", HellMaterials.get_cached_cylinder_mesh(0.42, 0.26, 0.82), armor_mat, Vector3(0.0, 1.54, 0.0), Vector3.ZERO, Vector3(1.18, 1.0, 0.72))
	_add_ghost_part(ghost_rig, "ChestCore", HellMaterials.get_cached_sphere_mesh(0.14), glow_mat, Vector3(0.0, 1.62, 0.26))
	_add_ghost_part(ghost_rig, "Belt", HellMaterials.get_cached_cylinder_mesh(0.28, 0.30, 0.18), dark_mat, Vector3(0.0, 1.06, 0.0), Vector3.ZERO, Vector3(1.12, 1.0, 0.76))

	# Distinct headgear / crown / horns / halo.
	var crown_kind := str(t["crown"])
	accent_mesh = _add_ghost_part(ghost_rig, "Accent", HellMaterials.get_cached_cylinder_mesh(0.24, 0.22, 0.10), glow_mat, Vector3(0.0, 2.54, 0.0))
	match crown_kind:
		"horns", "ram", "crown":
			var horn_tilt := 0.55 if crown_kind == "ram" else 0.32
			for side in [-1.0, 1.0]:
				_add_ghost_part(ghost_rig, "Horn_%d" % int(side + 2), HellMaterials.get_cached_cylinder_mesh(0.02, 0.075, 0.44), glow_mat, Vector3(side * 0.22, 2.56, -0.02), Vector3(-0.2, 0.0, -side * horn_tilt))
		"spikes":
			for i in range(5):
				var ang := (float(i) - 2.0) * 0.42
				_add_ghost_part(ghost_rig, "Spike_%d" % i, HellMaterials.get_cached_cylinder_mesh(0.015, 0.05, 0.36), glow_mat, Vector3(sin(ang) * 0.22, 2.60, cos(ang) * 0.08 - 0.04), Vector3(0.0, 0.0, -ang * 0.7))
		"crest":
			_add_ghost_part(ghost_rig, "HelmCrest", HellMaterials.get_cached_box_mesh(Vector3(0.08, 0.32, 0.52)), glow_mat, Vector3(0.0, 2.64, -0.04))
		"halo":
			_add_ghost_part(ghost_rig, "HaloRing", HellMaterials.get_cached_cylinder_mesh(0.46, 0.46, 0.04), glow_mat, Vector3(0.0, 2.42, -0.22), Vector3(PI * 0.5, 0.0, 0.0))
		"hood":
			_add_ghost_part(ghost_rig, "Hood", HellMaterials.get_cached_capsule_mesh(0.32, 0.42), armor_mat, Vector3(0.0, 2.34, -0.08), Vector3(0.25, 0.0, 0.0))

	# Heavy pauldrons, muscular arms, and legs.
	for side in [-1.0, 1.0]:
		var tag := "Left" if side < 0.0 else "Right"
		_add_ghost_part(ghost_rig, tag + "Pauldron", HellMaterials.get_cached_sphere_mesh(0.20), armor_mat, Vector3(side * 0.54, 1.88, 0.0))
		_add_ghost_part(ghost_rig, tag + "UpperArm", HellMaterials.get_cached_capsule_mesh(0.11, 0.48), body_mat, Vector3(side * 0.58, 1.56, 0.08), Vector3(0.35, 0.0, side * 0.18))
		_add_ghost_part(ghost_rig, tag + "Forearm", HellMaterials.get_cached_capsule_mesh(0.095, 0.46), armor_mat, Vector3(side * 0.54, 1.28, 0.28), Vector3(1.10, 0.0, side * 0.08))
		_add_ghost_part(ghost_rig, tag + "Thigh", HellMaterials.get_cached_capsule_mesh(0.13, 0.56), body_mat, Vector3(side * 0.20, 0.72, 0.0))
		_add_ghost_part(ghost_rig, tag + "Greave", HellMaterials.get_cached_cylinder_mesh(0.12, 0.09, 0.56), armor_mat, Vector3(side * 0.20, 0.30, 0.0))

	# Optional blazing wings.
	if bool(t["wings"]):
		for side in [-1.0, 1.0]:
			var tag := "Left" if side < 0.0 else "Right"
			_add_ghost_part(ghost_rig, tag + "WingUpper", HellMaterials.get_cached_box_mesh(Vector3(0.95, 0.36, 0.06)), glow_mat, Vector3(side * 0.86, 1.98, -0.34), Vector3(0.15, -side * 0.35, side * 0.38))
			_add_ghost_part(ghost_rig, tag + "WingLower", HellMaterials.get_cached_box_mesh(Vector3(0.75, 0.26, 0.05)), armor_mat, Vector3(side * 0.74, 1.52, -0.32), Vector3(0.10, -side * 0.30, -side * 0.22))

	# Optional tower shield on left arm.
	if bool(t["shield"]):
		_add_ghost_part(ghost_rig, "BossShield", HellMaterials.get_cached_box_mesh(Vector3(0.14, 1.10, 0.72)), armor_mat, Vector3(-0.68, 1.28, 0.48), Vector3(0.0, 0.35, 0.0))
		_add_ghost_part(ghost_rig, "BossShieldCrest", HellMaterials.get_cached_sphere_mesh(0.16), glow_mat, Vector3(-0.66, 1.32, 0.56))

	# Signature right-hand (or dual) weapon.
	var w_kind := str(t["weapon"])
	match w_kind:
		"spear", "halberd":
			_add_ghost_part(ghost_rig, "WeaponShaft", HellMaterials.get_cached_cylinder_mesh(0.035, 0.035, 2.35), dark_mat, Vector3(0.62, 1.48, 0.44), Vector3(0.28, 0.0, -0.10))
			_add_ghost_part(ghost_rig, "WeaponTip", HellMaterials.get_cached_cylinder_mesh(0.01, 0.14, 0.52), glow_mat, Vector3(0.70, 2.58, 0.74), Vector3(0.28, 0.0, -0.10))
		"greatsword", "sword":
			var blade_len := 1.75 if w_kind == "greatsword" else 1.25
			_add_ghost_part(ghost_rig, "SwordGuard", HellMaterials.get_cached_box_mesh(Vector3(0.42, 0.08, 0.10)), dark_mat, Vector3(0.58, 1.30, 0.52))
			_add_ghost_part(ghost_rig, "SwordBlade", HellMaterials.get_cached_box_mesh(Vector3(0.14, blade_len, 0.05)), glow_mat, Vector3(0.62, 1.30 + blade_len * 0.5, 0.62), Vector3(0.24, 0.0, -0.12))
		"hammer", "flail":
			_add_ghost_part(ghost_rig, "HammerShaft", HellMaterials.get_cached_cylinder_mesh(0.04, 0.04, 1.45), dark_mat, Vector3(0.62, 1.42, 0.48), Vector3(0.32, 0.0, -0.12))
			_add_ghost_part(ghost_rig, "HammerHead", HellMaterials.get_cached_box_mesh(Vector3(0.48, 0.34, 0.34)), glow_mat, Vector3(0.68, 2.08, 0.72))
		"staff":
			_add_ghost_part(ghost_rig, "StaffPole", HellMaterials.get_cached_cylinder_mesh(0.04, 0.04, 2.25), dark_mat, Vector3(0.60, 1.35, 0.46), Vector3(0.15, 0.0, -0.06))
			_add_ghost_part(ghost_rig, "StaffOrb", HellMaterials.get_cached_sphere_mesh(0.22), glow_mat, Vector3(0.66, 2.48, 0.62))
		"claws":
			for side in [-1.0, 1.0]:
				_add_ghost_part(ghost_rig, "Claw_%d" % int(side + 2), HellMaterials.get_cached_box_mesh(Vector3(0.22, 0.14, 0.58)), glow_mat, Vector3(side * 0.56, 1.22, 0.62))
		_:
			_add_ghost_part(ghost_rig, "CleaverR", HellMaterials.get_cached_box_mesh(Vector3(0.12, 0.96, 0.28)), glow_mat, Vector3(0.62, 1.56, 0.56), Vector3(0.26, 0.0, -0.12))
			if w_kind == "twin_cleavers":
				_add_ghost_part(ghost_rig, "CleaverL", HellMaterials.get_cached_box_mesh(Vector3(0.12, 0.96, 0.28)), glow_mat, Vector3(-0.62, 1.56, 0.56), Vector3(0.26, 0.0, 0.12))


## Starts the death animation on a kill: the corpse falls flat while
## spinning, the rig flails, then it sinks and shrinks away before hiding.
## Bosses get a longer, slower fall. The collider disables immediately so
## the corpse can never block movement or be targeted again.
func _start_death_animation() -> void:
	if death_anim_active:
		return
	death_anim_active = true
	death_anim_time = 0.0
	death_anim_duration = 1.3 if is_boss_actor else 0.85
	_death_spin = 1.1 if is_boss_actor else 2.2
	_death_start_pos = global_position
	_death_start_rot = rotation
	_death_start_scale = scale
	var col := get_node_or_null("Collider") as CollisionShape3D
	if col != null:
		col.disabled = true


func _apply_death_animation(delta: float) -> void:
	var t := clampf(death_anim_time / maxf(0.01, death_anim_duration), 0.0, 1.0)
	var fall := t * t * (3.0 - 2.0 * t)
	rotation = Vector3(
		_death_start_rot.x - fall * PI * 0.5,
		_death_start_rot.y + fall * _death_spin,
		_death_start_rot.z
	)
	global_position = _death_start_pos + Vector3(0.0, -fall * (0.35 if is_boss_actor else 0.6), 0.0)
	scale = _death_start_scale * (1.0 - 0.6 * smoothstep(0.55, 1.0, t))
	if ghost_rig != null and is_instance_valid(ghost_rig):
		ghost_rig.rotation.z = sin(death_anim_time * 16.0) * 0.22 * (1.0 - t)
		ghost_rig.rotation.x = sin(death_anim_time * 11.0) * 0.15 * (1.0 - t)
		ghost_rig.position.y = absf(sin(death_anim_time * 9.0)) * 0.08 * (1.0 - t)
	if accent_mesh != null and is_instance_valid(accent_mesh):
		accent_mesh.rotate_y(maxf(0.0, delta) * 9.0)


func _process(delta: float) -> void:
	if death_anim_active:
		death_anim_time += maxf(0.0, delta)
		_apply_death_animation(delta)
		if death_anim_time >= death_anim_duration:
			_hide_on_death()
	elif hit_react_timer > 0.0 or boss_phase_pulse_timer > 0.0:
		if hit_react_timer > 0.0:
			hit_react_timer = maxf(0.0, hit_react_timer - maxf(0.0, delta))
			var hk := clampf(hit_react_timer / 0.18, 0.0, 1.0)
			scale = _hit_base_scale * (1.0 + 0.22 * hk)
			if ghost_rig != null and is_instance_valid(ghost_rig):
				ghost_rig.rotation.x = -0.35 * hk
		if boss_phase_pulse_timer > 0.0:
			boss_phase_pulse_timer = maxf(0.0, boss_phase_pulse_timer - maxf(0.0, delta))
			var pk := clampf(boss_phase_pulse_timer, 0.0, 1.0)
			if accent_mesh != null and is_instance_valid(accent_mesh):
				accent_mesh.rotate_y(maxf(0.0, delta) * 14.0)
			if ghost_rig != null and is_instance_valid(ghost_rig):
				ghost_rig.scale = _pulse_rig_base_scale * (1.0 + 0.25 * pk)


## Brief scale/rig punch on non-lethal damage so landed hits read clearly.
func _trigger_hit_reaction() -> void:
	if hit_react_timer <= 0.0:
		_hit_base_scale = scale
	hit_react_timer = 0.18


## One-second visual flare when a boss enrages into Phase II: the rig
## swells while its glowing accent spins, on top of the roar/banner cues.
func _trigger_boss_phase_pulse() -> void:
	boss_phase_pulse_timer = 1.0
	if ghost_rig != null and is_instance_valid(ghost_rig):
		_pulse_rig_base_scale = ghost_rig.scale


func _hide_on_death() -> void:
	death_anim_active = false
	visible = false
	var col := get_node_or_null("Collider") as CollisionShape3D
	if col != null:
		col.disabled = true
