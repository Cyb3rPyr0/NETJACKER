// Openings cut in any floor for the pedestal hatches. Each is centre x, centre z, half width.
// A new floor shader includes this and discards where in_hatch() is true.
global uniform vec4 hatch_a;
global uniform vec4 hatch_b;
global uniform vec4 hatch_c;
global uniform vec4 hatch_d;
global uniform vec4 hatch_e;
global uniform vec4 hatch_f;

bool hatch_holds(vec4 h, vec3 p) {
	vec2 d = abs(p.xz - h.xy);
	return h.z > 0.0 && max(d.x, d.y) < h.z;
}

bool in_hatch(vec3 p) {
	if (p.y >= 0.2) {
		return false;
	}
	return hatch_holds(hatch_a, p) || hatch_holds(hatch_b, p) || hatch_holds(hatch_c, p) || hatch_holds(hatch_d, p) || hatch_holds(hatch_e, p) || hatch_holds(hatch_f, p);
}
