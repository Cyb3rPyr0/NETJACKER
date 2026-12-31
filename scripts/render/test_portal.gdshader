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
	vec2 p = uv - vec2(0.5);
	float scan = 0.5 + 0.5 * sin(uv.y * 70.0 - t * 5.0);
	float flow = 0.5 + 0.5 * sin(length(p * vec2(1.4, 1.0)) * 18.0 - t * 2.4);
	float wave = 0.5 + 0.5 * sin((uv.x * 3.0 + uv.y * 5.0) * 2.2 + sin(t + uv.y * 4.0) - t * 1.6);
	float ring = smoothstep(0.035, 0.0, abs(fract(length(p) * 4.5 - t * 0.25) - 0.5) - 0.42);
	float spark = step(0.978, fract(sin(dot(floor(uv * vec2(22.0, 16.0) + t * 0.4), vec2(12.9, 78.2))) * 43758.5));
	vec3 deep = tone * 0.03;
	vec3 col = mix(deep, tone, 0.22 + scan * 0.12 + flow * 0.28 + wave * 0.16);
	col += tone * ring * 0.38;
	col += mix(tone, vec3(1.0), 0.45) * spark * 0.7;
	float edge_d = min(side, min(uv.y, 1.0 - uv.y));
	float rim = smoothstep(0.07, 0.0, edge_d);
	float lip = smoothstep(0.16, 0.05, edge_d) * (1.0 - rim);
	col = mix(col, edge, rim);
	col += edge * lip * (0.35 + 0.15 * pulse);
	float centre = smoothstep(0.58, 0.12, length(p * vec2(1.05, 0.9)));
	col *= mix(1.0, 0.58, centre);
	col *= 0.92 + 0.08 * pulse;
	ALBEDO = col;
}
