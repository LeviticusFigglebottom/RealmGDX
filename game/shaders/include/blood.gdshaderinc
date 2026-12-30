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
	float n = max(1.0 / max(length(r0.xyz), 0.001) / 0.013, 2.0);      // squares to a radius (1.3 cm each)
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

// Steel under a noon sun. Its ramps are painted as light as white cloth, and a flat blade lit by sun and sky together went
// to pure white: the bright shades are drawn in, the dark ones stay, and the hue with them.
vec3 metal_tone(vec3 c) {
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	return l > 0.25 ? c * (0.25 + (l - 0.25) * 0.25) / l : c;
}

// How much of a mirror metal still is, seen so far aslant (`ndv`: how squarely the eye meets it). A flat blade held out before
// the eye mirrors the whole bright horizon from end to end, and no colour of its own is left.
float metal_aslant(float ndv) {
	return mix(0.12, 1.0, smoothstep(0.25, 0.85, ndv));
}

// The same on steel. `how` is how thick it lies: a thin smear lets the metal through and stains it, a thick clot is nearly black.
vec3 bloodied_steel(vec3 c, float how, vec3 look) {
	vec3 film = c * mix(vec3(1.0), look / max(look.r, 0.001), 0.8) * 0.42;
	return how < 0.5 ? mix(film, look, how * 1.4) : look * mix(0.85, 0.3, (how - 0.5) * 2.0);
}

// A weapon that has struck (its mesh's own axes: z along it, -y the edge). `steel`: VoxelGear._steel, `amount` 0..1. Metal
// has streaks that run in from the edge, each its own length, longer toward the point, and specks; a haft only specks.
// Gives how thick it lies, 0 clean .. 1: thick where the streaks begin, thin where they run out, uneven between.
float blade_blood(vec3 p, float amount, vec4 steel, float metal) {
	float along = smoothstep(steel.z - 0.25, mix(steel.z, steel.w, 0.7), p.z);
	vec3 c = floor(p / 0.007);
	if (blood_hash(c.xz + c.y * 3.7) < amount * along * mix(0.05, 0.10, metal)) {
		return 0.6 + 0.4 * blood_hash(c.zy + c.x);
	}
	if (metal < 0.5 || p.z < steel.z || steel.x + steel.y < 0.005) {
		return 0.0;
	}
	float side = p.y < 0.0 ? steel.x : steel.y;
	float inward = 1.0 - abs(p.y) / max(side, 0.004);      // 0 at the edge, 1 in the middle
	// (patches of streaks with clean steel between: one even fringe looks like the teeth of a saw; and the very edge is wiped
	// clean by what it cut, so the blade keeps its outline)
	float patch = blood_hash(vec2(floor(p.z / 0.055), side));
	float reach = 0.72 * patch + 0.28 * blood_hash(vec2(floor(p.z / 0.011), side + 1.0));
	float runs = (reach - 0.66 + amount * 0.62) * along * 2.0;
	float row = floor(abs(p.y) / 0.0055);                  // squares across the blade too, so a streak has a body and an end
	float left = runs - inward - 0.16 * blood_hash(vec2(row, floor(p.z / 0.011)));
	if (left <= 0.0 || inward < 0.07) {
		return 0.0;
	}
	return clamp(0.12 + left * 1.5 + 0.35 * (blood_hash(vec2(row + 7.0, floor(p.z / 0.022))) - 0.5), 0.05, 1.0);
}
