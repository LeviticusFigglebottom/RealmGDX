extends "res://scenes/valley/dg/tests/dg_alive_base.gd"
## Lane DG: a second player in the same journey (ValleySession.join_slot), beside the first, from New Journey. What each
## builds, digs, buries, founds and burns is his own (docs/cloud/dg/CONTRACT.md "Per player slot").
##   JOIN   slot 1 has a purse, goods and tools of his own
##   WALLS  slot 1 cannot build against, take down, undermine or sleep in what slot 0 built
##   HOLE   the ground is one for both; whose stroke it was, whose deed and whose clods are not
##   CACHE  what slot 0 buried is not slot 1's to be offered or taken
##   PLACE  slot 1 founds a place; slot 0 cannot rename it nor take its rent
##   FIRE   slot 1's flame on slot 0's house is a crime, and slot 1's
##   SAVE   save, title, Continue: both have what they had
## Not a second screen: slot 1 has no body here, his acts go in by the calls his hands end in.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/dg/tests/test_dg_two_slots_e2e.gd

const TWO := 1

var e: ValleyEarth = null
var hm: ValleyHamlet = null
var o := Vector3.ZERO          # slot 0's house
var c := Vector2.ZERO          # slot 1's hearth


func suite_name() -> String:
	return "DG_TWO_SLOTS"


func undo_faults() -> void:
	ValleyWorks.planted = &""
	ValleyEarth.planted = &""


func bind() -> void:
	super()
	e = ValleyEarth.of(lv)
	hm = ValleyHamlet.of(lv)
	lv.enable_autosave = false


## Slot 1 at work: the base's own calls ask for `slot`.
func as_two(what: Callable) -> Variant:
	slot = TWO
	var r: Variant = what.call()
	slot = 0
	return r


## `ask` asked while slot 1 has slot 0's records for his own: the fault of "per player slot".
func _one_for_both(ask: Callable) -> Variant:
	var own: Variant = w.state.get(TWO)
	w.state[TWO] = w.state[0]
	var r: Variant = ask.call()
	if own == null:
		w.state.erase(TWO)
	else:
		w.state[TWO] = own
	return r


func _one(kind: String, s := 0) -> Dictionary:
	for r: Dictionary in w.here(s):
		if String(r["kind"]) == kind:
			return r
	return {}


func play() -> void:
	_join()
	c = _place_ground()
	o = _house_ground()
	if c == Vector2.INF or not o.is_finite():
		ok("GROUND", "there is room for both", false, false, "%s %s" % [c, o])
		return
	print("  slot 0 builds at %s, slot 1 at %s" % [o, c])
	await _walls()
	_hole()
	_cache()
	await _place()
	await _save()
	await _fire()


func _join() -> void:
	var s := lv.session
	var j := s.join_slot(TWO, 0, 500)
	var bare := not w.has_tool(TWO)
	var got := w.buy_tool(TWO)
	for g: String in ["timber", "stone"]:
		w._credit(TWO, {g: 300}, 1)
	var had := w.goods_of(0, "timber")
	w._credit(TWO, {"timber": 1}, -1)
	var had1 := w.goods_of(0, "timber")
	w._credit(0, {"timber": 1}, -1)                  # planted: it is taken from slot 0
	var leaks := w.goods_of(0, "timber") == had1
	w._credit(0, {"timber": 1}, 1)
	ok("JOIN", "slot 1 has a purse, goods and a mallet of his own", bool(j["ok"]) and bare and bool(got["ok"]) and w.has_tool(TWO) and w.goods_of(TWO, "timber") == 299
		and had1 == had, leaks, "%s; %s" % [str(j), str(got.get("line", ""))])


func _place_ground() -> Vector2:
	for ring in range(65, 150, 5):
		for k in 32:
			var p := (Vector2.from_angle(TAU * float(k) / 32.0) * float(ring)).round()
			if lv.world.road_edge_at(p.x, p.y) < 55.0 and room_for_three(p):      # nobody settles far from a road
				return p
	return Vector2.INF


func _house_ground() -> Vector3:
	for ring in range(20, 130, 3):
		for k in 24:
			var p := (Vector2.from_angle(TAU * float(k) / 24.0) * float(ring)).round()
			if p.distance_to(c) < 40.0:
				continue
			w._keep_at = Vector2(INF, INF)
			w._gather_keep(p + Vector2(2, 2))
			var y := lv.world.terrain_y_at(p.x + 2.0, p.y + 2.0)
			if level_at(p, 4.0, y):
				return Vector3(p.x, y, p.y)
	return Vector3.INF


# ------------------------------------------------------------------ the rows

func _walls() -> void:
	var whole := raise(o, 2, "wall", true)
	var alone := func() -> bool: return w.buildings(0).size() == 1 and w.buildings(TWO).is_empty() and w.here(TWO).is_empty()
	ok("WALLS", "slot 0's house is slot 0's alone", whole and alone.call(), _one_for_both(alone))
	# against it
	var rec := w.record_for(TWO, "wall", 0, o + Vector3(1.0, 0.0, 4.5))
	var v := w.may_set(TWO, rec)
	var held: Array = w.state[0]["pieces"]
	w.state[0]["pieces"] = [] as Array[Dictionary]
	var v2 := w.may_set(TWO, rec)
	w.state[0]["pieces"] = held
	ok("WALLS", "slot 1 may not build against it", String(v["why"]) == "other", String(v2["why"]) == "other", "'%s'" % String(v["line"]))
	# taken down: the same number is another piece in another's hands
	var id0 := int(_one("wall")["id"])
	var n0 := w.here(0).size()
	var r := w.take_down(TWO, id0)
	ok("WALLS", "nor take a wall of it down", not bool(r["ok"]) and w.here(0).size() == n0 and not w.piece(0, id0).is_empty(), _one_for_both(func() -> bool: return w.piece(TWO, id0).is_empty()), String(r["line"]))
	# dug out from under
	var wall := _one("wall")
	var x := floori(float(int(wall["x"])))
	var z := floori(float(int(wall["z"])))
	var cell := Vector3i(x, e.ledger.base_top(x, z) - 1, z)
	var may := e.may_dig(TWO, cell)
	var says := w.guard(TWO, cell)                   # the works' own word; the wall's body refuses the stroke before it is asked
	w.state[0]["pieces"] = [] as Array[Dictionary]
	var says2 := w.guard(TWO, cell)
	w.state[0]["pieces"] = held
	ok("WALLS", "nor dig the ground from under it", not bool(may["ok"]) and not bool(says.get("ok", true)), not bool(says2.get("ok", true)), "%s / %s" % [String(may["reason"]), String(says.get("reason", ""))])
	# its bed, by night
	var m := posmod(23 * 60 - ValleyOrientation.visible_minute(lv), 1440)
	ValleyOrientation.pass_minutes(lv, m)
	await frames(2)
	var bed := _one("bed")
	var s := w.sleep(TWO, 0, bed)
	var s2 := w.sleep(TWO, TWO, bed)                 # planted: whose bed it is goes unasked (his own records have no house there)
	ok("WALLS", "nor sleep in its bed", not bool(s["ok"]) and String(s.get("why", "")) == "other", String(s2.get("why", "")) == "other", String(s["line"]))
	var door := w.door_of(0, int(_one("door")["id"]))
	var shut := door.is_open
	as_two(func() -> bool: return w.interact({"slot": 0, "ref": int(_one("door")["id"])}))
	ok("WALLS", "but its door opens to his hand", door.is_open, shut)
	door.toggle()


func _hole() -> void:
	# the town's own ground, which is a deed to dig
	var p := Vector2.INF
	for k in 200:
		var q := Vector2.from_angle(float(k) * 2.4) * (20.0 + float(k) * 0.2)
		var at := Vector3i(floori(q.x * 4.0), 0, floori(q.y * 4.0))
		at.y = e.ledger.base_top(at.x, at.z) - 1
		var may := e.may_dig(TWO, at)
		if bool(may["ok"]) and StringName(may["deed"]) == &"Dig":
			p = q
			break
	if p == Vector2.INF:
		ok("HOLE", "there is town ground to dig", false, false)
		return
	var heard: Array[int] = []
	var on := func(sl: int, _cells: Array[Vector3i], _what: StringName) -> void: heard.append(sl)
	e.earth_changed.connect(on)
	var c0 := Vector3i(floori(p.x * 4.0), 0, floori(p.y * 4.0))
	c0.y = e.ledger.base_top(c0.x, c0.z) - 1
	var res := e.dig(TWO, [c0] as Array[Vector3i], &"spade")
	var deeper := e.dig(0, [c0 + Vector3i.DOWN] as Array[Vector3i], &"spade")
	var strokes := heard.duplicate()
	heard.clear()
	e.dig(0, [c0 + Vector3i.DOWN * 2] as Array[Vector3i], &"spade")       # planted: both strokes slot 0's
	e.dig(0, [c0 + Vector3i.DOWN * 3] as Array[Vector3i], &"spade")
	e.earth_changed.disconnect(on)
	ok("HOLE", "the hole is one for both, each stroke its digger's", bool(res["ok"]) and bool(deeper["ok"]) and strokes == [TWO, 0] and e.dug_depth(p.x, p.y) > 0.4, heard == [TWO, 0] or heard.size() != 2, "%s, planted %s" % [str(strokes), str(heard)])
	# his hand: made for him as the first player's is
	var h := ValleyEarthHand.new()
	h.slot = TWO
	h.earth = e
	h.apply({"spoil": 7, "part": {"iron": 3}, "minutes": 5})
	e.hands[TWO] = h
	e.add_child(h)
	h.set_process(false)
	h.set_physics_process(false)
	var deeds := lv.session.deeds
	deeds.ensure()
	var deed_of := func(sl: int) -> Dictionary:
		var n := deeds.log.size()
		h.slot = sl
		h._bad_cells = 0                             # every stroke here is a first one: the hand tells only one in many
		h._deed(res, Vector3(p.x, lv.world.ground_y_at(p.x, p.y), p.y))
		h.slot = TWO
		return deeds.log[-1] if deeds.log.size() > n else {}
	var last: Dictionary = deed_of.call(TWO)
	var wrong: Dictionary = deed_of.call(0)
	var laid := func(d: Dictionary) -> bool: return int(d.get("slot", -1)) == TWO and int(d.get("agent", 0)) == deeds.join_slot(TWO)
	ok("HOLE", "digging the town's ground is slot 1's deed, not slot 0's", laid.call(last), wrong.is_empty() or laid.call(wrong),
		"%s by slot %s" % [last.get("kind", "none"), last.get("slot", "none")])
	var his := func() -> bool: return int(e.capture_slot(TWO).get("spoil", 0)) == 7 and int(e.capture_slot(0).get("spoil", 0)) != 7
	var good: bool = his.call()
	var first: Variant = e.hands.get(0)
	e.hands[0] = h                                   # planted: one pair of hands for both
	var one: bool = his.call()
	if first == null:
		e.hands.erase(0)
	else:
		e.hands[0] = first
	ok("HOLE", "his clods are his", good, one)


func _cache() -> void:
	var ew := EarthWays.of(lv)
	var at := Vector2(o.x + 2.0, o.z - 5.0)
	var cells: Array[Vector3i] = []
	for y in 4:
		for i in range(-2, 2):
			for j in range(-2, 2):
				var x := floori(at.x * 4.0) + i
				var z := floori(at.y * 4.0) + j
				cells.append(Vector3i(x, e.ledger.base_top(x, z) - 1 - y, z))
	e.dig(-1, cells, &"spade")
	var purse0 := EarthWays.purse(lv, 0)
	var purse1 := EarthWays.purse(lv, TWO)
	var hole := Vector3(at.x, e.ground_y(at.x, at.y), at.y)
	var line := ew.cache.bury(lv, 0, hole, 20, {})
	var mine: Array = ew.cache._caches(lv, 0)
	var by := func(who: int, had: int, other: int, had2: int) -> bool:
		return ew.cache._caches(lv, who).size() == 1 and EarthWays.purse(lv, who) == had - 20 and ew.cache._caches(lv, other).is_empty() and EarthWays.purse(lv, other) == had2
	ok("CACHE", "slot 0 buries twenty coppers of his own", line != "" and by.call(0, purse0, TWO, purse1), by.call(TWO, purse1, 0, purse0))
	if mine.is_empty():
		return
	var id := int((mine[0] as Dictionary)["id"])
	var ref := "own:%d" % id
	var pos := ew.cache._cache_pos(mine[0])
	var shown: Array = ew.cache.candidates(lv, pos)
	lv.local_slot = TWO
	var shown1: Array = ew.cache.candidates(lv, pos)
	lv.local_slot = 0
	var has := func(l: Array) -> bool: return l.any(func(r: Dictionary) -> bool: return String(r["ref"]) == ref)
	var took := ew.cache.take(lv, TWO, id)
	ok("CACHE", "it is neither offered to slot 1 nor given to him", has.call(shown) and not has.call(shown1) and took == "" and ew.cache._caches(lv, 0).size() == 1 and EarthWays.purse(lv, TWO) == purse1, has.call(shown1) or not has.call(shown), took)


func _place() -> void:
	var up: bool = as_two(func() -> bool:
		var good := put("hearth", Vector3(c.x, lv.world.terrain_y_at(c.x, c.y), c.y), 0) != 0
		for h in HOUSES:
			var p := c + h
			var at := Vector3(p.x, lv.world.terrain_y_at(p.x, p.y), p.y)
			good = good and raise(at) and put("bed", at + Vector3(1.0, 0.0, 1.0), 0) != 0
		return good)
	await frames(3)
	ok("PLACE", "slot 1 raises three houses and a hearth", up and w.buildings(TWO).size() == 3 and w.buildings(0).size() == 1, _one_for_both(func() -> bool: return w.buildings(TWO).size() == 3 and w.buildings(0).size() == 1))
	if not up:
		return
	var none := hm.found(0, "Otherham")
	var r := hm.found(TWO, "Secondham")
	var p1 := hm.place(TWO)
	ok("PLACE", "he founds a place of them; slot 0 cannot", bool(r["ok"]) and not bool(none["ok"]) and String(p1.get("name", "")) == "Secondham" and hm.place(0).is_empty(), not hm.place(0).is_empty(), "%s; %s" % [str(r), str(none)])
	if p1.is_empty():
		return
	var ch: Object = lv.session.chronicle
	var told0 := String(ch.call(&"place_check", hm._person(0), int(p1["id"]), ValleyHamlet.ACT_RENAME, PackedInt64Array(), "Stolenham"))
	var told1 := String(ch.call(&"place_check", hm._person(TWO), int(p1["id"]), ValleyHamlet.ACT_RENAME, PackedInt64Array(), "Thirdham"))
	ok("PLACE", "the Chronicle lets nobody else rename it", told0 != "ok" and told1 == "ok", told0 == told1, "slot 0: %s, slot 1: %s" % [told0, told1])
	var days := 0                                    # there is rent when somebody lives there
	while int(hm.place(TWO)["population"]) == 0 and days < 160:
		if float(hm.place(TWO)["food"]) < 400.0:
			hm.act(TWO, ValleyHamlet.ACT_GIVE, PackedInt64Array([0, 600]))
		ValleyOrientation.pass_minutes(lv, 1440)
		await frames(3)
		hm._places_tick = -1
		days += 1
		if days % 20 == 0:
			var pl := hm.place(TWO)
			print("    day %d: food %.0f, safety %.2f, wants %s" % [days, float(pl["food"]), float(pl["safety"]), str(pl["needs"])])
	print("  %d people live there after %d days" % [int(hm.place(TWO)["population"]), days])
	(hm.state[TWO] as Dictionary)["rent_tick"] = hm._now() - ValleyHamlet.TICKS_PER_MONTH
	ok("PLACE", "nor take its rent", hm.rent_due(0) == 0 and not bool(hm.take_rent(0)["ok"]) and hm.rent_due(TWO) > 0, hm.rent_due(TWO) == 0, "%d are due to slot 1" % hm.rent_due(TWO))


func _records(s: int) -> String:
	return JSON.stringify([w.capture_slot(s), hm.capture_slot(s), e.capture_slot(s), EarthWays.state(lv).to_dict(s)])


func _save() -> void:
	for _i in 600:                                   # the days' news is told first: how far it was told is in the save
		if not hm._dirty:
			break
		await process_frame
	var was := [_records(0), _records(TWO)]
	var holes := JSON.stringify(e.ledger.to_dict())
	var purse1 := EarthWays.purse(lv, TWO)
	if not await round_trip():
		ok("SAVE", "save, title, Continue", false, false)
		return
	var now := [_records(0), _records(TWO)]
	ok("SAVE", "slot 0 has what he had", now[0] == was[0] and w.buildings(0).size() == 1, now[0] == was[1])
	ok("SAVE", "slot 1 has what he had: walls, place, clods, purse", now[1] == was[1] and w.buildings(TWO).size() == 3 and String(hm.place(TWO).get("name", "")) == "Secondham" and EarthWays.purse(lv, TWO) == purse1, now[1] == was[0],
		"%s" % ["" if now[1] == was[1] else "\n    was %s\n    now %s" % [String(was[1]).right(400), String(now[1]).right(400)]])
	var same := JSON.stringify(e.ledger.to_dict()) == holes
	var x := floori(c.x * 4.0)
	var z := floori((c.y + 9.0) * 4.0)
	e.dig(-1, [Vector3i(x, e.ledger.base_top(x, z) - 1, z)] as Array[Vector3i], &"spade")      # planted: one clod more
	ok("SAVE", "and the ground is as they left it", same and holes.length() > 40, JSON.stringify(e.ledger.to_dict()) == holes)
	# saved a second time, with nobody at slot 1's hands
	var again: Dictionary = e.capture_slot(TWO)
	ValleyEarth.planted = &"no_other_hands"
	var lost: Dictionary = e.capture_slot(TWO)
	ValleyEarth.planted = &""
	ok("SAVE", "a save while his hands are elsewhere keeps his clods", int(again.get("spoil", 0)) == 7, int(lost.get("spoil", 0)) == 7, str(again))


func _fire() -> void:
	lv.set_process(false)
	lv.set_physics_process(false)
	var sp := lv._valley_spells()
	sp.set_process(false)
	sp.set_physics_process(false)
	sp.prewarm = false
	w.set_physics_process(false)
	var from := o + Vector3(8.0, 1.5, 1.0)
	var at := o + Vector3(3.95, 0.9, 1.0)
	lv.player_actor.global_position = o + Vector3(9.0, 0.1, 3.0)
	sp.register_player(TWO, 0x20002, hm._person(TWO), func() -> Vector3: return from)
	sp.select_spell(TWO, 0)
	sp.wake_near(o + Vector3(3.9, 1.0, 1.0))
	for sid: String in sp._pending.keys():
		sp._finish_pending(sid)
	var told0 := sp.chronicle_log.size()
	for _k in 6:
		sp.will_of(0x20002).cur = 74.0
		sp.cast(TWO, from, at)
		for _i in 60:
			sp.step_async_once()
	var alight := w.fire.burning(0) and not w.fire.burning(TWO)
	for i in 6000:
		sp.step_async_once()
		if sp.chronicle_log.size() > told0:
			break
		if i % 200 == 0:
			await process_frame
	var by: Array = sp.deed_log.filter(func(d: Dictionary) -> bool: return String(d.get("site", "")).begins_with("works:0:") and int(d["slot"]) == TWO)
	var by0: Array = sp.deed_log.filter(func(d: Dictionary) -> bool: return String(d.get("site", "")).begins_with("works:0:") and int(d["slot"]) == 0)
	ok("FIRE", "slot 1's flame lights slot 0's house", alight, w.fire.burning(TWO))
	ok("FIRE", "and that is a crime, laid to slot 1", sp.chronicle_log.size() > told0 and not by.is_empty() and by0.is_empty(), not by0.is_empty(), "%d deeds, %d told the Chronicle" % [by.size(), sp.chronicle_log.size() - told0])
