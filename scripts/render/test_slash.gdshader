shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Crescent left by the blade. UV.x runs along the cut, UV.y from the inner to the outer edge.

uniform float head = 0.0;
uniform float fade = 1.0;
uniform vec3 edge_color : source_color = vec3(0.75, 0.97, 1.0);
uniform vec3 body_color : source_color = vec3(0.07, 0.62, 0.82);

void fragment() {
	float behind = head - UV.x;
	float trail = step(0.0, behind) * step(behind, 0.62);
	float taper = step(0.04, UV.x) * step(UV.x, 0.96);
	float inner = mix(0.88, 0.18, trail * taper);
	float shape = step(inner, UV.y) * step(UV.y, 0.985);
	float rim = step(0.86, UV.y);
	ALBEDO = mix(body_color, edge_color * 1.6, rim);
	ALPHA = shape * trail * fade;
}
