extends "res://world/structures/tests/test_quarter_things.gd"
## The rows of test_quarter_things for what stands on a village's and a town's common ground (CommonThings, docs/cloud/dg/COMMON_GROUND.md),
## and the arcade walked from end to end, the steps climbed. Every row has its planted fault.
## godot --headless --path game --script res://world/structures/tests/test_common_things.gd [-- only=arcade,well_house]


func _list() -> Array:
	dark = [&"corner_stone", &"gutter_mouth"]
	var own := CommonThings.new()
	var before := QuarterThings.new()
	return CultureForms.THING_SIZES.keys().filter(func(t: StringName) -> bool: return own.has_method("_" + String(t)) and not before.has_method("_" + String(t)))


func _count() -> int:
	return 19


func _one(t: StringName, rules: Dictionary, fronts: Dictionary) -> void:
	super(t, rules, fronts)
	if t == &"arcade":
		var good := true
		for sd: int in [101, 202, 303, 404, 505, 606, 707, 808]:
			good = good and _along(CultureForms.grow(t, sd, {"wealth": sd % 4})["vol"])
		var shut: VoxelVolume = CultureForms.grow(t, 101, {"wealth": 1})["vol"]
		shut.fill_box(Vector3i(80, Y0, 0), Vector3i(82, Y0 + 30, 63), 5)
		_ok("arcade: walked under from end to end, two abreast", good, _along(shut))
	if t == &"old_steps":
		var g := CultureForms.grow(t, 303, {"wealth": 1})
		var v: VoxelVolume = g["vol"]
		var top := v.get_column_top(v.get_size().x / 2, 10) - Y0 + 1
		_ok("old_steps: they end level with ground 1.5 m higher", top == CommonThings.RISE and absf(float(top) / 16.0 - _rise()) < 0.01, top == CommonThings.RISE + 2)


func _rise() -> float:
	return float(CommonRules.table()["things"]["old_steps"]["rise_m"])


## A strip 1.2 m wide and 1.9 m high, free over its whole length.
func _along(v: VoxelVolume) -> bool:
	var sz := v.get_size()
	for z0 in range(2, sz.z - 20):
		var free := true
		for x in range(6, sz.x - 6, 2):
			for z in range(z0, z0 + 20, 2):
				for y in range(Y0 + 2, Y0 + 31, 2):
					if v.get_voxel(x, y, z) != 0:
						free = false
						break
				if not free:
					break
			if not free:
				break
		if free:
			return true
	return false
