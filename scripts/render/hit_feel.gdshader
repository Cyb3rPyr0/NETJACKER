shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;

const vec3 PINK = vec3(0.9372549, 0.0, 0.5686275);
const float LINE = 0.0032;
const float PAD_R = 0.010;
const float PAD_W = 0.0016;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float hash1(float p) {
	return fract(sin(p * 127.1) * 43758.5453);
}

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
	return length(pa - ba * h);
}

float draw_seg(vec2 p, vec2 a, vec2 b, float w) {
	return 1.0 - smoothstep(w, w + 0.0012, seg_dist(p, a, b));
}

float draw_pad(vec2 p, vec2 c) {
	float d = length(p - c);
	float outer = 1.0 - smoothstep(PAD_R, PAD_R + 0.001, d);
	float inner = smoothstep(PAD_R - PAD_W, PAD_R - PAD_W - 0.001, d);
	return outer * inner;
}

float trace_side(vec2 uv, float band, float side) {
	float pick = hash(vec2(band, side + 17.0));
	if (pick < 0.22) {
		return 0.0;
	}
	float y = (band + 0.5) / 26.0 + (hash1(band * 2.1 + side) - 0.5) * 0.018;
	float x_start = side < 0.5 ? 0.0 : 1.0;
	float reach = mix(0.10, 0.36, hash(vec2(band * 0.7, side)));
	float x_end = side < 0.5 ? reach : 1.0 - reach;
	float t = 0.0;
	vec2 a = vec2(x_start, y);
	vec2 b = vec2(x_end, y);
	t = max(t, draw_seg(uv, a, b, LINE));
	vec2 tip = b;
	if (hash(vec2(band * 1.3, side * 3.0)) > 0.32) {
		float run = mix(0.05, 0.12, hash1(band + side * 5.0));
		float rise = mix(0.03, 0.08, hash1(band + side * 9.0));
		float dir = side < 0.5 ? 1.0 : -1.0;
		vec2 c = vec2(x_end + dir * run, y + rise);
		t = max(t, draw_seg(uv, b, c, LINE));
		vec2 d = vec2(c.x + dir * mix(0.04, 0.11, hash1(band + 11.0)), c.y);
		t = max(t, draw_seg(uv, c, d, LINE));
		tip = d;
	}
	t = max(t, draw_pad(uv, tip));
	if (hash(vec2(band * 2.0, side)) > 0.55) {
		t = max(t, draw_pad(uv, mix(a, tip, 0.35)));
	}
	return t;
}

float pcb_traces(vec2 uv) {
	float edge = smoothstep(0.40, 0.04, min(uv.x, 1.0 - uv.x));
	float strength = edge * impact;
	float band = floor(uv.y * 26.0);
	float traces = 0.0;
	traces = max(traces, trace_side(uv, band - 1.0, 0.0));
	traces = max(traces, trace_side(uv, band - 1.0, 1.0));
	traces = max(traces, trace_side(uv, band, 0.0));
	traces = max(traces, trace_side(uv, band, 1.0));
	traces = max(traces, trace_side(uv, band + 1.0, 0.0));
	traces = max(traces, trace_side(uv, band + 1.0, 1.0));
	return traces * strength;
}

void fragment() {
	vec2 uv = UV;
	vec3 col = PINK;
	float alpha = pcb_traces(uv) * 0.94;
	if (kill > 0.5) {
		vec3 src = texture(screen, SCREEN_UV).rgb;
		vec3 punched = mix(src, vec3(1.0), 0.50);
		col = clamp((punched - 0.48) * 1.22 + 0.54, 0.0, 1.0);
		alpha = 1.0;
	}
	COLOR = vec4(col, alpha);
}