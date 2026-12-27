shader_type spatial;
// Oil on the floor: one lumpy pool, an ink edge, and hard shine marks that drift slowly.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 oil : source_color = vec3(0.030, 0.030, 0.042);
uniform vec3 thin_oil : source_color = vec3(0.075, 0.073, 0.095);
uniform vec3 shine : source_color = vec3(0.42, 0.43, 0.52);
uniform vec3 ink_color : source_color = vec3(0.008);
uniform float spread = 1.0;
uniform float seed = 0.0;

float edge_at(float a) {
	return 0.70 + 0.09 * sin(a * 3.0 + seed) + 0.06 * sin(a * 5.0 - seed * 2.3) + 0.035 * sin(a * 9.0 + seed * 4.1);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float d = r - edge_at(a) * spread;
	for (int i = 0; i < 5; i++) {
		float turn = float(i) * 1.31 + seed * 1.7;
		vec2 drop = vec2(cos(turn), sin(turn)) * (0.80 + 0.12 * fract(seed * 3.3 + float(i) * 0.37)) * spread;
		d = min(d, length(p - drop) - (0.035 + 0.045 * fract(seed * 7.1 + float(i) * 0.61)) * spread);
	}
	if (d > 0.0) {
		discard;
	}
	vec3 tone = d > -0.09 ? thin_oil : oil;
	float drift = TIME * 0.35;
	vec2 q = p / max(spread, 0.01) + 0.025 * vec2(sin(p.y * 6.0 + drift), cos(p.x * 5.0 - drift));
	float arc = abs(length(q - vec2(0.12, 0.10)) - 0.46);
	float side = atan(q.y - 0.10, q.x - 0.12);
	if (arc < 0.026 * smoothstep(0.75, 0.2, abs(side + 2.3)) || arc < 0.018 * smoothstep(0.28, 0.05, abs(side + 1.2))) {
		tone = shine;
	}
	float inner = abs(length(q + vec2(0.10, 0.05)) - 0.20);
	if (inner < 0.018 * smoothstep(0.7, 0.2, abs(atan(q.y + 0.05, q.x + 0.10) + 2.1))) {
		tone = shine * 0.6;
	}
	if (length(q - vec2(-0.30, -0.36)) < 0.030) {
		tone = shine * 1.3;
	}
	if (d > -0.028) {
		tone = ink_color;
	}
	ALBEDO = tone;
	ALPHA = 0.96;
}
