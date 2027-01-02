shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_opaque, shadows_disabled;
// Loose combat bits as solid meshes. INSTANCE_CUSTOM: x kind, y age, z seed.

varying vec4 tint;
varying vec4 info;

void vertex() {
	tint = COLOR;
	info = INSTANCE_CUSTOM;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - facing;
	vec3 hot = mix(tint.rgb, vec3(1.0), 0.7);
	vec3 tone = mix(tint.rgb, hot, facing * (1.0 - info.y));
	if (rim > 0.86) {
		tone = tint.rgb * 0.2;
	}
	float alpha = 1.0 - info.y * 0.85;
	if (info.x > 0.5 && info.x < 1.5) {
		alpha *= tint.a;
	}
	ALBEDO = tone;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
