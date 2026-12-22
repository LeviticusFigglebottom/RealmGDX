extends SceneTree
## A save of a published build keeps its towns from the day this build first opens it: the saves of 18 and 21 December (tests/saves/fixtures/released/) were
## written before the country's lay (RegionLay) and burnt houses (TownMarks) were kept with a journey.
## What it does NOT say: that the houses are those the published build laid. The planner is newer (wider homes, the highroad
## as a town's street), so the first opening lays the settlements anew, in the same places and tiers; `dump` shows it.
##   OT1  the save opens and its country can be laid: the settlements are the Chronicle's own, houses stand in them, none
##        is marked burnt
##   OT2  a month passes, it is saved and opened again: the same settlements in the same places with the same houses
##   OT3  planted: laid after that month without the record, at least one of the two countries has changed, so OT2 can fail
##   OT4  a house burnt after the old save was opened is kept through the next save
## `dump` prints each settlement's id, tier, place and houses, for comparing two builds on the same save.
## godot --headless --path game --script res://tests/saves/test_save_old_towns.gd [-- dump]

const FIX := "res://tests/saves/fixtures/released/"
const PLAYTESTS: Array[String] = ["playtest-2026-12-18", "playtest-2026-12-21"]

var _p := 0
var _f := 0
var _tmp := ""
var _changed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _open(p: String) -> ValleySession:
	var s := ValleySession.new()
	s.boot({"seed": 4242, "player_slots": [0], "jump_in_year": 1, "config_overrides": {"world.size": "small"}})
	var r := s.load_valley(p)
	return s if bool(r.get("ok", false)) else null


## [[settlement id, tier, place, [house ids]]], and the design.
func _lay(s: ValleySession) -> Array:
	var focus := int(s.active_settlement_id)
	var sd := int(s.get(&"world_seed")) if s.get(&"world_seed") != null else 1
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var plan := RegionDesign.plan_for(s, focus, sd, {})
	var d := RegionDesign.new()
	d.settlement_facts = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(sd, focus))["facts"]
	var m := TownMarks.of(s)
	if m != null:
		d.variant_of = m.variant_of
	d.setup(bel, sd, plan, true)
	var out: Array = []
	for rec: Dictionary in d.settlement_recs:
		out.append([int(rec.get("settlement_id", 0)), String(rec.get("tier", "")), rec["pos"], (rec["buildings"] as Array).map(func(b: Dictionary) -> String: return "%s %s %s" % [b["id"], b["model"], b["pos"]])])
	return [out, d]


func _go() -> void:
	_tmp = OS.get_user_data_dir().path_join("test_save_old_towns")
	DirAccess.make_dir_recursive_absolute(_tmp)
	for tag in PLAYTESTS:
		var raw := FileAccess.get_file_as_bytes(FIX + tag + "_valley_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		var p := _tmp.path_join(tag + ".rlmsav")
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_buffer(raw)
		f.close()
		var s := _open(p)
		if s == null:
			_ok("OT1", false, "%s opens" % tag)
			continue
		var res := _lay(s)
		var laid: Array = res[0]
		var known := {}
		for r: Dictionary in s.chronicle.call(&"get_settlements"):
			known[int(r.id)] = true
		var houses := 0
		var strangers := 0
		for r: Array in laid:
			houses += (r[3] as Array).size()
			strangers += int(int(r[0]) != 0 and not known.has(int(r[0])))
			if OS.get_cmdline_user_args().has("dump"):
				print("DUMP %s %d %s %s %d houses" % [tag, r[0], r[1], r[2], (r[3] as Array).size()])
		var m := TownMarks.of(s)
		_ok("OT1", laid.size() >= 1 and houses > 0 and strangers == 0 and m != null and m.towns.is_empty(), "%s: %d settlements, all of the Chronicle's, %d houses, none burnt" % [tag, laid.size(), houses])
		# a house burnt now, in the largest town of the country
		var d: RegionDesign = res[1]
		var big: Array = laid.reduce(func(a: Array, b: Array) -> Array: return b if (b[3] as Array).size() > (a[3] as Array).size() else a)
		var homes := SettlementPlanner.homes_of(d, int(big[0]))
		var tick := int(s.chronicle.call(&"get_tick"))
		var burnt := String(homes[homes.size() / 2]) if not homes.is_empty() else ""
		m.set_roll(int(big[0]), homes)
		m.set_burning(int(big[0]), burnt, 90, "player", tick)
		m.burnt_out(int(big[0]), burnt, tick, 0)
		s.chronicle.call(&"run_to_tick", tick + 30 * 1440)
		var p2 := _tmp.path_join(tag + "_again.rlmsav")
		var sv: Dictionary = s.save_valley(p2)
		var s2 := _open(p2)
		if s2 == null:
			_ok("OT2", false, "%s: saved again (%s) it opens" % [tag, str(sv.get("ok", sv))])
			continue
		var laid2: Array = _lay(s2)[0]
		_ok("OT2", JSON.stringify(laid2) == JSON.stringify(laid), "%s: a month on, saved and opened: the same %d settlements, places and houses" % [tag, laid2.size()])
		_ok("OT4", String(TownMarks.of(s2).house(int(big[0]), burnt).get("state", "")) == "burnt" and burnt != "", "%s: %s is still burnt" % [tag, burnt])
		var lay := s2.game_session.get_subsystem(RegionLay.SUB_NAME) as RegionLay
		lay.load_shared_dict({})
		_changed += int(JSON.stringify(_lay(s2)[0]) != JSON.stringify(laid))
	_ok("OT3", _changed >= 1, "planted: without the record %d of %d countries would have changed in that month" % [_changed, PLAYTESTS.size()])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)
