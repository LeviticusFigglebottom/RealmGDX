shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled, shadows_disabled;
// Things in a dungeon that no voxel can be (ValleySiteDungeonFx): cloth on a wall, a web in a corner. One quad grid each.
// INSTANCE_CUSTOM: phase, wear, two free. COLOR (instance): the cloth's own dye.

uniform int kind = 0;                 // 0 cloth 1 web

varying vec4 v_c;
varying vec3 v_dye;

// Whole numbers, as the water's (voxel_water.gdshader): the sine made the noise jump along its lattice.
float h2(vec2 p) {
	uvec2 u = uvec2(ivec2(round(p * 10.0)));
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_c = INSTANCE_CUSTOM;
	v_dye = COLOR.rgb;
	float free = UV.y;
	if (kind == 0) {
		// folds from the rod down, and a slow breath of air through the room
		float ph = v_c.x * 6.28;
		float fold = sin(UV.x * 15.0 + ph) * 0.022 + sin(UV.x * 7.0 - ph * 2.0) * 0.015;
		float air = sin(TIME * 0.9 + ph + UV.y * 2.2) * 0.035 + sin(TIME * 2.1 + ph * 3.0 + UV.x * 3.0) * 0.012;
		VERTEX.z += (fold * (0.35 + 0.65 * free) + air * free * free) + 0.045;
		NORMAL = normalize(vec3(-(cos(UV.x * 15.0 + ph) * 0.33 + cos(UV.x * 7.0 - ph * 2.0) * 0.10) * (0.35 + 0.65 * free), 0.08, 1.0));
	} else {
		VERTEX.z += sin(TIME * 0.7 + v_c.x * 6.28) * 0.02 * sin(UV.x * 3.14159) * sin(UV.y * 3.14159);
	}
}

void fragment() {
	if (kind == 0) {
		vec2 p = UV;
		float hem = 0.90 + 0.05 * vn(vec2(p.x * 9.0 + v_c.x * 20.0, 1.0)) - 0.16 * abs(p.x - 0.5) * 2.0 * step(0.5, v_c.z);
		float rag = vn(vec2(p.x * 26.0 + v_c.x * 40.0, p.y * 9.0));
		float holes = vn(p * vec2(9.0, 14.0) + v_c.x * 31.0);
		if (p.y > hem + 0.05 * rag || (holes > 0.90 - 0.10 * v_c.y && p.y > 0.2) || (p.y > 0.75 && rag > 0.93 - 0.25 * v_c.y)) {
			discard;
		}
		float weave = 0.92 + 0.08 * sin(p.x * 420.0) * sin(p.y * 620.0);
		vec3 gold = vec3(0.46, 0.33, 0.12);
		vec2 q = (p - vec2(0.5, 0.42)) * vec2(1.0, 1.75);
		float r = length(q);
		float ray = step(0.55, 0.5 + 0.5 * cos(atan(q.y, q.x) * 8.0));
		float mark = max(1.0 - smoothstep(0.13, 0.14, r), (smoothstep(0.17, 0.18, r) - smoothstep(0.31 , 0.32, r)) * ray);
		float edge = step(p.x, 0.07) + step(0.93, p.x) + step(hem - 0.035, p.y);
		vec3 c = mix(v_dye, gold, clamp(max(mark, edge), 0.0, 1.0) * 0.9);
		c *= weave * mix(1.0, 0.45, vn(p * vec2(3.0, 5.0) + v_c.x * 9.0) * v_c.y + p.y * 0.25);      // damp and years
		ALBEDO = c;
		ROUGHNESS = 0.95;
		if (!FRONT_FACING) {
			NORMAL = -NORMAL;
		}
	} else {
		// spokes from the corner, threads sagging between them, torn here and there
		float r = length(UV);
		float a = atan(UV.y, UV.x) / 1.5708;
		float k = a * 7.0;
		float spoke = 1.0 - smoothstep(0.0, 0.10 / max(r * 7.0, 0.4) + 0.03, abs(fract(k + 0.5) - 0.5));
		float sag = r + 0.05 * sin(fract(k) * 3.14159);
		float ring = 1.0 - smoothstep(0.0, 0.13, abs(fract(sag * 11.0) - 0.5) * 1.0 );
		float torn = step(0.36, vn(vec2(floor(k), floor(sag * 11.0)) * 3.7 + v_c.x * 50.0));
		float w = max(spoke, ring * torn * 0.8) * (1.0 - smoothstep(0.80, 0.98, r + 0.12 * vn(vec2(a * 9.0, v_c.x * 9.0))));
		ALPHA = clamp(w, 0.0, 1.0) * 0.42;
		ALBEDO = vec3(0.72, 0.74, 0.74);
		ROUGHNESS = 0.7;
	}
}
