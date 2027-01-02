shader_type spatial;
render_mode unshaded, cull_disabled;
// The guideway and the city rushing past below the maglev. The train runs toward +x.

uniform float speed = 45.0;
uniform float layer = 0.0; // 0 guideway, 1 city
varying vec3 at;

#include "res://scripts/render/mat_proc.gdshaderinc"

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float x = at.x + TIME * speed;
	float z = abs(at.z);
	vec3 c = vec3(0.02, 0.025, 0.04);
	if (layer < 0.5) {
		// Guideway under the train and under the far track.
		float lane = z > 10.0 ? at.z - sign(at.z) * 14.0 : at.z;
		float w = z > 10.0 ? 3.5 : 9.0;
		float d = abs(lane);
		c = vec3(0.09, 0.095, 0.11);
		float tie = step(0.6, fract(x / 3.0));
		c *= 0.7 + 0.5 * tie;
		c *= 1.0 - 0.5 * step(0.97, fract(x / 12.0));
		float rail = 1.0 - smoothstep(0.15, 0.3, abs(d - w * 0.6));
		c = mix(c, vec3(0.25, 0.28, 0.32), rail);
		float edge = step(w - 0.5, d);
		c = mix(c, vec3(0.12, 0.12, 0.14), edge);
		float lamp = step(w - 0.4, d) * step(d, w - 0.15) * step(fract(x / 6.0), 0.4);
		c += vec3(0.1, 0.6, 1.0) * lamp * 1.5;
		float coil = step(d, 0.5) * step(0.5, fract(x / 1.5));
		c += vec3(0.05, 0.3, 0.6) * coil;
	} else if (layer < 1.5) {
		vec2 p = vec2(x, at.z);
		vec2 cell = floor(p / 24.0);
		vec2 f = fract(p / 24.0);
		c = vec3(0.04, 0.045, 0.07) * (0.7 + 0.6 * hash(cell));
		float road = max(step(f.x, 0.12), step(f.y, 0.12));
		c = mix(c, vec3(0.012, 0.014, 0.02), road);
		vec2 win = floor(p / 1.5);
		float lit = step(0.93, hash(win)) * (1.0 - road);
		c += mix(vec3(0.9, 0.5, 0.15), vec3(0.15, 0.6, 0.9), step(0.6, hash(cell + 3.0))) * lit * 0.3;
		float traffic = step(abs(f.y - 0.05), 0.012) * step(0.7, fract(p.x / 9.0 + hash(vec2(cell.y, 1.0))));
		c += vec3(1.0, 0.25, 0.15) * traffic * 0.8;
		float traffic2 = step(abs(f.y - 0.09), 0.012) * step(0.75, fract(p.x / 7.0 + hash(vec2(cell.y, 2.0))));
		c += vec3(0.9, 0.85, 0.7) * traffic2 * 0.6;
		c *= 1.0 - smoothstep(40.0, 110.0, z) * 0.7;
	}
	if (layer < 0.5) {
		// Broad wear on the guideway, with finer grain only when the camera is close.
		vec2 wear_uv = vec2(x, at.z);
		float close = mp_close(wear_uv);
		float stain = mp_blot(wear_uv, 2.4, 0.36);
		float wide = mp_blot(wear_uv + vec2(1.8, -2.2), 3.6, 0.34);
		c *= 1.0 - stain * 0.22 - wide * 0.12;
		float scrape = mp_scrape(wear_uv, 1.8, 0.08);
		c = mix(c, min(c * 1.12 + vec3(0.02), vec3(1.0)), scrape * 0.22);
		float grit = mp_noise(wear_uv * 14.0);
		c *= 1.0 - close * smoothstep(0.7, 0.94, grit) * 0.07;
	}
	ALBEDO = c;
}
