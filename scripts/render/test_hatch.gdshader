shader_type spatial;
render_mode specular_schlick_ggx;
// Parts of an item pedestal's floor hatch. Vertex red picks a tone. Anything below the floor
// only shows through the opening and darkens with depth.

uniform vec4 tones[6] : source_color;
uniform vec4 glow : source_color = vec4(0.2, 0.8, 1.0, 1.0);
uniform float glow_power = 1.0;
uniform vec3 centre = vec3(0.0);
uniform float half_width = 0.55;
uniform float depth = 2.2;
uniform float grain = 0.06;
uniform bool clipped = true;

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
varying flat int slot;
varying vec3 world_at;
varying vec3 local_at;

void vertex() {
	slot = int(round(COLOR.r * 255.0 / 16.0));
	local_at = VERTEX;
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	float below = centre.y - world_at.y;
	if (clipped && below > 0.0) {
		vec3 eye = INV_VIEW_MATRIX[3].xyz;
		vec2 hit = mix(eye, world_at, (eye.y - centre.y) / max(eye.y - world_at.y, 0.0001)).xz - centre.xz;
		if (max(abs(hit.x), abs(hit.y)) > half_width + 0.002) {
			discard;
		}
	}
	float fade = 1.0 - smoothstep(0.05, depth, below) * 0.9;
	if (slot == 5) {
		vec3 g = mix(tones[3].rgb, glow.rgb, glow_power) * mix(1.0, fade, 0.5);
		ALBEDO = g;
		EMISSION = g * glow_power;
	} else {
		float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
		float shade = lit > 0.95 ? 1.08 : (lit > 0.77 ? 0.95 : (lit > 0.45 ? 0.72 : 0.52));
		vec2 w = local_at.xz + vec2(local_at.y * 1.3, local_at.y * 0.7);
		float n = noise(w * 9.0) * 0.6 + noise(w * 23.0) * 0.4;
		vec3 c = tones[slot].rgb * shade * (1.0 + (n - 0.5) * grain * 2.0) * fade;
		ALBEDO = c;
		EMISSION = c * 0.6;
	}
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_metal(world_at, pbr_n, length(fwidth(pbr_n)), slot == 5, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), slot == 5, 0, false, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
