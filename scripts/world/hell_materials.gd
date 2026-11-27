extends RefCounted

## Builds and caches procedural 3D Hell materials, baked tileable 128x128 shader
## textures (skull relief, obsidian cracks, bone grain), shared archetype meshes,
## atmosphere environments, and CPUParticles3D emitters.

const FLAME_WALL_SHADER := preload("res://shaders/hell_flame_wall.gdshader")
const OBSIDIAN_FLOOR_SHADER := preload("res://shaders/obsidian_floor.gdshader")
const BONE_PILLAR_SHADER := preload("res://shaders/bone_pillar.gdshader")

const TEX_SIZE: int = 128

static var _material_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _texture_cache: Dictionary = {}


static func clear_cache() -> void:
	_material_cache.clear()
	_mesh_cache.clear()
	_texture_cache.clear()


static func get_skull_noise_texture() -> ImageTexture:
	if _texture_cache.has("skull_noise"):
		return _texture_cache["skull_noise"]
	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RG8)
	var inv := 1.0 / float(TEX_SIZE)
	for y in range(TEX_SIZE):
		var v := float(y) * inv
		var cy := v - 0.5
		for x in range(TEX_SIZE):
			var u := float(x) * inv
			var cx := u - 0.5
			# Tileable periodic flame noise (R channel).
			var n := 0.5 + 0.25 * sin(u * TAU * 3.0 + sin(v * TAU * 2.0))
			n += 0.25 * cos(v * TAU * 4.0 - cos(u * TAU * 3.0))
			var fire_val := clampf(n, 0.0, 1.0)
			# Carved skull silhouette mask (G channel).
			var cranium := clampf((0.26 - Vector2(cx * 1.15, cy - 0.06).length()) / 0.07, 0.0, 1.0)
			var jaw := clampf((0.16 - Vector2(cx * 1.4, cy + 0.16).length()) / 0.06, 0.0, 1.0)
			var eye_l := clampf((0.065 - Vector2(cx + 0.08, cy - 0.03).length()) / 0.025, 0.0, 1.0)
			var eye_r := clampf((0.065 - Vector2(cx - 0.08, cy - 0.03).length()) / 0.025, 0.0, 1.0)
			var nose := clampf((0.045 - Vector2(cx * 1.4, cy + 0.05).length()) / 0.025, 0.0, 1.0)
			var skull_val := clampf((cranium + jaw * 0.7) - (eye_l + eye_r + nose) * 1.2, 0.0, 1.0)
			img.set_pixel(x, y, Color(fire_val, skull_val, 0.0, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_texture_cache["skull_noise"] = tex
	return tex


static func get_obsidian_crack_texture() -> ImageTexture:
	if _texture_cache.has("obsidian_crack"):
		return _texture_cache["obsidian_crack"]
	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RG8)
	var inv := 1.0 / float(TEX_SIZE)
	for y in range(TEX_SIZE):
		var v := float(y) * inv
		var gv_y := v - 0.5
		for x in range(TEX_SIZE):
			var u := float(x) * inv
			var gv_x := u - 0.5
			var c1 := absf(gv_x + sin(v * TAU * 2.0) * 0.14)
			var c2 := absf(gv_y + cos(u * TAU * 2.0) * 0.14)
			var fissure := 1.0 - clampf((minf(c1, c2) - 0.015) / 0.04, 0.0, 1.0)
			var phase := fposmod(sin(float(x) * 12.9898 + float(y) * 78.233) * 43758.5453, 1.0)
			img.set_pixel(x, y, Color(fissure, phase, 0.0, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_texture_cache["obsidian_crack"] = tex
	return tex


static func get_bone_grain_texture() -> ImageTexture:
	if _texture_cache.has("bone_grain"):
		return _texture_cache["bone_grain"]
	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RG8)
	var inv := 1.0 / float(TEX_SIZE)
	for y in range(TEX_SIZE):
		var v := float(y) * inv
		var v_mask := clampf((v - 0.2) / 0.65, 0.0, 1.0)
		for x in range(TEX_SIZE):
			var u := float(x) * inv
			var rib := sin(v * 38.0) * 0.5 + 0.5
			var grain := sin(u * 24.0 + v * 7.0) * 0.5 + 0.5
			var streak := clampf(((sin(u * 16.0) * 0.5 + 0.5) - 0.78) / 0.18, 0.0, 1.0) * v_mask
			img.set_pixel(x, y, Color(rib * 0.65 + grain * 0.35, streak, 0.0, 1.0))
	var tex := ImageTexture.create_from_image(img)
	_texture_cache["bone_grain"] = tex
	return tex


static func create_flame_wall_material(set_num: int = 1) -> ShaderMaterial:
	var clamped := clampi(set_num, 1, 3)
	var key := "flame_wall_%d" % clamped
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = FLAME_WALL_SHADER
	mat.set_shader_parameter("skull_noise_tex", get_skull_noise_texture())
	match clamped:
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
	_material_cache[key] = mat
	return mat


static func create_obsidian_floor_material(set_num: int = 1) -> ShaderMaterial:
	var clamped := clampi(set_num, 1, 3)
	var key := "obsidian_floor_%d" % clamped
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = OBSIDIAN_FLOOR_SHADER
	mat.set_shader_parameter("crack_tex", get_obsidian_crack_texture())
	if clamped == 3:
		mat.set_shader_parameter("magma_color", Color(1.0, 0.45, 0.14, 1.0))
	elif clamped == 2:
		mat.set_shader_parameter("magma_color", Color(0.92, 0.12, 0.06, 1.0))
	_material_cache[key] = mat
	return mat


static func create_bone_pillar_material() -> ShaderMaterial:
	if _material_cache.has("bone_pillar"):
		return _material_cache["bone_pillar"]
	var mat := ShaderMaterial.new()
	mat.shader = BONE_PILLAR_SHADER
	mat.set_shader_parameter("bone_tex", get_bone_grain_texture())
	_material_cache["bone_pillar"] = mat
	return mat


static func create_ceiling_material(set_num: int = 1) -> StandardMaterial3D:
	var clamped := clampi(set_num, 1, 3)
	var base := Color(0.07, 0.02, 0.02)
	var glow := Color(0.32, 0.06, 0.02) if clamped < 3 else Color(0.35, 0.16, 0.08)
	return create_emissive_material(base, glow, 0.45, 1.0)


static func create_emissive_material(albedo: Color, emission: Color, energy: float = 1.6, alpha: float = 1.0) -> StandardMaterial3D:
	var key := "em_%s_%s_%.2f_%.2f" % [albedo.to_html(false), emission.to_html(false), energy, alpha]
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(albedo.r, albedo.g, albedo.b, alpha)
	mat.emission_enabled = true
	mat.emission = emission
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.45
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material_cache[key] = mat
	return mat


static func get_cached_box_mesh(size: Vector3) -> BoxMesh:
	var key := "box_%.2f_%.2f_%.2f" % [size.x, size.y, size.z]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m := BoxMesh.new()
	m.size = size
	_mesh_cache[key] = m
	return m


static func get_cached_capsule_mesh(radius: float, height: float) -> CapsuleMesh:
	var key := "cap_%.2f_%.2f" % [radius, height]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m := CapsuleMesh.new()
	m.radius = radius
	m.height = height
	_mesh_cache[key] = m
	return m


static func get_cached_cylinder_mesh(top_r: float, bottom_r: float, height: float) -> CylinderMesh:
	var key := "cyl_%.2f_%.2f_%.2f" % [top_r, bottom_r, height]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m := CylinderMesh.new()
	m.top_radius = top_r
	m.bottom_radius = bottom_r
	m.height = height
	_mesh_cache[key] = m
	return m


static func get_cached_sphere_mesh(radius: float) -> SphereMesh:
	var key := "sph_%.2f" % radius
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	_mesh_cache[key] = m
	return m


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
	var mesh := get_cached_box_mesh(Vector3(0.08, 0.08, 0.08))
	p.mesh = mesh
	p.material_override = create_emissive_material(color, color, 2.2)
	return p
