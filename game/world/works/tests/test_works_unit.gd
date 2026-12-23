extends SceneTree
## Lane DG build, unit: the rules a player's pieces keep (WorksRules), their look (WorksCraft, drawn here on the calling
## thread) and their save (ValleyWorksSave). Every check is asked again with a fault planted, and must then fail:
## printed as "fault caught".
## Exit code = failures. Run: godot --headless --path game --script res://world/works/tests/test_works_unit.gd

var _pass := 0
var _fail := 0


func _init() -> void:
	_run.call_deferred()


## `good` holds and `bad` (the same question with a fault planted) does not.
func _ok(gate: String, label: String, good: bool, bad: bool, detail := "") -> void:
	if good and not bad:
		_pass += 1
		print("  [PASS] %s :: %s; fault caught%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_fail += 1
		printerr("  [FAIL] %s :: %s (holds %s, with the fault %s)%s" % [gate, label, good, bad, (" -- " + detail) if detail != "" else ""])


var _id := 0

func _rec(kind: String, x: int, z: int, rot := 0, y := 0, form := "", mat := "timber", foot := 0, step := 0) -> Dictionary:
	_id += 1
	return WorksRules.make(_id, kind, form, mat, x, y, z, rot, foot, step, 0, 1)


## A house of w x d squares from (0, 0): walls looking out, a door in the first bay of the front (+z), a roof.
func _hut(w: int, d: int, ox := 0, oz := 0, y := 0) -> Array:
	var out: Array = []
	for i in w:
		out.append(_rec("wall", ox + i * 8 + 4, oz, 2, y))
		out.append(_rec("door" if i == 0 else "wall", ox + i * 8 + 4, oz + d * 8, 0, y))
	for j in d:
		out.append(_rec("wall", ox, oz + j * 8 + 4, 3, y))
		out.append(_rec("wall", ox + w * 8, oz + j * 8 + 4, 1, y))
	for i2 in w:
		for j2 in d:
			out.append(_rec("roof", ox + i2 * 8 + 4, oz + j2 * 8 + 4, 0, y))
	return out


func _without(recs: Array, i: int) -> Array:
	var c := recs.duplicate()
	c.remove_at(i)
	return c


func _first(recs: Array, kind: String) -> int:
	for i in recs.size():
		if String((recs[i] as Dictionary)["kind"]) == kind:
			return i
	return -1


func _typed(recs: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in recs:
		out.append(r)
	return out


func _run() -> void:
	print("LANE DG BUILD -- UNIT")
	_houses()
	_grid()
	_leaning()
	_save()
	_look()
	print("test_works_unit: %d passed, %d failed" % [_pass, _fail])
	quit(_fail)


func _houses() -> void:
	var hut := _hut(2, 2)
	var b := WorksRules.buildings(hut)
	var h: Dictionary = b[0] if b.size() == 1 else {}
	var shape_ok: bool = not h.is_empty() and bool(h["door"]) and bool(h["roofed"]) and not bool(h["hearth"]) and h["half"] == Vector2(2, 2) \
		and (h["centre"] as Vector3).is_equal_approx(Vector3(2, 0, 2)) and (h["pieces"] as Array).size() == hut.size()
	var any_gap := false
	for i in hut.size():
		any_gap = any_gap or not WorksRules.buildings(_without(hut, i)).is_empty()
	_ok("HOUSE", "walls all round, a door and a roof are one house, and it is none without any one of its pieces", shape_ok, any_gap, "%d pieces" % hut.size())
	var tomb := hut.duplicate(true)
	(tomb[_first(tomb, "door")] as Dictionary)["kind"] = "wall"
	_ok("HOUSE", "a house has a door", WorksRules.buildings(hut).size() == 1, WorksRules.buildings(tomb).size() == 1)
	var warm := hut.duplicate()
	warm.append(_rec("hearth", 4, 4))
	var out_fire := hut.duplicate()
	out_fire.append(_rec("hearth", 4, 28))
	_ok("HOUSE", "the hearth on its floor is its hearth, one in the yard is not", bool(WorksRules.buildings(warm)[0]["hearth"]), bool(WorksRules.buildings(out_fire)[0]["hearth"]))
	# two rooms with a wall between; then two houses apart
	var rooms := _hut(2, 1)
	rooms.append(_rec("wall", 8, 4, 1))
	var two := _hut(1, 1)
	two.append_array(_hut(1, 1, 24, 0))
	_ok("HOUSE", "two rooms are one house, two houses are two", WorksRules.buildings(rooms).size() == 1 and WorksRules.buildings(two).size() == 2,
		WorksRules.buildings(_without(rooms, _first(rooms, "door"))).size() == 1)
	var inner := _hut(2, 1)                              # the only door stands between the rooms
	(inner[_first(inner, "door")] as Dictionary)["kind"] = "wall"
	inner.append(_rec("door", 8, 4, 1))
	_ok("HOUSE", "the door must lead out", WorksRules.buildings(hut).size() == 1, WorksRules.buildings(inner).size() == 1)
	var steps := hut.duplicate(true)
	(steps[1] as Dictionary)["y"] = 1
	_ok("HOUSE", "one house stands on one level", WorksRules.buildings(hut).size() == 1, WorksRules.buildings(steps).size() == 1)
	var hs := WorksRules.buildings(hut)
	_ok("HOUSE", "a place on its floor is in it", not WorksRules.house_at(hs, Vector3(1, 0.2, 3)).is_empty(), not WorksRules.house_at(hs, Vector3(1, 0.2, 4.3)).is_empty())


func _grid() -> void:
	var a := _rec("wall", 105, 43, 0)
	var ok := true
	var loose := true
	for rot in 4:
		for kind: String in ["wall", "door", "roof", "bed"]:
			for k in 40:
				var at := Vector3(26.0 + 0.13 * k, 0.0, 9.0 + 0.11 * k)
				var s := WorksRules.snap(kind, rot, at, a)
				ok = ok and WorksRules.phase(kind, rot, s.x, s.y) == WorksRules.phase_of(a) and Vector2(s.x * 0.25 - at.x, s.y * 0.25 - at.z).length() < 1.5
				var f := WorksRules.snap(kind, rot, at, {})
				loose = loose and WorksRules.phase(kind, rot, f.x, f.y) == WorksRules.phase_of(a)
	_ok("GRID", "a piece near another falls on its bay grid, within a bay of the look", ok, loose)
	var b := _rec("wall", 113, 43, 0)
	_ok("GRID", "a place is taken once", WorksRules.clash([a], a) == a and WorksRules.clash([a], b).is_empty(), WorksRules.clash([], a) == a)
	var off := _rec("wall", 107, 43, 0)
	_ok("GRID", "a piece off the grid may not cross another", not WorksRules.clash([a], off).is_empty(), not WorksRules.clash([a], _rec("wall", 107, 53, 0)).is_empty())
	var near: Dictionary = WorksRules.anchor_near([a], "wall", Vector3(27.0, 0.0, 12.0), 5.0)
	_ok("GRID", "it joins what stands within reach", near == a, WorksRules.anchor_near([a], "wall", Vector3(27.0, 0.0, 22.0), 5.0) == a)
	var row: Array = []
	for i in 8:
		row.append(_rec("wall", i * 8 + 4, 0, 0))
	_ok("GRID", "a frame ends at sixteen metres", WorksRules.too_long(row, _rec("wall", 68, 0, 0)), WorksRules.too_long(_without(row, 7), _rec("wall", 60, 0, 0)))
	var apart: Array = [a, _rec("wall", 145, 43, 0)]
	_ok("GRID", "pieces that touch are drawn as one, others apart", WorksRules.clusters([a, b]).size() == 1, WorksRules.clusters(apart).size() == 1)
	_ok("GOODS", "half the goods come back, whole measures", WorksRules.back_of({"timber": 3, "stone": 1}, 0.5) == {"timber": 1}, WorksRules.back_of({"timber": 3, "stone": 1}, 1.0) == {"timber": 1})


func _leaning() -> void:
	var w := _rec("wall", 4, 0, 2)
	var r1 := _rec("roof", 4, 4)
	var r2 := _rec("roof", 4, 12)
	var r3 := _rec("roof", 4, 20)
	_ok("LEAN", "a roof leans on a wall, and one square further", WorksRules.unheld_roofs([w, r1, r2]).is_empty(), WorksRules.unheld_roofs([w, r1, r2, r3]).is_empty())
	_ok("LEAN", "with the wall gone nothing holds it", WorksRules.unheld_roofs([w, r1]).is_empty(), WorksRules.unheld_roofs([r1]).is_empty())


func _save() -> void:
	var hut := _hut(2, 2, -40, 16, 13)
	var ad := ValleyWorksSave.Adapter.new()
	var d := ValleyWorksSave.make_slot(hut, _id + 1)
	var text := JSON.stringify(d)
	var back: Variant = JSON.parse_string(text)
	var res := ad.from_dict(0, back)
	var same := bool(res["ok"]) and JSON.stringify(ad.to_dict(0)) == text and ad.to_dict(1).is_empty()
	var bad_doc: Dictionary = (back as Dictionary).duplicate(true)
	(bad_doc["pieces"][0] as Dictionary)["x"] = 0.5
	_ok("SAVE", "what was built comes back the same bytes, in its own slot", same, bool(ValleyWorksSave.Adapter.new().from_dict(0, bad_doc)["ok"]))
	var twice: Dictionary = (back as Dictionary).duplicate(true)
	(twice["pieces"] as Array).append((twice["pieces"] as Array)[0])
	_ok("SAVE", "a save from before has none and loads", bool(ValleyWorksSave.Adapter.new().from_dict(0, {})["ok"]), bool(ValleyWorksSave.Adapter.new().from_dict(0, twice)["ok"]))
	var kind: Dictionary = (back as Dictionary).duplicate(true)
	(kind["pieces"][0] as Dictionary)["kind"] = "tower"
	_ok("SAVE", "every kind, form and stuff has its word and price", _words_whole(), bool(ValleyWorksSave.Adapter.new().from_dict(0, kind)["ok"]))


func _words_whole() -> bool:
	var words: Dictionary = ValleyWorks.cfg()["words"]
	for p: Dictionary in (ValleyWorks.cfg()["pieces"] as Array):
		if not (words.has(String(p["id"])) and words.has("hint_" + String(p["id"])) and words.has("the_" + String(p["kind"])) and not (p["cost"] as Dictionary).is_empty()):
			return false
		if not (WorksRules.KINDS.has(String(p["kind"])) and WorksRules.FORMS.has(String(p["form"])) and WorksRules.MATS.has(String(p["mat"]))):
			return false
	return true


# ------------------------------------------------------------------ the look

func _solid(d: Dictionary, p: Vector3) -> bool:
	var v := ((p - (d["at"] as Vector3) - (d["off"] as Vector3)) * 16.0).floor()
	return (d["vol"] as VoxelVolume).get_voxel(int(v.x), int(v.y), int(v.z)) != 0


## The share of a ring of points along the outer walls of a w x d hut that are solid at height `y`.
func _ring_solid(d: Dictionary, w: float, dp: float, y: float) -> float:
	var n := 0
	var hit := 0
	var s := 1.0 / 32.0
	var t := 0.0
	while t < maxf(w, dp):
		for q: Vector3 in [Vector3(t, y, -s), Vector3(t, y, dp + s), Vector3(-s, y, t), Vector3(w + s, y, t)]:
			if q.x > w + 0.1 or q.z > dp + 0.1:
				continue
			n += 1
			hit += 1 if _solid(d, q) else 0
		t += 1.0 / 16.0
	return float(hit) / float(n)


func _roofed(d: Dictionary, w: float, dp: float) -> bool:
	var x := 0.1
	while x < w:
		var z := 0.1
		while z < dp:
			var any := false
			for k in 90:
				any = any or _solid(d, Vector3(x, 2.4 + k / 16.0, z))
			if not any:
				return false
			z += 0.33
		x += 0.33
	return true


func _look() -> void:
	const CUL := "hearthfolk"  # theme-lint: ok (the start valley's culture id)
	const BIO := "temperate_meadow"
	var hut := _hut(3, 2)
	var t0 := Time.get_ticks_msec()
	var d := WorksCraft.draw(_typed(hut), CUL, BIO, true)
	var ms := Time.get_ticks_msec() - t0
	var gap := WorksCraft.draw(_typed(_without(hut, 0)), CUL, BIO, true)
	var tris := 0
	var me: ArrayMesh = d["mesh"]
	for i in me.get_surface_count():
		tris += me.surface_get_array_index_len(i) / 3
	# above the door's head the ring of walls is whole: the frame closes at every post and corner
	_ok("LOOK", "the walls close round the floor, corners too", _ring_solid(d, 6.0, 4.0, 2.4) > 0.999, _ring_solid(gap, 6.0, 4.0, 2.4) > 0.999,
		"6 x 4 m house drawn in %d ms, %d triangles" % [ms, tris])
	var open := WorksCraft.draw(_typed(_without(hut, hut.size() - 1)), CUL, BIO, true)
	_ok("LOOK", "the roof covers the floor", _roofed(d, 6.0, 4.0), _roofed(open, 6.0, 4.0))
	# the doorway: a man's width and height through both the look and the solid boxes
	var door: Dictionary = hut[_first(hut, "door")]
	var clear := true
	var blocked := true
	for y: float in [0.25, 1.0, 1.9, 2.1]:
		for x: float in [0.16, 0.5, 0.84]:
			for z: float in [3.97, 4.03, 4.09]:
				var p := Vector3(x, y, z)
				clear = clear and not _solid(d, p) and not _in_boxes(door, p)
				var q := p + Vector3(2.0, 0.0, 0.0)          # the wall beside it
				blocked = blocked and not _in_boxes(hut[3], q)
	_ok("SOLID", "a man passes the doorway and not the wall", clear, blocked)
	# what is seen is what is solid: every timber voxel at breast height lies in a box
	_ok("SOLID", "the walls are solid where they are seen", _seen_is_solid(d, hut), _seen_is_solid(d, _without(hut, 0)))
	var foot := hut.duplicate(true)
	for r: Dictionary in foot:
		if String(r["kind"]) != "roof":
			r["foot"] = 4
	var f := WorksCraft.draw(_typed(foot), CUL, BIO, true)
	_ok("TERRACE", "the footing reaches down to lower ground", _ring_solid(f, 6.0, 4.0, -0.95) > 0.999, _ring_solid(d, 6.0, 4.0, -0.95) > 0.999)
	var up: Dictionary = (hut[_first(hut, "door")] as Dictionary).duplicate()
	up["step"] = 1
	_ok("TERRACE", "a door over lower ground has a step, no riser over a quarter metre",
		_in_boxes(up, Vector3(0.5, -0.1, 4.3)) and not _in_boxes(up, Vector3(0.5, 0.0, 4.3)), _in_boxes(door, Vector3(0.5, -0.1, 4.3)))
	for kind: String in ["hearth", "bed"]:
		for rot in 4:
			var r := _rec(kind, 4, 4, rot)
			var one := WorksCraft.draw(_typed([r]), CUL, BIO, true)
			var box := WorksCraft.boxes_of(r)[1 if kind == "hearth" else 0]
			var c := box.get_center()
			var o := WorksRules.out_of(rot)
			var front := Vector3(1.0 + o.x * 0.7, 0.3, 1.0 + o.y * 0.7)
			var back := Vector3(1.0 - o.x * 0.9, 0.3, 1.0 - o.y * 0.9)
			if kind == "hearth":
				_ok("LOOK", "a hearth's back is to the wall, its fire to the room (turn %d)" % rot, _solid(one, back) and _in_boxes(r, back), _solid(one, front) or _in_boxes(r, front))
			else:
				_ok("LOOK", "a bed lies in its square (turn %d)" % rot, _solid(one, Vector3(c.x, 0.4, c.z)), _solid(one, Vector3(1.0 + o.y * 0.9 + absf(o.x) * 0.0, 0.4, 1.0 + 0.9) if o.x == 0 else Vector3(1.0, 0.4, 1.9)))
	var fr := _rec("fence", 4, 0, 0)
	var fd := WorksCraft.draw(_typed([fr]), CUL, BIO, true)
	_ok("LOOK", "a fence has posts and rails", _solid(fd, Vector3(0.5, 0.9, 0.0)) and _solid(fd, Vector3(1.0, 0.42, 0.1)), _solid(fd, Vector3(1.0, 0.65, 0.0)))
	var cells: Array[Vector2i] = []
	for x in 3:
		for z in 3:
			if x == 0 or z == 0:
				cells.append(Vector2i(x, z))
	var rects := WorksCraft.roof_rects(cells)
	var area := 0
	for rc in rects:
		area += rc.get_area()
	_ok("LOOK", "an L of roof is two roofs, no square twice", rects.size() == 2 and area == cells.size(), WorksCraft.roof_rects([Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i]).size() == 2)
	_dump(OS.get_environment("WORKS_DUMP"), CUL, BIO)


func _in_boxes(r: Dictionary, p: Vector3) -> bool:
	for b: AABB in WorksCraft.boxes_of(r):
		if b.has_point(p):
			return true
	return false


func _seen_is_solid(d: Dictionary, recs: Array) -> bool:
	var x := -0.2
	while x < 6.2:
		var z := -0.2
		while z < 4.2:
			var p := Vector3(x + 1.0 / 32.0, 1.05, z + 1.0 / 32.0)
			if _solid(d, p) and not (p.x < 0.0 and p.z < 0.0 or p.x > 6.0 and p.z < 0.0 or p.x < 0.0 and p.z > 4.0 or p.x > 6.0 and p.z > 4.0):
				var held := false
				for r: Dictionary in recs:
					held = held or String(r["kind"]) != "roof" and _in_boxes(r, p)
				if not held:
					return false
			z += 1.0 / 16.0
		x += 1.0 / 16.0
	return true


## With WORKS_DUMP=<folder>: a furnished house as raw voxels, for a picture outside the engine.
func _dump(dir: String, cul: String, bio: String) -> void:
	if dir == "":
		return
	var h := _hut(3, 2)
	(h[3] as Dictionary)["form"] = "window"
	(h[4] as Dictionary)["form"] = "window"
	(h[7] as Dictionary)["mat"] = "stone"
	h.append(_rec("hearth", 20, 4, 0))
	h.append(_rec("bed", 4, 4, 1))
	for pack: Array in [["house", h], ["open", h.filter(func(r: Dictionary) -> bool: return String(r["kind"]) != "roof")], ["fence", [_rec("fence", 4, 0)]], ["field", [_rec("fence", 4, 0, 0, 0, "", "stone")]]]:
		var d := WorksCraft.draw(_typed(pack[1]), cul, bio, true)
		var v: VoxelVolume = d["vol"]
		var f := FileAccess.open(dir.path_join(String(pack[0]) + ".vox"), FileAccess.WRITE)
		var sz := v.get_size()
		for n: int in [sz.x, sz.y, sz.z]:
			f.store_32(n)
		var e: Array = VoxelPalette.new(&"cottage")._entries
		for i in 256:
			var c: Color = (e[i][0] as Color) if i < e.size() and e[i] is Array else Color.BLACK
			c = c.linear_to_srgb()
			for b: float in [c.r, c.g, c.b]:
				f.store_8(int(clampf(b, 0.0, 1.0) * 255.0))
		f.store_buffer(v.get_data())
