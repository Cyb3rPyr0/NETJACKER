shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
// Open with a square noise tear. Once open, the old drawn centre returns: hard bands, rings, ink edge, dark middle.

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
	vec3 hot = mix(tone, vec3(1.0), 0.72);
	vec3 mid = mix(tone, hot, 0.4);
	vec3 ink = tone * 0.06;

	if (fill >= 0.999) {
		float side = min(uv.x, 1.0 - uv.x);
		float t = TIME;
		vec2 p = (uv - vec2(0.5)) * vec2(1.05, 1.0);
		float r = length(p);
		float a = atan(p.y, p.x);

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
		ALBEDO = col;
		EMISSION = vec3(0.0);
	} else {
		float dx = min(uv.x, 1.0 - uv.x);
		float dy = min(uv.y, 1.0 - uv.y);
		float side = min(dx, dy);
		float corner = max(1.0 - dx * 2.0, 0.0) * max(1.0 - dy * 2.0, 0.0);
		// 1 on the four sides and corners, 0 in the middle of the square.
		float edge_bias = clamp(1.0 - side / 0.5, 0.0, 1.0);

		// Keep noise cells square on the taller face.
		vec2 nuv = vec2(uv.x * face_size.x, uv.y * face_size.y) * 2.6;
		float n = value_noise(nuv) * 0.62 + value_noise(nuv * 2.17 + vec2(3.1, 7.4)) * 0.38;
		float field = clamp(edge_bias * 0.74 + corner * 0.08 + n * 0.26, 0.0, 1.0);

		float cutoff = mix(1.02, -0.02, fill);
		if (fill < 0.02 || field < cutoff) {
			discard;
		}

		float rim_w = 0.05;
		bool tear_rim = field < cutoff + rim_w;

		vec3 col = tone * 0.55;
		float scan = fract(uv.y * 18.0);
		if (scan < 0.38) {
			col = tone;
		} else if (scan < 0.5) {
			col = mid;
		}
		float band = step(0.72, fract(uv.y * 7.0 + TIME * 0.35));
		if (band > 0.5) {
			col = hot;
		}

		float shard = abs(fract(uv.x * 9.0 + uv.y * 5.0) - 0.5);
		if (side < 0.07 + shard * 0.05) {
			col = hot;
		}
		if (side < 0.018) {
			col = ink;
		}

		vec2 mid_uv = abs(uv - vec2(0.5));
		if (max(mid_uv.x, mid_uv.y) < 0.18) {
			col = mix(col, tone * 0.28, 0.65);
		}

		col *= 0.92 + 0.08 * pulse;
		vec3 glow = vec3(0.0);
		if (tear_rim) {
			col = mix(edge, vec3(1.0), 0.28);
			glow = edge * 2.8;
		}
		ALBEDO = col;
		EMISSION = glow;
	}
}
