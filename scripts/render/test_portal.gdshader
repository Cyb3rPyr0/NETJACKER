shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform float fill = 0.0;
uniform float pulse = 0.0;
uniform vec3 tone = vec3(0.18, 0.84, 0.96);
uniform vec3 edge = vec3(0.96, 0.76, 0.24);

void fragment() {
	vec2 uv = UV;
	float side = min(uv.x, 1.0 - uv.x);
	float open = smoothstep(0.0, 0.12, fill * 0.62 - side);
	if (fill < 0.02 || open < 0.02) {
		discard;
	}
	float t = TIME;
	vec2 p = (uv - vec2(0.5)) * vec2(1.15, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	// Two counter-turning spirals, the portal's swirling energy.
	float spin = a * 2.0 + r * 16.0 - t * 2.6;
	float spin2 = -a * 3.0 + r * 11.0 + t * 1.8;
	float arm = pow(0.5 + 0.5 * sin(spin), 3.0);
	float arm2 = pow(0.5 + 0.5 * sin(spin2), 4.0);
	float band = 0.5 + 0.5 * sin(r * 28.0 - t * 3.4 + a);
	vec3 deep = tone * 0.025;
	vec3 col = mix(deep, tone, 0.16 + arm * 0.62 + arm2 * 0.28 + band * 0.12);
	col += mix(tone, vec3(1.0), 0.35) * arm * arm2 * 0.55;
	float edge_d = min(side, min(uv.y, 1.0 - uv.y));
	float rim = smoothstep(0.08, 0.0, edge_d);
	float lip = smoothstep(0.2, 0.06, edge_d) * (1.0 - rim);
	col = mix(col, edge, rim);
	col += edge * lip * (0.28 + 0.16 * pulse);
	// Keep the middle darker so the destination text stays readable.
	float centre = smoothstep(0.5, 0.08, r);
	col *= mix(1.0, 0.55, centre);
	col *= 0.9 + 0.1 * pulse;
	ALBEDO = col;
}
