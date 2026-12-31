shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// A soft cone of light through dusty air. The mesh runs along +z from 0 to 1, UV.y along it.

uniform vec3 colour : source_color = vec3(0.2, 0.8, 1.0);
uniform float power = 0.3;

varying float along;

void vertex() {
	along = UV.y;
}

void fragment() {
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float fall = (1.0 - along) * (1.0 - along * 0.6) * smoothstep(0.0, 0.08, along);
	float dust = 0.85 + 0.15 * sin(UV.x * 40.0 + TIME * 0.7) * sin(along * 9.0 - TIME * 1.3);
	ALBEDO = colour * power * fall * face * face * dust;
}
