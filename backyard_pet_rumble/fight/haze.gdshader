shader_type canvas_item;
// Pales a place where the pets are, so they stand out from what is behind them.

uniform float strength = 0.6;

void fragment() {
	float band = smoothstep(0.2, 0.5, UV.y) * (1.0 - smoothstep(0.62, 0.73, UV.y)) * strength;
	float light = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(COLOR.rgb, vec3(light), band * 0.25);
	COLOR.rgb = mix(COLOR.rgb, vec3(0.9, 0.93, 0.98), band * 0.27);
}
