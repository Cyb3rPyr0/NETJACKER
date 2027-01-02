shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Burst rings: two counter-rotating bands and a radial pulse running out to the edge.

uniform vec3 colour : source_color = vec3(0.2, 0.9, 1.0);
uniform vec3 hot : source_color = vec3(0.92, 1.0, 1.0);
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float cheap = 0.0;

float hash(float n) {
	return fract(sin(n * 91.345 + seed * 17.0) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	float life = 1.0 - age;
	vec3 ink = colour * 0.08;
	vec3 c = vec3(0.0);
	float solid = 0.0;

	// Outer ring, clockwise, broken into short tech ticks.
	float spin_a = a + TIME * 7.5 + seed;
	float front_a = mix(0.18, 0.94, 1.0 - pow(1.0 - age, 3.0));
	float thick_a = 0.13 * life;
	float tick_a = step(0.22, fract(spin_a / 6.2832 * 14.0));
	float d_a = front_a - r;
	if (d_a > 0.0 && d_a < thick_a && tick_a > 0.5) {
		c = d_a < thick_a * 0.4 ? hot : colour * 1.25;
		solid = 1.0;
	} else if (d_a > -0.02 && d_a < thick_a + 0.02 && thick_a > 0.02 && tick_a > 0.5) {
		c = ink;
		solid = 0.85;
	}

	if (cheap < 0.5) {
		// Inner ring, counter-clockwise, slightly behind the outer front.
		float spin_b = a - TIME * 9.2 - seed * 1.7;
		float front_b = front_a * 0.72;
		float thick_b = 0.1 * life;
		float tick_b = step(0.28, fract(spin_b / 6.2832 * 10.0 + 0.4));
		float d_b = front_b - r;
		if (d_b > 0.0 && d_b < thick_b && tick_b > 0.5) {
			c = mix(colour, hot, 0.45) * 1.2;
			solid = 1.0;
		}

		// Radial pulse: a bright band that races from the middle to the rim.
		float pulse = fract(age * 2.4);
		float band = abs(r - mix(0.08, 0.96, pulse));
		float streak = 1.0 - smoothstep(0.0, 0.045, band);
		streak *= (0.45 + 0.55 * step(0.35, hash(floor(a * 8.0 + TIME * 12.0))));
		if (streak > 0.2) {
			c = mix(c, hot, streak);
			solid = max(solid, streak);
		}
	}

	// Short white peak at the start, then the core cools.
	float peak = pow(max(1.0 - age * 6.0, 0.0), 2.0);
	float core = (1.0 - smoothstep(0.0, 0.22, r)) * peak;
	if (core > 0.08) {
		c = mix(c, vec3(1.0), core);
		solid = max(solid, core);
	}

	float glow = pow(clamp(1.0 - r, 0.0, 1.0), 2.4) * life * 0.35;
	c += colour * glow;
	solid = max(solid, glow * 0.45);
	ALBEDO = c;
	ALPHA = solid * life;
}
