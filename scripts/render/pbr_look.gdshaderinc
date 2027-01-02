// Optional PBR finish. Off leaves the current drawn look alone.
// No plate grid and no silhouette parallax: the stylized models stay as they are.
// Fragment outputs are passed in, because a helper cannot name ALBEDO itself.
global uniform bool pbr_look;
global uniform float pbr_amount;

uniform sampler2D pbr_colour : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D pbr_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D pbr_orm : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform sampler2D pbr_height : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform bool pbr_maps = false;

vec3 pbr_tri(sampler2D tex, vec3 p, vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 sx = texture(tex, p.zy * 0.55).rgb;
	vec3 sy = texture(tex, p.xz * 0.55).rgb;
	vec3 sz = texture(tex, p.xy * 0.55).rgb;
	return sx * w.x + sy * w.y + sz * w.z;
}

vec3 pbr_bump(vec3 p, vec3 n) {
	if (!pbr_look || !pbr_maps || pbr_amount <= 0.0) {
		return n;
	}
	vec3 mapped = pbr_tri(pbr_normal, p, n) * 2.0 - 1.0;
	vec3 bumped = normalize(n + mapped * 0.35);
	return normalize(mix(n, bumped, pbr_amount));
}

void pbr_finish(vec3 base, bool lit_part, bool metal, bool keep_room, vec3 p, vec3 n, inout vec3 albedo, inout vec3 emission, inout float metallic, inout float rough, inout float spec) {
	if (!pbr_look || pbr_amount <= 0.0) {
		return;
	}
	vec3 was_albedo = albedo;
	vec3 was_emission = emission;
	float was_metallic = metallic;
	float was_rough = rough;
	float was_spec = spec;
	if (pbr_maps) {
		base *= pbr_tri(pbr_colour, p, n);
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
	if (pbr_maps) {
		vec3 orm = pbr_tri(pbr_orm, p, n);
		float h = pbr_tri(pbr_height, p, n).r;
		rough = clamp(orm.g + (h - 0.5) * 0.06, 0.05, 1.0);
		if (!lit_part) {
			metallic = orm.b;
		}
	}
	albedo = mix(was_albedo, albedo, pbr_amount);
	emission = mix(was_emission, emission, pbr_amount);
	metallic = mix(was_metallic, metallic, pbr_amount);
	rough = mix(was_rough, rough, pbr_amount);
	spec = mix(was_spec, spec, pbr_amount);
}
