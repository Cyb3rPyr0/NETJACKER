shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_front, fog_disabled;
stencil_mode read, write, compare_greater, 1;
// One soft step of the faint rim around the player. Each step has its own stencil number (set per
// layer below), so parts that overlap never add up and nothing lands on the player.

uniform vec3 glow_color : source_color = vec3(0.12, 0.60, 0.86);
uniform float grow = 0.03;
uniform float strength = 0.05;

void vertex() {
	VERTEX += NORMAL * grow;
}

void fragment() {
	ALBEDO = glow_color;
	ALPHA = strength;
}
