shader_type canvas_item;
render_mode unshaded;
// Dissolves the room silhouette into the black void. Pixels away from the edge stay untouched.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 view_size = vec2(1280.0, 720.0);
uniform int wall_count = 0;
uniform vec2 wall_base[64];
uniform vec2 wall_top[64];
uniform int door_count = 0;
uniform vec3 doors[8];
uniform float fade_px = 16.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float seg_dist(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	return length(p - (a + ab * t));
}

void fragment() {
	vec2 pixel = FRAGCOORD.xy;
	vec4 src = texture(screen_tex, SCREEN_UV);
	float edge = 10000.0;
	for (int i = 0; i < 32; i++) {
		if (i >= wall_count) {
			break;
		}
		vec2 a0 = wall_base[i * 2];
		vec2 b0 = wall_base[i * 2 + 1];
		vec2 a1 = wall_top[i * 2];
		vec2 b1 = wall_top[i * 2 + 1];
		edge = min(edge, seg_dist(pixel, a0, b0));
		edge = min(edge, seg_dist(pixel, a1, b1));
		edge = min(edge, seg_dist(pixel, a0, a1));
		edge = min(edge, seg_dist(pixel, b0, b1));
	}
	float door_keep = 1.0;
	for (int d = 0; d < 8; d++) {
		if (d >= door_count) {
			break;
		}
		float reach = max(doors[d].z, 1.0);
		door_keep *= smoothstep(reach * 0.55, reach, length(pixel - doors[d].xy));
	}
	float band = 1.0 - clamp(edge / max(fade_px, 1.0), 0.0, 1.0);
	band *= door_keep;
	if (band <= 0.001) {
		COLOR = src;
	} else {
		vec2 cell = floor(pixel / 2.0);
		float n = hash(cell + vec2(floor(TIME * 12.0), 0.0));
		float scan = step(0.5, fract(pixel.y * 0.5));
		float bite = smoothstep(0.0, 1.0, band);
		float cut = step(n, bite);
		float line = (1.0 - scan) * bite * 0.35;
		vec3 faded = mix(src.rgb, vec3(0.0), clamp(max(cut, line) * bite, 0.0, 1.0));
		COLOR = vec4(faded, src.a);
	}
}
