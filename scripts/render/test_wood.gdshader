shader_type spatial;
render_mode specular_schlick_ggx;
// Damp sewer wood, iron and rope for the Undercity crates.
// UV runs along the grain in metres. UV2 packs the spot on the board, its tint and a bevel flag.

uniform int kind = 0; // -1: joined by mesh_join.gd, kind in COLOR.r. 0 wood, 1 iron, 2 rope, 3 hollow, 4 stencil
uniform bool loose = false; // plain boxes thrown off when a crate breaks
uniform float self_light = 0.7;
uniform vec3 c12 : source_color = vec3(0.30, 0.21, 0.15);
uniform vec3 c13 : source_color = vec3(0.45, 0.82, 0.25);
uniform vec3 c0 : source_color = vec3(0.34, 0.23, 0.14);
uniform vec3 c1 : source_color = vec3(0.58, 0.41, 0.25);
uniform vec3 c3 : source_color = vec3(0.24, 0.28, 0.15);
uniform vec3 c4 : source_color = vec3(0.13, 0.13, 0.14);
uniform vec3 c5 : source_color = vec3(0.36, 0.36, 0.37);
uniform vec3 c6 : source_color = vec3(0.42, 0.20, 0.10);
uniform vec3 c7 : source_color = vec3(0.36, 0.30, 0.20);
uniform vec3 c8 : source_color = vec3(0.58, 0.50, 0.34);
uniform vec3 c9 : source_color = vec3(0.06, 0.045, 0.035);
uniform vec3 c10 : source_color = vec3(0.62, 0.58, 0.48);
uniform vec3 c11 : source_color = vec3(0.36, 0.26, 0.17);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
varying vec3 local_at;
varying vec3 local_n;
varying flat int what;

void vertex() {
	local_at = VERTEX;
	local_n = NORMAL;
	what = kind >= 0 ? kind : int(round(COLOR.r * 16.0));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.3 + 7.1) * 0.3 + noise(p * 5.1 + 3.3) * 0.1;
}


#include "res://scripts/render/env/env_mood.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

void fragment() {
	vec2 g = UV;
	vec2 spot = fract(UV2 * 0.5) * 2.0 / 0.9;
	float tint = floor(UV2.x * 0.5) / 10.0;
	float bevel = floor(UV2.y * 0.5);
	if (loose) {
		vec3 a = abs(local_n);
		g = (a.y > 0.5 ? local_at.xz : (a.x > 0.5 ? local_at.zy : local_at.xy)) + vec2(3.1, 1.7);
		spot = vec2(0.5);
		tint = 0.55;
		bevel = 0.0;
	}
	float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
	float shade = 0.6;
	if (lit > 0.95) shade = 1.15;
	else if (lit > 0.77) shade = 1.0;
	else if (lit > 0.45) shade = 0.8;

	float rim = min(min(spot.x, 1.0 - spot.x) * 4.0, min(spot.y, 1.0 - spot.y));
	vec2 w = local_at.xz + vec2(local_at.y * 1.3, local_at.y * 0.7);
	vec3 tone;

	if (what == 0) {
		vec3 deep = c0;
		vec3 pale = c1;
		tone = mix(deep, pale, tint);
		// Some boards have weathered grey.
		float grey = step(0.6, hash(vec2(floor(UV2.x * 0.5), 3.0)));
		tone = mix(tone, vec3(dot(tone, vec3(0.33))) * vec3(1.0, 1.02, 0.95), grey * 0.45);
		// Knots bend the grain around them.
		vec2 cell = vec2(0.42, 0.16);
		vec2 id = floor(g / cell);
		vec2 k = (id + 0.25 + 0.5 * vec2(hash(id), hash(id + 4.0))) * cell;
		float has_knot = step(0.72, hash(id + 9.0));
		vec2 d = (g - k) * vec2(0.6, 1.0);
		float kd = length(d);
		float bend = has_knot * exp(-kd * 28.0) * sign(d.y) * 0.03;
		float v = g.y + bend + (noise(vec2(g.x * 3.0, g.y * 8.0)) - 0.5) * 0.035;
		float rings = sin(v * 200.0 + noise(vec2(g.x * 6.0, v * 30.0)) * 5.0);
		float streak = noise(vec2(g.x * 5.0, v * 90.0));
		tone *= 0.82 + 0.3 * streak;
		tone *= mix(1.0, 0.72, smoothstep(0.55, 0.9, rings));
		tone *= mix(1.0, 0.5, has_knot * (1.0 - smoothstep(0.008, 0.016, kd)));
		tone *= mix(1.0, 0.8, has_knot * step(0.5, fract(kd * 70.0)) * (1.0 - smoothstep(0.015, 0.04, kd)));
		// Splits along the grain.
		float split = abs(noise(vec2(g.x * 2.5, g.y * 25.0)) - 0.5);
		tone *= mix(0.45, 1.0, smoothstep(0.0, 0.025, split + step(noise(g * 3.0), 0.62)));
		// Worn light edges, dark seams.
		tone *= mix(0.6, 1.0, smoothstep(0.0, 0.12, rim));
		tone = mix(tone, tone * 1.4 + c0 * 0.1, bevel);
		if (!loose) {
			// Damp rot and moss creep up from the floor.
			float creep = fbm(w * 7.0);
			float damp = 1.0 - smoothstep(0.05, 0.4, local_at.y + (creep - 0.5) * 0.5);
			tone = mix(tone, tone * vec3(0.55, 0.58, 0.52), damp * 0.6);
			float moss = smoothstep(0.66, 0.72, fbm(w * 9.0 + 3.0) + damp * 0.2 - 0.2 * step(0.5, local_n.y));
			tone = mix(tone, c3 * (0.8 + 0.4 * noise(w * 60.0)), moss * 0.6);
		}
	} else if (what == 1) {
		tone = mix(c4, c5, tint);
		float rust = smoothstep(0.5, 0.62, fbm(w * 22.0));
		tone = mix(tone, c6, rust * 0.75 * (1.0 - tint * 0.6));
		tone = mix(tone, tone * 1.5 + c0 * 0.15, bevel);
	} else if (what == 2) {
		float twist = step(0.5, fract(g.x * 28.0 + g.y * 30.0));
		tone = mix(c7, c8, twist);
	} else if (what == 3) {
		tone = c9;
	} else if (what == 5) {
		tone = c12 * (0.8 + tint * 0.5);
		float rust = smoothstep(0.48, 0.6, fbm(w * 12.0) + (0.3 - local_at.y) * 0.3);
		tone = mix(tone, mix(c6, c12, 0.4) * 1.1, rust * 0.8);
		tone *= 0.8 + 0.35 * noise(vec2((local_at.x + local_at.z) * 30.0, local_at.y * 4.0));
	} else if (what == 6) {
		tone = c13;
		shade = 1.0;
	} else {
		tone = mix(c10, c11, step(0.6, noise(w * 40.0)));
	}
	vec3 c = tone * shade;
	ALBEDO = c;
	EMISSION = what == 6 ? c * self_light : c * self_light * mood((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_metal((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), what == 6, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), what == 6, what == 0 ? 2 : (what == 2 ? 1 : 0), false, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
