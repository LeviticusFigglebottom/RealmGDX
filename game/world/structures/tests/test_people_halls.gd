extends SceneTree
## The peoples' halls (people_halls.gd): each stands in one piece, the same seed the same hall; its door and the steps to it; the
## floor for council and court free of all but the fire and the seats; every place on a floor with 1.9 m of air, no two in one; with
## all places taken one walks from outside to the player's two places, and from the court out by the side way; smoke has a way out.
## Planted: a bench in the way, a narrow door, a place without a floor, a chest on the floor, a shut crown.
##   godot --headless --path game --script res://world/structures/tests/test_people_halls.gd -- [only=hearthfolk,steppe]

const Halls := preload("res://world/structures/people_halls.gd")
const Y0 := CultureForms.Y0
const STEP := 4                          # 0.25 m
const TALL := 30                         # 1.9 m
const HALF := 4                          # half a walker
const SITS := {&"sit": 8, &"sit_ground": 0, &"": 0}       # what of the seat may stand under one who sits: voxels over his feet

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## A place in voxels of the volume: x and z as they are, y what the feet stand on.
static func at(v: VoxelVolume, p: Dictionary) -> Vector3:
	var sz := v.get_size()
	var m: Vector3 = p["pos"]
	return Vector3(m.x * 16.0 + float(sz.x) * 0.5, m.y * 16.0 + float(Y0), m.z * 16.0 + float(sz.z) * 0.5)


static func named(rows: Array, who: String) -> Dictionary:
	for r: Dictionary in rows:
		if r["name"] == who:
			return r
	return {}


## Those of the rows who are bodies in the way of others.
static func bodies(rows: Array) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return not (String(r["name"]).begins_with("player_") or String(r["name"]).begins_with("rail_") or r["name"] in ["fire", "side_way"]))


static func places_fault(v: VoxelVolume, rows: Array) -> String:
	for r: Dictionary in rows:
		if r["name"] == "fire" or String(r["name"]).begins_with("rail_"):
			continue
		var p := at(v, r)
		var y := int(round(p.y))
		var on := 0
		for dz in range(-3, 4):
			for dx in range(-3, 4):
				var x := int(floor(p.x)) + dx
				var z := int(floor(p.z)) + dz
				on += 1 if v.get_voxel(x, y - 1, z) != 0 else 0
				for up in range(int(SITS[r["sit"]]), TALL + 1):
					if v.get_voxel(x, y + up, z) != 0:
						return "%s: something in his place %d over his feet" % [r["name"], up]
		if on < 45:
			return "%s: no floor (%d of 49)" % [r["name"], on]
		if r["sit"] == &"sit" and v.get_voxel(int(floor(p.x)), y + 6, int(floor(p.z))) == 0:
			return "%s: nothing to sit on" % r["name"]
	var b := bodies(rows)
	b.append(named(rows, "player_listen"))
	b.append(named(rows, "player_step_in"))
	for i in b.size():
		for k in i:
			var gap := Vector2(b[i]["pos"].x - b[k]["pos"].x, b[i]["pos"].z - b[k]["pos"].z).length()
			if gap < 0.6:
				return "%s and %s in one place (%.2f m)" % [b[i]["name"], b[k]["name"], gap]
	return ""


## What stands on the 7.8 x 7.8 m that must be free, or "". One voxel of carpet is floor.
static func floor_fault(v: VoxelVolume, rows: Array) -> String:
	var mid := at(v, named(rows, "fire"))
	var y := int(round(mid.y))
	var cx := int(floor(mid.x))
	var cz := int(floor(mid.z))
	for dz in range(-62, 69):
		for dx in range(-62, 63):
			if v.get_voxel(cx + dx, y - 1, cz + dz) == 0:
				return "a hole at %d, %d" % [dx, dz]
			var r := Vector2(dx, dz).length()
			if r <= 9.0 or (absi(dx) <= 16 and dz >= -52 and dz <= -28):
				continue
			var a := absf(rad_to_deg(atan2(float(dx), float(-dz))))
			var seat := false
			for e: float in [42.0, 85.0, 128.0]:
				seat = seat or (absf(a - e) <= 13.0 and r >= 33.5 and r <= 47.5)
			for up in range(1, TALL + 1):
				if v.get_voxel(cx + dx, y + up, cz + dz) != 0 and not (seat and up < 8):
					return "something at %d, %d, %d over" % [dx, dz, up]
	return ""


## Where a body half a metre wide comes from place `from`, all of `taken` standing where they are. `wall`: a line it may not cross,
## [z, half the gap in it] metres-in-voxels. Returns {out: it came to the open ground, near: the least way left to `to`, side: it came out left}.
static func walk(v: VoxelVolume, from: Vector3, to: Vector3, taken: Array, wall: Array) -> Dictionary:
	var sz := v.get_size()
	var data := v.get_data()
	var lay := sz.x * sz.z
	var free := func(x: int, y: int, z: int) -> bool:
		for b: Vector3 in taken:
			if absf(b.y - float(y)) < 24.0 and Vector2(b.x - float(x) - 0.5, b.z - float(z) - 0.5).length() < 8.0:
				return false
		for dz in range(-HALF, HALF + 1, 2):
			for dx in range(-HALF, HALF + 1, 2):
				if x + dx < 0 or z + dz < 0 or x + dx >= sz.x or z + dz >= sz.z:
					continue
				var c := x + dx + sz.x * (z + dz)
				for up in range(y + STEP, mini(y + TALL, sz.y)):
					if data[c + lay * up] != 0:
						return false
		return true
	var s := Vector3i(int(floor(from.x)), int(round(from.y)), int(floor(from.z)))
	var q: Array[Vector3i] = [s]
	var seen := {s: true}
	var got := {"out": false, "side": false, "near": INF}
	var i := 0
	while i < q.size():
		var p := q[i]
		i += 1
		if absf(float(p.y) - to.y) < 5.0:
			got["near"] = minf(got["near"], Vector2(float(p.x) - to.x, float(p.z) - to.z).length())
		if p.y <= Y0 + 1 and (p.x < 5 or p.x > sz.x - 6 or p.z < 5 or p.z > sz.z - 6):
			got["out"] = true
			if p.x < 5 or p.z < 5:
				got["side"] = true
			if got["near"] < 3.0:
				break
			continue
		for dv: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
			var x := p.x + dv.x
			var z := p.z + dv.y
			if x < 0 or z < 0 or x >= sz.x or z >= sz.z:
				continue
			if not wall.is_empty() and (float(p.z) < float(wall[0])) != (float(z) < float(wall[0])) and absf(float(x) - float(wall[2])) > float(wall[1]):
				continue
			var y := p.y + STEP
			var c2 := x + sz.x * z
			while y > maxi(p.y - STEP, Y0) and data[c2 + lay * (y - 1)] == 0:
				y -= 1
			if (y > Y0 and data[c2 + lay * (y - 1)] == 0) or data[c2 + lay * y] != 0:
				continue
			var n := Vector3i(x, y, z)
			if seen.has(n):
				continue
			seen[n] = true
			if free.call(x, y, z):
				q.append(n)
	return got


## The least clear width through the front door's wall, voxels: the widest gap of each row across it, wherever in the row it lies
## (HouseRoom.measure looks only from the door's middle, and passes over a row whose middle is shut).
static func door_width(v: VoxelVolume, front: Array) -> int:
	var least := 99
	for z in range(int(front[2]) - 6, int(front[2]) + 1):
		var most := 0
		var run := 0
		for x in range(int(front[0]) - 20, int(front[0]) + 21):
			var free := true
			for y in range(int(front[1]) + STEP, int(front[1]) + TALL):
				free = free and v.get_voxel(x, y, z) == 0
			run = run + 1 if free else 0
			most = maxi(most, run)
		least = mini(least, most)
	return least


## What stands in the 1.4 m from the door to player_listen, or "".
static func way_fault(v: VoxelVolume, rows: Array, front: Array) -> String:
	var p := at(v, named(rows, "player_listen"))
	var y := int(round(p.y))
	var taken := bodies(rows).map(func(r: Dictionary) -> Vector3: return at(v, r))
	for z in range(int(p.z), int(front[2]) + 12):
		for dx in range(-11, 12):
			for up in range(0, TALL):
				if v.get_voxel(int(p.x) + dx, y + up, z) != 0:
					return "something at %d, %d, %d over" % [dx, z - int(p.z), up]
	for b: Vector3 in taken:
		if b.z > p.z - 4.0 and absf(b.x - p.x) < 11.0 + 4.0:
			return "a body at %.1f" % ((b.x - p.x) / 16.0)
	return ""


## Whether air goes from the fire up and out over the roof.
static func smokes(v: VoxelVolume, rows: Array) -> bool:
	var mid := at(v, named(rows, "fire"))
	var c := Vector3i(int(mid.x), int(mid.y) + 6, int(mid.z))
	var q: Array[Vector3i] = [c]
	var seen := {c: true}
	var i := 0
	while i < q.size():
		var p := q[i]
		i += 1
		if p.y >= v.get_size().y - 2:
			return true
		for n: Vector3i in [Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			var m := p + n
			if absi(m.x - c.x) > 22 or absi(m.z - c.z) > 22 or seen.has(m) or v.get_voxel(m.x, m.y, m.z) != 0:
				continue
			seen[m] = true
			q.append(m)
	return false


func _run() -> void:
	var only := PackedStringArray()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=").split(",", false)
	var solid := PackedByteArray()
	solid.resize(256)
	solid.fill(1)
	solid[0] = 0
	var first: Dictionary = {}
	for t: StringName in Halls.PIECES:
		var folk := String(t).get_slice("_", 1)
		if not only.is_empty() and not only.has(folk):
			continue
		var t0 := Time.get_ticks_msec()
		var g: Dictionary = Halls.raise(t, 101, {"wealth": 2})
		var ms := Time.get_ticks_msec() - t0
		var v: VoxelVolume = g["vol"]
		var meta: Dictionary = g["meta"]
		var pruned := int(meta["pruned"])
		_ok(pruned < 260 and CultureForms.loose_runs(v, Y0).is_empty(), "%s: stands in one piece (%d loose voxels trimmed; %d ms, %s)" % [t, pruned, ms, v.get_size()])
		_ok((Halls.raise(t, 101, {"wealth": 2})["vol"] as VoxelVolume).get_data() == v.get_data(), "%s: the same seed, the same hall" % t)
		await process_frame
		var room := HouseRoom.measure(v, meta, solid)
		var wide := mini(int(room.get("door", 0)), door_width(v, meta["front_door"]))
		_ok(wide >= 24, "%s: door %.2f m clear" % [t, float(wide) / 16.0])
		_ok(int(room.get("step", 99)) <= STEP, "%s: no step over 0.25 m on the way in (%d)" % [t, int(room.get("step", 99))])
		var council: Array = meta["places"]["council"]
		var court: Array = meta["places"]["court"]
		_ok(floor_fault(v, council) == "", "%s: the floor is free %s" % [t, floor_fault(v, council)])
		_ok(smokes(v, council), "%s: smoke goes out over the fire" % t)
		for kind: String in ["council", "court"]:
			var rows: Array = meta["places"][kind]
			_ok(places_fault(v, rows) == "", "%s, %s: %d places, each on a floor and its own %s" % [t, kind, rows.size(), places_fault(v, rows)])
			_ok(way_fault(v, rows, meta["front_door"]) == "", "%s, %s: 1.4 m from the door to the player's place %s" % [t, kind, way_fault(v, rows, meta["front_door"])])
			var taken := bodies(rows).map(func(r: Dictionary) -> Vector3: return at(v, r))
			var rail: Array = [at(v, named(rows, "rail_1")).z, 12.0, at(v, named(rows, "fire")).x] if kind == "court" else []
			var shut_side := taken + [at(v, named(court, "side_way"))]           # somebody stands in the side door: it is the front one that counts
			var w := walk(v, at(v, named(rows, "player_listen")), at(v, named(rows, "player_step_in")), shut_side, rail)
			_ok(w["out"], "%s, %s: from outside to where the player listens, all places taken" % [t, kind])
			_ok(float(w["near"]) < 3.0, "%s, %s: and on to where he steps in (%.1f)" % [t, kind, w["near"]])
			if kind == "court":
				var led := bodies(rows).filter(func(r: Dictionary) -> bool: return r["name"] != "accused").map(func(r: Dictionary) -> Vector3: return at(v, r))
				var o := walk(v, at(v, named(rows, "accused")), at(v, named(rows, "side_way")), led, [rail[0], -1.0, rail[2]])
				_ok(o["out"] and o["side"] and float(o["near"]) < 3.0, "%s: the accused is led out by the side way (%s)" % [t, str(o)])
			await process_frame
		if first.is_empty():
			first = g
	# ---- planted, each in the hall as it was grown
	if not first.is_empty():
		var v2: VoxelVolume = first["vol"]
		var fd: Array = first["meta"]["front_door"]
		var co: Array = first["meta"]["places"]["council"]
		var whole := v2.get_data()
		var y := int(fd[1])
		v2.fill_box(Vector3i(int(fd[0]) - 72, y, int(fd[2]) - 12), Vector3i(int(fd[0]) + 72, y + 7, int(fd[2]) - 9), 5)
		var side: Array = [at(v2, named(first["meta"]["places"]["court"], "side_way"))]
		var w2 := walk(v2, at(v2, named(co, "player_listen")), at(v2, named(co, "player_step_in")), side, [])
		_ok(way_fault(v2, co, fd) != "", "planted: a bench across the way in is caught (%s)" % way_fault(v2, co, fd))
		_ok(not w2["out"], "planted: and nobody comes in past it")
		v2.set_data(whole)
		v2.fill_box(Vector3i(int(fd[0]) - 16, y, int(fd[2]) - 3), Vector3i(int(fd[0]) + 1, y + 40, int(fd[2])), 5)
		_ok(door_width(v2, fd) < 15, "planted: a door half shut from one side is caught (%d)" % door_width(v2, fd))
		v2.set_data(whole)
		for s: int in [-1, 1]:
			v2.fill_box(Vector3i(int(fd[0]) + mini(s * 6, s * 16), y, int(fd[2]) - 3), Vector3i(int(fd[0]) + maxi(s * 6, s * 16), y + 40, int(fd[2])), 5)
		var slim := HouseRoom.measure(v2, first["meta"], solid)
		_ok(door_width(v2, fd) < 15 and int(slim.get("door", 99)) < 15, "planted: a door narrow from both sides is caught (%d, HouseRoom %d)" % [door_width(v2, fd), int(slim.get("door", 99))])
		v2.set_data(whole)
		var e1 := at(v2, named(co, "hearer_3"))
		v2.fill_box(Vector3i(int(e1.x) - 5, y - 12, int(e1.z) - 5), Vector3i(int(e1.x) + 5, y - 1, int(e1.z) + 5), 0)
		_ok(places_fault(v2, co).contains("no floor"), "planted: a place without a floor is caught (%s)" % places_fault(v2, co))
		_ok(floor_fault(v2, co) != "", "planted: and the hole in the floor")
		v2.set_data(whole)
		var f1 := at(v2, named(co, "fire"))
		v2.fill_box(Vector3i(int(f1.x) + 14, y, int(f1.z) - 4), Vector3i(int(f1.x) + 24, y + 8, int(f1.z) + 4), 5)
		_ok(floor_fault(v2, co) != "", "planted: a chest on the floor is caught")
		v2.set_data(whole)
		v2.fill_box(Vector3i(int(f1.x) - 24, y + 42, int(f1.z) - 24), Vector3i(int(f1.x) + 24, y + 43, int(f1.z) + 24), 5)
		_ok(not smokes(v2, co), "planted: a lid over the fire is caught")
		var two := co.duplicate(true)
		two[2]["pos"] = two[1]["pos"]
		v2.set_data(whole)
		_ok(places_fault(v2, two).contains("one place"), "planted: two in one place are caught")
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
