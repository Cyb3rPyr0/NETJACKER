shader_type spatial;
// Undercity stone, wall panels, grate and sewage. Paint comes from the vertex colour.

uniform vec4 tones[36] : source_color;
uniform sampler2D stone : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D panel : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D water : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grate : source_color, filter_linear_mipmap, repeat_enable;
uniform float self_light = 0.55;
uniform vec3 cut = vec3(0.0, 0.0, -1.0);
uniform float ceiling = 100.0;
uniform vec4 lamp : source_color = vec4(0.77, 0.63, 0.35, 1.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
const int LAMP = 7;
const int WATER = 8;
const int INK = 5;
const int METAL = 3;
const int GUNLIGHT = 2;

varying flat int paint;
varying vec3 world_at;
varying vec3 world_n;

void vertex() {
	paint = int(round(COLOR.r * 255.0 / 16.0));
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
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
		vec2 uv = world_at.xz * 0.16;
		vec2 drift = vec2(TIME * 0.07, TIME * 0.035);
		vec3 a = texture(water, uv + drift).rgb;
		vec3 b = texture(water, uv * 1.08 - drift * 0.65 + vec2(0.2, 0.1)).rgb;
		vec3 tex = mix(a, b, 0.5);
		ALBEDO = tex * vec3(0.9, 1.2, 0.95);
		EMISSION = ALBEDO * 0.38;
	} else if (paint == METAL) {
		vec2 uv = abs(world_n.y) > 0.55 ? world_at.xz * 0.85 : vec2(world_at.x + world_at.z, world_at.y) * 0.7;
		vec3 tex = texture(grate, uv).rgb;
		ALBEDO = tex * (0.95 + float(shade) * 0.04);
		EMISSION = ALBEDO * 0.22;
	} else if (paint == GUNLIGHT && world_at.y < 0.62 && abs(world_n.y) < 0.7) {
		ALBEDO = vec3(0.42, 0.24, 0.12) * (0.75 + float(shade) * 0.12);
		EMISSION = ALBEDO * 0.28;
	} else if (paint != 0 && abs(world_n.y) < 0.45 && world_at.y > 0.18) {
		vec2 along = abs(world_n.x) > abs(world_n.z) ? vec2(world_at.z, world_at.y) : vec2(world_at.x, world_at.y);
		vec3 tex = texture(panel, along / vec2(3.4, 2.4)).rgb;
		ALBEDO = tex * (1.02 + float(shade) * 0.04);
		EMISSION = ALBEDO * 0.28;
	} else if (paint != 0) {
		ALBEDO = tone;
		EMISSION = tone * self_light;
	} else if (world_at.y < 0.55) {
		vec2 uv = world_at.xz / 8.8;
		vec3 tex = texture(stone, uv).rgb;
		ALBEDO = tex * (1.04 + float(shade) * 0.04);
		EMISSION = ALBEDO * 0.32;
	} else {
		ALBEDO = tone;
		EMISSION = tone * self_light;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
