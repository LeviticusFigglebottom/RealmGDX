extends SceneTree
## Each people's wall, gate, tower, what shuts the gate, and the breach (PeopleWalls): all five there and in one piece; a run
## as long as its place, whole to both ends; a cart and a rider with a lance go through the open gate and nobody through the
## shut one; a watchman has a floor and headroom on wall, gate and tower; one walks in through the breach and not through the wall.
##   godot --headless --path game --script res://world/structures/tests/test_people_walls.gd -- [only=clanfolk,forgefolk]

const Y0 := CultureForms.Y0
const HALF := 24                 # 3 m clear
const HIGH := 58                 # 3.6 m
const STEP := 4                  # RigActor.MAX_STEP

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


static func way_fault(v: VoxelVolume) -> String:
	var sz := v.get_size()
	for z in sz.z:
		for x in range(sz.x / 2 - HALF, sz.x / 2 + HALF):
			for y in range(Y0, Y0 + HIGH):
				if v.get_voxel(x, y, z) != 0:
					return "(something at %d, %d, %d)" % [x - sz.x / 2, y - Y0, z]
	return ""


## How much of the way a shut gate leaves open to one who would go through, a share.
static func leaks(v: VoxelVolume) -> float:
	var sz := v.get_size()
	var open := 0
	for x in range(sz.x / 2 - HALF, sz.x / 2 + HALF):
		for y in range(Y0 + 2, Y0 + 40):
			var hit := false
			for z in sz.z:
				if v.get_voxel(x, y, z) != 0:
					hit = true
					break
			open += 0 if hit else 1
	return float(open) / float(HALF * 2 * 38)


## Whether a body half a metre wide comes from the inner side (z 0) to the outer, no step over STEP, two metres of air over it.
static func walked(v: VoxelVolume) -> bool:
	var sz := v.get_size()
	var lay := sz.x * sz.z
	var top := PackedInt32Array()              # the standing height of every column, -1 where none
	top.resize(lay)
	for z in sz.z:
		for x in sz.x:
			var y := Y0
			while y < Y0 + 24 and v.get_voxel(x, y, z) != 0:
				y += 1
			var free := y < Y0 + 24
			for up in range(0, 30):
				if free and y + up < sz.y and v.get_voxel(x, y + up, z) != 0:
					free = false
			top[x + sz.x * z] = y if free else -1
	var stand := func(x: int, z: int) -> int:  # the highest under the body: -1 where it does not fit
		var hi := -1
		for dz in range(-4, 5):
			for dx in range(-4, 5):
				if x + dx < 0 or x + dx >= sz.x:
					return -1
				var t := top[x + dx + sz.x * clampi(z + dz, 0, sz.z - 1)]
				if t < 0:
					return -1
				hi = maxi(hi, t)
		return hi
	var at := {}
	var q: Array[Vector2i] = []
	for x0 in range(4, sz.x - 4, 2):
		var s0: int = stand.call(x0, 0)
		if s0 >= 0 and s0 <= Y0 + STEP:
			at[Vector2i(x0, 0)] = s0
			q.append(Vector2i(x0, 0))
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		if c.y >= sz.z - 1:
			return true
		for dv: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + dv
			if n.y < 0 or n.x < 4 or n.x > sz.x - 5 or at.has(n):
				continue
			var s: int = stand.call(n.x, n.y)
			if s >= 0 and s - int(at[c]) <= STEP:
				at[n] = s
				q.append(n)
	return false


static func watch_fault(g: Dictionary) -> String:
	var v: VoxelVolume = g["vol"]
	var spots: Array = g["meta"].get("watch", [])
	if spots.is_empty():
		return "nowhere to stand"
	for s: Array in spots:
		var on := 0
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var x := int(s[0]) + dx
				var z := int(s[2]) + dz
				var y := int(s[1]) + Y0
				on += 1 if v.get_voxel(x, y - 1, z) != 0 else 0
				for up in 30:
					if y + up < v.get_size().y and v.get_voxel(x, y + up, z) != 0:
						return "something in his place at %d, %d, %d" % [x, y + up - Y0, z]
		if on < 40:
			return "no floor under him at %s (%d of 49)" % [str(s), on]
	return ""


func _run() -> void:
	var only := PackedStringArray()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=").split(",", false)
	var peoples := {}
	for t: StringName in PeopleWalls.kit_pieces():
		peoples[String(t).get_slice("_", 1)] = true
	var kept := {}
	for p: String in peoples:
		if not only.is_empty() and not only.has(p):
			continue
		for what: String in ["wall", "gate", "tower", "shut", "breach"]:
			var t2 := StringName("%s_%s" % [what, p])
			if not PeopleWalls.has(t2):
				_ok(false, "%s: missing" % t2)
				continue
			var g := PeopleWalls.raise(t2, 101, {"wealth": 2})
			var v: VoxelVolume = g["vol"]
			kept[String(t2)] = g
			var cut := int(g["meta"]["pruned"])
			_ok(cut < 260 and CultureForms.loose_runs(v, Y0).is_empty(), "%s: stands in one piece (%d loose voxels trimmed)" % [t2, cut])
			if what in ["wall", "gate", "tower"]:
				_ok(watch_fault(g) == "", "%s: a watchman has his place %s" % [t2, watch_fault(g)])
			match what:
				"wall":
					var ends := true
					for x: int in [0, v.get_size().x - 1]:
						var most := 0
						for z in v.get_size().z:
							for y in v.get_size().y:
								most = maxi(most, y if v.get_voxel(x, y, z) != 0 else 0)
						ends = ends and most >= Y0 + 24
					_ok(ends and v.get_size().x == 128, "%s: 8 m, whole to both ends" % t2)
					_ok(not walked(v), "%s: nobody walks through it" % t2)
				"gate":
					_ok(way_fault(v) == "", "%s: 3 m clear and 3.6 m high %s" % [t2, way_fault(v)])
				"shut":
					_ok(leaks(v) < 0.12 and (g["meta"]["shut"] as Dictionary).has("how"), "%s: it shuts the way (%d%% open), %s" % [t2, int(leaks(v) * 100.0), str(g["meta"].get("shut"))])
					_ok(v.get_size() == (kept["gate_" + p]["vol"] as VoxelVolume).get_size(), "%s: in its gate's own lot" % t2)
				"breach":
					_ok(walked(v), "%s: one walks in through it" % t2)
			await process_frame
	# ---- planted
	var pg := PeopleWalls.raise(&"gate_hearthfolk", 101, {})
	_ok(leaks(pg["vol"]) > 0.9, "planted: a gate with nothing in it is not shut")
	(pg["vol"] as VoxelVolume).fill_box(Vector3i(70, Y0 + 50, 50), Vector3i(90, Y0 + 52, 60), 5)
	_ok(way_fault(pg["vol"]) != "", "planted: a beam at three metres is caught")
	(pg["meta"]["watch"] as Array)[0][1] = int(pg["meta"]["watch"][0][1]) + 6
	_ok(watch_fault(pg) != "", "planted: a watchman on the air is caught")
	print("SUMMARY %s (%d peoples)" % ["PASS" if fails == 0 else "%d FAILED" % fails, peoples.size()])
	quit(0 if fails == 0 else 1)
