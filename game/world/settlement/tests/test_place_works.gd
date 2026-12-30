extends SceneTree
## The owner, 25 December: "are there enough kinds of building in every size of settlement?" (cloud CT, docs/cloud/ct/BUILDINGS.md). A village
## and a town of each people, and a city of three, planned as a country with grounded places plans them (no Chronicle):
##   PW1  no two peoples have the same list of public houses at one size, and each has its own great house in its village
##   PW2  no two villages of one country have the same list
##   PW3  no public thing (town_life.json own_house_kinds) is kept in a home, and none stands that nobody keeps
##   PW4  a town of wealth 1 and more has its bank in a house of its own, but for the peoples who say otherwise (only_from)
##   PW5  every duty of the size is still met (smith, healer, temple, watch, stable, gaol, court), and a hamlet or a village stays one: at most
##        fourteen public houses, and homes for four in ten of its houses (they give way to its own houses: no place grows)
##   PW6  every type the lists may ask for is one a builder raises
##   PW7  a journey begun before (RegionSwitch.MOUTHS) has its towns to the last house as without these rules
##   PW8  a place has as many houses with these lists as without: one in ten less at the most, and one in ten more only up to what the town
##        was meant to have without them (a home does not always find its plot: the wellfolk's town of 25 December found 63 of its 80)
##   PW9  a village laid in quarters (record key `quarters`) has bed, shop, healer and shrine whatever stands there, and smith, watch and stable only
##        where a house of theirs does; laid as before it has all seven
##   PW10 a people's own forms stand (DG's stores, halls, banks, stables): its store in every village and one form more in the country (not
##        hedgefolk and forgefolk: they have the store alone), every house of such a type in its form; the great ones from a city on
##   planted: with the old lists PW1 to PW4 fail
##   godot --headless --path game --script res://world/settlement/tests/test_place_works.gd [-- half=0|1]    (0, 1: five peoples each)

const D := preload("res://world/region/region_design.gd")
const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]
const GREAT := {"hearthfolk": "moot_hall", "fjordfolk": "clan_hall", "imperial": "courthouse", "clanfolk": "clan_hall", "fenfolk": "windmill", "wellfolk": "caravanserai",
	"steppe_riders": "council_hall", "canopy_kin": "ancestor_hall", "hedgefolk": "stone_circle", "forgefolk": "council_hall"}

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


## The places of a country of `people` on seed `s`, tiers in turn: [{rec, list (public houses, sorted), biz}].
static func laid(bel: ValleyLandscapeBuilder, s: int, people: String, tiers: Array, rev: int) -> Array:
	var plan := D.make_plan(s, [], 0, {}, "?", rev)
	var facts := {}
	var k := 0
	for h: Dictionary in plan.get("hamlets", []):
		if String(h.get("node", "")) == "hub" or String(h.get("id", "")) == "hub":
			continue
		h["tier"] = int(tiers[k]) if k < tiers.size() else 0
		facts[int(h.get("settlement_id", 0))] = {"culture": people}
		k += 1
	var d := RegionDesign.new()
	d.country_rev = rev
	d.settlement_facts = facts
	d.setup(bel, s, plan, true)
	return d.settlement_recs.map(func(rec: Dictionary) -> Dictionary:
		var l: Array = (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b["role"]) != "home").map(func(b: Dictionary) -> String: return String(b["type"]))
		l.sort()
		return {"rec": rec, "list": l, "biz": TownModel.plan_town(s, as_met(rec, d.seed_val))})


## The town record as TownLife.region_towns makes it of a planned place: with its own people, and no shop in a house for sale.
static func as_met(rec: Dictionary, seed_val: int) -> Dictionary:
	var t := TownSizes.from_record(rec)
	var vacant: Array = SettlementPeople.vacant_homes(rec)
	t["own_people"] = true
	t["buildings"] = (t["buildings"] as Array).filter(func(b: Dictionary) -> bool: return not vacant.has(String(b["id"])))
	t["people"] = TownSizes.people_of(SettlementPeople.cast(rec, seed_val))
	return t


## What is wrong with public things in the place `e`: kept in a home, or standing with nobody in it.
static func astray(e: Dictionary) -> Array:
	var role := {}
	for b: Dictionary in e["rec"]["buildings"]:
		role[String(b["id"])] = [String(b["role"]), String(b["type"])]
	var out: Array = []
	for z: Dictionary in e["biz"]:
		var at: Array = role.get(String(z["building_id"]), ["", ""])
		if at[0] == "home" and String(z["kind"]) in (TownCatalog.top()["own_house_kinds"] as Array):
			out.append("%s in a %s" % [z["kind"], at[1]])
		role.erase(String(z["building_id"]))
	for id: String in role:
		if role[id][0] == "work":
			out.append("nobody keeps the %s" % role[id][1])
	return out


func _run() -> void:
	var some: Array = PEOPLES
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("half="):
			some = PEOPLES.slice(0, 5) if a.get_slice("=", 1) == "0" else PEOPLES.slice(5)
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var lists := {}
	var twins: Array = []
	var no_great: Array = []
	var bad: Array = []
	var no_bank: Array = []
	var lacks: Array = []
	var plain: Array = []
	var pw: Dictionary = SettlementPlanner.shaped_rules()["place_works"]
	for p: String in some:
		var es := laid(bel, 1, p, [1, 2, 1] if some.find(p) % 2 == 0 else [1, 2, 0], RegionSwitch.GROUNDED)      # the third a second village, or a hamlet
		var here := {}
		var own := {}
		for e: Dictionary in es:
			var tier := String(e["rec"]["tier"])
			var name := "%s %s (%s, %d)" % [p, tier, e["rec"]["trade"], e["rec"]["wealth"]]
			var key := tier + "|" + ",".join(PackedStringArray(e["list"]))
			print("  %s: %d houses, %s" % [name, (e["rec"]["buildings"] as Array).size(), ", ".join(PackedStringArray(e["list"]))])
			if here.has(key):
				twins.append(name)
			here[key] = true
			var swap: Dictionary = SettlementCity.culture_rules(SettlementPlanner.shaped_rules(), p, tier).get("swap", {})
			for b: Dictionary in e["rec"]["buildings"]:
				if _hall(String(swap.get(b["type"], ""))):
					own[swap[b["type"]]] = true
					if String(b["model"]) != String(swap[b["type"]]):
						plain.append("%s: the %s is a %s" % [name, b["type"], b["model"]])
			if tier == "village" and not (e["list"] as Array).any(func(t: String) -> bool: return t in ["trading_post", "market_hall", "covered_bazaar"]):
				plain.append(name + ": no store")
			if tier != "hamlet":                       # a hamlet keeps its old list
				lists[key] = (lists.get(key, []) as Array) + [p]
			for w: String in (astray(e) if tier != "hamlet" else []):
				bad.append(name + ": " + w)
			if tier == "village" and not (e["list"] as Array).has(GREAT[p]):
				no_great.append(name)
			if tier in ["hamlet", "village"] and ((e["list"] as Array).size() > 14 or (e["list"] as Array).size() * 10 > (e["rec"]["buildings"] as Array).size() * 6):
				lacks.append("%s: %d public houses of %d" % [name, (e["list"] as Array).size(), (e["rec"]["buildings"] as Array).size()])
			if tier == "town" and int(e["rec"]["wealth"]) >= 1 and not ((pw["peoples"][p] as Dictionary).get("only_from", {}) as Dictionary).has("exchange") \
					and not (e["biz"] as Array).any(func(z: Dictionary) -> bool: return z["kind"] == "bank"):
				no_bank.append(name)
			for row: Array in TownCatalog.top()["duties"].get(tier, []):
				if not (e["biz"] as Array).any(func(z: Dictionary) -> bool: return row.has(z["kind"])):
					lacks.append("%s: no %s" % [name, row[0]])
		print("  %s, forms of its own: %s" % [p, ", ".join(PackedStringArray(own.keys()))])
		if own.size() < (1 if p in ["hedgefolk", "forgefolk"] else 2):
			plain.append("%s: only %s" % [p, own.keys()])
	var court := func(tier2: String) -> String: return String((SettlementCity.culture_rules(SettlementPlanner.shaped_rules(), "imperial", tier2)["swap"] as Dictionary).get("courthouse", ""))
	_ok("PW10", plain.is_empty() and court.call("city") == "basilica" and court.call("capital") == "basilica" and court.call("town") != "basilica", "each people's own forms stand, the great ones from a city on", str(plain))
	var shared: Array = lists.keys().filter(func(k: String) -> bool: return _uniq(lists[k]) > 1)
	_ok("PW1", shared.is_empty() and no_great.is_empty(), "%d peoples, no list of public houses shared; each village has its people's own house" % some.size(), str(shared) + str(no_great))
	_ok("PW2", twins.is_empty(), "no two villages of a country alike", str(twins))
	_ok("PW3", bad.is_empty(), "no public thing in a home, none without its keeper", str(bad))
	_ok("PW4", no_bank.is_empty(), "a town that is not poor has its bank", str(no_bank))
	_ok("PW5", lacks.is_empty(), "every duty met, and a village stays one", str(lacks))
	var r := SettlementPlanner.with_footprints(SettlementPlanner.shaped_rules(), PlaceWorks.types(SettlementPlanner.shaped_rules()))
	var words: Array = PlaceWorks.types(SettlementPlanner.shaped_rules()).filter(func(t: String) -> bool:
		return not (r["footprints"] as Dictionary).has(t) and not (r["tiers"]["order"] as Array).has(t))
	_ok("PW6", words.is_empty(), "every type of the lists can be raised", str(words))
	_old(bel, some[0], some[1])
	print("RESULT place_works %s" % ("ALL_PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))


## Is `form` one of DG's houses (CultureHalls), no older form of the peoples?
static func _hall(form: String) -> bool:
	var f := CultureForms.new()
	return form != "" and not f.has_method("_" + form) and (load(CultureForms.HALLS) as GDScript).new().has_method("_" + form)


static func _uniq(a: Array) -> int:
	var d := {}
	for x: Variant in a:
		d[x] = true
	return d.size()


func _old(bel: ValleyLandscapeBuilder, a: String, b: String) -> void:
	var one := laid(bel, 1, a, [1, 2], RegionSwitch.MOUTHS)
	var two := laid(bel, 1, b, [1, 2], RegionSwitch.MOUTHS)
	var marks := one.any(func(e: Dictionary) -> bool: return bool(e["rec"].get("own_houses", false)))
	var same: bool = one[0]["list"] == two[0]["list"] and one[1]["list"] == two[1]["list"]
	var home := astray(one[1].merged({"rec": one[1]["rec"]}))
	var rec: Dictionary = (one[0]["rec"] as Dictionary).duplicate()
	rec["buildings"] = (rec["buildings"] as Array).filter(func(b2: Dictionary) -> bool: return String(b2["role"]) == "home")
	var kinds := func(r2: Dictionary) -> Array: return TownModel.plan_town(1, as_met(r2, 1)).map(func(z: Dictionary) -> String: return String(z["kind"]))
	var before: Array = kinds.call(rec)
	var after: Array = kinds.call(rec.merged({"quarters": []}))
	var none := ["smith", "guard_tower", "stable"]
	_ok("PW9", none.all(func(k: String) -> bool: return before.has(k) and not after.has(k)) and ["general_shop", "inn", "temple"].all(func(k: String) -> bool: return after.has(k)) and (after.has("apothecary") or after.has("hospital")),
		"a village in quarters keeps bed, shop, healer and shrine; smith, watch and stable come with a house of their own", "%s, before %s" % [after, before])
	var grown: Array = []
	var now := laid(bel, 1, a, [1, 2], RegionSwitch.GROUNDED)
	var bare: Dictionary = SettlementPlanner.shaped_rules()["place_works"]
	SettlementPlanner.shaped_rules().erase("place_works")
	var without := laid(bel, 1, a, [1, 2], RegionSwitch.GROUNDED)
	SettlementPlanner.shaped_rules()["place_works"] = bare
	for i in 2:
		var n := (now[i]["rec"]["buildings"] as Array).size()
		var m := (without[i]["rec"]["buildings"] as Array).size()
		var hr: Array = SettlementPlanner.PLAN_HOMES[String(without[i]["rec"]["tier"])]
		var meant := roundi((float(hr[0]) + float(hr[1])) * 0.5) + (without[i]["list"] as Array).size()
		if n * 10 < m * 9 or (n * 10 > m * 11 and n > meant):
			grown.append([n, m, meant])
		print("  PW8: %d houses, %d without the lists, meant to have %d" % [n, m, meant])
	_ok("PW8", grown.is_empty(), "no place grows by its own houses: they take the place of homes", str(grown))
	_ok("PW7", not marks and same and not home.is_empty(), "a journey begun before keeps the old lists (planted: with them two peoples are the same, and public things live in homes)", str(home))
