// Stones and boards from close by (PoiWorked). `at`: the place on the piece in metres from its middle, `half_of` half its size; or the
// place along and up a round wall. `wood`: boards, else stones. Gives back the colour; `h` is the height of the surface there, metres, for
// the shading of its edges. Everything goes out by the size of a pixel on it, so it never crawls and costs nothing far off.
float hw_h(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float hw_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hw_h(i), hw_h(i + vec2(1.0, 0.0)), f.x), mix(hw_h(i + vec2(0.0, 1.0)), hw_h(i + vec2(1.0)), f.x), f.y);
}

vec3 hand_worked(vec3 alb, vec2 at, vec2 half_of, bool round_wall, bool wood, float up, float px, vec3 wp, out float h) {
	h = 0.0;
	float seen = 1.0 - smoothstep(0.012, 0.045, px);
	if (seen <= 0.0) {
		return alb;
	}
	vec2 salt = floor(wp.xz * 0.37 + wp.y * 0.21);
	if (wood) {
		// Boards: along the longer side, or upright round a tub; the grain runs with them.
		bool turned = round_wall || half_of.y > half_of.x;
		vec2 p = turned ? at.yx : at;                 // x along, y across
		vec2 hs = turned ? half_of.yx : half_of;
		float broad = round_wall ? 0.17 : 2.0 * hs.y / max(floor(2.0 * hs.y / 0.2 + 0.5), 1.0);
		float row = floor((round_wall ? p.y : p.y + hs.y) / broad);
		float in_row = (round_wall ? p.y : p.y + hs.y) - row * broad;
		float edge = min(in_row, broad - in_row);
		float id = hw_h(vec2(row, 7.0) + salt);
		float wave = (hw_n(vec2(p.x * 1.7 + id * 40.0, row)) - 0.5) * 0.05;
		float grain = hw_n(vec2(p.x * 3.0 + id * 31.0, (p.y + wave) * 95.0));
		float fine = hw_n(vec2(p.x * 9.0, (p.y + wave) * 230.0 + id * 9.0));
		float joint = 1.0 - smoothstep(0.004, 0.004 + max(0.008, px * 1.5), edge);
		float near_grain = 1.0 - smoothstep(0.003, 0.016, px);
		alb *= 1.0 + seen * 0.10 * (id - 0.5) + near_grain * (0.22 * (grain - 0.5) + 0.10 * (fine - 0.5));
		alb *= 1.0 - 0.42 * joint * seen;
		h = -0.006 * joint * seen - 0.0016 * grain * near_grain;
		return alb;
	}
	// Stones: the piece itself, or, where it is longer than a man lifts, as many as it takes, each course set over the joints of the last.
	vec2 size = round_wall ? vec2(0.62, 0.375) : 2.0 * half_of;
	vec2 p = round_wall ? at : at + half_of;
	vec2 one = round_wall ? size : size / max(floor(size / vec2(0.75, 0.42) + 0.35), vec2(1.0));
	float row = floor(p.y / one.y);
	bool many = round_wall || size.y > one.y * 1.5 || size.x > one.x * 1.5;
	float push = many && (round_wall || size.x > one.x * 1.5) ? hw_h(vec2(row, 3.0) + salt * (round_wall ? 0.0 : 1.0)) : 0.0;
	float col = floor(p.x / one.x + push);
	vec2 q = vec2((p.x / one.x + push - col) * one.x, p.y - row * one.y);
	float ragged = (hw_n(p * 9.0 + salt) - 0.5) * 0.022;
	vec2 to_edge = min(q, one - q);
	if (many && !round_wall && push > 0.0) {                      // the piece's own ends count as well
		to_edge.x = min(to_edge.x, half_of.x - abs(at.x));
	}
	float edge = min(to_edge.x, to_edge.y) + ragged;
	float small = smoothstep(0.10, 0.26, min(one.x, one.y));     // a pebble has no joint
	float id = hw_h(vec2(col, row) + salt + (round_wall ? 0.0 : 5.0 * hw_h(floor(half_of * 16.0))));
	float joint = (1.0 - smoothstep(0.008, 0.008 + max(0.014, px * 1.5), edge)) * small;
	float worn = (1.0 - smoothstep(0.02, 0.06, edge)) * small;   // its rounded arris
	float near_grain = 1.0 - smoothstep(0.004, 0.022, px);
	float cloud = hw_n(p * 3.1 + id * 17.0);
	float tool = hw_n(vec2(p.x + p.y * 0.6, p.y - p.x * 0.5) * vec2(22.0, 70.0) + id * 50.0);
	float pits = smoothstep(0.70, 0.86, hw_n(p * 48.0 + id * 29.0));
	alb *= 1.0 + seen * (0.14 * (id - 0.5) + 0.12 * (cloud - 0.5)) + near_grain * (0.12 * (tool - 0.5) - 0.16 * pits);
	alb *= 1.0 + 0.07 * seen * worn * (1.0 - joint);
	alb *= 1.0 - 0.40 * joint * seen;
	// Moss where water stays: on what lies flat, at the foot, and along the joints of the shaded damp.
	float damp = hw_n(wp.xz * 0.9 + wp.y * 0.7) * 0.7 + hw_n(p * 7.0) * 0.3;
	float moss = smoothstep(0.62, 0.74, damp + 0.10 * joint + 0.10 * clamp(up, 0.0, 1.0)) * (0.35 + 0.65 * max(joint, clamp(up, 0.0, 1.0))) * seen;
	alb = mix(alb, dot(alb, vec3(0.3, 0.59, 0.11)) * vec3(0.72, 0.95, 0.42), 0.55 * moss);
	h = (-0.012 * joint - 0.004 * worn) * seen - (0.0018 * tool + 0.003 * pits) * near_grain;
	return alb;
}
