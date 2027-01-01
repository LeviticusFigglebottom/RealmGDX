extends SceneTree
## Cloud U: how a siege ended is told as the Chronicle has it. A realm that holds all its land allows storms a town and leaves it (EK_SACKED, the
## owner stays), and whoever stood in that town read "the siege is lifted".
##   SK1  stormed and left: he is told it was sacked, and by whom; a house burns, the larders are as empty as after a fall
##   SK2  controls: taken is told as taken, raised as raised
##   SK3  sacked while another host still lies before it: told at once, the siege goes on, and its end remembers it
##   SK4  a sack of another town, or one from before this siege, is not his
##   SK5  through a save's JSON the record stands, and a sack is told once
##   SK1p planted: without the look into the Chronicle a sacked town is told as a siege lifted
##   godot --headless --path game --script res://tests/war/test_siege_sack.gd

const E := preload("res://people/people_enums.gd")
const TOWN := 7
const OURS := 1
const THEIRS := 2
const THIRD := 3

var _n := 0
var _fails := 0


class Chron extends RefCounted:
	var tick := 14400
	var owner := OURS
	var besieger := 50
	var events: Array = []

	func get_tick() -> int:
		return tick

	func players() -> Array:
		return []

	func event_count() -> int:
		return events.size()

	func events_since(i: int, _least: float, _major: bool) -> Array:
		return events.slice(i)

	func get_settlements() -> Array:
		return [{"id": TOWN, "owner": owner, "x": 0, "z": 0, "besieged": besieger != 0, "besieger": besieger, "siege_progress": 0.95}]

	func get_parties() -> Array:
		return [{"id": 50, "kind": "army", "owner": THEIRS, "goal": TOWN, "x": 100, "z": 0, "troops": 900}]

	func get_realms() -> Array:
		return [{"id": OURS, "name": "the Home Realm"}, {"id": THEIRS, "name": "the Hill Realm"}, {"id": THIRD, "name": "the Sea Realm"}]

	func sack(place: int, by: int, at := -1) -> void:
		events.append({"kind": E.EVENT_KINDS.find(&"Sacked"), "place": place, "tick": tick if at < 0 else at, "realms": PackedInt64Array([by, OURS])})


class Sess extends RefCounted:
	var chronicle: Object = null
	var active_settlement_id := TOWN
	var surfaces: Object = null
	var deeds: Object = null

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


## A siege begun: [siege node, session, chronicle].
func _siege() -> Array:
	var h := Host.new()
	var s := Sess.new()
	s.chronicle = Chron.new()
	h.session = s
	root.add_child(h)
	var vs := ValleySiege.of(h)
	vs.auto_tick = false
	vs._poll(s)
	(s.chronicle as Chron).tick += 1440
	return [vs, s, s.chronicle, h]


func _over(r: Array) -> Dictionary:
	(r[0] as ValleySiege)._poll(r[1])
	return ValleySiege.aftermath(r[1], TOWN)


func _run() -> void:
	var r := _siege()
	(r[2] as Chron).sack(TOWN, THEIRS)
	(r[2] as Chron).besieger = 0
	var a := _over(r)
	var said := String((r[0] as ValleySiege).caption_log.back())
	_ok("SK1", String(a.get("outcome", "")) == "sacked" and said.contains("sacked") and said.contains("the Hill Realm") and int(a.severity_bp) >= 6000
		and ValleySiege.burnt_sites(r[1], TOWN).size() == 1, "stormed and left: told so, by whom, and it shows", "%s; %s" % [said, str(a)])
	(r[3] as Node).free()

	var ends: Array = []
	for taken: bool in [true, false]:
		r = _siege()
		(r[2] as Chron).besieger = 0
		if taken:
			(r[2] as Chron).owner = THEIRS
		a = _over(r)
		ends.append([a.get("outcome", ""), (r[0] as ValleySiege).caption_log.back()])
		(r[3] as Node).free()
	_ok("SK2", ends[0][0] == "taken" and String(ends[0][1]).contains("has fallen") and ends[1][0] == "raised" and String(ends[1][1]).contains("lifted"), "taken is taken, lifted is lifted", str(ends))

	r = _siege()
	var vs: ValleySiege = r[0]
	(r[2] as Chron).sack(TOWN, THIRD)
	vs._poll(r[1])
	var at_once := String(vs.caption_log.back())
	var goes_on := vs.is_besieged() and int(vs.state().siege.breaches) == 1
	var told := vs.caption_log.size()
	var st := ValleySiege.state_of(r[1])
	var back: Dictionary = JSON.parse_string(JSON.stringify(st.save_shared_dict()))
	var loaded := bool(st.load_shared_dict(back).ok)
	vs._poll(r[1])
	_ok("SK5", loaded and vs.caption_log.size() == told and int(vs.state().siege.get("sacked", 0)) == THIRD and int(vs.state().siege.breaches) == 1, "saved and loaded, and told once", str(vs.state().siege))
	(r[2] as Chron).besieger = 0
	a = _over(r)
	_ok("SK3", at_once.contains("over the walls") and at_once.contains("the Sea Realm") and goes_on and String(a.get("outcome", "")) == "sacked" and String(vs.caption_log.back()).contains("the Sea Realm"),
		"another host still before it: told at once, and remembered at the end", "%s | %s" % [at_once, vs.caption_log.back()])
	(r[3] as Node).free()

	r = _siege()
	(r[2] as Chron).sack(TOWN + 1, THEIRS)
	(r[2] as Chron).sack(TOWN, THEIRS, 0)
	(r[2] as Chron).besieger = 0
	a = _over(r)
	_ok("SK4", String(a.get("outcome", "")) != "sacked", "another town's sack and an old one are not his", str(a.get("outcome", "")))
	(r[3] as Node).free()

	ValleySiege.planted_no_sack = true
	r = _siege()
	(r[2] as Chron).sack(TOWN, THEIRS)
	(r[2] as Chron).besieger = 0
	a = _over(r)
	ValleySiege.planted_no_sack = false
	_ok("SK1p", String(a.get("outcome", "")) != "sacked" and String((r[0] as ValleySiege).caption_log.back()).contains("lifted"), "planted: unread, it is told as lifted", str((r[0] as ValleySiege).caption_log.back()))
	(r[3] as Node).free()
	print("SIEGE SACK: %d/%d passed" % [_n - _fails, _n])
	quit(1 if _fails > 0 else 0)
