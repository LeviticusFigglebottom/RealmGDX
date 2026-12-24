#define _USE_MATH_DEFINES
#include "figure_cloth.h"
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;

static inline float clampf(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }

void FigureCloth::set_shape(const PackedFloat32Array &g, const PackedVector3Array &rest) {
	if (g.size() < 12 || rest.size() < 6) {
		return;
	}
	waist = g[0];
	ring = g[1];
	hem = std::min(g[2], ring - 0.005f);
	cz = g[3];
	for (int l = 0; l < 3; l++) {
		rx[l] = g[4 + l * 2];
		rz[l] = g[5 + l * 2];
	}
	thigh = g[10];
	shin = g[11];
	at_heels = clampf((hem / std::min(rest[2].y, -0.05f) - 0.6f) / 0.2f, 0.0f, 1.0f);
	ready = true;
	for (int i = 0; i < PANELS; i++) {
		base_a[i] = base_b[i] = 0.0f;
	}
	float a[PANELS], b[PANELS];
	need(rest, a, b);
	for (int i = 0; i < PANELS; i++) {
		base_a[i] = std::max(a[i], 0.0f); // where the legs stand at rest the cloth is as it was cut
		base_b[i] = std::max(b[i], 0.0f);
	}
	float za[PANELS] = {}, zb[PANELS] = {};
	for (float &k : slack) {
		k = 0.0f;
	}
	hug(rest, za, zb, slack);
	reset();
}

void FigureCloth::reset() {
	for (int i = 0; i < PANELS; i++) {
		at_a[i] = at_b[i] = v_a[i] = v_b[i] = 0.0f;
	}
	was_still = false;
}

Vector3 FigureCloth::on(int i, int level) const {
	const float t = (float)i * 6.2831853f / (float)PANELS;
	return Vector3(std::sin(t) * rx[level], level == 0 ? waist : (level == 1 ? ring : hem), std::cos(t) * rz[level] + cz);
}

// 0..1: both thighs upright and both shins along the ground; `back` is then the way the shins lie.
float FigureCloth::kneels(const PackedVector3Array &legs, Vector3 &back) const {
	float lies = 1.0f;
	back = Vector3();
	for (int l = 0; l < 2; l++) {
		const Vector3 th = legs[l * 3 + 1] - legs[l * 3], sh = legs[l * 3 + 2] - legs[l * 3 + 1];
		const float high = std::atan2(th.cross(up).length(), -th.dot(up)), flat = std::atan2(sh.cross(up).length(), -sh.dot(up));
		lies = std::min(lies, clampf((flat - 0.85f) / 0.25f, 0.0f, 1.0f) * clampf((0.8f - high) / 0.3f, 0.0f, 1.0f));
		back += Vector3(sh.x, 0.0f, sh.z);
	}
	if (back.length() < 0.05f) {
		return 0.0f;
	}
	back.normalize();
	return lies;
}

// How far each panel has to turn outward from where it was cut, its upper and its lower half, so that both legs are inside:
// the cloth is stretched round the two of them like a string round two posts.
void FigureCloth::need(const PackedVector3Array &p, float *a, float *b) const {
	// p: hip, knee, ankle of the right leg, then of the left, in the hips' space
	const float TURN = 6.2831853f;
	// the angle from straight down at which a line from (0, 0) clears a round of radius r at (out, down)
	auto clear = [](float out_, float down, float r) {
		const float d = std::sqrt(out_ * out_ + down * down);
		return d <= r ? -1.6f : std::atan2(out_, down) + std::asin(r / d);
	};
	struct Round {
		Vector3 at;
		float r;
	};
	Round high[10], deep[16];
	Vector3 back;
	const float knees = kneels(p, back), tip = 0.07f * knees, cap = 0.02f * knees; // on the knees the head of the shin stands out before the joint
	for (int l = 0; l < 2; l++) {
		const Vector3 hip = p[l * 3], knee = p[l * 3 + 1], ankle = p[l * 3 + 2];
		high[l * 3] = { hip.lerp(knee, 0.6f), thigh * 1.08f };
		high[l * 3 + 1] = { knee, thigh };
		high[l * 3 + 2] = { knee.lerp(ankle, 0.35f), shin };
		high[6 + l * 2] = { knee.lerp(ankle, 0.2f), shin };
		high[7 + l * 2] = { knee + (knee - ankle).normalized() * tip, shin + cap };
		Round *q = deep + l * 8;
		q[0] = { knee.lerp(ankle, 0.2f), shin };
		q[1] = { knee.lerp(ankle, 0.45f), shin };
		q[2] = { knee.lerp(ankle, 0.75f), shin };
		q[3] = { ankle, shin * 0.7f };
		q[4] = { hip.lerp(knee, 0.6f), thigh * 1.08f }; // under a short skirt's bend there is still thigh
		q[5] = { hip.lerp(knee, 0.8f), thigh * 1.04f };
		q[6] = { knee, thigh };
		q[7] = { knee + (knee - ankle).normalized() * tip, shin + cap };
	}
	float rest_a[PANELS], rest_b[PANELS], want[PANELS];
	Vector3 d[PANELS], w[PANELS], k[PANELS];
	for (int i = 0; i < PANELS; i++) {
		const float t = (float)i * TURN / (float)PANELS;
		d[i] = Vector3(std::sin(t), 0.0f, std::cos(t));
		w[i] = on(i, 0);
		k[i] = on(i, 1);
		rest_a[i] = std::atan2(k[i].dot(d[i]) - w[i].dot(d[i]), waist - ring);
		rest_b[i] = std::atan2(on(i, 2).dot(d[i]) - k[i].dot(d[i]), ring - hem);
		want[i] = -1.6f;
	}
	// A leg between two panels is held by the cloth from one to the other: both go out until that cloth clears it.
	auto between = [&](const Round &q, const float *from_out, const float *from_y, float *angle) {
		const Vector3 c(q.at.x, 0.0f, q.at.z);
		const float far_ = c.length();
		if (far_ < 0.02f) {
			return;
		}
		float t = std::atan2(q.at.x, q.at.z) / TURN * (float)PANELS;
		t = t < 0.0f ? t + (float)PANELS : t;
		const int i = (int)std::floor(t) % PANELS, j = (i + 1) % PANELS;
		const float down = std::max(0.5f * (from_y[i] + from_y[j]) - q.at.y, 0.0f);
		// the chord from panel to panel is nearest the middle by this much
		const Vector3 way = c / far_;
		const float u = t - std::floor(t), mid = std::cos((float)M_PI / (float)PANELS) / std::cos((u - 0.5f) * TURN / (float)PANELS);
		const float base = 0.5f * (from_out[i] + from_out[j]) * mid;
		const float turn = clear(far_ - base, down, q.r / mid);
		if (way.dot(d[i]) > 0.0f) {
			angle[i] = std::max(angle[i], turn);
			angle[j] = std::max(angle[j], turn);
		}
	};
	float out_w[PANELS], y_w[PANELS];
	for (int i = 0; i < PANELS; i++) {
		out_w[i] = w[i].dot(d[i]);
		y_w[i] = waist;
	}
	for (const Round &q : high) {
		if (&q - high == 2 || &q - high >= 5) {
			if (q.at.y < ring - 0.7f * q.r) { // (a knee just under the bend presses on both: left to the lower half alone it flung it out)
				continue; // that is the lower half's
			}
		}
		between(q, out_w, y_w, want);
		for (int i = 0; i < PANELS; i++) {
			want[i] = std::max(want[i], clear(q.at.dot(d[i]) - out_w[i], std::max(waist - q.at.y, 0.0f), q.r));
		}
	}
	float out_k[PANELS], y_k[PANELS], low[PANELS];
	for (int i = 0; i < PANELS; i++) {
		a[i] = want[i] - rest_a[i];
		const float da = clampf(std::max(a[i] - base_a[i], 0.0f), 0.0f, 1.9f);
		const Vector3 end = w[i] + (k[i] - w[i]).rotated(Vector3(d[i].z, 0.0f, -d[i].x), -da); // where the end of the upper half has gone
		out_k[i] = end.dot(d[i]);
		y_k[i] = end.y;
		low[i] = -1.6f;
	}
	const float drop = ring - hem;
	for (const Round &q : deep) {
		float held[PANELS];
		for (float &h : held) {
			h = -1.6f;
		}
		between(q, out_k, y_k, held);
		for (int i = 0; i < PANELS; i++) {
			held[i] = std::max(held[i], clear(q.at.dot(d[i]) - out_k[i], y_k[i] - q.at.y, q.r));
			const float down = y_k[i] - q.at.y;
			const bool kicked = down > -0.16f && q.at.dot(d[i]) - out_k[i] > 0.02f; // a runner's heel comes up as high as the knee, and the cloth goes over it
			if ((down > 0.05f || kicked) && down < drop + 0.10f) { // neither over the bend nor bare below the hem
				// just under the bend it is the upper half that clears it; the lower half comes in by degrees, not at a stroke
				const float share = kicked ? 1.0f : clampf((down - 0.05f) / 0.04f, 0.0f, 1.0f);
				low[i] = std::max(low[i], held[i] > rest_b[i] ? rest_b[i] + (held[i] - rest_b[i]) * share : held[i]);
			}
		}
	}
	for (int i = 0; i < PANELS; i++) {
		b[i] = low[i] - rest_b[i];
	}
}

// The panels are pushed out until no leg stands in the cloth, each only as far as the leg that touches it asks: the edge
// between two panels is moved by the one the leg is nearer to, and below the bend the upper half gives way as well as the
// lower. The cloth is looked at in level sections, so this is for legs that stand or stride; `need` is for a lap and a
// runner's heels. With `rest`: only measures how deep each spot lies in the cloth as it was cut.
void FigureCloth::hug(const PackedVector3Array &p, float *a, float *b, float *rest) const {
	Vector3 w[PANELS], k[PANELS], h[PANELS], d[PANELS];
	for (int i = 0; i < PANELS; i++) {
		const float t = (float)i * 6.2831853f / (float)PANELS;
		d[i] = Vector3(std::sin(t), 0.0f, std::cos(t));
		w[i] = on(i, 0);
	}
	auto hang = [&](int i) {
		const Vector3 axis(d[i].z, 0.0f, -d[i].x);
		k[i] = w[i] + (on(i, 1) - w[i]).rotated(axis, -a[i]);
		h[i] = k[i] + (on(i, 2) - on(i, 1)).rotated(axis, -b[i]);
	};
	for (int i = 0; i < PANELS; i++) {
		hang(i);
	}
	const float l1 = std::max(waist - ring, 0.05f), l2 = std::max(ring - hem, 0.02f);
	static const float AT[SPOTS / 2] = { 0.35f, 0.6f, 0.8f, 1.0f, 1.2f, 1.4f, 1.6f, 1.8f, 2.0f, 3.0f };	// the last: the head of the shin, above the joint; it tips forward as the knee bends
	const float HEAD = 0.1f;
	for (int round = 0; round < (rest ? 1 : 10); round++) {
		float most = 0.0f;
		for (int q = 0; q < SPOTS; q++) {
			const int l = q / (SPOTS / 2);
			const float t = AT[q % (SPOTS / 2)];
			const Vector3 hip = p[l * 3], knee = p[l * 3 + 1], ankle = p[l * 3 + 2];
			const Vector3 at = t <= 1.0f ? hip.lerp(knee, t) : (t < 2.5f ? knee.lerp(ankle, t - 1.0f) : knee + (knee - ankle).normalized() * HEAD);
			const Vector3 bone = t <= 1.0f ? knee - hip : ankle - knee;
			const float r = (t <= 1.0f ? thigh : (t < 1.9f || t > 2.5f ? shin : shin * 0.55f)) - slack[q];
			// a limb that leans is longer in a level section, the way it leans
			const float len = std::max(bone.length(), 0.01f), up = std::max(std::fabs(bone.y) / len, 0.35f);
			// the section of the cloth at this height
			Vector3 c[PANELS];
			float u[PANELS];
			bool low[PANELS], there[PANELS];
			for (int i = 0; i < PANELS; i++) {
				low[i] = at.y < k[i].y;
				const Vector3 &s = low[i] ? k[i] : w[i], &e = low[i] ? h[i] : k[i];
				u[i] = (s.y - at.y) / std::max(s.y - e.y, 0.01f);
				there[i] = u[i] >= 0.0f && at.y > (low[i] ? h[i].y : k[i].y) - (low[i] ? 0.05f : 0.0f); // (a knee just under one hem is still in the cloth beside it)
				u[i] = clampf(u[i], 0.05f, 1.0f);
				c[i] = s.lerp(e, u[i]);
			}
			for (int i = 0; i < PANELS; i++) {
				const int j = (i + 1) % PANELS;
				if (!there[i] || !there[j]) {
					continue;
				}
				const float ex = c[j].x - c[i].x, ez = c[j].z - c[i].z, el = std::sqrt(ex * ex + ez * ez);
				if (el < 0.005f) {
					continue;
				}
				const Vector3 n(-ez / el, 0.0f, ex / el); // outward: the panels go round from +z to +x
				const float lean = std::fabs(bone.dot(n)) / len;
				const float reach = r * std::sqrt(1.0f + lean * lean * (1.0f / (up * up) - 1.0f));
				const float deep = (at.x - c[i].x) * n.x + (at.z - c[i].z) * n.z + reach;
				if (deep <= 0.0005f) {
					continue;
				}
				if (rest) {
					rest[q] = std::max(rest[q], deep);
					continue;
				}
				most = std::max(most, deep);
				const float s = clampf(((at.x - c[i].x) * ex + (at.z - c[i].z) * ez) / (el * el), 0.0f, 1.0f);
				const float whole = deep / ((1.0f - s) * (1.0f - s) + s * s);
				for (int e = 0; e < 2; e++) {
					const int m = e ? j : i;
					const float go = whole * (e ? s : 1.0f - s) / std::max(d[m].dot(n), 0.5f);
					if (go < 0.0002f) {
						continue;
					}
					if (low[m]) {
						const float arm = u[m] * l2, sum = l1 * l1 + arm * arm;
						a[m] = std::min(a[m] + clampf(go * l1 / sum, 0.0f, 0.4f), 1.9f);
						b[m] = std::min(b[m] + clampf(go * arm / sum, 0.0f, 0.4f), 1.9f);
					} else {
						a[m] = std::min(a[m] + clampf(go / (u[m] * l1), 0.0f, 0.4f), 1.9f);
					}
					hang(m);
				}
			}
		}
		if (most < 0.003f) {
			break;
		}
	}
}

bool FigureCloth::step(const RID &skeleton, int first, const Transform3D &hips, const PackedVector3Array &legs, const Vector3 &drag, float dt) {
	if (!ready || legs.size() < 6) {
		return false;
	}
	up = hips.basis.orthonormalized().xform_inv(Vector3(0, 1, 0));
	Vector3 back;
	const float lies = kneels(legs, back);
	const float bent = std::atan2(up.dot(back), up.y) * lies; // how far they bow forward from the hips
	// how far a limb is from hanging: a stride is hugged, a lap and a heel that comes up behind are gone round
	float lifted = 0.0f;
	for (int l = 0; l < 2; l++) {
		for (int q = 0; q < 2; q++) {
			const Vector3 v = legs[l * 3 + q + 1] - legs[l * 3 + q];
			lifted = std::max(lifted, std::atan2(std::sqrt(v.x * v.x + v.z * v.z), -v.y));
			if (lies > 0.0f) {
				lifted = std::max(lifted, std::atan2(v.cross(up).length(), -v.dot(up)));
			}
		}
	}
	lifted = clampf((lifted - 0.95f) / 0.35f, 0.0f, 1.0f);
	float a[PANELS] = {}, b[PANELS] = {}, flat[PANELS], slope[PANELS], long_[PANELS], behind_[PANELS] = {};
	for (int i = 0; i < PANELS; i++) { // behind who kneels the lower half lies down flat: cut aslant it would stand up past level
		const Vector3 cut = on(i, 2) - on(i, 1);
		flat[i] = 1.9f + (1.5f - std::max(std::atan2(std::sqrt(cut.x * cut.x + cut.z * cut.z), ring - hem), 0.0f) - 1.9f) * lies;
		slope[i] = std::max(std::atan2(std::sqrt(cut.x * cut.x + cut.z * cut.z), ring - hem), 0.0f);
		long_[i] = cut.length();
	}
	if (lifted > 0.0f) {
		need(legs, a, b);
		for (int i = 0; i < PANELS; i++) {
			a[i] = clampf(a[i] - base_a[i], 0.0f, 1.9f) * lifted;
			b[i] = clampf(b[i] - base_b[i], 0.0f, flat[i]) * lifted;
		}
	}
	// Who kneels: the cloth behind falls down to the shins and lies along them. It is longer than that fall: what is over
	// lies in folds (`fall` below); swung out until it cleared them it stood off behind like a fin.
	const float calves = std::max(std::max(legs[1].dot(up), legs[4].dot(up)), std::max(legs[2].dot(up), legs[5].dot(up))) + shin * 1.1f + 0.06f * lies;
	const float drop = std::max(waist * up.y + cz * up.z - calves, 0.05f); // (and over the heels, which stand higher than the calves)
	if (lies > 0.0f) {
		const float over = 0.3f;
		for (int i = 0; i < PANELS; i++) {
			const float t = (float)i * 6.2831853f / (float)PANELS;
			const float w = clampf((back.x * std::sin(t) + back.z * std::cos(t)) * 1.5f, 0.0f, 1.0f) * lies;
			const Vector3 d(std::sin(t), 0.0f, std::cos(t)), axis(d.z, 0.0f, -d.x);
			const float lean = bent * std::max(d.dot(back), 0.0f);
			const float a1 = std::max(over - lean, 0.1f);
			// A hem that does not come down to the shins hangs from its bend, as far out as it has to: it stood off like a tail.
			const float gap = (on(i, 0) + (on(i, 1) - on(i, 0)).rotated(axis, -a1)).dot(up) - calves;
			const float out_ = std::min(std::acos(clampf(gap / std::max(long_[i], 0.02f), 0.0f, 1.0f)), 1.5f);
			flat[i] += (std::max(out_ - lean - slope[i], -0.5f) - flat[i]) * w;
			a[i] += (a1 - a[i]) * w;
			b[i] += (flat[i] - b[i]) * w;
			behind_[i] = w;
			const float fore = -bent * std::min(d.dot(back), 0.0f); // before them it hangs down, not along the bowed trunk
			a[i] = std::max(a[i], fore);
			b[i] = std::max(b[i], fore);
		}
	}
	float open = 0.0f;
	for (int i = 0; i < PANELS; i++) {
		open += std::max(at_a[i], a[i]) * std::fabs(std::cos((float)i * 6.2831853f / (float)PANELS)) / (float)PANELS;
	}
	float to_a[PANELS], to_b[PANELS], was_a[PANELS], was_b[PANELS];
	for (int i = 0; i < PANELS; i++) {
		const float t = (float)i * 6.2831853f / (float)PANELS;
		const Vector3 d(std::sin(t), 0.0f, std::cos(t));
		const float push = d.dot(drag);
		// cloth stretched fore and aft is drawn in at the sides
		const float side = -0.55f * open * std::fabs(std::sin(t));
		const float cut_b = std::atan2((on(i, 2) - on(i, 1)).dot(d), ring - hem);
		to_a[i] = std::max(a[i], push * 0.15f + side);
		to_a[i] += (std::min(a[i], to_a[i]) - to_a[i]) * behind_[i];
		// what hangs from a knee hangs straight down, it does not stand out as it was cut
		const float plumb = -std::min(std::max(at_a[i], 0.0f) * 0.9f, std::max(cut_b, 0.0f) + 0.04f)
				* std::max(clampf(1.0f + 0.65f * d.z * at_heels, 0.0f, 1.0f), lifted); // (a heel holds a long hem, not the bend: hung plumb there it left a bustle)
		to_b[i] = std::max(b[i], push * 0.3f + side * 0.6f + (a[i] > 0.5f ? 0.0f : plumb));
		to_b[i] += (std::min(b[i], to_b[i]) - to_b[i]) * behind_[i];
		was_a[i] = at_a[i];
		was_b[i] = at_b[i];
		if (dt <= 0.0f) {
			at_a[i] = to_a[i];
			at_b[i] = to_b[i];
		} else {
			v_a[i] += ((to_a[i] - at_a[i]) * 150.0f - v_a[i] * 21.0f) * dt;
			// what lay spread over a lap drops when they rise: slower than the legs, it stood out like a board
			const float drops = clampf((at_b[i] - to_b[i] - 0.3f) / 0.3f, 0.0f, 1.0f) * lifted;
			v_b[i] += ((to_b[i] - at_b[i]) * (85.0f + 175.0f * drops) - v_b[i] * (13.0f + 11.0f * drops)) * dt;
			at_a[i] = clampf(std::max(at_a[i] + v_a[i] * dt, a[i]), -0.5f, 1.9f);
			at_b[i] = clampf(std::max(at_b[i] + v_b[i] * dt, b[i]), -0.5f, flat[i]);
		}
	}
	float free_a[PANELS], free_b[PANELS];
	std::copy(at_a, at_a + PANELS, free_a);
	std::copy(at_b, at_b + PANELS, free_b);
	if (lifted < 1.0f) {
		hug(legs, at_a, at_b, nullptr);
	}
	float moved = 0.0f;
	for (int i = 0; i < PANELS; i++) {
		if (lifted > 0.0f && lifted < 1.0f) {
			at_a[i] = free_a[i] + (at_a[i] - free_a[i]) * (1.0f - lifted);
			at_b[i] = free_b[i] + (at_b[i] - free_b[i]) * (1.0f - lifted);
		}
		if (dt <= 0.0f) {
			v_a[i] = v_b[i] = 0.0f;
		} else { // the leg is there: the cloth goes with it, and keeps a little of its speed when it is let go
			if (at_a[i] > free_a[i] + 0.0005f || at_a[i] <= a[i]) {
				v_a[i] = clampf((at_a[i] - was_a[i]) / dt, -5.0f, 5.0f) * 0.2f;
			}
			if (at_b[i] > free_b[i] + 0.0005f || at_b[i] <= b[i]) {
				v_b[i] = clampf((at_b[i] - was_b[i]) / dt, -5.0f, 5.0f) * 0.2f;
			}
		}
		moved = std::max(moved, std::max(std::fabs(at_a[i] - was_a[i]), std::fabs(at_b[i] - was_b[i])));
	}
	RenderingServer *rs = RenderingServer::get_singleton();
	for (int i = 0; i < PANELS; i++) {
		const float t = (float)i * 6.2831853f / (float)PANELS;
		const Vector3 d(std::sin(t), 0.0f, std::cos(t)), axis(d.z, 0.0f, -d.x);
		const Vector3 w = on(i, 0), k = on(i, 1);
		Basis ba(axis, -at_a[i]), bb(axis, -at_b[i]);
		// A lap is no wider than the knees in it: the panels beside a lifted one are gathered in toward the leg.
		const float lift = clampf((at_a[i] - 0.55f) / 0.6f, 0.0f, 1.0f) * (1.0f - lies);
		if (lift > 0.0f && std::fabs(d.x) > 0.1f) {
			const Vector3 arm = ba.xform(k - w);
			const float reach = std::sqrt(arm.x * arm.x + arm.z * arm.z);
			float knee = 0.0f;
			for (int l = 0; l < 2; l++) {
				knee = std::max(knee, legs[l * 3 + 1].x * (d.x > 0.0f ? 1.0f : -1.0f));
			}
			const float want = (knee + thigh) * (d.x > 0.0f ? 1.0f : -1.0f) - w.x;
			if (reach > 0.05f && std::fabs(want) < std::fabs(arm.x) && std::fabs(want) < reach) {
				const float now = std::atan2(arm.x, arm.z), front = arm.z >= 0.0f ? std::asin(want / reach) : (d.x > 0.0f ? (float)M_PI : -(float)M_PI) - std::asin(want / reach);
				const Basis yaw(Vector3(0, 1, 0), (front - now) * lift);
				ba = yaw * ba;
				bb = yaw * bb;
			}
		}
		// Behind who kneels the cloth lies along the shins, not fanned out as it was cut, and ends a hand past the toes: what
		// is longer lies in folds.
		const float behind = clampf(d.dot(back) * 1.5f, 0.0f, 1.0f) * lies;
		if (behind > 0.0f) {
			const Basis yaw(Vector3(0, 1, 0), std::atan2(d.z * back.x - d.x * back.z, d.dot(back)) * 0.75f * behind);
			ba = yaw * ba;
			bb = yaw * bb;
			const float falls = -ba.xform(k - w).dot(up);
			if (falls > drop && falls > 0.05f) {
				ba = ba * Basis::from_scale(Vector3(1.0f, 1.0f + (drop / falls - 1.0f) * behind, 1.0f));
			}
			const Vector3 bend = w + ba.xform(k - w), fall = bb.xform(on(i, 2) - k);
			float toes = 0.0f;
			for (int l = 0; l < 2; l++) {
				toes = std::max(toes, legs[l * 3 + 2].dot(back) + 0.2f);
			}
			const float runs = fall.dot(back), room = std::max(toes - bend.dot(back), 0.05f);
			if (runs > room) {
				bb = bb * Basis::from_scale(Vector3(1.0f, 1.0f + (room / runs - 1.0f) * behind, 1.0f));
			}
		}
		const Transform3D ta(ba, w - ba.xform(w));
		const Transform3D tb(bb, ta.xform(k) - bb.xform(k));
		out[i] = ta;
		out[PANELS + i] = tb;
		if (rs && skeleton.is_valid()) {
			rs->skeleton_bone_set_transform(skeleton, first + i, hips * ta);
			rs->skeleton_bone_set_transform(skeleton, first + PANELS + i, hips * tb);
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
	ClassDB::bind_method(D_METHOD("reset"), &FigureCloth::reset);
	ClassDB::bind_method(D_METHOD("step", "skeleton", "first", "hips", "legs", "drag", "dt"), &FigureCloth::step);
	ClassDB::bind_method(D_METHOD("panels"), &FigureCloth::panels);
}
