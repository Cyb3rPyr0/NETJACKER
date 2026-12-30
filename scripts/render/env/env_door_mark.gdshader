shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never, blend_mix;
// Arrows on the floor that point out through an open door. Each floor draws its own kind.
// UV is in metres: x across the doorway, y from the tip of the first arrow back into the room.

uniform int style = 0;
uniform vec4 glow : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform vec4 second : source_color = vec4(1.0, 0.9, 0.6, 1.0);
uniform vec4 casing : source_color = vec4(0.2, 0.2, 0.22, 1.0);
uniform vec4 ink : source_color = vec4(0.04, 0.04, 0.05, 1.0);

// Light running toward the door. `i` counts back from the tip.
float chase(float i) {
	float w = 0.5 + 0.5 * sin(TIME * 4.5 + i * 1.5);
	return w * w;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float box(vec2 p, vec2 h) {
	vec2 q = abs(p) - h;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

float diamond(vec2 p, vec2 r) {
	p = abs(p);
	return (p.x / r.x + p.y / r.y - 1.0) * min(r.x, r.y) * 0.8;
}

// A chevron with its tip at the origin, arms reaching back `d` over half width `w`, `t` thick.
float chev(vec2 p, float w, float d, float t) {
	vec2 q = vec2(abs(p.x), p.y);
	float k = d / w;
	float s = inversesqrt(1.0 + k * k);
	float v = q.y - q.x * k;
	return max(max(-v, v - t) * s, q.x - w);
}

// A solid arrowhead, `w` half wide and `l` long, with a notch `n` deep in its back.
float head(vec2 p, float w, float l, float n) {
	vec2 q = vec2(abs(p.x), p.y);
	float k = l / w;
	float front = (q.x * k - q.y) * inversesqrt(1.0 + k * k);
	float m = n / w;
	float back = (q.y - (l - n) - q.x * m) * inversesqrt(1.0 + m * m);
	return max(front, back);
}

float cover(float d, float aa) {
	return 1.0 - smoothstep(-aa, aa, d);
}

void over(inout vec4 acc, vec3 c, float a) {
	acc.rgb = c * a + acc.rgb * (1.0 - a);
	acc.a = a + acc.a * (1.0 - a);
}

void halo(inout vec4 acc, float d, vec3 c, float reach, float a) {
	float h = 1.0 - smoothstep(0.0, reach, d);
	over(acc, c, h * h * a);
}

// Ink edge, casing and a lit core.
void plated(inout vec4 acc, float d, float aa, vec3 core, float rim) {
	over(acc, ink.rgb, cover(d - rim - 0.035, aa));
	over(acc, casing.rgb, cover(d - rim, aa));
	over(acc, ink.rgb, cover(d - 0.018, aa));
	over(acc, core, cover(d, aa));
}

void forge(inout vec4 acc, vec2 p, float aa) {
	// Heavy iron chevrons with molten cores and rivets.
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		vec2 q = p - vec2(0.0, 0.1 + f * 0.72);
		float w = 0.5 - f * 0.06;
		float d = max(chev(q, w, 0.36, 0.26) - 0.01, -q.y + 0.05);
		float hot = chase(f);
		halo(acc, d, glow.rgb, 0.3, 0.25 + 0.3 * hot);
		float flow = noise(vec2(q.x * 7.0, q.y * 7.0 + TIME * 1.6));
		vec3 core = mix(glow.rgb * 0.8, glow.rgb, 0.5 + 0.5 * hot);
		core = mix(core, second.rgb, cover(d + 0.075 - flow * 0.03, aa) * (0.2 + 0.6 * hot));
		plated(acc, d, aa, core, 0.085);
		vec2 m = vec2(abs(q.x), q.y);
		float rivet = length(m - vec2(w + 0.045, 0.36 + 0.13)) - 0.028;
		rivet = min(rivet, length(m - vec2(0.0, 0.33)) - 0.026);
		over(acc, casing.rgb * 2.2, cover(rivet, aa));
	}
}

void undercity(inout vec4 acc, vec2 p, float aa) {
	// A rough arrow daubed on the stone in torch-lit ochre, worn in patches.
	float grit = noise(p * 9.0) * 0.6 + noise(p * 27.0) * 0.4;
	vec2 q = p - vec2(0.0, 0.1);
	float d = head(q, 0.52, 0.7, 0.1);
	d = min(d, box(q - vec2(0.0, 0.95), vec2(0.17, 0.35)));
	// Stencil bridges.
	d = max(d, 0.03 - abs(q.y - 0.72));
	d = max(d, 0.03 - abs(q.y - 1.08));
	float rough = d + (grit - 0.5) * 0.05;
	float flick = 0.85 + 0.15 * noise(vec2(TIME * 5.0, 1.0));
	float run = 0.5 + 0.5 * sin(TIME * 3.5 + q.y * 4.0);
	over(acc, ink.rgb, cover(rough - 0.08, 0.025) * 0.95);
	vec3 c = mix(casing.rgb, glow.rgb, smoothstep(0.3, 0.55, grit));
	c = mix(c, second.rgb, cover(d + 0.08, 0.02) * (0.2 + 0.6 * run));
	over(acc, c * flick, cover(rough, aa));
	// Splashes of paint beside it.
	vec2 m = vec2(abs(q.x), q.y);
	float drop = min(length(m - vec2(0.42, 0.95)) - 0.05, length(m - vec2(0.36, 1.2)) - 0.03);
	over(acc, ink.rgb, cover(drop - 0.035, aa) * 0.9);
	over(acc, glow.rgb * flick, cover(drop, aa));
}

void clinic(inout vec4 acc, vec2 p, float aa) {
	// Smooth rounded chevrons ahead of a medical cross.
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		vec2 q = vec2(abs(p.x), p.y - 0.15 - f * 0.42);
		float d = seg(q, vec2(0.0), vec2(0.46, 0.34)) - 0.1;
		float on = chase(f);
		halo(acc, d, glow.rgb, 0.2, 0.3 + 0.3 * on);
		over(acc, ink.rgb, cover(d - 0.035, aa));
		over(acc, mix(casing.rgb, glow.rgb, 0.45 + 0.55 * on), cover(d, aa));
		over(acc, second.rgb, cover(d + 0.06, aa) * (0.6 + 0.4 * on));
	}
	vec2 c = p - vec2(0.0, 1.3);
	float d = min(box(c, vec2(0.17, 0.05)), box(c, vec2(0.05, 0.17))) - 0.025;
	over(acc, ink.rgb, cover(d - 0.035, aa));
	over(acc, mix(casing.rgb, glow.rgb, 0.5 + 0.5 * chase(2.0)), cover(d, aa));
	over(acc, second.rgb, cover(d + 0.04, aa));
}

void vault(inout vec4 acc, vec2 p, float aa) {
	// Chevrons made of lit pixels on a dark grid.
	float cell = 0.13;
	vec2 g = vec2(p.x / cell + 0.5, (p.y - 0.05) / cell);
	vec2 id = floor(g);
	vec2 f = (fract(g) - 0.5) * cell;
	float x = abs(id.x);
	float r = id.y - x;
	float which = floor(r / 5.0);
	float row = r - which * 5.0;
	bool inside = x < 4.5 && which >= 0.0 && which < 2.0 && row < 3.0;
	if (inside) {
		over(acc, ink.rgb, 0.92);
		if (row < 2.0) {
			float on = chase(which * 1.2 + x * 0.25);
			float blink = step(0.93, hash(id + floor(TIME * 6.0)));
			vec3 c = mix(casing.rgb, glow.rgb, 0.55 + 0.45 * on);
			c = row > 0.5 ? mix(casing.rgb, glow.rgb, 0.3 + 0.5 * on) : mix(c, vec3(1.0), 0.3 * on);
			c = mix(c, second.rgb, blink);
			over(acc, c, cover(box(f, vec2(cell * 0.4)), aa));
		}
	}
	// Data bits trailing behind.
	if (x < 0.5 && id.y > 9.5 && id.y < 13.5 && mod(id.y, 2.0) > 0.5) {
		over(acc, ink.rgb, 0.92);
		over(acc, mix(second.rgb * 0.6, second.rgb, chase(id.y * 0.3)), cover(box(f, vec2(cell * 0.4)), aa));
	}
}

void casino(inout vec4 acc, vec2 p, float aa) {
	// Gilded marquee chevrons set with chasing bulbs, and a diamond behind.
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		vec2 q = p - vec2(0.0, 0.08 + f * 0.6);
		float d = chev(q, 0.56, 0.4, 0.3) - 0.01;
		float on = chase(f);
		halo(acc, d, glow.rgb, 0.22, 0.25 + 0.25 * on);
		over(acc, ink.rgb, cover(d - 0.04, aa));
		over(acc, glow.rgb, cover(d, aa));
		over(acc, casing.rgb, cover(d + 0.04, aa));
		vec2 m = vec2(abs(q.x), q.y);
		vec2 dir = normalize(vec2(0.56, 0.4));
		vec2 o = m - vec2(0.0, 0.15);
		float n = clamp(floor(dot(o, dir) / 0.19 + 0.5), 0.0, 3.0);
		float b = length(o - dir * n * 0.19);
		float lit = 0.5 + 0.5 * sin(TIME * 7.0 + n * 1.6 + f * 2.0);
		halo(acc, b - 0.03, second.rgb, 0.06, lit * 0.8 * cover(d + 0.03, aa));
		over(acc, mix(glow.rgb * 0.7, second.rgb, lit), cover(b - 0.045, aa));
	}
	float g = diamond(p - vec2(0.0, 1.42), vec2(0.15, 0.2));
	over(acc, ink.rgb, cover(g - 0.04, aa));
	over(acc, glow.rgb, cover(g, aa));
	over(acc, second.rgb, cover(g + 0.06, aa) * (0.5 + 0.5 * chase(2.0)));
}

void transit(inout vec4 acc, vec2 p, float aa) {
	// A bold wayfinding arrow in safety paint, with two trailing bars.
	vec2 q = p - vec2(0.0, 0.12);
	float d = head(q, 0.5, 0.55, 0.0) - 0.03;
	d = min(d, box(q - vec2(0.0, 0.8), vec2(0.17, 0.3)) - 0.02);
	float on = 0.5 + 0.5 * sin(TIME * 4.0 + q.y * 3.0);
	halo(acc, d, glow.rgb, 0.25, 0.35);
	over(acc, ink.rgb, cover(d - 0.09, aa));
	over(acc, casing.rgb, cover(d - 0.06, aa));
	over(acc, ink.rgb, cover(d - 0.035, aa));
	over(acc, mix(glow.rgb, second.rgb, on * 0.6), cover(d, aa));
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		float b = box(q - vec2(0.0, 1.32 + f * 0.22), vec2(0.17 - f * 0.03, 0.05));
		over(acc, ink.rgb, cover(b - 0.045, aa));
		over(acc, mix(glow.rgb * 0.65, second.rgb, chase(f + 1.0)), cover(b, aa));
	}
}

void station(inout vec4 acc, vec2 p, float aa) {
	// Split navigation chevrons in a gunmetal housing, trailed by an amber bar.
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		vec2 q = p - vec2(0.0, 0.08 + f * 0.5);
		float w = 0.5 - f * 0.07;
		float d = chev(q, w, w * 0.7, 0.2);
		d = max(d, 0.06 - abs(q.x));
		float on = chase(f);
		halo(acc, d, glow.rgb, 0.2, 0.2 + 0.3 * on);
		vec3 core = mix(mix(glow.rgb * 0.7, glow.rgb, on), vec3(1.0), cover(d + 0.05, aa) * (0.3 + 0.5 * on));
		plated(acc, d, aa, core, 0.06);
	}
	float pip = box(p - vec2(0.0, 1.62), vec2(0.16, 0.04));
	over(acc, ink.rgb, cover(pip - 0.04, aa));
	over(acc, mix(second.rgb * 0.7, second.rgb, chase(3.0)), cover(pip, aa));
}

void dojo(inout vec4 acc, vec2 p, float aa) {
	// An arrow with a pale head edged in gold, a gold collar and fletching.
	vec2 q = p - vec2(0.0, 0.08);
	vec2 m = vec2(abs(q.x), q.y);
	float tip = head(q, 0.46, 0.66, 0.18) - 0.01;
	float shaft = box(q - vec2(0.0, 1.05), vec2(0.055, 0.62));
	float fl = 1.0;
	for (int i = 0; i < 3; i++) {
		fl = min(fl, chev(q - vec2(0.0, 1.02 + float(i) * 0.2), 0.27, 0.22, 0.13));
	}
	float all_d = min(min(tip, shaft), fl);
	float on = 0.5 + 0.5 * sin(TIME * 3.5 + q.y * 3.5);
	halo(acc, all_d, glow.rgb, 0.25, 0.3 + 0.2 * on);
	over(acc, ink.rgb, cover(all_d - 0.06, aa));
	over(acc, mix(casing.rgb, glow.rgb, 0.5 + 0.5 * on), cover(fl, aa));
	over(acc, second.rgb, cover(shaft, aa));
	over(acc, ink.rgb, cover(tip - 0.03, aa));
	over(acc, second.rgb, cover(tip, aa));
	vec3 face = mix(casing.rgb, glow.rgb, 0.55 + 0.45 * on);
	face = q.x < 0.0 ? mix(face, vec3(1.0), 0.4) : face * 0.8;
	over(acc, face, cover(tip + 0.05, aa));
	over(acc, second.rgb, cover(box(m - vec2(0.0, 0.36), vec2(0.015, 0.12)), aa));
	float collar = box(q - vec2(0.0, 0.66), vec2(0.1, 0.04));
	over(acc, ink.rgb, cover(collar - 0.03, aa));
	over(acc, second.rgb, cover(collar, aa));
}

void tube(inout vec4 acc, float d, float aa, vec3 c, float on) {
	halo(acc, d, c, 0.24, 0.35 + 0.35 * on);
	over(acc, ink.rgb, cover(d - 0.075, aa));
	over(acc, c * (0.7 + 0.3 * on), cover(d - 0.05, aa));
	over(acc, mix(c, vec3(1.0), 0.7), cover(d - 0.018, aa) * (0.5 + 0.5 * on));
}

void market(inout vec4 acc, vec2 p, float aa) {
	// Hollow neon sign tubes, one of them flickering now and then.
	float buzz = step(0.12, hash(vec2(floor(TIME * 12.0), 3.0)));
	buzz = mix(1.0, buzz, step(0.7, hash(vec2(floor(TIME * 0.8), 7.0))));
	for (int i = 0; i < 3; i++) {
		float f = float(i);
		vec2 q = vec2(abs(p.x), p.y - 0.12 - f * 0.5);
		float w = 0.5 - f * 0.05;
		float d = seg(q, vec2(0.0), vec2(w, w * 0.72));
		vec3 c = i == 1 ? second.rgb : glow.rgb;
		tube(acc, d, aa, c, chase(f) * (i == 2 ? buzz : 1.0));
	}
}

void fragment() {
	vec2 p = UV;
	float aa = max(length(fwidth(p)) * 0.6, 0.004);
	vec4 acc = vec4(0.0);
	if (style == 1) {
		undercity(acc, p, aa);
	} else if (style == 2) {
		clinic(acc, p, aa);
	} else if (style == 3) {
		vault(acc, p, aa);
	} else if (style == 4) {
		casino(acc, p, aa);
	} else if (style == 5) {
		transit(acc, p, aa);
	} else if (style == 6) {
		station(acc, p, aa);
	} else if (style == 7) {
		dojo(acc, p, aa);
	} else if (style == 8) {
		market(acc, p, aa);
	} else {
		forge(acc, p, aa);
	}
	// Fades out before the edge of the quad.
	vec2 e = min(p - vec2(-1.1, -0.4), vec2(1.1, 2.3) - p);
	float fade = smoothstep(0.0, 0.15, min(e.x, e.y));
	ALBEDO = acc.rgb / max(acc.a, 0.001);
	ALPHA = acc.a * fade;
}
