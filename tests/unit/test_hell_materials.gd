extends GutTest

const HellMaterials := preload("res://scripts/world/hell_materials.gd")


func test_hell_materials_and_environments_for_all_sets() -> void:
	for s in range(1, 4):
		var wall := HellMaterials.create_flame_wall_material(s)
		var floor_m := HellMaterials.create_obsidian_floor_material(s)
		var env := HellMaterials.build_hell_environment(s)
		assert_not_null(wall.shader)
		assert_not_null(floor_m.shader)
		assert_true(env.fog_enabled)
		assert_true(env.glow_enabled)

	var bone := HellMaterials.create_bone_pillar_material()
	assert_not_null(bone.shader)
	var em := HellMaterials.create_emissive_material(Color.RED, Color.ORANGE, 2.0, 0.5)
	assert_true(em.emission_enabled)
	assert_eq(em.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA)

	var p := HellMaterials.create_particle_emitter(Color.ORANGE, 12, true)
	add_child_autofree(p)
	assert_eq(p.amount, 12)
	assert_true(p.one_shot)
