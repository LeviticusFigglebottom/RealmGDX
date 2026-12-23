extends SceneTree
## Cloud CT: what goes on in a town over days, without a world (docs/cloud/ct/TOWNS.md section 7; TownMatter's pure half).
## Over synthetic villages, towns and cities: a matter is chosen from the world's facts, stable for a seed, between
## three different people, never the last one again; its beats wait a day each; the outcome is stable, depends on the
## side, can go badly, leaves a mark that ends; the regular's days; the per-slot save. Planted faults: a needs row the
## town does not meet, a matter whose people are missing, a save whose whole numbers came back as floats.
##
## Run: godot --headless --path game --script res://world/townlife/tests/test_town_matter.gd

const SEED := 5
var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("test_town_matter: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _town(tier: String, i: int) -> Dictionary:
	var rec := TownSizes.synth(SEED, tier, i)
	var t := TownSizes.from_record(rec, TownSizes.synth_chronicle(SEED, rec))
	t["own_people"] = true
	return {"town": t, "bs": TownModel.plan_town(SEED, t)}


func _run() -> void:
	var ids: Dictionary = {}
	for m: Dictionary in (TownMatter.doc().get("matters", []) as Array):
		ids[String(m["id"])] = true
	_gate("MA1", ids.size() >= 8, "%d matters in the theme" % ids.size())
	# ---- choosing: twelve towns, eight matters each in a row
	var near := _town("town", 90)
	var dry: Array = []
	var again: Array = []
	var same_person: Array = []
	var unstable := 0
	var met: Dictionary = {}
	for tier: String in ["village", "town", "city"]:
		for i in 4:
			var e := _town(tier, i)
			var last := ""
			for n in 8:
				var got := TownMatter.pick(SEED, e["town"], e["bs"], near["town"], near["bs"], [], n, last)
				if got.is_empty():
					dry.append("%s%d#%d" % [tier, i, n])
					break
				if str(got) != str(TownMatter.pick(SEED, e["town"], e["bs"], near["town"], near["bs"], [], n, last)):
					unstable += 1
				if String(got["id"]) == last:
					again.append(last)
				if got["teller"] == got["stepper"] or got["teller"] == got["ender"] or got["stepper"] == got["ender"]:
					same_person.append(got)
				last = String(got["id"])
				met[last] = true
	_gate("MA2", dry.is_empty() and unstable == 0, "every village, town and city of twelve has a matter eight times running, the same for a seed", str(dry))
	_gate("MA3", again.is_empty() and same_person.is_empty(), "never the same twice running; three different people", str(again) + str(same_person))
	_gate("MA4", met.size() >= 5, "%d different matters met in quiet towns" % met.size(), str(met.keys()))
	# ---- the world's facts: a crisis comes first, and its matter is not on without it
	var c := _town("town", 1)
	var by_crisis: Array = []
	for cr: String in ["famine", "plague", "war", "fire", "unrest"]:
		var g := TownMatter.pick(SEED, c["town"], c["bs"], near["town"], near["bs"], [cr], 0, "")
		var nd: Dictionary = TownMatter.matter(String(g.get("id", ""))).get("needs", {})
		if not (cr in (nd.get("crises_any", []) as Array)):
			by_crisis.append("%s -> %s" % [cr, g.get("id", "-")])
	_gate("MA5", by_crisis.is_empty(), "a town in famine, plague, war, fire or unrest talks of that", str(by_crisis))
	var fire := TownMatter.matter("burnt_row")
	_gate("MA6", TownMatter.score(fire, c["town"], near["town"], {}, []) == -1 and TownMatter.score(fire, c["town"], near["town"], {}, ["fire"]) >= 10,
		"planted: a matter of the fire is refused in a town that has none")
	_gate("MA7", TownMatter.hosts(fire, (c["bs"] as Array).slice(0, 1), []).is_empty(), "planted: with one keeper in town there is no matter")
	var no_over: Array = []
	for mo: Dictionary in (TownMatter.doc()["matters"] as Array):
		var needs: Array = (mo["needs"] as Dictionary).get("crises_any", []) as Array
		var od: Dictionary = mo.get("over", {}) as Dictionary
		if needs.is_empty() == TownMatter.over(mo, []) or not needs.is_empty() and (TownMatter.over(mo, [needs[-1]]) or String(od.get("text", "")) == "" or String(od.get("about", "")) == ""):
			no_over.append(mo["id"])
	_gate("MA7b", no_over.is_empty(), "a matter about a crisis is over when the crisis is, and has words for it; the others never are", str(no_over))
	# ---- the beats
	var rec := TownMatter.blank()
	var got2 := TownMatter.pick(SEED, c["town"], c["bs"], near["town"], near["bs"], [], 0, "")
	var m2 := TownMatter.matter(String(got2["id"]))
	var sides: Array = ((m2["tell"] as Dictionary)["sides"] as Array).map(func(s: Dictionary) -> String: return String(s["id"]))
	TownMatter.take(rec, got2, sides[0], 10)
	_gate("MA8", not TownMatter.ripe(rec, 10) and TownMatter.ripe(rec, 11) and not TownMatter.stale(rec, 17) and TownMatter.stale(rec, 18), "the next beat waits for the next day, and is not kept for ever")
	var bad := 0
	var good := 0
	var text_ok := true
	for m3: Dictionary in (TownMatter.doc()["matters"] as Array):
		for s3: Dictionary in ((m3["tell"] as Dictionary)["sides"] as Array):
			for c3: Dictionary in ((m3["step"] as Dictionary)["choices"] as Array):
				for n3 in 12:
					var r3 := TownMatter.blank()
					TownMatter.take(r3, {"id": m3["id"]}, String(s3["id"]), 1)
					TownMatter.stepped(r3, String(c3["id"]), 2)
					r3["n"] = n3
					var o := TownMatter.outcome(SEED, 0, "s1", r3)
					text_ok = text_ok and str(o) == str(TownMatter.outcome(SEED, 0, "s1", r3)) and String(o["text"]) != "" and String((o["mark"] as Dictionary)["about"]) != ""
					if bool(o["won"]):
						good += 1
					else:
						bad += 1
	_gate("MA9", text_ok and good > bad and float(bad) / float(good + bad) > 0.25, "every ending has words and a mark, is the same on a reload, and more than a quarter go badly", "%d well, %d badly" % [good, bad])
	# ---- the mark, the rest
	TownMatter.stepped(rec, "x", 11)
	TownMatter.close(rec, {"prices": {"bakery": -1500, "*": 9000}, "about": "x"}, 12)
	_gate("MA10", TownMatter.mark_price(rec, "bakery", 13) == -1500 and TownMatter.mark_price(rec, "inn", 13) == TownMatter.setting("price_bp_cap", 0) and TownMatter.mark_price(rec, "bakery", 12 + TownMatter.setting("mark_days", 6)) == 0
		and int(rec["rest_until"]) == 12 + TownMatter.setting("rest_days", 3) and String(rec["last"]) == String(got2["id"]) and String(rec["stage"]) == "",
		"a mark moves prices inside its cap and ends after its days; a rest follows")
	var shop: Dictionary = (c["bs"] as Array)[0]
	var row: Dictionary = {"price": 100}
	_gate("MA11", TownModel.price_of(shop, row, [], 0, [], -1500) < TownModel.price_of(shop, row) and TownModel.price_of(shop, row, [], 0, [], 1500) > TownModel.price_of(shop, row), "a mark is felt at the counter")
	# ---- the regular
	var seen: Dictionary = {}
	var ns: Array = [TownMatter.note_visit(seen, "b", 1), TownMatter.note_visit(seen, "b", 1), TownMatter.note_visit(seen, "b", 2), TownMatter.note_visit(seen, "b", 5), TownMatter.note_visit(seen, "b", 40)]
	for k in 200:
		TownMatter.note_visit(seen, "x%d" % k, 41)
	_gate("MA12", str(ns) == str([1, 1, 2, 3, 1]) and seen.size() <= 80, "three different days make a regular; long away begins again; the list is bounded", "%s, %d kept" % [str(ns), seen.size()])
	# ---- the save
	var log := TownLifeLog.new()
	var p := log.part(0, TownMatter.PART)
	p["towns"] = {"s1": rec}
	p["seen"] = {"b": seen["x199"]}
	var before := RealmRng.canonical_json(log.to_dict(0))
	var raw: Variant = JSON.parse_string(before)
	var log2 := TownLifeLog.new()
	var ld := log2.from_dict(0, raw)
	_gate("MA13", bool(ld["ok"]) and RealmRng.canonical_json(log2.to_dict(0)) == before, "a save and a load give the same record")
	_gate("MA14", RealmRng.canonical_json(raw) != before, "planted: without making numbers whole again the record would differ")
