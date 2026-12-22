extends SceneTree
## A country stays as it was laid (RegionLay): a journey built, saved, the world grown older, loaded and built again has the same
## plan, the same towns and the same house ids. Planted: the same without the record must differ, or the test proves nothing.
##   godot --headless --path game --script res://world/region/tests/test_region_lay.gd

const D := preload("res://world/region/region_design.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")

var fails := 0
var houses := 0
var design: RegionDesign = null
var was_laid := false
var use_other_planner := false


## A Chronicle that can grow older: every town larger, richer, its plan a hundred households on.
class Years extends RefCounted:
	var age := 0
	var base: Array = Inputs.demo_settlements()

	func get_settlements() -> Array:
		var out: Array = []
		for r: Dictionary in base:
			var q := r.duplicate()
			q["population"] = int(r.get("population", 100)) * (1 + age)
			q["prosperity"] = 0.35 + 0.3 * float(age)
			out.append(q)
		return out

	func get_site_plan_json(_id: int) -> String:
		var plan: Dictionary = (Lab.facts_of("town:hearthfolk")["plan"] as Dictionary).duplicate(true)
		plan["households"] = int(plan.get("households", 120)) + 100 * age
		plan["year"] = int(plan.get("year", 100)) + 30 * age
		return JSON.stringify(plan)


class Host extends RefCounted:
	var chronicle: Object
	var game_session: Object


class Subs extends RefCounted:
	var subs := {}
	var config_overrides := {}

	func register_subsystem(n: String, s: Object) -> void:
		subs[n] = s

	func get_subsystem(n: String) -> Object:
		return subs.get(n)


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _lay(h: Host, kept := true) -> String:
	var focus := int(h.chronicle.call(&"get_settlements")[0]["id"])
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var plan: Dictionary = D.plan_for(h, focus, 1, {}) if kept else D.make_plan(1, h.chronicle.call(&"get_settlements"), focus, {})
	var d := RegionDesign.new()
	var inp := SettlementPlanner.journey_inputs(h, plan, RegionLay.key_of(1, focus) if kept else "")
	d.settlement_facts = inp["facts"]
	was_laid = not (inp.get("laid", {}) as Dictionary).is_empty()
	d.laid = inp.get("laid", {})
	if use_other_planner:                                # a later version: it would lay every town from other numbers
		d.settlement_facts = {}
	d.keep_laid = inp.get("keep_laid", Callable())
	var t0 := Time.get_ticks_msec()
	d.setup(bel, 1, plan, true)
	print("       %s in %d ms" % ["put back" if was_laid else "laid", Time.get_ticks_msec() - t0])
	design = d
	var said: Array = []
	for rec: Dictionary in d.settlement_recs:
		said.append([rec["id"], rec["pos"], rec.get("tier", ""), (rec["buildings"] as Array).map(func(b: Dictionary) -> Array: return [b["id"], b["model"], b["pos"], b["dir"]])])
	houses = 0
	for x0: Array in said:
		houses += (x0[3] as Array).size()
	print("       %s" % str(said.map(func(x: Array) -> String: return "%s %s %d houses" % [x[0], x[2], (x[3] as Array).size()])))
	return var_to_str(said).md5_text()


## Everything that was laid, as one number.
func _ground(d: RegionDesign) -> String:
	return var_to_str([d.sites, d.site_pads, d.settlement_recs, d.entrances]).md5_text() + str(d.sample_height(60.0, -650.0)) + str(d.town_roads.size())


func _run() -> void:
	var h := Host.new()
	h.chronicle = Years.new()
	h.game_session = Subs.new()
	var first := _lay(h)
	var first_houses := houses
	var ground_first := _ground(design)
	_ok(_lay(h) == first, "built twice on one day, the same country")
	_ok(_lay(h, false) == first, "on the first day the record changes nothing")
	_ok(first_houses > 100, "the towns the Chronicle planned are there (%d houses)" % first_houses)
	var kept: Dictionary = JSON.parse_string(JSON.stringify((h.game_session.call(&"get_subsystem", RegionLay.SUB_NAME) as RegionLay).save_shared_dict()))
	print("       the record: %d bytes" % JSON.stringify(kept).length())
	var h2 := Host.new()
	h2.chronicle = Years.new()
	(h2.chronicle as Years).age = 1                       # the world went on
	h2.game_session = Subs.new()
	_ok(bool(RegionLay.register(h2).load_shared_dict(kept)["ok"]), "the record loads")
	_ok(_lay(h2) == first, "loaded thirty years on, the same streets and the same house ids")
	_ok(was_laid, "and it was put back, not planned again")
	_ok(_ground(design) == ground_first, "to the last pad, wall and thing in a yard")
	_ok(design.sites.any(func(st: Dictionary) -> bool: return String(st["kind"]).begins_with("poi_")), "with the places of interest among it")
	var held: Dictionary = (kept["records"] as Dictionary).values()[0]
	print("       kept: rows and facts %d KB, plan %d KB, ground %d KB" % [(String(held["rows"]).length() + String(held["facts"]).length()) / 1024, String(held["plan"]).length() / 1024, String(held["laid"]).length() / 1024])
	var old := Host.new()                                # a save of the first form: rows and facts, no plan and no ground
	old.chronicle = h2.chronicle
	old.game_session = Subs.new()
	var form1 := {"schema_version": 1, "records": {}}
	for k1: String in kept["records"]:
		form1["records"][k1] = {"rows": kept["records"][k1]["rows"], "facts": kept["records"][k1]["facts"]}
	_ok(bool(RegionLay.register(old).load_shared_dict(form1)["ok"]), "a save of the first form loads")
	_ok(_lay(old) == first and not was_laid, "and is laid once more, the same streets")
	_ok(_lay(old) == first and was_laid, "and is kept from then on")
	use_other_planner = true
	_ok(_lay(h2) == first and _ground(design) == ground_first, "a later planner leaves an opened country alone")
	var bare := h2.game_session.call(&"get_subsystem", RegionLay.SUB_NAME) as RegionLay
	for k: String in bare.records:
		bare.records[k]["laid"] = ""
	_ok(_lay(h2) != first, "without the laid ground it would lay another (so the check can fail)")
	use_other_planner = false
	_ok(_lay(h2, false) != first, "without the record it would be another country (so the check can fail)")
	_ok(bool(RegionLay.new().load_shared_dict({})["ok"]) and not bool(RegionLay.new().load_shared_dict({"schema_version": 9})["ok"]), "a save from before the record loads; a stranger's does not")
	_marks()
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


## A house marked burnt (SettlementPlanner.apply_marks) is grown burnt, alone, with nobody in it; the mark gone, it is as it was laid.
func _marks() -> void:
	var rec: Dictionary = design.settlement_recs[0]
	for rr: Dictionary in design.settlement_recs:
		SettlementPlanner.assign_variants(design, rr)
	var home: Dictionary = (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["role"]) == "home")[3]
	var id := String(home["id"])
	var part: Dictionary = {}
	for st: Dictionary in design.sites:
		for p: Dictionary in st["parts"]:
			if String(p["id"]) == id:
				part = p
	var before := var_to_str([part, home["role"]])
	var key := RegionSites.part_key(part)
	var burnt := SettlementPlanner.apply_marks(design, rec, func(_s: int, h: String) -> String: return "burnt" if h == id else "")
	_ok(burnt == [id] and String(home["role"]) == "ruin" and String(home["was"]) == "home" and not part.has("variant") and RegionSites.part_key(part) != key, "a burnt house is a ruin of its own (%s)" % id)
	_ok(SettlementPlanner.apply_marks(design, rec, func(_s: int, h: String) -> String: return "burnt" if h == id else "").is_empty(), "told twice, nothing changes")
	_ok(SettlementPlanner.homes_of(design, int(rec["settlement_id"])).has(id), "a burnt home is still on the list of homes")
	# ... and a country laid with the mark standing has it from the first
	var again := RegionDesign.new()
	again.settlement_facts = design.settlement_facts
	again.variant_of = func(_s: int, h: String) -> StringName: return &"burnt" if h == id else &""
	again.setup(design.bel, 1, design.plan, true)
	_ok((again.settlement_recs[0]["buildings"] as Array).any(func(b: Dictionary) -> bool: return String(b["id"]) == id and String(b["role"]) == "ruin"), "a country laid after the fire has its ruin")
	var singed := SettlementPlanner.apply_marks(design, rec, func(_s: int, h: String) -> String: return "scorched" if h == id else "")
	_ok(singed == [id] and String(home["role"]) == "home" and not home.has("was"), "a scorched house is lived in")
	SettlementPlanner.apply_marks(design, rec, func(_s: int, _h: String) -> String: return "")
	_ok(var_to_str([part, home["role"]]).md5_text() == before.md5_text() or _same(str_to_var(before), [part, home["role"]]), "the mark gone, it is as it was laid")


func _same(a: Array, b: Array) -> bool:
	var pa: Dictionary = a[0]
	var pb: Dictionary = b[0]
	if a[1] != b[1] or pa.size() != pb.size():
		return false
	for k: Variant in pa:
		if not pb.has(k) or var_to_str(pa[k]) != var_to_str(pb[k]):
			return false
	return true
