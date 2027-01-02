shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Opaque stylised solid for combat meshes: hard bands, a hot core, an energy edge, and a dark ink rim.

uniform vec3 body_color : source_color = vec3(0.12, 0.72, 0.86);
uniform vec3 core_color : source_color = vec3(0.92, 1.0, 1.0);
uniform vec3 ink_color : source_color = vec3(0.02, 0.02, 0.04);
uniform float age = 0.0;
uniform float fade = 1.0;
uniform float power = 1.0;
uniform float worn = 0.0;
uniform float flown = 1000.0;
uniform float half_len = 0.5;
uniform float cut = 0.0;
uniform float cut_axis = 1.0;
uniform float heat = 0.0;

varying float along;
varying vec3 model_at;

void vertex() {
	along = VERTEX.y;
	model_at = VERTEX;
}

void fragment() {
	// Hide the tail until the shot has travelled. Other meshes leave flown large.
	if (half_len - along > flown) {
		discard;
	}
	if (cut > 0.01) {
		// Rings, arcs, spheres and capsules turn around Y. Rods turn around Z.
		float spin = cut_axis > 1.5 ? atan(model_at.x, model_at.y) : atan(model_at.x, model_at.z);
		float slot = fract(spin / TAU * 7.0 + 0.11);
		if (slot < 0.46) {
			discard;
		}
	}
	float left = fade * (1.0 - worn) * (1.0 - age * 0.18);
	if (left < 0.025) {
		discard;
	}
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = 1.0 - facing;
	// Side faces stay dark and the crown stays bright, so a volume does not wash into a flat sprite.
	float band = floor(facing * 4.0) / 4.0;
	vec3 tone = mix(body_color * 0.34, body_color * 1.08, band);
	tone = mix(tone, core_color, 0.04 + 0.30 * band);
	float edge = smoothstep(0.52, 0.72, rim) * (1.0 - smoothstep(0.84, 0.98, rim));
	tone = mix(tone, core_color, edge * 0.7);
	if (heat > 0.5) {
		// Fire stays hard-edged: a dark base, an orange body, and a hot crown.
		float rise = clamp(model_at.y * 0.85 + 0.42, 0.0, 1.0);
		tone = mix(body_color * 0.42, body_color, rise);
		tone = mix(tone, core_color, smoothstep(0.48, 1.0, rise) * 0.62);
		tone = mix(tone, body_color * 0.55, (1.0 - band) * 0.35);
	}
	tone *= power * mix(0.45, 1.0, left);
	if (rim > 0.78) {
		tone = mix(tone, ink_color, smoothstep(0.78, 0.96, rim));
	}
	ALBEDO = tone;
}
