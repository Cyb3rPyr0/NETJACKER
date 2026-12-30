shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Soft rays fanning out behind a dropped pickup. The quad looks camera-facing but is cast
// onto the floor along the view rays, so the pickup covers it and the floor never cuts it.
// The node's y scale is its height above the floor plane.

uniform vec3 colour : source_color = vec3(1.0, 0.7, 0.3);
uniform float size = 1.6;
uniform float power = 1.0;

varying float shift;
varying vec3 spot;
varying vec3 middle;
varying float half_size;

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec2 corner = (UV - 0.5) * size * length(MODEL_MATRIX[0].xyz);
	vec3 at = centre + INV_VIEW_MATRIX[0].xyz * corner.x - INV_VIEW_MATRIX[1].xyz * corner.y;
	bool flat_view = PROJECTION_MATRIX[3].w > 0.5;
	vec3 ray = flat_view ? -INV_VIEW_MATRIX[2].xyz : normalize(at - CAMERA_POSITION_WORLD);
	float floor_y = centre.y - length(MODEL_MATRIX[1].xyz);
	float along = (floor_y - at.y) / min(ray.y, -0.2);
	VERTEX = at + ray * along;
	spot = VERTEX;
	middle = centre;
	half_size = size * length(MODEL_MATRIX[0].xyz) * 0.5;
	// The node's own turn offsets each glow, so neighbours differ.
	shift = atan(MODEL_MATRIX[0].z, MODEL_MATRIX[0].x);
}

// One fan of soft shafts. `count` must be whole so the fan has no seam.
float shafts(float a, float count, float r, float t) {
	float u = a / TAU * count;
	float id = mod(floor(u), count);
	float h = fract(sin(id * 12.9898 + count * 4.1) * 43758.5453);
	float h2 = fract(sin(id * 78.233 + count) * 12345.678);
	float across = abs(fract(u) - 0.5) * 2.0;
	float wide = mix(0.5, 0.8, h2);
	float body = 1.0 - smoothstep(wide * 0.3, wide, across);
	float reach = mix(0.9, 1.0, h) * (0.88 + 0.12 * sin(t * (0.8 + h2) + h * 20.0));
	float len = 1.0 - smoothstep(reach * 0.35, reach, r);
	return body * len * mix(0.8, 1.0, h2);
}

void fragment() {
	// Worked out per pixel, since UVs stretched over the floor would pull the middle off.
	vec3 back = INV_VIEW_MATRIX[2].xyz;
	vec3 ray = PROJECTION_MATRIX[3].w > 0.5 ? -back : normalize(spot - CAMERA_POSITION_WORLD);
	vec3 on_plane = spot + ray * (dot(middle - spot, back) / dot(ray, back)) - middle;
	vec2 p = vec2(dot(on_plane, INV_VIEW_MATRIX[0].xyz), -dot(on_plane, INV_VIEW_MATRIX[1].xyz)) / half_size;
	float r = length(p);
	float a = atan(p.y, p.x) + PI + shift;
	float t = TIME + shift * 7.0;
	float rays = shafts(a + t * 0.12, 8.0, r, t) * 0.85 + shafts(a - t * 0.08 + 1.0, 12.0, r * 1.2, t * 1.3) * 0.35;
	float halo = pow(clamp(1.0 - r * 1.3, 0.0, 1.0), 1.5);
	float breathe = 0.9 + 0.1 * sin(t * 1.8);
	float g = (halo * 0.6 + rays * 0.75) * breathe * power * (1.0 - smoothstep(0.85, 1.0, r));
	vec3 c = mix(colour, vec3(1.0), clamp(halo * 0.3, 0.0, 1.0)) * g;
	// A little body keeps the glow visible on pale floors.
	ALBEDO = c * 0.95;
	ALPHA = clamp(g * 0.65, 0.0, 1.0);
}
