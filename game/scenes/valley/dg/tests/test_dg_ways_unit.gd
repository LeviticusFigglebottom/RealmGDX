extends SceneTree
## Lane DG ways: the rules without a walked valley (docs/cloud/dg/WAYS.md). Every check has a planted fault beside it
## ("fault:" lines) that the same measure must catch.
##   GEO    a hole under a wall: open pits both sides, a roof of earth under the wall itself, ordered from the digger out
##   SAVE   the state survives JSON with whole numbers whole; an old save (no section) leaves nothing of the last journey
##   FIRE   a real cottage's matter: fire lit in the yard's grass crosses to the house side; over a trench it does not
##   WATER  a ditch from the river fills to its level, a bank keeps it out, a hole apart from it stays dry
##   HEAP   the dungeons lane's fallen passage: one press with a pick or two with a spade end with their tag `dug`
##   SIEGE  fewer besiegers once three runs of stakes are down, and only in that siege
##   WORDS  every word the code asks for is in the data
## godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_ways_unit.gd

const StandIn := preload("res://scenes/valley/dg/tests/earth_stand_in.gd")

var passed := 0
var failed := 0


class FakeSession extends RefCounted:
	var m9_world: Object = null
	var sent: Array = []
	var world_seed := 5
	var on_send := Callable()

	func submit_sim_command(slot: int, op: StringName, args: Dictionary) -> Dictionary:
		sent.append([slot, op, args])
		if on_send.is_valid():
			on_send.call()
		return {"ok": true}


class FakeM9 extends RefCounted:
	var item_ledger: ItemLedger = null


class FakeWorld extends Node3D:
	var session: Object = null
	var level := 9.5

	func terrain_y_at(_x: float, _z: float) -> float:
		return 10.0

	func natural_water_y(p: Vector3) -> float:
		return level if p.x < 0.0 else -INF

	func river_edge_at(x: float, _z: float) -> float:
		return x


class FakeValley extends Node:
	var world: Node3D = null
	var session: Object = null
	var player_actor: Node3D = null
	var local_slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, "  (" + detail + ")" if detail != "" else ""])


func _run() -> void:
	_geo()
	_save()
	_words()
	_water()
	_heap()
	_siege()
	_fire()
	print("SUMMARY %d/%d" % [passed, passed + failed])
	quit(0 if failed == 0 else 1)


# ------------------------------------------------------------------ GEO

static func roofed(cells: Array[Vector3i], at: Vector3, wall_half: float) -> bool:
	for c: Vector3i in cells:
		var p := EarthWaysEarth.centre_of(c)
		if absf(p.x - at.x) < wall_half and p.y > at.y - 0.25:
			return false
	return not cells.is_empty()


func _geo() -> void:
	var at := Vector3(20.0, 10.0, 5.0)
	var cells := EarthWaysEarth.under(at, Vector3.RIGHT, 1.25, 1.25, 0.45, 1.0, 0.25, 0.3)
	var first := EarthWaysEarth.centre_of(cells[0])
	var last := EarthWaysEarth.centre_of(cells[cells.size() - 1])
	ok("GEO", "the hole begins on his side and ends beyond the wall", first.x < at.x - 1.0 and last.x > at.x + 1.0, "%d cells, %s to %s" % [cells.size(), first, last])
	ok("GEO", "a roof of earth is left under the wall", roofed(cells, at, 0.3))
	ok("GEO", "fault: a hole with no roof left is seen", not roofed(EarthWaysEarth.under(at, Vector3.RIGHT, 1.25, 1.25, 0.45, 1.0, 0.0, 0.3), at, 0.3))
	var seen := {}
	for c: Vector3i in cells:
		seen[c] = true
	ok("GEO", "no cell twice", seen.size() == cells.size())
	# the way is one way: flood fill from one pit to the other through the cut cells only
	ok("GEO", "one can get from pit to pit", _joined(seen, cells[0], cells[cells.size() - 1]))
	var cut := seen.duplicate()
	for c: Vector3i in cells:
		if c.x == 80:
			cut.erase(c)
	ok("GEO", "fault: with a slice of it filled in, one cannot", not _joined(cut, cells[0], cells[cells.size() - 1]))


static func _joined(open: Dictionary, a: Vector3i, b: Vector3i) -> bool:
	var q: Array[Vector3i] = [a]
	var seen := {a: true}
	while not q.is_empty():
		var c: Vector3i = q.pop_back()
		if c == b:
			return true
		for d: Vector3i in [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.UP, Vector3i.DOWN, Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			if open.has(c + d) and not seen.has(c + d):
				seen[c + d] = true
				q.append(c + d)
	return false


# ------------------------------------------------------------------ SAVE

func _save() -> void:
	var a := EarthWaysSave.State.new()
	a.part("cell").merge({"found": 1, "found_tick": 123456789, "paved": 0})
	a.part("mounds")["1"] = {"state": "open", "by": 0, "cp": 31}
	a.of_slot(0).merge({"spoon": 1, "caches": [{"id": 1, "x": -12, "y": 40, "z": 7, "cp": 50, "goods": {"grain": 3}, "tick": 99}]})
	var sh: Variant = JSON.parse_string(JSON.stringify(a.save_shared_dict()))
	var sl: Variant = JSON.parse_string(JSON.stringify(a.to_dict(0)))
	var b := EarthWaysSave.State.new()
	b.of_slot(0)["spoon"] = 0
	b.begin_staged_load()
	var r1 := b.load_shared_dict(sh)
	var r2 := b.from_dict(0, sl)
	ok("SAVE", "shared and slot come back the same", bool(r1.ok) and bool(r2.ok) and b.shared == a.shared and b.slots == a.slots, JSON.stringify(b.slots))
	ok("SAVE", "whole numbers are whole again", (b.of_slot(0).caches[0] as Dictionary).x is int and b.part("cell").found_tick is int)
	ok("SAVE", "fault: without the mending they are not", not ((sl as Dictionary).caches[0] as Dictionary).x is int)
	ok("SAVE", "a section of another make is refused", not bool(b.from_dict(0, {"schema_version": 99}).ok) and not bool(b.load_shared_dict([]).ok))
	b.begin_staged_load()
	ok("SAVE", "an old save without the section leaves nothing of the last journey", b.shared.is_empty() and b.slots.is_empty() and b.to_dict(0).is_empty())
	ok("SAVE", "two slots keep their own", _two_slots())


func _two_slots() -> bool:
	var s := EarthWaysSave.State.new()
	s.of_slot(0)["spoon"] = 1
	s.of_slot(1)["clue"] = 1
	return not s.to_dict(0).has("clue") and not s.to_dict(1).has("spoon")


# ------------------------------------------------------------------ WORDS

func _missing_words(more: Array) -> Array:
	var words := EarthWays.cfg("words")
	var out: Array = []
	var re := RegEx.create_from_string("\"((?:cell|siege|cave|ditch|ground|dead|mound|curse|hoard|cache|hole)_[a-z_]+)\"")
	for f: String in DirAccess.get_files_at("res://scenes/valley/dg"):
		if not f.begins_with("earth_ways") or not f.ends_with(".gd"):
			continue
		for line: String in FileAccess.get_file_as_string("res://scenes/valley/dg/" + f).split("\n"):
			if not line.contains("word("):
				continue
			for m: RegExMatch in re.search_all(line):
				more.append(m.get_string(1))
	for k: Variant in more:
		if not words.has(k) and not out.has(k) and not String(k).ends_with("_"):
			out.append(k)
	return out


func _words() -> void:
	var miss := _missing_words([])
	ok("WORDS", "every word asked for is in data/ai/earth_ways.json", miss.is_empty(), str(miss))
	ok("WORDS", "fault: a word that is not there is found", _missing_words(["cell_no_such_word"]) == ["cell_no_such_word"])


# ------------------------------------------------------------------ WATER

func _valley() -> FakeValley:
	var v := FakeValley.new()
	v.world = FakeWorld.new()
	v.session = FakeSession.new()
	(v.world as FakeWorld).session = v.session
	v.add_child(v.world)
	root.add_child(v)
	return v


func _box(x0: int, x1: int, y0: int, y1: int, z0: int, z1: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			for z in range(z0, z1 + 1):
				out.append(Vector3i(x, y, z))
	return out


func _water() -> void:
	var v := _valley()
	var e: Node = StandIn.under(v)
	var d := EarthWaysDitch.new()
	d._bind(v)
	# the river lies at x < 0, its level 9.5 m; the ground stands at 10. A ditch from x = 0.25 m, 1 m deep, 2.5 m long
	e.dig(0, _box(1, 10, 36, 39, 0, 2), &"spade")
	e.dig(0, _box(16, 18, 36, 39, 0, 2), &"spade")        # and a hole apart from it
	for c: Vector3i in d._changed:
		d._columns[Vector2i(c.x, c.z)] = true
	var n := d.flood(v)
	ok("WATER", "the ditch fills to the river's level along its whole length", n == 30 and is_equal_approx(EarthWaysDitch.water_y(v.world, 2.6, 0.3), 9.5), "%d columns" % n)
	ok("WATER", "a hole apart from it stays dry", EarthWaysDitch.water_y(v.world, 4.3, 0.3) == -INF)
	ok("WATER", "and so does whole ground", EarthWaysDitch.water_y(v.world, 1.0, 5.0) == -INF)
	for c: Vector3i in _box(4, 4, 36, 39, 0, 2):
		e.set_block(0, c, 16)
	var n2 := d.flood(v)
	ok("WATER", "a bank set in it keeps the water out behind", n2 == 9 and EarthWaysDitch.water_y(v.world, 2.0, 0.3) == -INF and EarthWaysDitch.water_y(v.world, 0.3, 0.3) == 9.5, "%d columns" % n2)
	e.dig(0, [Vector3i(4, 39, 1), Vector3i(4, 38, 1), Vector3i(4, 37, 1), Vector3i(4, 36, 1)] as Array[Vector3i], &"spade")
	ok("WATER", "fault: a bank with a gap in it does not", d.flood(v) == 28, "%d columns" % d.wet.size())
	var e2 := EarthWaysSave.state_of(v.session)
	ok("WATER", "its mouth is remembered for the next load", (e2.part("ditch").get("mouths", []) as Array).size() > 0)
	(v.world as FakeWorld).level = 8.9
	ok("WATER", "a ditch no deeper than the river's level stays dry", d.flood(v) == 0)
	v.free()


# ------------------------------------------------------------------ HEAP

func _heap_at(sess: FakeSession, tool: String) -> ValleySiteDungeons:
	var w := FakeWorld.new()
	root.add_child(w)
	w.session = sess
	var m9 := FakeM9.new()
	m9.item_ledger = ItemLedger.new(CraftingData.new())
	m9.item_ledger.join_player(0, 1, "tester")
	sess.m9_world = m9
	if tool != "":
		var thing := String((EarthWays.cfg("tools").get(tool, {}) as Dictionary).thing)
		m9.item_ledger.add_item(0, GearMaker.make(m9.item_ledger.data, "kit." + thing, {"seed": 5, "person": 1, "biome": "temperate_meadow", "place": "", "wealth": "poor", "salt": 0, "culture": "hearthfolk", "year": 100, "tick": 0}))
	var sd := ValleySiteDungeons.new(w)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(32, 32, 32))
	var cells: Array[Vector3i] = [Vector3i(8, 4, 8), Vector3i(9, 4, 8)]
	for c: Vector3i in cells:
		vol.set_voxel(c.x, c.y, c.z, 1)
	sd.slots[1] = {site_id = "poi_mine", built = {volume = vol, blockers = [{id = "moment:rubble", edge = "", kind = "rubble", lo = Vector3i(8, 4, 8), hi = Vector3i(10, 5, 9), cells = cells}]}, cleared = {}}
	return sd


func _heap() -> void:
	for row: Array in [["pick", 1], ["spade", 2]]:
		var s := FakeSession.new()
		var sd := _heap_at(s, row[0])
		s.on_send = _clear.bind(sd)          # what their session and sync_blockers do on the tag
		var presses := 0
		while presses < 6 and s.sent.is_empty():
			presses += 1
			EarthWaysHeap.press(sd, 1, 0, Callable())
		ok("HEAP", "with a %s: %d press ends it with their tag" % [row[0], row[1]], presses == int(row[1]) and s.sent.size() == 1 \
			and s.sent[0] == [0, &"site_dungeon_progress", {site_id = "poi_mine", action = "moment", arg = "dug"}], "%d presses, %s" % [presses, str(s.sent)])
		ok("HEAP", "and nothing is left to do", EarthWaysHeap.press(sd, 1, 0, Callable()).is_empty())
		sd.world.free()
	var s2 := FakeSession.new()
	var sd2 := _heap_at(s2, "")
	ok("HEAP", "fault: with bare hands the lane's own pull stays", EarthWaysHeap.press(sd2, 1, 0, Callable()).is_empty() and s2.sent.is_empty() and EarthWaysHeap.prompt(sd2, 1, 0) == "")
	sd2.world.free()
	# their stage's own pull is called, not gone round, when it stands there
	var s3 := FakeSession.new()
	var sd3 := _heap_at(s3, "pick")
	var pulls: Array = []
	var pull := func() -> Dictionary:
		pulls.append(1)
		if pulls.size() == 4:
			(sd3.slots[1].cleared as Dictionary)["moment:rubble"] = true
		return {ok = true, events = []}
	EarthWaysHeap.press(sd3, 1, 0, pull)
	ok("HEAP", "their own pull does the work, four times in one press", pulls.size() == 4 and s3.sent.is_empty(), "%d" % pulls.size())
	sd3.world.free()


static func _clear(sd: ValleySiteDungeons) -> void:
	(sd.slots[1].cleared as Dictionary)["moment:rubble"] = true


# ------------------------------------------------------------------ SIEGE

func _siege() -> void:
	var s := FakeSession.new()
	var ws := ValleySiege.state_of(s)
	ok("SIEGE", "no siege: nothing of ours", EarthWaysSiege.rec(s).is_empty() and EarthWaysSiege.besiegers(s, 5) == 5)
	ws.siege = {"sid": 3, "since_tick": 1000}
	EarthWaysSiege.rec(s)["down"] = 0b11
	ok("SIEGE", "fault: two runs down are not enough", EarthWaysSiege.besiegers(s, 5) == 5)
	EarthWaysSiege.rec(s)["down"] = 0b111
	ok("SIEGE", "three runs down: fewer come", EarthWaysSiege.besiegers(s, 5) == 3)
	ok("SIEGE", "never fewer than two", EarthWaysSiege.besiegers(s, 2) == 2)
	ws.siege = {"sid": 3, "since_tick": 9000}
	ok("SIEGE", "the next siege stands whole", EarthWaysSiege.besiegers(s, 5) == 5)


# ------------------------------------------------------------------ FIRE

## Lights the yard's grass a metre and a half from the house's side and steps the matter; returns the heat's furthest reach toward the house,
## in cells of the yard (the smallest z of a burning or burnt grass cell).
func _burn(trench: bool) -> Dictionary:
	var v := _valley()
	var e: Node = StandIn.under(v)
	(v.world as FakeWorld).session = v.session
	var site := ValleyMatterSite.new().build({"id": "c", "kind": "cottage", "seed": 22, "xf": Transform3D(Basis.IDENTITY, Vector3(50.0, 10.0, 50.0))})
	var r := site.region
	var d := EarthWaysDitch.new()
	d._bind(v)
	var gy := site.ground_y - 1
	var z_in := int((site.footprint.to as Vector3i).z) + 14             # between the house and the trench
	var x_mid := r.size.x / 2
	if trench:
		var a := site.to_world(r.cell_to_world(Vector3(0, gy, z_in + 8)))
		var x0 := floori(a.x / 0.25) - 1
		var z0 := floori(a.z / 0.25)
		e.dig(0, _box(x0, x0 + ceili(r.size.x / 4.0) + 2, 38, 39, z0, z0 + 1), &"spade")     # half a metre deep, half a metre wide
		d._bare(v, site, d._changed)
	r.set_focus_points([Vector3.ZERO], 60.0)             # the region's own frame
	var grass := int(r.ids["foliage"])
	var before := _count(r, grass, gy, z_in - 4, z_in + 4)
	var far := z_in + 24                       # just beyond the trench: grass burns its way at about 1.5 m a minute
	for x in range(4, r.size.x - 4, 4):
		r.sim.add_heat(Vector3(x, gy, far), 3.0, 900.0)
	for _i in 2700:
		site.region.step_once()
	var after := _count(r, grass, gy, z_in - 4, z_in + 4)
	var out_left := _count(r, grass, gy, far - 6, far)
	var out := {"before": before, "after": after, "outer_left": out_left, "bared": d.bared}
	site.dispose()
	v.free()
	return out


func _count(r: MatterRegion, mat: int, y: int, z0: int, z1: int) -> int:
	var n := 0
	for z in range(z0, z1):
		for x in r.size.x:
			if int(r.sim.get_cell(Vector3i(x, y, z))) == mat:
				n += 1
	return n


func _fire() -> void:
	var open := _burn(false)
	var cut := _burn(true)
	print("     no trench: %s; trench: %s" % [str(open), str(cut)])
	ok("FIRE", "fire lit at the yard's edge burns there", int(cut.outer_left) < 100 and int(open.outer_left) < 100)
	ok("FIRE", "the trench is taken out of the matter's own cells", int(cut.bared) > 20 and int(open.bared) == 0, "%d" % int(cut.bared))
	ok("FIRE", "over a trench it does not come: the grass by the house stands", int(cut.after) >= int(cut.before) * 0.95, "%d of %d" % [int(cut.after), int(cut.before)])
	ok("FIRE", "fault: with no trench it does", int(open.after) < int(open.before) * 0.5, "%d of %d" % [int(open.after), int(open.before)])
