shader_type canvas_item;

uniform float distortion_strength : hint_range(0.0, 0.02) = 0.0025;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.38;
uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;
uniform bool colorblind_mode = false;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 1.4142;
	float shimmer = sin(UV.y * 42.0 + TIME * 4.5) * cos(UV.x * 24.0 - TIME * 2.8);
	float edge = smoothstep(0.45, 1.05, dist);
	vec3 haze_tint = colorblind_mode ? vec3(0.08, 0.28, 0.62) : vec3(0.58, 0.06, 0.02);
	vec3 flash_tint = colorblind_mode ? vec3(0.95, 0.72, 0.05) : vec3(0.85, 0.05, 0.05);
	float alpha = clamp(edge * vignette_strength + abs(shimmer) * distortion_strength * 14.0 + damage_flash * 0.45, 0.0, 0.75);
	vec3 col = mix(haze_tint, flash_tint, clamp(damage_flash, 0.0, 1.0));
	COLOR = vec4(col, alpha);
}
