extends SceneTree
## Lane DG ways, the old places' ground (earth_ways_places.gd) without a walked valley. Every check has a planted fault.
##   FIND   the same find for a seed and a place; other places, peoples and ages other finds; each names itself and says its coin
##   WORTH  find and coin of every row stay under a third of a day's honest work
##   ROWS   every kind of place whose body has a `dig` hook has its row, and no row is for a kind nobody plans
##   OPEN   deep enough, broad enough, or down on the rock; a scratch is not
##   GUARD  no stray stroke opens a grave; who said he means it may, another not; honest ground is free
##   SAVE   nothing is kept while nothing was dug; what is kept comes back the same
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ways_places.gd

const StandIn := preload("res://scenes/valley/dg/tests/earth_stand_in.gd")
const Unit := preload("res://scenes/valley/dg/tests/test_dg_ways_unit.gd")
const Places := preload("res://scenes/valley/dg/earth_ways_places.gd")
const PEOPLES: Array[String] = ["steppe_riders", "clanfolk", "imperial", "fenfolk", "wellfolk", "hearthfolk"]

var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func ok(gate: String, label: String, cond: bool, detail := "") -> void:
	passed += int(cond)
	failed += int(not cond)
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, "  (" + detail + ")" if detail != "" else ""])


func _run() -> void:
	_find()
	_worth()
	_rows()
	_ground()
	print("SUMMARY %d/%d" % [passed, passed + failed])
	quit(0 if failed == 0 else 1)


static func kinds() -> Dictionary:
	return EarthWays.cfg("places")["kinds"]


func _find() -> void:
	var same := true
	var dull: Array = []
	var bad: Array = []
	for kind: String in kinds():
		var names := {}
		var ages: Array = kinds()[kind]["age"]
		for i in 40:
			for people in PEOPLES:
				var a := Places.drawn(77, "poi:%s:%d" % [kind, i], kind, people, -1)
				same = same and a == Places.drawn(77, "poi:%s:%d" % [kind, i], kind, people, -1)
				names[a["name"]] = true
				if int(a["age"]) < int(ages[0]) or int(a["age"]) > int(ages[1]) or not String(a["say"]).contains("{coin}") or String(a["name"]) == "":
					bad.append([kind, a])
		if names.size() < 2:
			dull.append(kind)
	ok("FIND", "the same for a seed and a place, whoever asks and how often", same)
	ok("FIND", "two places of a kind can hold two things", dull.is_empty(), str(dull))
	ok("FIND", "each find has its name, its line with the coin, and an age its kind has", bad.is_empty(), str(bad.slice(0, 2)))
	var riders := 0
	for i in 20:
		riders += int(String(Places.drawn(77, "k%d" % i, "kurgan", "steppe_riders", -1)["name"]) in ["horse-bit with two beasts", "felt saddle pin"])
	ok("FIND", "a rider's mound holds a rider's things more often than not", riders >= 10 and riders < 20, "%d of 20" % riders)
	ok("FIND", "another people's never does", range(20).all(func(i: int) -> bool: return not String(Places.drawn(77, "k%d" % i, "kurgan", "imperial", -1)["name"]) in ["horse-bit with two beasts", "felt saddle pin"]))
	var young := true
	var old := true
	for i in 20:
		young = young and Places.drawn(77, "b%d" % i, "battlefield", "hearthfolk", 9)["name"] in ["dagger with somebody's teeth marks", "whistle that called them back"]
		old = old and not Places.drawn(77, "b%d" % i, "battlefield", "hearthfolk", 140)["name"] in ["dagger with somebody's teeth marks", "whistle that called them back"]
	ok("FIND", "a field of nine years ago gives other things than one of a hundred and forty", young and old)


## What the dearest draw of a row is worth, in copper.
func _dearest(f: Dictionary, coin: Array) -> int:
	var it := GearMaker.make(CraftingData.new(), String(f["base"]), {"seed": 5, "person": 0, "biome": "temperate_meadow", "place": "", "wealth": "poor", "salt": 9, "culture": "hearthfolk", "year": 900, "tick": 0},
		{"name": String(f["name"]), "worn": float(f.get("worn", 0.0))})
	return (GearCatalog.price_cp(it) if it != null else 100000) + int(coin[1])


func _worth() -> void:
	var cap := int(EarthWays.num("places", "worth_max_cp"))
	var dear: Array = []
	var most := 0
	for kind: String in kinds():
		for f: Dictionary in kinds()[kind]["finds"]:
			var w := _dearest(f, kinds()[kind]["coin_cp"])
			most = maxi(most, w)
			if w > cap:
				dear.append([kind, f["name"], w])
	ok("WORTH", "no find with its coin is worth more than %d copper (honest work: 166 a day)" % cap, dear.is_empty() and cap * 3 <= 166, "the most %d; %s" % [most, dear])
	ok("WORTH", "fault: a sound sword in a mound is seen", _dearest({"base": "wpn.blade.long", "name": "x"}, [8, 22]) > cap)


static func unkept(rows: Dictionary) -> Array:
	var out: Array = []
	for kind: String in PoiBody.rows():
		var src := String(PoiBody.row(kind).get("script", ""))
		if src == "":
			for dir: String in DirAccess.get_directories_at("res://world/pois/bodies"):
				if FileAccess.file_exists("res://world/pois/bodies/%s/%s.gd" % [dir, kind]):
					src = "res://world/pois/bodies/%s/%s.gd" % [dir, kind]
		if src != "" and FileAccess.get_file_as_string(src).contains("\"dig\"") and not rows.has(kind):
			out.append(kind)
	return out


func _rows() -> void:
	ok("ROWS", "every body with bare ground to dig has something in it", unkept(kinds()).is_empty(), str(unkept(kinds())))
	var less := kinds().duplicate()
	less.erase("kurgan")
	ok("ROWS", "fault: a kind left out is found", unkept(less) == ["kurgan"], str(unkept(less)))
	var known: Dictionary = WildPlaces.load_json("surfacing/wild_places.json")["places"]
	ok("ROWS", "no row is for a kind nobody plans", kinds().keys().all(func(k: String) -> bool: return known.has(k)))


func _col(at: Vector3, i: int, j: int, n: int) -> Array[Vector3i]:
	var c := EarthWaysEarth.cell_of(at)
	var out: Array[Vector3i] = []
	for y in n:
		out.append(Vector3i(c.x + i, 39 - y, c.z + j))
	return out


func _ground() -> void:
	var v := Unit.FakeValley.new()
	v.world = Unit.FakeWorld.new()
	v.session = Unit.FakeSession.new()
	v.add_child(v.world)
	root.add_child(v)
	var e: Node = StandIn.under(v)
	var pl := Places.new()
	pl._lv = weakref(v)
	var g := Vector3(20.1, 10.0, 5.1)
	var h := Vector3(40.1, 10.0, 5.1)
	pl.spots = {"grave1": {"kind": "kurgan", "pos": g, "people": "steppe_riders", "row": {}}, "field1": {"kind": "battlefield", "pos": h, "people": "hearthfolk", "row": {}}}

	# SAVE: asking keeps nothing
	pl.guard(0, EarthWaysEarth.cell_of(g + Vector3(0, -0.2, 0)))
	pl.candidates(v, g)
	pl.card(v, 0, {"ref": "field1"})
	ok("SAVE", "nothing is kept while nothing was dug", not EarthWays.state(v).shared.has("places"), str(EarthWays.state(v).shared))

	# GUARD
	var c := EarthWaysEarth.cell_of(g + Vector3(0.3, -0.2, 0.2))
	var no := func(slot: int, at: Vector3i) -> bool: return not bool((pl.guard(slot, at) as Dictionary).get("ok", true))
	ok("GUARD", "a stray stroke opens no grave", no.call(0, c) and no.call(1, c))
	ok("GUARD", "the ground beside it is free, and so is a field's", not no.call(0, EarthWaysEarth.cell_of(g + Vector3(1.6, -0.2, 0.0))) and not no.call(0, EarthWaysEarth.cell_of(h + Vector3(0, -0.2, 0))))
	ok("GUARD", "the world itself is not asked", not no.call(-1, c))
	ok("GUARD", "he says that he means it", pl.mean(v, 0, "grave1") != "" and String(Places.rec(v, "grave1")["s"]) == "begun")
	ok("GUARD", "now it gives under his spade, and only under his", not no.call(0, c) and no.call(1, c))
	Places.rec(v, "grave1")["s"] = "mended"
	ok("GUARD", "fault: laid back, it is shut to him again", no.call(0, c))

	# OPEN
	ok("OPEN", "whole ground is not open", not Places.opened(v, h))
	e.dig(0, _col(h, 0, 0, 3), &"spade")
	e.dig(0, _col(h, 1, 0, 3), &"spade")
	ok("OPEN", "fault: two columns are a peephole", not Places.opened(v, h))
	e.dig(0, _col(h, 0, 1, 2), &"spade")
	ok("OPEN", "fault: a third one half as deep does not do", not Places.opened(v, h))
	e.dig(0, _col(h, 0, 1, 3), &"spade")
	ok("OPEN", "three columns three quarters of a metre deep do", Places.opened(v, h))
	var r := Vector3(60.1, 10.0, 5.1)
	for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		e.dig(0, _col(r, q.x, q.y, 1), &"spade")
	ok("OPEN", "fault: a scratch in good earth does not", not Places.opened(v, r))
	for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		var u := _col(r, q.x, q.y, 2)
		e.edits[u[1]] = 18                                      # stone from a cell down
	ok("OPEN", "a scratch down on the rock does: a spade goes no deeper", Places.opened(v, r))

	# SAVE: and what is kept comes back
	Places.rec(v, "field1", true).merge({"s": "taken", "by": 1, "x": 160, "z": 20, "item": 100123, "cp": 14}, true)
	var a := EarthWays.state(v)
	var b := EarthWaysSave.State.new()
	b.load_shared_dict(JSON.parse_string(JSON.stringify(a.save_shared_dict())))
	ok("SAVE", "what was dug comes back the same", b.shared == a.shared and int(b.shared["places"]["field1"]["item"]) == 100123, str(b.shared))
	b.begin_staged_load()
	ok("SAVE", "fault: an old save has none of it", not b.shared.has("places"))
	v.free()
