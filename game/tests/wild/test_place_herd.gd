extends SceneTree
## The beasts of a place that graze by day (PlaceHerd), on land made for the test.
##   PH1  by day the flock is out before the place, apart, off road, water, wood and steep ground, and the dog is by its master, on the ground
##        that is there
##   PH2  the hour comes while somebody looks: they walk, no step longer than a walk is, out by the gate and home again
##   PH3  they look for other grass through the day, and never far
##   PH4  folded by the player's hand they stay in; where there is no grass they stay in
##   PH5  the body grown again round them: nobody moves
##   PH6  a beast is drawn where it stands, whoever holds it and wherever that lies; planted: held as before 25 December
## Run: godot --headless --path game --script res://tests/wild/test_place_herd.gd

const Herd := preload("res://world/pois/bodies/place_herd.gd")
const MID := Vector2(140.0, -60.0)
const YAW := 0.7
const HALF := Vector2(9.0, 8.0)

var _passed := 0
var _failed := 0


class Land extends WildPlaces.Terrain:
	var bare := false
	func height(x: float, z: float) -> float:
		return 20.0 + 0.12 * (x - 140.0) + (2.0 * maxf(0.0, x - 148.0) if x > 148.0 else 0.0)
	func road_edge(x: float, _z: float) -> float:
		return absf(x - 143.0) - 1.0
	func forest(_x: float, _z: float) -> float:
		return 1.0 if bare else 0.0


func _initialize() -> void:
	_run.call_deferred()


func _gate(what: String, ok: bool, label: String, detail := "") -> void:
	_passed += int(ok)
	_failed += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", what, label, detail])


func _herd(land: Land) -> Herd:
	var h := Herd.new()
	h.mid = MID
	h.yaw = YAW
	h.half = HALF
	h.floor_y = 21.0
	h.terrain = land
	h.floor_of = func(x: float, _z: float) -> float: return -1.0 if x < 0.0 else 0.0      # the yard falls away on her side
	h.gate = _at(Vector3(4.0, 0.0, 2.0))
	h.front = _at(Vector3(1.0, 0.0, 8.0))
	for i in 5:
		h.add({"clip": "lie", "out": {"hours": [6.0, 20.0], "graze": [2.0, 13.0], "shut": "fold", "gate": "act:fold"}}, _at(Vector3(3.0 + 0.6 * i, 0.0, -1.0)), YAW, _rec(_at(Vector3(3.0 + 0.6 * i, 0.0, -1.0))))
	h.add({"clip": "lie", "out": {"hours": [5.5, 20.5], "by": "person:day"}}, _at(Vector3(-6.0, -1.0, 0.0)), YAW, _rec(_at(Vector3(-6.0, -1.0, 0.0))))
	return h


func _rec(at: Vector3) -> Dictionary:
	return {"pos": at, "at": at, "yaw": YAW, "clip": "lie"}


func _at(p: Vector3) -> Vector3:
	return Basis(Vector3.UP, YAW) * p + Vector3(MID.x, 21.0, MID.y)


func _hooks(kind: String) -> Array:
	return [{"kind": kind, "pos": _at(Vector3(-2.0, -1.0, 6.0)), "yaw": YAW}] if kind == "person:day" else []


func _pos(h: Herd) -> Array:
	return h.beasts.map(func(b: Dictionary) -> Vector3: return b["rec"]["pos"])


## So many seconds of looking on: the longest step of a tenth of a second (metres a second), how near the gate each beast came.
func _look(h: Herd, seconds: float, hour: float, did := {}) -> Array:
	var worst := 0.0
	var by := []
	by.resize(h.beasts.size())
	by.fill(INF)
	for i in int(seconds * 10.0):
		if i % 5 == 0:
			h.tend(hour, false, _hooks, did)
		var was := _pos(h)
		h.step(0.1)
		var now := _pos(h)
		for q in now.size():
			worst = maxf(worst, Vector2(now[q].x - was[q].x, now[q].z - was[q].z).length() / 0.1)
			by[q] = minf(by[q], Vector2(now[q].x - h.gate.x, now[q].z - h.gate.z).length())
	return [worst, by]


func _out_right(h: Herd) -> String:
	for i in 5:
		var p: Vector3 = h.beasts[i]["rec"]["pos"]
		var off := PoiBody.turn(Vector2(p.x, p.z) - MID, -YAW)
		if off.y < HALF.y + 1.9 or off.y > HALF.y + 13.1 or absf(off.x) > HALF.x + 6.0:
			return "%d at %s of the place" % [i, off]
		if h.terrain.road_edge(p.x, p.z) < 1.4 or p.x > 148.6 or absf(p.y - h.terrain.height(p.x, p.z)) > 0.05:
			return "%d on bad ground %s" % [i, p]
		for j in i:
			if p.distance_to(h.beasts[j]["rec"]["pos"]) < Herd.APART_M * 0.6:
				return "%d in %d" % [i, j]
	return ""


func _run() -> void:
	var h := _herd(Land.new())
	h.tend(12.0, false, _hooks, {})
	var wrong := _out_right(h)
	var dog: Dictionary = h.beasts[5]["rec"]
	var master: Vector3 = _hooks("person:day")[0]["pos"]
	_gate("PH1", wrong == "" and Vector2(dog["pos"].x - master.x, dog["pos"].z - master.z).length() < 1.3 and is_equal_approx(dog["pos"].y, 20.0) and dog["clip"] == "sit" and h.beasts.slice(0, 5).all(func(b: Dictionary) -> bool: return b["rec"]["clip"] == "graze"),
		"by day the flock grazes before the place, the dog by its master", "%s, dog %.1f m from her, %s" % [wrong, dog["pos"].distance_to(master), dog["clip"]])
	var lazy := _herd(Land.new())
	lazy.tend(3.0, false, _hooks, {})
	var in_bed: bool = range(6).all(func(i: int) -> bool: return lazy.beasts[i]["rec"]["pos"].is_equal_approx(lazy.beasts[i]["home"]))
	var went := _look(lazy, 60.0, 6.5)
	var there := _out_right(lazy)
	var home := _look(lazy, 80.0, 20.6)
	var back: bool = range(6).all(func(i: int) -> bool: return lazy.beasts[i]["rec"]["pos"].distance_to(lazy.beasts[i]["home"]) < 0.1 and lazy.beasts[i]["rec"]["clip"] == "lie")
	var gated: bool = range(5).all(func(i: int) -> bool: return went[1][i] < 0.2 and home[1][i] < 0.2)
	_gate("PH2", in_bed and there == "" and back and gated and maxf(went[0], home[0]) < Herd.DOG_MPS + 0.05, "they walk out by the gate in the morning and home in the evening",
		"in the fold at 3 %s, out %s, home %s, gate %s %s, fastest %.2f m/s" % [in_bed, there, back, went[1], home[1], maxf(went[0], home[0])])
	var moved := {}
	var first := _pos(h)
	var strayed := ""
	for q in 12:
		_look(h, 14.0, 12.0 + q * 0.2)
		strayed = _out_right(h) if strayed == "" else strayed
		for i in 5:
			if _pos(h)[i].distance_to(first[i]) > 1.0:
				moved[i] = true
	_gate("PH3", moved.size() >= 4 and strayed == "", "they look for other grass, and do not stray", "%d of 5 moved; %s" % [moved.size(), strayed])
	h.tend(14.6, true, _hooks, {"fold": 0})
	var folded: bool = range(5).all(func(i: int) -> bool: return h.beasts[i]["rec"]["pos"].is_equal_approx(h.beasts[i]["home"]))
	var wood := Land.new()
	wood.bare = true
	var none := _herd(wood)
	none.tend(12.0, false, _hooks, {})
	_gate("PH4", folded and range(5).all(func(i: int) -> bool: return none.beasts[i]["rec"]["pos"].is_equal_approx(none.beasts[i]["home"])), "folded, or where no grass is, they are in")
	var old := _herd(Land.new())
	old.tend(11.0, false, _hooks, {})
	_look(old, 5.0, 11.1)
	var fresh := _herd(Land.new())
	fresh.take_over(old)
	fresh.tend(11.1, false, _hooks, {})
	_gate("PH5", _pos(fresh) == _pos(old) and _pos(_herd(Land.new())) != _pos(old), "grown again round them nobody moves")
	var place := Node3D.new()
	root.add_child(place)
	place.global_transform = Transform3D(Basis(Vector3.UP, 1.1), Vector3(500.0, 30.0, -200.0))
	var si := StandIns.make(place, "Beasts")
	var good := Node3D.new()
	si.add_child(good)
	var bad := Node3D.new()
	place.add_child(bad)
	_gate("PH6", good.global_transform.is_equal_approx(Transform3D.IDENTITY) and not bad.global_transform.is_equal_approx(Transform3D.IDENTITY), "a beast is drawn where it stands",
		"held %s, as before %s" % [good.global_position, bad.global_position])
	place.queue_free()
	print("test_place_herd: %d/%d passed" % [_passed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
