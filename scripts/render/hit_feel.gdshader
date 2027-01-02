shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float LINE_R = 0.0027;
const float LINE_AA = 0.00085;
const float PAD_R = 0.011;
const float PAD_W = 0.0018;
const float MAX_X = 0.38;
const float TRACE_COUNT = 20.0;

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

float pad_ring(vec2 p, vec2 c) {
	float d = length(p - c);
	float outer = 1.0 - smoothstep(PAD_R, PAD_R + LINE_AA, d);
	float inner = smoothstep(PAD_R - PAD_W, PAD_R - PAD_W - LINE_AA, d);
	return outer * inner;
}

float limit_x(float x, float side) {
	return side < 0.5 ? min(x, MAX_X) : max(x, 1.0 - MAX_X);
}

float trace_index(vec2 uv, float i, float side) {
	float pick = hash(vec2(i * 1.91, side * 23.0 + 4.0));
	if (pick < 0.48) {
		return 0.0;
	}
	float y = 0.04 + hash1(i + side * 41.0) * 0.92;
	float dir = side < 0.5 ? 1.0 : -1.0;
	float x0 = side < 0.5 ? 0.0 : 1.0;
	float h0 = mix(0.045, 0.16, hash(vec2(i, side)));
	vec2 p0 = vec2(x0, y);
	vec2 p1 = vec2(limit_x(x0 + dir * h0, side), y);
	float m = line_mask(uv, p0, p1);
	vec2 tip = p1;
	float bend = hash(vec2(i + side, 0.27));
	if (bend > 0.22) {
		float d45 = mix(0.042, 0.105, hash1(i * 1.3 + side));
		float sign = hash(vec2(i, side + 9.0)) > 0.5 ? 1.0 : -1.0;
		vec2 p2 = vec2(p1.x + dir * d45, p1.y + sign * d45);
		m = max(m, line_mask(uv, p1, p2));
		float h1 = mix(0.055, 0.21, hash(vec2(i + side * 2.0, 1.0)));
		vec2 p3 = vec2(limit_x(p2.x + dir * h1, side), p2.y);
		m = max(m, line_mask(uv, p2, p3));
		tip = p3;
		if (bend > 0.58) {
			vec2 p4 = vec2(p3.x, p3.y + sign * mix(0.035, 0.085, hash1(i + side)));
			m = max(m, line_mask(uv, p3, p4));
			float h2 = mix(0.04, 0.14, hash1(i * 0.7 + side));
			vec2 p5 = vec2(limit_x(p4.x + dir * h2, side), p4.y);
			m = max(m, line_mask(uv, p4, p5));
			tip = p5;
		}
	}
	m = max(m, pad_ring(uv, tip));
	return m;
}

float side_field(vec2 uv, float side) {
	if (side < 0.5 && uv.x > MAX_X + PAD_R + 0.02) {
		return 0.0;
	}
	if (side >= 0.5 && uv.x < 1.0 - MAX_X - PAD_R - 0.02) {
		return 0.0;
	}
	float best = 0.0;
	for (float i = 0.0; i < TRACE_COUNT; i += 1.0) {
		best = max(best, trace_index(uv, i, side));
	}
	return best;
}

float pcb_traces(vec2 uv) {
	if (uv.x > 0.33 && uv.x < 0.67) {
		return 0.0;
	}
	float lane = min(uv.x, 1.0 - uv.x);
	float boost = smoothstep(0.31, 0.0, lane);
	float traces = max(side_field(uv, 0.0), side_field(uv, 1.0));
	return traces * boost * impact;
}

void fragment() {
	vec2 uv = UV;
	vec3 col = PINK;
	float alpha = pcb_traces(uv) * 0.97;
	if (kill > 0.5) {
		vec3 src = texture(screen, SCREEN_UV).rgb;
		vec3 punched = mix(src, vec3(1.0), 0.50);
		col = clamp((punched - 0.48) * 1.22 + 0.54, 0.0, 1.0);
		alpha = 1.0;
	}
	COLOR = vec4(col, alpha);
}