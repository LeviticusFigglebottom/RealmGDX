extends SceneTree
const D := preload("res://world/region/region_design.gd")
const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]
const K := ["bank", "money_changer", "pawnbroker", "guildhall", "market_hall", "general_shop", "goldsmith"]
func _initialize() -> void:
	var by := {}
	var n := {}
	for s in range(1, 11):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var plan := D.make_plan(s, [], 0, {})
		var facts := {}
		var k := 0
		for h: Dictionary in plan.get("hamlets", []):
			if String(h.get("node", "")) == "hub" or String(h.get("id", "")) == "hub":
				continue
			h["tier"] = 1 + (s + k) % 3
			facts[int(h.get("settlement_id", 0))] = {"culture": PEOPLES[(s * 3 + k) % PEOPLES.size()]}
			k += 1
		var d := D.new()
		d.settlement_facts = facts
		d.setup(bel, s, plan, true)
		for rec: Dictionary in d.settlement_recs:
			var town := TownSizes.from_record(rec)
			town["own_people"] = true
			town["people"] = TownSizes.people_of(SettlementPeople.cast(rec, s))
			var t := String(town["tier"])
			n[t] = int(n.get(t, 0)) + 1
			var has := {}
			for b: Dictionary in TownModel.plan_town(s, town):
				has[String(b["kind"])] = true
			var row := []
			for x: String in K:
				if has.has(x):
					by[t + ":" + x] = int(by.get(t + ":" + x, 0)) + 1
					row.append(x)
			print("T %d %s %s %s w%d trades %s: %s" % [s, rec["name"], t, rec["culture"], int(town["wealth"]), str(town["trades"]), ", ".join(PackedStringArray(row))])
	print("N ", n)
	for x: String in by: print("C ", x, " ", by[x], " of ", n[x.get_slice(":", 0)])
	quit()
