shader_type spatial;
// Drawn ring that races over the floor to show how far a blast reaches.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 hot : source_color = vec3(1.0, 0.86, 0.45);
uniform vec3 body : source_color = vec3(0.98, 0.45, 0.08);
uniform vec3 ink_color : source_color = vec3(0.03, 0.012, 0.006);
uniform float age = 0.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float front = mix(0.25, 0.93, 1.0 - pow(1.0 - age, 3.0));
	float jag = 0.025 * sin(a * 13.0 + seed) + 0.018 * sin(a * 29.0 - seed * 2.0);
	float thick = 0.17 * (1.0 - age) * (0.75 + 0.25 * sin(a * 7.0 + seed * 3.0));
	float back = front + jag - r;
	vec3 color = body * 0.30 * (1.0 - age) * (1.0 - age) * step(r, front);
	float solid = 0.0;
	if (back > 0.0 && back < thick) {
		color = back < thick * 0.45 ? hot : body;
		solid = 1.0;
	} else if (back > -0.018 && back < thick + 0.018 && thick > 0.02) {
		color = ink_color;
		solid = 0.9;
	}
	ALBEDO = color;
	ALPHA = solid;
}
