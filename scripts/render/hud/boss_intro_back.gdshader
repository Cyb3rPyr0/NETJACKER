shader_type canvas_item;
// The backdrop of a boss intro. `style` picks the boss.

#include "res://scripts/render/hud/boss_intro_wipe.gdshaderinc"

uniform vec3 second : source_color = vec3(1.0, 0.8, 0.3);
// 1 at the moment the boss lands, fading to 0.
uniform float hit = 0.0;
// 0 before the boss lands, 1 after.
uniform float lit = 0.0;
// How fast the backdrop rushes past.
uniform float rush = 0.0;
uniform float travel = 0.0;
uniform vec2 jolt = vec2(0.0);
// Where the title sits, so the backdrop stays calm behind it.
uniform vec2 calm = vec2(0.7, 0.5);

float box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return max(d.x, d.y);
}

float rays(vec2 q, float n, float turn) {
	return step(0.5, fract(atan(q.y, q.x) / 6.2831853 * n + turn));
}

vec3 forge(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = mix(vec3(0.05, 0.03, 0.03), vec3(0.32, 0.08, 0.02), smoothstep(0.1, 1.0, uv.y));
	// Furnace pillars.
	float col = fract(p.x * 3.0);
	float pillar = step(0.82, col);
	c *= 1.0 - pillar * 0.45;
	c += vec3(0.5, 0.16, 0.03) * step(0.80, col) * (1.0 - pillar) * uv.y * 0.6;
	// Heat and smoke rising.
	float smoke = fbm(vec2(p.x * 3.0, p.y * 2.5 + t * 0.7));
	c += vec3(0.55, 0.18, 0.03) * smoothstep(0.45, 0.9, smoke) * smoothstep(0.2, 1.0, uv.y) * 0.8;
	c += tint * 0.35 * exp(-r * 3.0) * (0.4 + lit * 0.6 + hit);
	c += tint * 0.07 * rays(q, 14.0, t * 0.05) * exp(-r * 1.6) * lit;
	// Molten floor.
	float edge = 0.8 + 0.012 * sin(p.x * 9.0 + t * 2.0);
	if (uv.y > edge) {
		float depth = (uv.y - edge) / (1.0 - edge);
		vec2 f = vec2(q.x / (depth + 0.35) * 3.0, depth * 5.0);
		float crack = abs(fbm(f + vec2(0.0, t * 0.1)) - 0.5);
		float glow = (1.0 - smoothstep(0.01, 0.05 + hit * 0.05, crack)) * (0.25 + lit * 0.75);
		c = mix(vec3(0.08, 0.05, 0.05), mix(tint, second, glow * 0.6), glow);
		c += tint * exp(-abs(q.x) * 2.5) * (0.3 + hit);
	}
	c += second * (1.0 - smoothstep(0.0, 0.006, abs(uv.y - edge))) * 0.7;
	return c;
}

vec3 market(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = mix(vec3(0.06, 0.02, 0.12), vec3(0.28, 0.05, 0.28), smoothstep(0.0, 0.8, uv.y));
	c += tint * 0.3 * exp(-r * 2.6) * (0.3 + lit * 0.7 + hit);
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float x = p.x * (9.0 - fi * 3.5) + fi * 3.7 + t * 0.03 * (fi + 1.0);
		float id = floor(x);
		float h = hash(vec2(id, fi));
		float top = 0.18 + fi * 0.2 + h * 0.3;
		float fx = fract(x);
		if (uv.y > top && uv.y < 0.8) {
			c = mix(vec3(0.13, 0.05, 0.2), vec3(0.06, 0.03, 0.11), fi);
			vec2 w = vec2(fx * 5.0, uv.y * 40.0);
			float win = step(0.72, hash(floor(w) + id * 7.0)) * step(0.3, fract(w.x)) * step(0.4, fract(w.y));
			c += mix(second, vec3(1.0, 0.7, 0.3), hash(vec2(id, 9.0))) * win * (0.25 + fi * 0.2);
			// Neon signs switch on one by one.
			if (i == 1 && h > 0.3) {
				vec2 s = vec2((fx - 0.5) / 5.5, uv.y - top - 0.12);
				float d = box(s, vec2(0.018, 0.08));
				float on = step(h * 0.7, t) * (0.75 + 0.25 * step(0.1, hash(vec2(id, floor(t * 12.0)))));
				vec3 n = mix(tint, second, step(0.65, h));
				c += n * on * ((1.0 - smoothstep(0.0, 0.006, abs(d))) * 0.9 + exp(-max(d, 0.0) * 40.0) * 0.25);
				c += n * on * step(d, -0.006) * step(0.5, fract(s.y * 30.0)) * 0.5;
			}
		}
	}
	if (uv.y >= 0.8) {
		float k = (uv.y - 0.8) / 0.2;
		float streak = noise(vec2(p.x * 22.0, uv.y * 30.0 - t * 2.0));
		c = vec3(0.07, 0.03, 0.12) + mix(tint, second, step(0.5, noise(vec2(p.x * 5.0, 1.0)))) * smoothstep(0.5, 0.9, streak) * (1.0 - k) * 0.6;
	}
	c += tint * (1.0 - smoothstep(0.0, 0.004, abs(uv.y - 0.8)));
	return c;
}

vec3 vault(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = vec3(0.02, 0.04, 0.09);
	vec2 g = abs(fract(p * 10.0) - 0.5);
	c += tint * 0.08 * step(0.47, max(g.x, g.y));
	// Falling code.
	vec2 cell = p * vec2(40.0, 28.0);
	vec2 id = floor(cell);
	float sp = 6.0 + hash(vec2(id.x, 1.0)) * 14.0;
	float head = fract((id.y - t * sp) / 28.0 + hash(vec2(id.x, 2.0)));
	float tail = smoothstep(0.55, 1.0, head);
	vec2 f = fract(cell);
	float bit = step(0.45, hash(floor(f * vec2(3.0, 4.0)) + id * 3.1 + floor(t * 6.0 + hash(id) * 9.0)));
	bit *= step(0.15, f.x) * step(f.x, 0.85) * step(0.1, f.y) * step(f.y, 0.9);
	c += mix(tint, second, step(0.96, head)) * tail * bit * 0.55;
	// Rings of data around the core.
	float a = atan(q.y, q.x) / 6.2831853;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float ring = 1.0 - smoothstep(0.004, 0.008 + fi * 0.004, abs(r - (0.3 + fi * 0.09)));
		float dash = step(0.35, fract(a * (12.0 + fi * 8.0) + t * (mod(fi, 2.0) * 2.0 - 1.0) * 0.8));
		c += tint * ring * dash * 0.45 * (0.3 + lit * 0.7);
	}
	c += tint * 0.3 * exp(-r * 3.0) * (0.5 + lit * 0.5 + hit);
	c *= 0.9 + 0.1 * step(0.5, fract(uv.y * 180.0));
	return c;
}

vec3 clinic(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = mix(vec3(0.04, 0.13, 0.18), vec3(0.02, 0.06, 0.1), uv.y);
	vec2 g = abs(fract(p * 16.0) - 0.5);
	vec2 g2 = abs(fract(p * 4.0) - 0.5);
	c += tint * 0.06 * step(0.46, max(g.x, g.y)) + tint * 0.1 * step(0.49, max(g2.x, g2.y));
	// A great cross behind the surgeon, beating.
	float beat = exp(-fract(t * 1.4) * 6.0);
	vec2 s = q / (1.0 + beat * 0.04 + hit * 0.1);
	float cross_d = min(box(s, vec2(0.11, 0.33)), box(s, vec2(0.33, 0.11)));
	c += tint * (1.0 - smoothstep(0.0, 0.004, cross_d)) * (0.12 + beat * 0.08) * (0.4 + lit * 0.6);
	c += tint * (1.0 - smoothstep(0.0, 0.006, abs(cross_d))) * 0.6;
	c += tint * 0.25 * exp(-r * 3.0) * (0.5 + lit * 0.5 + hit);
	// Lamp cone from above.
	float cone = 1.0 - smoothstep(0.1, 0.16 + uv.y * 0.35, abs(q.x));
	c += second * cone * 0.07 * (1.0 - uv.y * 0.6);
	return c;
}

vec3 sewer(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = vec3(0.03, 0.05, 0.04);
	// Brick tunnel receding behind the beast.
	vec2 s = q + vec2(0.0, 0.05);
	float d = length(vec2(s.x, min(s.y, 0.0) * 1.1));
	float z = 0.5 / max(d, 0.05);
	float a = s.y < 0.0 ? atan(s.y, s.x) : (s.x < 0.0 ? -3.14159 - s.y * 2.0 : s.y * 2.0);
	vec2 b = vec2(a * 6.0 + mod(floor(z * 6.0), 2.0) * 0.5, z * 6.0);
	vec2 f = fract(b);
	float mortar = step(0.08, f.x) * step(0.12, f.y);
	float near = smoothstep(0.08, 0.8, d);
	c = mix(vec3(0.02, 0.03, 0.02), vec3(0.16, 0.15, 0.1) * (0.6 + 0.5 * hash(floor(b))), near * (0.4 + 0.6 * mortar));
	c += tint * 0.12 * smoothstep(0.55, 0.8, fbm(b * 0.7)) * near;
	c += tint * 0.45 * exp(-d * 4.0) * (0.5 + lit * 0.5 + hit);
	c += tint * 0.06 * rays(q, 10.0, t * 0.04) * exp(-r * 2.0) * lit;
	// Sludge.
	float edge = 0.8 + 0.008 * sin(p.x * 14.0 + t * 3.0);
	if (uv.y > edge) {
		float k = (uv.y - edge) / 0.2;
		vec2 w = vec2(q.x, (uv.y - 0.86) * 5.0);
		float ripple = sin(length(w) * 30.0 - t * 7.0) * 0.5 + 0.5;
		float n = fbm(vec2(p.x * 4.0 / (k + 0.4), k * 6.0 + t * 0.5));
		c = mix(vec3(0.05, 0.12, 0.1), vec3(0.1, 0.25, 0.18), n);
		c += tint * smoothstep(0.75, 1.0, ripple) * exp(-length(w) * 2.5) * (0.35 + hit);
		c += tint * 0.2 * exp(-abs(q.x) * 4.0) * (1.0 - k);
	}
	c += tint * (1.0 - smoothstep(0.0, 0.005, abs(uv.y - edge))) * 0.6;
	return c;
}

vec3 transit(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = mix(vec3(0.04, 0.06, 0.12), vec3(0.1, 0.14, 0.24), smoothstep(0.0, 0.75, uv.y));
	// Tunnel wall rushing past.
	float x = p.x + travel;
	float bay = fract(x * 1.6);
	float blur = 0.02 + rush * 0.3;
	float lamp = smoothstep(0.1, 0.1 + blur, bay) * (1.0 - smoothstep(0.4, 0.4 + blur, bay));
	c += second * lamp * (1.0 - smoothstep(0.008, 0.014, abs(uv.y - 0.14))) * 0.9;
	c += second * lamp * exp(-abs(uv.y - 0.14) * 14.0) * 0.2;
	c *= 1.0 - 0.4 * (1.0 - smoothstep(0.0, 0.05 + rush * 0.1, abs(bay - 0.75)));
	c += vec3(0.1, 0.2, 0.4) * step(abs(uv.y - 0.42), 0.03);
	c += tint * 0.6 * step(abs(uv.y - 0.47), 0.006);
	// Speed lines.
	float row = floor(uv.y * 60.0);
	float h = hash(vec2(row, 4.0));
	float line = fract(p.x * 0.6 + travel * (0.6 + h) + h * 7.0);
	c += vec3(0.7, 0.8, 1.0) * step(0.6, h) * smoothstep(0.7, 1.0, line) * (0.15 + rush * 0.6);
	c += tint * 0.3 * exp(-r * 3.0) * (0.5 + lit * 0.5 + hit);
	if (uv.y > 0.8) {
		float k = (uv.y - 0.8) / 0.2;
		c = vec3(0.07, 0.07, 0.09);
		float sleeper = step(0.55, fract((p.x + travel) * 8.0));
		c += vec3(0.08, 0.07, 0.06) * sleeper * step(0.2, k) * step(k, 0.75);
		c += vec3(0.5, 0.52, 0.58) * (step(abs(k - 0.3), 0.03) + step(abs(k - 0.65), 0.04));
	}
	// Warning stripes along the top and bottom.
	float band = step(uv.y, 0.04) + step(0.96, uv.y);
	float stripe = step(0.5, fract((p.x + uv.y) * 14.0 + t * 1.5));
	c = mix(c, mix(vec3(0.05), second, stripe), band);
	return c;
}

vec3 casino(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = mix(vec3(0.2, 0.02, 0.12), vec3(0.06, 0.01, 0.08), smoothstep(0.0, 1.0, r));
	float a = atan(q.y, q.x) / 6.2831853;
	c += tint * 0.12 * rays(q, 18.0, travel * 0.3) * (0.5 + lit * 0.5);
	// Roulette wheel.
	float seg = (a + travel * 0.15) * 24.0;
	float id = mod(floor(seg), 24.0);
	vec3 pocket = id < 0.5 ? vec3(0.05, 0.5, 0.25) : (mod(id, 2.0) < 0.5 ? vec3(0.6, 0.05, 0.12) : vec3(0.06, 0.04, 0.08));
	float wheel = step(0.3, r) * step(r, 0.43);
	c = mix(c, pocket * 0.8, wheel * 0.85);
	c += second * wheel * step(fract(seg), 0.06) * 0.6;
	c += second * ((1.0 - smoothstep(0.004, 0.008, abs(r - 0.3))) + (1.0 - smoothstep(0.006, 0.012, abs(r - 0.43)))) * 0.8;
	c += second * 0.5 * (1.0 - smoothstep(0.002, 0.005, abs(r - 0.47)));
	c += tint * 0.35 * exp(-r * 3.5) * (0.5 + lit * 0.5 + hit);
	// Marquee bulbs chasing round the edge.
	vec2 e = vec2(min(uv.x, 1.0 - uv.x) * aspect, min(uv.y, 1.0 - uv.y));
	float along = e.x < e.y ? p.y : p.x;
	float across = min(e.x, e.y) - 0.035;
	vec2 bulb = vec2((fract(along * 16.0) - 0.5) / 16.0, across);
	float on = step(mod(floor(along * 16.0) + floor(t * 10.0), 3.0), 0.5);
	float bd = length(bulb);
	c += mix(tint, second, on) * ((1.0 - smoothstep(0.008, 0.011, bd)) * (0.35 + on * 0.8) + exp(-bd * 60.0) * on * 0.5);
	return c;
}

vec3 station(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = vec3(0.015, 0.02, 0.05);
	c += vec3(0.12, 0.06, 0.2) * smoothstep(0.4, 0.9, fbm(p * 2.0 + 4.0));
	c += vec3(0.02, 0.1, 0.2) * smoothstep(0.45, 0.9, fbm(p * 3.0 + 11.0));
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 g = p * (30.0 + fi * 30.0) + vec2(t * (0.4 - fi * 0.2), 0.0);
		vec2 id = floor(g);
		float h = hash(id + fi * 13.0);
		vec2 o = fract(g) - 0.5 - (vec2(hash(id + 1.0), hash(id + 2.0)) - 0.5) * 0.6;
		c += vec3(0.9, 0.95, 1.0) * step(0.85, h) * (1.0 - smoothstep(0.02, 0.1, length(o))) * (0.6 + 0.4 * sin(t * 5.0 + h * 90.0));
	}
	// Warp streaks.
	float a = atan(q.y, q.x) / 6.2831853 * 90.0;
	float h = hash(vec2(floor(a), 5.0));
	float s = fract(r * 1.5 - travel * (1.0 + h) + h * 5.0);
	c += second * step(0.6, h) * smoothstep(0.6, 1.0, s) * (1.0 - smoothstep(0.1, 0.3, abs(fract(a) - 0.5))) * rush * smoothstep(0.05, 0.4, r);
	// Planet below.
	vec2 pc = vec2(focus.x * aspect - 0.2, 2.25);
	float pd = length(p - pc) - 1.45;
	if (pd < 0.0) {
		float bands = fbm(vec2(p.x * 2.0 + t * 0.05, pd * 18.0));
		c = mix(vec3(0.08, 0.12, 0.25), vec3(0.35, 0.2, 0.18), bands) * (0.4 + exp(pd * 8.0));
	}
	c += second * exp(-abs(pd) * 30.0) * 0.7;
	c += tint * 0.25 * exp(-r * 3.0) * (0.4 + lit * 0.6 + hit);
	return c;
}

vec3 dojo(vec2 uv, vec2 p, vec2 q, float r) {
	vec3 c = mix(vec3(0.08, 0.03, 0.06), vec3(0.3, 0.07, 0.07), smoothstep(0.0, 0.9, uv.y));
	// The sun.
	vec2 s = q + vec2(0.0, 0.06);
	float sr = length(s);
	float cut = step(0.0, s.y) * step(fract(s.y * 22.0 - t * 0.3), s.y * 1.6);
	float sun = (1.0 - smoothstep(0.33, 0.334, sr)) * (1.0 - cut);
	c = mix(c, mix(vec3(1.0, 0.45, 0.2), vec3(0.85, 0.1, 0.12), smoothstep(-0.3, 0.3, s.y)), sun * (0.75 + lit * 0.25));
	c += tint * exp(-max(sr - 0.33, 0.0) * 8.0) * 0.35 * (1.0 - sun);
	// Ink clouds.
	float cl = fbm(vec2(p.x * 1.5 + t * 0.08, p.y * 9.0));
	c = mix(c, vec3(0.12, 0.04, 0.08), smoothstep(0.55, 0.6, cl) * 0.7 * smoothstep(0.3, 0.6, uv.y));
	// Mountains.
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		float m = 0.62 + fi * 0.12 + (noise(vec2(p.x * 2.5 + fi * 8.0 + t * 0.02 * (fi + 1.0), fi)) - 0.5) * 0.3 + noise(vec2(p.x * 12.0, fi)) * 0.03;
		c = mix(c, mix(vec3(0.14, 0.05, 0.1), vec3(0.05, 0.02, 0.05), fi), step(m, uv.y));
	}
	c += second * 0.06 * rays(q, 24.0, 0.0) * smoothstep(0.3, 0.9, r) * lit;
	return c;
}

void fragment() {
	vec2 uv = UV + jolt;
	vec2 p = vec2(uv.x * aspect, uv.y);
	vec2 q = (uv - focus) * vec2(aspect, 1.0);
	float r = length(q);
	vec3 c;
	if (style == 0) c = forge(uv, p, q, r);
	else if (style == 1) c = market(uv, p, q, r);
	else if (style == 2) c = vault(uv, p, q, r);
	else if (style == 3) c = clinic(uv, p, q, r);
	else if (style == 4) c = sewer(uv, p, q, r);
	else if (style == 5) c = transit(uv, p, q, r);
	else if (style == 6) c = casino(uv, p, q, r);
	else if (style == 7) c = station(uv, p, q, r);
	else c = dojo(uv, p, q, r);
	vec2 k = (uv - calm) * vec2(aspect * 0.6, 1.6);
	c *= 1.0 - 0.5 * exp(-dot(k, k) * 6.0);
	vec2 v = UV - 0.5;
	c *= 1.0 - dot(v, v) * 1.1;
	c += mix(tint, vec3(1.0), 0.5) * hit * hit * 0.25;
	vec2 w = wipe(UV);
	c = mix(c, mix(tint, vec3(1.0), 0.4), w.y);
	COLOR = vec4(c, w.x);
}
