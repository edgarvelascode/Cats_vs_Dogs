shader_type canvas_item;
// Paints a pet from its feet up to a line, and hides what is under the grass.

const int GOLD = 1;
const int SUNBURN = 2;
const int GREEN = 3;
const int PAPER = 4;
const int TOMATO = 5;
const int PINE = 6;
const int BARE = 7;
const int GINGER = 8;

uniform int look = 0;
uniform float line = 100000.0;
uniform float grass = 100000.0;
// Somebody took a bite here: x, y and how far around it.
uniform vec3 bite = vec3(0.0);
varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 plain = COLOR;
	float light = dot(plain.rgb, vec3(0.35, 0.5, 0.15));
	vec3 painted = plain.rgb;
	vec3 glow = vec3(0.0);
	if (look == GOLD) {
		painted = mix(vec3(0.24, 0.1, 0.08), vec3(1.0, 0.72, 0.14), smoothstep(0.05, 0.6, light));
		painted = mix(painted, vec3(1.0, 0.95, 0.62), smoothstep(0.65, 1.0, light));
		glow = vec3(1.0, 0.8, 0.3);
	} else if (look == SUNBURN) {
		painted = mix(vec3(0.24, 0.05, 0.08), vec3(1.0, 0.36, 0.28), smoothstep(0.05, 0.5, light));
		painted = mix(painted, vec3(1.0, 0.62, 0.52), smoothstep(0.6, 1.0, light));
		glow = vec3(0.4, 0.1, 0.0);
	} else if (look == GREEN) {
		painted = mix(vec3(0.12, 0.14, 0.08), vec3(0.6, 0.82, 0.3), smoothstep(0.05, 0.5, light));
		painted = mix(painted, vec3(0.86, 0.97, 0.62), smoothstep(0.6, 1.0, light));
	} else if (look == TOMATO) {
		painted = mix(vec3(0.24, 0.06, 0.1), vec3(0.93, 0.3, 0.2), smoothstep(0.05, 0.5, light));
		painted = mix(painted, vec3(1.0, 0.55, 0.42), smoothstep(0.7, 1.0, light));
	} else if (look == PINE) {
		painted = mix(vec3(0.1, 0.12, 0.12), vec3(0.32, 0.72, 0.5), smoothstep(0.05, 0.5, light));
		painted = mix(painted, vec3(0.8, 0.97, 0.86), smoothstep(0.6, 1.0, light));
	} else if (look == BARE) {
		painted = mix(vec3(0.3, 0.12, 0.14), vec3(1.0, 0.72, 0.68), smoothstep(0.05, 0.4, light));
		painted = mix(painted, vec3(1.0, 0.92, 0.88), smoothstep(0.6, 1.0, light));
	} else if (look == GINGER) {
		painted = mix(vec3(0.3, 0.14, 0.08), vec3(0.84, 0.5, 0.24), smoothstep(0.05, 0.4, light));
		painted = mix(painted, vec3(1.0, 0.76, 0.46), smoothstep(0.55, 1.0, light));
	} else if (look == PAPER) {
		float stripe = step(0.5, fract((place.x + place.y) / 44.0));
		painted = mix(vec3(1.0, 0.5, 0.62), vec3(1.0, 0.93, 0.8), stripe);
		painted *= mix(0.42, 1.0, smoothstep(0.02, 0.3, light));
	}
	COLOR.rgb = mix(plain.rgb, painted, step(line, place.y));
	COLOR.rgb += glow * (1.0 - smoothstep(0.0, 16.0, abs(place.y - line)));
	COLOR.a *= step(place.y, grass);
	vec2 off = place - bite.xy;
	COLOR.a *= step(bite.z * (0.86 + 0.14 * abs(sin(atan(off.y, off.x) * 4.0))), length(off));
}
