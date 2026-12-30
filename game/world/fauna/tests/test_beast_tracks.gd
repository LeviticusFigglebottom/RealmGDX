extends SceneTree
## The prints of beasts (BeastTracks): only where the ground takes them, the shape and the way of each beast, a pool that does
## not grow, and nothing at all written while nobody leaves a print.
## Run headless: --script res://world/fauna/tests/test_beast_tracks.gd

var _ok_n := 0
var _bad := 0


func _ok(ok: bool, what: String) -> void:
	if ok:
		_ok_n += 1
	else:
		_bad += 1
		print("  FAIL ", what)


func _initialize() -> void:
	var on := [BeastTracks.On.SNOW]
	var steep := [0.0]
	var t := BeastTracks.new()
	root.add_child(t)
	t.setup(func(x: float, _z: float) -> float: return x * float(steep[0]), func(_x: float, _z: float) -> Array: return [on[0], Color(0.4, 0.4, 0.4)])
	var seen := {}
	for id: String in ["deer", "fox", "rabbit", "otter", "swan", "lynx", "brown_bear", "squirrel", "hedgehog"]:
		var r := t.rule(id)
		_ok(not r.is_empty() and not (r.prints as Dictionary).is_empty(), "%s leaves a track" % id)
		if not r.is_empty():
			var key := JSON.stringify(r.prints)
			_ok(not seen.has(key), "%s: a track of its own (as %s)" % [id, seen.get(key, "")])
			seen[key] = id
	_ok(t.rule("no_such_beast").is_empty(), "one that is no beast leaves none")
	# the way it goes: left and right in turn, as far apart as its stride
	var m := {}
	t.walk("deer", m, Vector2.ZERO, 1.0)
	var n := 0
	for i in 100:
		n += t.walk("deer", m, Vector2(0.0, 0.05 * float(i + 1)), 1.0)
	_ok(absi(n - int(5.0 / 0.31)) <= 1 and t.laid == n, "five metres of a deer: %d prints" % n)
	var a := Vector3(t._buf[3], t._buf[7], t._buf[11])
	var b := Vector3(t._buf[23], t._buf[27], t._buf[31])
	_ok(a.x * b.x < 0.0 and absf(absf(a.z - b.z) - 0.31) < 0.01, "left and right in turn (%s, %s)" % [a, b])
	_ok(absf(a.y - BeastTracks.UP_M) < 0.001, "flat on the ground")
	var fwd := -Vector3(t._buf[2], t._buf[6], t._buf[10]).normalized()
	_ok(fwd.dot(Vector3(0, 0, 1)) > 0.99, "the toes go first (%s)" % fwd)
	var basis := Basis(Vector3(t._buf[0], t._buf[4], t._buf[8]), Vector3(t._buf[1], t._buf[5], t._buf[9]), Vector3(t._buf[2], t._buf[6], t._buf[10]))
	_ok(basis.determinant() > 0.0, "not turned inside out")
	# where the ground takes none
	var was := t.laid
	on[0] = BeastTracks.On.NONE
	_ok(not t.put("deer", false, Vector2.ZERO, 0.0) and t.laid == was, "none on grass")
	_ok(t.blood(Vector2.ZERO, 0.0), "blood lies on grass too")
	on[0] = BeastTracks.On.MUD
	steep[0] = 1.0
	_ok(not t.put("deer", false, Vector2.ZERO, 0.0), "none over a step")
	steep[0] = 0.0
	# the pool, and what it costs while nobody walks
	for i in BeastTracks.MAX * 2:
		t.put("brown_bear", i % 2 == 0, Vector2(float(i), 0.0), 0.3)
	_ok(t._n == BeastTracks.MAX and t._mm.instance_count == BeastTracks.MAX, "the pool does not grow")
	t.tick(0.1)
	var w := t.writes
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		t.tick(0.016)
	var us := float(Time.get_ticks_usec() - t0) / 1000.0
	_ok(w == 1 and t.writes == w, "written once, and not again while nobody leaves a print")
	print("  idle %.2f us a frame, %d shapes" % [us, t._next])
	_ok(t.trail("fox", Vector2(5, 5), 0.0, 14, 1.0, 0.3) == 14, "the way a fox came by")
	print("BEAST TRACKS %s: %d ok, %d failed" % ["PASS" if _bad == 0 else "FAILED", _ok_n, _bad])
	quit(0 if _bad == 0 else 1)
