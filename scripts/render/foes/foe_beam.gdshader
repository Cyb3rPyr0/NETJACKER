shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Beams and streaks. The node's z axis runs along the beam, z scale is its length and x scale its full width.
// The quad turns about that axis to face the camera.

uniform vec3 colour : source_color = vec3(1.0, 0.3, 0.2);
// 0 laser, 1 blade cut, 2 tether, 3 streak, 4 pillar, 5 sight line, 6 lightning, 7 aiming laser.
uniform int kind = 0;
uniform float power = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;

varying float len;
varying float wide;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 ahead = MODEL_MATRIX[2].xyz;
	len = length(ahead);
	wide = length(MODEL_MATRIX[0].xyz);
	ahead /= max(len, 0.0001);
	vec3 side = cross(ahead, CAMERA_POSITION_WORLD - centre);
	side = length(side) < 0.0001 ? INV_VIEW_MATRIX[0].xyz : normalize(side);
	VERTEX = centre + ahead * len * (0.5 - UV.y) + side * length(MODEL_MATRIX[0].xyz) * (UV.x - 0.5);
}

float hash(float n) { return fract(sin(n * 91.345 + seed * 17.0) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void fragment() {
	float along = 1.0 - UV.y;
	float m = along * len;
	float x = (UV.x - 0.5) * 2.0;
	float ax = abs(x);
	vec3 hot = mix(colour, vec3(1.0), 0.8);
	vec3 ink = colour * 0.12;
	float tick = floor(TIME * 24.0);
	vec3 c = vec3(0.0);
	float solid = 0.0;
	float ends = smoothstep(0.0, 0.4, m) * smoothstep(0.0, 0.4, len - m);

	if (kind == 0 || kind == 4) {
		float flow = kind == 4 ? -1.0 : 1.0;
		float f = m * flow;
		float wob = (n1(f * 1.6 - TIME * 22.0) - 0.5) * 0.12 + 0.03 * sin(f * 5.0 - TIME * 40.0);
		float pulse = pow(fract(f * 0.22 - TIME * 3.2), 6.0);
		float body = (0.42 + wob + pulse * 0.08) * power;
		float core = body * ((kind == 4 ? 0.22 : 0.18) + 0.06 * n1(f * 3.0 - TIME * 30.0));
		float halo = pow(clamp(1.0 - ax, 0.0, 1.0), 1.6) * 0.9 * power;
		c = colour * halo * (0.8 + 0.5 * pulse);
		// Outer shell scrolls along the beam.
		float shell = n1(f * 1.1 - TIME * 14.0 + x * 2.0);
		float s1 = sin(f * 2.2 - TIME * 16.0) * 0.62 * power;
		float s2 = sin(f * 1.7 - TIME * 12.0 + 2.0) * 0.7 * power;
		float strand = max(1.0 - smoothstep(0.02, 0.06, abs(x - s1)), 1.0 - smoothstep(0.015, 0.05, abs(x - s2)));
		strand *= step(0.35, n1(f * 0.8 - TIME * 6.0 + 9.0));
		c += mix(colour, hot, 0.5) * strand * power;
		c += colour * shell * 0.25 * power * (1.0 - ax);
		if (ax < core) { c = vec3(1.0) * 1.35; solid = 1.0; }
		else if (ax < body) {
			float lane = floor(x * max(8.0, wide * 4.0));
			float streak = smoothstep(0.55, 0.82, n1(f * 0.9 - TIME * 22.0 + lane * 7.0));
			c = mix(colour * 1.3, hot, streak * 0.55 + pulse * 0.35); solid = 1.0;
		} else if (ax < body + 0.05 * power) { c = ink; solid = 0.8; }
		if (kind == 4) { float top = 1.0 - smoothstep(0.55, 1.0, along); c *= top; solid *= top; }
	} else if (kind == 1) {
		// A cut: a lens of light that splits apart as it fades.
		float lens = pow(max(sin(along * 3.14159), 0.0), 0.3);
		float w = 0.42 * lens * (1.0 - age * age);
		c = colour * pow(clamp(1.0 - ax, 0.0, 1.0), 1.5) * lens * (1.0 - age) * 1.2;
		float split = abs(ax - (0.2 + age * 0.7) * lens);
		if (split < 0.07 * (1.0 - age) && lens > 0.2) { c = mix(colour, hot, 0.5); solid = 1.0; }
		if (ax < w * 0.4) { c = hot * 1.3; solid = 1.0; }
		else if (ax < w) { c = colour * 1.3; solid = 1.0; }
		else if (ax < w + 0.05 && w > 0.03) { c = ink; solid = 0.8; }
	} else if (kind == 2) {
		float wave = sin(m * 4.0 - TIME * 10.0) * 0.3;
		float bead = pow(fract(m * 0.5 - TIME * 2.5), 4.0);
		c = colour * pow(clamp(1.0 - ax, 0.0, 1.0), 1.5) * (0.6 + bead);
		float w = 0.16 + bead * 0.18;
		if (ax < w * 0.6) { c = hot; solid = 1.0; }
		else if (ax < w || abs(x - wave) < 0.07) { c = colour * 1.3; solid = 1.0; }
	} else if (kind == 3) {
		float w = pow(along, 1.3);
		float g = clamp(1.0 - ax / max(w, 0.01), 0.0, 1.0);
		c = mix(colour, hot, g * along * 0.6) * g * along * 1.1 * power;
		solid = g * along * 0.25 * power;
	} else if (kind == 5) {
		float dash = step(0.4, fract(m * 1.2 - TIME * 5.0));
		c = colour * clamp(1.0 - ax, 0.0, 1.0) * 0.5 * power;
		if (ax < 0.22 && dash > 0.5) { c = mix(colour, hot, 0.5); solid = 0.9 * power; }
	} else if (kind == 7) {
		// A thin, unbroken aiming laser with pulses running outward.
		float pulse = pow(fract(m * 0.35 - TIME * 4.0), 5.0);
		float w = (0.2 + pulse * 0.12) * power;
		c = colour * pow(clamp(1.0 - ax, 0.0, 1.0), 1.5) * (0.6 + pulse * 0.6);
		if (ax < w * 0.5) { c = mix(colour, hot, 0.5 + pulse * 0.5) * 1.3; solid = 1.0; }
		else if (ax < w) { c = colour * 1.3; solid = 1.0; }
		else if (ax < w + 0.1) { c = ink; solid = 0.7; }
	} else {
		float seg = m * 1.3;
		float i = floor(seg);
		float j0 = (hash(i + tick * 3.1) - 0.5) * 1.3;
		float j1 = (hash(i + 1.0 + tick * 3.1) - 0.5) * 1.3;
		float off = mix(j0, j1, fract(seg)) * ends;
		float d = abs(x - off);
		float k0 = (hash(i + tick * 5.7 + 40.0) - 0.5) * 1.5;
		float k1 = (hash(i + 41.0 + tick * 5.7) - 0.5) * 1.5;
		float d2 = abs(x - mix(k0, k1, fract(seg)) * ends);
		c = colour * (pow(clamp(1.0 - d * 1.4, 0.0, 1.0), 2.0) + 0.25 * (1.0 - ax)) * power;
		if (d2 < 0.04 * power) { c = mix(colour, hot, 0.5); solid = 1.0; }
		if (d < 0.08 * power) { c = hot * 1.3; solid = 1.0; }
		else if (d < 0.15 * power) { c = colour * 1.3; solid = 1.0; }
	}
	// Soft glow keeps some body so it still reads on pale floors.
	float soft = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0) * 0.4;
	if (solid < soft) { c *= 0.85; solid = soft; }
	ALBEDO = c;
	ALPHA = solid;
}
