shader_type canvas_item;
// Dark cyberpunk floor: faint cyan grid every `cell` px, vignette toward the room edges and a slow pulse.

uniform vec2 room_size = vec2(1152.0, 704.0);
uniform vec4 line_color : source_color = vec4(0.85, 0.25, 0.75, 1.0);
uniform float cell = 64.0;
uniform float line_width = 1.5;
uniform float line_strength = 0.1;
uniform float pulse_speed = 0.25;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 p = local_pos;
	vec2 to_line = abs(fract(p / cell + 0.5) - 0.5) * cell;
	float d = min(to_line.x, to_line.y);
	float line = 1.0 - smoothstep(line_width * 0.5, line_width * 0.5 + 1.0, d);

	vec2 c = (p - room_size * 0.5) / (room_size * 0.5);
	float vignette = clamp(1.0 - dot(c, c) * 0.32, 0.5, 1.0);

	float wave = sin(TIME * pulse_speed * 6.2831 - length(p - room_size * 0.5) * 0.008);
	float pulse = 0.8 + 0.2 * wave;

	vec4 tex = texture(TEXTURE, local_pos / 128.0);
	vec3 col = mix(COLOR.rgb, tex.rgb, 0.82) * vignette;
	col += line_color.rgb * line * line_strength * 0.35 * vignette * pulse;
	COLOR = vec4(col, COLOR.a);
}
