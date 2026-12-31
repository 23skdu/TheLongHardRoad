shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float distortion_strength : hint_range(0.0, 0.02) = 0.0028;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.32;
uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;
uniform float heal_flash : hint_range(0.0, 1.0) = 0.0;
uniform bool colorblind_mode = false;

void fragment() {
	vec2 centered = SCREEN_UV - vec2(0.5);
	float dist = length(centered) * 1.4142;
	float wave_x = sin(SCREEN_UV.y * 42.0 - TIME * 4.2) * distortion_strength;
	float wave_y = cos(SCREEN_UV.x * 28.0 - TIME * 3.1) * distortion_strength * 0.6;
	vec2 warped_uv = clamp(SCREEN_UV + vec2(wave_x, wave_y) * smoothstep(0.15, 0.95, dist), vec2(0.001), vec2(0.999));
	vec3 scene_col = texture(screen_tex, warped_uv).rgb;

	float edge = smoothstep(0.48, 1.08, dist);
	vec3 haze_tint = colorblind_mode ? vec3(0.08, 0.28, 0.62) : vec3(0.55, 0.06, 0.02);
	vec3 flash_tint = colorblind_mode ? vec3(0.95, 0.72, 0.05) : vec3(0.85, 0.05, 0.05);
	vec3 heal_tint = colorblind_mode ? vec3(0.95, 0.75, 0.10) : vec3(0.15, 0.85, 0.25);
	float tint_mix = clamp(edge * vignette_strength + damage_flash * 0.45 + heal_flash * 0.35, 0.0, 0.78);
	vec3 overlay_col = mix(haze_tint, flash_tint, clamp(damage_flash, 0.0, 1.0));
	overlay_col = mix(overlay_col, heal_tint, clamp(heal_flash, 0.0, 1.0));
	COLOR = vec4(mix(scene_col, overlay_col, tint_mix), 1.0);
}
