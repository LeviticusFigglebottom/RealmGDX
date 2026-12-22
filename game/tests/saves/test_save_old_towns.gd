extends SceneTree
## A save of a published build keeps its towns from the day this build first opens it: the saves of 18 and 21 December (tests/saves/fixtures/released/) were
## written before the country's lay (RegionLay) and burnt houses (TownMarks) were kept with a journey.
## What it does NOT say: that the houses are those the published build laid. The planner is newer (wider homes, the highroad
## as a town's street), so the first opening lays the settlements anew, in the same places and tiers; `dump` shows it.
##   OT1  the save opens and its country can be laid: the settlements are the Chronicle's own, houses stand in them, none
##        is marked burnt
##   OT2  a month passes, it is saved and opened again: the same settlements in the same places with the same houses
##   OT3  planted: laid after that month without the record, at least one of the two countries has changed, so OT2 can fail
##   OT5  Belorgard itself, the one place its players know, is the published build's own: all it places, and every
##        building to its last voxel (fixtures/released/playtest-2026-12-21_belorgard.json, dumped by that build), but for
##        what was moved since on purpose (MOVED)
##   OT4  a house burnt after the old save was opened is kept through the next save
## `dump` prints each settlement's id, tier, place and houses, for comparing two builds on the same save.
## godot --headless --path game --script res://tests/saves/test_save_old_towns.gd [-- dump]

const FIX := "res://tests/saves/fixtures/released/"
const PLAYTESTS: Array[String] = ["playtest-2026-12-18", "playtest-2026-12-21"]

## Moved since the playtest of 21 December, on purpose: the barn stood in the ramp of the road (8cb5ef9a6), the stack beside
## it went along, and a signpost stands a centimetre on. {id: where it stands now}.
const MOVED := {"farmstead_barn": "118.00 12.00 4.25", "hay_b": "134.00 27.50 5.50", "east_caravan_highroad#3": "203.12 -6.77 8.00"}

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


## What of Belorgard for world seed `sd` is not as in `pub`.
func _unlike(pub: Array, sd: int) -> Array:
	var b := ValleyLandscapeBuilder.new()
	b.prepare(sd)
	var out: Array = []
	var grown := {}
	if b.site_plan.sites.size() != pub.size():
		out.append("%d things" % b.site_plan.sites.size())
	for i in mini(pub.size(), b.site_plan.sites.size()):
		var st: Dictionary = b.site_plan.sites[i]
		var pos: Vector2 = st["pos"]
		var now := [str(st.get("id", "")), str(st.get("type", "")), str(st.get("kind", "")), int(st.get("seed", 0)), int(st.get("rot", 0)), "%.2f %.2f %.2f" % [pos.x, pos.y, b.sample_grid_height(pos.x, pos.y)], ""]
		if String(now[2]) == "structure":
			var k := "%s:%d" % [now[1], now[3]]
			if not grown.has(k):
				var g: Dictionary = preload("res://world/grammar/voxel_craft.gd").new().grow_structure(String(now[1]), int(now[3]))
				grown[k] = "" if g.is_empty() else (g["vol"] as VoxelVolume).get_data().hex_encode().sha256_text().left(16)
			now[6] = grown[k]
		var was: Array = (pub[i] as Array).duplicate()
		if String(MOVED.get(now[0], "")) == String(now[5]):
			was[5] = now[5]
		for f in 7:
			if str(int(was[f]) if was[f] is float else was[f]) != str(now[f]):
				out.append("%s: %s, not %s" % [now[0], now[f], was[f]])
				break
	return out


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
		var pub: Array = JSON.parse_string(FileAccess.get_file_as_string(FIX + "playtest-2026-12-21_belorgard.json"))["sites"]
		var off := _unlike(pub, int(s.world_seed))
		_ok("OT5", pub.size() == 138 and off.is_empty(), "%s: Belorgard is the published build's in all %d things it places %s" % [tag, pub.size(), off.slice(0, 5)])
		if tag == PLAYTESTS[0]:
			_ok("OT5", not _unlike(pub, int(s.world_seed) + 1).is_empty(), "planted: the town of another seed is not")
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
