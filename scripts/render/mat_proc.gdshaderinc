// Reusable procedural surface detail. Cheap value noise, world-space where the
// mesh is static, object-space on moving models. No extra textures.
// Helpers never name NORMAL, ROUGHNESS or METALLIC: those exist only in fragment().

float mp_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float mp_hash3(vec3 p) {
	return mp_hash(p.xy + vec2(p.z * 19.19, p.z * 7.13));
}

float mp_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mp_hash(i), mp_hash(i + vec2(1.0, 0.0)), f.x), mix(mp_hash(i + vec2(0.0, 1.0)), mp_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float mp_fbm(vec2 p) {
	return mp_noise(p) * 0.62 + mp_noise(p * 2.17 + 5.1) * 0.38;
}

// Project onto the dominant axis so walls and floors both get a stable UV.
vec2 mp_face(vec3 world, vec3 n) {
	vec3 a = abs(n);
	if (a.y >= a.x && a.y >= a.z) {
		return world.xz;
	}
	if (a.x >= a.z) {
		return world.zy;
	}
	return world.xy;
}

// Same cell always gets the same offset. Size is metres, typically one tile.
float mp_tile(vec2 xz, float size) {
	return mp_hash(floor(xz / max(size, 0.001)));
}

float mp_seam(vec2 xz, float size, float width) {
	vec2 f = fract(xz / max(size, 0.001));
	vec2 e = min(f, 1.0 - f) * size;
	return 1.0 - smoothstep(0.0, width, min(e.x, e.y));
}

// Screen-space bump from a height field. Weak on purpose so ink lines stay hard.
vec3 mp_bump(vec3 normal, float height, float amount) {
	if (amount <= 0.0) {
		return normal;
	}
	return normalize(normal + vec3(-dFdx(height), -dFdy(height), 0.0) * amount);
}

void mp_tint(inout vec3 albedo, inout vec3 emission, vec3 was) {
	vec3 scale = albedo / max(was, vec3(0.001));
	emission *= clamp(scale, vec3(0.7), vec3(1.25));
}

// Floors: per-tile tone, grout seams, sparse grime. Not a full noise wash.
void mp_floor(vec3 world, vec3 n, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (skip) {
		return;
	}
	vec3 was = albedo;
	vec2 uv = world.xz;
	float tile = mp_tile(uv, 2.0);
	float plate = mp_tile(uv + vec2(0.37, 1.9), 1.0);
	albedo *= 0.90 + tile * 0.14 + (plate - 0.5) * 0.04;
	float seam = mp_seam(uv, 2.0, 0.05);
	albedo *= 1.0 - seam * 0.22;
	float dirt = mp_fbm(uv * 0.28 + vec2(tile * 3.1, plate));
	float blot = smoothstep(0.58, 0.78, dirt);
	albedo *= 1.0 - blot * 0.13;
	float grit = mp_noise(uv * 3.4 + tile * 8.0);
	albedo *= 1.0 - smoothstep(0.72, 0.92, grit) * 0.05;
	float edge_wear = mp_seam(uv, 2.0, 0.12) * (0.4 + tile * 0.6);
	albedo = mix(albedo, min(albedo * 1.08 + vec3(0.012), vec3(1.0)), edge_wear * 0.18);
	mp_tint(albedo, emission, was);
	normal = mp_bump(normal, seam * 0.55 + blot * 0.2 + grit * 0.08, 0.55);
	roughness = mix(roughness, clamp(0.78 + blot * 0.08 - edge_wear * 0.06, 0.45, 0.95), 0.55);
	metallic = mix(metallic, 0.12 + tile * 0.08, 0.35);
}

// Large walls: panel seams, dirt at the foot, sparse scuffs. Keep the faces quiet.
void mp_wall(vec3 world, vec3 n, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (skip) {
		return;
	}
	vec3 was = albedo;
	vec2 uv = mp_face(world, n);
	float panel = mp_hash(floor(vec2(uv.x / 2.0, world.y / 2.4)));
	albedo *= 0.93 + panel * 0.11;
	float seam = mp_seam(vec2(uv.x, world.y), 2.0, 0.045);
	float rise = mp_seam(vec2(world.y, uv.x), 2.4, 0.055);
	albedo *= 1.0 - max(seam, rise) * 0.16;
	float foot = 1.0 - smoothstep(0.0, 0.55, world.y + (mp_noise(uv * 1.4) - 0.5) * 0.12);
	albedo *= 1.0 - foot * 0.14;
	float scuff = mp_noise(uv * vec2(1.6, 4.2) + panel * 6.0);
	albedo *= 1.0 - smoothstep(0.78, 0.94, scuff) * 0.06;
	mp_tint(albedo, emission, was);
	normal = mp_bump(normal, max(seam, rise) * 0.5 + foot * 0.15, 0.4);
	roughness = mix(roughness, clamp(0.74 + foot * 0.08, 0.4, 0.95), 0.45);
	metallic = mix(metallic, 0.18, 0.3);
}

// Pick floor or wall from the world normal. Used when one shader draws both.
void mp_room(vec3 world, vec3 n, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (abs(n.y) > 0.55) {
		mp_floor(world, n, skip, albedo, emission, normal, roughness, metallic);
	} else {
		mp_wall(world, n, skip, albedo, emission, normal, roughness, metallic);
	}
}

// Static metal props: edge wear from the geometric edge, light grime near the floor.
void mp_metal(vec3 world, vec3 n, float edge_raw, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (skip) {
		return;
	}
	vec3 was = albedo;
	vec2 uv = mp_face(world, n);
	float blot = smoothstep(0.62, 0.82, mp_fbm(uv * 0.7));
	albedo *= 1.0 - blot * 0.07;
	float edge = smoothstep(0.01, 0.08, edge_raw);
	albedo = mix(albedo, min(albedo * 1.1 + vec3(0.02), vec3(1.0)), edge * 0.22);
	float foot = 1.0 - smoothstep(0.0, 0.28, world.y);
	albedo *= 1.0 - foot * 0.08;
	mp_tint(albedo, emission, was);
	normal = mp_bump(normal, edge * 0.35 + blot * 0.12, 0.35);
	roughness = mix(roughness, clamp(0.52 + blot * 0.12 + foot * 0.08 - edge * 0.08, 0.28, 0.9), 0.5);
	metallic = mix(metallic, 0.42, 0.4);
}

// Robots and weapons: object-space so the detail sticks while they move.
// Plate-to-plate tone only. Almost no grain.
void mp_plate(vec3 local, vec3 n, float edge_raw, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (skip) {
		return;
	}
	vec3 was = albedo;
	float plate = mp_hash3(floor(local * 6.0 + 0.5));
	albedo *= 0.97 + plate * 0.05;
	float edge = smoothstep(0.012, 0.09, edge_raw);
	albedo = mix(albedo, min(albedo * 1.08 + vec3(0.015), vec3(1.0)), edge * 0.2);
	float scuff = mp_noise(mp_face(local, n) * 5.5 + plate);
	albedo *= 1.0 - smoothstep(0.82, 0.96, scuff) * 0.04;
	mp_tint(albedo, emission, was);
	normal = mp_bump(normal, edge * 0.25, 0.25);
	roughness = mix(roughness, clamp(0.46 + plate * 0.08 - edge * 0.06, 0.25, 0.8), 0.45);
	metallic = mix(metallic, 0.55, 0.35);
}
