extends GutTest

const ZagreusCat := preload("res://scripts/world/zagreus_cat.gd")
const MazeGenerator := preload("res://scripts/gameplay/maze_generator.gd")
const AudioManagerScript := preload("res://scripts/autoload/audio_manager.gd")

var audio: Node


func before_each() -> void:
	audio = AudioManagerScript.new()
	add_child_autofree(audio)


func after_each() -> void:
	if audio != null and audio.has_method("stop_all"):
		audio.stop_all()


func test_rig_non_combat_invariants_and_realistic_gallop_animation() -> void:
	var maze := MazeGenerator.generate(1, 1)
	var cat := ZagreusCat.new()
	add_child_autofree(cat)
	assert_true(cat.setup_cat(maze, 1, 1, 4.0, 3.8))
	assert_eq(cat.name, "Zagreus")
	assert_false(cat.can_attack())
	assert_false(cat.can_be_attacked())

	# Must contain zero physics bodies, areas, or collision shapes (unattackable).
	var stack: Array[Node] = [cat]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		assert_false(cur is CollisionShape3D, "Zagreus must not have a CollisionShape3D")
		assert_false(cur is PhysicsBody3D, "Zagreus must not contain a PhysicsBody3D")
		assert_false(cur is Area3D, "Zagreus must not contain an Area3D")
		for ch in cur.get_children():
			stack.append(ch)

	# Articulated feline rig anatomy exists.
	assert_not_null(cat.cat_rig)
	assert_not_null(cat.body_pivot)
	assert_not_null(cat.rear_spine)
	assert_not_null(cat.head_pivot)
	assert_not_null(cat.left_ear)
	assert_not_null(cat.right_ear)
	assert_not_null(cat.tail_base)
	assert_not_null(cat.tail_mid)
	assert_not_null(cat.tail_tip)
	assert_eq(cat.leg_pivots.size(), 4)
	assert_eq(cat.lower_leg_pivots.size(), 4)
	assert_gt(cat.flame_tufts.size(), 4)

	# Realistic feline rotary gallop animates spine, body bounce, legs, and tail.
	var prev_spine_x: float = cat.rear_spine.rotation.x
	var prev_leg_x: float = (cat.leg_pivots["front_left"] as Node3D).rotation.x
	var prev_tail_y: float = cat.tail_mid.rotation.y
	cat._animate_cat_gait(0.11, 1.0)
	assert_ne(cat.rear_spine.rotation.x, prev_spine_x)
	assert_ne((cat.leg_pivots["front_left"] as Node3D).rotation.x, prev_leg_x)
	assert_ne(cat.tail_mid.rotation.y, prev_tail_y)

	# Direct helper coverage for rig & surface geometry utilities.
	var tmp_part: MeshInstance3D = cat._add_part(cat.cat_rig, "TmpCatPart", BoxMesh.new(), null, Vector3.ZERO)
	assert_not_null(tmp_part)
	cat._build_cat_rig()
	cat._init_paw_pool()


func test_surface_math_walls_ceiling_and_level18_open_sky() -> void:
	for s in ZagreusCat.Surface.values():
		var n: Vector3 = ZagreusCat.surface_normal(s)
		assert_almost_eq(n.length(), 1.0, 0.001)
		var b: Basis = ZagreusCat.surface_basis(Vector3(0.0, 0.0, 1.0), n)
		assert_almost_eq(b.determinant(), 1.0, 0.01)
	assert_eq(ZagreusCat.surface_normal(999), Vector3.UP)

	var maze := MazeGenerator.generate(1, 1)
	var avail: Array[int] = ZagreusCat.available_surfaces_at(maze, maze["spawn"], true)
	assert_true(ZagreusCat.Surface.FLOOR in avail)
	assert_true(ZagreusCat.Surface.CEILING in avail)
	assert_gte(avail.size(), 3, "Corridor cell should include at least one adjacent wall")
	assert_eq(ZagreusCat.available_surfaces_at({}, Vector2i(1, 1), false), [ZagreusCat.Surface.FLOOR])

	var cat := ZagreusCat.new()
	add_child_autofree(cat)
	cat.setup_cat(maze, 3, 6, 4.0, 3.8)
	var h := int(maze["height"])
	assert_true(cat._allow_ceiling_at(Vector2i(1, 1)))
	assert_false(cat._allow_ceiling_at(Vector2i(1, h - 2)))
	for s in ZagreusCat.Surface.values():
		var pt: Vector3 = cat._surface_point(Vector2i(2, 2), s)
		assert_true(pt.is_finite())
	assert_true(cat._surface_point(Vector2i(2, 2), 999).is_finite())


func test_floor_wall_ceiling_parkour_fading_red_paw_prints_and_proximity_meows() -> void:
	var maze := MazeGenerator.generate(1, 2)
	var cat := ZagreusCat.new()
	add_child_autofree(cat)
	cat.setup_cat(maze, 1, 2, 4.0, 3.8)

	# Stamp a red paw print explicitly and verify smooth fade to invisible.
	var slot: Dictionary = cat.stamp_paw_print(Vector3(6.0, 0.0, 6.0), Vector3(0.0, 0.0, 1.0), Vector3.UP)
	assert_true(bool(slot["active"]))
	var mat: StandardMaterial3D = slot["mat"]
	assert_gt(mat.albedo_color.r, 0.8)
	assert_lt(mat.albedo_color.g, 0.2)
	var initial_alpha: float = cat.max_paw_print_alpha()
	assert_gt(initial_alpha, 0.8)
	cat._update_paw_prints(ZagreusCat.PAW_LIFETIME * 0.5)
	var mid_alpha: float = cat.max_paw_print_alpha()
	assert_lt(mid_alpha, initial_alpha)
	assert_gt(mid_alpha, 0.0)
	cat._update_paw_prints(ZagreusCat.PAW_LIFETIME)
	assert_eq(cat.active_paw_print_count(), 0)
	assert_almost_eq(cat.max_paw_print_alpha(), 0.0, 0.001)

	# Run Zagreus down hallways long enough to traverse floor, wall(s), AND ceiling.
	var player_pos := cat.position + Vector3(0.0, 0.0, 1.0)
	for _i in range(420):
		cat.step_cat(0.08, player_pos, audio)
	assert_true(cat.visited_surfaces.has(ZagreusCat.Surface.FLOOR))
	assert_true(cat.visited_surfaces.has(ZagreusCat.Surface.CEILING), "Zagreus should sprint across ceilings")
	var visited_wall := (
		cat.visited_surfaces.has(ZagreusCat.Surface.WALL_WEST)
		or cat.visited_surfaces.has(ZagreusCat.Surface.WALL_EAST)
		or cat.visited_surfaces.has(ZagreusCat.Surface.WALL_NORTH)
		or cat.visited_surfaces.has(ZagreusCat.Surface.WALL_SOUTH)
	)
	assert_true(visited_wall, "Zagreus should leap onto and run along corridor walls")
	assert_gt(cat.active_paw_print_count(), 0, "Running must leave active red paw prints")

	# Proximity-scaled meows: louder when Zagreus is near, quieter when far away.
	cat.meow_timer = 0.01
	var near_step: Dictionary = cat.step_cat(0.05, cat.position + Vector3(1.5, 0.0, 0.0), audio)
	assert_true(bool(near_step["meowed"]))
	var near_db: float = cat.last_meow_volume_db

	cat.meow_timer = 0.01
	var far_step: Dictionary = cat.step_cat(0.05, cat.position + Vector3(22.0, 0.0, 0.0), audio)
	assert_true(bool(far_step["meowed"]))
	var far_db: float = cat.last_meow_volume_db
	assert_gt(near_db, far_db, "Zagreus's meows must grow louder as he gets nearer")

	# Direct waypoint selection safety on empty maze too.
	cat.maze_data = {}
	cat._choose_next_waypoint()
	assert_true(cat.target_pos.is_finite())
