shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D crack_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 obsidian_color : source_color = vec4(0.06, 0.05, 0.07, 1.0);
uniform vec4 magma_color : source_color = vec4(1.0, 0.28, 0.04, 1.0);
uniform float pulse_speed = 1.6;

void fragment() {
	vec2 data = texture(crack_tex, UV * 6.0).rg;
	float fissure = data.r;
	float pulse = 0.65 + 0.35 * sin(TIME * pulse_speed + data.g * 6.28318);

	ALBEDO = mix(obsidian_color.rgb, magma_color.rgb * 0.6, fissure);
	ROUGHNESS = mix(0.28, 0.65, fissure);
	METALLIC = 0.18;
	EMISSION = magma_color.rgb * fissure * pulse * 1.4;
}
