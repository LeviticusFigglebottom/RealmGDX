shader_type spatial;
// The valley's voxel ground (VoxelTerrainMesher). The mesh is 0.25 m cells; this shader lays the 1/16 m voxel craft
// on top of them: setts in running bond with dark joints, flagstones, kerb blocks, pebbles pressed into the road
// earth, a low mottling on turf and rock. Everything is snapped to the voxel grid and built from pieces of two
// voxels or more, never single specks, and fades to the flat tone with distance so it cannot shimmer.
// COLOR.rgb = cell colour with baked corner AO, UV.x = material id * 4 + state, UV.y = surface kind.
render_mode diffuse_lambert, specular_schlick_ggx;

#include "res://shaders/include/clouds.gdshaderinc"
#include "res://shaders/include/corner_shade.gdshaderinc"
#include "res://shaders/include/region_look.gdshaderinc"
#include "res://shaders/include/ground_pool.gdshaderinc"
#include "res://shaders/include/bloom_far.gdshaderinc"
#include "res://shaders/include/deck_shade.gdshaderinc"
#include "res://shaders/include/crag_stone.gdshaderinc"

uniform float albedo_gain = 0.5;
uniform float real_rock = 0.0;        // 1 where the crags have a body of rock (RegionPager, ground 4): painted joints step back behind its real ones
global uniform vec3 sky_zenith;
global uniform vec3 sun_dir;          // toward the sun
global uniform vec3 sky_horizon;
uniform vec3 falls_rock = vec3(0.3);        // the colour of its rock (linear, as the ground's vertices carry it): the wet cells beside the water are drawn from the same stone
uniform vec4 falls_at = vec4(0.0);         // the falls whose cliff is grown rock (FallsRock): middle x and z, half their width; w = 1: there are any
uniform float detail_near = 22.0;     // full pattern contrast inside this distance (m)
uniform float detail_far = 70.0;      // flat tone beyond this

varying vec3 world_pos;
varying vec3 world_nrm;
varying flat float mat_state;          // flat: a whole number a face. Interpolated, MSAA extrapolated it off a grazing face
varying flat float face_kind;          // and far terraces were speckled with black and blue from other materials' rows.
varying flat vec3 corner;              // one corner's COLOR, for corner_shade
varying float sunk;                    // 1 where far ground lies folded away under a block that is shown
varying float v_gap;
varying float v_spec;
varying float v_rough;
varying float v_back;                   // the light the lit side of a rock's step throws on the side the sun does not reach

// Material ids: VoxelTerrainField.Mat.
const int M_DIRT = 4;
const int M_RUT = 5;
const int M_VERGE = 6;
const int M_COBBLE = 7;
const int M_FLAG = 8;
const int M_GRAVEL = 9;
const int M_SAND = 10;
const int M_SILT = 11;
const int M_ROCK = 12;
const int M_SCREE = 13;
const int M_SOIL = 14;
const int M_STUBBLE = 15;
const int M_MUD = 16;
const int M_YARD = 17;
const int M_MOSS = 18;
const int M_COBBLE_Z = 19;
const int M_KERB = 20;
const int M_WET = 21;


// Setts: stones 4 x 2 voxels with a one-voxel joint, rows offset; one stone in five is a double.
// Returns (joint 0/1, stone tone -1..1, stone hash).
vec3 setts(vec2 v) {
	float row = floor(v.y / 3.0);
	float jz = v.y - row * 3.0;
	float x = v.x + floor(h1(row) * 5.0);
	float col = floor(x / 5.0);
	float jx = x - col * 5.0;
	float id = h2(vec2(col, row));
	float joint = jz < 1.0 ? 1.0 : 0.0;
	if (jx < 1.0 && h2(vec2(col - 1.0, row) + 7.0) < 0.8) {
		joint = 1.0;
	}
	float tone = floor(id * 4.0) / 3.0 * 2.0 - 1.0;
	return vec3(joint, tone, id);
}

// Slabs of (sx, sz) voxels with a one-voxel joint, rows offset by half.
vec3 slabs(vec2 v, vec2 s) {
	float row = floor(v.y / s.y);
	float jz = v.y - row * s.y;
	float x = v.x + floor(h1(row + 3.0) * s.x);
	float col = floor(x / s.x);
	float jx = x - col * s.x;
	float id = h2(vec2(col, row) + 19.0);
	return vec3((jz < 1.0 || jx < 1.0) ? 1.0 : 0.0, floor(id * 3.0) - 1.0, id);
}

// A sparse scatter of small pieces (w x d voxels) on a lattice of `cell` voxels; 0 or 1.
float pieces(vec2 v, float cell, vec2 size, float chance, float seed) {
	vec2 c = floor(v / cell);
	float r = h2(c + seed);
	if (r > chance) {
		return 0.0;
	}
	vec2 o = floor(vec2(h2(c + seed + 3.1), h2(c + seed + 5.7)) * (cell - size + 1.0));
	vec2 l = v - c * cell - o;
	return (l.x >= 0.0 && l.y >= 0.0 && l.x < size.x && l.y < size.y) ? 1.0 : 0.0;
}


// How bare a bank is at `p` (over 0: soil shows). Patches some metres long and half a metre high; `steep` = rise over run.
float bank_bare(vec3 p, float steep) {
	float n = vnoise3(p * vec3(0.42, 1.45, 0.42) + 5.0) * 0.62 + vnoise3(p * vec3(1.5, 3.4, 1.5) - 3.0) * 0.38;
	return (n - 0.5) * 1.5 + 0.62 * smoothstep(0.75, 2.1, steep) - 0.34;
}

// The same for Belorgard, whose cells are one sheet (VoxelOverworld.home_cover): only where feet and wheels have worn the snow asks it.
uniform sampler2D home_cover : filter_nearest, repeat_disable;
uniform bool home_cover_on = false;

int cover_near(vec2 xz) {
	int c = cover_at(xz);
	if (c < 0 && home_cover_on && max(abs(xz.x), abs(xz.y)) < 256.0) {
		c = int(texelFetch(home_cover, ivec2((xz + 256.0) * 4.0), 0).r * 255.0 + 0.5);
		c = c / 4 == M_VERGE ? c - M_VERGE * 4 : c;      // the verge of a paved way is lawn, nobody walks on it: worn, it lay between the two as a ruled strip
	}
	return c;
}

const float SOFT_PX = 0.16;             // to so many metres a pixel the covers' own quarter metres would show

bool grown(int m) {      // covers that end in frays; built and tilled ground keeps its lines
	return m < 7 || (m >= M_GRAVEL && m <= M_SCREE) || m == M_MOSS;
}

bool paved(int mat) {
	return mat == M_COBBLE || mat == M_COBBLE_Z || mat == M_FLAG || mat == M_KERB;
}

// How bare the snow on paving is trodden: the wheel line and the ground before a stall wholly, the mossy edge nobody walks not at all.
float paved_worn(int ms) {
	int mat = ms / 4;
	if (!paved(mat)) {
		return lk_trodden(mat) * 0.6;
	}
	int state = ms - mat * 4;
	return state == 1 ? 1.0 : (state == 3 ? 0.9 : (state == 2 || mat == M_KERB ? 0.12 : 0.62));
}

// The same over the metre round xz: a way is trodden in the middle and holds its snow toward the edge, not cell by cell.
float paved_worn_about(vec2 xz, int own, float px) {
	float here = paved_worn(own);
	if (px > 0.5) {
		return here;
	}
	float sum = 0.0;
	float of = 0.0;
	for (int k = 0; k < 13; k++) {
		vec2 o = k == 0 ? vec2(0.0) : (k < 5 ? 0.32 : 0.72) * vec2(cos(float(k) * (k < 5 ? 1.5708 : 0.7854) + 0.4), sin(float(k) * (k < 5 ? 1.5708 : 0.7854) + 0.4));
		int m = cover_near(xz + o);
		float w = k == 0 ? 1.0 : (k < 5 ? 0.9 : 0.55);
		sum += (m < 0 ? here : paved_worn(m)) * w;
		of += w;
	}
	return sum / of;
}

// Snow on paving, 0..1 (x), and how much fell there at all (y): it lies on in the joints when the stones are trodden clear.
vec2 paved_snow(vec3 wp, int ms, float px, float joint) {
	float fell = clamp(look_snow_much(wp, 0.0), 0.0, 1.0);
	if (fell <= 0.02) {
		return vec2(0.0);
	}
	float wear = paved_worn_about(wp.xz, ms, px) + (vnoise(wp.xz * 0.35 + 9.0) - 0.5) * 0.45 + (vnoise(wp.xz * 2.3) - 0.5) * 0.25;
	float rim = clamp(0.35 * px, 0.02, 0.2);
	float left = fell * 0.77 - 0.15 - wear + joint * 0.22 + (vnoise(wp.xz * 9.0) - 0.5) * 0.10;
	// While little has fallen it lies where the turf has some too: the way's edge stood white in a green meadow.
	left -= (1.0 - smoothstep(0.25, 0.6, fell)) * (0.05 + 0.45 * lk_drift(wp.xz));
	return vec2(smoothstep(-rim, rim, left) * 0.95, fell);
}

// How far feet and wheels have worn the snow at xz, 0..1, soft over two or three cells: the covers' own quarter metres would
// cut the drift off along every rut like a plank. `own` = the cover here, for where the block has no layer.
float worn(vec2 xz, int own, float px) {
	float here = lk_trodden(own == M_VERGE && home_cover_on && cover_at(xz) < 0 ? 0 : own);
	if (px > 0.5 || !lk_cold(xz)) {
		return here;
	}
	float most = here;
	for (int k = 0; k < 4; k++) {
		int m = cover_near(xz + (vec2(float(k & 1), float(k >> 1)) - 0.5) * 0.9);
		if (m < 0) {
			return here;
		}
		most = max(most, lk_trodden(m / 4));
	}
	if (most <= 0.0) {
		return 0.0;                  // no way anywhere near
	}
	xz += (vec2(vnoise(xz * 1.1 + 3.0), vnoise(xz * 1.1 - 8.0)) - 0.5) * 0.8;      // nobody walks along a ruler: the verge began on one
	vec2 g = xz * 4.0 - 0.5;
	vec2 i = floor(g);
	vec2 f = g - i;
	vec4 wx = vec4((1.0 - f.x) * (1.0 - f.x) * (1.0 - f.x), 4.0 - 6.0 * f.x * f.x + 3.0 * f.x * f.x * f.x, 1.0 + 3.0 * f.x + 3.0 * f.x * f.x - 3.0 * f.x * f.x * f.x, f.x * f.x * f.x) / 6.0;
	vec4 wz = vec4((1.0 - f.y) * (1.0 - f.y) * (1.0 - f.y), 4.0 - 6.0 * f.y * f.y + 3.0 * f.y * f.y * f.y, 1.0 + 3.0 * f.y + 3.0 * f.y * f.y - 3.0 * f.y * f.y * f.y, f.y * f.y * f.y) / 6.0;
	float sum = 0.0;
	for (int k = 0; k < 16; k++) {
		int m = cover_near((i + vec2(float(k & 3), float(k >> 2)) - 0.5) * 0.25);
		sum += (m < 0 ? here : lk_trodden(m / 4)) * wx[k & 3] * wz[k >> 2];
	}
	return sum;
}

// How far up the slope the cover at xz is rooted: turf hangs down over what lies under it, blade by blade, a hand long here and
// two feet there. Without it a patch on a hillside ended in the covers' own quarter metres, a saw's teeth seen from thirty metres.
vec2 hung(vec2 xz, vec3 nrm, float px) {
	float h = length(nrm.xz);
	float on = smoothstep(0.10, 0.35, h) * (1.0 - smoothstep(0.12, 0.4, px));
	if (on <= 0.0) {
		return vec2(0.0);
	}
	vec2 down = nrm.xz / h;
	float u = floor(dot(xz, vec2(-down.y, down.x)) * 10.0) / 10.0;
	float v = dot(xz, down);
	float tuft = vnoise(vec2(u * 2.1, v * 0.7 + 7.0));
	float blade = h2(vec2(floor(u * 10.0 + 0.5) + 5.0, floor(v * 1.3 + h1(floor(u * 10.0 + 0.5)) * 5.0)));
	return down * -(tuft * 0.42 + blade * 0.20) * on;
}

// Over 0 where a hill shows its stone: on ground steeper than about 45 degrees, with turf left on its ledges, and here and there an
// outcrop on a gentler back. Asked of the place in space, so that it neither runs down the slope in stripes nor ends at a cell.
float crag_shows(vec3 p, float steep, float px) {
	float mid = 1.0 - smoothstep(0.8, 3.0, px);
	float n = (vnoise3(p * vec3(0.11, 0.34, 0.11) + 60.0) - 0.5) * 1.15;
	n += (vnoise3(p * vec3(0.52, 1.15, 0.52) - 31.0) - 0.5) * 0.62 * mid;
	n += (vnoise3(p * vec3(2.3, 3.6, 2.3) + 13.0) - 0.5) * 0.26 * (1.0 - smoothstep(0.12, 0.4, px));
	return min(steep, 1.9) - 1.0 + n;
}


int frayed(vec2 xz, int mat, int state, float px) {
	vec2 q = floor(xz * 16.0 + 0.002) / 16.0;
	vec2 far_j = vec2(vnoise(q * 0.8 + 3.0), vnoise(q * 0.8 + vec2(41.0, -17.0))) - 0.5;
	vec2 near_j = (vec2(vnoise(q * 2.9 - 5.0), vnoise(q * 2.9 + vec2(-23.0, 11.0))) - 0.5) * (1.0 - smoothstep(0.25, 1.0, px));
	float reach = mat == M_DIRT || mat == M_RUT ? 0.4 : 1.0;
	int m = cover_at(q + (far_j * 1.7 + near_j * 0.9) * reach);
	if (m >= 0 && grown(m / 4)) {
		mat = m / 4;
		state = m - mat * 4;
	}
	int t = cover_at(q + (far_j.yx * 3.4 + near_j.yx * 1.8) * reach);      // the tones wander further than the covers
	if (t >= 0 && t / 4 == mat) {
		state = t - mat * 4;
	}
	return mat * 4 + state;
}

int cover_any(vec2 xz) {      // the cover as it was laid, in the country and in Belorgard; -1 where nothing tells it
	int c = cover_at(xz);
	return c < 0 && home_cover_on && max(abs(xz.x), abs(xz.y)) < 256.0 ? int(texelFetch(home_cover, ivec2((xz + 256.0) * 4.0), 0).r * 255.0 + 0.5) : c;
}

bool soft(int m) {      // covers that run into one another; paving, kerb and tilled rows keep their lines
	return grown(m) || m == M_YARD || m == M_MUD;
}

bool trod(int m) {
	return m == M_DIRT || m == M_RUT || m == M_YARD || m == M_MUD;
}

// The cover at xz for an eye that is near: no cell of a quarter metre shows. Where two covers meet each reaches over the other in tongues and
// single tufts, by how much of it lies round the place; the four tones of one cover run into one another.
// `tone`: what its colour is multiplied by; `meet` over 0: turf worn thin by the way beside it, under 0: a way with turf beside it.
int soft_cover(vec2 xz, int own, out vec3 tone, out float meet) {
	tone = vec3(1.0);
	meet = 0.0;
	vec2 q = floor(xz * 16.0 + 0.002) / 16.0;
	vec2 g = q * 4.0 - 0.5 + (vec2(vnoise(q * 0.9 + 3.0), vnoise(q * 0.9 + vec2(41.0, -17.0))) - 0.5) * 3.0
		+ (vec2(vnoise(q * 3.1 - 5.0), vnoise(q * 3.1 + vec2(-23.0, 11.0))) - 0.5) * 1.6;
	vec2 i = floor(g);
	vec2 f = g - i;
	int m[4];
	bool one = true;
	for (int k = 0; k < 4; k++) {
		m[k] = cover_any((i + vec2(float(k & 1), float(k >> 1)) + 0.5) * 0.25);
		if (m[k] < 0) {
			return own;
		}
		m[k] = soft(m[k] / 4) ? m[k] : own;
		one = one && m[k] / 4 == m[0] / 4;
	}
	int win = m[0] / 4;
	if (!one) {
		// The nine cells round it, each the less the further off.
		vec2 c = floor(g + 0.5);
		vec2 d = g - c;
		vec3 wx = vec3(0.5 * (0.5 - d.x) * (0.5 - d.x), 0.75 - d.x * d.x, 0.5 * (0.5 + d.x) * (0.5 + d.x));
		vec3 wz = vec3(0.5 * (0.5 - d.y) * (0.5 - d.y), 0.75 - d.y * d.y, 0.5 * (0.5 + d.y) * (0.5 + d.y));
		int n[9];
		for (int k = 0; k < 9; k++) {
			int a = cover_any((c + vec2(float(k % 3), float(k / 3)) - 0.5) * 0.25);
			n[k] = a >= 0 && soft(a / 4) ? a : own;
		}
		float best = -1.0;
		float worn_by = 0.0;
		for (int a = 0; a < 4; a++) {
			int mat = m[a] / 4;
			float score = (vnoise(q * 4.3 + float(mat) * 7.3) - 0.5) * 0.42 + (h2(floor(q * 8.0 + 0.01) + float(mat) * 3.1) - 0.5) * 0.24;
			for (int k = 0; k < 9; k++) {
				score += n[k] / 4 == mat ? wx[k % 3] * wz[k / 3] : 0.0;
			}
			if (score > best) {
				best = score;
				win = mat;
			}
		}
		for (int k = 0; k < 9; k++) {
			worn_by += trod(n[k] / 4) ? wx[k % 3] * wz[k / 3] : 0.0;
		}
		meet = trod(win) ? worn_by - 1.0 : smoothstep(0.05, 0.55, worn_by + (vnoise(q * 6.1 + 19.0) - 0.5) * 0.3);
	}
	f = f * f * (3.0 - 2.0 * f);
	int state = 0;
	float most = -1.0;
	float w[4];
	for (int k = 0; k < 4; k++) {
		w[k] = m[k] / 4 == win ? ((k & 1) == 1 ? f.x : 1.0 - f.x) * ((k >> 1) == 1 ? f.y : 1.0 - f.y) + 0.001 : 0.0;
		if (w[k] > most) {
			most = w[k];
			state = m[k] - win * 4;
		}
	}
	// In the shades of the land there. Where lands meet, of each by its share: read from the nearest texel alone, the tone jumped along the
	// texel's straight edge.
	vec2 lg = (xz - look_rect.xy) / look_rect.z - 0.5;
	ivec2 l0 = ivec2(floor(lg));
	vec2 lf = fract(lg);
	int row[4];
	for (int k = 0; k < 4; k++) {
		row[k] = look_home_only ? look_home_row : int(lk_texel(l0 + ivec2(k & 1, k >> 1)).r * 255.0 + 0.5);
		row[k] = row[k] < 0 || win == M_YARD ? look_def_row : row[k];
	}
	bool same = row[0] == row[1] && row[0] == row[2] && row[0] == row[3];
	tone = vec3(0.0);
	for (int l = 0; l < (same ? 1 : 4); l++) {
		vec3 sum = vec3(0.0);
		float of = 0.0;
		for (int k = 0; k < 4; k++) {
			if (w[k] > 0.0) {
				sum += lk_pal(row[l], m[k]).rgb * w[k];
				of += w[k];
			}
		}
		float by = same ? 1.0 : ((l & 1) == 1 ? lf.x : 1.0 - lf.x) * ((l >> 1) == 1 ? lf.y : 1.0 - lf.y);
		tone += by * sum / of / max(lk_pal(row[l], win * 4 + state).rgb, vec3(0.004));
	}
	return win * 4 + state;
}

// The stone a sixteenth `v` belongs to: its middle in metres (xy), and whether v lies in a joint (z). As setts and slabs lay them.
vec3 stone_of(vec2 v, int mat) {
	bool flag = mat == M_FLAG;
	vec2 s = flag ? vec2(10.0, 7.0) : vec2(5.0, 3.0);
	vec2 p = mat == M_COBBLE_Z ? v.yx : v;
	float row = floor(p.y / s.y);
	float push = floor(h1(flag ? row + 3.0 : row) * s.x);
	float col = floor((p.x + push) / s.x);
	vec2 mid = vec2(col * s.x - push, row * s.y) + (s + 1.0) * 0.5;
	float joint = p.y - row * s.y < 1.0 || p.x + push - col * s.x < 1.0 ? 1.0 : 0.0;
	return vec3((mat == M_COBBLE_Z ? mid.yx : mid) / 16.0, joint);
}

// Where a paved way ends. Its cells are a quarter metre and its strips are laid square to the map, so its edge was a saw's teeth of
// whole pale tiles. Here the edge is the middle line of those teeth, and gives out stone by stone: some are gone, a few lie
// further out, the last sink into trodden earth and moss. x: the cover here as material * 4 + state; y: 1 for a sunken stone.
ivec2 paved_edge(vec3 wp, int own, float px) {
	int here = own / 4;
	if (px > 0.3 || here == M_KERB) {
		return ivec2(own, 0);
	}
	// Away from any edge four looks are the whole cost.
	bool laid = paved(here);
	bool edge = false;
	for (int k = 0; k < 4 && !edge; k++) {
		int m = cover_at(wp.xz + (vec2(float(k & 1), float(k >> 1)) - 0.5) * 1.7);
		edge = m >= 0 && paved(m / 4) != laid;
	}
	if (!edge) {
		return ivec2(own, 0);
	}
	vec2 v = floor(wp.xz * 16.0 + 0.002);
	int pave = laid ? own : -1;
	for (int k = 0; k < 8 && pave < 0; k++) {
		float a = float(k) * 0.7854;
		int m = cover_at(wp.xz + vec2(cos(a), sin(a)) * (k % 2 == 0 ? 0.5 : 1.0));
		pave = m >= 0 && paved(m / 4) && m / 4 != M_KERB ? m : pave;
	}
	if (pave < 0) {
		return ivec2(own, 0);
	}
	vec3 stone = stone_of(v, pave / 4);
	float sum = 0.0;
	int ground = laid ? -1 : own;
	for (int k = 0; k < 12; k++) {
		float a = float(k) * 0.5236 + 0.26;
		int m = cover_at(stone.xy + vec2(cos(a), sin(a)) * ((k & 1) == 0 ? 0.95 : 0.5));
		sum += m < 0 ? (laid ? 1.0 : 0.0) : (paved(m / 4) ? 1.0 : 0.0);
		ground = ground < 0 && m >= 0 && !paved(m / 4) ? m : ground;
	}
	if (ground < 0) {
		return ivec2(own, 0);
	}
	sum /= 12.0;
	vec2 id = floor(stone.xy * 16.0);
	float need = 0.47 + (h2(id + 3.0) - 0.5) * 0.30 + (vnoise(stone.xy * 0.9 + 17.0) - 0.5) * 0.34;
	if (sum > need && (stone.z < 0.5 || sum > need + 0.22)) {
		int state = pave - pave / 4 * 4;
		return ivec2(pave / 4 * 4 + (sum < need + 0.26 && h2(id + 11.0) < 0.6 && vnoise(v * 0.4 + 31.0) > 0.52 ? 2 : state), sum < need + 0.16 ? 1 : 0);
	}
	// Between and beside the last stones the ground is trodden, in patches; turf comes up to it where nobody steps.
	bool trod = sum > 0.16 + 0.36 * vnoise(floor(wp.xz * 8.0 + 0.002) / 8.0 * 1.7 + 5.0) + 0.12 * h2(floor(v / 2.0));
	return ivec2(trod ? M_DIRT * 4 + (h2(floor(v / 3.0) + 7.0) < 0.5 ? 1 : 2) : ground, 0);
}

// The wind's ripples in sand or snow at p: height -1..1 (x) and the lean along WIND (y).
const vec2 WIND = vec2(0.89, 0.45);
vec2 ripples(vec2 p, float len) {
	float ph = (dot(p, WIND) + (vnoise(p * 0.31) - 0.5) * 2.6 * len + (vnoise(p * 1.1 + 9.0) - 0.5) * 1.1 * len) * 6.2832 / len;
	return vec2(sin(ph) * 0.75 + sin(ph * 2.0 + 0.9) * 0.25, cos(ph));
}

// The lie of fallen snow at p, 0..1: soft humps a stride across, smaller ones on them.
float snow_lie(vec2 p) {
	return vnoise(p * 0.55 + 13.0) * 0.58 + vnoise(p * 1.7 - 21.0) * 0.28 + vnoise(p * 5.3 + 7.0) * 0.14;
}

// How a crag's blocks turn the light at p: masses as broad as a house, and on them blocks where a pixel is small enough. In whole
// blocks of two or three pixels and more, so that an edge is an edge; smooth, it lay on the mountain like a smear.
vec3 crag_turn(vec3 p, float px) {
	float b = exp2(ceil(log2(max(px * 2.5, 0.5))));
	p = (floor(p / b + 0.002) + 0.5) * b;
	vec3 q = p * vec3(0.043, 0.071, 0.043);
	vec3 turn = vec3(vnoise3(q), vnoise3(q + 31.7), vnoise3(q - 17.3)) - 0.5;
	float close = 1.0 - smoothstep(1.5, 5.0, px);
	if (close > 0.0) {
		q = p * vec3(0.15, 0.31, 0.15);
		turn += (vec3(vnoise3(q - 7.1), vnoise3(q + 11.9), vnoise3(q + 53.3)) - 0.5) * 0.7 * close;
	}
	return turn;
}

// Fallen needles at p, each a finger long and lying as it fell: over 0 a pale one, under 0 a dark one.
float needles(vec2 p) {
	float tone = 0.0;
	for (int lay = 0; lay < 3; lay++) {
		vec2 q = p / 0.11 + float(lay) * vec2(0.37, 0.61);
		vec2 c = floor(q);
		vec2 seed = c + float(lay) * 57.0;
		float turn = h2(seed + 3.0) * 3.1416;
		vec2 l = (q - c - 0.5 - (vec2(h2(seed + 9.0), h2(seed + 13.0)) - 0.5) * 0.3) * 0.11;
		l = vec2(l.x * cos(turn) + l.y * sin(turn), l.y * cos(turn) - l.x * sin(turn));
		if (abs(l.x) < 0.034 && abs(l.y) < 0.0035 && h2(seed + 21.0) < 0.62) {
			tone = h2(seed + 31.0) > 0.35 ? 0.45 : -0.35;
		}
	}
	return tone;
}

// A bank's cover: x = material * 4 + shade, y = 1 just under the edge of a turf that hangs over bare soil.
ivec2 bank_cover(vec3 wp, float steep, int mat, int state) {
	vec3 p = floor(wp * 8.0 + 0.002) / 8.0;                    // ragged by the voxel, never a drawn line
	// Where the ground eases off its own cover comes back, tuft by tuft; needles and litter lie on steeper ground than that.
	float own = vnoise3(p * vec3(0.9, 1.6, 0.9) + 23.0) * 0.6 + vnoise3(p * vec3(2.9, 4.0, 2.9) - 7.0) * 0.4;
	if (smoothstep(mat == 3 ? 0.22 : 0.4, mat == 3 ? 0.95 : 0.7, steep) < own) {
		return ivec2(mat * 4 + state, 0);
	}
	float lean = mat == M_SCREE ? 0.08 : (mat == 3 ? 0.06 : 0.0);
	float bare = bank_bare(p, steep) + lean;
	int tone = clamp(int(vnoise3(p * vec3(0.7, 1.9, 0.7) + 11.0) * 5.0 - 0.5), 0, 3);
	if (bare > 0.0) {
		float above = bank_bare(p + vec3(0.0, 0.22, 0.0), steep) + lean;
		return ivec2(M_SOIL * 4 + tone, above <= 0.0 ? 1 : 0);
	}
	int turf = (mat == 3 || mat == M_SOIL || mat == M_SCREE) ? 0 : mat;
	return ivec2(turf * 4 + tone, 0);
}

// The far ground's cover (RegionPager.far_ground_arrays), chosen by the page cells' own rules (RegionPageField._page_material) from
// what the design says of the place: material * 4 + shade. f = forest, dry, rock, moss; hol = hollow over 0, crest under it;
// wet = metres of water over the ground; px = metres of ground a pixel covers: what is finer than that is left out.
int far_cover(vec3 p, float slope, vec4 f, float hol, float wet, float px) {
	float mid = 1.0 - smoothstep(1.0, 4.0, px);
	float fine = 1.0 - smoothstep(0.3, 1.1, px);
	float drift = vnoise(p.xz * 0.035 + vec2(11.0, -5.0));
	float blob = 0.5 + (vnoise(p.xz * 0.155 + vec2(3.0, -7.0)) - 0.5) * mid;
	float pr = blob * 0.7 + drift * 0.3;
	float e = (vnoise(p.xz * 0.9 + vec2(1.5, -4.5)) - 0.5) * 0.24 * fine + (vnoise(p.xz * 0.23 + vec2(-6.0, 2.0)) - 0.5) * 0.36 * mid;
	e += (vnoise(vec2(p.y * 1.3 + p.x * 0.25, p.z * 0.25 - 8.0)) - 0.5) * 0.7 * smoothstep(0.5, 1.1, slope) * fine;
	// On a steep hill a pattern laid out on the map hangs down the slope in spikes: there it is asked of the place in space.
	e = mix(e, (vnoise3(p * vec3(0.31, 0.62, 0.31) + 4.0) - 0.5) * 0.5 * mid, smoothstep(0.45, 0.9, slope));
	int shade = clamp(int((pr + e * 0.25 - 0.2) * 6.6), 0, 3);
	if (wet > -0.35 + e) {
		return (blob > 0.5 ? M_SAND : M_GRAVEL) * 4 + 1 + shade / 2;
	}
	float crest = max(-hol, 0.0);
	float dip = max(hol, 0.0);
	float near_water = 1.0 - smoothstep(0.5, 4.0, -wet);
	float bare = smoothstep(0.35, 0.95, slope) * 0.95 + f.z * 0.55 + crest * (0.12 + f.z * 0.3) - dip * 0.45 + e;
	float moist = dip * 0.55 + near_water * 0.6 + (drift - 0.5) * 0.55 - f.y * 0.25 - slope * 0.3 + e;
	float parched = crest * 0.45 + slope * 0.6 + f.y * 0.42 - (drift - 0.5) * 0.7 - dip * 0.4 - near_water * 0.5 + e;
	int m = 0;
	if (slope > 1.0 + e * 0.8 || bare > 0.62) {
		float warp = (vnoise(p.xz * 0.07 + vec2(4.0, -6.0)) - 0.5) * 5.0;
		float ledge = mix(0.5, vnoise(vec2(p.y * 0.85 + warp, 7.5)), mid) * 0.6 + vnoise(p.xz * 0.31) * 0.4;
		ledge += (vnoise3(p * vec3(0.047, 0.083, 0.047) + 9.0) - 0.5) * 0.55;      // turf holds on some ledges and not on others: on every one it drew a contour map
		float hold = 0.50 + 0.28 * smoothstep(0.9, 1.9, slope) + f.z * 0.12;
		m = ledge < hold ? M_ROCK : (ledge < hold + 0.05 ? M_SCREE : 0);
	} else if (bare > 0.52) {
		m = M_SCREE;
	}
	if (m != 0) {
		float bed = p.y * 0.31 + (vnoise(p.xz * 0.021 + vec2(7.0, -3.0)) - 0.5) * 4.0 + e * 0.6;
		return m * 4 + min(1 + int(vnoise(vec2(bed, 3.5)) * 2.99), 3);
	}
	if (f.w > 0.02 && f.w * 0.55 + moist * 0.5 > 0.5) {
		m = M_MOSS;
	} else if (f.x * (1.0 - 0.7 * smoothstep(0.35, 0.9, slope)) + e * 0.7 > 0.3 + vnoise(p.xz * 0.07 + vec2(-3.0, 8.0)) * 0.45) {
		m = 3;
	} else if (moist > 0.26) {
		m = 1;
	} else if (parched > 0.3) {
		m = 2;
	}
	return m * 4 + shade;
}

// Weathered bedrock (region pages): slabs of no two alike, parted by crooked cracks two voxels wide, the odd one
// split again. Returns (crack 0..1, slab tone -1..1, slab hash). Never a course or a row: bare hills read as paving.
vec3 bedrock(vec2 v) {
	vec2 p = floor(v / 2.0) / 17.0;
	p += (vec2(vnoise(p * 1.7 + 3.0), vnoise(p * 1.7 - 9.0)) - 0.5) * 0.9;
	p.x *= 0.62;
	vec2 c = floor(p);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 q = c + vec2(float(i), float(j));
			vec2 o = q + vec2(h2(q + 1.3), h2(q + 8.1)) - p;
			float d = dot(o, o);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = q;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	float gap = sqrt(d2) - sqrt(d1);
	float hs = h2(id + 21.0);
	return vec3(gap < 0.055 + 0.05 * hs ? 1.0 : 0.0, floor(hs * 5.0) / 2.0 - 1.0, hs);
}

// Where clay has dried and cracked, 0..1.
float clay_zone(vec2 xz) {
	return smoothstep(0.36, 0.50, vnoise(xz * 0.085 + 19.0) * 0.85 + vnoise(xz * 0.7 - 11.0) * 0.15);
}

// Dried clay at p (metres): plates 0.4 to 1.2 m across, no two alike. x = the open joint round a plate, y = its curled rim, both
// 0..1, z = the plate's own number. `mid` = the plate's middle.
vec3 clay_plates(vec2 p, out vec2 mid) {
	p += (vec2(vnoise(p * 2.3 + 3.0), vnoise(p * 2.3 - 9.0)) - 0.5) * 0.22;
	vec2 q = p / 0.8;
	vec2 c = floor(q);
	float d1 = 9.0;
	vec2 id = vec2(0.0);
	vec2 to = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(ivec2(c) + ivec2(i, j));
			vec2 o = g + vec2(h2(g + 1.3), h2(g + 8.1)) * 0.9 - q;
			float d = dot(o, o);
			if (d < d1) {
				d1 = d;
				id = g;
				to = o;
			}
		}
	}
	mid = (id + 0.5) * 0.8;
	float edge = 9.0;                    // to the nearest border, in metres: joints of one width, whatever the plate's size
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 g = vec2(ivec2(id) + ivec2(i, j));
			if (i != 0 || j != 0) {
				vec2 o = g + vec2(h2(g + 1.3), h2(g + 8.1)) * 0.9 - q;
				edge = min(edge, dot((to + o) * 0.5, normalize(o - to)) * 0.8);
			}
		}
	}
	float own = h2(id + 21.0);
	float w = mix(0.012, 0.030, own);
	return vec3(1.0 - smoothstep(w, w + 0.008, edge), smoothstep(w, w + 0.012, edge) * (1.0 - smoothstep(w + 0.02, w + 0.085, edge)), own);
}

// A crack in the ice that has long closed: water froze in it, clear blue, with a white line of air down its middle. No gap: a
// dark one read as a hole to fall into. It asks only for the place, so it runs on down a step's riser and over the next.
vec3 ice_seam(vec3 alb, vec2 xz, float ice) {
	float along = dot(xz, WIND);
	float across = dot(xz, vec2(-WIND.y, WIND.x));
	float at = (along + (vnoise(xz * 0.035) - 0.5) * 16.0 + (vnoise(xz * 0.4) - 0.5) * 1.6) / 17.0;
	float a = abs(fract(at) - 0.5) * 17.0;                       // metres from its middle
	float wide = smoothstep(0.50, 0.72, vnoise(vec2(across * 0.045 + 5.0, floor(at) * 7.0))) * (0.16 + 0.20 * vnoise(vec2(across * 0.3, floor(at) * 3.0 + 9.0)));
	if (wide < 0.02 || a > wide) {
		return alb;
	}
	vec3 c = mix(vec3(0.17, 0.40, 0.52), vec3(0.40, 0.62, 0.71), smoothstep(0.15, 0.95, a / wide));
	c = mix(c, vec3(0.66, 0.78, 0.83), 0.6 * (1.0 - smoothstep(0.02, 0.05, abs(a - wide * 0.45 * vnoise(vec2(across * 0.9, 3.0))))));
	float snowed = smoothstep(0.42, 0.62, vnoise(xz * 0.7 + 23.0));     // snow lies over it in places
	return mix(alb, c, ice * (1.0 - smoothstep(wide * 0.75, wide, a)) * (1.0 - 0.75 * snowed));
}

// What lies open where no turf covers it: sand and snow under the wind, earth dried into plates, ice with its crevasses, stones.
vec3 bare_skin(vec3 alb, vec3 wp, vec2 v, int mat, float px, float fade, float white, vec4 skin, float clay, vec3 plate, inout float lean) {
	float open = 1.0 - white;
	float sand = max(skin.y, mat == M_SAND ? 0.8 : 0.0) * open * (mat == M_DIRT || mat == M_RUT ? 0.0 : 1.0);
	float seen = 1.0 - smoothstep(0.05, 0.16, px);
	if (sand > 0.02 && seen > 0.0) {
		sand *= smoothstep(0.28, 0.55, vnoise(wp.xz * 0.11 + 5.0)) * seen;       // rippled here, swept smooth there
		vec2 r = ripples(wp.xz, 0.42);
		alb *= 1.0 + 0.10 * r.x * sand;
		lean += r.y * 0.16 * sand;
	}
	if (white > 0.02) {
		// Snow: long hard waves the wind has cut, blue where they fall away.
		float w = white * (1.0 - smoothstep(0.25, 1.0, px)) * smoothstep(0.30, 0.62, vnoise(wp.xz * 0.06 - 3.0));
		vec2 r = ripples(wp.xz * vec2(1.0, 0.8), 1.9);
		alb = mix(alb, alb * vec3(0.84, 0.91, 1.0), w * (0.5 - 0.5 * r.x));
		lean += r.y * 0.10 * w;
		alb = mix(alb, alb * vec3(0.88, 0.93, 1.0), white * smoothstep(0.35, 0.75, vnoise(wp.xz * 0.024 + 7.0)) * 0.6);
		// The long swells of a snowfield, some fifteen metres from crest to crest: without them a white slope at noon had no shape at all.
		float broad = white * (1.0 - smoothstep(0.8, 4.0, px));
		if (broad > 0.01) {
			vec2 q = wp.xz * vec2(0.15, 0.12) + 50.0;
			float swell = snow_lie(q);
			// Its shade falls in steps along the ground's own small squares: run into one another they were a blur, not snow.
			float tone = smoothstep(0.62, 0.34, snow_lie((floor(wp.xz * 8.0) + 0.5) * 0.125 * vec2(0.15, 0.12) + 50.0));
			float at = tone * 4.0;
			tone = mix(tone, (floor(at) + smoothstep(0.42, 0.58, fract(at))) * 0.25, 1.0 - smoothstep(0.06, 0.25, px));
			alb = mix(alb, alb * vec3(0.58, 0.72, 0.93), broad * tone * 0.7);
			lean += (snow_lie(q + WIND * 0.2) - swell) * 1.8 * broad;
		}
		// It lies in humps and hollows: the hollows hold the sky's blue, the side toward the light is lit, and the crust has a grain.
		float close = white * (1.0 - smoothstep(0.08, 0.4, px));
		if (close > 0.01) {
			float lie = snow_lie(wp.xz);
			float deep = smoothstep(0.60, 0.34, snow_lie((floor(wp.xz * 16.0) + 0.5) * 0.0625));
			deep = mix(deep, floor(deep * 4.0 + 0.5) * 0.25, 1.0 - smoothstep(0.02, 0.08, px));
			alb = mix(alb, alb * vec3(0.60, 0.74, 0.95), close * deep * 0.85);
			lean += (snow_lie(wp.xz + WIND * 0.22) - lie) * 2.4 * close;
			alb *= 1.0 + (vnoise(floor(v) * 0.5 + 3.0) - 0.5) * 0.16 * close * fade;
		}
	}
	if (clay > 0.01) {
		alb *= 1.0 + clay * open * fade * ((plate.z - 0.5) * 0.16 + plate.y * 0.17 - plate.x * 0.62);
	}
	if (skin.w > 0.02 && mat < 4) {
		// Ice: blue in its depth and veined with white, with old cracks across its flow.
		float vein = 1.0 - smoothstep(0.012, 0.04, abs(vnoise(wp.xz * 0.23 + 40.0) - 0.5));
		alb = mix(alb, alb * vec3(0.62, 0.84, 1.0), skin.w * open * smoothstep(0.35, 0.8, vnoise(wp.xz * 0.05 + 60.0)) * 0.7);
		alb = mix(alb, vec3(0.62, 0.72, 0.78), vein * open * skin.w * 0.35 * (1.0 - smoothstep(0.2, 0.6, px)));
		alb = ice_seam(alb, wp.xz, skin.w);
	}
	if (skin.x < 0.95 && mat != M_DIRT && mat != M_RUT) {
		// Stones lying loose, thick in some places and none in others.
		float strewn = smoothstep(0.50, 0.78, vnoise(v * 0.021 + 71.0)) * (1.0 - skin.x) * open * fade;
		vec2 c = floor(v / 6.0);
		float rad = 6.0 * (0.12 + 0.20 * h2(c + 71.0));
		vec2 o = (c + 0.5) * 6.0 + (vec2(h2(c + 3.0), h2(c + 9.0)) - 0.5) * (6.0 - rad * 2.0);
		vec2 l = v - o;
		if (length(l) < rad && h2(c + 5.0) < strewn) {
			alb *= (0.80 + 0.42 * h2(c + 41.0)) * (l.y > rad - 1.3 ? 0.72 : 1.0);
		}
	}
	return alb;
}

// 1 where a block that meets this corner is shown.
float shown(vec2 xz) {
	float on = 0.0;
	ivec2 n = textureSize(shown_map, 0) - 1;
	for (int k = 0; k < 4; k++) {
		vec2 at = xz + (vec2(float(k & 1), float(k >> 1)) - 0.5) * 2.0;
		on = max(on, texelFetch(shown_map, clamp(ivec2(floor((at - shown_rect.xy) / shown_rect.z)), ivec2(0), n), 0).r);
	}
	return on;
}

void vertex() {
	sunk = 0.0;
	if (UV.y > 19.5) {
		sunk = shown((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
		VERTEX.y += (UV.y - 20.0) * (1.0 - sunk);
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = NORMAL;
	if (fract(UV.y) > 0.05 && fract(UV.y) < 0.07 && NORMAL.y < 0.06) {
		world_nrm = normalize(vec3(NORMAL.x, 0.06, NORMAL.z));       // the rock's body (RockBody.BODY_KIND): a plumb face of it is no wall of voxels, and what hangs over is the same stone (an arch's belly was grey beside its red sides)
	}
	mat_state = UV.x;
	face_kind = UV.y;
	corner = COLOR.rgb;
}

// The beds the hill is made of run on through it, level but for a slow swell: seen from afar as well.
float hill_beds(vec3 p, float up) {
	float lie = p.y * 0.9 + vnoise(p.xz * 0.045) * 3.0;
	return 0.90 + 0.20 * vnoise(vec2(lie, 4.5)) * (1.0 - 0.5 * smoothstep(0.93, 1.0, up)) + 0.05 * vnoise(vec2(lie * 3.7, 9.5));
}

void fragment() {
	v_back = 0.0;
	vec3 alb = corner_shade(COLOR.rgb, corner, 0.45, 2.2);
	float rough = 0.94;
	float spec = 0.22;
	int ms = int(mat_state + 0.5);
	int mat = ms / 4;
	if (falls_at.w > 0.5 && mat == M_WET && length(world_pos.xz - falls_at.xy) < 42.0) {
		// The same stone as beside it (falls_at, below, wets it): cell by cell it was a black saw's edge at the lip, and black holes through the sheet.
		alb = falls_rock;
		mat = M_ROCK;
		ms = M_ROCK * 4 + 2;
	}
	int state = ms - mat * 4;
	float fade = 1.0 - smoothstep(detail_near, detail_far, -VERTEX.z);
	float px = length(fwidth(world_pos.xz));
	float under_lip = 1.0;
	bool far_ground = region_look && face_kind > 19.5;
	float lean = 0.0;                    // how the wind's ripples lean the ground at the pixel
	float white = 0.0;                   // the snow there
	float steep = world_nrm.y > 0.04 ? length(world_nrm.xz) / world_nrm.y : 0.0;
	float damp = 0.0;
	float frost = 0.0;
	float falls_wet = 0.0;
	float falls_lip = 1.0;
	vec4 skin = vec4(1.0, 0.0, 0.0, 0.0);
	if (region_look) {
		skin = look_skin(world_pos, damp, frost);
	}
	if (far_ground) {
		ms = far_cover(world_pos, length(world_nrm.xz) / max(world_nrm.y, 0.05), COLOR, UV.x, UV2.x, px);
		mat = ms / 4;
		state = ms - mat * 4;
		alb = lk_pal(look_def_row, ms).rgb;
	}
	vec2 root = vec2(0.0);               // from the pixel to where its cover is rooted
	vec3 tone = vec3(1.0);
	float meet = 0.0;
	// Belorgard in its own climate has no page of the country, but its cells are told too (home_cover): near by its ways end as softly.
	bool home_soft = !region_look && home_cover_on && px < SOFT_PX && textureSize(look_pal, 0).x > 80;
	// The ground a place brings with it (OwnGround) lies over the page, and the page tells only the turf under it: it says itself where it is bare.
	bool bared = false;
	if (UV2.x > 63.5 && !far_ground && world_nrm.y > 0.04) {
		vec2 q = floor(world_pos.xz * 16.0 + 0.002) / 16.0;
		float torn = 1.0 - smoothstep(0.1, 0.6, px);
		bared = UV2.y + ((vnoise(q * 4.3 + 11.0) - 0.5) * 0.5 + (h2(floor(q * 8.0 + 0.01) + 5.0) - 0.5) * 0.24) * torn > 0.5;
		int here = (bared ? int(UV2.x - 63.5) : (mat < 4 ? mat : 0)) * 4 + clamp(int(vnoise(q * 0.7 + 5.0) * 4.0), 0, 3);
		if (bared || mat >= 4) {
			alb *= lk_pal(look_def_row, here).rgb / max(lk_pal(look_def_row, ms).rgb, vec3(0.004));
			ms = here;
			mat = ms / 4;
			state = ms - mat * 4;
		}
	}
	if (!bared && (region_look || home_soft) && !far_ground && world_nrm.y > 0.04 && (grown(mat) || (px < SOFT_PX && soft(mat)))) {
		root = hung(world_pos.xz, world_nrm, px);
		int fr = px < SOFT_PX ? soft_cover(world_pos.xz + root, ms, tone, meet) : frayed(world_pos.xz + root, mat, state, px);
		if (fr != ms) {
			alb *= lk_pal(look_def_row, fr).rgb / max(lk_pal(look_def_row, ms).rgb, vec3(0.004));
			ms = fr;
			mat = ms / 4;
			state = ms - mat * 4;
		}
	}
	int cover_ms = ms;
	if (home_soft) {
		alb *= tone;
		alb = mix(alb, lk_pal(look_def_row, M_DIRT * 4 + 1).rgb, 0.55 * max(meet, 0.0));
	}
	float sunken = 0.0;
	if (region_look && !far_ground && world_nrm.y > 0.6) {
		ivec2 pe = paved_edge(world_pos, ms, px);
		if (pe.x != ms) {
			alb *= lk_pal(look_def_row, pe.x).rgb / max(lk_pal(look_def_row, ms).rgb, vec3(0.004));
			ms = pe.x;
			mat = ms / 4;
			state = ms - mat * 4;
		}
		sunken = float(pe.y);
	}
	if (region_look && world_nrm.y > 0.04 && world_nrm.y < 0.965 && (mat < 4 || mat == M_VERGE || mat == M_SOIL || mat == M_MOSS || mat == M_SCREE)) {
		// A bank's cover lies in patches along the slope. The page's cells are squares on the map, so on a steep bank each is an
		// upright strip, and a cover chosen cell by cell hung there like a pleated curtain: here it is chosen by the place itself.
		ivec2 bk = bank_cover(world_pos, sqrt(1.0 - world_nrm.y * world_nrm.y) / world_nrm.y, mat, state);
		if (bk.x != ms) {
			alb *= lk_pal(look_def_row, bk.x).rgb / max(lk_pal(look_def_row, ms).rgb, vec3(0.004));
			ms = bk.x;
			mat = ms / 4;
			state = ms - mat * 4;
		}
		under_lip = bk.y > 0 ? 0.66 : 1.0;
	}
	if (region_look && world_nrm.y > 0.04 && skin.x > 0.6 && steep > 0.12 && (mat < 4 || mat == M_ROCK || mat == M_SCREE || mat == M_MOSS || mat == M_SOIL)) {
		// Where turf grows it covers a hill's back, and stone shows where the hill is too steep to hold it.
		vec3 at_root = world_pos + vec3(root.x, length(root) * steep, root.y);
		float bare_rock = crag_shows(at_root, steep, px);
		int now = ms;
		if (bare_rock > 0.0) {
			now = M_ROCK * 4 + 2;
			under_lip = !far_ground && crag_shows(at_root + vec3(0.0, 0.25, 0.0), steep, px) <= 0.0 ? 0.72 : 1.0;
		} else if (mat == M_ROCK || mat == M_SCREE) {
			// Thin turf round the stone, greener the further from it.
			now = (bare_rock > -0.08 ? 2 : 0) * 4 + clamp(int(vnoise(at_root.xz * 0.35 - 6.0) * 4.0), 0, 3);
			under_lip = 1.0;
		}
		if (now != ms) {
			alb *= lk_pal(look_def_row, now).rgb / max(lk_pal(look_def_row, ms).rgb, vec3(0.004));
			ms = now;
			mat = ms / 4;
			state = ms - mat * 4;
		}
	}
	if (region_look && mat == M_ROCK && world_nrm.y > 0.04 && steep > 0.45) {
		// A crag's stone in one colour, its beds soft in it. Its cells' four tones lay side by side with a hard, spiked edge.
		float bed = world_pos.y * 0.31 + (vnoise(world_pos.xz * 0.021 + vec2(7.0, -3.0)) - 0.5) * 4.0 + (vnoise3(world_pos * vec3(0.4, 0.8, 0.4)) - 0.5) * 0.6;
		alb *= lk_pal(look_def_row, M_ROCK * 4 + 2).rgb / max(lk_pal(look_def_row, ms).rgb, vec3(0.004)) * (0.93 + 0.14 * vnoise(vec2(bed, 3.5)));
		ms = M_ROCK * 4 + 2;
		state = 2;
	}
	if (region_look && mat == M_ROCK && world_nrm.y > 0.04 && skin.x > 0.3 && skin.x <= 0.6) {
		// Turf and heather keep a hold on a crag, along its ledges: a whole hillside of bare stone read as one grey sheet.
		vec3 q = floor(world_pos * 8.0 + 0.002) / 8.0;
		float hold = vnoise(vec2(q.y * 0.55 + (vnoise(q.xz * 0.07) - 0.5) * 4.0, 21.0)) * 0.45 + vnoise(q.xz * 0.085 + 51.0) * 0.35 + vnoise(q.xz * 0.6 + 8.0) * 0.20;
		if (hold > 0.50 + 0.22 * smoothstep(0.6, 1.9, steep)) {
			int tuft = 2 * 4 + clamp(int(vnoise(q.xz * 0.35 - 6.0) * 4.0), 0, 3);
			alb *= lk_pal(look_def_row, tuft).rgb / max(lk_pal(look_def_row, ms).rgb, vec3(0.004));
			ms = tuft;
			mat = 2;
			state = ms - mat * 4;
		}
	}
	float clay = region_look && !far_ground && skin.z > 0.02 && mat < 4 && world_nrm.y > 0.04 ? skin.z * clay_zone(world_pos.xz) * (1.0 - smoothstep(0.03, 0.12, px)) : 0.0;
	vec3 plate = vec3(0.0);
	vec3 look_pos = world_pos;
	if (clay > 0.01) {
		vec2 mid;
		plate = clay_plates(world_pos.xz, mid);
		if (clay > 0.3) {
			// Dried clay is one tone to a plate, the one its middle has: cells, beds and patches lay across the plates like tiles.
			int c = cover_at(mid);
			int even = (c >= 0 && c / 4 < 4 ? c / 4 : mat) * 4 + 1;
			alb *= lk_pal(look_def_row, even).rgb / max(lk_pal(look_def_row, ms).rgb, vec3(0.004));
			ms = even;
			mat = ms / 4;
			state = 1;
			look_pos.xz = mid;
		}
	}
	if (region_look) {
		float trodden = world_nrm.y > 0.04 && !far_ground ? worn(world_pos.xz, mat, px) : lk_trodden(mat);
		if (fract(face_kind) > 0.0635 && fract(face_kind) < 0.07) {
			trodden = 1.0;                 // a strip of rock too narrow to hold snow (RockBody.BARE_KIND)
		}
		alb = look_ground(alb, ms, look_pos, world_nrm, face_kind, px, trodden, white) * under_lip;   // region pages only (RegionBiomeLook)
		if (ms == cover_ms) {              // (nothing else was laid over it since)
			alb *= mix(tone, vec3(1.0), white);
			if (meet > 0.0) {
				vec3 way = look_recolour(lk_pal(look_def_row, M_DIRT * 4 + 1).rgb, M_DIRT * 4 + 1, world_pos, world_nrm, face_kind);
				alb = mix(alb, way, 0.55 * meet * (1.0 - white));
			}
		}
		// A snowbank that faces a high sun got a third more light than the level snow and burnt out to one white patch without a shape:
		// an eye that is used to the level snow holds it back.
		float over = max(dot(world_nrm, sun_dir), 0.0) / max(sun_dir.y, 0.2) - 1.0;
		alb *= 1.0 - white * smoothstep(0.3, 0.6, sun_dir.y) * (1.0 - 1.0 / (1.0 + 0.9 * max(over, 0.0)));
		if (far_ground) {
			// Snow in a hill's folds sees half the sky and lies blue; without it a white mountain is one flat sheet.
			alb *= mix(vec3(1.0), vec3(0.66, 0.79, 0.98), white * smoothstep(0.02, 0.45, UV.x) * 0.8);
		}
	}
	float body = region_look && fract(face_kind) > 0.05 && fract(face_kind) < 0.07 ? 1.0 : 0.0;      // RockBody.BODY_KIND; its overhangs look down
	if (region_look && mat == M_ROCK && (world_nrm.y > 0.04 || (body > 0.5 && world_nrm.y < -0.04)) && steep > 0.3 && white < 0.9 && skin.w < 0.5) {
		vec4 st = crag_stone(world_pos, world_nrm, px, body, real_rock);
		float k = smoothstep(0.3, 0.55, steep) * (1.0 - white) * (1.0 - skin.w);
		alb *= mix(vec3(1.0), st.rgb, k);
		alb = mix(alb, vec3(dot(alb, vec3(0.36))) * vec3(1.04, 1.12, 0.78), st.a * 0.45 * k * skin.x);
		if (!far_ground) {
			NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(crag_turn(world_pos, px), 0.0)).xyz * 0.7 * k);
		}
	}
	if (falls_at.w > 0.5) {
		// The falls' cliff: the country's rock in the home valley, black and shining where the spray reaches it, moss in the damp beyond.
		vec2 to = max(abs(world_pos.xz - falls_at.xy) - vec2(falls_at.z, 5.0), vec2(0.0));
		bool grown_rock = fract(face_kind) > 0.05 && fract(face_kind) < 0.07;
		if (length(to) < 34.0 && mat == M_ROCK && (world_nrm.y > 0.04 || grown_rock)) {      // (a stone's plumb sides too: they stood dry and pale beside the water)
			float off = length(to) - 3.0 * (1.0 - smoothstep(-1.0, 5.0, world_pos.y)) + (vnoise(world_pos.xz * 0.45 + 7.0) - 0.5) * 3.5 + (vnoise3(world_pos * vec3(1.7, 0.6, 1.7)) - 0.5) * 1.6;
			if (!region_look) {
				vec4 st = crag_stone(world_pos, world_nrm, px, grown_rock ? 0.15 : 0.0, grown_rock ? 0.3 : real_rock);      // (its great faces have few edges of their own: beds and joints are drawn on them)
				st.rgb = pow(st.rgb, vec3(2.2));      // it has been washed for a thousand years: beds and joints stand deep
				falls_lip = smoothstep(0.55, 1.0, st.g) * smoothstep(0.45, 0.75, vnoise3(floor(world_pos * 16.0 + 0.002) * 0.41));      // what shines are the bright beds' edges, grain by grain
				float k = max(smoothstep(0.25, 0.55, length(world_nrm.xz) / max(abs(world_nrm.y), 0.05)), 0.7);      // (level stone too: its tops and slants lay there blank)
				alb *= mix(vec3(1.0), st.rgb, k);
				alb = mix(alb, vec3(dot(alb, vec3(0.36))) * vec3(1.04, 1.12, 0.78), st.a * 0.18 * k);
				NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(crag_turn(world_pos, px), 0.0)).xyz * 0.7 * k);
			} else if (steep < 0.55 && world_nrm.y > 0.04) {
				vec4 st = crag_stone(world_pos, world_nrm, px, grown_rock ? 0.45 : 0.0, real_rock);      // level stone too: the tops and slants lay there blank
				alb *= mix(vec3(1.0), st.rgb, 0.8 * (1.0 - smoothstep(0.3, 0.55, steep)));
			}
			alb *= mix(0.56, 1.0, smoothstep(16.0, 30.0, length(to)));
			float bed = world_pos.y * 0.95 + (vnoise(world_pos.xz * 0.19 + 3.0) - 0.5) * 1.8;
			alb *= mix(1.0, 0.46 + 0.32 * smoothstep(0.25, 0.75, vnoise(vec2(bed, 8.5))), 1.0 - smoothstep(16.0, 30.0, length(to)));      // a dark stone in darker beds, paler out on the dry hill
			float wet = 1.0 - smoothstep(2.5, 10.0, off);
			vec3 grit = floor(world_pos * 16.0 + 0.002) / 16.0;
			float tuft = vnoise3(grit * 5.3 - 7.0) * 0.6 + h2(grit.xz * 16.0 + grit.y * 97.0) * 0.4;      // moss stands in cushions: without them it was a smooth green skin
			tuft = mix(0.5, tuft, 1.0 - smoothstep(0.06, 0.25, px));
			float grows = smoothstep(grown_rock ? 0.49 : 0.54, grown_rock ? 0.56 : 0.62, vnoise3(grit * vec3(0.9, 1.4, 0.9) + 11.0) * 0.7 + vnoise(grit.xz * 3.1) * 0.3 + (tuft - 0.5) * 0.22 + 0.24 * smoothstep(0.45, 0.85, world_nrm.y));
			float mossy = grows * smoothstep(0.5, 2.5, off) * (1.0 - smoothstep(12.0, 22.0, off)) * (1.0 - white);
			alb = mix(alb, vec3(0.052, 0.088, 0.024) * (0.45 + 1.1 * tuft), mossy * 0.85);
			alb *= 1.0 - 0.42 * wet;
			falls_wet = wet * (1.0 - mossy * 0.7);
		} else if (mat < 4 && world_nrm.y > 0.04 && world_pos.z > falls_at.y + 5.0) {
			// Turf on the shelf before the pool: moss runs on through it, or its squares lay on the rock like mats.
			vec3 grit = floor(world_pos * 16.0 + 0.002) / 16.0;
			float tuft = mix(0.5, vnoise3(grit * 5.3 - 7.0) * 0.6 + h2(grit.xz * 16.0 + grit.y * 97.0) * 0.4, 1.0 - smoothstep(0.06, 0.25, px));
			alb = mix(alb, vec3(0.056, 0.092, 0.024) * (0.45 + 1.1 * tuft), 0.8 * (1.0 - smoothstep(9.0, 15.0, length(to) + (vnoise(grit.xz * 0.9) - 0.5) * 4.0)) * (1.0 - white));
		}
		if ((mat < 4 || mat == M_VERGE || mat == M_SOIL || mat == M_MOSS) && world_nrm.y > 0.04 && world_pos.z < falls_at.y - 4.0 && length(to) < 70.0) {
			// The banks of the stream above: of one green from the wood to the water they were a cloth. Earth lies bare where the water works
			// at them and where they are steepest; what grows higher is drier here and damper there.
			vec2 q = floor(world_pos.xz * 16.0) / 16.0;
			float there = (1.0 - smoothstep(45.0, 70.0, length(to))) * (1.0 - white);
			float ragged = (vnoise(q * 0.9 + 5.0) - 0.5) * 1.1 + (vnoise(q * 4.7 - 3.0) - 0.5) * 0.45;
			float lean_m = length(world_nrm.xz) / world_nrm.y;
			float bare = 1.0 - smoothstep(0.25, 0.45, world_pos.y - 10.95 + ragged);
			bare = max(bare, smoothstep(0.60, 0.68, vnoise(q * vec2(0.55, 0.9) + 31.0) * 0.75 + vnoise(q * 3.3) * 0.25) * smoothstep(0.45, 0.8, lean_m) * 0.85);
			alb *= mix(vec3(1.0), mix(vec3(0.70, 0.86, 0.74), vec3(1.42, 1.20, 0.92), smoothstep(0.32, 0.68, vnoise(q * 0.23 + 13.0) * 0.7 + vnoise(q * 1.3) * 0.3)), there);
			vec3 soil = vec3(0.092, 0.060, 0.036) * (0.75 + 0.5 * vnoise(q * 6.1 + 2.0)) * mix(0.6, 1.0, smoothstep(0.0, 0.5, world_pos.y - 10.95));
			alb = mix(alb, soil, bare * there);
		}
	}
	if (region_look && abs(world_nrm.y) <= 0.04 && face_kind > 5.5 && face_kind < 6.5) {
		// Earth laid open by a step: its turf hangs over it. Bare, the moor's black peat lay on the hill like holes.
		alb = mix(alb, look_recolour(lk_pal(look_def_row, 1).rgb, 1, world_pos, vec3(0.0, 1.0, 0.0), 0.0) * 0.8, 0.5);
	}
	if (world_nrm.y > 0.04) {
		vec4 far_bloom = bloom_far(world_pos.xz, length(VERTEX), mat, px);     // the flowers past the reach of their plants
		alb = mix(alb, far_bloom.rgb, far_bloom.a * (1.0 - white));        // none show over snow
	}
	if (region_look && abs(world_nrm.y) <= 0.04 && (face_kind - floor(face_kind + 0.05) > 0.1 || (face_kind > 9.5 && face_kind < 10.5))) {
		// Turf and soil round over their steps: the face takes most of the sky and sun its top does. A small step is a fold in
		// the ground, not a kerb.
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		NORMAL = normalize(mix(NORMAL, up, face_kind - floor(face_kind + 0.05) > 0.1 ? 0.78 : 0.45));
	}
	// A stepped face stands upright; anything that leans is the bent ground itself, however steep (at 60 degrees it turned into a wall of blocks).
	float stone_joint = 0.0;
	if (world_nrm.y > 0.04) {
		vec2 v = floor(world_pos.xz * 16.0 + 0.002);
		if (mat == M_COBBLE || mat == M_COBBLE_Z) {
			vec3 s = setts(mat == M_COBBLE ? v : v.yx);
			float tone = 1.0 + s.y * 0.085;
			vec3 tint = mix(vec3(1.03, 1.0, 0.95), vec3(0.96, 0.99, 1.04), step(0.5, fract(s.z * 7.0)));
			float joint_mul = 0.58;
			vec3 stone = alb * tone * tint;
			vec3 joint = alb * joint_mul;
			if (state == 1) {            // wheel line: stones worn smooth and pale, joints packed with dust
				stone = alb * (1.07 + s.y * 0.03);
				joint = alb * 0.80;
				rough = 0.80;
			} else if (state == 2) {     // mossy edge: green in the joints and over some stones
				joint = mix(alb * 0.5, vec3(0.105, 0.19, 0.045), 0.85);
				if (fract(s.z * 13.0) > 0.62) {
					stone = mix(stone, vec3(0.13, 0.22, 0.06), 0.5);
				}
			} else if (state == 3) {     // soot and trodden dirt by the forge and stalls
				stone *= 0.80;
			}
			vec3 detail = mix(stone, joint, s.x);
			// Puddled low spots: blobs of several stones, a damp rim then standing water.
			float p = vnoise(floor(v / 2.0) * 0.045 + 11.0) * 0.7 + vnoise(floor(v / 2.0) * 0.16 + 3.0) * 0.3;
			if (p > 0.765) {
				detail *= 0.74;
				rough = 0.62;
				if (p > 0.815) {
					// Standing water: dark, the setts still showing through, a dull sheen (not a mirror of the sky).
					detail = mix(detail, vec3(0.045, 0.055, 0.055), 0.66);
					rough = 0.46;
					spec = 0.30;
				}
			}
			detail *= 1.0 - 0.17 * sunken;       // lower than its fellows, earth washed over it
			stone_joint = s.x * fade;
			alb = mix(alb * 0.93, detail, fade);
		} else if (mat == M_FLAG) {
			vec3 s = slabs(v, vec2(10.0, 7.0));
			vec3 stone = alb * (1.0 + s.y * 0.06);
			vec3 joint = state == 2 ? mix(alb * 0.5, vec3(0.105, 0.19, 0.045), 0.8) : alb * 0.56;
			stone_joint = s.x * fade;
			alb = mix(alb * 0.95, mix(stone, joint, s.x) * (1.0 - 0.15 * sunken), fade);
		} else if (fade <= 0.0) {
			// Too far for any pattern below to show: nothing of it is worked out but the beds of a hill's rock.
			if (mat == M_ROCK || mat == M_WET) alb *= hill_beds(world_pos, world_nrm.y);
			rough = mat == M_RUT ? 0.84 : (mat == M_WET ? 0.62 : rough);
			spec = mat == M_WET ? 0.20 : spec;
		} else if (mat == M_KERB) {
			// Kerb blocks: one cell wide (the mesher's cell is the block), a joint every half metre.
			vec2 l = v - floor(v / 8.0) * 8.0;
			float joint = (l.x < 1.0 || l.y < 1.0) ? 1.0 : 0.0;
			float id = h2(floor(v / 8.0) + 41.0);
			alb = mix(alb, mix(alb * (0.96 + 0.1 * id), alb * 0.6, joint), fade);
		} else if (mat == M_DIRT || mat == M_YARD || mat == M_RUT || mat == M_SOIL || mat == M_MUD) {
			// Road earth: pressed-in stones (2 x 2 and 3 x 2), darker hoof pocks, long soft streaks.
			float streak = vnoise(vec2(v.x * 0.04, v.y * 0.35) + 5.0);
			vec3 d = alb * (0.95 + 0.10 * floor(streak * 3.0) / 2.0);
			if (mat != M_SOIL) {
				// Trodden earth: dust lying pale in drifts, damp in the low of it; stones of every size worked up out of it, close
				// together here and none there, sunk to the shoulders and as brown as the road that is ground from them.
				float dust = vnoise(v * 0.021 + 13.0) * 0.6 + vnoise(v * 0.09 - 4.0) * 0.4;
				d *= 0.84 + 0.32 * dust;
				if (mat == M_RUT) {
					d = mix(d, d * vec3(1.32, 1.30, 1.27), 0.35 + 0.65 * smoothstep(0.30, 0.62, vnoise(v * vec2(0.11, 0.13) + 31.0)));     // pressed earth, dark only where the wet stands
				}
				float strewn = max(smoothstep(0.40, 0.72, vnoise(v * 0.034 + 51.0)), min(-meet * 1.6, 0.8));      // feet and wheels throw them to the side
				for (int lay = 0; lay < 2; lay++) {
					float cell = lay == 0 ? 11.0 : 5.0;
					vec2 q = v + float(lay) * 37.0;
					vec2 c = floor(q / cell);
					float r = h2(c + 71.0);
					float rad = cell * (0.14 + 0.22 * r);
					vec2 o = (c + 0.5) * cell + (vec2(h2(c + 3.0), h2(c + 9.0)) - 0.5) * (cell - rad * 2.0);
					vec2 l = (q - o) * vec2(1.0, 1.0 + 0.6 * h2(c + 17.0));
					if (length(l) < rad && h2(c + 5.0) < (0.06 + 0.42 * strewn) * (mat == M_RUT ? 0.35 : 1.0)) {
						vec3 grey = vec3(dot(alb, vec3(0.34))) * vec3(1.10, 1.03, 0.92);
						d = mix(alb, grey, 0.35 + 0.45 * h2(c + 23.0)) * (0.92 + 0.30 * h2(c + 41.0)) * (l.y > rad - 1.3 ? 0.70 : 1.0);
					}
				}
				d *= 1.0 - 0.16 * pieces(v + 2.0, 9.0, vec2(3.0, 2.0), 0.16, 23.0) * (1.0 - strewn);
			} else {
				// Tilled soil: ridges two voxels wide along x, every other one darker.
				d = alb * (mod(floor(v.y / 2.0), 2.0) < 1.0 ? 1.06 : 0.86);
			}
			if (mat == M_RUT) {
				rough = 0.84;
			}
			alb = mix(alb, d, fade);
		} else if (mat == M_GRAVEL || mat == M_SCREE) {
			float a = pieces(v, 5.0, vec2(2.0, 2.0), 0.45, 2.0);
			float b = pieces(v + 3.0, 7.0, vec2(3.0, 2.0), 0.35, 6.0);
			vec3 d = mix(alb * 0.92, alb * 1.14, a);
			d = mix(d, alb * 0.76, b * (1.0 - a));
			alb = mix(alb, d, fade);
		} else if (mat == M_ROCK || mat == M_WET) {
			// Bedding: slabs with fine cracks.
			vec3 s = bedrock(v);
			vec2 g2 = floor(v / 2.0);
			float grain = 0.90 + 0.12 * vnoise(g2 * 0.42 + 6.0) + 0.05 * floor(h2(g2 + 2.0) * 3.0);     // weathered: pitted, rough to the eye at one's feet
			float lichen = smoothstep(0.58, 0.70, vnoise(g2 * 0.075 - 17.0)) * step(0.42, vnoise(g2 * 0.46 + 29.0));
			vec3 face = mix(alb * (1.0 + s.y * 0.05) * grain, vec3(dot(alb, vec3(0.34))) * vec3(0.98, 1.10, 0.74), lichen * (mat == M_WET ? 0.55 : 0.38));
			// On a level face whole cracks read as laid flags: there they open and close again, and most of the rock is sound.
			float open = mix(1.0, smoothstep(0.50, 0.68, vnoise(g2 * 0.055 + 71.0)) * 0.8, smoothstep(0.75, 0.95, world_nrm.y));
			if (mat == M_WET) open = max(open, 0.7);      // the falls' shelf is worn along its joints
			if (region_look && mat == M_ROCK) {
				open *= 1.0 - smoothstep(0.3, 0.55, steep);      // a hillside's stone has its beds and joints already (crag_stone)
			}
			alb = mix(alb, mix(face, alb * 0.70, s.x * open), fade);
			alb *= hill_beds(world_pos, world_nrm.y);
			if (mat == M_WET) {
				rough = 0.62;                // spray-wet: a dull sheen, not a sheet of sky
				spec = 0.20;
			}
		} else if (mat == M_SAND || mat == M_SILT) {
			float ripple = region_look ? 0.0 : mod(floor((v.x + floor(vnoise(v * 0.05) * 6.0)) / 3.0), 2.0) * smoothstep(0.45, 0.7, vnoise(v * 0.021 + 5.0));
			vec3 d = alb * (0.96 + 0.07 * ripple);
			if (mat == M_SILT) {
				// A river's bed: mud in drifts, and round stones washed together between them.
				float drift = vnoise(v * 0.018 + 27.0) * 0.7 + vnoise(v * 0.07 + 3.0) * 0.3;
				d *= 0.82 + 0.36 * drift;
				for (int lay = 0; lay < 2; lay++) {
					float cell = lay == 0 ? 13.0 : 6.0;
					vec2 q = v + float(lay) * 31.0;
					vec2 c = floor(q / cell);
					float r = h2(c + 61.0);
					float rad = cell * (0.20 + 0.26 * r);
					vec2 o = (c + 0.5) * cell + (vec2(h2(c + 3.0), h2(c + 9.0)) - 0.5) * (cell - rad * 2.0);
					float l = length((q - o) * vec2(1.0, 1.0 + 0.5 * h2(c + 17.0)));
					if (l < rad && h2(c + 5.0) < smoothstep(0.62, 0.34, drift) * 0.9 + 0.04) {
						vec3 stone = vec3(dot(alb, vec3(0.34)) * 1.25) * mix(vec3(1.06, 1.0, 0.90), vec3(0.92, 1.0, 1.06), h2(c + 23.0));
						d = stone * (0.72 + 0.55 * h2(c + 41.0)) * (l > rad - 1.2 ? 0.72 : 1.0);
					}
				}
			}
			alb = mix(alb, d, fade);
		} else if (mat == M_STUBBLE) {
			float rowz = mod(floor(v.y / 2.0), 3.0);
			alb = mix(alb, alb * (rowz < 1.0 ? 0.80 : 1.04), fade);
		} else {
			// Turf: blocks of 2 x 2 voxels in three close tones, gathered into soft drifts, and a few darker
			// clover mats of 3 x 2.
			vec2 b = floor(v / 2.0);
			float drift = vnoise(b * 0.11 + 31.0);
			float t = floor((h2(b) * 0.55 + drift * 0.45) * 3.0);
			float turf = 1.0;
			if (region_look) {
				// Tufts of no set size, and only as much of them as grows here.
				t = floor(clamp(vnoise(v * 0.23 + 31.0) * 0.8 + vnoise(v * 0.61 - 9.0) * 0.6 - 0.2, 0.0, 0.999) * 3.0);
				turf = skin.x * (1.0 - white);
			}
			vec3 d = alb * (1.0 + (0.07 * t - 0.07) * mix(0.45, 1.0, turf));
			d = mix(d, alb * vec3(0.80, 0.90, 0.78), pieces(v, 11.0, vec2(3.0, 2.0), 0.16, 77.0) * turf);
			if (region_look) {
				// Where turf is thin, and on the ground a place brings with it (nothing is planted there), earth shows its own grain: crumbs,
				// dust swept together between them, short dry blades lying.
				float thin = max(1.0 - turf, UV2.x > 63.5 ? 0.75 : 0.0) * (1.0 - white) * (1.0 - smoothstep(0.02, 0.08, px));
				if (thin > 0.01) {
					float crumbs = vnoise(v * 0.47 + 13.0) * 0.5 + h2(v + 29.0) * 0.5;
					d *= 1.0 + (crumbs - 0.5) * 0.34 * thin;
					d = mix(d, alb * vec3(1.16, 1.12, 0.92), pieces(v, 7.0, vec2(4.0, 1.0), 0.30, 131.0) * thin * 0.6);
					d = mix(d, alb * vec3(0.74, 0.80, 0.66), pieces(v.yx + 5.0, 8.0, vec2(3.0, 1.0), 0.26, 57.0) * thin * 0.6);
				}
			}
			alb = mix(alb, d, fade);
		}
		if (region_look && !far_ground && paved(mat)) {
			vec2 ps = paved_snow(world_pos, ms, px, stone_joint);
			if (ps.y > 0.0) {
				// Moss lies brown under frost: no joint is green where the turf beside the way is white.
				alb = mix(alb, vec3(dot(alb, vec3(0.3, 0.59, 0.11))) * vec3(1.02, 0.98, 0.90), smoothstep(0.25, 0.85, ps.y) * smoothstep(0.0, 0.03, alb.g - max(alb.r, alb.b)));
				alb = mix(alb, lk_snow_at(world_pos.xz) * (0.97 - 0.05 * stone_joint), ps.x);      // the meadow's snow, and its hollows below
				white = ps.x;
			}
		}
		if (region_look && (mat < 7 || mat == M_SAND || mat == M_GRAVEL || mat == M_SCREE || mat == M_MOSS || (mat == M_YARD && white > 0.02) || (paved(mat) && white > 0.5))) {
			if (mat == 3) {
				// The floor of a wood is no one brown: dark humus, rust where the needles lie thick, single straws on top.
				float bare = (1.0 - white) * (1.0 - smoothstep(0.15, 0.7, px));
				float duff = vnoise(world_pos.xz * 0.8 + 41.0) * 0.6 + vnoise(world_pos.xz * 3.1 - 17.0) * 0.4;
				alb *= mix(vec3(1.0), mix(vec3(0.76, 0.76, 0.78), vec3(1.42, 1.22, 0.98), smoothstep(0.30, 0.70, duff)), bare);
				alb *= 1.0 + needles(world_pos.xz) * bare * (1.0 - smoothstep(0.006, 0.02, px)) * smoothstep(0.25, 0.6, duff);
			}
			alb = bare_skin(alb, world_pos, v, mat, px, fade, white, skin, clay, plate, lean);
			damp *= 1.0 - white * (1.0 - frost);         // under snow an unfrozen hollow is covered: no black pool stands open in a white field
			if (damp > 0.02 && (mat < 4 || mat == M_SAND || mat == M_MOSS || mat == M_SILT || mat == M_MUD || mat == M_WET)) {          // a pool's edge is the hollow's own, never the square of a cover's cell; no way and no yard holds one
				// Standing water in the low of the ground: black, its rim soaked, the sky in it. Few and broad, a room's to a barn's
				// breadth, and the more of them the wetter the land (a twenty-fifth of a taiga's level ground, a quarter of a
				// fen's): small ones at one share everywhere lay over every meadow like a net.
				float low = pool_low(world_pos.xz, damp, steep, px);
				low += (vnoise(world_pos.xz * 4.7 + 2.0) - 0.5) * 0.05 * (1.0 - smoothstep(0.1, 0.4, px));      // its rim runs in and out between the tufts
				float soak = smoothstep(0.50, 0.60, low) * damp;
				float pool = smoothstep(POOL_AT, POOL_AT + 0.005 + clamp(0.1 * px, 0.0, 0.05), low) * step(0.3, damp);
				alb *= 1.0 - 0.45 * soak;
				rough = mix(rough, 0.6, soak);
				if (pool > 0.0 && frost > 0.5) {
					// Frozen over: dark ice with pale air in it, white along the bank, snow blown across. No mirror: with the evening sky in
					// it a wood's pools lay there like sheets of smooth snow.
					float bank = smoothstep(0.05, 0.0, low - 0.60);
					vec3 ice = mix(vec3(0.10, 0.17, 0.21), vec3(0.20, 0.29, 0.34), vnoise(world_pos.xz * 0.9 - 31.0));
					ice = mix(ice, vec3(0.50, 0.60, 0.66), 0.5 * (1.0 - smoothstep(0.010, 0.035 + px, abs(vnoise(world_pos.xz * 0.8 + 40.0) - 0.5))));
					ice = mix(ice, vec3(0.62, 0.70, 0.76), bank * 0.35);
					float blown = smoothstep(0.50, 0.56 + clamp(px, 0.0, 0.2), vnoise(world_pos.xz * vec2(0.9, 0.5) + 77.0) * 0.6 + vnoise(world_pos.xz * 2.7 - 19.0) * 0.28 + vnoise(world_pos.xz * 9.0) * 0.12);
					blown = max(blown, white);
					vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
					NORMAL = normalize(mix(NORMAL, up, pool * (1.0 - blown)));
					alb = mix(alb, mix(ice, lk_snow_at(world_pos.xz) * 0.96, blown), pool);
					rough = mix(rough, mix(0.42, 0.94, blown), pool);
				} else if (pool > 0.0) {
					vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
					vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, up), 0.0)).xyz;
					// Shallow over wet peat: at the rim the ground still shows, brown and soaked, and only the middle is dark. A flat black
					// with a cut edge lay on the fen like a hole in it.
					float under = smoothstep(POOL_AT - 0.005, POOL_AT + 0.13, low);
					vec3 peat = mix(vec3(0.060, 0.044, 0.024), vec3(0.020, 0.017, 0.010), under) * (0.85 + 0.3 * vnoise(world_pos.xz * 1.7 + 9.0));
					alb = mix(alb, peat, pool * mix(0.35, 0.94, smoothstep(0.0, 0.45, under)));
					EMISSION = mix(sky_horizon, sky_zenith, sqrt(clamp(rd.y, 0.0, 1.0))) * (0.02 + 0.98 * pow(1.0 - clamp(dot(up, VIEW), 0.0, 1.0), 4.5)) * 0.42 * pool * smoothstep(0.0, 0.30, under);
					NORMAL = normalize(mix(NORMAL, up, pool));
					rough = mix(rough, 0.4, pool);
				}
			}
		}
	} else if (fade > 0.0 && abs(world_nrm.y) <= 0.04 && face_kind > 1.5 && face_kind < 2.1) {
		// Rock faces: course blocks, joints every 8 voxels along the face and 4 up.
		vec2 f = floor(vec2(world_pos.x + world_pos.z, world_pos.y) * 16.0 + 0.002);
		float row = floor(f.y / 8.0);
		float x = f.x + floor(h1(row) * 12.0);
		float wide = 12.0;
		float bed = mod(f.y, 8.0) < 1.0 ? 1.0 : 0.0;
		if (region_look || !(mat == M_FLAG || mat == M_COBBLE || mat == M_COBBLE_Z || mat == M_KERB)) {
			// A crag's face, not a wall's: beds that run on or stop, cracks far apart and at no fixed step.
			wide = 18.0 + floor(h1(row + 5.0) * 30.0);
			bed *= step(0.35, vnoise(vec2(f.x * 0.03, row * 3.1)));
		}
		float joint = max(bed, mod(x, wide) < 1.0 ? 1.0 : 0.0);
		float id = h2(vec2(floor(x / wide), row));
		if (!region_look || look_layered(world_pos.xz)) {      // (stone without beds has joints of its own: lk_mass)
			alb = mix(alb, mix(alb * (0.95 + 0.1 * id), alb * 0.72, joint), fade);
		}
	}
	if (!region_look && abs(world_nrm.y) <= 0.04 && face_kind > 5.5 && face_kind < 10.5) {
		// A step in the turf: the sod hangs ragged over the edge, bare earth shows under it, and both have the light of the ground beside
		// them. One dark green band the height of a cell read as an open slot under the grass.
		if (face_kind > 9.5) {
			vec2 f = floor(vec2(world_pos.x + world_pos.z, world_pos.y) * 16.0 + 0.002);
			float hangs = 1.0 + floor(h1(floor(f.x * 0.5) + 3.0) * 1.7) + step(0.8, h1(f.x + 17.0));
			float below = 3.0 - mod(f.y, 4.0);
			vec3 earth = vec3(0.150, 0.085, 0.036) * (0.88 + 0.24 * h2(floor(f / vec2(3.0, 2.0))));
			alb = mix(alb, below < hangs ? alb * 1.25 : earth, fade);
		}
		vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		NORMAL = normalize(mix(NORMAL, up, 0.45));
		v_back = 0.40 * length(sun_dir.xz) * smoothstep(0.02, 0.25, sun_dir.y);
	}
	if (!far_ground && abs(world_nrm.y) <= 0.04 && face_kind > 1.5 && face_kind < 2.1 && !(mat == M_FLAG || mat == M_COBBLE || mat == M_COBBLE_Z || mat == M_KERB)) {
		// A wall of rock as high as a house was one flat sheet where it runs along the axes and a comb of black teeth where it does not. Its
		// masses turn the light, blocks a stride wide stand in each bed with a joint between them, and the lit side of a step throws light
		// on the side the sun does not reach: that is a shade darker, not black.
		vec3 at_m = world_pos - vec3(world_nrm.x, 0.0, world_nrm.z) * 0.1;
		vec3 turn = crag_turn(at_m, px);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(turn, 0.0)).xyz * 0.9);
		v_back = 0.40 * length(sun_dir.xz) * smoothstep(0.02, 0.25, sun_dir.y);
		if (!region_look || look_layered(world_pos.xz)) {
		float run = floor((abs(world_nrm.x) > 0.5 ? at_m.z : at_m.x) * 4.0 + 0.01);
		float bed = floor(at_m.y * 0.8 + (vnoise(floor(at_m.xz) * 0.13 + 5.0) - 0.5) * 1.5);
		float wide = 5.0 + floor(h2(vec2(bed, 3.0)) * 4.0);
		float on = run + floor(h2(vec2(bed, 9.0)) * 8.0);
		float joint = step(mod(on, wide), 0.5) * step(0.45, h2(vec2(floor(on / wide), bed + 40.0)));
		alb *= (0.86 + 0.30 * h2(vec2(floor(on / wide), bed))) * (1.0 - 0.30 * joint * fade);
		}
	}
	if (region_look && !far_ground && abs(world_nrm.y) <= 0.04 && face_kind > 2.2 && face_kind < 2.3) {
		v_back = 0.30 * length(sun_dir.xz) * smoothstep(0.02, 0.25, sun_dir.y);      // a low step of rock among the blocks of a crag: in shade it stood as a blue post between them
	}
	if (region_look && skin.w > 0.02 && abs(world_nrm.y) <= 0.04 && !far_ground) {
		alb = ice_seam(alb, world_pos.xz, skin.w);
	}
	if (region_look && !far_ground && (mat == M_DIRT || mat == M_RUT || mat == M_VERGE) && world_nrm.y > 0.9) {
		// A way is graded over three metres and its slope still jumps where two steps meet: a low sun drew a dark bar over the
		// road at each. It is lit as one bed that leans a little.
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.78));
	}
	if (lean != 0.0) {
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(WIND.x * lean, 0.0, WIND.y * lean, 0.0)).xyz);
	}
	if (far_ground) {
		vec3 way = look_recolour(lk_pal(look_def_row, M_DIRT * 4 + 1).rgb, M_DIRT * 4 + 1, world_pos, vec3(0.0, 1.0, 0.0), face_kind);
		alb = mix(alb, way, smoothstep(0.08, 0.55, UV2.y) * 0.85);
		// A lake or a river past the reach of its own water: the biome's deep water under the sky.
		float water = smoothstep(0.0, 0.25, UV2.x);
		if (water > 0.0) {
			// As voxel_water.gdshader draws it from far off.
			vec3 shallow = vec3(0.033, 0.119, 0.084);
			vec3 deep = vec3(0.0035, 0.0194, 0.0232);
			float clear = look_water(world_pos, shallow, deep).x;
			vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
			alb = mix(alb, mix(shallow, deep, 1.0 - exp(-UV2.x * mix(2.6, 0.95, clear))) * 0.6 / albedo_gain, water);
			float fres = 0.02 + 0.98 * pow(1.0 - clamp(dot(up, VIEW), 0.0, 1.0), 4.5);
			vec3 rd = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, up), 0.0)).xyz;
			EMISSION = mix(sky_horizon, sky_zenith, sqrt(clamp(rd.y, 0.0, 1.0))) * fres * 0.42 * water;
			NORMAL = normalize(mix(NORMAL, up, water));
			rough = mix(rough, 0.48, water);
			spec = mix(spec, 0.32, water);
		}
	}
	if (far_ground && steep > 0.6) {
		// A far cliff is a smooth sheet a few corners wide: lit so, it hung there like a curtain. Crags as broad as a house, and on them
		// blocks where a pixel is small enough, turn its light; and every bed that juts shades the one under it.
		float crag = smoothstep(0.6, 1.3, steep);
		vec3 turn = crag_turn(world_pos, px);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(turn * vec3(1.0, 0.7, 1.0), 0.0)).xyz * 1.2 * crag);
		float bed = world_pos.y * 0.17 + (vnoise(world_pos.xz * 0.031 + 5.0) - 0.5) * 3.0 + turn.x * 0.5;
		float foot = smoothstep(0.62, 0.95, 1.0 - fract(bed)) * (1.0 - smoothstep(2.0, 6.0, px));
		alb *= 1.0 - 0.30 * crag * foot * smoothstep(0.35, 0.75, vnoise(vec2(floor(bed) * 7.3, (world_pos.x + world_pos.z) * 0.04)));
	}
	// Between two pieces of near ground a pixel falls through now and then. Under a wood's dark floor what lies below is dark, not
	// a white row of dots; under snow or chalk it has the ground's own tone, where a dark one drew dotted lines.
	float under = smoothstep(0.98, 1.0, sunk);
	float pale = smoothstep(0.20, 0.42, dot(alb, vec3(0.2126, 0.7152, 0.0722)));
	alb *= 1.0 - 0.75 * under * (1.0 - pale);
	v_gap = under * pale;
	float decked = under_deck(world_pos.xz);
	EMISSION *= 1.0 - decked;
	AO = 1.0 - 0.62 * decked;
	if (mat < M_DIRT || mat == M_VERGE || mat == M_MOSS) {
		// Turf has no polish: a bank that faced the eye and the sun had a sheen as strong as its own colour and stood khaki beside
		// the level ground at its foot. Snow and chalk on it keep theirs.
		spec *= mix(0.2, 1.0, pale);
	}
	rough = mix(rough, 0.46, falls_wet);      // (at 0.24 and 0.62 the sun lay on every face turned to it as a white film: wet rock is dark first, then bright at an edge)
	if (mat == M_ROCK && !far_ground) {
		// Dry stone has no polish either: its sheen was twice as strong as its own dark colour, and every great face that stood to the sun
		// was one pale sheet without a bed in it beside dark layered rock. Wet, only the grains at the edges of its beds shine.
		spec *= mix(0.2, 1.0, pale);
	}
	spec = mix(spec, mix(0.04, 0.30, falls_lip), falls_wet);
	ALBEDO = alb * albedo_gain;
	ROUGHNESS = rough;
	SPECULAR = spec;
	v_spec = spec;
	v_rough = rough;
}

void light() {
	float shade = 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		shade = cloud_shadow(world_pos, normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz));
	}
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	// What shows through a gap in snow or chalk lies under the ground that shades it: it takes the light of the ground beside it.
	float lit = mix(ATTENUATION, 1.0, v_gap);
	// A riser the sun only grazes is drawn by the shadow map as rows of saw teeth: its light goes out softly before that.
	if (LIGHT_IS_DIRECTIONAL) {
		ndl *= smoothstep(0.0, 0.30, ndl);
	}
	float back = LIGHT_IS_DIRECTIONAL ? v_back * (1.0 - smoothstep(0.0, 0.4, ndl * lit)) : 0.0;
	DIFFUSE_LIGHT += (ndl * lit + back) * LIGHT_COLOR / PI * shade;
	vec3 h = normalize(VIEW + LIGHT);
	float sp = pow(clamp(dot(NORMAL, h), 0.0, 1.0), mix(8.0, 96.0, 1.0 - v_rough)) * v_spec * 0.35;
	SPECULAR_LIGHT += sp * ndl * lit * LIGHT_COLOR / PI * shade;
}
