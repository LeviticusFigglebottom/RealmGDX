class_name RigStyle
extends Resource
## Data for RigAnimator: static poses, keyframed clips and the procedural gait's numbers. Saved as .tres
## under res://rig/styles/ (tools/make_styles.gd writes them from RigStyleDefaults), so a fighting style,
## a culture's gait or a creature's swagger is a different file, not different code.
##
## Pose:  {bone: Vector3 degrees (euler, YXZ), "hips_offset": Vector3 voxels}. Bones left out stay at rest
##        (or keep what a lower layer gave them, for upper-body poses).
##        Pitch (x): negative swings a hanging limb forward/up, positive backward; for a knee or the
##        foot, positive bends back. Yaw (y): positive turns toward the figure's left (+x). Roll (z):
##        positive tips toward +x (so a right arm, at -x, goes out with negative z).
## Clip:  {keys: [[seconds, pose name], ...], loop: bool, mask: &"upper" | &"full",
##         windup: s, active: [s, s] (attacks: when the hitbox is live), length: s}

@export var style_name := &"default"
## Gait numbers (see RigAnimator._locomotion).
@export var gait := {}
## Everything else that tunes the procedural layers (breath, landing, hit reactions, death).
@export var tuning := {}
@export var poses := {}
@export var clips := {}


func pose(name: StringName) -> Dictionary:
	return poses.get(name, {})


func clip(name: StringName) -> Dictionary:
	return clips.get(name, {})


func g(key: StringName, fallback := 0.0) -> float:
	return float(gait.get(key, fallback))


func t(key: StringName, fallback := 0.0) -> float:
	return float(tuning.get(key, fallback))
