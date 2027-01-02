shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float TRACES = 15.0;
const float LINE_R = 0.0026;
const float LINE_AA = 0.00075;
const float PAD_R = 0.0115;
const float PAD_W = 0.0026;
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

float pad_ring(vec2 p, vec2 c) {
	float d = length(p - c);
	float outer = 1.0 - smoothstep(PAD_R - LINE_AA, PAD_R + LINE_AA, d);
	float keep_hole = smoothstep(PAD_R - PAD_W - LINE_AA, PAD_R - PAD_W, d);
	return outer * keep_hole;
}

float mask_line(vec2 p, vec2 a, vec2 b, vec2 pad_c) {
	float m = line_mask(p, a, shorten(a, b));
	float in_hole = 1.0 - smoothstep(PAD_R - PAD_W - LINE_AA, PAD_R - LINE_AA, length(p - pad_c));
	return m * in_hole;
}

vec2 shorten(vec2 from, vec2 to) {
	vec2 d = to - from;
	float len = length(d);
	if (len < 1e-5) {
		return to;
	}
	float cut = PAD_R + LINE_R * 1.25;
	return to - (d / len) * min(cut, len - 1e-4);
}

float limit_depth(float depth, float side) {
	if (side < 0.5) {
		return min(depth, MAX_REACH);
	}
	return max(1.0 - depth, 1.0 - MAX_REACH);
}

float trace_y(float idx, float side) {
	float jitter = (hash1(idx + side * 41.0) - 0.5) * (0.55 / TRACES);
	return clamp(0.04 + (idx + 0.5) / TRACES * 0.9 + jitter, 0.03, 0.97);
}

float one_trace(vec2 uv, float idx, float side) {
	float dir = side < 0.5 ? 1.0 : -1.0;
	float x_edge = side < 0.5 ? 0.0 : 1.0;
	if (side < 0.5 && uv.x > MAX_REACH + PAD_R + 0.02) {
		return 0.0;
	}
	if (side >= 0.5 && uv.x < 1.0 - MAX_REACH - PAD_R - 0.02) {
		return 0.0;
	}
	float y = trace_y(idx, side);
	float depth = mix(0.11, MAX_REACH, hash(vec2(idx, side * 19.0)));
	depth = limit_depth(depth, side);
	float x_end = side < 0.5 ? depth : 1.0 - depth;
	vec2 start = vec2(x_edge, y);
	float m = 0.0;
	vec2 tip;
	float style = hash(vec2(idx * 0.61, side + 4.0));
	if (style < 0.5) {
		tip = vec2(x_end, y);
		m = mask_line(uv, start, tip, tip);
	} else {
		float stub = mix(0.035, 0.095, hash(vec2(idx, side)));
		vec2 bend_in = vec2(x_edge + dir * stub, y);
		m = mask_line(uv, start, bend_in, bend_in);
		float leg = mix(0.032, 0.088, hash1(idx + side * 2.0));
		float sign = mod(floor(idx), 3.0) < 1.0 ? 1.0 : (mod(floor(idx), 3.0) < 2.0 ? -1.0 : 1.0);
		vec2 bend_out = vec2(bend_in.x + dir * leg, bend_in.y + sign * leg);
		m = max(m, mask_line(uv, bend_in, bend_out, bend_out));
		float x_tip = x_end;
		if (side < 0.5) {
			x_tip = max(x_tip, bend_out.x + 0.02);
		} else {
			x_tip = min(x_tip, bend_out.x - 0.02);
		}
		tip = vec2(x_tip, bend_out.y);
		m = max(m, mask_line(uv, bend_out, tip, tip));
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