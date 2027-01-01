// The flowers of a meadow beyond the reach of its plants (BloomMap, game/world/nature/bloom_map.gd): a faint sprinkling of their
// colours in the ground's own tint. bloom_map: one texel per few metres, worked out with the very drifts that place the plants near by, so
// a red patch seen from the hill is a patch of poppies when one comes to it. rgb = colour, a = how thick they stand.
// Three pictures one under the other: what grows on meadow, on lush and on dry ground.

uniform bool bloom_on = false;
uniform sampler2D bloom_map : source_color, filter_linear, repeat_disable;
uniform vec4 bloom_rect = vec4(0.0, 0.0, 1.0, 1.0);   // origin x, origin z, metres a side, how far faded in 0..1 (it comes after the world)
uniform float bloom_strength = 0.4;                    // at 1 the far meadows lay under spilled paint (looked at 2026-12-23)

const vec2 BLOOM_REACH = vec2(34.0, 58.0);            // m: the plants die away between 34 and 56 m from the lens

// Whole numbers, as the water's (voxel_water.gdshader): the sine made the noise jump along its lattice.
float bloom_h(vec2 p) {
	uvec2 u = uvec2(ivec2(round(p * 10.0)));
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}

float bloom_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(bloom_h(i), bloom_h(i + vec2(1.0, 0.0)), f.x), mix(bloom_h(i + vec2(0.0, 1.0)), bloom_h(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The tint at `wp` (linear, before albedo_gain) and in a how much of it to lay over the ground. `dist`: m from the lens. `mat`: meadow,
// lush, dry, forest = 0..3, nothing else flowers. `px`: how many metres of ground a pixel covers, length(fwidth(wp)), taken before any branch.
vec4 bloom_far(vec2 wp, float dist, int mat, float px) {
	if (!bloom_on || mat > 3 || dist < BLOOM_REACH.x) {
		return vec4(0.0);
	}
	vec2 uv = (wp - bloom_rect.xy) / bloom_rect.z;
	vec4 t = textureLod(bloom_map, vec2(uv.x, (clamp(uv.y, 0.002, 0.998) + float(mat == 3 ? 0 : mat)) / 3.0), 0.0);
	// Sprinkled, not painted: spots some 0.9 m across, for as long as a pixel can hold one.
	float spots = smoothstep(0.42, 0.72, bloom_n(wp / 0.9));
	float a = t.a * mix(spots * 2.0, 1.0, smoothstep(0.30, 0.85, px));
	a *= smoothstep(BLOOM_REACH.x, BLOOM_REACH.y, dist) * bloom_rect.w * bloom_strength;
	a *= mat == 3 ? 0.25 : (mat == 2 ? 0.8 : 1.0);
	return vec4(t.rgb, clamp(a, 0.0, 0.6));
}
