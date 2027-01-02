shader_type spatial;
// Drawn cloud: a few round lobes, three flat tones and an ink rim. Used for dust, smoke, fire and oil drops.
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled;

uniform vec3 light_tone : source_color = vec3(0.4);
uniform vec3 mid_tone : source_color = vec3(0.25);
uniform vec3 dark_tone : source_color = vec3(0.14);
uniform vec3 ink_color : source_color = vec3(0.012);
uniform float power = 1.0;
uniform float seed = 0.0;
uniform float worn = 0.0;
uniform float ink_width = 0.075;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec2 corner = (UV - 0.5) * length(MODEL_MATRIX[0].xyz);
	VERTEX = centre + INV_VIEW_MATRIX[0].xyz * corner.x - INV_VIEW_MATRIX[1].xyz * corner.y;
}

float lobes(vec2 p, float grow) {
	float d = length(p) - 0.50 * grow;
	for (int i = 0; i < 7; i++) {
		float a = float(i) * 0.8976 + seed * 6.28;
		float size = 0.24 + 0.11 * fract(sin(float(i) * 12.9 + seed * 78.2) * 43758.5);
		d = min(d, length(p - vec2(cos(a), sin(a)) * 0.50) - size * grow);
	}
	return d;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = lobes(p, 1.0);
	// Wears away through scrolling noise, not a flat fade.
	float n = sin(p.x * 6.0 + seed * 40.0 + TIME * 1.4) * sin(p.y * 5.0 - seed * 23.0 - TIME * 1.1);
	n += 0.55 * sin((p.x * 1.7 - p.y) * 9.0 + seed * 11.0 + TIME * 2.2);
	n += 0.35 * sin(p.x * 13.0 - TIME * 3.0 + seed * 5.0) * sin(p.y * 11.0 + TIME * 2.4);
	float left = n * 0.42 + 0.82 - worn * 1.78;
	if (d > 0.0 || left < 0.0) {
		discard;
	}
	vec3 tone = mid_tone;
	float high = lobes(p + vec2(0.13, 0.17), 0.74);
	float low = lobes(p + vec2(0.10, 0.13), 0.96);
	if (high < 0.0) {
		tone = light_tone;
	} else if (low > 0.0) {
		tone = dark_tone;
	}
	tone *= power;
	if (d > -ink_width || (left < 0.10 && worn > 0.05)) {
		tone = ink_color;
	}
	ALBEDO = tone;
}
