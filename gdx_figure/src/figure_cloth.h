#pragma once
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_vector3_array.hpp>
#include <godot_cpp/variant/transform3d.hpp>
#include <godot_cpp/variant/typed_array.hpp>

namespace godot {

// A skirt, a gown, an apron, a robe, a coat's tails: one cloth hung from the waist round both legs. Eight panels of three folds, one
// bend over the knee and one under it; FigureSculptor hangs the cloth's corners on them. A panel is pushed out by whichever leg is behind it and falls
// back with its own weight and swing; the cloth between two legs is stretched from one to the other and never opens.
class FigureCloth : public RefCounted {
	GDCLASS(FigureCloth, RefCounted)

public:
	static const int PANELS = 8;

private:
	static const int FOLDS = 3, LEVELS = 4;
	static constexpr float MOST = 1.9f;
	bool ready = false;
	int third = -1;
	float bend = 0.35f; // rad: no fold turns further off its cut than the one above it by more, so the last off the first by 40 degrees and what the cloth is cut wider below
	float high[LEVELS] = {}, rx[LEVELS] = {}, rz[LEVELS] = {}, cz = 0, thigh = 0, shin = 0;
	float base[FOLDS][PANELS] = {}, at[FOLDS][PANELS] = {}, v[FOLDS][PANELS] = {};
	Transform3D out[PANELS * FOLDS];
	Vector3 on(int panel, int level) const;
	void need(const PackedVector3Array &legs, float (*a)[PANELS]) const;

protected:
	static void _bind_methods();

public:
	// Metres in the hips' space: waist, knee and hem heights, the middle's z, half widths and depths at the three, then the
	// thigh's and shin's reach (their radius and the cloth's thickness); then the second fold's height, half width and depth. `legs`: hip, knee, ankle, right then left, at rest.
	void set_shape(const PackedFloat32Array &measures, const PackedVector3Array &legs);
	// The bones of the third folds begin here (the first sixteen lie elsewhere: step()). -1: nothing hangs on them.
	void set_third(int first);
	void set_bend(float rad) { bend = rad; } // (a test plants a hinge that gives way: 1.8)
	void reset();
	// Moves on by `dt` (0: at once to where it hangs) and sets the sixteen bones from `first`, and the third folds' eight. True while it still moves.
	bool step(const RID &skeleton, int first, const Transform3D &hips, const PackedVector3Array &legs, const Vector3 &drag, float dt);
	TypedArray<Transform3D> panels() const;
};

} // namespace godot
