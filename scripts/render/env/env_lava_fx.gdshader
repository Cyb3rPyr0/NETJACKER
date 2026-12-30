shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Bubbles that swell and pop on lava, and embers that rise off it. Every piece moves in the vertex shader.
// VERTEX is the corner at full size. CUSTOM0 is the piece's spot on the lava and its phase.
// UV is (rate, 0). UV2 is (size, rise). A rise of 0 makes a bubble.

uniform float glow = 1.0;
varying float shade;
varying float life;
varying float ember;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	float phase = CUSTOM0.w;
	float clock = TIME * UV.x + phase * 17.0;
	life = fract(clock);
	float turn = floor(clock);
	vec3 at = CUSTOM0.xyz;
	vec3 off = VERTEX - at;
	shade = off.y / UV2.x;
	ember = UV2.y > 0.0 ? 1.0 : 0.0;
	if (ember > 0.5) {
		float a = hash(turn + phase * 31.0) * 6.283;
		at += vec3(cos(a) * 0.25 * life + sin(clock * 9.0) * 0.04, life * UV2.y, sin(a) * 0.25 * life);
		float s = (1.0 - life) * step(0.4, hash(turn * 1.3 + phase * 7.0));
		VERTEX = at + off * s;
	} else {
		float s = smoothstep(0.0, 0.8, life) * (1.0 - step(0.86, life));
		VERTEX = at + off * vec3(s, s * 0.8, s);
	}
}

void fragment() {
	vec3 c;
	if (ember > 0.5) {
		c = mix(vec3(1.0, 0.75, 0.25), vec3(0.9, 0.2, 0.02), life);
	} else {
		c = mix(vec3(0.85, 0.25, 0.02), vec3(1.0, 0.62, 0.12), smoothstep(0.3, 0.5, shade));
		c = mix(c, vec3(1.0, 0.9, 0.5), smoothstep(0.8, 0.9, shade));
	}
	ALBEDO = c * glow;
}
