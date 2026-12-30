shader_type spatial;
// Floor warnings and live hazards of themed enemies.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 colour : source_color = vec4(1.0, 0.3, 0.2, 1.0);
// 0 disc, 1 lane, 2 ring, 3 cone, 4 square.
uniform int shape = 0;
uniform float fill = 0.0;
uniform float live = 0.0;
uniform float fade = 1.0;
uniform vec2 extent = vec2(1.0);
uniform float inner = 0.8;
uniform float arc = 0.6;
uniform float churn = 0.0;
uniform float rails = 0.0;
uniform float gaps = 0.0;
// Seconds since it went live. Negative keeps the plain look.
uniform float age = -1.0;
// 0 plain, 1 lava, 2 water, 3 data, 4 field, 5 beam light, 6 storm.
uniform int style = 0;

varying vec2 at;

void vertex() {
	at = VERTEX.xz * 2.0;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 m = at * extent;
	float edge; float along; float r = length(at);
	float ang = atan(at.x, at.y);
	if (shape == 1) {
		edge = min(extent.x - abs(m.x), extent.y - abs(m.y));
		along = at.y * 0.5 + 0.5;
	} else if (shape == 4) {
		edge = min(extent.x - abs(m.x), extent.y - abs(m.y));
		along = max(abs(at.x), abs(at.y));
	} else if (shape == 2) {
		edge = min(1.0 - r, r - inner) * extent.x;
		along = 0.0;
		if (gaps > 0.0 && fract(ang / 6.2832 * gaps) < 0.35) discard;
	} else {
		edge = (1.0 - r) * extent.x;
		along = r;
		if (shape == 3) edge = min(edge, (arc - abs(ang)) * r * extent.x);
	}
	if (edge < 0.0) discard;
	float rim = 1.0 - smoothstep(0.06, 0.12, edge);
	float inside = step(along, fill);
	vec3 c = colour.rgb;
	vec3 hot = mix(c, vec3(1.0), 0.7);
	if (shape == 2) inside = fill;
	float a = 0.16 + inside * 0.3;
	if (age >= 0.0 && live <= 0.0 && shape != 2) {
		// Warnings: a moving pattern, a bright front and a pulse near the end.
		float pat;
		if (shape == 1) pat = step(0.6, fract((m.y - abs(m.x) * 0.8) * 0.7 - TIME * 2.5));
		else if (shape == 4) pat = step(0.5, fract((m.x + m.y) * 1.2 - TIME));
		else pat = step(0.7, fract(r * extent.x * 1.2 - TIME * 1.5));
		float span = shape == 1 ? extent.y * 2.0 : extent.x;
		float front = (1.0 - smoothstep(0.04, 0.14, abs(along - fill) * span)) * step(0.02, fill) * step(fill, 0.99);
		float halo = (1.0 - smoothstep(0.0, 0.6, edge)) * 0.3;
		a = 0.12 + halo + inside * (0.22 + pat * 0.18) + pat * 0.06;
		if (shape == 1 && extent.x > 1.8) a *= 0.65;
		if (shape == 0 && extent.x < 8.0) {
			float ticks = step(0.5, fract(ang / 6.2832 * 16.0 + TIME * 0.15)) * step(0.2, edge) * step(edge, 0.32);
			float cross_ = step(min(abs(m.x), abs(m.y)), 0.04) * step(r, 0.3) * step(0.8, extent.x);
			a = max(a, max(ticks * 0.6, cross_ * 0.7));
		}
		a = max(a, front * 0.85);
		c = mix(c, hot, front * 0.6);
		float late = smoothstep(0.7, 1.0, fill) * (0.5 + 0.5 * sin(TIME * 40.0));
		c = mix(c, hot, late * rim * 0.8);
		a += late * 0.12;
	}
	a = max(a, rim * 0.9);
	if (rails > 0.0) {
		float rail = 1.0 - smoothstep(0.05, 0.09, abs(abs(m.x) - extent.x * 0.6));
		float tie = step(0.8, fract(m.y * 1.4)) * step(abs(m.x), extent.x * 0.75);
		a = max(max(rail, tie * 0.6) * inside, 0.1 + rim * 0.4);
	}
	if (live > 0.0) {
		float n = noise(m * 2.2 + vec2(TIME * 1.5, -TIME * 2.5 * churn)) * 0.6 + noise(m * 5.0 - TIME * 2.0) * 0.4;
		float body = mix(0.75, 0.55 + 0.4 * step(0.5, n), step(0.01, abs(churn)));
		vec3 lc = mix(c, vec3(1.0), (shape == 2 ? 0.5 * smoothstep(inner, 1.0, r) : 0.35 * step(0.62, n) * step(0.01, abs(churn))));
		float la = max(body, rim);
		if (age >= 0.0) {
			float pop = clamp(1.0 - age / 0.18, 0.0, 1.0);
			float flow = shape == 1 ? m.y : -r * extent.x;
			if (shape == 2) {
				float k = clamp((r - inner) / max(1.0 - inner, 0.001), 0.0, 1.0);
				float jag = noise(vec2(ang * extent.x * 1.5, TIME * 6.0));
				lc = mix(c, hot, smoothstep(0.6, 0.95, k));
				la = clamp(k * 1.2 + jag * 0.4 - 0.2, 0.0, 1.0);
			} else if (style == 1) {
				float q = noise(m * 1.6 + vec2(0.0, -TIME * 0.8 * churn)) * 0.65 + noise(m * 4.0 + TIME * 0.7) * 0.35;
				float crust = step(q, 0.42) * smoothstep(0.1, 0.4, edge);
				lc = mix(mix(c, vec3(1.0, 0.85, 0.4), step(0.58, q) * 0.8), c * 0.25, crust);
				if (abs(q - 0.42) < 0.02) lc = hot;
				la = 0.95;
			} else if (style == 2) {
				vec2 f = shape == 1 ? vec2(m.x * 2.5, m.y * 0.5 - TIME * 5.0) : m * 1.5 + TIME;
				float q = noise(f) * 0.7 + noise(f * 2.3 + 5.0) * 0.3;
				float foam = step(0.74, q) + (1.0 - smoothstep(0.1, 0.3 + q * 0.3, edge));
				lc = mix(c * (0.5 + 0.3 * step(0.5, q)), mix(c, vec3(1.0), 0.6), clamp(foam, 0.0, 1.0) * 0.7);
				la = 0.85;
			} else if (style == 3) {
				vec2 cell = floor(m * 2.5);
				float q = hash(cell + floor(TIME * 14.0));
				vec2 g = fract(m * 2.5);
				float line = step(min(g.x, g.y), 0.1);
				lc = mix(c, hot, step(0.8, q) + line * 0.4);
				la = max(0.35 + 0.6 * q, max(rim, line * 0.8));
			} else if (style == 4) {
				float d = r * extent.x;
				float w = fract(d * 0.35 - TIME * churn * 0.8 + ang / 6.2832 * 3.0);
				float arms = smoothstep(0.75, 0.95, w);
				lc = mix(c, hot, arms * 0.5);
				la = max(0.06 + arms * 0.4, rim * 0.6) * smoothstep(0.0, 2.0, d);
			} else if (style == 5) {
				float k = 1.0 - abs(at.x);
				lc = mix(c, hot, k * k * 0.6);
				la = max(k * k * 0.8 + 0.1 * n, rim * 0.5);
			} else if (style == 6) {
				float w = fract(ang / 6.2832 * 4.0 - TIME * 2.0 + r * 1.5);
				lc = mix(c, hot, step(0.85, w) * 0.6);
				la = max(0.35 + w * 0.6, rim);
			} else {
				float burst = shape == 1 ? noise(vec2(m.x * 4.0, flow * 0.6 - TIME * 12.0)) : noise(vec2(ang * 4.0, flow * 1.5 - TIME * 8.0));
				if (shape == 4) burst = n;
				lc = mix(c, hot, (1.0 - along) * 0.4 + step(0.6, burst) * 0.35);
				la = max(0.5 + 0.4 * step(0.45, burst) + (1.0 - smoothstep(0.0, 0.5, edge)) * 0.3, rim);
			}
			if (style == 4) pop = 0.0;
			if (style == 5) pop *= 0.3;
			lc = mix(lc, hot, pop * 0.8);
			la = mix(la, 1.0, pop * 0.7);
		}
		c = lc;
		a = (style == 4 && age >= 0.0) ? la : mix(a, la, live);
	}
	ALBEDO = c * 1.3;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
