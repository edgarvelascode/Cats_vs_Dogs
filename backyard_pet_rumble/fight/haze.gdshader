shader_type canvas_item;
// Pales a place where the pets are, so they stand out from what is behind them.

uniform float strength = 0.4;
uniform sampler2D place;
varying flat vec3 air;

void vertex() {
	// The color of the light up there, a little brighter.
	vec3 sky = vec3(0.0);
	for (int i = 0; i < 5; i++) {
		sky += texture(place, vec2(0.1 + 0.2 * float(i), 0.3)).rgb / 5.0;
	}
	air = mix(sky, vec3(1.0), 0.45);
}

void fragment() {
	float band = smoothstep(0.25, 0.5, UV.y) * (1.0 - smoothstep(0.62, 0.73, UV.y)) * strength;
	float light = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11));
	COLOR.rgb = mix(COLOR.rgb, vec3(light), band * 0.3);
	COLOR.rgb = mix(COLOR.rgb, air, band * 0.42);
}
