shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back, fog_disabled;
stencil_mode read, compare_not_equal, 255;
// Soft pool of light on the floor, in front of the player and to both sides. Nothing falls behind.
// It never lands on the player, whose boots would get a blue rim.

uniform vec3 glow_color : source_color = vec3(0.12, 0.60, 0.86);
uniform float strength = 0.2;

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float inward = clamp(1.0 - length(at), 0.0, 1.0);
	float ahead = smoothstep(-0.30, 0.22, at.y);
	ALBEDO = glow_color;
	ALPHA = strength * ahead * inward * inward * (3.0 - 2.0 * inward);
}
