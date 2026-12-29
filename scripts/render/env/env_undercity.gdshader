shader_type spatial;
// Undercity stone and sewage. Paint still comes from the vertex colour.

uniform vec4 tones[36] : source_color;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D water : source_color, filter_linear_mipmap, repeat_enable;
uniform float self_light = 0.55;
uniform vec3 cut = vec3(0.0, 0.0, -1.0);
uniform float ceiling = 100.0;
uniform vec4 lamp : source_color = vec4(0.77, 0.63, 0.35, 1.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
const int LAMP = 7;
const int WATER = 8;
const int INK = 5;

varying flat int paint;
varying vec3 world_at;

void vertex() {
	paint = int(round(COLOR.r * 255.0 / 16.0));
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (dot(world_at.xz, cut.xy) < cut.z || world_at.y > ceiling) {
		discard;
	}
	float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
	int shade = lit > 0.95 ? 3 : (lit > 0.77 ? 2 : (lit > 0.45 ? 1 : 0));
	vec3 tone = tones[paint * 4 + shade].rgb;
	if (paint == LAMP) {
		ALBEDO = lamp.rgb;
		EMISSION = lamp.rgb;
	} else if (paint == INK) {
		ALBEDO = tone;
		EMISSION = tone * 0.2;
	} else if (paint == WATER) {
		vec2 uv = world_at.xz * 0.22 + vec2(TIME * 0.008, TIME * 0.004);
		vec3 tex = texture(water, uv).rgb;
		ALBEDO = tex * vec3(1.15, 1.45, 1.05);
		EMISSION = ALBEDO * 0.42;
	} else if (paint != 0) {
		ALBEDO = tone;
		EMISSION = tone * self_light;
	} else if (world_at.y < 0.55) {
		vec2 uv = world_at.xz * 0.42;
		vec3 tex = texture(stone, uv).rgb;
		ALBEDO = tex * (1.05 + float(shade) * 0.05);
		EMISSION = ALBEDO * 0.34;
	} else {
		ALBEDO = tone;
		EMISSION = tone * self_light;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
