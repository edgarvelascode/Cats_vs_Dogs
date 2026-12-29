shader_type canvas_item;
// Draws cloth over a body, or a sleeve over a limb. Outlines stay as they are.

// Everything lower than this is hidden.
uniform float grass = 100000.0;
uniform sampler2D cloth : source_color, filter_linear_mipmap;
// The part of the picture that the body fills.
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);
uniform bool is_sleeve = false;
uniform vec4 sleeve : source_color = vec4(1.0);
uniform vec4 cuff : source_color = vec4(1.0);
// Where the cuff starts and ends along the limb.
uniform vec2 ends = vec2(0.72, 0.86);

varying vec4 tint;
varying float height;

void vertex() {
	tint = COLOR; // Limbs on the far side are darker.
	height = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	float bright = max(own.r, max(own.g, own.b));
	float is_ink = 1.0 - smoothstep(0.26, 0.4, bright);
	vec4 over;
	float hem = 0.0;
	if (is_sleeve) {
		over = UV.y < ends.x ? sleeve : cuff;
		hem = 1.0 - smoothstep(0.012, 0.02, min(abs(UV.y - ends.x), abs(UV.y - ends.y + 0.016)));
		over.a *= step(UV.y, ends.y);
	} else {
		vec2 at = (UV - area.xy) / (area.zw - area.xy);
		over = texture(cloth, at);
		// A little shade on the lower left, like the rest of the pet.
		over.rgb *= mix(vec3(0.7, 0.62, 0.78), vec3(1.0), smoothstep(-0.1, 0.12, at.x * 0.8 - (at.y - 0.8)));
	}
	over.rgb = mix(over.rgb, vec3(0.17, 0.13, 0.19), min(hem, 1.0));
	COLOR = vec4(over.rgb * tint.rgb, own.a * over.a * (1.0 - is_ink) * step(height, grass));
}
