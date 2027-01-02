shader_type spatial;
render_mode specular_schlick_ggx;
// Modelled walls, borders and doors of the later floors. The vertex colour picks a kit palette colour.
// Slot 28 is the room's lamp, 29 is ink.

uniform vec4 palette[28] : source_color;
uniform float self_light = 0.6;
uniform vec3 cut = vec3(0.0, 0.0, -1.0);
uniform float ceiling = 100.0;
uniform vec4 lamp : source_color = vec4(0.984, 0.635, 0.11, 1.0);
// Glow slot that chases along the wall, or -1.
uniform int chase = -1;
uniform float wear = 0.1;
// Slot showing a train rushing past behind glass, or -1.
uniform int rush = -1;
// What shows through that slot: 0 a passing train, 1 deep space, 2 a neon city in the rain, 3 falling data.
uniform int view = 0;

const vec3 KEY = vec3(-0.449, 0.639, 0.619);
varying flat int slot;
varying float bevel;
varying vec3 world_at;
varying vec3 local_at;

void vertex() {
	slot = int(round(COLOR.r * 255.0 / 8.0));
	bevel = COLOR.g;
	local_at = VERTEX;
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

#include "res://scripts/render/env/env_mood.gdshaderinc"
#include "res://scripts/render/pbr_maps.gdshaderinc"
#include "res://scripts/render/mat_proc.gdshaderinc"

void fragment() {
	if (world_at.y > ceiling) {
		discard;
	}
	if (slot == 29) {
		ALBEDO = vec3(0.006);
		EMISSION = vec3(0.004);
	} else if (slot == rush && view == 1) {
		// Stars drift past, and now and then a banded planet.
		vec2 p = vec2(world_at.x + world_at.z + TIME * 0.08, world_at.y);
		float neb = noise(p * vec2(0.35, 0.8)) * noise(p * 1.3 + 4.0);
		vec3 c = vec3(0.02, 0.03, 0.08) + vec3(0.25, 0.1, 0.3) * smoothstep(0.2, 0.6, neb);
		for (int i = 0; i < 2; i++) {
			float k = i == 0 ? 7.0 : 13.0;
			vec2 q = p * k + float(i) * 17.0;
			vec2 id = floor(q);
			float h = hash(id);
			vec2 o = vec2(hash(id + 3.1), hash(id + 7.7)) * 0.6 + 0.2;
			float s = 1.0 - smoothstep(0.05, 0.22, length(fract(q) - o));
			float tw = 0.7 + 0.3 * sin(TIME * 2.0 + h * 90.0);
			c += mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.85, 0.7), hash(id + 1.3)) * s * step(0.7, h) * tw;
		}
		vec2 cell = vec2(mod(p.x, 11.0) - 5.5, p.y - 0.5);
		float d = length(cell) / 1.3;
		if (d < 1.0) {
			float bands = noise(vec2(cell.x * 0.8 + TIME * 0.05, cell.y * 5.0));
			vec3 pl = mix(vec3(0.55, 0.3, 0.16), vec3(0.8, 0.62, 0.42), bands);
			float lit = smoothstep(-0.6, 0.8, dot(cell / 1.3, vec2(-0.7, 0.7)));
			c = pl * (0.08 + 0.8 * lit);
		}
		c += vec3(0.2, 0.4, 0.7) * (1.0 - smoothstep(0.0, 0.12, abs(d - 1.0))) * 0.6;
		ALBEDO = c * 0.3;
		EMISSION = c;
	} else if (slot == rush && view == 2) {
		vec2 p = vec2(world_at.x + world_at.z, world_at.y);
		float up = clamp((p.y - 0.6) / 1.4, 0.0, 1.0);
		vec3 c = mix(vec3(0.85, 0.2, 0.55), vec3(0.1, 0.08, 0.32), smoothstep(0.0, 0.95, up));
		for (int i = 0; i < 2; i++) {
			float k = i == 0 ? 3.2 : 1.9;
			float u = p.x * k + float(i) * 7.3;
			float id = floor(u);
			float h = hash(vec2(id, float(i)));
			float top = (i == 0 ? 1.25 : 0.95) + h * (i == 0 ? 0.6 : 0.65);
			if (p.y < top && fract(u) < 0.9) {
				c = i == 0 ? vec3(0.14, 0.08, 0.24) : vec3(0.04, 0.04, 0.1);
				vec2 q = vec2(fract(u) * (i == 0 ? 4.0 : 6.0), p.y * 14.0);
				vec2 w = floor(q) + id * 13.0;
				float on = step(0.5, hash(w)) * step(0.3, fract(q.x)) * step(0.35, fract(q.y));
				float pick = hash(vec2(id, 3.0 + float(i)));
				vec3 lit = pick < 0.4 ? vec3(0.2, 0.8, 1.0) : (pick < 0.7 ? vec3(1.0, 0.3, 0.7) : vec3(1.0, 0.7, 0.3));
				c += lit * on * (i == 0 ? 0.5 : 1.0);
				if (i == 1 && h > 0.55 && abs(fract(u) - 0.2) < 0.06 && p.y > top - 0.5 && p.y < top - 0.1) {
					c = lit * (0.8 + 0.2 * sin(TIME * 3.0 + id));
				}
			}
		}
		// Traffic drifting between the towers.
		for (int i = 0; i < 2; i++) {
			float lane_y = 1.45 + float(i) * 0.25;
			float u = fract((p.x + TIME * (i == 0 ? 0.9 : -0.7)) / 3.7 + float(i) * 0.4);
			float car = (1.0 - smoothstep(0.0, 0.03, abs(u - 0.5))) * (1.0 - smoothstep(0.0, 0.025, abs(p.y - lane_y)));
			c += (i == 0 ? vec3(1.0, 0.9, 0.7) : vec3(1.0, 0.25, 0.3)) * car;
		}
		vec2 r = vec2(p.x * 9.0 + p.y * 1.5, p.y * 1.5 + TIME * 4.0);
		float drop = step(0.8, hash(vec2(floor(r.x), 1.0))) * step(0.75, fract(r.y + hash(vec2(floor(r.x), 2.0)))) * step(0.7, fract(r.x));
		c += vec3(0.25, 0.3, 0.45) * drop;
		ALBEDO = c * 0.3;
		EMISSION = c;
	} else if (slot == rush && view == 3) {
		vec2 p = vec2(world_at.x + world_at.z, world_at.y);
		vec3 c = vec3(0.01, 0.02, 0.06) + vec3(0.05, 0.03, 0.14) * noise(p * 1.5 + TIME * 0.2);
		for (int i = 0; i < 2; i++) {
			float k = i == 0 ? 9.0 : 14.0;
			vec2 q = p * k + float(i) * 31.0;
			float col = floor(q.x);
			float h = hash(vec2(col, float(i)));
			float fall = fract(q.y / 18.0 + TIME * (0.25 + h * 0.5) + h * 7.0);
			vec2 id = floor(q);
			vec2 f = fract(q);
			float bit = step(0.35, hash(id + floor(TIME * 3.0 + h * 10.0))) * step(0.2, f.x) * step(f.x, 0.8) * step(0.15, f.y) * step(f.y, 0.8);
			vec3 hue = h < 0.65 ? vec3(0.15, 0.7, 1.0) : vec3(0.6, 0.35, 1.0);
			float tail = pow(1.0 - fall, 3.0);
			c += (hue * tail + vec3(0.6) * step(fall, 0.05)) * bit * (i == 0 ? 1.0 : 0.45);
		}
		ALBEDO = c * 0.3;
		EMISSION = c;
	} else if (slot == rush) {
		float u = world_at.x + world_at.z;
		float y = world_at.y;
		// A train passes every few seconds. Between trains the tunnel lights blink by.
		float run = mod(TIME * 16.0 + u, 160.0);
		vec3 c = vec3(0.02, 0.025, 0.04);
		vec3 e = vec3(0.0);
		if (run < 70.0) {
			float car = fract(run / 14.0);
			c = vec3(0.32, 0.34, 0.38);
			if (y > 0.75 && y < 0.95) c = vec3(0.6, 0.2, 0.05);
			if (y > 1.15 && y < 1.6 && car > 0.08 && car < 0.92 && fract(run / 2.0) < 0.8) {
				c = vec3(1.0, 0.8, 0.5);
				e = c * 0.6;
			}
			if (car < 0.04) c = vec3(0.03);
		} else if (abs(y - 1.5) < 0.06 && fract(run / 10.0) < 0.15) {
			c = vec3(0.2, 0.7, 1.0);
			e = c;
		}
		c += vec3(0.04) * step(0.8, fract(u * 0.7 + y * 0.5));
		ALBEDO = c;
		EMISSION = c * 0.5 + e;
	} else if (slot == 28 || (slot >= 12 && slot <= 16)) {
		vec3 tone = slot == 28 ? lamp.rgb : palette[slot].rgb;
		float k = 0.9;
		if (slot == 16) {
			tone *= 0.85 + 0.15 * step(0.5, fract(local_at.y * 30.0));
		}
		if (slot == chase) {
			float w = fract((world_at.x + world_at.z) * 0.25 + world_at.y * 0.3 - TIME * 0.6);
			k = 0.45 + 0.75 * smoothstep(0.0, 0.15, w) * (1.0 - smoothstep(0.4, 0.7, w));
			tone *= 0.7 + 0.3 * k;
		}
		ALBEDO = tone;
		EMISSION = tone * k * lamp_flicker;
	} else {
		vec3 tone = palette[slot].rgb;
		float lit = dot(normalize(NORMAL), normalize(KEY)) * 0.5 + 0.5;
		float shade = lit > 0.95 ? 1.08 : (lit > 0.77 ? 0.95 : (lit > 0.45 ? 0.72 : 0.52));
		if (slot == 17) {
			tone *= 1.0 + step(0.7, fract((local_at.x + local_at.z) * 2.0 + local_at.y * 1.2)) * 0.25;
		}
		vec2 w = world_at.xz + vec2(world_at.y * 1.3, world_at.y * 0.7);
		float n = noise(w * 5.0) * 0.65 + noise(w * 17.0) * 0.35;
		tone *= 1.0 - wear * 0.6 + wear * n;
		tone *= mix(0.8, 1.0, smoothstep(0.0, 0.5, world_at.y + (n - 0.5) * 0.2));
		vec3 c = tone * shade * (1.0 + bevel * 0.15);
		ALBEDO = c;
		EMISSION = c * self_light * mood(world_at);
	}
	EMISSION = lamp_lit(EMISSION, ALBEDO, lamps((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, mat3(INV_VIEW_MATRIX) * NORMAL));
	vec3 pbr_n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL);
	mp_room(world_at, pbr_n, slot == 28 || slot == 29 || slot == rush || (slot >= 12 && slot <= 16), ALBEDO, EMISSION, NORMAL, ROUGHNESS, METALLIC);
	vec3 pbr_mapped;
	pbr_finish((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, pbr_n, length(fwidth(pbr_n)), slot == 28 || slot == 29 || slot == rush || (slot >= 12 && slot <= 16), 0, false, ALBEDO, ROUGHNESS, METALLIC, SPECULAR, pbr_mapped);
	if (dot(pbr_mapped, pbr_mapped) > 0.0) {
		NORMAL = normalize(mat3(VIEW_MATRIX) * pbr_mapped);
	}
}
