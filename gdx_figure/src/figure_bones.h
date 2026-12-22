#pragma once
#include "figure_cloth.h"
#include <godot_cpp/classes/node3d.hpp>
#include <godot_cpp/variant/array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <vector>

namespace godot {

// The drawn skin's bones, once a frame for every person in sight (VoxelRig.sync_skin). It walks the rig's bone nodes, sets in
// the renderer's skeleton only what moved, and what rides on them: the hand and hat parts that show, the living face, the
// skirt and what sways. The same sums as the script's own way (VoxelRig._sync_script), which stays for a game without this
// library and for the test that holds the two together (test_figure_bones.gd).
class FigureBones : public RefCounted {
	GDCLASS(FigureBones, RefCounted)

	struct Sway {
		int bone, on;
		Vector3 at, tip, free, p, v;
		float max;
		Transform3D x;
	};
	RID skeleton;
	std::vector<Node3D *> nodes;
	std::vector<int> parent;
	Node3D *body = nullptr;
	std::vector<Transform3D> g, last, was, put;
	Transform3D body_was;
	std::vector<int> part, part_on, part_last, gone;
	std::vector<Sway> sway;
	std::vector<Transform3D> face;
	int face_first = 0, head = 2, panel = 0;
	bool face_new = false, dirty = true, cloth_on = true, has_was = false;
	Ref<FigureCloth> cloth;
	PackedVector3Array legs;
	Vector3 was_at, going;
	bool was_known = false;
	float glide_s = 0.0f, glide_t = 0.0f;
	bool gliding = false;
	// a walker's feet while he glides: where the gait has them now (RigAnimator.legs_on), put there from the hips as drawn
	bool stepping = false;
	Vector3 step_how, step_r, step_l;
	std::vector<Transform3D> shown; // the own transforms as they were drawn last
	Transform3D body_shown;
	void set_bone(int i, const Transform3D &x);
	// what set_pose needs of the rig: rest places, a figure's bind (BONES order), the legs
	std::vector<Vector3> rest;
	std::vector<Basis> bind, bind_inv;
	std::vector<StringName> names;
	bool bound = false;
	float leg_k = 1.0f;
	std::vector<Transform3D> own; // the bones' own transforms while a pose is put together
	Transform3D rest_in_body(int i) const;
	Transform3D in_body(int i) const;
	void write(bool far);
	void read_own();
	void legs_walk(const Vector3 &how, const Vector3 &right, const Vector3 &left);
	void legs_stand(float w, const Vector3 &feet, float max_sink, const Vector3 &step);
	void turn(int i, const Vector3 &from, const Vector3 &to);
	void set_basis_in_body(int i, const Basis &b);
	void swing(const Transform3D &world, uint32_t moved, float dt, double secs);

protected:
	static void _bind_methods();

public:
	// `p_nodes` the bone nodes (they must outlive this), `p_parents` each one's parent among them (-1: the body node).
	void setup(const Array &p_nodes, const PackedInt32Array &p_parents, Object *p_body, int p_head);
	void set_skeleton(const RID &p_skeleton);
	void set_cloth(const Ref<FigureCloth> &p_cloth, int p_first);
	// what shows now: [bone, the body bone it rides on, ...]; `p_gone` bones to fold away once
	void set_parts(const PackedInt32Array &p_pairs, const PackedInt32Array &p_gone);
	void set_sways(const Dictionary &p_sways);
	void set_face(const Array &p_bones, int p_first);
	void set_figure(const Array &p_names, const PackedVector3Array &p_rest, const Dictionary &p_bind, float p_leg_k);
	// VoxelRig.set_pose without the hands' part; `far`: trunk and legs only.
	void pose(const Dictionary &p_pose, bool far, float step_room);
	void walk_legs(const Vector3 &how, const Vector3 &right, const Vector3 &left);
	void plant_feet(float w, const Vector3 &feet, float max_sink, const Vector3 &step);
	// The next pose is reached over `secs` from where the bones are drawn now (people a few steps off, posed 20 times a
	// second and drawn as if at every frame). 0: he is posed in every frame from now on; the last way is still gone.
	void glide(float secs);
	void mark(); // set every bone at the next sync
	void keep(); // the bones as they stand now are the ones to draw away from (TickSmooth)
	bool kept() const { return has_was; }
	// `f` how far from the kept bones to the present ones (1: the present); `near` the living parts too. The moved bones, a bit each.
	int64_t sync(const Transform3D &world, bool in_tree, float dt, float f, bool near, double secs);
	Transform3D drawn(int i) const { return i >= 0 && i < (int)last.size() ? last[i] : Transform3D(); }
	Transform3D last_set(int i) const { return i >= 0 && i < (int)put.size() ? put[i] : Transform3D(); } // for the test
};

} // namespace godot
