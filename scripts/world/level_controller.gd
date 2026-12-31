extends Node3D

## Master 3D level controller shared across all 18 levels (3 sets of 6).
## Optimizations & features:
## - Single MultiMeshInstance3D batch for all flame/skull walls (1 draw call!)
## - Greedy rectangular BoxShape3D wall collider merging under one StaticBody3D
## - Hell corridor ceiling (with Level 18 dawn aperture), Set 3 ascent steps & lava hazards
## - Capped non-shadowing distance-faded OmniLight3D arena torches & visibility culling
## - Pooled 3D Projectiles, wall-occluded combat, corridor BFS enemy pathing,
##   physical world coin/relic drops, carved clue plaques, spatial whispers,
##   and event-driven HUD / cached minimap refreshes.

const CampaignData := preload("res://scripts/gameplay/campaign_data.gd")
const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")
const LevelValidator := preload("res://scripts/gameplay/level_validator.gd")
const LevelTransition := preload("res://scripts/gameplay/level_transition.gd")
const GameState := preload("res://scripts/gameplay/game_state.gd")
const Pickup := preload("res://scripts/gameplay/pickup.gd")
const Ammo := preload("res://scripts/gameplay/ammo.gd")
const HellMaterials := preload("res://scripts/world/hell_materials.gd")
const PlayerController := preload("res://scripts/world/player_controller.gd")
const EnemyActor := preload("res://scripts/world/enemy_actor.gd")
const ProjectilePool := preload("res://scripts/world/projectile_pool.gd")
const HudOverlay := preload("res://scripts/presentation/hud_overlay.gd")
const ScreenshotCapture := preload("res://scripts/presentation/screenshot_capture.gd")
const PlaytestTelemetry := preload("res://scripts/gameplay/playtest_telemetry.gd")
const ZagreusCat := preload("res://scripts/world/zagreus_cat.gd")

signal level_completed(next_scene_path: String)

const CELL_SIZE: float = 4.0
const WALL_HEIGHT: float = 3.8
const MAX_ARENA_LIGHTS: int = 3

@export var set_number: int = 1
@export var level_number: int = 1
@export var auto_build: bool = true

var gm_ref: Object = null
var audio_ref: Object = null
var scene_ref: Object = null
var maze_data: Dictionary = {}
var level_spec: Dictionary = {}
var player: Node = null
var boss_actor: Node = null
var zagreus: Node3D = null
var enemies: Array = []
var live_targets: Array = []
var projectile_pool: RefCounted = null
var clue_markers: Array[Dictionary] = []
var pickup_markers: Array[Dictionary] = []
var world_drops: Array[Dictionary] = []
var lava_hazards: Array[Vector3] = []
var checkpoint_pos: Vector3 = Vector3.ZERO
var checkpoint_triggered: bool = false
var shrine_pos: Vector3 = Vector3.ZERO
var has_shrine: bool = false
var exit_pos: Vector3 = Vector3.ZERO
var exit_unlocked: bool = false
var _level_exited: bool = false
var hud: Node = null
var boss_engaged: bool = false
var _hud_dirty: bool = true
var _last_player_cell: Vector2i = Vector2i(-1, -1)
var _whisper_timer: float = 9.0
var _lava_tick_timer: float = 0.0
var _level_elapsed: float = 0.0
var merged_wall_collider_count: int = 0
var telemetry: RefCounted = PlaytestTelemetry.new()


func _ready() -> void:
	if not auto_build:
		return
	if gm_ref == null and has_node("/root/GameManager"):
		gm_ref = get_node("/root/GameManager")
	if audio_ref == null and has_node("/root/AudioManager"):
		audio_ref = get_node("/root/AudioManager")
	if scene_ref == null and has_node("/root/SceneManager"):
		scene_ref = get_node("/root/SceneManager")
	build_level(set_number, level_number, gm_ref, audio_ref, scene_ref)


func _exit_tree() -> void:
	if projectile_pool != null:
		projectile_pool.clear()
		projectile_pool = null
	enemies.clear()
	live_targets.clear()
	clue_markers.clear()
	pickup_markers.clear()
	world_drops.clear()
	lava_hazards.clear()
	maze_data = {}
	player = null
	boss_actor = null
	zagreus = null
	hud = null


func build_level(
	s_num: int,
	l_num: int,
	game_manager: Object = null,
	audio_manager: Object = null,
	scene_manager: Object = null
) -> bool:
	set_number = clampi(s_num, 1, 3)
	level_number = clampi(l_num, 1, 6)
	if game_manager != null:
		gm_ref = game_manager
	if audio_manager != null:
		audio_ref = audio_manager
	if scene_manager != null:
		scene_ref = scene_manager

	level_spec = CampaignData.get_level_spec_readonly(set_number, level_number)
	maze_data = MazeGenerator.generate(set_number, level_number)
	var validation := LevelValidator.validate_maze(maze_data)
	if not bool(validation.get("valid", false)):
		return false

	_clear_dynamic_children()
	enemies.clear()
	live_targets.clear()
	clue_markers.clear()
	pickup_markers.clear()
	world_drops.clear()
	lava_hazards.clear()
	checkpoint_triggered = false
	exit_unlocked = false
	_level_exited = false
	boss_engaged = false
	_hud_dirty = true
	_last_player_cell = Vector2i(-1, -1)
	_whisper_timer = 9.0
	_level_elapsed = 0.0
	if telemetry != null:
		telemetry.begin_level(set_number, level_number)

	if gm_ref != null:
		gm_ref.set_level_position(set_number, level_number)
		if gm_ref.game_state != null:
			gm_ref.game_state.state = GameState.State.PLAYING

	_build_environment_and_maze()
	_spawn_player()
	_spawn_enemies_and_boss()
	_spawn_zagreus()
	_spawn_landmarks()
	_setup_hud()

	if audio_ref != null and audio_ref.has_method("play_set_music"):
		if audio_ref.has_method("prewarm_set"):
			audio_ref.prewarm_set(set_number)
		audio_ref.play_set_music(set_number, audio_ref.Intensity.CALM)
		audio_ref.start_ambient_sfx("flame_ambience")
	return true


func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3((float(cell.x) + 0.5) * CELL_SIZE, 0.0, (float(cell.y) + 0.5) * CELL_SIZE)


func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(pos.x / CELL_SIZE)), int(floor(pos.z / CELL_SIZE)))


func is_world_point_wall(pos: Vector3) -> bool:
	if maze_data.is_empty():
		return false
	var c := world_to_cell(pos)
	return MazeGenerator.cell_at(maze_data, c.x, c.y) == MazeGenerator.CELL_WALL


## Greedy 2D rectangle merger producing minimal wall BoxShape3D regions.
static func merge_wall_rects(grid: Array, width: int, height: int) -> Array[Rect2i]:
	var visited: Array = []
	for y in range(height):
		var row: Array[bool] = []
		row.resize(width)
		row.fill(false)
		visited.append(row)

	var rects: Array[Rect2i] = []
	for y in range(height):
		for x in range(width):
			if visited[y][x] or int(grid[y][x]) != MazeGenerator.CELL_WALL:
				continue
			var rw := 1
			while x + rw < width and not visited[y][x + rw] and int(grid[y][x + rw]) == MazeGenerator.CELL_WALL:
				rw += 1
			var rh := 1
			var can_grow := true
			while y + rh < height and can_grow:
				for cx in range(x, x + rw):
					if visited[y + rh][cx] or int(grid[y + rh][cx]) != MazeGenerator.CELL_WALL:
						can_grow = false
						break
				if can_grow:
					rh += 1
			for ry in range(y, y + rh):
				for rx in range(x, x + rw):
					visited[ry][rx] = true
			rects.append(Rect2i(x, y, rw, rh))
	return rects


func _clear_dynamic_children() -> void:
	if projectile_pool != null:
		projectile_pool.clear()
		projectile_pool = null
	for child in get_children():
		if child.name == "Floor":
			continue
		remove_child(child)
		child.free()
	player = null
	boss_actor = null
	zagreus = null
	hud = null


func _build_environment_and_maze() -> void:
	var env_node := WorldEnvironment.new()
	env_node.name = "HellEnvironment"
	env_node.environment = HellMaterials.build_hell_environment(set_number)
	add_child(env_node)

	var maze_root := Node3D.new()
	maze_root.name = "MazeGeometry"
	add_child(maze_root)

	var width: int = int(maze_data["width"])
	var height: int = int(maze_data["height"])
	var grid: Array = maze_data["grid"]

	# Cracked obsidian floor covering entire maze footprint.
	var floor_body := StaticBody3D.new()
	floor_body.name = "ObsidianFloor"
	var floor_mesh := MeshInstance3D.new()
	var floor_size := Vector3(float(width) * CELL_SIZE, 0.5, float(height) * CELL_SIZE)
	floor_mesh.mesh = HellMaterials.get_cached_box_mesh(floor_size)
	floor_mesh.material_override = HellMaterials.create_obsidian_floor_material(set_number)
	floor_body.add_child(floor_mesh)
	var floor_col := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = floor_size
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	floor_body.position = Vector3(float(width) * CELL_SIZE * 0.5, -0.25, float(height) * CELL_SIZE * 0.5)
	maze_root.add_child(floor_body)

	# Oppressive Hell corridor ceiling (opens at Level 18 Final Arena for dawn light).
	var ceiling_mesh := MeshInstance3D.new()
	ceiling_mesh.name = "HellCeiling"
	var ceil_w := float(width) * CELL_SIZE
	var ceil_d := float(height - (5 if (set_number == 3 and level_number == 6) else 0)) * CELL_SIZE
	ceiling_mesh.mesh = HellMaterials.get_cached_box_mesh(Vector3(ceil_w, 0.4, maxf(CELL_SIZE, ceil_d)))
	ceiling_mesh.material_override = HellMaterials.create_ceiling_material(set_number)
	ceiling_mesh.position = Vector3(ceil_w * 0.5, WALL_HEIGHT + 0.2, ceil_d * 0.5)
	maze_root.add_child(ceiling_mesh)

	# Batch all flame/skull wall cells into ONE MultiMeshInstance3D (1 draw call).
	var wall_positions: Array[Vector3] = []
	var bone_mat := HellMaterials.create_bone_pillar_material()
	var pillar_mesh_res := HellMaterials.get_cached_cylinder_mesh(0.42, 0.50, WALL_HEIGHT)
	var torch_count := 0

	for y in range(height):
		for x in range(width):
			var c := int(grid[y][x])
			var wpos := cell_to_world(Vector2i(x, y))
			if c == MazeGenerator.CELL_WALL:
				wall_positions.append(Vector3(wpos.x, WALL_HEIGHT * 0.5, wpos.z))
			elif c == MazeGenerator.CELL_ARENA and (x == width - 6 or y == height - 6):
				var pillar := MeshInstance3D.new()
				pillar.mesh = pillar_mesh_res
				pillar.material_override = bone_mat
				pillar.visibility_range_end = 36.0
				pillar.position = Vector3(wpos.x - 1.4, WALL_HEIGHT * 0.5, wpos.z - 1.4)
				maze_root.add_child(pillar)
				if torch_count < MAX_ARENA_LIGHTS:
					var light := OmniLight3D.new()
					light.light_color = Color(1.0, 0.72, 0.45) if (set_number == 3 and level_number == 6) else Color(1.0, 0.36, 0.08)
					light.light_energy = 2.4
					light.omni_range = 11.0
					light.shadow_enabled = false
					light.distance_fade_enabled = true
					light.distance_fade_begin = 24.0
					light.distance_fade_length = 8.0
					light.position = Vector3(wpos.x, 3.0, wpos.z)
					maze_root.add_child(light)
					torch_count += 1

	var wall_mm := MultiMesh.new()
	wall_mm.transform_format = MultiMesh.TRANSFORM_3D
	wall_mm.mesh = HellMaterials.get_cached_box_mesh(Vector3(CELL_SIZE, WALL_HEIGHT, CELL_SIZE))
	wall_mm.instance_count = wall_positions.size()
	for i in range(wall_positions.size()):
		wall_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, wall_positions[i]))
	var wall_mmi := MultiMeshInstance3D.new()
	wall_mmi.name = "WallMultiMesh"
	wall_mmi.multimesh = wall_mm
	wall_mmi.material_override = HellMaterials.create_flame_wall_material(set_number)
	maze_root.add_child(wall_mmi)

	# Greedy-merged wall BoxShape3D colliders under ONE StaticBody3D.
	var wall_body := StaticBody3D.new()
	wall_body.name = "MergedWallColliders"
	var rects := merge_wall_rects(grid, width, height)
	merged_wall_collider_count = rects.size()
	for r in rects:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(float(r.size.x) * CELL_SIZE, WALL_HEIGHT, float(r.size.y) * CELL_SIZE)
		col.shape = shape
		col.position = Vector3(
			(float(r.position.x) + float(r.size.x) * 0.5) * CELL_SIZE,
			WALL_HEIGHT * 0.5,
			(float(r.position.y) + float(r.size.y) * 0.5) * CELL_SIZE
		)
		wall_body.add_child(col)
	maze_root.add_child(wall_body)

	# Set 3 vertical ascent dais and glowing magma hazard strips.
	if set_number == 3:
		var dais := MeshInstance3D.new()
		dais.name = "AscentDais"
		dais.mesh = HellMaterials.get_cached_box_mesh(Vector3(CELL_SIZE * 2.5, 0.35, CELL_SIZE * 2.5))
		dais.material_override = HellMaterials.create_emissive_material(Color(0.22, 0.14, 0.18), Color(1.0, 0.48, 0.16), 0.9)
		dais.position = cell_to_world(maze_data["boss_cell"]) + Vector3(0.0, 0.15, 0.0)
		maze_root.add_child(dais)
		var hazard_pos := cell_to_world(maze_data["checkpoint"]) + Vector3(CELL_SIZE * 0.3, 0.02, 0.0)
		lava_hazards.append(hazard_pos)
		var lava_strip := MeshInstance3D.new()
		lava_strip.name = "LavaHazard"
		lava_strip.mesh = HellMaterials.get_cached_box_mesh(Vector3(1.8, 0.06, 1.8))
		lava_strip.material_override = HellMaterials.create_emissive_material(Color(1.0, 0.25, 0.02), Color(1.0, 0.45, 0.05), 2.6)
		lava_strip.position = hazard_pos
		maze_root.add_child(lava_strip)

	var embers := HellMaterials.create_particle_emitter(Color(1.0, 0.45, 0.1), 24, false)
	embers.name = "HellEmbers"
	embers.position = cell_to_world(maze_data["boss_cell"]) + Vector3(0.0, 0.4, 0.0)
	maze_root.add_child(embers)


func _spawn_player() -> void:
	projectile_pool = ProjectilePool.new()
	projectile_pool.initialize(self, 20)

	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	player.setup_controller(gm_ref, audio_ref)
	player.attach_projectile_pool(projectile_pool)
	player.set_mouse_captured(true)
	player.position = cell_to_world(maze_data["spawn"]) + Vector3(0.0, 0.1, 0.0)
	player.interact_requested.connect(interact_nearby)
	player.damaged.connect(_on_player_damaged)
	player.died.connect(_on_player_died)
	player.weapon_changed.connect(_on_weapon_changed)


func _spawn_enemies_and_boss() -> void:
	var roster: Array = level_spec.get("enemy_types", ["ghost"])
	var enemy_cells: Array = maze_data.get("enemy_cells", [])
	var rng := RandomNumberGenerator.new()
	rng.seed = set_number * 313 + level_number * 997

	for i in range(enemy_cells.size()):
		var type_name := str(roster[i % roster.size()])
		var actor := EnemyActor.new()
		add_child(actor)
		actor.setup_enemy(type_name, rng)
		actor.position = cell_to_world(enemy_cells[i])
		actor.enemy_defeated.connect(_on_enemy_defeated)
		enemies.append(actor)
		live_targets.append(actor)

	boss_actor = EnemyActor.new()
	add_child(boss_actor)
	boss_actor.setup_boss(level_spec.get("boss", {}), set_number, level_number)
	boss_actor.position = cell_to_world(maze_data["boss_cell"])
	boss_actor.boss_defeated.connect(_on_boss_defeated)
	boss_actor.boss_phase_changed.connect(_on_boss_phase_changed)
	live_targets.append(boss_actor)


func _spawn_zagreus() -> void:
	zagreus = ZagreusCat.new()
	add_child(zagreus)
	zagreus.setup_cat(maze_data, set_number, level_number, CELL_SIZE, WALL_HEIGHT)


func _spawn_landmarks() -> void:
	checkpoint_pos = cell_to_world(maze_data["checkpoint"])
	_spawn_beacon("CheckpointBeacon", checkpoint_pos, Color(0.25, 0.78, 1.0))

	var shrine_cell: Vector2i = maze_data.get("shrine", Vector2i(-1, -1))
	has_shrine = shrine_cell.x >= 0
	if has_shrine:
		shrine_pos = cell_to_world(shrine_cell)
		_spawn_beacon("ShrineBeacon", shrine_pos, Color(1.0, 0.82, 0.22))

	exit_pos = cell_to_world(maze_data["exit_cell"])
	_spawn_beacon("ExitPortal", exit_pos, Color(0.85, 0.12, 0.92))

	# Carved obsidian lore plaques for environmental storytelling.
	var clues: Array = level_spec.get("clues", [])
	var clue_cells: Array = maze_data.get("clue_cells", [])
	for i in range(mini(clues.size(), clue_cells.size())):
		var pos := cell_to_world(clue_cells[i])
		var plaque := MeshInstance3D.new()
		plaque.name = "CluePlaque_%d" % i
		plaque.mesh = HellMaterials.get_cached_box_mesh(Vector3(0.9, 1.2, 0.16))
		plaque.material_override = HellMaterials.create_emissive_material(Color(0.28, 0.18, 0.12), Color(0.98, 0.82, 0.38), 1.6)
		plaque.visibility_range_end = 30.0
		plaque.position = pos + Vector3(0.0, 0.85, 0.0)
		add_child(plaque)
		clue_markers.append({"pos": pos, "text": str(clues[i]), "collected": false, "node": plaque})

	var pickup_cells: Array = maze_data.get("pickup_cells", [])
	for i in range(pickup_cells.size()):
		var pos := cell_to_world(pickup_cells[i])
		# Set 1 starts with only ghost limbs, so most pickups are health
		# draughts; later sets rotate health / ammo / armor evenly.
		var kind: String = ("health" if i % 3 != 2 else "ammo") if set_number == 1 else ["health", "ammo", "armor"][i % 3]
		if kind == "health":
			var node := _spawn_beacon("HealthPickup_%d" % i, pos, Color(1.0, 0.90, 0.20))
			pickup_markers.append({
				"pos": pos,
				"pickup": Pickup.new(Pickup.Type.HEALTH, 25.0),
				"collected": false,
				"node": node,
			})
		elif kind == "armor":
			var node := _spawn_beacon("ArmorPickup_%d" % i, pos, Color(0.30, 0.55, 1.0))
			pickup_markers.append({
				"pos": pos,
				"pickup": Pickup.new(Pickup.Type.ARMOR, 20.0),
				"collected": false,
				"node": node,
			})
		else:
			var ammo_t := i % Ammo.Type.values().size()
			var node := _spawn_beacon("AmmoPickup_%d" % i, pos, Color(0.35, 0.92, 0.35))
			pickup_markers.append({
				"pos": pos,
				"pickup": Pickup.new(Pickup.Type.AMMO, {"type": ammo_t, "amount": 12}),
				"collected": false,
				"node": node,
			})

	# Level 2 (Set 1) gets two extra Soul Draughts flanking the boss arena so
	# the player can top up right before the Warden fight.
	if set_number == 1 and level_number == 2:
		var boss_cell: Vector2i = maze_data["boss_cell"]
		for j in range(2):
			var offset := Vector2i(-2, 0) if j == 0 else Vector2i(0, -2)
			var arena_pos := cell_to_world(boss_cell + offset)
			var node := _spawn_beacon("HealthPickup_Arena_%d" % j, arena_pos, Color(1.0, 0.90, 0.20))
			pickup_markers.append({
				"pos": arena_pos,
				"pickup": Pickup.new(Pickup.Type.HEALTH, 25.0),
				"collected": false,
				"node": node,
			})


func _spawn_beacon(beacon_name: String, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = beacon_name
	mi.mesh = HellMaterials.get_cached_cylinder_mesh(0.28, 0.28, 1.1)
	mi.material_override = HellMaterials.create_emissive_material(color, color, 2.0, 0.85)
	mi.visibility_range_end = 34.0
	mi.position = pos + Vector3(0.0, 0.55, 0.0)
	add_child(mi)
	return mi


## Spawns a physical 3D world drop (under-tongue coin or boss relic pedestal).
func spawn_world_drop(kind: String, pos: Vector3, label: String, pickup: RefCounted = null) -> Dictionary:
	var mi := MeshInstance3D.new()
	mi.name = "WorldDrop_%s_%d" % [kind, world_drops.size()]
	var col := Color(1.0, 0.32, 0.12)
	if kind == "coin":
		col = Color(1.0, 0.84, 0.22)
		mi.mesh = HellMaterials.get_cached_cylinder_mesh(0.22, 0.22, 0.08)
	elif kind == "past_life_relic":
		col = Color(1.0, 0.88, 0.42)
		mi.mesh = HellMaterials.get_cached_sphere_mesh(0.34)
	else:
		mi.mesh = HellMaterials.get_cached_sphere_mesh(0.32)
	mi.material_override = HellMaterials.create_emissive_material(col, col, 2.8)
	mi.visibility_range_end = 30.0
	mi.position = pos + Vector3(0.0, 0.35, 0.0)
	add_child(mi)
	var drop := {
		"kind": kind,
		"pos": pos,
		"label": label,
		"pickup": pickup,
		"collected": false,
		"node": mi,
	}
	world_drops.append(drop)
	return drop


func collect_nearby_drops(ppos: Vector3) -> int:
	var count := 0
	for d in world_drops:
		if not bool(d["collected"]) and ppos.distance_squared_to(d["pos"]) <= 6.25:
			d["collected"] = true
			if d["node"] != null and is_instance_valid(d["node"]):
				d["node"].visible = false
			if d["pickup"] != null:
				d["pickup"].apply_to(gm_ref)
			count += 1
	if count > 0:
		_hud_dirty = true
	return count


func collect_nearby_pickups(ppos: Vector3, max_dist_sq: float = 6.25, delta: float = 0.016) -> int:
	var count := 0
	var total_gained := 0.0
	var total_armor_gained := 0.0
	for pm in pickup_markers:
		if bool(pm["collected"]):
			continue
		var pickup: RefCounted = pm["pickup"]
		var is_health: bool = pickup != null and int(pickup.type) == Pickup.Type.HEALTH
		var is_armor: bool = pickup != null and int(pickup.type) == Pickup.Type.ARMOR
		if is_health and _health_is_full():
			continue  # Leave the draught in place until health is actually missing.
		if is_armor and _armor_is_full():
			continue  # Leave the plate in place until armor is actually missing.
		var dist_sq := ppos.distance_squared_to(pm["pos"])
		if dist_sq > max_dist_sq:
			# Pickup magnetism: nearby items drift toward the player so a
			# near-miss pass still scoops them up (walk-over, reinforced).
			if dist_sq <= 16.0:
				var to_player: Vector3 = ppos - pm["pos"]
				to_player.y = 0.0
				var dist: float = to_player.length()
				if dist > 0.05:
					var new_pos: Vector3 = pm["pos"] + to_player.normalized() * minf(3.5 * maxf(0.0, delta), dist)
					pm["pos"] = new_pos
					if pm["node"] != null and is_instance_valid(pm["node"]) and pm["node"] is Node3D:
						(pm["node"] as Node3D).global_position = new_pos + Vector3(0.0, 0.55, 0.0)
			continue
		var hp_before := _current_health()
		var armor_before := _current_armor()
		pm["collected"] = true
		if pm["node"] != null and is_instance_valid(pm["node"]):
			pm["node"].visible = false
		if pickup != null:
			pickup.apply_to(gm_ref)
		if is_health:
			total_gained += maxf(0.0, _current_health() - hp_before)
			if audio_ref != null and audio_ref.has_method("play_named_sfx"):
				audio_ref.play_named_sfx("heal_pickup")
		elif is_armor:
			total_armor_gained += maxf(0.0, _current_armor() - armor_before)
			if audio_ref != null and audio_ref.has_method("play_named_sfx"):
				audio_ref.play_named_sfx("coin_pickup")
		elif audio_ref != null and audio_ref.has_method("play_named_sfx"):
			audio_ref.play_named_sfx("coin_pickup")
		count += 1
	if count > 0:
		_hud_dirty = true
		_refresh_hud()
	if total_armor_gained > 0.0 and total_gained <= 0.0 and hud != null:
		hud.show_banner("Armor restored: +%d" % int(round(total_armor_gained)), 2.5)
	if total_gained > 0.0:
		_show_heal_feedback(total_gained, true)
	return count


func _current_health() -> float:
	if gm_ref != null and "vitals" in gm_ref and gm_ref.vitals != null:
		return float(gm_ref.vitals.health)
	return 0.0


func _health_is_full() -> bool:
	if gm_ref != null and "vitals" in gm_ref and gm_ref.vitals != null:
		return float(gm_ref.vitals.health) >= float(gm_ref.vitals.max_health) - 0.001
	return false


func _current_armor() -> float:
	if gm_ref != null and "vitals" in gm_ref and gm_ref.vitals != null:
		return float(gm_ref.vitals.armor)
	return 0.0


func _armor_is_full() -> bool:
	if gm_ref != null and "vitals" in gm_ref and gm_ref.vitals != null:
		return float(gm_ref.vitals.armor) >= float(gm_ref.vitals.max_armor) - 0.001
	return false


## Surfaces a health gain through the HUD heal flash, floating "+HP" label,
## and (for pickups) a banner, so walking over a health item is obvious.
func _show_heal_feedback(gained: float, announce: bool = false) -> void:
	if gained <= 0.0 or hud == null:
		return
	if hud.has_method("trigger_heal_feedback"):
		hud.trigger_heal_feedback(gained)
	if announce:
		hud.show_banner("Health restored: +%d HP" % int(round(gained)), 2.5)


func check_lava_hazard(ppos: Vector3, delta: float) -> bool:
	if lava_hazards.is_empty() or player == null:
		return false
	_lava_tick_timer = maxf(0.0, _lava_tick_timer - maxf(0.0, delta))
	if _lava_tick_timer > 0.0:
		return false
	for hz in lava_hazards:
		if ppos.distance_squared_to(hz) <= 1.6:
			_lava_tick_timer = 0.75
			var fire_resist := 0.0
			if gm_ref != null and "relics" in gm_ref and gm_ref.relics != null:
				fire_resist = clampf(float(gm_ref.relics.fire_resistance()), 0.0, 0.9)
			player.apply_incoming_damage(6.0 * (1.0 - fire_resist))
			return true
	return false


func _setup_hud() -> void:
	hud = HudOverlay.new()
	hud.name = "HudOverlay"
	add_child(hud)
	hud.setup_hud(gm_ref, audio_ref)
	hud.resume_requested.connect(_on_resume_requested)
	hud.retry_requested.connect(_on_retry_requested)
	hud.main_menu_requested.connect(_on_main_menu_requested)
	hud.upgrade_purchased.connect(_on_upgrade_purchased)
	hud.save_requested.connect(_on_save_requested)
	hud.screenshot_requested.connect(_on_screenshot_requested)
	hud.set_minimap_data(maze_data["grid"], maze_data["spawn"], maze_data["boss_cell"], maze_data["exit_cell"], maze_data["checkpoint"])
	_last_player_cell = maze_data["spawn"]
	_refresh_hud()


func all_targets() -> Array:
	return live_targets


## Pushes overlapping live enemies apart so packs never stack on one cell.
## Returns how many overlapping pairs were separated this call.
func separate_enemies(min_dist_sq: float = 1.44) -> int:
	var moved := 0
	var alive_nodes: Array = []
	for e in enemies:
		if e != null and is_instance_valid(e) and e.is_alive():
			alive_nodes.append(e)
	var min_dist := sqrt(maxf(min_dist_sq, 0.0))
	for i in range(alive_nodes.size()):
		for j in range(i + 1, alive_nodes.size()):
			var a: Node3D = alive_nodes[i]
			var b: Node3D = alive_nodes[j]
			var delta := b.global_position - a.global_position
			delta.y = 0.0
			var dist_sq := delta.length_squared()
			if dist_sq >= min_dist_sq:
				continue
			var dir := delta.normalized() if dist_sq > 0.0001 else Vector3.RIGHT
			var push := dir * ((min_dist - sqrt(dist_sq)) * 0.5)
			var new_a := a.global_position - push
			var new_b := b.global_position + push
			if not is_world_point_wall(new_a):
				a.global_position = new_a
			if not is_world_point_wall(new_b):
				b.global_position = new_b
			moved += 1
	return moved


## Collects the first uncollected lore clue within walk-over range.
## Called every physics frame so players only have to pass over a clue
## plaque, and from interact_nearby() as an immediate fallback.
func collect_nearby_clues(ppos: Vector3) -> int:
	for cm in clue_markers:
		if not bool(cm["collected"]) and ppos.distance_squared_to(cm["pos"]) <= 10.24:
			cm["collected"] = true
			if cm["node"] != null and is_instance_valid(cm["node"]):
				cm["node"].visible = false
			if gm_ref != null:
				gm_ref.add_clue(str(cm["text"]))
			if telemetry != null:
				telemetry.record_clue()
			if audio_ref != null and audio_ref.has_method("play_named_sfx"):
				audio_ref.play_named_sfx("clue_found")
			if hud != null:
				hud.show_banner("Clue Discovered: " + str(cm["text"]), 5.0)
			_hud_dirty = true
			return 1
	return 0


## Triggers the checkpoint autosave the first time the player passes over it.
func check_checkpoint(ppos: Vector3) -> bool:
	if checkpoint_triggered or ppos.distance_squared_to(checkpoint_pos) > 10.24:
		return false
	checkpoint_triggered = true
	if gm_ref != null and gm_ref.has_method("save_to_slot"):
		gm_ref.save_to_slot(0)
	if hud != null:
		hud.show_banner("Checkpoint reached — progress autosaved.")
	return true


## Handles player interaction with clues, pickups, drops, checkpoints, shrine, toll, and exit.
## Health/ammo pickups, drops, clues, and checkpoints also trigger automatically
## on walk-over each physics frame; only the shrine (and a locked exit) needs `E`.
func interact_nearby() -> String:
	if player == null:
		return ""
	var ppos: Vector3 = player.position

	if collect_nearby_drops(ppos) > 0:
		return "drop"

	if collect_nearby_clues(ppos) > 0:
		return "clue"

	if collect_nearby_pickups(ppos, 9.0) > 0:
		return "pickup"

	if check_checkpoint(ppos):
		return "checkpoint"

	if has_shrine and ppos.distance_squared_to(shrine_pos) <= 11.56:
		if player.has_method("set_mouse_captured"):
			player.set_mouse_captured(false)
		if hud != null:
			hud.toggle_shrine(true)
		return "shrine"

	if ppos.distance_squared_to(exit_pos) <= 12.25:
		return try_exit_level()

	return ""


func try_exit_level(show_blocked_banner: bool = true) -> String:
	if not exit_unlocked:
		if show_blocked_banner and hud != null:
			hud.show_banner("Defeat the maze boss to unseal the exit.")
		return "locked"
	var next_scene := LevelTransition.next_path(set_number, level_number)
	if _level_exited:
		return "victory" if next_scene == "" else next_scene
	var toll := int(level_spec.get("toll_cost", 0))
	if toll > 0 and gm_ref != null and not gm_ref.has_paid_toll(set_number, level_number):
		if not gm_ref.pay_passage_toll(set_number, level_number, toll):
			if show_blocked_banner and hud != null:
				hud.show_banner("Passage toll requires %d coins." % toll)
			return "toll_required"

	_level_exited = true
	if telemetry != null:
		telemetry.complete_level(_level_elapsed)
	if gm_ref != null:
		gm_ref.advance_level()
	level_completed.emit(next_scene)
	if next_scene == "":
		if player != null and player.has_method("set_mouse_captured"):
			player.set_mouse_captured(false)
		if audio_ref != null and audio_ref.has_method("play_named_sfx"):
			audio_ref.play_named_sfx("victory")
		if hud != null:
			hud.show_victory_screen(str(level_spec.get("memory_fragment", "")))
		return "victory"
	if scene_ref != null and scene_ref.has_method("go_to"):
		scene_ref.go_to(next_scene)
	return next_scene


func _on_weapon_changed(_wid: String) -> void:
	_hud_dirty = true


func _is_melee_weapon(weapon_id: String) -> bool:
	return weapon_id in ["left_punch", "right_punch", "kick", "gladius"]


func _on_enemy_defeated(actor: Node, coin_value: int) -> void:
	live_targets.erase(actor)
	var awarded_coins := coin_value
	if gm_ref != null and "relics" in gm_ref and gm_ref.relics != null:
		awarded_coins = int(ceil(float(coin_value) * float(gm_ref.relics.coin_multiplier())))
		var armor_restore: float = float(gm_ref.relics.kill_armor_restore())
		if armor_restore > 0.0 and gm_ref.vitals != null:
			gm_ref.vitals.add_armor(armor_restore)
		var leech: float = float(gm_ref.relics.melee_life_leech())
		if leech > 0.0 and gm_ref.vitals != null:
			var used_wid := ""
			if player != null and "last_weapon_id" in player:
				used_wid = str(player.last_weapon_id)
			elif player != null and player.arsenal != null:
				used_wid = str(player.arsenal.current_id)
			if _is_melee_weapon(used_wid):
				var hp_before_leech := _current_health()
				gm_ref.vitals.heal(leech)
				_show_heal_feedback(maxf(0.0, _current_health() - hp_before_leech))
	if actor is Node3D:
		spawn_world_drop("coin", (actor as Node3D).position, "%d coin(s)" % awarded_coins)
	if telemetry != null:
		telemetry.record_kill(awarded_coins)
	if audio_ref != null and audio_ref.has_method("play_named_sfx"):
		audio_ref.play_named_sfx("enemy_death")
		audio_ref.play_named_sfx("coin_pickup")
	if hud != null:
		hud.show_banner("Soul vanquished! Recovered %d coin(s) from under its tongue." % awarded_coins, 2.5)
	_hud_dirty = true
	_refresh_hud()


func _on_boss_phase_changed(_actor: Node, _phase: int) -> void:
	if audio_ref != null and audio_ref.has_method("play_named_sfx"):
		audio_ref.play_named_sfx("boss_roar")
	if hud != null:
		hud.show_banner("The Warden enters Phase II — Hellfire intensifies!", 3.0)
	_hud_dirty = true


func _on_boss_defeated(actor: Node, reward: Dictionary) -> void:
	live_targets.erase(actor)
	exit_unlocked = true
	var is_past_life := int(reward.get("reward_relic", -1)) >= 0
	if actor is Node3D:
		var drop_kind := "past_life_relic" if is_past_life else "relic"
		spawn_world_drop(drop_kind, (actor as Node3D).position, str(reward.get("reward_label", "Relic")))
	if telemetry != null:
		telemetry.record_boss_defeat(
			str(reward.get("boss_name", "Warden")),
			str(reward.get("reward_label", "")),
			is_past_life
		)
	# Killing the boss fully restores health (to the new, higher cap), with the
	# same obvious heal flash / "+HP" feedback as a health pickup.
	var hp_before_full_heal := _current_health()
	var full_heal_gained := 0.0
	if gm_ref != null and gm_ref.vitals != null:
		gm_ref.vitals.health = gm_ref.vitals.max_health
		full_heal_gained = maxf(0.0, _current_health() - hp_before_full_heal)
	_show_heal_feedback(full_heal_gained)
	if player != null and player.has_method("refresh_view_model"):
		player.refresh_view_model()
	if audio_ref != null and audio_ref.has_method("play_named_sfx"):
		audio_ref.play_named_sfx("part_reclaim")
		audio_ref.set_intensity(audio_ref.Intensity.CALM)
	if hud != null:
		var b_name := str(reward.get("boss_name", "Warden"))
		var defeat_line := str(reward.get("defeat_line", ""))
		if defeat_line != "":
			hud.show_boss_dialogue(b_name, defeat_line, 5.0)
		var relic_clue := str(reward.get("relic_clue", ""))
		var mem := str(reward.get("memory_fragment", ""))
		var vision_text := mem
		if relic_clue != "" and mem != "":
			vision_text = "%s\n%s" % [relic_clue, mem]
		elif relic_clue != "":
			vision_text = relic_clue
		if vision_text != "":
			hud.show_vision_flashback(vision_text, 6.0)
		var msg := ""
		if is_past_life:
			msg = "Past-Life Relic Recovered: %s! %s" % [str(reward.get("reward_label", "")), relic_clue if relic_clue != "" else mem]
		else:
			msg = "Reclaimed: %s! %s" % [str(reward.get("reward_label", "")), mem]
		if full_heal_gained > 0.0:
			msg += " Fully healed (+%d HP)!" % int(round(full_heal_gained))
		hud.show_banner(msg, 7.0)
		if str(reward.get("reward_type", "")) == "victory":
			if player != null and player.has_method("set_mouse_captured"):
				player.set_mouse_captured(false)
			hud.show_victory_screen(mem)
	_hud_dirty = true
	_refresh_hud()
	try_exit_level(false)


func _on_player_damaged(info: Dictionary) -> void:
	if telemetry != null:
		telemetry.record_damage(float(info.get("taken", 0.0)))
	if hud != null:
		hud.trigger_damage_flash(0.75)
	_hud_dirty = true
	_refresh_hud()


func _on_player_died() -> void:
	if telemetry != null:
		telemetry.record_death()
	if player != null and player.has_method("set_mouse_captured"):
		player.set_mouse_captured(false)
	if hud != null:
		hud.show_death_screen()


func _on_resume_requested() -> void:
	if gm_ref != null and gm_ref.game_state != null:
		gm_ref.game_state.transition(GameState.State.PLAYING)
	if player != null and player.has_method("set_mouse_captured"):
		player.set_mouse_captured(true)


func _on_retry_requested() -> void:
	if gm_ref != null and gm_ref.vitals != null:
		gm_ref.vitals.reset()
		gm_ref.sync_vitals_with_progression()
	build_level(set_number, level_number, gm_ref, audio_ref, scene_ref)


func _on_main_menu_requested() -> void:
	if player != null and player.has_method("set_mouse_captured"):
		player.set_mouse_captured(false)
	if gm_ref != null and gm_ref.game_state != null:
		gm_ref.game_state.transition(GameState.State.MENU)
	if scene_ref != null and scene_ref.has_method("go_to"):
		scene_ref.go_to("res://scenes/main_menu.tscn")


func _on_upgrade_purchased(upgrade_id: String) -> void:
	var hp_before_upgrade := _current_health()
	if gm_ref != null and gm_ref.purchase_upgrade(upgrade_id):
		if telemetry != null:
			telemetry.record_upgrade(upgrade_id)
		if audio_ref != null and audio_ref.has_method("play_named_sfx"):
			audio_ref.play_named_sfx("heal_pickup" if upgrade_id == "heal_pack" else "coin_pickup")
		_show_heal_feedback(maxf(0.0, _current_health() - hp_before_upgrade))
		if hud != null:
			hud.show_banner("Shrine blessing granted!", 2.5)
	elif hud != null:
		hud.show_banner("Not enough coins for that blessing.", 2.5)
	_hud_dirty = true
	_refresh_hud()


func _on_save_requested(slot: int) -> void:
	if gm_ref != null and gm_ref.has_method("save_to_slot"):
		gm_ref.save_to_slot(slot)


func take_screenshot(dir_path: String = ScreenshotCapture.DEFAULT_DIR, prefix: String = "") -> Dictionary:
	var chosen_prefix := prefix if prefix.strip_edges() != "" else "set%d_level%d" % [set_number, level_number]
	var res: Dictionary = ScreenshotCapture.capture_viewport(get_viewport(), dir_path, chosen_prefix)
	if telemetry != null:
		telemetry.record_screenshot()
	if audio_ref != null and audio_ref.has_method("play_named_sfx"):
		audio_ref.play_named_sfx("ui_click")
	if hud != null:
		if bool(res.get("ok", false)):
			hud.show_banner("Screenshot saved: %s" % str(res.get("filename", "")), 3.0)
		else:
			hud.show_banner("Screenshot capture unavailable in headless mode.", 2.5)
	return res


func _on_screenshot_requested() -> void:
	take_screenshot()


## Shared pause path for the Esc key and window focus loss.
func _pause_game() -> void:
	if gm_ref != null and gm_ref.game_state != null and gm_ref.game_state.is_playing():
		gm_ref.game_state.transition(GameState.State.PAUSED)
	if player != null and player.has_method("set_mouse_captured"):
		player.set_mouse_captured(false)
	if hud != null:
		hud.toggle_pause(true)


## Losing window focus (tab switch, alt-tab) during play opens pause,
## instead of leaving the game running unfocused in the background.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and player != null and gm_ref != null and gm_ref.game_state != null and gm_ref.game_state.is_playing():
		_pause_game()


func _refresh_hud() -> void:
	if hud == null:
		return
	var weapon_str := "Weapon: Left Punch"
	if player != null and player.arsenal != null:
		var w = player.arsenal.current_weapon()
		weapon_str = "Weapon: %s" % w.name
		if w.mag_size > 0 and gm_ref != null:
			weapon_str += " [%d/%d]" % [w.mag_ammo, gm_ref.ammo.get_count(w.ammo_type)]
		elif player.arsenal.current_id == "magic_spear" and gm_ref != null:
			weapon_str += " (READY)" if gm_ref.magic_spear.can_use() else " (CD: %.1fs)" % gm_ref.magic_spear.timer
	var b_name: String = str(boss_actor.display_label()) if (boss_actor != null and boss_actor.is_alive()) else ""
	var b_hp: float = float(boss_actor.current_health()) if (boss_actor != null and boss_actor.is_alive()) else 0.0
	var b_max: float = float(boss_actor.max_health_value()) if (boss_actor != null and boss_actor.is_alive()) else 0.0
	hud.update_hud(set_number, level_number, weapon_str, b_name, b_hp, b_max)
	if player != null and not maze_data.is_empty():
		var cur_cell := world_to_cell(player.position)
		if cur_cell != _last_player_cell:
			_last_player_cell = cur_cell
			hud.set_minimap_data(maze_data["grid"], cur_cell, maze_data["boss_cell"], maze_data["exit_cell"], maze_data["checkpoint"])
	_hud_dirty = false


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if Input.is_action_just_pressed("pause"):
		if gm_ref != null and gm_ref.game_state != null:
			if gm_ref.game_state.is_playing():
				_pause_game()
			elif gm_ref.game_state.state == GameState.State.PAUSED:
				gm_ref.game_state.transition(GameState.State.PLAYING)
				player.set_mouse_captured(true)
				if hud != null:
					hud.hide_all_modals()
	if Input.is_action_just_pressed("codex") and hud != null:
		var show_codex: bool = not bool(hud.codex_panel.visible)
		hud.toggle_codex(show_codex)
		player.set_mouse_captured(not show_codex)
	if InputMap.has_action("screenshot") and Input.is_action_just_pressed("screenshot"):
		take_screenshot()

	if gm_ref != null and gm_ref.game_state != null and not gm_ref.game_state.is_playing():
		return
	_level_elapsed += maxf(0.0, delta)

	var wall_fn := Callable(self, "is_world_point_wall")
	if Input.is_action_just_pressed("attack"):
		var atk_res: Dictionary = player.perform_attack(live_targets, "", wall_fn)
		if int(atk_res.get("hits", 0)) > 0 and hud != null and hud.has_method("trigger_hitmarker"):
			hud.trigger_hitmarker()
		_hud_dirty = true
	elif Input.is_action_just_pressed("alt_attack"):
		var kick_res: Dictionary = player.perform_attack(live_targets, "kick", wall_fn)
		if int(kick_res.get("hits", 0)) > 0 and hud != null and hud.has_method("trigger_hitmarker"):
			hud.trigger_hitmarker()
		_hud_dirty = true
	elif InputMap.has_action("left_ability") and Input.is_action_just_pressed("left_ability"):
		var left_res: Dictionary = player.perform_left_hand_attack(live_targets, wall_fn)
		if int(left_res.get("hits", 0)) > 0 and hud != null and hud.has_method("trigger_hitmarker"):
			hud.trigger_hitmarker()
		_hud_dirty = true

	if projectile_pool != null and projectile_pool.active_count() > 0:
		if projectile_pool.step_all(delta, live_targets, gm_ref, wall_fn) > 0:
			_hud_dirty = true

	var ppos: Vector3 = player.position
	collect_nearby_drops(ppos)
	collect_nearby_pickups(ppos)
	collect_nearby_clues(ppos)
	check_checkpoint(ppos)
	check_lava_hazard(ppos, delta)
	if zagreus != null and is_instance_valid(zagreus):
		zagreus.step_cat(delta, ppos, audio_ref)

	# Periodic spatial whisper cue in Hell corridors.
	_whisper_timer -= delta
	if _whisper_timer <= 0.0:
		_whisper_timer = 14.0
		if audio_ref != null and audio_ref.has_method("play_whisper"):
			audio_ref.play_whisper(ppos + Vector3(3.0, 1.5, -3.0))

	var active_combat := false
	for e in enemies:
		if e != null and is_instance_valid(e) and e.is_alive():
			var e_dist_sq: float = ppos.distance_squared_to(e.position)
			var los := false
			if e_dist_sq <= 676.0:
				los = player.has_line_of_sight(ppos + Vector3(0.0, 1.2, 0.0), e.position + Vector3(0.0, 1.2, 0.0), wall_fn)
			var intent: String = e.step_actor(ppos, delta, player, maze_data, CELL_SIZE, los)
			if intent == "chase" or intent == "attack":
				active_combat = true
	separate_enemies()

	if boss_actor != null and is_instance_valid(boss_actor) and boss_actor.is_alive():
		var b_dist_sq: float = ppos.distance_squared_to(boss_actor.position)
		if b_dist_sq <= 256.0:
			if not boss_engaged:
				boss_engaged = true
				_hud_dirty = true
				if audio_ref != null and audio_ref.has_method("set_intensity"):
					audio_ref.set_intensity(audio_ref.Intensity.BOSS)
				if hud != null and boss_actor.boss_model != null:
					hud.show_boss_dialogue(boss_actor.boss_model.boss_name, boss_actor.boss_model.intro_line, 4.5)
					hud.show_banner(boss_actor.boss_model.intro_line, 4.5)
			var b_los: bool = player.has_line_of_sight(ppos + Vector3(0.0, 1.2, 0.0), boss_actor.position + Vector3(0.0, 1.4, 0.0), wall_fn)
			boss_actor.step_actor(ppos, delta, player, maze_data, CELL_SIZE, b_los)
	elif active_combat and audio_ref != null and audio_ref.has_method("set_intensity"):
		audio_ref.set_intensity(audio_ref.Intensity.COMBAT)

	var cur_cell := world_to_cell(ppos)
	if cur_cell != _last_player_cell:
		_last_player_cell = cur_cell
		if hud != null and not maze_data.is_empty():
			hud.set_minimap_data(maze_data["grid"], cur_cell, maze_data["boss_cell"], maze_data["exit_cell"], maze_data["checkpoint"])
	if _hud_dirty:
		_refresh_hud()
