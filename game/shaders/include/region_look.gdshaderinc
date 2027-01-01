// The region's biome look (RegionBiomeLook, docs/cloud/l/LOOKS.md). Off unless a region page's material turns
// `region_look` on: Belorgard's materials never set it, so its ground and water draw exactly as before.
// look_map: one RGBA8 texel per few metres over the open pages: R = biome slot a, G = slot b, B = toward b, A = Belorgard.
// look_pal: one row per slot (+ Belorgard's default row last), linear colours: 0..87 material*4+shade, 88.. patch shades,
// 132.. strata, 140.. earth, 143 water shallow, 144 deep, 145 snow, 146/147 parameters, 148.. riser references, 151 the bare
// skin (grass, ripples, cracks, ice), 152 how the beds lie (tilt, warp, uneven, dirt), 153 (snow least, most, wet
// hollows, scars of bare rock in the turf), 154 dirt (alpha: how far open ground takes the colour of the bed under it).

uniform bool region_look = false;
uniform sampler2D look_map : filter_nearest, repeat_disable;
uniform sampler2D look_pal : filter_nearest, repeat_disable;
uniform vec4 look_rect = vec4(0.0, 0.0, 4.0, 1.0);   // origin x, origin z, metres per texel, texels a side
uniform int look_def_row = 0;                         // Belorgard's own tables: what every baked colour is measured by
uniform int look_home_row = -1;                       // the row Belorgard's basin is drawn in where the world's climate is not its own; -1 = look_def_row's, as baked
uniform int look_base_row = -1;                       // Belorgard in its own climate: it keeps its own colours, and only its snow is read, from this row; -1 = none
uniform bool look_home_only = false;                  // Belorgard's own chunks: no map is read, all of it lies in look_home_row
uniform float look_dither = 0.55;
uniform float look_grain = 1.5;

// The lattice is wrapped at 1024 cells before the sine: far out in the country a fine pattern asked it for the sine of millions,
// which no card promises to know, and the finest grain and frayed rims went flat there.
float lk_h(vec2 p) {
	p -= 1024.0 * floor(p / 1024.0);
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// The same for a corner of the lattice, in whole numbers up to the one product under the sine. Four dot products of the same corner, asked from
// the four cells round it, may each be rounded in their own order, and at a sine of hundreds of thousands the last bit is the whole
// answer: the pattern jumped along the lattice, and patches of turf lay there cut out with a ruler.
float lk_hc(ivec2 c) {
	c &= ivec2(1023);
	return fract(sin(float(c.x * 1271 + c.y * 3117) * 0.1) * 43758.5453);
}

float lk_n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	ivec2 c = ivec2(i);
	return mix(mix(lk_hc(c), lk_hc(c + ivec2(1, 0)), f.x), mix(lk_hc(c + ivec2(0, 1)), lk_hc(c + ivec2(1, 1)), f.x), f.y);
}

vec4 lk_pal(int row, int col) {
	return texelFetch(look_pal, ivec2(col, row), 0);
}

vec4 lk_texel(ivec2 i) {
	int n = int(look_rect.w);
	return texelFetch(look_map, clamp(i, ivec2(0), ivec2(n - 1)), 0);
}

// Where snow drifts and where the wind keeps the ground bare, 0..1. Plain sines, so that a tree asks the very same drift
// (RegionBiomeLook.drift_at): the two must stay alike.
uniform float snow_thins = 0.0;       // 1 (ground 4 and newer): a drift runs out in tongues along the wind; 0: in a speckle of its own grain

float lk_drift(vec2 p) {
	return 0.5 + 0.22 * sin(p.x * 0.115 + 2.1 * sin(p.y * 0.047 + 0.6)) + 0.19 * sin(p.y * 0.141 + 1.8 * sin(p.x * 0.063 + 2.0))
		+ 0.11 * sin((p.x + p.y) * 0.33 + 1.3 * sin(p.x * 0.21 - p.y * 0.17));
}

// Snow that no summer takes, low down as well: a land of ice, and a home in deep winter.
bool lk_snow_stays(int s) {
	return lk_pal(s, 151).w > 0.3 || lk_pal(s, 147).w > 1.5;
}

// How far the weather's snow `r` (0..1, WeatherActs.snow01: feet feel it from 0.12, at 0.75 it is deep) covers the ground at height
// y, 0..1: the heights under the land's true line get theirs first and lose it last (RegionBiomeLook.snow_laid).
float lk_snow_laid(float r, float y, float line) {
	return pow(clamp((r - 0.03 + 0.3 * smoothstep(line - 160.0, line, y) * smoothstep(0.0, 0.15, r)) / 0.72, 0.0, 1.0), 0.7);
}

// Whether slot s's snow lies anywhere now: the land has a line of its own, or the weather has laid some.
bool lk_snowed(int s) {
	vec4 now = lk_pal(s, 155);
	return lk_pal(s, 147).w > 0.5 || (now.a > 0.5 && now.r > 0.04);
}

// How much of slot s's ground snow covers at p, before drifts: more the higher the land, less on a steep bank. Not by
// the cover: a cell of litter beside a cell of turf cut the drift off along its own square edge.
float lk_snow_much(int s, float y, float steep) {
	vec4 pa = lk_pal(s, 146);
	vec2 sw = lk_pal(s, 153).rg;
	float high = smoothstep(pa.x - pa.y, pa.x + pa.y, y);
	float much = mix(sw.x, sw.y, high);
	vec4 now = lk_pal(s, 155);                 // what the weather has laid there (WeLandSnow): snow, wet, river, told
	if (now.a > 0.5) {
		much = max(lk_snow_stays(s) ? much : sw.y * high, sw.y * lk_snow_laid(now.r, y, pa.x));
	}
	return much - 1.1 * smoothstep(0.55, 1.25, steep);      // no winter is so deep that a steep face holds it
}

// ... and on something standing there: only where the ground has some, so no roof is white in a green valley.
float lk_snow_on(int s, float y, float more) {
	float much = lk_snow_much(s, y, 0.0);
	return much + more * smoothstep(0.08, 0.30, much);
}

// Where two lands meet, their snow is as deep as the land is theirs, and one edge is drawn through it all: each land's own snow laid
// half through the other's showed the grain of the border as a quilt of half-white squares.
float lk_snow_edge(float much, vec2 xz, float fray, float rim) {
	return smoothstep(-rim, rim, much * 1.3 - 0.15 - lk_drift(xz) + fray) * smoothstep(0.0, 0.05, much);
}

// Snow on level open ground at wp, 0..1, as the ground there draws it (RegionBiomeLook.snow_at): for what stands on it.
// `look_snow_much`: how much of it there is, before the drifts' edge.
// `more` = how much more of it stays there than on the ground (a roof: no one treads it, nothing thaws it from below).
float look_snow_much(vec3 wp, float more) {
	float home = 0.0;
	int hr = look_home_row >= 0 ? look_home_row : look_base_row;
	if (hr >= 0 && lk_pal(hr, 1).a > 1.5 && lk_snowed(hr)) {
		home = lk_snow_on(hr, wp.y, more);
	}
	if (look_home_only) {
		return home;
	}
	vec4 tx = lk_texel(ivec2(floor((wp.xz - look_rect.xy) / look_rect.z)));
	float acc = 0.0;
	for (int k = 0; k < 2; k++) {
		int s = int((k == 0 ? tx.r : tx.g) * 255.0 + 0.5);
		if (lk_pal(s, 1).a > 1.5 && lk_snowed(s)) {
			acc += (k == 0 ? 1.0 - tx.b : tx.b) * lk_snow_on(s, wp.y, more);
		}
	}
	return mix(acc, home, tx.a);
}

float look_snow_on(vec3 wp, float more) {
	return lk_snow_edge(look_snow_much(wp, more), wp.xz, 0.0, 0.05);
}

// Snow on a roof and on what stands about, 0..1: a veil that thickens, the same on the whole roof. By the ground's drifts one half of a
// roof lay deep and the other bare, with a straight edge between them.
float look_snow_roof(vec3 wp, float more) {
	float much = look_snow_much(wp, more);
	float grain = 0.7 + 0.6 * lk_n(wp.xz * 1.9 + wp.y * 1.3);
	return mix(clamp((much - 0.04) * grain, 0.0, 1.0), 1.0, smoothstep(0.5, 0.85, much));
}

// Snow on a shrub: as much as lies on the ground under it, no more.
float look_snow(vec3 wp) {
	return look_snow_on(wp, 0.0);
}

// Snow on a tree, 0..1: what fell there, whether a drift or bare turf is at its foot. By the drift one tree stood white and the next green.
float look_snow_crown(vec3 wp) {
	return clamp(pow(max(look_snow_much(wp, 0.0), 0.0), 1.35) * 1.15, 0.0, 1.0);      // the crown whitens with the depth, not at the first fall
}

// Rock that lies in no beds (granite, gneiss, old hard stone): it stands in pillars from two to five metres wide that lean a little and
// break at no common height, neighbours nearly of one stone, dark where a joint has opened, with hair cracks. In courses of half a metre,
// the same from end to end, a cliff was a garden wall. Read by eighths of a metre: its lines are broken as the blocks are. What is finer
// than a pixel (`px` metres) is left out.
vec3 lk_mass(int s, vec3 p, int cnt, float px) {
	float y = floor(p.y * 8.0 + 0.002) / 8.0;
	float run = floor((p.x + p.z) * 8.0 + 0.002) / 8.0 + y * 0.10 + (lk_n(vec2(y * 0.9, (p.x + p.z) * 0.04)) - 0.5) * 0.55
		+ (lk_n(vec2(y * 2.6, (p.x + p.z) * 0.3 + 9.0)) - 0.5) * 0.3;
	float u = run / 3.4 + (lk_n(vec2(run * 0.13, 41.0)) - 0.5) * 1.8;
	float n = floor(u);
	float fu = u - n;
	float high = 3.2 + 8.5 * lk_h(vec2(n, 3.0)) * lk_h(vec2(n, 8.0));
	float v = y / high + lk_h(vec2(n, 5.0)) * 9.0 + (lk_n(vec2(run * 0.8, n * 3.3)) - 0.5) * 0.30 + (fu - 0.5) * (lk_h(vec2(n, 12.0)) - 0.5) * 0.5;
	float m = floor(v);
	float stone = lk_n(vec2(n * 0.31 + 3.0, (m + 0.5) * high * 0.09 - 9.0)) * 0.86 + lk_h(vec2(n, m)) * 0.14;
	float pick = clamp((stone * 1.3 - 0.15) * float(cnt), 0.0, float(cnt) - 1.001);
	int a = int(pick);
	vec3 col = mix(lk_pal(s, 132 + a).rgb, lk_pal(s, 132 + min(a + 1, cnt - 1)).rgb, smoothstep(0.2, 0.8, fract(pick)));
	vec3 mean = vec3(0.0);
	for (int k = 0; k < cnt; k++) {
		mean += lk_pal(s, 132 + k).rgb;
	}
	col = mix(col, mean / float(cnt), 0.35) * (0.90 + 0.20 * lk_h(vec2(n * 2.0 + 1.0, m + 60.0)));
	float side = n + step(0.5, fu);
	float open = smoothstep(0.30, 0.75, lk_n(vec2(side * 7.1, y * 0.17)));      // a joint opens and closes on its way up
	float joint = (1.0 - smoothstep(0.04, 0.10 + 0.20 * open, min(fu, 1.0 - fu) * 3.4)) * open;
	float ledge = (1.0 - smoothstep(0.10, 0.22, (v - m) * high)) * smoothstep(0.35, 0.6, lk_n(vec2(run * 0.5, m * 3.7 + n)));
	float close = 1.0 - smoothstep(0.10, 0.35, px);
	float hair = (1.0 - smoothstep(0.012, 0.03, abs(lk_n(vec2(run * 0.9 + 4.0, y * 0.35)) - 0.5))) * smoothstep(0.5, 0.7, lk_n(vec2(run, y) * 0.2 + vec2(0.0, 30.0)));
	col *= 1.0 - min(0.45 * max(joint, ledge * 0.75) * (1.0 - 0.6 * smoothstep(0.2, 0.8, px)) + 0.22 * hair * close, 0.5);
	return col * (1.0 + 0.22 * (lk_n(vec2(run * 1.1, y * 0.12)) - 0.5) + 0.12 * (lk_n(vec2(run * 3.0, y * 2.2)) - 0.5) * close);
}

// Whether the rock at xz lies in beds (look data `strata.mode` layers).
bool look_layered(vec2 xz) {
	int s = look_home_only ? look_home_row : int(lk_texel(ivec2(floor((xz - look_rect.xy) / look_rect.z))).r * 255.0 + 0.5);
	return s >= 0 && lk_pal(s, 146).a > 0.5;
}

// The colour of the rock's bed at p: beds dip, bend, swell and pinch out, and no run of eight comes twice in the same order.
vec3 lk_bed(int s, vec3 p, float band, int cnt, bool layers) {
	vec4 bd = lk_pal(s, 152);
	float lie = p.y + bd.x * dot(p.xz, vec2(0.83, 0.56)) + (lk_n(p.xz / 46.0) - 0.5) * bd.y * 2.0 + (lk_n(p.xz / 11.0) - 0.5) * bd.y * 0.35;
	float b = lie / max(band, 0.25);
	b += bd.z * (lk_n(vec2(b * 0.41, 1.7)) - 0.5) * 2.0 + (lk_n(vec2(p.x + p.z, p.y * 2.0) * 0.8) - 0.5) * 0.22;
	float n = floor(b);
	float cyc = floor(n / float(cnt));
	int k = layers ? int(mod(n + floor(lk_h(vec2(cyc, 5.3)) * float(cnt)) * step(0.001, bd.z), float(cnt))) : int(lk_h(vec2(n, 3.7)) * float(cnt));
	vec3 col = lk_pal(s, 132 + k).rgb;
	if (layers && bd.z > 0.0) {
		// Thick beds of two or three stones, and in them bands from a hand to a whole bed wide that swell, thin and run out along
		// the face. Every band as wide as the next, from end to end, was a contour map and no mountain.
		float bk = b / 2.3 + (lk_n(vec2(b * 0.17, 23.0)) - 0.5) * 1.6;
		vec3 stone = lk_pal(s, 132 + int(lk_h(vec2(floor(bk), 6.1)) * float(min(cnt, 3)))).rgb;
		float own = lk_h(vec2(n, 14.3));
		float wide = mix(0.08, 1.05, own * own) * smoothstep(0.30, 0.62, lk_n(p.xz * 0.021 + vec2(n * 5.7, n * -3.3)) * 0.75 + lk_n(p.xz * 0.09 + vec2(n * -2.1, n * 4.9)) * 0.25);
		float in_band = abs(b - n - 0.5) * 2.0;
		col = mix(col, stone, smoothstep(wide - 0.03, wide + 0.03, in_band));
	}
	if (bd.w > 0.0 && lk_h(vec2(n, 9.1)) < bd.w) {        // a line of dirt on the bed's foot, thick here and gone there
		float th = 0.34 * smoothstep(0.30, 0.75, lk_n(vec2((p.x - p.z) * 0.13, n * 3.1)));
		col = mix(col, lk_pal(s, 154).rgb, (1.0 - smoothstep(th * 0.6, th + 0.02, b - n)) * step(0.01, th) * 0.85);
	}
	return col * (1.0 + bd.z * 0.26 * (lk_n(vec2((p.x + p.z) * 0.7, p.y * 0.10)) - 0.5));      // weather runs down the face
}

// The share of its snow that feet and wheels wear off a cover: a little on the verge, more on the way, most in the ruts
// (RegionBiomeLook.TRODDEN).
float lk_trodden(int mat) {
	return mat == 6 ? 0.3 : (mat == 17 ? 0.35 : (mat == 4 ? 0.5 : (mat == 5 ? 0.75 : 0.0)));
}

// Whether snow ever lies at xz: any of the ground's looks there has some.
bool lk_cold(vec2 xz) {
	if (look_home_row >= 0 && lk_pal(look_home_row, 153).g > 0.1) {
		return true;
	}
	if (look_home_only) {
		return false;
	}
	vec4 tx = lk_texel(ivec2(floor((xz - look_rect.xy) / look_rect.z)));
	return max(lk_pal(int(tx.r * 255.0 + 0.5), 153).g, lk_pal(int(tx.g * 255.0 + 0.5), 153).g) > 0.1;
}

// Slot s's target for a surface: face 0 = top of material ms, 1 = rock riser, 2 = earth riser, 3 = turf lip.
// `steep` = rise over run; `trodden` = lk_trodden at the place; `much` = how deep its snow is there (lk_snow_much), not laid on yet.
vec3 lk_slot(int s, int ms, int face, vec3 wp, float steep, float px, float trodden, out float much) {
	much = 0.0;
	vec4 pb = lk_pal(s, 147);
	bool snowed = lk_snowed(s);
	if (face == 1) {
		vec4 pa = lk_pal(s, 146);
		int cnt = max(int(pb.z + 0.5), 1);
		vec3 bed = pa.w > 0.5 ? lk_bed(s, wp, pa.z, cnt, true) : lk_mass(s, wp, cnt, px);
		if (snowed) {
			// A steep face holds no cover, but its ledges do: broken rows of snow a block high, the more the deeper the winter.
			float deep = smoothstep(0.3, 1.0, lk_snow_much(s, wp.y, 0.0));
			float n = lk_n(vec2(floor((wp.x + wp.z) * 4.0 + 0.002) * 0.11, floor(wp.y * 4.0 + 0.002) * 0.83 + 17.0));
			bed = mix(bed, lk_pal(s, 145).rgb * 0.94, deep * mix(step(0.62, n) * step(0.4, fract(wp.y * 4.0 + 0.002)), 0.2, smoothstep(0.12, 0.5, px)));
		}
		return bed;
	}
	if (face == 2) {
		return lk_pal(s, 140 + int(mod(floor(wp.y * 2.0), 3.0))).rgb;
	}
	if (face == 3) {
		vec4 lip = lk_pal(s, ms);
		if (lip.a > 1.5 && snowed) {
			much = max(lk_snow_much(s, wp.y, 0.0) * (1.0 - trodden), 0.0);      // the snow of the step above hangs over its edge
		}
		return lip.rgb * 0.74;         // its own top, darker, as the mesher's lip
	}
	if (ms / 4 == 17) {
		much = lk_pal(s, 24).a > 1.5 && snowed ? max(lk_snow_much(s, wp.y, steep) * (1.0 - trodden), 0.0) : 0.0;
		return lk_pal(look_def_row, ms).rgb;
	}
	vec4 c = lk_pal(s, ms);
	float sc = max(pb.x, 0.5);
	vec2 wv = (vec2(lk_n(wp.xz / (sc * 1.7) + vec2(5.1, -2.3)), lk_n(wp.xz / (sc * 1.7) + vec2(-7.7, 4.4))) - 0.5) * 1.2;
	float m2 = lk_n(wp.xz / sc + vec2(0.3, -0.7) + wv) * 0.65 + lk_n(wp.xz / (sc * 0.37) + vec2(9.1, 3.3)) * 0.35;   // ragged, organic patches
	int mat = ms / 4;
	vec4 pa0 = lk_pal(s, 146);
	// Where the ground lies nearly level a bed comes out as a wide slab: its rim is frayed like any cover's, not cut out.
	vec2 fq = floor(wp.xz * 8.0 + 0.002) / 8.0;
	vec3 bp = wp + vec3(0.0, ((lk_n(fq * 0.9 + 31.0) - 0.5) * 0.7 + (lk_n(fq * 3.3 - 12.0) - 0.5) * 0.45) * (1.0 - smoothstep(0.25, 0.7, steep)), 0.0);
	if (pa0.w > 0.5 && (mat == 12 || mat == 13)) {
		// Layered rock (badlands, desert, ash): bare tops take the band of their height, at the shade's tone.
		int cnt = max(int(pb.z + 0.5), 1);
		vec3 st = lk_bed(s, bp, pa0.z, cnt, true);
		vec3 lw = vec3(0.2126, 0.7152, 0.0722);
		float tone = dot(c.rgb, lw) / max(dot(lk_pal(s, mat * 4).rgb, lw), 0.0001);
		c.rgb = st * tone / 0.8 * 0.85;
	}
	float through = lk_pal(s, 154).a;
	if (through > 0.0 && mat != 12 && mat != 13 && mat != 3) {
		c.rgb = mix(c.rgb, lk_bed(s, bp, pa0.z, max(int(pb.z + 0.5), 1), true) * 1.06, through * smoothstep(0.25, 0.6, m2));
	}
	float scars = lk_pal(s, 153).a;
	if (scars > 0.0 && mat < 4) {
		// The rock lies close under the turf: where feet and rain have opened it, it shows.
		float w = lk_n(wp.xz / 13.0 + 60.0) * 0.55 + lk_n(wp.xz / 3.1 - 9.0) * 0.33 + lk_n(wp.xz * 1.9) * 0.12 + 0.6 * steep;
		c.rgb = mix(c.rgb, lk_pal(s, 48 + (ms - mat * 4)).rgb, smoothstep(0.0, 0.035, w - (0.98 - scars)));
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
	bool road = mat == 4 || mat == 5 || mat == 14 || mat == 15;      // a way, and earth laid open on a bank, take snow where the verge does
	if ((road ? lk_pal(s, 24).a : c.a) > 1.5 && snowed) {
		// Feet and wheels wear it, and the one drift runs over turf, verge, way and rut alike, else the snow stood on their cells in
		// hard white planks.
		much = max(lk_snow_much(s, wp.y, steep) * (1.0 - trodden), 0.0);
	}
	return col;
}

// The snow laid over a ground's colour: it lies in drifts, with a frayed rim, `much` deep, of the colour `snow`.
vec3 lk_lay_snow(vec3 col, vec3 snow, float much, int ms, vec3 wp, float px, out float white) {
	white = 0.0;
	if (much <= 0.0) {
		return col;
	}
	// Its rim is crisp at the feet and a calm mean far off: what is finer than a pixel is left out, else the hills were speckled.
	float rim = clamp(0.35 * px, 0.004, 0.18);
	float fray = (lk_n(wp.xz * 1.3) - 0.5) * 0.16 * (1.0 - smoothstep(0.4, 1.2, px)) + (lk_n(wp.xz * 5.0) - 0.5) * 0.08 * (1.0 - smoothstep(0.1, 0.3, px))
		+ (lk_n(wp.xz * 14.0) - 0.5) * 0.05 * (1.0 - smoothstep(0.035, 0.1, px));
	white = lk_snow_edge(much, wp.xz, fray, rim);
	// It begins as a veil between the blades, thickest in the low of the drifts, and the drifts grow out of it: a blot with a hard edge on
	// plain green was a splash of paint.
	float near = much * 1.3 - 0.15 - lk_drift(wp.xz) + fray;
	float grain = mix(lk_n(wp.xz * 21.0) * 0.6 + lk_n(wp.xz * 6.3 + 4.0) * 0.4, 0.5, smoothstep(0.03, 0.12, px));
	float veil = smoothstep(-0.62, 0.02, near) * smoothstep(0.0, 0.10, much);
	float thin = mix(smoothstep(0.80 - 0.62 * veil, 1.02 - 0.55 * veil, grain), veil * veil * 0.8, smoothstep(0.03, 0.12, px)) * 0.85;
	if (snow_thins > 0.5) {
		// The wind draws the drift's edge out: long tongues, broad at their root, each thinning to a film the ground shows through.
		vec2 bend = (vec2(lk_n(wp.xz * 0.31 + 11.0), lk_n(wp.xz * 0.31 - 23.0)) - 0.5) * 1.5;
		vec2 w = vec2(dot(wp.xz, vec2(0.83, 0.56)), dot(wp.xz, vec2(-0.56, 0.83))) + bend;
		float tongue = lk_n(w * vec2(0.30, 1.15)) * 0.62 + lk_n(w * vec2(0.85, 3.4) + 7.0) * 0.26 * (1.0 - smoothstep(0.12, 0.5, px))
			+ lk_n(w * vec2(2.6, 11.0) - 5.0) * 0.12 * (1.0 - smoothstep(0.04, 0.14, px)) + 0.19 * smoothstep(0.12, 0.5, px) + 0.06 * smoothstep(0.04, 0.14, px);
		float lies = smoothstep(0.92 - 0.95 * veil, 1.24 - 0.95 * veil, tongue + 0.12);
		thin = max(lies * (0.55 + 0.45 * veil), veil * veil * 0.55);
		thin *= 0.95 + 0.10 * (lk_n(wp.xz * 9.0) - 0.5) * (1.0 - smoothstep(0.05, 0.2, px));
		white = max(white, clamp(thin, 0.0, 1.0));      // its shades and its shine come in with it: they began at a line
	}
	return mix(col, snow * (0.94 + 0.02 * float(3 - (ms - ms / 4 * 4))), max(white, thin));
}

// Snow lies longer on a bank that looks north (-z, away from the sun) than on one in the sun; level ground is as it is.
float lk_shady(vec3 nrm) {
	return 1.0 + 0.45 * smoothstep(0.02, 0.35, -nrm.z) - 0.30 * smoothstep(0.02, 0.35, nrm.z);
}

// The cell colour `base` (mesher colour with baked AO) recoloured for the biomes at wp. kind = UV.y (surface kind).
// `px` = metres of ground a pixel covers. `trodden` = how much of the snow is worn off. `white` = how much of it lies there.
vec3 look_ground(vec3 base, int ms, vec3 wp, vec3 nrm, float kind, float px, float trodden, out float white) {
	int face = 0;
	vec3 ref;
	white = 0.0;
	float steep = nrm.y > 0.04 ? length(nrm.xz) / nrm.y : 0.0;
	if (nrm.y > 0.04) {
		int mat = ms / 4;
		// Setts, flags, kerb and yards are built work: Belorgard's own colours everywhere; on a yard's earth snow lies (lk_slot).
		if (mat == 7 || mat == 8 || mat == 19 || mat == 20) {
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
	if (face == 1) {
		shade_k = vec3(0.94);      // the baked courses lie at the same heights in every land: the rock here has beds or pillars of its own
	}
	base = shade_k * ref;
	float home_much = 0.0;
	vec3 home_snow = vec3(0.0);
	if (look_home_row >= 0) {
		base = shade_k * lk_slot(look_home_row, ms, face, wp, steep, px, trodden, home_much);
		home_snow = lk_pal(look_home_row, 145).rgb;
	} else if (look_base_row >= 0 && lk_snowed(look_base_row)) {
		lk_slot(look_base_row, ms, face, wp, steep, px, trodden, home_much);
		home_snow = lk_pal(look_base_row, 145).rgb;
	}
	// Snow takes how dark the mesher's corner shade is, not its hue: over a turf lip it came out pink.
	vec3 snow_k = face == 0 ? shade_k : vec3(clamp(dot(shade_k, vec3(0.2126, 0.7152, 0.0722)), 0.55, 1.0));
	if (look_home_only) {
		return lk_lay_snow(base, snow_k * home_snow, home_much * lk_shady(nrm), ms, wp, px, white);
	}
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
	float na = 0.0;                              // how deep its snow is
	float nb = 0.0;
	vec3 acc = vec3(0.0);
	float much = 0.0;                            // the snow of all of them, each by its share of the land
	vec3 snow = vec3(0.0);
	for (int c4 = 0; c4 < 4; c4++) {
		ivec2 o = ivec2(c4 & 1, c4 >> 1);
		vec4 tx = lk_texel(i0 + o);
		float wgt = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
		if (tx.a >= 1.0) {
			acc += base * wgt;                   // Belorgard's own ground
			much += home_much * wgt;
			snow += home_snow * home_much * wgt;
			continue;
		}
		int a = int(tx.r * 255.0 + 0.5);
		int b = int(tx.g * 255.0 + 0.5);
		float t = tx.b;
		float td = 0.0;
		if (a != b && t > 0.0) {
			if (gn < 0.0) {
				// One land runs into the next in tongues and tufts. (A throw of dice for each half metre laid it out in soft squares, seen
				// wherever nothing grows: before a dungeon's mouth.)
				vec2 tuft = floor(wp.xz * 16.0 + 0.002) / 16.0;
				gn = lk_n(wp.xz / look_grain) * 0.7 + (lk_n(tuft * 1.9 + 23.0) * 0.55 + lk_n(tuft * 6.3 - 11.0) * 0.45) * 0.3;
			}
			td = clamp(t + (gn - 0.5) * look_dither * min(1.0, 8.0 * t * (1.0 - t)), 0.0, 1.0);
			td = smoothstep(0.25, 0.75, td);
		}
		vec3 tgt = vec3(0.0);
		for (int side = 0; side < 2; side++) {
			float share = side == 0 ? 1.0 - td : td;
			float land = side == 0 ? 1.0 - t : t;       // its share without the border's grain: snow drifts over that
			if (share <= 0.0 && land <= 0.0) {
				continue;
			}
			int s = side == 0 ? a : b;
			if (s != ka && s != kb) {
				kb = ka;
				cb = ca;
				nb = na;
				ka = s;
				ca = lk_slot(s, ms, face, wp, steep, px, trodden, na);
			}
			tgt += (s == ka ? ca : cb) * share;
			float deep = (s == ka ? na : nb) * land * (1.0 - tx.a) * wgt;
			much += deep;
			if (deep > 0.0) {
				snow += lk_pal(s, 145).rgb * deep;
			}
		}
		acc += mix(shade_k * tgt, base, tx.a) * wgt;
		much += home_much * tx.a * wgt;
		snow += home_snow * home_much * tx.a * wgt;
	}
	return lk_lay_snow(acc, snow_k * snow / max(much, 0.0001), much * lk_shady(nrm), ms, wp, px, white);
}

vec3 look_recolour(vec3 base, int ms, vec3 wp, vec3 nrm, float kind) {
	float white;
	return look_ground(base, ms, wp, nrm, kind, 0.05, lk_trodden(ms / 4), white);
}

// How far slack water at height y freezes, 0..1: where the snow line runs near its own height, and never because the land has
// snow on its far peaks. 2 in a land of deep winter (HomeLand.wear), whose rivers carry a shelf of ice and floes.
float lk_ice(int s, float y) {
	float cold = lk_pal(s, 147).w;
	return cold > 1.5 ? 2.0 : cold * (1.0 - smoothstep(45.0, 110.0, lk_pal(s, 146).x - y));
}

// The snow's own colour there.
vec3 lk_snow_at(vec2 xz) {
	vec4 tx = lk_texel(ivec2(floor((xz - look_rect.xy) / look_rect.z)));
	int s = look_home_only || tx.a > 0.5 ? max(look_home_row, max(look_base_row, 0)) : int((tx.b > 0.5 ? tx.g : tx.r) * 255.0 + 0.5);
	return lk_pal(s, 145).rgb;
}

// What grows or does not grow at xz: x = how much of the ground's tint is turf's, y = wind ripples, z = dried cracks, w = ice.
// Belorgard is all turf.
// `damp` = how much of its hollows stands under water, `frost` = how far that is frozen.
vec4 look_skin(vec3 wp, out float damp, out float frost) {
	vec2 xz = wp.xz;
	vec4 hs = look_home_row >= 0 ? lk_pal(look_home_row, 151) : vec4(1.0, 0.0, 0.0, 0.0);
	float hd = look_home_row >= 0 ? lk_pal(look_home_row, 153).b : 0.0;
	float hf = look_home_row >= 0 && hd > 0.0 ? lk_ice(look_home_row, wp.y) : 0.0;
	if (look_home_only) {
		damp = hd;
		frost = min(hf, 1.0);
		return hs;
	}
	// The border wanders: a throw of dice for each half metre cut ripples and pools into squares.
	vec2 wander = vec2(lk_n(xz * 0.55 + 3.0) + lk_n(xz * 2.1 - 7.0) * 0.35, lk_n(xz * 0.55 - 13.0) + lk_n(xz * 2.1 + 17.0) * 0.35) - 0.675;
	vec4 tx = lk_texel(ivec2(floor((xz - look_rect.xy) / look_rect.z + wander)));
	vec4 sk = mix(lk_pal(int(tx.r * 255.0 + 0.5), 151), lk_pal(int(tx.g * 255.0 + 0.5), 151), tx.b);
	damp = mix(lk_pal(int(tx.r * 255.0 + 0.5), 153).b, lk_pal(int(tx.g * 255.0 + 0.5), 153).b, tx.b);
	damp = mix(damp, hd, tx.a);
	frost = damp > 0.02 ? mix(mix(lk_ice(int(tx.r * 255.0 + 0.5), wp.y), lk_ice(int(tx.g * 255.0 + 0.5), wp.y), tx.b), hf, tx.a) : 0.0;
	frost = min(frost, 1.0);
	return mix(sk, hs, tx.a);
}

// Water tints for the biomes at wp (shallow, deep), mixed toward the material's own where Belorgard holds. Returns (clarity 0..1,
// lk_ice).
vec2 look_water(vec3 wp, inout vec3 shallow, inout vec3 deep) {
	vec2 xz = wp.xz;
	vec2 home = vec2(0.7, 0.0);
	if (look_home_row >= 0) {
		shallow = lk_pal(look_home_row, 143).rgb;
		vec4 hd = lk_pal(look_home_row, 144);
		deep = hd.rgb;
		home = vec2(hd.a, lk_ice(look_home_row, wp.y));
	}
	if (look_home_only) {
		return home;
	}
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
		more += mix(vec2(mix(da.a, db.a, tx.b), mix(lk_ice(a, wp.y), lk_ice(b, wp.y), tx.b)), home, tx.a) * wgt;
		s_acc += mix(sh, shallow, tx.a) * wgt;
		d_acc += mix(dp, deep, tx.a) * wgt;
	}
	shallow = s_acc;
	deep = d_acc;
	return more;
}
