extends SceneTree
## The map's knowledge in a wide country (world/mapknow/map_knowledge.gd): the grid, its save form, its ceilings.
##   MW1  ground 3.5 km off on every side is kept, and is there again after a save
##   MW2  a point beyond the grid is refused aloud, once, and nothing is written; planted: the mute one is caught
##   MW3  the form of before (128 x 128 cells, no window), bit by bit: every cell he had seen is seen, nothing else is; and the
##        published saves: no build up to 23 December kept map knowledge, so none has seen ground to lose. One that has is
##        held to the same, cell, road, mark, note and pin
##   MW4  a save holds the window he has seen, small for a small walk; a window from a wider grid loads what fits
##   MW5  the ceilings: his own notes and pins never give way, a walked road never does, the oldest hearsay does
##   godot --headless --path game --script res://tests/rumours/test_map_wide.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const RELEASED := "res://tests/saves/fixtures/released/"


func _initialize() -> void:
	var u: Object = U.new("map_wide")
	var far: Array[Vector2] = [Vector2(3500, 0), Vector2(-3500, 0), Vector2(0, 3500), Vector2(0, -3500), Vector2(3500, 3500), Vector2(-3500, -3500), Vector2(5, 5)]

	# MW1
	var a := MapKnowledge.new()
	for p in far:
		a.reveal(0, Vector3(p.x, 0, p.y), 60.0)
	u.check(far.all(func(p: Vector2) -> bool: return a.is_revealed(0, p.x, p.y)) and a.refused.is_empty(), "MW1: ground 3.5 km off is kept", a.revealed_cells(0))
	var b := _again(a)
	u.check(b != null and far.all(func(p: Vector2) -> bool: return b.is_revealed(0, p.x, p.y)) and b.revealed_cells(0) == a.revealed_cells(0) and b.state_hash(0) == a.state_hash(0),
		"MW1: and is there again after a save", [a.revealed_cells(0), b.revealed_cells(0) if b != null else -1])

	var by_hand := 0
	for z in range(-1024, 1024, 16):
		for x in range(2000, 4096, 16):
			by_hand += int(a.is_revealed(0, x + 8.0, z + 8.0))
	u.check(a.seen_in(0, Rect2(2000, -1024, 2096, 2048)) == [by_hand, 131 * 128] and by_hand > 0, "MW1: the share of a part of the land is counted right", [a.seen_in(0, Rect2(2000, -1024, 2096, 2048)), by_hand])

	# MW2
	var was := a.state_hash(0)
	var n := a.reveal(0, Vector3(4600, 0, 0), 60.0) + a.reveal(0, Vector3(4604, 0, 3), 60.0)
	u.check(n == 0 and a.state_hash(0) == was and a.refused.size() == 1 and a.refused.values()[0] == [4600, 0], "MW2: a walk beyond the grid is refused aloud, once", a.refused)
	var mute := MapKnowledge.new()
	mute.fault = "beyond_mute"
	mute.reveal(0, Vector3(4600, 0, 0), 60.0)
	u.check(mute.refused.is_empty(), "MW2 planted: the one that says nothing is told from it")
	a.mark(0, {"id": "city", "pos": Vector3(4600, 0, 0), "words": "they say a city lies there"})
	u.check(_again(a).mark_of(0, "city").get("pos", []) == [4600, 0], "MW2: a word of a place out there is kept: marks do not hang on the grid")

	# MW3
	var old := PackedByteArray()
	old.resize(128 * 128 / 8)
	for i in range(0, 128 * 128, 7):
		old[i >> 3] |= 1 << (i & 7)
	var c := MapKnowledge.new()
	var res := c.from_dict(0, {"schema_version": 1, "fog": Marshalls.raw_to_base64(old), "revealed": 0, "roads": {}, "marks": {}, "notes": [], "pins": [], "dangers": {}, "seq": 1})
	u.check(bool(res["ok"]) and _differs(c, old) == 0 and c.revealed_cells(0) == ceili(128 * 128 / 7.0), "MW3: the old form's cells lie where they lay", [res, _differs(c, old)])
	c.reveal(0, Vector3(900, 0, 900), 60.0)
	u.check(_differs(c, old) > 0, "MW3 planted: a cell that was not seen is found out", _differs(c, old))
	var bare := 0
	for f: String in ["playtest-2026-12-21_valley_f3", "playtest-2026-12-21_barrow_below_f3", "playtest-2026-12-23_slopes_f3", "home_land_seed7_f3"]:
		var bytes := FileAccess.get_file_as_bytes(RELEASED + f + ".rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		var secs: Dictionary = (((SaveGame.read_envelope(bytes).get("envelope", {}) as Dictionary).get("chunks_by_tag", {}) as Dictionary).get("PLYR", {}) as Dictionary).get("decoded_sections", {})
		u.check(not secs.is_empty(), "MW3: %s is read" % f, secs.keys())
		var mine: Dictionary = (secs.get("0", {}) as Dictionary).get("map_knowledge", {})
		if mine.is_empty():
			bare += 1
			continue
		var k := MapKnowledge.new()
		var r := k.from_dict(0, mine)
		var bits := Marshalls.base64_to_raw(String(mine["fog"]))
		var same := func(m: MapKnowledge) -> bool:
			var d := m.to_dict(0)
			for key: String in ["roads", "marks", "notes", "pins"]:
				if d[key].size() != mine[key].size():
					return false
			return _differs(m, bits) == 0 and m.revealed_cells(0) == int(mine["revealed"]) and (d["dangers"] as Dictionary).size() == (mine["dangers"] as Dictionary).size()
		u.check(bool(r["ok"]) and same.call(k), "MW3: %s: every cell, road, mark, note and pin of his is there" % f, [r, mine["revealed"], (mine["roads"] as Dictionary).size(), (mine["marks"] as Dictionary).size()])
		u.check(same.call(_again(k)), "MW3: %s: and after it is saved in the new form" % f)
	u.check(bare == 4, "MW3: no published build wrote map knowledge: nothing of his to lose", bare)

	# MW4
	var walk := MapKnowledge.new()
	walk.reveal(0, Vector3(1800, 0, -700), 36.0)
	var small := walk.to_dict(0)
	u.check(Marshalls.base64_to_raw(String(small["fog"])).size() <= 30, "MW4: a short walk is a small window in the save", small["fog_window"])
	var wide := small.duplicate(true)
	wide["fog_window"] = {"cell_m": 16, "origin_m": [-8192, 0], "size": [1024, 1]}
	var line := PackedByteArray()
	line.resize(128)
	line.fill(255)
	wide["fog"] = Marshalls.raw_to_base64(line)
	var w := MapKnowledge.new()
	u.check(bool(w.from_dict(0, wide)["ok"]) and w.is_revealed(0, 4000, 8) and w.is_revealed(0, -4000, 8) and w.revealed_cells(0) == MapKnowledge.GRID, "MW4: a window from a wider grid loads what fits", w.revealed_cells(0))
	for bad: Array in [["size", [12, 1]], ["size", [1024, 2]], ["origin_m", [-8190, 0]], ["cell_m", 8], ["size", "x"]]:
		var t := wide.duplicate(true)
		t["fog_window"][bad[0]] = bad[1]
		if bad[0] == "origin_m":
			t["fog_window"]["origin_m"] = [-8176, 0]
		u.check(not bool(MapKnowledge.new().from_dict(0, t)["ok"]), "MW4: a malformed window is refused whole", bad)

	# MW5
	var e := MapKnowledge.new()
	for i in MapKnowledge.PINS_MAX:
		e.pin(0, Vector3(i, 0, 0), "mine %d" % i, i)
	u.check(e.pin(0, Vector3.ZERO, "one more", 999) == 0 and (e.slot(0)["pins"] as Array).size() == MapKnowledge.PINS_MAX and String(e.slot(0)["pins"][0]["label"]) == "mine 0",
		"MW5: none of his own pins gives way to a new one")
	e.know_road(0, "first", "lane", "walked", 0)
	for i in MapKnowledge.ROADS_MAX + 5:
		e.know_road(0, "told%d" % i, "lane", "told", i + 1)
	u.check(e.knows_road(0, "first") and not e.knows_road(0, "told0") and e.knows_road(0, "told%d" % (MapKnowledge.ROADS_MAX + 4)) and (e.slot(0)["roads"] as Dictionary).size() == MapKnowledge.ROADS_MAX,
		"MW5: the road he walked stays, the oldest he only heard of goes")
	quit(u.finish())


func _again(m: MapKnowledge) -> MapKnowledge:
	var out := MapKnowledge.new()
	var r := out.from_dict(0, JSON.parse_string(JSON.stringify(m.to_dict(0))))
	return out if bool(r["ok"]) else null


## Cells of the old 128 x 128 form that are otherwise in `m`, and cells `m` has seen outside it.
func _differs(m: MapKnowledge, bits: PackedByteArray) -> int:
	var n := 0
	var inside := 0
	for i in 128 * 128:
		var was := (bits[i >> 3] >> (i & 7)) & 1 == 1
		var now := m.is_revealed(0, -1024.0 + (i % 128 + 0.5) * 16.0, -1024.0 + (i / 128 + 0.5) * 16.0)
		n += int(was != now)
		inside += int(now)
	return n + m.revealed_cells(0) - inside
