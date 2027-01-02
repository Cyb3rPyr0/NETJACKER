shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float slide = 1.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float TRACES = 14.0;
const float LANES = 4.0;
const float VIEW_ASPECT = 0.5625;
const float LINE_R = 0.00175;
const float LINE_AA = 0.0006;
const float PAD_R = 0.0082;
const float PAD_W = 0.00235;
const float MAX_IN = 0.34;
const float CENTER_LO = 0.32;
const float CENTER_HI = 0.68;

vec2 plane(vec2 u) {
	return vec2(u.x * VIEW_ASPECT, u.y);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float hash1(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
	return length(pa - ba * h);
}

float line_mask(vec2 p, vec2 a, vec2 b) {
	float d = seg_dist(plane(p), plane(a), plane(b));
	return 1.0 - smoothstep(LINE_R, LINE_R + LINE_AA, d);
}

float join(vec2 p, vec2 a, vec2 b) {
	return line_mask(p, a, b);
}

float finish(vec2 p, vec2 a, vec2 tip) {
	float d = length(plane(p) - plane(tip));
	float r_hole = PAD_R - PAD_W;
	float hide_inner = smoothstep(r_hole - LINE_AA, r_hole + LINE_AA, d);
	return line_mask(p, a, tip) * hide_inner;
}

float pad_ring(vec2 p, vec2 c) {
	float d = length(plane(p) - plane(c));
	float r_in = PAD_R - PAD_W;
	float r_out = PAD_R;
	return smoothstep(r_in - LINE_AA, r_in, d) * (1.0 - smoothstep(r_out, r_out + LINE_AA, d));
}

float in_x(vec2 pt, float side) {
	return side < 0.5 ? pt.x : 1.0 - pt.x;
}

vec2 at_in(float ix, float y, float side) {
	return vec2(side < 0.5 ? ix : 1.0 - ix, y);
}

vec2 clip_in(vec2 a, vec2 b, float in_limit, float side) {
	float ia = in_x(a, side);
	float ib = in_x(b, side);
	if (ib <= in_limit + 1e-6) {
		return b;
	}
	float f = (in_limit - ia) / max(ib - ia, 1e-6);
	return mix(a, b, clamp(f, 0.0, 1.0));
}

float trace_y(float idx) {
	return 0.012 + idx * (0.976 / (TRACES - 1.0));
}

float bundle_id(float idx) {
	return floor(idx / LANES);
}

float peel_cap() {
	return min(MAX_IN, CENTER_LO - PAD_R - 0.022);
}

float slide_in(float depth, float s) {
	return mix(-0.055, depth, clamp(s, 0.0, 1.0));
}

float peel_depth(float idx, float side) {
	float h = hash(vec2(idx * 2.31 + side * 7.0, idx + side * 19.0));
	float h2 = hash1(idx * 1.9 + side * 43.0);
	float d = 0.082 + h * 0.11 + h2 * 0.035;
	return min(d, peel_cap());
}

float seg_h(vec2 uv, vec2 p, float y, float in_to, float side, float m) {
	vec2 k = at_in(in_to, y, side);
	return max(m, join(uv, p, k));
}

float seg_45(vec2 uv, vec2 p, float y, float leg, float s, float in_knee, float side, float in_peel, float m) {
	vec2 k_full = at_in(in_knee, y + s * leg, side);
	vec2 k = clip_in(p, k_full, in_peel, side);
	return max(m, join(uv, p, k));
}

float one_trace(vec2 uv, float idx, float side, float s) {
	float y0 = trace_y(idx);
	vec2 p = at_in(0.0, y0, side);
	float m = max(0.0, join(uv, at_in(slide_in(-0.0015, s), y0, side), p));
	float in_end = slide_in(peel_depth(idx, side), s);
	float b = bundle_id(idx);
	float bend_sign = mod(b + side, 2.0) < 0.5 ? 1.0 : -1.0;
	float leg = 0.011 + hash(vec2(b, side)) * 0.005;
	float raw_a = 0.026 + mod(b, 4.0) * 0.004 + hash1(b + side * 5.0) * 0.008;
	float raw_b = raw_a + 0.065 + hash(vec2(b + 1.0, side)) * 0.022;
	float raw_c = raw_b + 0.07 + hash1(b + side * 9.0) * 0.018;
	float raw_d = raw_c + 0.058 + hash(vec2(b + 3.0, side + 2.0)) * 0.016;
	float j_a = slide_in(raw_a, s);
	float j_b = slide_in(raw_b, s);
	float j_c = slide_in(raw_c, s);
	float j_d = slide_in(raw_d, s);
	float y = y0;
	float in_p = 0.0;
	if (in_p < in_end) {
		m = seg_h(uv, p, y, min(j_a, in_end), side, m);
		p = at_in(min(j_a, in_end), y, side);
		in_p = in_x(p, side);
	}
	if (in_p + 1e-5 < in_end && in_p + 1e-5 < j_a + leg) {
		m = seg_45(uv, p, y, leg, bend_sign, j_a + leg, side, in_end, m);
		p = clip_in(p, at_in(j_a + leg, y + bend_sign * leg, side), in_end, side);
		y = p.y;
		in_p = in_x(p, side);
	}
	if (in_p + 1e-5 < in_end) {
		m = seg_h(uv, p, y, min(j_b, in_end), side, m);
		p = at_in(min(j_b, in_end), y, side);
		in_p = in_x(p, side);
	}
	if (in_p + 1e-5 < in_end && in_p + 1e-5 < j_b + leg) {
		m = seg_45(uv, p, y, leg, -bend_sign, j_b + leg, side, in_end, m);
		p = clip_in(p, at_in(j_b + leg, y - bend_sign * leg, side), in_end, side);
		y = p.y;
		in_p = in_x(p, side);
	}
	if (in_p + 1e-5 < in_end) {
		m = seg_h(uv, p, y, min(j_c, in_end), side, m);
		p = at_in(min(j_c, in_end), y, side);
		in_p = in_x(p, side);
	}
	if (in_p + 1e-5 < in_end && in_p + 1e-5 < j_c + leg) {
		m = seg_45(uv, p, y, leg, bend_sign, j_c + leg, side, in_end, m);
		p = clip_in(p, at_in(j_c + leg, y + bend_sign * leg, side), in_end, side);
		y = p.y;
		in_p = in_x(p, side);
	}
	if (mod(b, 2.0) > 0.5 && in_p + 1e-5 < in_end) {
		m = seg_h(uv, p, y, min(j_d, in_end), side, m);
		p = at_in(min(j_d, in_end), y, side);
		y = p.y;
		in_p = in_x(p, side);
	}
	vec2 tip = at_in(in_end, y, side);
	if (in_x(p, side) + 1e-4 < in_end) {
		m = max(m, finish(uv, p, tip));
	}
	m = max(m, pad_ring(uv, tip));
	return m;
}

float pcb_traces(vec2 uv) {
	if (uv.x > CENTER_LO && uv.x < CENTER_HI) {
		return 0.0;
	}
	float acc = 0.0;
	for (float i = 0.0; i < TRACES; i += 1.0) {
		acc = max(acc, one_trace(uv, i, 0.0, slide));
		acc = max(acc, one_trace(uv, i, 1.0, slide));
	}
	return acc * impact;
}

float edge_glow(vec2 uv) {
	if (uv.x > CENTER_LO && uv.x < CENTER_HI) {
		return 0.0;
	}
	float left_end = CENTER_LO - 0.045;
	float right_end = 1.0 - CENTER_HI + 0.045;
	float from_left = smoothstep(left_end, 0.0, uv.x);
	float from_right = smoothstep(right_end, 0.0, 1.0 - uv.x);
	return max(from_left, from_right) * 0.42 * slide;
}

void fragment() {
	vec2 uv = UV;
	vec3 col = PINK;
	float alpha = pcb_traces(uv);
	if (kill < 0.5) {
		alpha = max(alpha, edge_glow(uv) * impact);
	}
	if (kill > 0.5) {
		vec3 src = texture(screen, SCREEN_UV).rgb;
		vec3 punched = mix(src, vec3(1.0), 0.50);
		col = clamp((punched - 0.48) * 1.22 + 0.54, 0.0, 1.0);
		alpha = 1.0;
	}
	COLOR = vec4(col, alpha);
}