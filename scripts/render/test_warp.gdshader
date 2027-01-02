shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Ground shockwave that bends the view a little. Offset stays small.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float age = 0.0;
uniform float warp = 0.009;
uniform float seed = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float front = mix(0.18, 0.94, 1.0 - pow(1.0 - age, 3.0));
	float band = 1.0 - smoothstep(0.0, 0.16, abs(r - front));
	band *= 1.0 - age;
	if (band < 0.04) {
		discard;
	}
	vec2 dir = r > 0.001 ? p / r : vec2(0.0);
	// Screen-space offset, never more than a small warp.
	vec2 push = dir * warp * band;
	vec2 uv = clamp(SCREEN_UV + push, vec2(0.002), vec2(0.998));
	vec3 seen = texture(screen, uv).rgb;
	ALBEDO = seen;
	ALPHA = clamp(band * 0.85, 0.0, 0.85);
}
