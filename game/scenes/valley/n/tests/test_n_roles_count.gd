extends SceneTree
## Lane N by role (docs/cloud/n/reach/roles.md): which of a town's duties each generated town meets, counted over at least
## forty towns of ten peoples as the planner lays them (no world is booted), by the one lookup (TownDuties).
##   RC1  forty towns or more, of every size from a hamlet to a town
##   RC2  each has a healer, a meal, a bed, a table, a barrel and a buyer; those that lack one are named
##   RC3  what a house is asked for it can give: food on its shelf, a bed of its own or a row for one, a purse that buys
##        grain or meat, and somebody of the town who wants something
##   RC4  every order kind has its words, a good the land gives and houses that exist; an order of a town survives the save
##   RC5  planted: one healer and one table in the world, as before: every town is named
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_roles_count.gd [-- seeds=14]
## N_ROLES_PLANT=home_only shows RC2 red.

const D := preload("res://world/region/region_design.gd")
const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]
const DUTIES := ["healer", "meal", "bed", "table", "barrel", "buyer"]

var _passed := 0
var _failed := 0


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", gate, label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	_run()
	print("N_ROLES_COUNT_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## [{name, tier, houses}] of `seeds` worlds, their places hamlets, villages and towns by turns.
func _towns(seeds: int) -> Array:
	var out: Array = []
	for s in range(1, seeds + 1):
		var bel := ValleyLandscapeBuilder.new()
		bel.prepare(s)
		var plan := D.make_plan(s, [], 0, {})
		var facts := {}
		var k := 0
		for h: Dictionary in plan.get("hamlets", []):
			if String(h.get("node", "")) == "hub" or String(h.get("id", "")) == "hub":
				continue
			h["tier"] = (s + k) % 3      # a hamlet, a village, a town (the planner's own steps)
			facts[int(h.get("settlement_id", 0))] = {"culture": PEOPLES[(s * 3 + k) % PEOPLES.size()]}
			k += 1
		var d := D.new()
		d.settlement_facts = facts
		d.setup(bel, s, plan, true)
		for rec: Dictionary in d.settlement_recs:
			var town := TownSizes.from_record(rec)
			town["own_people"] = true
			town["people"] = TownSizes.people_of(SettlementPeople.cast(rec, s))
			out.append({"name": "%s (%s, %s, world %d)" % [rec["name"], rec.get("tier", ""), rec["culture"], s], "tier": String(rec.get("tier", "")),
				"houses": TownModel.plan_town(s, town),
				"wells": (rec["centre_pieces"] as Array).filter(func(p: Dictionary) -> bool: return String(p["type"]).ends_with("_well")).size()})
	return out


## {duty: [the towns without a house for it]}
func _lacking(towns: Array) -> Dictionary:
	var out := {}
	for duty: String in DUTIES:
		out[duty] = towns.filter(func(t: Dictionary) -> bool: return TownDuties.house_in(t["houses"], duty).is_empty()).map(func(t2: Dictionary) -> String: return String(t2["name"]))
	return out


static func _sells(b: Dictionary, use: String) -> bool:
	return TownModel.rows_of(b, []).any(func(r: Dictionary) -> bool: return (r.get("use", {}) as Dictionary).has(use))


func _run() -> void:
	print("test_n_roles_count: what each town of the country can do for a stranger")
	var seeds := 14
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = int(a.trim_prefix("seeds="))
	ValleyTownHouse.planted_home_only = OS.get_environment("N_ROLES_PLANT") == "home_only"
	var towns := _towns(seeds)
	var tiers := {}
	for t: Dictionary in towns:
		tiers[t["tier"]] = int(tiers.get(t["tier"], 0)) + 1
	_ok("RC1", "%d generated towns" % towns.size(), towns.size() >= 40 and tiers.size() >= 3, str(tiers))
	var lack := _lacking(towns)
	for duty: String in DUTIES:
		var by := {}
		for t: Dictionary in towns:
			var h := TownDuties.house_in(t["houses"], duty)
			by[h.get("kind", "NOBODY")] = int(by.get(h.get("kind", "NOBODY"), 0)) + 1
		print("    %s: %s" % [duty, str(by)])
	var makeshift := towns.filter(func(t: Dictionary) -> bool: return not String(TownDuties.house_in(t["houses"], "healer").get("kind", "")) in ["hospital", "apothecary", "alchemist", "temple"])
	print("    no healer of its own, a neighbour of another trade does it: %d of %d: %s" % [makeshift.size(), towns.size(), ", ".join(PackedStringArray(makeshift.map(func(t2: Dictionary) -> String: return String(t2["name"]))))])
	var dry := towns.filter(func(t: Dictionary) -> bool: return int(t["wells"]) == 0).map(func(t2: Dictionary) -> String: return String(t2["name"]))
	print("    no well on the square: %d of %d: %s" % [dry.size(), towns.size(), ", ".join(PackedStringArray(dry))])
	for duty2: String in DUTIES:
		_ok("RC2", "every town has its %s" % duty2, (lack[duty2] as Array).is_empty(), "%d lack one: %s" % [(lack[duty2] as Array).size(), ", ".join(PackedStringArray((lack[duty2] as Array).slice(0, 12)))])
	var bad: Array = []
	var bed := TownDuties.row_of("bed")
	for t: Dictionary in towns:
		var hs: Array = t["houses"]
		var m := TownDuties.house_in(hs, "meal")
		if not m.is_empty() and not _sells(m, "eat"):
			bad.append("%s: %s feeds nobody" % [t["name"], m["kind"]])
		var b := TownDuties.house_in(hs, "bed")
		if not b.is_empty() and (String(b["kind"]) in (bed["own"] as Array)) != _sells(b, "sleep"):
			bad.append("%s: %s and its beds" % [t["name"], b["kind"]])
		var buyer := TownDuties.house_in(hs, "buyer")
		if not buyer.is_empty():
			var buys: Array = TownCatalog.kind(String(buyer["kind"])).get("buys", [])
			if not ("grain" in buys):
				bad.append("%s: %s buys no grain" % [t["name"], buyer["kind"]])
			if hs.size() > 1 and ValleyTownHouse.askers_in(hs, buyer).is_empty():
				bad.append("%s: nobody wants anything, of %s" % [t["name"], str(hs.map(func(x: Dictionary) -> String: return String(x["kind"])))])
	_ok("RC3", "what a house is asked for, it can give", bad.is_empty(), "%d: %s" % [bad.size(), str(bad.slice(0, 8))])
	_orders()
	var was := ValleyTownHouse.planted_home_only
	ValleyTownHouse.planted_home_only = true
	var old := _lacking(towns)
	ValleyTownHouse.planted_home_only = was
	_ok("RC5", "planted: with one healer and one table in the world every town is named", (old["healer"] as Array).size() == towns.size() and (old["table"] as Array).size() == towns.size() and (old["meal"] as Array).size() == (lack["meal"] as Array).size())


func _orders() -> void:
	var faults: Array = []
	var ids := {}
	for k: Dictionary in ValleyOrders.cfg()["town_kinds"]:
		ids[String(k["id"])] = true
		if String(k["ask"]) == "" or String(k["after"]) == "" or not (StringName(String(k["good"])) in ValleyLand.LAND_GOODS):
			faults.append(k["id"])
		for of: Variant in k["of"]:
			if TownCatalog.kind(String(of)).is_empty():
				faults.append("%s of %s" % [k["id"], of])
	_ok("RC4", "every wish has its words, a good the land gives and houses that exist", faults.is_empty() and ids.size() == (ValleyOrders.cfg()["town_kinds"] as Array).size(), str(faults))
	var rec := {"order_next": -1}
	var asked := ValleyOrders.ask_in_town(rec, 100, 77, {"t_wall": "Old Bram"}, func(_g: String) -> int: return 0, func(_s: int, lo: int, _h: int) -> int: return lo, func(_g: String) -> int: return 30)
	var sv := {}
	ValleyOrders.put(sv, rec)
	var back := {}
	ValleyOrders.take(back, JSON.parse_string(JSON.stringify(sv)) as Dictionary)
	_ok("RC4", "a wish of a town keeps its town and its asker through the save", asked == "asked" and ValleyOrders.validate(sv) == "" and int((back["order"] as Dictionary)["sid"]) == 77 and String((back["order"] as Dictionary)["who"]) == "Old Bram", str(back))
	(rec["order"] as Dictionary)["taken"] = 1
	_ok("RC4", "one promise at a time, wherever he is", ValleyOrders.ask_in_town(rec, 101, 78, {"t_wall": "Another"}, func(_g: String) -> int: return 0, func(_s: int, lo: int, _h: int) -> int: return lo, func(_g: String) -> int: return 30) == "" and int((rec["order"] as Dictionary)["sid"]) == 77)
	ValleyOrders.fulfil(rec, 101)
	_ok("RC4", "the next wish waits its gap, in any town", ValleyOrders.ask_in_town(rec, 102, 78, {"t_oven": "Another"}, func(_g: String) -> int: return 0, func(_s: int, lo: int, _h: int) -> int: return lo, func(_g: String) -> int: return 30) == "" and int((rec["thanks"] as Dictionary)["sid"]) == 77)
	(sv["order"] as Dictionary)["sid"] = 1.5
	_ok("RC4", "planted: half a town in a saved order is refused", ValleyOrders.validate(sv) != "")
