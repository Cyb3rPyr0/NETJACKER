shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
stencil_mode read, compare_equal, 255;
// One soft layer of the halo around a lit part. Several layers of growing size make the falloff.
// It only lands on the player, so no light shows past the edge of the figure.

uniform vec3 glow_color : source_color = vec3(0.12, 0.72, 0.86);
uniform float grow = 0.02;
uniform float strength = 0.1;

void vertex() {
	VERTEX += NORMAL * grow;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = glow_color;
	ALPHA = strength * facing * facing;
}
