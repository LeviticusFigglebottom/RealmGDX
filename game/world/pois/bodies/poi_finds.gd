extends RefCounted
## What a place gives its first finder (an act's `first`, data/surfacing/wild_places.json) lies there to be seen until he has it: beside the
## thing its deed is done at, on whatever is there to lay it on, else on the ground. Its forms are data (surfacing/bodies/_finds.json), carved
## by PoiFine; nobody stumbles over them. PoiBody.make calls `lay`; `marks.found` (ValleyPlaces.body_state) says what is gone. Any thread.

const FORMS := "surfacing/bodies/_finds.json"
const AHEAD: Array[float] = [0.55, 0.7, 0.4, 0.85, 1.0, 0.25, 0.1]        # how far before him who stands there, best first
const ASIDE: Array[float] = [0.0, -0.3, 0.3, -0.55, 0.55]
const TABLE_M := 1.25                                          # nobody lays a thing higher than he sees
const CM := 0.01

static var _lock := Mutex.new()
static var _of := {}


## The finds of a kind: [[the choice that gives it, the item]].
static func of(kind: String) -> Array:
	_lock.lock()
	if _of.is_empty():
		var all: Dictionary = PoiStyle._json(WildPlaces.DATA_REL).get("places", {})
		for k: String in all:
			var p: Dictionary = all[k]
			var out: Array = []
			for one: Dictionary in p.get("more", []):
				var eff: Dictionary = one.get("effect", {})
				if eff.has("first"):
					out.append([String(one["id"]), String((eff["first"] as Dictionary)["item"])])
			var also: Dictionary = p.get("also", {})
			for id: String in also:
				if (also[id] as Dictionary).has("first"):
					out.append([id, String((also[id]["first"] as Dictionary)["item"])])
			_of[k] = out
	var got: Array = _of.get(kind, [])
	_lock.unlock()
	return got


static func lay(c: PoiCanvas, spec: Dictionary) -> void:
	var gone: Dictionary = (spec["marks"] as Dictionary).get("found", {})
	for one: Array in of(String(spec["kind"])):
		if gone.has(one[0]):
			continue
		var form: Dictionary = (PoiStyle._json(FORMS).get("finds", {}) as Dictionary).get(one[1], {})
		if form.is_empty():
			continue
		var at := spot(c, spec, String(one[0]), form)
		PoiFine.put(c, "find", at, PoiFine.stood(TAU * c.h(int(at.x * 40.0), int(at.z * 40.0), 977)), {"solid": false, "parts": form["parts"]})


## Where it lies: metres from the middle and the floor.
static func spot(c: PoiCanvas, spec: Dictionary, choice: String, form: Dictionary) -> Vector3:
	var names: Array[String] = ["act:" + choice]
	names.append_array(Array(form.get("by", []), TYPE_STRING, &"", null))
	names.append_array(["act:search", "act:ritual", "act:view", "act:help"])
	var from := Vector3.INF
	var yaw := PI
	for n in names:
		for h: Dictionary in c.hooks:
			if String(h["kind"]) == n:
				from = h["pos"]
				yaw = float(h.get("yaw", 0.0))
				break
		if from.is_finite():
			break
	if not from.is_finite():
		var s := PoiBody.spot_of(String(spec["kind"]))
		from = Vector3(s.x, PoiBody.land_at(spec, s.x, s.y) if String(PoiBody.row(String(spec["kind"])).get("lay", "level")) == "open" else 0.0, s.y)
	var foot := c.vy(from.y)
	var never := {}                                            # voxels one does not lay a thing on: water, and what PoiFine puts a carved cask in place of
	for q: Dictionary in c.get_meta(PoiGem.META, []):
		if String(q["form"]) == "fine" and String(q["what"]) != "chest":
			for cell: int in q["cells"]:
				never[cell] = true
	var wet := c.ids("water")
	var best := Vector3.INF
	var score := -INF
	for a in AHEAD.size():
		for s2 in ASIDE.size():
			var p := from + Vector3(ASIDE[s2], 0.0, AHEAD[a]).rotated(Vector3.UP, yaw)
			var top := _top(c, c.vi(p.x), c.vk(p.z), foot)
			if top < 1 or never.has(PoiGem.cell(c, c.vi(p.x), top - 1, c.vk(p.z))) or c.vol.get_voxel(c.vi(p.x), top - 1, c.vk(p.z)) in wet:
				continue
			var up := float(top - foot) * PoiCanvas.S
			var good := (2.0 if up > 0.3 else 0.0) - 0.2 * float(a) - 0.1 * float(s2) - (absf(up) if up <= 0.3 else 0.0)
			for g: Dictionary in c.plants:                          # not in a tuft of reeds
				var o := (g["at"] as Transform3D).origin
				if Vector2(o.x - p.x, o.z - p.z).length() < 0.35:
					good -= 1.5
					break
			if good > score:
				score = good
				best = Vector3(p.x, float(top - c.gy) * PoiCanvas.S, p.z)
	if best.is_finite():
		return best
	var last := from + Vector3(0.0, 0.0, 0.25).rotated(Vector3.UP, yaw)      # nowhere level: on whatever is under his hand
	var y := foot + int(TABLE_M * PoiCanvas.INV)
	while y > maxi(foot - 4, 1) and c.vol.get_voxel(c.vi(last.x), y - 1, c.vk(last.z)) == 0:
		y -= 1
	last.y = float(y - c.gy) * PoiCanvas.S if y > maxi(foot - 4, 1) else from.y
	return last


## The finds of a canvas, taken from what is carved with the body: they are laid last, on what is drawn in the end.
static func apart(c: PoiCanvas) -> Array:
	var out: Array = []
	var rest: Array = []
	for q: Dictionary in c.get_meta(PoiGem.META, []):
		(out if String(q.get("what", "")) == "find" else rest).append(q)
	if not out.is_empty():
		c.set_meta(PoiGem.META, rest)
	return out


## Each on the surface that is there when all is made: smooth earth, living rock, a board. `faces`: the triangles one walks on; `seen`: surfaces that
## are drawn finer than one walks on them (rock), as arrays of a mesh. Its land where there is none.
static func settle(finds: Array, faces: PackedVector3Array, seen: Array, spec: Dictionary) -> void:
	for q: Dictionary in finds:
		var at: Vector3 = (q["xf"] as Transform3D).origin
		var land := PoiBody.land_at(spec, at.x, at.z)
		var y := under(faces, at.x, at.z, at.y + 0.6)
		for arr: Array in seen:
			y = maxf(y, under_drawn(arr, at.x, at.z, at.y + 0.6))
		if y < land and y > land - 0.3 or not is_finite(y):      # a skin that dives into the turf there, or nothing of the body at all
			y = land
		q["xf"] = Transform3D((q["xf"] as Transform3D).basis, Vector3(at.x, y, at.z))


## The same of a drawn surface (arrays of a mesh).
static func under_drawn(arr: Array, x: float, z: float, top: float) -> float:
	if arr.size() < Mesh.ARRAY_MAX or not arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return -INF
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	return under(arr[Mesh.ARRAY_VERTEX], x, z, top, ix)


## The highest of these triangles at (x, z) that is no higher than `top`; -INF for none. `ix`: their corners, where they share them.
static func under(v: PackedVector3Array, x: float, z: float, top: float, ix := PackedInt32Array()) -> float:
	var out := -INF
	var shared := not ix.is_empty()
	for t in range(0, (ix.size() if shared else v.size()) - 2, 3):
		var a := v[ix[t]] if shared else v[t]
		var b := v[ix[t + 1]] if shared else v[t + 1]
		var c := v[ix[t + 2]] if shared else v[t + 2]
		if a.x < x and b.x < x and c.x < x or a.x > x and b.x > x and c.x > x or a.z < z and b.z < z and c.z < z or a.z > z and b.z > z and c.z > z:
			continue
		var d := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(d) < 1e-7:
			continue
		var p := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / d
		var q := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / d
		if p < -1e-4 or q < -1e-4 or p + q > 1.0001:
			continue
		var y := p * a.y + q * b.y + (1.0 - p - q) * c.y
		if y <= top and y > out:
			out = y
	return out


## The first free layer over what lies at (i, k), if it is level for a hand's breadth round and open above; -1.
static func _top(c: PoiCanvas, i: int, k: int, foot: int) -> int:
	var n := 0
	for dk: int in [0, -1, 1]:
		for di: int in [0, -1, 1]:
			if i + di < 1 or k + dk < 1 or i + di >= c.sx - 1 or k + dk >= c.sz - 1:
				return -1
			var y := foot + int(TABLE_M * PoiCanvas.INV)
			var ground := c.stand[i + di + (k + dk) * c.sx]
			if c.vol.get_voxel(i + di, y, k + dk) != 0:
				return -1
			while y > maxi(ground, 1) and c.vol.get_voxel(i + di, y - 1, k + dk) == 0:
				y -= 1
			if di == 0 and dk == 0:
				n = y
			elif y != n:
				return -1
	return n if n >= foot - 4 else -1


## Its form, with PoiFine's chisel.
static func carve(f: PoiFine, more: Dictionary) -> void:
	for a: Array in more["parts"]:
		var at := Vector3(a[1], a[2], a[3]) * CM
		match String(a[0]):
			"box":
				f.box(at, Vector3(a[4], a[5], a[6]) * CM, String(a[7]), float(a[8]), Basis(Vector3.UP, deg_to_rad(float(a[9]))), 0.92)
			"pole":
				f.pole(at, Vector3(a[4], a[5], a[6]) * CM, float(a[7]) * CM, float(a[8]) * CM, String(a[9]))
			"lathe", "lying":
				var prof := PackedVector2Array()
				for q in range(7, a.size(), 2):
					prof.append(Vector2(a[q], a[q + 1]) * CM)
				if String(a[0]) == "lathe":
					f.lathe(prof, 12, String(a[5]), float(a[6]), float(a[4]), Transform3D(Basis.IDENTITY, at))
				else:
					f.lathe(prof, 10, String(a[5]), float(a[6]), 1.0, Transform3D(Basis(Vector3.UP, deg_to_rad(float(a[4]))) * Basis(Vector3.RIGHT, PI * 0.5), at))
			"loop":
				var turn := Basis(Vector3.RIGHT, PI * 0.5) if float(a[7]) > 0.0 else Basis.IDENTITY
				var r := float(a[4]) * CM
				for q in 10:
					f.pole(at + turn * Vector3(cos(TAU * q / 10.0) * r, 0.0, sin(TAU * q / 10.0) * r), at + turn * Vector3(cos(TAU * (q + 1) / 10.0) * r, 0.0, sin(TAU * (q + 1) / 10.0) * r),
						float(a[5]) * CM, float(a[5]) * CM, String(a[6]), 1.0, 5)
