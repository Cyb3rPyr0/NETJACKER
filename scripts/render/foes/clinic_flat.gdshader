shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Chief Surgeon floor marks and walls. Works as a foe_zone mark (fill, live, fade, extent) and as a burst (age).

uniform vec3 colour : source_color = vec3(0.9, 0.05, 0.3);
uniform vec3 second : source_color = vec3(0.1, 0.8, 1.0);
// 0 lane mark, 1 target mark, 2 charge mark, 3 pulse ring, 4 pulse wall, 5 heal seal, 6 heal wall,
// 7 scar, 8 shock ring, 9 saw whirl, 10 shadow, 11 reticle.
uniform int kind = 0;
uniform float power = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float fill = 0.0;
uniform float live = 0.0;
uniform float fade = 1.0;
uniform vec2 extent = vec2(1.0);
uniform float gaps = 0.0;
uniform float span = 20.0;
uniform float hurt = 0.0;

varying vec3 at;
void vertex() { at = VERTEX; }

float hash(float n) { return fract(sin(n * 91.345 + seed * 17.0) * 43758.5453); }
float n1(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }
float plus(vec2 p, float s, float w) { p = abs(p); return min(max(p.x - s, p.y - w), max(p.y - s, p.x - w)); }
// One heartbeat, 0..1 along.
float ecg(float t) {
	t = fract(t);
	if (t < 0.3) return 0.0;
	if (t < 0.36) return (t - 0.3) / 0.06 * -0.25;
	if (t < 0.44) return mix(-0.25, 1.0, (t - 0.36) / 0.08);
	if (t < 0.52) return mix(1.0, -0.6, (t - 0.44) / 0.08);
	if (t < 0.58) return mix(-0.6, 0.0, (t - 0.52) / 0.06);
	if (t < 0.8) return sin((t - 0.58) / 0.22 * 3.14159) * 0.2;
	return 0.0;
}


void lay(inout vec4 o, vec3 c, float a) {
	a = clamp(a, 0.0, 1.0);
	float na = a + o.a * (1.0 - a);
	o.rgb = (c * a + o.rgb * o.a * (1.0 - a)) / max(na, 0.0001);
	o.a = na;
}
// An inked stroke of half width w around distance d.
void stroke(inout vec4 o, float d, float w, vec3 c) {
	d = abs(d);
	if (d < w) lay(o, c, 1.0); else if (d < w + 0.05) lay(o, colour * 0.12, 0.9);
}

void fragment() {
	vec4 o = vec4(0.0);
	vec2 p = at.xz * 2.0;
	vec2 m = p * extent;
	float r = length(p);
	float R = r * extent.x;
	float a = atan(p.x, p.y);
	float u = a / 6.2832;
	vec3 hot = mix(colour, vec3(1.0), 0.85);
	vec3 ink = colour * 0.12;
	float late = smoothstep(0.7, 1.0, fill) * step(0.5, fract(TIME * 10.0));

	if (kind == 0) {
		float edge = min(extent.x - abs(m.x), extent.y - abs(m.y));
		float along = p.y * 0.5 + 0.5;
		float inside = step(along, fill);
		lay(o, ink, 0.28 + inside * 0.15);
		lay(o, colour, 0.15 + inside * 0.35);
		// Stitches crossing the cut line.
		float s = fract(m.y * 1.2);
		vec2 q = vec2(m.x, (s - 0.5) / 1.2);
		if (inside > 0.5 && abs(abs(q.x) - abs(q.y) * 1.4) < 0.06 && abs(q.x) < extent.x * 0.6) lay(o, hot, 0.75);
		if (abs(m.x) < 0.04 && fract(m.y * 2.0) < 0.6) lay(o, hot, 0.9);
		float front = abs(along - fill) * extent.y * 2.0;
		if (front < 0.12) lay(o, hot, 1.0);
		if (edge < 0.16) lay(o, ink, 1.0);
		if (edge > 0.04 && edge < 0.12) lay(o, mix(colour, hot, late), 1.0);
		if (live > 0.0) { o = vec4(0.0); lay(o, colour, 0.6 * (1.0 - abs(p.x))); }
	} else if (kind == 1 || kind == 2) {
		if (r > 1.0) discard;
		float edge = extent.x - R;
		float inside = step(r, fill);
		lay(o, ink, 0.3 + inside * 0.15);
		lay(o, colour, 0.15 + inside * 0.35);
		if (kind == 1) {
			// X-ray grid and a closing ring.
			vec2 g = abs(fract(m * 2.0) - 0.5);
			if (max(g.x, g.y) > 0.46) lay(o, second, 0.35 + inside * 0.3);
			float sweep = fract(u - TIME * 1.5);
			lay(o, second, pow(sweep, 5.0) * 0.5);
			stroke(o, R - mix(extent.x, 0.3, fill), 0.05, second);
			float d = plus(m, 0.55, 0.18);
			if (d < 0.0) lay(o, mix(colour, hot, 0.3 + late * 0.7), 1.0); else if (d < 0.07) lay(o, ink, 1.0);
		} else {
			float beats = 6.0;
			float e = ecg(u * beats + TIME * 0.8) * 0.5;
			stroke(o, R - (extent.x * 0.72 + e), 0.06, second);
			float bolt = abs(fract(u * 8.0) - 0.5 + (hash(floor(R * 3.0) + floor(TIME * 12.0)) - 0.5) * 0.2);
			if (inside > 0.5 && bolt < 0.03) lay(o, hot, 0.8);
		}
		if (abs(R - fill * extent.x) < 0.07) lay(o, hot, 1.0);
		float ticks = step(0.5, fract(u * 24.0 + TIME * 0.5));
		if (edge > 0.24 && edge < 0.38 && ticks > 0.5) lay(o, hot, 0.9);
		if (edge < 0.18) lay(o, ink, 1.0);
		if (edge > 0.05 && edge < 0.13) lay(o, mix(colour, hot, late), 1.0);
		if (live > 0.0) { o = vec4(0.0); lay(o, mix(colour, hot, 0.3 * step(0.5, fract(R * 2.0 - age * 8.0))), 0.85); }
	} else if (kind == 3 || kind == 4) {
		float g = kind == 3 ? u : UV.x;
		float seg = fract(g * gaps);
		if (gaps > 0.0 && seg < 0.35) discard;
		float cap = gaps > 0.0 ? min(seg - 0.35, 1.0 - seg) / gaps * 6.2832 : 1.0;
		if (kind == 3) {
			float back = extent.x - R;
			if (back < 0.0 || back > 2.2) discard;
			float circ = u * max(floor(extent.x * 2.0), 4.0);
			lay(o, colour, (1.0 - back / 2.2) * 0.6);
			float e = 1.4 + ecg(circ + TIME) * 0.4;
			stroke(o, back - e, 0.07, second);
			if (back < 0.95) {
				float jag = (hash(floor(u * extent.x * 8.0) + floor(TIME * 20.0)) - 0.5) * 0.12;
				float d = abs(back - 0.47 + jag);
				if (d < 0.12) lay(o, hot, 1.0);
				else if (d < 0.27) lay(o, mix(colour, hot, 0.35), 1.0);
				else if (d < 0.4) lay(o, colour, 1.0);
				else lay(o, ink, 1.0);
			}
			if (cap * R < 0.1 && back < 0.95) lay(o, ink, 1.0);
		} else {
			float h = UV.y;
			float mm = UV.x * span;
			float top = 0.6 + 0.38 * ecg(mm * 0.35 + TIME * 1.5) + 0.1 * hash(floor(mm * 3.0) + floor(TIME * 16.0));
			top *= smoothstep(0.0, 0.08, cap);
			if (h > top) discard;
			float k = h / max(top, 0.01);
			lay(o, colour, 0.9 - k * 0.4);
			if (fract(h * 5.0 - TIME * 4.0) < 0.15) lay(o, second, 0.5);
			if (k > 0.86) lay(o, hot, 1.0);
			else if (k > 0.78) lay(o, ink, 0.9);
			if (h < 0.1) lay(o, hot, 1.0);
		}
	} else if (kind == 5) {
		if (r > 1.0) discard;
		float edge = extent.x - R;
		vec3 c = mix(colour, vec3(1.0, 0.3, 0.1), hurt * 0.6);
		lay(o, ink, 0.45);
		lay(o, c, step(r, fill) * 0.4);
		float wave = fract(r * 3.0 + TIME * 1.2);
		lay(o, c, smoothstep(0.8, 1.0, wave) * 0.4);
		float rot = TIME * 0.4;
		vec2 q = mat2(vec2(cos(rot), sin(rot)), vec2(-sin(rot), cos(rot))) * m;
		float d = plus(q, extent.x * 0.62, extent.x * 0.2);
		if (d < 0.0) lay(o, mix(c, hot, 0.25), 0.85);
		stroke(o, d, 0.05, hot);
		stroke(o, R - extent.x * 0.78 - ecg(u * 6.0 - TIME * 0.6) * 0.3, 0.05, hot);
		// Progress ring.
		float prog = step(fract(u), fill);
		if (edge < 0.42) lay(o, ink, 1.0);
		if (edge > 0.08 && edge < 0.34) lay(o, prog > 0.5 ? mix(c, hot, 0.3) : c * 0.4, 1.0);
		if (edge < 0.42 && fract(u * 32.0) < 0.12) lay(o, ink, 1.0);
	} else if (kind == 6) {
		float h = UV.y;
		float mm = UV.x * span;
		lay(o, colour, (1.0 - h) * 0.5);
		// Rising crosses.
		vec2 g = vec2(mm * 0.6, h * 2.2 - TIME * 1.2);
		vec2 id = floor(g);
		vec2 f = fract(g) - 0.5;
		if (hash(id.x * 3.1 + id.y * 7.7) > 0.55) {
			float d = plus(f, 0.3, 0.1);
			float al = 1.0 - h;
			if (d < 0.0) lay(o, hot, al); else if (d < 0.06) lay(o, ink, al);
		}
		float col = step(0.7, hash(floor(mm * 3.0)));
		lay(o, mix(colour, hot, 0.5), col * (1.0 - h) * (0.3 + 0.3 * sin(TIME * 4.0 + floor(mm * 3.0))));
		if (h < 0.06) lay(o, hot, 1.0);
	} else if (kind == 7) {
		// A stitched scar left on the floor.
		float taper = smoothstep(0.0, 2.0, extent.y - abs(m.y));
		float wob = (n1(m.y * 1.5) - 0.5) * 0.2;
		float d = abs(m.x - wob);
		float w = 0.16 * taper;
		float out_ = 1.0 - smoothstep(0.6, 1.0, age);
		lay(o, colour, (1.0 - smoothstep(0.0, extent.x, d)) * 0.35 * taper);
		if (d < w) lay(o, mix(mix(colour, hot, 0.5), ink, smoothstep(0.0, 0.5, age)), 1.0);
		else if (d < w + 0.06 && w > 0.02) lay(o, ink, 0.9);
		float s = (fract(m.y * 1.1) - 0.5) / 1.1;
		if (abs(s + m.x * 0.3) < 0.04 && d < 0.4 * taper && age > 0.15) lay(o, ink, 0.9);
		o.a *= out_;
	} else if (kind == 8) {
		float g = 1.0 - pow(1.0 - age, 3.0);
		float front = mix(0.2, 0.95, g);
		float w = 0.09 * (1.0 - age) + 0.005;
		float back = front - r;
		lay(o, colour, step(0.0, back) * smoothstep(front - 0.4, front, r) * 0.5 * (1.0 - age));
		float d = abs(back - w) / w;
		if (d < 0.4) lay(o, hot, 1.0); else if (d < 1.0) lay(o, colour, 1.0); else if (d < 1.2) lay(o, ink, 0.9);
		if (fract(u * 12.0 + seed) < 0.5) {
			float d2 = abs(r - front * 0.72) / (w * 0.4);
			if (d2 < 1.0) lay(o, second, 1.0);
		}
	} else if (kind == 9) {
		if (r > 1.0) discard;
		float s = fract(u * 4.0 + TIME * 3.0 - r * 0.8);
		float band = smoothstep(0.4, 0.7, r) * (1.0 - smoothstep(0.92, 1.0, r));
		float k = s * s * band;
		lay(o, colour, k * 0.8);
		if (k > 0.65) lay(o, hot, 1.0); else if (k > 0.45) lay(o, colour, 1.0); else if (k > 0.38) lay(o, ink, 0.8);
	} else if (kind == 10) {
		lay(o, vec3(0.02, 0.03, 0.06), (1.0 - smoothstep(0.5, 1.0, r)) * 0.5);
	} else {
		// Lock-on brackets.
		vec2 q = abs(p);
		float box_ = max(q.x, q.y);
		if (min(q.x, q.y) > 0.4) stroke(o, box_ - 0.85, 0.06, colour);
		stroke(o, r - 0.5, 0.04, second);
		if (min(q.x, q.y) < 0.04 && box_ > 0.25 && box_ < 0.7) lay(o, ink, 1.0);
	}
	ALBEDO = o.rgb;
	ALPHA = o.a * clamp(power * fade, 0.0, 1.0);
}
