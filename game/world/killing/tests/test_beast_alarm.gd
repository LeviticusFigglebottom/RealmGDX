extends SceneTree
## Cloud U: a beast of the wild among the houses of a village of the open country (New Journey, seed 5): BeastAlarm with WE's BeastFear.
##   BA1  PLANTED: nobody takes notice of a wolf ten metres off, as it was until 1 January
##   BA2  by day: whoever sees or hears it starts back, one cries out what it is, and they run behind doors; who is far off goes on with the day
##   BA3  the watch stands between it and the others, and keeps its eyes on it
##   BA4  a child goes with a grown one
##   BA5  PLANTED: they never come out. Then it is gone: they come out one after another and go back to their day
##   BA6  they tell of it: here, a day later in the next place, as a rumour; F5 and F9 keep that. Once a day, not once a head
##   BA7  by night: who sleeps sleeps on, and the lantern goes in with whoever carries it
##   BA8  what the look round costs with the place full of people
##   BA9  the same in Belorgard, before he leaves it: its people (ValleyResidents) start back, run, keep in, and come out again
## HARNESS: the wolf is set down (WildMonsters.raise_at) and kept awake; his health is kept up; hours pass by the call every wait ends in.
##   godot --headless --path game --script res://world/killing/tests/test_beast_alarm.gd      (BA_ONLY=home: BA9 alone, second by second)

const LC := preload("res://tests/life/life_country.gd")

var c: RefCounted = null
var lf: LandFighters = null
var rec: Dictionary = {}
var wolf: WildBestiary = null
var _n := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _wait(s: float) -> void:
	for _i in ceili(s * 60.0):
		await physics_frame
		c.v.player_actor.vitals.hp = c.v.player_actor.vitals.max_hp
		if wolf != null and is_instance_valid(wolf):
			for r: Dictionary in wolf.occupants:
				r.awake = true


func _out() -> Array:
	return lf.folk.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase in [&"at", &"walk"] and not lf.beasts.stirred.has(a.eid)) if lf.folk != null else []


## The one out of doors with the most of `want` about them.
func _thick(want: Callable) -> ValleyResidents.Agent:
	var best: ValleyResidents.Agent = null
	var most := -1
	for a: ValleyResidents.Agent in _out():
		var k := _out().filter(func(x: ValleyResidents.Agent) -> bool: return bool(want.call(x)) and x.pos.distance_to(a.pos) < 16.0).size()
		if k > most:
			most = k
			best = a
	return best


## A wolf `m` off `by`, in their sight where there is such a place.
func _set_down(by: Vector3, m := 10.0) -> bool:
	var w: ValleyWorld = c.v.world
	for sees: bool in [true, false]:
		for i in 16:
			var at := by + Vector3(cos(i * TAU / 16.0), 0.0, sin(i * TAU / 16.0)) * m
			at.y = w.ground_y_at(at.x, at.z)
			if not w.is_walkable(at) or sees and not BeastFear._seen(c.v, by, at):
				continue
			_n += 1
			wolf = w.wild_monsters.raise_at("wolf", 1, at, 9000 + _n)
			if wolf != null:
				for r: Dictionary in wolf.occupants:
					r.awake = true
				return true
	return false


func _gone() -> void:
	if wolf != null and is_instance_valid(wolf):
		c.v.world.wild_monsters.send_away(wolf)
	wolf = null


func _beast() -> Vector3:
	return wolf.cell_to_world(wolf.occupants[0].cell)


func _run() -> void:
	c = LC.new()
	await c.boot(self, "beast_alarm")
	if c.v == null:
		quit(1)
		return
	await c.pass_to_hour(10.5)
	await _belorgard()
	if OS.get_environment("BA_ONLY") == "home":
		quit(await c.end("BEAST ALARM"))
		return
	rec = c.nearest(["village", "town"])
	await c.into(rec)
	lf = c.v.land_fighters()
	await _wait(2.0)
	var p := _thick(func(_x: ValleyResidents.Agent) -> bool: return true)
	if not c.gate("BA0", p != null and _out().size() >= 5, "%s, people are about" % rec["name"], str(_out().size())):
		quit(await c.end("BEAST ALARM"))
		return
	# BA1
	BeastAlarm.planted_blind = true
	c.gate("BA1", _set_down(p.pos), "a wolf stands ten metres from %s" % p.speaker)
	await _wait(3.0)
	c.gate("BA1", lf.beasts.stirred.is_empty() and lf.runs.is_empty(), "planted: nobody takes notice")
	_gone()
	BeastAlarm.planted_blind = false
	await _wait(1.0)
	# BA2, BA3, BA8
	p = _thick(func(_x: ValleyResidents.Agent) -> bool: return true)
	_set_down(p.pos)
	print("INFO who is near it: %s" % str(_who_sees(_out())))
	var at := _beast()
	var far: Array = _out().filter(func(a: ValleyResidents.Agent) -> bool: return a.pos.distance_to(at) > 45.0).map(func(a: ValleyResidents.Agent) -> int: return a.eid)
	var fears := {}
	var starts := 0
	var costs: Array[int] = []
	var nearest_far := INF
	var stood := {}
	var in_by := -1.0
	for i in 60 * 25:
		await _wait(1.0 / 60.0)
		if costs.is_empty() or costs[-1] != lf.beasts.cost_us:
			costs.append(lf.beasts.cost_us)
		for x: Dictionary in lf.beasts.stirred.values():
			var a: ValleyResidents.Agent = x["a"]
			if StringName(x.get("fear", &"")) != &"":
				fears[x["fear"]] = true                  # (headless has no bodies: what their animator is told; FearActs draws it)
			if String(x["st"]) == "start" and not x.has("seen"):
				x["seen"] = true
				starts += 1
				if far.has(a.eid):
					nearest_far = minf(nearest_far, a.pos.distance_to(_beast()))
			if String(x["st"]) == "stand" and not lf.runs.has(a.eid):
				var to := Vector2(_beast().x - a.pos.x, _beast().z - a.pos.z)
				stood[a.eid] = [to.length(), absf(wrapf(a.yaw - atan2(to.x, to.y), -PI, PI))]
		var runs: Array = lf.beasts.stirred.values().filter(func(x: Dictionary) -> bool: return String(x["does"]) == "run")
		if in_by < 0.0 and not runs.is_empty() and runs.all(func(x: Dictionary) -> bool: return String(x["st"]) == "in"):
			in_by = float(i) / 60.0
	var inside: Array = lf.beasts.stirred.values().filter(func(x: Dictionary) -> bool: return String(x["st"]) == "in")
	c.gate("BA2", starts >= 2 and fears.has(&"startled") and fears.has(&"flees"), "they start back and run", "%d startled, %s" % [starts, fears.keys()])
	c.gate("BA2", String(lf.beasts.last["cry"]).contains("olf"), "one cries out what it is", lf.beasts.last["cry"])
	c.gate("BA2", inside.size() >= 2 and in_by > 0.0, "they get behind doors", "%d in, the last after %.1f s" % [inside.size(), in_by])
	c.gate("BA2", inside.all(func(x: Dictionary) -> bool: return not (lf.folk.figures[(x["a"] as ValleyResidents.Agent).key] as SettlementCrowd.Agent).drawn), "nobody of them is seen in the lane")
	c.gate("BA2", nearest_far == INF or nearest_far <= 26.0, "who is far off goes on with the day", "%d were further than 45 m" % far.size())
	var guards: Array = lf.folk.agents.filter(func(a: ValleyResidents.Agent) -> bool: return lf._is_guard(a))
	print("INFO the watch: %s" % str(guards.map(func(a: ValleyResidents.Agent) -> String: return "%s %s %.0f m" % [a.speaker, a.phase, a.pos.distance_to(_beast())])))
	if stood.is_empty() and not guards.is_empty():      # the watch was elsewhere: one is brought within sight of it (HARNESS)
		var g: ValleyResidents.Agent = guards[0]
		var f: SettlementCrowd.Agent = lf.folk.figures[g.key]
		_gone()
		await _wait(float(BeastFear.num("clear_s")) + 20.0)
		if g.phase in [&"at", &"walk"]:
			_set_down(g.pos, 12.0)
			for _i in 60 * 12:
				await _wait(1.0 / 60.0)
				var x: Dictionary = lf.beasts.stirred.get(g.eid, {})
				if String(x.get("st", "")) == "stand" and not lf.runs.has(g.eid):
					var to := Vector2(_beast().x - g.pos.x, _beast().z - g.pos.z)
					stood[g.eid] = [to.length(), absf(wrapf(g.yaw - atan2(to.x, to.y), -PI, PI))]
		print("INFO the watchman %s: %s, held %s" % [g.speaker, str(lf.beasts.stirred.get(g.eid, {}).get("st", "none")), f.held])
	c.gate("BA3", not stood.is_empty() and stood.values().all(func(s: Array) -> bool: return s[0] > 2.0 and s[0] < 16.0 and s[1] < 0.6), "the watch stands up to it", str(stood))
	costs.sort()
	c.gate("BA8", costs[costs.size() / 2] < 1500, "the look round costs little", "half of them under %d us, the worst %d, the one cry %d; every %.2f s, %d people near" % [costs[costs.size() / 2], costs[-1], lf.beasts.cry_us, BeastAlarm.ASK_S, lf.folk.agents.size()])
	# BA5
	BeastAlarm.planted_stay_in = true
	_gone()
	await _wait(float(BeastFear.num("clear_s")) + 4.0)
	var held := lf.beasts.stirred.size()
	c.gate("BA5", held > 0, "planted: nobody comes out again", str(held))
	BeastAlarm.planted_stay_in = false
	var keys: Array = lf.beasts.stirred.values().map(func(x: Dictionary) -> String: return (x["a"] as ValleyResidents.Agent).key)
	var left: Array = []
	for i in 60 * 60:
		await _wait(1.0 / 60.0)
		if i % 30 == 0:
			left.append(lf.beasts.stirred.size())
		if lf.beasts.stirred.is_empty():
			break
	await _wait(2.0)
	var back: Array = keys.filter(func(k: String) -> bool:
		var f: SettlementCrowd.Agent = lf.folk.figures.get(k)
		return f != null and not f.held and not f.elsewhere)
	c.gate("BA5", lf.beasts.stirred.is_empty() and back.size() == keys.size(), "it is gone: they come out and go back to their day", "%d of %d, left %s, \"%s\"" % [back.size(), keys.size(), left.slice(0, 12), lf.beasts.last.get("gone", "")])
	c.gate("BA5", left.size() > 2 or keys.size() < 3, "one after another", str(left.size()))
	# BA6
	var sid := int(rec["settlement_id"])
	await _told("BA6", sid, "there")
	await c.save_load()
	await c.into(rec)
	lf = c.v.land_fighters()
	await _wait(2.0)
	await _told("BA6", sid, "after F5 and F9")
	# BA4
	var kid: ValleyResidents.Agent = null
	for h: float in [11.0, 14.0, 15.5, 17.0, 18.0]:
		await c.pass_to_hour(h)
		await _wait(3.0)
		for a: ValleyResidents.Agent in _out():
			if a.age == "child" and _out().any(func(x: ValleyResidents.Agent) -> bool: return x.age == "adult" and not lf._is_guard(x) and x.pos.distance_to(a.pos) < BeastAlarm.KID_M - 3.0):
				kid = a
		if kid != null:
			break
	if kid != null and _set_down(kid.pos, 9.0):
		var guide := 0
		var together := INF
		var home := false
		for _i in 60 * 20:
			await _wait(1.0 / 60.0)
			var x: Dictionary = lf.beasts.stirred.get(kid.eid, {})
			guide = int(x.get("guide", guide))
			var g: Dictionary = lf.beasts.stirred.get(guide, {})
			if not g.is_empty() and String(x.get("st", "")) == "run" and String(g["st"]) == "run":
				together = minf(together, (g["a"] as ValleyResidents.Agent).pos.distance_to(kid.pos))
			home = home or String(x.get("st", "")) == "in"
		c.gate("BA4", guide != 0 and together < 4.0 and home, "a child goes with a grown one", "%s, %.1f m, in %s, %s" % [kid.speaker, together, home, str(lf.beasts.stirred.get(kid.eid, {}).get("st", "none"))])
		_gone()
		await _wait(float(BeastFear.num("clear_s")) + 20.0)
	else:
		print("NOT RUN BA4: no child stands by a grown one at any of five hours")
	# BA7
	await c.pass_to_hour(21.5)
	await _wait(3.0)
	var asleep: Array = lf.folk.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase == &"indoors").map(func(a: ValleyResidents.Agent) -> int: return a.eid)
	p = _thick(func(_x: ValleyResidents.Agent) -> bool: return true)
	if p != null and _set_down(p.pos, 9.0):
		var lit := false
		var woke := 0
		for _i in 60 * 15:
			await _wait(1.0 / 60.0)
			for e: int in lf.beasts.stirred:
				woke += 1 if asleep.has(e) else 0
		for x: Dictionary in lf.beasts.stirred.values():
			if String(x["st"]) == "in":
				var f: SettlementCrowd.Agent = lf.folk.figures[(x["a"] as ValleyResidents.Agent).key]
				lit = lit or f.drawn
		c.gate("BA7", not lf.beasts.stirred.is_empty() and woke == 0 and not lit, "by night: %d about, those asleep sleep on, no lantern left in the lane" % lf.beasts.stirred.size(), str(lf.beasts.stirred.values().map(func(x: Dictionary) -> String: return String(x["st"]))))
	else:
		print("NOT RUN BA7: nobody is about at 21:30")
	quit(await c.end("BEAST ALARM"))


## For the log: each within 25 m of it, and what stands between them.
func _who_sees(all: Array) -> Array:
	var rows: Array = []
	for a: ValleyResidents.Agent in all:
		if a.pos.distance_to(_beast()) < 25.0:
			var q := PhysicsRayQueryParameters3D.create(a.pos + BeastFear.EYE, _beast() + BeastFear.ITS, 1)
			var hit: Dictionary = c.v.world.get_world_3d().direct_space_state.intersect_ray(q)
			rows.append("%s %.0f m %s" % [a.speaker, a.pos.distance_to(_beast()), "in sight" if hit.is_empty() else "%s after %.1f m" % [(hit["collider"] as Node).name, (hit["position"] as Vector3).distance_to(a.pos + BeastFear.EYE)]])
	return rows


func _belorgard() -> void:
	var tf: TownFighters = c.v.town_fighters()
	var res := tf._res()
	await _wait(1.0)
	var out: Array = res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return tf.beasts._about(tf, res, a))
	var mid: ValleyResidents.Agent = null
	var most := -1
	for a: ValleyResidents.Agent in out:
		var k := out.filter(func(x: ValleyResidents.Agent) -> bool: return x.pos.distance_to(a.pos) < 16.0).size()
		if tf.beasts._doors_of(res, a).any(func(d: Vector2) -> bool: return d.distance_to(Vector2(a.pos.x, a.pos.z)) < 30.0):
			k += 100                                      # by the houses, not out in the fields
		if k > most:
			most = k
			mid = a
	if not c.gate("BA9", mid != null and _set_down(mid.pos), "Belorgard: a wolf ten metres from %s, %d about" % [mid.speaker if mid != null else "nobody", out.size()]):
		return
	print("INFO who is near it: %s" % str(_who_sees(out)))
	var was := {}
	for _i in 60 * 45:
		await _wait(1.0 / 60.0)
		for x: Dictionary in tf.beasts.stirred.values():
			if _i % 60 == 0 and OS.get_environment("BA_ONLY") != "":
				var who: ValleyResidents.Agent = x["a"]
				print("INFO %d s: %s %s %s at %s, door %s, wolf %.0f m, run %s" % [_i / 60, who.speaker, x["st"], who.phase, who.pos, x.get("door", "none"), who.pos.distance_to(_beast()), str(tf.runs.get(who.eid, {}).get("what", "none"))])
			was[(x["a"] as ValleyResidents.Agent).key] = was.get((x["a"] as ValleyResidents.Agent).key, "") if String(x["st"]) != "in" else "in"
	for k: String in was.keys():
		if tf._is_guard(res.agent(k)):
			was.erase(k)                              # the watch stands: BA3
	print("INFO how far off they are: %s" % str(was.keys().map(func(k: String) -> String: return "%s %.0f m" % [k, res.agent(k).pos.distance_to(_beast())])))
	var got_in: Array = was.keys().filter(func(k: String) -> bool: return was[k] == "in" or res.agent(k).pos.distance_to(_beast()) >= BeastAlarm.ON_M - 1.0)
	var doors := was.values().count("in")
	c.gate("BA9", was.size() >= 1 and doors >= 1 and got_in.size() == was.size(), "they run, and get behind doors or well away", "%d startled, %d of them safe, %d behind doors; now %s" % [was.size(), got_in.size(), doors, str(tf.beasts.stirred.values().map(func(x: Dictionary) -> String: return "%s %s, door %s" % [(x["a"] as ValleyResidents.Agent).speaker, x["st"], x.get("door", "none")]))])
	_gone()
	for _i in 60 * 60:
		await _wait(1.0 / 60.0)
		if tf.beasts.stirred.is_empty():
			break
	await _wait(3.0)
	var stuck: Array = was.keys().filter(func(k: String) -> bool: return res.external_hold.has(res.agent(k).eid))
	var about: Array = was.keys().filter(func(k: String) -> bool: return res.agent(k).phase in [&"at", &"walk"])
	c.gate("BA9", tf.beasts.stirred.is_empty() and stuck.is_empty() and about.size() * 2 >= was.size(), "it is gone: they are out again and go about their day", "%d of %d" % [about.size(), was.size()])


func _told(id: String, sid: int, when: String) -> void:
	var mem := TownMemory.of(c.v.session)
	var now := TownMemory.tick_of(c.v.session)
	var row: Array = (mem.town(0, sid).get(TownMemory.ALL, {}) as Dictionary).get("beast", [])
	var here: Array = mem.to_tell(0, sid, "Somebody", now).filter(func(r: Dictionary) -> bool: return String(r["kind"]) == "beast")
	var there: Array = mem.to_tell(0, sid + 1, "Somebody", now + 2 * 1440).filter(func(r: Dictionary) -> bool: return String(r["kind"]) == "afar_beast")
	var today: Array = mem.to_tell(0, sid + 1, "Somebody", now).filter(func(r: Dictionary) -> bool: return String(r["kind"]) == "afar_beast")
	c.gate(id, not row.is_empty() and int(row[0]) == 1 and here.size() == 1 and there.size() == 1 and today.is_empty(), "%s: the place tells of it, the next one days later" % when, "%s | %s | %s" % [str(row), str(here), str(there)])
	var ru := ValleyLife.of(c.v).provider("rumours") as ValleyRumours
	var heard: Array = ru.book(c.v).heard(0, ValleyRumours.today(c.v), 10).filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "beast_at_doors" and String(e["name"]) == String(rec["name"]))
	c.gate(id, heard.size() == 1, "%s: and it is a rumour that leads there, once" % when, str(heard))
	var line := TownMemory.of(c.v.session).to_tell(0, sid + 1, "Carter", now + 1440)
	if not line.is_empty():
		print("INFO on the road: " + SettlementVoice.road_line(line[0]))
