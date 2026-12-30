shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Small solid models for projectiles and thrown tools. UV.x takes the accent colour, UV.y glows.
// COLOR.a below 0.5 marks the ink outline.

uniform vec3 colour : source_color = vec3(1.0, 0.4, 0.2);
uniform float flash = 0.0;

varying vec3 tone;
varying vec2 how;
varying vec3 n;
varying float ink;

void vertex() {
	tone = COLOR.rgb;
	ink = 1.0 - COLOR.a;
	how = UV;
	n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	if (ink > 0.5) {
		ALBEDO = vec3(0.01, 0.01, 0.02);
	} else {
		vec3 base = how.x > 0.5 ? colour * tone : (OUTPUT_IS_SRGB ? tone : pow(tone, vec3(2.2)));
		float l = dot(normalize(n), normalize(vec3(-0.4, 0.85, 0.35)));
		float shade = l > 0.55 ? 1.1 : (l > -0.1 ? 0.8 : 0.52);
		vec3 c = base * mix(shade, 1.15, how.y);
		if (how.y > 0.5 && l > 0.8) c = mix(c, vec3(1.0), 0.35);
		ALBEDO = mix(c, vec3(1.0), flash);
	}
}
