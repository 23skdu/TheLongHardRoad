extends RefCounted

## Builds procedural 3D Hell materials, shaders, atmosphere environments, and
## lightweight CPUParticles3D emitters for flame walls, bone pillars, cracked
## obsidian floors, blood bursts, sparks, and spirit wisps.

const FLAME_WALL_SHADER := preload("res://shaders/hell_flame_wall.gdshader")
const OBSIDIAN_FLOOR_SHADER := preload("res://shaders/obsidian_floor.gdshader")
const BONE_PILLAR_SHADER := preload("res://shaders/bone_pillar.gdshader")


static func create_flame_wall_material(set_num: int = 1) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FLAME_WALL_SHADER
	match clampi(set_num, 1, 3):
		1:
			mat.set_shader_parameter("flame_deep", Color(0.18, 0.02, 0.01, 1.0))
			mat.set_shader_parameter("flame_mid", Color(0.78, 0.17, 0.03, 1.0))
			mat.set_shader_parameter("flame_hot", Color(1.0, 0.58, 0.12, 1.0))
		2:
			mat.set_shader_parameter("flame_deep", Color(0.22, 0.01, 0.02, 1.0))
			mat.set_shader_parameter("flame_mid", Color(0.68, 0.04, 0.06, 1.0))
			mat.set_shader_parameter("flame_hot", Color(1.0, 0.34, 0.14, 1.0))
		3:
			mat.set_shader_parameter("flame_deep", Color(0.10, 0.02, 0.06, 1.0))
			mat.set_shader_parameter("flame_mid", Color(0.55, 0.12, 0.18, 1.0))
			mat.set_shader_parameter("flame_hot", Color(1.0, 0.72, 0.28, 1.0))
	return mat


static func create_obsidian_floor_material(set_num: int = 1) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = OBSIDIAN_FLOOR_SHADER
	if set_num == 3:
		mat.set_shader_parameter("magma_color", Color(1.0, 0.45, 0.14, 1.0))
	elif set_num == 2:
		mat.set_shader_parameter("magma_color", Color(0.92, 0.12, 0.06, 1.0))
	return mat


static func create_bone_pillar_material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = BONE_PILLAR_SHADER
	return mat


static func create_emissive_material(albedo: Color, emission: Color, energy: float = 1.6, alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(albedo.r, albedo.g, albedo.b, alpha)
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.45
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


static func build_hell_environment(set_num: int = 1) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_density = 0.035
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.25
	match clampi(set_num, 1, 3):
		1:
			env.background_color = Color(0.08, 0.015, 0.01)
			env.ambient_light_color = Color(0.42, 0.12, 0.08)
			env.fog_light_color = Color(0.32, 0.08, 0.04)
		2:
			env.background_color = Color(0.10, 0.01, 0.02)
			env.ambient_light_color = Color(0.45, 0.10, 0.12)
			env.fog_light_color = Color(0.35, 0.06, 0.08)
		3:
			env.background_color = Color(0.07, 0.03, 0.05)
			env.ambient_light_color = Color(0.48, 0.22, 0.16)
			env.fog_light_color = Color(0.36, 0.14, 0.10)
	return env


static func create_particle_emitter(color: Color, amount: int = 16, one_shot: bool = false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = clampi(amount, 4, 64)
	p.lifetime = 0.65 if one_shot else 2.2
	p.one_shot = one_shot
	p.explosiveness = 0.85 if one_shot else 0.0
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 75.0 if one_shot else 25.0
	p.initial_velocity_min = 1.5 if one_shot else 0.5
	p.initial_velocity_max = 4.0 if one_shot else 1.4
	p.gravity = Vector3(0.0, -4.5 if one_shot else 0.4, 0.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08, 0.08, 0.08)
	mesh.material = create_emissive_material(color, color, 2.2)
	p.mesh = mesh
	return p
