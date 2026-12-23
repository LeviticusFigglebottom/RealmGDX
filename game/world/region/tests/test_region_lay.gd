extends SceneTree
## A country stays as it was laid (RegionLay): a journey built, saved, the world grown older, loaded and built again has the same
## plan, the same towns and the same house ids. Planted: the same without the record must differ, or the test proves nothing.
##   godot --headless --path game --script res://world/region/tests/test_region_lay.gd

const D := preload("res://world/region/region_design.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const Lab := preload("res://world/settlement/tools/town_lab.gd")

var fails := 0
var houses := 0
var design: RegionDesign = null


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
	d.settlement_facts = SettlementPlanner.journey_inputs(h, plan, RegionLay.key_of(1, focus) if kept else "")["facts"]
	d.setup(bel, 1, plan, true)
	design = d
	var said: Array = []
	for rec: Dictionary in d.settlement_recs:
		said.append([rec["id"], rec["pos"], rec.get("tier", ""), (rec["buildings"] as Array).map(func(b: Dictionary) -> Array: return [b["id"], b["model"], b["pos"], b["dir"]])])
	houses = 0
	for x0: Array in said:
		houses += (x0[3] as Array).size()
	print("       %s" % str(said.map(func(x: Array) -> String: return "%s %s %d houses" % [x[0], x[2], (x[3] as Array).size()])))
	return var_to_str(said).md5_text()


func _run() -> void:
	var h := Host.new()
	h.chronicle = Years.new()
	h.game_session = Subs.new()
	var first := _lay(h)
	var first_houses := houses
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
	_ok(_lay(h2, false) != first, "without the record it would be another country (so the check can fail)")
	_ok(bool(RegionLay.new().load_shared_dict({})["ok"]) and not bool(RegionLay.new().load_shared_dict({"schema_version": 9})["ok"]), "a save from before the record loads; a stranger's does not")
	var key := String((kept["records"] as Dictionary).keys()[0])
	_ok(int(kept["records"][key].get("land", 0)) == RegionPlan.PLANNER_REV, "the record names the land it was laid by")
	var older: Dictionary = kept.duplicate(true)
	(older["records"][key] as Dictionary).erase("land")
	var h3 := Host.new()
	h3.chronicle = Years.new()
	h3.game_session = Subs.new()
	RegionLay.register(h3).load_shared_dict(older)
	var focus3 := int(h3.chronicle.call(&"get_settlements")[0]["id"])
	var p3: Dictionary = D.plan_for(h3, focus3, 1, {})
	_ok(int(p3["planner_rev"]) == 3 and not p3.has("great_water") and String(p3["digest"]) == String(D.make_plan(1, h3.chronicle.call(&"get_settlements"), focus3, {}, 3)["digest"]), "a journey begun before the great waters keeps its valley")
	_ok((D.plan_for(h, focus3, 1, {}) as Dictionary).has("great_water"), "and a new one has one (so the check can fail)")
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
