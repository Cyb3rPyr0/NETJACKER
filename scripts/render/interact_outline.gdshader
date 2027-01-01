shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, blend_mix;

// White rim outside the usual ink line, shown while the player can press interact.
// `width` is in metres, so chips and guns keep the same small outline.
uniform vec3 line_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float width = 0.014;
uniform float alpha = 1.0;

void vertex() {
	float scale = length(MODEL_MATRIX[0].xyz);
	VERTEX += NORMAL * (width / max(scale, 0.0001));
	if (COLOR.g < 0.5) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = line_color;
	ALPHA = alpha;
}
