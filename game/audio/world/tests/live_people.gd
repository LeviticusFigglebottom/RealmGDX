extends SceneTree
## A real valley with the people's layer, by the clock: what was heard, how often, how many voices, what it cost. Not in the
## CI (it takes the whole valley); REALM_WORLD_SOUND=1.
##   godot --headless --path game --script res://audio/world/tests/live_people.gd

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var v: LivingValley
var pv: Node
var bad := 0


func _initialize() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _hour(h: float) -> void:
	v.session.weather_sim.hour = int(h)
	v.session.weather_sim.minute = int(fposmod(h * 60.0, 60.0))
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set(&"hour_of_day", h)
	if v.ai_director != null and v.ai_director.clock != null:
		v.ai_director.clock.set_minute(h * 60.0)


func _tell(name: String, n0: int, t0: float) -> Dictionary:
	var by := {}
	for r: Dictionary in pv.said.slice(n0):
		var k := "%s %s" % [r["cls"], r["base"]]
		by[k] = int(by.get(k, 0)) + 1
	print("PEOPLE (hour %.2f, %s)" % [pv.facts.hour, pv.facts.row()])
	print("PEOPLE %s: %d sounds in %.0f s; %s\n   loops %s | %s; folk %d near %d; towns %d works %d hosts %d; %s" % [name, pv.said.size() - n0, pv.now - t0, by, pv._loops[0]["cue"], pv._loops[1]["cue"],
		pv.ears.folk.size(), pv.ears.folk_n, pv.ears.towns.size(), pv.ears.works.size(), pv.ears.hosts.size(), pv.row()])
	return by


func _want(ok: bool, what: String) -> void:
	bad += 0 if ok else 1
	print("PEOPLE %s %s" % ["ok  " if ok else "FAIL", what])


func _stay(name: String, at: Vector3, h: float, sec: float) -> Dictionary:
	_hour(h)
	LJ.stand(v, at)
	await p.idle(2.0)
	pv.said.clear()
	var t0: float = pv.now
	await p.idle(sec)
	return _tell(name, 0, t0)


func _run() -> void:
	p = QP.new(self, "live_people")
	if not await p.boot(false, "old_empire", 11):
		quit(1)
		return
	v = p.v
	pv = WorldSound.of(v).layer(&"people") if WorldSound.of(v) != null else null
	_want(pv != null and v.audio_bridge.people == pv, "the layer stands in the live valley")
	v.set_live_weather("clear")
	var t := Time.get_ticks_msec()
	while not pv.is_loaded() and Time.get_ticks_msec() - t < 30000:
		await process_frame
	_want(pv.is_loaded() and pv._streams.size() > 600, "%d files read by the loader's threads" % pv._streams.size())
	var green: Vector3 = v.world.world_pos(Vector3(v.world.anchors["green_centre"]))
	var b := await _stay("forge, 10:00", v.world.smithy_pos + Vector3(0, 0, 4.5), 10.0, 25.0)
	_want(int(b.get("tool pe_tool_anvil", 0)) >= 5, "the smith's hammer is heard at the forge")
	await _stay("green, before noon", green, 11.9, 6.0)
	_hour(12.05)                                       # (headless the clock stands still between the steps of a test)
	pv.said.clear()
	var tn: float = pv.now
	await p.idle(20.0)
	b = _tell("green, at noon", 0, tn)
	_want(b.keys().any(func(k: String) -> bool: return k.begins_with("bell")), "the noon bell")
	pv.said.clear()
	var t0: float = pv.now
	await p.walk_keys(green + Vector3(16, 0, 10), 1.5, 10.0, false)
	b = _tell("walking over the green", 0, t0)
	_want(b.keys().any(func(k: String) -> bool: return k.begins_with("hero_step pe_step")), "his own steps")
	b = await _stay("inn door, 20:00", v.world.world_pos(Vector3(v.world.anchors.tavern_door)), 20.0, 20.0)
	b = await _stay("green, 02:00", green, 2.0, 30.0)
	_want(pv.said.size() < 40, "the night is quiet (%d sounds in 30 s)" % pv.said.size())
	var crowd := SettlementTalk.crowd_of(v)
	print("PEOPLE region %s, settlements %s" % [v.world.region != null, crowd.towns.size() if crowd != null else -1])
	if crowd != null and not crowd.towns.is_empty():
		var best: SettlementCrowd.Town = crowd.towns[0]
		for tw: SettlementCrowd.Town in crowd.towns:
			if (tw.rec.get("buildings", []) as Array).size() > (best.rec.get("buildings", []) as Array).size():
				best = tw
		var at: Vector2 = best.rec["pos"]
		print("PEOPLE largest settlement %s tier %s, %d buildings: %s" % [best.rec.get("id"), best.rec.get("tier"), (best.rec["buildings"] as Array).size(), PeopleEars._belfry(best.rec, pv.cfg["bells"], 0.0)])
		b = await _stay("that settlement, 10:00", Vector3(at.x + 3.0, 0, at.y + 3.0), 10.0, 45.0)
		_want(b.keys().any(func(k: String) -> bool: return k.begins_with("step") or k.begins_with("voice") or k.begins_with("work")) or String(pv._loops[0]["cue"]) != "", "the settlement is heard to live")
	_hour(11.0)
	var crag: Vector3 = v.world.watchtower_pos
	LJ.stand(v, Vector3(crag.x + 9.0, 0, crag.z))
	await p.idle(1.0)
	pv.said.clear()
	t0 = pv.now
	for i in 2:
		await p.fight(25.0, "outlaws")
	b = _tell("a fight at the crag", 0, t0)
	_want(b.keys().any(func(k: String) -> bool: return k.begins_with("blow pe_")), "blows, by what they struck")
	LJ.stand(v, green)
	await p.idle(2.0)
	var sg: Object = v.get_node_or_null(^"ValleySiege")
	if sg != null:
		if not bool((sg.call(&"force") as Dictionary).get("ok", false)):      # no enemy host in this young world: one is told
			sg.call(&"begin", v.session, int(v.session.active_settlement_id), 0, 3, 1, Vector2(1, 0), true)
		pv.said.clear()
		t0 = pv.now
		await p.idle(40.0)
		b = _tell("a siege begins", 0, t0)
		_want(b.keys().any(func(k: String) -> bool: return k.begins_with("bell pe_bell")) and b.keys().any(func(k: String) -> bool: return k.begins_with("horn")), "the siege bell and the besiegers' horn")
	var us: PackedInt64Array = []
	for i in 600:
		await process_frame
		var t1 := Time.get_ticks_usec()
		pv.tick(0.0, pv.facts)
		us.append(Time.get_ticks_usec() - t1)
	us.sort()
	var t2 := Time.get_ticks_usec()
	for i in 40:
		pv.ears.read(v, pv.facts, pv.cfg)
	print("PEOPLE cost: a frame median %d us, 99 of 100 %d us; the look round (5 a second) %.0f us on average" % [us[300], us[594], (Time.get_ticks_usec() - t2) / 40.0])
	for c: Dictionary in pv.captions:
		print("PEOPLE caption ", c)
	print("PEOPLE script errors %d %s" % [p.trap.count, str(p.trap.lines.slice(0, 8))])
	_want(p.trap.count == 0, "no script error")
	print("LIVE PEOPLE: %d failed" % bad)
	await p.finish()
	quit(1 if bad > 0 else 0)
