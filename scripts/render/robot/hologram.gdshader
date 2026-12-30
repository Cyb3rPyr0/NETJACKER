shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, shadows_disabled, fog_disabled;
// A past build projected in light. Keeps the shading of each panel so parts and weapons stay readable.

uniform vec3 step_light : source_color;
uniform float self_light = 0.75;
uniform bool many = false;
uniform vec3 tones[64] : source_color;
uniform float shine[16];
uniform vec3 glow : source_color = vec3(0.2, 0.8, 1.0);
uniform float phase = 0.0;

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
varying flat int slot;
varying float height;

void vertex() {
	slot = int(UV.x);
	vec4 w = MODEL_MATRIX * vec4(VERTEX, 1.0);
	height = w.y;
	float t = TIME + phase;
	// Now and then a thin slice slips sideways.
	float slip = step(0.93, fract(t * 0.23)) * step(0.5, fract(w.y * 3.0 + t * 7.0));
	w.x += slip * 0.04 * sin(w.y * 40.0 + t * 30.0);
	VERTEX = (inverse(MODEL_MATRIX) * w).xyz;
}

void fragment() {
	float t = TIME + phase;
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(KEY)) * 0.5 + 0.5;
	float shade = lit > 0.95 ? 1.0 : (lit > 0.77 ? 0.7 : (lit > 0.45 ? 0.42 : 0.22));
	vec3 tone = many ? tones[slot * 4 + 2] : step_light;
	float own = many ? abs(shine[slot]) : self_light;
	float rim = 1.0 - clamp(abs(dot(n, normalize(VIEW))), 0.0, 1.0);
	rim = rim > 0.7 ? 1.0 : rim * rim;
	float lines = 0.82 + 0.18 * step(0.4, fract(height * 16.0 - t * 1.5));
	float sweep = smoothstep(0.16, 0.0, abs(fract(height * 0.35 - t * 0.28) - 0.5));
	float flicker = 0.94 + 0.06 * sin(t * 23.0) * sin(t * 7.0);
	float grey = clamp(dot(tone, vec3(0.3, 0.55, 0.15)) * 2.2, 0.0, 1.0);
	vec3 c = glow * (0.06 + 0.55 * shade * (0.3 + 0.9 * grey));
	c = mix(c, tone * shade * 1.2, 0.3);
	c += glow * (rim * 0.45 + sweep * 0.25);
	float a = 0.72 + 0.15 * shade + 0.2 * rim + 0.1 * sweep;
	if (own > 0.9) {
		c = mix(tone, vec3(1.0), 0.3);
		a = 1.0;
	}
	ALBEDO = c * lines * flicker;
	ALPHA = clamp(a * lines, 0.0, 1.0);
}
