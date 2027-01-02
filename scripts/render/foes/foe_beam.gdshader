shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled;
// Solid beam. The mesh is a rod; the node scale sets width and length.

uniform vec3 colour : source_color = vec3(1.0, 0.3, 0.2);
uniform int kind = 0;
uniform float power = 1.0;
uniform float age = 0.0;
uniform float seed = 0.0;

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - facing;
	vec3 hot = mix(colour, vec3(1.0), 0.45);
	// Keep the tube red on the body and brighter on the faces the camera sees, so it reads as a rod.
	vec3 tone = mix(colour * 0.7, hot, 0.22 + 0.78 * pow(facing, 1.35));
	if (rim > 0.8) {
		tone = mix(tone, colour * 0.32, smoothstep(0.8, 0.98, rim));
	}
	float flow = 0.9 + 0.1 * sin(UV.y * 28.0 - TIME * 18.0 + seed * 6.0);
	if (kind == 5 || kind == 7) {
		float dash = step(0.35, fract(UV.y * 8.0 - TIME * 4.0));
		flow *= 0.35 + 0.65 * dash;
	}
	if (kind == 6) {
		flow *= 0.7 + 0.3 * step(0.5, fract(UV.y * 11.0 + floor(TIME * 24.0) * 0.17 + seed));
	}
	float fade = max(power, 0.35) * (1.0 - age * 0.55);
	ALBEDO = tone * flow * fade;
	ALPHA = 1.0;
}
