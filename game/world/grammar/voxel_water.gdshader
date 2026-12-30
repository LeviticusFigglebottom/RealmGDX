shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, shadows_disabled, specular_schlick_ggx;
// Water, everywhere outdoors: WaterSurface's mesh (Belorgard, the region's pages), one material a place.
// The surface is smooth and alive: ripples carried along the current (two-phase, so they never stretch), a slow swell on
// slack water; its colour goes from a see-through shallow to the deep with the real depth; it takes the sky by the angle it is
// seen at, and the dark of the bank where it lies close under one. Foam is lace, not flecks: along the banks of fast water,
// behind piers, under the wheel and below a fall, and a thin lapping line where it thins out on the shore.
// The shore is drawn here too (COLOR.a 0): a soft skin of sand, mud and pebbles from the turf's edge down into the water,
// dark and shining where it is wet, lit by ripples where it lies under. Clear, murky (duckweed) and icy water come from the
// biome (region_look: the water's clarity, the snow flag), and so do the shore's colours.
// A falling face is the river's dark water in sliding streams with a glassy lip, white at its foot.
// Near the eye it reads the depth behind it: a swimmer or a stone close under the surface is seen, and goes with the depth over
// it. From below it is a bright window straight up and the river's own dark everywhere else (river_body.gdshaderinc).
// Vertex data: water_surface.gd.

global uniform vec3 sky_zenith;
global uniform vec3 sky_horizon;
global uniform vec4 sky_sun;
global uniform vec3 sun_dir;          // toward the sun

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

uniform vec3 deep_color : source_color = vec3(0.045, 0.150, 0.165);
uniform vec3 shallow_color : source_color = vec3(0.20, 0.38, 0.32);
uniform vec3 foam_color : source_color = vec3(0.86, 0.92, 0.93);
uniform vec3 shore_sand : source_color = vec3(0.60, 0.50, 0.33);      // VoxelTerrainMesher's sand, gravel and mud (water_material)
uniform vec3 shore_stone : source_color = vec3(0.46, 0.44, 0.41);
uniform vec3 shore_mud : source_color = vec3(0.27, 0.23, 0.16);
uniform vec3 shore_turf : source_color = vec3(0.35, 0.45, 0.18);
uniform float gain = 0.6;
uniform vec3 shore_wood : source_color = vec3(0.27, 0.31, 0.13);      // the floor of the home land's woods, down to the water there
uniform bool home_woods = false;     // Belorgard: where its woods lie (VoxelTerrainField._forest_floor, its numbers)
uniform vec3 stony = vec3(0.0, 0.0, -1.0);      // x, z, radius: a plunge pool, its bank stones and mud a man's height up
uniform float shore_gain = 0.5;      // voxel_terrain.gdshader's albedo_gain
uniform float sky_gain = 0.42;       // how much of the sky the surface gives back
uniform float clarity = 0.7;         // 0 a bog .. 1 a mountain tarn
uniform float pool_y = -1.6;         // the water level at the foot of the falls
uniform float fall_top_y = 10.95;    // the upper river
// The open country's river as the weather has it (RegionPager.set_river; COLOR.b: how much of it this water takes).
uniform float rise = 0.0;            // metres over the level it is drawn at
uniform float quicker = 1.0;         // the current against the one drawn
uniform float silt = 0.0;            // how brown it runs, 0..1
uniform vec3 silt_color : source_color = vec3(0.50, 0.38, 0.23);

#include "res://shaders/include/region_look.gdshaderinc"
#include "res://shaders/include/river_body.gdshaderinc"
#include "res://shaders/include/deck_shade.gdshaderinc"

varying vec3 wpos;
varying vec3 wnrm;
varying vec2 flow;
varying float up_m;
varying float brown;

float h21(vec2 p) {
	// Whole-number hash. The sine one gave a lattice corner another value from each of its cells (the driver folds `i + 1` into
	// the product, the last bit differs): the ripples broke along every cell, cracked plates under the eye.
	uvec2 u = uvec2(ivec2(round(p * 10.0)));
	uint n = u.x * 1597334673u ^ u.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	n = (n ^ (n >> 13u)) * 3266489917u;
	return float((n ^ (n >> 16u)) >> 8u) / 16777216.0;
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);      // no crease along the lattice: water shows every one
	ivec2 c = ivec2(i);                       // the step in whole numbers: added as floats, a compiler folds it into the hash, and the pattern jumped at the lattice
	return mix(mix(h21(vec2(c)), h21(vec2(c + ivec2(1, 0))), f.x), mix(h21(vec2(c + ivec2(0, 1))), h21(vec2(c + ivec2(1, 1))), f.x), f.y);
}

// The same, off the lattice's own lines (a turned noise shows no rows).
float tnoise(vec2 p) {
	return vnoise(mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p + vec2(3.7, -1.9));
}

// Ripples drawn out along the current: each of two sizes read twice, a little up and down the stream. (Turning the pattern's own
// axes to the current tore it wherever the current bends: from a boat it was a sheet of cracked plates.)
float ripple(vec2 p, vec2 dir) {
	vec2 d = dir * 0.16;
	return (tnoise((p + d * 1.6) * 1.7) + tnoise((p - d * 1.6) * 1.7)) * 0.32 + (vnoise((p + d) * 4.3 + 4.1) + vnoise((p - d) * 4.3 + 4.1)) * 0.18;
}

// How far a point lies from the border between the two nearest of a scatter of bubbles, which breathe with `t`.
float cell_edge(vec2 p, float t) {
	vec2 i = floor(p);
	float f1 = 9.0;
	float f2 = 9.0;
	for (int k = 0; k < 9; k++) {
		vec2 c = i + vec2(float(k % 3 - 1), float(k / 3 - 1));
		vec2 o = 0.5 + 0.42 * sin(t + 6.283 * vec2(h21(c), h21(c + vec2(17.3, 5.1))));
		float d = length(c + o - p);
		if (d < f1) {
			f2 = f1;
			f1 = d;
		} else {
			f2 = min(f2, d);
		}
	}
	return f2 - f1;
}

// Foam: a net of bubbles, thin threads where there is little of it, closing up into a sheet as `amount` grows.
float lace(vec2 p, float amount) {
	vec2 w = p + (vec2(tnoise(p * 1.3), tnoise(p * 1.3 + 9.0)) - 0.5) * 0.5;
	float k = clamp(amount * 1.5 - (1.0 - tnoise(p * 0.8)) * 0.9, 0.0, 1.2);
	if (k < 0.02) {
		return 0.0;
	}
	float net = 1.0 - smoothstep(k * 0.23, k * 0.42 + 0.02, cell_edge(w * 3.4, 0.0));
	if (k > 0.35) {
		net = max(net, (1.0 - smoothstep(k * 0.21, k * 0.38 + 0.02, cell_edge(w * 8.3 + 7.0, 1.0))) * smoothstep(0.35, 0.8, k));
	}
	return net * smoothstep(0.02, 0.12, k);
}

// Foam along a slow bank: soft scraps and beads of it where it gathers, none for long stretches. A net there read as cracks in glass.
float scraps(vec2 p, float amount) {
	vec2 w = p + (vec2(tnoise(p * 1.1), tnoise(p * 1.1 + 9.0)) - 0.5) * 0.6;
	float where = smoothstep(0.50, 0.72, tnoise(p * 0.45 + 21.0));
	float body = tnoise(w * 3.1) * 0.6 + vnoise(w * 8.7 + 5.0) * 0.4;
	float bead = smoothstep(0.02, 0.10, cell_edge(w * 9.0, 0.0));      // bubbles, close together
	float t = 0.80 - amount * 0.36;
	return smoothstep(t, t + 0.16, body) * where * mix(0.55, 0.95, bead);
}

// Foam on a run of fast water: threads and patches drawn out down the stream, never a net (a net there is cracked ice).
float threads(vec2 p, vec2 dir, float amount) {
	vec2 d = dir * 0.20;
	float n = (tnoise((p - d * 1.5) * 3.6) + tnoise((p - d * 0.5) * 3.6) + tnoise((p + d * 0.5) * 3.6) + tnoise((p + d * 1.5) * 3.6)) * 0.25;
	n = mix(n, (vnoise((p - d * 0.6) * 9.0) + vnoise((p + d * 0.6) * 9.0)) * 0.5, 0.28);
	float t = 0.74 - amount * 0.34;
	return smoothstep(t, t + 0.09, n);
}

// Light gathered by ripples on a bed: a bright net that drifts and breathes.
float caustic(vec2 p) {
	vec2 w = p + (vec2(tnoise(p * 0.9 + TIME * 0.11), tnoise(p * 0.9 - TIME * 0.09 + 5.0)) - 0.5) * 0.9;
	float e = 1.0 - smoothstep(0.0, 0.35, cell_edge(w * 1.5, TIME * 0.7));
	return e * e * (0.4 + 0.6 * tnoise(p * 1.1));
}

void vertex() {
	if (COLOR.a < 0.5) {
		VERTEX.y += 0.02;                // the shore's skin lies on the ground, not in it: where the two were level it broke into rings of dots
	}
	up_m = rise * COLOR.b;
	brown = silt * COLOR.b;
	if (COLOR.a >= 0.5) {
		VERTEX.y += up_m;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = NORMAL;
	flow = UV2 * mix(1.0, quicker, COLOR.b);
}

void fragment() {
	vec3 sc_ = shallow_color;
	vec3 dc_ = deep_color;
	float clear = clarity;
	float icy = 0.0;
	if (region_look && !(look_home_only && look_home_row < 0)) {
		vec2 more = look_water(wpos, sc_, dc_);   // region water only (RegionBiomeLook)
		clear = more.x;
		icy = more.y;
	}
	float weeds = clear;
	if (brown > 0.0) {                                // the earth it carries: nobody sees its bed
		sc_ = mix(sc_, silt_color, brown * 0.85);
		dc_ = mix(dc_, silt_color * 0.72, brown * 0.9);
		clear = mix(clear, 0.08, brown);
	}
	float churn = COLOR.g;
	vec3 col = dc_;
	float alpha = 1.0;
	float rough = 0.30;
	float spec = 0.42;
	vec3 glow = vec3(0.0);
	float dist = length(VERTEX);
	float near = 1.0 - smoothstep(25.0, 120.0, dist);
	float lapping = 0.035 * sin(TIME * 0.8 + vnoise(wpos.xz * 0.35) * 12.0) + 0.02 * sin(TIME * 1.7 + wpos.x * 0.6 + wpos.z * 0.45);
	if (COLOR.a < 0.5) {
		// ---- the shore. UV.x metres over the water, UV.y how much of it covers the ground.
		float over = UV.x - up_m;
		float n1 = vnoise(wpos.xz * 0.9);
		float n2 = vnoise(wpos.xz * 3.7 + 13.0);
		vec3 sand = shore_sand;
		vec3 stone = shore_stone;
		vec3 mud = shore_mud;
		vec3 turf = shore_turf;
		float wood = 0.0;
		if (home_woods && max(abs(wpos.x), abs(wpos.z)) < 256.0) {
			float moss = max(smoothstep(58.0, 108.0, wpos.x) * smoothstep(74.0, 122.0, wpos.z), max(smoothstep(85.0, 140.0, -wpos.z) * 0.85, smoothstep(115.0, 165.0, -wpos.x) * 0.8));
			wood = smoothstep(-0.08, 0.08, moss - 0.30 - 0.45 * vnoise(wpos.xz * 0.07 + vec2(-3.0, 8.0)) + (n2 - 0.5) * 0.1);
			turf = mix(turf, shore_wood, wood);
		}
		float rocky = 1.0 - smoothstep(stony.z * 0.7, max(stony.z, 0.01), distance(wpos.xz, stony.xy) + (n1 - 0.5) * 6.0);
		float white = 0.0;                   // the snow on that turf
		if (region_look) {
			vec3 up1 = vec3(0.0, 1.0, 0.0);
			sand = look_recolour(lk_pal(look_def_row, 41).rgb, 41, wpos, up1, 6.0);
			stone = look_recolour(lk_pal(look_def_row, 37).rgb, 37, wpos, up1, 2.0);
			mud = look_recolour(lk_pal(look_def_row, 45).rgb, 45, wpos, up1, 6.0);
			turf = look_ground(lk_pal(look_def_row, wood > 0.5 ? 13 : 1).rgb, wood > 0.5 ? 13 : 1, wpos, wnrm.y > 0.3 ? wnrm : up1, 10.0, 0.05, lk_trodden(0), white);     // as steep as it is: like the ground beside it
			// Snow that faces a high sun is held back as voxel_terrain.gdshader holds it.
			float over_sun = max(dot(wnrm, sun_dir), 0.0) / max(sun_dir.y, 0.2) - 1.0;
			turf *= 1.0 - white * smoothstep(0.3, 0.6, sun_dir.y) * (1.0 - 1.0 / (1.0 + 0.9 * max(over_sun, 0.0)));
		}
		sand = mix(sand, stone * 0.92 + mud * 0.10, 0.38 + 0.3 * n1);          // river sand: grey grit in it
		// A beach (COLOR.r: a lake's shore, the inside of a bend) is sand with a drift of pebbles along the wash. Any other bank
		// is turf to the water's edge, then a strip of mud with stones in it.
		float beach = smoothstep(0.35, 0.65, COLOR.r + (n1 - 0.5) * 0.45);
		vec3 bank_c = mix(mud * 1.15, mud * 0.80, smoothstep(0.1, -0.5, over)) * (0.86 + 0.28 * n2);
		vec3 sand_c = mix(sand, mud, clamp(smoothstep(-0.05, -0.7, over + (n1 - 0.5) * 0.3) * 0.8 + smoothstep(0.45, 0.75, n1) * 0.35, 0.0, 1.0)) * (0.90 + 0.20 * n2);
		vec3 bed = mix(bank_c, sand_c, beach);
		float drift = smoothstep(0.30, 0.62, tnoise(wpos.xz * 0.33 + 40.0)) * smoothstep(0.5, 0.15, over) * smoothstep(-1.1, -0.2, over);
		drift = max(drift, rocky * smoothstep(1.5, 0.7, over + (n1 - 0.5) * 0.5) * smoothstep(-0.8, -0.1, over) * (0.45 + 0.55 * n2));
		vec2 bump = vec2(0.0);
		float peb = 0.0;
		if (dist < 45.0) {
			for (int lay = 0; lay < 2; lay++) {
				float sz = lay == 0 ? 0.44 : 0.18;      // one size of lattice: one that went with the beach swept the stones into rings of dots
				vec2 g = (wpos.xz + (vec2(tnoise(wpos.xz * 5.0), tnoise(wpos.xz * 5.0 + 7.0)) - 0.5) * 0.10) / sz + float(lay) * 17.0;
				vec2 c0 = floor(g);
				for (int k = 0; k < 4; k++) {
					vec2 c1 = c0 + vec2(float(k & 1), float(k >> 1)) - step(fract(g), vec2(0.5));
					float r = h21(c1 + 3.0);
					vec2 off = (vec2(h21(c1 + 7.0), h21(c1 + 9.0)) - 0.5) * 0.5 + 0.5;
					float turn = h21(c1 + 13.0) * 3.14;
					vec2 d = g - c1 - off;
					d = vec2(d.x * cos(turn) - d.y * sin(turn), (d.x * sin(turn) + d.y * cos(turn)) * (1.15 + 0.7 * r));
					float rad = (0.22 + 0.24 * r) * mix(1.15, 0.72, beach);
					float l = length(d);
					float on = step(h21(c1 + 1.0), drift * (lay == 0 ? 0.65 : 0.85) + 0.02) * (1.0 - smoothstep(rad * 0.86, rad, l));
					if (on > 0.0) {
						// A stone, not a bead: its own grey or brown, mottled, darker round its foot, a low flat back.
						vec3 st = mix(stone, mud * 1.6, h21(c1 + 31.0) * 0.45) * (0.62 + 0.55 * h21(c1 + 21.0)) * (0.88 + 0.24 * tnoise(wpos.xz * 22.0));
						bed = mix(bed, st * mix(0.62, 1.0, smoothstep(rad, rad * 0.62, l)), on);
						bump = mix(bump, d / rad * 0.26 * smoothstep(rad * 0.35, rad, l), on);
						peb = max(peb, on);
					}
				}
			}
			bump *= 1.0 - smoothstep(20.0, 45.0, dist);
		}
		// The bank's own turf hangs down over the top of it.
		float grown = smoothstep(0.0, 0.16, over - mix(0.07, 0.36, beach) - rocky * 0.75 + (n1 - 0.5) * mix(0.16, 0.40, beach) + (n2 - 0.5) * 0.14);
		// Where feet go down to the water (COLOR.g) it is trodden off: earth, damp below and dry above, with a ragged edge.
		float trod = smoothstep(0.30, 0.62, COLOR.g + (n1 - 0.5) * 0.35 + (n2 - 0.5) * 0.30);
		vec3 earth = mix(mud * 0.90, mud * 1.10 + vec3(0.055, 0.022, 0.0), smoothstep(0.2, 1.3, over + (n1 - 0.5) * 0.6)) * (0.80 + 0.34 * n2);
		bed = mix(bed, earth, trod * (1.0 - peb) * smoothstep(-0.1, 0.15, over));
		bed = mix(bed, turf * (0.80 + 0.34 * n2) * (0.88 + 0.24 * h21(floor(wpos.xz * 8.0))), grown * (1.0 - peb) * (1.0 - trod));
		col = bed;
		float wash = lapping + 0.05;
		float wet = 1.0 - smoothstep(wash, wash + 0.20 + 0.10 * n2, over);
		float shine = wet * (1.0 - 0.9 * peb) * (1.0 - smoothstep(wash - 0.01, wash + 0.09, over));
		col *= mix(1.0, 0.46, wet);
		rough = mix(0.95, mix(mix(0.62, 0.30, shine), 0.7, peb), wet);
		spec = mix(0.2, 0.42, wet) * (1.0 - 0.6 * peb);
		spec *= smoothstep(-0.06, 0.0, over);            // what the water covers does not glare through it
		// The last wash's edge: a thread of foam left on the sand, gone again.
		float line = smoothstep(0.022, 0.0, abs(over - wash - 0.012 + (n2 - 0.5) * 0.03)) * step(0.0, over);
		col = mix(col, foam_color, line * 0.5 * near * smoothstep(0.38, 0.62, tnoise(wpos.xz * 1.1 + TIME * 0.04)));
		if (over < 0.0) {
			col *= 1.0 + caustic(wpos.xz) * 1.3 * clear * near * smoothstep(0.0, -0.08, over);
		}
		vec3 nn = normalize(wnrm + vec3(bump.x, 0.0, bump.y));
		NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
		// Ragged where the turf takes over.
		alpha = smoothstep(0.32, 0.62, UV.y + (n2 - 0.5) * 0.5 + (h21(floor(wpos.xz * 14.0)) - 0.5) * 0.16);
		if (icy > 0.0) {
			// Rime where the ice meets the bank, a hand or two high; above it lies what snow the land has. (It went up the whole bank,
			// white in a land without snow, and `icy` is 2 in deep winter: mixed past white it burnt out.)
			float up_bank = over + (n1 - 0.5) * 0.2 + (n2 - 0.5) * 0.08;
			col = mix(col, vec3(0.78, 0.84, 0.88), min(icy, 1.0) * smoothstep(0.02, 0.14, up_bank) * (1.0 - smoothstep(0.16, 0.50, up_bank)) * 0.8);
		}
		if (alpha < 0.02) {
			discard;
		}
		ALBEDO = col * shore_gain;
		float drowned = wpos.y - over - CAMERA_POSITION_WORLD.y;
		if (over < 0.0 && drowned > 0.0) {                 // the eye is under too: the river lies between
			vec3 left = river_left(dist, clear);
			ALBEDO *= left;
			glow = river_glow(sc_, dc_, drowned) * (1.0 - left);
			spec = 0.0;
			rough = 1.0;
		}
	} else if (abs(wnrm.y) < 0.5) {
		// ---- a falling face. UV.x is the height it lands at, UV.y the lip it pours from: streams that slide down at their own
		// pace, lighter and darker, white threads among them, a glassy curl at the lip and foam where it lands.
		float foot_y = UV.x + up_m;
		float lip_y = UV.y + up_m;
		float tall = max(lip_y - foot_y, 0.25);
		float from_foot = wpos.y - foot_y;
		float from_lip = lip_y - wpos.y;
		float across = wpos.x + wpos.z;
		float pace = 2.2 + 1.4 * vnoise(vec2(across * 0.9, 3.0));
		float st = vnoise(vec2(across * 5.0, wpos.y * 0.9 + TIME * pace)) * 0.6 + vnoise(vec2(across * 12.0, wpos.y * 1.7 + TIME * pace * 1.3)) * 0.4;
		col = mix(dc_ * 1.05, mix(dc_, sc_, 0.7), st);
		float fallen = clamp(from_lip / tall, 0.0, 1.0);
		col = mix(col, foam_color * 0.9, smoothstep(0.86 - 0.42 * fallen, 1.02 - 0.42 * fallen, st));
		col = mix(col, mix(sc_, foam_color, 0.25) * 1.2, (1.0 - smoothstep(0.05, 0.22, from_lip)) * 0.8);
		float boil = vnoise(vec2(across * 3.0, TIME * 2.6)) * 0.35 + vnoise(vec2(across * 8.0, TIME * 4.0)) * 0.2;
		float foam_h = clamp(tall * 0.16, 0.08, 0.8) + boil * min(tall, 1.0);
		col = mix(col, vec3(0.93, 0.95, 0.95), 1.0 - smoothstep(foam_h * 0.6, foam_h + 0.05, from_foot));
		rough = 0.35;
		ALBEDO = col * gain;
	} else {
		// ---- the water. COLOR.r its depth, less than nothing where the shore stands over it.
		float metres = COLOR.r * 3.0 - 0.6 + up_m;
		float bank = UV.x + up_m * 2.5;                      // it has gone up the bank by about so much
		float sp = length(flow);
		float run = smoothstep(0.08, 0.9, sp);
		vec2 dir = sp > 0.03 ? flow / sp : vec2(0.8, 0.6);
		vec2 q = wpos.xz;
		float brim = metres + lapping * (1.0 - 0.5 * run);
		if (brim <= 0.0) {
			discard;
		}
		// The current, in two phases half a turn apart: each is carried on, fades out and starts again.
		float period = 1.1;
		float t0 = TIME / period + vnoise(q * 0.13);
		float p0 = fract(t0);
		float p1 = fract(t0 + 0.5);
		float w1 = abs(p0 * 2.0 - 1.0);
		vec2 a0 = q - flow * 0.8 * (p0 - 0.5) * period;
		vec2 a1 = q - flow * 0.8 * (p1 - 0.5) * period + vec2(17.3, 9.1);
		const float EP = 0.11;
		float c0 = mix(ripple(a0, dir), ripple(a1, dir), w1);
		vec2 grad = vec2(mix(ripple(a0 + vec2(EP, 0.0), dir), ripple(a1 + vec2(EP, 0.0), dir), w1) - c0,
			mix(ripple(a0 + vec2(0.0, EP), dir), ripple(a1 + vec2(0.0, EP), dir), w1) - c0) / EP;
		// Under the ripples a slow broad swell, metres long, from three sides; over them the skin of the wind, in patches.
		float gust = smoothstep(0.35, 0.75, tnoise(q * 0.06 + vec2(TIME * 0.05, 0.0)));
		vec2 lean = (vec2(tnoise(q * 0.21 + TIME * 0.06), tnoise(q * 0.21 + vec2(31.0, -TIME * 0.05))) - 0.5) * 2.0;
		vec2 swell = vec2(0.80, 0.60) * cos(dot(q, vec2(0.80, 0.60)) * 0.9 + lean.x * 2.0 + TIME * 0.7) + vec2(-0.45, 0.89) * cos(dot(q, vec2(-0.45, 0.89)) * 1.4 + lean.y * 2.0 - TIME * 0.9)
			+ vec2(0.99, -0.12) * cos(dot(q, vec2(0.99, -0.12)) * 2.3 - lean.x * 1.5 + TIME * 1.3) * 0.6;
		vec2 fine = vec2(tnoise(q * 5.0 + vec2(TIME * 0.6, 0.0)), tnoise(q * 5.0 + vec2(9.0, TIME * 0.5))) - 0.5;
		// Close under the eye the ripples lie down: seen from a boat they were cracked plates.
		float close = mix(0.35, 1.0, smoothstep(1.0, 11.0, dist));
		vec2 tilt = grad * mix(0.030, 0.085, run) * (1.0 + 1.4 * churn) * close + swell * mix(0.020, 0.016, run) + lean * 0.022
			+ fine * (0.05 + 0.10 * gust) * (1.0 - smoothstep(12.0, 50.0, dist));
		tilt *= mix(0.4, 1.0, near);
		vec3 up_v = normalize((VIEW_MATRIX * vec4(normalize(vec3(-tilt.x, 1.0, -tilt.y)), 0.0)).xyz);
		// How deep it looks: clear water shows its bed, murky water hides it within a hand.
		float body = 1.0 - exp(-max(metres, 0.0) * mix(5.0, 1.25, clear));
		col = mix(sc_, dc_, 1.0 - exp(-max(metres, 0.0) * mix(2.6, 0.95, clear)));
		col *= 1.0 + (c0 - 0.5) * mix(0.15, 0.42, run) * near * close;                       // the backs and hollows of the ripples
		float ndv = clamp(dot(up_v, VIEW), 0.0, 1.0);
		float fres = 0.02 + 0.98 * pow(1.0 - ndv, 4.5);
		vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, up_v), 0.0)).xyz;
		vec3 sky = mix(sky_horizon, sky_zenith, sqrt(clamp(rd.y, 0.0, 1.0)));
		// Under a bank it mirrors the bank: dark, and a little of the ground's colour.
		float shade = mix(0.40, 1.0, smoothstep(0.2, 3.2, bank + tilt.x * 4.0));
		glow = sky * fres * shade * sky_gain;
		alpha = max(mix(0.05, 0.97, body), fres * 0.85);
		alpha *= smoothstep(0.0, 0.05, brim);
		// Foam.
		float c4 = churn * churn;
		float want = c4 * 1.25;
		want = max(want, (1.0 - smoothstep(0.0, 0.10 + 0.30 * run, brim)) * mix(0.42, 0.95, run));       // along the soft shore
		want = max(want, (1.0 - smoothstep(0.05, 0.45, bank)) * step(0.35, metres) * run * 0.9);          // along a wall
		float foam = 0.0;
		if (want > 0.02) {
			float fast = smoothstep(0.35, 0.95, run);
			if (fast < 0.99) {
				float much = smoothstep(0.55, 0.95, want);          // only where the water boils is there enough of it for a sheet with holes
				foam = much > 0.0 ? mix(lace(a0, want), lace(a1, want), w1) * much : 0.0;
				foam += much < 1.0 ? mix(scraps(a0, want), scraps(a1, want), w1) * (1.0 - much) : 0.0;
				foam *= 1.0 - fast;
			}
			if (fast > 0.01) {
				foam += mix(threads(a0, dir, want), threads(a1, dir, want), w1) * fast;
			}
			foam *= smoothstep(0.10, 0.42, want);                                                   // a little foam is a faint patch, not white scratches
			foam = max(foam, smoothstep(1.0, 1.35, want) * 0.75);
		}
		foam *= mix(0.45, 1.0, near);
		// The brim itself: the thin bright edge of a lap.
		foam = max(foam, smoothstep(0.035, 0.010, brim) * 0.5 * near);
		if (icy > 0.0) {
			// Shore ice on slack water: plates with dark cracks, thinning out where the current runs.
			// In a land of deep winter (2) the ice is laid out beforehand (VoxelOverworld._ice_at, UV.y): a thin shelf along both banks,
			// ice that bears where no current runs, and down the open channel between them come floes.
			float deep_cold = clamp(icy - 1.0, 0.0, 1.0);
			float cold = min(icy, 1.0) * (1.0 - smoothstep(0.25, 0.7, sp)) * (1.0 - smoothstep(1.2, 3.4, bank + (vnoise(q * 0.5) - 0.5) * 2.5));
			float plate = max(smoothstep(0.42, 0.48, cold) * (1.0 - deep_cold), deep_cold * smoothstep(0.20, 0.28, UV.y + (tnoise(q * 1.3) - 0.5) * 0.14));
			if (deep_cold > 0.0) {
				float d0 = fract(TIME / 48.0);            // in two phases as the current is, so that a bend never tears them
				float d1 = fract(TIME / 48.0 + 0.5);
				vec2 f0 = (q - dir * (d0 - 0.5) * 14.0) * 0.42;
				vec2 f1 = (q - dir * (d1 - 0.5) * 14.0) * 0.42 + 23.0;
				float floe = max(tnoise(f0) * 0.8 + 0.2 * tnoise(f0 * 3.1) - abs(d0 * 2.0 - 1.0) * 0.4, tnoise(f1) * 0.8 + 0.2 * tnoise(f1 * 3.1) - abs(d1 * 2.0 - 1.0) * 0.4);
				plate = max(plate, deep_cold * smoothstep(0.60, 0.62, floe));
			}
			// Where it bears (VoxelOverworld._ice_at) it is white, with old snow blown over it in drifts and few cracks; thin ice is grey.
			float hard = deep_cold * smoothstep(0.70, 0.80, UV.y);
			plate = max(plate, hard);
			float crack = (1.0 - smoothstep(0.0, 0.05, abs(vnoise(q * 0.8 + 40.0) - 0.5))) * (1.0 - 0.7 * hard);
			col = mix(col, mix(vec3(0.62, 0.74, 0.80), vec3(0.20, 0.32, 0.38), crack * 0.7) * (0.90 + 0.12 * vnoise(q * 3.0)), plate);
			col = mix(col, vec3(0.86, 0.90, 0.94), hard * (0.35 + 0.6 * smoothstep(0.42, 0.62, vnoise(q * 0.35) * 0.7 + vnoise(q * 1.7) * 0.3)));
			alpha = mix(alpha, 0.95, plate);
			glow *= mix(1.0, 0.35, plate);
			foam *= 1.0 - plate;
			up_v = normalize(mix(up_v, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, plate));
		}
		if (weeds < 0.45) {
			// Duckweed on still bog water, in rafts that gather to the banks.
			float th = 0.56 + 0.10 * smoothstep(0.5, 3.0, bank) + 0.35 * run;
			float weed = smoothstep(th, th + 0.03, vnoise(q * 0.55 + vec2(TIME * 0.006, 0.0)) * 0.7 + vnoise(q * 2.1) * 0.3)
				* smoothstep(0.45, 0.3, weeds) * (1.0 - brown);
			col = mix(col, vec3(0.13, 0.20, 0.045) * (0.7 + 0.6 * vnoise(q * 9.0)), weed);
			alpha = mix(alpha, 0.98, weed);
			glow *= 1.0 - weed * 0.9;
			rough = mix(rough, 0.9, weed);
		}
		col = mix(col, foam_color, foam * 0.92);
		alpha = mix(alpha, 0.96, foam);
		glow *= 1.0 - foam * 0.85;
		float under_eye = wpos.y - CAMERA_POSITION_WORLD.y;
		if (under_eye > 0.0) {
			// From below: the sky through a round window overhead, its rim bright and broken by the ripples; past it the
			// surface gives back the dark of the river.
			vec3 ray = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
			float up_r = ray.y + dot(tilt, ray.xz) * 1.6;
			float window = smoothstep(0.56, 0.74, up_r);
			float rim = smoothstep(0.50, 0.62, up_r) * (1.0 - smoothstep(0.64, 0.80, up_r));
			vec3 body_c = river_glow(sc_, dc_, under_eye);
			vec3 left = river_left(dist, clear);
			vec3 back = body_c * (0.80 + 0.9 * (c0 - 0.5)) + body_c * rim * 0.9 + foam_color * foam * body_c;
			float through = window * (1.0 - foam * 0.8);
			vec3 seen = back * left * (1.0 - through) + body_c * (1.0 - left);
			alpha = 1.0 - through * dot(left, vec3(0.3333)) * 0.9;
			glow = seen / max(alpha, 0.05);
			col = vec3(0.0);
			foam = 1.0;
		} else if (dist < 45.0) {
			// What stands between the surface and the bed is as deep as itself, not as the bed under it. (The bed's own steps stand
			// up to 0.4 m over the smooth depth of the vertices: they are bed, or a grey sheet with a hard edge lies in the river.)
			vec4 bp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_tex, SCREEN_UV).r, 1.0);
			bp.xyz /= bp.w;
			float dv = wpos.y - (INV_VIEW_MATRIX * vec4(bp.xyz, 1.0)).y;
			float seen_m = max(dv, (length(bp.xyz) - dist) * 0.35) * mix(3.2, 1.0, smoothstep(0.2, 0.65, clear));
			float thing = smoothstep(0.45, 0.85, metres - dv) * (1.0 - smoothstep(30.0, 45.0, dist)) * (1.0 - foam);
			// A quarter of the river's colour at once, half of it half a metre down, gone by two and a half: a man treading water
			// stands in it and not on it. Where it cuts him foam laps, broken and never at rest.
			float over_it = 0.26 * smoothstep(0.0, 0.05, seen_m) + 0.50 * (1.0 - exp(-seen_m * 3.0)) + 0.21 * smoothstep(1.4, 2.6, seen_m);
			alpha = mix(alpha, min(alpha, max(over_it, fres * 0.85) * smoothstep(0.0, 0.05, brim)), thing);
			float lace = tnoise(wpos.xz * 13.0 + vec2(TIME * 0.5, -TIME * 0.3)) * 0.6 + vnoise(wpos.xz * 37.0 - vec2(TIME * 0.8, TIME * 0.4)) * 0.4;
			float cut = thing * near * smoothstep(0.0, 0.006, dv) * (1.0 - smoothstep(0.008, mix(0.012, 0.11, lace * lace), dv)) * smoothstep(0.40, 0.62, lace) * 0.6;
			col = mix(col, foam_color, cut);
			alpha = max(alpha, cut);
		}
		rough = mix(mix(0.26, 0.36, run) + 0.22 * smoothstep(20.0, 90.0, dist), 0.7, foam);
		spec = under_eye > 0.0 ? 0.0 : 0.32;                         // the sun on it is a scatter of glints, not one hot plate
		NORMAL = up_v;
		ALBEDO = col * gain;
	}
	float decked = under_deck(wpos.xz);
	glow *= 1.0 - 0.85 * decked;                        // under a jetty it mirrors the boards
	ALBEDO *= 1.0 - 0.5 * decked;
	AO = 1.0 - 0.6 * decked;
	EMISSION = glow;
	ALPHA = alpha;
	ROUGHNESS = rough;
	SPECULAR = spec;
	METALLIC = 0.0;
}
