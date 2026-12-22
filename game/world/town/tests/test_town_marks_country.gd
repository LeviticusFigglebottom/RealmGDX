extends SceneTree
## A burnt house in a generated town: TownMarks, a real Chronicle and worldgen's own laying of the country, without a
## drawn world.
##   TC1  the towns of the country have houses that may burn, by the ids their plans give them
##   TC2  one is burnt by the player: the Chronicle counts the ruin in that town, not in Belorgard; laid again the country
##        has that house as a ruin with the burnt body, and no other house has changed
##   TC3  saved and loaded (the record and what the country was laid from), it is the same house
##   TC4  the burnt part grows: its prefab is another one than the whole house's, and dark
##   TC5  planted: laid without the record the house stands whole
## godot --headless --path game --script res://world/town/tests/test_town_marks_country.gd

var _p := 0
var _f := 0
var _bel: ValleyLandscapeBuilder


func _initialize() -> void:
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _lay(s: ValleySession, with_marks := true) -> RegionDesign:
	var focus := int(s.active_settlement_id)
	var plan := RegionDesign.plan_for(s, focus, 1, {})
	var d := RegionDesign.new()
	d.settlement_facts = SettlementPlanner.journey_inputs(s, plan, RegionLay.key_of(1, focus))["facts"]
	if with_marks:
		d.variant_of = TownMarks.of(s).variant_of
	d.setup(_bel, 1, plan, true)
	return d


static func _houses(d: RegionDesign) -> Dictionary:
	var out := {}
	for rec: Dictionary in d.settlement_recs:
		for b: Dictionary in rec["buildings"]:
			out[String(b["id"])] = String(b["role"])
	return out


static func _part(d: RegionDesign, id: String) -> Dictionary:
	for st: Dictionary in d.sites:
		for p: Dictionary in st["parts"]:
			if String(p["id"]) == id:
				return p
	return {}


func _session() -> ValleySession:
	var s := ValleySession.new()
	s.boot({"seed": 42, "player_slots": [0], "config_overrides": {"politics.model": "living", "economy.model": "living"}})
	return s


func _go() -> void:
	_bel = ValleyLandscapeBuilder.new()
	_bel.prepare(1)
	var s := _session()
	var m := TownMarks.of(s)
	var d0 := _lay(s)
	var h0 := _houses(d0)
	var town := 0
	var ids: Array = []
	for rec: Dictionary in d0.settlement_recs:
		var sid := int(rec.get("settlement_id", 0))
		var homes := SettlementPlanner.homes_of(d0, sid)
		if sid != 0 and sid != int(s.active_settlement_id):
			m.set_roll(sid, homes)
			if homes.size() > ids.size():
				town = sid
				ids = homes
	_ok("TC1", town != 0 and ids.size() >= 5, "%d settlements laid; %d homes in the largest (%d)" % [d0.settlement_recs.size(), ids.size(), town])
	if town == 0:
		quit(1)
		return
	var id := String(ids[ids.size() / 2])
	var tick := int(s.chronicle.call(&"get_tick"))
	var ruin_of := func(x: int) -> int: return int((s.chronicle.call(&"get_site_descriptor", x) as Dictionary).ruined)
	var here0: int = ruin_of.call(int(s.active_settlement_id))
	var there0: int = ruin_of.call(town)
	m.set_burning(town, id, 90, "player", tick)
	m.burnt_out(town, id, tick, 0)
	s.chronicle.call(&"run_to_tick", tick + 120)
	var d1 := _lay(s)
	var h1 := _houses(d1)
	var others := 0
	for k: String in h0:
		others += int(k != id and h1.get(k, "?") != h0[k])
	var p1 := _part(d1, id)
	_ok("TC2", ruin_of.call(town) == there0 + 1 and ruin_of.call(int(s.active_settlement_id)) == here0 and h1.get(id, "") == "ruin" and h1.size() == h0.size() and others == 0,
		"%s is a ruin, its town's ruins %d -> %d; %d other houses changed" % [id, there0, ruin_of.call(town), others])

	var rl := s.game_session.get_subsystem(RegionLay.SUB_NAME) as RegionLay
	var kept_lay: Dictionary = JSON.parse_string(JSON.stringify(rl.save_shared_dict()))
	var kept: Dictionary = JSON.parse_string(JSON.stringify(m.save_shared_dict()))
	var s2 := _session()
	RegionLay.register(s2).load_shared_dict(kept_lay)
	TownMarks.of(s2).load_shared_dict(kept)
	s2.chronicle.call(&"run_to_tick", tick + 1440 * 40)      # the world has gone on
	var h2 := _houses(_lay(s2))
	_ok("TC3", h2.get(id, "") == "ruin" and h2.keys() == h1.keys(), "loaded forty days on: the same %d houses, and that one a ruin" % h2.size())

	var whole := _part(d0, id)
	var Craft := preload("res://world/grammar/voxel_craft.gd")
	var ctx := {}
	for k: String in (p1.get("style", {}) as Dictionary):
		ctx[k] = p1.style[k]
	var g := Craft.new().grow_structure(String(p1["type"]), int(p1["seed"]), ctx)
	_ok("TC4", RegionSites.part_key(p1) != RegionSites.part_key(whole) and String(ctx.get("state", "")) == "burnt" and not g.is_empty() and bool((g["meta"] as Dictionary).get("dark", false)),
		"%s %s grows burnt: %s" % [String(p1["type"]), str(ctx.get("culture", "")), str((g.get("meta", {}) as Dictionary).get("state", {}))])
	_ok("TC5", _houses(_lay(s, false)).get(id, "") == h0[id], "planted: laid without the record it stands whole")
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)
