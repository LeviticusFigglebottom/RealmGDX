extends SceneTree
## A country of each of the ten peoples, a poor one and a rich one, hamlet to capital: whoever the Chronicle sends, the planner lays him
## a country. (1 January: the steppe's khan builds no wall round his tents; the planner asked for its first corner, and the whole country
## had no settlement.)
##   EP1 no script error while it is laid and peopled
##   EP2 every place of the plan is laid, of that people, and the greatest of them is a capital
##   EP3 everybody lives in a house that stands, and each place has people
##   EP4 SettlementAudit finds no fault
##   EP5 a seat without a wall has a line round its ground all the same, and EP6 keeps that ground
##   godot --headless --path game --script res://world/settlement/tests/test_every_people.gd [-- only=steppe_riders,wellfolk]

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
const Log := preload("res://ai/tests/ai_test_log.gd")
var fails := 0


func _ok(id: String, c: bool, what: String, more := "") -> void:
	print("%s %s %s%s" % ["PASS" if c else "FAIL", id, what, "" if c or more == "" else "  [%s]" % more])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var log := Log.new()
	OS.add_logger(log)
	var peoples: Array = []
	for row: Dictionary in (DataRoot.load_json("cultures/_index.json") as Dictionary)["cultures"]:
		if String(row["kind"]) == "people":
			peoples.append(String(row["id"]))
	_ok("EP0", peoples.size() >= 10, "%d peoples: %s" % [peoples.size(), peoples])
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			peoples = Array(a.trim_prefix("only=").split(","))
	var s := JourneyCountry.begin(1, "old_empire", RegionSwitch.TOWNED)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s.home_land_seed, &"temperate_meadow", false, s.home_land_rev)
	for people: String in peoples:
		for rich: bool in [false, true]:
			var had := log.error_count()
			var d := _lay(s, bel, people, rich)
			var what := "%s, %s" % [people, "rich" if rich else "poor"]
			var tiers := {}
			var wrong: Array = []
			var out_of_doors: Array = []
			var empty: Array = []
			var faulty: Array = []
			var souls := 0
			for rec: Dictionary in d.settlement_recs:
				tiers[String(rec["tier"])] = int(tiers.get(String(rec["tier"]), 0)) + 1
				if String(rec["culture"]) != people:
					wrong.append(rec["name"])
				var stands := {}
				for b: Dictionary in rec["buildings"]:
					stands[String(b["id"])] = true
				var folk: Array = SettlementPeople.cast(rec, d.seed_val)["residents"]
				souls += folk.size()
				if folk.is_empty():
					empty.append(rec["name"])
				for r: Dictionary in folk:
					if not stands.has(String(r["home"])):
						out_of_doors.append("%s of %s" % [r["name"], rec["name"]])
				for f: Variant in SettlementAudit.faults(d, rec):
					faulty.append("%s: %s" % [rec["name"], f])
			var due := d.hamlets.filter(func(h: Dictionary) -> bool: return not bool(h.get("hub", false))).size()
			_ok("EP1", log.error_count() == had, "%s: no script error" % what, "; ".join(log.errors.slice(had, had + 3)))
			_ok("EP2", d.settlement_recs.size() == due and due > 5 and wrong.is_empty() and tiers.has("metropolis") and tiers.has("hamlet"), "%s: %d places laid of %d, %s" % [what, d.settlement_recs.size(), due, tiers], str(wrong))
			_ok("EP3", souls > 0 and out_of_doors.is_empty() and empty.is_empty(), "%s: %d people, each in a house that stands" % [what, souls], "%s %s" % [out_of_doors.slice(0, 5), empty])
			_ok("EP4", faulty.is_empty(), "%s: nothing at fault" % what, str(faulty.slice(0, 6)))
	var no_wall := {"rule": {"ring": []}, "pos": Vector2.ZERO, "rot": 0, "rect": Rect2(-16, -17, 32, 34)}
	_ok("EP5", TownQuarters.rim_of(no_wall).size() >= 4, "a seat without a wall has a line round its ground")
	var rules := SettlementPlanner.rules()
	var tents := {"ring": [], "items": [], "half": [30.0, 30.0]}
	SeatPlan.drawn_in(rules, tents)
	var walled := {"ring": [[-20, 20], [20, 20], [20, -20], [-20, -20]], "items": [], "half": [30.0, 30.0]}
	SeatPlan.drawn_in(rules, walled)
	_ok("EP6", tents["half"] == [30.0, 30.0] and float(walled["half"][0]) < 30.0, "and keeps its ground, where one with a wall is drawn in to its houses", "%s, %s" % [tents["half"], walled["half"]])
	OS.remove_logger(log)
	print("test_every_people: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(mini(fails, 1))


## The country of journey 1 as it would be if this people alone lived in it; its greatest place a realm's capital.
func _lay(s: ValleySession, bel: ValleyLandscapeBuilder, people: String, rich: bool) -> RegionDesign:
	var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
	var given: Dictionary = SettlementPlanner.journey_inputs(s, plan)
	var facts: Dictionary = (given["facts"] as Dictionary).duplicate(true)
	var top: Dictionary = {}
	for h: Dictionary in plan["hamlets"]:
		if not bool(h.get("hub", false)) and not h.has("of") and (top.is_empty() or int(h.get("tier", 0)) > int(top["tier"])):
			top = h
	top["tier"] = SettlementTown.TIER_BY_INDEX.find("metropolis")
	for h2: Dictionary in plan["hamlets"]:
		var id := int(h2.get("settlement_id", 0))
		facts[id] = (facts.get(id, {}) as Dictionary).merged({"culture": people, "prosperity": 1.0 if rich else 0.0, "seat": h2 == top}, true)
	var d := RegionDesign.new()
	d.country_rev = s.country_rev
	d.settlement_facts = facts
	d.settlement_knobs = given.get("knobs", {})
	d.setup(bel, s.world_seed, plan, true)
	return d
