extends CharacterBody3D

## Doom-style first-person player controller with WASD + mouse/gamepad look,
## leg-gated sprint/crouch/jump, first-person Camera3D + limb/weapon viewmodel,
## hitscan/melee/projectile/Magic Spear combat, and Shield block/parry.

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

var gm_ref: Object = null
var audio_ref: Object = null
var arsenal: RefCounted = null
var camera: Camera3D = null
var view_model: Node3D = null
var left_arm_mesh: MeshInstance3D = null
var right_arm_mesh: MeshInstance3D = null
var weapon_mesh: MeshInstance3D = null
var shield_mesh: MeshInstance3D = null

var pitch: float = 0.0
var is_crouching: bool = false
var step_timer: float = 0.0
var attack_recoil: float = 0.0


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

		left_arm_mesh = _make_limb_mesh("LeftArm", Vector3(-0.34, -0.30, -0.55), Vector3(0.14, 0.14, 0.55))
		right_arm_mesh = _make_limb_mesh("RightArm", Vector3(0.34, -0.30, -0.55), Vector3(0.14, 0.14, 0.55))
		weapon_mesh = _make_limb_mesh("WeaponMesh", Vector3(0.24, -0.22, -0.78), Vector3(0.10, 0.12, 0.65))
		shield_mesh = _make_limb_mesh("ShieldMesh", Vector3(-0.42, -0.18, -0.58), Vector3(0.08, 0.44, 0.36))
		view_model.add_child(left_arm_mesh)
		view_model.add_child(right_arm_mesh)
		view_model.add_child(weapon_mesh)
		view_model.add_child(shield_mesh)


func _make_limb_mesh(node_name: String, pos: Vector3, box_size: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var box := BoxMesh.new()
	box.size = box_size
	mi.mesh = box
	mi.position = pos
	return mi


func refresh_view_model() -> void:
	if left_arm_mesh == null or right_arm_mesh == null:
		return
	var ghost_mat := HellMaterials.create_emissive_material(Color(0.65, 0.85, 0.98), Color(0.45, 0.72, 0.95), 1.2, 0.48)
	var real_mat := HellMaterials.create_emissive_material(Color(0.72, 0.44, 0.36), Color(0.25, 0.05, 0.02), 0.35, 1.0)
	var has_la: bool = gm_ref != null and gm_ref.has_part(gm_ref.BodyPart.ARM_LEFT)
	var has_ra: bool = gm_ref != null and gm_ref.has_part(gm_ref.BodyPart.ARM_RIGHT)
	left_arm_mesh.material_override = real_mat if has_la else ghost_mat
	right_arm_mesh.material_override = real_mat if has_ra else ghost_mat

	var wid: String = arsenal.current_id if arsenal != null else "left_punch"
	if weapon_mesh != null:
		var show_weapon := wid not in ["left_punch", "right_punch", "kick"]
		weapon_mesh.visible = show_weapon
		if wid == "magic_spear":
			weapon_mesh.material_override = HellMaterials.create_emissive_material(Color(1.0, 0.85, 0.3), Color(1.0, 0.6, 0.1), 2.8)
		elif wid == "gladius":
			weapon_mesh.material_override = HellMaterials.create_emissive_material(Color(0.82, 0.84, 0.88), Color(0.4, 0.1, 0.05), 0.6)
		else:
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
		if gm_ref.game_state != null and gm_ref.game_state.is_playing():
			gm_ref.game_state.transition(GameState.State.DEAD)
		died.emit()
	return info


## Executes an attack with the current weapon (or kick) against candidate actors.
## Handles melee reach, hitscan line-of-fire, and projectile / Magic Spear hits.
func perform_attack(targets: Array, force_weapon_id: String = "") -> Dictionary:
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
	_play_attack_sfx(wid)

	var origin := camera.global_position if (camera != null and is_inside_tree()) else global_position + Vector3(0.0, 1.5, 0.0)
	var forward := -global_transform.basis.z.normalized()
	if camera != null and is_inside_tree():
		forward = -camera.global_transform.basis.z.normalized()

	var max_range := float(shot["range"])
	var total_dmg := float(shot["damage"]) * float(shot["pellets"])
	var splash := float(shot["splash"])
	var hit_actors: Array = []

	var best_target: Node3D = null
	var best_dist := max_range + 1.0
	for t in targets:
		if t == null or not is_instance_valid(t) or not (t is Node3D):
			continue
		if t.has_method("is_alive") and not t.is_alive():
			continue
		var target_pos: Vector3 = (t as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
		var to_target := target_pos - origin
		var dist := to_target.length()
		if dist > max_range:
			continue
		var aim_dot := forward.dot(to_target.normalized()) if dist > 0.001 else 1.0
		var min_dot := 0.55 if int(shot["kind"]) == Weapon.Kind.MELEE else 0.84
		if aim_dot >= min_dot and dist < best_dist:
			best_dist = dist
			best_target = t as Node3D

	if int(shot["kind"]) == Weapon.Kind.PROJECTILE:
		var proj := Projectile.new()
		var tint := Color(1.0, 0.85, 0.25) if wid == "magic_spear" else (Color(0.25, 0.78, 1.0) if wid == "plasma_rifle" else Color(1.0, 0.35, 0.05))
		proj.configure(forward, 26.0, total_dmg, splash, true, tint, wid == "magic_spear")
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
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		apply_look(-mm.relative.x * MOUSE_SENSITIVITY, -mm.relative.y * MOUSE_SENSITIVITY)


func _physics_process(delta: float) -> void:
	if arsenal != null:
		arsenal.tick(delta, gm_ref)
	if gm_ref != null and gm_ref.shield != null:
		gm_ref.shield.tick(delta)
	if attack_recoil > 0.0:
		attack_recoil = maxf(0.0, attack_recoil - delta * 1.4)
		if view_model != null:
			view_model.position.z = attack_recoil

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
	if Input.is_action_just_pressed("interact"):
		interact_requested.emit()
