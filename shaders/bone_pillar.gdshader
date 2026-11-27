shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform vec4 bone_light : source_color = vec4(0.76, 0.67, 0.56, 1.0);
uniform vec4 bone_shadow : source_color = vec4(0.28, 0.18, 0.14, 1.0);
uniform vec4 blood_tint : source_color = vec4(0.48, 0.03, 0.03, 1.0);

void fragment() {
	float rib = sin(UV.y * 38.0) * 0.5 + 0.5;
	float grain = sin(UV.x * 24.0 + UV.y * 7.0) * 0.5 + 0.5;
	float streak = smoothstep(0.78, 0.96, sin(UV.x * 16.0) * 0.5 + 0.5) * smoothstep(0.2, 0.85, UV.y);
	vec3 col = mix(bone_shadow.rgb, bone_light.rgb, rib * 0.65 + grain * 0.35);
	col = mix(col, blood_tint.rgb, streak * 0.65);
	ALBEDO = col;
	ROUGHNESS = mix(0.78, 0.32, streak);
}
