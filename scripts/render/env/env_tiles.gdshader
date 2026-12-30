shader_type spatial;
// Clinic and Server vault floor tiles from a 4x4 atlas. Lit like env_panel.gdshader.
// Vertex red scales brightness, green marks a lamp.

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float self_light = 0.6;
uniform float gain = 1.0;
uniform vec4 lamp : source_color = vec4(0.2, 0.84, 1.0, 1.0);

const vec3 KEY = vec3(-0.449, 0.639, 0.619);

void fragment() {
	if (COLOR.g > 0.5) {
		ALBEDO = lamp.rgb;
		EMISSION = lamp.rgb;
	} else {
		float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
		float shade = lit > 0.95 ? 1.25 : (lit > 0.77 ? 1.0 : 0.75);
		vec3 tone = texture(atlas, UV).rgb * shade * gain * (COLOR.r * 2.0);
		ALBEDO = tone;
		EMISSION = tone * self_light;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
