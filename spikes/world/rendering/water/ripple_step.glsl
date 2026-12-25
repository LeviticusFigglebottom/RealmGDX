#[compute]
#version 450
// One fixed step of the ripple simulation around the camera. State texel: r = height now,
// g = height last step, b = foam, a = unused. Height follows the 2D wave equation with damping;
// disturbers push the surface down where they are and churn foam where they move. Waves are damped
// hard (they only dimple the water right around a body); movement is told by the foam trail, which
// lingers, fizzles and spreads into a soft V behind whatever made it. The grid scrolls with the camera
// (shift = texels moved since the last step).

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0, rgba16f) uniform restrict readonly image2D state_in;
layout(set = 0, binding = 1, rgba16f) uniform restrict writeonly image2D state_out;

layout(set = 0, binding = 2, std140) uniform Params {
	vec4 grid;          // origin x, origin z (world metres, texel-snapped), texel size (m), damping
	vec4 foam;          // foam decay per step, foam from speed, foam from waves, unused
	ivec4 info;         // shift x, shift z (texels), stamp count, grid size (texels)
	vec4 stamps[64];    // pairs: (x, z, radius, push) world metres; (speed, foam, 0, 0)
} P;

vec4 fetch(ivec2 c) {
	ivec2 s = c + P.info.xy;
	if (s.x < 0 || s.y < 0 || s.x >= P.info.w || s.y >= P.info.w) {
		return vec4(0.0);
	}
	return imageLoad(state_in, s);
}

void main() {
	ivec2 c = ivec2(gl_GlobalInvocationID.xy);
	if (c.x >= P.info.w || c.y >= P.info.w) {
		return;
	}
	vec4 s = fetch(c);
	float n = fetch(c + ivec2(1, 0)).r + fetch(c - ivec2(1, 0)).r + fetch(c + ivec2(0, 1)).r + fetch(c - ivec2(0, 1)).r;
	float h = (n * 0.5 - s.g) * P.grid.w;
	// Foam spreads a little as it ages, so a trail left behind something moving widens into a soft V.
	float fn = fetch(c + ivec2(1, 0)).b + fetch(c - ivec2(1, 0)).b + fetch(c + ivec2(0, 1)).b + fetch(c - ivec2(0, 1)).b;
	float foam = mix(s.b, fn * 0.25, 0.22) * P.foam.x;
	// Wake (a): a smooth trail laid where a body moves, scaled by its speed. It spreads sideways as it
	// ages and fades in ~2 s, so behind a moving body it opens into a V; its edges are the ripples.
	float an = fetch(c + ivec2(1, 0)).a + fetch(c - ivec2(1, 0)).a + fetch(c + ivec2(0, 1)).a + fetch(c - ivec2(0, 1)).a;
	float wake = mix(s.a, an * 0.25, 0.35) * 0.975;

	vec2 wp = P.grid.xy + (vec2(c) + 0.5) * P.grid.z;
	for (int i = 0; i < P.info.z; i++) {
		vec4 a = P.stamps[i * 2];
		vec4 b = P.stamps[i * 2 + 1];
		float d = length(wp - a.xy);
		if (d < a.z) {
			float k = 1.0 - d / a.z;
			// No circular waves: a body lays down wake where it moves instead.
			wake = max(wake, clamp(0.25 + b.x * 2.0, 0.0, 1.0) * k * step(0.05, b.x));
			// Foam: a churned rim around the body that grows with speed, plus splash foam.
			float rim = smoothstep(0.4, 0.95, d / a.z);
			foam = max(foam, clamp(b.x * P.foam.y * rim + b.y * k, 0.0, 1.0));
		}
	}
	foam = max(foam, clamp(abs(h) * P.foam.z, 0.0, 1.0) * 0.6);
	// Never let a bad value spread: clamp, and reset anything that isn't a number.
	h = (isnan(h) || isinf(h)) ? 0.0 : clamp(h, -0.5, 0.5);
	float prev = (isnan(s.r) || isinf(s.r)) ? 0.0 : clamp(s.r, -0.5, 0.5);
	foam = (isnan(foam) || isinf(foam)) ? 0.0 : clamp(foam, 0.0, 1.0);
	wake = (isnan(wake) || isinf(wake)) ? 0.0 : clamp(wake, 0.0, 1.0);
	imageStore(state_out, c, vec4(h, prev, foam, wake));
}
