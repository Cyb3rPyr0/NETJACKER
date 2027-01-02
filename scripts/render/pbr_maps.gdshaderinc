// Real normal, roughness and metal maps. Off keeps the flat look. Lamps and screens skip this.
global uniform bool pbr_look;
global uniform float pbr_amount;
global uniform sampler2D pbr_metal_n : filter_linear_mipmap, repeat_enable;
global uniform sampler2D pbr_metal_orm : filter_linear_mipmap, repeat_enable;
global uniform sampler2D pbr_paint_n : filter_linear_mipmap, repeat_enable;
global uniform sampler2D pbr_paint_orm : filter_linear_mipmap, repeat_enable;
global uniform sampler2D pbr_wood_n : filter_linear_mipmap, repeat_enable;
global uniform sampler2D pbr_wood_orm : filter_linear_mipmap, repeat_enable;

vec4 pbr_tri(sampler2D map, vec3 p, vec3 n, float scale) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec4 x = texture(map, p.zy * scale);
	vec4 y = texture(map, p.xz * scale);
	vec4 z = texture(map, p.xy * scale);
	return x * w.x + y * w.y + z * w.z;
}

vec3 pbr_tri_n(sampler2D map, vec3 p, vec3 n, float scale) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	vec3 tx = texture(map, p.zy * scale).xyz * 2.0 - 1.0;
	vec3 ty = texture(map, p.xz * scale).xyz * 2.0 - 1.0;
	vec3 tz = texture(map, p.xy * scale).xyz * 2.0 - 1.0;
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}

float pbr_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float pbr_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(pbr_hash(i), pbr_hash(i + vec2(1, 0)), f.x), mix(pbr_hash(i + vec2(0, 1)), pbr_hash(i + vec2(1, 1)), f.x), f.y);
}

// family: 0 metal, 1 paint, 2 wood. mapped is zero when PBR stays off.
void pbr_finish(vec3 world, vec3 wn, float edge_raw, bool skip, int family, bool floor_grime, inout vec3 albedo, out float roughness, out float metallic, out float specular, out vec3 mapped) {
	mapped = vec3(0.0);
	roughness = 1.0;
	metallic = 0.0;
	specular = 0.0;
	if (!pbr_look || skip || pbr_amount <= 0.0) {
		return;
	}
	vec3 was_albedo = albedo;
	float scale = family == 2 ? 1.6 : 2.4;
	vec3 orm;
	if (family == 2) {
		mapped = pbr_tri_n(pbr_wood_n, world, wn, scale);
		orm = pbr_tri(pbr_wood_orm, world, wn, scale).rgb;
	} else if (family == 1) {
		mapped = pbr_tri_n(pbr_paint_n, world, wn, scale);
		orm = pbr_tri(pbr_paint_orm, world, wn, scale).rgb;
	} else {
		mapped = pbr_tri_n(pbr_metal_n, world, wn, scale);
		orm = pbr_tri(pbr_metal_orm, world, wn, scale).rgb;
	}
	float edge = smoothstep(0.012, 0.09, edge_raw);
	float recess = smoothstep(0.02, 0.14, edge_raw) * (1.0 - orm.r);
	float scratch = smoothstep(0.52, 0.72, orm.g);
	// Light stylized wear: brighter scratched edges, dirt held in recesses.
	albedo = mix(albedo, min(albedo * 1.12 + vec3(0.025), vec3(1.0)), edge * scratch * 0.32);
	albedo *= 1.0 - recess * 0.12 - (1.0 - orm.r) * 0.05;
	if (floor_grime) {
		float g = pbr_noise(world.xz * 0.55) * 0.65 + pbr_noise(world.xz * 2.4) * 0.35;
		float seam = 1.0 - smoothstep(0.0, 0.08, min(fract(world.x * 0.5), fract(world.z * 0.5)));
		albedo *= 1.0 - g * 0.07 - seam * 0.04;
		orm.g = clamp(orm.g + g * 0.08, 0.0, 1.0);
	}
	roughness = clamp(orm.g + edge * 0.06 + recess * 0.08, 0.22, 0.95);
	metallic = orm.b;
	specular = family == 0 ? 0.42 : 0.28;
	albedo = mix(was_albedo, albedo, pbr_amount);
	roughness = mix(1.0, roughness, pbr_amount);
	metallic = mix(0.0, metallic, pbr_amount);
	specular = mix(0.0, specular, pbr_amount);
	mapped = normalize(mix(wn, mapped, pbr_amount));
}
