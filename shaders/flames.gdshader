shader_type canvas_item;

uniform float speed = 2.0;
uniform float intensity = 0.15;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float flicker = 1.0 + sin(TIME * speed + UV.y * 10.0) * intensity;
	col.rgb *= flicker;
	COLOR = col;
}
