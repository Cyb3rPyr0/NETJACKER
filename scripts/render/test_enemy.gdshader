shader_type spatial;
render_mode specular_schlick_ggx;
// Painted enemy models, shaded like the room props. UV2.x picks a palette colour, UV2.y marks bevelled edges.

uniform vec4 palette[12] : source_color;
uniform float self_light = 0.65;
uniform float wear = 1.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float glow_power = 1.0;
uniform float heat = 0.0;
uniform bool room_lit = true;

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
varying flat int slot;
varying float bevel;
varying vec3 local_at;

void vertex() {
	slot = int(UV2.x);
	bevel = UV2.y;
	local_at = VERTEX;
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

#include "res://scripts/render/env/env_lamps.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

void fragment() {
	vec3 tone = palette[slot].rgb;
	vec3 c;
	vec3 e;
	if (slot == 7 || slot == 8 || slot == 11) {
		c = mix(tone, palette[8].rgb, heat * 0.35);
		c = mix(palette[3].rgb, c, clamp(glow_power, 0.0, 1.0));
		e = c * (0.7 + heat * 1.0) * glow_power;
		c *= 0.6;
	} else {
		if (slot == 9) {
			float band = step(0.5, fract((local_at.x + local_at.y + local_at.z) * 7.0));
			tone = mix(palette[3].rgb, palette[5].rgb, band);
		}
		float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
		float shade = lit > 0.95 ? 1.12 : (lit > 0.77 ? 0.98 : (lit > 0.45 ? 0.74 : 0.54));
		vec2 w = local_at.xz + vec2(local_at.y * 1.3, local_at.y * 0.7);
		float n = noise(w * 11.0) * 0.65 + noise(w * 27.0) * 0.35;
		tone *= 1.0 + (n - 0.5) * 0.16 * wear;
		if (slot == 5 || slot == 9) {
			// Chipped paint.
			tone = mix(tone, palette[1].rgb, step(0.74, n) * 0.7 * step(0.5, wear));
		}
		c = tone * shade * (1.0 + bevel * 0.2);
		e = c * self_light;
	}
	c = mix(c, flash.rgb, flash.a);
	e = mix(e, flash.rgb, flash.a);
	ALBEDO = c;
	EMISSION = e;
	if (flash.a > 0.9) {
		ALBEDO = vec3(1.0);
		EMISSION = vec3(1.0);
	} else if (room_lit) {
		EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	}
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_plate(local_at, pbr_n, length(fwidth(pbr_n)), slot == 7 || slot == 8 || slot == 11, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), slot == 7 || slot == 8 || slot == 11, 0, false, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
