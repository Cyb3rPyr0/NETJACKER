shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

// Stylized torch flame. UV.y is 0 at the cup and 1 at the tip.

uniform float seed = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	float t = UV.y;
	float wave = sin(TIME * 9.0 + seed + t * 6.0) * 0.035 * t;
	wave += sin(TIME * 14.0 + seed * 1.7) * 0.02 * t;
	VERTEX.x += wave;
	VERTEX.y += sin(TIME * 11.0 + seed) * 0.03 * t;
}

void fragment() {
	float t = clamp(UV.y, 0.0, 1.0);
	float x = abs(UV.x - 0.5) * 2.0;
	float rise = TIME * 2.4 + seed;
	float n = noise(vec2(UV.x * 3.0 + seed, t * 4.0 - rise));
	n = n * 0.65 + noise(vec2(UV.x * 7.0, t * 8.0 - rise * 1.6)) * 0.35;
	float width = mix(0.95, 0.08, t * t);
	float edge = width * (0.72 + n * 0.45);
	float body = smoothstep(edge, edge - 0.28, x) * smoothstep(0.0, 0.08, t) * smoothstep(1.0, 0.72, t);
	float core = smoothstep(edge * 0.38, 0.0, x) * smoothstep(0.62, 0.04, t);
	vec3 outer = vec3(1.0, 0.28, 0.05);
	vec3 mid = vec3(1.0, 0.62, 0.12);
	vec3 hot = vec3(1.0, 0.96, 0.78);
	vec3 white = vec3(1.0, 1.0, 0.94);
	vec3 col = mix(outer, mid, smoothstep(0.85, 0.25, t));
	col = mix(col, hot, core);
	col = mix(col, white, core * smoothstep(0.28, 0.02, t) * 0.85);
	ALBEDO = col * body;
	ALPHA = body;
}
