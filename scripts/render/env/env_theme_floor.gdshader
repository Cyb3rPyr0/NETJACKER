shader_type spatial;
render_mode specular_schlick_ggx;
// Floors of the later floors: a 4x4 tile atlas with a walkway drawn over it from door to door.
// The walkway art is 1024x1024: the top quarter is one side of the walkway (centre at the top, edge at
// the bottom, repeating along x), below it a medallion on the left and a plain fill on the right.
// Alpha below one marks light.

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D walk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float self_light = 0.6;
uniform float gain = 1.0;
uniform vec4 lamp : source_color = vec4(1.0);
// Straight runs of the walkway's centre line: from xy to zw.
uniform vec4 runs[24];
uniform int run_count = 0;
uniform float half_width = 1.2;
uniform float rounding = 0.2;
// Metres covered by one repeat of the strip.
uniform float repeat_len = 4.0;
// Medallion: centre xy, radius z, shape w (0 round, 1 octagon, 2 square).
uniform vec4 hub = vec4(0.0);
// Open area of plain fill: centre xy, half size zw.
uniform vec4 plaza = vec4(0.0);
uniform float chase = 0.0;
// Half width of a lane up the middle whose lights run north, or zero.
uniform float lane = 0.0;
// Lights ripple out from xy with strength z.
uniform vec3 ripple = vec3(0.0);
// A moving walkway: speed in x, and how far across the moving part reaches in y.
uniform vec2 scroll = vec2(0.0);

varying vec2 ground;

void vertex() {
	ground = VERTEX.xz;
}

#include "res://scripts/render/env/env_hatch.gdshaderinc"
#include "res://scripts/render/env/env_mood.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

float box_gap(vec2 p, vec2 h, float r) {
	vec2 q = abs(p) - h + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float hub_gap(vec2 p) {
	vec2 a = abs(p);
	if (hub.w < 0.5) {
		return length(p) - hub.z;
	}
	if (hub.w < 1.5) {
		return max(max(a.x, a.y), (a.x + a.y) * 0.7071) - hub.z;
	}
	return box_gap(p, vec2(hub.z), rounding);
}

vec4 strip(float along, float across) {
	float u = fract(along / repeat_len);
	vec2 uv = vec2(u, clamp(across, 0.004, 0.996) * 0.25);
	vec2 dx = dFdx(vec2(along / repeat_len, across * 0.25));
	vec2 dy = dFdy(vec2(along / repeat_len, across * 0.25));
	return textureGrad(walk, uv, clamp(dx, -0.02, 0.02), clamp(dy, -0.02, 0.02));
}

void fragment() {
	vec3 at = vec3(ground.x, 0.0, ground.y);
	if (in_hatch(at)) {
		discard;
	}
	vec4 base = texture(atlas, UV);
	float glow = max(0.97 - base.a, 0.0);
	if (lane > 0.0 && abs(ground.x) < lane && ground.y < -3.6) {
		glow *= 0.5 + 1.1 * smoothstep(0.5, 1.0, sin(ground.y * 1.2 + TIME * 5.0));
	}
	if (ripple.z > 0.0) {
		glow *= 1.0 - ripple.z * 0.5 + ripple.z * 1.4 * smoothstep(0.6, 1.0, sin(distance(ground, ripple.xy) * 1.1 - TIME * 3.0));
	}
	vec3 tone = base.rgb * (COLOR.r * 2.0);
	float soft = max(fwidth(ground.x) + fwidth(ground.y), 0.004) * 0.6;

	float gap = 100.0;
	float along = 0.0;
	float best = 100.0;
	for (int i = 0; i < run_count; i++) {
		vec2 a = runs[i].xy;
		vec2 b = runs[i].zw;
		vec2 c = (a + b) * 0.5;
		vec2 h = abs(b - a) * 0.5;
		float d = box_gap(ground - c, h + half_width, rounding);
		gap = min(gap, d);
		vec2 q = abs(ground - c) - h;
		float core = max(q.x, q.y);
		if (core < best) {
			best = core;
			along = h.x > h.y ? ground.x : ground.y;
		}
	}
	float hub_d = 100.0;
	if (hub.z > 0.0) {
		hub_d = hub_gap(ground - hub.xy);
	}
	float plaza_d = 100.0;
	if (plaza.z > 0.0) {
		plaza_d = box_gap(ground - plaza.xy, plaza.zw, rounding);
	}
	float all_d = min(min(gap, hub_d), plaza_d);
	float across = clamp(1.0 + all_d / half_width, 0.0, 1.0);
	vec4 w = strip(across < scroll.y ? along - TIME * scroll.x : along, across);
	vec2 f = fract(ground / 2.0);
	vec2 fdx = dFdx(ground / 4.0);
	vec2 fdy = dFdy(ground / 4.0);
	vec4 fill = textureGrad(walk, vec2(0.5, 0.5) + clamp(f, 0.004, 0.996) * 0.5, fdx, fdy);
	vec2 huv = clamp((ground - hub.xy) / max(hub.z, 0.01) * 0.5 + 0.5, 0.004, 0.996);
	vec4 medal = texture(walk, vec2(0.0, 0.5) + huv * 0.5);
	if (plaza.z > 0.0 && plaza_d < 0.0) {
		// Inside a plaza only the border follows the strip.
		float inner = smoothstep(0.6, 0.62, across);
		w = mix(fill, w, inner);
	}
	if (hub.z > 0.0) {
		w = mix(w, medal, 1.0 - smoothstep(-soft, soft, hub_d));
	}
	float cover = 1.0 - smoothstep(-soft, soft, all_d);
	if (run_count == 0) {
		cover = 0.0;
	}
	// A soft shadow just outside the walkway.
	tone *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.12, all_d)) * step(0.5, float(run_count));
	tone = mix(tone, w.rgb, cover);
	float wg = max(0.97 - w.a, 0.0);
	if (chase > 0.0) {
		wg *= 0.55 + 0.75 * smoothstep(0.55, 1.0, sin(along * 3.14159 - TIME * chase));
	}
	glow = mix(glow, wg, cover);
	vec3 c = tone * gain;
	ALBEDO = c;
	EMISSION = c * self_light * mood(at) + tone * glow * 2.2;
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(0.0, 1.0, 0.0)));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_floor((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, glow > 0.35, ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), false, 0, true, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
	if (pbr_look && glow > 0.2) {
		EMISSION = mix(EMISSION, ALBEDO * glow * 1.4, pbr_amount);
	}
}
