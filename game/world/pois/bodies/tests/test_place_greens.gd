extends SceneTree
## The trees, thorns, bushes and boulders of the places are the country's own (PoiGreen), not blocks:
##   PG1  a kind that has a tree by its seed has one of the kinds data (lands/place_greens.json) names for its land
##   PG2  its foot is on the ground there, not over it and not a hand under it
##   PG3  no bole or stone stands on a spot where somebody stands, acts or goes in
##   PG4  it is solid: a shape for each bole; a ribbon hangs over a man's head and under its bough
##   PG5  planted: a tree set on a hook and one lifted a metre are each caught
## Run: godot --headless --path game --script res://world/pois/bodies/tests/test_place_greens.gd   Exit code = failures.

const Green := preload("res://world/pois/bodies/poi_green.gd")
const KINDS := {"wayshrine": "temperate_meadow", "wishing_well": "deepwood", "fairy_ring": "temperate_meadow", "waterhole": "savanna", "mausoleum_row": "necropolis_plain", "battlefield": "temperate_meadow",
	"kurgan": "steppe", "giant_grave": "highland_moor", "bog_body_site": "fen", "ruined_tower": "taiga", "skyshard_isle": "skyshard_reach", "witch_hut": "deepwood", "shepherd_hut": "highland_moor", "gibbet_cage": "coastal_cliffs"}
const SEEDS := 6

var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_failed += int(not good)
	print("%s %s" % ["ok  " if good else "FAIL", what])


static func bole(kind: String, size: float) -> float:
	var wide := 0.0
	for bx: Array in Green.grown(kind)["boxes"]:
		var s: Vector3 = bx[1]
		if Green.Bank.lets_through(bx) or (bx[0] as Vector3).y - s.y * 0.5 > 1.2:
			continue
		wide = maxf(wide, maxf(absf((bx[0] as Vector3).x) + s.x * 0.5, absf((bx[0] as Vector3).z) + s.z * 0.5))
	return wide * size


## What is wrong with the plants of a grown body, one line each.
static func faults(made: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var c: PoiCanvas = made["canvas"]
	for p: Dictionary in made["plants"]:
		var at: Transform3D = p["at"]
		var size := at.basis.x.length()
		var i := c.vi(at.origin.x)
		var k := c.vk(at.origin.z)
		var y := c.gy + int(roundf((at.origin.y + 0.06) * 8.0))
		var under := false
		for d in range(-2, 2):
			for e: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				under = under or c.vol.get_voxel(i + e.x, y + d, k + e.y) != 0
		if not under and absi(y - c.ground_at(i, k)) > 1:
			out.append("%s hangs at %s" % [p["kind"], at.origin])
		if String(p["kind"]).begins_with(Green.SMALL):       # grass bars nobody
			continue
		var r := bole(String(p["kind"]), size)
		for h: Dictionary in made["hooks"]:
			var kind := String(h["kind"])
			if not (kind.begins_with("act") or kind.begins_with("stand") or kind.begins_with("inside") or kind.begins_with("way") or kind.begins_with("sit") or kind.begins_with("sleep")):
				continue
			var q: Vector3 = h["pos"]
			if absf(q.y - at.origin.y) < 1.6 and Vector2(q.x - at.origin.x, q.z - at.origin.z).length() < r + 0.25:
				out.append("%s stands on %s (%.2f m, bole %.2f)" % [p["kind"], kind, Vector2(q.x - at.origin.x, q.z - at.origin.z).length(), r])
	for b: Dictionary in made["ribbons"]:
		if (b["pos"] as Vector3).y - float(b["len"]) < 1.9:
			out.append("a ribbon in one's face at %s" % b["pos"])
	return out


func _run() -> void:
	var roles: Dictionary = (ThemeData.load_json(Green.REL) as Dictionary)["roles"]
	var wrong: Array[String] = []
	var none: Array[String] = []
	var bare: Array[String] = []
	var sample := {}
	for kind: String in KINDS:
		var got := 0
		for s in SEEDS:
			var spec := PoiBody.spec_of(kind, hash([kind, 40 + s]) & 0xFFFFF, KINDS[kind], "hearthfolk", {"keep_canvas": true})
			var made := PoiBody.make(spec, false)
			got += (made["plants"] as Array).size()
			for w: String in faults(made):
				wrong.append("%s %d: %s" % [kind, s, w])
			for p: Dictionary in made["plants"]:
				var known := false
				for r: String in roles:
					known = known or (roles[r] as Dictionary).get(KINDS[kind], (roles[r] as Dictionary)["default"]).has(String(p["kind"]).trim_prefix(Green.SMALL))
				if not known:
					none.append("%s in %s" % [p["kind"], KINDS[kind]])
			var u := PoiBodyStand.build(made, false, null, null, 200.0, null)
			var n: Node3D = u["node"]
			for p: Dictionary in made["plants"]:
				if Green.grown(String(p["kind"]))["tree"] and n.get_node("Green").get_child_count() == 0:
					bare.append("%s of %s" % [p["kind"], kind])
			n.free()
			if sample.is_empty() and not (made["plants"] as Array).is_empty() and not String(made["plants"][0]["kind"]).begins_with(Green.SMALL) and (made["hooks"] as Array).any(func(h: Dictionary) -> bool: return String(h["kind"]).begins_with("act")):
				sample = made
		if got == 0:
			none.append("%s has none on %d seeds" % [kind, SEEDS])
	_ok(none.is_empty(), "PG1 each has the plants of its own land: %s" % [none])
	_ok(wrong.is_empty(), "PG2 PG3 PG4 they stand on the ground and in nobody's way: %s" % [wrong.slice(0, 12)])
	_ok(bare.is_empty(), "PG4 each tree is solid: %s" % [bare])
	var act: Vector3 = (sample["hooks"] as Array).filter(func(h: Dictionary) -> bool: return String(h["kind"]).begins_with("act"))[0]["pos"]
	var was: Transform3D = sample["plants"][0]["at"]
	sample["plants"][0]["at"] = Transform3D(was.basis, Vector3(act.x, act.y, act.z))
	var one := faults(sample).size()
	sample["plants"][0]["at"] = was.translated(Vector3(0, 5.0, 0))
	_ok(one > 0 and faults(sample).size() > 0, "PG5 planted: on a hook, and hung in the air, each caught")
	print("FAILS %d" % _failed)
	quit(_failed)
