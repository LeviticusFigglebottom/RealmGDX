extends SceneTree
## Cloud U, the drawn map as a model (docs/cloud/u/MAP.md): known_land_plan (what is drawn, where, in what shape) and
## known_land_sheet (the land's picture) from a MapKnowledge, no scene.
##   KL1  land nobody has seen is blank: no house, no town name, no full road there, and no texel of the picture;
##        where it was seen, they are
##   KL2  roads by class and by how they are known: walked, told of and bought ones have a stroke of their own, a road
##        runs on as a broken line past the land seen
##   KL3  every state of a mark has its own shape (colour is never the only sign), and a rumour not yet tried looks the
##        same whether it was meant true or false
##   KL4  a toggle takes its own things off and nothing else
##   KL5  a point of the page finds the mark under it, else the danger; page <-> metres is the same way back
##   KL6  the picture is painted once a cell, a bounded piece a call, and starts over for an older save
##   PF1..PF4 planted faults, each turns its check red: no fog, hearsay roads as walked, one shape for all, a picture
##        that paints what is not seen
## Run: godot --headless --path game --script res://tests/rumours/test_known_land.gd

const Plan := preload("res://world/mapknow/known_land_plan.gd")
const Sheet := preload("res://world/mapknow/known_land_sheet.gd")
const VIEW := Rect2(-300, -200, 600, 400)
const SIZE := Vector2(900, 600)
const ROADS := {"walked": [Vector2(0, 0), Vector2(250, 0)], "told": [Vector2(0, 0), Vector2(0, 180)], "bought": [Vector2(0, 0), Vector2(-250, 0)]}

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("KNOWN LAND: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _known() -> MapKnowledge:
	var mk := MapKnowledge.new()
	mk.reveal(0, Vector3.ZERO, 80.0)
	mk.know_road(0, "walked", "arterial", "walked", 5)
	mk.know_road(0, "told", "lane", "told", 5)
	mk.know_road(0, "bought", "trail", "map", 5)
	var i := 0
	for st: String in MapKnowledge.MARK_STATES:
		mk.mark(0, {"id": st, "kind": "rumour", "pos": Vector3(-200 + i * 60, 0, -120), "words": "they say " + st, "source": "Marta", "truth": "false", "state": st, "tick": 5})
		i += 1
	mk.danger(0, Vector3(100, 0, 100), 0.8, 5, "outlaws", "x")
	mk.danger(0, Vector3(-200, 0, -120), 0.8, 5, "at the hearsay", "x")
	mk.pin(0, Vector3(50, 0, 50), "here", 5)
	mk.note(0, Vector3(-50, 0, 50), "look again", 5)
	return mk


static func _ops(mk: MapKnowledge, on := {}, fault := "") -> Array[Dictionary]:
	var toggles := Plan.DEFAULT_ON.duplicate()
	toggles["faded"] = true
	toggles.merge(on, true)
	var p: RefCounted = Plan.new()
	p.fault = fault
	var lines := {}
	for id: String in ROADS:
		lines[id] = PackedVector2Array(ROADS[id])
	return p.build({"snap": mk.snapshot(0, Plan.filters_of(toggles, 10)), "roads": lines, "houses": [Rect2(10, 10, 8, 8), Rect2(200, 100, 8, 8)],
		"town": {"words": "Home", "at": Vector2.ZERO}, "me": Vector2(20, 0), "yaw": 0.0}, VIEW, SIZE)


static func _of(ops: Array[Dictionary], what: String) -> Array:
	return ops.filter(func(o: Dictionary) -> bool: return o["op"] == what)


## KL1's rule: everything drawn full stands on seen land.
static func blank_ok(mk: MapKnowledge, ops: Array[Dictionary]) -> bool:
	for o: Dictionary in ops:
		if o["op"] == "house":
			var m := Plan.to_metres(VIEW, SIZE, (o["rect"] as Rect2).get_center())
			if not mk.is_revealed(0, m.x, m.y):
				return false
		if o["op"] == "road" and String(o["style"]) in ["walked", "mapped"]:
			var pts: PackedVector2Array = o["pts"]
			for i in range(1, pts.size()):
				var m := Plan.to_metres(VIEW, SIZE, (pts[i] + pts[i - 1]) * 0.5)
				if not mk.is_revealed(0, m.x, m.y):
					return false
	return true


static func styles(ops: Array[Dictionary], id: String) -> Array:
	var out: Array = []
	for o: Dictionary in _of(ops, "road"):
		if o["id"] == id:
			out.append(o["style"])
	return out


static func roads_ok(ops: Array[Dictionary]) -> bool:
	return styles(ops, "walked") == ["walked", "ahead"] and styles(ops, "told") == ["told"] and styles(ops, "bought") == ["mapped", "ahead"]


static func shapes_ok(ops: Array[Dictionary]) -> bool:
	var seen := {}
	for o: Dictionary in ops:
		if String(o["op"]) in ["mark", "pin", "note"]:
			if seen.has(o["shape"]):
				return false
			seen[o["shape"]] = true
	return seen.size() == MapKnowledge.MARK_STATES.size() + 2 and not seen.has(Plan.DANGER_SHAPE)


## The picture shows ground only where the slot has seen it.
static func picture_ok(mk: MapKnowledge, sheet: RefCounted) -> bool:
	var img: Image = sheet.image
	for cz in MapKnowledge.GRID:
		for cx in MapKnowledge.GRID:
			var seen := mk.is_revealed(0, MapKnowledge.ORIGIN_M + (cx + 0.5) * MapKnowledge.CELL_M, MapKnowledge.ORIGIN_M + (cz + 0.5) * MapKnowledge.CELL_M)
			if (img.get_pixel(cx * Sheet.SUB + 1, cz * Sheet.SUB + 1).a > 0.5) != seen:
				return false
	return true


func _run() -> void:
	var ground := func(_x: float, _z: float) -> Color: return Color.GREEN
	var mk := _known()
	var ops := _ops(mk)
	_gate("KL1", blank_ok(mk, ops) and _of(ops, "house").size() == 1 and _of(ops, "town").size() == 1
		and _of(_ops(MapKnowledge.new()), "town").is_empty() and _of(_ops(MapKnowledge.new()), "house").is_empty(), "unseen land is blank, seen land is drawn",
		"houses %d" % _of(ops, "house").size())
	var kl := {}
	for o: Dictionary in _of(ops, "road"):
		kl[o["id"]] = o["klass"]
	_gate("KL2", roads_ok(ops) and kl == {"walked": "arterial", "told": "lane", "bought": "trail"}, "roads by class and by how they are known",
		str([styles(ops, "walked"), styles(ops, "told"), styles(ops, "bought")]))
	var lie: Array = mk.snapshot(0)["marks"].filter(func(m: Dictionary) -> bool: return m["id"] == "rumoured")
	mk.mark(0, {"id": "rumoured", "truth": "true"})
	var so: Array = mk.snapshot(0)["marks"].filter(func(m: Dictionary) -> bool: return m["id"] == "rumoured")
	_gate("KL3", shapes_ok(ops) and lie == so and not (lie[0] as Dictionary).has("truth"), "each state has its shape, and hearsay does not give its truth away", str(lie))

	var bad: Array[String] = []
	for id: String in Plan.TOGGLES:
		var less := _ops(mk, {id: false})
		var gone := ops.filter(func(o: Dictionary) -> bool: return not less.has(o))
		var right := func(o: Dictionary) -> bool:
			match id:
				"arterial", "lane", "trail": return o.get("klass", "") == id
				"danger": return o["op"] == "danger"
				"own": return o["op"] in ["pin", "note"]
			return o.get("state", "") == id
		if gone.is_empty() or not gone.all(right) or less.any(right):
			bad.append(id)
	_gate("KL4", bad.is_empty(), "each of the %d toggles takes off its own and nothing else" % Plan.TOGGLES.size(), str(bad))

	var at := Plan.to_page(VIEW, SIZE, Vector2(-200, -120))
	var dz := Plan.to_page(VIEW, SIZE, Vector2(100, 100))
	_gate("KL5", Plan.hit(ops, at + Vector2(4, 3)).get("key", "") == "m:rumoured" and Plan.hit(ops, dz + Vector2(10, 0)).get("op", "") == "danger"
		and Plan.hit(ops, dz + Vector2(80, 0)).is_empty() and Plan.to_metres(VIEW, SIZE, at).is_equal_approx(Vector2(-200, -120)), "a point finds the mark under it")

	var sheet: RefCounted = Sheet.new()
	var bits: PackedByteArray = mk.snapshot(0)["fog"]["bits"]
	sheet.want(bits, 1)
	var cells: int = sheet.pending()
	sheet.paint(ground, 0)
	var one: int = sheet.painted
	sheet.paint(ground, 1000000)
	var full := picture_ok(mk, sheet)
	sheet.want(bits, 1)
	var idle: int = sheet.pending()
	mk.reveal(0, Vector3(150, 0, 0), 30.0)
	sheet.want(mk.snapshot(0)["fog"]["bits"], 1)
	var more: int = sheet.pending()
	sheet.paint(ground, 1000000)
	var grown := picture_ok(mk, sheet)
	sheet.want(bits, 1)                       # an older save knows less
	sheet.paint(ground, 1000000)
	_gate("KL6", cells == mk_cells(bits) and one == 1 and full and idle == 0 and more > 0 and more < cells and grown and picture_ok(_known(), sheet),
		"the picture: each cell once, a bounded piece a call, over again for an older save", "cells %d, first call %d, then %d new" % [cells, one, more])

	var m2 := _known()
	_gate("PF1", not blank_ok(m2, _ops(m2, {}, "no_fog")), "planted fault: no fog fails KL1")
	_gate("PF2", not roads_ok(_ops(m2, {}, "told_as_walked")), "planted fault: hearsay roads drawn as walked fail KL2")
	_gate("PF3", not shapes_ok(_ops(m2, {}, "one_shape")), "planted fault: one shape for every mark fails KL3")
	var all := PackedByteArray()
	all.resize(MapKnowledge.FOG_BYTES)
	all.fill(255)
	sheet.want(all, 1)
	sheet.paint(ground, 10000000)
	_gate("PF4", not picture_ok(m2, sheet), "planted fault: a picture of land nobody saw fails KL1's picture")


static func mk_cells(bits: PackedByteArray) -> int:
	return MapKnowledge._popcount(bits)
