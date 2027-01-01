extends SceneTree
## Gates for New Journey's start.place (docs/slice/b1/SETTLEMENTS.md sections 4 step 6 and 13), through
## ValleyWorld.start_place on a world whose region is the design of seeds 1 and 2 (the world is not built: the region's
## pages are not streamed, so the ground is the design's, as on the first frame of a journey):
##   "" and "hub" give Belorgard's usual spawn (Vector3.INF); "hamlet_N" and "any" an arrival on that settlement's road,
##   standing on its ground, the same every time for the seed; an unknown id falls back to Belorgard; changing the
##   setting on the live session changes the answer.
## godot --headless --path game --script res://world/settlement/tests/test_settlement_start.gd

const D := preload("res://world/region/region_design.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")

var fails := 0
var checks := 0


func _ok(c: bool, what: String) -> void:
	checks += 1
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _design(seed: int) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(seed)
	var d := RegionDesign.new()
	var setl := Inputs.demo_settlements()
	d.setup(bel, seed, D.make_plan(seed, setl, int(setl[0]["id"])), true)
	return d


func _run() -> void:
	var session := ValleySession.new()
	for seed: int in [1, 2]:
		_seed(seed, session)
	print("SETTLEMENT START: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)


func _options() -> Array:
	var sch: Variant = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.schema_path()))
	for k: Variant in (sch as Dictionary).get("knobs", []):
		if String((k as Dictionary).get("key", "")) == "start.place":
			return (k as Dictionary).get("options", [])
	return []


func _at(vw: ValleyWorld, session: ValleySession, place: String) -> Vector3:
	session.game_session.config_overrides["start.place"] = place
	return vw.start_place()


func _seed(seed: int, session: ValleySession) -> void:
	print("-- seed %d" % seed)
	var d := _design(seed)
	var rp := RegionPager.new()
	rp.design = d
	var vw := ValleyWorld.new()
	vw.region = rp
	vw.session = session
	session.game_session.config_overrides = {}
	_ok(vw.start_place() == Vector3.INF, "seed %d: no start.place starts at Belorgard (the usual spawn)" % seed)
	_ok(_at(vw, session, "") == Vector3.INF and _at(vw, session, "hub") == Vector3.INF, "seed %d: \"\" and \"hub\" start at Belorgard" % seed)
	_ok(_at(vw, session, "hamlet_does_not_exist") == Vector3.INF, "seed %d: an unknown place falls back to Belorgard" % seed)
	for rec: Dictionary in d.settlement_recs:
		var hid := String(rec["hamlet_id"])
		if rec.has("of"):                       # a hamlet of a village's parish has no bed: no journey is offered it
			_ok(String(SettlementPlanner.start_record(d, "any").get("hamlet_id", "")) != hid, "seed %d: a journey does not begin in %s, which has no inn" % [seed, hid])
			continue
		var p := _at(vw, session, hid)
		var arr: Vector2 = rec["arrival"]
		var ground := d.sample_height(p.x, p.z)
		var road := d._query_road_info(p.x, p.z).x
		var dist := Vector2(p.x, p.z).distance_to(rec["pos"])
		_ok(p.is_finite() and Vector2(p.x, p.z) == arr and absf(p.y - (ground + 0.3)) < 0.01 and absf(ground - float(rec["ground_y"])) < 6.0,
			"seed %d: %s starts at (%.1f, %.1f, %.1f), on its ground (%.2f; the settlement's level %.2f), %.0f m from its centre" % [seed, hid, p.x, p.y, p.z, ground, float(rec["ground_y"]), dist])
		# On the road bed (the distance to the road's edge is negative inside it), at most 12 m beyond the settlement's
		# disc. The planner measures the arrival along the road, so on a winding road it can be inside the disc.
		_ok(road <= 0.0 and dist < float(rec["radius"]) + 12.0, "seed %d: %s's start is on its road (%.1f m inside the road's edge), %s its disc (radius %.0f m)" % [seed, hid, -road, "outside" if dist > float(rec["radius"]) else "inside", float(rec["radius"])])
		_ok(_at(vw, session, hid) == p, "seed %d: %s starts at the same spot every time" % [seed, hid])
		# A bed for the night (worldgen, the journey starts here): the place has an inn with a bed at its door, and the
		# id is one the start.place knob takes (data/config/schema.json options).
		var beds := SettlementServices.points_of(d).filter(func(pt: Dictionary) -> bool: return String(pt["kind"]) == "bed" and String(pt["settlement"]) == String(rec["id"]))
		var bed_d := INF if beds.is_empty() else Vector2((beds[0]["pos"] as Vector3).x, (beds[0]["pos"] as Vector3).z).distance_to(arr)
		_ok(not beds.is_empty() and bed_d < 120.0 and _options().has(hid), "seed %d: %s has an inn bed %.0f m from the arrival, and the knob takes \"%s\"" % [seed, hid, bed_d, hid])
	var a1 := _at(vw, session, "any")
	var a2 := _at(vw, session, "any")
	var any_rec := SettlementPlanner.start_record(d, "any")
	_ok(a1.is_finite() and a1 == a2 and Vector2(a1.x, a1.z) == (any_rec["arrival"] as Vector2), "seed %d: \"any\" starts at %s, (%.1f, %.1f), the same every time" % [seed, any_rec.get("hamlet_id", "?"), a1.x, a1.z])
	# Live: the setting on the running session decides the next answer.
	var first := String(d.settlement_recs[0]["hamlet_id"])
	var last := String(d.settlement_recs[d.settlement_recs.size() - 1]["hamlet_id"])
	var p1 := _at(vw, session, first)
	var p2 := _at(vw, session, last)
	var p3 := _at(vw, session, "hub")
	_ok(p1 != p2 and p3 == Vector3.INF, "seed %d: changing start.place live moves the start (%s -> %s -> Belorgard)" % [seed, first, last])
	vw.region = null
	_ok(vw.start_place() == Vector3.INF, "seed %d: region off, start.place is ignored (Belorgard)" % seed)
	vw.free()
	rp.free()
