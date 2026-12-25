#include "figure_bones.h"
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <algorithm>
#include <cmath>

using namespace godot;

enum { HIPS, TORSO, HEAD, UP_ARM_R, LO_ARM_R, HAND_R, UP_ARM_L, LO_ARM_L, HAND_L, UP_LEG_R, LO_LEG_R, FOOT_R, UP_LEG_L, LO_LEG_L, FOOT_L, ALL };
static const Transform3D GONE(Basis(Vector3(), Vector3(), Vector3()), Vector3(0.0, 0.5, 0.0));

void FigureBones::setup(const Array &p_nodes, const PackedInt32Array &p_parents, Object *p_body, int p_head) {
	nodes.clear();
	parent.clear();
	for (int i = 0; i < p_nodes.size(); i++) {
		Node3D *n = Object::cast_to<Node3D>(p_nodes[i]);
		if (!n || i >= p_parents.size()) {
			nodes.clear();
			return;
		}
		nodes.push_back(n);
		parent.push_back(p_parents[i]);
	}
	body = Object::cast_to<Node3D>(p_body);
	head = p_head;
	g.assign(nodes.size(), Transform3D());
	last.assign(nodes.size(), Transform3D());
	dirty = true;
	has_was = false;
}

void FigureBones::set_skeleton(const RID &p_skeleton) {
	skeleton = p_skeleton;
	dirty = true;
}

void FigureBones::set_cloth(const Ref<FigureCloth> &p_cloth, int p_first) {
	cloth = p_cloth;
	panel = p_first;
	cloth_on = true;
	legs.resize(6);
}

void FigureBones::set_parts(const PackedInt32Array &p, const PackedInt32Array &p_gone) {
	const size_t n = p.size() / 2;
	if (part.size() != n) {
		part_last.assign(n, -1);
	}
	part.resize(n);
	part_on.resize(n);
	for (size_t i = 0; i < n; i++) {
		part[i] = p[i * 2];
		part_on[i] = p[i * 2 + 1];
	}
	for (int i = 0; i < p_gone.size(); i++) {
		gone.push_back(p_gone[i]);
	}
}

void FigureBones::set_sways(const Dictionary &p) {
	sway.clear();
	const Array keys = p.keys();
	for (int i = 0; i < keys.size(); i++) {
		const Dictionary d = p[keys[i]];
		Sway s;
		s.bone = keys[i];
		s.on = d["on"];
		s.at = d["at"];
		s.tip = d["tip"];
		s.free = d["free"];
		s.max = d["max"];
		s.p = Vector3(INFINITY, INFINITY, INFINITY);
		sway.push_back(s);
	}
}

void FigureBones::set_face(const Array &p, int p_first) {
	face.resize(p.size());
	for (int i = 0; i < p.size(); i++) {
		face[i] = p[i];
	}
	face_first = p_first;
	face_new = true;
}

void FigureBones::mark() {
	dirty = true;
}

void FigureBones::keep() {
	was.resize(nodes.size());
	for (size_t i = 0; i < nodes.size(); i++) {
		was[i] = nodes[i]->get_transform();
	}
	if (body) {
		body_was = body->get_transform();
	}
	has_was = true;
}

void FigureBones::glide(float secs) {
	if (shown.size() != nodes.size() || (secs <= 0.0f && !gliding)) {
		return;
	}
	gliding = secs > 0.0f;
	secs = gliding ? secs : 0.1f;
	was = shown;
	body_was = body_shown;
	has_was = true;
	glide_s = secs;
	glide_t = 0.0f;
}

void FigureBones::set_bone(int i, const Transform3D &x) {
	if (i >= (int)put.size()) {
		put.resize(i + 1);
	}
	put[i] = x;
	if (skeleton.is_valid()) {
		RenderingServer::get_singleton()->skeleton_bone_set_transform(skeleton, i, x);
	}
}

int64_t FigureBones::sync(const Transform3D &world, bool in_tree, float dt, float f, bool near, double secs) {
	if (nodes.empty() || !body) {
		return 0;
	}
	if (glide_s > 0.0f) {
		glide_t += dt;
		if (glide_t < glide_s) {
			f = std::min(f, glide_t / glide_s);
		} else {
			glide_s = 0.0f;
			has_was = false;
		}
	}
	const bool part_way = f < 1.0f && has_was;
	Transform3D b = body->get_transform();
	if (part_way) {
		b = body_was.interpolate_with(b, f);
	}
	body_shown = b;
	shown.resize(nodes.size());
	const bool full = dirty;
	uint32_t moved = 0;
	for (size_t i = 0; i < nodes.size(); i++) {
		Transform3D now = nodes[i]->get_transform();
		if (part_way) {
			now = was[i].interpolate_with(now, f);
		}
		shown[i] = now;
	}
	if (stepping && nodes.size() == ALL && rest.size() == ALL) {
		own = shown;
		legs_walk(step_how, step_r, step_l);
		shown = own;
	}
	for (size_t i = 0; i < nodes.size(); i++) {
		g[i] = (parent[i] < 0 ? b : g[parent[i]]) * shown[i];
		// Only bones that moved are set: every one that is marks the skeleton, and a marked one is skinned again.
		if (full || g[i] != last[i]) {
			last[i] = g[i];
			moved |= 1u << i;
			set_bone((int)i, g[i]);
		}
	}
	for (const int i : gone) {
		set_bone(i, GONE);
		for (size_t k = 0; k < part.size(); k++) {
			if (part[k] == i) {
				part_last[k] = -1; // folded away and wanted again before it was drawn
			}
		}
	}
	gone.clear();
	// a hand rides on its bone: it is set when that moved, or when another one took its place
	for (size_t i = 0; i < part.size(); i++) {
		if ((moved & (1u << part_on[i])) || part_last[i] != part[i]) {
			part_last[i] = part[i];
			set_bone(part[i], g[part_on[i]]);
		}
	}
	const uint32_t LEG_BITS = 0b111111000000001;
	if (cloth.is_valid() && nodes.size() >= 15 && (cloth_on || (moved & LEG_BITS))) {
		const Transform3D inv = g[0].affine_inverse();
		Vector3 *w = legs.ptrw();
		for (int i = 0; i < 6; i++) {
			w[i] = inv.xform(g[9 + i].origin);
		}
		Vector3 drag;
		if (near && dt > 0.0f && in_tree) {
			const Vector3 at = world.origin;
			if (was_known) {
				const Vector3 v = at.distance_squared_to(was_at) < 1.0f ? (at - was_at) / dt : Vector3();
				going = going.lerp(v, std::min(dt * 8.0f, 1.0f));
			}
			was_at = at;
			was_known = true;
			drag = ((world.basis * g[0].basis).inverse().xform(going) * -0.22f).limit_length(0.8f);
		}
		cloth_on = cloth->step(skeleton, panel, g[0], legs, drag, dt);
	}
	if (near) {
		if (!face.empty() && (face_new || full || (moved & (1u << head)))) {
			face_new = false;
			for (size_t i = 0; i < face.size(); i++) {
				set_bone(face_first + (int)i, g[head] * face[i]);
			}
		}
		swing(in_tree ? world : Transform3D(), moved, dt, secs);
	}
	dirty = false;
	return moved;
}

// Hair, beards and cloaks: each is a weight on a string that wants to hang where it was cut, is slower than the body and
// feels the ground pull. A turn of the head, a step, a run and a breath of wind are all in it.
void FigureBones::swing(const Transform3D &world, uint32_t moved, float dt, double secs) {
	for (Sway &s : sway) {
		const Transform3D x = world * g[s.on];
		const Vector3 home = x.xform(s.tip);
		Vector3 p = s.p;
		if (dt <= 0.0f || !std::isfinite(p.x) || p.distance_squared_to(home) > 1.0f) {
			p = home;
			s.v = Vector3();
		} else {
			const double t = secs + s.bone;
			const Vector3 wind = x.basis.get_column(0) * (float)(std::sin(t * 1.7) * 0.18) + x.basis.get_column(2) * (float)(std::sin(t * 1.1 + 1.0) * 0.14);
			s.v += ((home - p) * 95.0f + Vector3(0, -3.2f, 0) + wind - s.v * 9.0f) * dt;
			p += s.v * dt;
		}
		const float len = s.tip.distance_to(s.at);
		const Vector3 to = x.affine_inverse().xform(p) - s.at, rest = s.tip - s.at;
		Vector3 off = to.normalized() * len - rest;
		const float back = off.dot(s.free) + 0.03f * len;
		if (back < 0.0f) {
			off -= s.free * back; // the body is there
		}
		const Vector3 dir = (rest + off).normalized(), r0 = rest.normalized();
		const float ang = std::acos(std::min(std::max((float)r0.dot(dir), -1.0f), 1.0f));
		Transform3D now;
		if (ang > 0.002f) {
			const Basis b(r0.cross(dir).normalized(), std::min(ang, s.max));
			now = Transform3D(b, s.at - b.xform(s.at));
		}
		s.p = ang < s.max ? p : x.xform(s.at + now.basis.xform(rest));
		if ((moved & (1u << s.on)) || !now.is_equal_approx(s.x) || dt <= 0.0f) {
			s.x = now;
			set_bone(s.bone, g[s.on] * now);
		}
	}
}

// ---------- a pose put on the bones (VoxelRig.set_pose, walk_legs, plant_feet: the same sums) ----------

static const float TOE_OUT = 0.12f, NARROW = 0.72f, VOX = 1.0f / 16.0f;

void FigureBones::set_figure(const Array &p_names, const PackedVector3Array &p_rest, const Dictionary &p_bind, float p_leg_k) {
	names.clear();
	rest.clear();
	bind.assign(p_names.size(), Basis());
	bind_inv.assign(p_names.size(), Basis());
	bound = !p_bind.is_empty();
	leg_k = p_leg_k;
	for (int i = 0; i < p_names.size(); i++) {
		names.push_back(p_names[i]);
		rest.push_back(p_rest[i]);
		if (p_bind.has(p_names[i])) {
			bind[i] = p_bind[p_names[i]];
			bind_inv[i] = bind[i].inverse();
		}
	}
	own.resize(nodes.size());
}

Transform3D FigureBones::rest_in_body(int i) const {
	const int p = parent[i];
	const Transform3D local((p < 0 ? Basis() : bind[p]) * bind_inv[i], rest[i]);
	return p < 0 ? local : rest_in_body(p) * local;
}

Transform3D FigureBones::in_body(int i) const {
	Transform3D t = own[i];
	for (int p = parent[i]; p >= 0; p = parent[p]) {
		t = own[p] * t;
	}
	return t;
}

void FigureBones::read_own() {
	own.resize(nodes.size());
	for (size_t i = 0; i < nodes.size(); i++) {
		own[i] = nodes[i]->get_transform();
	}
}

static inline bool trunk_or_leg(int i) { return i <= TORSO || i >= UP_LEG_R; }

void FigureBones::write(bool far) {
	for (size_t i = 0; i < nodes.size(); i++) {
		if (far && !trunk_or_leg((int)i)) {
			continue;
		}
		if (nodes[i]->get_transform() != own[i]) { // a node that is set tells all that hangs on it
			nodes[i]->set_transform(own[i]);
		}
	}
}

static inline Vector3 vec(const Dictionary &d, const StringName &k) {
	return d.get(k, Vector3());
}

void FigureBones::pose(const Dictionary &p, bool far, float step_room) {
	if (nodes.size() != ALL || rest.size() != ALL || !body) {
		return;
	}
	static const StringName HIPS_OFFSET("hips_offset"), HIPS_ABS("hips_abs"), SHOULDER_R("shoulder_r"), SHOULDER_L("shoulder_l"), ROOT_ROT("root_rot"),
			ROOT_PIVOT("root_pivot"), STEP_W("step_w"), STEP_R("step_r"), STEP_L("step_l"), PLANT("plant"), STEP("step"), FEET("feet");
	for (int i = 0; i < ALL; i++) {
		if (far && !trunk_or_leg(i)) {
			own[i] = nodes[i]->get_transform();
			continue;
		}
		const Basis b = Basis::from_euler(vec(p, names[i]));
		own[i].basis = bound ? (parent[i] < 0 ? Basis() : bind[parent[i]]) * b * bind_inv[i] : b;
		own[i].origin = rest[i];
	}
	Vector3 ho = vec(p, HIPS_OFFSET);
	if (!p.has(HIPS_ABS)) {
		ho = Vector3(ho.x, ho.y < 0.0f ? std::max(ho.y * leg_k, std::min(1.4f * VOX - rest[HIPS].y, ho.y)) : ho.y, ho.z * leg_k);
	}
	if (ho.z > step_room) {
		ho.z = std::max(step_room, 0.0f);
	}
	own[HIPS].origin = rest[HIPS] + ho;
	if (!far && p.has(SHOULDER_R)) {
		own[UP_ARM_R].origin = rest[UP_ARM_R] + vec(p, SHOULDER_R);
	}
	if (!far && p.has(SHOULDER_L)) {
		own[UP_ARM_L].origin = rest[UP_ARM_L] + vec(p, SHOULDER_L);
	}
	const Vector3 rr = vec(p, ROOT_ROT), pivot = vec(p, ROOT_PIVOT);
	const Basis bas = Basis::from_euler(rr);
	const Transform3D whole(bas, pivot - bas.xform(pivot));
	if (body->get_transform() != whole) {
		body->set_transform(whole);
	}
	stepping = false;
	if (rr == Vector3()) {
		if (p.has(STEP_W) && !bound) {
			if (glide_s > 0.0f) {
				stepping = true;
				step_how = vec(p, STEP_W);
				step_r = vec(p, STEP_R);
				step_l = vec(p, STEP_L);
			}
			legs_walk(vec(p, STEP_W), vec(p, STEP_R), vec(p, STEP_L));
		}
		const Vector3 pl = vec(p, PLANT);
		if (pl.x > 0.001f) {
			Vector3 step = vec(p, STEP);
			step.x = std::min((float)step.x, std::max(step_room, 0.0f) + 0.12f);
			legs_stand(pl.x, vec(p, FEET), pl.y > 0.0f ? pl.y : 0.08f, step);
		}
	}
	write(far);
}

void FigureBones::walk_legs(const Vector3 &how, const Vector3 &right, const Vector3 &left) {
	if (nodes.size() != ALL || rest.size() != ALL) {
		return;
	}
	if (stepping) {
		step_how = how;
		step_r = right;
		step_l = left;
		return;
	}
	read_own();
	legs_walk(how, right, left);
	write(false);
}

void FigureBones::plant_feet(float w, const Vector3 &feet, float max_sink, const Vector3 &step) {
	if (nodes.size() != ALL || rest.size() != ALL) {
		return;
	}
	read_own();
	legs_stand(w, feet, max_sink, step);
	write(false);
}

void FigureBones::legs_walk(const Vector3 &how, const Vector3 &right, const Vector3 &left) {
	const Transform3D hips = own[HIPS];
	const Basis hinv = hips.basis.inverse();
	for (int s = 0; s < 2; s++) {
		const int up = s ? UP_LEG_L : UP_LEG_R, lo = up + 1, ft = up + 2;
		const Vector3 st = s ? left : right, at0 = rest_in_body(ft).origin;
		const float up_l = rest[lo].length(), lo_l = rest[ft].length();
		const Vector3 hip = hips.xform(rest[up]);
		const float narrow = 1.0f + (NARROW - 1.0f) * std::fabs(how.z);
		Vector3 ankle(at0.x * narrow + st.x * how.y, at0.y + st.y, at0.z + st.x * how.z);
		const float most = (up_l + lo_l) * 0.997f;
		Vector2 flat(ankle.x - hip.x, ankle.z - hip.z);
		if (flat.length() > most * 0.94f) {
			flat = flat.limit_length(most * 0.94f);
			ankle.x = hip.x + flat.x;
			ankle.z = hip.z + flat.y;
		}
		// A leg too short for it comes up onto the toe (behind) or the heel (before); the foot keeps its spot.
		ankle.y = std::max((float)ankle.y, (float)hip.y - std::sqrt(most * most - (float)flat.length_squared()));
		const Vector3 to = ankle - hip;
		const float d = std::max((float)to.length(), 0.05f);
		const Vector3 n = to / d;
		const float out = (s ? 1.0f : -1.0f) * TOE_OUT;
		const Vector3 fwd(std::sin(out), 0.0f, std::cos(out));
		const Vector3 pole = (fwd - n * fwd.dot(n)).normalized();
		const float ca = std::min(std::max((up_l * up_l + d * d - lo_l * lo_l) / (2.0f * up_l * d), -1.0f), 1.0f);
		const Vector3 knee = hip + (n * ca + pole * std::sqrt(1.0f - ca * ca)) * up_l;
		const Vector3 ux = pole.cross(n), uy = (hip - knee).normalized(), ly = (knee - ankle).normalized();
		const Basis g_up(ux, uy, ux.cross(uy)), g_lo(ux, ly, ux.cross(ly));
		const Basis g_ft = Basis(Vector3(0, 1, 0), out) * Basis(Vector3(1, 0, 0), st.z * 0.017453292519943295f * how.z);
		const Basis want[3] = { hinv * g_up, g_up.inverse() * g_lo, g_lo.inverse() * g_ft };
		for (int k = 0; k < 3; k++) {
			own[up + k].basis = how.x > 0.999f ? want[k] : own[up + k].basis.orthonormalized().slerp(want[k].orthonormalized(), how.x);
		}
	}
}

void FigureBones::set_basis_in_body(int i, const Basis &b) {
	const int p = parent[i];
	const Basis par = p < 0 ? Basis() : in_body(p).basis;
	const Vector3 sc = (par * own[i].basis).get_scale();
	own[i].basis = par.inverse() * b.orthonormalized().scaled_local(sc);
}

void FigureBones::turn(int i, const Vector3 &from, const Vector3 &to) {
	if (from.length_squared() < 1e-10f || to.length_squared() < 1e-10f) {
		return;
	}
	const Vector3 f = from.normalized(), t = to.normalized(), ax = f.cross(t);
	if (ax.length_squared() < 1e-12f) {
		return;
	}
	const Vector3 a = ax.normalized();
	set_basis_in_body(i, Basis(a, f.signed_angle_to(t, a)) * in_body(i).basis);
}

void FigureBones::legs_stand(float w, const Vector3 &feet, float max_sink, const Vector3 &step) {
	Vector3 target[2], hip0[2];
	float yaws[2] = {}, leg[2], heel[2] = {};
	const bool stance = feet != Vector3();
	float drop = 0.0f;
	for (int s = 0; s < 2; s++) {
		const int up = s ? UP_LEG_L : UP_LEG_R;
		const Vector3 r = rest_in_body(up + 2).origin, ankle = in_body(up + 2).origin;
		Vector3 t(ankle.x, r.y, ankle.z);
		if (stance) {
			const float front = s ? 1.0f : -1.0f, out = std::fabs(r.x) > 1e-4f ? (r.x > 0.0f ? 1.0f : -1.0f) : front;
			t = Vector3(r.x + out * feet.x * VOX, r.y, r.z + front * feet.y * 0.5f * VOX);
			yaws[s] = (s ? feet.z * 0.25f : -feet.z) * 0.017453292519943295f;
		}
		target[s] = ankle.lerp(t, w);
		hip0[s] = in_body(up).origin;
		const Vector3 knee0 = in_body(up + 1).origin;
		leg[s] = (hip0[s].distance_to(knee0) + knee0.distance_to(ankle)) * 0.995f;
		const Vector3 q = target[s];
		const float horiz = Vector2(q.x - hip0[s].x, q.z - hip0[s].z).length();
		if (horiz < leg[s]) {
			drop = std::max(drop, (float)(hip0[s].y - q.y) - std::sqrt(leg[s] * leg[s] - horiz * horiz));
		}
	}
	drop = std::min(drop, max_sink);
	if (step != Vector3()) {
		target[1] += Vector3(0.0f, step.y, step.x) * w;
		target[0] += Vector3(0.0f, 0.0f, step.z) * w;
	}
	for (int s = 0; s < 2; s++) {
		Vector3 t = target[s];
		const float v = hip0[s].y - drop * w - t.y;
		Vector2 h(t.x - hip0[s].x, t.z - hip0[s].z);
		const float room = std::sqrt(std::max(leg[s] * leg[s] - v * v, 0.0f)) * 0.98f;
		if (h.length() > room && h.length() > 1e-5f) {
			h = h * (room / h.length());
			t = Vector3(hip0[s].x + h.x, t.y, hip0[s].z + h.y);
		}
		// The back foot far behind the hips rises onto its toes (heel up), the ankle lifted by the toes' lever.
		const float k = s == 0 && h.y < 0.0f && stance ? std::min(std::max(((float)h.length() / std::max(leg[s], 1e-4f) - 0.45f) / 0.3f, 0.0f), 1.0f) : 0.0f;
		if (k > 0.0f) {
			heel[s] = 32.0f * 0.017453292519943295f * k;
			t.y += std::sin(heel[s]) * 2.2f * VOX;
		}
		target[s] = t;
	}
	if (drop > 0.0f) {
		own[HIPS].origin.y -= drop * w;
	}
	for (int s = 0; s < 2; s++) {
		const int up = s ? UP_LEG_L : UP_LEG_R, lo = up + 1, ft = up + 2;
		const Basis rest_fwd = rest_in_body(ft).basis.orthonormalized();
		const Vector3 hip = in_body(up).origin, knee = in_body(lo).origin, ankle = in_body(ft).origin;
		const float l1 = hip.distance_to(knee), l2 = knee.distance_to(ankle);
		const Vector3 to = target[s] - hip, dir = to.normalized();
		const float d = std::min(std::max((float)to.length(), std::fabs(l1 - l2) + 0.001f), l1 + l2 - 0.0005f);
		// The foot's heading: the stance's, or where the pose pointed it.
		Basis fb = in_body(ft).basis.orthonormalized();
		const Vector3 cur = fb.xform(rest_fwd.inverse().xform(Vector3(0, 0, 1)));
		float yaw = Vector2(cur.x, cur.z).length() > 0.05f ? std::atan2(cur.x, cur.z) : 0.0f;
		if (stance) {
			yaw = Math::lerp_angle(yaw, yaws[s], w);
		}
		// The knee goes over the toes, as a real knee does.
		const Vector3 toes(std::sin(yaw), 0.0f, std::cos(yaw));
		Vector3 bend = toes - dir * toes.dot(dir);
		if (bend.length_squared() < 1e-6f) {
			bend = (knee - hip) - dir * (knee - hip).dot(dir);
		}
		bend = bend.normalized();
		const float a = std::acos(std::min(std::max((l1 * l1 + d * d - l2 * l2) / (2.0f * l1 * d), -1.0f), 1.0f));
		const Vector3 knee_new = hip + (dir * std::cos(a) + bend * std::sin(a)) * l1, ankle_new = hip + dir * d;
		turn(up, knee - hip, knee_new - hip);
		const Vector3 knee_now = in_body(lo).origin;
		turn(lo, in_body(ft).origin - knee_now, ankle_new - knee_now);
		// Flat, turned only about the vertical.
		fb = in_body(ft).basis.orthonormalized();
		const Basis flat = Basis(Vector3(0, 1, 0), yaw) * Basis(Vector3(1, 0, 0), heel[s] * w) * rest_fwd;
		set_basis_in_body(ft, fb.is_conformal() ? fb.slerp(flat, w) : flat);
	}
}

void FigureBones::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_figure", "names", "rest", "bind", "leg_k"), &FigureBones::set_figure);
	ClassDB::bind_method(D_METHOD("pose", "pose", "far", "step_room"), &FigureBones::pose);
	ClassDB::bind_method(D_METHOD("walk_legs", "how", "right", "left"), &FigureBones::walk_legs);
	ClassDB::bind_method(D_METHOD("plant_feet", "w", "feet", "max_sink", "step"), &FigureBones::plant_feet);
	ClassDB::bind_method(D_METHOD("glide", "secs"), &FigureBones::glide);
	ClassDB::bind_method(D_METHOD("setup", "nodes", "parents", "body", "head"), &FigureBones::setup);
	ClassDB::bind_method(D_METHOD("set_skeleton", "skeleton"), &FigureBones::set_skeleton);
	ClassDB::bind_method(D_METHOD("set_cloth", "cloth", "first"), &FigureBones::set_cloth);
	ClassDB::bind_method(D_METHOD("set_parts", "pairs", "gone"), &FigureBones::set_parts);
	ClassDB::bind_method(D_METHOD("set_sways", "sways"), &FigureBones::set_sways);
	ClassDB::bind_method(D_METHOD("set_face", "bones", "first"), &FigureBones::set_face);
	ClassDB::bind_method(D_METHOD("mark"), &FigureBones::mark);
	ClassDB::bind_method(D_METHOD("keep"), &FigureBones::keep);
	ClassDB::bind_method(D_METHOD("kept"), &FigureBones::kept);
	ClassDB::bind_method(D_METHOD("sync", "world", "in_tree", "dt", "f", "near", "secs"), &FigureBones::sync);
	ClassDB::bind_method(D_METHOD("drawn", "bone"), &FigureBones::drawn);
	ClassDB::bind_method(D_METHOD("last_set", "bone"), &FigureBones::last_set);
}
