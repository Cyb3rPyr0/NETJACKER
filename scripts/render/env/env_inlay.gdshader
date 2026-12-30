shader_type spatial;
// Floor markings in the special rooms. Lit like env_tiles.gdshader.
render_mode cull_disabled;

uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float self_light = 0.6;

void fragment() {
	vec4 c = texture(art, UV);
	ALBEDO = c.rgb * 0.95;
	EMISSION = c.rgb * 0.95 * self_light;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
