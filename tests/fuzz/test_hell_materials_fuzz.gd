extends GutTest

const HellMaterials := preload("res://scripts/world/hell_materials.gd")


func test_fuzz_hell_materials_clamps_inputs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	for i in range(30):
		var s := rng.randi_range(-5, 10)
		assert_not_null(HellMaterials.create_flame_wall_material(s))
		assert_not_null(HellMaterials.create_obsidian_floor_material(s))
		assert_not_null(HellMaterials.build_hell_environment(s))
		var p := HellMaterials.create_particle_emitter(Color.RED, rng.randi_range(-10, 200), i % 2 == 0)
		assert_gte(p.amount, 4)
		assert_lte(p.amount, 64)
		p.free()
