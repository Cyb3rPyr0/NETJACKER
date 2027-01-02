shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Opaque stylised solid for combat meshes: flat body, hotter core, dark ink rim.

uniform vec3 body_color : source_color = vec3(0.12, 0.72, 0.86);
uniform vec3 core_color : source_color = vec3(0.92, 1.0, 1.0);
uniform vec3 ink_color : source_color = vec3(0.02, 0.02, 0.04);
uniform float age = 0.0;
uniform float fade = 1.0;
uniform float power = 1.0;
uniform float worn = 0.0;
uniform float flown = 1000.0;
uniform float half_len = 0.5;

varying float along;

void vertex() {
	along = VERTEX.y;
}

void fragment() {
	// Hide the tail until the shot has travelled. Other meshes leave flown large.
	if (half_len - along > flown) {
		discard;
	}
	float left = fade * (1.0 - worn) * (1.0 - age * 0.12);
	if (left < 0.08) {
		discard;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - facing;
	// Keep the body colour on the faces the camera sees, so a ring or bolt stays solid.
	vec3 tone = mix(body_color, core_color, 0.18 + 0.42 * pow(facing, 1.6));
	tone *= power * mix(0.45, 1.0, left);
	if (rim > 0.48) {
		tone = mix(tone, ink_color, smoothstep(0.48, 0.86, rim));
	}
	ALBEDO = tone;
}
