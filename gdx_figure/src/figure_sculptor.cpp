#include "figure_sculptor.h"
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <climits>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <memory>

using namespace godot;

static const float S = 1.0f / 16.0f;
static const float FAR_D = 1.0e3f;
static const int NONE = INT_MIN;
static const float TONES = 6.0f; // shade steps between two colours of a ramp

// Header of one operation in the list; the primitive's own numbers follow.
enum { H_PRIM, H_BONE, H_MAT, H_MODE, H_BLEND, H_SHADE, H_PAT, H_PFREQ, H_PSHADE, H_PDEPTH, H_ONLY, H_THICK, H_MAT2, H_COUNT, HEADER };
enum { P_ELL, P_BOX, P_CONE, P_LOFT, P_TUBE, P_STAMP, P_REGION, P_PLATE };
enum { M_ADD, M_CUT, M_PAINT, M_SHELL, M_FILL };
enum { T_NONE, T_STRANDS, T_MAIL, T_QUILT, T_FOLDS, T_PLAID, T_FUR, T_ROWS, T_WOOD, T_STUBBLE, T_PLEATS, T_HAIR, T_ZIGZAG, T_STRIPES, T_CHECK, T_DIAMOND, T_SCALES, T_DOTS, T_SPECKS };

struct FigureSculptor::Op {
	const float *p = nullptr;
	int prim = 0, bone = 0, mat = 0, mode = 0, pat = 0, only = -1, mat2 = -1, n = 0;
	float k = 0, shade = 0, pfreq = 0, pshade = 0, pdepth = 0, thick = 0;
	float m[9] = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }; // inverse rotation for ELL and BOX
	bool rot = false;
	bool soft = false; // round, not cut in planes: a head, its hair, cloth that lies on it (never metal)
};

static inline float h3(int x, int y, int z) {
	uint32_t u = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + (uint32_t)z * 2147483647u;
	u = (u ^ (u >> 13)) * 1274126177u;
	u ^= u >> 16;
	return (float)(u & 0xffffffu) / 16777216.0f;
}
static inline float mixf(float a, float b, float t) { return a + (b - a) * t; }
static inline float clampf(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }
static float noise3(float x, float y, float z) {
	int xi = (int)std::floor(x), yi = (int)std::floor(y), zi = (int)std::floor(z);
	float fx = x - xi, fy = y - yi, fz = z - zi;
	fx = fx * fx * (3 - 2 * fx);
	fy = fy * fy * (3 - 2 * fy);
	fz = fz * fz * (3 - 2 * fz);
	float a = mixf(mixf(h3(xi, yi, zi), h3(xi + 1, yi, zi), fx), mixf(h3(xi, yi + 1, zi), h3(xi + 1, yi + 1, zi), fx), fy);
	float b = mixf(mixf(h3(xi, yi, zi + 1), h3(xi + 1, yi, zi + 1), fx), mixf(h3(xi, yi + 1, zi + 1), h3(xi + 1, yi + 1, zi + 1), fx), fy);
	return mixf(a, b, fz);
}

void FigureSculptor::set_materials(const PackedColorArray &colors, const PackedInt32Array &counts, const PackedInt32Array &surfaces) {
	mats.clear();
	int at = 0;
	for (int i = 0; i < counts.size() && i < 250; i++) {
		Mat m;
		for (int k = 0; k < counts[i] && at < colors.size(); k++) {
			m.ramp.push_back(colors[at++]);
		}
		if (m.ramp.empty()) {
			m.ramp.push_back(Color(1, 0, 1));
		}
		int s = i < surfaces.size() ? surfaces[i] : 0;
		m.glow = s >= 256;
		m.surface = (float)(s & 255);
		mats.push_back(m);
	}
}

void FigureSculptor::set_joints(const PackedVector3Array &j) {
	joints.resize(j.size());
	for (int i = 0; i < j.size(); i++) {
		joints[i] = j[i];
	}
}

void FigureSculptor::set_scales(const PackedFloat32Array &s) {
	scales.assign(s.ptr(), s.ptr() + s.size());
}

// ---------- primitives: signed distance in figure units, close to true near the surface ----------

// Nothing on a figure is turned on a lathe: every shape is cut in flat planes that meet in an edge. A ball is a block with
// its edges and corners cut off (26 planes).
static inline float ell(float x, float y, float z, float rx, float ry, float rz) {
	const float a = std::fabs(x), b = std::fabs(y), c = std::fabs(z);
	const float ix = 1.0f / rx, iy = 1.0f / ry, iz = 1.0f / rz;
	float d = std::max(a - rx, std::max(b - ry, c - rz));
	const float E = 0.73f, C = 0.60f;
	const float u = a * ix, v = b * iy, w = c * iz;
	d = std::max(d, (E * (u + v) - 1.0f) / (E * std::sqrt(ix * ix + iy * iy)));
	d = std::max(d, (E * (u + w) - 1.0f) / (E * std::sqrt(ix * ix + iz * iz)));
	d = std::max(d, (E * (v + w) - 1.0f) / (E * std::sqrt(iy * iy + iz * iz)));
	return std::max(d, (C * (u + v + w) - 1.0f) / (C * std::sqrt(ix * ix + iy * iy + iz * iz)));
}

// The same for a limb: how far `q` lies from its axis, measured across flat faces.
static inline float faceted(float x, float y, float z) {
	const float a = std::fabs(x), b = std::fabs(y), c = std::fabs(z);
	float d = std::max(a, std::max(b, c));
	d = std::max(d, 0.7071f * std::max(a + b, std::max(a + c, b + c)));
	return 1.02f * std::max(d, 0.5774f * (a + b + c));
}

// The head and what grows on it are round: true ellipsoids, limbs that are pipes, sections that are ovals.
static inline float ell_round(float x, float y, float z, float rx, float ry, float rz) {
	const float a = x / rx, b = y / ry, c = z / rz;
	const float k0 = std::sqrt(a * a + b * b + c * c);
	const float k1 = std::sqrt(a * a / (rx * rx) + b * b / (ry * ry) + c * c / (rz * rz));
	return k1 > 1e-6f ? k0 * (k0 - 1.0f) / k1 : -std::min(rx, std::min(ry, rz));
}
static inline float section_round(float u, float v, float r1, float r2, float p) {
	const float x = std::fabs(u) / r1, y = std::fabs(v) / r2;
	if (x + y < 1e-4f) {
		return -std::min(r1, r2);
	}
	const float f = std::pow(std::pow(x, p) + std::pow(y, p), 1.0f / p);
	const float gx = std::pow(x / f, p - 1.0f) / r1, gy = std::pow(y / f, p - 1.0f) / r2;
	return (f - 1.0f) / std::sqrt(gx * gx + gy * gy);
}

static inline float rcone(const Vector3 &p, const float *a, float ra, const float *b, float rb, float fx, float fz, float &t, bool round = false) {
	float px = (p.x - a[0]) / fx, py = p.y - a[1], pz = (p.z - a[2]) / fz;
	float bx = (b[0] - a[0]) / fx, by = b[1] - a[1], bz = (b[2] - a[2]) / fz;
	float l2 = bx * bx + by * by + bz * bz;
	t = l2 > 1e-8f ? clampf((px * bx + py * by + pz * bz) / l2, 0.0f, 1.0f) : 0.0f;
	float qx = px - bx * t, qy = py - by * t, qz = pz - bz * t;
	float k = std::min(1.0f, std::min(fx, fz));
	return ((round ? std::sqrt(qx * qx + qy * qy + qz * qz) : faceted(qx, qy, qz)) - mixf(ra, rb, t)) * k;
}

// A section is eight-sided. 2 cuts the corners off like a circle would, 3 and 4 less; 8 is a plate, 9 one with a keel down
// the front.
static inline float section(float u, float v, float r1, float r2, int n) {
	float x = std::fabs(u) / r1, y = std::fabs(v) / r2;
	auto plane = [&](float a, float b) { return (a * x + b * y - 1.0f) / std::sqrt(a * a / (r1 * r1) + b * b / (r2 * r2)); };
	if (n == 9) {
		return std::max(plane(0.74f, 0.70f), std::max(plane(1.0f, 0.0f), plane(0.24f, 1.0f)));
	}
	const float e = n == 2 ? 0.72f : (n == 3 ? 0.66f : (n == 4 ? 0.61f : 0.72f));
	return std::max(plane(e, e), std::max(plane(1.0f, 0.0f), plane(0.0f, 1.0f)));
}

// While a plane's direction is asked for: a cut-off end (a hem, the top of a belt) belongs to the side it ends, so the last
// row of cells is lit like the cloth above it.
static thread_local float SIDE = 0.0f;

float FigureSculptor::prim(const Op &o, const Vector3 &p, float &along, float &cap) const {
	const float *q = o.p;
	along = 0.0f;
	cap = -FAR_D;
	switch (o.prim) {
		case P_ELL:
		case P_BOX: {
			// centre, half size, rotation (YXZ radians), and for a box its corner radius
			float x = p.x - q[0], y = p.y - q[1], z = p.z - q[2];
			if (o.rot) {
				float a = o.m[0] * x + o.m[1] * y + o.m[2] * z, b = o.m[3] * x + o.m[4] * y + o.m[5] * z, c = o.m[6] * x + o.m[7] * y + o.m[8] * z;
				x = a;
				y = b;
				z = c;
			}
			along = clampf(0.5f - y / (2.0f * q[4]), 0.0f, 1.0f);
			if (o.prim == P_ELL) {
				return o.soft ? ell_round(x, y, z, q[3], q[4], q[5]) : ell(x, y, z, q[3], q[4], q[5]);
			}
			float r = q[9];
			if (r <= 0.0f && !o.rot) {
				// upright and square: its sides lie between cells too
				float e[3];
				for (int a = 0; a < 3; a++) {
					float l = std::round((q[a] - q[3 + a]) * res) / res, u = std::round((q[a] + q[3 + a]) * res) / res;
					if (u <= l) {
						l = q[a] - q[3 + a], u = q[a] + q[3 + a];
					}
					e[a] = std::max(l - p[a], p[a] - u);
				}
				float ax = std::max(e[0], 0.0f), ay = std::max(e[1], 0.0f), az = std::max(e[2], 0.0f);
				return std::sqrt(ax * ax + ay * ay + az * az) + std::min(std::max(e[0], std::max(e[1], e[2])), 0.0f);
			}
			float dx = std::fabs(x) - q[3] + r, dy = std::fabs(y) - q[4] + r, dz = std::fabs(z) - q[5] + r;
			float ax = std::max(dx, 0.0f), ay = std::max(dy, 0.0f), az = std::max(dz, 0.0f);
			return std::sqrt(ax * ax + ay * ay + az * az) + std::min(std::max(dx, std::max(dy, dz)), 0.0f) - r;
		}
		case P_CONE:
			return rcone(p, q, q[3], q + 4, q[7], q[8], q[9], along, o.soft);
		case P_TUBE: {
			// flatten x, flatten z, then x y z r per point
			int n = (o.n - 2) / 4;
			float best = FAR_D;
			for (int i = 0; i + 1 < n; i++) {
				float t;
				const float *a = q + 2 + i * 4;
				float d = rcone(p, a, a[3], a + 4, a[7], q[0], q[1], t, o.soft);
				if (d < best) {
					best = d;
					along = ((float)i + t) / (float)(n - 1);
				}
			}
			return best;
		}
		case P_LOFT: {
			// axis (0 y, 1 z, 2 x), power, then t c1 c2 r1 r2 per section (t rising)
			int ax = (int)q[0], pw = (int)q[1];
			int n = (o.n - 2) / 5;
			const float *s = q + 2;
			float t = ax == 0 ? p.y : (ax == 1 ? p.z : p.x);
			float u = ax == 2 ? p.z : p.x, v = ax == 0 ? p.z : p.y;
			// a cut edge lies on a plane between two cells, so it is drawn as the straight line it was cut along
			float t0 = std::round(s[0] * res) / res, t1 = std::round(s[(n - 1) * 5] * res) / res;
			if (t1 <= t0) {
				t0 = s[0], t1 = s[(n - 1) * 5];
			}
			float tc = clampf(t, s[0], s[(n - 1) * 5]);
			int i = 0;
			while (i + 2 < n && tc > s[(i + 1) * 5]) {
				i++;
			}
			const float *a = s + i * 5, *b = s + (i + 1) * 5;
			float w = (tc - a[0]) / std::max(b[0] - a[0], 1e-5f);
			float c1 = mixf(a[1], b[1], w), c2 = mixf(a[2], b[2], w), r1 = mixf(a[3], b[3], w), r2 = mixf(a[4], b[4], w);
			along = 1.0f - (tc - t0) / std::max(t1 - t0, 1e-5f);
			float d = o.soft && pw < 8 ? section_round(u - c1, v - c2, std::max(r1, 0.02f), std::max(r2, 0.02f), pw == 2 ? 2.0f : (pw == 3 ? 2.5f : 3.0f)) : section(u - c1, v - c2, std::max(r1, 0.02f), std::max(r2, 0.02f), pw);
			float e = std::max(t0 - t, t - t1);
			if (SIDE > 0.0f && d > -SIDE) {
				return d;
			}
			if (e <= 0.0f) {
				cap = e;
				return std::max(d, e);
			}
			return d <= 0.0f ? e : std::sqrt(d * d + e * e);
		}
	}
	return FAR_D;
}

void FigureSculptor::bounds(const Op &o, Vector3 &lo, Vector3 &hi) const {
	const float *q = o.p;
	lo = Vector3(FAR_D, FAR_D, FAR_D);
	hi = Vector3(-FAR_D, -FAR_D, -FAR_D);
	auto inc = [&](float x, float y, float z, float rx, float ry, float rz) {
		lo.x = std::min(lo.x, x - rx);
		lo.y = std::min(lo.y, y - ry);
		lo.z = std::min(lo.z, z - rz);
		hi.x = std::max(hi.x, x + rx);
		hi.y = std::max(hi.y, y + ry);
		hi.z = std::max(hi.z, z + rz);
	};
	switch (o.prim) {
		case P_ELL:
		case P_BOX: {
			float e[3];
			for (int c = 0; c < 3; c++) {
				e[c] = std::fabs(o.m[c]) * q[3] + std::fabs(o.m[3 + c]) * q[4] + std::fabs(o.m[6 + c]) * q[5];
			}
			inc(q[0], q[1], q[2], e[0], e[1], e[2]);
			break;
		}
		case P_CONE:
			inc(q[0], q[1], q[2], q[3] * q[8], q[3], q[3] * q[9]);
			inc(q[4], q[5], q[6], q[7] * q[8], q[7], q[7] * q[9]);
			break;
		case P_TUBE:
			for (int i = 0; i < (o.n - 2) / 4; i++) {
				const float *a = q + 2 + i * 4;
				inc(a[0], a[1], a[2], a[3] * q[0], a[3], a[3] * q[1]);
			}
			break;
		case P_LOFT:
			for (int i = 0; i < (o.n - 2) / 5; i++) {
				const float *a = q + 2 + i * 5;
				if (q[0] == 0.0f) {
					inc(a[1], a[0], a[2], a[3], 0, a[4]);
				} else if (q[0] == 1.0f) {
					inc(a[1], a[2], a[0], a[3], a[4], 0);
				} else {
					inc(a[0], a[2], a[1], 0, a[4], a[3]);
				}
			}
			break;
	}
}

// ---------- surface patterns: -1..1, used for shade and (in the same breath) depth ----------

float FigureSculptor::pattern(const Op &o, const Vector3 &p, float along) const {
	float f = o.pfreq;
	switch (o.pat) {
		case T_STRANDS: {
			// hair: ridges that run down the head, each with its own tone
			float a = std::atan2(p.x, p.z) * f + std::sin(p.y * 1.3f) * 0.35f;
			float c = std::floor(a);
			float r = a - c;
			return (h3((int)c, 7, 3) * 2.0f - 1.0f) * 0.7f + (std::fabs(r - 0.5f) > 0.34f ? 0.6f : -0.3f);
		}
		case T_MAIL: {
			int a = (int)std::floor((p.x + p.z) * f), b = (int)std::floor(p.y * f);
			return ((a + b) & 1) ? 0.8f : -0.5f;
		}
		case T_QUILT: {
			float a = std::atan2(p.x, p.z) * 3.0f * f, b = p.y * f;
			float u = a + b, v = a - b;
			float du = std::fabs(u - std::floor(u) - 0.5f), dv = std::fabs(v - std::floor(v) - 0.5f);
			return std::max(du, dv) > 0.40f ? 1.0f : -0.15f;
		}
		case T_FOLDS: {
			float a = std::atan2(std::fabs(p.x), p.z); // cloth falls the same on both sides
			float w = noise3(std::fabs(p.x) * 0.35f + 9.0f, p.y * 0.12f, p.z * 0.35f + 4.0f) * 2.4f;
			return std::sin(a * f + w) * (0.35f + 0.65f * along);
		}
		case T_PLEATS: {
			// cloth that hangs: flat faces between ridge and valley, deeper toward the hem
			float a = std::atan2(std::fabs(p.x), p.z) * f * 0.15915494f + 0.25f;
			a += (noise3(std::floor(a) * 3.7f, 2.0f, 5.0f) - 0.5f) * 0.3f;
			return (4.0f * std::fabs(a - std::floor(a) - 0.5f) - 1.0f) * (0.15f + 0.85f * along);
		}
		case T_PLAID: {
			float a = std::fabs(p.x) > std::fabs(p.z) ? p.z : std::fabs(p.x);
			float u = a * f - std::floor(a * f), v = p.y * f - std::floor(p.y * f);
			return (u < 0.38f ? 1.0f : 0.0f) + (v < 0.38f ? 1.0f : 0.0f) - 1.0f;
		}
		case T_FUR: {
			const float side = std::fabs(p.x); // the same on both sides, as everything a person wears
			float n = noise3(side * f, p.y * f * 0.6f, p.z * f);
			float m = h3((int)std::floor(side * 4.0f), (int)std::floor(p.y * 2.0f), (int)std::floor(p.z * 4.0f));
			return (n * 0.65f + m * 0.35f) * 2.0f - 1.0f;
		}
		case T_ROWS: {
			float r = p.y * f - std::floor(p.y * f);
			return r < 0.28f ? 1.0f : (r > 0.72f ? -0.6f : 0.0f);
		}
		case T_WOOD:
			return noise3(p.x * f * 3.0f, p.y * 0.5f, p.z * f * 3.0f) * 2.0f - 1.0f;
		case T_HAIR: {
			// Combed hair: strands that leave the whorl, the knot or the parting (the shape's own up axis) and run down the
			// head from there. Each strand is one tone for a hand's length and ends in a point over the next: the marks on a
			// head of hair all run the way it was combed. + is darker.
			Vector3 q(p.x - o.p[0], p.y - o.p[1], p.z - o.p[2]);
			if (o.rot) {
				q = Vector3(o.m[0] * q.x + o.m[1] * q.y + o.m[2] * q.z, o.m[3] * q.x + o.m[4] * q.y + o.m[5] * q.z, o.m[6] * q.x + o.m[7] * q.y + o.m[8] * q.z);
			}
			const float r = std::max(q.length(), 0.01f), rho = std::sqrt(q.x * q.x + q.z * q.z);
			// how far down the strand: along the skull, then straight down
			const float run = q.y > 0.0f ? std::acos(std::min(1.0f, q.y / r)) * 2.9f : 4.555f - q.y;
			const float a = std::atan2(q.x, q.z) * f + std::sin(run * 0.7f) * 0.12f;
			const int c = (int)std::floor(a);
			const float u = std::fabs(a - (float)c - 0.5f), own = h3(c, 11, 3);
			const float e = run * 0.2f + own * 1.7f;
			const int part = (int)std::floor(e);
			const float t = e - (float)part;
			const float wide = t < 0.5f ? 0.5f : 0.5f - (t - 0.5f) * 0.8f;
			// most strands have a shadow line down one side, which is what the eye follows
			const bool line = a - (float)c < 0.3f && own > 0.3f;
			const float tone = u > wide ? 0.95f : (line ? 0.7f : (own * 2.0f - 1.0f) * 0.4f + (h3(c, part, 5) * 2.0f - 1.0f) * 0.3f - 0.2f);
			return tone * clampf((rho / r - 0.2f) / 0.3f, 0.0f, 1.0f);      // where they all meet there is one tone
		}
		// Woven and printed cloth. All of it is laid round the body (`u` = the way round), one motif 1 / pfreq units wide.
		case T_ZIGZAG:
		case T_STRIPES:
		case T_CHECK:
		case T_DIAMOND:
		case T_SCALES:
		case T_DOTS: {
			const float r = std::fabs(p.x) > std::fabs(p.z) * 1.35f ? p.z : std::fabs(p.x);
			const float u = r * f, v = p.y * f;
			const float fu = u - std::floor(u), fv = v - std::floor(v);
			if (o.pat == T_ZIGZAG) {
				const float e = v + std::fabs(fu - 0.5f) * 1.4f;
				return e - std::floor(e) < 0.42f ? 1.0f : -0.3f;
			}
			if (o.pat == T_STRIPES) {
				return fu < 0.4f ? 1.0f : -0.3f;
			}
			if (o.pat == T_CHECK) {
				return (((int)std::floor(u) + (int)std::floor(v)) & 1) ? 1.0f : -0.3f;
			}
			if (o.pat == T_DIAMOND) {
				const float e = std::fabs(fu - 0.5f) + std::fabs(fv - 0.5f);
				return e < 0.17f || (e > 0.36f && e < 0.5f) ? 1.0f : -0.3f;
			}
			if (o.pat == T_DOTS) {
				const float a = fu - 0.5f, b = fv - 0.5f;
				return a * a + b * b < 0.04f ? 1.0f : -0.2f;
			}
			const float w = u + 0.5f * (float)((int)std::floor(v) & 1);      // scales, feathers, shingles: each row half over the next
			const float q = w - std::floor(w) - 0.5f;
			return fv < 0.18f + q * q * 1.6f ? 1.0f : (h3((int)std::floor(w), (int)std::floor(v), 3) - 0.6f) * 0.7f;
		}
		case T_SPECKS: // here and there a cell of another colour
			return h3((int)std::floor(p.x * 4.0f + 0.01f), (int)std::floor(p.y * 4.0f + 0.01f), 5) > 0.74f ? 1.0f : 0.0f;
		case T_STUBBLE:
			return h3((int)std::floor(p.x * 4.0f + 0.01f), (int)std::floor(p.y * 4.0f + 0.01f), (int)std::floor(p.z * 4.0f + 0.01f)) > 0.45f ? 1.0f : 0.0f;
	}
	return 0.0f;
}

// ---------- running the list ----------

// How much a shape's distance can change over one unit of space, at most.
float FigureSculptor::slope(const Op &o) const {
	const float *q = o.p;
	switch (o.prim) {
		case P_ELL: {
			if (!o.soft) {
				return 1.05f;
			}
			const float lo = std::min(q[3], std::min(q[4], q[5])), hi = std::max(q[3], std::max(q[4], q[5]));
			return 1.05f * hi / std::max(lo, 0.01f);
		}
		case P_BOX:
			return 1.05f;
		case P_CONE: {
			const float l = std::sqrt((q[4] - q[0]) * (q[4] - q[0]) + (q[5] - q[1]) * (q[5] - q[1]) + (q[6] - q[2]) * (q[6] - q[2]));
			return 1.05f * std::max(1.0f, 1.0f / std::min(q[8], q[9])) * (1.8f + std::fabs(q[7] - q[3]) / std::max(l, 0.05f));
		}
		case P_TUBE: {
			float most = 0.0f;
			for (int i = 0; i + 1 < (o.n - 2) / 4; i++) {
				const float *a = q + 2 + i * 4, *b = a + 4;
				const float l = std::sqrt((b[0] - a[0]) * (b[0] - a[0]) + (b[1] - a[1]) * (b[1] - a[1]) + (b[2] - a[2]) * (b[2] - a[2]));
				most = std::max(most, std::fabs(b[3] - a[3]) / std::max(l, 0.05f));
			}
			return 1.05f * std::max(1.0f, 1.0f / std::min(q[0], q[1])) * (1.8f + most);
		}
		case P_LOFT: {
			float most = 0.0f, flat = 1.0f;
			for (int i = 0; i < (o.n - 2) / 5; i++) {
				const float *a = q + 2 + i * 5, r1 = std::max(a[3], 0.02f), r2 = std::max(a[4], 0.02f);
				flat = std::max(flat, std::max(r1, r2) / std::min(r1, r2));
				if (i + 1 < (o.n - 2) / 5) {
					const float *b = a + 5;
					const float t = std::max(b[0] - a[0], 0.02f);
					most = std::max(most, (std::fabs(b[1] - a[1]) + std::fabs(b[2] - a[2]) + std::max(std::fabs(b[3] - a[3]), std::fabs(b[4] - a[4]))) / t);
				}
			}
			return 1.05f * (1.0f + most) * (o.soft && (int)q[1] < 8 ? flat : 1.0f);
		}
	}
	return 1000.0f;
}

// Which way the plane that cuts a cell at `p` faces.
Vector3 FigureSculptor::facing(const Op &o, const Vector3 &p) const {
	const float e = 0.03f;
	Vector3 n;
	SIDE = 1.5f / (float)res;
	const bool ply = o.pat == T_PLEATS && o.pdepth != 0.0f;
	for (int a = 0; a < 3; a++) {
		float val[2];
		for (int side = 0; side < 2; side++) {
			Vector3 q = p;
			q[a] += side ? e : -e;
			float al, cp, v = prim(o, q, al, cp);
			if (ply) {
				v = std::max(v + pattern(o, q, al) * o.pdepth, cp);
			}
			val[side] = v;
		}
		n[a] = val[1] - val[0];
	}
	SIDE = 0.0f;
	return n.length_squared() > 1e-12f ? n.normalized() : Vector3();
}

// A cell's direction. Many shapes cross a cell and the last one decides, so a cell only keeps whose it is, and the way it
// faces is worked out (six times the shape's distance) when somebody asks.
Vector3 FigureSculptor::norm(Grid &g, size_t i) const {
	if (live && !g.by.empty() && g.by[i]) {
		const int k = g.by[i];
		const float cell = 1.0f / (float)res;
		const int x = (int)(i % g.sx), z = (int)((i / g.sx) % g.sz), y = (int)(i / ((size_t)g.sx * g.sz));
		const Vector3 n = facing((*live)[(size_t)std::abs(k) - 1], Vector3(((float)(x + g.ox) + 0.5f) * cell, ((float)(y + g.oy) + 0.5f) * cell, ((float)(z + g.oz) + 0.5f) * cell));
		g.set_n(i, k < 0 ? -n : n);
	}
	return g.get_n(i);
}

void FigureSculptor::run(const Op &o, int number) {
	Grid &g = grids[o.bone];
	if (!g.used) {
		return;
	}
	Vector3 lo, hi;
	bounds(o, lo, hi);
	float cell = 1.0f / (float)res;
	float margin = cell;
	if (o.mode == M_ADD) {
		margin = o.prim == P_TUBE && o.k < 0.3f ? 0.3f : std::max(o.k, 0.7f);
	} else if (o.mode == M_CUT) {
		margin = std::max(o.k, cell);
	}
	margin += std::fabs(o.pdepth);
	// a pattern only matters where it can be seen: not deeper than a few cells under the surface
	float deep = o.mode == M_ADD || o.mode == M_FILL ? -4.0f * cell - std::fabs(o.pdepth) : -FAR_D;
	float reach = o.thick + std::fabs(o.pdepth) + 2.0f * cell;
	// Which planes of cells this shape is cut off at: a loft's two ends, the sides of an upright box laid on as cloth.
	int cut[3][2] = { { NONE, NONE }, { NONE, NONE }, { NONE, NONE } };
	if (o.prim == P_LOFT && o.k <= 0.0f && (o.mode == M_ADD || o.mode == M_SHELL || o.mode == M_FILL)) {
		int ax = (int)o.p[0] == 0 ? 1 : ((int)o.p[0] == 1 ? 2 : 0);
		cut[ax][0] = (int)std::lround(o.p[2] * res);
		cut[ax][1] = (int)std::lround(o.p[2 + ((o.n - 2) / 5 - 1) * 5] * res);
	} else if (o.prim == P_BOX && !o.rot && (o.mode == M_SHELL || (o.mode == M_ADD && o.k <= 0.0f && o.p[9] <= 0.0f))) {
		for (int a = 0; a < 3; a++) {
			cut[a][0] = (int)std::lround((o.p[a] - o.p[3 + a]) * res);
			cut[a][1] = (int)std::lround((o.p[a] + o.p[3 + a]) * res);
		}
	}
	float buried = o.mode == M_ADD ? -1.5f - o.k : (o.mode == M_PAINT ? -4.0f * cell : -FAR_D * 2.0f);
	int x0 = std::max((int)std::floor((lo.x - margin) * res) - g.ox, 0), x1 = std::min((int)std::ceil((hi.x + margin) * res) - g.ox, g.sx);
	int y0 = std::max((int)std::floor((lo.y - margin) * res) - g.oy, 0), y1 = std::min((int)std::ceil((hi.y + margin) * res) - g.oy, g.sy);
	int z0 = std::max((int)std::floor((lo.z - margin) * res) - g.oz, 0), z1 = std::min((int)std::ceil((hi.z + margin) * res) - g.oz, g.sz);
	if (o.mode == M_FILL && o.only >= 0) {
		// under a step in one stuff (a lock that stands over the hair below it) the same stuff comes down flush: no shadowed slit
		const uint8_t of = (uint8_t)(o.only + 1);
		for (int y = std::min(y1, g.sy - 1) - 1; y >= y0; y--) {
			for (int z = std::max(z0, 1); z < std::min(z1, g.sz - 1); z++) {
				for (int x = std::max(x0, 1); x < std::min(x1, g.sx - 1); x++) {
					const size_t i = g.at(x, y, z), up = g.at(x, y + 1, z);
					const float wx = ((float)(x + g.ox) + 0.5f) * cell, wz = ((float)(z + g.oz) + 0.5f) * cell;
					if (g.mat[i] || g.mat[up] != of || (g.mat[g.at(x, y, z + (wz > 0.0f ? -1 : 1))] != of && g.mat[g.at(x + (wx > 0.0f ? -1 : 1), y, z)] != of)) {
						continue;
					}
					g.mat[i] = of;
					g.lvl[i] = g.lvl[up];
					g.rim[i] = 0;
					g.d[i] = std::min(g.d[up], -0.3f * cell);
					g.set_n(i, norm(g, up));
				}
			}
		}
		return;
	}
	// Most of a shape's box is far outside it. Blocks of cells whose middle lies further off than the block is wide are left
	// alone, by how fast this shape's distance can fall (`steep`: a cone's or a section's sides count with it).
	const int B = 4;
	const float steep = slope(o), wide = std::sqrt(3.0f) * 0.5f * (float)(B - 1) * cell * steep;
	const int nbx = (std::max(x1 - x0, 0) + B - 1) / B, nbz = (std::max(z1 - z0, 0) + B - 1) / B;
	std::vector<uint8_t> out_of((size_t)nbx * nbz, 0);
	for (int y = y0; y < y1; y++) {
		if ((y - y0) % B == 0) {
			for (int bz = 0; bz < nbz; bz++) {
				for (int bx = 0; bx < nbx; bx++) {
					const Vector3 mid(((float)(x0 + bx * B + g.ox) + 0.5f * B) * cell, ((float)(y + g.oy) + 0.5f * B) * cell, ((float)(z0 + bz * B + g.oz) + 0.5f * B) * cell);
					float al, cp;
					out_of[(size_t)bz * nbx + bx] = prim(o, mid, al, cp) > margin + wide + 0.001f;
				}
			}
		}
		for (int z = z0; z < z1; z++) {
			const uint8_t *skip = out_of.data() + (size_t)((z - z0) / B) * nbx;
			for (int x = x0; x < x1; x++) {
				if (skip[(x - x0) / B]) {
					x += B - 1 - (x - x0) % B;
					continue;
				}
				size_t i = g.at(x, y, z);
				if (o.mode == M_PAINT && (!g.mat[i] || (o.only >= 0 && g.mat[i] != o.only + 1))) {
					continue;
				}
				// a cut through one thing only (hair under a hat) leaves the rest, and the air, as they are
				if (o.mode == M_CUT && o.only >= 0 && g.mat[i] != o.only + 1) {
					continue;
				}
				if (o.mode == M_FILL && g.mat[i]) {
					continue;
				}
				// what is buried, or out of a cloth's reach, changes nothing anyone sees
				float was = g.d[i];
				if (o.mode == M_SHELL ? was >= reach : was < buried) {
					continue;
				}
				// a cut also moves the air beside what it takes away, or the next cloth would be laid on something gone
				if (o.mode == M_CUT && !g.mat[i] && was >= 2.0f) {
					continue;
				}
				Vector3 p(((float)(x + g.ox) + 0.5f) * cell, ((float)(y + g.oy) + 0.5f) * cell, ((float)(z + g.oz) + 0.5f) * cell);
				float along, cap;
				float di = prim(o, p, along, cap);
				if (di > margin) {
					continue;
				}
				float pv = 0.0f;
				if (o.pat != T_NONE && di > deep) {
					pv = pattern(o, p, along);
					di += pv * o.pdepth;
					// pleats ripple the cloth, not the line it was cut along
					di = std::max(di, cap);
				}
				int lv = (int)std::lround((o.shade + pv * o.pshade) * 16.0f);
				lv = std::max(-120, std::min(120, lv));
				int mat = (o.mat2 >= 0 && pv > 0.5f) ? o.mat2 : o.mat;
				float d0 = g.d[i];
				const float rind = -2.5f * cell;
				uint8_t rim = 0;
				const int own[3] = { x + g.ox, y + g.oy, z + g.oz };
				for (int a = 0; a < 3; a++) {
					rim |= (own[a] == cut[a][0] ? 1 : 0) << (2 * a);
					rim |= (own[a] + 1 == cut[a][1] ? 2 : 0) << (2 * a);
				}
				switch (o.mode) {
					case M_ADD:
					case M_FILL: {
						float dn = std::min(d0, di);
						float bevel = o.k > 0.0f ? (d0 + di) * 0.7071f - o.k * 0.25f : FAR_D; // two shapes join in a plane of their own
						if (o.soft && o.k > 0.0f) {
							const float h = std::max(o.k - std::fabs(d0 - di), 0.0f) / o.k; // or run into each other
							bevel = h > 0.0f ? dn - h * h * o.k * 0.25f : FAR_D;
						}
						if (std::min(dn, bevel) > rind && std::min(dn, bevel) < 1.0f) {
							if (bevel < dn) {
								Vector3 n = facing(o, p) + norm(g, i);
								g.set_n(i, n.length_squared() > 1e-4f ? n.normalized() : n);
							} else if (di <= d0) {
								if (number > 0) {
									g.by[i] = (int16_t)number;
								} else {
									g.set_n(i, facing(o, p));
								}
							}
						}
						dn = std::min(dn, std::max(bevel, dn - o.k * 0.5f));
						g.d[i] = dn;
						if (dn < 0.0f && (di <= d0 || !g.mat[i])) {
							g.mat[i] = (uint8_t)(mat + 1);
							g.lvl[i] = (int8_t)lv;
							g.rim[i] = rim;
						}
						break;
					}
					case M_CUT: {
						float dn = std::max(d0, -di);
						float bevel = o.k > 0.0f ? (d0 - di) * 0.7071f + o.k * 0.25f : -FAR_D;
						if (o.soft && o.k > 0.0f) {
							const float h = std::max(o.k - std::fabs(d0 + di), 0.0f) / o.k;
							bevel = h > 0.0f ? dn + h * h * o.k * 0.25f : -FAR_D;
						}
						if (bevel > dn) {
							Vector3 n = norm(g, i) - facing(o, p);
							g.set_n(i, n.length_squared() > 1e-4f ? n.normalized() : n);
							dn = bevel;
						} else if (-di >= d0 && di > rind && dn > rind) {
							if (number > 0) {
								g.by[i] = (int16_t)-number;
							} else {
								g.set_n(i, -facing(o, p));
							}
						}
						g.d[i] = dn;
						if (!g.mat[i]) {
							break;
						}
						if (dn >= 0.0f) {
							g.mat[i] = 0;
							g.lvl[i] = 0;
						} else if (o.mat >= 0 && di < cell * 1.3f && d0 < -0.6f * cell) {
							// only what was inside takes the new colour: the cloth keeps its face right up to the edge
							g.mat[i] = (uint8_t)(mat + 1);
							g.lvl[i] = (int8_t)lv;
						}
						break;
					}
					case M_PAINT:
						if (di < 0.0f) {
							if (o.mat >= 0) {
								g.mat[i] = (uint8_t)(mat + 1);
								g.lvl[i] = (int8_t)lv;
							} else {
								g.lvl[i] = (int8_t)std::max(-120, std::min(120, (int)g.lvl[i] + lv));
							}
						}
						break;
					case M_SHELL: {
						// cloth: everything within `thick` of what is there already, inside the primitive
						if (o.only >= 0 && g.mat[i] && g.mat[i] != o.only + 1) {
							break;
						}
						// the cut edge of the cloth is part of the field too, so it is drawn as the line it is
						float dn = std::max(d0 - o.thick + pv * o.pdepth, di);
						if (dn < 0.0f) {
							g.mat[i] = (uint8_t)(mat + 1);
							g.lvl[i] = (int8_t)lv;
							g.rim[i] = rim;
						}
						g.d[i] = std::min(d0, dn);
						break;
					}
				}
			}
		}
	}
}

static inline void decode(float c, int &mat, int &lvl, int &h) {
	int v = (int)c - 1;
	mat = v & 255;
	lvl = ((v >> 8) & 255) - 128;
	h = (v >> 16) - 1;
}

// Pixel art pressed onto a surface: dir, u0, v_top, cell, cols, rows, wmin, wmax, then codes row by row from the top.
// Code 0 leaves the cell; else 1 + material + 256 * (shade + 128) + 65536 * (height + 1): height -1 carved, 0 flush, 1 proud.
void FigureSculptor::stamp(const Op &o) {
	Grid &g = grids[o.bone];
	const float *q = o.p;
	if (!g.used || o.n < 8) {
		return;
	}
	int dir = (int)q[0];
	float u0 = q[1], v0 = q[2], cs = q[3];
	int cols = (int)q[4], rows = (int)q[5];
	float wmin = q[6], wmax = q[7];
	if (o.n < 8 + cols * rows) {
		return;
	}
	float cell = 1.0f / (float)res;
	bool zdir = dir < 2;
	int sgn = (dir & 1) ? -1 : 1;
	int nu = zdir ? g.sx : g.sz, nw = zdir ? g.sz : g.sx;
	int ou = zdir ? g.ox : g.oz, ow = zdir ? g.oz : g.ox;
	for (int y = 0; y < g.sy; y++) {
		int j = (int)std::floor((v0 - ((float)(y + g.oy) + 0.5f) * cell) / cs);
		if (j < 0 || j >= rows) {
			continue;
		}
		for (int a = 0; a < nu; a++) {
			int i = (int)std::floor((((float)(a + ou) + 0.5f) * cell - u0) / cs);
			if (i < 0 || i >= cols) {
				continue;
			}
			float c = q[8 + j * cols + i];
			if (c < 1.0f) {
				continue;
			}
			int mat, lvl, h;
			decode(c, mat, lvl, h);
			for (int s = 0; s < nw; s++) {
				int w = sgn > 0 ? nw - 1 - s : s;
				float wp = ((float)(w + ow) + 0.5f) * cell;
				if (wp < wmin || wp > wmax) {
					continue;
				}
				int x = zdir ? a : w, z = zdir ? w : a;
				size_t at = g.at(x, y, z);
				if (!g.mat[at]) {
					continue;
				}
				int xf = zdir ? x : x + sgn, zf = zdir ? z + sgn : z;
				int xb = zdir ? x : x - sgn, zb = zdir ? z - sgn : z;
				size_t k = at;
				if (h > 0 && g.in(xf, y, zf)) {
					k = g.at(xf, y, zf);
					g.d[k] = std::min(g.d[k], -0.5f * cell);
					g.set_n(k, norm(g, at));
				} else if (h < 0 && g.get(xb, y, zb)) {
					g.mat[at] = 0;
					g.d[at] = 0.5f * cell;
					k = g.at(xb, y, zb);
				}
				g.mat[k] = (uint8_t)(mat + 1);
				g.lvl[k] = (int8_t)lvl;
				break;
			}
		}
	}
}

// A window in the front of a bone that interchangeable plates fill (mouth shapes, brows):
// id, u0, v_top, cell, cols, rows, depth, wmin, then the materials that belong to the face: where hair, a beard or a
// hat lies in front, the window stays shut.
void FigureSculptor::region(const Op &o) {
	Grid &g = grids[o.bone];
	const float *q = o.p;
	int id = (int)q[0];
	if (id < 0 || id > 31 || !g.used || o.n < 8) {
		return;
	}
	if ((int)regions.size() <= id) {
		regions.resize((size_t)id + 1);
	}
	Region &r = regions[id];
	r = Region();
	r.bone = o.bone;
	r.u0 = q[1];
	r.v0 = q[2];
	r.cs = q[3];
	r.cols = (int)q[4];
	r.rows = (int)q[5];
	r.depth = std::max(1, (int)q[6]);
	r.x0 = (int)std::ceil(r.u0 * res - 0.5f);
	r.w = (int)std::ceil((r.u0 + r.cols * r.cs) * res - 0.5f) - r.x0;
	r.y0 = (int)std::ceil((r.v0 - r.rows * r.cs) * res - 0.5f);
	r.h = (int)std::ceil(r.v0 * res - 0.5f) - r.y0;
	r.zs.assign((size_t)(r.w * r.h), NONE);
	r.d.assign((size_t)(r.w * r.h * r.depth), -0.5f / (float)res);
	r.mat.assign((size_t)(r.w * r.h), 0);
	r.lvl.assign((size_t)(r.w * r.h), 0);
	r.nr.assign((size_t)(r.w * r.h), Vector3());
	for (int b = 0; b < r.h; b++) {
		for (int a = 0; a < r.w; a++) {
			int x = r.x0 + a - g.ox, y = r.y0 + b - g.oy;
			if (x < 0 || y < 0 || x >= g.sx || y >= g.sy) {
				continue;
			}
			for (int z = g.sz - 1; z >= 0; z--) {
				if (((float)(z + g.oz) + 0.5f) / (float)res < q[7]) {
					break;
				}
				size_t i = g.at(x, y, z);
				if (!g.mat[i]) {
					continue;
				}
				bool own = o.n <= 8;
				for (int e = 8; e < o.n && !own; e++) {
					own = g.mat[i] == (int)q[e] + 1;
				}
				if (!own) {
					break;
				}
				size_t k = (size_t)(b * r.w + a);
				r.zs[k] = z + g.oz;
				r.mat[k] = g.mat[i];
				r.lvl[k] = g.lvl[i];
				r.nr[k] = norm(g, i);
				for (int e = 0; e < r.depth && z - e >= 0; e++) {
					size_t j = g.at(x, y, z - e);
					r.d[k * r.depth + e] = g.d[j];
					g.mat[j] = 0;
					g.d[j] = 0.5f / (float)res;
				}
				int zb = z - r.depth;
				if (zb >= 0) {
					size_t j = g.at(x, y, zb);
					if (!g.mat[j]) {
						g.mat[j] = r.mat[k];
						g.lvl[j] = r.lvl[k];
						g.d[j] = -0.1f;
						g.set_n(j, r.nr[k]);
					}
				}
				break;
			}
		}
	}
}

// One filling of a window: region id, then codes row by row from the top (0 = the window's own surface).
void FigureSculptor::plate(const Op &o) {
	const float *q = o.p;
	int id = (int)q[0];
	if (id < 0 || id >= (int)regions.size()) {
		return;
	}
	const Region &r = regions[id];
	if (r.w <= 0 || o.n < 1 + r.cols * r.rows) {
		return;
	}
	Grid &g = grids[o.bone];
	if (!g.used) {
		// one grid for every window, since a set of eyes or brows fills two of them
		int lo[3] = { INT_MAX, INT_MAX, INT_MAX }, hi[3] = { INT_MIN, INT_MIN, INT_MIN };
		for (const Region &e : regions) {
			for (size_t k = 0; k < e.zs.size(); k++) {
				if (e.zs[k] == NONE) {
					continue;
				}
				int c[3] = { e.x0 + (int)k % e.w, e.y0 + (int)k / e.w, e.zs[k] };
				for (int d = 0; d < 3; d++) {
					lo[d] = std::min(lo[d], c[d] - (d == 2 ? e.depth : 0));
					hi[d] = std::max(hi[d], c[d]);
				}
			}
		}
		if (hi[0] < lo[0]) {
			return;
		}
		g.used = true;
		g.ox = lo[0] - 1;
		g.oy = lo[1] - 1;
		g.oz = lo[2] - 1;
		g.sx = hi[0] - lo[0] + 3;
		g.sy = hi[1] - lo[1] + 3;
		g.sz = hi[2] - lo[2] + 4;
		size_t n = (size_t)g.sx * g.sy * g.sz;
		g.d.assign(n, FAR_D);
		g.mat.assign(n, 0);
		g.lvl.assign(n, 0);
		g.nr.assign(n * 3, 0);
	}
	float cell = 1.0f / (float)res;
	for (int b = 0; b < r.h; b++) {
		for (int a = 0; a < r.w; a++) {
			size_t k = (size_t)(b * r.w + a);
			if (r.zs[k] == NONE) {
				continue;
			}
			int i = (int)std::floor((((float)(r.x0 + a) + 0.5f) * cell - r.u0) / r.cs);
			int j = (int)std::floor((r.v0 - ((float)(r.y0 + b) + 0.5f) * cell) / r.cs);
			if (i < 0 || j < 0 || i >= r.cols || j >= r.rows) {
				continue;
			}
			float c = q[1 + j * r.cols + i];
			int mat = r.mat[k] - 1, lvl = r.lvl[k], h = 0;
			if (c >= 1.0f) {
				decode(c, mat, lvl, h);
			}
			int x = r.x0 + a - g.ox, y = r.y0 + b - g.oy, z = r.zs[k] - g.oz;
			for (int e = -h; e < r.depth; e++) {
				if (!g.in(x, y, z - e)) {
					continue;
				}
				size_t t = g.at(x, y, z - e);
				g.mat[t] = (uint8_t)(mat + 1);
				g.lvl[t] = (int8_t)lvl;
				// what is drawn on the face looks out of it: an eye is one clean mark, whatever planes it lies across
				g.set_n(t, c >= 1.0f ? Vector3(0.0f, 0.1f, 0.995f) : r.nr[k]);
				// on the face's own curve, so a painted eye lies in the cheek it was painted on
				g.d[t] = e >= 0 ? r.d[k * r.depth + e] : -0.3f * cell;
			}
		}
	}
}

int FigureSculptor::read(const PackedFloat32Array &ops, std::vector<Op> &list) const {
	const float *f = ops.ptr();
	int64_t n = ops.size(), at = 0;
	int top = 0;
	while (at + HEADER <= n) {
		const float *h = f + at;
		Op o;
		o.prim = (int)h[H_PRIM];
		o.bone = (int)h[H_BONE];
		o.mat = (int)h[H_MAT];
		o.mode = (int)h[H_MODE];
		o.k = h[H_BLEND];
		o.shade = h[H_SHADE];
		o.pat = (int)h[H_PAT];
		o.pfreq = h[H_PFREQ];
		o.pshade = h[H_PSHADE];
		o.pdepth = h[H_PDEPTH];
		o.only = (int)h[H_ONLY];
		o.thick = h[H_THICK];
		o.mat2 = (int)h[H_MAT2];
		o.n = (int)h[H_COUNT];
		at += HEADER;
		if (o.n < 0 || at + o.n > n) {
			break;
		}
		o.p = f + at;
		at += o.n;
		o.soft = o.bone == 2 && round_head && (o.mat < 0 || o.mat >= (int)mats.size() || mats[o.mat].surface != 4.0f);
		if (o.bone < 0 || o.bone > 127) {
			continue;
		}
		if (o.prim == P_ELL || o.prim == P_BOX) {
			float rx = o.p[6], ry = o.p[7], rz = o.p[8];
			o.rot = rx != 0.0f || ry != 0.0f || rz != 0.0f;
			float cx = std::cos(rx), sx = std::sin(rx), cy = std::cos(ry), sy = std::sin(ry), cz = std::cos(rz), sz = std::sin(rz);
			// R = Ry * Rx * Rz (Godot's YXZ); stored transposed = inverse
			float R[9] = { cy * cz + sy * sx * sz, -cy * sz + sy * sx * cz, sy * cx, cx * sz, cx * cz, -sx, -sy * cz + cy * sx * sz, sy * sz + cy * sx * cz, cy * cx };
			for (int a = 0; a < 3; a++) {
				for (int b = 0; b < 3; b++) {
					o.m[a * 3 + b] = R[b * 3 + a];
				}
			}
		}
		top = std::max(top, o.bone + 1);
		list.push_back(o);
	}
	return top;
}

// Grids for the bones these shapes are on, as large as the shapes; a bone that stands already keeps the one it has.
void FigureSculptor::make_room(const std::vector<Op> &list) {
	const int top = (int)grids.size();
	std::vector<Vector3> lo((size_t)top, Vector3(FAR_D, FAR_D, FAR_D)), hi((size_t)top, Vector3(-FAR_D, -FAR_D, -FAR_D));
	for (const Op &o : list) {
		if (o.prim > P_TUBE || o.mode == M_CUT || o.mode == M_PAINT) {
			continue;
		}
		Vector3 a, b;
		bounds(o, a, b);
		float m = std::fabs(o.pdepth);
		if (o.mode == M_SHELL) {
			// a shell only grows what is there: never past the bone's own box plus its thickness
			if (lo[o.bone].x > hi[o.bone].x) {
				continue;
			}
			float t = o.thick + m;
			for (int c = 0; c < 3; c++) {
				a[c] = std::max(a[c], lo[o.bone][c] - t);
				b[c] = std::min(b[c], hi[o.bone][c] + t);
			}
			m = 0.0f;
		} else {
			m += o.k * 0.25f;
		}
		for (int c = 0; c < 3; c++) {
			lo[o.bone][c] = std::min(lo[o.bone][c], a[c] - m);
			hi[o.bone][c] = std::max(hi[o.bone][c], b[c] + m);
		}
	}
	for (int b = 0; b < top; b++) {
		if (grids[b].used || lo[b].x > hi[b].x) {
			continue;
		}
		Grid &g = grids[b];
		g.used = true;
		g.ox = (int)std::floor(lo[b].x * res) - 2;
		g.oy = (int)std::floor(lo[b].y * res) - 2;
		g.oz = (int)std::floor(lo[b].z * res) - 2;
		g.sx = (int)std::ceil(hi[b].x * res) + 2 - g.ox;
		g.sy = (int)std::ceil(hi[b].y * res) + 2 - g.oy;
		g.sz = (int)std::ceil(hi[b].z * res) + 2 - g.oz;
		size_t c = (size_t)g.sx * g.sy * g.sz;
		if (c > 4000000) {
			g = Grid();
			continue;
		}
		g.d.assign(c, FAR_D);
		g.mat.assign(c, 0);
		g.lvl.assign(c, 0);
		g.nr.assign(c * 3, 0);
		g.rim.assign(c, 0);
		if (list.size() < 32000) {
			g.by.assign(c, 0);
		}
	}
}

// More of the same on a figure that stands already: the painted face of the far meshes, a tool laid against the back.
void FigureSculptor::add(const PackedFloat32Array &ops) {
	std::vector<Op> list;
	const int top = read(ops, list);
	if (top > (int)grids.size()) {
		grids.resize((size_t)top);
	}
	make_room(list);
	for (Grid &g : grids) {
		std::vector<int16_t>().swap(g.by); // (these are not of the list the figure was carved from)
	}
	for (const Op &o : list) {
		if (o.bone < (int)grids.size()) {
			if (o.prim == P_STAMP) {
				stamp(o);
			} else if (o.prim < P_STAMP) {
				run(o, 0);
			}
		}
	}
}

int FigureSculptor::sculpt(const PackedFloat32Array &ops, int p_res) {
	res = std::max(1, std::min(p_res, 8));
	regions.clear();
	std::vector<Op> list;
	const int top = read(ops, list);
	grids.assign((size_t)top, Grid());
	make_room(list);
	live = &list;
	int number = 0;
	for (const Op &o : list) {
		number++;
		if (o.prim == P_STAMP) {
			stamp(o);
		} else if (o.prim == P_REGION) {
			region(o);
		} else if (o.prim == P_PLATE) {
			plate(o);
		} else {
			run(o, grids[o.bone].by.empty() ? 0 : number);
		}
	}
	// a cell that touches no other is a crumb of two shapes joining, not a part of anybody
	for (Grid &g : grids) {
		for (int y = 1; y + 1 < g.sy; y++) {
			for (int z = 1; z + 1 < g.sz; z++) {
				for (int x = 1; x + 1 < g.sx; x++) {
					size_t i = g.at(x, y, z), sy = (size_t)g.sx * g.sz;
					if (g.mat[i] && !g.mat[i - 1] && !g.mat[i + 1] && !g.mat[i - g.sx] && !g.mat[i + g.sx] && !g.mat[i - sy] && !g.mat[i + sy]) {
						g.mat[i] = 0;
						g.lvl[i] = 0;
						g.d[i] = std::max(g.d[i], 0.02f);
					}
				}
			}
		}
	}
	// The directions still owed, where a cell has a side to the air: the others are never drawn.
	for (Grid &g : grids) {
		if (!g.used || g.by.empty()) {
			continue;
		}
		size_t i = 0;
		for (int y = 0; y < g.sy; y++) {
			for (int z = 0; z < g.sz; z++) {
				for (int x = 0; x < g.sx; x++, i++) {
					if (g.by[i] && g.mat[i] && (!g.get(x + 1, y, z) || !g.get(x - 1, y, z) || !g.get(x, y + 1, z) || !g.get(x, y - 1, z) || !g.get(x, y, z + 1) || !g.get(x, y, z - 1))) {
						norm(g, i);
					}
				}
			}
		}
		std::vector<int16_t>().swap(g.by);
	}
	live = nullptr;
	int total = 0;
	for (Grid &g : grids) {
		for (uint8_t m : g.mat) {
			total += m != 0;
		}
	}
	return total;
}

// ---------- coarser cells for distance ----------

FigureSculptor::Grid FigureSculptor::downsample(const Grid &g, int f) {
	Grid o;
	if (!g.used) {
		return o;
	}
	auto fl = [f](int a) { return a >= 0 ? a / f : -((-a + f - 1) / f); };
	o.used = true;
	o.ox = fl(g.ox) - 1;
	o.oy = fl(g.oy) - 1;
	o.oz = fl(g.oz) - 1;
	o.sx = fl(g.ox + g.sx) + 2 - o.ox;
	o.sy = fl(g.oy + g.sy) + 2 - o.oy;
	o.sz = fl(g.oz + g.sz) + 2 - o.oz;
	o.mat.assign((size_t)o.sx * o.sy * o.sz, 0);
	o.lvl.assign(o.mat.size(), 0);
	o.nr.assign(o.mat.size() * 3, 0);
	o.d.assign(o.mat.size(), FAR_D);
	int need = std::max(1, (f * f * f * 4) / 10);
	for (int y = 0; y < o.sy; y++) {
		for (int z = 0; z < o.sz; z++) {
			for (int x = 0; x < o.sx; x++) {
				int bx = (x + o.ox) * f - g.ox, by = (y + o.oy) * f - g.oy, bz = (z + o.oz) * f - g.oz;
				int solid = 0, ids[8], cnt[8], lv[8], k = 0;
				Vector3 way;
				for (int c = 0; c < f; c++) {
					for (int b = 0; b < f; b++) {
						for (int a = 0; a < f; a++) {
							int xx = bx + a, yy = by + c, zz = bz + b;
							uint8_t m = g.get(xx, yy, zz);
							if (!m) {
								continue;
							}
							solid++;
							bool open = !g.get(xx + 1, yy, zz) || !g.get(xx - 1, yy, zz) || !g.get(xx, yy + 1, zz) || !g.get(xx, yy - 1, zz) || !g.get(xx, yy, zz + 1) || !g.get(xx, yy, zz - 1);
							int w = open ? 4 : 1, e = 0;
							if (open) {
								way += g.get_n(g.at(xx, yy, zz));
							}
							while (e < k && ids[e] != m) {
								e++;
							}
							if (e == k) {
								if (k == 8) {
									continue;
								}
								ids[k] = m;
								cnt[k] = 0;
								lv[k] = 0;
								k++;
							}
							cnt[e] += w;
							lv[e] += w * g.lvl[g.at(xx, yy, zz)];
						}
					}
				}
				float field = 0.0f;
				for (int c = 0; c < f; c++) {
					for (int b = 0; b < f; b++) {
						for (int a = 0; a < f; a++) {
							int xx = bx + a, yy = by + c, zz = bz + b;
							field += g.in(xx, yy, zz) ? clampf(g.d[g.at(xx, yy, zz)], -1.0f, 1.0f) : 1.0f;
						}
					}
				}
				o.d[o.at(x, y, z)] = field / (float)(f * f * f);
				if (solid < need) {
					continue;
				}
				int e = 0;
				for (int q = 1; q < k; q++) {
					if (cnt[q] > cnt[e]) {
						e = q;
					}
				}
				size_t i = o.at(x, y, z);
				o.mat[i] = (uint8_t)ids[e];
				o.lvl[i] = (int8_t)(lv[e] / cnt[e]);
				o.set_n(i, way.length_squared() > 0.01f ? way.normalized() : Vector3());
			}
		}
	}
	return o;
}

// ---------- meshing: form shade per cell, faces merged by colour ----------

struct FigureSculptor::Out {
	std::vector<Vector3> v, n;
	std::vector<Color> c;
	std::vector<Vector2> uv;
	std::vector<int32_t> idx, bones;
	std::vector<float> weights;
};

// Whose a corner is: its own bone's, or shared with one that sways with it (hair, a beard, a cloak, the jaw under a mouth
// that opens): a rule gives up to its most of a corner to the second bone, by how far along an axis it hangs.
void FigureSculptor::hang(int bone, int mat, const Vector3 &p, Out &out) const {
	int to[4] = { bone, 0, 0, 0 };
	float w[4] = { 1.0f, 0.0f, 0.0f, 0.0f };
	if (bone == skirt) {
		const int PANELS = 8;
		float a = std::atan2(p.x, p.z - skirt_z) / 6.2831853f * (float)PANELS;
		a = a < 0.0f ? a + (float)PANELS : a;
		const int i = (int)std::floor(a) % PANELS, j = (i + 1) % PANELS;
		float u = a - std::floor(a);
		u = u * u * (3.0f - 2.0f * u);
		const float top = clampf((p.y - skirt_waist) / 0.03f, 0.0f, 1.0f); // over the belt it is the hips' own
		if (top > 0.0f) {
			to[0] = 0;
			w[0] = top;
			to[1] = skirt_first + i;
			w[1] = (1.0f - top) * (1.0f - u);
			to[2] = skirt_first + j;
			w[2] = (1.0f - top) * u;
		} else {
			const float low = clampf((skirt_ring + 0.03f - p.y) / 0.06f, 0.0f, 1.0f);
			const float last = skirt_third < 0 ? 0.0f : clampf((skirt_ring2 + 0.03f - p.y) / 0.06f, 0.0f, 1.0f); // the third fold's (the two bends lie further apart than either is long)
			if (last > 0.0f) {
				to[0] = skirt_first + PANELS + i;
				to[1] = skirt_first + PANELS + j;
				to[2] = skirt_third + i;
				to[3] = skirt_third + j;
				w[0] = (1.0f - last) * (1.0f - u);
				w[1] = (1.0f - last) * u;
				w[2] = last * (1.0f - u);
				w[3] = last * u;
			}
			const int k[4] = { i, j, PANELS + i, PANELS + j };
			const float q[4] = { (1.0f - low) * (1.0f - u), (1.0f - low) * u, low * (1.0f - u), low * u };
			for (int e = 0; e < 4 && last <= 0.0f; e++) {
				to[e] = skirt_first + k[e];
				w[e] = q[e];
			}
		}
		for (int e = 0; e < 4; e++) {
			out.bones.push_back(to[e]);
			out.weights.push_back(w[e]);
		}
		return;
	}
	int n = 1;
	for (const Sway &s : sways) {
		if (s.bone != bone || (s.mat >= 0 && s.mat != mat) || n == 4) {
			continue;
		}
		float k = clampf((p[s.axis] - s.from) / (s.to - s.from), 0.0f, 1.0f);
		k = k * k * (3.0f - 2.0f * k) * s.most;
		for (int a = 0; a < 3 && k > 0.0f; a++) {
			if (p[a] < s.lo[a] || p[a] > s.hi[a]) {
				k = 0.0f;
			}
		}
		if (s.fade > 0.0f && k > 0.0f) { // and dies out toward the sides of its box
			for (int a = 0; a < 3; a++) {
				if (a != s.axis) {
					k *= clampf(std::min(p[a] - s.lo[a], s.hi[a] - p[a]) / s.fade, 0.0f, 1.0f);
				}
			}
		}
		if (k > 0.004f) {
			to[n] = s.with;
			w[n++] = k;
		}
	}
	float sum = 0.0f;
	for (int i = 1; i < n; i++) {
		sum += w[i];
	}
	const float cut = sum > 1.0f ? 1.0f / sum : 1.0f;
	for (int i = 1; i < n; i++) {
		w[i] *= cut;
	}
	w[0] = 1.0f - std::min(sum, 1.0f);
	for (int i = 0; i < 4; i++) {
		out.bones.push_back(to[i]);
		out.weights.push_back(w[i]);
	}
}

void FigureSculptor::set_sways(const PackedFloat32Array &rows) {
	sways.clear();
	for (int64_t i = 0; i + 14 <= rows.size(); i += 14) {
		const float *q = rows.ptr() + i;
		Sway s;
		s.bone = (int)q[0];
		s.with = (int)q[1];
		s.mat = (int)q[2];
		s.axis = std::max(0, std::min(2, (int)q[3]));
		s.from = q[4];
		s.to = q[5] == q[4] ? q[4] + 1e-4f : q[5];
		s.most = q[6];
		s.lo = Vector3(q[7], q[8], q[9]);
		s.hi = Vector3(q[10], q[11], q[12]);
		s.fade = q[13];
		sways.push_back(s);
	}
}

struct Dirs {
	int d[26][3];
	float l[26];
	Dirs() {
		int k = 0;
		for (int a = -1; a <= 1; a++) {
			for (int b = -1; b <= 1; b++) {
				for (int c = -1; c <= 1; c++) {
					if (!a && !b && !c) {
						continue;
					}
					d[k][0] = a;
					d[k][1] = b;
					d[k][2] = c;
					l[k] = 1.0f / std::sqrt((float)(a * a + b * b + c * c));
					k++;
				}
			}
		}
	}
};
static const Dirs DIRS;

// The space the whole figure fills, so that a seam between two bones is shaded as the one surface it is, an armpit is
// dark and a thigh is darker under a skirt. A margin as wide as the far reach spares every sample a bounds test.
struct FigureSculptor::Space {
	int ox = 0, oy = 0, oz = 0, sx = 0, sy = 0, sz = 0, pad = 0;
	std::vector<uint8_t> o;
	void grow(const Grid &g, bool first) {
		if (first) {
			ox = g.ox, oy = g.oy, oz = g.oz, sx = g.ox + g.sx, sy = g.oy + g.sy, sz = g.oz + g.sz; // as ends for now
			return;
		}
		ox = std::min(ox, g.ox);
		oy = std::min(oy, g.oy);
		oz = std::min(oz, g.oz);
		sx = std::max(sx, g.ox + g.sx);
		sy = std::max(sy, g.oy + g.sy);
		sz = std::max(sz, g.oz + g.sz);
	}
	void done(int p) {
		pad = p;
		sx += p - ox + p;
		sy += p - oy + p;
		sz += p - oz + p;
		ox -= p;
		oy -= p;
		oz -= p;
		o.assign((size_t)sx * sy * sz, 0);
	}
	size_t at(int x, int y, int z) const { return (size_t)(x - ox) + (size_t)sx * ((size_t)(z - oz) + (size_t)sz * (size_t)(y - oy)); }
	void add(const Grid &g) {
		for (int y = 0; y < g.sy; y++) {
			for (int z = 0; z < g.sz; z++) {
				const uint8_t *from = &g.mat[g.at(0, y, z)];
				uint8_t *to = &o[at(g.ox, g.oy + y, g.oz + z)];
				for (int x = 0; x < g.sx; x++) {
					to[x] |= from[x] != 0;
				}
			}
		}
	}
};

void FigureSculptor::mesh(const Grid &g, int cell_res, const Vector3 &joint, int bone, const Space &all, const std::vector<const Grid *> &lay, Out &out, bool skinned) const {
	if (!g.used || mats.empty()) {
		return;
	}
	// How open the air around each surface cell is, and which way: 26 directions at two reaches, in
	// the whole figure's space (how open) and in the bone's own (which faces there are).
	std::vector<uint16_t> tone(g.mat.size(), 0); // material << 8 | shade step
	std::vector<float> ao(g.mat.size(), NAN);
	std::vector<size_t> face;
	face.reserve(4096);
	int nr = std::max(1, cell_res / 2), fr = std::max(2, (cell_res * 5) / 4);
	int px = g.sx + 2 * fr, pz = g.sz + 2 * fr, py = g.sy + 2 * fr;
	std::vector<uint8_t> occ((size_t)px * py * pz, 0);
	for (int y = 0; y < g.sy; y++) {
		for (int z = 0; z < g.sz; z++) {
			const uint8_t *from = &g.mat[g.at(0, y, z)];
			uint8_t *to = &occ[(size_t)fr + (size_t)px * ((size_t)(z + fr) + (size_t)pz * (size_t)(y + fr))];
			for (int x = 0; x < g.sx; x++) {
				to[x] = from[x] != 0;
			}
		}
	}
	// Where the solid cells of each row lie: a grid is mostly air, and none of what follows has to ask the air.
	std::vector<int> r_lo((size_t)g.sy * g.sz, INT_MAX), r_hi(r_lo.size(), -1);
	int box_lo[3] = { INT_MAX, INT_MAX, INT_MAX }, box_hi[3] = { -1, -1, -1 };
	for (int y = 0; y < g.sy; y++) {
		for (int z = 0; z < g.sz; z++) {
			const uint8_t *q = &g.mat[g.at(0, y, z)];
			int a = 0, b = g.sx - 1;
			while (a < g.sx && !q[a]) {
				a++;
			}
			if (a == g.sx) {
				continue;
			}
			while (!q[b]) {
				b--;
			}
			const size_t k = (size_t)z + (size_t)g.sz * y;
			r_lo[k] = a;
			r_hi[k] = b;
			box_lo[0] = std::min(box_lo[0], a);
			box_hi[0] = std::max(box_hi[0], b);
			box_lo[1] = std::min(box_lo[1], y);
			box_hi[1] = y;
			box_lo[2] = std::min(box_lo[2], z);
			box_hi[2] = std::max(box_hi[2], z);
		}
	}
	if (box_hi[0] < 0) {
		return;
	}
	ptrdiff_t near_o[26], far_o[26];
	const ptrdiff_t row = px, slab = (ptrdiff_t)px * pz;
	for (int k = 0; k < 26; k++) {
		ptrdiff_t one = DIRS.d[k][0] + (ptrdiff_t)all.sx * DIRS.d[k][2] + (ptrdiff_t)all.sx * all.sz * DIRS.d[k][1];
		near_o[k] = one * nr;
		far_o[k] = one * fr;
	}
	for (int y = 0; y < g.sy; y++) {
		for (int z = 0; z < g.sz; z++) {
			for (int x = r_lo[(size_t)z + (size_t)g.sz * y]; x <= r_hi[(size_t)z + (size_t)g.sz * y]; x++) {
				size_t i = g.at(x, y, z);
				uint8_t m = g.mat[i];
				if (!m) {
					continue;
				}
				const uint8_t *c = &occ[(size_t)(x + fr) + (size_t)px * ((size_t)(z + fr) + (size_t)pz * (size_t)(y + fr))];
				if (c[1] && c[-1] && c[row] && c[-row] && c[slab] && c[-slab]) {
					continue;
				}
				float open = 0.0f;
				const uint8_t *ac = &all.o[all.at(x + g.ox, y + g.oy, z + g.oz)];
				for (int k = 0; k < 26; k++) {
					float w = (ac[near_o[k]] ? 0.0f : 0.6f) + (ac[far_o[k]] ? 0.0f : 0.4f);
					open += w;
				}
				open /= 26.0f;
				ao[i] = std::max(0.0f, 0.47f - open) * 4.0f;       // only what is truly sheltered: an armpit, under a hem, behind a collar
				face.push_back(i);
			}
		}
	}
	// The light on a plane is one light: each cell takes the mean of the surface round it, so rounding of the cells does
	// not show as blotches.
	{
		const ptrdiff_t gx = 1, gz = g.sx, gy = (ptrdiff_t)g.sx * g.sz;
		std::vector<float> next(ao.size(), NAN);
		for (int it = 0; it < (relax > 0 ? cell_res : 0); it++) {
			for (size_t i : face) {
				float sum = ao[i] * 2.0f, n = 2.0f;
				for (int k = 0; k < 26; k++) {
					// the block's outer layer is always empty, so a neighbour index never leaves it
					float a = ao[(size_t)((ptrdiff_t)i + DIRS.d[k][0] * gx + DIRS.d[k][1] * gy + DIRS.d[k][2] * gz)];
					if (a == a) {
						sum += a;
						n += 1.0f;
					}
				}
				next[i] = sum / n;
			}
			ao.swap(next);
		}
	}
	// Where several shapes run into each other their planes splinter. Each cell takes the direction most of its neighbours
	// of the same stuff agree on, so a cheek is one plane, and a border between two planes runs straight.
	std::vector<Vector3> way(g.mat.size());
	const bool visage = bone == 2 || (bone >= BODY && bone < BODY + 12); // the head and the plates of its face: one surface, one rule
	// skin, blush, stubble, a scar: colours of one face, so they share its planes and no patch of them faces its own way
	std::vector<uint8_t> flesh(257, 0);
	for (size_t i = 0; visage && i < 257; i++) {
		flesh[i] = i > 0 && mats[std::min(i - 1, mats.size() - 1)].surface == 8.0f;
	}
	auto one = [&](size_t a, size_t b) { return g.mat[a] == g.mat[b] || (flesh[g.mat[a]] && flesh[g.mat[b]]); };
	const bool hand = bone == HAND_R || bone == HAND_L || (bone >= BODY + 12 && bone != skirt);
	for (size_t i : face) {
		Vector3 n = g.get_n(i);
		if (relax > 0 && n != Vector3()) {
			// Light falls on a person in a few large tones. Cloth leans up or down far less than it turns round the body, and no
			// part of a face looks straight at the ground, or a small facet would go black beside its neighbour.
			const bool flesh = mats[std::min((size_t)(g.mat[i] - 1), mats.size() - 1)].surface == 8.0f;
			if (flesh) {
				n.y = n.y < 0.0f ? n.y * 0.25f : n.y * 0.6f;
				if (visage) {
					n.z += 0.45f;
				}
			} else if ((std::fabs(n.y) < 0.75f || (visage && n.y < 0.0f)) && mats[std::min((size_t)(g.mat[i] - 1), mats.size() - 1)].surface != 4.0f) {
				const float up = ((float)((int)(i / ((size_t)g.sx * g.sz)) + g.oy) + 0.5f) / (float)cell_res - joints[2].y;
				if (visage && n.y < 0.0f && up < 3.2f) {
					n.z += 0.4f * -n.y; // a moustache over the mouth looks forward too: straight down it would be a black gap
				}
				n.y *= visage ? (n.y < 0.0f ? 0.2f : 0.7f) : 0.4f;
			} else if (visage && n.y < 0.0f && n.y > -0.85f) {
				n.y *= 0.3f; // mail on a neck; the flat underside of a brim stays dark
			}
			if (hand) {
				// a hand is small: back, palm and the two edges, or every knuckle would flicker in a low sun
				n = std::fabs(n.x) > std::fabs(n.z) * 0.8f ? Vector3(n.x, 0, 0) : Vector3(0, 0, n.z);
			}
			n = n.length_squared() > 1e-4f ? n.normalized() : Vector3(0, 0, 1);
		}
		way[i] = n;
	}
	if (relax > 0) {
		const ptrdiff_t gy = (ptrdiff_t)g.sx * g.sz;
		std::vector<std::pair<size_t, Vector3>> to;
		to.reserve(face.size());
		std::vector<uint8_t> ask(g.mat.size(), 1); // a cell among neighbours that stayed as they were answers as it did
		for (int it = 0; it < (visage || hand ? 6 : 3); it++) {
			to.clear();
			for (size_t i : face) {
				if (!ask[i]) {
					continue;
				}
				ask[i] = 0;
				Vector3 near_n[27];
				int cnt = 0, six = 0;
				bool same = way[i] != Vector3(); // on a plane all agree: nothing to count
				if (way[i] != Vector3()) {
					near_n[cnt++] = way[i];
					six = 1;
				}
				for (int round = 0; round < 2; round++) {
					for (int k = 0; k < 26; k++) {
						if ((DIRS.l[k] > 0.8f) != (round == 0)) {
							continue;
						}
						size_t j = (size_t)((ptrdiff_t)i + DIRS.d[k][0] + DIRS.d[k][1] * gy + DIRS.d[k][2] * (ptrdiff_t)g.sx);
						if (one(i, j) && way[j] != Vector3()) {
							same = same && way[j] == way[i];
							near_n[cnt++] = way[j];
						}
					}
					if (round == 0) {
						six = cnt;
					}
				}
				if (same) {
					continue;
				}
				float best = 0.0f;
				int pick = -1;
				for (int a = 0; a < six; a++) {
					float sum = a == 0 ? 0.4f : 0.0f;
					for (int b = 0; b < cnt; b++) {
						float q = near_n[a].dot(near_n[b]);
						if (q > 0.8f) {
							q *= q;
							q *= q;
							sum += q * q;
						}
					}
					if (sum > best) {
						best = sum;
						pick = a;
					}
				}
				if (pick > 0) {
					to.push_back({ i, near_n[pick] });
				}
			}
			for (const auto &e : to) {
				way[e.first] = e.second;
				ask[e.first] = 1;
				for (int k = 0; k < 26; k++) {
					ask[(size_t)((ptrdiff_t)e.first + DIRS.d[k][0] + DIRS.d[k][1] * gy + DIRS.d[k][2] * (ptrdiff_t)g.sx)] = 1;
				}
			}
		}
		// What is left in small scraps joins the larger plane beside it that faces most nearly the same way.
		const int least = std::max(2, (hand ? 70 : (visage ? 26 : 40)) * cell_res * cell_res / 16);
		std::vector<int32_t> part(g.mat.size(), -1);
		std::vector<size_t> run_, edge;
		for (int round = 0; round < 3; round++) {
			std::fill(part.begin(), part.end(), -1);
			int32_t id = 0;
			for (size_t first : face) {
				if (part[first] >= 0 || way[first] == Vector3()) {
					continue;
				}
				run_.assign(1, first);
				part[first] = id;
				Vector3 sum, best_n;
				float best = -2.0f;
				const Vector3 own = way[first];
				for (size_t q = 0; q < run_.size(); q++) {
					size_t i = run_[q];
					sum += way[i];
					for (int k = 0; k < 26; k++) {
						size_t j = (size_t)((ptrdiff_t)i + DIRS.d[k][0] + DIRS.d[k][1] * gy + DIRS.d[k][2] * (ptrdiff_t)g.sx);
						if (!one(i, j) || way[j] == Vector3() || part[j] == id) {
							continue;
						}
						float dot = own.dot(way[j]);
						if (dot > 0.975f && part[j] < 0) {
							part[j] = id;
							run_.push_back(j);
						} else if (dot <= 0.975f && dot > best) {
							best = dot;
							best_n = way[j];
						}
					}
				}
				id++;
				const float stuff = mats[std::min((size_t)(g.mat[first] - 1), mats.size() - 1)].surface;
				const bool soft = visage && stuff != 4.0f && stuff != 3.0f; // skin, hair and cloth; a leather band or a helmet keeps its edges
				const bool small = (int)run_.size() < (soft ? least * 3 / 2 : least) && best > (hand ? -2.0f : (soft ? -0.5f : 0.2f));
				Vector3 n = small ? best_n : sum.normalized();
				if (round == 2 && flesh[g.mat[first]] && n.z > 0.8f) {
					n = Vector3(0, n.y, n.z).normalized(); // the front of a face is one plane, not two halves that meet at the nose
				}
				for (size_t i : run_) {
					way[i] = n;
				}
			}
		}
	}
	// A head is round: each cell faces the way the surface itself runs there, eased over its neighbours of the same stuff, so
	// a crown and a cheek turn from light to shade by degrees. Metal keeps its planes.
	const bool soft = round_head && bone == 2 && relax > 0;
	if (soft) {
		const ptrdiff_t gy = (ptrdiff_t)g.sx * g.sz;
		const ptrdiff_t st[3] = { 1, gy, (ptrdiff_t)g.sx };
		const float big = 1.5f / (float)cell_res;
		auto metal = [&](size_t i) { return mats[std::min((size_t)(g.mat[i] - 1), mats.size() - 1)].surface == 4.0f; };
		for (size_t i : face) {
			if (metal(i)) {
				continue;
			}
			Vector3 n;
			for (int a = 0; a < 3; a++) {
				n[a] = clampf(g.d[(size_t)((ptrdiff_t)i + st[a])], -big, big) - clampf(g.d[(size_t)((ptrdiff_t)i - st[a])], -big, big);
			}
			way[i] = n.length_squared() > 1e-10f ? n.normalized() : way[i];
		}
		std::vector<Vector3> next(way);
		for (int it = 0; it < cell_res; it++) {
			for (size_t i : face) {
				if (metal(i)) {
					continue;
				}
				Vector3 sum = way[i] * 2.0f;
				for (int k = 0; k < 26; k++) {
					const size_t j = (size_t)((ptrdiff_t)i + DIRS.d[k][0] + DIRS.d[k][1] * gy + DIRS.d[k][2] * (ptrdiff_t)g.sx);
					if (one(i, j) && way[j] != Vector3() && way[j].dot(way[i]) > 0.35f) {
						sum += way[j] * DIRS.l[k];
					}
				}
				next[i] = sum.normalized();
			}
			way.swap(next);
		}
		for (size_t i : face) {
			const float stuff = mats[std::min((size_t)(g.mat[i] - 1), mats.size() - 1)].surface;
			if (stuff == 8.0f || stuff == 0.0f) {
				Vector3 n = way[i];
				n.y = n.y < 0.0f ? n.y * 0.45f : n.y * 0.8f; // under a chin and a nose it does not go black
				if (stuff == 8.0f) {
					n.z += 0.2f;
				}
				way[i] = n.normalized();
			}
		}
	}
	// Hair takes the light of the head it lies on more than of the lock it is cut from: a lock's own planes, each with
	// its light, are patches that cross the strands, and a head of hair reads as camouflage. The strands are painted (T_HAIR).
	for (size_t i : face) {
		const Mat &M = mats[std::min((size_t)(g.mat[i] - 1), mats.size() - 1)];
		if (bone != 2 || relax <= 0 || M.surface != 0.0f || M.glow || way[i] == Vector3()) {
			continue;
		}
		const float c = 1.0f / (float)cell_res;
		const Vector3 at = Vector3((float)((int)(i % g.sx) + g.ox) + 0.5f, (float)((int)(i / ((size_t)g.sx * g.sz)) + g.oy) + 0.5f, (float)((int)((i / g.sx) % g.sz) + g.oz) + 0.5f) * c - joints[2];
		Vector3 out_n(at.x, std::max(0.0f, at.y - 2.6f) * 0.55f, at.z + 0.35f);
		if (out_n.length_squared() > 0.01f) {
			way[i] = (out_n.normalized() * (round_head ? 0.6f : 0.85f) + way[i] * (round_head ? 0.4f : 0.15f)).normalized();
		}
	}
	for (size_t i : face) {
				uint8_t m = g.mat[i];
				const Mat &M = mats[std::min((size_t)(m - 1), mats.size() - 1)];
				float span = (float)(M.ramp.size() - 1);
				// 1.0 is the ramp's working tone. Sheltered cells fall, top planes lift, undersides and the back sink.
				float s = (float)g.lvl[i] / 16.0f;
				if (M.ramp.size() > 2) {
					// one tone for one plane: lit from above and a little from the front, with the shelter laid on in whole steps
					const Vector3 n = way[i];
					const float form = M.surface == 8.0f ? 0.45f : 1.0f; // a face keeps to two or three clean tones
					s += 1.0f - (n.y * 0.34f + n.z * 0.10f) * form + std::min(visage || hand ? 0.0f : 1.0f, std::floor(ao[i] * 2.0f + 0.5f) * 0.5f);
					if (M.surface == 7.0f && relax > 0) {
						// the weave: here and there a thread a shade lighter or darker, two cells to the stitch
						int f = std::max(1, cell_res / 2);
						auto fl = [f](int a) { return a >= 0 ? a / f : -((-a + f - 1) / f); };
						float h = h3(fl((int)(i % g.sx) + g.ox), fl((int)(i / ((size_t)g.sx * g.sz)) + g.oy), fl((int)((i / g.sx) % g.sz) + g.oz));
						s += h < 0.16f ? -0.2f : (h > 0.84f ? 0.2f : 0.0f);
					}
				}
				tone[i] = (uint16_t)((m << 8) | (int)std::lround(clampf(s, 0.0f, span) * TONES));
	}
	// The drawn surface: every lattice corner moves onto the surface the sculptor carved (a surface net over the distance
	// field the cells were cut from), so planes are planes and curves are curves. The cells stay as paint.
	struct Corner {
		Vector3 d, n;
		bool on = false, moved = false;
		uint8_t snap = 0; // axes along which the corner stays on its plane: a cut edge, or the line between two colours
	};
	struct Free {
		void operator()(void *p) const { std::free(p); }
	};
	std::unique_ptr<Corner[], Free> net; // zeroed pages: only those a surface runs through are ever touched
	std::vector<size_t> lit_up;          // the corners on the surface, in order
	size_t corners = 0;
	const int mr = relax > 0 ? 1 : 0, cx = g.sx + 1, cz = g.sz + 1, cy = g.sy + 1;
	auto corner = [&](int x, int y, int z) -> Corner & { return net[(size_t)x + (size_t)cx * ((size_t)z + (size_t)cz * (size_t)y)]; };
	if (mr > 0) {
		// the field round this bone; a face window and its plates are one surface
		const float small = 0.04f / (float)cell_res, big = 1.5f / (float)cell_res;
		const int fx = g.sx + 2, fz = g.sz + 2, fy = g.sy + 2;
		std::vector<float> vo((size_t)fx * fy * fz, big);
		// what of a row of cells, or of corners, can lie on the surface: the solid part of the rows round it
		const bool alone = lay.size() == 1;
		auto span = [&](int y0, int y1, int z0, int z1, int &a, int &b) {
			a = INT_MAX;
			b = -1;
			for (int y = std::max(y0, 0); y <= std::min(y1, g.sy - 1); y++) {
				for (int z = std::max(z0, 0); z <= std::min(z1, g.sz - 1); z++) {
					a = std::min(a, r_lo[(size_t)z + (size_t)g.sz * y]);
					b = std::max(b, r_hi[(size_t)z + (size_t)g.sz * y]);
				}
			}
			return b >= 0;
		};
		for (int y = -1; y <= g.sy; y++) {
			for (int z = -1; z <= g.sz; z++) {
				float *to = &vo[(size_t)fx * ((size_t)(z + 1) + (size_t)fz * (size_t)(y + 1))];
				int from = -1, till = g.sx;
				if (alone) {
					if (!span(y - 1, y + 1, z - 1, z + 1, from, till)) {
						continue;
					}
					from = std::max(from - 1, -1);
					till = std::min(till + 1, g.sx);
				}
				for (int x = from; x <= till; x++) {
					float val = big;
					bool solid = false;
					for (const Grid *e : lay) {
						int ex = x + g.ox - e->ox, ey = y + g.oy - e->oy, ez = z + g.oz - e->oz;
						if (!e->in(ex, ey, ez)) {
							continue;
						}
						size_t i = e->at(ex, ey, ez);
						if (e->mat[i]) {
							val = clampf(e->d[i], -big, -small);
							solid = true;
							break;
						}
						val = std::min(val, std::max(e->d[i], small));
					}
					(void)solid;
					to[x + 1] = val;
				}
			}
		}
		corners = (size_t)cx * cy * cz;
		net.reset((Corner *)std::calloc(corners, sizeof(Corner)));
		const ptrdiff_t ox = 1, oz = fx, oy = (ptrdiff_t)fx * fz;
		for (int y = 0; y < cy; y++) {
			for (int z = 0; z < cz; z++) {
				int from = 0, till = cx - 1;
				if (alone) {
					if (!span(y - 1, y, z - 1, z, from, till)) {
						continue;
					}
					till = std::min(till + 1, cx - 1);
				}
				for (int x = from; x <= till; x++) {
					// the eight cells round the corner: bit 0 x, bit 1 y, bit 2 z
					const float *q = &vo[(size_t)x + (size_t)fx * ((size_t)z + (size_t)fz * (size_t)y)];
					const float f[8] = { q[0], q[ox], q[oy], q[ox + oy], q[oz], q[ox + oz], q[oy + oz], q[ox + oy + oz] };
					int count = 0;
					for (float e : f) {
						count += e < 0.0f;
					}
					if (count == 0 || count == 8) {
						continue;
					}
					Corner &c = corner(x, y, z);
					c.on = true;
					lit_up.push_back((size_t)x + (size_t)cx * ((size_t)z + (size_t)cz * (size_t)y));
					int cross = 0;
					uint8_t ms[8], rm[8];
					bool seen[8];
					for (int k = 0; k < 8; k++) {
						int ex = x - 1 + (k & 1), ey = y - 1 + ((k >> 1) & 1), ez = z - 1 + (k >> 2);
						bool in = g.in(ex, ey, ez);
						size_t i = in ? g.at(ex, ey, ez) : 0;
						ms[k] = in ? g.mat[i] : 0;
						rm[k] = in && !g.rim.empty() ? g.rim[i] : 0;
						seen[k] = in && tone[i] != 0;
					}
					int layer[3] = { -1, -1, -1 }; // the side of the plane the cut cloth is on
					for (int a = 0; a < 3; a++) {
						int bit = 1 << a;
						for (int k = 0; k < 8; k++) {
							// a cell over the plane is cut off below it, a cell under the plane above it
							uint8_t want = (uint8_t)((k & bit ? 1 : 2) << (2 * a));
							if (ms[k] && (rm[k] & want) && ms[k ^ bit] != ms[k]) {
								layer[a] = k & bit ? 1 : 0;
							}
						}
						if (layer[a] >= 0) {
							c.snap |= (uint8_t)(9 << a);
						}
					}
					for (int a = 0; a < 3; a++) {
						int bit = 1 << a;
						for (int k = 0; k < 8; k++) {
							if (k & bit) {
								continue;
							}
							float f0 = f[k], f1 = f[k | bit];
							c.n[a] += f1 - f0;
							if ((f0 < 0.0f) == (f1 < 0.0f)) {
								continue;
							}
							Vector3 e((k & 1) - 0.5f, ((k >> 1) & 1) - 0.5f, (k >> 2) - 0.5f);
							e[a] = -0.5f + f0 / (f0 - f1);
							c.d += e;
							cross++;
						}
					}
					c.d /= (float)cross;
					c.n = c.n.normalized();
					for (int a = 0; a < 3; a++) {
						int bit = 1 << a;
						if (layer[a] >= 0 || std::fabs(c.n[a]) > 0.6f) {
							continue;
						}
						// two colours that meet along this plane and nowhere cross it
						bool lo = false, hi = false, both = false;
						for (int k = 0; k < 8; k++) {
							if (!seen[k]) {
								continue;
							}
							(k & bit ? hi : lo) = true;
							for (int e = 0; e < 8; e++) {
								both |= seen[e] && ((k ^ e) & bit) && ms[k] == ms[e];
							}
						}
						if (lo && hi && !both) {
							c.snap |= (uint8_t)bit;
						}
					}
					// at a cut edge the other two ways are read off the cloth alone, not off what it lies on
					for (int a = 0; a < 3; a++) {
						if (layer[a] < 0) {
							continue;
						}
						int bit = 1 << a;
						Vector3 sum;
						int cnt = 0;
						for (int side = 0; side < 2 && cnt == 0; side++) {
							int l = side == 0 ? layer[a] : 1 - layer[a];
							for (int b = 0; b < 3; b++) {
								int bb = 1 << b;
								for (int k = 0; k < 8 && b != a; k++) {
									if ((k & bb) || ((k & bit) ? 1 : 0) != l || (f[k] < 0.0f) == (f[k | bb] < 0.0f)) {
										continue;
									}
									Vector3 e((k & 1) - 0.5f, ((k >> 1) & 1) - 0.5f, (k >> 2) - 0.5f);
									e[b] = -0.5f + f[k] / (f[k] - f[k | bb]);
									sum += e;
									cnt++;
								}
							}
						}
						if (cnt > 0) {
							c.d = sum / (float)cnt;
						}
						break;
					}
					for (int a = 0; a < 3; a++) {
						if (c.snap & (1 << a)) {
							c.d[a] = 0.0f;
						}
					}
					c.moved = c.d.length_squared() > 0.0009f;
				}
			}
		}
	}
	// One easing of the net along the surface: an edge cut slantwise through the cells is a line, not a stair. Metal and
	// the painted face keep every corner where it was carved.
	if (mr > 0) {
		std::vector<uint8_t> hard(corners, 0);
		for (size_t i : face) {
			if (mats[std::min((size_t)(g.mat[i] - 1), mats.size() - 1)].surface == 4.0f || (bone >= 15 && bone != skirt)) {
				int y = (int)(i / ((size_t)g.sx * g.sz)), z = (int)((i / g.sx) % g.sz), x = (int)(i % g.sx);
				for (int k = 0; k < 8; k++) {
					hard[(size_t)(x + (k & 1)) + (size_t)cx * ((size_t)(z + ((k >> 2) & 1)) + (size_t)cz * (size_t)(y + ((k >> 1) & 1)))] = 1;
				}
			}
		}
		const ptrdiff_t st[3] = { 1, (ptrdiff_t)cx * cz, cx };
		const int dm[3] = { cx, cy, cz };
		// Neighbours that face the same way count most: a crease is straightened along its run and stays a crease.
		std::vector<std::pair<size_t, Vector3>> to;
		for (int pass = 0; pass < 3; pass++) {
			to.clear();
			{
				{
					for (const size_t i : lit_up) {
						if (hard[i]) {
							continue;
						}
						const int at[3] = { (int)(i % cx), (int)(i / ((size_t)cx * cz)), (int)((i / cx) % cz) };
						Vector3 sum;
						float n = 0.0f;
						for (int a = 0; a < 3; a++) {
							for (int e = -1; e <= 1; e += 2) {
								if (at[a] + e < 0 || at[a] + e >= dm[a]) {
									continue;
								}
								const Corner &c = net[(size_t)((ptrdiff_t)i + st[a] * e)];
								float q = c.on ? c.n.dot(net[i].n) : 0.0f;
								if (q > 0.3f) {
									q *= q;
									q *= q;
									Vector3 v = c.d;
									v[a] += (float)e;
									sum += v * q;
									n += q;
								}
							}
						}
						if (n > 0.5f) {
							to.push_back({ i, net[i].d.lerp(sum / n, 0.5f) });
						}
					}
				}
			}
			for (const auto &e : to) {
				Corner &c = net[e.first];
				c.d = Vector3(clampf(e.second.x, -0.6f, 0.6f), clampf(e.second.y, -0.6f, 0.6f), clampf(e.second.z, -0.6f, 0.6f));
				for (int a = 0; a < 3; a++) {
					if (c.snap & (1 << a)) {
						c.d[a] = 0.0f;
					}
				}
				c.moved = c.d.length_squared() > 0.0009f;
			}
		}
	}
	std::vector<Vector3> bent; // the head's own: a normal to a corner, so a cell is lit across and not as one tile
	if (soft) {
		bent.assign(corners, Vector3());
		for (size_t i : face) {
			if (mats[std::min((size_t)(g.mat[i] - 1), mats.size() - 1)].surface == 4.0f) {
				continue;
			}
			const int y = (int)(i / ((size_t)g.sx * g.sz)), z = (int)((i / g.sx) % g.sz), x = (int)(i % g.sx);
			for (int k = 0; k < 8; k++) {
				bent[(size_t)(x + (k & 1)) + (size_t)cx * ((size_t)(z + ((k >> 2) & 1)) + (size_t)cz * (size_t)(y + ((k >> 1) & 1)))] += way[i];
			}
		}
	}
	float cell = 1.0f / (float)cell_res;
	const float size = S * (bone < (int)scales.size() ? scales[bone] : 1.0f);
	// Faces overlap their neighbours by a hair, so merged edges never let light through. Hanging cloth bends between its panels:
	// a long face stays straight where its small neighbours follow the bend (a dark dash on a pale apron), so there they are
	// short and overlap by a millimetre.
	const float grow = skinned ? 0.07f : 0.012f;
	const int longest = skinned ? 4 : 1 << 20;
	std::vector<uint16_t> mask;
	int dims[3] = { g.sx, g.sy, g.sz }, org[3] = { g.ox, g.oy, g.oz };
	const ptrdiff_t strides[3] = { 1, slab, row }; // in occ
	const ptrdiff_t gs[3] = { 1, (ptrdiff_t)g.sx * g.sz, g.sx };
	out.v.reserve(out.v.size() + 8192);
	for (int axis = 0; axis < 3; axis++) {
		int u = (axis + 1) % 3, w = (axis + 2) % 3;
		int nu = dims[u], nw = dims[w];
		mask.assign((size_t)nu * nw, 0);
		for (int sgn = -1; sgn <= 1; sgn += 2) {
			for (int s = box_lo[axis]; s <= box_hi[axis]; s++) {
				bool any = false;
				const uint8_t *oc = &occ[(size_t)fr + (size_t)px * ((size_t)fr + (size_t)pz * (size_t)fr)] + strides[axis] * s;
				const uint16_t *tn = &tone[0] + gs[axis] * s;
				const ptrdiff_t su = strides[u], nb = strides[axis] * sgn, tu = gs[u];
				for (int cw = box_lo[w]; cw <= box_hi[w]; cw++) {
					const uint8_t *ow = oc + strides[w] * cw + su * box_lo[u];
					const uint16_t *tw = tn + gs[w] * cw + tu * box_lo[u];
					uint16_t *mk = &mask[(size_t)cw * nu];
					for (int cu = box_lo[u]; cu <= box_hi[u]; cu++, ow += su, tw += tu) {
						uint16_t t = (ow[0] && !ow[nb]) ? *tw : 0;
						mk[cu] = t;
						any |= t != 0;
					}
				}
				if (!any) {
					continue;
				}
				// first the cells that lie on a curve, one by one; then what is left, flat, merged by colour
				for (int pass = mr > 0 ? 0 : 1; pass < 2; pass++)
				for (int b = box_lo[w]; b <= box_hi[w]; b++) {
					for (int a = box_lo[u]; a <= box_hi[u];) {
						uint16_t t = mask[(size_t)b * nu + a];
						if (!t) {
							a++;
							continue;
						}
						if (pass == 0) {
							const int ku[4] = { 0, 1, 1, 0 }, kw[4] = { 0, 0, 1, 1 };
							const Corner *cs[4];
							int at[4][3];
							int own[3];
							own[axis] = s;
							own[u] = a;
							own[w] = b;
							const Vector3 face_n = way[g.at(own[0], own[1], own[2])];
							bool curved = face_n != Vector3() && face_n[axis] * sgn < 0.97f;
							for (int k = 0; k < 4; k++) {
								at[k][axis] = s + (sgn > 0 ? 1 : 0);
								at[k][u] = a + ku[k];
								at[k][w] = b + kw[k];
								cs[k] = &corner(at[k][0], at[k][1], at[k][2]);
								curved |= cs[k]->moved || (cs[k]->on && cs[k]->n[axis] * sgn < 0.97f);
							}
							if (curved) {
								mask[(size_t)b * nu + a] = 0;
								const Mat &M = mats[std::min((size_t)((t >> 8) - 1), mats.size() - 1)];
								float lv = (float)(t & 255) / TONES;
								int l0 = std::min((int)lv, (int)M.ramp.size() - 1), l1 = std::min(l0 + 1, (int)M.ramp.size() - 1);
								Color col = M.ramp[l0].lerp(M.ramp[l1], lv - (float)l0);
								col.a = 1.0f;
								int base = (int)out.v.size();
								Vector3 ps[4], flat;
								for (int k = 0; k < 4; k++) {
									ps[k] = Vector3((float)(at[k][0] + g.ox), (float)(at[k][1] + g.oy), (float)(at[k][2] + g.oz));
									if (cs[k]->on) {
										ps[k] += cs[k]->d;
									}
								}
								// the face as it now lies: a step's riser has become part of the slope
								flat = (ps[2] - ps[0]).cross(ps[3] - ps[1]) * (float)sgn;
								if (flat.length_squared() < 1e-6f) {
									flat = Vector3();
									flat[axis] = (float)sgn;
								}
								flat = flat.normalized();
								// every painted cell takes the light of the plane it was cut from, so a plane is one tone and an edge is an edge
								// (on a head nearly always: under a nose, a chin or a lock the cell itself looks at the ground and would go black)
								// a slope is cut in steps, and the sides of the steps look every way: they take its light too, or a hat's band shows ticks
								const bool own_light = visage && (M.surface == 8.0f || M.surface == 0.0f || M.surface == 3.0f || std::fabs(flat.y) < 0.5f);
								const Vector3 lit = face_n != Vector3() && face_n.dot(flat) > (own_light ? (M.surface == 8.0f ? -0.8f : -0.5f) : 0.2f) ? face_n.normalized() : flat;
								for (int k = 0; k < 4; k++) {
									Vector3 p = ps[k], n = lit;
									if (soft && M.surface != 4.0f) {
										const Vector3 b = bent[(size_t)(cs[k] - &net[0])];
										if (b.dot(lit) > 0.2f) {
											n = (b.normalized() * 0.75f + lit * 0.25f).normalized();
										}
									}
									out.v.push_back((p * cell - joint) * size);
									out.n.push_back(n);
									out.c.push_back(col);
									out.uv.push_back(Vector2(M.glow ? 1.0f : 0.0f, M.surface));
									if (skinned) {
										hang(bone, (int)(t >> 8) - 1, out.v.back(), out);
									}
								}
								// Split along the diagonal that folds least. The winding is always the cell face's own, so the skin
								// stays closed whatever the corners did.
								static const int TRI[2][6] = { { 0, 1, 2, 0, 2, 3 }, { 1, 2, 3, 1, 3, 0 } };
								float worst[2];
								for (int d = 0; d < 2; d++) {
									const int *q = TRI[d];
									worst[d] = (ps[q[1]] - ps[q[0]]).cross(ps[q[2]] - ps[q[0]]).dot((ps[q[4]] - ps[q[3]]).cross(ps[q[5]] - ps[q[3]]));
								}
								const int *q = TRI[worst[1] > worst[0] + 1e-5f ? 1 : 0];
								for (int k = 0; k < 6; k += 3) {
									out.idx.push_back(base + q[k]);
									out.idx.push_back(base + q[k + (sgn > 0 ? 2 : 1)]);
									out.idx.push_back(base + q[k + (sgn > 0 ? 1 : 2)]);
								}
							}
							a++;
							continue;
						}
						int ww = 1, hh = 1;
						while (ww < longest && a + ww < nu && mask[(size_t)b * nu + a + ww] == t) {
							ww++;
						}
						for (; hh < longest && b + hh < nw; hh++) {
							bool ok = true;
							for (int k = 0; k < ww && ok; k++) {
								ok = mask[(size_t)(b + hh) * nu + a + k] == t;
							}
							if (!ok) {
								break;
							}
						}
						for (int q = 0; q < hh; q++) {
							for (int k = 0; k < ww; k++) {
								mask[(size_t)(b + q) * nu + a + k] = 0;
							}
						}
						const Mat &M = mats[std::min((size_t)((t >> 8) - 1), mats.size() - 1)];
						float lv = (float)(t & 255) / TONES;
						int l0 = std::min((int)lv, (int)M.ramp.size() - 1), l1 = std::min(l0 + 1, (int)M.ramp.size() - 1);
						Color col = M.ramp[l0].lerp(M.ramp[l1], lv - (float)l0);
						col.a = 1.0f;
						float pa = (float)(s + org[axis] + (sgn > 0 ? 1 : 0));
						float u0 = (float)(a + org[u]) - grow, u1 = (float)(a + ww + org[u]) + grow;
						float w0 = (float)(b + org[w]) - grow, w1 = (float)(b + hh + org[w]) + grow;
						Vector3 nrm;
						nrm[axis] = (float)sgn;
						int base = (int)out.v.size();
						const float cu[4] = { u0, u1, u1, u0 }, cw[4] = { w0, w0, w1, w1 };
						for (int k = 0; k < 4; k++) {
							Vector3 p;
							p[axis] = pa;
							p[u] = cu[k];
							p[w] = cw[k];
							out.v.push_back((p * cell - joint) * size);
							out.n.push_back(nrm);
							out.c.push_back(col);
							out.uv.push_back(Vector2(M.glow ? 1.0f : 0.0f, M.surface));
							if (skinned) {
								hang(bone, (int)(t >> 8) - 1, out.v.back(), out);
							}
						}
						static const int A[6] = { 0, 2, 1, 0, 3, 2 }, B[6] = { 0, 1, 2, 0, 2, 3 };
						const int *q = sgn > 0 ? A : B;
						for (int k = 0; k < 6; k++) {
							out.idx.push_back(base + q[k]);
						}
						a += ww;
					}
				}
			}
		}
	}
}

template <class P, class T>
static P packed(const std::vector<T> &s) {
	P o;
	o.resize((int64_t)s.size());
	if (!s.empty()) {
		memcpy((void *)o.ptrw(), s.data(), s.size() * sizeof(T));
	}
	return o;
}

// `from` laid over `to`, cell by cell, in a block big enough for both.
FigureSculptor::Grid FigureSculptor::laid(const Grid &to, const Grid &from) {
	Grid t;
	t.used = true;
	t.ox = std::min(to.ox, from.ox);
	t.oy = std::min(to.oy, from.oy);
	t.oz = std::min(to.oz, from.oz);
	t.sx = std::max(to.ox + to.sx, from.ox + from.sx) - t.ox;
	t.sy = std::max(to.oy + to.sy, from.oy + from.sy) - t.oy;
	t.sz = std::max(to.oz + to.sz, from.oz + from.sz) - t.oz;
	t.mat.assign((size_t)t.sx * t.sy * t.sz, 0);
	t.lvl.assign(t.mat.size(), 0);
	t.nr.assign(t.mat.size() * 3, 0);
	t.rim.assign(t.mat.size(), 0);
	t.d.assign(t.mat.size(), FAR_D);
	for (const Grid *g : { &to, &from }) {
		for (int y = 0; y < g->sy; y++) {
			for (int z = 0; z < g->sz; z++) {
				size_t i = g->at(0, y, z), j = t.at(g->ox - t.ox, y + g->oy - t.oy, z + g->oz - t.oz);
				for (int x = 0; x < g->sx; x++) {
					if (g->mat[i + x]) {
						t.mat[j + x] = g->mat[i + x];
						t.lvl[j + x] = g->lvl[i + x];
						t.set_n(j + x, g->get_n(i + x));
						t.d[j + x] = g->d[i + x];
						t.rim[j + x] = g->rim.empty() ? 0 : g->rim[i + x];
					} else if (g == &to) {
						t.d[j + x] = g->d[i + x];
					}
				}
			}
		}
	}
	return t;
}

Array FigureSculptor::bake(const PackedInt32Array &bones, int factor, const PackedInt32Array &folded, bool skinned) const {
	Out out;
	factor = std::max(1, factor);
	if (res % factor != 0) {
		factor = 1;
	}
	const int cr = res / factor, far_reach = std::max(2, (cr * 5) / 4);
	// the body's bones as they will be meshed, and the space they fill together
	std::vector<Grid> own(grids.size());
	std::vector<const Grid *> g(grids.size(), nullptr);
	auto ready = [&](int b) -> const Grid * {
		if (b < 0 || b >= (int)grids.size() || !grids[b].used) {
			return nullptr;
		}
		if (g[b]) {
			return g[b];
		}
		const Grid *src = &grids[b];
		for (int k = 0; k + 1 < folded.size(); k += 2) {
			int from = folded[k];
			if (folded[k + 1] == b && from >= 0 && from < (int)grids.size() && grids[from].used) {
				own[b] = laid(*src, grids[from]);
				src = &own[b];
			}
		}
		if (factor > 1) {
			own[b] = downsample(*src, factor);
			src = &own[b];
		}
		g[b] = src;
		return src;
	};
	Space all;
	bool first = true;
	std::vector<int> want;
	for (int i = 0; i < bones.size(); i++) {
		if (bones[i] >= BODY) {
			want.push_back(bones[i]);
		}
	}
	for (int b = 0; b < BODY; b++) {
		want.push_back(b);
	}
	for (int b : want) {
		if (const Grid *e = ready(b)) {
			all.grow(*e, first);
			first = false;
		}
	}
	if (first) {
		return Array();
	}
	all.done(std::max(far_reach, 5));
	for (int b = 0; b < BODY; b++) {
		if (const Grid *e = ready(b)) {
			all.add(*e);
		}
	}
	if (std::find(want.begin(), want.end(), skirt) != want.end()) {
		if (const Grid *e = ready(skirt)) {
			all.add(*e);
		}
	}
	// The head and the faces that fill its windows are meshed as one surface.
	const int HEAD = 2, EYES = BODY, BROW = BODY + 3, MOUTH = BODY + 7, HANDS = BODY + 12;
	bool loose = false;
	for (int i = 0; i < bones.size(); i++) {
		loose = loose || (bones[i] >= BODY && bones[i] < HANDS);
	}
	for (int i = 0; i < bones.size(); i++) {
		int b = bones[i];
		if (const Grid *e = ready(b)) {
			std::vector<const Grid *> lay{ e };
			if (loose && (b == HEAD || (b >= BODY && b < HANDS))) {
				for (int k : { EYES, BROW, MOUTH, HEAD }) {
					bool mine = (k == EYES && b >= EYES && b < BROW) || (k == BROW && b >= BROW && b < MOUTH) || (k == MOUTH && b >= MOUTH && b < HANDS) || k == b;
					const Grid *o = mine ? nullptr : ready(k);
					if (o) {
						lay.push_back(o);
					}
				}
			}
			mesh(*e, cr, b < (int)joints.size() ? joints[b] : Vector3(), b, all, lay, out, skinned);
		}
	}
	Array a;
	if (out.v.empty()) {
		return a;
	}
	a.resize(Mesh::ARRAY_MAX);
	a[Mesh::ARRAY_VERTEX] = packed<PackedVector3Array>(out.v);
	a[Mesh::ARRAY_NORMAL] = packed<PackedVector3Array>(out.n);
	a[Mesh::ARRAY_COLOR] = packed<PackedColorArray>(out.c);
	a[Mesh::ARRAY_TEX_UV] = packed<PackedVector2Array>(out.uv);
	a[Mesh::ARRAY_INDEX] = packed<PackedInt32Array>(out.idx);
	if (skinned) {
		a[Mesh::ARRAY_BONES] = packed<PackedInt32Array>(out.bones);
		a[Mesh::ARRAY_WEIGHTS] = packed<PackedFloat32Array>(out.weights);
	}
	return a;
}

AABB FigureSculptor::bone_box(int b) const {
	if (b < 0 || b >= (int)grids.size() || !grids[b].used) {
		return AABB();
	}
	const Grid &g = grids[b];
	int lo[3] = { INT_MAX, INT_MAX, INT_MAX }, hi[3] = { INT_MIN, INT_MIN, INT_MIN };
	for (int y = 0; y < g.sy; y++) {
		for (int z = 0; z < g.sz; z++) {
			for (int x = 0; x < g.sx; x++) {
				if (!g.mat[g.at(x, y, z)]) {
					continue;
				}
				int p[3] = { x, y, z };
				for (int c = 0; c < 3; c++) {
					lo[c] = std::min(lo[c], p[c]);
					hi[c] = std::max(hi[c], p[c] + 1);
				}
			}
		}
	}
	if (hi[0] < lo[0]) {
		return AABB();
	}
	float c = 1.0f / (float)res;
	Vector3 j = b < (int)joints.size() ? joints[b] : Vector3();
	Vector3 a = Vector3((float)(lo[0] + g.ox), (float)(lo[1] + g.oy), (float)(lo[2] + g.oz)) * c - j;
	Vector3 e = Vector3((float)(hi[0] + g.ox), (float)(hi[1] + g.oy), (float)(hi[2] + g.oz)) * c - j;
	float k = b < (int)scales.size() ? scales[b] : 1.0f;
	return AABB(a * k, (e - a) * k);
}

PackedInt32Array FigureSculptor::surface_at(int b, const PackedVector3Array &points) const {
	PackedInt32Array out;
	out.resize(points.size());
	out.fill(0);
	if (b < 0 || b >= (int)grids.size() || !grids[b].used || mats.empty()) {
		return out;
	}
	const Grid &g = grids[b];
	const Vector3 j = b < (int)joints.size() ? joints[b] : Vector3();
	const float k = b < (int)scales.size() ? scales[b] : 1.0f;
	int32_t *to = out.ptrw();
	for (int64_t i = 0; i < points.size(); i++) {
		Vector3 p = (points[i] / k + j) * (float)res;
		int x = (int)std::floor(p.x) - g.ox, y = (int)std::floor(p.y) - g.oy, z = (int)std::floor(p.z) - g.oz;
		if (g.in(x, y, z)) {
			uint8_t m = g.mat[g.at(x, y, z)];
			to[i] = m ? (int)mats[std::min((size_t)(m - 1), mats.size() - 1)].surface + 1 : 0;
		}
	}
	return out;
}

// Where the front of a bone lies: for each point (x, y in the bone's space, metres) the z of the first surface of one of
// `own` looking from the front, on the carved field and not on the cells; -1000 where there is none.
PackedFloat32Array FigureSculptor::front(int b, const PackedVector2Array &points, const PackedInt32Array &own) const {
	PackedFloat32Array out;
	out.resize(points.size());
	out.fill(-1000.0f);
	if (b < 0 || b >= (int)grids.size() || !grids[b].used) {
		return out;
	}
	const Grid &g = grids[b];
	const Vector3 j = b < (int)joints.size() ? joints[b] : Vector3();
	const float k = S * (b < (int)scales.size() ? scales[b] : 1.0f);
	std::vector<uint8_t> mine(256, own.is_empty() ? 1 : 0);
	for (int i = 0; i < own.size(); i++) {
		if (own[i] >= 0 && own[i] < 255) {
			mine[own[i] + 1] = 1;
		}
	}
	mine[0] = 0;
	float *to = out.ptrw();
	const float big = 1.5f / (float)res;
	for (int64_t i = 0; i < points.size(); i++) {
		const float px = (points[i].x / k + j.x) * (float)res - (float)g.ox - 0.5f, py = (points[i].y / k + j.y) * (float)res - (float)g.oy - 0.5f;
		const int x = (int)std::floor(px), y = (int)std::floor(py);
		if (x < 0 || y < 0 || x + 1 >= g.sx || y + 1 >= g.sy) {
			continue;
		}
		const float u = px - (float)x, v = py - (float)y;
		const int nx = x + (u > 0.5f ? 1 : 0), ny = y + (v > 0.5f ? 1 : 0);
		auto d = [&](int z) {
			auto q = [&](int a, int c) { return clampf(g.d[g.at(a, c, z)], -big, big); };
			return mixf(mixf(q(x, y), q(x + 1, y), u), mixf(q(x, y + 1), q(x + 1, y + 1), u), v);
		};
		for (int z = g.sz - 2; z >= 0; z--) {
			if (!mine[g.mat[g.at(nx, ny, z)]]) {
				continue;
			}
			float zz = (float)z + 0.5f;
			if (!g.mat[g.at(nx, ny, z + 1)]) {
				const float d0 = d(z), d1 = d(z + 1);
				if (d0 < 0.0f && d1 > 0.0f) {
					zz = (float)z + d0 / (d0 - d1);
				}
			}
			to[i] = ((zz + 0.5f + (float)g.oz) / (float)res - j.z) * k;
			break;
		}
	}
	return out;
}

PackedInt32Array FigureSculptor::look(int b, const Transform3D &eye, float step, int cols, int rows, float deep) const {
	PackedInt32Array out;
	out.resize(cols * rows);
	out.fill(0);
	if (b < 0 || b >= (int)grids.size() || !grids[b].used) {
		return out;
	}
	const Grid &g = grids[b];
	const Vector3 j = b < (int)joints.size() ? joints[b] : Vector3();
	const float k = b < (int)scales.size() ? scales[b] : 1.0f;
	const float pace = 0.4f / (float)res;
	const Vector3 dir = -eye.basis.get_column(2) * (pace * (float)res);
	int32_t *to = out.ptrw();
	for (int r = 0; r < rows; r++) {
		for (int c = 0; c < cols; c++) {
			Vector3 at = eye.origin + eye.basis.get_column(0) * (((float)c + 0.5f - (float)cols * 0.5f) * step) - eye.basis.get_column(1) * (((float)r + 0.5f - (float)rows * 0.5f) * step);
			Vector3 p = (at / k + j) * (float)res;
			int n = 0;
			for (float t = 0.0f; t < deep; t += pace, p += dir, n++) {
				int x = (int)std::floor(p.x) - g.ox, y = (int)std::floor(p.y) - g.oy, z = (int)std::floor(p.z) - g.oz;
				if (g.in(x, y, z) && g.mat[g.at(x, y, z)]) {
					to[r * cols + c] = g.mat[g.at(x, y, z)] | (n << 8);
					break;
				}
			}
		}
	}
	return out;
}

int FigureSculptor::cell_count(int b) const {
	int n = 0;
	if (b >= 0 && b < (int)grids.size()) {
		for (uint8_t m : grids[b].mat) {
			n += m != 0;
		}
	}
	return n;
}

int64_t FigureSculptor::digest() const {
	uint64_t h = 1469598103934665603ull;
	auto mix = [&h](uint64_t v) {
		h ^= v;
		h *= 1099511628211ull;
	};
	for (const Grid &g : grids) {
		mix((uint64_t)(uint32_t)g.ox);
		mix((uint64_t)(uint32_t)g.oy);
		mix((uint64_t)(uint32_t)g.oz);
		for (size_t i = 0; i < g.mat.size(); i++) {
			if (g.mat[i]) {
				mix(i);
				mix(((uint64_t)g.mat[i] << 8) | (uint8_t)g.lvl[i]);
			}
		}
	}
	return (int64_t)(h & 0x7fffffffffffffffull);
}

void FigureSculptor::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_materials", "colors", "counts", "surfaces"), &FigureSculptor::set_materials);
	ClassDB::bind_method(D_METHOD("set_joints", "joints"), &FigureSculptor::set_joints);
	ClassDB::bind_method(D_METHOD("set_scales", "scales"), &FigureSculptor::set_scales);
	ClassDB::bind_method(D_METHOD("sculpt", "ops", "cells_per_unit"), &FigureSculptor::sculpt);
	ClassDB::bind_method(D_METHOD("bake", "bones", "factor", "folded", "skinned"), &FigureSculptor::bake);
	ClassDB::bind_method(D_METHOD("set_relax", "times"), &FigureSculptor::set_relax);
	ClassDB::bind_method(D_METHOD("set_round", "on"), &FigureSculptor::set_round);
	ClassDB::bind_method(D_METHOD("set_sways", "rows"), &FigureSculptor::set_sways);
	ClassDB::bind_method(D_METHOD("set_skirt", "bone", "first", "waist", "ring", "z"), &FigureSculptor::set_skirt);
	ClassDB::bind_method(D_METHOD("set_skirt_fold", "first", "height"), &FigureSculptor::set_skirt_fold);
	ClassDB::bind_method(D_METHOD("add", "ops"), &FigureSculptor::add);
	ClassDB::bind_method(D_METHOD("front", "bone", "points", "own"), &FigureSculptor::front);
	ClassDB::bind_method(D_METHOD("bone_box", "bone"), &FigureSculptor::bone_box);
	ClassDB::bind_method(D_METHOD("surface_at", "bone", "points"), &FigureSculptor::surface_at);
	ClassDB::bind_method(D_METHOD("look", "bone", "eye", "step", "cols", "rows", "deep"), &FigureSculptor::look);
	ClassDB::bind_method(D_METHOD("cell_count", "bone"), &FigureSculptor::cell_count);
	ClassDB::bind_method(D_METHOD("digest"), &FigureSculptor::digest);
}
