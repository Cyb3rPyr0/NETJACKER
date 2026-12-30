shader_type spatial;
// Floor warnings and live hazards of themed enemies.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 colour : source_color = vec4(1.0, 0.3, 0.2, 1.0);
// 0 disc, 1 lane, 2 ring, 3 cone, 4 square.
uniform int shape = 0;
uniform float fill = 0.0;
uniform float live = 0.0;
uniform float fade = 1.0;
uniform vec2 extent = vec2(1.0);
uniform float inner = 0.8;
uniform float arc = 0.6;
uniform float churn = 0.0;
uniform float rails = 0.0;
uniform float gaps = 0.0;

varying vec2 at;

void vertex() {
	at = VERTEX.xz * 2.0;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 m = at * extent;
	float edge; float along; float r = length(at);
	if (shape == 1) {
		edge = min(extent.x - abs(m.x), extent.y - abs(m.y));
		along = at.y * 0.5 + 0.5;
	} else if (shape == 4) {
		edge = min(extent.x - abs(m.x), extent.y - abs(m.y));
		along = max(abs(at.x), abs(at.y));
	} else if (shape == 2) {
		edge = min(1.0 - r, r - inner) * extent.x;
		along = 0.0;
		if (gaps > 0.0 && fract(atan(at.x, at.y) / 6.2832 * gaps) < 0.35) discard;
	} else {
		edge = (1.0 - r) * extent.x;
		along = r;
		if (shape == 3) {
			float a = abs(atan(at.x, at.y));
			edge = min(edge, (arc - a) * r * extent.x);
		}
	}
	if (edge < 0.0) discard;
	float rim = 1.0 - smoothstep(0.05, 0.11, edge);
	float inside = step(along, fill);
	vec3 c = colour.rgb;
	if (shape == 2) inside = fill;
	float a = 0.16 + inside * 0.3;
	a = max(a, rim * 0.9);
	if (rails > 0.0) {
		float rail = 1.0 - smoothstep(0.05, 0.09, abs(abs(m.x) - extent.x * 0.6));
		float tie = step(0.8, fract(m.y * 1.4)) * step(abs(m.x), extent.x * 0.75);
		a = max(max(rail, tie * 0.6) * inside, 0.1 + rim * 0.4);
	}
	if (live > 0.0) {
		float n = noise(m * 2.2 + vec2(TIME * 1.5, -TIME * 2.5 * churn)) * 0.6 + noise(m * 5.0 - TIME * 2.0) * 0.4;
		float body = mix(0.75, 0.55 + 0.4 * step(0.5, n), step(0.01, abs(churn)));
		c = mix(c, vec3(1.0), (shape == 2 ? 0.5 * smoothstep(inner, 1.0, r) : 0.35 * step(0.62, n) * step(0.01, abs(churn))));
		a = mix(a, max(body, rim), live);
	}
	ALBEDO = c * 1.3;
	ALPHA = clamp(a, 0.0, 1.0) * fade;
}
