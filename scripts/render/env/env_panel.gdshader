shader_type spatial;
// Grey panels in four flat steps with drawn ink. The vertex colour picks the paint.

uniform vec4 tones[32] : source_color;
uniform float self_light = 0.6;
// Keeps the side of a slanted wall that is inside the room: normal x, normal z, distance.
uniform vec3 cut = vec3(0.0, 0.0, -1.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
const int LAMP = 7;

varying flat int paint;
varying vec2 floor_at;

void vertex() {
	paint = int(round(COLOR.r * 255.0 / 16.0));
	floor_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	if (dot(floor_at, cut.xy) < cut.z) {
		discard;
	}
	float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
	int shade = lit > 0.95 ? 3 : (lit > 0.77 ? 2 : (lit > 0.45 ? 1 : 0));
	vec3 tone = tones[paint * 4 + shade].rgb;
	ALBEDO = tone;
	EMISSION = tone * (paint == LAMP ? 1.0 : self_light);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
