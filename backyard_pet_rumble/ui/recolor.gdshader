shader_type canvas_item;
// Gives a pet another coat. Outlines stay dark and eyes stay white.

// Everything lower than this is hidden.
uniform float grass = 100000.0;
uniform float shift = 0.0;
uniform float saturation = 1.0;
uniform float brightness = 1.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tint_share = 0.0;

varying float height;

void vertex() {
	height = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

vec3 to_hsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + 1.0e-6)), d / (q.x + 1.0e-6), q.x);
}

vec3 to_rgb(vec3 c) {
	vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
	return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void fragment() {
	vec3 hsv = to_hsv(COLOR.rgb);
	float is_ink = 1.0 - smoothstep(0.24, 0.36, hsv.z);
	float is_white = (1.0 - smoothstep(0.03, 0.12, hsv.y)) * smoothstep(0.85, 0.97, hsv.z);
	vec3 other = to_rgb(vec3(fract(hsv.x + shift), min(hsv.y * saturation, 1.0), min(hsv.z * brightness, 1.0)));
	float light = dot(COLOR.rgb, vec3(0.35, 0.5, 0.15));
	other = mix(other, mix(tint * (light * 1.5 + 0.1), vec3(1.0), smoothstep(0.7, 1.0, light)), tint_share);
	COLOR.rgb = mix(other, COLOR.rgb, max(is_ink, is_white));
	COLOR.a *= step(height, grass);
}
