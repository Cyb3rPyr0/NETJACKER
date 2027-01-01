// Room lamps baked into one map by env_lamp_map.gd, plus a few moving lights.
// The map holds two layers, one above the other: light on the floor, then light at chest height.
// lamp_box: corner x, corner z, one over the side in metres, mode (0 off, 1 linear, 2 compatibility).
global uniform sampler2D lamp_map : filter_linear, repeat_disable;
global uniform vec4 lamp_box;
global uniform int lamp_live;
global uniform float lamp_flicker;
global uniform vec4 live_at0;
global uniform vec4 live_col0;
global uniform vec4 live_at1;
global uniform vec4 live_col1;
global uniform vec4 live_at2;
global uniform vec4 live_col2;
global uniform vec4 live_at3;
global uniform vec4 live_col3;
global uniform vec4 live_at4;
global uniform vec4 live_col4;
global uniform vec4 live_at5;
global uniform vec4 live_col5;

vec3 lamp_layer(vec2 lp_uv, float lp_layer) {
	vec3 lp_c = textureLod(lamp_map, vec2(lp_uv.x, (clamp(lp_uv.y, 0.005, 0.995) + lp_layer) * 0.5), 0.0).rgb;
	return lp_c * lp_c * 6.0;
}

vec3 live_lamp(vec4 lp_at, vec4 lp_col, vec3 lp_p, vec3 lp_n) {
	vec3 lp_d = lp_at.xyz - lp_p;
	float lp_far = max(length(lp_d), 0.3);
	float lp_k = lp_far / lp_at.w;
	lp_k *= lp_k;
	lp_k = max(1.0 - lp_k * lp_k, 0.0);
	return lp_col.rgb * (lp_k * lp_k / lp_far) * max(dot(lp_n, lp_d / lp_far), 0.0);
}

// Light reaching a point from every lamp in the room.
vec3 lamps(vec3 lp_p, vec3 lp_n) {
	vec3 lp_sum = vec3(0.0);
	if (lamp_box.w > 0.0) {
		// Sides look a little way out, toward whatever lights them.
		vec2 lp_uv = clamp((lp_p.xz + lp_n.xz * 0.9 - lamp_box.xy) * lamp_box.z, 0.0, 1.0);
		float lp_up = clamp(lp_n.y, 0.0, 1.0);
		float lp_high = clamp(lp_p.y / 1.6, 0.0, 1.0);
		vec3 lp_low = lamp_layer(lp_uv, 0.0);
		vec3 lp_top = lamp_layer(lp_uv, 1.0);
		lp_sum = mix(lp_top * 0.5, mix(lp_low, lp_top * 0.5, lp_high), lp_up);
		lp_sum *= 1.0 - 0.6 * clamp(-lp_n.y, 0.0, 1.0);
		// live_col0.w dims the baked lamps, for cutscenes. lamp_flicker is the assembly line.
		lp_sum *= (1.0 - live_col0.w) * lamp_flicker;
	}
	if (lamp_live > 0) lp_sum += live_lamp(live_at0, live_col0, lp_p, lp_n);
	if (lamp_live > 1) lp_sum += live_lamp(live_at1, live_col1, lp_p, lp_n);
	if (lamp_live > 2) lp_sum += live_lamp(live_at2, live_col2, lp_p, lp_n);
	if (lamp_live > 3) lp_sum += live_lamp(live_at3, live_col3, lp_p, lp_n);
	if (lamp_live > 4) lp_sum += live_lamp(live_at4, live_col4, lp_p, lp_n);
	if (lamp_live > 5) lp_sum += live_lamp(live_at5, live_col5, lp_p, lp_n);
	return lp_sum;
}

// Adds lamp light to a surface's own glow. The compatibility renderer (lamp_box.w above 1.5)
// takes colours in display space but adds light in linear space, so the sum is made there.
vec3 lamp_lit(vec3 lp_glow, vec3 lp_albedo, vec3 lp_lamp_in) {
	if (lamp_box.w < 1.5) {
		return lp_glow + lp_albedo * lp_lamp_in;
	}
	vec3 lp_la = lp_albedo * (lp_albedo * (lp_albedo * 0.305306011 + 0.682171111) + 0.012522878);
	vec3 lp_lo = lp_glow * (lp_glow * (lp_glow * 0.305306011 + 0.682171111) + 0.012522878);
	vec3 lp_ls = max(lp_lo + lp_la * lp_lamp_in, vec3(0.0));
	return max(1.055 * pow(lp_ls, vec3(0.416666667)) - 0.055, vec3(0.0));
}
