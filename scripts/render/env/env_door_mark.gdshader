shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The lit outline that marks a plain doorway. Vertex red is how lit a face is, green marks the
// arrow on the floor, which pulses while the door is open and goes out when it is shut.

uniform vec4 glow : source_color = vec4(1.0);
uniform float open = 1.0;

void fragment() {
	vec3 ink = vec3(0.03, 0.03, 0.045);
	float lit = COLOR.r * mix(0.4, 1.0, open);
	if (COLOR.g > 0.5) {
		lit *= open * (0.75 + 0.25 * sin(TIME * 4.0 - UV.x * 3.0));
	}
	ALBEDO = mix(ink, glow.rgb, lit);
}
