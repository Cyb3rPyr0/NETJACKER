shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 255;
// Speed line: thick at the coat, thin at the tail.

uniform vec4 tint : source_color = vec4(0.12, 0.72, 0.95, 0.9);

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float width = UV.x * smoothstep(1.0, 0.93, UV.x);
	float shape = step(across, width);
	ALBEDO = tint.rgb * mix(1.0, 1.7, step(across, width * 0.4));
	ALPHA = tint.a * shape * mix(0.35, 1.0, UV.x);
}
