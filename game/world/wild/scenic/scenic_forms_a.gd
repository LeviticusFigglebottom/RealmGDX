extends "res://world/wild/scenic/scenic_kit.gd"
## Scenic forms, first hand (alpine to deepwood): one function a place, `_<id>()`, from its `form` in SCENIC.md.

const IDS := ["one_tree"]


## The forest: a carved board, a rope fence, and one willow four hundred years old and knee high.
func _one_tree() -> void:
	patch(0, 0, 3.4, 3.0, "lichen", 0.02)
	for i in 9:                                            # the fence round it, open towards him
		var a := TAU * (float(i) + 0.5) / 10.0 + PI * 0.6
		var o := on(cos(a) * 2.3, sin(a) * 2.0)
		bough(o - Vector3(0, 0.1, 0), o + Vector3(rr(-0.04, 0.04), 0.62, 0), 0.035, 0.03, "dead", 5, 0.0, 2)
		if i < 8:
			var a2 := TAU * (float(i) + 1.5) / 10.0 + PI * 0.6
			rope(o + Vector3(0, 0.52, 0), on(cos(a2) * 2.3, sin(a2) * 2.0) + Vector3(0, 0.52, 0), 0.09)
	var t := on(0.0, -0.3)
	limb(PackedVector3Array([t, t + Vector3(0.07, 0.12, 0), t + Vector3(0.02, 0.24, 0.05), t + Vector3(0.12, 0.36, 0.02)]), PackedFloat32Array([0.075, 0.055, 0.04, 0.02]), "bark", 7, 0.4, 0.4)
	for q: Vector3 in [Vector3(-0.24, 0.40, 0.05), Vector3(0.34, 0.44, -0.04), Vector3(0.10, 0.52, 0.18), Vector3(0.05, 0.46, -0.2)]:
		bough(t + Vector3(0.03, 0.25, 0.02), t + q, 0.028, 0.012, "bark", 4, 0.05, 2)
		crown(t + q, Vector3(0.20, 0.11, 0.18), "leaf", 1.0, 0.055, 0.1)
	for i in 6:
		_stone(on(-1.0 + 0.36 * float(i), -1.35 + rr(-0.1, 0.1), 0.06), Vector3(0.18, 0.13, 0.15), 0.3, false)
	var s := on(2.5, 1.7)                                  # THE FOREST
	for x: float in [-0.42, 0.42]:
		bough(s + Vector3(x, -0.1, 0), s + Vector3(x, 1.25, 0), 0.045, 0.04, "dead", 5, 0.0, 2)
	box(s + Vector3(0, 1.0, 0.04), Vector3(1.15, 0.42, 0.05), "dead")
	for k in 9:
		box(s + Vector3(-0.42 + 0.105 * float(k), 1.0 + 0.02 * float(posmod(k, 2)), 0.075), Vector3(0.045, 0.17, 0.012), "char")
	_solid(s + Vector3(0, 0.6, 0), Vector3(1.1, 1.2, 0.2))
	mass(s + Vector3(0.2, 1.40, 0.02), Vector3(0.12, 0.19, 0.11), "featherwhite", 0.1, 1.0, 0.0, 1.0, STONE)
	mass(s + Vector3(0.2, 1.60, 0.03), Vector3(0.09, 0.09, 0.09), "featherwhite", 0.1, 1.0, 0.0, 1.0, STONE)
	gem(s + Vector3(0.2, 1.57, 0.12), 0.018, 0.04, "beak", false)
