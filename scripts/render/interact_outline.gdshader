shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

// Bright rim outside the usual ink line, shown while the player can press interact.
uniform vec3 line_color : source_color = vec3(1.0, 1.0, 1.0);
uniform float width = 0.02;

void vertex() {
	VERTEX += NORMAL * width;
	if (COLOR.g < 0.5) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = line_color;
}
