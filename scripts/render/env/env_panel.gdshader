shader_type spatial;
// Grey panels in four flat steps with drawn ink. The vertex colour picks the paint.

uniform vec4 tones[36] : source_color;
uniform float self_light = 0.6;
// Keeps the side of a slanted wall that is inside the room: normal x, normal z, distance.
uniform vec3 cut = vec3(0.0, 0.0, -1.0);
// Nothing above this height is drawn.
uniform float ceiling = 100.0;
uniform vec4 lamp : source_color = vec4(0.984, 0.635, 0.11, 1.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
const int LAMP = 7;
// The inside of a floor vent. Vertex green is how hot it is.
const int EMBER = 9;
const vec3 EMBER_LOW = vec3(0.04, 0.014, 0.003);
const vec3 EMBER_HIGH = vec3(0.5, 0.21, 0.03);

varying flat int paint;
varying vec3 world_at;
varying float heat;

void vertex() {
	paint = int(round(COLOR.r * 255.0 / 16.0));
	heat = COLOR.g;
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://scripts/render/env/env_hatch.gdshaderinc"

void fragment() {
	if (in_hatch(world_at)) {
		discard;
	}
	if (dot(world_at.xz, cut.xy) < cut.z || world_at.y > ceiling) {
		discard;
	}
	if (paint == EMBER) {
		float breathe = 0.88 + 0.12 * sin(TIME * 1.3 + world_at.x * 0.7 + world_at.z * 0.5);
		vec3 ember = mix(EMBER_LOW, EMBER_HIGH, heat * breathe);
		ALBEDO = ember * 0.3;
		EMISSION = ember;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
	float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
	int shade = lit > 0.95 ? 3 : (lit > 0.77 ? 2 : (lit > 0.45 ? 1 : 0));
	vec3 tone = paint == LAMP ? lamp.rgb : tones[paint * 4 + shade].rgb;
	ALBEDO = tone;
	EMISSION = tone * (paint == LAMP ? 1.0 : self_light);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	}
}
