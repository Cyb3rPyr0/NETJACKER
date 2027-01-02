shader_type spatial;
render_mode unshaded, cull_disabled;
// Flat chip colours, with the same broad plate wear as the other solid models.

uniform vec3 colour : source_color = vec3(0.2, 0.2, 0.24);

varying vec3 local_at;

#include "res://scripts/render/mat_proc.gdshaderinc"

void vertex() {
	local_at = VERTEX;
}

void fragment() {
	vec3 albedo = colour;
	vec3 emission = colour;
	vec3 n = normalize(NORMAL);
	float rough = 0.5;
	float metal = 0.2;
	mp_plate(local_at, n, 0.05, false, albedo, emission, n, rough, metal);
	ALBEDO = albedo;
}
