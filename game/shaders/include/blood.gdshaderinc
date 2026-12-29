// What blows leave on a body and on a blade (game/combat/vfx/blood.gd). A wound is a frame in the body's own space, three
// rows (Blood.Mark): x across the skin, y up along the limb, z out of it, in units of the wound's radius. It is painted in
// small squares, as everything here is made of them, so it never swims: the frame rides on the bone. All colours linear.
float blood_hash(vec2 c) {
	return fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
}

// 0 clean, up to 1 bloody, over 1 the open flesh itself.
float wound_at(vec3 p, vec4 r0, vec4 r1, vec4 r2) {
	vec3 q = vec3(dot(r0, vec4(p, 1.0)), dot(r1, vec4(p, 1.0)), dot(r2, vec4(p, 1.0)));
	if (abs(q.x) > 1.6 || q.y > 1.5 || q.y < -4.5 || abs(q.z) > 1.5) {
		return 0.0;
	}
	float n = max(1.0 / max(length(r0.xyz), 0.001) / 0.022, 2.0);      // squares to a radius (2.2 cm each)
	vec2 c = floor(q.xy * n);
	vec2 m = (c + 0.5) / n;
	float h = blood_hash(c + floor(r0.w * 7.0));
	float d = length(m * vec2(1.0, 1.25));
	if (d < 0.30 + 0.16 * h) {
		return 2.0;
	}
	if (d < 0.70 + 0.55 * (h - 0.35)) {
		return 1.0;
	}
	// what runs down from it, each thread its own length
	float col = blood_hash(vec2(c.x, 3.0) + floor(r0.w * 7.0));
	if (m.y < 0.0 && abs(m.x) < 0.75 && col > 0.42 && -m.y < 0.5 + col * 3.6) {
		return 0.85;
	}
	return 0.0;
}

// The colour of a bloodied place. `look`: rgb the creature's blood.
vec3 bloodied(vec3 c, float how, vec3 look) {
	return how > 1.5 ? look * 0.38 : mix(c, look, 0.92 * min(how, 1.0));
}

// A blade that has cut: squares of blood on it, thickest toward the point (the item's +z). `amount` 0..1.
float blade_blood(vec3 p, float amount) {
	vec3 c = floor(p / 0.024);
	float h = blood_hash(c.xz + c.y * 3.7);
	return step(1.0 - amount * smoothstep(0.10, 0.55, p.z), h);
}
