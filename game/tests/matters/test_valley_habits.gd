extends SceneTree
## Cloud MQ (SPEC_LEDGER G044): the quirks of the town's people, seen of an evening.
##   VH1  every quirk of the valley's cast has a habit with three things to say, and each of the cast has at least two that fit under their name
##   VH2  walked, the first evening: he goes past people and asks nobody; within the evening at least three do what they always do, each a
##        different quirk of their own, with its pose; planted: silence, as it was
##   VH3  each goes back to what they were doing; nobody twice an evening
##   godot --headless --path game --script res://tests/matters/test_valley_habits.gd

const LJ := preload("res://tests/life/life_journey.gd")

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(800)])


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await _run()
	Engine.time_scale = 1.0
	print("VALLEY HABITS: %d/%d passed" % [_checks - _failed, _checks])
	quit(1 if _failed > 0 else 0)


func _run() -> void:
	var j := await LJ.begin(self, "habits")
	if not bool(j.ok):
		_ok("VH1", false, "New Journey", j.error)
		return
	var v: LivingValley = j.v
	for _i in 20:
		await process_frame
	var res := v.ai_director.residents
	var poor: Array = []
	var kinds := {}
	for a: ValleyResidents.Agent in res.agents:
		var npc := v.session.deeds.person_by_key(a.key)
		if npc == 0:
			continue
		var h := ValleyHabits.habit_of(v.session, npc)
		var first := String(v.session.deeds.store.first_name(npc))
		kinds[h.get("quirk", "-")] = true
		if h.is_empty() or (h["says"] as Array).size() != 3 or (h["says"] as Array).filter(func(l: String) -> bool: return ("%s: %s" % [first, l]).length() <= 48).size() < 2:
			poor.append([a.key, h.get("quirk", "none")])
	_ok("VH1", poor.is_empty() and kinds.size() >= 10, "every one of the cast has a habit of their own", [poor, kinds.keys()])

	var vh := ValleyLife.of(v).provider("habits") as ValleyHabits
	ValleyHabits.planted_silent = true
	v.living_clock.advance_minutes(posmod(18 * 60 - int(v.session.chronicle.call(&"get_tick")), 1440))
	v.atmosphere_rig.set_hour(18.0, true)
	v.living_clock.flush_jobs()
	Engine.time_scale = 4.0
	var posed: Array = []
	var walk := func(secs: float, want: int) -> void:
		var t := 0.0
		var k := 0
		while t < secs and vh.log.size() < want:
			var who: Array = res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase == ValleyResidents.PH_AT and a.age != "child")
			if not who.is_empty():
				LJ.stand(v, (who[k % who.size()] as ValleyResidents.Agent).pos + Vector3(3.5, 0.0, 0.0))      # past them; no key, no word
			k += 1
			for _i in 30:
				await process_frame
				t += minf(0.25, v.get_process_delta_time())
				if not vh._doing.is_empty() and (posed.is_empty() or posed[-1][0] != vh._doing["key"]):
					posed.append([vh._doing["key"], String(res.agent(String(vh._doing["key"])).pose_kind)])
	await walk.call(25.0, 99)
	var silent := vh.log.size()
	ValleyHabits.planted_silent = false
	await walk.call(240.0, 4)
	var quirks := {}
	var keys := {}
	for l: Dictionary in vh.log:
		quirks[l["quirk"]] = true
		keys[l["key"]] = true
	_ok("VH2", silent == 0 and vh.log.size() >= 3 and quirks.size() >= 3 and keys.size() == vh.log.size() and posed.all(func(p: Array) -> bool: return vh.log.any(func(l: Dictionary) -> bool: return l["key"] == p[0] and l["pose"] == p[1])),
		"one evening, nobody asked: at least three show who they are", [silent, vh.log.map(func(l: Dictionary) -> String: return "%s (%s): %s" % [l["key"], l["pose"], l["line"]]), posed])
	for _i in 200:
		await process_frame
	_ok("VH3", vh._doing.is_empty() and not res.external_hold.values().any(func(h: Variant) -> bool: return h is Dictionary and (h as Dictionary).has("habits")), "and each goes back to the evening they were having", res.external_hold)
	await LJ.finish(self, j)
