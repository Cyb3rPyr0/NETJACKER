shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Flowing lava with drifting crust and bubbles that swell and pop.
// UV is in metres and the lava flows toward +UV.x. Vertex red is heat, 0 at the cooled edge.

uniform float speed = 0.35;
uniform float scale = 1.0;
uniform float glow = 1.0;
uniform float crust = 0.56;

varying vec3 world_at;
varying float heat;

#include "res://scripts/render/env/env_hatch.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	heat = COLOR.r;
}

void fragment() {
	if (in_hatch(world_at)) {
		discard;
	}
	vec2 p = UV * scale;
	vec2 flow = p - vec2(TIME * speed, 0.0);
	vec2 warp = vec2(noise(flow * 1.3 + TIME * 0.12), noise(flow * 1.3 + vec2(7.3, -TIME * 0.1)));
	vec2 q = flow + (warp - 0.5) * 1.1;
	float n = noise(q * vec2(1.6, 2.6)) * 0.65 + noise(q * vec2(3.7, 5.1) + 3.1) * 0.35;
	float hot = clamp(n * 1.25 - 0.12 + (heat - 0.7) * 0.7, 0.0, 1.0);
	// Flat bands, to sit with the stepped shading around it.
	vec3 deep = vec3(0.42, 0.06, 0.01);
	vec3 red = vec3(0.78, 0.2, 0.02);
	vec3 orange = vec3(1.0, 0.42, 0.04);
	vec3 yellow = vec3(1.0, 0.72, 0.2);
	vec3 c = mix(deep, red, smoothstep(0.18, 0.24, hot));
	c = mix(c, orange, smoothstep(0.42, 0.48, hot));
	c = mix(c, yellow, smoothstep(0.7, 0.76, hot));
	c = mix(c, vec3(1.0, 0.97, 0.86), smoothstep(0.88, 0.96, hot));
	float skin = noise(q * vec2(2.2, 3.0) + 11.0) * 0.7 + noise(q * 6.0) * 0.3 + (0.6 - heat) * 0.5;
	c = mix(c, vec3(0.16, 0.04, 0.02), smoothstep(crust, crust + 0.03, skin) * 0.9);

	// Bubbles: one per cell, each on its own clock.
	vec2 g = (p - vec2(TIME * speed * 0.6, 0.0)) * 2.6;
	vec2 cell = floor(g);
	float seed = hash(cell + 5.0);
	float clock = TIME * (0.35 + seed * 0.4) + seed * 10.0;
	float life = fract(clock);
	float turn = floor(clock);
	if (hash(cell + turn * 1.7) > 0.45) {
		vec2 mid = vec2(0.3) + 0.4 * vec2(hash(cell + turn), hash(cell + turn + 9.0));
		float d = length(fract(g) - mid);
		float r = 0.24 * smoothstep(0.0, 0.7, life);
		if (life < 0.75) {
			c = mix(c, deep, (1.0 - smoothstep(r, r + 0.03, d)) * 0.7);
			c = mix(c, yellow, 1.0 - smoothstep(r * 0.72, r * 0.8, d));
			float glint = length(fract(g) - mid + vec2(r * 0.25));
			c = mix(c, vec3(1.0, 0.95, 0.7), 1.0 - smoothstep(r * 0.2, r * 0.28, glint));
		} else {
			float t = (life - 0.75) / 0.25;
			float ring = 1.0 - smoothstep(0.02, 0.05, abs(d - (0.2 + t * 0.1)));
			c = mix(c, yellow, ring * (1.0 - t));
		}
	}
	// Broad crust stains stay readable at the gameplay camera. Fine grain only up close.
	vec2 wear_uv = world_at.xz;
	float close = mp_close(wear_uv);
	float stain = mp_blot(wear_uv, 2.2, 0.34);
	c *= 1.0 - stain * 0.16;
	float grit = mp_noise(wear_uv * 16.0);
	c *= 1.0 - close * smoothstep(0.68, 0.94, grit) * 0.08;
	ALBEDO = c * glow;
}
