shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// InteriorView: the third-person camera of a built place. The lens stands behind the hero and inside the room he is in;
// this drops only the post or beam that stands between the lens and the hero or his foe. Shadows are cast by the whole
// room.

#include "res://shaders/include/crag_stone.gdshaderinc"

uniform float cut = 0.0;                 // 0: whole walls. 1: cut away
uniform vec3 hero = vec3(0.0);           // the hero's feet
uniform vec3 foe = vec3(0.0);            // the chest of whoever he is locked on (or his own)
uniform float glow = 0.0;
uniform int blocks = 0;                  // whole things in the way (InteriorView.blocks): each goes entirely, not where the
uniform vec4 block_lo[8];                // tube happens to touch it. xyz: its lower corner; w: how far it is gone (0: the tube
uniform vec4 block_hi[8];                // only grazes it, it is not in the way: it stays, and stays whole)

// Up to two round rooms this piece of wall belongs to: middle x, z and half sizes x, z; then floor, ceiling and 1 when it has
// eight flat sides, all in the mesh's own metres (ValleySiteDungeons.mark_rounds). 0 = none.
instance uniform vec4 round_a = vec4(0.0);
instance uniform vec4 round_a_up = vec4(0.0);
instance uniform vec4 round_b = vec4(0.0);
instance uniform vec4 round_b_up = vec4(0.0);

const float VOX = 0.0625;

varying vec3 wp;
varying vec2 on_face;                     // a worked face (FineCraft, UV.x < 0): the place on it, in voxels, along its length and across
varying flat float worked;
varying flat float kind;
varying vec3 face_way;                    // the face's own normal in the world, for living rock (kind 6, SiteCave)
varying float damp;
varying flat vec4 facet;                  // one colour a facet: broken stone, no blur
varying flat float marks;                 // living rock: 1 frozen, 2 a floor, and the rest how much gravel

// A round wall goes round in steps, and a lamp beside it lit one face of every step and left the other dark: corrugated iron.
// The faces of the ring itself, and no other, take their light as the curve they stand for. Whatever stands in the room (stairs,
// pillars) or lies further into the wall (a doorway's cheeks) keeps its edges, and so does every room with straight walls.
vec3 round_normal(vec3 v, vec3 n, vec4 r, vec4 up) {
	if (r.z <= 0.0 || v.y < up.x - 0.001 || v.y > up.y + 0.001) {
		return n;
	}
	vec2 d = v.xz - r.xy;
	vec2 inward;
	float off;                                    // metres past the ideal wall
	if (up.z > 0.5) {
		if ((abs(n.x) > 0.5 && abs(d.x) > r.z - 0.5 * VOX) || (abs(n.z) > 0.5 && abs(d.y) > r.w - 0.5 * VOX)) {
			return n;                             // one of the four walls that stand straight, not the last steps beside it
		}
		vec2 g = sign(d) / r.zw;
		inward = -normalize(g);
		off = (abs(d.x) / r.z + abs(d.y) / r.w - 1.42) / length(g);
	} else {
		vec2 g = d / (r.zw * r.zw);
		float q = length(d / r.zw);
		inward = -normalize(g);
		off = (q - 1.0) * q / max(length(g), 0.001);
	}
	if (abs(off) > 1.6 * VOX || dot(inward, n.xz) < 0.0) {
		return n;
	}
	return vec3(inward.x, 0.0, inward.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	worked = UV.x < 0.0 ? 1.0 : 0.0;
	on_face = UV2;
	marks = UV2.x;
	kind = UV.y;
	face_way = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	facet = COLOR;
	damp = clamp((COLOR.a - 0.16) * 2.0, 0.0, 1.0);
	if (worked < 0.5 && abs(NORMAL.y) < 0.1) {
		vec3 n = NORMAL;
		NORMAL = round_normal(VERTEX, n, round_a, round_a_up);
		if (NORMAL == n) {
			NORMAL = round_normal(VERTEX, n, round_b, round_b_up);
		}
	}
}

float patch_h(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// Small patches of tone on a worked face, as voxel.gdshader has them for the rooms above ground: long narrow ones along the grain of wood,
// squarish ones on stone. Where a patch is less than a pixel it is its own mean, and nothing shimmers.
vec3 patches(vec2 p, float k) {
	bool wood = abs(k - 3.0) < 0.5;
	bool hard = k > 3.5 && k < 5.5;
	vec2 cell = wood ? vec2(1.5, 0.5) : (hard ? vec2(1.1, 0.8) : vec2(0.62, 0.55));
	vec2 q = p / cell;
	float row = floor(q.y);
	q.x += patch_h(vec2(row, 3.7)) * 7.0;
	vec2 big = floor(q * vec2(0.45, 0.34) + vec2(patch_h(vec2(floor(row * 0.34), 9.1)) * 3.0, 0.0));
	float seen = 1.0 - smoothstep(0.35, 1.0, max(fwidth(p.x) / cell.x, fwidth(p.y) / cell.y));
	float tone = ((patch_h(vec2(floor(q.x), row)) - 0.5) * 0.30 + (patch_h(big + 31.0) - 0.5) * 0.20) * seen * (hard ? 0.6 : 1.0);
	return vec3(1.0 + tone) + vec3(0.4, 0.0, -0.5) * tone * tone * 2.0;
}

// 1 where p stands between the lens and a body whose chest is at `c`.
float between(vec3 p, vec3 lens, vec3 c) {
	vec3 d = c - lens;
	float len = length(d);
	d /= len;
	float t = dot(p - lens, d);
	float off = length(p - lens - d * t);
	// Round nine: nothing within 0.9 m of the lens is cut. A door jamb a hand off the lens, cut through a dither, read as a
	// curtain of smoke (round eight widened the tube there); left whole it is a jamb. Past that, the tube as before.
	float near_lens = step(0.9, t);
	// (and nothing at all while the lens is at his eye, his own view: there the stone a stride off is simply in front of him)
	return near_lens * (1.0 - smoothstep(0.45, 0.75, off)) * (1.0 - smoothstep(len - 0.5, len - 0.3, t)) * smoothstep(0.7, 1.1, len);
}

float grain(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

void fragment() {
	if (cut > 0.0 && !IN_SHADOW_PASS) {
		vec3 lens = CAMERA_POSITION_WORLD;
		float up = wp.y - hero.y;
		float a = 0.0;
		if (up > 0.15) {
			a = between(wp, lens, hero + vec3(0.0, 1.0, 0.0));
			for (int i = 0; i < blocks; i++) {
				if (all(greaterThan(wp, block_lo[i].xyz)) && all(lessThan(wp, block_hi[i].xyz))) {
					a = block_lo[i].w;
					break;
				}
			}
			if (distance(foe, hero + vec3(0.0, 1.0, 0.0)) > 0.05) {
				a = max(a, between(wp, lens, foe));
			}
		}
		if (a * cut > grain(FRAGCOORD.xy) * 0.98 + 0.01) {
			discard;
		}
	}
	vec3 rock_tone = COLOR.rgb;
	vec3 tone = worked > 0.5 && glow < 0.5 ? patches(on_face, kind) : vec3(1.0);
	bool loose = worked > 0.5 && kind > 7.5;     // a stone broken from it
	bool rock = loose || (worked > 0.5 && abs(kind - 6.0) < 0.5);
	if (rock) {                              // the country's stone, its beds as thin as a room wants them
		float px = max(length(fwidth(wp)), 0.001);
		NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));      // every facet flat: its corners are shared
		NORMAL *= NORMAL.z * -VERTEX.z < dot(NORMAL.xy, VERTEX.xy) ? -1.0 : 1.0;      // toward the lens
		vec3 out_way = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		bool ground = !loose && marks > 1.95;
		vec4 st = crag_stone(wp * 2.0, out_way, px * 2.0, 0.0, 0.5);
		bool cold = loose ? kind > 8.5 : fract(floor(marks + 0.001) * 0.5) > 0.25;
		vec3 drawn = cold ? vec3(dot(st.rgb, vec3(0.333))) * vec3(0.95, 1.0, 1.06) : mix(st.rgb, st.rgb * vec3(0.72, 1.0, 0.55), st.a * 0.25);
		if (loose) {
			rock_tone = facet.rgb;
		} else if (!ground) {
			rock_tone = facet.rgb;
			float in_bed = on_face.y + (vnoise3(wp * vec3(2.3, 7.0, 2.3)) - 0.5) * 0.10;
			float w = max(fwidth(on_face.y), 0.0005);
			float to = abs(in_bed - floor(in_bed + 0.5));                 // the seam between two beds, thin and dark, broken here and there
			float seam = (1.0 - smoothstep(0.012, 0.030 + w, to)) * smoothstep(0.30, 0.42, vnoise3(wp * 0.9 + 3.0));
			float thin = abs(fract(in_bed * 3.0) - 0.5) / 3.0;            // finer layers in it
			seam = max(seam, (1.0 - smoothstep(0.004, 0.012 + w, thin)) * 0.45 * smoothstep(0.50, 0.60, vnoise3(wp * vec3(0.7, 2.0, 0.7) + 21.0)));
			drawn *= 1.0 - 0.72 * seam;
			float vein = abs(vnoise3(wp * vec3(0.85, 0.6, 0.85) + (vnoise3(wp * 3.1) - 0.5) * 0.25 + 40.0) - 0.5);
			drawn = mix(drawn, vec3(1.45, 1.42, 1.36), (1.0 - smoothstep(0.003, 0.006 + px, vein)) * step(0.62, vnoise3(wp * 0.35 + 70.0)) * 0.6);
			drawn *= mix(1.0, 0.50, smoothstep(0.2, 0.8, damp));
		} else {                             // gravel: every pebble its own tone and its own rim
			float much = fract(marks) / 0.9;
			drawn *= mix(1.0, 0.45, damp);
			vec2 g = wp.xz * 17.0;
			vec2 home = floor(g);
			float near1 = 9.0;
			float near2 = 9.0;
			vec2 who = home;
			for (int gx = -1; gx <= 1; gx++) {
				for (int gz = -1; gz <= 1; gz++) {
					vec2 id = home + vec2(float(gx), float(gz));
					vec2 at = id + 0.5 + (vec2(h2(id), h2(id + 31.0)) - 0.5) * 0.8;
					float far = distance(g, at) / (0.75 + 0.5 * h2(id + 7.0));
					if (far < near1) {
						near2 = near1;
						near1 = far;
						who = id;
					} else {
						near2 = min(near2, far);
					}
				}
			}
			float show = step(h2(who + 3.0), much) * (1.0 - smoothstep(0.010, 0.045, px)) * (1.0 - damp);
			drawn *= mix(1.0, (0.62 + 0.75 * h2(who + 11.0)) * mix(0.45, 1.0, smoothstep(0.02, 0.22, near2 - near1)), show);
		}
		tone = drawn;
		// its grain, as fine as the skin and cloth of whoever stands before it: pits and crumbs, felt by the light
		float fine = 1.0 - smoothstep(0.006, 0.030, px);
		if (fine > 0.0) {
			float crumb = vnoise3(wp * vec3(46.0, 62.0, 46.0));
			float sand = vnoise3(wp * 131.0 + 5.0);
			float pit = mix(0.5, 0.65 * smoothstep(0.16, 0.42, crumb) + 0.35 * sand, fine);      // mostly sound, pitted here and there
			tone *= 0.84 + 0.28 * pit;
			vec3 ax = dFdx(VERTEX);
			vec3 ay = dFdy(VERTEX);
			vec3 r1 = cross(ay, NORMAL);
			vec3 r2 = cross(NORMAL, ax);
			float det = dot(ax, r1);
			vec3 up_hill = sign(det) * (dFdx(pit) * r1 + dFdy(pit) * r2);
			NORMAL = normalize(abs(det) * NORMAL - 0.0022 * up_hill);
		}
	}
	ALBEDO = rock_tone * tone * (1.0 - glow);
	EMISSION = COLOR.rgb * glow;
	ROUGHNESS = worked > 0.5 && abs(kind - 4.0) < 0.5 ? 0.55 : 0.94;      // forged things take a dull shine from a lamp
	if (rock) {
		ROUGHNESS = mix(0.94, 0.58, damp);
	}
}
