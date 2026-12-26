shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Crescent left by the blade. UV.x runs along the cut, UV.y from the inner to the outer edge.

uniform float head = 0.0;
uniform float fade = 1.0;
uniform vec3 edge_color : source_color = vec3(0.75, 0.97, 1.0);
uniform vec3 body_color : source_color = vec3(0.07, 0.62, 0.82);

void fragment() {
	float behind = head - UV.x;
	float trail = step(0.0, behind) * (1.0 - smoothstep(0.0, 0.85, behind));
	float taper = smoothstep(0.0, 0.18, UV.x) * smoothstep(0.0, 0.10, 1.0 - UV.x);
	float inner = mix(0.92, 0.12, trail * taper);
	float shape = smoothstep(inner, inner + 0.12, UV.y) * smoothstep(0.0, 0.03, 1.0 - UV.y);
	float rim = smoothstep(0.80, 0.93, UV.y);
	ALBEDO = mix(body_color * mix(0.35, 1.0, UV.y), edge_color * 1.8, rim);
	ALPHA = shape * trail * fade * mix(0.55, 1.0, rim);
}
