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

constexpr double HALF_B = 256.0, BK_M = 32.0, RIVER_REACH_M = 40.0, BANK_M = 3.0, NO_WATER = -1000.0, CORNER_M = 260.0, BLEND_MAX_M = 160.0, COVER_NEAR_M = 36.0, COVER_FAR_M = 150.0, SCARP_M = 18.0, SCARP_W_M = 46.0;
constexpr int NP = 9;

} // namespace

void RegionDesignKernel::setup(const Dictionary &p) {
	seed = p["seed"];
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
	gtab = p["gtab"]; gnt = p["gnt"]; gstep = p["gstep"];
	foot = p["foot"]; fn = p["fn"]; forg = p["forg"]; fcell = p["fcell"]; foot_max = p["foot_max"];
	floor_ = p["floor"];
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
	double acc[NP] = { 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0 };
	for (int b = 0; b < k; b++) {
		double w = ((double)B[o00 + b] * w00 + (double)B[o10 + b] * w10 + (double)B[o01 + b] * w01 + (double)B[o11 + b] * w11) / 255.0;
		int pb = b * NP;
		for (int q = 0; q < NP; q++) acc[q] += w * P[pb + q];
	}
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
	double gap = 0.0, open = 0.0;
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
		double wide = (1.0 - ss(inner, outer, lat)) * ss(-140.0, -60.0, along);
		double v = wide * strength;
		if (v > gap) gap = v;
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
	return (first + alpine) * (1.0 - gap) + scarp;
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
	o.rise = rs_;
	h += rs_;
	double fl = -200.0;
	if (floor_.size() > 0) {
		fl = lattice(floor_.ptr(), en, eorg, ecell, x, z);
		if (h < fl) h += (fl - h) * (1.0 - pad); // a hamlet's pad wins (RegionDesign._height)
	}
	o.water = NO_WATER;
	if (edge < RIVER_REACH_M) {
		double s = o.s;
		double keep = s + 0.7 - maxd(edge - 10.0, 0.0) * 0.2;
		if (h < keep) h = keep;
		if (edge < 12.0) {
			double lv = level(s);
			o.water = lv;
			if (edge < BANK_M) {
				double bed = lv - depth;
				h = bed + (h - bed) * ss(-o.hw * 0.5, BANK_M, edge);
			}
		}
	}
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
	road(x, z, o);
	double f = o.forest;
	double patch = fb(x * 0.0085 - 3.0, z * 0.0085 + 17.0, 3, 307);
	double w = clampd(f + (patch - 0.5) * 1.6 * (4.0 * f * (1.0 - f) + 0.15), 0.0, 1.0);
	double bare = ss(50.0, 170.0, o.rise);
	w = w * (1.0 - bare) * (1.0 - o.pad);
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
	out.resize(23);
	double *p = out.ptrw();
	const double v[23] = { h, o.edge, o.hw, o.s, o.water, o.forest, o.dry, o.rock, o.moss, o.rough, o.rise, o.pad, o.t, o.road, o.bed, o.kind, o.rhw, o.dir, o.oak, o.birch, o.pine, o.spruce, o.cover };
	for (int k = 0; k < 23; k++) p[k] = v[k];
	return out;
}

void RegionDesignKernel::_bind_methods() {
	ClassDB::bind_method(D_METHOD("setup", "data"), &RegionDesignKernel::setup);
	ClassDB::bind_method(D_METHOD("heights", "xs", "zs"), &RegionDesignKernel::heights);
	ClassDB::bind_method(D_METHOD("node_values", "x", "z"), &RegionDesignKernel::node_values);
	ClassDB::bind_method(D_METHOD("height_at", "x", "z"), &RegionDesignKernel::height_at);
	ClassDB::bind_method(D_METHOD("height_values", "x", "z"), &RegionDesignKernel::height_values);
}
