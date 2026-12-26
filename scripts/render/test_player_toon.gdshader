shader_type spatial;
// Four flat colour steps picked by a key light fixed to the view, so the player keeps
// the drawn look from every facing. Room lights still add on top.

uniform vec3 step_dark : source_color;
uniform vec3 step_mid : source_color;
uniform vec3 step_light : source_color;
uniform vec3 step_high : source_color;
uniform float self_light = 0.75;
uniform vec3 tint = vec3(1.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);

void fragment() {
	float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
	vec3 tone = step_dark;
	if (lit > 0.95) {
		tone = step_high;
	} else if (lit > 0.77) {
		tone = step_light;
	} else if (lit > 0.45) {
		tone = step_mid;
	}
	ALBEDO = tone * tint;
	EMISSION = tone * tint * self_light;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
