extends SceneTree
## What no town is without (town_life.json duties, settlement_rules.json tiers.duties): in the country's villages and towns of every
## people each duty is planned as a building or kept in a home, one can walk to its door, and its card opens on it with something to do.
##   godot --headless --path game --script res://world/settlement/tests/test_town_duties.gd [-- seeds=4 plant=healer | plant=unbuilt]
## And a journey of the first country (RegionSwitch.first) keeps the towns it was begun with: nothing raised for a duty, no house emptied.
## Plants: healer = the healers of the first town are struck out; unbuilt = the planner's own list of duties is empty.

const D := preload("res://world/region/region_design.gd")
const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]
## What each people must have built and not merely kept in a home: [duty's kinds, building types].
const BUILT := {"smith": ["smithy", "smithy_house", "bellows_house"], "watch": ["watchtower", "watch_house", "beacon", "lockup"], "stable": ["barn", "posting_house", "caravanserai", "stabbur"]}

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## The same three places planned for a journey of the first country and for one begun today.
func _first() -> void:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var got := {}
	for rev: int in [RegionSwitch.NEAR, RegionSwitch.NEW_JOURNEYS]:
		var plan := D.make_plan(1, [], 0, {}, "?", RegionSwitch.NEW_JOURNEYS)      # one plan for both: only the towns' rules differ
		var facts := {}
		for h: Dictionary in plan.get("hamlets", []):
			h["tier"] = 1
			facts[int(h.get("settlement_id", 0))] = {"culture": "hearthfolk"}
		var d := RegionDesign.new()
		d.country_rev = rev
		d.settlement_facts = facts
		d.setup(bel, 1, plan, true)
		var row := {"places": 0, "stables": 0, "vacant": 0, "watch": 0}
		for rec: Dictionary in d.settlement_recs:
			if String(rec.get("tier", "")) != "village":
				continue
			row["places"] += 1
			row["vacant"] += SettlementPeople.vacant_homes(rec).size()
			for b: Dictionary in rec["buildings"]:
				row["stables"] += int(String(b["type"]) in (BUILT["stable"] as Array))
				row["watch"] += int(String(b["type"]) in (BUILT["watch"] as Array))
			TownModel.plan_town(1, TownSizes.from_record(rec))
		got[rev] = row
	var a: Dictionary = got[RegionSwitch.NEAR]
	var b2: Dictionary = got[RegionSwitch.NEW_JOURNEYS]
	_ok(int(a["places"]) > 0 and int(a["vacant"]) == 0 and int(a["stables"]) < int(b2["stables"]) and int(a["watch"]) < int(b2["watch"])
		and int(b2["vacant"]) > 0, "a journey of the first country keeps its towns %s; one begun today has the duties %s" % [str(a), str(b2)])


func _run() -> void:
	var seeds := 1
	var plant := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
		elif a.begins_with("plant="):
			plant = a.trim_prefix("plant=")
	if plant == "unbuilt":
		for t: String in ["village", "town"]:
			((SettlementPlanner.rules()["tiers"] as Dictionary)[t] as Dictionary)["duties"] = []
	var duties: Dictionary = TownCatalog.top()["duties"]
	var towns := 0
	var lacks: Array[String] = []
	var unbuilt: Array[String] = []
	var far: Array[String] = []
	var idle: Array[String] = []
	var at_home := {}
	var how_many := {}
	var dark := 0
	var quartered := false                 # a country whose villages are laid in quarters
	for s in range(1, seeds + 1):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		for pi in PEOPLES.size():
			var tiers := [1, 2] if (s + pi) % 2 == 0 else [2, 1]      # SettlementTown.TIER_BY_INDEX: village, town
			preload("res://world/region/region_planner.gd").tool_villages = [tiers.find(1)]
			var plan := D.make_plan(s, [], 0, {})
			var facts := {}
			var k := 0
			for h: Dictionary in plan.get("hamlets", []):
				if String(h.get("node", "")) == "hub" or String(h.get("id", "")) == "hub":
					continue
				h["tier"] = int(tiers[k % 2]) if k < 2 else 0
				facts[int(h.get("settlement_id", 0))] = {"culture": PEOPLES[pi]}
				k += 1
			var d := RegionDesign.new()
			d.settlement_facts = facts
			d.setup(bel, s, plan, true)
			for rec: Dictionary in d.settlement_recs:
				var tier := String(rec.get("tier", ""))
				if tier != "village" and tier != "town":
					continue
				towns += 1
				quartered = quartered or bool(TownSizes.from_record(rec)["quarters"])
				var name := "%s %s of seed %d" % [PEOPLES[pi], tier, s]
				var town := TownSizes.from_record(rec)
				var biz := TownModel.plan_town(s, town)
				if plant == "" and towns < 11 and tier == "village":      # planted, always: without the rule some village's barn stands dark
					TownModel.planted_dark = true
					dark += int(not TownModel.plan_town(s, town).any(func(b0: Dictionary) -> bool: return String(b0["kind"]) == "stable"))
					TownModel.planted_dark = false
				if plant == "healer" and towns == 1:
					biz = biz.filter(func(b: Dictionary) -> bool: return not String(b["kind"]) in ["apothecary", "hospital"])
				how_many[tier] = (how_many.get(tier, []) as Array) + [biz.size()]
				var types: Array = (rec["buildings"] as Array).map(func(b: Dictionary) -> String: return String(b["type"]))
				for row: Array in duties[tier]:
					var got: Dictionary = {}
					for b: Dictionary in biz:
						if String(b["kind"]) in row:
							got = b
							break
					if got.is_empty():
						lacks.append("%s: %s" % [name, row[0]])
						continue
					var home := {}
					for hb: Dictionary in rec["buildings"]:
						if String(hb["id"]) == String(got["building_id"]):
							home = hb
					if home.is_empty() or (got["pos"] as Vector3).length() < 1.0:
						far.append("%s: %s has no door" % [name, row[0]])
						continue
					if String(home.get("role", "")) == "home":
						at_home[row[0]] = int(at_home.get(row[0], 0)) + 1
					var at := got["pos"] as Vector3
					var street := INF
					for st: Dictionary in rec["streets"]:
						street = minf(street, SettlementPlanner.poly_dist(Vector2(at.x, at.z), st["points"]))
					if street > 14.0:
						far.append("%s: %s %.0f m from any street" % [name, row[0], street])
					# something to do there, at the middle of its own day
					var hrs := TownModel.hours_of(got)
					var noon := -1.0
					for q in 48:
						if TownModel.is_open(got, float(q) * 0.5):
							noon = float(q) * 0.5
							if noon >= 10.0:
								break
					if noon < 0.0 or (TownModel.acts_for(got, {"hour": noon, "open": true}).is_empty() and TownModel.rows_of(got).is_empty()):
						idle.append("%s: %s (%s)" % [name, row[0], hrs])
				for w: String in BUILT:
					if not types.any(func(t: String) -> bool: return t in (BUILT[w] as Array)):
						unbuilt.append("%s: no %s" % [name, w])
	_ok(towns >= seeds * 20 * 9 / 10, "%d villages and towns of %d peoples" % [towns, PEOPLES.size()])
	_ok(lacks.is_empty(), "each has all its duties; lacking %d: %s" % [lacks.size(), lacks.slice(0, 12)])
	if plant == "" and quartered:
		_ok(dark > 0, "planted: a barn nobody keeps is caught (%d villages)" % dark)
	_ok(unbuilt.is_empty(), "a smithy, a watch and a stable are built in each; not in %d: %s" % [unbuilt.size(), unbuilt.slice(0, 12)])
	_ok(far.is_empty(), "each door is by a street; not %d: %s" % [far.size(), far.slice(0, 12)])
	_ok(idle.is_empty(), "each is open some hour and has something to do or to sell; not %d: %s" % [idle.size(), idle.slice(0, 12)])
	_first()
	print("kept in a home: ", at_home, "; businesses a place: ", how_many)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
