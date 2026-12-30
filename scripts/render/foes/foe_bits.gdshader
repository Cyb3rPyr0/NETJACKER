shader_type spatial;
render_mode world_vertex_coords, unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
// Every loose particle of enemy attacks in one draw. INSTANCE_CUSTOM: x kind, y age, z seed. z axis is the motion.

varying vec4 tint;
varying vec4 info;

void vertex() {
	tint = COLOR;
	info = INSTANCE_CUSTOM;
	vec3 centre = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 ahead = MODEL_MATRIX[2].xyz;
	float l = length(ahead);
	vec2 q = UV - 0.5;
	if (info.x < 0.5) {
		ahead /= max(l, 0.0001);
		vec3 side = cross(ahead, CAMERA_POSITION_WORLD - centre);
		side = length(side) < 0.0001 ? INV_VIEW_MATRIX[0].xyz : normalize(side);
		VERTEX = centre - ahead * l * q.y + side * s * q.x;
	} else {
		float t = (info.x > 3.5 ? 0.0 : info.z * 6.28) + (info.x > 1.5 && info.x < 2.5 ? info.y * 8.0 : 0.0);
		q = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * q;
		VERTEX = centre + (INV_VIEW_MATRIX[0].xyz * q.x - INV_VIEW_MATRIX[1].xyz * q.y) * s + INV_VIEW_MATRIX[2].xyz * s * 0.3;
	}
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec3 col = tint.rgb;
	vec3 hot = mix(col, vec3(1.0), 0.7);
	vec3 c = vec3(0.0);
	float solid = 0.0;
	float age = info.y;
	if (info.x < 0.5) {
		// Spark.
		float w = (1.0 - UV.y) * 0.9 + 0.1;
		float d = abs(p.x) / w;
		if (d > 1.0) discard;
		c = mix(col, hot, (1.0 - age) * step(d, 0.5)) * 1.4;
		solid = 1.0;
	} else if (info.x < 1.5) {
		// Puff.
		float a = atan(p.y, p.x);
		float e = 0.78 + 0.12 * sin(a * 5.0 + info.z * 30.0) + 0.06 * sin(a * 3.0 + info.z * 11.0);
		float hole = age * 1.1 - 0.3 + 0.2 * sin(p.x * 7.0 + info.z * 9.0) * sin(p.y * 6.0);
		if (r > e || r < hole) discard;
		c = col * (p.y + p.x * 0.4 < 0.0 ? 1.15 : 0.8);
		if (r > e - 0.09) c = col * 0.3;
		solid = tint.a;
		c *= solid;
	} else if (info.x < 2.5) {
		// Chunk.
		float d = max(abs(p.x) * 1.1, abs(p.y) * 1.5) + abs(p.x + p.y) * 0.3;
		if (d > 0.9) discard;
		c = d > 0.72 ? col * 0.15 : col * (p.y < 0.0 ? 1.2 : 0.75);
		solid = 1.0;
	} else if (info.x < 3.5) {
		// Mote.
		c = col * pow(clamp(1.0 - r, 0.0, 1.0), 1.5) * 1.3;
		if (r < 0.3) { c = hot * 1.3; solid = 1.0; }
	} else {
		// Plus.
		float d = min(max(abs(p.x) * 3.0, abs(p.y)), max(abs(p.y) * 3.0, abs(p.x)));
		if (d > 0.9) discard;
		c = d > 0.75 ? col * 0.15 : mix(col, hot, 0.3) * 1.2;
		solid = 1.0;
	}
	// Soft glow keeps some body so it still reads on pale floors.
	float soft = clamp(max(c.r, max(c.g, c.b)), 0.0, 1.0) * 0.4;
	if (solid < soft) { c *= 0.85; solid = soft; }
	ALBEDO = c;
	ALPHA = solid;
}
