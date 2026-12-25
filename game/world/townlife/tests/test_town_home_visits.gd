extends SceneTree
## Cloud CT, P50: the pure half of the ordinary homes (HomeVisits, towns/home_words.json).
##   HV1  who is in: somebody awake at home, all asleep, nobody (planted: a sleeper is not a host)
##   HV2  each home with words has people in the residents' file, a greeting and at least three pieces of its own
##   HV3  a home's own words are its own: no two homes say the same of a piece; a planted copy is caught
##   HV4  a piece without own words takes the common ones; an unknown piece says nothing
##   HV5  the words name only people who live in that house
##   godot --headless --path game --script res://world/townlife/tests/test_town_home_visits.gd
var fails := 0


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func _twice(homes: Dictionary) -> Array:
	var said: Dictionary = {}
	var out: Array = []
	for site: String in homes.keys():
		for t: String in ((homes[site] as Dictionary)["looks"] as Dictionary).values():
			if said.has(t):
				out.append("%s and %s" % [said[t], site])
			said[t] = site
	return out


func _initialize() -> void:
	_gate("HV1", HomeVisits.state_of([["fields", false], ["homes", false]]) == "home" and HomeVisits.state_of([["homes", true], ["patrol", false]]) == "asleep"
		and HomeVisits.state_of([["homes", true]], false) == "resting" and HomeVisits.is_night(23.0) and HomeVisits.is_night(3.0) and not HomeVisits.is_night(15.5)
		and HomeVisits.state_of([["market", false]]) == "out" and HomeVisits.state_of([["homes", true]]) != "home", "who is in follows the residents' day")
	var homes: Dictionary = HomeVisits.doc()["homes"]
	var rows: Array = (DataRoot.load_json("ai/belorgard_residents.json") as Dictionary).get("residents", []) as Array
	var bad: Array = []
	var strangers: Array = []
	var names_all: Dictionary = {}
	for r: Dictionary in rows:
		for w: String in String(r.get("speaker", r["name"])).split(" "):
			if w.length() > 3 and not (w in ["Night", "watch", "generated", "Belorgard", "Children"]):
				names_all[w] = String(r["home"])
	for site: String in homes.keys():
		var h: Dictionary = homes[site]
		var n := rows.filter(func(r: Dictionary) -> bool: return String(r["home"]) == site).size()
		if n == 0 or (h.get("greet", []) as Array).is_empty() or (h["looks"] as Dictionary).size() < 3:
			bad.append(site)
		for t: String in (h["looks"] as Dictionary).values():
			for w: String in names_all.keys():
				if t.contains(w) and String(names_all[w]) != site:
					strangers.append("%s in %s" % [w, site])
	_gate("HV2", homes.size() >= 3 and bad.is_empty(), "%d homes, each with people, a greeting and three pieces of its own" % homes.size(), str(bad))
	var copy := homes.duplicate(true)
	var ks: Array = copy.keys()
	((copy[ks[0]] as Dictionary)["looks"] as Dictionary)["bed"] = ((copy[ks[1]] as Dictionary)["looks"] as Dictionary)["bed"]
	_gate("HV3", _twice(homes).is_empty() and _twice(copy).size() == 1, "no two homes say the same; a planted copy is caught", str(_twice(homes)))
	_gate("HV4", HomeVisits.look_text(String(ks[0]), "dresser") == String((HomeVisits.doc()["looks"] as Dictionary)["dresser"]) and HomeVisits.look_text(String(ks[0]), "no_such") == "",
		"a piece without own words takes the common ones, an unknown one says nothing")
	_gate("HV5", strangers.is_empty() and names_all.size() > 10, "the words name nobody from another house (%d names looked for)" % names_all.size(), str(strangers))
	print("TOWN HOME VISITS: %s" % ("ok" if fails == 0 else "%d failed" % fails))
	quit(1 if fails > 0 else 0)
