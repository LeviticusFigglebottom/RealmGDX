#include "region_design_kernel.h"

#include <godot_cpp/core/class_db.hpp>

#include <cmath>

using namespace godot;

namespace {

inline int64_t wrap(uint64_t v) { return (int64_t)v; }
inline double h01(int64_t n) {
	n = wrap((uint64_t)(n ^ (n >> 13)) * 1274126177ull);
	n = n ^ (n >> 16);
	return (double)(n & 0x7FFFFFFF) / 2147483647.0;
}
inline double lerp(double a, double b, double t) { return a + (b - a) * t; }
inline double clampd(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
inline double maxd(double a, double b) { return a > b ? a : b; }
inline double ss(double e0, double e1, double x) {
	double t = clampd((x - e0) / (e1 - e0), 0.0, 1.0);
	return t * t * (3.0 - 2.0 * t);
}
// ValleyLandscapeBuilder._vnoise.
inline double vnoise(double x, double z, int64_t s) {
	int64_t ix = (int64_t)std::floor(x), iz = (int64_t)std::floor(z);
	double fx = x - (double)ix, fz = z - (double)iz;
	double ux = fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0);
	double uz = fz * fz * fz * (fz * (fz * 6.0 - 15.0) + 10.0);
	uint64_t hx0 = (uint64_t)ix * 374761393ull, hx1 = (uint64_t)(ix + 1) * 374761393ull;
	uint64_t hz0 = (uint64_t)iz * 668265263ull + (uint64_t)s * 1442695041ull, hz1 = (uint64_t)(iz + 1) * 668265263ull + (uint64_t)s * 1442695041ull;
	double a = h01(wrap(hx0 + hz0)), b = h01(wrap(hx1 + hz0)), c = h01(wrap(hx0 + hz1)), d = h01(wrap(hx1 + hz1));
	return lerp(lerp(a, b, ux), lerp(c, d, ux), uz);
}

// ValleyLandscapeBuilder._hash2.
inline double hash2(int64_t ix, int64_t iz, int64_t s) {
	return h01(wrap((uint64_t)ix * 374761393ull + (uint64_t)iz * 668265263ull + (uint64_t)s * 1442695041ull));
}

constexpr double HALF_B = 256.0, BK_M = 32.0, RIVER_REACH_M = 40.0, BANK_M = 3.0, NO_WATER = -1000.0, CORNER_M = 260.0, BLEND_MAX_M = 160.0, COVER_NEAR_M = 36.0, COVER_FAR_M = 150.0, SCARP_M = 18.0, SCARP_W_M = 46.0,
		WALL_M = 72.0, CRAG_ALONG0 = 90.0, CRAG_ALONG1 = 220.0, CRAG_M = 55.0, BENCH_M = 27.0;
constexpr double POOL_LEAST_M = 2.0, POOL_BANK = 0.6, POOL_SEA_M = 110.0;
constexpr int NC = 9, NL = 14, NP = NC + NL * 2, LAKE_N = 5;
// RegionDesign's LF_* and K_*.
enum { LF_MESA, LF_CANYON, LF_DUNE, LF_CRAG, LF_TOR, LF_HOLLOW, LF_HUMMOCK, LF_POOL, LF_CONE, LF_LAVA, LF_TERRACE, LF_CLIFF, LF_BENCH, LF_MIRE };
enum { K_WIND_X, K_WIND_Z, K_ROAD0, K_ROAD1, K_RIV0, K_RIV1, K_POOL_DEPTH, K_POOL_RIM, K_POOL_CELL, K_CONE_CHANCE,
	K_CRATER, K_CRATER_DEPTH, K_MESA_CAP, K_MESA_BUTTE, K_DUNE_SLIP, K_CANYON_FLOOR, K_TOR, K_LF_ON, K_POOL_MAX,
	K_MIRE_CELL, K_MIRE_DEPTH, K_MIRE_ISLE, K_MIRE_MAX, K_CANYON_WALL, K_MESA_LEDGE, K_RISE0, K_RISE1, K_RISE_KEEP, K_N };

// GreatWater's enums (great_water.gd).
enum { G_LEVEL, G_X0, G_Z0, G_CELL, G_NX, G_NZ, G_HOT, G_SEED, G_N };
enum { T_EDGE, T_BEACH, T_CLIFF, T_MARSH, T_FJORD, T_HIGH, T_LAND, T_N };
constexpr double GW_HOLD_M = 456.0, GW_NEAR_M = 420.0, GW_FAR_M = 1.0e6;
inline double mind(double a, double b) { return a < b ? a : b; }

} // namespace

void RegionDesignKernel::setup(const Dictionary &p) {
	seed = p["seed"];
	broken = (bool)p.get("broken", true);
	lean = (double)p.get("pool_lean", 0.0);
	half = p["half"]; skirt = p["skirt"]; depth = p["depth"];
	el = p["el"]; en = p["en"]; ecell = p["ecell"]; eorg = p["eorg"];
	bio = p["bio"]; bn = p["bn"]; bcell = p["bcell"]; borg = p["borg"]; bk = p["bk"]; bparam = p["bparam"];
	bel_h = p["bel_h"];
	rx = p["rx"]; rz = p["rz"]; rw = p["rw"]; rs = p["rs"];
	s_mid = p["s_mid"]; s_in = p["s_in"]; s_out = p["s_out"]; up_base = p["up_base"]; dn_base = p["dn_base"];
	rb_start = p["rb_start"]; rb_items = p["rb_items"];
	sax = p["sax"]; saz = p["saz"]; sbx = p["sbx"]; sbz = p["sbz"]; shw = p["shw"]; sha = p["sha"]; shb = p["shb"]; skind = p["skind"];
	sb_start = p["sb_start"]; sb_items = p["sb_items"];
	bk0 = p["bk0"]; bkn = p["bkn"];
	pads = p["pads"]; gaps = p["gaps"];
	lfk = p["lfk"]; lf_has = p["lf_has"]; lakes = p["lakes"]; falls_s = p["falls_s"];
	if (lfk.size() < K_N) {
		lfk.resize(K_N);
		lfk.fill(0.0);
	}
	gtab = p["gtab"]; gnt = p["gnt"]; gstep = p["gstep"];
	foot = p["foot"]; fn = p["fn"]; forg = p["forg"]; fcell = p["fcell"]; foot_max = p["foot_max"];
	floor_ = p["floor"];
	gw = p.get("gw", PackedFloat32Array());
	gwt = p.get("gwt", PackedFloat32Array());
	if (gw.size() < G_N || gwt.size() < 4 * T_N) gw = PackedFloat32Array();
}

// GreatWater.edge: metres to the shoreline, negative on the water.
double RegionDesignKernel::gw_edge(double x, double z, double form[7]) const {
	const float *g = gw.ptr(), *tab = gwt.ptr();
	double px = (x - (double)g[G_X0]) / (double)g[G_CELL], pz = (z - (double)g[G_Z0]) / (double)g[G_CELL];
	double qx = clampd(px, 0.0, (double)g[G_NX] - 1.001), qz = clampd(pz, 0.0, (double)g[G_NZ] - 1.001);
	int i = (int)std::floor(qx), j = (int)std::floor(qz);
	double fx = qx - (double)i, fz = qz - (double)j;
	int nx = (int)g[G_NX];
	int a = (j * nx + i) * T_N, b = a + nx * T_N;
	for (int q = 0; q < T_N; q++) {
		double lo = (double)tab[a + q] + ((double)tab[a + T_N + q] - (double)tab[a + q]) * fx;
		double hi = (double)tab[b + q] + ((double)tab[b + T_N + q] - (double)tab[b + q]) * fx;
		form[q] = lo + (hi - lo) * fz;
	}
	double e = form[T_EDGE];
	double past = maxd(std::fabs(px - qx), std::fabs(pz - qz)) * (double)g[G_CELL];
	if (past > 1.0) {
		if (e >= GW_HOLD_M - 60.0) e += past;
		else if (e <= -(GW_HOLD_M - 60.0)) e -= past;
	}
	return e;
}

// GreatWater.shape: the ground near the water, form by form.
double RegionDesignKernel::gw_shape(const double form[7], double h, double e, double n1, double n2, double riv) const {
	const double lv = (double)gw.ptr()[G_LEVEL];
	if (e >= GW_NEAR_M) return h;
	if (e <= 0.0) {
		double s = -e;
		double bar = ss(24.0, 38.0, s) * (1.0 - ss(46.0, 62.0, s)) * ss(0.45, 0.75, n1);
		double d_beach = (s < 8.0 ? 0.15 * s : 1.2 + mind((s - 8.0) * 0.115, 6.3)) - 2.2 * bar;
		double d_cliff = mind(2.2 + s * 0.45, 8.0);
		double d_marsh = mind(0.25 + s * 0.022 + maxd(s - 28.0, 0.0) * 0.10, 6.0);
		double d_fjord = mind(2.0 + s * 0.9, 14.0);
		double d = d_beach * form[T_BEACH] + d_cliff * form[T_CLIFF] + d_marsh * form[T_MARSH] + d_fjord * form[T_FJORD] - (n2 - 0.5) * 0.4;
		d += (9.0 + 3.0 * (n1 - 0.5) - d) * ss(90.0, 230.0, s);
		d += (mind(d, 0.1 + 0.28 * s) - d) * ss(0.3, 0.65, form[T_LAND]);
		double bed = lv - maxd(d, 0.12);
		return riv > 0.0 || h > bed ? bed : h;
	}
	double hs = 0.0;
	if (form[T_BEACH] > 0.0) {
		double cap = e < 16.0 ? lv + 0.2 + 0.05 * e : lv + 1.0 + maxd(e - 44.0, 0.0) * 0.17;
		double b = mind(h, cap);
		double low = lv + 0.2 + 0.05 * mind(e, 16.0);
		b = maxd(b, low);
		double ridge = ss(13.0, 24.0, e) * (1.0 - ss(27.0, 42.0, e)) + 0.45 * ss(40.0, 52.0, e) * (1.0 - ss(54.0, 70.0, e));
		b += ridge * (1.3 + 1.9 * n2) * ss(0.34, 0.52, n1);
		hs += b * form[T_BEACH];
	}
	double brow = lv;
	if (form[T_CLIFF] > 0.0) {
		double top = form[T_HIGH] * (0.75 + 0.5 * n1);
		double slot = (1.0 - ss(0.05, 0.2, std::fabs(n2 - 0.5))) * ss(0.38, 0.5, n1);
		double foot_ = 1.0 + 3.0 * n2 + 5.0 * slot;
		double up = maxd(h, lv + top * (1.0 - ss(30.0, 210.0, e)));
		up = mind(up, lv + top + 5.0 + maxd(e - 6.0, 0.0) * 0.4);
		brow = up;
		double ledge = lv + 0.35 + 0.5 * n2;
		double shelf = ss(0.36, 0.52, n1);
		double rise = maxd(up - ledge, 0.0);
		double p = ss(foot_, foot_ + 2.5 + shelf * rise * 0.6, e);
		double c = rise * p;
		double ck = std::floor(c / 4.5);
		c += ((ck + ss(0.45, 0.95, c / 4.5 - ck)) * 4.5 - c) * shelf * (1.0 - ss(0.85, 1.0, p));
		hs += (ledge + c) * form[T_CLIFF];
	}
	if (form[T_MARSH] > 0.0) {
		double m = mind(h, lv + 0.3 + e * 0.006 + maxd(e - 90.0, 0.0) * 0.13 + 0.35 * (n2 - 0.4));
		m = maxd(m, lv + 0.12);
		double creek = 1.0 - ss(0.018, 0.05, std::fabs(n1 - 0.5));
		m -= creek * (1.0 - ss(60.0, 95.0, e)) * (m - lv + 0.55);
		hs += m * form[T_MARSH];
	}
	if (form[T_FJORD] > 0.0) {
		double tall = form[T_HIGH] * (0.8 + 0.4 * n1);
		double side = lv + 0.4 + tall * ss(0.0, 64.0, e) + 3.4 * ss(0.47, 0.62, n1) * ss(0.5, 2.0 + 5.0 * n2, e);
		double fan = (1.0 - ss(0.26, 0.36, n1)) * (1.0 - ss(26.0, 46.0, e));
		side += (lv + 0.3 + 0.52 * e - side) * fan;
		double y = maxd(h, lv + (side - lv) * (1.0 - ss(110.0, 300.0, e)));
		y = mind(y, side + maxd(e - 40.0, 0.0) * 0.5);
		hs += y * form[T_FJORD];
	}
	double ramp = lv + 0.1 + 0.55 * e;
	double fill = hs + (maxd(hs, mind(ramp, brow)) - hs) * ss(0.3, 0.6, form[T_CLIFF]);
	double cut = mind(fill, ramp);
	cut += (mind(ramp, lv + 0.4 + form[T_HIGH] * ss(0.0, 64.0, e)) - cut) * ss(0.3, 0.6, form[T_FJORD]);
	hs += (cut - hs) * ss(0.3, 0.65, form[T_LAND]);
	double out = h + (hs - h) * riv;
	return out + (h - out) * ss(GW_NEAR_M - 120.0, GW_NEAR_M, e);
}

double RegionDesignKernel::great_edge(double x, double z) const {
	if (gw.size() == 0) return GW_FAR_M;
	double form[7];
	return gw_edge(x, z, form);
}

double RegionDesignKernel::fb(double x, double z, int octaves, int64_t s_off) const {
	double val = 0.0, amp = 0.5, freq = 1.0, norm = 0.0;
	int64_t s = seed * 31 + s_off;
	for (int i = 0; i < octaves; i++) {
		val += vnoise(x * freq, z * freq, s + (int64_t)i * 1013) * amp;
		norm += amp;
		amp *= 0.5;
		freq *= 2.07;
	}
	return val / norm;
}

double RegionDesignKernel::elev(double x, double z) const {
	return lattice(el.ptr(), en, eorg, ecell, x, z);
}

// RegionDesign._lattice: a square lattice through the quadratic B-spline, clamped at its edges.
double RegionDesignKernel::lattice(const float *E, int n, double org, double cell, double x, double z) const {
	double gx = clampd((x - org) / cell, 0.0, (double)(n - 1));
	double gz = clampd((z - org) / cell, 0.0, (double)(n - 1));
	int i = (int)std::floor(gx + 0.5), j = (int)std::floor(gz + 0.5);
	double fx = gx - (double)i, fz = gz - (double)j;
	int i0 = i - 1 > 0 ? i - 1 : 0, i2 = i + 1 < n - 1 ? i + 1 : n - 1;
	int j0 = j - 1 > 0 ? j - 1 : 0, j2 = j + 1 < n - 1 ? j + 1 : n - 1;
	double wx0 = 0.5 * (0.5 - fx) * (0.5 - fx), wx1 = 0.75 - fx * fx, wx2 = 0.5 * (0.5 + fx) * (0.5 + fx);
	double wz0 = 0.5 * (0.5 - fz) * (0.5 - fz), wz1 = 0.75 - fz * fz, wz2 = 0.5 * (0.5 + fz) * (0.5 + fz);
	double r0 = (double)E[j0 * n + i0] * wx0 + (double)E[j0 * n + i] * wx1 + (double)E[j0 * n + i2] * wx2;
	double r1 = (double)E[j * n + i0] * wx0 + (double)E[j * n + i] * wx1 + (double)E[j * n + i2] * wx2;
	double r2 = (double)E[j2 * n + i0] * wx0 + (double)E[j2 * n + i] * wx1 + (double)E[j2 * n + i2] * wx2;
	return r0 * wz0 + r1 * wz1 + r2 * wz2;
}

double RegionDesignKernel::bel_height(double x, double z) const {
	const float *B = bel_h.ptr();
	double gx = clampd(x + HALF_B, 0.0, 512.0), gz = clampd(z + HALF_B, 0.0, 512.0);
	int i = (int)std::floor(gx), j = (int)std::floor(gz);
	double fx = gx - (double)i, fz = gz - (double)j;
	int i1 = i + 1 < 512 ? i + 1 : 512, j1 = j + 1 < 512 ? j + 1 : 512;
	double a = (double)B[j * 513 + i], b = (double)B[j * 513 + i1], c = (double)B[j1 * 513 + i], d = (double)B[j1 * 513 + i1];
	double top = a + (b - a) * fx;
	double bot = c + (d - c) * fx;
	return top + (bot - top) * fz;
}

double RegionDesignKernel::level_f(double s) const {
	double lv = level(s);
	const double *FS = falls_s.ptr();
	for (int k = 0; k + 2 <= (int)falls_s.size(); k += 2) {
		if (s < FS[k]) {
			double cap = level(FS[k]) - FS[k + 1];
			if (lv > cap) lv = cap;
		}
	}
	return lv;
}

double RegionDesignKernel::level(double s) const {
	if (s >= s_mid) return up_base + 0.25 * std::floor((s - s_in) * 4.0 + 0.5);
	return dn_base + 0.25 * std::floor((s - s_out) * 4.0 + 0.5);
}

int RegionDesignKernel::bucket(double v) const {
	int64_t b = (int64_t)std::floor((v - bk0) / BK_M);
	return (int)(b < 0 ? 0 : (b > bkn - 1 ? bkn - 1 : b));
}

void RegionDesignKernel::river(double x, double z, Out &o) const {
	const int key = bucket(z) * bkn + bucket(x);
	const int32_t *st = rb_start.ptr(), *it = rb_items.ptr();
	const double *RX = rx.ptr(), *RZ = rz.ptr(), *RW = rw.ptr(), *RS = rs.ptr();
	double best = 999.0, bw = 9.0, bs = 0.0;
	for (int q = st[key]; q < st[key + 1]; q++) {
		int i = it[q];
		double ax = RX[i], az = RZ[i];
		double abx = RX[i + 1] - ax, abz = RZ[i + 1] - az;
		double t = clampd(((x - ax) * abx + (z - az) * abz) / maxd(abx * abx + abz * abz, 0.000001), 0.0, 1.0);
		double dx = x - (ax + abx * t), dz = z - (az + abz * t);
		double w = RW[i] + (RW[i + 1] - RW[i]) * t;
		double edge = std::sqrt(dx * dx + dz * dz) - w;
		if (edge < best) {
			best = edge;
			bw = w;
			bs = RS[i] + (RS[i + 1] - RS[i]) * t;
		}
	}
	o.edge = best;
	o.hw = bw;
	o.s = bs;
}

void RegionDesignKernel::road(double x, double z, Out &o) const {
	const int key = bucket(z) * bkn + bucket(x);
	const int32_t *st = sb_start.ptr(), *it = sb_items.ptr();
	const double *AX = sax.ptr(), *AZ = saz.ptr(), *BX = sbx.ptr(), *BZ = sbz.ptr(), *HW = shw.ptr(), *HA = sha.ptr(), *HB = shb.ptr();
	const uint8_t *KD = skind.ptr();
	double best = 99.0, bed = 0.0, kind = 0.0, hw = 3.0, along_z = 0.0;
	for (int q = st[key]; q < st[key + 1]; q++) {
		int i = it[q];
		double ax = AX[i], az = AZ[i];
		double abx = BX[i] - ax, abz = BZ[i] - az;
		double t = clampd(((x - ax) * abx + (z - az) * abz) / maxd(abx * abx + abz * abz, 0.000001), 0.0, 1.0);
		double dx = x - (ax + abx * t), dz = z - (az + abz * t);
		double edge = std::sqrt(dx * dx + dz * dz) - HW[i];
		if (edge < best) {
			best = edge;
			bed = HA[i] + (HB[i] - HA[i]) * t;
			kind = (double)KD[i];
			hw = HW[i];
			along_z = std::fabs(abz) > std::fabs(abx) ? 1.0 : 0.0;
		}
	}
	o.road = best;
	o.bed = bed;
	o.kind = kind;
	o.rhw = hw;
	o.dir = along_z;
}

void RegionDesignKernel::country(double x, double z, Out &o) const {
	double amp = 36.0 + maxd(maxd(std::fabs(x), std::fabs(z)) - half, 0.0) * 0.9;
	double wx = x + (vnoise(x * 0.017 + 13.0, z * 0.017 - 31.0, seed + 641) - 0.5) * amp;
	double wz = z + (vnoise(x * 0.017 - 57.0, z * 0.017 + 19.0, seed + 643) - 0.5) * amp;
	const int n = bn, k = bk;
	const uint8_t *B = bio.ptr();
	const double *P = bparam.ptr();
	double gx = clampd((wx - borg) / bcell, 0.0, (double)(n - 1));
	double gz = clampd((wz - borg) / bcell, 0.0, (double)(n - 1));
	int i0 = (int)std::floor(gx), j0 = (int)std::floor(gz);
	if (i0 > n - 2) i0 = n - 2;
	if (j0 > n - 2) j0 = n - 2;
	double fx = gx - (double)i0, fz = gz - (double)j0;
	double w00 = (1.0 - fx) * (1.0 - fz), w10 = fx * (1.0 - fz), w01 = (1.0 - fx) * fz, w11 = fx * fz;
	int o00 = (j0 * n + i0) * k, o10 = o00 + k, o01 = ((j0 + 1) * n + i0) * k, o11 = o01 + k;
	double acc[NC] = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 };
	double lf = 0.0, pa = 0.0, ps = 0.0, ta = 0.0, ts = 0.0, ba = 0.0, bs = 0.0, ma = 0.0, ms = 0.0, ca = 0.0;
	const uint8_t *LH = lf_has.ptr();
	const int nh = (int)lf_has.size();
	for (int b = 0; b < k; b++) {
		double w = ((double)B[o00 + b] * w00 + (double)B[o10 + b] * w10 + (double)B[o01 + b] * w01 + (double)B[o11 + b] * w11) / 255.0;
		int pb = b * NP;
		for (int q = 0; q < NC; q++) acc[q] += w * P[pb + q];
		if (w > 0.0 && b < nh && LH[b] != 0) {
			for (int q = 0; q < NL; q++) {
				double a = P[pb + NC + q * 2];
				if (a > 0.0) {
					double sc = P[pb + NC + q * 2 + 1];
					if (q == LF_POOL) {
						pa += w * a;
						ps += w * a * sc;
					} else if (q == LF_TERRACE) {
						ta += w * a;
						ts += w * a * sc;
					} else if (q == LF_BENCH) {
						ba += w * a;
						bs += w * a * sc;
					} else if (q == LF_MIRE) {
						ma += w * a;
						ms += w * a * sc;
					} else {
						double shp = lf_shape(q, x, z, a, sc);
						lf += w * shp;
						if (q == LF_MESA) ca += w * ss(0.3, 0.6, shp / a);
					}
				}
			}
		}
	}
	o.lf = lf;
	o.pa = pa;
	o.ps = ps;
	o.ta = ta;
	o.ts = ts;
	o.ba = ba;
	o.bs = bs;
	o.ma = ma;
	o.ms = ms;
	o.ca = ca;
	o.forest = acc[0];
	o.oak = acc[1];
	o.birch = acc[2];
	o.pine = acc[3];
	o.spruce = acc[4];
	o.rock = acc[5];
	o.dry = acc[6];
	o.moss = acc[7];
	o.rough = acc[8];
}

double RegionDesignKernel::rise(double x, double z) const {
	double ux = std::fabs(x) - (half - CORNER_M), uz = std::fabs(z) - (half - CORNER_M);
	double qx = maxd(ux, 0.0), qz = maxd(uz, 0.0);
	double mu = maxd(ux, uz);
	double out = std::sqrt(qx * qx + qz * qz) + (mu < 0.0 ? mu : 0.0) - CORNER_M;
	if (out <= -(foot_max + 100.0)) return 0.0;
	double ft = lattice(foot.ptr(), fn, forg, fcell, x, z);
	if (out + ft <= -100.0) return 0.0;
	double wander = (fb(x * 0.0061 + 9.3, z * 0.0061 - 4.1, 2, 331) - 0.5) * 140.0;
	double o2 = out + 30.0 + wander + ft;
	if (o2 <= 0.0 && out <= SCARP_M - 10.0) return 0.0;
	double gap = 0.0, open = 0.0, crag = 0.0;
	const double *G = gaps.ptr();
	const double *T = gtab.ptr();
	int gi = 0;
	for (int g = 0; g < (int)gaps.size(); g += 7) {
		int tb = gi * gnt;
		gi++;
		double rx_ = x - G[g], rz_ = z - G[g + 1];
		double along = rx_ * G[g + 2] + rz_ * G[g + 3];
		if (along <= -140.0) continue;
		double u = clampd(along / gstep, 0.0, (double)(gnt - 1));
		int i = (int)std::floor(u);
		double f = u - (double)i;
		int b0 = (tb + i) * 4;
		int b1 = (tb + (i + 1 < gnt - 1 ? i + 1 : gnt - 1)) * 4;
		double off = T[b0] + (T[b1] - T[b0]) * f;
		double inner = T[b0 + 1] + (T[b1 + 1] - T[b0 + 1]) * f;
		double outer = T[b0 + 2] + (T[b1 + 2] - T[b0 + 2]) * f;
		double strength = T[b0 + 3] + (T[b1 + 3] - T[b0 + 3]) * f;
		double lat = std::fabs(rx_ * G[g + 3] - rz_ * G[g + 2] - off);
		double amp = (outer - inner) * 0.5;
		if (amp > CRAG_M) amp = CRAG_M;
		double rough = broken ? ss(CRAG_ALONG0, CRAG_ALONG1, along) * ss(WALL_M, WALL_M + 80.0, out) : 0.0;
		if (rough > 0.0 && lat > inner && lat < outer + amp * 1.3) {
			// One smooth sheet with a ruled upper edge, a kilometre long, is no mountain's side.
			lat += (fb(x * 0.0115 + 3.3, z * 0.0115 - 7.1, 3, 397) - 0.5) * 2.6 * amp * rough * ss(inner, inner + (outer - inner) * 0.3, lat);
		}
		double wide = (1.0 - ss(inner, outer, lat)) * ss(-140.0, -60.0, along);
		double v = wide * strength;
		if (v > gap) {
			gap = v;
			crag = rough;
		}
		if (G[g + 6] > 0.0 && wide > open) open = wide;
	}
	double n1 = fb(x * 0.0045, z * 0.0045, 3, 73);
	double spur = fb(x * 0.0064 - 2.7, z * 0.0064 + 6.9, 2, 347);
	double first = ss(0.0, 96.0, o2) * (38.0 + n1 * 32.0 + (spur - 0.5) * 26.0);
	double bay = fb(x * 0.0019 - 8.1, z * 0.0019 + 2.6, 2, 367);
	double back = 150.0 * ss(0.3, 0.7, bay), mid = ft * 0.6;
	first += ss(0.0, 96.0, o2 - ft + (back < mid ? back : mid)) * (28.0 + 26.0 * spur) * ss(20.0, 120.0, ft);
	double r1 = 1.0 - std::fabs(fb(x * 0.0022 + 3.7, z * 0.0022 - 1.9, 4, 97) * 2.0 - 1.0);
	double r2 = 1.0 - std::fabs(fb(x * 0.0052 - 5.1, z * 0.0052 + 8.3, 3, 131) * 2.0 - 1.0);
	double ridged = r1 * std::sqrt(r1) * 150.0 + r2 * std::sqrt(r2) * 40.0;
	double crest = fb(x * 0.0009 + 5.3, z * 0.0009 - 7.7, 2, 359);
	double alpine = ss(110.0, 720.0, o2 - 260.0 * ss(0.52, 0.8, bay)) * (58.0 + ridged) * (0.45 + 1.25 * ss(0.3, 0.72, crest));
	double sc0 = SCARP_M + wander * 0.1;
	double scarp = ss(sc0, sc0 + SCARP_W_M, out) * (22.0 + n1 * 6.0) * (1.0 - open);
	double up = (first + alpine) * (1.0 - gap);
	double side = crag * ss(0.02, 0.18, gap) * (1.0 - ss(0.82, 0.98, gap));
	if (side > 0.0) {
		double bn = (up + (vnoise(x * 0.0061 + 2.9, z * 0.0061 - 3.7, seed + 409) - 0.5) * 34.0) / BENCH_M;
		double bf = bn - std::floor(bn);
		up += (ss(0.30, 0.95, bf) - bf) * BENCH_M * 0.75 * side;
		if (up < 0.0) up = 0.0;
	}
	return up + scarp;
}

double RegionDesignKernel::lf_shape(int q, double x, double z, double a, double sc) const {
	const double *K = lfk.ptr();
	double f = 1.0 / sc;
	switch (q) {
		case LF_MESA: {
			double n = fb(x * f + 17.3, z * f - 8.1, 3, 401);
			double cap = K[K_MESA_CAP], butte = K[K_MESA_BUTTE];
			return a * (ss(cap - 0.09, cap - 0.01, n) * 0.12 + ss(cap - 0.01, cap + 0.015, n) * 0.53 + ss(butte, butte + 0.02, n) * 0.35);
		}
		case LF_CANYON: {
			double r = std::fabs(fb(x * f - 3.3, z * f + 5.9, 3, 419) * 2.0 - 1.0);
			double fl = K[K_CANYON_FLOOR];
			double deep = ss(0.25, 0.6, vnoise(x * f * 0.5 + 2.1, z * f * 0.5 - 7.7, seed + 421));
			return -a * (1.0 - ss(fl, fl + K[K_CANYON_WALL], r)) * deep;
		}
		case LF_DUNE: {
			double u = (x * K[K_WIND_X] + z * K[K_WIND_Z]) * f + (fb(x * 0.0041 + 3.0, z * 0.0041 - 6.0, 2, 433) - 0.5) * 3.0;
			double fr = u - std::floor(u);
			double sl = K[K_DUNE_SLIP];
			double p = 0.0;
			if (fr < sl) p = ss(0.0, sl, fr);
			else p = 1.0 - ss(sl, 1.0, fr);
			double m = 0.35 + 0.65 * vnoise(x * 0.013 - 4.4, z * 0.013 + 1.7, seed + 437);
			return a * m * p;
		}
		case LF_CRAG: {
			double r1 = 1.0 - std::fabs(fb(x * f + 5.5, z * f - 2.2, 4, 443) * 2.0 - 1.0);
			double r2 = 1.0 - std::fabs(fb(x * f * 2.3 - 1.1, z * f * 2.3 + 4.4, 3, 449) * 2.0 - 1.0);
			return a * (r1 * r1 * r1 * 0.8 + r2 * r2 * r2 * r1 * 0.35);
		}
		case LF_TOR: {
			double n = vnoise(x * f + 9.9, z * f - 3.1, seed + 451);
			double th = K[K_TOR];
			double n2 = vnoise(x * f * 3.1 - 2.0, z * f * 3.1 + 8.0, seed + 453);
			// Joints: the stack's outline breaks into blocks and clefts; a clean contour stood like a tiered cake.
			double n3 = vnoise(x * f * 6.7 + 4.0, z * f * 6.7 - 6.0, seed + 455);
			double m = n + (n2 - 0.5) * 0.13 + (n3 - 0.5) * 0.08;
			double up = ss(th, th + 0.05, m) * (0.55 + 0.45 * n2) + ss(th + 0.09, th + 0.12, m + (n3 - 0.5) * 0.06) * (0.3 + 0.4 * n3);
			if (!broken)
				return a * up;
			// A stack rises no higher than its own breadth carries (RegionDesign.TOR_DOME).
			double over = n + (n2 - 0.5) * 0.13 - th;
			double dome = 1.62 * sc / a * (over > 0.0 ? over : 0.0);
			if (up <= 0.0 || dome <= 0.0)
				return 0.0;
			double up2 = up * up;
			double dome2 = dome * dome;
			return a * (up * dome / std::sqrt(std::sqrt(up2 * up2 + dome2 * dome2)));
		}
		case LF_HOLLOW: {
			double n = vnoise(x * f - 6.6, z * f + 2.4, seed + 457);
			return -a * ss(0.55, 0.85, n);
		}
		case LF_HUMMOCK: {
			double n = vnoise(x * f + 1.3, z * f + 7.1, seed + 461);
			return a * ss(0.35, 0.75, n);
		}
		case LF_CONE: {
			double gx = x * f, gz = z * f;
			double ci = std::floor(gx), cj = std::floor(gz);
			int64_t ii = (int64_t)ci, jj = (int64_t)cj;
			if (hash2(ii, jj, seed + 467) >= K[K_CONE_CHANCE]) return 0.0;
			double dx = gx - (ci + 0.5 + (hash2(ii, jj, seed + 469) - 0.5) * 0.24);
			double dz = gz - (cj + 0.5 + (hash2(ii, jj, seed + 471) - 0.5) * 0.24);
			double rr = 0.26 + 0.1 * hash2(ii, jj, seed + 473);
			double cq = std::sqrt(dx * dx + dz * dz) / rr;
			if (cq >= 1.0) return 0.0;
			double cr = K[K_CRATER];
			double hg = a * (0.6 + 0.4 * hash2(ii, jj, seed + 479));
			if (cq < cr) {
				double u2 = cq / cr;
				return hg - hg * K[K_CRATER_DEPTH] * (1.0 - u2 * u2);
			}
			return hg * ss(0.0, 1.0, (1.0 - cq) / (1.0 - cr));
		}
		case LF_LAVA: {
			double v = vnoise(x * f + 4.2, z * f - 9.3, seed + 481);
			double w2 = vnoise(x * f * 2.3 - 7.0, z * f * 2.3 + 1.0, seed + 483);
			return a * (ss(0.35, 0.65, v) * 0.6 + ss(0.4, 0.6, w2) * 0.4);
		}
		case LF_CLIFF: {
			double n = fb(x * f - 8.8, z * f + 3.3, 2, 487);
			return a * ss(0.48, 0.52, n);
		}
		default:
			return 0.0;
	}
}

void RegionDesignKernel::pool_centre(double cx, double cz, double out[6]) const {
	out[5] = 0.0;
	out[0] = 0.0;
	out[1] = 0.0;
	out[2] = 0.0;
	out[3] = 0.0;
	out[4] = 0.0;
	const double *K = lfk.ptr();
	Out o = {};
	river(cx, cz, o);
	if (o.edge < K[K_RIV1]) return;
	road(cx, cz, o);
	if (o.road < K[K_ROAD1]) return;
	const double *PD = pads.ptr();
	for (int p = 0; p < (int)pads.size(); p += 4) {
		double qx = cx - PD[p], qz = cz - PD[p + 1];
		double rr = PD[p + 2] + 26.0;
		if (qx * qx + qz * qz < rr * rr) return;
	}
	if (rise(cx, cz) > 1.0) return; // no pools on the mountains' shoulders
	country(cx, cz, o);
	double meso = fb(cx * 0.0071 + 41.0, cz * 0.0071 - 23.0, 3, 211) - 0.5;
	double med = fb(cx * 0.019 + 7.4, cz * 0.019 - 5.2, 3, 229) - 0.5;
	double fine = fb(cx * 0.048 - 1.8, cz * 0.048 + 9.1, 2, 253) - 0.5;
	out[0] = o.pa;
	out[1] = o.ps;
	out[2] = elev(cx, cz) + o.rough * (meso * 6.0 + med * 2.4) + fine * 0.35;
	if (floor_.size() > 0) out[2] = maxd(out[2], lattice(floor_.ptr(), en, eorg, ecell, cx, cz));
	out[3] = o.ma;
	out[4] = o.ms;
	out[5] = o.rough;
	if (lean > 0.0) out[2] = pool_ground(cx, cz, out[5]);
}

// RegionDesign._pool_ground: the ground a pool is laid into, as the great water has shaped it.
double RegionDesignKernel::pool_ground(double x, double z, double rough) const {
	double meso = fb(x * 0.0071 + 41.0, z * 0.0071 - 23.0, 3, 211) - 0.5;
	double med = fb(x * 0.019 + 7.4, z * 0.019 - 5.2, 3, 229) - 0.5;
	double fine = fb(x * 0.048 - 1.8, z * 0.048 + 9.1, 2, 253) - 0.5;
	double g = elev(x, z) + rough * (meso * 6.0 + med * 2.4) + fine * 0.35;
	if (floor_.size() > 0) g = maxd(g, lattice(floor_.ptr(), en, eorg, ecell, x, z));
	if (gw.size() > 0) {
		double gf[7];
		double ge = gw_edge(x, z, gf);
		if (ge < GW_NEAR_M) g = gw_shape(gf, g, ge, vnoise(x * 0.022 + 6.1, z * 0.022 - 2.9, seed + 601), vnoise(x * 0.09 - 4.4, z * 0.09 + 1.3, seed + 603), 1.0);
	}
	return g;
}

double RegionDesignKernel::basins(double x, double z, double h, Out &o) const {
	const double *L = lakes.ptr();
	const double *K = lfk.ptr();
	for (int l = 0; l + LAKE_N <= (int)lakes.size(); l += LAKE_N) {
		double dx = x - L[l], dz = z - L[l + 1];
		double rad = L[l + 2];
		double d2 = dx * dx + dz * dz;
		double ro = rad * 1.3;
		double rs = ro + 8.0;
		if (d2 >= rs * rs) continue;
		double r = std::sqrt(d2);
		if (r >= ro) {
			double sk = L[l + 3] + 0.3 - (r - ro) * 0.5;
			if (h < sk) h = sk;
		} else {
			double re = rad * (0.8 + 0.4 * vnoise(x * 0.031 + 3.3, z * 0.031 - 1.1, seed + 491));
			double lv = L[l + 3];
			if (r < re) {
				double bot = lv - L[l + 4] * (1.0 - ss(0.45, 1.0, r / re));
				if (h > bot) h = bot;
			} else if (h < lv + 0.3) {
				h = lv + 0.3;
			}
			o.water = lv;
			if (r - re < o.edge) o.edge = r - re;
		}
	}
	bool in_mire = false;
	if (K[K_MIRE_MAX] > 0.0) {
		double mc = K[K_MIRE_CELL];
		double mi = std::floor(x / mc), mj = std::floor(z / mc);
		int64_t mii = (int64_t)mi, mjj = (int64_t)mj;
		double mg = hash2(mii, mjj, seed + 511);
		if (mg < K[K_MIRE_MAX]) {
			double mx = (mi + 0.3 + 0.4 * hash2(mii, mjj, seed + 513)) * mc;
			double mz = (mj + 0.3 + 0.4 * hash2(mii, mjj, seed + 515)) * mc;
			double qx = x - mx, qz = z - mz;
			double mlim = mc * 0.3;
			double md2 = qx * qx + qz * qz;
			double mbx = maxd(std::fabs(mx) - HALF_B, 0.0), mbz = maxd(std::fabs(mz) - HALF_B, 0.0);
			if (md2 < mlim * mlim && std::fabs(mx) <= half - 160.0 && std::fabs(mz) <= half - 160.0 && mbx * mbx + mbz * mbz >= BLEND_MAX_M * BLEND_MAX_M) {
				double mcen[6];
				pool_centre(mx, mz, mcen);
				if (lean > 0.0 && great_edge(mx, mz) < POOL_SEA_M + mlim) mcen[3] = 0.0;
				if (mcen[3] > mg) {
					double mrim = K[K_POOL_RIM];
					double mrad = mcen[4] / mcen[3];
					if (mrad * 1.25 > mlim - mrim * 2.0) mrad = (mlim - mrim * 2.0) / 1.25;
					double mro = mrad * 1.25;
					double mre = mrad * (0.75 + 0.5 * vnoise(x * 0.045 + 7.7, z * 0.045 - 3.9, seed + 517));
					double mlv = std::floor(mcen[2] * 4.0) * 0.25;
					double mr = std::sqrt(md2);
					if (mr < mro + mrim * 2.0) in_mire = true;
					if (in_mire && lean > 0.0 && mr >= mre) h = mind(h, mlv + 0.25 + (mr - mre) * POOL_BANK);
					if (mr < mre) {
						double isl = vnoise(x * 0.11 + 5.1, z * 0.11 - 2.3, seed + 519) * 0.7 + vnoise(x * 0.31 - 1.4, z * 0.31 + 6.6, seed + 521) * 0.3;
						double th = K[K_MIRE_ISLE];
						if (isl > th) {
							h = mlv + 0.1 + (isl - th) * 3.0;
						} else {
							double mbot = mlv - K[K_MIRE_DEPTH] * (1.0 - ss(0.7, 1.0, mr / mre));
							if (h > mbot) h = mbot;
						}
						o.water = mlv;
						if (mr - mre < o.edge) o.edge = mr - mre;
					} else if (mr < mro + mrim) {
						if (h < mlv + 0.25) h = mlv + 0.25;
						o.water = mlv;
						if (mr - mre < o.edge) o.edge = mr - mre;
					} else if (mr < mro + mrim * 2.0) {
						double msk = mlv + 0.25 - (mr - mro - mrim) * 0.5;
						if (h < msk) h = msk;
					}
				}
			}
		}
	}
	if (K[K_POOL_MAX] <= 0.0 || in_mire) return h;
	double pc = K[K_POOL_CELL];
	double ci = std::floor(x / pc), cj = std::floor(z / pc);
	int64_t ii = (int64_t)ci, jj = (int64_t)cj;
	double gate = hash2(ii, jj, seed + 495);
	if (gate >= K[K_POOL_MAX]) return h;
	double cx = (ci + 0.3 + 0.4 * hash2(ii, jj, seed + 497)) * pc;
	double cz = (cj + 0.3 + 0.4 * hash2(ii, jj, seed + 499)) * pc;
	double px = x - cx, pz = z - cz;
	double lim = pc * 0.3;
	double pd2 = px * px + pz * pz;
	if (pd2 >= lim * lim) return h;
	if (std::fabs(cx) > half - 160.0 || std::fabs(cz) > half - 160.0) return h;
	double cbx = maxd(std::fabs(cx) - HALF_B, 0.0), cbz = maxd(std::fabs(cz) - HALF_B, 0.0);
	if (cbx * cbx + cbz * cbz < BLEND_MAX_M * BLEND_MAX_M) return h;
	double c[6];
	pool_centre(cx, cz, c);
	if (c[0] * (0.3 + 1.4 * vnoise(cx * 0.011 + 1.7, cz * 0.011 - 4.2, seed + 501)) <= gate) return h;
	double rim = K[K_POOL_RIM];
	double rad2 = c[1] / c[0] * (0.55 + 0.7 * hash2(ii, jj, seed + 503));
	if (rad2 * 1.25 > lim - rim * 2.0) rad2 = (lim - rim * 2.0) / 1.25;
	if (lean > 0.0) {
		if (great_edge(cx, cz) < POOL_SEA_M + lim) return h;
		double q = rad2 * 1.25 + rim;
		double off = std::fabs(pool_ground(cx - q, cz, c[5]) - c[2]);
		off = maxd(off, std::fabs(pool_ground(cx + q, cz, c[5]) - c[2]));
		off = maxd(off, std::fabs(pool_ground(cx, cz - q, c[5]) - c[2]));
		off = maxd(off, std::fabs(pool_ground(cx, cz + q, c[5]) - c[2]));
		if (off > lean) {
			rad2 = rad2 * (lean / off);
			if (rad2 < POOL_LEAST_M) return h;
		}
	}
	double ro2 = rad2 * 1.25;
	double re2 = rad2 * (0.75 + 0.5 * vnoise(x * 0.23 + 2.2, z * 0.23 - 6.1, seed + 505));
	double lv2 = std::floor(c[2] * 4.0) * 0.25;
	double r2 = std::sqrt(pd2);
	if (lean > 0.0 && r2 >= re2 && r2 < ro2 + rim * 2.0) h = mind(h, lv2 + 0.25 + (r2 - re2) * POOL_BANK);
	if (r2 < re2) {
		double bot2 = lv2 - K[K_POOL_DEPTH] * (1.0 - ss(0.3, 1.0, r2 / re2));
		if (h > bot2) h = bot2;
	} else if (r2 < ro2 + rim) {
		if (h < lv2 + 0.25) h = lv2 + 0.25;
	} else if (r2 < ro2 + rim * 2.0) {
		double sk2 = lv2 + 0.25 - (r2 - ro2 - rim) * 0.5;
		if (h < sk2) h = sk2;
		return h;
	} else {
		return h;
	}
	o.water = lv2;
	if (r2 - re2 < o.edge) o.edge = r2 - re2;
	return h;
}

double RegionDesignKernel::height(double x, double z, Out &o) const {
	river(x, z, o);
	country(x, z, o);
	double edge = o.edge;
	double h = elev(x, z);
	double t = 1.0, bh = 0.0;
	double bdx = maxd(std::fabs(x) - HALF_B, 0.0), bdz = maxd(std::fabs(z) - HALF_B, 0.0);
	double bd = std::sqrt(bdx * bdx + bdz * bdz);
	if (bd < BLEND_MAX_M) {
		bh = bel_height(x, z);
		t = ss(0.0, clampd(std::fabs(bh - h) * 7.0, skirt, BLEND_MAX_M), bd);
	}
	o.t = t;
	double meso = fb(x * 0.0071 + 41.0, z * 0.0071 - 23.0, 3, 211) - 0.5;
	double med = fb(x * 0.019 + 7.4, z * 0.019 - 5.2, 3, 229) - 0.5;
	double fine = fb(x * 0.048 - 1.8, z * 0.048 + 9.1, 2, 253) - 0.5;
	double det = o.rough * (meso * 6.0 + med * 2.4) + fine * 0.35;
	if (edge < RIVER_REACH_M) det *= 0.3 + 0.7 * ss(4.0, RIVER_REACH_M, edge);
	double pad = 0.0, pad_y = 0.0;
	const double *PD = pads.ptr();
	for (int p = 0; p < (int)pads.size(); p += 4) {
		double px = x - PD[p], pz = z - PD[p + 1];
		double r = PD[p + 2];
		double d2 = px * px + pz * pz;
		if (d2 < (r + 26.0) * (r + 26.0)) {
			double w = 1.0 - ss(r, r + 26.0, std::sqrt(d2));
			if (w > pad) {
				pad = w;
				pad_y = PD[p + 3];
			}
		}
	}
	o.pad = pad;
	h += det * (1.0 - pad);
	double rs_ = rise(x, z);
	double ge = GW_FAR_M, gf[7], by_shore = 1.0;
	if (gw.size() > 0) {
		ge = gw_edge(x, z, gf);
		if (ge < 460.0) rs_ *= ss(40.0 - 30.0 * gf[T_FJORD], 460.0, ge);
		by_shore = ss(50.0, 190.0, ge);
	}
	o.rise = rs_;
	const double *K = lfk.ptr();
	const bool lf_on = K[K_LF_ON] > 0.0;
	double road_fade = 1.0;
	if (lf_on) {
		road(x, z, o);
		road_fade = ss(K[K_ROAD0], K[K_ROAD1], o.road);
		double lf_fade = road_fade * ss(K[K_RIV0], K[K_RIV1], edge) * (1.0 - pad) * t * (1.0 - (1.0 - K[K_RISE_KEEP]) * ss(K[K_RISE0], K[K_RISE1], rs_)) * by_shore;
		if (o.ca > 0.0) {
			double cl = K[K_MESA_LEDGE];
			double crel = h / cl;
			double ck = std::floor(crel);
			double cth = (ck + ss(0.86, 1.0, crel - ck)) * cl;
			h = h + (cth - h) * (o.ca * lf_fade);
		}
		h += o.lf * lf_fade;
		if (o.ba > 0.0) {
			double bst = o.bs / o.ba;
			double bw = o.ba * lf_fade;
			double brel = h / bst;
			double bk = std::floor(brel);
			double bth = (bk + ss(0.7, 1.0, brel - bk)) * bst;
			h = h + (bth - h) * bw;
		}
	}
	h += rs_;
	double fl = -200.0;
	if (floor_.size() > 0) {
		fl = lattice(floor_.ptr(), en, eorg, ecell, x, z);
		if (h < fl) h += (fl - h) * (1.0 - pad); // a hamlet's pad wins (RegionDesign._height)
	}
	o.water = NO_WATER;
	if (edge < RIVER_REACH_M) {
		double s = o.s;
		if (lf_on && o.ta > 0.0) {
			double st = o.ts / o.ta;
			double tw = o.ta * ss(6.0, 12.0, edge) * (1.0 - ss(30.0, RIVER_REACH_M, edge)) * road_fade * (1.0 - pad) * t * by_shore;
			double rel = (h - s) / st;
			double kq = std::floor(rel);
			double th = s + (kq + ss(0.62, 1.0, rel - kq)) * st;
			h = h + (th - h) * tw;
		}
		double keep = s + 0.7 - maxd(edge - 10.0, 0.0) * 0.2;
		if (h < keep) h = keep;
		// Banks that lie back here and stand up there, and a waterline that wanders (RegionDesign._height).
		double lie = 3.0 + 10.0 * ss(0.3, 0.7, vnoise(x * 0.021 + 2.7, z * 0.021 - 8.3, seed + 571));
		if (edge < lie && h > s + 0.7) h = s + 0.7 + (h - s - 0.7) * ss(-1.0, lie, edge);
		double bar = maxd(vnoise(x * 0.085 - 3.1, z * 0.085 + 6.4, seed + 573) - 0.42, 0.0) * 4.5;
		if (edge < 12.0) {
			double lv = level_f(s);
			o.water = lv;
			if (edge < BANK_M) {
				double bed = lv - depth;
				h = bed + (h - bed) * ss(-o.hw * 0.5 - bar, BANK_M - bar, edge);
			}
		}
	}
	if (lf_on && lean <= 0.0) h = basins(x, z, h, o);
	if (ge < GW_NEAR_M) {
		const double lv = (double)gw.ptr()[G_LEVEL];
		const double n1 = vnoise(x * 0.022 + 6.1, z * 0.022 - 2.9, seed + 601);
		h = gw_shape(gf, h, ge, n1, vnoise(x * 0.09 - 4.4, z * 0.09 + 1.3, seed + 603), ss(0.0, 14.0, edge));
		if (ge < 8.0 || (gf[T_MARSH] > 0.4 && ge < 95.0 && h < lv)) o.water = lv;
		if (ge < o.edge) o.edge = ge;
		double strand = gf[T_BEACH] * ss(-6.0, 0.0, ge) * (1.0 - ss(34.0, 62.0, ge));
		o.dry = o.dry + (3.0 - o.dry) * strand;
		if (ge > 0.0) o.rock = o.rock + (1.0 - o.rock) * (gf[T_CLIFF] * (1.0 - ss(14.0, 30.0, ge)) + 0.6 * gf[T_FJORD] * (1.0 - ss(0.26, 0.36, n1)) * (1.0 - ss(26.0, 46.0, ge)));
	}
	if (lf_on && lean > 0.0) h = basins(x, z, h, o);
	if (t < 1.0) {
		double tr = t;
		if (edge < 18.0) tr = t + (ss(0.0, 14.0, bd) - t) * (1.0 - ss(BANK_M, 18.0, edge));
		h = bh + (h - bh) * tr;
		if (edge >= BANK_M) {
			double fs = bh + (fl - bh) * t;
			if (h < fs) h = fs;
		}
	}
	if (pad > 0.0) h = h + (pad_y - h) * pad;
	return h;
}

double RegionDesignKernel::node(double x, double z, Out &o) const {
	double h = height(x, z, o);
	if (!(lfk.ptr()[K_LF_ON] > 0.0)) road(x, z, o);   // (with landforms on, height() has read the road)
	double f = o.forest;
	double patch = fb(x * 0.0085 - 3.0, z * 0.0085 + 17.0, 3, 307);
	double w = clampd(f + (patch - 0.5) * 1.6 * (4.0 * f * (1.0 - f) + 0.15), 0.0, 1.0);
	double bare = ss(50.0, 170.0, o.rise);
	w = w * (1.0 - bare) * (1.0 - o.pad) * (1.0 - ss(1.1, 1.7, o.dry));
	double rock = clampd(o.rock + bare * 0.5, 0.0, 1.0);
	double bdx = maxd(std::fabs(x) - HALF_B, 0.0), bdz = maxd(std::fabs(z) - HALF_B, 0.0);
	double bd = std::sqrt(bdx * bdx + bdz * bdz);
	double tc = 1.0;
	if (bd < COVER_FAR_M) {
		tc = ss(0.0, COVER_NEAR_M + (COVER_FAR_M - COVER_NEAR_M) * ss(0.3, 0.7, fb(x * 0.011 + 31.0, z * 0.011 - 47.0, 2, 461)), bd);
		if (tc < 1.0) {
			double dw = ss(58.0, 108.0, x) * ss(74.0, 122.0, z);
			double n = ss(-85.0, -140.0, z) * 0.85;
			double ww = ss(-115.0, -165.0, x) * 0.8;
			double m = dw > n ? dw : n;
			double bf = m > ww ? m : ww;
			w = bf + (w - bf) * tc;
			rock *= tc;
			o.dry = o.dry * tc;
			o.moss = o.moss * tc;
		}
	}
	o.cover = tc;
	o.forest = w;
	o.rock = rock;
	return h;
}

PackedFloat64Array RegionDesignKernel::heights(const PackedFloat64Array &xs, const PackedFloat64Array &zs) const {
	PackedFloat64Array out;
	int n = (int)(xs.size() < zs.size() ? xs.size() : zs.size());
	out.resize(n);
	double *o = out.ptrw();
	const double *X = xs.ptr(), *Z = zs.ptr();
	Out tmp;
	for (int k = 0; k < n; k++) o[k] = height(X[k], Z[k], tmp);
	return out;
}

// The height and what RegionDesign._setup_roads reads beside it: [h, river edge, river surface, pad weight].
PackedFloat64Array RegionDesignKernel::height_values(double x, double z) const {
	Out o = {};
	double h = height(x, z, o);
	PackedFloat64Array out;
	out.resize(4);
	double *p = out.ptrw();
	p[0] = h; p[1] = o.edge; p[2] = o.s; p[3] = o.pad;
	return out;
}

double RegionDesignKernel::height_at(double x, double z) const {
	Out tmp;
	return height(x, z, tmp);
}

PackedFloat64Array RegionDesignKernel::node_values(double x, double z) const {
	Out o = {};
	double h = node(x, z, o);
	PackedFloat64Array out;
	out.resize(33);
	double *p = out.ptrw();
	const double v[33] = { h, o.edge, o.hw, o.s, o.water, o.forest, o.dry, o.rock, o.moss, o.rough, o.rise, o.pad, o.t, o.road, o.bed, o.kind, o.rhw, o.dir, o.oak, o.birch, o.pine, o.spruce,
		o.lf, o.pa, o.ps, o.ta, o.ts, o.ba, o.bs, o.ma, o.ms, o.cover, o.ca };
	for (int k = 0; k < 33; k++) p[k] = v[k];
	return out;
}

void RegionDesignKernel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "data"), &RegionDesignKernel::setup);
	ClassDB::bind_method(D_METHOD("heights", "xs", "zs"), &RegionDesignKernel::heights);
	ClassDB::bind_method(D_METHOD("node_values", "x", "z"), &RegionDesignKernel::node_values);
	ClassDB::bind_method(D_METHOD("height_at", "x", "z"), &RegionDesignKernel::height_at);
	ClassDB::bind_method(D_METHOD("great_edge", "x", "z"), &RegionDesignKernel::great_edge);
	ClassDB::bind_method(D_METHOD("pool_lean"), &RegionDesignKernel::pool_lean);
	ClassDB::bind_method(D_METHOD("height_values", "x", "z"), &RegionDesignKernel::height_values);
}
