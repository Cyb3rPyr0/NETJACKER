shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float TRACES = 16.0;
const float LINE_R = 0.0026;
const float LINE_AA = 0.00075;
const float PAD_R = 0.011;
const float PAD_W = 0.0028;
const float MAX_REACH = 0.36;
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

float limit_depth(float depth) {
	return min(depth, MAX_REACH);
}

float trace_y(float idx, float side) {
	float jitter = (hash1(idx + side * 41.0) - 0.5) * (0.35 / TRACES);
	return clamp(0.04 + (idx + 0.5) / TRACES * 0.9 + jitter, 0.03, 0.97);
}

float trace_depth(float idx, float side) {
	float tier = mod(idx + side * 7.0, 5.0);
	return 0.11 + tier * 0.052 + hash(vec2(idx, side * 19.0 + 3.0)) * 0.018;
}

float one_trace(vec2 uv, float idx, float side) {
	float dir = side < 0.5 ? 1.0 : -1.0;
	float x_edge = side < 0.5 ? 0.0 : 1.0;
	float depth = limit_depth(trace_depth(idx, side));
	float x_end = side < 0.5 ? depth : 1.0 - depth;
	float y = trace_y(idx, side);
	vec2 start = vec2(x_edge, y);
	float pitch = 0.9 / TRACES;
	vec2 tip;
	float m;
	bool straight = mod(idx + side * 3.0, 9.0) < 1.0;
	if (straight) {
		tip = vec2(x_end, y);
		m = finish(uv, start, tip);
	} else {
		float tier = mod(idx, 4.0);
		float stub = 0.038 + tier * 0.013 + hash(vec2(idx, side)) * 0.01;
		vec2 knee = vec2(x_edge + dir * stub, y);
		float leg = pitch * (0.26 + hash1(idx + side * 9.0) * 0.12);
		leg = min(leg, pitch * 0.38);
		float sign = mod(idx, 2.0) < 0.5 ? 1.0 : -1.0;
		vec2 turn = vec2(knee.x + dir * leg, clamp(knee.y + sign * leg, y - pitch * 0.36, y + pitch * 0.36));
		bool room = side < 0.5 ? (turn.x + 0.016 < x_end) : (turn.x - 0.016 > x_end);
		if (room) {
			tip = vec2(x_end, turn.y);
			m = join(uv, start, knee);
			m = max(m, join(uv, knee, turn));
			m = max(m, finish(uv, turn, tip));
		} else {
			tip = vec2(x_end, y);
			m = finish(uv, start, tip);
		}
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