#include "region_kernel.h"

#include <godot_cpp/classes/mesh.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/variant/packed_color_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/vector2i.hpp>

#include <cmath>
#include <cstring>
#include <vector>

using namespace godot;

namespace {

constexpr int T = 256, N = 2048, TILES = 8, MARGIN = 4, APRON = 24;
constexpr double CELL = 0.25;
enum Mat { MEADOW, LUSH, DRY, FOREST, DIRT, RUT, VERGE, COBBLE, FLAG, GRAVEL, SAND, SILT, ROCK, SCREE, SOIL, STUBBLE, MUD, YARD, MOSS, COBBLE_Z, KERB, WET };

inline int64_t wrap(uint64_t v) { return (int64_t)v; }
inline int64_t mix(int64_t n) {
	n = wrap((uint64_t)(n ^ (n >> 13)) * 1274126177ull);
	return n ^ (n >> 16);
}
inline double h01(int64_t n) { return (double)(mix(n) & 0x7FFFFFFF) / 2147483647.0; }
inline double lerp(double a, double b, double t) { return a + (b - a) * t; }
inline double clampd(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
inline double sstep(double e0, double e1, double x) {
	double t = clampd((x - e0) / (e1 - e0), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}
inline double h2(int64_t ix, int64_t iz, int64_t s) {
	return h01(wrap((uint64_t)ix * 374761393ull + (uint64_t)iz * 668265263ull + (uint64_t)s * 1442695041ull));
}

} // namespace

double RegionKernel::vnoise(double x, double z, int64_t s) {
	int64_t ix = (int64_t)std::floor(x), iz = (int64_t)std::floor(z);
	double fx = x - (double)ix, fz = z - (double)iz;
	double ux = fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0);
	double uz = fz * fz * fz * (fz * (fz * 6.0 - 15.0) + 10.0);
	uint64_t hx0 = (uint64_t)ix * 374761393ull, hx1 = (uint64_t)(ix + 1) * 374761393ull;
	uint64_t hz0 = (uint64_t)iz * 668265263ull + (uint64_t)s * 1442695041ull, hz1 = (uint64_t)(iz + 1) * 668265263ull + (uint64_t)s * 1442695041ull;
	double a = h01(wrap(hx0 + hz0)), b = h01(wrap(hx1 + hz0)), c = h01(wrap(hx0 + hz1)), d = h01(wrap(hx1 + hz1));
	return lerp(lerp(a, b, ux), lerp(c, d, ux), uz);
}

void RegionKernel::setup(const Dictionary &p) {
	dg = p["dg"];
	seed = p["seed"];
	dx0 = p["dx0"]; dz0 = p["dz0"]; d_max = p["d_max"]; x0 = p["x0"]; z0 = p["z0"];
	h = p["h"]; road = p["road"]; bed = p["bed"]; river = p["river"]; slope = p["slope"]; hw = p["hw"]; forest = p["forest"];
	water = p["water"]; dry = p["dry"]; rock = p["rock"]; moss = p["moss"];
	kind = p["kind"]; dir = p["dir"];
	gi = p["cell_x"]; gj = p["cell_z"];
	ragged = (bool)p.get("ragged", true);
	terrace = p.has("terrace") ? (PackedFloat64Array)p["terrace"] : PackedFloat64Array();
}

// RegionPageField._page_material: VoxelTerrainField._material without Belorgard's hand-drawn places (the falls, the
// square, the town's setts, the quarry, the strip fields: all inside +-256 m), with the water level `wl` of the
// cell's own stretch of river and open ground from the plan's biomes (forest floor, dryness, rock, moss).
int RegionKernel::material(int64_t ci, int64_t cj, double x, double z, double hh, double rd, double rv, double sl, int unit, int k, double w, double wl, double fl, double dr, double rk, double ms, double cv) const {
	int64_t s = seed;
	double drift = vnoise(x * 0.035 + 11.0, z * 0.035 - 5.0, s + 401);
	double blob = vnoise((double)(ci >> 1) * 0.0775 + 3.0, (double)(cj >> 1) * 0.0775 - 7.0, s + 77);
	double pr = blob * 0.7 + drift * 0.3;
	int shade = (int)((pr - 0.2) * 6.6);
	shade = shade < 0 ? 0 : (shade > 3 ? 3 : shade);
	int mat = MEADOW;
	bool wet = rv > 0.5 && hh < wl + 0.1;
	// The shore's sand and the road's verge end in bays and tongues (RegionPageField._page_material).
	bool sandy = false, verge = false;
	double fr = 0.5, ff = 0.0;
	if (rv > 0.5 && ((rv < 4.0 && hh < wl + 1.3) || (rd >= 0.0 && rd < 1.7))) {
		fr = vnoise(x * 0.33 + 2.0, z * 0.33 - 9.0, s + 61);
		ff = vnoise(x * 1.3 + 4.0, z * 1.3 - 7.0, s + 911) - 0.5;
		sandy = rv < 1.0 + 2.6 * fr + 0.7 * ff && hh < wl + 0.2 + 0.9 * fr + 0.3 * ff;
		verge = rd < 0.3 + 1.1 * fr + 0.5 * ff && unit < 4 && sl <= 0.95;
	}
	const bool by_shore = rv < 2.5 && hh < wl + 0.6, by_road = rd < 0.9 && rv > 0.5 && unit < 4 && sl <= 0.95;
	if (!ragged) {
		sandy = by_shore;
		verge = by_road;
		ff = 0.0;
	}
	if (rv <= 0.5 && hh < wl + 0.05) {
		mat = hh < wl - 1.1 ? SILT : GRAVEL;
		shade = 1 + (shade >> 1);
	} else if (rd < 0.0 && rv > 0.5) {
		double lat = rd + w;
		double edge = vnoise(x * 0.33 + 2.0, z * 0.33 - 9.0, s + 61);
		if (k == 1) {
			double worn = vnoise(x * 0.11, z * 0.11, s + 909);
			double fray = vnoise(x * 1.3 + 4.0, z * 1.3 - 7.0, s + 911);
			double way = lat + (vnoise(x * 0.16 - 2.0, z * 0.16 + 5.0, s + 913) - 0.5) * 0.7 + (fray - 0.5) * 0.55;
			if (rd > -0.05 - 1.1 * edge * edge - 0.9 * fray * fray) mat = VERGE;
			else if (std::fabs(way - 1.0) < 0.14 + 0.18 * worn) mat = RUT;
			else if (way < 0.30 + 0.5 * fray && worn > 0.30 && fray > 0.30) mat = VERGE;
			else { mat = DIRT; shade = 1 + (shade >> 1); }
		} else {
			if (rd > -0.5 - 0.6 * edge) mat = VERGE;
			else if (lat < 0.75 && edge < 0.34) mat = RUT;
			else { mat = DIRT; shade = 1 + (shade >> 1); }
		}
	} else if (wet || (sandy && by_shore) || (rv <= 0.5 && hh < wl + 0.6)) {
		mat = (hh > wl + 0.3 + 0.5 * ff || blob > 0.5) ? SAND : GRAVEL;
		shade = 1 + (shade >> 1);
	} else if (dr > 1.0 && rd >= 0.0 && dr - 1.0 > 0.15 + 0.7 * vnoise(x * 0.19 + 2.5, z * 0.19 - 7.5, s + 625) + (h2(ci, cj, s + 627) - 0.5) * 0.2) {
		mat = SAND;                                       // a beach (RegionPageField._page_material)
	} else if (verge && by_road && !by_shore) {
		mat = VERGE;
	} else {
		// The cover follows the land (RegionPageField._page_material).
		double hol = clampd(cv / 0.35, -1.0, 1.0), sh = hol < 0.0 ? -hol : 0.0, hw2 = hol > 0.0 ? hol : 0.0;
		double nw = rv < 14.0 && hh < wl + 4.0 ? 1.0 - sstep(3.0, 14.0, rv) : 0.0;
		double e = (vnoise(x * 0.9 + 1.5, z * 0.9 - 4.5, s + 601) - 0.5) * 0.24 + (vnoise(x * 0.23 - 6.0, z * 0.23 + 2.0, s + 603) - 0.5) * 0.36 + (h2(ci >> 1, cj >> 1, s + 607) - 0.5) * 0.12;
		if (sl > 0.5) e += (vnoise(hh * 1.3 + x * 0.25, z * 0.25 - 8.0, s + 621) - 0.5) * 0.7 * sstep(0.5, 1.1, sl);
		shade = (int)((pr + e * 0.25 - 0.2) * 6.6);
		shade = shade < 0 ? 0 : (shade > 3 ? 3 : shade);
		double bare = sstep(0.35, 0.95, sl) * 0.95 + rk * 0.55 + sh * (0.12 + rk * 0.3) - hw2 * 0.45 + e;
		double moist = hw2 * 0.55 + nw * 0.6 + (drift - 0.5) * 0.55 - dr * 0.25 - sl * 0.3 + e;
		double parched = sh * 0.45 + sl * 0.6 + dr * 0.42 - (drift - 0.5) * 0.7 - hw2 * 0.4 - nw * 0.5 + e;
		if (unit >= 6) mat = ROCK;
		else if (sl > 1.0 + e * 0.8 || bare > 0.62) {
			double warp = (vnoise(x * 0.07 + 4.0, z * 0.07 - 6.0, s + 615) - 0.5) * 5.0;
			double ledge = vnoise(hh * 0.85 + warp, 7.5, s + 617) * 0.6 + vnoise(x * 0.31, z * 0.31, s + 619) * 0.4;
			double hold = 0.50 + 0.28 * sstep(0.9, 1.9, sl) + rk * 0.12;
			if (ledge < hold) mat = ROCK;
			else if (ledge < hold + 0.05) mat = SCREE;
		}
		else if (bare > 0.52) mat = SCREE;
		if (mat == ROCK && (by_shore || by_road)) mat = SCREE;      // rock moves the bend: what was none does not become it
		else if (mat != ROCK && (sandy || verge)) return (sandy ? SAND : VERGE) * 4 + (sandy ? 1 + (shade >> 1) : shade);
		if (mat == ROCK || mat == SCREE) {
			// Its greys lie in beds, one over the other, never in squares.
			double bed = hh * 0.31 + (vnoise(x * 0.021 + 7.0, z * 0.021 - 3.0, s + 611) - 0.5) * 4.0 + e * 0.6;
			shade = 1 + (int)(vnoise(bed, 3.5, s + 613) * 2.99);
			if (shade > 3) shade = 3;
			return mat * 4 + shade;
		}
		double blotch = vnoise(x * 0.07 - 3.0, z * 0.07 + 8.0, s + 517);
		if (ms > 0.02 && ms * 0.55 + moist * 0.5 > 0.5) mat = MOSS;
		else if (fl * (1.0 - 0.7 * sstep(0.35, 0.9, sl)) + e * 0.7 + (h2(ci, cj, s + 623) - 0.5) * 0.09 > 0.3 + blotch * 0.45) mat = FOREST;
		else if (moist > 0.26) mat = LUSH;
		else if (parched > 0.3) mat = DRY;
	}
	return mat * 4 + shade;
}

// VoxelTerrainField.BENDS: turf, soil and sand; rock, scree, water's bed and all that is built keep their steps.
static inline bool VoxelTerrainFieldBends(int m) {
	switch (m) {
		case MEADOW: case LUSH: case DRY: case FOREST: case VERGE: case SAND: case SOIL: case STUBBLE: case MUD: case MOSS: case SCREE: case GRAVEL: return true;
		default: return false;
	}
}


Array RegionKernel::cells(int ci0, int cj0, int nw, int nh) const {
	return cells_padded(ci0, cj0, nw, nh, PackedFloat64Array());
}

// RegionPageField._cells_gd with its pads: 8 numbers a pad, [x, z, radius, height, material or -1, half x, half z,
// apron], laid in order (VoxelTerrainField.cells_of's pad loop; a road keeps its bed across a pad).
Array RegionKernel::cells_padded(int ci0, int cj0, int nw, int nh, const PackedFloat64Array &pads) const {
	const double *PD = pads.ptr();
	const int pad_n = (int)(pads.size() / 8) * 8;
	const int w = nw + MARGIN * 2, wh = nh + MARGIN * 2;
	std::vector<int32_t> hq((size_t)w * wh);
	PackedByteArray mm, rr;
	mm.resize(nw * nh);
	rr.resize(nw * nh);
	uint8_t *mp = mm.ptrw(), *rp = rr.ptrw();
	std::memset(rp, 0, (size_t)nw * nh);
	const float *H = h.ptr(), *RD = road.ptr(), *BD = bed.ptr(), *RV = river.ptr(), *SL = slope.ptr(), *HW = hw.ptr(), *FO = forest.ptr();
	const float *WA = water.ptr(), *DY = dry.ptr(), *RK = rock.ptr(), *MS = moss.ptr();
	const uint8_t *KD = kind.ptr(), *DR = dir.ptr();
	const bool terr = terrace.size() >= 5;
	const double *TR = terrace.ptr();
	for (int lj = 0; lj < wh; lj++) {
		int64_t cj = cj0 + lj - MARGIN;
		double z = ((double)cj + 0.5) * CELL + z0;
		double fz = clampd(z - dz0, 0.0, d_max);
		int iz = (int)fz;
		double tz = fz - (double)iz;
		bool inner_j = lj >= MARGIN && lj < MARGIN + nh;
		for (int li = 0; li < w; li++) {
			int64_t ci = ci0 + li - MARGIN;
			double x = ((double)ci + 0.5) * CELL + x0;
			double fx = clampd(x - dx0, 0.0, d_max);
			int ix = (int)fx;
			double tx = fx - (double)ix;
			int r = iz * dg + ix;
			auto bil = [&](const float *a) { return lerp(lerp(a[r], a[r + 1], tx), lerp(a[r + dg], a[r + dg + 1], tx), tz); };
			double hh = bil(H), rd = bil(RD), rv = bil(RV), sl = bil(SL);
			int nr = r + (tz > 0.5 ? dg : 0) + (tx > 0.5 ? 1 : 0);
			double wl = (double)WA[nr];
			int unit = 1;
			bool on_road = false;
			if (rd < 6.0 && rv > 2.0) {
				hh = lerp(bil(BD), hh, sstep(0.9, 6.0, rd));
				on_road = rd < 0.9;
			}
			if (!on_road) {
				if (hh < wl - 0.2) unit = 2;
				else if (sl > 1.0) unit = 6;
				else if (sl > 0.42) unit = 4;
				else if (sl > 0.11) unit = 2;
			}
			int pad_mat = -1;
			bool padded = false, on_pad = false;      // within a pad's apron or on it; on it
			for (int p = 0; p < pad_n; p += 8) {
				double pdx = (std::floor(x * 2.0) + 0.5) * 0.5 - PD[p], pdz = (std::floor(z * 2.0) + 0.5) * 0.5 - PD[p + 1];
				double dd, pr = PD[p + 2];
				if (PD[p + 5] > 0.0) {
					double ox = std::fabs(pdx) - PD[p + 5], oz = std::fabs(pdz) - PD[p + 6];
					ox = ox > 0.0 ? ox : 0.0;
					oz = oz > 0.0 ? oz : 0.0;
					dd = std::sqrt(ox * ox + oz * oz);
					pr = 0.0;
				} else {
					dd = std::sqrt(pdx * pdx + pdz * pdz);
				}
				double ap = PD[p + 7];
				if (dd < pr + ap && !on_road) {
					padded = true;
					hh = lerp(PD[p + 3], hh, sstep(pr, pr + ap, dd));
					if (dd <= pr) {
						on_pad = true;
						unit = 1;
						if (dd <= pr - 0.5 || pr == 0.0) pad_mat = (int)PD[p + 4];
					}
				}
			}
			// Terrace steps broken up (RegionPageField._cells_gd): patches of half-up levels and of 0.25 m ramps, and a
			// wandering step line, eased in from Belorgard's border.
			bool half_up = false;
			double hc = hh;
			if (terr && (unit == 2 || unit == 4) && !padded && rd >= 6.0 && hh >= wl - 0.2) {
				double bdx = std::fabs(x) - 256.0, bdz = std::fabs(z) - 256.0;
				bdx = bdx > 0.0 ? bdx : 0.0;
				bdz = bdz > 0.0 ? bdz : 0.0;
				double tf = sstep(TR[0], TR[1], std::sqrt(bdx * bdx + bdz * bdz));
				// Hamlet pads and their skirts: as they were (RegionPageField.setup_page lists them after the five).
				for (int k = 5; k < (int)terrace.size() - 2; k += 3) {
					double qx = x - TR[k], qz = z - TR[k + 1];
					if (qx * qx + qz * qz < TR[k + 2] * TR[k + 2]) { tf = 0.0; break; }
				}
				if (tf > 0.0) {
					hc = hh + (vnoise(x * 0.83 + 5.5, z * 0.83 - 2.5, seed + 709) - 0.5) * TR[2] * (double)unit * tf;
					if (unit == 2 && sl < 0.34) { // TERRACE_SLOPE
						double pp = vnoise(x * 0.11 + 17.0, z * 0.11 - 29.0, seed + 701) * 0.78 + vnoise(x * 0.47 - 3.0, z * 0.47 + 13.0, seed + 703) * 0.22;
						if (pp > 1.0 - TR[3] * tf) unit = 1;
						else if (pp < TR[4] * tf) half_up = true;
					}
				}
			}
			int q = (int)std::round(hc * 4.0 / (double)unit) * unit;
			if (half_up) q = (int)std::round(hc * 2.0 + 0.5) * 2 - 1;
			hq[(size_t)lj * w + li] = q;
			if (inner_j && li >= MARGIN && li < MARGIN + nw) {
				int o = (lj - MARGIN) * nw + (li - MARGIN);
				double fl = bil(FO), dr = bil(DY), rk = bil(RK), ms = bil(MS);
				// How the land lies: the ground five metres off, all round, over this one (above 0 a hollow, under 0 a shoulder).
				// The design's own ground, before pads; on a pad and its apron the land is level and nothing breaks through.
				const double cv = padded ? 0.0 : (bil(H + 5) + bil(H - 5) + bil(H + 5 * dg) + bil(H - 5 * dg)) * 0.25 - bil(H);
				int mb = material(ci + gi, cj + gj, x, z, hh, rd, rv, padded ? 0.0 : sl, unit, KD[nr], HW[nr], wl, fl, dr, padded ? 0.0 : rk, ms, cv);
				if (pad_mat >= 0 && rd > 0.4) {
					bool paved = pad_mat == COBBLE || pad_mat == COBBLE_Z || pad_mat == FLAG || pad_mat == KERB;
					mb = pad_mat * 4 + (paved ? 0 : (mb & 3));
				}
				mp[o] = (uint8_t)mb;
				if (rd < 1.5 && rv > 2.0 && !padded) rp[o] = 1;
				else if ((rv > 2.0 || (rv > 0.6 && hh > wl + 1.4)) && !on_pad && ((mb >> 2) == ROCK || VoxelTerrainFieldBends(mb >> 2))) rp[o] = (mb >> 2) == ROCK ? 3 : 2;      // the ground itself: it slopes (bend_nodes)
			}
		}
	}
	std::vector<int32_t> src;
	for (int pass = 0; pass < MARGIN - 1; pass++) {
		src = hq;
		for (int lj = 1; lj < wh - 1; lj++) {
			const int32_t *s0 = &src[(size_t)lj * w];
			int32_t *d0 = &hq[(size_t)lj * w];
			for (int li = 1; li < w - 1; li++) {
				int c = s0[li], a = s0[li - 1], b = s0[li + 1], d = s0[li - w], e = s0[li + w];
				if (c > a && c > b) {
					int m1 = MAX(a, b);
					c = (c > d && c > e) ? MAX(m1, MAX(d, e)) : m1;
				} else if (c > d && c > e) c = MAX(d, e);
				else if (c < a && c < b) {
					int m2 = MIN(a, b);
					c = (c < d && c < e) ? MIN(m2, MIN(d, e)) : m2;
				} else if (c < d && c < e) c = MIN(d, e);
				d0[li] = c;
			}
		}
	}
	PackedInt32Array out;
	out.resize(nw * nh);
	int32_t *op = out.ptrw();
	for (int j = 0; j < nh; j++) std::memcpy(op + (size_t)j * nw, &hq[(size_t)(j + MARGIN) * w + MARGIN], sizeof(int32_t) * nw);
	Array res;
	res.push_back(out);
	res.push_back(mm);
	res.push_back(rr);
	return res;
}

// --------------------------------------------------------------------------------------------------- mesher

namespace {

constexpr double AO_LEVEL[4] = { 0.52, 0.70, 0.86, 1.0 };
constexpr double KIND_STONE = 2.0, KIND_SOIL = 6.0, KIND_GRASS = 10.0;
constexpr int GR = 6; // VoxelTerrainMesher.GRADE_R
constexpr double GRADE_TOLERANCE = 3.0; // VoxelTerrainMesher.GRADE_TOLERANCE
constexpr int W = T + 2, CW = W + 1;
// The bend of natural ground (VoxelTerrainField.bend_nodes): its height on a lattice of BL cells, each node the mean of the natural
// cells within BW of it; between nodes the surface is bilinear, so any rectangle inside a lattice cell is one quad without a crack.
constexpr int BL = 8, BW = 6, BN = N / BL + 5, BC = N / BL + 2, BMIN = 6;
constexpr double CRAG_TOLERANCE = 60.0, ROCK_ROUGH = 1.6; constexpr float PIN = 1.0f; // VoxelTerrainField's

struct Grid {
	const int32_t *h[TILES * TILES] = {};
	const uint8_t *r[TILES * TILES] = {};
	const uint8_t *m[TILES * TILES] = {};
	const int32_t *bh[9] = {};
	const uint8_t *br[9] = {};
	std::vector<Array> keep;
	bool has_r = true;
	const float *bn = nullptr;             // bend_nodes, or none: the ground stays stepped

	static int side(int c) { return c < 0 ? 0 : (c >= N ? 2 : 1); }
	// Index into a border strip (VoxelTerrainField.apron_rect / _apron_at).
	static int at(int kx, int kz, int ci, int cj) {
		int ox = kx == 0 ? -APRON : (kx == 2 ? N : 0), oz = kz == 0 ? -APRON : (kz == 2 ? N : 0);
		int sx = kx == 1 ? N : APRON, sz = kz == 1 ? N : APRON;
		return CLAMP(cj - oz, 0, sz - 1) * sx + CLAMP(ci - ox, 0, sx - 1);
	}
	inline int H(int ci, int cj) const {
		if ((unsigned)ci >= (unsigned)N || (unsigned)cj >= (unsigned)N) {
			int kx = side(ci), kz = side(cj), k = kz * 3 + kx;
			if (bh[k]) return bh[k][at(kx, kz, ci, cj)];
			ci = CLAMP(ci, 0, N - 1);
			cj = CLAMP(cj, 0, N - 1);
		}
		return h[(cj >> 8) * TILES + (ci >> 8)][(cj & 255) * T + (ci & 255)];
	}
	// The material of a cell of the field itself; -1 outside it.
	inline int M(int ci, int cj) const {
		if ((unsigned)ci >= (unsigned)N || (unsigned)cj >= (unsigned)N) return -1;
		return m[(cj >> 8) * TILES + (ci >> 8)][(cj & 255) * T + (ci & 255)] >> 2;
	}
	inline int R(int ci, int cj) const {
		if ((unsigned)ci >= (unsigned)N || (unsigned)cj >= (unsigned)N) {
			int kx = side(ci), kz = side(cj), k = kz * 3 + kx;
			if (br[k]) return br[k][at(kx, kz, ci, cj)];
			ci = CLAMP(ci, 0, N - 1);
			cj = CLAMP(cj, 0, N - 1);
		}
		return r[(cj >> 8) * TILES + (ci >> 8)][(cj & 255) * T + (ci & 255)];
	}
};

// Floor division for cell corners a little below 0.
inline int fdiv(int a, int b) { return a >= 0 ? a / b : -((-a + b - 1) / b); }
inline float bnode(const Grid &g, int a, int b) { return g.bn[(b + 2) * BN + a + 2]; }
// The bend's height (units) at a cell corner; NaN where one of its nodes has no ground to speak of.
double bend_at(const Grid &g, int cx, int cz) {
	const int a = fdiv(cx, BL), b = fdiv(cz, BL);
	const double fx = (double)(cx - a * BL) / BL, fz = (double)(cz - b * BL) / BL;
	const double lo = fx == 0.0 ? (double)bnode(g, a, b) : lerp((double)bnode(g, a, b), (double)bnode(g, a + 1, b), fx);
	if (fz == 0.0) return lo;
	const double hi = fx == 0.0 ? (double)bnode(g, a, b + 1) : lerp((double)bnode(g, a, b + 1), (double)bnode(g, a + 1, b + 1), fx);
	return lerp(lo, hi, fz);
}
Vector3 bend_node_normal(const Grid &g, int a, int b) {
	auto d = [&](int a0, int b0, int a1, int b1) {
		double c = bnode(g, a, b), p = bnode(g, a0, b0), q = bnode(g, a1, b1);
		int n = 2;
		if (std::isnan(p)) { p = c; n--; }
		if (std::isnan(q)) { q = c; n--; }
		return n > 0 ? (q - p) / (double)(n * BL) : 0.0;      // units a unit: a slope
	};
	return Vector3((float)-d(a - 1, b, a + 1, b), 1.0f, (float)-d(a, b - 1, a, b + 1)).normalized();
}
// The node normals round one tile, made once (a quad asks for sixteen).
struct TileNormals {
	static constexpr int NN = T / BL + 2;
	int a0, b0;
	std::vector<Vector3> n;
	TileNormals(const Grid &g, int gi0, int gj0) : a0(gi0 / BL), b0(gj0 / BL), n((size_t)NN * NN) {
		for (int b = 0; b < NN; b++)
			for (int a = 0; a < NN; a++) n[(size_t)b * NN + a] = std::isnan(bnode(g, a0 + a, b0 + b)) ? Vector3(0, 1, 0) : bend_node_normal(g, a0 + a, b0 + b);
	}
	const Vector3 &at(int a, int b) const { return n[(size_t)(b - b0) * NN + (a - a0)]; }
};
Vector3 bend_normal(const TileNormals &g, int cx, int cz) {
	const int a = fdiv(cx, BL), b = fdiv(cz, BL);
	const float fx = (float)(cx - a * BL) / BL, fz = (float)(cz - b * BL) / BL;
	const Vector3 n0 = g.at(a, b).lerp(g.at(a + 1, b), fx), n1 = g.at(a, b + 1).lerp(g.at(a + 1, b + 1), fx);
	return n0.lerp(n1, fz).normalized();
}
// Whether lattice cell (a, b) is a crag and keeps its steps: most of its natural cells stand further off the bend than their
// tolerance. Whole lattice cells, not single ones: cell by cell a slope was left strewn with lone dark blocks. 1: it would be a
// crag, and is one among CRAG_KIN others (bend_nodes); 2: no ground to bend; 0: it bends.
constexpr int CRAG_KIN = 4;
int crag(const Grid &g, int a, int b) {
	const double n00 = bnode(g, a, b), n10 = bnode(g, a + 1, b), n01 = bnode(g, a, b + 1), n11 = bnode(g, a + 1, b + 1);
	if (std::isnan(n00) || std::isnan(n10) || std::isnan(n01) || std::isnan(n11)) return 2;
	int off = 0, all = 0;
	for (int j = 0; j < BL; j++) {
		const double fz = (j + 0.5) / BL;
		for (int i = 0; i < BL; i++) {
			const int r = g.R(a * BL + i, b * BL + j);
			if (r < 2) continue;
			const double fx = (i + 0.5) / BL;
			all++;
			if (std::fabs(lerp(lerp(n00, n10, fx), lerp(n01, n11, fx), fz) - (double)g.H(a * BL + i, b * BL + j)) > CRAG_TOLERANCE) off++;
		}
	}
	return off * 2 > all ? 1 : 0;
}
// Whether the cell lies on the bend: natural ground in a lattice cell that is no crag (the flags after the nodes in bend_nodes).
bool bends(const Grid &g, int ci, int cj, double *y) {
	if (g.R(ci, cj) < 2) return false;
	const int a = fdiv(ci, BL), b = fdiv(cj, BL);
	if (g.bn[BN * BN + (b + 1) * BC + a + 1] != 0.0f) return false;
	for (int k = 0; k < 4; k++) y[k] = bend_at(g, ci + (k & 1), cj + (k >> 1));
	return true;
}

// VoxelTerrainField.hang_at: the height the mesh gives a cell of the bend that hangs over a crag's rim, or NO_HANG.
constexpr double HANG = 1.7;
constexpr int NO_HANG = -(1 << 30);
int hang_at(const Grid &g, int ci, int cj) {
	if (g.bn[BN * BN + BC * BC + (fdiv(cj, BL) + 1) * BC + fdiv(ci, BL) + 1] == 0.0f) return NO_HANG;
	const int i = ci & ~1, j = cj & ~1;
	const double h00 = bend_at(g, i, j), h10 = bend_at(g, i + 2, j), h01 = bend_at(g, i, j + 2), h11 = bend_at(g, i + 2, j + 2);
	const double gx = (h10 + h11 - h00 - h01) * 0.25, gz = (h01 + h11 - h00 - h10) * 0.25;
	return gx * gx + gz * gz > HANG * HANG ? (int)std::floor((h00 + h10 + h01 + h11) * 0.25 + 0.5) : NO_HANG;
}

struct Buf {
	std::vector<Vector3> v, n;
	std::vector<Color> c;
	std::vector<Vector2> uv;
	std::vector<int32_t> ix;
	void quad(const Vector3 &p0, const Vector3 &p1, const Vector3 &p2, const Vector3 &p3, const Vector3 &nr, const Color &c0, const Color &c1, const Color &c2, const Color &c3, double kind, bool flip, int mb = 0) {
		int32_t b = (int32_t)v.size();
		v.push_back(p0); v.push_back(p1); v.push_back(p2); v.push_back(p3);
		for (int k = 0; k < 4; k++) { n.push_back(nr); uv.push_back(Vector2((float)mb, (float)kind)); }
		c.push_back(c0); c.push_back(c1); c.push_back(c2); c.push_back(c3);
		if (flip) for (int k : { 1, 2, 3, 1, 3, 0 }) ix.push_back(b + k);
		else for (int k : { 0, 1, 2, 0, 2, 3 }) ix.push_back(b + k);
	}
};

inline Color scale(const Color &c, double l) { return Color((float)(c.r * l), (float)(c.g * l), (float)(c.b * l), 1.0f); }
inline Vector3 V(double x, double y, double z) { return Vector3((float)x, (float)y, (float)z); }
inline int floordiv2(int a) { return (int)std::floor((double)a / 2.0); }
inline int posmod(int a, int b) { int m = a % b; return m < 0 ? m + b : m; }

void quad_facing(Buf &buf, const Vector3 &p0, const Vector3 &p1, const Vector3 &p2, const Vector3 &p3, const Vector3 &nrm, const Color &col, double kind = KIND_SOIL, int mat_byte = 0) {
	Vector3 cr = (p1 - p0).cross(p2 - p0);
	if ((double)cr.length_squared() < 1e-10) cr = (p2 - p0).cross(p3 - p0);
	if (cr.dot(nrm) > 0.0f) buf.quad(p3, p2, p1, p0, nrm, col, col, col, col, kind, false, mat_byte);
	else buf.quad(p0, p1, p2, p3, nrm, col, col, col, col, kind, false, mat_byte);
}

struct Tables {
	PackedColorArray top, strata, earth, wet;
	PackedFloat32Array kind;
	PackedByteArray cls;
	PackedFloat64Array lip;   // RegionPageField.lip (the field dict's "lip"); empty: one voxel of turf at every lip
};

// VoxelTerrainMesher.lip_drape: how many cells of turf hang over a turf step's lip at (x, z).
int lip_drape(const PackedFloat64Array &lp, double x, double z) {
	double bdx = std::fabs(x) - 256.0, bdz = std::fabs(z) - 256.0;
	bdx = bdx > 0.0 ? bdx : 0.0;
	bdz = bdz > 0.0 ? bdz : 0.0;
	double tf = sstep(lp[0], lp[1], std::sqrt(bdx * bdx + bdz * bdz));
	if (tf <= 0.0) return 1;
	double n = RegionKernel::vnoise(x * lp[2] + 3.1, z * lp[2] - 8.3, (int64_t)lp[4]);
	if (n < lp[3] * tf * 0.35) return 3;
	if (n < lp[3] * tf) return 2;
	return 1;
}

// VoxelTerrainMesher._road_grade. Returns false when no cell is graded (sm is then all zero and ch unused).
bool road_grade(const Grid &g, int gi0, int gj0, const std::vector<int32_t> &hh, std::vector<uint8_t> &sm, std::vector<float> &ch) {
	const uint8_t *tr = g.r[(gj0 >> 8) * TILES + (gi0 >> 8)];
	bool any = false;
	for (int k = 0; k < T * T && !any; k++) any = tr[k] == 1;
	for (int k = -1; k <= T && !any; k++)
		any = g.R(gi0 + k, gj0 - 1) == 1 || g.R(gi0 + k, gj0 + T) == 1 || g.R(gi0 - 1, gj0 + k) == 1 || g.R(gi0 + T, gj0 + k) == 1;
	if (!any) return false;
	const int P = T + 2 * GR + 2, oi = gi0 - GR - 1, oj = gj0 - GR - 1, P1 = P + 1;
	std::vector<float> sh((size_t)P1 * P1, 0.0f);
	std::vector<int32_t> sf((size_t)P1 * P1, 0);
	for (int j = 0; j < P; j++) {
		double rs = 0.0;
		int rf = 0;
		for (int i = 0; i < P; i++) {
			int gi = oi + i, gj = oj + j;
			if (g.R(gi, gj) == 1) { rs += (double)g.H(gi, gj); rf++; }
			sh[(size_t)(j + 1) * P1 + i + 1] = (float)((double)sh[(size_t)j * P1 + i + 1] + rs);
			sf[(size_t)(j + 1) * P1 + i + 1] = sf[(size_t)j * P1 + i + 1] + rf;
		}
	}
	ch.assign((size_t)CW * CW, 0.0f);
	for (int cj = 0; cj < CW; cj++)
		for (int ci = 0; ci < CW; ci++) {
			int a0 = cj * P1 + ci, a1 = a0 + 2 * GR, b0 = (cj + 2 * GR) * P1 + ci, b1 = b0 + 2 * GR;
			int n = sf[b1] - sf[a1] - sf[b0] + sf[a0];
			ch[cj * CW + ci] = n > 0 ? (float)(((double)sh[b1] - sh[a1] - sh[b0] + sh[a0]) / (double)n) : NAN;
		}
	for (int j = 0; j < W; j++)
		for (int i = 0; i < W; i++) {
			if (g.R(gi0 - 1 + i, gj0 - 1 + j) != 1) continue;
			double c = (double)hh[(size_t)j * W + i];
			bool ok = true, differs = false;
			for (int q : { j * CW + i, j * CW + i + 1, (j + 1) * CW + i, (j + 1) * CW + i + 1 }) {
				double v = ch[q];
				if (std::isnan(v) || std::fabs(v - c) > GRADE_TOLERANCE) { ok = false; break; }
				if (std::fabs(v - c) > 0.02) differs = true;
			}
			if (ok && differs) sm[(size_t)j * W + i] = 1;
		}
	return true;
}

// VoxelTerrainMesher._bare_rock.
bool bare_rock(int m) { return m == ROCK || m == SCREE || m == WET; }

// VoxelTerrainMesher._bank_seam: a seam taller than SEAM_M beside a graded road, in a lip of turf and courses of
// earth or rock.
constexpr double SEAM_M = 0.3;
void bank_seam(Buf &buf, const Tables &tb, const Vector3 &a, const Vector3 &b, double ny, const Vector3 &nrm, bool turf, const Color &top_col, bool stone) {
	const double ay = (double)a.y, by = (double)b.y;
	bool above = ny > ay;
	double hi = above ? ny : (ay < by ? ay : by);
	double lo = above ? (ay > by ? ay : by) : ny;
	bool rock = stone || std::fabs(hi - lo) >= 4.0 * CELL - 0.01;
	double y = hi;
	bool first = true;
	Color col = tb.earth[0];
	while (y > lo + 0.001) {
		int band = (int)std::floor((y - 0.001) / (2.0 * CELL));
		double yl = (double)band * 2.0 * CELL;
		if (yl < lo) yl = lo;
		double kind = rock ? KIND_STONE : KIND_SOIL;
		if (first && turf) {
			yl = y - CELL;
			if (yl < lo) yl = lo;
			col = scale(top_col, 0.74);
			kind = KIND_GRASS;
		} else {
			col = rock ? tb.strata[posmod(band * 5 + (band >> 2), (int)tb.strata.size())] : tb.earth[posmod(band, (int)tb.earth.size())];
		}
		first = false;
		quad_facing(buf, V(a.x, y, a.z), V(b.x, y, b.z), V(b.x, yl, b.z), V(a.x, yl, a.z), nrm, col, kind);
		y = yl;
	}
	if (std::fabs(ay - by) > 0.001) {
		double lev = above ? lo : hi;
		quad_facing(buf, V(a.x, lev, a.z), V(b.x, lev, b.z), b, a, nrm, col, rock ? KIND_STONE : KIND_SOIL);
	}
}

// VoxelTerrainMesher._bends: natural cells on the bend get sm 2 and their corners in `ch` (a corner a graded road cell touches keeps
// the road's height, so the two surfaces meet). Returns whether there is any.
bool bend_cells(const Grid &g, int gi0, int gj0, std::vector<int32_t> &hh, std::vector<uint8_t> &sm, std::vector<float> &ch, bool road, std::vector<uint8_t> &rc) {
	if (ch.empty()) ch.assign((size_t)CW * CW, 0.0f);
	rc.assign((size_t)CW * CW, 0);
	std::vector<uint8_t> used((size_t)CW * CW, 0);
	if (road)
		for (int j = 0; j < W; j++)
			for (int i = 0; i < W; i++)
				if (sm[(size_t)j * W + i] == 1) rc[j * CW + i] = rc[j * CW + i + 1] = rc[(j + 1) * CW + i] = rc[(j + 1) * CW + i + 1] = 1;
	bool any = false;
	double y[4];
	for (int j = 0; j < W; j++)
		for (int i = 0; i < W; i++) {
			const size_t p = (size_t)j * W + i;
			if (sm[p] || !bends(g, gi0 - 1 + i, gj0 - 1 + j, y)) continue;
			const int hang = hang_at(g, gi0 - 1 + i, gj0 - 1 + j);
			if (hang != NO_HANG) { hh[p] = hang; continue; }      // over the edge: the crag's own blocks
			const double c = (double)hh[p];
			const int q[4] = { j * CW + i, j * CW + i + 1, (j + 1) * CW + i, (j + 1) * CW + i + 1 };
			bool differs = false;
			for (int k = 0; k < 4; k++) differs = differs || std::fabs(y[k] - c) > 0.0005;
			if (!differs) continue;                 // level ground stays in the greedy mesh
			sm[p] = 2;
			any = true;
			for (int k = 0; k < 4; k++)
				if (!rc[q[k]]) { ch[q[k]] = (float)y[k]; used[q[k]] = 1; }
		}
	// Where the bend ends at ground that stands (a pad's lawn, a crag), a corner within PIN of the standing top takes its height:
	// a hand's breadth between the two was a dark slit in the grass. First the tops the bend meets as it is: they stay met.
	for (int pass = 0; any && pass < 2; pass++)
		for (int j = 0; j < W; j++)
			for (int i = 0; i < W; i++) {
				const size_t p = (size_t)j * W + i;
				if (sm[p]) continue;
				const float c = (float)hh[p];
				for (const int k : { j * CW + i, j * CW + i + 1, (j + 1) * CW + i, (j + 1) * CW + i + 1 }) {
					if (used[k] != 1) continue;
					const float d = std::fabs(ch[k] - c);
					if (pass == 0 ? d <= 0.0005f : d <= PIN) {
						used[k] = 2;
						if (pass == 1) { ch[k] = c; rc[k] = 1; }
					}
				}
			}
	return any;
}

// The bend's tops: rectangles of one material inside a lattice cell, light from the bend itself.
constexpr double LAP_M = 0.002;      // VoxelTerrainMesher.LAP_M: a bend's sheet lies this far over its neighbours, or cracks show

void emit_bends(Buf &buf, const Tables &tb, const Grid &g, int gi0, int gj0, const uint8_t *own_m, const std::vector<uint8_t> &sm, const std::vector<float> &ch, const std::vector<uint8_t> &rc,
		std::vector<uint8_t> &done, double xo, double zo) {
	const TileNormals tn(g, gi0, gj0);
	auto on = [&](int i, int j, int mb) { return sm[(size_t)(j + 1) * W + i + 1] == 2 && !done[(size_t)j * T + i] && own_m[j * T + i] == mb; };
	auto by_road = [&](int i, int j) { int q = (j + 1) * CW + i + 1; return rc[q] || rc[q + 1] || rc[q + CW] || rc[q + CW + 1]; };
	for (int j = 0; j < T; j++)
		for (int i = 0; i < T; i++) {
			const int mb = own_m[j * T + i];
			if (!on(i, j, mb)) continue;
			int wd = 1, dp = 1;
			if (!by_road(i, j)) {
				const int ie = (i / BL + 1) * BL, je = (j / BL + 1) * BL;
				while (i + wd < ie && on(i + wd, j, mb) && !by_road(i + wd, j)) wd++;
				while (j + dp < je) {
					int q = 0;
					while (q < wd && on(i + q, j + dp, mb) && !by_road(i + q, j + dp)) q++;
					if (q < wd) break;
					dp++;
				}
			}
			for (int dj = 0; dj < dp; dj++) std::memset(&done[(size_t)(j + dj) * T + i], 1, wd);
			const int q0 = (j + 1) * CW + i + 1, q2 = (j + dp + 1) * CW + i + 1;
			const double y00 = ch[q0] * CELL, y10 = ch[q0 + wd] * CELL, y01 = ch[q2] * CELL, y11 = ch[q2 + wd] * CELL;
			const double x0 = xo + (double)i * CELL, x1 = x0 + (double)wd * CELL, z0 = zo + (double)j * CELL, z1 = z0 + (double)dp * CELL;
			const Color col = tb.top[mb];
			buf.quad(V(x0 - LAP_M, y00, z0 - LAP_M), V(x1 + LAP_M, y10, z0 - LAP_M), V(x1 + LAP_M, y11, z1 + LAP_M), V(x0 - LAP_M, y01, z1 + LAP_M), Vector3(0, 1, 0), col, col, col, col, tb.kind[mb >> 2], std::fabs(y00 - y11) > std::fabs(y10 - y01), mb);
			const size_t e = buf.n.size();
			if ((mb >> 2) == ROCK) {      // rock breaks in planes: half the light is the lattice cell's own
				const Vector3 fl = bend_normal(tn, gi0 + (i / BL) * BL + BL / 2, gj0 + (j / BL) * BL + BL / 2);
				const int pi[4] = { i, i + wd, i + wd, i }, pj[4] = { j, j, j + dp, j + dp };
				for (int k = 0; k < 4; k++) buf.n[e - 4 + k] = fl.lerp(bend_normal(tn, gi0 + pi[k], gj0 + pj[k]), 0.5f).normalized();
				continue;
			}
			buf.n[e - 4] = bend_normal(tn, gi0 + i, gj0 + j);
			buf.n[e - 3] = bend_normal(tn, gi0 + i + wd, gj0 + j);
			buf.n[e - 2] = bend_normal(tn, gi0 + i + wd, gj0 + j + dp);
			buf.n[e - 1] = bend_normal(tn, gi0 + i, gj0 + j + dp);
		}
}

void emit_graded(Buf &buf, const Tables &tb, int i, int j, const std::vector<float> &ch, int mb, const std::vector<int32_t> &hh, const std::vector<uint8_t> &sm, double xo, double zo, bool land, const Grid &g, int gi0, int gj0) {
	int pi = i + 1, pj = j + 1;
	double y00 = ch[pj * CW + pi] * CELL, y10 = ch[pj * CW + pi + 1] * CELL, y01 = ch[(pj + 1) * CW + pi] * CELL, y11 = ch[(pj + 1) * CW + pi + 1] * CELL;
	double x0 = xo + (double)i * CELL, x1 = x0 + CELL, z0 = zo + (double)j * CELL, z1 = z0 + CELL;
	const Color col = tb.top[mb];
	Vector3 nrm = V(-((y10 + y11) - (y00 + y01)) * 0.5 / CELL, 1.0, -((y01 + y11) - (y00 + y10)) * 0.5 / CELL).normalized();
	if (sm[(size_t)pj * W + pi] == 1)         // the bend's own tops: emit_bends
		buf.quad(V(x0, y00, z0), V(x1, y10, z0), V(x1, y11, z1), V(x0, y01, z1), nrm, col, col, col, col, tb.kind[mb >> 2], std::fabs(y00 - y11) > std::fabs(y10 - y01), mb);
	const Color seam = scale(col, land ? 0.9 : 0.82);      // a page's low edge is the same ground bending, in its own stuff
	const double skd = land ? (double)tb.kind[mb >> 2] + 0.25 : KIND_SOIL;
	const int smb = land ? mb : 0;
	int p = pj * W + pi;
	struct E { int nb; Vector3 a, b, out; };
	const E edges[4] = { { -1, V(x0, y00, z0), V(x0, y01, z1), Vector3(-1, 0, 0) }, { 1, V(x1, y10, z0), V(x1, y11, z1), Vector3(1, 0, 0) },
		{ -W, V(x0, y00, z0), V(x1, y10, z0), Vector3(0, 0, -1) }, { W, V(x0, y01, z1), V(x1, y11, z1), Vector3(0, 0, 1) } };
	for (const E &e : edges) {
		if (sm[p + e.nb]) continue;
		double ny = (double)hh[p + e.nb] * CELL, da = (double)e.a.y - ny, db = (double)e.b.y - ny;
		if (std::fabs(da) < 0.001 && std::fabs(db) < 0.001) continue;
		Vector3 q2 = V(e.b.x, ny, e.b.z), q3 = V(e.a.x, ny, e.a.z);
		if ((std::fabs(da) < std::fabs(db) ? std::fabs(da) : std::fabs(db)) > SEAM_M && (da > 0.0) == (db > 0.0)) {
			// Where a rock stands higher, the face between the two is its own, no bank of earth (_rock_by).
			const int nm = da < 0.0 ? g.M(gi0 + i + (int)e.out.x, gj0 + j + (int)e.out.z) : -1;
			const bool by = nm >= 0 && bare_rock(nm);
			bank_seam(buf, tb, e.a, e.b, ny, da > 0.0 ? e.out : -e.out, tb.cls[mb >> 2] == 0 && !by, col, da > 0.0 ? bare_rock(mb >> 2) : by);
			continue;
		}
		if (da >= -0.001 && db >= -0.001) quad_facing(buf, e.a, e.b, q2, q3, e.out, seam, skd, smb);
		else if (da <= 0.001 && db <= 0.001) quad_facing(buf, e.a, e.b, q2, q3, -e.out, seam, skd, smb);
		else {
			quad_facing(buf, e.a, e.b, q2, q3, e.out, seam, skd, smb);
			quad_facing(buf, e.a, e.b, q2, q3, -e.out, seam, skd, smb);
		}
	}
}

void emit_riser(Buf &buf, const Tables &tb, int dir, int a, int b0, int b1, int c, int nh, int cls, int mb, double xo, double zo, int drape, bool land) {
	const Color top = tb.top[mb];
	// Region pages: a step of one or two cells in turf or soil (a metre in bare rock: a steep face is a stair of them) is the ground itself bending (kind + 0.25, the shader
	// rounds it), in the colour of its own top, not a dark lip over earth.
	const bool soft = land && (cls <= 1 ? c - nh <= 2 : cls == 2 && c - nh <= 4);
	int y_hi = c;
	bool first = true;
	while (y_hi > nh) {
		int y_lo = nh;
		Color col;
		double kind = KIND_SOIL;
		int band = floordiv2(y_hi - 1);
		if (soft) {
			col = top;
			kind = (double)tb.kind[mb >> 2] + 0.25;
		} else if (cls == 0 && first) {
			y_lo = MAX(nh, c - drape);
			col = scale(top, 0.74);
			kind = KIND_GRASS;
		} else if (cls == 3) {
			y_lo = MAX(nh, band * 2);
			col = tb.wet[posmod(band * 3 + (band >> 1), (int)tb.wet.size())];
			kind = KIND_STONE;
		} else if (cls == 2 || c - nh >= 4) {
			y_lo = MAX(nh, band * 2);
			col = tb.strata[posmod(band * 5 + (band >> 2), (int)tb.strata.size())];
			kind = KIND_STONE;
		} else {
			y_lo = MAX(nh, band * 2);
			col = tb.earth[posmod(band, (int)tb.earth.size())];
		}
		const int um = land && (soft || (cls == 0 && first)) ? mb : 0;
		first = false;
		Color lo = y_lo == nh ? scale(col, soft ? 0.88 : 0.70) : col;
		double yt = (double)y_hi * CELL, yb = (double)y_lo * CELL;
		if (dir < 2) {
			double x = xo + (double)(a + dir) * CELL, za = zo + (double)b0 * CELL, zb = zo + (double)b1 * CELL;
			if (dir == 0) buf.quad(V(x, yt, za), V(x, yt, zb), V(x, yb, zb), V(x, yb, za), Vector3(-1, 0, 0), col, col, lo, lo, kind, false, um);
			else buf.quad(V(x, yt, zb), V(x, yt, za), V(x, yb, za), V(x, yb, zb), Vector3(1, 0, 0), col, col, lo, lo, kind, false, um);
		} else {
			double z = zo + (double)(a + dir - 2) * CELL, xa = xo + (double)b0 * CELL, xb = xo + (double)b1 * CELL;
			if (dir == 2) buf.quad(V(xb, yt, z), V(xa, yt, z), V(xa, yb, z), V(xb, yb, z), Vector3(0, 0, -1), col, col, lo, lo, kind, false, um);
			else buf.quad(V(xa, yt, z), V(xb, yt, z), V(xb, yb, z), V(xa, yb, z), Vector3(0, 0, 1), col, col, lo, lo, kind, false, um);
		}
		y_hi = y_lo;
	}
}

void build_tile(Buf &buf, const Grid &g, const uint8_t *own_m, const Tables &tb, int t, double fx0, double fz0) {
	const int gi0 = (t % TILES) * T, gj0 = (t / TILES) * T;
	const double xo = (double)gi0 * CELL + fx0, zo = (double)gj0 * CELL + fz0;
	std::vector<int32_t> hh((size_t)W * W);
	for (int j = 0; j < W; j++)
		for (int i = 0; i < W; i++) hh[(size_t)j * W + i] = g.H(gi0 + i - 1, gj0 + j - 1);
	std::vector<uint8_t> sm((size_t)W * W, 0);
	std::vector<float> ch;
	bool graded = g.has_r && road_grade(g, gi0, gj0, hh, sm, ch);
	std::vector<uint8_t> rc;
	const bool bent = g.has_r && g.bn && bend_cells(g, gi0, gj0, hh, sm, ch, graded, rc);
	std::vector<int64_t> keys((size_t)T * T);
	std::vector<uint8_t> done((size_t)T * T, 0);
	for (int j = 0; j < T; j++) {
		int r = (j + 1) * W + 1;
		for (int i = 0; i < T; i++) {
			int p = r + i, c = hh[p], ao = 255;
			int w = hh[p - 1] > c, e = hh[p + 1] > c, n = hh[p - W] > c, s = hh[p + W] > c;
			int nw = hh[p - W - 1] > c, ne = hh[p - W + 1] > c, sw = hh[p + W - 1] > c, se = hh[p + W + 1] > c;
			if (w | e | n | s | nw | ne | sw | se) {
				int a0 = (w && n) ? 0 : 3 - w - n - nw, a1 = (e && n) ? 0 : 3 - e - n - ne;
				int a2 = (w && s) ? 0 : 3 - w - s - sw, a3 = (e && s) ? 0 : 3 - e - s - se;
				ao = a0 | (a1 << 2) | (a2 << 4) | (a3 << 6);
			}
			keys[(size_t)j * T + i] = ((int64_t)(c + 4096) << 16) | ((int64_t)own_m[j * T + i] << 8) | ao;
		}
	}
	if (bent) emit_bends(buf, tb, g, gi0, gj0, own_m, sm, ch, rc, done, xo, zo);
	if (graded || bent)
		for (int j = 0; j < T; j++)
			for (int i = 0; i < T; i++)
				if (sm[(size_t)(j + 1) * W + i + 1]) {
					done[(size_t)j * T + i] = 1;
					emit_graded(buf, tb, i, j, ch, own_m[j * T + i], hh, sm, xo, zo, tb.lip.size() == 5, g, gi0, gj0);
				}
	const Vector3 up(0, 1, 0);
	for (int j = 0; j < T; j++)
		for (int i = 0; i < T; i++) {
			int k0 = j * T + i;
			if (done[k0]) continue;
			int64_t key = keys[k0];
			int wd = 1, dp = 1;
			while (i + wd < T && !done[k0 + wd] && keys[k0 + wd] == key) wd++;
			while (j + dp < T) {
				int rr = (j + dp) * T + i, q = 0;
				while (q < wd && !done[rr + q] && keys[rr + q] == key) q++;
				if (q < wd) break;
				dp++;
			}
			for (int dj = 0; dj < dp; dj++) std::memset(&done[(size_t)(j + dj) * T + i], 1, wd);
			int mb = (int)((key >> 8) & 255), ao = (int)(key & 255);
			double y = (double)((int)(key >> 16) - 4096) * CELL;
			double x0 = xo + (double)i * CELL, x1 = x0 + (double)wd * CELL, z0 = zo + (double)j * CELL, z1 = z0 + (double)dp * CELL;
			const Color col = tb.top[mb];
			double kd = tb.kind[mb >> 2];
			if (ao == 255) buf.quad(V(x0, y, z0), V(x1, y, z0), V(x1, y, z1), V(x0, y, z1), up, col, col, col, col, kd, false, mb);
			else {
				double l0 = AO_LEVEL[ao & 3], l1 = AO_LEVEL[(ao >> 2) & 3], l2 = AO_LEVEL[(ao >> 4) & 3], l3 = AO_LEVEL[(ao >> 6) & 3];
				buf.quad(V(x0, y, z0), V(x1, y, z0), V(x1, y, z1), V(x0, y, z1), up, scale(col, l0), scale(col, l1), scale(col, l3), scale(col, l2), kd, l0 + l3 < l1 + l2, mb);
			}
		}
	const bool lip = tb.lip.size() == 5;
	for (int dir = 0; dir < 4; dir++) {
		bool along_x = dir >= 2;
		int nb = dir == 0 ? -1 : (dir == 1 ? 1 : (dir == 2 ? -W : W));
		for (int a = 0; a < T; a++) {
			int start = -1, rc = 0, rn = 0, rcls = 0, rmb = 0, rdr = 1;
			for (int b = 0; b <= T; b++) {
				int c = 0, nh = 0, cls = 0, mb = 0, dr = 1;
				bool has = false;
				if (b < T) {
					int i = along_x ? b : a, j = along_x ? a : b, p = (j + 1) * W + (i + 1);
					c = hh[p];
					nh = hh[p + nb];
					if (nh < c && !sm[p] && !sm[p + nb]) {
						has = true;
						mb = own_m[j * T + i];
						cls = tb.cls[mb >> 2];
						if (cls == 0 && lip) dr = lip_drape(tb.lip, xo + ((double)i + 0.5) * CELL, zo + ((double)j + 0.5) * CELL);
					}
				}
				if (start >= 0 && (!has || c != rc || nh != rn || cls != rcls || ((cls == 0 || (lip && (cls == 1 || (cls == 2 && c - nh <= 4)))) && (mb != rmb || dr != rdr)))) {
					emit_riser(buf, tb, dir, a, start, b, rc, rn, rcls, rmb, xo, zo, rdr, lip);
					start = -1;
				}
				if (has && start < 0) { start = b; rc = c; rn = nh; rcls = cls; rmb = mb; rdr = dr; }
			}
		}
	}
}

template <class P, class E> P packed(const std::vector<E> &v) {
	P out;
	out.resize((int64_t)v.size());
	if (!v.empty()) std::memcpy((void *)out.ptrw(), (const void *)v.data(), sizeof(E) * v.size());
	return out;
}

} // namespace

namespace {
// A field's arrays, held while their raw pointers are in use.
struct Held {
	std::vector<PackedInt32Array> kh, bh;
	std::vector<PackedByteArray> kr, km, br;
	PackedFloat32Array kb;
	Grid g;
	explicit Held(const Dictionary &f);
};

Held::Held(const Dictionary &f) {
	Array th = f["tiles_h"], tr = f["tiles_r"], tm = f["tiles_m"];
	g.has_r = tr.size() == TILES * TILES;
	for (int t = 0; t < TILES * TILES; t++) {
		kh.push_back(th[t]);
		km.push_back(tm[t]);
		if (g.has_r) kr.push_back(tr[t]);
	}
	for (int t = 0; t < TILES * TILES; t++) {
		g.h[t] = kh[t].ptr();
		if (g.has_r) g.r[t] = kr[t].ptr();
		g.m[t] = km[t].ptr();
	}
	if (f.has("bends")) {
		kb = f["bends"];
		if (kb.size() == BN * BN + 2 * BC * BC) g.bn = kb.ptr();
	}
	Dictionary border = f["border"];
	bh.reserve(8);
	br.reserve(8);
	Array bk = border.keys();
	for (int i = 0; i < bk.size(); i++) {
		Vector2i k = bk[i];
		Array s = border[k];
		bh.push_back(s[0]);
		br.push_back(s[1]);
		int q = (k.y + 1) * 3 + (k.x + 1);
		g.bh[q] = bh.back().ptr();
		g.br[q] = br.back().ptr();
	}
}
} // namespace

// VoxelTerrainField._grade_node: a road's grade (road_grade's corner heights) where four road cells meet, each within GRADE_TOLERANCE of it.
static bool road_corner(const Grid &g, int cx, int cz, double &at) {
	if (!g.has_r) return false;
	for (int k = 0; k < 4; k++)
		if (g.R(cx - 1 + (k & 1), cz - 1 + (k >> 1)) != 1) return false;
	int64_t s = 0;
	int n = 0;
	for (int j = cz - GR; j < cz + GR; j++)
		for (int i = cx - GR; i < cx + GR; i++)
			if (g.R(i, j) == 1) { s += g.H(i, j); n++; }
	at = (double)s / (double)n;
	for (int k = 0; k < 4; k++)
		if (std::fabs(at - (double)g.H(cx - 1 + (k & 1), cz - 1 + (k >> 1))) > GRADE_TOLERANCE) return false;
	return true;
}

// VoxelTerrainField.node_height over a rectangle of 0.5 m nodes, times `mul`.
PackedFloat32Array RegionKernel::node_heights(const Dictionary &f, int ni0, int nj0, int nw, int nh, double mul) {
	Held hd(f);
	PackedFloat32Array out;
	out.resize(nw * nh);
	float *o = out.ptrw();
	for (int j = 0; j < nh; j++)
		for (int i = 0; i < nw; i++) {
			int a = (ni0 + i) * 2, b = (nj0 + j) * 2;
			if (hd.g.bn) {                     // where all four cells lie on the bend, the bend is the floor
				double y[4], at = 0.0;
				bool all = true;
				for (int k = 0; k < 4 && all; k++) {
					const int ci = a - 1 + (k & 1), cj = b - 1 + (k >> 1);
					all = bends(hd.g, ci, cj, y);
					if (k == 3) at = y[0];
				}
				if (all) {
					o[j * nw + i] = (float)(at * CELL * mul);
					continue;
				}
				if (road_corner(hd.g, a, b, at)) {      // on a road its smooth grade is the floor: a step of the bed stopped a horse
					o[j * nw + i] = (float)(at * CELL * mul);
					continue;
				}
			}
			o[j * nw + i] = (float)((double)(hd.g.H(a - 1, b - 1) + hd.g.H(a, b - 1) + hd.g.H(a - 1, b) + hd.g.H(a, b)) * (CELL * 0.25) * mul);
		}
	return out;
}

// VoxelTerrainField.bend_nodes: (N / BL + 5)^2 heights in units, node (a, b) at [(b + 2) * BN + a + 2]; NaN where fewer than BMIN of its
// cells are natural ground. After them (N / BL + 2)^2 flags, lattice cell (a, b) at [(b + 1) * BC + a + 1]: 1 where it is a crag.
static double node_hash(int64_t x, int64_t z) {       // VoxelTerrainField._node_hash: 0..1 by a node's place in the world
	int64_t h = (x * 374761393LL + z * 668265263LL) & 0xffffffffLL;
	h = ((h ^ (h >> 13)) * 1274126177LL) & 0xffffffffLL;
	h ^= h >> 16;
	return (double)(h & 65535) / 65535.0;
}

PackedFloat32Array RegionKernel::bend_nodes(const Dictionary &f) {
	Held hd(f);
	const int lo = -2 * BL - BW, hi = N + 2 * BL + BW, rows = hi - lo;
	std::vector<float> rs((size_t)rows * BN);
	std::vector<int32_t> rn((size_t)rows * BN), rk((size_t)rows * BN), pk((size_t)rows + 1);
	const int64_t wx = (int64_t)std::llround((double)f["x0"] / CELL), wz = (int64_t)std::llround((double)f["z0"] / CELL);
	std::vector<double> ps((size_t)rows + 1);
	std::vector<int32_t> pn((size_t)rows + 1);
	for (int j = 0; j < rows; j++) {
		for (int i = 0; i < rows; i++) {
			const int r = hd.g.R(lo + i, lo + j);
			const bool on = r != 0;      // a road's bed pulls the ground beside it to its own level
			ps[i + 1] = ps[i] + (on ? (double)hd.g.H(lo + i, lo + j) : 0.0);
			pn[i + 1] = pn[i] + (on ? 1 : 0);
			pk[i + 1] = pk[i] + (r == 3 ? 1 : (r == 1 ? -1000 : 0));
		}
		for (int a = 0; a < BN; a++) {
			const int c = (a - 2) * BL - lo;
			rs[(size_t)j * BN + a] = (float)(ps[c + BW] - ps[c - BW]);
			rn[(size_t)j * BN + a] = pn[c + BW] - pn[c - BW];
			rk[(size_t)j * BN + a] = pk[c + BW] - pk[c - BW];
		}
	}
	PackedFloat32Array out;
	out.resize(BN * BN + 2 * BC * BC);
	float *o = out.ptrw();
	for (int b = 0; b < BN; b++)
		for (int a = 0; a < BN; a++) {
			const int c = (b - 2) * BL - lo;
			double s = 0.0;
			int n = 0, rock = 0;
			for (int k = c - BW; k < c + BW; k++) { s += rs[(size_t)k * BN + a]; n += rn[(size_t)k * BN + a]; rock += rk[(size_t)k * BN + a]; }
			if (n < BMIN) { o[b * BN + a] = NAN; continue; }
			double h = s / (double)n;
			if (rock > 0) h += (node_hash(wx + (a - 2) * BL, wz + (b - 2) * BL) - 0.5) * 2.0 * ROCK_ROUGH * (double)rock / (double)n;
			o[b * BN + a] = (float)h;
		}
	hd.g.bn = o;
	constexpr int RW = BC + 2;
	std::vector<uint8_t> raw((size_t)RW * RW);
	for (int b = 0; b < RW; b++)
		for (int a = 0; a < RW; a++) raw[(size_t)b * RW + a] = (uint8_t)crag(hd.g, a - 2, b - 2);
	for (int b = 0; b < BC; b++)
		for (int a = 0; a < BC; a++) {
			const uint8_t *q = &raw[(size_t)(b + 1) * RW + a + 1];
			int near_n = 0;
			for (int d : { -RW - 1, -RW, -RW + 1, -1, 1, RW - 1, RW, RW + 1 }) near_n += q[d] == 1;
			const bool stands = q[0] == 2 || (q[0] == 1 && near_n >= CRAG_KIN);
			o[BN * BN + b * BC + a] = stands ? 1.0f : 0.0f;
			o[BN * BN + BC * BC + b * BC + a] = !stands && near_n >= 2 ? 1.0f : 0.0f;      // at a crag's rim (hang_at)
		}
	return out;
}

// VoxelTerrainField.cell_bends for every cell of the field, row by row: 1 where it lies on the bend.
PackedByteArray RegionKernel::bent_cells(const Dictionary &f) {
	Held hd(f);
	PackedByteArray out;
	out.resize((int64_t)N * N);
	uint8_t *o = out.ptrw();
	double y[4];
	for (int j = 0; j < N; j++)
		for (int i = 0; i < N; i++) o[(size_t)j * N + i] = hd.g.bn && bends(hd.g, i, j, y) ? 1 : 0;
	return out;
}

Array RegionKernel::mesh_tiles(const Dictionary &f, const Dictionary &tt, const PackedInt32Array &tiles) {
	Tables tb;
	tb.top = tt["top"]; tb.strata = tt["strata"]; tb.earth = tt["earth"]; tb.wet = tt["wet"]; tb.kind = tt["kind"]; tb.cls = tt["cls"];
	if (f.has("lip") && f["lip"].get_type() == Variant::PACKED_FLOAT64_ARRAY) tb.lip = f["lip"];
	Held hd(f);
	Buf buf;
	for (int i = 0; i < tiles.size(); i++) build_tile(buf, hd.g, hd.km[tiles[i]].ptr(), tb, tiles[i], f["x0"], f["z0"]);
	double lo = 1e9, hi = -1e9;
	for (const Vector3 &p : buf.v) { lo = MIN(lo, (double)p.y); hi = MAX(hi, (double)p.y); }
	Array a;
	a.resize(Mesh::ARRAY_MAX);
	a[Mesh::ARRAY_VERTEX] = packed<PackedVector3Array>(buf.v);
	a[Mesh::ARRAY_NORMAL] = packed<PackedVector3Array>(buf.n);
	a[Mesh::ARRAY_COLOR] = packed<PackedColorArray>(buf.c);
	a[Mesh::ARRAY_TEX_UV] = packed<PackedVector2Array>(buf.uv);
	a[Mesh::ARRAY_INDEX] = packed<PackedInt32Array>(buf.ix);
	Array out;
	out.push_back(a);
	out.push_back(lo);
	out.push_back(hi);
	return out;
}

PackedInt32Array RegionKernel::find_bumps(const Array &tiles_h, const PackedInt32Array &ids, int apron) {
	std::vector<PackedInt32Array> keep;
	const int32_t *hp[TILES * TILES];
	keep.reserve(TILES * TILES);
	for (int t = 0; t < TILES * TILES; t++) {
		keep.push_back(tiles_h[t]);
		hp[t] = keep.back().ptr();
	}
	auto H = [&](int ci, int cj) { return hp[(cj >> 8) * TILES + (ci >> 8)][(cj & 255) * T + (ci & 255)]; };
	std::vector<int32_t> out;
	for (int k = 0; k < (int)ids.size(); k++) {
		const int t = ids[k], ti = t % TILES, tj = t / TILES;
		for (int j = 0; j < T; j++) {
			const int cj = tj * T + j;
			if (cj < apron || cj >= N - apron || cj == 0 || cj == N - 1) continue;
			for (int i = 0; i < T; i++) {
				const int ci = ti * T + i;
				if (ci < apron || ci >= N - apron || ci == 0 || ci == N - 1) continue;
				const int h = H(ci, cj), a = H(ci - 1, cj), b = H(ci + 1, cj), d = H(ci, cj - 1), e = H(ci, cj + 1);
				if (h > a && h > b && h > d && h > e) {
					out.push_back(ci); out.push_back(cj); out.push_back(MAX(MAX(a, b), MAX(d, e)));
				} else if (h < a && h < b && h < d && h < e) {
					out.push_back(ci); out.push_back(cj); out.push_back(MIN(MIN(a, b), MIN(d, e)));
				}
			}
		}
	}
	return packed<PackedInt32Array>(out);
}

// --------------------------------------------------------------------------------------------------- design grids

void RegionKernel::design_begin(const Ref<RegionDesignKernel> &design, int p_dg, double p_dx0, double p_dz0, int i0, int i1, int j0, int j1, double step) {
	job_design = design;
	job_dg = p_dg;
	job_x0 = p_dx0;
	job_z0 = p_dz0;
	job_step = step;
	job_i0 = CLAMP(i0, 0, p_dg);
	job_i1 = CLAMP(i1, 0, p_dg);
	job_j0 = CLAMP(j0, 0, p_dg);
	job_j1 = CLAMP(j1, 0, p_dg);
	const size_t total = (size_t)p_dg * p_dg;
	for (auto &a : job_f) a.assign(total, 0.0f);
	job_kind.assign(total, 0);
	job_dir.assign(total, 0);
}

// RegionPageField._design_row for rows ja..jb-1.
void RegionKernel::design_rows(int ja, int jb) {
	if (job_design.is_null()) return;
	const RegionDesignKernel &D = **job_design;
	ja = MAX(ja, job_j0);
	jb = MIN(jb, job_j1);
	RegionDesignKernel::Out o = {};
	for (int j = ja; j < jb; j++) {
		const double z = (double)j * job_step + job_z0;
		const size_t base = (size_t)j * job_dg;
		for (int i = job_i0; i < job_i1; i++) {
			const double x = (double)i * job_step + job_x0;
			const size_t k = base + i;
			job_f[0][k] = (float)D.node(x, z, o);
			job_f[1][k] = (float)o.road;
			job_f[2][k] = (float)o.bed;
			job_f[3][k] = (float)(o.edge < 60.0 ? o.edge : 60.0);
			job_f[5][k] = (float)o.rhw;
			job_f[6][k] = (float)o.forest;
			job_f[7][k] = (float)o.water;
			job_f[8][k] = (float)o.dry;
			job_f[9][k] = (float)o.rock;
			job_f[10][k] = (float)o.moss;
			job_kind[k] = (uint8_t)(int)o.kind;
			job_dir[k] = (uint8_t)(int)o.dir;
		}
	}
}

Array RegionKernel::design_end() {
	const int g = job_dg;
	// Slope over a 4-node baseline inside the filled window, from the stored (32-bit) heights.
	const std::vector<float> &H = job_f[0];
	for (int j = job_j0; j < job_j1; j++) {
		int ja = MAX(job_j0, j - 2), jb = MIN(job_j1 - 1, j + 2);
		for (int i = job_i0; i < job_i1; i++) {
			int ia = MAX(job_i0, i - 2), ib = MIN(job_i1 - 1, i + 2);
			double gx = ((double)H[(size_t)j * g + ib] - (double)H[(size_t)j * g + ia]) / (double)(ib - ia);
			double gz = ((double)H[(size_t)jb * g + i] - (double)H[(size_t)ja * g + i]) / (double)(jb - ja);
			job_f[4][(size_t)j * g + i] = (float)std::sqrt(gx * gx + gz * gz);
		}
	}
	PackedFloat32Array *dst[11] = { &h, &road, &bed, &river, &slope, &hw, &forest, &water, &dry, &rock, &moss };
	Array out;
	for (int q = 0; q < 11; q++) {
		PackedFloat32Array a;
		a.resize((int64_t)job_f[q].size());
		if (!job_f[q].empty()) std::memcpy(a.ptrw(), job_f[q].data(), sizeof(float) * job_f[q].size());
		*dst[q] = a;
		out.push_back(a);
		std::vector<float>().swap(job_f[q]);
	}
	PackedByteArray kd, dr;
	kd.resize((int64_t)job_kind.size());
	dr.resize((int64_t)job_dir.size());
	if (!job_kind.empty()) {
		std::memcpy(kd.ptrw(), job_kind.data(), job_kind.size());
		std::memcpy(dr.ptrw(), job_dir.data(), job_dir.size());
	}
	kind = kd;
	dir = dr;
	out.push_back(kd);
	out.push_back(dr);
	std::vector<uint8_t>().swap(job_kind);
	std::vector<uint8_t>().swap(job_dir);
	dg = g;
	job_design.unref();
	return out;
}

void RegionKernel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("design_begin", "design", "dg", "dx0", "dz0", "i0", "i1", "j0", "j1", "step"), &RegionKernel::design_begin, DEFVAL(1.0));
	ClassDB::bind_method(D_METHOD("design_rows", "ja", "jb"), &RegionKernel::design_rows);
	ClassDB::bind_method(D_METHOD("design_end"), &RegionKernel::design_end);
	ClassDB::bind_static_method("RegionKernel", D_METHOD("abi"), &RegionKernel::abi);
	ClassDB::bind_static_method("RegionKernel", D_METHOD("bend_nodes", "field"), &RegionKernel::bend_nodes);
	ClassDB::bind_static_method("RegionKernel", D_METHOD("bent_cells", "field"), &RegionKernel::bent_cells);
	ClassDB::bind_static_method("RegionKernel", D_METHOD("find_bumps", "tiles_h", "ids", "apron"), &RegionKernel::find_bumps);
	ClassDB::bind_method(D_METHOD("setup", "params"), &RegionKernel::setup);
	ClassDB::bind_method(D_METHOD("cells", "ci0", "cj0", "nw", "nh"), &RegionKernel::cells);
	ClassDB::bind_method(D_METHOD("cells_padded", "ci0", "cj0", "nw", "nh", "pads"), &RegionKernel::cells_padded);
	ClassDB::bind_static_method("RegionKernel", D_METHOD("mesh_tiles", "field", "tables", "tiles"), &RegionKernel::mesh_tiles);
	ClassDB::bind_static_method("RegionKernel", D_METHOD("node_heights", "field", "ni0", "nj0", "nw", "nh", "mul"), &RegionKernel::node_heights);
	ClassDB::bind_static_method("RegionKernel", D_METHOD("vnoise", "x", "z", "s"), &RegionKernel::vnoise);
}
