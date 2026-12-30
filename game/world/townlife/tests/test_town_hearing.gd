extends SceneTree
## Cloud CT, the ruler of a small realm hears people before their door (TownHearing, docs/cloud/ct/FIRST_SEAT.md), pure:
##   HE1  who comes: two of two houses first, then listeners; no keeper, no child, no watch, no visitor; fewer than two houses: nobody
##   HE2  the quarrel: the same for the same place and day, another one after his last word, each of the file met by some place
##   HE3  what he is told: whose seat, by the hour now, later or in the mornings; an empty chair says so; no {token} left
##   HE4  the file: every case has its body, three things to say, three ends and three memories, and no {token} nobody fills
##   planted: a keeper among them, a case without an end, and a line without its fact are seen
##   godot --headless --path game --script res://world/townlife/tests/test_town_hearing.gd

const F := {"town": "Fenilven", "houses": "twenty-nine", "realm": "the Colony of Norawyn", "ruler": "Orla Venn", "hall": "the High Seat"}

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


static func wrong(rows: Array, keepers: Array) -> Array:
	var out: Array = []
	if rows.size() >= 2 and rows[0]["home"] == rows[1]["home"]:
		out.append("two of one house quarrel")
	for r: Dictionary in rows:
		if keepers.has(r["name"]) or not String(r["age_band"]) in ["adult", "elder"] or r.has("watch") or r.has("visitor"):
			out.append(r["name"])
	return out


static func case_faults(c: Dictionary) -> Array:
	var out: Array = []
	var v := TownHearing.with_first(F.merged({"a": "Ansa Vik", "b": "Bero of Hall"}))
	for k: String in ["body", "say_a", "say_b", "neither", "a", "b", "none", "after_a", "after_b", "after_none"]:
		var t := TownModel.fill(String(c.get(k, "")), v)
		if t == "" or t.contains("{"):
			out.append("%s: %s" % [c.get("id", "?"), k])
	return out


func _run() -> void:
	var houses: Array = []
	var folk: Array = []
	for i in 9:
		houses.append({"id": "b%d" % i, "pos": Vector2(float(i) * 10.0, 0.0), "door": Vector2(float(i) * 10.0, 3.0)})
		folk.append({"id": "r%d" % i, "name": "N%d" % i, "home": "b%d" % i, "age_band": ["adult", "elder", "child"][i % 3]})
		folk.append({"id": "s%d" % i, "name": "S%d" % i, "home": "b%d" % i, "age_band": "adult"})
	folk[0]["watch"] = true
	folk[3]["visitor"] = "x"
	var biz := [{"keeper": "S0", "staff": [{"name": "N1"}]}]
	var got := TownHearing.people({"residents": folk}, houses, biz, Vector2.ZERO, 5)
	_ok("HE1", got.size() == 7 and wrong(got, ["S0", "N1"]).is_empty() and TownHearing.people({"residents": folk.slice(2, 4)}, houses, biz, Vector2.ZERO, 5).is_empty() and TownHearing.people({}, [], [], Vector2.ZERO, 5).is_empty(),
		"seven come, the first two of two houses", str(got.map(func(r: Dictionary) -> String: return r["name"])))
	_ok("planted", not wrong(got + [{"name": "S0", "home": "b0", "age_band": "adult"}], ["S0"]).is_empty(), "a keeper among them is seen")
	var one := {"home": "a", "name": "A"}
	_ok("HE1b", TownHearing.first_two([one, {"home": "a", "name": "B"}, {"home": "c", "name": "C"}]).map(func(x: Dictionary) -> String: return x["name"]) == ["A", "C"] and TownHearing.first_two([one, one]).is_empty() and TownHearing.first_two([]).is_empty(),
		"the two who quarrel are the first of two houses among those who came")
	var all: Array = TownHearing.doc()["cases"]
	var met := {}
	var same := true
	var another := true
	for i in 60:
		var c := TownHearing.case_of("s%d" % i, 7, -1, "")
		met[c["id"]] = true
		same = same and TownHearing.case_of("s%d" % i, 7, -1, "") == c
		for d in 12:
			another = another and String(TownHearing.case_of("s%d" % i, 7, d, String(c["id"]))["id"]) != String(c["id"])
	_ok("HE2", same and another and met.size() == all.size(), "the same quarrel until he has spoken, then another", "%d of %d met" % [met.size(), all.size()])
	var at := {}
	var left: Array = []
	for h: float in [7.0, 11.0, 15.0, 23.0]:
		at[h] = TownHearing.arrival(F, h, true)
		left.append(at[h])
	left.append(TownHearing.arrival(F, 11.0, false))
	left.append(TownHearing.arrival(F.merged({"ruler": ""}, true), 11.0, true))
	print("  TOLD " + " | ".join(PackedStringArray(left)))
	_ok("HE3", at[7.0] != at[11.0] and at[11.0] != at[15.0] and at[15.0] == at[23.0] and left[4] == at[15.0] and left[5] != left[4] and not left.any(func(t: String) -> bool: return t.contains("{") or not t.contains("Norawyn")),
		"whose seat it is, and when people are heard")
	_ok("planted", TownHearing.arrival({"town": "X", "ruler": ""}, 9.0, true).contains("{"), "a line without its fact is seen")
	var bad: Array = []
	for c2: Dictionary in all:
		bad.append_array(case_faults(c2))
	_ok("HE4", bad.is_empty() and all.size() >= 3, "%d quarrels, whole" % all.size(), str(bad))
	var broken: Dictionary = (all[0] as Dictionary).duplicate()
	broken.erase("after_b")
	_ok("planted", not case_faults(broken).is_empty(), "a quarrel without an end is seen")
	print("test_town_hearing: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))
