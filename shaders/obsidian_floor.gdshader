shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform vec4 obsidian_color : source_color = vec4(0.06, 0.05, 0.07, 1.0);
uniform vec4 magma_color : source_color = vec4(1.0, 0.28, 0.04, 1.0);
uniform float pulse_speed = 1.6;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 gv = fract(UV * 6.0) - 0.5;
	vec2 id = floor(UV * 6.0);
	float crack = abs(gv.x + sin(gv.y * 5.0 + hash21(id) * 6.28) * 0.14);
	float crack2 = abs(gv.y + cos(gv.x * 5.0 + hash21(id + 7.0) * 6.28) * 0.14);
	float fissure = 1.0 - smoothstep(0.015, 0.055, min(crack, crack2));
	float pulse = 0.65 + 0.35 * sin(TIME * pulse_speed + hash21(id) * 6.28);

	ALBEDO = mix(obsidian_color.rgb, magma_color.rgb * 0.6, fissure);
	ROUGHNESS = mix(0.28, 0.65, fissure);
	METALLIC = 0.18;
	EMISSION = magma_color.rgb * fissure * pulse * 1.4;
}
