shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// Portal face in the same drawn style as shots and blasts: hard colour bands, an ink edge, a hot core.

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
	vec2 p = (uv - vec2(0.5)) * vec2(1.05, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	vec3 hot = mix(tone, vec3(1.0), 0.72);
	vec3 mid = mix(tone, hot, 0.4);
	vec3 ink = tone * 0.06;

	// Flat body, then hard rings turning the other way, like a plasma shot stretched across the frame.
	vec3 col = tone * 0.55;
	float spin = a + t * 2.4;
	float band = fract(spin / 6.2832 * 5.0 + r * 2.2);
	if (band < 0.38) {
		col = tone;
	} else if (band < 0.5) {
		col = mid;
	}
	float arc = step(0.42, fract((a - t * 3.2) / 6.2832 * 3.0));
	float ring = 1.0 - step(0.045, abs(r - (0.34 + 0.02 * sin(t * 6.0))));
	if (arc * ring > 0.5) {
		col = hot;
	}
	float ring2 = 1.0 - step(0.03, abs(r - 0.52));
	if (ring2 > 0.5) {
		col = edge;
	}
	// Jagged burst at the rim, the same hard shards as a blast.
	float shard = abs(fract(a / 6.2832 * 9.0 + t * 0.15) - 0.5);
	float rim = min(side, min(uv.y, 1.0 - uv.y));
	if (rim < 0.07 + shard * 0.05) {
		col = edge;
	}
	if (rim < 0.018) {
		col = ink;
	}
	// Darker middle so the destination text stays readable, still in flat bands.
	if (r < 0.22) {
		col = mix(col, tone * 0.28, 0.65);
	}
	col *= 0.92 + 0.08 * pulse;
	ALBEDO = col;
}
