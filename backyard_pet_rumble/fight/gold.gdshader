shader_type canvas_item;
// Turns everything below a line into gold.

uniform float line = 0.0;
varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	vec4 plain = COLOR;
	float light = dot(plain.rgb, vec3(0.35, 0.5, 0.15));
	vec3 gold = mix(vec3(0.24, 0.1, 0.08), vec3(1.0, 0.72, 0.14), smoothstep(0.05, 0.6, light));
	gold = mix(gold, vec3(1.0, 0.95, 0.62), smoothstep(0.65, 1.0, light));
	COLOR.rgb = mix(plain.rgb, gold, step(line, height));
	COLOR.rgb += vec3(1.0, 0.8, 0.3) * (1.0 - smoothstep(0.0, 16.0, abs(height - line)));
}
