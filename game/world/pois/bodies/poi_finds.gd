class_name PoiFinds
extends RefCounted
## What a place gives its first finder (an act's `first`, data/surfacing/wild_places.json) lies there to be seen until he has it: beside the
## thing its deed is done at, on whatever is there to lay it on, else on the ground. Its forms are data (surfacing/bodies/_finds.json), carved
## by PoiFine; nobody stumbles over them. PoiBody.make calls `lay`; `marks.found` (ValleyPlaces.body_state) says what is gone. Any thread.

const FORMS := "surfacing/bodies/_finds.json"
const AHEAD: Array[float] = [0.55, 0.7, 0.4, 0.85, 1.0]        # how far before him who stands there, best first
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
	var best := Vector3.INF
	var score := -INF
	for a in AHEAD.size():
		for s2 in ASIDE.size():
			var p := from + Vector3(ASIDE[s2], 0.0, AHEAD[a]).rotated(Vector3.UP, yaw)
			var top := _top(c, c.vi(p.x), c.vk(p.z), foot)
			if top < 0:
				continue
			var up := float(top - foot) * PoiCanvas.S
			var good := (2.0 if up > 0.3 else 0.0) - 0.2 * float(a) - 0.1 * float(s2) - (absf(up) if up <= 0.3 else 0.0)
			if good > score:
				score = good
				best = Vector3(p.x, float(top - c.gy) * PoiCanvas.S, p.z)
	if best.is_finite():
		return best
	return from + Vector3(0.0, 0.0, 0.5).rotated(Vector3.UP, yaw)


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
