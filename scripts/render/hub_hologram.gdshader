shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled;
// Stand-in figure for a workshop character still to come.
uniform vec4 tint : source_color = vec4(0.3, 0.8, 1.0, 1.0);
varying float height;
void vertex() {
	height = VERTEX.y;
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float lines = step(0.45, fract(height * 9.0 - TIME * 1.2));
	float sweep = smoothstep(0.12, 0.0, abs(fract(height * 0.45 - TIME * 0.3) - 0.5));
	ALBEDO = tint.rgb * (0.55 + 0.6 * rim + 0.3 * sweep);
	ALPHA = clamp(0.28 + 0.2 * lines + 0.5 * rim + 0.2 * sweep, 0.0, 0.9);
}
