shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Shaped energy: shock walls, slashes, crescents, shields, curtains and scorch marks.

uniform vec3 colour : source_color = vec3(1.0, 0.3, 0.2);
// 0 ring wall, 1 slash, 2 crescent, 3 shield, 4 curtain, 5 scorch, 6 shock, 7 whirl, 8 floor glow, 9 scorch lane.
uniform int kind = 0;
uniform float power = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float gaps = 0.0;
uniform float arc = 1.0;
uniform float span = 8.0;
uniform float flip = 1.0;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 13.0) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 hot = mix(colour, vec3(1.0), 0.75);
	vec3 ink = colour * 0.1;
	vec3 c = vec3(0.0);
	float solid = 0.0;
	vec2 p = at.xz * 2.0;
	float r = length(p);
	float a = atan(p.x, p.y);
	if (kind == 0 || kind == 4) {
		float u = UV.x; float h = UV.y;
		if (gaps > 0.0 && fract(u * gaps) < 0.35) discard;
		float m = u * span;
		float top;
		if (kind == 4) {
			// Blocks of data.
			float col = floor(m * 2.5);
			top = 0.55 + 0.45 * hash(vec2(col, floor(TIME * 8.0 + hash(vec2(col, 1.0)) * 4.0)));
			vec2 cell = vec2(col, floor(h * 6.0 - TIME * 6.0));
			float lit = step(0.55, hash(cell));
			vec2 g = fract(vec2(m * 2.5, h * 6.0 - TIME * 6.0));
			float grid = step(0.12, g.x) * step(0.15, g.y);
			float body = step(h, top);
			c = colour * body * (0.25 + lit * grid * 0.9) * (1.2 - h * 0.6);
			solid = body * lit * grid * 0.5;
			if (h < 0.12 || (h < top && h > top - 0.07)) { c = hot * 1.2; solid = 1.0; }
		} else {
			float n = noise(vec2(m * 1.5, TIME * 5.0));
			top = 0.35 + 0.65 * n;
			float k = h / top;
			if (k > 1.0) discard;
			c = colour * (1.0 - k) * 1.1;
			solid = (1.0 - k) * 0.35;
			if (h < 0.16) { c = hot * 1.2; solid = 0.9; }
			else if (k > 0.86) { c = mix(colour, hot, 0.4); solid = 0.7; }
		}
		c *= power; solid *= power;
	} else if (kind == 1) {
		float t = (a * flip + arc) / (2.0 * arc);
		if (t < 0.0 || t > 1.0 || r > 1.0) discard;
		float head = min(age * 3.0, 1.0);
		float back = head - t;
		if (back < 0.0) discard;
		float tail = clamp(1.0 - back / (0.9 - age * 0.5), 0.0, 1.0) * (1.0 - smoothstep(0.5, 1.0, age));
		float thick = 0.5 * tail * smoothstep(0.0, 0.08, back + 0.02);
		float d = 0.97 - r;
		float lines = step(0.6, noise(vec2(r * 22.0, t * 2.0)));
		c = colour * 0.35 * tail * smoothstep(0.2, 0.9, r);
		if (d > 0.0 && d < thick) {
			float k = d / thick;
			c = k < 0.35 ? hot * 1.3 : (k < 0.7 ? mix(colour, hot, 0.35) * 1.2 : colour * 1.2);
			solid = 1.0;
			if (k > 0.6 && lines < 0.5) { c *= 0.5; solid = 0.3; }
		} else if (d > -0.02 && d < thick + 0.02 && thick > 0.04) { c = ink; solid = 0.8; }
	} else if (kind == 2) {
		// Crescent bulging toward +z.
		float x = abs(p.x);
		float front = 0.55 - x * x * 0.9;
		float thick = 0.75 * (1.0 - x * x);
		float d = front - p.y;
		float lines = noise(vec2(p.x * 14.0, p.y * 2.0 + TIME * 14.0));
		float k = d / max(thick, 0.001);
		if (d < -0.1 || k > 1.6 || x > 0.99) discard;
		c = colour * clamp(1.0 - k * 0.65, 0.0, 1.0) * (0.4 + lines) * step(0.0, d);
		if (d >= 0.0 && k < 0.22) { c = hot * 1.3; solid = 1.0; }
		else if (d >= 0.0 && k < 0.5 + lines * 0.3) { c = colour * 1.3; solid = 0.9; }
		else if (d < 0.0 && d > -0.05) { c = ink; solid = 0.8; }
	} else if (kind == 3) {
		float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
		vec2 q = vec2(atan(at.x, at.z) * 4.0, at.y * 9.0);
		vec2 s = vec2(1.0, 1.732);
		vec4 hc = floor(vec4(q, q - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
		vec4 hh = vec4(q - hc.xy * s, q - (hc.zw + 0.5) * s);
		vec4 hx = dot(hh.xy, hh.xy) < dot(hh.zw, hh.zw) ? vec4(hh.xy, hc.xy) : vec4(hh.zw, hc.zw + 0.5);
		vec2 e = abs(hx.xy);
		float edge = max(dot(e, s * 0.5), e.x);
		float line = smoothstep(0.42, 0.47, edge);
		float glint = step(0.93, hash(hx.zw + floor(TIME * 3.0)));
		float scan = smoothstep(0.08, 0.0, abs(at.y * 2.0 - (fract(TIME * 0.6) * 2.0 - 1.0)));
		float f = pow(rim, 2.0);
		c = colour * (f * 1.1 + line * (0.15 + f * 1.2 + scan * 0.6) + glint * 0.25 + scan * 0.2) * power;
		solid = (f * 0.4 + line * 0.15) * power;
	} else if (kind == 5 || kind == 9) {
		float d; vec2 q = p;
		if (kind == 9) { q = vec2(p.x, p.y * span * 0.5); d = max(abs(p.x) * 1.0, smoothstep(0.9, 1.0, abs(p.y))); }
		else d = r;
		float n = noise(q * 4.0) * 0.6 + noise(q * 9.0) * 0.4;
		float body = 1.0 - smoothstep(0.45, 0.95, d + (n - 0.5) * 0.6);
		float fade = 1.0 - smoothstep(0.6, 1.0, age);
		float crack = kind == 9 ? abs(p.x + (noise(vec2(q.y * 1.5, 3.0)) - 0.5) * 0.8) * 6.0 : abs(sin(a * 4.0 + n * 5.0)) * r * 4.0;
		float heat = (1.0 - smoothstep(0.0, 0.25, crack)) * body * clamp(1.0 - age * 2.2, 0.0, 1.0);
		solid = body * 0.6 * fade;
		c = vec3(0.02) * solid + mix(colour, hot, heat * 0.5) * heat * 1.5;
	} else if (kind == 6) {
		float front = mix(0.2, 0.95, 1.0 - pow(1.0 - age, 3.0));
		float jag = 0.03 * sin(a * 13.0 + seed * 9.0) + 0.02 * sin(a * 29.0);
		float thick = 0.2 * (1.0 - age) * (0.75 + 0.25 * sin(a * 7.0 + seed * 3.0));
		float back = front + jag - r;
		c = colour * 0.5 * (1.0 - age) * step(0.0, back) * smoothstep(front - 0.5, front, r);
		if (back > 0.0 && back < thick) { c = back < thick * 0.45 ? hot * 1.2 : colour * 1.2; solid = 1.0; }
		else if (back > -0.02 && back < thick + 0.02 && thick > 0.03) { c = ink; solid = 0.8; }
	} else if (kind == 7) {
		if (r > 1.0) discard;
		float t = fract((a * 3.0 / 6.2832) - TIME * 2.2 + r * 0.5);
		float band = smoothstep(0.3, 0.75, r) * (1.0 - smoothstep(0.93, 1.0, r));
		float k = pow(t, 3.0) * band;
		c = colour * k * 1.2;
		if (k > 0.75) { c = hot * 1.2; solid = 1.0; }
		else if (k > 0.45) { c = colour * 1.3; solid = 0.9; }
		c *= power; solid *= power;
	} else {
		c = colour * pow(clamp(1.0 - r, 0.0, 1.0), 1.8) * power;
	}
	if (kind != 5 && kind != 9) {
		float soft = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0) * 0.4;
		if (solid < soft) { c *= 0.85; solid = soft; }
	}
	ALBEDO = c;
	ALPHA = solid;
}
