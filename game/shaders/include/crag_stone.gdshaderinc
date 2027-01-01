// The country's stone: its noise, and crag_stone. One source for the ground (voxel_terrain.gdshader) and the rock under it (interior_cut.gdshader).

float h1(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

// Whole numbers, as the water's (voxel_water.gdshader): of the sine of a great number two neighbours had two answers for the corner they
// share, and the noise jumped along its own lattice. A drift of fallen petals ended on a ruled line, rock and moss in straight bands.
float h2(vec2 p) {
	uvec2 u = uvec2(ivec2(round(p * 10.0)));
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(h2(vec2(c)), h2(vec2(c + ivec2(1, 0))), f.x), mix(h2(vec2(c + ivec2(0, 1))), h2(vec2(c + ivec2(1, 1))), f.x), f.y);
}

float vnoise3(vec3 p) {
	float k = floor(p.y);
	float f = p.y - k;
	return mix(vnoise(p.xz + k * vec2(17.3, 9.1)), vnoise(p.xz + (k + 1.0) * vec2(17.3, 9.1)), f * f * (3.0 - 2.0 * f));
}

// The stone of a hillside: beds that lie level through the hill but for a swell, no two of a thickness, dark under the lip where one
// juts and run together where none does; cleft here and there by a joint through several beds, by finer ones that die out within one;
// lichen on what is sound. Never courses and never blocks: those read as a wall. rgb = what the stone's colour is multiplied by,
// a = lichen.
// `wall` = 1 on the rock's own body (RockBody): it has real edges. `real` = 1 where bodies of rock stand in the ground (0: a journey from before
// them), and joints are painted the fainter for it.
vec4 crag_stone(vec3 p, vec3 nrm, float px, float wall, float real) {
	float near = 1.0 - smoothstep(0.08, 0.30, px);
	float broad = 1.0 - smoothstep(0.35, 1.6, px);
	vec3 q = floor(p * 16.0 + 0.002) / 16.0;
	float y = q.y + (vnoise(q.xz * 0.06 + 19.0) - 0.5) * 2.4 + (vnoise(q.xz * 0.31 + vec2(-7.0, 3.0)) - 0.5) * 0.7 + q.x * 0.06;
	y += (vnoise3(q * 1.3 + 2.0) - 0.5) * 0.22 * near;
	float b = y * 0.72 + (vnoise(vec2(y * 0.62, 3.0)) - 0.5) * 1.7;
	float id = floor(b);
	float at = b - id;
	float tone = mix(1.0, 0.62 + 0.46 * h1(id + 11.0), broad);
	tone *= mix(1.0, 0.88 + 0.24 * vnoise(vec2(y * 4.1, q.x * 0.12 + q.z * 0.1)), 1.0 - smoothstep(0.12, 0.5, px));
	float lip = smoothstep(0.42, 0.62, vnoise(vec2(q.x + q.z, q.x - q.z) * vec2(0.27, 0.21) + id * vec2(5.3, 3.1)));
	float seam = (1.0 - smoothstep(0.0, 0.13 + px * 0.5, at)) * lip * broad;
	float h = max(length(nrm.xz), 0.001);
	float joint = 0.0;
	if (near > 0.0) {
		for (int k = 0; k < 2; k++) {
			// Two sets of joints, each seen on the faces it runs down.
			float fk = float(k);
			float along = k == 0 ? q.x : q.z;
			float faces = smoothstep(0.45, 0.85, abs(k == 0 ? nrm.z : nrm.x) / h);
			float c = (along + (vnoise(vec2(q.y * 0.55 + 4.0, along * 0.12 + fk * 31.0)) - 0.5) * 1.5 + (vnoise(vec2(q.y * 2.6, along * 0.4 + 9.0)) - 0.5) * 0.32) / 4.3;
			float cid = floor(c);
			float off = abs(c - cid - 0.5 - (h2(vec2(cid, 3.0 + fk)) - 0.5) * 0.7) * 4.3;
			float wid = 0.02 + 0.13 * vnoise(vec2(q.y * 0.9 + cid * 7.0, cid * 3.3 + fk)) * smoothstep(0.35, 0.6, vnoise(vec2(q.y * 0.35 + cid * 3.7, cid + fk * 9.0)));
			joint = max(joint, (1.0 - smoothstep(wid * 0.6, wid + 0.04 + px * 0.5, off)) * step(0.035, wid) * faces);
			float wide = 1.1 + 1.9 * h2(vec2(id, 7.0 + fk));
			c = (along + h2(vec2(id, 21.0 + fk)) * 9.0 + (vnoise(vec2(y * 2.3, along * 0.4 + 9.0)) - 0.5) * 0.9) / wide;
			cid = floor(c);
			off = abs(c - cid - 0.5 - (h2(vec2(cid, id + 3.0)) - 0.5) * 0.6) * wide;
			float reach = h2(vec2(cid + 9.0, id + 44.0));
			joint = max(joint, (1.0 - smoothstep(0.02, 0.06 + px * 0.5, off)) * step(0.62, h2(vec2(cid, id + 50.0))) * smoothstep(reach - 0.1, reach, at) * 0.7 * faces);
		}
	}
	tone *= 0.76 + 0.40 * vnoise3(q * vec3(0.75, 1.3, 0.75) + 5.0);
	tone *= 0.92 + 0.16 * mix(0.5, vnoise3(q * vec3(5.1, 7.3, 5.1)), near);           // pitted by weather
	tone *= 1.0 - 0.62 * max(seam * 0.8 * (1.0 - 0.55 * wall), joint * near * (1.0 - wall) * (1.0 - 0.7 * real));      // ... and painted joints ran across them as on a cloth
	tone *= 1.0 + 0.13 * smoothstep(0.90, 0.98, at) * lip * near;                     // the lip above takes the light
	float lich = smoothstep(0.56, 0.68, vnoise3(q * vec3(0.8, 1.1, 0.8) + 37.0) * 0.7 + vnoise3(q * vec3(3.7, 3.9, 3.7) - 9.0) * 0.3);
	vec3 tint = mix(vec3(1.0), vec3(1.06, 1.0, 0.91), h1(id + 29.0) * broad);        // a rusty bed, a grey one
	return vec4(tone * tint, lich * near * (1.0 - joint * (1.0 - wall)));
}
