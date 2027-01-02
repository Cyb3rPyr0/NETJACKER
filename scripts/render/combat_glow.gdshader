shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Soft shell around a bolt or flash. Alpha falls off at the nose, tail and silhouette so the glow finishes inside the mesh.

uniform vec3 body_color : source_color = vec3(0.12, 0.72, 0.86);
uniform vec3 core_color : source_color = vec3(0.92, 1.0, 1.0);
uniform float fade = 1.0;
uniform float glow = 1.0;
uniform float flown = 1000.0;
uniform float half_len = 0.5;

varying float along;

void vertex() {
	along = VERTEX.y;
}

void fragment() {
	float behind = half_len - along;
	if (behind > flown) {
		discard;
	}
	float ends = smoothstep(0.0, 0.18, (along + half_len) / max(half_len * 2.0, 0.001));
	ends *= smoothstep(0.0, 0.22, (half_len - along) / max(half_len * 2.0, 0.001));
	float facing = abs(dot(NORMAL, VIEW));
	float rim = pow(1.0 - facing, 1.6);
	float halo = (0.04 + 0.96 * rim) * ends;
	vec3 tone = mix(body_color, core_color, rim * 0.35);
	ALBEDO = tone * glow * fade * halo;
	ALPHA = halo * fade * glow;
}
