shader_type spatial;
render_mode specular_schlick_ggx;
// Painted Clinic and Server vault props. UV2.x picks a palette colour, UV2.y marks bevelled edges.

uniform vec4 palette[28] : source_color;
uniform int pick = -1; // one colour for loose debris
uniform float self_light = 0.6;
// Later floors use the weathered slots as plain colours.
uniform bool clean = false;
// Many props joined into one mesh by env_batch.gd, with each prop's own height in UV.y.
uniform bool joined = false;

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
varying flat int slot;
varying float bevel;
varying vec3 local_at;

void vertex() {
	slot = pick >= 0 ? pick : int(UV2.x);
	bevel = pick >= 0 ? 0.0 : UV2.y;
	// hatch_hook
	local_at = joined ? vec3(UV.x, UV.y, 0.0) : VERTEX;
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

#include "res://scripts/render/env/env_mood.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

void fragment() {
	vec3 tone = palette[slot].rgb;
	if (slot >= 12 && slot <= 16) {
		if (slot == 16) {
			tone *= 0.85 + 0.15 * step(0.5, fract(local_at.y * 30.0));
		}
		ALBEDO = tone;
		EMISSION = tone * 0.9 * lamp_flicker;
	} else {
		float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
		float shade = lit > 0.95 ? 1.08 : (lit > 0.77 ? 0.95 : (lit > 0.45 ? 0.72 : 0.52));
		if (slot == 17) {
			float band = step(0.7, fract((local_at.x + local_at.z) * 2.0 + local_at.y * 1.2));
			tone *= 1.0 + band * 0.25;
		}
		if (slot >= 20 && slot < 27 && !clean) {
			// Weathered sewer iron, brass and stone.
			vec2 w = local_at.xz + vec2(local_at.y * 1.3, local_at.y * 0.7);
			float n = noise(w * 7.0) * 0.6 + noise(w * 19.0) * 0.3 + noise(w * 45.0) * 0.1;
			float drip = noise(vec2((local_at.x + local_at.z) * 22.0, local_at.y * 2.5));
			tone *= 0.85 + 0.3 * n;
			vec3 rust = palette[21].rgb * (0.8 + 0.4 * n);
			if (slot == 20 || slot == 26) {
				tone = mix(tone, rust, smoothstep(0.57, 0.64, n + (drip - 0.5) * 0.2) * 0.7);
			} else if (slot == 22 || slot == 25) {
				tone = mix(tone, palette[slot == 22 ? 25 : 22].rgb, smoothstep(0.55, 0.62, n) * 0.6);
			} else if (slot == 24) {
				tone *= 0.8 + 0.5 * smoothstep(0.5, 0.7, n);
			}
			if (slot != 24) {
				float damp = 1.0 - smoothstep(0.05, 0.45, local_at.y + (n - 0.5) * 0.4);
				tone *= mix(1.0, 0.65, damp);
				tone = mix(tone, palette[24].rgb * 0.8, smoothstep(0.7, 0.76, n + damp * 0.14) * 0.5);
			}
		} else if (pick < 0) {
			// Light scuffs, and grime toward the floor.
			vec2 w = local_at.xz + vec2(local_at.y * 1.3, local_at.y * 0.7);
			float n = noise(w * 9.0) * 0.65 + noise(w * 23.0) * 0.35;
			tone *= 0.93 + 0.1 * n;
			tone *= mix(0.78, 1.0, smoothstep(0.0, 0.35, local_at.y + (n - 0.5) * 0.2));
		}
		vec3 c = tone * shade * (1.0 + bevel * 0.15);
		ALBEDO = c;
		EMISSION = c * self_light * mood((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	}
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	vec3 pbr_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	bool lamp = slot >= 12 && slot <= 16;
	// Flat floor plates get the same large floor marks as the other rooms.
	if (!lamp && pbr_at.y < 0.05 && abs(pbr_n.y) > 0.7) {
		mp_floor(pbr_at, pbr_n, false, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	} else {
		mp_metal(pbr_at, pbr_n, length(fwidth(pbr_n)), lamp, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	}
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), slot >= 12 && slot <= 16, 0, false, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
