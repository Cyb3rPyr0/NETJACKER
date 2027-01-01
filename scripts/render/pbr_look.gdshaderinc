// Optional PBR finish. Off leaves the current drawn look alone.
// No plate grid and no silhouette parallax: the stylized models stay as they are.
// Fragment outputs are passed in, because a helper cannot name ALBEDO itself.
global uniform bool pbr_look;

void pbr_finish(vec3 base, bool lit_part, bool metal, bool keep_room, inout vec3 albedo, inout vec3 emission, inout float metallic, inout float rough, inout float spec) {
	if (!pbr_look) {
		return;
	}
	albedo = base;
	if (lit_part) {
		emission = base * 1.15;
		metallic = 0.06;
		rough = 0.24;
		spec = 0.35;
	} else {
		// Room lamps are baked for the drawn look, so PBR keeps a fill or the room goes black.
		emission = base * (keep_room ? 0.62 : 0.5);
		metallic = metal ? 0.72 : 0.08;
		rough = metal ? 0.48 : 0.58;
		spec = metal ? 0.42 : 0.28;
	}
}
