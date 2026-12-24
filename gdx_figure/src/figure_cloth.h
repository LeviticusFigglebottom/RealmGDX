#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/transform3d.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace godot {

// A skirt, a gown, a robe, a coat's tails: one cloth hung from the waist round both legs. Eight panels, each with a bend at
// the knee; FigureSculptor hangs the cloth's corners on them. A panel is pushed out by whichever leg is behind it and falls
// back with its own weight and swing; the cloth between two legs is stretched from one to the other and never opens.
class FigureCloth : public RefCounted {
	GDCLASS(FigureCloth, RefCounted)

public:
	static const int PANELS = 8;

private:
	bool ready = false, was_still = false;
	float waist = 0, ring = 0, hem = 0, cz = 0, rx[3] = {}, rz[3] = {}, thigh = 0, shin = 0;
	float at_heels = 0.0f; // 1: the skirt hangs down to where a heel meets it
	float base_a[PANELS] = {}, base_b[PANELS] = {};
	float at_a[PANELS] = {}, at_b[PANELS] = {}, v_a[PANELS] = {}, v_b[PANELS] = {};
	Transform3D out[PANELS * 2];
	Vector3 on(int panel, int level) const;
	Vector3 up = Vector3(0, 1, 0); // the world's, in the hips' space: who kneels bent forward has the ground pull from elsewhere
	float kneels(const PackedVector3Array &legs, Vector3 &back) const;
	void need(const PackedVector3Array &legs, float *a, float *b) const;
	static const int SPOTS = 20;
	float slack[SPOTS] = {};
	void hug(const PackedVector3Array &legs, float *a, float *b, float *rest) const;

protected:
	static void _bind_methods();

public:
	// Metres in the hips' space: waist, knee and hem heights, the middle's z, half widths and depths at the three, then the
	// thigh's and shin's reach (their radius and the cloth's thickness). `legs`: hip, knee, ankle, right then left, at rest.
	void set_shape(const PackedFloat32Array &measures, const PackedVector3Array &legs);
	void reset();
	// Moves on by `dt` (0: at once to where it hangs) and sets the sixteen bones from `first`. True while it still moves.
	bool step(const RID &skeleton, int first, const Transform3D &hips, const PackedVector3Array &legs, const Vector3 &drag, float dt);
	TypedArray<Transform3D> panels() const;
};

} // namespace godot
