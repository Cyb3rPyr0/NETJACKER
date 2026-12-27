shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back, fog_disabled;
// Soft round pool of light lying on the floor.

uniform vec3 glow_color : source_color = vec3(0.12, 0.60, 0.86);
uniform float strength = 0.2;

void fragment() {
	float inward = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = glow_color;
	ALPHA = strength * inward * inward * (3.0 - 2.0 * inward);
}
