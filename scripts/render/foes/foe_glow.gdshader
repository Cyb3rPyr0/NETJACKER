shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled;
// Solid combat glow: orb, flare, burst, cloud and halo as a sphere.

uniform vec3 colour : source_color = vec3(1.0, 0.3, 0.2);
uniform int kind = 0;
uniform float power = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - facing;
	vec3 hot = mix(colour, vec3(1.0), 0.8);
	vec3 tone = mix(colour, hot, pow(facing, 1.5));
	float alpha = 1.0;
	if (kind == 1) {
		tone = mix(tone, hot, 0.35 + 0.25 * sin(TIME * 20.0 + seed * 6.0));
	} else if (kind == 2) {
		alpha = 1.0 - age;
		tone = mix(hot, colour, age);
	} else if (kind == 3) {
		alpha = 0.55 * power;
		tone = colour * (0.8 + 0.2 * facing);
	} else if (kind == 4) {
		alpha = 0.35 * power + 0.45 * rim;
		tone = colour;
	}
	if (rim > 0.86 && kind != 4) {
		tone = colour * 0.2;
	}
	ALBEDO = tone * max(power, 0.2);
	ALPHA = clamp(alpha * max(power, 0.15), 0.0, 1.0);
}
