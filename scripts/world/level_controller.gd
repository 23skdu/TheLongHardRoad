extends Node3D

## Master 3D level controller shared across all 18 levels (3 sets of 6).
## Builds the Hell maze geometry (living flame walls, skull motifs, bone pillars,
## cracked obsidian floor, atmosphere & ember particles), spawns the player,
## Set 1 ghosts / Set 2-3 demons, clues, pickups, checkpoint (autosave),
## Upgrade Shrine, Set 3 Toll Gate, Boss Arena & Boss, Exit Portal, and HUD.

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
const HudOverlay := preload("res://scripts/presentation/hud_overlay.gd")

signal level_completed(next_scene_path: String)

const CELL_SIZE: float = 4.0
const WALL_HEIGHT: float = 3.8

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
var enemies: Array = []
var clue_markers: Array[Dictionary] = []
var pickup_markers: Array[Dictionary] = []
var checkpoint_pos: Vector3 = Vector3.ZERO
var checkpoint_triggered: bool = false
var shrine_pos: Vector3 = Vector3.ZERO
var has_shrine: bool = false
var exit_pos: Vector3 = Vector3.ZERO
var exit_unlocked: bool = false
var hud: Node = null
var boss_engaged: bool = false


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

	level_spec = CampaignData.get_level_spec(set_number, level_number)
	maze_data = MazeGenerator.generate(set_number, level_number)
	var validation := LevelValidator.validate_maze(maze_data)
	if not bool(validation.get("valid", false)):
		return false

	_clear_dynamic_children()
	enemies.clear()
	clue_markers.clear()
	pickup_markers.clear()
	checkpoint_triggered = false
	exit_unlocked = false
	boss_engaged = false

	if gm_ref != null:
		gm_ref.set_level_position(set_number, level_number)
		if gm_ref.game_state != null:
			gm_ref.game_state.state = GameState.State.PLAYING

	_build_environment_and_maze()
	_spawn_player()
	_spawn_enemies_and_boss()
	_spawn_landmarks()
	_setup_hud()

	if audio_ref != null and audio_ref.has_method("play_set_music"):
		audio_ref.play_set_music(set_number, audio_ref.Intensity.CALM)
		audio_ref.start_ambient_sfx("flame_ambience")
	return true


func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3((float(cell.x) + 0.5) * CELL_SIZE, 0.0, (float(cell.y) + 0.5) * CELL_SIZE)


func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(pos.x / CELL_SIZE)), int(floor(pos.z / CELL_SIZE)))


func _clear_dynamic_children() -> void:
	for child in get_children():
		if child.name == "Floor":
			continue
		remove_child(child)
		child.free()
	player = null
	boss_actor = null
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
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(float(width) * CELL_SIZE, 0.5, float(height) * CELL_SIZE)
	floor_mesh.mesh = floor_box
	floor_mesh.material_override = HellMaterials.create_obsidian_floor_material(set_number)
	floor_body.add_child(floor_mesh)
	var floor_col := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = floor_box.size
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	floor_body.position = Vector3(float(width) * CELL_SIZE * 0.5, -0.25, float(height) * CELL_SIZE * 0.5)
	maze_root.add_child(floor_body)

	# Flame & skull-carved walls + bone pillars bordering the Boss Arena.
	var wall_mat := HellMaterials.create_flame_wall_material(set_number)
	var bone_mat := HellMaterials.create_bone_pillar_material()
	var wall_box := BoxMesh.new()
	wall_box.size = Vector3(CELL_SIZE, WALL_HEIGHT, CELL_SIZE)
	var wall_shape := BoxShape3D.new()
	wall_shape.size = wall_box.size
	var pillar_mesh_res := CylinderMesh.new()
	pillar_mesh_res.top_radius = 0.42
	pillar_mesh_res.bottom_radius = 0.50
	pillar_mesh_res.height = WALL_HEIGHT

	var torch_count := 0
	for y in range(height):
		for x in range(width):
			var c := int(grid[y][x])
			var wpos := cell_to_world(Vector2i(x, y))
			if c == MazeGenerator.CELL_WALL:
				var wb := StaticBody3D.new()
				wb.position = Vector3(wpos.x, WALL_HEIGHT * 0.5, wpos.z)
				var mi := MeshInstance3D.new()
				mi.mesh = wall_box
				mi.material_override = wall_mat
				wb.add_child(mi)
				var col := CollisionShape3D.new()
				col.shape = wall_shape
				wb.add_child(col)
				maze_root.add_child(wb)
			elif c == MazeGenerator.CELL_ARENA and (x == width - 4 or y == height - 4) and torch_count < 6:
				var pillar := MeshInstance3D.new()
				pillar.mesh = pillar_mesh_res
				pillar.material_override = bone_mat
				pillar.position = Vector3(wpos.x - 1.4, WALL_HEIGHT * 0.5, wpos.z - 1.4)
				maze_root.add_child(pillar)
				var light := OmniLight3D.new()
				light.light_color = Color(1.0, 0.36, 0.08)
				light.light_energy = 2.4
				light.omni_range = 10.0
				light.position = Vector3(wpos.x, 3.0, wpos.z)
				maze_root.add_child(light)
				torch_count += 1

	var embers := HellMaterials.create_particle_emitter(Color(1.0, 0.45, 0.1), 24, false)
	embers.name = "HellEmbers"
	embers.position = cell_to_world(maze_data["boss_cell"]) + Vector3(0.0, 0.4, 0.0)
	maze_root.add_child(embers)


func _spawn_player() -> void:
	player = PlayerController.new()
	player.name = "Player"
	add_child(player)
	player.setup_controller(gm_ref, audio_ref)
	player.position = cell_to_world(maze_data["spawn"]) + Vector3(0.0, 0.1, 0.0)
	player.interact_requested.connect(interact_nearby)
	player.damaged.connect(_on_player_damaged)
	player.died.connect(_on_player_died)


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

	boss_actor = EnemyActor.new()
	add_child(boss_actor)
	boss_actor.setup_boss(level_spec.get("boss", {}), set_number, level_number)
	boss_actor.position = cell_to_world(maze_data["boss_cell"])
	boss_actor.boss_defeated.connect(_on_boss_defeated)
	boss_actor.boss_phase_changed.connect(_on_boss_phase_changed)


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

	var clues: Array = level_spec.get("clues", [])
	var clue_cells: Array = maze_data.get("clue_cells", [])
	for i in range(mini(clues.size(), clue_cells.size())):
		var pos := cell_to_world(clue_cells[i])
		var node := _spawn_beacon("Clue_%d" % i, pos, Color(0.95, 0.88, 0.55))
		clue_markers.append({"pos": pos, "text": str(clues[i]), "collected": false, "node": node})

	var pickup_cells: Array = maze_data.get("pickup_cells", [])
	for i in range(pickup_cells.size()):
		var pos := cell_to_world(pickup_cells[i])
		var ammo_t := i % Ammo.Type.values().size()
		var node := _spawn_beacon("AmmoPickup_%d" % i, pos, Color(0.35, 0.92, 0.35))
		pickup_markers.append({
			"pos": pos,
			"pickup": Pickup.new(Pickup.Type.AMMO, {"type": ammo_t, "amount": 12}),
			"collected": false,
			"node": node,
		})


func _spawn_beacon(beacon_name: String, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = beacon_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.28
	mesh.bottom_radius = 0.28
	mesh.height = 1.1
	mesh.material = HellMaterials.create_emissive_material(color, color, 2.0, 0.85)
	mi.mesh = mesh
	mi.position = pos + Vector3(0.0, 0.55, 0.0)
	add_child(mi)
	return mi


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
	hud.set_minimap_data(maze_data["grid"], maze_data["spawn"], maze_data["boss_cell"])
	_refresh_hud()


func all_targets() -> Array:
	var targets: Array = []
	for e in enemies:
		if e != null and is_instance_valid(e) and e.is_alive():
			targets.append(e)
	if boss_actor != null and is_instance_valid(boss_actor) and boss_actor.is_alive():
		targets.append(boss_actor)
	return targets


## Handles player interaction with clues, pickups, checkpoints, shrine, toll, and exit.
func interact_nearby() -> String:
	if player == null:
		return ""
	var ppos: Vector3 = player.position

	for cm in clue_markers:
		if not bool(cm["collected"]) and ppos.distance_to(cm["pos"]) <= 3.2:
			cm["collected"] = true
			if cm["node"] != null and is_instance_valid(cm["node"]):
				cm["node"].visible = false
			if gm_ref != null:
				gm_ref.add_clue(str(cm["text"]))
			if audio_ref != null and audio_ref.has_method("play_named_sfx"):
				audio_ref.play_named_sfx("clue_found")
			if hud != null:
				hud.show_banner("Clue Discovered: " + str(cm["text"]), 5.0)
			return "clue"

	for pm in pickup_markers:
		if not bool(pm["collected"]) and ppos.distance_to(pm["pos"]) <= 3.0:
			pm["collected"] = true
			if pm["node"] != null and is_instance_valid(pm["node"]):
				pm["node"].visible = false
			pm["pickup"].apply_to(gm_ref)
			if audio_ref != null and audio_ref.has_method("play_named_sfx"):
				audio_ref.play_named_sfx("coin_pickup")
			_refresh_hud()
			return "pickup"

	if not checkpoint_triggered and ppos.distance_to(checkpoint_pos) <= 3.2:
		checkpoint_triggered = true
		if gm_ref != null and gm_ref.has_method("save_to_slot"):
			gm_ref.save_to_slot(0)
		if hud != null:
			hud.show_banner("Checkpoint reached — progress autosaved.")
		return "checkpoint"

	if has_shrine and ppos.distance_to(shrine_pos) <= 3.4:
		if hud != null:
			hud.toggle_shrine(true)
		return "shrine"

	if ppos.distance_to(exit_pos) <= 3.5:
		return try_exit_level()

	return ""


func try_exit_level() -> String:
	if not exit_unlocked:
		if hud != null:
			hud.show_banner("Defeat the maze boss to unseal the exit.")
		return "locked"
	var toll := int(level_spec.get("toll_cost", 0))
	if toll > 0 and gm_ref != null and not gm_ref.has_paid_toll(set_number, level_number):
		if not gm_ref.pay_passage_toll(set_number, level_number, toll):
			if hud != null:
				hud.show_banner("Passage toll requires %d coins." % toll)
			return "toll_required"

	var next_scene := LevelTransition.next_path(set_number, level_number)
	if gm_ref != null:
		gm_ref.advance_level()
	level_completed.emit(next_scene)
	if next_scene == "":
		if audio_ref != null and audio_ref.has_method("play_named_sfx"):
			audio_ref.play_named_sfx("victory")
		if hud != null:
			hud.show_victory_screen(str(level_spec.get("memory_fragment", "")))
		return "victory"
	if scene_ref != null and scene_ref.has_method("go_to"):
		scene_ref.go_to(next_scene)
	return next_scene


func _on_enemy_defeated(_actor: Node, coin_value: int) -> void:
	if audio_ref != null and audio_ref.has_method("play_named_sfx"):
		audio_ref.play_named_sfx("enemy_death")
		audio_ref.play_named_sfx("coin_pickup")
	if hud != null:
		hud.show_banner("Soul vanquished! Recovered %d coin(s) from under its tongue." % coin_value, 2.5)
	_refresh_hud()


func _on_boss_phase_changed(_actor: Node, _phase: int) -> void:
	if audio_ref != null and audio_ref.has_method("play_named_sfx"):
		audio_ref.play_named_sfx("boss_roar")
	if hud != null:
		hud.show_banner("The Warden enters Phase II — Hellfire intensifies!", 3.0)


func _on_boss_defeated(_actor: Node, reward: Dictionary) -> void:
	exit_unlocked = true
	if player != null and player.has_method("refresh_view_model"):
		player.refresh_view_model()
	if audio_ref != null and audio_ref.has_method("play_named_sfx"):
		audio_ref.play_named_sfx("part_reclaim")
		audio_ref.set_intensity(audio_ref.Intensity.CALM)
	if hud != null:
		var msg := "Reclaimed: %s! %s" % [str(reward.get("reward_label", "")), str(reward.get("memory_fragment", ""))]
		hud.show_banner(msg, 7.0)
		if str(reward.get("reward_type", "")) == "victory":
			hud.show_victory_screen(str(reward.get("memory_fragment", "")))
	_refresh_hud()


func _on_player_damaged(_info: Dictionary) -> void:
	if hud != null:
		hud.trigger_damage_flash(0.75)
	_refresh_hud()


func _on_player_died() -> void:
	if hud != null:
		hud.show_death_screen()


func _on_resume_requested() -> void:
	if gm_ref != null and gm_ref.game_state != null:
		gm_ref.game_state.transition(GameState.State.PLAYING)


func _on_retry_requested() -> void:
	if gm_ref != null and gm_ref.vitals != null:
		gm_ref.vitals.reset()
		gm_ref.sync_vitals_with_progression()
	build_level(set_number, level_number, gm_ref, audio_ref, scene_ref)


func _on_main_menu_requested() -> void:
	if gm_ref != null and gm_ref.game_state != null:
		gm_ref.game_state.transition(GameState.State.MENU)
	if scene_ref != null and scene_ref.has_method("go_to"):
		scene_ref.go_to("res://scenes/main_menu.tscn")


func _on_upgrade_purchased(upgrade_id: String) -> void:
	if gm_ref != null and gm_ref.purchase_upgrade(upgrade_id):
		if audio_ref != null and audio_ref.has_method("play_named_sfx"):
			audio_ref.play_named_sfx("coin_pickup")
		if hud != null:
			hud.show_banner("Shrine blessing granted!", 2.5)
	elif hud != null:
		hud.show_banner("Not enough coins for that blessing.", 2.5)
	_refresh_hud()


func _on_save_requested(slot: int) -> void:
	if gm_ref != null and gm_ref.has_method("save_to_slot"):
		gm_ref.save_to_slot(slot)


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
		hud.set_minimap_data(maze_data["grid"], world_to_cell(player.position), maze_data["boss_cell"])


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if Input.is_action_just_pressed("pause"):
		if gm_ref != null and gm_ref.game_state != null:
			if gm_ref.game_state.is_playing():
				gm_ref.game_state.transition(GameState.State.PAUSED)
				if hud != null:
					hud.toggle_pause(true)
			elif gm_ref.game_state.state == GameState.State.PAUSED:
				gm_ref.game_state.transition(GameState.State.PLAYING)
				if hud != null:
					hud.hide_all_modals()
	if Input.is_action_just_pressed("codex") and hud != null:
		hud.toggle_codex(not hud.codex_panel.visible)

	if gm_ref != null and gm_ref.game_state != null and not gm_ref.game_state.is_playing():
		return

	if Input.is_action_just_pressed("attack"):
		player.perform_attack(all_targets())
	elif Input.is_action_just_pressed("alt_attack"):
		player.perform_attack(all_targets(), "kick")

	var active_combat := false
	for e in enemies:
		if e != null and is_instance_valid(e) and e.is_alive():
			var intent: String = e.step_actor(player.position, delta, player)
			if intent == "chase" or intent == "attack":
				active_combat = true

	if boss_actor != null and is_instance_valid(boss_actor) and boss_actor.is_alive():
		var b_dist: float = player.position.distance_to(boss_actor.position)
		if b_dist <= 16.0:
			if not boss_engaged:
				boss_engaged = true
				if audio_ref != null and audio_ref.has_method("set_intensity"):
					audio_ref.set_intensity(audio_ref.Intensity.BOSS)
				if hud != null and boss_actor.boss_model != null:
					hud.show_banner(boss_actor.boss_model.intro_line, 4.5)
			boss_actor.step_actor(player.position, delta, player)
	elif active_combat and audio_ref != null and audio_ref.has_method("set_intensity"):
		audio_ref.set_intensity(audio_ref.Intensity.COMBAT)

	_refresh_hud()
