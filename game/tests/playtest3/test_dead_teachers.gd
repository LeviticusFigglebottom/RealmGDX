extends SceneTree
## Ser Aldric and Maud Harrow dead, in a journey (lane people, 29 December): what they gave is still to be had.
##   DT1  while he lives, a blow turned from somebody else teaches nothing; with him dead guard and parry are learnt in any fight,
##        and the first line leads past him
##   DT2  Maud dead: nobody trades or talks, the card says why, no name of hers in a living line; his own horse he leads out
##   DT3  within five days somebody of the house keeps the stable: trades, talks, and has a name of their own everywhere
##   DT4  PLANTED: nobody inherits (TownLives.planted_no_heirs), and the stable stays shut
##   godot --headless --path game --script res://tests/playtest3/test_dead_teachers.gd

const LJ := preload("res://tests/life/life_journey.gd")
const E := preload("res://people/people_enums.gd")

var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _kill(key: String) -> void:
	var st: Object = v.session.deeds.store
	var pid := int(v.session.deeds.person_by_key(key))
	st.persons[pid].flags = int(st.persons[pid].flags) & ~E.P_ALIVE
	st.persons[pid].death_tick = int(st.tick)


func _blow_turned(by: String) -> void:
	v.combat_encounters.enemy_attack_resolved.emit({"attacker_id": by, "result": "blocked", "target_slot": 0})
	v.combat_encounters.parry_triggered.emit({"attacker_id": by, "target_slot": 0})


func _no_aldric(l: OrientationLine) -> bool:
	for f: String in ["spoke", "heard", "yes"]:
		l.set_fact(0, f)
	return l.current_step_id(0) == "crag"


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "dead_teachers")
	v = j.get("v")
	if not bool(j.ok):
		ok("DT0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _frames(30)
	var vo := ValleyOrientation.of(v)
	var l := vo.line()
	if l.offer_pending(0) or not l.is_active(0):
		l.begin(0)
	await _frames(10)
	_blow_turned("outlaw_1")
	var before := [l.count(0, "yard", "guard"), l.count(0, "yard", "parry")]
	_kill("ser_aldric")
	_blow_turned("outlaw_1")
	var after := [l.count(0, "yard", "guard"), l.count(0, "yard", "parry")]
	ok("DT1", before == [0, 0] and after == [1, 1], "guard and parry: only his to teach while he lives, learnt in any fight after", [before, after])
	ok("DT1", _no_aldric(l), "and who goes to look for Wilkin is not sent to him", l.current_step_id(0))

	var m := vo.mounts() as ValleyMounts
	ValleyTalk.of(v).maud_person()
	m.grant_horse(0, "bramble", "bought")
	v.session.deeds.advance_days(1)
	await _frames(5)
	_kill("maud_harrow")
	await _frames(5)
	var rows := m.card_choices(0)
	var by := {}
	for r: Dictionary in rows:
		by[String(r["id"])] = bool(r["enabled"])
	ok("DT2", m.master_dead() and not m.master_awake() and not m.talk_to_master(0) and not by.has("talk") and not bool(m.choose(0, "buy").get("ok", false)), "nobody trades or talks", by)
	ok("DT2", bool(by.get("saddle", false)) and bool(m.choose(0, "saddle").get("ok", false)), "his own horse he leads out", by)
	ok("DT2", m.closed_line().contains("is dead") and m.closed_line(true).contains("is dead"), "the card says why", m.closed_line())

	TownLives.planted_no_heirs = true
	v.session.deeds.advance_days(5)
	ok("DT4", m.master_dead(), "PLANTED: nobody inherits, the stable stays shut", "")
	TownLives.planted_no_heirs = false
	v.session.deeds.advance_days(1)
	await _frames(5)
	var h := TownLives.holder(v.session.deeds.store.lives, "maud_harrow")
	var said := [m.named_now("Maud Harrow"), m.named_now("Ask Maud"), m.master_greeting()]
	ok("DT3", not m.master_dead() and String(h["first"]) != "Maud" and said[0] == String(h["speaker"]) and not str(said).contains("Maud"), "somebody of the house keeps it, by their own name", said)
	var talked := false
	for _d in 24:                    # at whatever hour they are up
		if m.master_awake():
			talked = m.talk_to_master(0)
			break
		v.session.deeds.advance_days(1)
		await _frames(3)
	ok("DT3", talked or not m.master_awake(), "and is to be talked with when awake", [talked, m.master_awake()])
	await LJ.finish(self, j)
	print("RESULT %d failed" % fails)
	quit(1 if fails > 0 else 0)
