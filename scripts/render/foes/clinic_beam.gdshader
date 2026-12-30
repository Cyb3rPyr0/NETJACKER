shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Chief Surgeon effects, drawn solid with heavy ink so they read on the pale clinic floor.
// Kinds 0-4 run along z. Kinds 5-7 face the camera.

uniform vec3 colour : source_color = vec3(0.9, 0.05, 0.3);
uniform vec3 second : source_color = vec3(0.1, 0.8, 1.0);
// 0 incision, 1 guide line, 2 scan fan, 3 shock bolt, 4 infusion, 5 glint, 6 cross burst, 7 charge.
uniform int kind = 0;
uniform float power = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;

varying float len;
varying float wide;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	wide = length(MODEL_MATRIX[0].xyz);
	len = length(MODEL_MATRIX[2].xyz);
	if (kind >= 5) {
		vec2 q = (UV - 0.5) * wide;
		VERTEX = centre + INV_VIEW_MATRIX[0].xyz * q.x - INV_VIEW_MATRIX[1].xyz * q.y + INV_VIEW_MATRIX[2].xyz * wide * 0.25;
	} else {
		vec3 ahead = MODEL_MATRIX[2].xyz / max(len, 0.0001);
		vec3 side = cross(ahead, CAMERA_POSITION_WORLD - centre);
		side = length(side) < 0.0001 ? INV_VIEW_MATRIX[0].xyz : normalize(side);
		VERTEX = centre + ahead * len * (0.5 - UV.y) + side * wide * (UV.x - 0.5);
	}
}

float hash(float n) { return fract(sin(n * 91.345 + seed * 17.0) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }
float plus(vec2 p, float s, float w) { p = abs(p); return min(max(p.x - s, p.y - w), max(p.y - s, p.x - w)); }


void lay(inout vec4 o, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	float na = a + o.a * (1.0 - a);
	o.rgb = (c * a + o.rgb * o.a * (1.0 - a)) / max(na, 0.0001);
	o.a = na;
}
// A banded solid: d is 0 at the middle and 1 at the edge.
void band(inout vec4 o, float d, float ink_w, vec3 hot) {
	if (d < 0.3) lay(o, hot, 1.0);
	else if (d < 0.62) lay(o, mix(colour, hot, 0.35), 1.0);
	else if (d < 1.0) lay(o, colour, 1.0);
	else if (d < 1.0 + ink_w) lay(o, colour * 0.12, 1.0);
}

void fragment() {
	vec4 o = vec4(0.0);
	float along = 1.0 - UV.y;
	float m = along * len;
	float x = (UV.x - 0.5) * 2.0;
	float ax = abs(x);
	vec3 hot = mix(colour, vec3(1.0), 0.85);
	vec3 ink = colour * 0.12;
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float tick = floor(TIME * 20.0);

	if (kind == 0) {
		// An incision racing down the lane, then splitting into shards.
		float head = clamp(age * 5.0, 0.0, 1.1);
		float back = (head - along) * len;
		if (back < 0.0) discard;
		float life = clamp((age - 0.15) / 0.85, 0.0, 1.0);
		float taper = smoothstep(0.0, 1.5, m) * smoothstep(0.0, 1.5, len - m) * smoothstep(0.0, 1.2, back);
		float w = 0.42 * taper * (1.0 - life * life);
		lay(o, colour, (1.0 - ax) * taper * 0.45 * (1.0 - life));
		// Shards thrown off both sides.
		float cell = floor(m * 1.4);
		float f = fract(m * 1.4);
		float h = hash(cell + sign(x) * 3.0);
		float off = 0.35 + life * (0.3 + h * 0.3);
		float sh = abs(ax - off - (f - 0.5) * 0.2) / max(0.09 * (1.0 - abs(f - 0.5) * 2.0) * (1.0 - life), 0.001);
		if (h > 0.35 && life > 0.0) {
			if (sh < 1.0) lay(o, h > 0.7 ? second : colour, 1.0); else if (sh < 1.6) lay(o, ink, 0.9);
		}
		// Two edges peeling apart.
		float e = abs(ax - (0.25 + life * 0.6) * taper) / max(0.06 * (1.0 - life), 0.001);
		if (life > 0.02) band(o, e, 0.6, hot);
		if (w > 0.01) {
			float lane = floor(x * 10.0);
			float d = ax / w;
			band(o, d, 0.06 / w, hot);
			if (d > 0.3 && d < 1.0 && n1(m * 1.2 - TIME * 40.0 + lane * 5.0) > 0.7) lay(o, hot, 0.8);
		}
	} else if (kind == 1) {
		// Guide line with measuring ticks.
		float t2 = abs(fract(m * 2.0) - 0.5) * 0.5;
		float big = mod(floor(m * 2.0), 4.0) < 0.5 ? 0.9 : 0.5;
		lay(o, colour, (1.0 - ax) * 0.3);
		if (t2 < 0.04 && ax < big) lay(o, ink, 0.9);
		if (t2 < 0.02 && ax < big - 0.05) lay(o, colour, 1.0);
		float dash = step(0.35, fract(m * 0.8 - TIME * 4.0));
		if (ax < 0.26) lay(o, ink, 0.9);
		if (ax < 0.14) lay(o, dash > 0.5 ? hot : colour, 1.0);
	} else if (kind == 2) {
		// Scan fan, narrow at the root.
		float w = mix(0.08, 0.95, along);
		float d = ax / w;
		if (d > 1.05) discard;
		float sweep = fract(m * 0.5 - TIME * 3.0);
		float lines = step(0.8, fract(m * 4.0 - TIME * 8.0));
		lay(o, colour, 0.22 + 0.3 * pow(sweep, 4.0) + lines * 0.15);
		float ray = abs(fract(x / w * 2.5) - 0.5);
		if (ray < 0.04) lay(o, colour, 0.5);
		if (d > 0.9) lay(o, ink, 1.0);
		if (d > 0.93 && d < 1.0) lay(o, mix(colour, hot, 0.4), 1.0);
		if (ax * wide * 0.5 < 0.05) lay(o, hot, 1.0);
	} else if (kind == 3) {
		float ends = smoothstep(0.0, 0.6, m) * smoothstep(0.0, 0.6, len - m);
		float seg = m * 1.1;
		float i = floor(seg);
		float off = mix(hash(i + tick * 3.1) - 0.5, hash(i + 1.0 + tick * 3.1) - 0.5, fract(seg)) * 1.1 * ends;
		float s2 = m * 1.9 + 0.3;
		float j = floor(s2);
		float off2 = mix(hash(j + tick * 5.7 + 40.0) - 0.5, hash(j + 41.0 + tick * 5.7) - 0.5, fract(s2)) * 1.5 * ends;
		float d = abs(x - off);
		lay(o, colour, pow(clamp(1.0 - d * 1.3, 0.0, 1.0), 2.0) * 0.55);
		float d2 = abs(x - off2) / 0.06;
		if (d2 < 1.0) lay(o, second, 1.0); else if (d2 < 1.7) lay(o, ink, 0.9);
		band(o, d / 0.2, 0.25, hot);
	} else if (kind == 4) {
		// Infusion line: a tube with doses running along it.
		float wob = sin(m * 2.0 - TIME * 6.0) * 0.25;
		float d = abs(x - wob);
		float bead = pow(fract(m * 0.6 - TIME * 2.0), 3.0);
		lay(o, colour, clamp(1.0 - d, 0.0, 1.0) * 0.4);
		band(o, d / (0.2 + bead * 0.2), 0.4, hot);
	} else if (kind == 5) {
		// Four-point surgical glint.
		float g = sin(clamp(age, 0.0, 1.0) * 3.14159);
		if (age <= 0.0) g = 1.0;
		vec2 q = abs(p);
		float s1 = q.x / max(0.98 * g, 0.01) + q.y / max(0.16 * g, 0.01);
		float s2 = q.y / max(0.98 * g, 0.01) + q.x / max(0.16 * g, 0.01);
		vec2 q2 = abs(vec2(p.x + p.y, p.x - p.y)) * 0.707;
		float s3 = min(q2.x / max(0.6 * g, 0.01) + q2.y / 0.1, q2.y / max(0.6 * g, 0.01) + q2.x / 0.1);
		lay(o, colour, pow(clamp(1.0 - r, 0.0, 1.0), 2.0) * 0.6 * g);
		if (s3 < 1.0) lay(o, second, 1.0); else if (s3 < 1.25) lay(o, ink, 0.9);
		band(o, min(s1, s2), 0.18, hot);
	} else if (kind == 6) {
		// A medical cross bursting outward with a ring.
		float g = 1.0 - pow(1.0 - age, 3.0);
		float ring = mix(0.3, 0.92, g);
		float w = 0.07 * (1.0 - age);
		lay(o, colour, pow(clamp(1.0 - r, 0.0, 1.0), 1.5) * 0.6 * (1.0 - age));
		float seg = step(0.2, fract(a / 6.2832 * 8.0 + age));
		if (seg > 0.5 && w > 0.01) band(o, abs(r - ring) / w, 0.35, hot);
		float s = mix(0.3, 0.6, g) * (1.0 - smoothstep(0.6, 1.0, age));
		if (s > 0.02) {
			float d = plus(p, s, s * 0.36);
			if (d < -s * 0.16) lay(o, hot, 1.0);
			else if (d < 0.0) lay(o, colour, 1.0);
			else if (d < 0.035) lay(o, ink, 1.0);
		}
	} else {
		// Charge gathering: rings closing on a core.
		lay(o, colour, pow(clamp(1.0 - r, 0.0, 1.0), 1.5) * 0.6);
		for (int i = 0; i < 2; i++) {
			float k = fract(TIME * 2.0 + float(i) * 0.5);
			float ring = mix(0.95, 0.3, k);
			if (fract(a / 6.2832 * 4.0 + TIME + float(i) * 0.3) > 0.3) band(o, abs(r - ring) / 0.06, 0.6, hot);
		}
		float e = 0.32 + 0.04 * sin(TIME * 30.0) + 0.08 * pow(abs(cos(a * 3.0 + TIME * 5.0)), 6.0);
		band(o, r / e, 0.2, hot);
	}
	ALBEDO = o.rgb;
	ALPHA = o.a * clamp(power, 0.0, 1.0);
}
