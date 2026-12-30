extends "res://tests/playtest3/test_killing_in_the_hall.gd"
## A killing before fifteen people in the Flagon's hall, by his blade: what is heard of the living, counted as one reads it off the screen.
##   HC1  in the first ten seconds after his death at least two of the living are heard, each time
##        (the third time he lingers over who lies there, and they are all out of the door when he strikes the last cut)
##   HC2  who cries is alive when it stands there, and no cry comes more than three seconds after it was made
##   HC3  the whole hall has run out of the door, 18 m off, and screams: at least two are heard; PLANTED, as it was (a scream carries no
##        farther than talk, and what finds no room is dropped): fewer
##   HC6  once the death is cried, nobody goes on calling "Fight!"; HC7 PLANTED: they do
##   HC4  a cry that waits is not said once whoever cried is dead, or has gone back to their day; HC5 PLANTED: it is said
## Run: "$GODOT" --headless --path game --script res://tests/playtest3/test_hall_cries.gd

const ROOM_OF := 15
const TIMES := 3
const WHOM: Array[String] = ["orin_forge", "maelis_coin", "dain_copper"]
const FIGHT: Array[String] = ["Fight! Fight!", "Stop it! Stop!", "Leave them alone!", "killing him!"]
const LINGERS_S := 5.0                    # the third time he waits so long over who lies there: the hall has run out of the door before the last cut


func _run() -> void:
	LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	var j: Dictionary = await LJ.begin(self, "town_hall_cries")
	v = j.get("v")
	if not bool(j.ok):
		ok("HC0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(30)
	var e := FlagonDoor.of(v).entry()
	_c = e["room_center"]
	_od = (e["out_dir"] as Vector3).normalized()
	_ex = Vector3(_od.z, 0, -_od.x)
	_c.y = (e["door"] as Vector3).y
	ValleyOrientation.pass_minutes(v, posmod(20 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	LJ.stand(v, _c + _ex + _od * 1.5, _c)
	await _physics(500)
	v.action_quick_save(true)
	await _physics(10)
	var got: Array = []
	for i in TIMES:
		await _back()
		got.append(await _heard(i))
	var few := got.filter(func(g: Dictionary) -> bool: return not g["dead"] or int(g["room"]) < ROOM_OF or (g["heard"] as Array).size() < 2)
	ok("HC1", few.is_empty(), "%d killings before fifteen: at least two of the living are heard in ten seconds, each time" % TIMES, got.map(func(g: Dictionary) -> Array: return [g["who"], g["room"], g["heard"]]))
	var late := got.filter(func(g: Dictionary) -> bool: return float(g["latest"]) > HudT.CRY_WAITS_S + 0.2 or int(g["of_the_dead"]) > 0)
	ok("HC2", late.is_empty(), "nobody dead is heard, and none later than three seconds after they cried", got.map(func(g: Dictionary) -> Array: return [g["latest"], g["of_the_dead"]]))
	var stale := got.filter(func(g: Dictionary) -> bool: return int(g["of_the_fight"]) > 0)
	ok("HC6", stale.is_empty(), "nobody goes on calling \"Fight!\" over the dead", got.map(func(g: Dictionary) -> int: return g["of_the_fight"]))
	for planted: bool in [false, true]:
		await _back()
		await _out_of_the_door(planted)
	await _back()
	_no_more_of_the_fight()
	await _back()
	_waits_for_room()
	LJ.finish(self, j)
	print("HALL CRIES: %d failed" % fails)
	quit(1 if fails > 0 else 0)


## The hall with fifteen in it: whoever of the town is about elsewhere is set down there.
func _fill() -> void:
	var n := _here().size()
	for a: ValleyResidents.Agent in res.agents:
		if n >= ROOM_OF:
			break
		if a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and not _inside(a.pos) and tf._pid(a) != 0 and a.age != "child" and not a.hidden_as_duelist:
			a.pos = _c + _ex * (float(n % 5) - 2.0) * 1.2 + _od * (float(n / 5) - 1.0) * 1.6
			a.seated = false
			a.path.clear()
			n += 1


## One killing by his blade; what the screen showed of the living in the ten seconds after it.
func _heard(i: int) -> Dictionary:
	v.hud.set_blade(false, 99.0)
	v.hud.forget_toasts()
	_fill()
	var a := res.agent(WHOM[i])
	await _physics(4)
	var room := _here().size()
	var clock := [0.0]
	var made := {}                       # line -> when it was cried
	var out := {"who": a.key, "room": room, "dead": false, "heard": [], "latest": 0.0, "of_the_dead": 0, "of_the_fight": 0}
	var store := tf._store()
	var on_bark := func(id: int, text: String, _p: int, k: String, _d: float) -> void:
		if k == "crime":
			made["%s: %s" % [store.call(&"first_name", id), text]] = [clock[0], id]
	v.session.deeds.barks.connect(&"bark", on_bark)
	var down := await _fell(a)
	await _physics(60)
	await _answered()
	await _physics(int(LINGERS_S * 60.0) if i == TIMES - 1 else 1)
	for _i in 3:
		if _lives(a.key):
			(tf.row_of(a.key)["f"] as Dictionary)["state_t"] = 0.0
			await _cuts(a, 3)
			await _answered()
	out["dead"] = down and not _lives(a.key)
	var of_old := {}                    # what was cried before it is of the fight
	for line: String in made:
		of_old[line] = true
	for k in 60 * 10:
		await _physics(1)
		clock[0] = float(clock[0]) + 1.0 / 60.0
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		if v.hud._status_toast_timer <= 0.0:
			continue
		for line: String in v.hud._status_toast_lbl.text.split("\n"):
			if made.has(line) and not of_old.has(line) and not (out["heard"] as Array).has(line):
				(out["heard"] as Array).append(line)
				out["latest"] = maxf(float(out["latest"]), float(clock[0]) - float(made[line][0]))
				out["of_the_dead"] = int(out["of_the_dead"]) + int((int(store.get(&"persons")[made[line][1]].flags) & E.P_ALIVE) == 0)
	v.session.deeds.barks.disconnect(&"bark", on_bark)
	var over_him := (v.session.deeds.get(&"log") as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "Kill" and not (r.get("witnesses", []) as Array).is_empty())
	for line: String in made:
		out["of_the_fight"] = int(out["of_the_fight"]) + int(not over_him.is_empty() and not of_old.has(line) and FIGHT.any(func(w: String) -> bool: return line.ends_with(w)))
	print("INFO %d: %s; made %s; too far %d" % [i, out, made, v._deeds_presenter().shouts_dropped])
	return out


## Six of the hall, screaming outside its door at a man struck down within.
func _out_of_the_door(planted: bool) -> void:
	HudT.planted_cry_drops = planted
	ValleyDeedsPresenter.planted_near_only = planted
	v.hud.set_blade(false, 99.0)
	v.hud.forget_toasts()
	var ps := v.player_actor.global_position
	var six: Array = _here().filter(func(a: ValleyResidents.Agent) -> bool: return tf._pid(a) != 0 and a.age != "child").slice(0, 6)
	var ids: Array = six.map(func(a: ValleyResidents.Agent) -> int: return tf._pid(a))
	var dl: Object = v.session.deeds
	(dl.get(&"barks") as Object).call(&"on_deed", {"kind": "Assault", "agent": dl.call(&"person_of", 0), "targets": [], "witnesses": ids})
	var heard := {}
	for _i in 600:
		for k in six.size():                       # HARNESS: they run, and stand out there
			var a: ValleyResidents.Agent = six[k]
			a.pos = ps + _od * 18.0 + _ex * (float(k) - 2.5)
			if String((tf.runs.get(a.eid, {}) as Dictionary).get("what", "")) != "away":
				tf.runs[a.eid] = {"a": a, "way": PackedVector2Array([Vector2(a.pos.x, a.pos.z)]), "i": 0, "what": "away", "left": 30.0}
		v.hud.set_blade(true, 0.0)
		await _physics(1)
		if v.hud._status_toast_timer > 0.0:
			for line: String in v.hud._status_toast_lbl.text.split("\n"):
				if FIGHT.any(func(w: String) -> bool: return line.ends_with(w)):
					heard[line] = true
	HudT.planted_cry_drops = false
	ValleyDeedsPresenter.planted_near_only = false
	ok("HC3", six.size() == 6 and (heard.size() < 2) == planted, "%ssix of them scream out of the door, 18 m off" % ("PLANTED: carried no farther than talk, " if planted else ""), [six.size(), heard.keys()])


## The panel by itself: a cry stands there unread, the next finds no room.
func _waits_for_room() -> void:
	var h := v.hud
	for planted: bool in [false, true]:
		HudT.planted_cry_stays = planted
		for why: String in ["still cries", "has gone home"]:
			h.set_blade(false, 99.0)
			h.forget_toasts()
			h.set_blade(true, 0.0)
			var yet := [true]
			h.show_shout("Ada: Murder!", 3.5, func() -> bool: return yet[0])
			h.show_shout("Bo: Help!", 3.5, func() -> bool: return yet[0])
			var at_once: bool = h._status_toast_lbl.text == "Ada: Murder!"
			yet[0] = why == "still cries"
			var said := false
			for _k in 40:
				h.tick_hud_effects(0.1)
				said = said or h._status_toast_timer > 0.0 and h._status_toast_lbl.text.contains("Bo: Help!")
			if planted and why == "has gone home":
				ok("HC5", at_once and said, "PLANTED: not asked whether they still cry, it is said")
			else:
				ok("HC4", at_once and said == (why == "still cries"), "the second cry waits for room, and is said only while they still cry: " + why, [at_once, said])
	HudT.planted_cry_stays = false
	h.forget_toasts()


## The queue by itself: one has seen the fight and has not cried yet when he dies before another's eyes.
func _no_more_of_the_fight() -> void:
	var b: Object = v.session.deeds.barks
	var ids: Array = _grown().slice(0, 4).map(func(a: ValleyResidents.Agent) -> int: return tf._pid(a))
	var he := int(v.session.deeds.person_of(0))
	for planted: bool in [false, true]:
		b.set(&"planted_old_fight", planted)
		(b.get(&"_queue") as Array).clear()
		b.call(&"on_deed", {"kind": "Assault", "agent": he, "targets": [ids[0]], "witnesses": ids})
		b.call(&"on_deed", {"kind": "Kill", "agent": he, "targets": [ids[0]], "witnesses": ids.slice(1)})
		var old: Array = (b.get(&"_queue") as Array).filter(func(q: Dictionary) -> bool: return String(q.symbol) == "bark.crime.assault")
		var over: Array = (b.get(&"_queue") as Array).filter(func(q: Dictionary) -> bool: return String(q.symbol) == "bark.crime.kill")
		ok("HC7" if planted else "HC6", ids.size() == 4 and not over.is_empty() and old.is_empty() != planted, "PLANTED: they go on calling" if planted else "the fight is cried no more once the death is", [old.size(), over.size()])
	b.set(&"planted_old_fight", false)
	(b.get(&"_queue") as Array).clear()
