shader_type spatial;
render_mode specular_schlick_ggx;
// Undercity stone, grate and sewage. Paint comes from the vertex colour.

uniform vec4 tones[36] : source_color;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D panel : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D water : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grate : source_color, filter_linear_mipmap, repeat_enable;
uniform float self_light = 0.55;
uniform vec3 cut = vec3(0.0, 0.0, -1.0);
uniform float ceiling = 100.0;
uniform vec4 lamp : source_color = vec4(0.77, 0.63, 0.35, 1.0);

// Corner of the room's floor grid. One slab of the texture covers one 2 m cell.
uniform vec2 grid = vec2(0.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
const int LAMP = 7;
const int WATER = 8;
const int INK = 5;
const int METAL = 3;
const int GUNLIGHT = 2;
const int MASONRY = 9;
const int BLOCK = 10;
const int IRON = 11;
const int TUNNEL = 12;
const int FLOW = 13;
const int CURB = 14;
const int PLANK = 15;
uniform vec3 plank_tone : source_color = vec3(0.46, 0.32, 0.2);

varying flat int paint;
varying vec3 world_at;
varying vec3 world_n;
varying float light;
varying float patch_at;
varying vec3 local_at;
varying vec3 local_cam;

// Culvert mouth in wall space, matching env_culvert.gd.
const float MOUTH_Z = 0.34;
const float MOUTH_R = 0.76;
const float MOUTH_Y = 0.5;

// True when the eye sees this point through the culvert mouth.
bool through_mouth() {
	if (local_cam.z <= MOUTH_Z) {
		return false;
	}
	float t = (local_cam.z - MOUTH_Z) / max(local_cam.z - local_at.z, 0.0001);
	vec2 hit = mix(local_cam, local_at, t).xy;
	return hit.y > MOUTH_Y ? length(hit - vec2(0.0, MOUTH_Y)) < MOUTH_R : abs(hit.x) < MOUTH_R;
}

vec2 face_uv(vec3 at, vec3 n) {
	if (abs(n.y) > 0.6) {
		return at.xz;
	}
	return abs(n.x) > abs(n.z) ? vec2(at.z, -at.y) : vec2(at.x, -at.y);
}

// Stone from the inside of one slab, without its grout.
vec3 stone_patch(vec2 p, float pick) {
	vec2 cell = floor(vec2(pick * 4.0, fract(pick * 7.31) * 4.0));
	vec2 inside = abs(fract(p * 0.5) * 2.0 - 1.0);
	return texture(stone, (cell + 0.06 + inside * 0.88) / 4.0).rgb;
}

vec3 sewage(vec2 at) {
	vec2 uv = at * 0.16;
	vec2 drift = vec2(TIME * 0.07, TIME * 0.035);
	vec3 a = texture(water, uv + drift).rgb;
	vec3 b = texture(water, uv * 1.08 - drift * 0.65 + vec2(0.2, 0.1)).rgb;
	return mix(a, b, 0.5) * vec3(0.9, 1.2, 0.95);
}

void vertex() {
	paint = int(round(COLOR.r * 255.0 / 16.0));
	light = COLOR.g;
	patch_at = COLOR.b;
	local_at = VERTEX;
	mat3 turn = mat3(MODEL_MATRIX);
	local_cam = transpose(turn) * (CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz);
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

#include "res://scripts/render/env/env_hatch.gdshaderinc"

#include "res://scripts/render/env/env_mood.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

void fragment() {
	if (in_hatch(world_at)) {
		discard;
	}
	if (dot(world_at.xz, cut.xy) < cut.z || world_at.y > ceiling) {
		discard;
	}
	if ((paint == TUNNEL || paint == FLOW) && !through_mouth()) {
		discard;
	}
	// Hide the sunken part of a culvert from behind its wall.
	if ((paint == MASONRY || paint == BLOCK || paint == IRON || (paint == INK && patch_at > 0.5)) && local_cam.z < -0.1 && world_at.y < 0.0) {
		discard;
	}
	float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
	int shade = lit > 0.95 ? 3 : (lit > 0.77 ? 2 : (lit > 0.45 ? 1 : 0));
	vec3 tone = tones[min(paint, 8) * 4 + shade].rgb;
	float step_light = 0.72 + float(shade) * 0.14;
	if (paint == MASONRY) {
		// The floor's slabs, lined up with the floor grid. One slab fills the height of the wall.
		vec2 g = world_at.xz - grid;
		vec2 uv;
		if (abs(world_n.y) > 0.6) {
			uv = g / 8.0;
		} else {
			vec2 n = normalize(world_n.xz);
			float along = abs(n.x) > 0.99 ? g.y : (abs(n.y) > 0.99 ? g.x : dot(g, vec2(-n.y, n.x)));
			float up = world_at.y >= 0.0 ? (2.4 - world_at.y) / 2.4 : 1.0 - world_at.y / 2.0;
			uv = vec2(along / 2.0, up) / 4.0;
		}
		ALBEDO = texture(stone, uv).rgb * light * (1.04 + float(shade) * 0.04);
		EMISSION = ALBEDO * 0.32;
	} else if (paint == CURB) {
		vec2 g = abs(world_n.x) > abs(world_n.z) ? vec2(world_at.z - grid.y, 0.3 - world_at.y) : vec2(world_at.x - grid.x, 0.3 - world_at.y);
		ALBEDO = texture(stone, g / 8.0).rgb * light * (1.0 + float(shade) * 0.06);
		EMISSION = ALBEDO * 0.32;
	} else if (paint == BLOCK) {
		vec2 p = face_uv(world_at, world_n);
		vec3 tex = stone_patch(p * 0.9 + patch_at * 3.0, patch_at);
		ALBEDO = tex * light * (1.1 + float(shade) * 0.06);
		EMISSION = ALBEDO * 0.32;
	} else if (paint == IRON) {
		float rust = texture(stone, face_uv(world_at, world_n) * 0.7).r;
		vec3 tex = mix(vec3(0.10, 0.11, 0.12), vec3(0.17, 0.15, 0.13), smoothstep(0.08, 0.14, rust));
		ALBEDO = tex * light * step_light;
		EMISSION = tex * light * 0.8;
	} else if (paint == PLANK) {
		// Grain runs along X on deck planks and along Z on beams.
		vec2 g = patch_at < 0.5 ? vec2(local_at.x, local_at.z + local_at.y) : vec2(local_at.z, local_at.x + local_at.y);
		g += patch_at * 17.0;
		float warp = texture(stone, g * vec2(0.05, 0.2)).r;
		float grain = sin(g.y * 70.0 + warp * 30.0 + sin(g.x * 4.0) * 1.5);
		vec3 tex = plank_tone * light * (0.86 + 0.14 * smoothstep(-0.2, 0.8, grain));
		ALBEDO = tex * step_light;
		EMISSION = ALBEDO * 0.5;
	} else if (paint == TUNNEL) {
		vec3 tex = stone_patch(face_uv(world_at, world_n), 0.3);
		ALBEDO = tex * light * light * 0.8;
		EMISSION = ALBEDO * 0.3;
	} else if (paint == FLOW) {
		ALBEDO = sewage(world_at.xz) * light * light;
		EMISSION = ALBEDO * 0.38;
	} else if (paint == LAMP) {
		ALBEDO = lamp.rgb;
		EMISSION = lamp.rgb;
	} else if (paint == INK) {
		ALBEDO = tone;
		EMISSION = tone * 0.2;
	} else if (paint == WATER && patch_at > 0.5) {
		// The current runs down the channel and round its bends.
		vec2 uv = UV * vec2(0.2, 0.14);
		vec3 a = texture(water, uv - vec2(0.0, TIME * 0.07)).rgb;
		vec3 b = texture(water, uv * vec2(1.3, 1.1) + vec2(0.37 + sin(TIME * 0.4 + UV.y * 0.5) * 0.02, 0.2 - TIME * 0.05)).rgb;
		ALBEDO = mix(a, b, 0.4) * vec3(0.9, 1.2, 0.95);
		EMISSION = ALBEDO * 0.38;
	} else if (paint == WATER) {
		ALBEDO = sewage(world_at.xz);
		EMISSION = ALBEDO * 0.38;
	} else if (paint == METAL) {
		vec2 uv = abs(world_n.y) > 0.55 ? world_at.xz * 0.85 : vec2(world_at.x + world_at.z, world_at.y) * 0.7;
		vec3 tex = texture(grate, uv).rgb;
		ALBEDO = tex * (0.95 + float(shade) * 0.04);
		EMISSION = ALBEDO * 0.22;
	} else if (paint == GUNLIGHT && world_at.y < 0.62 && abs(world_n.y) < 0.7) {
		ALBEDO = vec3(0.42, 0.24, 0.12) * (0.75 + float(shade) * 0.12);
		EMISSION = ALBEDO * 0.28;
	} else if (paint != 0 && abs(world_n.y) < 0.45 && world_at.y > 0.18) {
		vec2 along = abs(world_n.x) > abs(world_n.z) ? vec2(world_at.z, world_at.y) : vec2(world_at.x, world_at.y);
		vec3 tex = texture(panel, along / vec2(3.4, 2.4)).rgb;
		ALBEDO = tex * (1.02 + float(shade) * 0.04);
		EMISSION = ALBEDO * 0.28;
	} else if (paint != 0) {
		ALBEDO = tone;
		EMISSION = tone * self_light;
	} else if (world_at.y < 0.55) {
		vec2 uv = (world_at.xz - grid) / 8.0;
		vec3 tex = texture(stone, uv).rgb;
		ALBEDO = tex * (1.04 + float(shade) * 0.04);
		EMISSION = ALBEDO * 0.32;
	} else {
		ALBEDO = tone;
		EMISSION = tone * self_light;
	}
	if (paint != LAMP) {
		EMISSION *= mood(world_at);
	}
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_room(world_at, pbr_n, paint == LAMP || paint == WATER || paint == INK, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), paint == LAMP || paint == WATER, paint == METAL ? 0 : 1, world_at.y < 0.2, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
