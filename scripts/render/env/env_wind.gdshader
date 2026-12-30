shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
// Wind streaks and the sweep of passing trackside lamps over the maglev.

uniform float speed = 45.0;
uniform float layer = 2.0; // 2 wind, 3 lamp sweep
uniform float strength = 0.4;
uniform float spacing = 0.5;
uniform vec2 reach = vec2(200.0, 200.0);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 fade = 1.0 - smoothstep(reach - 2.0, reach, abs(at.xz));
	if (layer > 2.5) {
		float u = (at.x + at.z * 0.35 + TIME * speed) / 30.0;
		float k = floor(u);
		float f = abs(fract(u) - 0.5) * 30.0;
		float band = 1.0 - smoothstep(0.5, 4.0, f);
		ALBEDO = mix(vec3(1.0, 0.7, 0.35), vec3(0.35, 0.75, 1.0), step(0.5, hash(vec2(k, 3.0))));
		ALPHA = band * strength * fade.x * fade.y;
	} else {
		float row = floor(at.z / spacing);
		float h = hash(vec2(row, 7.0));
		float u = fract((at.x + TIME * speed * (1.2 + h * 0.6)) / (30.0 + h * 30.0) + h * 10.0);
		float s = smoothstep(0.0, 0.25, u) * step(u, 0.25) * step(0.6, h);
		float thin = 1.0 - smoothstep(0.02, 0.1, abs(fract(at.z / spacing) - 0.5) * spacing * 2.0);
		ALBEDO = vec3(0.75, 0.88, 1.0);
		ALPHA = s * thin * strength * fade.x * fade.y;
	}
}
