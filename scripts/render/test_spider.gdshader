shader_type spatial;
render_mode specular_schlick_ggx;
// The spider's dark metal. Lit from a fixed side of the room, rimmed so it reads against dark floors,
// and warmed by its own furnace and lamps. UV2.x picks a palette colour, UV2.y marks bevelled edges.

uniform vec4 palette[12] : source_color;
uniform float self_light = 0.55;
uniform float wear = 1.0;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float glow_power = 1.0;
uniform float heat = 0.0;
uniform float pulse = 1.0;
// 0 hull, 1 upper leg, 2 shin, 3 fang.
uniform int part = 0;
uniform float ground = 0.0;

const vec3 KEY = vec3(-0.52, 0.72, 0.46);
varying flat int slot;
varying float bevel;
varying vec3 local_at;
varying vec3 world_at;
varying vec3 world_n;

void vertex() {
	slot = int(UV2.x);
	bevel = UV2.y;
	local_at = VERTEX;
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

#include "res://scripts/render/env/env_mood.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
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

float spill(vec3 p, vec3 at, float reach) {
	float k = clamp(1.0 - distance(p, at) / reach, 0.0, 1.0);
	return k * k;
}

float along(vec3 p, vec3 a, vec3 b, float reach) {
	vec3 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return spill(p, a + ab * t, reach);
}

void fragment() {
	vec3 tone = palette[slot].rgb;
	vec3 c;
	vec3 e;
	if (slot == 7 || slot == 8 || slot == 11) {
		c = mix(tone, palette[8].rgb, heat * 0.4);
		c = mix(palette[3].rgb, c, clamp(glow_power, 0.0, 1.0));
		e = c * (0.85 + heat * 1.1) * pulse * glow_power;
		c *= 0.55;
	} else {
		vec3 n = normalize(world_n);
		vec3 key = normalize(KEY);
		vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec2 w = local_at.xz + vec2(local_at.y * 1.3, local_at.y * 0.7);
		float g = noise(w * 11.0) * 0.65 + noise(w * 27.0) * 0.35;
		tone *= 1.0 + (g - 0.5) * 0.14 * wear;

		float lit = dot(n, key) * 0.5 + 0.5;
		float shade = 0.36;
		shade = mix(shade, 0.6, smoothstep(0.5, 0.56, lit));
		shade = mix(shade, 0.92, smoothstep(0.72, 0.78, lit));
		shade = mix(shade, 1.08, smoothstep(0.88, 0.93, lit));
		// Darker toward the floor.
		float low = mix(0.62, 1.0, smoothstep(0.0, 0.9, world_at.y - ground));
		vec3 room = mix(vec3(1.0), mood(world_at), 0.5);
		c = tone * shade * low * (1.0 + bevel * 0.2);
		e = c * self_light * room;

		// A dull sheen on the lit side and a rim from behind.
		float sheen = smoothstep(0.9, 0.95, dot(n, normalize(key + view)));
		float rim = 1.0 - clamp(dot(n, view), 0.0, 1.0);
		rim = smoothstep(0.55, 0.8, rim) * smoothstep(-0.3, 0.5, dot(n, normalize(vec3(0.6, 0.5, -0.6))));
		vec3 edge = mix(vec3(0.75, 0.8, 0.95), room, 0.6);
		e += (tone * 0.7 + 0.003) * edge * (sheen * 0.45 + rim * 0.8 + bevel * 0.12 * lit) * low * (0.35 + 0.65 * glow_power);

		// Warmth thrown by its own lamps.
		vec3 q = vec3(abs(local_at.x), local_at.y, abs(local_at.z));
		float warm = 0.0;
		if (part == 0) {
			warm = spill(local_at, vec3(0.0, 0.66, -0.06), 0.62) * 1.3;
			warm += spill(local_at, vec3(0.0, 0.27, 0.66), 0.5) * 1.2;
			warm += spill(vec3(q.x, local_at.yz), vec3(0.33, 0.47, 0.3), 0.3);
			warm += spill(vec3(q.x, local_at.yz), vec3(0.66, 0.14, -0.04), 0.3);
			warm += spill(vec3(q.x, local_at.yz), vec3(0.27, 0.58, -0.58), 0.3);
			warm += spill(local_at, vec3(0.0, 0.14, -0.7), 0.35);
			warm += spill(local_at, vec3(0.0, -0.1, 0.6), 0.3);
		} else if (part == 1) {
			warm = along(q, vec3(0.13, 0.3, 0.1), vec3(0.24, 0.42, 0.19), 0.24);
		} else if (part == 2) {
			warm = along(q, vec3(0.1, -0.12, 0.08), vec3(0.17, -0.44, 0.13), 0.26);
			warm += spill(q, vec3(0.17, -0.73, 0.13), 0.22);
		} else {
			warm = spill(local_at, vec3(0.0, 0.05, 0.05), 0.3) * 0.5;
		}
		e += palette[7].rgb * min(warm, 1.2) * (tone * 1.6 + 0.02) * (0.8 + heat * 0.6) * pulse * glow_power;
	}
	c = mix(c, flash.rgb, flash.a);
	e = mix(e, flash.rgb, flash.a);
	ALBEDO = c * 0.62;
	EMISSION = e;
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_plate(local_at, pbr_n, length(fwidth(pbr_n)), slot == 7 || slot == 8 || slot == 11, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), slot == 7 || slot == 8 || slot == 11, 0, false, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
