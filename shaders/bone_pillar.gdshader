shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D bone_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 bone_light : source_color = vec4(0.76, 0.67, 0.56, 1.0);
uniform vec4 bone_shadow : source_color = vec4(0.28, 0.18, 0.14, 1.0);
uniform vec4 blood_tint : source_color = vec4(0.48, 0.03, 0.03, 1.0);

void fragment() {
	vec2 data = texture(bone_tex, UV).rg;
	vec3 col = mix(bone_shadow.rgb, bone_light.rgb, data.r);
	col = mix(col, blood_tint.rgb, data.g * 0.65);
	ALBEDO = col;
	ROUGHNESS = mix(0.78, 0.32, data.g);
}
