shader_type spatial;
render_mode specular_schlick_ggx, shadows_disabled;
// Forge walls. Same paint as the floor panels, but the wall face does not receive shadows.
// Wall slabs still cast onto the floor. Received shadows striped the face into vertical and horizontal bands.

uniform vec4 tones[36] : source_color;
uniform float self_light = 0.6;
// Keeps the side of a slanted wall that is inside the room: normal x, normal z, distance.
uniform vec3 cut = vec3(0.0, 0.0, -1.0);
// Nothing above this height is drawn.
uniform float ceiling = 100.0;
uniform vec4 lamp : source_color = vec4(0.984, 0.635, 0.11, 1.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
const int LAMP = 7;
const int INK = 5;

varying flat int paint;
varying vec3 world_at;

void vertex() {
	paint = int(round(COLOR.r * 255.0 / 16.0));
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
	int shade = lit > 0.95 ? 3 : (lit > 0.77 ? 2 : (lit > 0.45 ? 1 : 0));
	vec3 tone = paint == LAMP ? lamp.rgb : tones[paint * 4 + shade].rgb;
	ALBEDO = tone;
	EMISSION = tone * (paint == LAMP ? vec3(lamp_flicker) : self_light * mood(world_at));
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_room(world_at, pbr_n, paint == LAMP || paint == INK, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), paint == LAMP, 0, false, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
