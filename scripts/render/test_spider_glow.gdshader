shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 255;
// Soft light around the spider. Shape 0 is a halo facing the camera, 1 a pool on the floor, 2 a beam on the floor.

uniform vec3 glow_color : source_color = vec3(1.0, 0.5, 0.14);
uniform float strength = 0.3;
uniform int shape = 0;
// Pulls a halo toward the camera, clear of the metal around it.
uniform float pull = 0.0;

void vertex() {
	if (shape == 0) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
		MODELVIEW_MATRIX[3].z += pull * s;
	}
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	float a;
	if (shape == 2) {
		float far = UV.y;
		float wide = mix(0.18, 1.0, far);
		float side = clamp(1.0 - abs(at.x) / wide, 0.0, 1.0);
		a = side * side * (3.0 - 2.0 * side) * smoothstep(0.0, 0.2, far) * pow(1.0 - far, 1.4);
	} else {
		float k = clamp(1.0 - length(at), 0.0, 1.0);
		a = shape == 0 ? k * k * k : k * k * (3.0 - 2.0 * k);
	}
	ALBEDO = glow_color;
	ALPHA = clamp(strength * a, 0.0, 1.0);
}
