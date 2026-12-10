#pragma once
// VoxelMover (M2 perf, not in the reference): the kinematic voxel-grid mover from the M0 decision ("Bubble NPCs use
// a voxel-grid kinematic mover"), for many actors per call and with no physics server, no trimesh and no state:
// positions and velocities go in, new positions/velocities and an on-floor flag come out (so it is a pure function
// that an authority can run for any number of actors; MULTIPLAYER_READY rules 1-3).
//  - The actor is an axis-aligned box: half width `radius`, height `height`, centred on its position (the capsule
//    centre of a CharacterBody3D with the same radius/height).
//  - Solid voxels are the same as VoxelVolume.build_collision's: id != 0 and palette sway <= 0. Below y = 0 is solid.
//  - Motion is swept per axis in sub-steps of at most 0.45 voxel: X and Z (with an automatic step-up of at most
//    `step` metres onto a ledge), then Y (gravity is the caller's: integrate it into velocity.y).
//  - An actor that starts inside solid voxels (e.g. a wall was built on it) is lifted to the first free spot within
//    `height` above; if there is none it moves without collision so it can never be stuck.
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/variant/dictionary.hpp>
#include "voxel_volume.h"

namespace godot {

class VoxelMover : public RefCounted {
	GDCLASS(VoxelMover, RefCounted)
protected:
	static void _bind_methods();

public:
	float radius = 0.25f, height = 1.6f, step = 0.4f, scale = 1.0f / 16.0f;

	void configure(float p_radius, float p_height, float p_step, float p_scale);
	// positions (metres, box centre), velocities (m/s) -> {positions, velocities, on_floor: PackedByteArray}
	Dictionary move_batch(const Ref<VoxelVolume> &vol, const PackedVector3Array &positions, const PackedVector3Array &velocities, float dt) const;
	// true if the actor box at `position` (metres) overlaps a solid voxel
	bool overlaps(const Ref<VoxelVolume> &vol, const Vector3 &position) const;
};

} // namespace godot
