extends CharacterBody3D

## Doom-style first-person player controller with WASD + mouse/gamepad look,
## cursor capture lifecycle, leg-gated 3-tier movement/sprint/crouch/jump,
## first-person Camera3D + articulated limb/kick/weapon/shield viewmodel,
## wall-occluded hitscan/melee/pooled-projectile/Magic Spear combat, and Shield parry.

const Movement := preload("res://scripts/gameplay/movement.gd")
const WeaponArsenal := preload("res://scripts/gameplay/weapon_arsenal.gd")
const Weapon := preload("res://scripts/gameplay/weapon.gd")
const Equipment := preload("res://scripts/gameplay/equipment.gd")
const GameState := preload("res://scripts/gameplay/game_state.gd")
const HellMaterials := preload("res://scripts/world/hell_materials.gd")
const Projectile := preload("res://scripts/world/projectile.gd")
const ProjectilePool := preload("res://scripts/world/projectile_pool.gd")

signal attacked(result: Dictionary)
signal damaged(info: Dictionary)
signal died
signal interact_requested
signal weapon_changed(weapon_id: String)

const GRAVITY: float = 18.0
const JUMP_VELOCITY: float = 6.2
const MOUSE_SENSITIVITY: float = 0.0025
const GAMEPAD_LOOK_SPEED: float = 2.4
const TOUCH_LOOK_SENSITIVITY: float = 0.0055

var gm_ref: Object = null
var audio_ref: Object = null
var arsenal: RefCounted = null
var projectile_pool: RefCounted = null
var camera: Camera3D = null
var view_model: Node3D = null
var left_arm_rig: Node3D = null
var right_arm_rig: Node3D = null
var left_arm_mesh: MeshInstance3D = null
var right_arm_mesh: MeshInstance3D = null
var kick_leg_mesh: MeshInstance3D = null
var weapon_mesh: MeshInstance3D = null
var shield_mesh: MeshInstance3D = null

var pitch: float = 0.0
var is_crouching: bool = false
var mouse_captured: bool = false
var step_timer: float = 0.0
var attack_recoil: float = 0.0
var left_punch_timer: float = 0.0
var right_punch_timer: float = 0.0
var kick_anim_timer: float = 0.0
var _arm_sway_time: float = 0.0
var last_weapon_id: String = "left_punch"


func _ready() -> void:
	if gm_ref == null and has_node("/root/GameManager"):
		gm_ref = get_node("/root/GameManager")
	if audio_ref == null and has_node("/root/AudioManager"):
		audio_ref = get_node("/root/AudioManager")
	setup_controller(gm_ref, audio_ref)


func setup_controller(game_manager: Object, audio_manager: Object = null) -> void:
	gm_ref = game_manager
	audio_ref = audio_manager
	var ammo_obj: Object = gm_ref.ammo if (gm_ref != null and "ammo" in gm_ref) else null
	arsenal = WeaponArsenal.new(ammo_obj)
	_ensure_body_nodes()
	refresh_view_model()


func attach_projectile_pool(pool: RefCounted) -> void:
	projectile_pool = pool


func set_mouse_captured(active: bool) -> void:
	mouse_captured = active
	if DisplayServer.get_name() == "headless" or OS.has_feature("android") or OS.has_feature("ios"):
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE)


func _ensure_body_nodes() -> void:
	if get_node_or_null("Collider") == null:
		var col := CollisionShape3D.new()
		col.name = "Collider"
		var cap := CapsuleShape3D.new()
		cap.radius = 0.42
		cap.height = 1.75
		col.shape = cap
		col.position = Vector3(0.0, 0.9, 0.0)
		add_child(col)

	if camera == null:
		camera = get_node_or_null("Camera3D") as Camera3D
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		camera.position = Vector3(0.0, 1.55, 0.0)
		camera.fov = 78.0
		add_child(camera)

	if view_model == null:
		view_model = Node3D.new()
		view_model.name = "ViewModel"
		camera.add_child(view_model)

		left_arm_rig = _build_human_arm_rig("LeftArmRig", -1.0)
		right_arm_rig = _build_human_arm_rig("RightArmRig", 1.0)
		left_arm_mesh = left_arm_rig.get_node("Forearm") as MeshInstance3D
		right_arm_mesh = right_arm_rig.get_node("Forearm") as MeshInstance3D
		kick_leg_mesh = _make_limb_mesh("KickLeg", Vector3(0.0, -0.62, -0.45), Vector3(0.18, 0.18, 0.72))
		kick_leg_mesh.visible = false
		weapon_mesh = _make_limb_mesh("WeaponMesh", Vector3(0.24, -0.22, -0.78), Vector3(0.10, 0.12, 0.65))
		shield_mesh = _make_limb_mesh("ShieldMesh", Vector3(-0.42, -0.18, -0.58), Vector3(0.08, 0.44, 0.36))
		view_model.add_child(left_arm_rig)
		view_model.add_child(right_arm_rig)
		view_model.add_child(kick_leg_mesh)
		view_model.add_child(weapon_mesh)
		view_model.add_child(shield_mesh)


func _build_human_arm_rig(rig_name: String, side: float) -> Node3D:
	var rig := Node3D.new()
	rig.name = rig_name
	rig.position = Vector3(side * 0.34, -0.34, -0.34)
	rig.rotation = Vector3(0.16, -side * 0.22, side * 0.12)

	var upper := MeshInstance3D.new()
	upper.name = "UpperArm"
	upper.mesh = HellMaterials.get_cached_capsule_mesh(0.062, 0.36)
	upper.position = Vector3(side * 0.10, -0.07, 0.21)
	upper.rotation = Vector3(1.18, -side * 0.16, side * 0.14)
	rig.add_child(upper)

	var elbow := MeshInstance3D.new()
	elbow.name = "Elbow"
	elbow.mesh = HellMaterials.get_cached_sphere_mesh(0.056)
	elbow.position = Vector3(side * 0.05, -0.04, 0.06)
	rig.add_child(elbow)

	var forearm := MeshInstance3D.new()
	forearm.name = "Forearm"
	forearm.mesh = HellMaterials.get_cached_cylinder_mesh(0.039, 0.056, 0.34)
	forearm.position = Vector3(0.0, 0.0, -0.10)
	forearm.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	rig.add_child(forearm)

	var wrist := MeshInstance3D.new()
	wrist.name = "Wrist"
	wrist.mesh = HellMaterials.get_cached_sphere_mesh(0.040)
	wrist.position = Vector3(0.0, 0.006, -0.27)
	rig.add_child(wrist)

	var hand := Node3D.new()
	hand.name = "Hand"
	hand.position = Vector3(0.0, 0.01, -0.32)
	hand.rotation = Vector3(0.08, -side * 0.10, -side * 0.34)
	rig.add_child(hand)

	var palm := MeshInstance3D.new()
	palm.name = "Palm"
	palm.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.084, 0.036, 0.102))
	palm.position = Vector3(0.0, 0.0, -0.03)
	hand.add_child(palm)

	var knuckles := MeshInstance3D.new()
	knuckles.name = "KnuckleRidge"
	knuckles.mesh = HellMaterials.get_cached_capsule_mesh(0.018, 0.088)
	knuckles.position = Vector3(0.0, 0.005, -0.080)
	knuckles.rotation = Vector3(0.0, 0.0, PI * 0.5)
	hand.add_child(knuckles)

	var thumb_base := MeshInstance3D.new()
	thumb_base.name = "ThumbBase"
	thumb_base.mesh = HellMaterials.get_cached_capsule_mesh(0.014, 0.062)
	thumb_base.position = Vector3(-side * 0.048, -0.004, -0.025)
	thumb_base.rotation = Vector3(1.26, side * 0.52, 0.0)
	hand.add_child(thumb_base)

	var thumb_tip := MeshInstance3D.new()
	thumb_tip.name = "ThumbTip"
	thumb_tip.mesh = HellMaterials.get_cached_capsule_mesh(0.012, 0.044)
	thumb_tip.position = Vector3(-side * 0.060, 0.004, -0.066)
	thumb_tip.rotation = Vector3(1.48, side * 0.24, 0.0)
	hand.add_child(thumb_tip)

	var finger_x: Array[float] = [-0.031 * side, -0.010 * side, 0.011 * side, 0.030 * side]
	var finger_len: Array[float] = [0.056, 0.064, 0.058, 0.046]
	for i in range(4):
		var prox := MeshInstance3D.new()
		prox.name = "Finger_%d" % i
		prox.mesh = HellMaterials.get_cached_capsule_mesh(0.011, finger_len[i])
		prox.position = Vector3(finger_x[i], -0.004, -0.104 - finger_len[i] * 0.25)
		prox.rotation = Vector3(1.38, -side * (float(i) - 1.5) * 0.05, 0.0)
		hand.add_child(prox)

		var tip := MeshInstance3D.new()
		tip.name = "FingerTip_%d" % i
		tip.mesh = HellMaterials.get_cached_capsule_mesh(0.0095, finger_len[i] * 0.72)
		tip.position = Vector3(finger_x[i], -0.022, -0.126 - finger_len[i] * 0.45)
		tip.rotation = Vector3(0.85, -side * (float(i) - 1.5) * 0.05, 0.0)
		hand.add_child(tip)

	return rig


func _apply_arm_materials(arm_rig: Node3D, limb_mat: Material, hand_mat: Material) -> void:
	if arm_rig == null:
		return
	for child in arm_rig.get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).material_override = limb_mat
		elif child.name == "Hand":
			for hand_part in child.get_children():
				if hand_part is MeshInstance3D:
					(hand_part as MeshInstance3D).material_override = hand_mat


func _make_limb_mesh(node_name: String, pos: Vector3, box_size: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = HellMaterials.get_cached_box_mesh(box_size)
	mi.position = pos
	return mi


func refresh_view_model() -> void:
	if left_arm_mesh == null or right_arm_mesh == null:
		return
	var ghost_arm_mat := HellMaterials.create_emissive_material(Color(0.70, 0.88, 0.98), Color(0.36, 0.66, 0.92), 0.82, 0.56)
	var ghost_hand_mat := HellMaterials.create_emissive_material(Color(0.84, 0.96, 1.0), Color(0.54, 0.82, 1.0), 1.02, 0.62)
	var real_arm_mat := HellMaterials.create_emissive_material(Color(0.76, 0.52, 0.42), Color(0.22, 0.07, 0.04), 0.30, 1.0)
	var real_hand_mat := HellMaterials.create_emissive_material(Color(0.82, 0.58, 0.48), Color(0.24, 0.08, 0.05), 0.32, 1.0)
	var armored_arm_mat := HellMaterials.create_emissive_material(Color(0.58, 0.56, 0.62), Color(0.32, 0.09, 0.05), 0.42, 1.0)
	var armored_hand_mat := HellMaterials.create_emissive_material(Color(0.42, 0.34, 0.30), Color(0.28, 0.08, 0.04), 0.36, 1.0)

	var has_la: bool = gm_ref != null and gm_ref.has_part(gm_ref.BodyPart.ARM_LEFT)
	var has_ra: bool = gm_ref != null and gm_ref.has_part(gm_ref.BodyPart.ARM_RIGHT)
	var has_leg: bool = gm_ref != null and (gm_ref.has_part(gm_ref.BodyPart.LEG_LEFT) or gm_ref.has_part(gm_ref.BodyPart.LEG_RIGHT))
	var has_plate: bool = gm_ref != null and gm_ref.equipment != null and gm_ref.equipment.has_item(Equipment.Slot.BREASTPLATE)
	var has_greaves: bool = gm_ref != null and gm_ref.equipment != null and gm_ref.equipment.has_item(Equipment.Slot.GREAVES)

	_apply_arm_materials(
		left_arm_rig,
		(armored_arm_mat if has_plate else real_arm_mat) if has_la else ghost_arm_mat,
		(armored_hand_mat if has_plate else real_hand_mat) if has_la else ghost_hand_mat
	)
	_apply_arm_materials(
		right_arm_rig,
		(armored_arm_mat if has_plate else real_arm_mat) if has_ra else ghost_arm_mat,
		(armored_hand_mat if has_plate else real_hand_mat) if has_ra else ghost_hand_mat
	)
	if kick_leg_mesh != null:
		kick_leg_mesh.material_override = (armored_arm_mat if has_greaves else real_arm_mat) if has_leg else ghost_arm_mat

	var wid: String = arsenal.current_id if arsenal != null else "left_punch"
	if weapon_mesh != null:
		var show_weapon := wid not in ["left_punch", "right_punch", "kick"]
		weapon_mesh.visible = show_weapon
		match wid:
			"magic_spear":
				weapon_mesh.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.07, 0.07, 1.35))
				weapon_mesh.material_override = HellMaterials.create_emissive_material(Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.1), 2.8)
			"gladius":
				weapon_mesh.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.05, 0.14, 0.92))
				weapon_mesh.material_override = HellMaterials.create_emissive_material(Color(0.84, 0.86, 0.90), Color(0.55, 0.08, 0.04), 0.7)
			"shotgun":
				weapon_mesh.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.16, 0.11, 0.78))
				weapon_mesh.material_override = HellMaterials.create_emissive_material(Color(0.24, 0.18, 0.16), Color(0.95, 0.32, 0.05), 0.9)
			"rocket_launcher":
				weapon_mesh.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.22, 0.22, 0.88))
				weapon_mesh.material_override = HellMaterials.create_emissive_material(Color(0.28, 0.14, 0.12), Color(1.0, 0.25, 0.02), 1.3)
			"plasma_rifle":
				weapon_mesh.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.14, 0.14, 0.82))
				weapon_mesh.material_override = HellMaterials.create_emissive_material(Color(0.18, 0.24, 0.34), Color(0.25, 0.78, 1.0), 1.8)
			_:
				weapon_mesh.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.10, 0.12, 0.65))
				weapon_mesh.material_override = HellMaterials.create_emissive_material(Color(0.22, 0.20, 0.24), Color(0.95, 0.32, 0.05), 1.0)

	if shield_mesh != null:
		var has_shield: bool = gm_ref != null and gm_ref.equipment != null and gm_ref.equipment.has_item(Equipment.Slot.SHIELD)
		shield_mesh.visible = has_shield
		shield_mesh.material_override = HellMaterials.create_emissive_material(Color(0.55, 0.42, 0.22), Color(0.95, 0.55, 0.12), 0.7)


func apply_look(yaw_delta: float, pitch_delta: float) -> void:
	rotate_y(yaw_delta)
	pitch = clampf(pitch + pitch_delta, -1.35, 1.35)
	if camera != null:
		camera.rotation.x = pitch


func compute_step_velocity(input_dir: Vector2, sprint: bool, crouch: bool, jump_pressed: bool, delta: float) -> Vector3:
	var has_ll: bool = gm_ref != null and gm_ref.has_part(gm_ref.BodyPart.LEG_LEFT)
	var has_rl: bool = gm_ref != null and gm_ref.has_part(gm_ref.BodyPart.LEG_RIGHT)
	var has_boots: bool = gm_ref != null and gm_ref.equipment != null and gm_ref.equipment.has_item(Equipment.Slot.BOOTS)
	is_crouching = crouch and Movement.can_crouch(has_ll, has_rl)
	var planar := Movement.compute_planar_velocity(input_dir, global_transform.basis, has_ll, has_rl, sprint, is_crouching, has_boots)
	var vy := velocity.y
	if not is_on_floor():
		vy -= GRAVITY * maxf(0.0, delta)
	elif jump_pressed and Movement.can_jump(has_ll):
		vy = JUMP_VELOCITY
	else:
		vy = 0.0
	if camera != null:
		camera.position.y = 1.05 if is_crouching else 1.55
	return Vector3(planar.x, vy, planar.z)


func set_shield_blocking(active: bool) -> bool:
	if gm_ref == null or gm_ref.shield == null:
		return false
	var has_shield: bool = gm_ref.equipment != null and gm_ref.equipment.has_item(Equipment.Slot.SHIELD)
	if not has_shield:
		gm_ref.shield.stop_block()
		return false
	if active:
		gm_ref.shield.start_block()
		if shield_mesh != null:
			shield_mesh.position = Vector3(-0.18, -0.10, -0.45)
	else:
		gm_ref.shield.stop_block()
		if shield_mesh != null:
			shield_mesh.position = Vector3(-0.42, -0.18, -0.58)
	return active


func select_weapon_by_id(weapon_id: String) -> bool:
	if arsenal == null:
		return false
	if arsenal.select_weapon(weapon_id, gm_ref):
		refresh_view_model()
		weapon_changed.emit(arsenal.current_id)
		return true
	return false


func select_weapon_slot(slot_number: int) -> bool:
	if arsenal == null:
		return false
	if arsenal.select_weapon_slot(slot_number, gm_ref):
		refresh_view_model()
		weapon_changed.emit(arsenal.current_id)
		return true
	return false


func cycle_active_weapon(step: int) -> String:
	if arsenal == null:
		return ""
	var wid: String = arsenal.cycle_weapon(step, gm_ref)
	refresh_view_model()
	weapon_changed.emit(wid)
	return wid


func reload_active_weapon() -> int:
	if arsenal == null:
		return 0
	return arsenal.reload_current()


## Verifies unobstructed line of sight between two 3D points against maze walls
## (via grid predicate and/or 3D PhysicsDirectSpaceState3D raycast).
func has_line_of_sight(from_pos: Vector3, to_pos: Vector3, is_wall_fn: Callable = Callable()) -> bool:
	var delta := to_pos - from_pos
	var dist := delta.length()
	if dist <= 0.15:
		return true
	if is_wall_fn.is_valid():
		var steps := maxi(2, int(ceil(dist / 0.5)))
		var inv_steps := 1.0 / float(steps)
		for i in range(1, steps):
			var sample := from_pos + delta * (float(i) * inv_steps)
			if bool(is_wall_fn.call(sample)):
				return false
	if is_inside_tree() and get_world_3d() != null:
		var space := get_world_3d().direct_space_state
		if space != null:
			var query := PhysicsRayQueryParameters3D.create(from_pos, to_pos)
			query.exclude = [get_rid()]
			var hit := space.intersect_ray(query)
			if not hit.is_empty():
				var collider: Variant = hit.get("collider")
				if collider is StaticBody3D:
					return false
	return true


func apply_incoming_damage(amount: float) -> Dictionary:
	if gm_ref == null or gm_ref.vitals == null:
		return {"taken": 0.0, "parried": false, "reflected": 0.0, "alive": true}
	var resolved := {"damage": maxf(0.0, amount), "parried": false, "reflected": 0.0}
	var has_shield: bool = gm_ref.equipment != null and gm_ref.equipment.has_item(Equipment.Slot.SHIELD)
	if has_shield and gm_ref.shield != null:
		resolved = gm_ref.shield.resolve_incoming(amount)
	if bool(resolved["parried"]):
		_play_sfx("shield_parry")
		var parry_info := {"taken": 0.0, "parried": true, "reflected": float(resolved["reflected"]), "alive": gm_ref.vitals.is_alive()}
		damaged.emit(parry_info)
		return parry_info
	if has_shield and gm_ref.shield != null and gm_ref.shield.is_blocking:
		_play_sfx("shield_block")
	else:
		_play_sfx("player_hurt")
	var remaining: float = gm_ref.vitals.take_damage(float(resolved["damage"]))
	var alive: bool = gm_ref.vitals.is_alive()
	var info := {"taken": remaining, "parried": false, "reflected": 0.0, "alive": alive}
	damaged.emit(info)
	if not alive:
		set_mouse_captured(false)
		if gm_ref.game_state != null and gm_ref.game_state.is_playing():
			gm_ref.game_state.transition(GameState.State.DEAD)
		died.emit()
	return info


## Executes an attack with the current weapon (or kick) against candidate actors,
## enforcing wall line-of-sight occlusion and squared-distance culling.
func perform_attack(targets: Array, force_weapon_id: String = "", is_wall_fn: Callable = Callable()) -> Dictionary:
	if arsenal == null:
		return {"fired": false, "hits": 0, "weapon_id": ""}
	var prev_id: String = arsenal.current_id
	if force_weapon_id != "":
		arsenal.select_weapon(force_weapon_id, gm_ref)
	var shot: Dictionary = arsenal.try_fire(gm_ref)
	if force_weapon_id != "" and force_weapon_id != prev_id:
		arsenal.current_id = prev_id
	if not bool(shot.get("fired", false)):
		return {"fired": false, "hits": 0, "weapon_id": str(shot.get("weapon_id", ""))}

	attack_recoil = 0.14
	var wid := str(shot["weapon_id"])
	last_weapon_id = wid
	if wid == "kick":
		kick_anim_timer = 0.25
	elif wid == "left_punch":
		left_punch_timer = 0.22
	elif wid == "right_punch":
		right_punch_timer = 0.22
	_play_attack_sfx(wid)

	var origin := camera.global_position if (camera != null and is_inside_tree()) else global_position + Vector3(0.0, 1.5, 0.0)
	var forward := -global_transform.basis.z.normalized()
	if camera != null and is_inside_tree():
		forward = -camera.global_transform.basis.z.normalized()

	var max_range := float(shot["range"])
	var max_range_sq := max_range * max_range
	var total_dmg := float(shot["damage"]) * float(shot["pellets"])
	var splash := float(shot["splash"])
	var hit_actors: Array = []

	var best_target: Node3D = null
	var best_dist_sq := max_range_sq + 1.0
	var min_dot := 0.55 if int(shot["kind"]) == Weapon.Kind.MELEE else 0.84
	for t in targets:
		if t == null or not is_instance_valid(t) or not (t is Node3D):
			continue
		if t.has_method("is_alive") and not t.is_alive():
			continue
		var target_pos: Vector3 = (t as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
		var to_target := target_pos - origin
		var dist_sq := to_target.length_squared()
		if dist_sq > max_range_sq or dist_sq >= best_dist_sq:
			continue
		var aim_dot := forward.dot(to_target.normalized()) if dist_sq > 0.0001 else 1.0
		if aim_dot >= min_dot and has_line_of_sight(origin, target_pos, is_wall_fn):
			best_dist_sq = dist_sq
			best_target = t as Node3D

	if int(shot["kind"]) == Weapon.Kind.PROJECTILE:
		var tint := Color(1.0, 0.85, 0.25) if wid == "magic_spear" else (Color(0.25, 0.78, 1.0) if wid == "plasma_rifle" else Color(1.0, 0.35, 0.05))
		var is_piercing := wid == "magic_spear"
		if projectile_pool != null and best_target == null:
			projectile_pool.acquire(origin + forward * 0.8, forward, 26.0, total_dmg, splash, true, tint, is_piercing)
		else:
			var proj := Projectile.new()
			proj.configure(forward, 26.0, total_dmg, splash, true, tint, is_piercing)
			if best_target != null:
				hit_actors = proj.resolve_impact(best_target.global_position, targets, gm_ref)
				proj.free()
			elif get_parent() != null and is_inside_tree():
				get_parent().add_child(proj)
				proj.global_position = origin + forward * 0.8
			else:
				proj.free()
	elif best_target != null and best_target.has_method("receive_damage"):
		best_target.receive_damage(total_dmg, gm_ref)
		hit_actors.append(best_target)

	if not hit_actors.is_empty():
		_play_sfx("enemy_hit")

	var out := {
		"fired": true,
		"weapon_id": wid,
		"damage": total_dmg,
		"hits": hit_actors.size(),
	}
	attacked.emit(out)
	return out


func perform_left_hand_attack(targets: Array, is_wall_fn: Callable = Callable()) -> Dictionary:
	if arsenal == null:
		return {"fired": false, "hits": 0, "weapon_id": ""}
	var chosen := "pistol" if (arsenal.is_unlocked("pistol", gm_ref) and arsenal.weapons["pistol"].can_fire()) else "left_punch"
	return perform_attack(targets, chosen, is_wall_fn)


func _play_attack_sfx(wid: String) -> void:
	match wid:
		"left_punch", "right_punch":
			var real_arm: bool = gm_ref != null and (gm_ref.has_part(gm_ref.BodyPart.ARM_LEFT) if wid == "left_punch" else gm_ref.has_part(gm_ref.BodyPart.ARM_RIGHT))
			_play_sfx("limb_heavy" if real_arm else "punch")
		"kick":
			var real_leg: bool = gm_ref != null and (gm_ref.has_part(gm_ref.BodyPart.LEG_LEFT) or gm_ref.has_part(gm_ref.BodyPart.LEG_RIGHT))
			_play_sfx("limb_heavy" if real_leg else "kick")
		"gladius":
			_play_sfx("sword_slash")
		"rocket_launcher":
			_play_sfx("rocket")
		"plasma_rifle":
			_play_sfx("plasma")
		_:
			_play_sfx(wid)


func _play_sfx(sfx_name: String) -> void:
	if audio_ref != null and audio_ref.has_method("play_named_sfx"):
		audio_ref.play_named_sfx(sfx_name)


func _unhandled_input(event: InputEvent) -> void:
	if gm_ref != null and gm_ref.game_state != null and not gm_ref.game_state.is_playing():
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and not mouse_captured:
		set_mouse_captured(true)
	if event is InputEventMouseMotion and (mouse_captured or Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED):
		var mm := event as InputEventMouseMotion
		apply_look(-mm.relative.x * MOUSE_SENSITIVITY, -mm.relative.y * MOUSE_SENSITIVITY)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		apply_look(-sd.relative.x * TOUCH_LOOK_SENSITIVITY, -sd.relative.y * TOUCH_LOOK_SENSITIVITY)


func _physics_process(delta: float) -> void:
	if arsenal != null:
		arsenal.tick(delta, gm_ref)
	if gm_ref != null and gm_ref.shield != null:
		gm_ref.shield.tick(delta)
	if attack_recoil > 0.0:
		attack_recoil = maxf(0.0, attack_recoil - delta * 1.4)
		if view_model != null:
			view_model.position.z = attack_recoil
	_arm_sway_time += delta
	var sway_y := sin(_arm_sway_time * 2.4) * 0.012
	if left_punch_timer > 0.0:
		left_punch_timer = maxf(0.0, left_punch_timer - delta)
	if right_punch_timer > 0.0:
		right_punch_timer = maxf(0.0, right_punch_timer - delta)
	if left_arm_rig != null:
		var l_thrust := sin((left_punch_timer / 0.22) * PI) * 0.28 if left_punch_timer > 0.0 else 0.0
		left_arm_rig.position = Vector3(-0.34 + l_thrust * 0.35, -0.34 + sway_y + l_thrust * 0.12, -0.34 - l_thrust)
	if right_arm_rig != null:
		var r_thrust := sin((right_punch_timer / 0.22) * PI) * 0.28 if right_punch_timer > 0.0 else 0.0
		right_arm_rig.position = Vector3(0.34 - r_thrust * 0.35, -0.34 - sway_y + r_thrust * 0.12, -0.34 - r_thrust)
	if kick_anim_timer > 0.0:
		kick_anim_timer = maxf(0.0, kick_anim_timer - delta)
		if kick_leg_mesh != null:
			kick_leg_mesh.visible = kick_anim_timer > 0.0
			kick_leg_mesh.position.z = -0.45 - sin((kick_anim_timer / 0.25) * PI) * 0.45

	if gm_ref != null and gm_ref.game_state != null and not gm_ref.game_state.is_playing():
		return

	var look_x := Input.get_action_strength("look_right") - Input.get_action_strength("look_left")
	var look_y := Input.get_action_strength("look_down") - Input.get_action_strength("look_up")
	if absf(look_x) > 0.05 or absf(look_y) > 0.05:
		apply_look(-look_x * GAMEPAD_LOOK_SPEED * delta, -look_y * GAMEPAD_LOOK_SPEED * delta)

	var input_vec := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	)
	var sprint := Input.is_action_pressed("sprint")
	var crouch := Input.is_action_pressed("crouch")
	var jump := Input.is_action_just_pressed("jump")
	velocity = compute_step_velocity(input_vec, sprint, crouch, jump, delta)
	move_and_slide()

	if input_vec.length_squared() > 0.1 and is_on_floor():
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.36 if not sprint else 0.24
			_play_sfx("footstep")

	set_shield_blocking(Input.is_action_pressed("block"))

	if Input.is_action_just_pressed("reload"):
		reload_active_weapon()
	if Input.is_action_just_pressed("weapon_next"):
		cycle_active_weapon(1)
	elif Input.is_action_just_pressed("weapon_prev"):
		cycle_active_weapon(-1)
	for slot in range(1, 10):
		var act := "weapon_%d" % slot
		if InputMap.has_action(act) and Input.is_action_just_pressed(act):
			select_weapon_slot(slot)
	if Input.is_action_just_pressed("interact"):
		interact_requested.emit()
