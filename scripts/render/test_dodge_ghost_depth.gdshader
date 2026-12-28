shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, shadows_disabled;
stencil_mode read, compare_not_equal, 255;
// Invisible first pass. Only the front of each copy is drawn after it, so parts inside never add up.

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
