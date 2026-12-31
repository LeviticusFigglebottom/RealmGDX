extends SceneTree
## The lead's condition of 25 December (cloud CT): a village laid in quarters is sure of a bed, a shop and a hall; smith, stable and watch come only
## with a niche, healer and shrine live in a home. "No matter, lesson or need of the first two hours may depend on a smith or healer the nearest
## village no longer has." Twenty-four journeys, seeds 1 to 24 over all ten peoples; the village as poor in houses as the rules allow: of its
## public houses only bed, shop and hall are left standing.
##   SV1  the village has bed, shop, healer and shrine all the same, and no smith, stable or watch but in a house of their own type
##   SV2  every service of towns/duties.json has its house there, and who keeps it
##   SV3  every matter of a country town finds a house for its second step
##   SV4  planted: without the shop and the inn both are found out
##   godot --headless --path game --script res://world/settlement/tests/test_small_village.gd [-- from=1 to=24]

const PW := preload("res://world/settlement/tests/test_place_works.gd")
const SURE := ["inn", "wayside_inn", "tavern", "trading_post", "market_hall", "moot_hall", "council_hall", "clan_hall", "courthouse"]

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


## What the businesses `biz` cannot give: [service or matter].
static func lacks(biz: Array) -> Array:
	var out: Array = []
	for r: Dictionary in TownDuties.rows():
		var h := TownDuties.house_in(biz, String(r["id"]))
		if h.is_empty() or String(h["keeper"]) == "":
			out.append("service " + String(r["id"]))
	for m: Dictionary in (ThemeData.load_json("towns/matters.json") as Dictionary)["matters"]:
		if not biz.any(func(z: Dictionary) -> bool: return String(z["kind"]) in ((m["step"] as Dictionary)["at"] as Array)):
			out.append("matter " + String(m["id"]))
	return out


func _run() -> void:
	var a := 1
	var b := 24
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("from="):
			a = int(x.get_slice("=", 1))
		elif x.begins_with("to="):
			b = int(x.get_slice("=", 1))
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(1)
	var wrong: Array = []
	var short: Array = []
	var n := 0
	var caught := 0
	for s in range(a, b + 1):
		var people: String = PW.PEOPLES[s % PW.PEOPLES.size()]
		for e: Dictionary in PW.laid(bel, s, people, [1, 0, 0], RegionSwitch.GROUNDED):
			var rec: Dictionary = (e["rec"] as Dictionary).duplicate()
			if String(rec["tier"]) != "village":
				continue
			rec["quarters"] = []
			rec["buildings"] = (rec["buildings"] as Array).filter(func(h: Dictionary) -> bool: return String(h["role"]) == "home" or String(h["type"]) in SURE)
			var biz := TownModel.plan_town(s, PW.as_met(rec, s))
			var kinds: Array = biz.map(func(z: Dictionary) -> String: return String(z["kind"]))
			n += 1
			if not ["general_shop", "inn", "temple"].all(func(k: String) -> bool: return kinds.has(k)) or not (kinds.has("apothecary") or kinds.has("hospital")) \
					or ["smith", "stable", "guard_tower"].any(func(k: String) -> bool:
						return kinds.has(k) and not (rec["buildings"] as Array).any(func(h: Dictionary) -> bool: return String(h["type"]) in (TownCatalog.kind(k)["types"] as Array))):
				wrong.append("seed %d, %s: %s" % [s, people, kinds])
			if not lacks(biz).is_empty():
				print("  seed %d, %s: %s; %s" % [s, people, kinds, (rec["buildings"] as Array).filter(func(h: Dictionary) -> bool: return String(h["role"]) != "home").map(func(h: Dictionary) -> String: return h["type"] + "/" + h["role"])])
			for l: String in lacks(biz):
				short.append("seed %d, %s: %s" % [s, people, l])
			caught += int(not lacks(biz.filter(func(z: Dictionary) -> bool: return not String(z["kind"]) in ["general_shop", "inn"])).is_empty())
	_ok("SV1", n == b - a + 1 and wrong.is_empty(), "%d villages of %d journeys: bed, shop, healer and shrine, and no smith, stable or watch without its house" % [n, b - a + 1], str(wrong.slice(0, 3)))
	_ok("SV2", short.all(func(l: String) -> bool: return not l.contains("service")), "every service is done in each of them", str(short.slice(0, 8)))
	_ok("SV3", short.all(func(l: String) -> bool: return not l.contains("matter")), "every matter finds its second house", str(short.slice(0, 8)))
	_ok("SV4", caught == n, "planted: without shop and inn all %d are found out" % n)
	print("RESULT small_village %s" % ("ALL_PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))
