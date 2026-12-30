shader_type canvas_item;
render_mode blend_premul_alpha;
// The boss drawn over its intro backdrop.

#include "res://scripts/render/hud/boss_intro_wipe.gdshaderinc"

// How much of the body has appeared, in the manner of its style.
uniform float show = 1.0;
uniform float glitch = 0.0;
// 1 draws the body as a dark shape.
uniform float shade = 0.0;
uniform float flash = 0.0;
uniform float smear = 0.0;
// Rows below this are under water.
uniform float water = 2.0;
// Top and bottom of the body on screen.
uniform vec2 span = vec2(0.1, 0.9);

uniform sampler2D body : filter_linear, repeat_disable;

vec4 take(vec2 at) {
	return texture(body, at) * step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0);
}

void fragment() {
	vec2 uv = UV;
	float keep = 1.0;
	float edge = 0.0;
	float down = clamp((UV.y - span.x) / max(span.y - span.x, 0.01), 0.0, 1.0);
	if (glitch > 0.0) {
		float row = floor(UV.y * 40.0);
		float tick = floor(t * 24.0);
		float h = hash(vec2(row, tick));
		uv.x += (h - 0.5) * 0.25 * glitch * step(0.4, hash(vec2(row, tick + 7.0)));
	}
	if (show < 1.0) {
		float m = 0.0;
		if (style == 2) {
			m = hash(floor(UV * vec2(aspect, 1.0) * 24.0)) * 0.6 + (1.0 - down) * 0.4;
		} else if (style == 3) {
			m = down;
		} else if (style == 8) {
			vec2 q = (UV - focus) * vec2(aspect, 1.0);
			m = clamp(abs(dot(q, normalize(vec2(0.55, 1.0)))) / 0.5, 0.0, 1.0);
		} else {
			m = 1.0 - down;
		}
		float d = show * 1.1 - 0.05 - m;
		keep = step(0.0, d);
		edge = (1.0 - smoothstep(0.0, 0.08, d)) * step(0.0, d);
	}
	vec4 c = take(uv);
	if (glitch > 0.0) {
		vec4 o = take(uv + vec2(0.02 * glitch, 0.0));
		c = vec4(o.r, c.g, c.b, max(c.a, o.a));
		c.gb = max(c.gb, tint.gb * o.a * 0.5 * glitch);
	}
	if (smear > 0.0) {
		vec4 sum = c;
		for (int i = 1; i < 6; i++) {
			vec4 o = take(uv + vec2(float(i) * 0.025 * smear, 0.0)) * (0.5 - float(i) * 0.08);
			sum = sum + o * (1.0 - sum.a);
		}
		c = sum;
	}
	// A rim of the boss's colour, so dark metal stands off the backdrop.
	vec2 px = vec2(0.004 / aspect, 0.004);
	float rim = max(max(take(uv + vec2(px.x, 0.0)).a, take(uv - vec2(px.x, 0.0)).a), max(take(uv + vec2(0.0, px.y)).a, take(uv - vec2(0.0, px.y)).a));
	rim = max(rim - c.a, 0.0) * 0.8;
	c.rgb = mix(c.rgb, vec3(0.03, 0.02, 0.04) * c.a, shade);
	c.rgb = mix(c.rgb, vec3(c.a), flash);
	c += vec4(tint * rim, rim);
	if (style == 8) {
		// The silhouette waits for the stroke that lights it.
		c.rgb = mix(vec3(0.03, 0.02, 0.04) * c.a, c.rgb, keep);
		keep = 1.0;
	}
	c.rgb = mix(c.rgb, mix(tint, vec3(1.0), 0.5) * c.a, edge * 0.85);
	c *= keep;
	float line = water + 0.006 * sin(UV.x * 60.0 + t * 6.0);
	if (UV.y > line) {
		c = vec4(0.0);
	}
	vec2 w = wipe(UV);
	c.rgb = mix(c.rgb, mix(tint, vec3(1.0), 0.4) * c.a, w.y);
	COLOR = c * w.x;
}
