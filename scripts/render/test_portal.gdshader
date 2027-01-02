shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// Portal face keeps the old swirl. While it opens, a noise tear may light the rim only.

uniform float fill = 0.0;
uniform float pulse = 0.0;
uniform vec3 tone = vec3(0.18, 0.84, 0.96);
uniform vec3 edge = vec3(0.96, 0.76, 0.24);
uniform vec2 face_size = vec2(3.75, 4.15);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	if (fill < 0.02) {
		discard;
	}

	float side = min(uv.x, 1.0 - uv.x);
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
		col = hot;
	}
	// Jagged burst at the rim, the same hard shards as a blast.
	float shard = abs(fract(a / 6.2832 * 9.0 + t * 0.15) - 0.5);
	float rim = min(side, min(uv.y, 1.0 - uv.y));
	if (rim < 0.07 + shard * 0.05) {
		col = hot;
	}
	if (rim < 0.018) {
		col = ink;
	}
	// Darker middle so the destination text stays readable, still in flat bands.
	if (r < 0.22) {
		col = mix(col, tone * 0.28, 0.65);
	}
	col *= 0.92 + 0.08 * pulse;

	vec3 glow = vec3(0.0);
	if (fill < 0.999) {
		float dx = min(uv.x, 1.0 - uv.x);
		float dy = min(uv.y, 1.0 - uv.y);
		vec2 nuv = vec2(uv.x * face_size.x, uv.y * face_size.y) * 2.6;
		float n = value_noise(nuv) * 0.62 + value_noise(nuv * 2.17 + vec2(3.1, 7.4)) * 0.38;
		float border = min(dx, dy);
		// Tear stays on the rim. The swirl stays the face.
		if (border < 0.035 + n * 0.045) {
			col = mix(edge, vec3(1.0), 0.28);
			glow = edge * 2.8;
		}
	}

	ALBEDO = col;
	EMISSION = glow;
}
