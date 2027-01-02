shader_type spatial;
render_mode specular_schlick_ggx;
// Clinic and Server vault floor tiles from a 4x4 atlas. Lit like env_panel.gdshader.
// Vertex red scales brightness, green marks a lamp.

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float self_light = 0.6;
uniform float gain = 1.0;
uniform vec4 lamp : source_color = vec4(0.2, 0.84, 1.0, 1.0);
// Guide line: one texel per metre, with a channel for each way the line leaves that point.
uniform bool guided = false;
uniform sampler2D guide : filter_nearest, repeat_disable;
uniform vec2 guide_origin;
uniform vec2 guide_size = vec2(1.0);
uniform vec4 guide_tone : source_color = vec4(0.29, 0.48, 0.5, 1.0);
uniform vec4 guide_rim : source_color = vec4(0.5, 0.58, 0.58, 1.0);
uniform vec4 guide_base : source_color = vec4(0.41, 0.48, 0.48, 1.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);

varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

// Square-cornered distance from the line through the nearest grid point.
float guide_gap(vec2 p) {
	vec2 node = floor(p - guide_origin + 0.5);
	vec2 d = p - guide_origin - node;
	vec4 way = texture(guide, (node + 0.5) / guide_size);
	if (dot(way, vec4(1.0)) < 0.5) {
		return 1.0;
	}
	float gap = max(abs(d.x), abs(d.y));
	if ((d.x > 0.0 ? way.r : way.g) > 0.5) {
		gap = min(gap, abs(d.y));
	}
	if ((d.y > 0.0 ? way.b : way.a) > 0.5) {
		gap = min(gap, abs(d.x));
	}
	return gap;
}

#include "res://scripts/render/env/env_hatch.gdshaderinc"

#include "res://scripts/render/env/env_mood.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

void fragment() {
	if (in_hatch(vec3(ground.x, 0.0, ground.y))) {
		discard;
	}
	if (COLOR.g > 0.5) {
		ALBEDO = lamp.rgb;
		EMISSION = lamp.rgb * lamp_flicker;
	} else {
		float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
		float shade = lit > 0.95 ? 1.25 : (lit > 0.77 ? 1.0 : 0.75);
		vec3 base = texture(atlas, UV).rgb;
		if (guided) {
			float gap = guide_gap(ground);
			float soft = max(fwidth(ground.x) + fwidth(ground.y), 0.004) * 0.5;
			// The inlay covers the grout and keeps a little of the stone's grain.
			float grain = clamp(base.g / guide_base.g, 0.94, 1.08);
			base = mix(base, guide_rim.rgb * grain, (1.0 - smoothstep(0.16 - soft, 0.16 + soft, gap)) * 0.7);
			base = mix(base, guide_tone.rgb * grain, 1.0 - smoothstep(0.125 - soft, 0.125 + soft, gap));
		}
		vec3 tone = base * shade * gain * (COLOR.r * 2.0);
		ALBEDO = tone;
		EMISSION = tone * self_light * mood(vec3(ground.x, 0.0, ground.y));
	}
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 1.0, 0.0)));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_floor(vec3(ground.x, 0.0, ground.y), pbr_n, COLOR.g > 0.5, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), COLOR.g > 0.5, 0, true, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
