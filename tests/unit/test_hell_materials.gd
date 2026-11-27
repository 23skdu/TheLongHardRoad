extends GutTest

const HellMaterials := preload("res://scripts/world/hell_materials.gd")


func test_hell_materials_and_environments_for_all_sets() -> void:
	HellMaterials.clear_cache()
	for s in range(1, 4):
		var wall := HellMaterials.create_flame_wall_material(s)
		var floor_m := HellMaterials.create_obsidian_floor_material(s)
		var ceil_m := HellMaterials.create_ceiling_material(s)
		var env := HellMaterials.build_hell_environment(s)
		assert_not_null(wall.shader)
		assert_not_null(floor_m.shader)
		assert_not_null(ceil_m)
		assert_true(env.fog_enabled)
		assert_true(env.glow_enabled)
		# Verify caching returns identical shared material instances.
		assert_eq(HellMaterials.create_flame_wall_material(s), wall)
		assert_eq(HellMaterials.create_obsidian_floor_material(s), floor_m)

	var bone := HellMaterials.create_bone_pillar_material()
	assert_not_null(bone.shader)
	assert_eq(HellMaterials.create_bone_pillar_material(), bone)

	assert_eq(HellMaterials.get_skull_noise_texture(), HellMaterials.get_skull_noise_texture())
	assert_eq(HellMaterials.get_obsidian_crack_texture(), HellMaterials.get_obsidian_crack_texture())
	assert_eq(HellMaterials.get_bone_grain_texture(), HellMaterials.get_bone_grain_texture())

	var em := HellMaterials.create_emissive_material(Color.RED, Color.ORANGE, 2.0, 0.5)
	assert_eq(HellMaterials.create_emissive_material(Color.RED, Color.ORANGE, 2.0, 0.5), em)
	assert_true(em.emission_enabled)
	assert_eq(em.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA)

	assert_eq(HellMaterials.get_cached_box_mesh(Vector3.ONE), HellMaterials.get_cached_box_mesh(Vector3.ONE))
	assert_eq(HellMaterials.get_cached_capsule_mesh(0.4, 1.6), HellMaterials.get_cached_capsule_mesh(0.4, 1.6))
	assert_eq(HellMaterials.get_cached_cylinder_mesh(0.3, 0.3, 1.0), HellMaterials.get_cached_cylinder_mesh(0.3, 0.3, 1.0))
	assert_eq(HellMaterials.get_cached_sphere_mesh(0.25), HellMaterials.get_cached_sphere_mesh(0.25))

	var p := HellMaterials.create_particle_emitter(Color.ORANGE, 12, true)
	add_child_autofree(p)
	assert_eq(p.amount, 12)
	assert_true(p.one_shot)
	HellMaterials.clear_cache()
