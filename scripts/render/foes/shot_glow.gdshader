shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Light and trails of projectiles. Kinds 0-3 face the camera, 4-8 run along z with the head at +z, 9-10 lie flat.

uniform vec3 colour : source_color = vec3(1.0, 0.4, 0.2);
// 0 plasma, 1 goo, 2 neon, 3 pop, 4 flame tail, 5 ribbon, 6 data tail, 7 helix tail, 8 muzzle jet, 9 floor pool, 10 whirl.
uniform int kind = 0;
uniform float power = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;

varying float len;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	len = length(MODEL_MATRIX[2].xyz);
	if (kind < 4) {
		vec2 q = (UV - 0.5) * s;
		VERTEX = centre + INV_VIEW_MATRIX[0].xyz * q.x - INV_VIEW_MATRIX[1].xyz * q.y + INV_VIEW_MATRIX[2].xyz * s * 0.2;
	} else if (kind < 9) {
		vec3 ahead = MODEL_MATRIX[2].xyz / max(len, 0.0001);
		vec3 side = cross(ahead, CAMERA_POSITION_WORLD - centre);
		side = length(side) < 0.0001 ? INV_VIEW_MATRIX[0].xyz : normalize(side);
		VERTEX = centre + ahead * len * (0.5 - UV.y) + side * s * (UV.x - 0.5);
	} else {
		VERTEX = centre + MODEL_MATRIX[0].xyz * (UV.x - 0.5) + MODEL_MATRIX[2].xyz * (UV.y - 0.5);
	}
}

float hash(float n) { return fract(sin(n * 91.345 + seed * 17.0) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME + seed * 10.0;
	vec3 hot = mix(colour, vec3(1.0), 0.82);
	vec3 mid = mix(colour, hot, 0.4);
	vec3 ink = colour * 0.08;
	vec3 c = vec3(0.0);
	float solid = 0.0;
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 2.0);
	float along = 1.0 - UV.y;
	float x = p.x;
	float ax = abs(x);
	float m = along * len;

	if (kind == 0) {
		// Plasma: a burning core inside two spinning arcs.
		float e = 0.36 + 0.025 * sin(t * 22.0) + 0.02 * sin(a * 6.0 + t * 15.0);
		c = colour * halo * 1.3;
		float sw = a + t * 9.0;
		float arc = step(0.45, fract(sw / 3.14159)) * (1.0 - smoothstep(0.03, 0.06, abs(r - 0.56)));
		if (arc > 0.5) { c = mid * 1.2; solid = 0.9; }
		float core = length(p - vec2(-0.06, -0.07)) + 0.05 * sin(a * 3.0 - t * 12.0);
		if (core < e * 0.55) { c = hot * 1.3; solid = 1.0; }
		else if (r < e * 0.78) { c = mid * 1.2; solid = 1.0; }
		else if (r < e) { c = colour * 1.2; solid = 1.0; }
		else if (r < e + 0.08) { c = ink; solid = 0.95; }
	} else if (kind == 1) {
		// Goo: a wobbling blob with bubbles.
		float e = 0.5 + 0.07 * sin(a * 3.0 + t * 9.0) + 0.05 * sin(a * 5.0 - t * 7.0);
		c = colour * halo * 0.7;
		if (r < e) {
			c = colour * (p.y + p.x * 0.5 < 0.1 ? 1.1 : 0.7);
			vec2 b1 = p - vec2(0.15 * sin(t * 3.0), 0.18);
			vec2 b2 = p - vec2(0.22, -0.05 + 0.08 * cos(t * 4.0));
			if (abs(length(b1) - 0.1) < 0.03 || length(b2) < 0.06) c = mid;
			if (length((p - vec2(-0.18, -0.2)) * vec2(1.0, 1.5)) < 0.13) c = hot;
			solid = 1.0;
		} else if (r < e + 0.09) { c = ink; solid = 0.95; }
	} else if (kind == 2) {
		// Neon: a flickering sign diamond.
		float fl = 0.85 + 0.15 * step(0.2, hash(floor(t * 18.0)));
		vec2 q = abs(p);
		float d = q.x + q.y;
		float e = 0.52 + 0.04 * sin(t * 20.0);
		c = colour * halo * 1.4 * fl;
		float d2 = (abs(p.x + p.y) + abs(p.x - p.y)) * 0.707;
		if (abs(d2 - 0.62) < 0.035 && min(q.x, q.y) > 0.12) { c = mid; solid = 0.8; }
		if (d < e * 0.45) { c = hot * 1.3; solid = 1.0; }
		else if (d < e * 0.7) { c = colour * 0.5; solid = 1.0; }
		else if (d < e) { c = colour * 1.3 * fl; solid = 1.0; }
		else if (d < e + 0.1) { c = ink; solid = 0.95; }
	} else if (kind == 3) {
		// Pop: a ring flying out around a shrinking star.
		float g = 1.0 - pow(1.0 - age, 3.0);
		float ring = mix(0.25, 0.9, g);
		float w = 0.13 * (1.0 - age);
		float ang = a + seed * 6.28;
		float gap = step(0.25 * age + 0.02, fract(ang / 6.2832 * 5.0));
		c = colour * halo * (1.0 - age) * 1.2;
		float cell = (ang + 3.1416) / 6.2832 * 9.0;
		float sp = (1.0 - abs(fract(cell) - 0.5) * 2.0) * (0.25 + 0.5 * hash(floor(cell)));
		float star = (0.22 + sp) * clamp(1.0 - age * 1.8, 0.0, 1.0);
		if (abs(r - ring) < w && gap > 0.5) { c = r < ring ? colour * 1.25 : hot; solid = 1.0; }
		else if (abs(r - ring) < w + 0.05 && w > 0.03 && gap > 0.5) { c = ink; solid = 0.8; }
		if (r < star * 0.6) { c = hot * 1.3; solid = 1.0; }
		else if (r < star) { c = colour * 1.3; solid = 1.0; }
	} else if (kind == 4) {
		// Flame tail licking backward.
		float lick = n1(m * 5.0 + t * 25.0);
		float w = pow(along, 1.1) * (0.55 + 0.4 * lick);
		float d = abs(x + (n1(m * 3.0 + t * 14.0 + 7.0) - 0.5) * 0.5 * (1.0 - along)) / max(w, 0.01);
		c = colour * clamp(1.0 - ax, 0.0, 1.0) * along * 0.8;
		if (d < 0.4 && along > 0.45) { c = hot * 1.2; solid = 1.0; }
		else if (d < 0.75) { c = mix(colour, mid, along) * 1.2; solid = 1.0; }
		else if (d < 1.0) { c = colour * 0.8; solid = 0.9 * smoothstep(0.0, 0.3, along); c *= solid; }
	} else if (kind == 5) {
		// Ribbon: a clean tapering band with speed lines.
		float w = 0.5 * pow(along, 0.9);
		c = colour * clamp(1.0 - ax, 0.0, 1.0) * along * 0.7;
		float l1 = (1.0 - smoothstep(0.03, 0.07, abs(ax - 0.72))) * step(0.55, n1(m * 2.0 + t * 20.0 + sign(x) * 5.0)) * along;
		if (l1 > 0.3) { c = mid; solid = 0.8; }
		if (ax < w * 0.45 && along > 0.3) { c = hot; solid = 1.0; }
		else if (ax < w) { solid = 0.35 + 0.65 * along; c = colour * 1.2 * solid; }
		else if (ax < w + 0.12 && w > 0.08) { solid = 0.7 * along; c = ink * solid; }
	} else if (kind == 6) {
		// Data tail: falling blocks.
		vec2 g = vec2(floor(x * 2.5), floor(m * 5.0 + t * 20.0));
		vec2 f = fract(vec2(x * 2.5, m * 5.0 + t * 20.0));
		float h = hash(g.x * 7.0 + g.y * 1.3);
		c = colour * clamp(1.0 - ax, 0.0, 1.0) * along * 0.5;
		if (h < along * 1.1 - ax * 0.5 && f.x > 0.15 && f.y > 0.15) { solid = 0.4 + 0.6 * along; c = (h < 0.15 ? hot : colour * 1.2) * solid; }
	} else if (kind == 7) {
		// Helix tail: two strands around a core.
		float w = along;
		float s1 = sin(m * 6.0 + t * 22.0) * 0.6 * w;
		float d = min(abs(x - s1), abs(x + s1));
		c = colour * clamp(1.0 - ax, 0.0, 1.0) * along * 0.7;
		if (d < 0.12 * w + 0.02 && along > 0.1) { c = mid * 1.2; solid = 0.95; }
		if (ax < 0.3 * w * w) { c = hot * 1.2; solid = 1.0; }
	} else if (kind == 8) {
		// Muzzle jet, root at the tail end.
		float k = along;
		float life = 1.0 - age;
		vec2 q = vec2(x, (k - 0.12) * 1.1);
		float rr = length(q);
		float an = atan(q.x, q.y);
		float petal = floor(an / 0.55 + 0.5);
		float pf = abs(an / 0.55 - petal) * 2.0;
		float reach = abs(petal) < 0.5 ? 0.95 : (abs(petal) < 1.5 ? 0.55 + 0.2 * hash(petal + 3.0) : (abs(petal) < 2.5 ? 0.45 : 0.15));
		float e = (0.22 + reach * pow(1.0 - pf, 1.5)) * (0.4 + 0.6 * life);
		c = colour * clamp(1.0 - rr, 0.0, 1.0) * life;
		if (rr < e * 0.55) { c = hot * 1.3; solid = 1.0; }
		else if (rr < e * 0.8) { c = mid * 1.2; solid = 1.0; }
		else if (rr < e) { c = colour * 1.3; solid = 1.0; }
	} else if (kind == 9) {
		c = colour * halo * 0.8;
	} else {
		float s = fract(a / 6.2832 * 3.0 + t * 3.0 + r * 0.6);
		float band = smoothstep(0.45, 0.7, r) * (1.0 - smoothstep(0.9, 1.0, r));
		float k = s * s * band;
		c = colour * k * 1.1;
		if (k > 0.6) { c = hot; solid = 0.9; }
		else if (k > 0.35) { c = colour * 1.2; solid = 0.8; }
	}
	c *= power; solid *= power;
	float soft = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0) * 0.5;
	if (solid < soft) { c *= 0.9; solid = soft; }
	ALBEDO = c;
	ALPHA = clamp(solid, 0.0, 1.0);
}
