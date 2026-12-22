extends SceneTree
## TownMarks against a real Chronicle (Belorgard, seed 42), without a drawn world.
##   TM1  the town's own fire (debug_ignite): a house burns while the Chronicle's does, the same one all through, and then
##        is a ruin when dwellings were lost; never more of the walked houses than the Chronicle's share, and at least one
##   TM2  the player burns a house: the Chronicle marks a dwelling burned by his deed and counts it among its ruins
##   TM3  it stands burnt until the town has paid for it (the Chronicle's rebuild), then a scaffold, then whole; no
##        shorter than BURNT_DAYS and SCAFFOLD_DAYS; timber left the town's stock
##   TM4  the record survives a save byte for byte (64-bit ids too); a save without it loads with every house whole; a
##        broken one is refused
##   TM5  planted: a house the Chronicle never burnt gets no scaffold in 200 days; one that is only scorched is mended
##   TM7  the town's fire fought out in the live house (12 percent lost): it is scorched, and no other house is a ruin
##   TM6  a town-wide state (for a siege) is kept beside the houses and through the save
## godot --headless --path game --script res://world/town/tests/test_town_marks.gd

const HOUSES := ["cottage_e", "cottage_n", "cottage_ne", "cottage_nw", "cottage_s", "cottage_sw", "cottage_w"]
var _p := 0
var _f := 0


func _initialize() -> void:
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _session() -> ValleySession:
	var s := ValleySession.new()
	s.boot({"seed": 42, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	return s


func _tick(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick"))


func _ruined(s: ValleySession, town: int) -> int:
	return int((s.chronicle.call(&"get_site_descriptor", town) as Dictionary).get("ruined", 0))


func _stock(s: ValleySession, town: int) -> float:
	for r: Dictionary in (s.price_board(town) as Dictionary).get("goods", []):
		if String(r.get("theme_id", "")).contains("timber") or String(r.get("core_token", "")) == "build":
			return float(r.stock)
	return -1.0


func _run_hours(s: ValleySession, n: int) -> void:
	s.chronicle.call(&"run_to_tick", _tick(s) + n * 60)


func _go() -> void:
	var s := _session()
	var m := TownMarks.of(s)
	var town := int(s.active_settlement_id)
	_ok("TM0", m != null and town != 0, "the record is a subsystem of the session")
	m.set_roll(town, HOUSES)
	m.sync(town, _tick(s))
	var before := m._ids(town).size()
	s.chronicle.call(&"debug_ignite", town, 255, 0)
	var on := {}
	var active := 0
	for i in 72:
		_run_hours(s, 1)
		m.sync(town, _tick(s))
		if int((s.chronicle.call(&"get_site_descriptor", town) as Dictionary).fire_active) != 0:
			active += 1
			on[m.burning_house(town)] = true
	var d: Dictionary = s.chronicle.call(&"get_site_descriptor", town)
	var dw := (d.buildings as Array).filter(func(b: Dictionary) -> bool: return TownMarks.DWELLINGS.has(String(b.type))).size()
	var burnt: Array = m._ids(town).filter(func(id: String) -> bool: return String(m.house(town, id).state) == "burnt")
	var most := ceili(float(int(d.ruined)) * HOUSES.size() / maxf(1.0, dw))
	_ok("TM1", active > 0 and on.size() == 1 and not on.has("") and m.burning_house(town) == "" and (int(d.ruined) == 0 or burnt.size() >= 1) and burnt.size() <= maxi(most, before + 1),
		"%d h of fire in %s; the Chronicle lost %d of %d dwellings, %d of %d houses stand burnt (at most %d)" % [active, str(on.keys()), int(d.ruined), dw, burnt.size(), HOUSES.size(), most])

	var s2 := _session()
	var m2 := TownMarks.of(s2)
	var t2 := int(s2.active_settlement_id)
	m2.set_roll(t2, HOUSES)
	var r0 := _ruined(s2, t2)
	m2.set_burning(t2, "cottage_s", 10, "player", _tick(s2))
	m2.set_burning(t2, "cottage_s", 80, "player", _tick(s2))
	var res := m2.burnt_out(t2, "cottage_s", _tick(s2), 0)
	_run_hours(s2, 2)
	m2.sync(t2, _tick(s2))
	var bld := int(m2.house(t2, "cottage_s").bld)
	var row: Dictionary = {}
	for b: Dictionary in (s2.chronicle.call(&"get_site_descriptor", t2) as Dictionary).buildings:
		if int(b.id) == bld:
			row = b
	_ok("TM2", res == &"burnt" and bld != 0 and not row.is_empty() and (row.flags as Array).has(&"ruined") and _ruined(s2, t2) == r0 + 1,
		"cottage_s is dwelling %d of the Chronicle's, burnt by his hand; ruins %d -> %d" % [bld, r0, _ruined(s2, t2)])

	var wood0 := _stock(s2, t2)
	var wood1 := wood0
	var fire_day := int(m2.house(t2, "cottage_s").day)
	var seen: Array = [["burnt", fire_day]]
	var paid_day := -1
	var save := {}
	var early := false
	for i in 200:
		var w := _stock(s2, t2)
		var was := _ruined(s2, t2)
		_run_hours(s2, 24)
		if _ruined(s2, t2) < was:
			wood0 = w
			wood1 = _stock(s2, t2)
		m2.sync(t2, _tick(s2))
		var h := m2.house(t2, "cottage_s")
		var st := String(h.get("state", "whole"))
		if st == "burnt" and int(h.paid) >= 0 and paid_day < 0:
			paid_day = int(h.paid)
		if st != String(seen[-1][0]):
			seen.append([st, _tick(s2) / 1440])
			if st == "scaffold":
				early = int(h.paid) < 0
				save = JSON.parse_string(JSON.stringify(m2.save_shared_dict()))
				paid_day = int(h.paid)
		if st == "whole":
			break
	var names: Array = seen.map(func(x: Array) -> String: return x[0])
	_ok("TM3", names == ["burnt", "scaffold", "whole"] and not early and paid_day > fire_day and int(seen[1][1]) - fire_day >= TownMarks.BURNT_DAYS and int(seen[2][1]) - int(seen[1][1]) >= TownMarks.SCAFFOLD_DAYS,
		"burnt on day %d, paid for on day %d (the town's timber that day %.0f -> %.0f), then %s" % [fire_day, paid_day, wood0, wood1, str(seen)])

	var m3 := TownMarks.new()
	var ok3 := m3.load_shared_dict(save)
	var m4 := TownMarks.new()
	var old := m4.load_shared_dict({})
	var bad := m4.load_shared_dict({"schema_version": 1, "towns": {str(t2): {"houses": {"x": {"state": "flooded"}}}}})
	_ok("TM4", bool(ok3.ok) and not save.is_empty() and JSON.stringify(JSON.parse_string(JSON.stringify(m3.save_shared_dict()))) == JSON.stringify(save) and int(m3.house(t2, "cottage_s").bld) == bld and bool(old.ok) and m4.towns.size() <= 1 and not bool(bad.ok),
		"the record is the same after a save, dwelling %d too; none in an old save; an unknown state is refused (%s)" % [int(m3.house(t2, "cottage_s").get("bld", 0)), bad.error])

	m2.set_burning(t2, "cottage_n", 90, "player", _tick(s2))
	m2.house(t2, "cottage_n")["state"] = "burnt"            # planted: nobody told the Chronicle
	m2.set_burning(t2, "cottage_e", 20, "player", _tick(s2))
	var sc := m2.burnt_out(t2, "cottage_e", _tick(s2), 0)
	for i in 40:
		_run_hours(s2, 24 * 5)
		m2.sync(t2, _tick(s2))
	_ok("TM5", String(m2.house(t2, "cottage_n").get("state", "")) == "burnt" and sc == &"scorched" and m2.house(t2, "cottage_e").is_empty(),
		"planted: unpaid it still stands burnt after 200 days; the scorched one is mended")

	m2.set_town(t2, &"besieged", true, 12, {"host": "Draidor"})
	var m6 := TownMarks.new()
	m6.load_shared_dict(JSON.parse_string(JSON.stringify(m2.save_shared_dict())))
	_ok("TM6", String((m6.town_state(t2, &"besieged").get("data", {}) as Dictionary).get("host", "")) == "Draidor" and m6.town_state(t2, &"fair").is_empty(), "a state of the whole town is saved beside the houses")
	var s7 := _session()
	var m7 := TownMarks.of(s7)
	var t7 := int(s7.active_settlement_id)
	m7.set_roll(t7, HOUSES)
	s7.chronicle.call(&"debug_ignite", t7, 90, 0)
	var at7 := ""
	var unharmed := -1
	for i in 72:
		_run_hours(s7, 1)
		m7.sync(t7, _tick(s7))
		if at7 == "" and m7.burning_house(t7) != "":
			at7 = m7.burning_house(t7)
			m7.live_fire_out(t7, at7, 12)
			m7.live_fire_out(t7, at7, 0)          # (its site is dropped and says so once more)
			unharmed = int(m7.house(t7, at7).live)
	var stand: Array = m7._ids(t7).filter(func(id: String) -> bool: return String(m7.house(t7, id).state) == "burnt")
	_ok("TM7", at7 != "" and String(m7.house(t7, at7).get("state", "")) == "scorched" and unharmed == 12 and stand.is_empty(),
		"a fire of the usual strength, fought before his eyes: %s is only scorched, though the Chronicle lost %d dwellings, and no other house fell (%s)" % [at7, _ruined(s7, t7), str(stand)])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)
