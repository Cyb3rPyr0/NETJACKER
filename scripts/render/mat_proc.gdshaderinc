// Reusable procedural surface detail at two scales.
// Macro marks are sized in metres so they still read at the gameplay camera.
// Micro grain is for close-ups and fades out when a pixel covers too much world.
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

vec2 mp_face(vec3 world, vec3 face_n) {
	vec3 a = abs(face_n);
	if (a.y >= a.x && a.y >= a.z) {
		return world.xz;
	}
	if (a.x >= a.z) {
		return world.zy;
	}
	return world.xy;
}

float mp_tile(vec2 xz, float size) {
	return mp_hash(floor(xz / max(size, 0.001)));
}

float mp_seam(vec2 xz, float size, float width) {
	vec2 f = fract(xz / max(size, 0.001));
	vec2 e = min(f, 1.0 - f) * size;
	return 1.0 - smoothstep(0.0, width, min(e.x, e.y));
}

// 1 when the camera is close enough for centimetre grain, 0 at gameplay distance.
float mp_close(vec2 uv) {
	float px = length(dFdx(uv)) + length(dFdy(uv));
	return 1.0 - smoothstep(0.012, 0.045, px);
}

// One hashed blot inside a cell. Radius is in cell units, so a 2 m tile keeps a stain about a third of a tile wide.
float mp_blot(vec2 uv, float cell, float radius) {
	vec2 id = floor(uv / cell);
	vec2 local = fract(uv / cell);
	vec2 blot_at = vec2(mp_hash(id + 1.7), mp_hash(id + 4.3)) * 0.56 + 0.22;
	float r = radius * (0.7 + mp_hash(id + 8.1) * 0.6);
	return (1.0 - smoothstep(r * 0.55, r, length(local - blot_at))) * step(0.38, mp_hash(id + 2.2));
}

// Sparse scrape across a cell. Width is in metres.
float mp_scrape(vec2 uv, float cell, float width) {
	vec2 id = floor(uv / cell);
	if (mp_hash(id + 6.4) < 0.55) {
		return 0.0;
	}
	vec2 local = fract(uv / cell);
	float along = mix(local.x, local.y, step(0.5, mp_hash(id + 1.1)));
	float line = abs(along - (0.25 + mp_hash(id + 3.8) * 0.5));
	return 1.0 - smoothstep(0.0, width / cell, line);
}

vec3 mp_bump(vec3 normal, float height, float amount) {
	if (amount <= 0.0) {
		return normal;
	}
	return normalize(normal + vec3(-dFdx(height), -dFdy(height), 0.0) * amount);
}

void mp_tint(inout vec3 albedo, inout vec3 emission, vec3 was) {
	vec3 tone_scale = albedo / max(was, vec3(0.001));
	emission *= clamp(tone_scale, vec3(0.65), vec3(1.3));
}

void mp_floor(vec3 world, vec3 surf_n, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (skip) {
		return;
	}
	vec3 was = albedo;
	vec2 uv = world.xz;
	float close = mp_close(uv);
	// Macro: tile tone, grout, stains and scrapes that occupy many pixels in play.
	float tile = mp_tile(uv, 2.0);
	albedo *= 0.80 + tile * 0.30;
	float seam = mp_seam(uv, 2.0, 0.11);
	albedo *= 1.0 - seam * 0.40;
	float scrape = mp_scrape(uv, 2.0, 0.09);
	albedo = mix(albedo, min(albedo * 1.18 + vec3(0.025), vec3(1.0)), scrape * 0.48);
	// Light worn patches, not dark circles.
	float wear_patch = mp_blot(uv, 2.0, 0.32);
	albedo = mix(albedo, min(albedo * 1.10 + vec3(0.012), vec3(1.0)), wear_patch * 0.22);
	float edge_wear = mp_seam(uv, 2.0, 0.20) * (0.45 + tile * 0.55);
	albedo = mix(albedo, min(albedo * 1.12 + vec3(0.018), vec3(1.0)), edge_wear * 0.28);
	// Micro: fine grit and hairline scratches, only when close.
	float grit = mp_noise(uv * 14.0 + tile * 9.0);
	float hair = mp_scrape(uv, 0.35, 0.012);
	albedo *= 1.0 - close * (smoothstep(0.62, 0.9, grit) * 0.07 + hair * 0.06);
	mp_tint(albedo, emission, was);
	normal = mp_bump(normal, seam * 0.7 + scrape * 0.2 + wear_patch * 0.12 + close * grit * 0.08, 0.7);
	roughness = mix(roughness, clamp(0.74 + wear_patch * 0.06 + close * grit * 0.06 - scrape * 0.08, 0.4, 0.95), 0.6);
	metallic = mix(metallic, 0.10 + tile * 0.12, 0.4);
}

void mp_wall(vec3 world, vec3 surf_n, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (skip) {
		return;
	}
	vec3 was = albedo;
	vec2 uv = mp_face(world, surf_n);
	float close = mp_close(uv);
	float wall_panel = mp_hash(floor(vec2(uv.x / 2.0, world.y / 2.4)));
	albedo *= 0.84 + wall_panel * 0.24;
	float foot = 1.0 - smoothstep(0.0, 0.85, world.y);
	albedo *= 1.0 - foot * 0.28;
	float streak = mp_scrape(vec2(uv.x, world.y), 2.0, 0.10) * (0.4 + foot);
	albedo *= 1.0 - streak * 0.22;
	float blot = mp_blot(vec2(uv.x, world.y), 2.0, 0.34);
	albedo *= 1.0 - blot * 0.18;
	float grit = mp_noise(uv * 12.0 + wall_panel * 5.0);
	albedo *= 1.0 - close * smoothstep(0.66, 0.92, grit) * 0.06;
	mp_tint(albedo, emission, was);
	normal = mp_bump(normal, foot * 0.2 + blot * 0.15, 0.5);
	roughness = mix(roughness, clamp(0.70 + foot * 0.12 + blot * 0.06, 0.38, 0.95), 0.5);
	metallic = mix(metallic, 0.16 + wall_panel * 0.08, 0.35);
}

void mp_room(vec3 world, vec3 surf_n, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (abs(surf_n.y) > 0.55) {
		mp_floor(world, surf_n, skip, albedo, emission, normal, roughness, metallic);
	} else {
		mp_wall(world, surf_n, skip, albedo, emission, normal, roughness, metallic);
	}
}

void mp_metal(vec3 world, vec3 surf_n, float edge_raw, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (skip) {
		return;
	}
	vec3 was = albedo;
	vec2 uv = mp_face(world, surf_n);
	float close = mp_close(uv);
	// Broad stains and scrapes stay readable at the gameplay camera.
	float blot = mp_blot(uv, 1.6, 0.42);
	float wide = mp_blot(uv + vec2(2.7, -1.4), 2.8, 0.36);
	albedo *= 1.0 - blot * 0.26 - wide * 0.16;
	float edge = smoothstep(0.01, 0.08, edge_raw);
	albedo = mix(albedo, min(albedo * 1.14 + vec3(0.025), vec3(1.0)), edge * 0.32);
	float foot = 1.0 - smoothstep(0.0, 0.35, world.y);
	albedo *= 1.0 - foot * 0.12;
	float scrape = mp_scrape(uv, 1.2, 0.08);
	albedo = mix(albedo, min(albedo * 1.1 + vec3(0.015), vec3(1.0)), scrape * 0.28);
	float grit = mp_noise(uv * 16.0);
	albedo *= 1.0 - close * smoothstep(0.7, 0.94, grit) * 0.06;
	mp_tint(albedo, emission, was);
	normal = mp_bump(normal, edge * 0.4 + blot * 0.18 + scrape * 0.12, 0.4);
	roughness = mix(roughness, clamp(0.48 + blot * 0.14 + foot * 0.1 - edge * 0.1, 0.26, 0.9), 0.55);
	metallic = mix(metallic, 0.46, 0.45);
}

void mp_plate(vec3 local, vec3 surf_n, float edge_raw, bool skip, inout vec3 albedo, inout vec3 emission, inout vec3 normal, inout float roughness, inout float metallic) {
	if (skip) {
		return;
	}
	vec3 was = albedo;
	vec2 uv = mp_face(local, surf_n);
	float close = mp_close(uv);
	// Panel tone and a stain sized to read on a body at the gameplay camera.
	float plate = mp_hash3(floor(local * 2.2 + 0.5));
	albedo *= 0.86 + plate * 0.22;
	float stain = mp_blot(uv, 0.75, 0.40);
	albedo *= 1.0 - stain * 0.18;
	float edge = smoothstep(0.012, 0.09, edge_raw);
	albedo = mix(albedo, min(albedo * 1.12 + vec3(0.02), vec3(1.0)), edge * 0.28);
	float scrape = mp_scrape(uv, 0.6, 0.05);
	albedo = mix(albedo, min(albedo * 1.08 + vec3(0.012), vec3(1.0)), scrape * 0.26);
	float grit = mp_noise(uv * 18.0 + plate);
	albedo *= 1.0 - close * smoothstep(0.72, 0.95, grit) * 0.05;
	mp_tint(albedo, emission, was);
	normal = mp_bump(normal, edge * 0.3 + scrape * 0.12, 0.3);
	roughness = mix(roughness, clamp(0.42 + plate * 0.1 - edge * 0.08, 0.24, 0.8), 0.5);
	metallic = mix(metallic, 0.58, 0.4);
}
