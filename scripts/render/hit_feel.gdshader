shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float BANDS = 18.0;
const float PITCH = 1.0 / BANDS;
const float LINE_R = 0.00265;
const float LINE_AA = 0.0008;
const float PAD_R = 0.0105;
const float PAD_W = 0.00175;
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
	float outer = 1.0 - smoothstep(PAD_R, PAD_R + LINE_AA, d);
	float inner = smoothstep(PAD_R - PAD_W, PAD_R - PAD_W - LINE_AA, d);
	return outer * inner;
}

float limit_depth(float depth, float side) {
	if (side < 0.5) {
		return min(depth, MAX_REACH);
	}
	return max(1.0 - depth, 1.0 - MAX_REACH);
}

float band_trace(vec2 uv, float band, float side) {
	float dir = side < 0.5 ? 1.0 : -1.0;
	float x_edge = side < 0.5 ? 0.0 : 1.0;
	if (side < 0.5 && uv.x > MAX_REACH + PAD_R + 0.015) {
		return 0.0;
	}
	if (side >= 0.5 && uv.x < 1.0 - MAX_REACH - PAD_R - 0.015) {
		return 0.0;
	}
	float y = (band + 0.5) * PITCH;
	y += (hash1(band + side * 31.0) - 0.5) * PITCH * 0.12;
	float depth = mix(0.13, MAX_REACH, hash(vec2(band, side * 11.0)));
	depth += fract((band + 1.0) * 0.23) * 0.05;
	depth = limit_depth(depth, side);
	float m = 0.0;
	vec2 tip;
	vec2 start = vec2(x_edge, y);
	bool routed = hash(vec2(band * 0.53, side + 2.0)) > 0.28;
	if (!routed) {
		tip = vec2(side < 0.5 ? depth : 1.0 - depth, y);
		m = line_mask(uv, start, tip);
	} else {
		float h0 = mix(0.03, 0.085, hash(vec2(band, side)));
		vec2 elbow = vec2(x_edge + dir * h0, y);
		m = line_mask(uv, start, elbow);
		float d45 = mix(0.028, PITCH * 0.42, hash1(band + side * 3.0));
		float sign = mod(band, 2.0) < 0.5 ? 1.0 : -1.0;
		vec2 knee = vec2(elbow.x + dir * d45, elbow.y + sign * d45);
		m = max(m, line_mask(uv, elbow, knee));
		float x_end = side < 0.5 ? depth : 1.0 - depth;
		if (side < 0.5) {
			x_end = max(x_end, knee.x + 0.025);
		} else {
			x_end = min(x_end, knee.x - 0.025);
		}
		tip = vec2(x_end, knee.y);
		m = max(m, line_mask(uv, knee, tip));
	}
	vec2 pad_c = tip;
	vec2 to_pad = normalize(vec2(dir, 0.0));
	m = max(m, line_mask(uv, tip, pad_c + to_pad * 0.0001));
	m = max(m, pad_ring(uv, pad_c));
	return m;
}

float pcb_traces(vec2 uv) {
	if (uv.x > CENTER_LO && uv.x < CENTER_HI) {
		return 0.0;
	}
	float traces = 0.0;
	for (float band = 0.0; band < BANDS; band += 1.0) {
		traces = max(traces, band_trace(uv, band, 0.0));
		traces = max(traces, band_trace(uv, band, 1.0));
	}
	return traces * impact;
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