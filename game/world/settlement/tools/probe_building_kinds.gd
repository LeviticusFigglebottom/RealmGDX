extends SceneTree
## Cloud CT (the owner, 25 December: "are there enough kinds of building in every size of settlement?"), a probe, no test: what the
## planner lays today. For each people and each size one place on one seed (no Chronicle: the sizes' own lists), its buildings by type
## and role, and which house each business has; and for every type of the registry and of the towns' rules whether a builder raises it.
## docs/cloud/ct/BUILDINGS.md is made of it.
##   godot --headless --path game --script res://world/settlement/tools/probe_building_kinds.gd -- [seed=1] [bodies=1] [people=a,b]

const D := preload("res://world/region/region_design.gd")
const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var opt := {"seed": "1", "bodies": "0", "people": ",".join(PackedStringArray(PEOPLES))}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	if String(opt.bodies) == "1":
		_bodies()
		quit(0)
		return
	var s := int(opt.seed)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(s)
	for pe: String in String(opt.people).split(","):
		for tiers: Array in ([[0, 1, 2], [3, 1, 2]] if String(opt.get("city", "1")) == "1" else [[0, 1, 2]]):      # a hamlet, a village, a town; a city
			var plan := D.make_plan(s, [], 0, {})
			var facts := {}
			var k := 0
			for h: Dictionary in plan.get("hamlets", []):
				if String(h.get("node", "")) == "hub" or String(h.get("id", "")) == "hub":
					continue
				h["tier"] = int(tiers[k]) if k < 3 else 0
				facts[int(h.get("settlement_id", 0))] = {"culture": pe}
				k += 1
			var d := RegionDesign.new()
			d.settlement_facts = facts
			d.setup(bel, s, plan, true)
			for rec: Dictionary in d.settlement_recs:
				var tier := String(rec.get("tier", "hamlet"))
				if tiers[0] == 3 and tier != "city":
					continue
				var by := {}
				var at := {}
				for b: Dictionary in rec["buildings"]:
					var key := "%s/%s" % [b["role"], b["type"]]
					by[key] = int(by.get(key, 0)) + 1
					at[String(b["id"])] = key
				var houses := {}
				var dark := at.duplicate()                 # works nobody keeps
				for z: Dictionary in TownModel.plan_town(s, TownSizes.as_met(rec, SettlementPeople.cast(rec, s))):
					houses[z["kind"]] = at.get(String(z["building_id"]), "?")
					dark.erase(String(z["building_id"]))
				var unkept: Array = dark.values().filter(func(q: String) -> bool: return not q.begins_with("home/"))
				print("LAID ", JSON.stringify({"people": pe, "tier": tier, "trade": rec["trade"], "wealth": rec["wealth"], "n": (rec["buildings"] as Array).size(), "types": by, "houses": houses, "unkept": unkept}))
	quit(0)


func _bodies() -> void:
	var out := {}
	var idx: Dictionary = DataRoot.load_json("structures/_index.json")
	var types: Array = (idx["registry"] as Array).map(func(x: Dictionary) -> String: return x["id"])
	types.append_array((SettlementPlanner.rules()["bodies"] as Dictionary).keys())
	for t: String in types:
		out[t] = SettlementPlanner.plan_footprint(t)
	print("BODIES ", JSON.stringify(out))
