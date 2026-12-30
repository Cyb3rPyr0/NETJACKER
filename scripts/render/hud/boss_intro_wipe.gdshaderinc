// Shared by the backdrop and the body of a boss intro, so both leave the screen together.
uniform int style = 0;
uniform float t = 0.0;
// 0 while the intro covers the screen, 1 once it has gone.
uniform float leave = 0.0;
uniform float aspect = 1.7778;
uniform vec2 focus = vec2(0.5, 0.5);
uniform vec3 tint : source_color = vec3(1.0, 0.5, 0.1);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 3.1) * 0.3 + noise(p * 4.3 + 7.7) * 0.15;
}

// When each pixel goes, from 0 to 1.
float wipe_at(vec2 uv) {
	vec2 q = (uv - focus) * vec2(aspect, 1.0);
	float r = length(q);
	float a = atan(q.y, q.x);
	float m = 0.0;
	if (style == 0) {
		// Burns up from the floor.
		m = (1.0 - uv.y) * 0.65 + fbm(uv * vec2(aspect, 1.0) * 6.0) * 0.35;
	} else if (style == 1) {
		// A shutter rolling up, slat by slat.
		float row = floor(uv.y * 12.0);
		m = (1.0 - row / 12.0) * 0.6 + (1.0 - fract(uv.y * 12.0)) * 0.4;
	} else if (style == 2) {
		// Blocks of data dropping out.
		vec2 cell = floor(uv * vec2(aspect, 1.0) * 14.0);
		m = hash(cell) * 0.7 + hash(vec2(cell.y, 3.0)) * 0.3;
	} else if (style == 3) {
		// A cross opening from the middle.
		vec2 c = abs((uv - 0.5) * vec2(aspect, 1.0));
		m = min(c.x, c.y) / 0.5 * 0.8 + max(c.x, c.y) * 0.2;
	} else if (style == 4) {
		// Drains away.
		m = uv.y * 0.88 + 0.06 + 0.05 * sin(uv.x * 18.0 + t * 8.0) + 0.01 * sin(uv.x * 47.0);
	} else if (style == 5) {
		// Streaks off to the right.
		float row = floor(uv.y * 18.0);
		m = uv.x * 0.7 + hash(vec2(row, 1.0)) * 0.3;
	} else if (style == 6) {
		// Swept away like a wheel.
		m = fract(a / 6.2831853 * 4.0 + 0.25) * 0.85 + clamp(r / 1.5, 0.0, 1.0) * 0.15;
	} else if (style == 7) {
		// An iris opening.
		float hex = r * cos(mod(a, 1.0472) - 0.5236);
		m = hex / (aspect * 0.85);
	} else {
		// Cut in two along a blade stroke.
		vec2 c = (uv - 0.5) * vec2(aspect, 1.0);
		m = abs(dot(c, normalize(vec2(0.55, 1.0)))) / 0.9;
	}
	return clamp(m, 0.0, 1.0);
}

// x: how much of the pixel is left. y: glow on the edge of the wipe.
vec2 wipe(vec2 uv) {
	if (leave <= 0.0) {
		return vec2(1.0, 0.0);
	}
	float d = wipe_at(uv) - (leave * 1.06 - 0.01);
	return vec2(step(0.0, d), 1.0 - smoothstep(0.0, 0.035, d));
}
