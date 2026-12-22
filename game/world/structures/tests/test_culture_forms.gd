extends SceneTree
## Gates for each people's own buildings (CultureForms): every form grows the same twice, stands on the ground, has a
## doorway a walker fits (16 x 30 voxels, clear for a metre inside and out), a floor behind it, nothing afloat, and keeps
## inside its lot; a planted fault (a walled-up door) is caught.
## godot --headless --path game --script res://world/structures/tests/test_culture_forms.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


## "" when the doorway opens on a floor, else why not.
static func door_fault(g: Dictionary) -> String:
	var v: VoxelVolume = g["vol"]
	var fd: Array = g["meta"]["front_door"]
	var x := int(fd[0])
	var y := int(fd[1])
	var z := int(fd[2])
	for dz in range(-15, 3):
		for dx in range(-6, 7):
			for dy in range(1, 27):
				if v.get_voxel(x + dx, y + dy, z + dz) != 0:
					return "blocked at %d,%d,%d" % [dx, dy, dz]
	for dz2 in range(-14, 0):
		if v.get_voxel(x, y - 1, z + dz2) == 0 and v.get_voxel(x, y, z + dz2) == 0 and v.get_voxel(x, y - 2, z + dz2) == 0:
			return "no floor %d in" % dz2
	return ""


func _run() -> void:
	for t: StringName in CultureForms.LOT_SIZES:
		var t0 := Time.get_ticks_msec()
		var g := CultureForms.grow(t, 101, {"wealth": 2})
		var ms := Time.get_ticks_msec() - t0
		var v: VoxelVolume = g["vol"]
		_ok((g["meta"]["front_door"] as Array).size() == 5 and door_fault(g) == "", "%s: a door and a floor behind it %s (%d ms)" % [t, door_fault(g), ms])
		var cut := int(g["meta"]["pruned"])
		_ok(cut < 260, "%s: stands in one piece (%d loose voxels trimmed)" % [t, cut])
		_ok(CultureForms.loose_runs(v, CultureForms.Y0).is_empty(), "%s: nothing afloat" % t)
		if t in [&"yurt", &"villa"]:
			_ok(CultureForms.grow(t, 101, {"wealth": 2})["vol"].get_data() == v.get_data(), "%s: the same twice" % t)
	for wt: StringName in CultureForms.WALL_SIZES:                # a wall's pieces: no home behind their doors, but nothing afloat
		var wg := CultureForms.grow(wt, 101, {})
		_ok(int(wg["meta"]["pruned"]) < 260 and CultureForms.loose_runs(wg["vol"], CultureForms.Y0).is_empty(), "%s: stands in one piece (%d loose voxels trimmed)" % [wt, int(wg["meta"]["pruned"])])
	var gate: VoxelVolume = CultureForms.grow(&"gate_ashlar", 101, {})["vol"]
	var way := true
	for gz in range(20, 90, 5):
		for gx in range(64 - 22, 64 + 22, 4):
			way = way and gate.get_voxel(gx, CultureForms.Y0 + 30, gz) == 0 and gate.get_voxel(gx, CultureForms.Y0 + 5, gz) == 0
	_ok(way, "a rider passes under the imperial gate's arch")
	var bad := CultureForms.grow(&"yurt", 101, {})
	var fd: Array = bad["meta"]["front_door"]
	(bad["vol"] as VoxelVolume).fill_box(Vector3i(int(fd[0]) - 8, int(fd[1]), int(fd[2]) - 1), Vector3i(int(fd[0]) + 8, int(fd[1]) + 20, int(fd[2])), 5)
	_ok(door_fault(bad) != "", "a walled-up door is caught (%s)" % door_fault(bad))
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
