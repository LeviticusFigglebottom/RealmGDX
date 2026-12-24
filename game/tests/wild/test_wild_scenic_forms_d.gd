extends SceneTree
## Cloud Y, the scenic forms of the fourth hand (game/world/wild/scenic/scenic_forms_d.gd). They stand before their places are in
## data/surfacing/scenic.json, so test_wild_scenic SC7 does not see them yet. Headless, no world, seconds.
##   SD1  each of the six is made: a mesh, every corner at a place, at most 60 000 triangles and 46 m, the spot and the way to it open
##   SD2  what is hard is solid: a body cannot walk through the drums, the rocks, the wall, the stalk or the near post; and
##        no solid stands where nothing is built
##   SD3  the same key gives the same form, on this thread and on the workers', another key another; it lies on the slope
##   SD4  no two are alike, and ScenicPieces holds each under one hand only
##
## Run: godot --headless --path game --script res://tests/wild/test_wild_scenic_forms_d.gd
## Planted: SCENIC_FORMS_D_PLANT=1 takes the solids of one form away; SD2 must fail.

const SC := preload("res://tests/wild/test_wild_scenic.gd")
const D := preload("res://world/wild/scenic/scenic_forms_d.gd")
## Places inside something hard, at the height of a man's belt or below.
const HARD := {
	"agate_log": [Vector3(4.2, 0.6, -1.3), Vector3(1.8, 0.6, -2.9), Vector3(-0.8, 0.5, -4.7), Vector3(-5.5, 0.5, -8.0), Vector3(-3.3, 0.4, -0.75)],
	"combed_gold": [Vector3(-7.6, 0.8, -3.6), Vector3(-4.4, 0.8, -2.5), Vector3(-3.4, 0.8, -5.4), Vector3(0.4, 0.8, -3.3), Vector3(2.2, 0.8, -5.6), Vector3(4.7, 0.8, -3.0), Vector3(1.75, 0.3, -1.35)],
	"flowering_boots": [],
	"hand_wall": [Vector3(-4.5, 1.0, -3.4), Vector3(-2.0, 1.0, -3.4), Vector3(0.0, 1.0, -3.4), Vector3(2.0, 1.0, -3.4), Vector3(4.5, 1.0, -3.4), Vector3(2.55, 0.3, -1.55)],
	"lace_lady": [Vector3(0.0, 1.0, -2.75)],
	"red_thread": [Vector3(-1.15, 0.5, -0.95), Vector3(-1.95, 0.3, -0.63)]}

var checks := 0
var fails := 0
var _made := {}
var _lock := Mutex.new()


func _initialize() -> void:
	_run()
	print("test_wild_scenic_forms_d: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _corners(m: Dictionary) -> PackedVector3Array:
	return m["arrays"][Mesh.ARRAY_VERTEX]


func _on_worker(i: int) -> void:
	var m := ScenicPieces.make(String(D.IDS[i]), 77)
	_lock.lock()
	_made[D.IDS[i]] = m
	_lock.unlock()


func _run() -> void:
	ScenicPieces.groups()
	var plant := OS.get_environment("SCENIC_FORMS_D_PLANT") == "1"
	var bad: Array[String] = []
	var soft: Array[String] = []
	var other: Array[String] = []
	var twice: Array[String] = []
	var said: Array[String] = []
	var seen := {}
	var task := WorkerThreadPool.add_group_task(_on_worker, D.IDS.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for id: String in D.IDS:
		if not ScenicPieces.has(id):
			bad.append(id + ": not in ScenicPieces")
			continue
		var t0 := Time.get_ticks_usec()
		var m := ScenicPieces.make(id, 77)
		var ms := float(Time.get_ticks_usec() - t0) / 1000.0
		if plant and id == "lace_lady":
			m["solids"] = []
		bad.append_array(SC.form_faults(id, m))
		var tris := (m["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0
		if m.has("glow"):
			for q: Vector3 in (m["glow"] as Array)[Mesh.ARRAY_VERTEX]:
				if not q.is_finite():
					bad.append(id + ": a light at no place")
					break
			tris += (m["glow"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0
		if tris < 1000.0 or tris > 60000.0:
			bad.append("%s: %d triangles" % [id, tris])
		said.append("%s %d, %.0f ms" % [id, tris, ms])
		var vs := _corners(m)
		for p: Vector3 in HARD[id]:
			if not (m["solids"] as Array).any(func(s: Array) -> bool: return _inside(s, p)):
				soft.append("%s: walks through %s" % [id, p])
		for s: Array in m["solids"]:
			var inv := Transform3D(Basis(Vector3.UP, float(s[2])), s[0] as Vector3).affine_inverse()
			var box := AABB((s[1] as Vector3) * -0.5, s[1]).grow(0.15)
			var n := 0
			for q in vs:
				if box.has_point(inv * q):
					n += 1
					if n >= 12:
						break
			if n < 12:
				soft.append("%s: a solid at %s with nothing in it" % [id, s[0]])
		if _corners(ScenicPieces.make(id, 77)) != vs or _corners(_made[id]) != vs:
			other.append(id + ": another form the second time")
		if _corners(ScenicPieces.make(id, 78)) == vs:
			other.append(id + ": the key changes nothing")
		var up := ScenicPieces.make(id, 77, func(x: float, _z: float) -> float: return x * 0.12)
		if _corners(up) == vs:
			other.append(id + ": does not follow the ground")
		if not SC.form_faults(id, up).is_empty():
			other.append(id + ": unsound on a slope")
		if seen.has(hash(vs)):
			twice.append("%s is %s" % [id, seen[hash(vs)]])
		seen[hash(vs)] = id
		if ScenicPieces.ids().count(id) != 1:
			twice.append(id + ": built by two hands")
	_gate("SD1", D.IDS.size() == 6 and bad.is_empty(), "each of the six is whole, bounded, and leaves the spot open", "%s; %s" % [str(bad.slice(0, 6)), ", ".join(said)])
	_gate("SD2", soft.is_empty(), "what is hard is solid, and nothing else is", str(soft.slice(0, 6)))
	_gate("SD3", other.is_empty(), "the same key gives the same form on any thread, and it lies on the slope", str(other.slice(0, 6)))
	_gate("SD4", twice.is_empty() and seen.size() == 6, "no two alike, each built once", str(twice))


static func _inside(s: Array, p: Vector3) -> bool:
	var l := Transform3D(Basis(Vector3.UP, float(s[2])), s[0] as Vector3).affine_inverse() * p
	var h: Vector3 = (s[1] as Vector3) * 0.5
	return absf(l.x) <= h.x and absf(l.y) <= h.y and absf(l.z) <= h.z
