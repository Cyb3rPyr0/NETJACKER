shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Drawn energy bolt: white core, blue body, ink line, soft blue glow.
// The node's z axis is the flight line, its z scale the length and its x scale the width. It turns about that line to face the camera.

uniform vec3 core_color : source_color = vec3(0.88, 1.0, 1.0);
uniform vec3 body_color : source_color = vec3(0.12, 0.72, 0.86);
uniform vec3 ink_color : source_color = vec3(0.012, 0.012, 0.031);
uniform float glow = 0.75;
// Metres flown. Hides the tail that would still be inside the barrel.
uniform float flown = 100.0;

const float TAIL = 0.16;
const float NOSE = 0.84;

varying float size;
varying float seed;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 ahead = MODEL_MATRIX[2].xyz;
	size = length(ahead);
	ahead /= max(size, 0.0001);
	vec3 side = normalize(cross(ahead, CAMERA_POSITION_WORLD - centre));
	seed = fract(dot(ahead, vec3(3.7, 5.1, 9.3)));
	VERTEX = centre + ahead * size * (0.5 - UV.y) + side * length(MODEL_MATRIX[0].xyz) * (UV.x - 0.5);
}

void fragment() {
	float along = 1.0 - UV.y;
	float across = abs(UV.x - 0.5) * 2.0;
	if ((NOSE - along) * size > flown) {
		discard;
	}
	float t = clamp((along - TAIL) / (NOSE - TAIL), 0.0, 1.0);
	float inside = step(TAIL, along) * step(along, NOSE);
	// Redrawn a few times a second, like inked frames.
	float wobble = 1.0 + 0.16 * sin(along * 34.0 + floor(TIME * 24.0) * 2.3 + seed * 20.0);
	float shape = pow(t, 0.8) * sqrt(max(1.0 - pow(max(t - 0.72, 0.0) / 0.28, 2.0), 0.0));
	float half_width = 0.30 * shape * wobble;

	float reach = length(vec2(across, max(max(TAIL + 0.25 - along, along - NOSE + 0.08), 0.0) * 2.6));
	float halo = pow(clamp(1.0 - reach, 0.0, 1.0), 2.0) * glow;
	vec3 color = body_color * halo;
	float solid = 0.0;
	if (inside > 0.5 && half_width > 0.02) {
		if (across < half_width * 0.5) {
			color = core_color;
			solid = 1.0;
		} else if (across < half_width) {
			color = body_color * 1.15;
			solid = 1.0;
		} else if (across < half_width + 0.07) {
			color = mix(ink_color, body_color, 0.18);
			solid = 0.85;
		}
	}
	ALBEDO = color;
	ALPHA = solid;
}
