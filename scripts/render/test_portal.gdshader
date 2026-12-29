shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform float fill = 0.0;
uniform float pulse = 0.0;

void fragment() {
	vec2 uv = UV;
	float side = min(uv.x, 1.0 - uv.x);
	float open = smoothstep(0.0, 0.12, fill * 0.62 - side);
	if (fill < 0.02 || open < 0.02) {
		discard;
	}
	float scan = 0.5 + 0.5 * sin(uv.y * 56.0 - TIME * 4.0);
	float band = smoothstep(0.08, 0.0, abs(fract(uv.y * 3.0 - TIME * 0.22) - 0.5));
	float grid = step(0.96, fract(uv.x * 14.0)) + step(0.97, fract(uv.y * 10.0 - TIME * 0.15));
	vec3 deep = vec3(0.015, 0.04, 0.055);
	vec3 cyan = vec3(0.18, 0.84, 0.96);
	vec3 amber = vec3(0.96, 0.76, 0.24);
	vec3 col = mix(deep, cyan, scan * 0.42 + band * 0.28);
	col += cyan * grid * 0.18;
	float rim = smoothstep(0.07, 0.0, min(side, min(uv.y, 1.0 - uv.y)));
	col = mix(col, amber, rim);
	float core = smoothstep(0.55, 0.0, length(uv - vec2(0.5)));
	col = mix(col, cyan, core * 0.12 * pulse);
	col *= 0.88 + 0.12 * pulse;
	ALBEDO = col;
}
