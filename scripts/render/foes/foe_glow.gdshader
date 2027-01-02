shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Camera-facing glows: orbs, flares, bursts and clouds. x scale is the size.

uniform vec3 colour : source_color = vec3(1.0, 0.3, 0.2);
// 0 orb, 1 flare, 2 burst, 3 cloud, 4 halo.
uniform int kind = 0;
uniform float power = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec2 corner = (UV - 0.5) * s;
	VERTEX = centre + INV_VIEW_MATRIX[0].xyz * corner.x - INV_VIEW_MATRIX[1].xyz * corner.y + INV_VIEW_MATRIX[2].xyz * s * 0.25;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 hot = mix(colour, vec3(1.0), 0.8);
	vec3 ink = colour * 0.1;
	vec3 c = vec3(0.0);
	float solid = 0.0;
	float halo = pow(clamp(1.0 - r, 0.0, 1.0), 2.0);
	if (kind == 0) {
		float e = 0.42 + 0.03 * sin(a * 5.0 + TIME * 20.0 + seed * 9.0);
		c = colour * halo * 1.1;
		if (r < e * 0.62) { c = hot * 1.2; solid = 1.0; }
		else if (r < e) { c = colour * 1.3; solid = 1.0; }
		else if (r < e + 0.07) { c = ink; solid = 0.85; }
	} else if (kind == 1) {
		float t = floor(TIME * 20.0);
		float ang = a + TIME * 3.0 + seed * 6.0;
		float spike = pow(abs(cos(ang * 3.0)), 8.0) * (0.8 + 0.2 * sin(t * 1.7));
		float spike2 = pow(abs(sin(ang * 4.0 + 1.0)), 10.0) * 0.6;
		float e = (0.28 + 0.6 * max(spike, spike2)) * power;
		float streak = clamp(1.0 - abs(p.y) * 14.0, 0.0, 1.0) * clamp(1.0 - abs(p.x), 0.0, 1.0);
		c = colour * (halo * 1.3 + streak * 1.5) * power;
		if (r < e * 0.55) { c = hot * 1.3; solid = 1.0; }
		else if (r < e) { c = colour * 1.3; solid = 1.0; }
		else if (r < e + 0.05 && power > 0.2) { c = ink; solid = 0.8; }
	} else if (kind == 2) {
		float ang = a + seed * 6.28;
		float jag = 0.5 + 0.5 * sin(ang * 7.0) * sin(ang * 3.0 + seed * 5.0);
		float grow = 1.0 - pow(1.0 - age, 3.0);
		float e = mix(0.45, 0.85, grow) * (0.7 + 0.3 * jag);
		float hole = age * age * 0.95 * (0.8 + 0.4 * jag);
		float lump = 0.5 + 0.5 * sin(p.x * 9.0 + seed * 20.0) * sin(p.y * 8.0 - seed * 13.0);
		c = colour * halo * (1.0 - age) * 1.4;
		float d = r - hole - lump * 0.25 * age;
		if (r < e && d > 0.0) {
			float k = r / e + age * 0.8;
			c = k < 0.6 ? hot * 1.3 : (k < 1.0 ? mix(colour, hot, 0.4) * 1.2 : colour * 1.2);
			if (r > e - 0.06) c = ink;
			solid = 1.0;
		}
	} else if (kind == 3) {
		float d = r - 0.55;
		for (int i = 0; i < 5; i++) {
			float q = float(i) * 1.2566 + seed * 6.28;
			d = min(d, length(p - vec2(cos(q), sin(q)) * 0.45) - 0.36 - 0.06 * sin(TIME * 1.5 + float(i) * 2.0 + seed * 9.0));
		}
		float body = 1.0 - smoothstep(-0.45, 0.05, d);
		vec3 tone = colour * (p.y < -0.1 + 0.15 * sin(p.x * 5.0 + seed * 8.0) ? 1.0 : 0.78);
		solid = body * 0.5 * power;
		c = tone * solid;
	} else {
		c = colour * halo * power;
	}
	// Soft glow keeps some body so it still reads on pale floors.
	float soft = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0) * 0.4;
	if (solid < soft) { c *= 0.85; solid = soft; }
	ALBEDO = c;
	ALPHA = solid;
}
