// Water in built things (BuiltWaters): fountains, troughs, tubs, wells, canals. One look for all of them, after the river's own
// (voxel_water.gdshader): ripples, the sky by the angle it is seen at, rings where something touches it, rain that pocks it, ice.
// Included by built_pool, built_jet and voxel.gdshader (VoxelPalette.Surface.WATER).

global uniform vec4 built_water;       // x rain 0..1, y frost 0..1 (1: it bears), z drought 0..1
global uniform vec4 water_touch_0;     // x, z of the place, seconds since, strength (0: none)
global uniform vec4 water_touch_1;
global uniform vec4 water_touch_2;
global uniform vec4 water_touch_3;

float bw_h(vec2 p) {
	uvec2 u = uvec2(ivec2(round(p)));
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}

float bw_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(bw_h(i), bw_h(i + vec2(1.0, 0.0)), f.x), mix(bw_h(i + vec2(0.0, 1.0)), bw_h(i + vec2(1.0, 1.0)), f.x), f.y);
}

// The lean of the surface from one ring that has run for `age` seconds.
vec2 bw_ring(vec2 q, vec4 touch) {
	if (touch.w <= 0.0) {
		return vec2(0.0);
	}
	vec2 d = q - touch.xy;
	float r = max(length(d), 0.001);
	float out_r = 0.62 * touch.z;
	float off = r - out_r;
	float wide = 0.07 + 0.07 * touch.z;
	return d / r * touch.w * exp(-off * off / (wide * wide)) * exp(-touch.z * 1.5) * sin(off * 52.0) * 0.55;
}

// Rain: each cell of the surface is struck once in a while, a small ring each time.
vec2 bw_rain(vec2 q, float rain) {
	vec2 lean = vec2(0.0);
	if (rain < 0.02) {
		return lean;
	}
	for (int k = 0; k < 2; k++) {
		vec2 g = q * (k == 0 ? 7.0 : 5.3) + float(k) * 13.7;
		vec2 c = floor(g);
		float t = TIME * (1.9 + 0.5 * float(k)) + bw_h(c + 5.0) * 9.0;
		float turn = floor(t);
		float f = t - turn;
		if (bw_h(c + turn * 7.0) < rain) {
			vec2 d = g - c - 0.5 - (vec2(bw_h(c + turn * 3.0 + 1.0), bw_h(c + turn * 5.0 + 2.0)) - 0.5) * 0.4;
			float r = max(length(d), 0.001);
			float off = r - f * 0.42;
			lean += d / r * exp(-off * off * 260.0) * sin(off * 60.0 + 1.5) * (1.0 - f) * 0.9;
		}
	}
	return lean;
}

// Everything that touches it from outside.
vec2 bw_touched(vec2 q) {
	return bw_ring(q, water_touch_0) + bw_ring(q, water_touch_1) + bw_ring(q, water_touch_2) + bw_ring(q, water_touch_3) + bw_rain(q, built_water.x);
}

// Its own unrest: short ripples from three sides and a skin of finer ones.
vec2 bw_unrest(vec2 q, float k) {
	vec2 w = vec2(bw_n(q * 1.7 + TIME * 0.21), bw_n(q * 1.7 + vec2(19.0, -TIME * 0.17))) * 2.4;
	return (vec2(0.83, 0.55) * cos(dot(q, vec2(0.83, 0.55)) * 13.0 + w.x * 2.0 + TIME * 1.9)
		+ vec2(-0.50, 0.87) * cos(dot(q, vec2(-0.50, 0.87)) * 19.0 + w.y * 2.0 - TIME * 2.4) * 0.8
		+ vec2(0.97, -0.24) * cos(dot(q, vec2(0.97, -0.24)) * 31.0 - w.x * 3.0 + TIME * 3.3) * 0.5
		+ (vec2(bw_n(q * 21.0 + TIME * 0.9), bw_n(q * 21.0 + vec2(7.0, -TIME * 0.8))) - 0.5) * 1.2) * k;
}

// Light the ripples gather on the bed: bright threads that drift.
float bw_caustic(vec2 p) {
	vec2 w = p + (vec2(bw_n(p * 2.1 + TIME * 0.23), bw_n(p * 2.1 + vec2(5.0, -TIME * 0.19))) - 0.5) * 0.7;
	float a = abs(bw_n(w * 4.2 + TIME * 0.12) - 0.5);
	float b = abs(bw_n(w * 5.6 + vec2(11.0, -TIME * 0.16)) - 0.5);
	return pow(1.0 - smoothstep(0.0, 0.17, min(a, b)), 2.0);
}

// How far `at` metres from the rim is frozen: from the rim inward, whole at 1. Returns ice, crack.
vec2 bw_ice(vec2 q, float from_rim, float frost) {
	if (frost <= 0.01) {
		return vec2(0.0);
	}
	float edge = frost * 1.35 - from_rim * 0.55 * (1.0 - frost) + (bw_n(q * 6.0) - 0.5) * 0.35 * (1.0 - frost);
	float ice = smoothstep(0.42, 0.50, edge);
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(bw_n(q * 2.6 + 40.0) - 0.5));
	return vec2(ice, crack * ice);
}
