shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D skull_noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 flame_deep : source_color = vec4(0.18, 0.02, 0.01, 1.0);
uniform vec4 flame_mid : source_color = vec4(0.75, 0.16, 0.03, 1.0);
uniform vec4 flame_hot : source_color = vec4(1.0, 0.58, 0.12, 1.0);
uniform float speed = 2.4;
uniform float skull_relief = 0.65;

void fragment() {
	vec2 flow_a = UV * vec2(2.0, 1.5) - vec2(0.0, TIME * speed * 0.28);
	vec2 flow_b = UV * vec2(3.1, 2.2) + vec2(TIME * 0.12, -TIME * speed * 0.42);
	float n1 = texture(skull_noise_tex, flow_a).r;
	float n2 = texture(skull_noise_tex, flow_b).r;
	float fire = clamp(n1 * 0.6 + n2 * 0.5, 0.0, 1.0);
	float skull = texture(skull_noise_tex, UV * vec2(2.0, 1.5)).g * skull_relief;

	vec3 base_col = mix(flame_deep.rgb, flame_mid.rgb, smoothstep(0.2, 0.72, fire));
	base_col = mix(base_col, flame_hot.rgb, smoothstep(0.68, 0.96, fire));
	vec3 bone_tint = vec3(0.45, 0.32, 0.24);
	ALBEDO = mix(base_col, bone_tint, skull * 0.55);
	ROUGHNESS = mix(0.45, 0.85, skull);
	EMISSION = mix(flame_mid.rgb, flame_hot.rgb, fire) * (0.55 + fire * 0.85) * (1.0 - skull * 0.65);
}
