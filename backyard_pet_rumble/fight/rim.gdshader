shader_type canvas_item;
// Draws a thin light edge around a whole pet, so it stands out from the place
// behind it. The pet is drawn as one group, so joints get no edge.

render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 rim : source_color = vec4(1.0, 0.95, 0.82, 0.9);
// In pixels of a screen 720 high, and in step with any other height.
uniform float width = 3.0;

void fragment() {
	vec4 pet = texture(screen_texture, SCREEN_UV);
	float near = 0.0;
	vec2 reach = width / 720.0 * vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0);
	for (int i = 0; i < 8; i++) {
		float turn = TAU * float(i) / 8.0;
		near = max(near, texture(screen_texture, SCREEN_UV + vec2(cos(turn), sin(turn)) * reach).a);
	}
	float edge = clamp(near - pet.a, 0.0, 1.0) * rim.a;
	float alpha = pet.a + edge;
	// What is in the group is already multiplied by its own alpha.
	vec3 color = (pet.rgb + rim.rgb * edge) / max(alpha, 0.001);
	// The tint is already on what is in the group.
	COLOR = vec4(color, alpha);
}
