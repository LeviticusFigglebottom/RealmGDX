extends SceneTree
## Cloud CT, the ruler's court (TownCourt, docs/cloud/ct/SEATS.md), pure:
##   CO1  the court is where a living realm that holds the place has its capital: not in a fallen realm's, nor where another took the town
##   CO2  its house: the seat's own hall where the country has one, else the first kind of `at` that is kept; none, no court
##   CO3  every line that may be said is the Chronicle's: no {token} is left over whatever is missing, at most `most` lines, never fewer than two
##   CO4  a letter holds for its days, for its realm and its player alone, and costs what the toll there makes it cost
##   CO5  the file: every word the part asks for, every line of `order` has its words
##   planted: a letter that always holds, and a line without its fact, are seen
##   godot --headless --path game --script res://world/townlife/tests/test_town_court.gd

var fails := 0


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


static func lines(realm: Dictionary, realms: Array, policy: Dictionary, per_head: float) -> Array:
	var f := TownCourt.facts(realm, realms, policy)
	return TownCourt.said(realm, f, per_head).map(func(k: String) -> String: return TownCourt.word(k, f))


## What is wrong with a day's lines.
static func faults(said: Array) -> Array:
	var out: Array = []
	if said.size() < 2 or said.size() > int(TownCourt.doc()["most"]):
		out.append("%d lines" % said.size())
	for l: String in said:
		if l.contains("{") or l.strip_edges() == "" or l.contains("  "):
			out.append(l)
	return out


func _run() -> void:
	var a := {"id": 1, "name": "the Duchy of A", "alive": true, "capital": 10, "leader_name": "Orla", "at_war_with": [2], "pacts": [3], "claims": [], "legitimacy": 0.8}
	var b := {"id": 2, "name": "B", "alive": true, "capital": 20, "leader_name": "", "at_war_with": [1], "pacts": [], "claims": [7], "legitimacy": 0.2}
	var c := {"id": 3, "name": "C", "alive": false, "capital": 30, "leader_name": "Una", "at_war_with": [], "pacts": [], "claims": [], "legitimacy": 1.0}
	var realms := [a, b, c]
	_ok("CO1", int(TownCourt.realm_at(realms, 10, 1).get("id", 0)) == 1 and TownCourt.realm_at(realms, 10, 2).is_empty() and TownCourt.realm_at(realms, 30, 3).is_empty() and TownCourt.realm_at(realms, 11, 1).is_empty(),
		"the capital of a living realm that holds it, and no other place")
	var bizs := [{"kind": "inn", "building_id": "b1"}, {"kind": "barracks", "building_id": "b2"}, {"kind": "town_hall", "building_id": "b3"}, {"kind": "noble_house", "building_id": "b4"}]
	var seat := {"compounds": [{"id": "seat", "serves": {"rule": "b4"}}]}
	_ok("CO2", TownCourt.house(seat, bizs) == "b4" and TownCourt.house({}, bizs) == "b3" and TownCourt.house({}, bizs.slice(0, 2)) == "b2" and TownCourt.house({}, bizs.slice(0, 1)) == ""
		and TownCourt.house({"compounds": [{"id": "seat", "serves": {"rule": "burnt"}}]}, bizs) == "b3", "the seat's hall, else the hall of the town, else the watch's, else none")
	var bad: Array = []
	for r: Dictionary in realms:
		for pol: Dictionary in [{}, {"tax_rate": 0.1}, {"tax_rate": 0.255}]:
			for ph: float in [0.0, 1.0, 9.0]:
				bad.append_array(faults(lines(r, realms, pol, ph)))
	_ok("CO3", bad.is_empty(), "27 days at court, every line with its facts", str(bad))
	_ok("planted", not faults([TownCourt.word("war", {"realm": "A"}), "x"]).is_empty() and not faults(["x"]).is_empty(), "a line without its fact, and a day of one line, are seen")
	var s := ValleySession.new() if ClassDB.class_exists(&"Chronicle") else null
	var holds := func(day: int, slot: int, rid: int) -> bool: return TownCourt.letter(s, slot, rid, day) > 0
	if s == null:
		_ok("CO4", false, "no Chronicle")
	else:
		var p := TownLifeLog.of(s).part(0, TownCourt.PART)
		p["letters"] = {"1": 130}
		_ok("CO4", holds.call(100, 0, 1) and holds.call(129, 0, 1) and not holds.call(130, 0, 1) and not holds.call(100, 0, 2) and not holds.call(100, 1, 1), "thirty days, that realm, that player")
		TownCourt.planted = "forged"
		_ok("planted", holds.call(500, 1, 2), "a forged letter holds where it should not: the row above would see it")
		TownCourt.planted = ""
	_ok("CO4", TownCourt.price(0) == 10 and TownCourt.price(5) == 40, "eight days' toll, ten copper at the least", "%d, %d" % [TownCourt.price(0), TownCourt.price(5)])
	var words: Dictionary = TownCourt.doc()["words"]
	var src := FileAccess.get_file_as_string("res://world/townlife/parts/town_court.gd")
	var asked := RegEx.create_from_string("word\\(\"([a-z_]+)\"").search_all(src).map(func(m: RegExMatch) -> String: return m.get_string(1)).filter(func(k: String) -> bool: return k != "back")
	var lacks: Array = (asked + (TownCourt.doc()["order"] as Array)).filter(func(k: String) -> bool: return String(words.get(k, "")) == "")
	_ok("CO5", lacks.is_empty() and asked.size() > 15, "every word is there", str(lacks))
	print("test_town_court: %s" % ("PASS" if fails == 0 else "FAIL (%d)" % fails))
	quit(int(fails > 0))
