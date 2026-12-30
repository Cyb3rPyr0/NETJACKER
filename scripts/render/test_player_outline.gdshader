shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 line_color : source_color = vec3(0.012, 0.012, 0.031);
uniform float width = 0.009;

void vertex() {
	VERTEX += NORMAL * width;
	// mesh_join.gd marks faces that get no line.
	if (COLOR.g < 0.5) {
		VERTEX = vec3(0.0);
	}
	// hatch_hook
}

void fragment() {
	ALBEDO = line_color;
}
