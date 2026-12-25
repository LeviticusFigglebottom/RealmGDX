extends SceneTree
## Cloud WE, skills follow the household (spec ledger A120): the rule alone (HouseholdSkills), no valley.
##   HU1  a smith's child who took up another trade smiths better than a neighbour's child; a fisher's rows better
##   HU2  who still lives by it is better than who left it; a child knows a little of it
##   HU3  a country rich in the trade's good raises better hands (HardshipImprint's yield)
##   HU4  the same person is always the same; those they live with stand in for a house nobody wrote down
##   HU5  a lesson: a better teacher gives more and asks more; one who knows no more than you gives none
##   HU6  the data: every trade's skills are on the skill trees, every trade has its words, every job its trade
##   PLANTED: with the house's nudges emptied HU1's check fails

var checks := 0
var fails := 0


func _init() -> void:
	_run()
	print("test_we_house_unit: %d/%d" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _lv(raised: String, job: String, age := "adult", y := {}) -> Dictionary:
	return HouseholdSkills.levels({"raised": raised, "job": job, "age": age, "yield_bp": y})


func _house_tells() -> bool:
	return int(_lv("smith", "merchant").get("smithing", 0)) > int(_lv("trader", "merchant").get("smithing", 0)) + 15 \
		and int(_lv("fisher", "guard").get("athletics", 0)) > int(_lv("trader", "guard").get("athletics", 0)) + 15


func _run() -> void:
	_gate("HU1", _house_tells(), "a smith's child smiths better, a fisher's rows better", [_lv("smith", "merchant"), _lv("fisher", "guard")])
	_gate("HU2", _lv("smith", "blacksmith")["smithing"] > _lv("smith", "merchant")["smithing"] and _lv("smith", "child", "child")["smithing"] in range(1, 15), "living by it still, and a child's little", [_lv("smith", "blacksmith"), _lv("smith", "child", "child")])
	_gate("HU3", _lv("fisher", "fisher", "adult", {"fare": 15000})["athletics"] > _lv("fisher", "fisher", "adult", {"fare": 6000})["athletics"], "a rich water raises better rowers")
	_gate("HU4", _lv("smith", "guard") == _lv("smith", "guard") and HouseholdSkills.raised_in("nobody", "guard", ["child", "fisher"]) == "fisher" \
		and HouseholdSkills.raised_in("dain_copper", "merchant", ["fisher"]) == "smith" and HouseholdSkills.raised_in("nobody", "merchant") == "trader", "written, lived with, or their own")
	var good := HouseholdSkills.lesson_worth(54, 5)
	var fair := HouseholdSkills.lesson_worth(20, 5)
	_gate("HU5", good["raw_xp"] > fair["raw_xp"] and good["price_cp"] > fair["price_cp"] and not HouseholdSkills.lesson_worth(20, 20)["ok"], "a better teacher gives more and asks more", [good, fair])
	var b := SkillBook.new()
	b.load_data()
	var d := HouseholdSkills.doc()
	var bad: Array = []
	for t: String in d["trades"]:
		for s: String in d["trades"][t]["skills"]:
			if not b.skills.has(s):
				bad.append([t, s])
		var w: Dictionary = (ValleyUpbringing.words()["raised"] as Dictionary).get(t, {})
		if (w.get("own", []) as Array).is_empty() or (w.get("left", []) as Array).is_empty():
			bad.append([t, "words"])
	for tbl: String in ["jobs", "raised"]:
		for k: String in d[tbl]:
			if String(d[tbl][k]) != "" and not (d["trades"] as Dictionary).has(d[tbl][k]):
				bad.append([tbl, k])
	_gate("HU6", bad.is_empty() and (d["trades"] as Dictionary).size() >= 10, "trades, skills and words agree", bad)
	var kept: Dictionary = d["trades"]["smith"]["skills"]
	d["trades"]["smith"]["skills"] = {}
	_gate("HU7", not _house_tells(), "PLANTED: a house that teaches nothing is caught")
	d["trades"]["smith"]["skills"] = kept
