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


## What is wrong with a gate's way, "" when nothing: 2.3 m wide and high, from end to end, from below the ground up; and nothing that
## lies in the ground with air on top of it.
static func gate_fault(v: VoxelVolume, gy: int) -> String:
	var sz := v.get_size()
	for z in sz.z:
		for x in range(sz.x / 2 - 18, sz.x / 2 + 18):
			for y in range(0, gy + 37):
				if v.get_voxel(x, y, z) != 0:
					return "(something at %d, %d, %d)" % [x - sz.x / 2, y - gy, z]
	for z2 in sz.z:
		for x2 in sz.x:
			if v.get_voxel(x2, gy - 1, z2) != 0 and v.get_voxel(x2, gy, z2) == 0:
				return "(turf left at %d, %d)" % [x2 - sz.x / 2, z2]
	return ""


## Where its smoke rises: out of a hole, a pipe or a vent of its roof, never beside it or in the air ("" when sound, or no fire is kept).
static func smoke_fault(g: Dictionary) -> String:
	var a: Array = (g["meta"] as Dictionary).get("smoke", [])
	if a.is_empty():
		return ""
	var v: VoxelVolume = g["vol"]
	var under := 0
	for x in range(-2, 3):
		for z in range(-2, 3):
			for y in range(1, 7):                       # a vent's mouth is hollow for a few voxels
				if v.get_voxel(int(a[0]) + x, int(a[1]) - y, int(a[2]) + z) != 0:
					under += 1
					break
	if under < 21:
		return "only %d of 25 columns under it are roof" % under
	for y2 in range(int(a[1]), v.get_size().y):
		if v.get_voxel(int(a[0]), y2, int(a[2])) != 0:
			return "something stands in it"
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
		_ok(smoke_fault(g) == "", "%s: its smoke leaves by the roof's hole %s %s" % [t, (g["meta"] as Dictionary)["smoke"], smoke_fault(g)])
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
	# Every kind of town gate, in several countries: nothing in the way or hanging over it (the street itself runs through), and no
	# turf of the builder's under it or its walls (a slab of planks hung over the road in the palisade's gate, green at the posts' feet).
	var craft := preload("res://world/grammar/voxel_craft.gd").new()
	for kind: String in ["palisade", "gatehouse"]:
		for where: Array in [["temperate_meadow", "hearthfolk"], ["deepwood", "clanfolk"], ["pine_upland", "fjordfolk"], ["mixed_forest", "fenfolk"]]:
			var gg: Dictionary = craft.grow_structure(kind, 211, {"biome": where[0], "culture": where[1], "variant": "town", "wealth": 2})
			_ok(gate_fault(gg["vol"], int(gg["meta"]["gy"])) == "", "%s gate, %s in the %s: the way is clear %s" % [kind, where[1], where[0], gate_fault(gg["vol"], int(gg["meta"]["gy"]))])
			if where[1] == "clanfolk":
				var pv: VoxelVolume = gg["vol"]
				var mid := pv.get_size().x / 2
				pv.fill_box(Vector3i(mid - 20, int(gg["meta"]["gy"]) + 2, 40), Vector3i(mid + 20, int(gg["meta"]["gy"]) + 5, 70), 1)
				_ok(gate_fault(pv, int(gg["meta"]["gy"])) != "", "%s gate: planks hung across it are caught" % kind)
	_ok(gate_fault(gate, CultureForms.Y0) == "", "imperial gate: the way is clear %s" % gate_fault(gate, CultureForms.Y0))
	var hang := CultureForms.grow(&"boat_longhouse", 101, {})
	hang["meta"]["smoke"] = [88, 98 + CultureForms.Y0, 48]       # where it began before: between the two stems, a metre and a half over the hole
	_ok(smoke_fault(hang) != "", "planted: smoke that begins in the air over the hole is named")
	var bad := CultureForms.grow(&"yurt", 101, {})
	var fd: Array = bad["meta"]["front_door"]
	(bad["vol"] as VoxelVolume).fill_box(Vector3i(int(fd[0]) - 8, int(fd[1]), int(fd[2]) - 1), Vector3i(int(fd[0]) + 8, int(fd[1]) + 20, int(fd[2])), 5)
	_ok(door_fault(bad) != "", "a walled-up door is caught (%s)" % door_fault(bad))
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
