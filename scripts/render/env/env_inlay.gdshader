shader_type spatial;
// Floor markings in the special rooms. Lit like env_tiles.gdshader.
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float self_light = 0.6;

#include "res://scripts/render/env/env_hatch.gdshaderinc"

#include "res://scripts/render/env/env_mood.gdshaderinc"
#include "res://scripts/render/pbr_look.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

void fragment() {
	if (in_hatch((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz)) {
		discard;
	}
	vec4 c = texture(art, UV);
	ALBEDO = c.rgb * 0.95;
	EMISSION = c.rgb * 0.95 * self_light * mood((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 1.0, 0.0)));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec3 pbr_at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_metal(pbr_at, pbr_n, length(fwidth(pbr_n)), false, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	pbr_finish(ALBEDO, false, false, true, pbr_at, pbr_n, ALBEDO, EMISSION, METALLIC, ROUGHNESS, SPECULAR);
	NORMAL = pbr_bump(pbr_at, NORMAL);
}
