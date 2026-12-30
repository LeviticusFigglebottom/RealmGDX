extends SceneTree
## Cloud U: whoever the world calls missing is to be met nowhere (QA AUDIT_9 no. 2: Bertha of Evimar, "missing" on the board, stood
## outside the Flagon). Ten seeds, sixty days each, no scene: every missing person of the whole world, on every day.
##   LP1  the ten worlds have missing people to ask about, and the list names each of them and nobody else
##   LP2  no opening of a new life ties the player to one of them, whatever background he takes, in their own town
##   LP3  a town's cast leaves out the missing and the dead, and nobody else; the hours of such a one have no place in them
##   LP4  once the matter is closed they are not on the list any more
##   LP5  planted: with a list that finds nobody, LP2 and LP3 see them stand there
## Run: godot --headless --path game --script res://tests/people/test_lost_people.gd

const SEEDS := 10
const DAYS := 60

var passed := 0
var failed := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _ok(tag: String, cond: bool, what: String, detail := "") -> void:
	passed += int(cond)
	failed += int(not cond)
	print("%s [%s] %s  (%s)" % ["PASS" if cond else "FAIL", tag, what, detail])


func _run() -> void:
	var seen := 0
	var wrong_list: Array = []
	var tied: Array = []
	var cast_wrong: Array = []
	var came_back := 0
	var still: Array = []
	var planted_tied := 0
	var planted_stands := 0
	for sd in range(1, SEEDS + 1):
		var s := ValleySession.new()
		if not bool(s.boot({"preset": "old_empire", "seed": sd, "jump_in_year": 2, "player_slots": [0]}).get("ok", false)):
			_ok("LP0", false, "the world is made", "seed %d" % sd)
			continue
		var ch: Object = s.chronicle
		var were := {}
		for _d in DAYS:
			ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1440)
			var open := {}
			for m: Dictionary in ch.call(&"get_active_situations", 0):
				if String(m["kind_token"]) == "missing_person":
					open[int((m["subjects"] as PackedInt64Array)[0])] = int(m["place"])
			var gone := LostPeople.ids(ch)
			if gone != open:
				wrong_list.append("seed %d: %s, not %s" % [sd, str(gone), str(open)])
			for p: int in were:
				if not open.has(p):
					came_back += 1
					if LostPeople.is_lost(ch, p):
						still.append(p)
			for p: int in open:
				if were.has(p):
					continue
				seen += 1
				var nm := ""
				for n: Dictionary in ch.call(&"get_notables", 0):
					if int(n["id"]) == p:
						nm = String(n["name"])
				tied.append_array(_ties(ch, open[p], p, nm).map(func(t: String) -> String: return "seed %d %s: %s" % [sd, nm, t]))
				if not _cast_right(ch, p):
					cast_wrong.append("seed %d %s" % [sd, nm])
				LostPeople.planted_found = true
				planted_tied += int(not _ties(ch, open[p], p, nm).is_empty())
				planted_stands += int(not _cast_right(ch, p))
				LostPeople.planted_found = false
			were = open
	_ok("LP1", seen >= 10 and wrong_list.is_empty(), "the list is the Chronicle's own missing", "%d in %d worlds; %s" % [seen, SEEDS, str(wrong_list.slice(0, 2))])
	_ok("LP2", tied.is_empty(), "no new life begins with a tie to one of them", str(tied.slice(0, 3)))
	_ok("LP3", cast_wrong.is_empty(), "a town's cast leaves out the missing and the dead alone, at every hour", str(cast_wrong.slice(0, 3)))
	_ok("LP4", came_back > 0 and still.is_empty(), "who is found is back", "%d found, %d still called lost" % [came_back, still.size()])
	_ok("LP5", planted_tied > 0 and planted_stands == seen, "planted: a list that finds nobody lets them stand there", "%d ties, %d of %d casts" % [planted_tied, planted_stands, seen])
	print("\nLOST PEOPLE: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


## The openings that would tie a new person of town `sid` to `p`: by background, and by name as the wizard's own choice.
func _ties(ch: Object, sid: int, p: int, nm: String) -> Array:
	var out: Array = []
	for pr: Dictionary in preload("res://people/opening.gd").presets():
		for named: bool in [false, true]:
			var bg := {"id": String(pr["id"])}
			if named:
				bg["social_ties"] = [{"person_name": nm}]
			var t: Dictionary = preload("res://scenes/valley/journey_start.gd").resolve_opening_tie(ch, sid, 0, bg)
			if int(t.get("partner_id", 0)) == p:
				out.append("%s%s" % [pr["id"], ", by name" if named else ""])
	return out


## A made-up cast of one lost, one dead, one living and one nameless resident: who is left out, and what the day of the lost holds.
func _cast_right(ch: Object, p: int) -> bool:
	var there := 0
	for n: Dictionary in ch.call(&"get_notables", 0):
		if not LostPeople.ids(ch).has(int(n["id"])) and int(n["id"]) != p:
			there = int(n["id"])
			break
	var folk := [_resident("a", p), _resident("b", 1), _resident("c", there), _resident("d", 0)]
	var lost := LostPeople.of_cast(ch, folk)
	if lost != {"a": true, "b": true}:
		return false
	var st := {"lost": lost, "called": {"a": [[0, 24, "centre", "village_well"]]}}
	var a := CityDay.hours_of_day(folk[0], 0, {}, st)
	var c := CityDay.hours_of_day(folk[2], 2, {}, st)
	return a.size() == 24 and a.all(func(h: Array) -> bool: return h[0] == "lost") and c.all(func(h: Array) -> bool: return h[0] != "lost")


func _resident(id: String, person: int) -> Dictionary:
	return {"id": id, "person": person, "home": "h1", "work": "", "schedule": [[0, "home", "h1"], [8, "centre", "village_well"], [18, "home", "h1"]]}
