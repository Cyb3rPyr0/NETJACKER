shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 line_color : source_color = vec3(1.0, 0.65, 0.2);
uniform float width = 0.032;
uniform float strength = 3.5;

void vertex() {
	VERTEX += NORMAL * width;
	if (COLOR.g < 0.5) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = line_color;
	EMISSION = line_color * strength;
}