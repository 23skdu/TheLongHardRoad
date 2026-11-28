extends Node3D

## Zagreus — a playful orange flaming cat present across all 18 levels of Hell.
## Runs down hallways, leaps onto flaming walls, and sprints upside-down across
## ceilings with a realistic feline rotary gallop animation, leaving fading red
## paw prints and distance-attenuated meows. Zagreus never attacks and cannot
## be attacked (no physics collider; never registered as a combat target).

const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")
const HellMaterials := preload("res://scripts/world/hell_materials.gd")

signal meowed(distance: float, volume_db: float)

enum Surface {
	FLOOR,
	WALL_WEST,
	WALL_EAST,
	WALL_NORTH,
	WALL_SOUTH,
	CEILING,
}

const DISPLAY_NAME: String = "Zagreus"
const CAN_ATTACK: bool = false
const CAN_BE_ATTACKED: bool = false
const RUN_SPEED: float = 5.6
const PAW_STRIDE_DIST: float = 0.68
const PAW_LIFETIME: float = 7.5
const MAX_PAW_PRINTS: int = 48
const WALL_INSET: float = 0.08
const MAX_MEOW_AUDIBLE_DIST: float = 28.0

var set_number: int = 1
var level_number: int = 1
var cell_size: float = 4.0
var wall_height: float = 3.8
var maze_data: Dictionary = {}
var rng := RandomNumberGenerator.new()

var current_cell: Vector2i = Vector2i(1, 1)
var prev_cell: Vector2i = Vector2i(1, 1)
var target_cell: Vector2i = Vector2i(1, 1)
var current_surface: int = Surface.FLOOR
var target_pos: Vector3 = Vector3.ZERO
var travel_dir: Vector3 = Vector3(0.0, 0.0, 1.0)
var current_normal: Vector3 = Vector3.UP
var steps_on_surface: int = 0

var gait_phase: float = 0.0
var hop_timer: float = 0.0
var paw_distance_accum: float = 0.0
var paw_side_sign: float = 1.0
var meow_timer: float = 2.4
var last_meow_distance: float = 0.0
var last_meow_volume_db: float = -36.0
var meow_count: int = 0
var visited_surfaces: Dictionary = {}

# Articulated feline rig references for realistic rotary-gallop animation.
var cat_rig: Node3D = null
var body_pivot: Node3D = null
var rear_spine: Node3D = null
var head_pivot: Node3D = null
var left_ear: Node3D = null
var right_ear: Node3D = null
var leg_pivots: Dictionary = {}
var lower_leg_pivots: Dictionary = {}
var tail_base: Node3D = null
var tail_mid: Node3D = null
var tail_tip: Node3D = null
var flame_tufts: Array[MeshInstance3D] = []

# Pooled world-space fading red paw prints (freed automatically with Zagreus).
var paw_container: Node3D = null
var paw_pool: Array[Dictionary] = []
var _paw_cursor: int = 0


func can_attack() -> bool:
	return CAN_ATTACK


func _exit_tree() -> void:
	paw_pool.clear()
	flame_tufts.clear()
	leg_pivots.clear()
	lower_leg_pivots.clear()
	maze_data = {}


func can_be_attacked() -> bool:
	return CAN_BE_ATTACKED


static func surface_normal(surface: int) -> Vector3:
	match surface:
		Surface.FLOOR:
			return Vector3.UP
		Surface.CEILING:
			return Vector3.DOWN
		Surface.WALL_WEST:
			return Vector3.RIGHT
		Surface.WALL_EAST:
			return Vector3.LEFT
		Surface.WALL_NORTH:
			return Vector3(0.0, 0.0, 1.0)
		Surface.WALL_SOUTH:
			return Vector3(0.0, 0.0, -1.0)
		_:
			return Vector3.UP


## Orthonormal right-handed basis (det = +1) with +Y = surface normal and +Z = forward.
static func surface_basis(forward_dir: Vector3, normal: Vector3) -> Basis:
	var up := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var fwd := forward_dir - up * forward_dir.dot(up)
	if fwd.length_squared() <= 0.0001:
		var fallback := Vector3(0.0, 0.0, 1.0) if absf(up.z) < 0.9 else Vector3(1.0, 0.0, 0.0)
		fwd = fallback - up * fallback.dot(up)
	fwd = fwd.normalized()
	var x_axis := up.cross(fwd).normalized()
	return Basis(x_axis, up, fwd).orthonormalized()


static func available_surfaces_at(maze: Dictionary, cell: Vector2i, allow_ceiling: bool = true) -> Array[int]:
	var out: Array[int] = [Surface.FLOOR]
	if allow_ceiling:
		out.append(Surface.CEILING)
	if maze.is_empty():
		return out
	if MazeGenerator.cell_at(maze, cell.x - 1, cell.y) == MazeGenerator.CELL_WALL:
		out.append(Surface.WALL_WEST)
	if MazeGenerator.cell_at(maze, cell.x + 1, cell.y) == MazeGenerator.CELL_WALL:
		out.append(Surface.WALL_EAST)
	if MazeGenerator.cell_at(maze, cell.x, cell.y - 1) == MazeGenerator.CELL_WALL:
		out.append(Surface.WALL_NORTH)
	if MazeGenerator.cell_at(maze, cell.x, cell.y + 1) == MazeGenerator.CELL_WALL:
		out.append(Surface.WALL_SOUTH)
	return out


func setup_cat(
	maze: Dictionary,
	set_num: int = 1,
	level_num: int = 1,
	cell_size_val: float = 4.0,
	wall_height_val: float = 3.8
) -> bool:
	name = DISPLAY_NAME
	set_number = clampi(set_num, 1, 3)
	level_number = clampi(level_num, 1, 6)
	cell_size = maxf(1.0, cell_size_val)
	wall_height = maxf(2.0, wall_height_val)
	maze_data = maze
	rng.seed = set_number * 709 + level_number * 199 + 42

	gait_phase = 0.0
	hop_timer = 0.0
	paw_distance_accum = 0.0
	paw_side_sign = 1.0
	meow_timer = rng.randf_range(1.6, 3.0)
	meow_count = 0
	last_meow_distance = 0.0
	last_meow_volume_db = -36.0
	steps_on_surface = 0
	current_surface = Surface.FLOOR
	current_normal = Vector3.UP
	visited_surfaces = {Surface.FLOOR: true}

	_build_cat_rig()
	_init_paw_pool()

	var spawn_cell: Vector2i = maze_data.get("spawn", Vector2i(1, 1))
	current_cell = spawn_cell
	prev_cell = spawn_cell

	# Place Zagreus 1-2 walkable cells down the opening corridor so players spot him immediately.
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	for _advance in range(2):
		var moved := false
		for d in dirs:
			var cand := current_cell + d
			if cand != prev_cell and not maze_data.is_empty():
				if MazeGenerator.cell_at(maze_data, cand.x, cand.y) != MazeGenerator.CELL_WALL:
					prev_cell = current_cell
					current_cell = cand
					moved = true
					break
		if not moved:
			break

	position = _surface_point(current_cell, current_surface)
	target_cell = current_cell
	target_pos = position
	_choose_next_waypoint()
	var init_delta := target_pos - position
	if init_delta.length_squared() > 0.001:
		travel_dir = init_delta.normalized()
	basis = surface_basis(travel_dir, current_normal)
	return true


func _allow_ceiling_at(cell: Vector2i) -> bool:
	if maze_data.is_empty():
		return true
	if set_number == 3 and level_number == 6:
		var h := int(maze_data.get("height", 33))
		if cell.y >= h - 5:
			return false
	return true


func _surface_point(cell: Vector2i, surface: int) -> Vector3:
	var cx := (float(cell.x) + 0.5) * cell_size
	var cz := (float(cell.y) + 0.5) * cell_size
	var wall_mid_y := wall_height * 0.52
	match surface:
		Surface.FLOOR:
			return Vector3(cx, 0.0, cz)
		Surface.CEILING:
			return Vector3(cx, wall_height - 0.02, cz)
		Surface.WALL_WEST:
			return Vector3(float(cell.x) * cell_size + WALL_INSET, wall_mid_y, cz)
		Surface.WALL_EAST:
			return Vector3(float(cell.x + 1) * cell_size - WALL_INSET, wall_mid_y, cz)
		Surface.WALL_NORTH:
			return Vector3(cx, wall_mid_y, float(cell.y) * cell_size + WALL_INSET)
		Surface.WALL_SOUTH:
			return Vector3(cx, wall_mid_y, float(cell.y + 1) * cell_size - WALL_INSET)
		_:
			return Vector3(cx, 0.0, cz)


func _choose_next_waypoint() -> void:
	if maze_data.is_empty():
		target_cell = current_cell + Vector2i(0, 1)
		target_pos = _surface_point(target_cell, current_surface)
		return

	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var forward_cands: Array[Vector2i] = []
	var all_cands: Array[Vector2i] = []
	for d in dirs:
		var nxt := current_cell + d
		if MazeGenerator.cell_at(maze_data, nxt.x, nxt.y) != MazeGenerator.CELL_WALL:
			all_cands.append(nxt)
			if nxt != prev_cell:
				forward_cands.append(nxt)

	var pool := forward_cands if not forward_cands.is_empty() else all_cands
	if pool.is_empty():
		target_cell = current_cell
		target_pos = _surface_point(current_cell, current_surface)
		return

	# Bias toward continuing straight down hallways for playful sprints.
	var momentum := current_cell - prev_cell
	var chosen: Vector2i = pool[rng.randi() % pool.size()]
	if momentum != Vector2i.ZERO and (current_cell + momentum) in pool and rng.randf() < 0.65:
		chosen = current_cell + momentum

	var step_dir := chosen - current_cell
	var cur_avail := available_surfaces_at(maze_data, current_cell, _allow_ceiling_at(current_cell))
	var nxt_avail := available_surfaces_at(maze_data, chosen, _allow_ceiling_at(chosen))

	# Only allow wall surfaces that run parallel to this corridor segment.
	var valid_surfaces: Array[int] = []
	for s in cur_avail:
		if s not in nxt_avail:
			continue
		if step_dir.x != 0 and (s == Surface.WALL_WEST or s == Surface.WALL_EAST):
			continue
		if step_dir.y != 0 and (s == Surface.WALL_NORTH or s == Surface.WALL_SOUTH):
			continue
		valid_surfaces.append(s)

	if valid_surfaces.is_empty():
		valid_surfaces.append(Surface.FLOOR)

	var next_surface := current_surface
	var wants_parkour := (current_surface not in valid_surfaces) or (steps_on_surface >= 2 and rng.randf() < 0.48)
	if wants_parkour:
		var alt: Array[int] = []
		for s in valid_surfaces:
			if s != current_surface:
				alt.append(s)
		if not alt.is_empty():
			next_surface = alt[rng.randi() % alt.size()]
		else:
			next_surface = valid_surfaces[0]
		steps_on_surface = 0
		hop_timer = 0.28  # playful leap onto wall/ceiling/floor!
	else:
		steps_on_surface += 1

	current_surface = next_surface
	visited_surfaces[current_surface] = true
	prev_cell = current_cell
	target_cell = chosen
	target_pos = _surface_point(target_cell, current_surface)


func stamp_paw_print(world_pos: Vector3, forward_dir: Vector3, normal: Vector3) -> Dictionary:
	if paw_pool.is_empty():
		_init_paw_pool()
	var slot: Dictionary = paw_pool[_paw_cursor % paw_pool.size()]
	_paw_cursor = (_paw_cursor + 1) % paw_pool.size()
	var print_basis := surface_basis(forward_dir, normal)
	var side_offset := print_basis.x * (paw_side_sign * 0.13)
	paw_side_sign = -paw_side_sign
	var node: Node3D = slot["node"]
	var mat: StandardMaterial3D = slot["mat"]
	node.transform = Transform3D(print_basis, world_pos + print_basis.y * 0.025 + side_offset)
	node.visible = true
	mat.albedo_color = Color(0.95, 0.07, 0.04, 0.92)
	mat.emission = Color(1.0, 0.14, 0.04, 1.0)
	mat.emission_energy_multiplier = 2.0
	slot["active"] = true
	slot["age"] = 0.0
	slot["lifetime"] = PAW_LIFETIME
	slot["alpha"] = 0.92
	return slot


func active_paw_print_count() -> int:
	var count := 0
	for slot in paw_pool:
		if bool(slot.get("active", false)):
			count += 1
	return count


func max_paw_print_alpha() -> float:
	var best := 0.0
	for slot in paw_pool:
		if bool(slot.get("active", false)):
			best = maxf(best, float(slot.get("alpha", 0.0)))
	return best


func _update_paw_prints(dt: float) -> void:
	for slot in paw_pool:
		if not bool(slot["active"]):
			continue
		var age := float(slot["age"]) + dt
		var life := maxf(0.1, float(slot["lifetime"]))
		slot["age"] = age
		if age >= life:
			slot["active"] = false
			slot["alpha"] = 0.0
			var n: Node3D = slot["node"]
			n.visible = false
		else:
			var rem := clampf(1.0 - (age / life), 0.0, 1.0)
			var alpha := rem * rem * 0.92
			slot["alpha"] = alpha
			var mat: StandardMaterial3D = slot["mat"]
			mat.albedo_color = Color(0.95, 0.07, 0.04, alpha)
			mat.emission_energy_multiplier = 2.0 * rem


func step_cat(delta: float, player_pos: Vector3, audio_ref: Object = null) -> Dictionary:
	var dt := 0.0
	if not is_nan(delta) and not is_inf(delta):
		dt = clampf(delta, 0.0, 0.25)
	if dt <= 0.0:
		return {"moved": 0.0, "surface": current_surface, "meowed": false, "active_prints": active_paw_print_count()}

	_update_paw_prints(dt)

	var desired_normal := surface_normal(current_surface)
	var blended_normal := current_normal.lerp(desired_normal, minf(1.0, dt * 10.0))
	if blended_normal.length_squared() < 0.001:
		var roll_side := travel_dir.cross(Vector3.UP)
		blended_normal = roll_side.normalized() if roll_side.length_squared() > 0.001 else Vector3.RIGHT
	current_normal = blended_normal.normalized()

	var to_target := target_pos - position
	var dist_to_target := to_target.length()
	var step_dist := RUN_SPEED * dt
	var moved := 0.0

	if dist_to_target <= maxf(0.22, step_dist):
		position = target_pos
		moved = dist_to_target
		current_cell = target_cell
		_choose_next_waypoint()
		to_target = target_pos - position
		if to_target.length_squared() > 0.001:
			travel_dir = travel_dir.lerp(to_target.normalized(), 0.45).normalized()
	else:
		var dir := to_target / dist_to_target
		travel_dir = travel_dir.lerp(dir, minf(1.0, dt * 12.0)).normalized()
		position += dir * step_dist
		moved = step_dist

	var target_basis := surface_basis(travel_dir, current_normal)
	var cur_q := basis.orthonormalized().get_rotation_quaternion()
	var tgt_q := target_basis.get_rotation_quaternion()
	basis = Basis(cur_q.slerp(tgt_q, minf(1.0, dt * 11.0))).orthonormalized()

	_animate_cat_gait(dt, clampf(moved / maxf(0.001, RUN_SPEED * dt), 0.4, 1.3))

	# Leave fading red paw prints flush on floors, walls, and ceilings as Zagreus runs.
	paw_distance_accum += moved
	if paw_distance_accum >= PAW_STRIDE_DIST:
		var plane_err := (position - target_pos).dot(desired_normal)
		if absf(plane_err) <= 0.45:
			paw_distance_accum = fposmod(paw_distance_accum, PAW_STRIDE_DIST)
			var flush_pos := position - desired_normal * plane_err
			stamp_paw_print(flush_pos, travel_dir, desired_normal)

	# Periodic playful meows that grow louder as Zagreus gets closer to the player.
	var did_meow := false
	meow_timer -= dt
	if meow_timer <= 0.0:
		var p_dist := position.distance_to(player_pos)
		meow_timer = rng.randf_range(2.2, 4.4) if p_dist < 14.0 else rng.randf_range(3.2, 5.8)
		if p_dist <= MAX_MEOW_AUDIBLE_DIST:
			var pitch := rng.randf_range(0.94, 1.16)
			var vol_db := lerpf(3.0, -36.0, pow(clampf(p_dist / MAX_MEOW_AUDIBLE_DIST, 0.0, 1.0), 0.75))
			if audio_ref != null and audio_ref.has_method("play_cat_meow"):
				var meow_res: Dictionary = audio_ref.play_cat_meow(position, player_pos, pitch, MAX_MEOW_AUDIBLE_DIST)
				did_meow = bool(meow_res.get("played", false))
				vol_db = float(meow_res.get("volume_db", vol_db))
			else:
				did_meow = true
			if did_meow:
				meow_count += 1
				last_meow_distance = p_dist
				last_meow_volume_db = vol_db
				meowed.emit(p_dist, vol_db)

	return {
		"moved": moved,
		"surface": current_surface,
		"meowed": did_meow,
		"active_prints": active_paw_print_count(),
	}


## Realistic feline rotary gallop animation: spinal flexion/extension, bouncy
## suspension arc, 4 multi-jointed legs with lead-paw phase offset, head
## stabilization, twitching ears, undulating S-curve tail, and flickering flames.
func _animate_cat_gait(dt: float, speed_ratio: float) -> void:
	gait_phase = fposmod(gait_phase + dt * 13.5 * speed_ratio, TAU)
	hop_timer = maxf(0.0, hop_timer - dt)
	var hop_lift := sin((hop_timer / 0.28) * PI) * 0.22 if hop_timer > 0.0 else 0.0

	if body_pivot != null:
		# Suspension bounce + forward pitch rocking between forepaw strike & hind push.
		var gallop_lift := (0.5 - 0.5 * cos(gait_phase * 2.0)) * 0.15
		body_pivot.position.y = 0.38 + gallop_lift + hop_lift
		body_pivot.rotation.x = sin(gait_phase) * 0.17
		body_pivot.rotation.z = sin(gait_phase * 0.5) * 0.06

	if rear_spine != null:
		# Signature cat spine arch (gather) and stretch (extended flight).
		rear_spine.rotation.x = -cos(gait_phase) * 0.22

	if head_pivot != null:
		# Stabilize head horizontally with playful bounce and curious tilt.
		head_pivot.rotation.x = -sin(gait_phase) * 0.11 + 0.04
		head_pivot.rotation.y = sin(gait_phase * 0.5) * 0.08
		head_pivot.rotation.z = cos(gait_phase * 0.5) * 0.06

	if left_ear != null and right_ear != null:
		var ear_twitch := sin(gait_phase * 1.5) * 0.08
		left_ear.rotation.z = 0.22 + ear_twitch
		right_ear.rotation.z = -0.22 - ear_twitch * 0.7

	# Rotary gallop leg phases: Front-L -> Front-R (lead) -> Back-R -> Back-L.
	var leg_phases := {
		"front_left": gait_phase,
		"front_right": gait_phase + 0.42,
		"back_right": gait_phase + PI,
		"back_left": gait_phase + PI + 0.42,
	}
	for leg_id in leg_phases.keys():
		var ph: float = float(leg_phases[leg_id])
		var upper: Node3D = leg_pivots.get(leg_id)
		var lower: Node3D = lower_leg_pivots.get(leg_id)
		var is_front := str(leg_id).begins_with("front_")
		if upper != null:
			upper.rotation.x = sin(ph) * (0.76 if is_front else 0.82)
		if lower != null:
			# Forelegs fold back at elbow on swing; hind legs bend at hock on gather.
			var bend := maxf(0.0, cos(ph))
			lower.rotation.x = (bend * 0.85) if is_front else (-bend * 0.72)

	# Expressive S-curve flaming tail carried playfully high.
	if tail_base != null:
		tail_base.rotation.x = 0.78 + sin(gait_phase) * 0.16
		tail_base.rotation.y = sin(gait_phase * 0.5) * 0.26
	if tail_mid != null:
		tail_mid.rotation.x = -0.28 + sin(gait_phase - 0.85) * 0.22
		tail_mid.rotation.y = sin(gait_phase * 0.5 - 0.85) * 0.28
	if tail_tip != null:
		tail_tip.rotation.x = -0.22 + sin(gait_phase - 1.7) * 0.28
		tail_tip.rotation.y = sin(gait_phase * 0.5 - 1.7) * 0.30

	# Lively flickering orange flames along Zagreus's back and tail.
	for i in range(flame_tufts.size()):
		var tuft := flame_tufts[i]
		if tuft != null and is_instance_valid(tuft):
			var flick := 0.85 + 0.30 * sin(gait_phase * 2.0 + float(i) * 1.37)
			tuft.scale = Vector3(1.0, flick, 1.0)


func _add_part(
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
	mi.visibility_range_end = 52.0
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _build_cat_rig() -> void:
	if cat_rig != null and is_instance_valid(cat_rig):
		remove_child(cat_rig)
		cat_rig.free()
	cat_rig = Node3D.new()
	cat_rig.name = "ZagreusRig"
	add_child(cat_rig)
	leg_pivots.clear()
	lower_leg_pivots.clear()
	flame_tufts.clear()

	# Vibrant fiery orange tabby + blazing yellow-orange flame palette (balanced for Forward+ bloom).
	var fur_orange := HellMaterials.create_emissive_material(Color(0.98, 0.44, 0.05), Color(0.95, 0.28, 0.02), 0.72)
	var fur_stripe := HellMaterials.create_emissive_material(Color(0.58, 0.14, 0.02), Color(0.65, 0.12, 0.01), 0.48)
	var fur_belly := HellMaterials.create_emissive_material(Color(1.0, 0.78, 0.42), Color(0.92, 0.48, 0.12), 0.62)
	var flame_hot := HellMaterials.create_emissive_material(Color(1.0, 0.80, 0.14), Color(1.0, 0.56, 0.06), 2.3, 0.88)
	var eye_glow := HellMaterials.create_emissive_material(Color(0.42, 1.0, 0.18), Color(0.48, 1.0, 0.14), 2.4)
	var dark_mat := HellMaterials.create_emissive_material(Color(0.04, 0.01, 0.01), Color(0.05, 0.01, 0.01), 0.15)
	var nose_mat := HellMaterials.create_emissive_material(Color(1.0, 0.38, 0.36), Color(0.88, 0.26, 0.24), 0.65)
	var paw_ember := HellMaterials.create_emissive_material(Color(1.0, 0.18, 0.04), Color(1.0, 0.14, 0.03), 1.8)

	body_pivot = Node3D.new()
	body_pivot.name = "BodyPivot"
	body_pivot.position = Vector3(0.0, 0.38, 0.0)
	cat_rig.add_child(body_pivot)

	# Front chest & ribcage (+Z forward).
	_add_part(body_pivot, "ChestTorso", HellMaterials.get_cached_capsule_mesh(0.13, 0.42), fur_orange, Vector3(0.0, 0.02, 0.10), Vector3(PI * 0.5, 0.0, 0.0))
	_add_part(body_pivot, "ChestFluff", HellMaterials.get_cached_sphere_mesh(0.115), fur_belly, Vector3(0.0, -0.02, 0.24))
	_add_part(body_pivot, "StripeFront", HellMaterials.get_cached_cylinder_mesh(0.133, 0.133, 0.05), fur_stripe, Vector3(0.0, 0.02, 0.14), Vector3(PI * 0.5, 0.0, 0.0))
	_add_part(body_pivot, "StripeMid", HellMaterials.get_cached_cylinder_mesh(0.131, 0.131, 0.05), fur_stripe, Vector3(0.0, 0.02, 0.02), Vector3(PI * 0.5, 0.0, 0.0))

	# Dorsal flickering flames along shoulders and spine.
	for i in range(4):
		var z_off := 0.20 - float(i) * 0.12
		var f_h := 0.18 - float(i) * 0.02
		var tuft := _add_part(
			body_pivot,
			"FlameMane_%d" % i,
			HellMaterials.get_cached_cylinder_mesh(0.01, 0.055, f_h),
			flame_hot,
			Vector3(0.0, 0.18, z_off),
			Vector3(-0.35, 0.0, 0.0)
		)
		flame_tufts.append(tuft)

	# Flexible rear spine & haunches for authentic feline spinal flexion.
	rear_spine = Node3D.new()
	rear_spine.name = "RearSpine"
	rear_spine.position = Vector3(0.0, 0.01, -0.06)
	body_pivot.add_child(rear_spine)
	_add_part(rear_spine, "Loins", HellMaterials.get_cached_capsule_mesh(0.125, 0.36), fur_orange, Vector3(0.0, 0.0, -0.14), Vector3(PI * 0.5, 0.0, 0.0))
	_add_part(rear_spine, "StripeRear", HellMaterials.get_cached_cylinder_mesh(0.128, 0.128, 0.05), fur_stripe, Vector3(0.0, 0.0, -0.16), Vector3(PI * 0.5, 0.0, 0.0))

	# Head with pointed ears, emerald-gold slit eyes, pink nose, and whiskers.
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.13, 0.30)
	body_pivot.add_child(head_pivot)
	_add_part(head_pivot, "Cranium", HellMaterials.get_cached_sphere_mesh(0.125), fur_orange, Vector3(0.0, 0.02, 0.04))
	_add_part(head_pivot, "Muzzle", HellMaterials.get_cached_sphere_mesh(0.068), fur_belly, Vector3(0.0, -0.025, 0.135))
	_add_part(head_pivot, "Nose", HellMaterials.get_cached_sphere_mesh(0.022), nose_mat, Vector3(0.0, -0.012, 0.195))
	_add_part(head_pivot, "LeftEye", HellMaterials.get_cached_sphere_mesh(0.026), eye_glow, Vector3(0.052, 0.032, 0.132))
	_add_part(head_pivot, "RightEye", HellMaterials.get_cached_sphere_mesh(0.026), eye_glow, Vector3(-0.052, 0.032, 0.132))
	_add_part(head_pivot, "LeftPupil", HellMaterials.get_cached_box_mesh(Vector3(0.008, 0.032, 0.012)), dark_mat, Vector3(0.053, 0.032, 0.155))
	_add_part(head_pivot, "RightPupil", HellMaterials.get_cached_box_mesh(Vector3(0.008, 0.032, 0.012)), dark_mat, Vector3(-0.053, 0.032, 0.155))

	for side in [-1.0, 1.0]:
		var tag := "Right" if side < 0.0 else "Left"
		for wi in range(2):
			_add_part(
				head_pivot,
				"%sWhisker_%d" % [tag, wi],
				HellMaterials.get_cached_box_mesh(Vector3(0.11, 0.006, 0.006)),
				fur_belly,
				Vector3(side * 0.095, -0.025 + float(wi) * 0.018, 0.155),
				Vector3(0.0, -side * 0.25, side * (0.08 - float(wi) * 0.14))
			)

	left_ear = Node3D.new()
	left_ear.name = "LeftEar"
	left_ear.position = Vector3(0.068, 0.115, 0.02)
	head_pivot.add_child(left_ear)
	_add_part(left_ear, "LeftEarCone", HellMaterials.get_cached_cylinder_mesh(0.008, 0.044, 0.105), fur_orange, Vector3(0.0, 0.045, 0.0))
	_add_part(left_ear, "LeftEarInner", HellMaterials.get_cached_cylinder_mesh(0.005, 0.026, 0.072), nose_mat, Vector3(0.0, 0.038, 0.015))
	flame_tufts.append(_add_part(left_ear, "LeftEarFlame", HellMaterials.get_cached_cylinder_mesh(0.004, 0.018, 0.055), flame_hot, Vector3(0.0, 0.105, 0.0)))

	right_ear = Node3D.new()
	right_ear.name = "RightEar"
	right_ear.position = Vector3(-0.068, 0.115, 0.02)
	head_pivot.add_child(right_ear)
	_add_part(right_ear, "RightEarCone", HellMaterials.get_cached_cylinder_mesh(0.008, 0.044, 0.105), fur_orange, Vector3(0.0, 0.045, 0.0))
	_add_part(right_ear, "RightEarInner", HellMaterials.get_cached_cylinder_mesh(0.005, 0.026, 0.072), nose_mat, Vector3(0.0, 0.038, 0.015))
	flame_tufts.append(_add_part(right_ear, "RightEarFlame", HellMaterials.get_cached_cylinder_mesh(0.004, 0.018, 0.055), flame_hot, Vector3(0.0, 0.105, 0.0)))

	# 4 articulated two-segment cat legs with glowing ember paws.
	var leg_defs := [
		{"id": "front_left", "parent": body_pivot, "pos": Vector3(0.088, -0.04, 0.21)},
		{"id": "front_right", "parent": body_pivot, "pos": Vector3(-0.088, -0.04, 0.21)},
		{"id": "back_left", "parent": rear_spine, "pos": Vector3(0.092, -0.03, -0.24)},
		{"id": "back_right", "parent": rear_spine, "pos": Vector3(-0.092, -0.03, -0.24)},
	]
	for ld in leg_defs:
		var leg_id: String = str(ld["id"])
		var upper := Node3D.new()
		upper.name = "LegUpper_" + leg_id
		upper.position = ld["pos"]
		(ld["parent"] as Node3D).add_child(upper)
		_add_part(upper, "Thigh_" + leg_id, HellMaterials.get_cached_capsule_mesh(0.038, 0.20), fur_orange, Vector3(0.0, -0.095, 0.0))

		var lower := Node3D.new()
		lower.name = "LegLower_" + leg_id
		lower.position = Vector3(0.0, -0.185, 0.0)
		upper.add_child(lower)
		_add_part(lower, "Shin_" + leg_id, HellMaterials.get_cached_capsule_mesh(0.027, 0.17), fur_belly, Vector3(0.0, -0.08, 0.0))
		_add_part(lower, "Paw_" + leg_id, HellMaterials.get_cached_sphere_mesh(0.036), paw_ember, Vector3(0.0, -0.165, 0.024))

		leg_pivots[leg_id] = upper
		lower_leg_pivots[leg_id] = lower

	# 3-segment sweeping flaming tail attached to rear spine.
	tail_base = Node3D.new()
	tail_base.name = "TailBase"
	tail_base.position = Vector3(0.0, 0.05, -0.31)
	rear_spine.add_child(tail_base)
	_add_part(tail_base, "TailSeg0", HellMaterials.get_cached_capsule_mesh(0.028, 0.18), fur_orange, Vector3(0.0, 0.0, -0.09), Vector3(PI * 0.5, 0.0, 0.0))

	tail_mid = Node3D.new()
	tail_mid.name = "TailMid"
	tail_mid.position = Vector3(0.0, 0.0, -0.18)
	tail_base.add_child(tail_mid)
	_add_part(tail_mid, "TailSeg1", HellMaterials.get_cached_capsule_mesh(0.024, 0.18), fur_stripe, Vector3(0.0, 0.0, -0.09), Vector3(PI * 0.5, 0.0, 0.0))

	tail_tip = Node3D.new()
	tail_tip.name = "TailTip"
	tail_tip.position = Vector3(0.0, 0.0, -0.18)
	tail_mid.add_child(tail_tip)
	_add_part(tail_tip, "TailSeg2", HellMaterials.get_cached_capsule_mesh(0.020, 0.14), flame_hot, Vector3(0.0, 0.0, -0.07), Vector3(PI * 0.5, 0.0, 0.0))
	flame_tufts.append(_add_part(tail_tip, "TailFlamePlume", HellMaterials.get_cached_cylinder_mesh(0.008, 0.052, 0.17), flame_hot, Vector3(0.0, 0.02, -0.17), Vector3(-PI * 0.45, 0.0, 0.0)))

	# Subtle fiery spark trail following Zagreus as he zooms down corridors.
	var sparks := HellMaterials.create_particle_emitter(Color(1.0, 0.50, 0.06), 14, false)
	sparks.name = "CatFlameEmbers"
	sparks.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.035, 0.035, 0.035))
	sparks.direction = Vector3(0.0, 0.6, -1.0)
	sparks.position = Vector3(0.0, 0.12, -0.22)
	body_pivot.add_child(sparks)


func _init_paw_pool() -> void:
	if paw_container != null and is_instance_valid(paw_container):
		remove_child(paw_container)
		paw_container.free()
	paw_pool.clear()
	_paw_cursor = 0

	paw_container = Node3D.new()
	paw_container.name = "ZagreusPawPrints"
	paw_container.top_level = true
	add_child(paw_container)

	var pad_mesh := HellMaterials.get_cached_cylinder_mesh(0.092, 0.100, 0.016)
	var toe_mesh := HellMaterials.get_cached_cylinder_mesh(0.036, 0.040, 0.016)
	var toe_offsets: Array[Vector3] = [
		Vector3(-0.090, 0.0, 0.090),
		Vector3(-0.033, 0.0, 0.138),
		Vector3(0.033, 0.0, 0.138),
		Vector3(0.090, 0.0, 0.090),
	]

	for i in range(MAX_PAW_PRINTS):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.07, 0.04, 0.0)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.14, 0.04, 1.0)
		mat.emission_energy_multiplier = 2.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

		var root_p := Node3D.new()
		root_p.name = "PawPrint_%d" % i
		root_p.visible = false
		paw_container.add_child(root_p)

		_add_part(root_p, "MainPad", pad_mesh, mat, Vector3(0.0, 0.0, -0.01))
		for ti in range(toe_offsets.size()):
			_add_part(root_p, "Toe_%d" % ti, toe_mesh, mat, toe_offsets[ti])

		paw_pool.append({
			"node": root_p,
			"mat": mat,
			"active": false,
			"age": 0.0,
			"lifetime": PAW_LIFETIME,
			"alpha": 0.0,
		})
