shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform vec4 flame_deep : source_color = vec4(0.18, 0.02, 0.01, 1.0);
uniform vec4 flame_mid : source_color = vec4(0.75, 0.16, 0.03, 1.0);
uniform vec4 flame_hot : source_color = vec4(1.0, 0.58, 0.12, 1.0);
uniform float speed = 2.4;
uniform float skull_relief = 0.65;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Procedural skull motif relief tiled across Hell walls.
float skull_mask(vec2 uv) {
	vec2 cell = fract(uv * vec2(2.0, 1.5)) - 0.5;
	float cranium = smoothstep(0.26, 0.19, length(cell * vec2(1.15, 1.0) - vec2(0.0, 0.06)));
	float jaw = smoothstep(0.16, 0.10, length(cell * vec2(1.4, 1.2) + vec2(0.0, 0.16)));
	float eye_l = smoothstep(0.065, 0.04, length(cell - vec2(-0.08, 0.03)));
	float eye_r = smoothstep(0.065, 0.04, length(cell - vec2(0.08, 0.03)));
	float nose = smoothstep(0.045, 0.02, length(cell * vec2(1.4, 1.0) + vec2(0.0, 0.05)));
	return clamp((cranium + jaw * 0.7) - (eye_l + eye_r + nose) * 1.2, 0.0, 1.0);
}

void fragment() {
	vec2 flow_uv = UV * vec2(4.0, 3.0) - vec2(0.0, TIME * speed * 0.55);
	float n1 = noise2d(flow_uv);
	float n2 = noise2d(flow_uv * 2.1 + vec2(TIME * 0.35, -TIME * speed * 0.8));
	float fire = clamp(n1 * 0.65 + n2 * 0.45, 0.0, 1.0);
	float skull = skull_mask(UV) * skull_relief;

	vec3 base_col = mix(flame_deep.rgb, flame_mid.rgb, smoothstep(0.2, 0.72, fire));
	base_col = mix(base_col, flame_hot.rgb, smoothstep(0.68, 0.96, fire));
	vec3 bone_tint = vec3(0.45, 0.32, 0.24);
	ALBEDO = mix(base_col, bone_tint, skull * 0.55);
	ROUGHNESS = mix(0.45, 0.85, skull);
	EMISSION = mix(flame_mid.rgb, flame_hot.rgb, fire) * (0.55 + fire * 0.85) * (1.0 - skull * 0.65);
}
