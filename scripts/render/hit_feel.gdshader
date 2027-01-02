shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float TRACES = 32.0;
const float LANES = 4.0;
const float LINE_R = 0.0019;
const float LINE_AA = 0.00065;
const float PAD_R = 0.0075;
const float PAD_W = 0.0022;
const float MAX_REACH = 0.4;
const float CENTER_LO = 0.34;
const float CENTER_HI = 0.66;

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
	float d = seg_dist(p, a, b);
	return 1.0 - smoothstep(LINE_R, LINE_R + LINE_AA, d);
}

float join(vec2 p, vec2 a, vec2 b) {
	return line_mask(p, a, b);
}

float finish(vec2 p, vec2 a, vec2 tip) {
	float d = length(p - tip);
	float r_hole = PAD_R - PAD_W;
	float hide_inner = smoothstep(r_hole - LINE_AA, r_hole + LINE_AA, d);
	return line_mask(p, a, tip) * hide_inner;
}

float pad_ring(vec2 p, vec2 c) {
	float d = length(p - c);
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
	return 0.026 + idx * (0.948 / (TRACES - 1.0));
}

float bundle_id(float idx) {
	return floor(idx / LANES);
}

float peel_depth(float idx, float side) {
	float h = hash(vec2(idx * 2.31 + side * 7.0, idx + side * 19.0));
	float h2 = hash1(idx * 1.9 + side * 43.0);
	return min(0.09 + h * 0.28 + h2 * 0.06, MAX_REACH);
}

float one_trace(vec2 uv, float idx, float side) {
	float x_edge = side < 0.5 ? 0.0 : 1.0;
	float y0 = trace_y(idx);
	vec2 p = vec2(x_edge, y0);
	float in_end = peel_depth(idx, side);
	float b = bundle_id(idx);
	float bend_sign = mod(b + side, 2.0) < 0.5 ? 1.0 : -1.0;
	float stub = 0.024 + mod(b, 4.0) * 0.005 + hash1(b + side * 17.0) * 0.012;
	float leg = 0.014 + hash(vec2(b, side)) * 0.008;
	float run = 0.022 + hash1(b + side * 3.0) * 0.014;
	float leg2 = 0.012 + hash(vec2(b + 2.0, side)) * 0.006;
	float run2 = 0.018 + hash1(b + side * 11.0) * 0.01;
	float t1 = stub;
	float t2 = t1 + leg;
	float t3 = t2 + run;
	float t4 = t3 + leg2;
	float t5 = t4 + run2;
	float m = 0.0;
	vec2 k;
	if (in_x(p, side) < in_end) {
		k = at_in(min(t1, in_end), y0, side);
		m = max(m, join(uv, p, k));
		p = k;
	}
	if (in_x(p, side) + 1e-5 < in_end && in_x(p, side) + 1e-5 < t2) {
		vec2 k_full = at_in(t2, y0 + bend_sign * leg, side);
		k = clip_in(p, k_full, in_end, side);
		m = max(m, join(uv, p, k));
		p = k;
	}
	float y1 = y0 + bend_sign * leg;
	if (in_x(p, side) + 1e-5 < in_end && in_x(p, side) + 1e-5 < t3) {
		k = at_in(min(t3, in_end), y1, side);
		m = max(m, join(uv, p, k));
		p = k;
	}
	if (mod(b, 3.0) > 0.5 && in_x(p, side) + 1e-5 < in_end && in_x(p, side) + 1e-5 < t4) {
		vec2 k_full = at_in(t4, y1 - bend_sign * leg2, side);
		k = clip_in(p, k_full, in_end, side);
		m = max(m, join(uv, p, k));
		p = k;
	}
	float y2 = y1 - bend_sign * leg2;
	if (mod(b, 3.0) > 0.5 && in_x(p, side) + 1e-5 < in_end && in_x(p, side) + 1e-5 < t5) {
		k = at_in(min(t5, in_end), y2, side);
		m = max(m, join(uv, p, k));
		p = k;
	}
	vec2 tip;
	if (abs(in_x(p, side) - in_end) < 0.004) {
		tip = p;
	} else {
		tip = at_in(in_end, p.y, side);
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
		acc = max(acc, one_trace(uv, i, 0.0));
		acc = max(acc, one_trace(uv, i, 1.0));
	}
	return acc * impact;
}

void fragment() {
	vec2 uv = UV;
	vec3 col = PINK;
	float alpha = pcb_traces(uv);
	if (kill > 0.5) {
		vec3 src = texture(screen, SCREEN_UV).rgb;
		vec3 punched = mix(src, vec3(1.0), 0.50);
		col = clamp((punched - 0.48) * 1.22 + 0.54, 0.0, 1.0);
		alpha = 1.0;
	}
	COLOR = vec4(col, alpha);
}