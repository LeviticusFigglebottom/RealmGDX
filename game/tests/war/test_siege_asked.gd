extends SceneTree
## Cloud U: a siege by the one standard for every quest, its book without a scene (played by keys: test_siege_asked_live).
##   SA1  how many days the town has is the Chronicle's own pace; a fight that sets the host back gives days; before six hours nobody can tell
##   SA2  his hand given, the journal has who, why, how big, the day and what comes of it if nobody does anything; nothing pops up for it
##   SA3  the day's wall held, the aim is tomorrow's
##   SA4  the host goes: told once, by the journal; the serjeant waits three days to say what it was worth, and says it by what he did
##   SA5  nobody who did nothing is thanked, nobody who went at the walls, and nobody in a town that fell
##   SA6  another siege of the same town begins with an empty record; a save's JSON keeps this one
##   SA7  a host the herald has already told him of is not told again; without the herald it is
##   planted: no day in the record; the end told by notice as well; the host told twice
##   godot --headless --path game --script res://tests/war/test_siege_asked.gd

const TOWN := 7
const OURS := 1
const THEIRS := 2
const DAY := 1440

var _n := 0
var _fails := 0


class Chron extends RefCounted:
	var tick := 14400
	var owner := OURS
	var besieger := 50
	var done := 0.0

	func get_tick() -> int:
		return tick

	func event_count() -> int:
		return 0

	func events_since(_i: int, _least: float, _major: bool) -> Array:
		return []

	func get_settlements() -> Array:
		return [{"id": TOWN, "owner": owner, "x": 0, "z": 0, "besieged": besieger != 0, "besieger": besieger, "siege_progress": done}]

	func get_parties() -> Array:
		return [{"id": 50, "kind": "army", "owner": THEIRS, "goal": TOWN, "x": 100, "z": 0, "troops": 900}]

	func get_realms() -> Array:
		return [{"id": OURS, "name": "the Home Realm"}, {"id": THEIRS, "name": "the Hill Realm"}]


class Herald extends RefCounted:
	var proclaimed := {}


class Sess extends RefCounted:
	var chronicle: Object = null
	var active_settlement_id := TOWN
	var surfaces: Object = null
	var deeds: Object = null
	var quest_log := PlayerQuestLog.new()
	var realm_watch := Herald.new()

	func settlement_name(_sid: int) -> String:
		return "Stowe"

	func sync_all() -> void:
		pass


class Host extends Node:
	var session: Object = null


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_n += 1
	_fails += int(not good)
	print("%s %s %s%s" % ["PASS" if good else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


var pops: Array = []


## A siege begun and looked at: [siege, session, chronicle, host].
func _siege(heralded := false) -> Array:
	var h := Host.new()
	var s := Sess.new()
	s.chronicle = Chron.new()
	if heralded:
		s.realm_watch.proclaimed["siege|%d|50" % TOWN] = 1
	h.session = s
	root.add_child(h)
	pops = []
	s.quest_log.told.connect(func(_sl: int, kind: StringName, _e: Dictionary, text: String) -> void: pops.append([kind, text]))
	var vs := ValleySiege.of(h)
	vs.auto_tick = false
	vs._poll(s)
	vs._poll(s)
	return [vs, s, s.chronicle, h]


func _hours(r: Array, n: int, a_day: float) -> void:
	for _i in n:
		(r[2] as Chron).tick += 60
		(r[2] as Chron).done += a_day / 24.0
		(r[0] as ValleySiege)._poll(r[1])


func _task(r: Array) -> Dictionary:
	var l := (r[1] as Sess).quest_log.tasks(0, (r[2] as Chron).tick / DAY)
	return l[0] if not l.is_empty() else {}


## The host goes, or holds the town.
func _end(r: Array, taken := false) -> void:
	(r[2] as Chron).besieger = 0
	(r[2] as Chron).owner = THEIRS if taken else OURS
	(r[0] as ValleySiege)._poll(r[1])


func _run() -> void:
	var r := _siege()
	var vs: ValleySiege = r[0]
	var sg: Dictionary = vs.state().siege
	_hours(r, 4, 0.1)
	var early := SiegeWatch.days_left(sg)
	_hours(r, 20, 0.1)
	var left := SiegeWatch.days_left(sg)
	(r[2] as Chron).done = 0.02                       # a day's fight has thrown them back
	vs._poll(r[1])
	var back := SiegeWatch.days_left(sg)
	_ok("SA1", early == -1 and left == 9 and back == 10, "the days left are the Chronicle's pace, and a wall that held gives days", "%d, %d, %d" % [early, left, back])

	vs.asks.count(0, "stood")
	vs.asks.take(0)
	var t := _task(r)
	var today := (r[2] as Chron).tick / DAY
	var whole := func(x: Dictionary) -> bool: return String(x.get("who", "")) != "" and String(x.get("why", "")).contains("Stowe") and int(x.get("scale", -1)) == PlayerQuestLog.SCALE_TOWN and int(x.get("due", -1)) == today + 10 and String(x.get("if_late", "")) != "" and String(x.get("aim", "")).contains("Stowe")
	_ok("SA2", whole.call(t) and pops.is_empty(), "the journal has who, why, how big, by when and what else; nothing pops up", "%s; %s" % [str(t), str(pops)])
	SiegeWatch.planted = "no_day"
	vs.asks.refresh(0)
	_ok("SA2p", not whole.call(_task(r)), "planted: without the day the row is red")
	SiegeWatch.planted = ""

	sg["assault_day"] = today
	vs.asks.refresh(0)
	var aim1 := String(_task(r)["aim"])
	(r[2] as Chron).tick += DAY
	vs._poll(r[1])
	var aim2 := String(_task(r)["aim"])
	_ok("SA3", aim1.contains("tomorrow") and not aim2.contains("tomorrow"), "held today, the aim is tomorrow's; tomorrow it is the day's", "%s | %s" % [aim1, aim2])

	vs.asks.count(0, "held")
	var said := vs.caption_log.size()
	_end(r)
	var told := vs.caption_log.slice(said)
	var words := vs.asks.thanks(0)
	var owed := vs.asks.owes(0)
	var kept := JSON.stringify(vs.state().to_dict(0))
	var st := ValleySiege.State.new()
	st.from_dict(0, JSON.parse_string(kept))
	(r[2] as Chron).tick += SiegeWatch.FAREWELL_DAYS * DAY
	_ok("SA4", pops.size() == 1 and pops[0][0] == &"done" and told == [""].slice(0, told.size()) and owed and not vs.asks.owes(0) and words.contains("threw them off") and words.contains("gone"),
		"told once, by the journal; the serjeant waits three days and says what was done", "%s; %s; %s" % [str(pops), str(told), words])
	_ok("SA6", JSON.stringify(st.to_dict(0)) == kept, "a save's JSON keeps what he is owed", kept)
	(r[2] as Chron).besieger = 50
	vs._poll(r[1])
	_ok("SA6", int(vs.asks.mine(0).w_held) == 0 and not vs.asks.helped(0), "the next siege begins with an empty record")
	(r[3] as Node).free()

	SiegeWatch.planted = "twice"
	r = _siege()
	vs = r[0]
	vs.asks.count(0, "stood")
	vs.asks.take(0)
	said = vs.caption_log.size()
	_end(r)
	_ok("SA4p", pops.size() == 1 and not vs.caption_log.slice(said).filter(func(x: String) -> bool: return x != "").is_empty(), "planted: told by notice as well, which the row would catch", str(vs.caption_log.slice(said)))
	SiegeWatch.planted = ""
	(r[3] as Node).free()

	var thanked: Array = []
	for how: String in ["idle", "foe", "fell"]:
		r = _siege()
		vs = r[0]
		vs.asks.mine(0)
		if how != "idle":
			vs.asks.count(0, "stood")
			vs.asks.take(0)
		if how == "foe":
			vs.asks.count(0, "foe")
		_end(r, how == "fell")
		thanked.append(vs.asks.owes(0))
		if how == "fell":
			thanked.append(pops.size() == 1 and pops[0][0] == &"lost")
		if how == "idle":
			thanked.append(String(vs.caption_log.back()).contains("lifted"))
		(r[3] as Node).free()
	_ok("SA5", thanked == [false, true, false, false, true], "no thanks for nothing, for storming the walls, or in a fallen town; who did nothing still reads that it is over", str(thanked))

	var n: Array = []
	for how: Array in [[true, false], [false, false], [true, true]]:
		ValleySiege.planted_told_twice = how[1]
		r = _siege(how[0])
		n.append((r[0] as ValleySiege).caption_log.size())
		(r[3] as Node).free()
	ValleySiege.planted_told_twice = false
	_ok("SA7", n == [0, 1, 1], "told by the herald it is not told again (planted: it is)", str(n))
	print("SIEGE ASKED: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
