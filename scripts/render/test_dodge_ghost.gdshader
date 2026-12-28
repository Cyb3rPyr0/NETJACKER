shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 255;
// Flat cyan copy of the player with a brighter edge, in steps like the drawn sprites.

uniform vec4 tint : source_color = vec4(0.35, 0.95, 1.0, 0.4);

void fragment() {
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float light = edge > 0.72 ? 1.0 : (edge > 0.4 ? 0.7 : 0.48);
	ALBEDO = tint.rgb * light;
	ALPHA = tint.a * mix(1.0, 1.6, step(0.72, edge));
}
