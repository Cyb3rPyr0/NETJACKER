#include "res://scripts/render/env/env_lamps.gdshaderinc"

// The mood of the room's light, set by env_lights.gd. Scales the light baked into walls, floors and props.
// room_light: tint in rgb, how far the light falls off toward the walls in a.
// room_box: centre x, centre z, half width, half depth.
global uniform vec4 room_light;
global uniform vec4 room_box;

vec3 mood(vec3 p) {
	vec2 d = abs(p.xz - room_box.xy) / max(room_box.zw, vec2(1.0));
	float edge = smoothstep(0.35, 1.25, length(d));
	return room_light.rgb * (1.0 - room_light.a * edge);
}
