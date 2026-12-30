shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled, shadows_disabled;
// Every cube of a cast spell (SpellFormVfx, one MultiMesh a cast): the form moves them, the school colours and weighs
// them. The node stands at the caster's hand with no turn, so model space is world space from there; standing forms (rune,
// ward, aura, residue) carry each cube's place in its instance transform and this only wakes, pulses and spends it.
// INSTANCE_CUSTOM: four random numbers of the cube. Nothing here is posed on the CPU.

uniform int form = 1;                 // 0 touch 1 bolt 2 cone 3 wave 4 rune 5 ward 6 aura 7 residue 8 burst 9 charge at hand
uniform float t = 0.0;                // seconds since the cast
uniform float life = 1.0;             // a standing form's end: it goes out over the last half second (< 0: no end)
uniform vec3 aim = vec3(0.0, 0.0, 1.0);   // from the hand to the point struck
uniform vec3 seen_from = vec3(0.0);     // where the staff's head stands, from the shot's true start: drawn from there, on the true line within JOIN metres
uniform vec3 up_n = vec3(0.0, 1.0, 0.0);  // the struck surface's normal
uniform float flight = 0.4;           // bolt: seconds in the air; wave: seconds to run its length
uniform float radius = 1.0;
uniform float spent_t = -1.0;         // rune sprung / ward broken: when (same clock), < 0 not yet
uniform vec4 hit = vec4(0.0, 0.0, 0.0, -9.0);   // ward: last blow turned aside (place, when)
uniform float floor_y = -1000.0;      // no cube falls through this height (model space)

uniform vec3 c0 : source_color = vec3(1.0);
uniform vec3 c1 : source_color = vec3(1.0);
uniform vec3 c2 : source_color = vec3(1.0);
uniform vec3 c3 : source_color = vec3(0.0);
uniform float boost = 1.0;
uniform float glow = 1.0;
uniform float rise = 0.0;
uniform float gravity = 0.0;
uniform float swirl = 0.0;
uniform float jag = 0.0;
uniform float drag = 0.3;
uniform vec2 cube = vec2(1.5, 1.5);   // thickness, length along travel (voxels)

const float VOXEL = 0.0625;
const float TAU_ = 6.2831853;

varying vec3 v_col;
varying float v_heat;

const float JOIN = 1.8;
vec3 on_line(float k) {
	float left = max(1.0 - length(aim) * k / (min(JOIN, length(aim) * 0.8) + 0.001), 0.0);
	return aim * k + seen_from * left * left;
}

float h11(float p) { return fract(sin(p * 127.1) * 43758.5453); }
vec3 h13(float p) { return vec3(h11(p), h11(p + 17.3), h11(p + 41.9)) * 2.0 - 1.0; }

// Where the school carries a cube `age` seconds after it was let go with velocity v.
vec3 carried(vec3 v, float age, vec4 r) {
	float k = mix(age, (1.0 - exp(-age * 6.0)) / 6.0, drag);
	vec3 p = v * k;
	p.y += rise * age * (0.6 + 0.8 * r.z) - 0.5 * gravity * age * age;
	p += vec3(sin(age * 7.0 + r.x * TAU_), 0.0, cos(age * 6.0 + r.y * TAU_)) * swirl * min(age * 3.0, 1.0);
	return p;
}

vec3 ball(vec4 r) {
	float z = r.x * 2.0 - 1.0;
	float a = r.y * TAU_;
	float s = sqrt(max(0.0, 1.0 - z * z));
	return vec3(cos(a) * s, z, sin(a) * s);
}

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec3 place = vec3(0.0);       // from the instance's own place
	vec3 along = vec3(0.0, 1.0, 0.0);
	float s = 0.0;                // size, voxels scale
	float heat = 0.0;             // 0 core .. 1 dying
	float len = max(length(aim), 0.01);
	vec3 dir = aim / len;
	vec3 side = normalize(abs(dir.y) > 0.95 ? cross(dir, vec3(1.0, 0.0, 0.0)) : cross(dir, vec3(0.0, 1.0, 0.0)));
	vec3 over = cross(side, dir);
	vec2 size = cube;
	float id = float(INSTANCE_ID);
	float tick = floor(t * 16.0);

	if (form == 9) {
		// drawn in to the hand while a spell is readied
		float u = fract(t * 1.3 + r.w);
		vec3 b = ball(r);
		place = b * (0.42 * (1.0 - u)) + vec3(sin(u * 5.0 + r.x * 6.0), 0.0, cos(u * 5.0 + r.x * 6.0)) * 0.05;
		along = -b;
		s = 0.55 * smoothstep(0.0, 0.3, u) * radius;
		heat = 0.75 * (1.0 - u);
	} else if (form == 0 || form == 8) {
		// touch: a thread from the hand, then the palm's mark opening as a ring on what was touched; burst: only the ring
		float born = form == 0 ? 0.07 : 0.0;
		if (form == 0 && r.w < 0.28) {
			float at = r.x;
			float age = t - at * 0.07;
			float u = age / 0.22;
			place = on_line(at) + h13(id) * 0.02 + h13(id + tick) * jag * 0.5;
			along = dir;
			s = step(0.0, age) * (1.0 - u);
			heat = u;
		} else {
			float age = t - born;
			float lf = 0.38 + 0.34 * r.z;
			float u = age / lf;
			vec3 n = up_n;
			vec3 tx = normalize(abs(n.y) > 0.9 ? cross(n, vec3(1.0, 0.0, 0.0)) : cross(n, vec3(0.0, 1.0, 0.0)));
			vec3 tz = cross(n, tx);
			float a = r.x * TAU_;
			vec3 out_dir = tx * cos(a) + tz * sin(a);
			bool ring = r.w < 0.62;
			vec3 v = ring ? out_dir * radius * 3.4 + n * 0.3 : (out_dir * r.y * 1.4 + n * (1.0 + 1.6 * r.z)) * radius * 1.5;
			place = (form == 0 ? aim : vec3(0.0)) + n * 0.04 + carried(v, max(age, 0.0), r) + h13(id + tick) * jag * 0.6;
			along = normalize(v + n * 0.01);
			s = step(0.0, age) * (ring ? 1.0 : 1.25) * (1.0 - u * u);
			heat = u;
		}
	} else if (form == 1) {
		// bolt: a head, the wake it sheds, and the burst where it lands
		float land = t - flight;
		if (r.w < 0.16) {
			float u = clamp(t / flight, 0.0, 1.0);
			place = on_line(u) + h13(id) * 0.055 - dir * r.x * 0.16 + h13(id + tick) * jag * 0.4;
			along = dir;
			s = (land < 0.0 ? 1.0 : 0.0) * (1.45 - 0.5 * r.x);
			heat = r.x * 0.3;
		} else if (r.w < 0.62) {
			float born = r.x * flight;
			float age = t - born;
			float u = age / (0.24 + 0.34 * r.z);
			vec3 v = (side * (r.y - 0.5) + over * (r.z - 0.5)) * 0.9 + dir * 1.6;
			place = on_line(r.x) + carried(v, max(age, 0.0), r) + h13(id + tick) * jag;
			along = normalize(v + dir);
			s = step(0.0, age) * (1.0 - u) * 0.95;
			heat = 0.15 + u * 0.85;
		} else {
			float u = land / (0.32 + 0.4 * r.z);
			vec3 b = ball(r);
			b = normalize(b + up_n * 1.1);
			vec3 v = b * (1.4 + 2.6 * r.z) * radius;
			place = aim + up_n * 0.05 + carried(v, max(land, 0.0), r) + h13(id + tick) * jag;
			along = b;
			s = step(0.0, land) * (1.0 - u) * 1.35;
			heat = u;
		}
	} else if (form == 2) {
		// cone: a fan poured out of the hand for a third of a second
		float born = r.w * 0.34;
		float age = t - born;
		float u = age / (0.36 + 0.22 * r.z);
		float a = r.x * TAU_;
		float k = tan(0.42) * sqrt(r.y);
		vec3 d = normalize(dir + (side * cos(a) + over * sin(a) * 0.75) * k);
		float reach = len * (0.75 + 0.35 * r.z);
		float go = 1.0 - pow(1.0 - clamp(u, 0.0, 1.0), 1.7);
		place = d * reach * go + carried(vec3(0.0), max(age, 0.0), r) * 0.7 + h13(id + tick) * jag * (0.4 + go);
		along = d;
		s = step(0.0, age) * (0.55 + 1.25 * go) * (1.0 - smoothstep(0.55, 1.0, u));
		heat = u;
	} else if (form == 3) {
		// wave: a crest that runs along the ground from his feet, higher in the middle, breaking behind itself
		float at = r.x;
		float w = (r.y - 0.5) * 2.0;
		float born = at * flight + abs(w) * 0.07;
		float age = t - born;
		float lf = 0.42 + 0.2 * r.z;
		float u = age / lf;
		float h = radius * (1.0 - 0.6 * w * w) * (0.55 + 0.45 * sin(min(at * 3.0, 1.57)));
		vec3 flat_side = normalize(vec3(side.x, 0.0, side.z));
		place = aim * at + flat_side * w * mix(0.55, 1.6, at);
		float arc = sin(clamp(u, 0.0, 1.0) * 3.14159);
		place.y += 0.05 + h * arc * (0.25 + 0.75 * r.w) + rise * 0.12 * max(age, 0.0);
		place += dir * (0.55 * u * r.w) + h13(id + tick) * jag;
		along = normalize(vec3(dir.x, 0.9 - 1.8 * u, dir.z));
		s = step(0.0, age) * (1.45 - 0.5 * r.w) * (1.0 - smoothstep(0.7, 1.0, u));
		heat = clamp(u * 0.8 + 0.25 * (1.0 - r.w), 0.0, 1.0);
	} else if (form == 4) {
		// rune: tiles set one after the other round the mark (r.x its turn), then a slow breath going round while it waits
		float wake = t - r.x * 0.7;
		float breath = 0.5 + 0.5 * sin(t * 1.6 - r.x * TAU_);
		s = smoothstep(0.0, 0.12, wake) * (1.0 + 0.5 * (1.0 - smoothstep(0.12, 0.35, wake)));
		heat = mix(0.62, 0.22, breath) * smoothstep(0.1, 0.6, wake);
		if (spent_t >= 0.0) {
			float age = t - spent_t;
			vec3 v = vec3((r.y - 0.5) * 1.6, 2.2 + 2.6 * r.z, (r.w - 0.5) * 1.6);
			place = carried(v, age, r) + h13(id + tick) * jag;
			s = 1.5 * (1.0 - smoothstep(0.25, 0.9, age));
			heat = age * 1.1;
		}
		size = vec2(1.0, spent_t >= 0.0 ? 1.0 : 0.35);
	} else if (form == 5) {
		// ward: courses of plates laid from the ground up (r.x height), a gleam climbing them, a ring where a blow is turned
		float wake = t - r.x * 0.45 - r.y * 0.08;
		s = smoothstep(0.0, 0.16, wake) * (1.0 + 0.4 * (1.0 - smoothstep(0.16, 0.4, wake)));
		float gleam = exp(-pow((fract(t * 0.28) * 1.5 - 0.2 - r.x) * 7.0, 2.0));
		heat = 0.62 - 0.45 * gleam + 0.12 * r.z;
		vec3 here = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float since = t - hit.w;
		if (since >= 0.0 && since < 0.7) {
			float ring = 1.0 - smoothstep(0.0, 0.22, abs(distance(here, hit.xyz) - since * 2.6));
			heat = mix(heat, 0.0, ring * (1.0 - since / 0.7));
			s *= 1.0 + 0.6 * ring * (1.0 - since / 0.7);
		}
		place = h13(id + tick) * jag * 0.12 * step(0.86, r.w);
		if (spent_t >= 0.0) {
			float age = t - spent_t;
			place += carried((r.xyz - 0.5) * 2.4, age, r) ;
			s *= 1.0 - smoothstep(0.1, 0.7, age);
			heat += age;
		}
		size = vec2(1.0, 1.0);
	} else if (form == 6) {
		// aura: the mark's ring underfoot stands still in its places (r.w < 0), motes climb a slow helix round him
		float in_ = smoothstep(0.0, 0.5, t);
		float turn = t * (0.7 + 0.5 * r.z) + r.x * TAU_;
		float up_u = fract(r.y + t * (0.16 + 0.12 * r.z));
		float rr = radius * (0.82 + 0.16 * sin(up_u * 9.0 + r.w * TAU_)) * in_;
		place = vec3(cos(turn) * rr, 0.08 + up_u * 1.75, sin(turn) * rr) + h13(id + tick) * jag * 0.8;
		along = normalize(vec3(-sin(turn), 0.35, cos(turn)));
		s = 0.6 * in_ * smoothstep(0.0, 0.12, up_u) * (1.0 - smoothstep(0.75, 1.0, up_u)) * (0.75 + 0.5 * r.w);
		heat = 0.1 + up_u * 0.75;
	} else {
		// residue: what the spell leaves on the ground
		s = smoothstep(0.0, 0.25, t - r.x * 0.12);
		heat = 1.0;
		size = vec2(1.0, 0.3);
	}
	if (life >= 0.0 && form >= 4 && form <= 7) {
		s *= 1.0 - smoothstep(life - (form == 7 ? 2.5 : 0.5), life, t + r.y * 0.2);
	}

	if (form <= 1 || form == 8) {   // what bursts at his own feet does not fly into his eye as a wall of one colour
		s *= smoothstep(0.3, 0.9, distance((MODEL_MATRIX * vec4(place, 1.0)).xyz, CAMERA_POSITION_WORLD));
	}
	s = max(s, 0.0);           // (the body outlives its cubes)
	// moving cubes stretch along their way; standing ones keep the grid
	vec3 q = VERTEX;
	if (form == 4 || form == 5 || form == 7) {
		q *= vec3(size.x, size.y, size.x) * s;
	} else {
		vec3 ax = normalize(along);
		vec3 bx = normalize(abs(ax.y) > 0.95 ? cross(ax, vec3(1.0, 0.0, 0.0)) : cross(ax, vec3(0.0, 1.0, 0.0)));
		vec3 cx = cross(bx, ax);
		q = (bx * VERTEX.x + cx * VERTEX.z) * size.x * s + ax * VERTEX.y * size.y * s;
		NORMAL = normalize(bx * NORMAL.x + cx * NORMAL.z + ax * NORMAL.y);
		place.y = max(place.y, floor_y + size.x * VOXEL * 0.5 * s);
	}
	VERTEX = q + place;

	heat = clamp(heat, 0.0, 1.0);
	// stepped, as the voxels' own shades are
	heat = floor(heat * 7.0 + h11(id) * 0.9) / 7.0;
	v_col = heat < 0.3 ? mix(c0 * boost, c1 * boost, heat / 0.3) : (heat < 0.65 ? mix(c1 * boost, c2, (heat - 0.3) / 0.35) : mix(c2, c3, (heat - 0.65) / 0.35));
	v_heat = heat;
}

void fragment() {
	ALBEDO = clamp(v_col, 0.0, 1.0) * (1.0 - glow * 0.85);
	EMISSION = v_col * glow;
	ROUGHNESS = 0.8;
}
