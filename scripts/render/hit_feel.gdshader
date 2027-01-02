shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float TRACES = 36.0;
const float LANES = 4.0;
const float LINE_R = 0.00185;
const float LINE_AA = 0.00065;
const float PAD_R = 0.0072;
const float PAD_W = 0.00215;
const float MAX_REACH = 0.39;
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

float trace_y(float idx) {
	return 0.028 + idx * (0.944 / (TRACES - 1.0));
}

float bundle_id(float idx) {
	return floor(idx / LANES);
}

float trace_depth(float idx, float side) {
	float b = bundle_id(idx);
	float lane = mod(idx, LANES);
	float uneven = hash(vec2(idx, side * 13.0 + 2.0)) * 0.055 + lane * 0.006;
	float tier = mod(b + side * 5.0, 6.0);
	float depth = 0.08 + tier * 0.045 + hash(vec2(b, side + 9.0)) * 0.04 + uneven;
	return min(depth, MAX_REACH);
}

float one_trace(vec2 uv, float idx, float side) {
	float dir = side < 0.5 ? 1.0 : -1.0;
	float x_edge = side < 0.5 ? 0.0 : 1.0;
	float y = trace_y(idx);
	vec2 start = vec2(x_edge, y);
	float depth = trace_depth(idx, side);
	float x_end = side < 0.5 ? depth : 1.0 - depth;
	float b = bundle_id(idx);
	float bundle_h = hash1(b + side * 17.0);
	float sign = mod(b + side, 2.0) < 0.5 ? 1.0 : -1.0;
	float stub = 0.01 + mod(b, 5.0) * 0.0035 + bundle_h * 0.006;
	float leg1 = 0.0065 + hash(vec2(b, side)) * 0.0045;
	float run1 = 0.007 + hash1(b + side * 3.0) * 0.007;
	float leg2 = 0.006 + hash(vec2(b + 4.0, side)) * 0.004;
	float run2 = 0.006 + hash1(b + side * 11.0) * 0.006;
	float leg3 = 0.0055 + hash(vec2(b + 7.0, side + 1.0)) * 0.0035;
	float run3 = 0.005 + hash1(b + side * 19.0) * 0.005;
	vec2 p = start;
	float m = 0.0;
	vec2 knee = vec2(x_edge + dir * stub, y);
	m = max(m, join(uv, p, knee));
	p = knee;
	knee = vec2(p.x + dir * leg1, p.y + sign * leg1);
	m = max(m, join(uv, p, knee));
	p = knee;
	knee = vec2(p.x + dir * run1, p.y);
	m = max(m, join(uv, p, knee));
	p = knee;
	knee = vec2(p.x + dir * leg2, p.y - sign * leg2);
	m = max(m, join(uv, p, knee));
	p = knee;
	knee = vec2(p.x + dir * run2, p.y);
	m = max(m, join(uv, p, knee));
	p = knee;
	if (mod(b, 2.0) > 0.5) {
		knee = vec2(p.x + dir * leg3, p.y + sign * leg3);
		m = max(m, join(uv, p, knee));
		p = knee;
		knee = vec2(p.x + dir * run3, p.y);
		m = max(m, join(uv, p, knee));
		p = knee;
	}
	vec2 tip = vec2(x_end, p.y);
	float tail = abs(tip.x - p.x);
	if (tail > 0.016) {
		float leg4 = min(0.008, tail * 0.35);
		knee = vec2(p.x + dir * leg4, p.y - sign * leg4);
		m = max(m, join(uv, p, knee));
		p = knee;
		knee = vec2(p.x + dir * min(0.01, tail * 0.35), p.y);
		m = max(m, join(uv, p, knee));
		p = knee;
		tip = vec2(x_end, p.y);
	}
	if (side < 0.5) {
		tip.x = max(tip.x, p.x + 0.008);
	} else {
		tip.x = min(tip.x, p.x - 0.008);
	}
	m = max(m, finish(uv, p, tip));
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