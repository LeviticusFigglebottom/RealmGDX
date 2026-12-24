// What deeds leave on bare skin (game/magic/body_marks.gd), the same for a body and for the first-person arms.
// `reach` comes with the hand's mesh (HandMesh.arrays, UV.x), one value for a face: 0.02 at the elbow, 0.20 at the wrist,
// 0.32 at the knuckles, 0.48 at the finger tips; 0 is no bare hand, over 0.5 is something that glows. `m`: soot, frost, rot, 0..1.
// All colours linear.
vec3 marked_skin(vec3 c, float reach, vec3 m) {
	if (reach < 0.01 || reach > 0.5 || m == vec3(0.0)) {
		return c;
	}
	float grain = fract(sin(round(reach * 1000.0) * 12.9898) * 43758.5453);     // each face its own
	// rot: the blood gone out of it, and here and there a dark vein-coloured plane, up past the wrist
	float hand = smoothstep(0.02, 0.22, reach + 0.10 * m.z);
	float grey = dot(c, vec3(0.30, 0.55, 0.15));
	c = mix(c, vec3(0.62, 0.72, 0.58) * grey, hand * 0.85 * m.z);
	c = mix(c, vec3(0.020, 0.026, 0.022), step(1.0 - 0.34 * m.z, grain) * hand * 0.8 * m.z);
	// frost: the fingers pale and blue, strongest at the tips
	float cold = smoothstep(0.28, 0.42, reach) * m.y;
	c = mix(c, vec3(0.50, 0.64, 0.80), cold * (0.55 + 0.2 * grain));
	// soot: from the finger tips up to the wrist and the forearm as it grows
	float edge = mix(0.40, 0.04, m.x);
	float black = smoothstep(edge, edge + 0.12, reach + (grain - 0.5) * 0.08) * smoothstep(0.0, 0.3, m.x);
	return mix(c, vec3(0.014, 0.011, 0.009), black * mix(0.62, 0.90, m.x) * (0.8 + 0.2 * grain));
}

// Sanctity: a little warm light of the skin's own. Lost in the sun, seen at dusk and indoors.
vec3 skin_light(vec3 c, float amount) {
	return (c * vec3(1.0, 0.72, 0.38) + vec3(0.020, 0.012, 0.004)) * 0.30 * amount;
}
