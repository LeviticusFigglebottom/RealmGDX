extends SceneTree
## Lane creatures: wild animals keep out of the outlying settlements (WildlifeHerds.towns, wildlife.json
## placement.settlements). Pure: no world, no window.
##   RING   a settlement's ring reaches past its farthest house, street and centre piece by the margin, never less than
##          the hamlet's radius; the edge is the next edge_m
##   PLACE  no wild animal stands in the ring; songbirds and crows may; the shy ones stand in the edge only when allowed
##   HOURS  dawn and dusk are the twilight hours of the data
##   LEAVE  a deer in the edge at noon walks out past it; at dawn it stays (the planted control)
## Run: godot --headless --path game --script res://ai/tests/test_wild_keep_out.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s - %s" % [gate, label, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s - %s" % [gate, label, detail])


func _herd() -> WildlifeHerds:
	var w := WildlifeHerds.new()
	w.visuals = false
	w.towns = [{"c": Vector2.ZERO, "r": 30.0, "e": 50.0, "id": 0}]
	return w


func _deer(w: WildlifeHerds, at: Vector2) -> WildlifeHerds.Animal:
	var a := WildlifeHerds.Animal.new()
	a.id = 7
	a.species = "deer"
	a.pos = at
	a.home = at
	a.beat = 100.0
	w.animals.append(a)
	return a


func _run() -> void:
	var knobs: Dictionary = (AiData.load_doc("wildlife").get("placement", {}) as Dictionary).get("settlements", {})
	var rec := {"pos": Vector2.ZERO, "radius": 22.0, "buildings": [{"pos": Vector2(36, 0), "half": Vector2(3, 4)}],
		"streets": [{"points": PackedVector2Array([Vector2.ZERO, Vector2(0, -44)])}], "centre_pieces": [{"pos": Vector2(2, 2)}]}
	var ring := WildlifeHerds.town_ring(rec, Vector2.ZERO, 22.0, knobs)
	_ok("RING", "past the farthest street end (44 m) by the margin, the edge beyond", is_equal_approx(float(ring["r"]), 44.0 + float(knobs.get("margin_m", 8.0)))
		and is_equal_approx(float(ring["e"]) - float(ring["r"]), float(knobs.get("edge_m", 20.0))), str(ring))
	var small := WildlifeHerds.town_ring({"pos": Vector2.ZERO, "radius": 40.0, "buildings": [], "streets": [], "centre_pieces": []}, Vector2.ZERO, 40.0, knobs)
	_ok("RING", "never less than the hamlet's radius; without a plan, the radius and 20 m", float(small["r"]) >= 40.0
		and is_equal_approx(float(WildlifeHerds.town_ring({}, Vector2.ZERO, 30.0, knobs)["r"]), 50.0), str(small))

	var w := _herd()
	_ok("PLACE", "nothing of the wilds in the ring", not w._place_ok(Vector2(10, 0), "deer") and not w._place_ok(Vector2(0, 20), "boar")
		and not w._place_ok(Vector2(5, 5)))
	_ok("PLACE", "songbirds and crows may come in", w._place_ok(Vector2(10, 0), "birds") and w._place_ok(Vector2(10, 0), "crow"))
	_ok("PLACE", "a deer in the edge only when the edge is allowed", w._place_ok(Vector2(40, 0), "deer", true) and not w._place_ok(Vector2(40, 0), "deer", false)
		and w._place_ok(Vector2(60, 0), "deer", false))

	w.hour = 6.0
	var dawn := w.twilight()
	w.hour = 19.5
	var dusk := w.twilight()
	w.hour = 12.0
	var noon := w.twilight()
	w.hour = 1.0
	_ok("HOURS", "dawn and dusk are twilight, noon and the small hours are not", dawn and dusk and not noon and not w.twilight())

	w.hour = 12.0
	var a := _deer(w, Vector2(38, 0))
	for _i in 900:                              # a minute and a half
		w.tick(0.1, [])
	_ok("LEAVE", "a deer in the edge at noon walks out past it", a.pos.length() >= 50.0 and w.town_leavers >= 1, "at %.1f m, %d left" % [a.pos.length(), w.town_leavers])
	var w2 := _herd()
	w2.hour = 6.0
	var b := _deer(w2, Vector2(38, 0))
	for _i in 900:
		w2.tick(0.1, [])
	_ok("LEAVE", "at dawn it stays at the edge (control)", b.pos.length() < 50.0 and w2.town_leavers == 0, "at %.1f m" % b.pos.length())
	w.free()
	w2.free()
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(1 if _failed > 0 else 0)
