shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Drawn flash: a spiky star with a white middle, blue points, ink line and soft glow. Always faces the camera.

uniform vec3 core_color : source_color = vec3(0.88, 1.0, 1.0);
uniform vec3 body_color : source_color = vec3(0.12, 0.72, 0.86);
uniform vec3 ink_color : source_color = vec3(0.012, 0.012, 0.031);
uniform float age = 0.0;
uniform float turn = 0.0;
uniform float points = 4.0;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec2 corner = (UV - 0.5) * length(MODEL_MATRIX[0].xyz);
	VERTEX = centre + INV_VIEW_MATRIX[0].xyz * corner.x - INV_VIEW_MATRIX[1].xyz * corner.y;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float angle = atan(p.y, p.x) + turn;
	float spike = pow(abs(cos(angle * points * 0.5)), 5.0);
	float small_spike = 0.5 * pow(abs(sin(angle * points * 0.5)), 7.0);
	float edge = mix(0.16, 0.66, max(spike, small_spike)) * (1.0 - age * age);
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 2.2) * (1.0 - age) * 0.8;
	vec3 color = body_color * halo;
	float solid = 0.0;
	if (r < edge * 0.5) {
		color = core_color;
		solid = 1.0;
	} else if (r < edge) {
		color = body_color * 1.15;
		solid = 1.0;
	} else if (r < edge + 0.05 && age < 0.75) {
		color = mix(ink_color, body_color, 0.18);
		solid = 0.85;
	}
	ALBEDO = color;
	ALPHA = solid;
}
