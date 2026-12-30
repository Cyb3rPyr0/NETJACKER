// Openings cut in any floor for the item pedestals' hatches. Each is centre x, centre z, half width.
// A new floor shader includes this and discards where in_hatch() is true.
global uniform vec4 hatch_a;
global uniform vec4 hatch_b;

bool hatch_holds(vec4 h, vec3 p) {
	vec2 d = abs(p.xz - h.xy);
	return h.z > 0.0 && max(d.x, d.y) < h.z && p.y < 0.2;
}

bool in_hatch(vec3 p) {
	return hatch_holds(hatch_a, p) || hatch_holds(hatch_b, p);
}
