// The region's biome look (RegionBiomeLook, docs/cloud/l/LOOKS.md). Off unless a region page's material turns
// `region_look` on: Belorgard's materials never set it, so its ground and water draw exactly as before.
// look_map: one RGBA8 texel per few metres over the open pages: R = biome slot a, G = slot b, B = toward b, A = Belorgard.
// look_pal: one row per slot (+ Belorgard's default row last), linear colours: 0..87 material*4+shade, 88.. patch shades,
// 132.. strata, 140.. earth, 143 water shallow, 144 deep, 145 snow, 146/147 parameters, 148.. riser references.

uniform bool region_look = false;
uniform sampler2D look_map : filter_nearest, repeat_disable;
uniform sampler2D look_pal : filter_nearest, repeat_disable;
uniform vec4 look_rect = vec4(0.0, 0.0, 4.0, 1.0);   // origin x, origin z, metres per texel, texels a side
uniform int look_def_row = 0;
uniform float look_dither = 0.55;
uniform float look_grain = 1.5;

float lk_h(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float lk_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(lk_h(i), lk_h(i + vec2(1.0, 0.0)), f.x), mix(lk_h(i + vec2(0.0, 1.0)), lk_h(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec4 lk_pal(int row, int col) {
	return texelFetch(look_pal, ivec2(col, row), 0);
}

vec4 lk_texel(ivec2 i) {
	int n = int(look_rect.w);
	return texelFetch(look_map, clamp(i, ivec2(0), ivec2(n - 1)), 0);
}

// Slot s's target for a surface: face 0 = top of material ms, 1 = rock riser, 2 = earth riser, 3 = turf lip.
vec3 lk_slot(int s, int ms, int face, vec3 wp) {
	vec4 pb = lk_pal(s, 147);
	if (face == 1) {
		vec4 pa = lk_pal(s, 146);
		int cnt = max(int(pb.z + 0.5), 1);
		float band = floor(wp.y / max(pa.z, 0.25));
		int k = pa.w > 0.5 ? int(mod(band, float(cnt))) : int(lk_h(vec2(band, 3.7)) * float(cnt));
		return lk_pal(s, 132 + k).rgb;
	}
	if (face == 2) {
		return lk_pal(s, 140 + int(mod(floor(wp.y * 2.0), 3.0))).rgb;
	}
	if (face == 3) {
		return lk_pal(s, ms).rgb * 0.74;         // its own top, darker, as the mesher's lip
	}
	vec4 c = lk_pal(s, ms);
	float sc = max(pb.x, 0.5);
	vec2 wv = (vec2(lk_n(wp.xz / (sc * 1.7) + vec2(5.1, -2.3)), lk_n(wp.xz / (sc * 1.7) + vec2(-7.7, 4.4))) - 0.5) * 1.2;
	float m2 = lk_n(wp.xz / sc + vec2(0.3, -0.7) + wv) * 0.65 + lk_n(wp.xz / (sc * 0.37) + vec2(9.1, 3.3)) * 0.35;   // ragged, organic patches
	int mat = ms / 4;
	vec4 pa0 = lk_pal(s, 146);
	if (pa0.w > 0.5 && (mat == 12 || mat == 13)) {
		// Layered rock (badlands, desert, ash): bare tops take the band of their height, at the shade's tone.
		int cnt = max(int(pb.z + 0.5), 1);
		vec3 st = lk_pal(s, 132 + int(mod(floor(wp.y / max(pa0.z, 0.25)), float(cnt)))).rgb;
		vec3 lw = vec3(0.2126, 0.7152, 0.0722);
		float tone = dot(c.rgb, lw) / max(dot(lk_pal(s, mat * 4).rgb, lw), 0.0001);
		c.rgb = st * tone / 0.8 * 0.85;
	}
	vec4 pl = lk_pal(s, 88 + mat * 2);
	if (pl.a > 0.5) {
		c.rgb = mix(c.rgb, pl.rgb, smoothstep(0.62, 0.86, m2) * 0.45);
	}
	vec4 pd = lk_pal(s, 89 + mat * 2);
	if (pd.a > 0.5) {
		c.rgb = mix(c.rgb, pd.rgb, smoothstep(0.38, 0.14, m2) * 0.45);
	}
	vec3 col = c.rgb * (1.0 + (m2 - 0.5) * pb.y);
	if (c.a > 1.5 && pb.w > 0.5) {
		vec4 pa = lk_pal(s, 146);
		float sn = lk_n(wp.xz / 7.0);
		float f = smoothstep(pa.x - pa.y, pa.x + pa.y, wp.y + (sn - 0.5) * pa.y);
		col = mix(col, lk_pal(s, 145).rgb * (0.94 + 0.02 * float(3 - (ms - mat * 4))), f);
	}
	return col;
}

// The cell colour `base` (mesher colour with baked AO) recoloured for the biomes at wp. kind = UV.y (surface kind).
vec3 look_recolour(vec3 base, int ms, vec3 wp, vec3 nrm, float kind) {
	int face = 0;
	vec3 ref;
	if (nrm.y > 0.04) {
		int mat = ms / 4;
		// Setts, flags, kerb and yards are built work: Belorgard's own colours everywhere.
		if (mat == 7 || mat == 8 || mat == 17 || mat == 19 || mat == 20) {
			return base;
		}
		ref = lk_pal(look_def_row, ms).rgb;
	} else if (abs(nrm.y) <= 0.04 && kind - floor(kind + 0.05) > 0.1) {
		ref = lk_pal(look_def_row, ms).rgb;      // a small step: its own top's colour (VoxelTerrainMesher._emit_riser, soft)
	} else if (abs(nrm.y) <= 0.04 && kind > 1.5 && kind < 2.5) {
		face = 1;
		ref = lk_pal(look_def_row, 148).rgb;
	} else if (abs(nrm.y) <= 0.04 && kind > 5.5 && kind < 6.5) {
		face = 2;
		ref = lk_pal(look_def_row, 149).rgb;
	} else if (abs(nrm.y) <= 0.04 && kind > 9.5 && kind < 10.5) {
		face = 3;
		ref = lk_pal(look_def_row, ms).rgb * 0.74;
	} else {
		return base;
	}
	// The baked corner shade as a factor of the plain colour. Under MSAA a far terrace seen edge-on is shaded past its own
	// edge, where the interpolated colour runs off to black, blue or white: held to what the mesher can bake.
	vec3 shade_k = clamp(base / max(ref, vec3(0.0001)), vec3(face == 0 ? 0.35 : 0.2), vec3(face == 0 ? 1.15 : 2.2));
	base = shade_k * ref;
	vec2 g = (wp.xz - look_rect.xy) / look_rect.z - 0.5;
	ivec2 i0 = ivec2(floor(g));
	vec2 f = fract(g);
	float gn = -1.0;                             // the grain of a border, worked out where there is one
	// A slot's target is dear (patches, bands, snow) and the four texels nearly always ask for the same one: each is worked
	// out once, and only where it shows.
	int ka = -1;
	int kb = -1;
	vec3 ca = vec3(0.0);
	vec3 cb = vec3(0.0);
	vec3 acc = vec3(0.0);
	for (int c4 = 0; c4 < 4; c4++) {
		ivec2 o = ivec2(c4 & 1, c4 >> 1);
		vec4 tx = lk_texel(i0 + o);
		float wgt = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
		if (tx.a >= 1.0) {
			acc += base * wgt;                   // Belorgard's own ground
			continue;
		}
		int a = int(tx.r * 255.0 + 0.5);
		int b = int(tx.g * 255.0 + 0.5);
		float t = tx.b;
		float td = 0.0;
		if (a != b && t > 0.0) {
			if (gn < 0.0) {
				gn = lk_n(wp.xz / look_grain) * 0.7 + lk_h(floor(wp.xz * 2.0)) * 0.3;
			}
			td = clamp(t + (gn - 0.5) * look_dither * min(1.0, 8.0 * t * (1.0 - t)), 0.0, 1.0);
			td = smoothstep(0.25, 0.75, td);
		}
		vec3 tgt = vec3(0.0);
		for (int side = 0; side < 2; side++) {
			float share = side == 0 ? 1.0 - td : td;
			if (share <= 0.0) {
				continue;
			}
			int s = side == 0 ? a : b;
			if (s != ka && s != kb) {
				kb = ka;
				cb = ca;
				ka = s;
				ca = lk_slot(s, ms, face, wp);
			}
			tgt += (s == ka ? ca : cb) * share;
		}
		acc += mix(shade_k * tgt, base, tx.a) * wgt;
	}
	return acc;
}

// Water tints for the biomes at wp (shallow, deep), mixed toward the material's own where Belorgard holds. Returns
// (clarity 0..1, 1 where the biome has snow: its slack water freezes at the edge).
vec2 look_water(vec2 xz, inout vec3 shallow, inout vec3 deep) {
	vec2 g = (xz - look_rect.xy) / look_rect.z - 0.5;
	ivec2 i0 = ivec2(floor(g));
	vec2 f = fract(g);
	vec3 s_acc = vec3(0.0);
	vec3 d_acc = vec3(0.0);
	vec2 more = vec2(0.0);
	for (int c4 = 0; c4 < 4; c4++) {
		ivec2 o = ivec2(c4 & 1, c4 >> 1);
		vec4 tx = lk_texel(i0 + o);
		float wgt = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
		int a = int(tx.r * 255.0 + 0.5);
		int b = int(tx.g * 255.0 + 0.5);
		vec3 sh = mix(lk_pal(a, 143).rgb, lk_pal(b, 143).rgb, tx.b);
		vec4 da = lk_pal(a, 144);
		vec4 db = lk_pal(b, 144);
		vec3 dp = mix(da.rgb, db.rgb, tx.b);
		more += mix(vec2(mix(da.a, db.a, tx.b), mix(lk_pal(a, 147).w, lk_pal(b, 147).w, tx.b)), vec2(0.7, 0.0), tx.a) * wgt;
		s_acc += mix(sh, shallow, tx.a) * wgt;
		d_acc += mix(dp, deep, tx.a) * wgt;
	}
	shallow = s_acc;
	deep = d_acc;
	return more;
}
