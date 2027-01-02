shader_type spatial;
render_mode specular_schlick_ggx;
// Four flat colour steps picked by a key light fixed to the view, so the player keeps
// the drawn look from every facing. Room lights still add on top.
// With `many`, one surface holds every paint of a model: UV.x picks one from `tones`.

uniform vec3 step_dark : source_color;
uniform vec3 step_mid : source_color;
uniform vec3 step_light : source_color;
uniform vec3 step_high : source_color;
uniform float self_light = 0.75;
uniform vec3 tint = vec3(1.0);
uniform bool many = false;
uniform vec3 tones[64] : source_color;
// How strongly each paint shines. Below zero it takes no tint.
uniform float shine[16];
uniform bool room_lit = true;
// Robot player only. Restores the shine from before the later reduction.
uniform bool player_shine = false;
uniform float hit_flash = 0.0;

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
varying flat int slot;
varying vec3 local_at;

void vertex() {
	slot = int(UV.x);
	local_at = VERTEX;
	// hatch_hook
}

#include "res://scripts/render/env/env_lamps.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

void fragment() {
	float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
	int shade = lit > 0.95 ? 3 : (lit > 0.77 ? 2 : (lit > 0.45 ? 1 : 0));
	vec3 tone;
	float own = self_light;
	vec3 dye = tint;
	if (many) {
		tone = tones[slot * 4 + shade];
		own = shine[slot];
		if (own < 0.0) {
			own = -own;
			dye = vec3(1.0);
		}
	} else {
		tone = shade == 3 ? step_high : (shade == 2 ? step_light : (shade == 1 ? step_mid : step_dark));
	}
	ALBEDO = tone * dye;
	EMISSION = tone * dye * own;
	if (hit_flash > 0.5) {
		ALBEDO = vec3(1.0);
		EMISSION = vec3(1.0);
	} else if (room_lit) {
		EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	}
	bool lit_part = self_light > 1.0;
	if (many) {
		lit_part = shine[slot] < 0.0 || shine[slot] > 1.0;
	}
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_plate(local_at, pbr_n, length(fwidth(pbr_n)), lit_part, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), lit_part, 0, false, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
	if (player_shine && own <= 0.9) {
		METALLIC = 0.94;
		ROUGHNESS = 0.30;
		SPECULAR = 0.5;
	}
}
