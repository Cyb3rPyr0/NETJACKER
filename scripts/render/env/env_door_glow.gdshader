shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_test_disabled;

uniform vec3 glow : source_color = vec3(1.0, 0.65, 0.2);
uniform float strength = 2.2;

void fragment() {
	ALBEDO = glow;
	EMISSION = glow * strength;
}