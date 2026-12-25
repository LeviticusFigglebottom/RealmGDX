extends SceneTree
## Cloud MQ (SPEC_LEDGER A74): the day after, somebody he did not ask names what he did.
##   VN1  a line for every deed the valley records, and each fits a caption under a first name; planted: a kind without words is seen
##   VN2  ten seeds, without a scene: the crag's captain fallen on the first evening is his open deed the next day, and not the same day; a secret one never
##   VN3  walked: grain given and the crag's captain slain on the first evening; next morning he crosses the square and speaks to nobody:
##        both are named, by people of the town, truly, once; planted: silence, nobody says anything
##   VN4  saved and loaded: it is not said again
##   godot --headless --path game --script res://tests/matters/test_valley_named.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(700)])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await _run()
	Engine.time_scale = 1.0
	print("VALLEY NAMED: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _run() -> void:
	var lines: Dictionary = TownMatters.data()["named"]
	var long: Array = []
	for k: String in lines:
		if k != "doc":
			for l: String in lines[k]:
				if ("Torwald: " + l).length() > 48:
					long.append(l)
	var unsaid := ["Kill", "Gift", "Theft", "Arson", "Assault", "Trade", "Lie", "Free", "Vandalism"].filter(func(k: String) -> bool: return not lines.has(k))
	_ok("VN1", long.is_empty() and unsaid == ["Vandalism"], "words for what the valley records, short enough to be heard", [long, unsaid])

	var good := 0
	var early := 0
	var secret := 0
	for sd in range(1, 11):
		var s := ValleySession.new()
		s.boot({"seed": sd, "preset": "old_empire", "player_slots": [0], "opening_start": true})
		s.deeds.ensure()
		s.deeds.join_slot(0)
		s.deeds.bandit_slain(0, ValleyDeeds.CAPTAIN_KEY, Vector3(40, 0, 90))
		early += ValleyNamed.open_deeds(s, 0).size()
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 1440)
		s.deeds.sync()
		var od := ValleyNamed.open_deeds(s, 0)
		if od.size() == 1 and ValleyNamed.line_for(s, od[0], s.deeds.person_by_key("orin_forge")) != "":
			good += 1
			var ev: Dictionary = s.deeds.store.events[int(od[0]["event"])]
			ev["flags"] = int(ev["flags"]) | PeopleEnums.E_SECRET
			secret += ValleyNamed.open_deeds(s, 0).size()
		s.release()
	_ok("VN2", good == 10 and early == 0 and secret == 0, "ten seeds: named the next day, not the same, and never a secret", [good, early, secret])

	var j := await LJ.begin(self, "named")
	if not bool(j.ok):
		_ok("VN3", false, "New Journey", j.error)
		return
	var v: LivingValley = j.v
	var slot := v.local_slot
	for _i in 20:
		await process_frame
	v.session.deeds._pack_adjust(slot, 0, 2, "", "")
	var by: ValleyResidents.Agent = v.ai_director.residents.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase == ValleyResidents.PH_AT and a.age != "child")[0]
	v.session.deeds.deliver_grain(slot, by.pos + Vector3(1.5, 0.0, 0.0), v.deeds_presenter.observers())          # somebody of the town sees it
	v.session.deeds.bandit_slain(slot, ValleyDeeds.CAPTAIN_KEY, Vector3(40, 0, 90))
	var vn := ValleyLife.of(v).provider("named") as ValleyNamed
	ValleyNamed.planted_silent = true
	v.living_clock.advance_minutes(posmod(9 * 60 - int(v.session.chronicle.call(&"get_tick")), 1440))
	v.atmosphere_rig.set_hour(9.0, true)
	v.living_clock.flush_jobs()
	Engine.time_scale = 4.0
	var gate := v.ai_director.residents.gate
	var walk := func(secs: float) -> void:
		var t := 0.0
		var k := 0
		while t < secs and vn.log.size() < 2:
			var who: Array = v.ai_director.residents.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase == ValleyResidents.PH_AT and a.age != "child")
			if who.is_empty():
				await process_frame
				t += 0.1
				continue
			await LJ.walk_to(self, v, (who[k % who.size()] as ValleyResidents.Agent).pos, 4.0)      # past them; no key, no word
			k += 1
			for _i in 40:
				await process_frame
				t += minf(0.25, v.get_process_delta_time())
	await walk.call(20.0)
	var silent := vn.log.size()
	ValleyNamed.planted_silent = false
	await walk.call(200.0)
	var heard: Array = gate.log.filter(func(r: Dictionary) -> bool: return vn.log.any(func(l: Dictionary) -> bool: return l["line"] == r["text"])).map(func(r: Dictionary) -> String: return "%s: %s" % [r["speaker"], r["text"]])
	var evs: Array = vn.log.map(func(l: Dictionary) -> int: return l["event"])
	_ok("VN3", silent == 0 and vn.log.size() == 2 and evs[0] != evs[1] and heard.size() == 2 and " ".join(heard).contains("Gorm") and (" ".join(heard).contains("grain") or " ".join(heard).contains("sacks")),
		"the next morning two people name what he did, unasked", [silent, heard, vn.log])

	v.action_quick_save(true)
	TownMatters.of(v.session).named = {}
	v.action_quick_load(true)
	for _i in 10:
		await process_frame
	_ok("VN4", ValleyNamed.open_deeds(v.session, slot).is_empty() and TownMatters.of(v.session).named.get(str(slot), []) == evs, "not said twice, through a save", TownMatters.of(v.session).named)
	await LJ.finish(self, j)
