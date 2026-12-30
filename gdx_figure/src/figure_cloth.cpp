#define _USE_MATH_DEFINES
#include "figure_cloth.h"
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>
#include <cstring>

using namespace godot;

static inline float clampf(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }

void FigureCloth::set_shape(const PackedFloat32Array &g, const PackedVector3Array &rest) {
	if (g.size() < 12 || rest.size() < 6) {
		return;
	}
	// heights and half widths from the waist to the hem; the second fold is halfway down what hangs below the first unless it is given
	const bool given = g.size() >= 15;
	high[0] = g[0];
	high[1] = g[1];
	high[3] = std::min(g[2], given ? g[12] - 0.005f : high[1] - 0.01f);
	high[2] = given ? g[12] : 0.5f * (high[1] + high[3]);
	cz = g[3];
	const int from[4] = { 4, 6, given ? 13 : -1, 8 };
	for (int l = 0; l < LEVELS; l++) {
		rx[l] = from[l] >= 0 ? g[from[l]] : 0.5f * (g[6] + g[8]);
		rz[l] = from[l] >= 0 ? g[from[l] + 1] : 0.5f * (g[7] + g[9]);
	}
	thigh = g[10];
	shin = g[11];
	ready = true;
	std::memset(base, 0, sizeof(base));
	float a[FOLDS][PANELS];
	need(rest, a);
	for (int n = 0; n < FOLDS; n++) {
		for (int i = 0; i < PANELS; i++) {
			base[n][i] = std::max(a[n][i], 0.0f); // where the legs stand at rest the cloth is as it was cut
		}
	}
	reset();
}

void FigureCloth::set_third(int p_first) {
	third = p_first;
}

void FigureCloth::reset() {
	std::memset(at, 0, sizeof(at));
	std::memset(v, 0, sizeof(v));
}

Vector3 FigureCloth::on(int i, int level) const {
	const float t = (float)i * 6.2831853f / (float)PANELS;
	return Vector3(std::sin(t) * rx[level], high[level], std::cos(t) * rz[level] + cz);
}

// How far each fold of each panel has to turn outward from where it was cut so that both legs are inside: the cloth is stretched
// round the two of them like a string round two posts, and from the waist down over what stands out furthest. What a lower fold
// lies on the upper ones feel already: they go out until no fold stands off the one above it by more than bend.
void FigureCloth::need(const PackedVector3Array &p, float (*a)[PANELS]) const {
	// p: hip, knee, ankle of the right leg, then of the left, in the hips' space
	const float TURN = 6.2831853f;
	struct Round {
		Vector3 at;
		float r;
	};
	const int ROUNDS = 16;
	Round rounds[ROUNDS];
	for (int l = 0; l < 2; l++) {
		const Vector3 hip = p[l * 3], knee = p[l * 3 + 1], ankle = p[l * 3 + 2];
		Round *q = rounds + l * 8;
		q[0] = { hip.lerp(knee, 0.45f), thigh * 1.08f };
		q[1] = { hip.lerp(knee, 0.6f), thigh * 1.08f };
		q[2] = { hip.lerp(knee, 0.8f), thigh * 1.04f };
		q[3] = { knee, thigh };
		q[4] = { knee.lerp(ankle, 0.2f), shin };
		q[5] = { knee.lerp(ankle, 0.45f), shin };
		q[6] = { knee.lerp(ankle, 0.75f), shin };
		q[7] = { ankle, shin * 0.7f };
	}
	Vector3 d[PANELS];
	float out_[PANELS], y[PANELS], was[PANELS], rest[FOLDS][PANELS], len[FOLDS][PANELS];
	for (int i = 0; i < PANELS; i++) {
		const float t = (float)i * TURN / (float)PANELS;
		d[i] = Vector3(std::sin(t), 0.0f, std::cos(t));
		out_[i] = on(i, 0).dot(d[i]);
		y[i] = high[0];
		was[i] = 0.0f;
		for (int n = 0; n < FOLDS; n++) {
			const float dx = on(i, n + 1).dot(d[i]) - on(i, n).dot(d[i]), dy = high[n] - high[n + 1];
			rest[n][i] = std::atan2(dx, dy);
			len[n][i] = std::sqrt(dx * dx + dy * dy);
		}
	}
	for (int n = 0; n < FOLDS; n++) {
		float want[PANELS];
		for (float &w : want) {
			w = -1.6f;
		}
		// The angle from straight down at which this fold clears a round at (o, down) from its joint, `l` its own length, `left` what
		// hangs from the joint in all, `before` the way the fold above it goes (cos, sin).
		auto clear = [&](float o, float down, float r, float l, float next, float left, float before) {
			const float d2 = o * o + down * down;
			if (d2 <= r * r) {
				return -1.6f;
			}
			const float t = std::sqrt(d2 - r * r);
			if (t > left + 0.10f) {
				return -1.6f; // bare below the hem
			}
			float turn = std::atan2(o, down) + std::asin(r / std::sqrt(d2));
			// The folds below take their share: each may turn by a bend more, and that lifts what lies on it by as much of the bend as
			// is the fold's share of the way there.
			turn -= bend * 0.95f * (std::max(t - l, 0.0f) + (n == 0 ? std::max(t - l - next, 0.0f) : 0.0f)) / std::max(t, 0.01f);
			turn -= clampf((t - left - 0.02f) / 0.08f, 0.0f, 1.0f) * 0.8f;
			if (n > 0) { // what the fold above has gone past holds this one no more
				const float on_ = o * std::sin(before) + down * std::cos(before);
				if (on_ <= -0.02f) {
					return -1.6f;
				}
				turn = std::min(turn, before + bend) - clampf(1.0f - (on_ + 0.02f) / 0.05f, 0.0f, 1.0f) * 0.8f;
			}
			return turn;
		};
		for (const Round &q : rounds) {
			for (int i = 0; i < PANELS; i++) {
				float left = 0.0f;
				for (int m = n; m < FOLDS; m++) {
					left += len[m][i];
				}
				want[i] = std::max(want[i], clear(q.at.dot(d[i]) - out_[i], y[i] - q.at.y, q.r, len[n][i], len[1][i], left, was[i]));
			}
			// A leg between two panels is held by the cloth from one to the other: both go out until that cloth clears it.
			const Vector3 c(q.at.x, 0.0f, q.at.z);
			const float far_ = c.length();
			if (far_ < 0.02f) {
				continue;
			}
			float t = std::atan2(q.at.x, q.at.z) / TURN * (float)PANELS;
			t = t < 0.0f ? t + (float)PANELS : t;
			const int i = (int)std::floor(t) % PANELS, j = (i + 1) % PANELS;
			// the chord from panel to panel is nearest the middle by this much
			const float u = t - std::floor(t), mid = std::cos((float)M_PI / (float)PANELS) / std::cos((u - 0.5f) * TURN / (float)PANELS);
			float left = 0.0f;
			for (int m = n; m < FOLDS; m++) {
				left += 0.5f * (len[m][i] + len[m][j]);
			}
			const float turn = clear(far_ - 0.5f * (out_[i] + out_[j]) * mid, 0.5f * (y[i] + y[j]) - q.at.y, q.r / mid, 0.5f * (len[n][i] + len[n][j]), 0.5f * (len[1][i] + len[1][j]), left, 0.5f * (was[i] + was[j]));
			want[i] = std::max(want[i], turn);
			want[j] = std::max(want[j], turn);
		}
		for (int i = 0; i < PANELS; i++) {
			a[n][i] = want[i] - rest[n][i];
			const float goes = rest[n][i] + clampf(a[n][i] - base[n][i], 0.0f, MOST); // where the end of this fold has gone
			out_[i] += std::sin(goes) * len[n][i];
			y[i] -= std::cos(goes) * len[n][i];
			was[i] = goes;
		}
	}
}

bool FigureCloth::step(const RID &skeleton, int first, const Transform3D &hips, const PackedVector3Array &legs, const Vector3 &drag, float dt) {
	if (!ready || legs.size() < 6) {
		return false;
	}
	float a[FOLDS][PANELS];
	need(legs, a);
	float open = 0.0f;
	Vector3 d[PANELS];
	for (int i = 0; i < PANELS; i++) {
		const float t = (float)i * 6.2831853f / (float)PANELS;
		d[i] = Vector3(std::sin(t), 0.0f, std::cos(t));
		for (int n = 0; n < FOLDS; n++) {
			a[n][i] = clampf(a[n][i] - base[n][i], 0.0f, MOST);
		}
		for (int n = FOLDS - 1; n > 0; n--) {
			a[n - 1][i] = std::max(a[n - 1][i], a[n][i] - bend);
		}
		open += a[0][i] * std::fabs(d[i].z) / (float)PANELS;
	}
	static const float WIND[FOLDS] = { 0.35f, 0.6f, 0.8f }, SIDE[FOLDS] = { 1.0f, 0.8f, 0.6f }, PULL[FOLDS] = { 150.0f, 110.0f, 85.0f }, DAMP[FOLDS] = { 17.0f, 12.0f, 9.0f };
	float moved = 0.0f;
	for (int i = 0; i < PANELS; i++) {
		const float push = d[i].dot(drag);
		// cloth stretched fore and aft is drawn in at the sides
		const float side = -0.32f * open * std::fabs(d[i].x);
		float before[FOLDS];
		for (int n = 0; n < FOLDS; n++) {
			const float hold = a[n][i], to = std::max(hold, push * WIND[n] + side * SIDE[n] - (n > 0 ? at[0][i] * 0.12f : 0.0f));
			float &now = at[n][i], &goes = v[n][i];
			before[n] = now;
			if (dt <= 0.0f) {
				now = to;
				goes = 0.0f;
				continue;
			}
			goes += ((to - now) * PULL[n] - goes * DAMP[n]) * dt;
			now += goes * dt;
			if (now < hold) { // the leg is there: the cloth goes with it, and has its speed when it is let go
				goes = clampf((hold - before[n]) / dt, -6.0f, 6.0f) * 0.5f;
				now = hold;
			}
			now = clampf(now, -0.5f, MOST);
		}
		for (int n = FOLDS - 1; n > 0; n--) {
			if (at[n][i] - bend > at[n - 1][i]) { // cloth has no hinge: a lower fold that flies takes the upper one along, or is held by it
				at[n][i] = std::max(a[n][i], at[n - 1][i] + bend);
				at[n - 1][i] = std::max(at[n - 1][i], at[n][i] - bend);
				v[n][i] = std::min(v[n][i], v[n - 1][i]);
			}
		}
		for (int n = 0; n < FOLDS; n++) {
			moved = std::max(moved, std::fabs(at[n][i] - before[n]));
		}
	}
	RenderingServer *rs = RenderingServer::get_singleton();
	for (int i = 0; i < PANELS; i++) {
		const Vector3 axis(d[i].z, 0.0f, -d[i].x), w = on(i, 0);
		Basis b[FOLDS];
		for (int n = 0; n < FOLDS; n++) {
			b[n] = Basis(axis, -at[n][i]);
		}
		// A lap is no wider than the knees in it: the panels beside a lifted one are gathered in toward the leg.
		const float lift = clampf((at[0][i] - 0.55f) / 0.6f, 0.0f, 1.0f);
		if (lift > 0.0f && std::fabs(d[i].x) > 0.1f) {
			const float right = d[i].x > 0.0f ? 1.0f : -1.0f;
			const Vector3 arm = b[0].xform(on(i, 1) - w);
			const float reach = std::sqrt(arm.x * arm.x + arm.z * arm.z);
			float knee = 0.0f;
			for (int l = 0; l < 2; l++) {
				knee = std::max(knee, legs[l * 3 + 1].x * right);
			}
			const float want = (knee + thigh) * right - w.x;
			if (reach > 0.05f && std::fabs(want) < std::fabs(arm.x) && std::fabs(want) < reach) {
				const float now = std::atan2(arm.x, arm.z), front = arm.z >= 0.0f ? std::asin(want / reach) : right * (float)M_PI - std::asin(want / reach);
				const Basis yaw(Vector3(0, 1, 0), (front - now) * lift);
				for (Basis &e : b) {
					e = yaw * e;
				}
			}
		}
		Vector3 joint = w; // where the fold's upper edge has gone
		for (int n = 0; n < FOLDS; n++) {
			const Vector3 cut = on(i, n);
			const Transform3D to(b[n], joint - b[n].xform(cut));
			joint = to.xform(on(i, n + 1));
			out[n * PANELS + i] = to;
			const int bone = n < 2 ? first + n * PANELS + i : third + i;
			if (rs && skeleton.is_valid() && (n < 2 || third >= 0)) {
				rs->skeleton_bone_set_transform(skeleton, bone, hips * to);
			}
		}
	}
	return moved > 0.0004f;
}

TypedArray<Transform3D> FigureCloth::panels() const {
	TypedArray<Transform3D> r;
	for (const Transform3D &t : out) {
		r.push_back(t);
	}
	return r;
}

void FigureCloth::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_shape", "measures", "legs"), &FigureCloth::set_shape);
	ClassDB::bind_method(D_METHOD("set_third", "first"), &FigureCloth::set_third);
	ClassDB::bind_method(D_METHOD("set_bend", "rad"), &FigureCloth::set_bend);
	ClassDB::bind_method(D_METHOD("reset"), &FigureCloth::reset);
	ClassDB::bind_method(D_METHOD("step", "skeleton", "first", "hips", "legs", "drag", "dt"), &FigureCloth::step);
	ClassDB::bind_method(D_METHOD("panels"), &FigureCloth::panels);
}
