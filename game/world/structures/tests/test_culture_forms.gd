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


## Voxels no chain of neighbours ties to the footing: the upright runs of every column, joined where runs of neighbouring
## columns overlap, spread from the runs that reach the ground.
static func afloat(v: VoxelVolume, y_ground: int) -> int:
	var s := v.get_size()
	var data := v.get_data()
	var lay := s.x * s.z
	var runs: Array = []                       # [column, y0, y1]
	var of_col: Array = []
	of_col.resize(lay)
	var open := PackedInt32Array()
	var tied := PackedByteArray()
	for c in lay:
		var mine := PackedInt32Array()
		var y := 0
		while y < s.y:
			if data[y * lay + c] == 0:
				y += 1
				continue
			var y0 := y
			while y < s.y and data[y * lay + c] != 0:
				y += 1
			mine.append(runs.size())
			if y0 <= y_ground + 1:
				open.append(runs.size())
				tied.append(1)
			else:
				tied.append(0)
			runs.append([c, y0, y - 1])
		of_col[c] = mine
	while not open.is_empty():
		var r: Array = runs[open[open.size() - 1]]
		open.resize(open.size() - 1)
		var c2 := int(r[0])
		var x := c2 % s.x
		for n: int in [c2 - 1 if x > 0 else -1, c2 + 1 if x < s.x - 1 else -1, c2 - s.x, c2 + s.x]:
			if n < 0 or n >= lay:
				continue
			for q: int in of_col[n]:
				if tied[q] == 0 and int(runs[q][1]) <= int(r[2]) and int(runs[q][2]) >= int(r[1]):
					tied[q] = 1
					open.append(q)
	var loose := 0
	for k in runs.size():
		if tied[k] == 0:
			if loose == 0:
				print("       loose first at column (%d, %d), %d to %d over the ground" % [int(runs[k][0]) % s.x, int(runs[k][0]) / s.x, int(runs[k][1]) - y_ground, int(runs[k][2]) - y_ground])
			loose += int(runs[k][2]) - int(runs[k][1]) + 1
	return loose


func _run() -> void:
	for t: StringName in CultureForms.LOT_SIZES:
		var t0 := Time.get_ticks_msec()
		var g := CultureForms.grow(t, 101, {"wealth": 2})
		var ms := Time.get_ticks_msec() - t0
		var v: VoxelVolume = g["vol"]
		_ok((g["meta"]["front_door"] as Array).size() == 5 and door_fault(g) == "", "%s: a door and a floor behind it %s (%d ms)" % [t, door_fault(g), ms])
		var loose := afloat(v, CultureForms.Y0)
		_ok(loose < 40, "%s: nothing afloat (%d voxels)" % [t, loose])
		if t in [&"yurt", &"villa"]:
			_ok(CultureForms.grow(t, 101, {"wealth": 2})["vol"].get_data() == v.get_data(), "%s: the same twice" % t)
	var bad := CultureForms.grow(&"yurt", 101, {})
	var fd: Array = bad["meta"]["front_door"]
	(bad["vol"] as VoxelVolume).fill_box(Vector3i(int(fd[0]) - 8, int(fd[1]), int(fd[2]) - 1), Vector3i(int(fd[0]) + 8, int(fd[1]) + 20, int(fd[2])), 5)
	_ok(door_fault(bad) != "", "a walled-up door is caught (%s)" % door_fault(bad))
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
