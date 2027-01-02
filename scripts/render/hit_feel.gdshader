shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform float impact = 0.0;
uniform float kill = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 edge = min(uv, 1.0 - uv);
	float rim = min(edge.x, edge.y);
	// Hard vignette that only lives while the hit lasts.
	float vig = smoothstep(0.16, 0.0, rim) * impact;
	// Thin circuit traces start at the screen edge and stay near it.
	float reach = mix(0.012, 0.10, impact);
	float from_edge = 1.0 - smoothstep(reach * 0.25, reach, rim);
	vec2 grid = uv * vec2(36.0, 20.0);
	vec2 f = fract(grid);
	float vx = 1.0 - step(0.07, min(f.x, 1.0 - f.x));
	float hy = 1.0 - step(0.07, min(f.y, 1.0 - f.y));
	float rung = step(0.84, hash(floor(grid))) * step(0.42, max(f.x, f.y));
	float trace = max(max(vx, hy), rung) * from_edge * impact;
	vec3 ink = vec3(0.04, 0.05, 0.07);
	vec3 cyan = vec3(0.18, 0.82, 0.92);
	vec3 col = mix(ink, cyan, trace);
	float alpha = max(vig * 0.58, trace * 0.92);
	if (kill > 0.5) {
		col = vec3(1.0);
		alpha = 1.0;
		// One-frame high-contrast flash: white field, black rim.
		if (rim < 0.08) {
			col = vec3(0.02);
		}
	}
	COLOR = vec4(col, alpha);
}
