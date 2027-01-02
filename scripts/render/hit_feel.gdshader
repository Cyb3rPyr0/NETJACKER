shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float ROWS = 38.0;
const float LINE_R = 0.00245;
const float LINE_AA = 0.00075;
const float PAD_R = 0.0085;
const float PAD_W = 0.00145;
// Traces stop before the middle band meets.
const float CENTER_GAP = 0.30;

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

float trace_slot(vec2 uv, float row, float side, float slot) {
	float gate = hash(vec2(row * 0.17, slot * 3.1 + side * 11.0));
	if (gate < 0.12) {
		return 0.0;
	}
	float pitch = 1.0 / ROWS;
	float y = (row + 0.5) * pitch + (hash1(row + slot * 1.7 + side * 5.0) - 0.5) * pitch * 0.52;
	float dir = side < 0.5 ? 1.0 : -1.0;
	float x0 = side < 0.5 ? 0.0 : 1.0;
	float reach = mix(0.24, 0.44, hash(vec2(row, slot + side)));
	reach += slot * 0.018;
	reach = min(reach, CENTER_GAP - 0.02);
	float x1 = side < 0.5 ? reach : 1.0 - reach;
	if (side < 0.5 && uv.x > x1 + PAD_R) {
		return 0.0;
	}
	if (side >= 0.5 && uv.x < x1 - PAD_R) {
		return 0.0;
	}
	vec2 a = vec2(x0, y);
	vec2 b = vec2(x1, y);
	float mask = line_mask(uv, a, b);
	vec2 tip = b;
	int kind = int(floor(hash(vec2(slot, row * 0.43 + side)) * 3.0));
	if (kind == 1) {
		float d45 = mix(0.04, 0.09, hash1(row + slot * 3.0));
		float up = hash(vec2(row, slot)) > 0.5 ? 1.0 : -1.0;
		vec2 c = vec2(x1 + dir * d45, y + up * d45);
		mask = max(mask, line_mask(uv, b, c));
		float run = mix(0.06, 0.17, hash1(row + slot * 5.0));
		float x2 = c.x + dir * run;
		x2 = side < 0.5 ? min(x2, CENTER_GAP - 0.01) : max(x2, 1.0 - CENTER_GAP + 0.01);
		vec2 d = vec2(x2, c.y);
		mask = max(mask, line_mask(uv, c, d));
		tip = d;
	} else if (kind == 2) {
		float d45 = mix(0.035, 0.075, hash1(row + slot));
		float up = hash(vec2(slot, row)) > 0.5 ? 1.0 : -1.0;
		vec2 c = vec2(x1, y + up * d45);
		mask = max(mask, line_mask(uv, b, c));
		vec2 d = vec2(x1 + dir * d45, c.y);
		mask = max(mask, line_mask(uv, c, d));
		float run = mix(0.05, 0.14, hash1(slot + row * 2.0));
		vec2 e = vec2(d.x + dir * run, d.y);
		e.x = side < 0.5 ? min(e.x, CENTER_GAP - 0.01) : max(e.x, 1.0 - CENTER_GAP + 0.01);
		mask = max(mask, line_mask(uv, d, e));
		tip = e;
	}
	mask = max(mask, pad_ring(uv, tip));
	float near_edge = side < 0.5 ? uv.x : 1.0 - uv.x;
	float density = mix(0.72, 1.0, smoothstep(0.28, 0.0, near_edge));
	return mask * density;
}

float pcb_traces(vec2 uv) {
	float lane = min(uv.x, 1.0 - uv.x);
	float mid_clear = 1.0 - smoothstep(0.24, 0.36, lane);
	if (mid_clear < 0.001) {
		return 0.0;
	}
	float row = floor(uv.y * ROWS);
	float traces = 0.0;
	for (float slot = 0.0; slot < 5.0; slot += 1.0) {
		traces = max(traces, trace_slot(uv, row - 1.0, 0.0, slot));
		traces = max(traces, trace_slot(uv, row, 0.0, slot));
		traces = max(traces, trace_slot(uv, row + 1.0, 0.0, slot));
		traces = max(traces, trace_slot(uv, row - 1.0, 1.0, slot));
		traces = max(traces, trace_slot(uv, row, 1.0, slot));
		traces = max(traces, trace_slot(uv, row + 1.0, 1.0, slot));
	}
	float edge = smoothstep(0.42, 0.0, min(uv.x, 1.0 - uv.x));
	return traces * edge * mid_clear * impact;
}

void fragment() {
	vec2 uv = UV;
	vec3 col = PINK;
	float alpha = pcb_traces(uv) * 0.96;
	if (kill > 0.5) {
		vec3 src = texture(screen, SCREEN_UV).rgb;
		vec3 punched = mix(src, vec3(1.0), 0.50);
		col = clamp((punched - 0.48) * 1.22 + 0.54, 0.0, 1.0);
		alpha = 1.0;
	}
	COLOR = vec4(col, alpha);
}