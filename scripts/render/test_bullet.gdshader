shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Player bullets. The node's z axis is the flight line, z scale the length, x scale the full width.
// The nose sits 0.9 of the way along.

uniform vec3 core_color : source_color = vec3(0.9, 1.0, 1.0);
uniform vec3 body_color : source_color = vec3(0.12, 0.72, 0.86);
uniform vec3 twist_color : source_color = vec3(0.8, 0.5, 1.0);
uniform vec3 ink_color : source_color = vec3(0.012, 0.012, 0.031);
// 0 pistol, 1 smg, 2 rifle, 3 heavy, 4 pellet.
uniform int kind = 0;
// 0 plain, 1 homing, 2 piercing.
uniform int twist = 0;
uniform float glow = 1.0;
uniform float flown = 100.0;
uniform float fade = 1.0;

varying float len;
varying float wide;
varying float pad;
varying float seed;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 ahead = MODEL_MATRIX[2].xyz;
	len = length(ahead);
	wide = length(MODEL_MATRIX[0].xyz);
	ahead /= max(len, 0.0001);
	vec3 side = normalize(cross(ahead, CAMERA_POSITION_WORLD - centre));
	seed = fract(dot(ahead, vec3(3.7, 5.1, 9.3)));
	// Draw past the bolt so the glow can finish at the nose, tail and sides.
	pad = max(wide * 0.95, 0.5);
	float span_z = len + pad * 2.0;
	float span_x = wide + pad * 2.0;
	VERTEX = centre + ahead * span_z * (0.5 - UV.y) + side * span_x * (UV.x - 0.5);
}

float hash(float n) { return fract(sin(n * 91.345 + seed * 17.0) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void fragment() {
	float span_z = len + pad * 2.0;
	float span_x = wide + pad * 2.0;
	// Metres behind the nose and across from the axis. The padded quad keeps the same nose.
	float back = UV.y * span_z - pad - len * 0.1;
	float x = (UV.x - 0.5) * span_x;
	float ax = abs(x);
	if (back > flown) discard;
	float tail = len * 0.9;
	float k = clamp(1.0 - back / tail, 0.0, 1.0);
	float t = TIME + seed * 9.0;
	vec3 body = body_color;
	vec3 mid = mix(body, core_color, 0.45);
	vec3 ink = mix(ink_color, body, 0.12);

	float r = 0.1; float head = 0.45; float point = 0.5;
	if (kind == 1) { r = 0.075; head = 0.34; point = 0.6; }
	if (kind == 2) { r = 0.085; head = 0.75; point = 1.0; }
	if (kind == 3) { r = 0.15; head = 0.6; point = 0.55; }
	if (kind == 4) { r = 0.085; head = 0.24; point = 0.3; }
	if (twist == 2) { point = 1.0; head *= 1.3; }

	// Head: a rounded or pointed slug.
	float nose = r * (1.0 + point * 1.8);
	float u = clamp(back / nose, 0.0, 1.0);
	float front = mix(sqrt(1.0 - (1.0 - u) * (1.0 - u)), u, point * 0.7);
	float rear = clamp(1.0 - (back - nose) / head, 0.0, 1.0);
	float w = back < 0.0 ? 0.0 : r * front * pow(rear, 0.6);

	// Trail.
	float flick = 0.8 + 0.4 * n1(back * 6.0 - t * 60.0);
	float tw = back < nose ? 0.0 : r * 0.95 * pow(k, 1.1) * flick;

	float reach = length(vec2(ax, max(max(-back, back - head), 0.0) * 0.6)) / (wide * 0.5);
	float halo = pow(clamp(1.0 - reach, 0.0, 1.0), 2.0) * (0.35 + 0.65 * k);
	vec3 c = body * halo * glow;
	float solid = 0.0;

	if (ax < tw) {
		solid = 0.45 + 0.55 * k;
		c = mix(body, mid, k * k * (1.0 - ax / tw)) * 1.2 * solid;
	}
	// Speed lines beside the trail.
	float lane = r * 1.9 + 0.03;
	if (kind != 4 && abs(ax - lane) < 0.016 && n1(back * 3.0 - t * 40.0 + sign(x) * 4.0) > 0.55 && back > 0.2) {
		solid = k; c = mid * solid;
	}
	if (kind == 2 && back > 0.3) {
		// Rings shed by a fast round.
		float q = fract(back * 1.6 - t * 12.0);
		float ring = abs(length(vec2((q - 0.5) * 2.2, x / (r * 2.6))) - 0.8);
		if (ring < 0.12 && k > 0.3) { solid = k * 0.9; c = mid * solid; }
	}
	if (kind == 3) {
		// Shock cone and a spiral wake.
		float cone = abs(ax - (back + 0.05) * 0.9);
		if (back > -0.05 && back < 0.35 && cone < 0.03 * (1.0 - back / 0.35) + 0.008) { c = mid * 1.2; solid = 1.0; }
		float s = sin(back * 7.0 - t * 50.0) * r * 1.5 * k;
		if (back > 0.3 && abs(x - s) < 0.025 * k + 0.005) { solid = k; c = mid * solid; }
	}
	if (twist == 1 && back > 0.1) {
		float s = sin(back * 8.0 - t * 40.0) * r * 1.8 * k;
		if (min(abs(x - s), abs(x + s)) < 0.022) { solid = k; c = twist_color * solid; }
	}
	if (twist == 2 && back > 0.1 && back < 0.6) {
		float v = abs(ax - fract(back * 4.0) * 0.25 - r);
		if (v < 0.02) { c = core_color; solid = 1.0; }
	}
	if (w > 0.005) {
		if (ax < w * 0.55) { c = core_color * 1.25; solid = 1.0; }
		else if (ax < w * 0.8) { c = mid * 1.2; solid = 1.0; }
		else if (ax < w) { c = body * 1.25; solid = 1.0; }
		else if (ax < w + 0.03) { c = ink; solid = 0.9; }
	}
	float soft = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0) * 0.45;
	if (solid < soft) { c *= 0.9; solid = soft; }
	ALBEDO = c * fade;
	ALPHA = solid * fade;
}
