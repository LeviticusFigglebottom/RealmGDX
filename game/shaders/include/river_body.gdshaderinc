// The body of the outdoor water as an eye under it finds it: the water shader (seen from below, and the shore's skin) and the
// underwater view share it, so they meet without a seam. Needs the globals sky_sun and sky_zenith.

// What is left of a colour after `m` metres of water: river water takes red first, then blue; clarity 0 a bog .. 1 a tarn.
vec3 river_left(float m, float clear) {
	return exp(-vec3(0.30, 0.15, 0.19) * mix(4.0, 0.45, clear) * max(m, 0.0));
}

// The light held in the water, `under` metres down.
vec3 river_glow(vec3 shallow, vec3 deep, float under) {
	vec3 day = sky_sun.rgb * sky_sun.a * 0.38 + sky_zenith * 0.30;
	return mix(deep, shallow, 0.42) * day * exp(-max(under, 0.0) * 0.16);
}
