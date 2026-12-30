extends "res://tests/playtest3/test_town_dead.gd"
## A killing in the Flagon's own hall at eight in the evening, in a new journey: at a table, by the bar, on the open floor.
##   KH1  he is dead by two cuts of the blade, and the hall knows it
##   KH2  within ten seconds somebody has struck at the killer, or the watch stands at the door or is on its way; whoever goes for him
##        does not stand and stare
##   KH3  nobody sits on by the dead: ten seconds later nobody within HEARS_M is on a bench or talks of the day
##   KH5  PLANTED: the blow for whoever sits nearest, he cannot finish them; told to sit on, they sit on
##   KH7  what was still to be said of an undone evening is not said after a load
##   KH6  a friend of the dead who is no fighter kneels by them
##   KH8  a watchman who is struck, or lies on the floor, is not the one the cry goes to
##        On the open floor also when it took so long that all of them were back at their day; PLANTED: who is back at his day was never there
##   KH9  whoever is dead calls nobody any more: from his death on no line of his comes to the screen, though the screen was busy when he
##        cried; PLANTED: his cry waits its turn like any line
##   KH11 what somebody cries while they live is heard, at once
##   KH10 fog over the valley hides him from nobody who stands in the hall with him; PLANTED: it goes through the walls
##   KH4  a youth struck down there does not die
## Run: "$GODOT" --headless --path game --script res://tests/playtest3/test_killing_in_the_hall.gd

const HudT := preload("res://scenes/valley/valley_hud.gd")
const HEARS_M := 12.0
var _c := Vector3.ZERO
var _od := Vector3.ZERO
var _ex := Vector3.ZERO


func _inside(p: Vector3) -> bool:
	return bool(v.world.get(&"landscape").call(&"in_tavern", p))


func _here() -> Array:
	return res.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and _inside(a.pos))


func _run() -> void:
	LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS
	var j: Dictionary = await LJ.begin(self, "town_hall_killing")
	v = j.get("v")
	if not bool(j.ok):
		ok("KH0", false, "the journey opens", j.get("error"))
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
	for planted: bool in [false, true]:
		await _back()
		await _one_door(planted)
	if "part=door" in OS.get_cmdline_user_args():         # that part alone, for whoever mends it
		print("ONE DOOR: %d failed" % fails)
		quit(1 if fails > 0 else 0)
		return
	for where: String in ["at a table", "by the bar", "on the open floor"]:
		await _back()
		await _one(where)
	await _back()
	await _one("planted")
	await _back()
	tf.planted_forgets = true
	await _one("planted: they forget")
	tf.planted_forgets = false
	for late: bool in [false, true]:
		await _back()
		await _calls_no_more(late)
	await _back()
	await _one("planted: her quirk")
	await _back()
	_fog_within()
	await _youth()
	LJ.finish(self, j)
	print("KILLING IN THE HALL: %d failed" % fails)
	quit(1 if fails > 0 else 0)


func _back() -> void:
	v.action_quick_load()
	await _physics(260)
	tf = v.town_fighters()
	res = v.ai_director.residents
	v.player_actor.vitals.hp = v.player_actor.vitals.max_hp


func _grown() -> Array:
	return _here().filter(func(a: ValleyResidents.Agent) -> bool: return a.age == "adult" and tf._pid(a) != 0 and tf.dead.needed_by(a.key) == "" and a.key != "marta_quillfeather" and not tf._is_guard(a))


func _one(where: String) -> void:
	var all := _grown()
	print("INFO in the hall: %s" % [_here().map(func(a: ValleyResidents.Agent) -> String: return "%s x %.1f z %.1f %s" % [a.key, (a.pos - _c).dot(_ex), (a.pos - _c).dot(_od), "sits" if a.seated else "stands"])])
	if all.is_empty():
		ok("KH1", false, "somebody grown is in the hall")
		return
	var a: ValleyResidents.Agent = all[0]
	var bar := _c + _ex * 2.6
	for x: ValleyResidents.Agent in all:
		if where in ["at a table", "planted"] and x.seated and not a.seated or where == "by the bar" and x.pos.distance_to(bar) < a.pos.distance_to(bar):
			a = x
	if where in ["on the open floor", "planted: they forget"]:
		a.pos = _c + _od * 2.2
		a.seated = false
		await _physics(4)
	for x: ValleyResidents.Agent in _here():          # nobody is so fond of him as to stand over him: who stands and fights is always met first
		(tf._store().call(&"rel", tf._pid(x), tf._pid(a)) as Dictionary).merge({"opinion": 0, "bonds": 0}, true)
	tf.planted_sit_on = where == "planted"
	var down := await _fell(a)
	await _physics(60)
	if where == "planted":
		tf.planted_nearest = true
		tf.planted_sit_on = true
		await _cuts(a, 3)
		ok("KH5", _lives(a.key), "PLANTED: the blow is for whoever sits nearest, and three cuts over him do not end it")
		tf.planted_nearest = false
	var friend: ValleyResidents.Agent = null
	if where == "by the bar":            # one of them thought the world of him, and is no fighter
		for x: ValleyResidents.Agent in _grown():
			if x != a and not tf.rows.has(x.eid) and String((tf.runs.get(x.eid, {}) as Dictionary).get("what", "away")) == "away" and friend == null:
				friend = x
		if friend != null:
			var s := tf._store()
			var rels: Dictionary = s.get(&"rels")
			var mine: Dictionary = rels.get_or_add(tf._pid(friend), {})
			var row: Dictionary = mine.get_or_add(tf._pid(a), {"bonds": 0})
			row["opinion"] = 700
			var tr: Array = s.get(&"persons")[tf._pid(friend)].traits
			for i in E.TRAIT_POLES.size():
				if StringName(E.TRAIT_POLES[i][0]) == &"bold":
					tr[i] = -40
				elif StringName(E.TRAIT_POLES[i][1]) == &"bold":
					tr[i] = 40
	await _answered()
	for e: int in tf.rows.keys():        # whoever stands and fights is met first, always: he goes down before the cut is for them
		var r: Dictionary = tf.rows.get(e, {})
		if not r.is_empty() and r["a"] != a and bool(r["f"]["aggro"]) and String(r["f"]["state"]) != "floored":
			print("INFO %s fights for them and is brought down first: %s" % [(r["a"] as ValleyResidents.Agent).key, await _fell(r["a"])])
			(tf.row_of(a.key)["f"] as Dictionary)["state_t"] = 0.0
			await _physics(60)
			await _answered()
	if where in ["on the open floor", "planted: they forget"]:            # it takes him a while: all who ran are on their way home again
		for _i in 60 * 30:
			(tf.row_of(a.key)["f"] as Dictionary)["state_t"] = 0.0
			await _physics(1)
			if not tf.runs.values().any(func(x: Dictionary) -> bool: return String(x["what"]) == "away"):
				break
		print("INFO they are: %s" % [res.agents.filter(func(x: ValleyResidents.Agent) -> bool: return tf._sat_there.has(x.eid)).map(func(x: ValleyResidents.Agent) -> String: return "%s phase %s, %.0f m, %.0f s ago" % [x.key, x.phase, x.pos.distance_to(a.pos), tf._t - float(tf._sat_there[x.eid])])])
		print("INFO still running from him: %s" % [tf.runs.values().map(func(x: Dictionary) -> String: return "%s %s" % [(x["a"] as ValleyResidents.Agent).key, x["what"]])])
	if where == "planted: they forget":      # who has walked back in by now is there, forgotten or not: they are at home for this one
		for x: ValleyResidents.Agent in _here():
			if x != a and not tf._is_guard(x) and x.key != "marta_quillfeather" and not tf.rows.has(x.eid):
				tf.dead._home(x)
	if where in ["on the open floor", "planted: her quirk"]:      # Marta is at what she always does of an evening, a word on her lips, when the blow falls
		TownFighters.planted_keeper_walks = where == "planted: her quirk"
		var vh := ValleyLife.of(v).provider("habits") as ValleyHabits
		for _i in 900:
			(tf.row_of(a.key)["f"] as Dictionary)["state_t"] = 0.0
			if String(vh._doing.get("key", "")) == "marta_quillfeather":
				break
			if not vh._doing.is_empty():
				vh._stop(res)
			for x: ValleyResidents.Agent in res.agents:
				vh._seen[x.key] = true
			vh._seen.erase("marta_quillfeather")
			vh._gap = 0.0
			res.hush_s = 0.0
			await _physics(1)
		ok("KH3", String(vh._doing.get("key", "")) == "marta_quillfeather", "she is at her habit when the blow falls", vh._doing)
	await _cuts(a, 5)
	ok("KH1", down and not _lives(a.key) and _kills().size() == 1, "%s %s is dead by his blade" % [a.key, where], [down, _kills().size()])
	if _lives(a.key):
		return
	var at := v.player_actor.global_position
	var struck := -1.0
	var watch := -1.0
	var knelt := false
	var anybody := ""
	var stare := {}
	var most := 0.0
	var was := {}
	for k in 600:
		await _physics(1)
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		for y: Dictionary in tf.runs.values():
			if String(y["what"]) == "kneel" and (y["a"] as ValleyResidents.Agent).pose_kind == &"kneel":
				anybody = (y["a"] as ValleyResidents.Agent).key
		knelt = knelt or friend != null and friend.pose_kind == &"kneel" and Vector2(friend.pos.x - at.x, friend.pos.z - at.z).length() < 4.0
		for r: Dictionary in tf.rows.values():
			var f: Dictionary = r["f"]
			if String(f["state"]) == "floored" or not bool(f["aggro"]):
				continue
			var off := (f["pos"] as Vector3).distance_to(at)
			var id := String(f["id"])
			if struck < 0.0 and off < 2.4 and (f["actor"] as RigActor).fsm.is_attack():
				struck = k / 60.0
			var still: bool = off > 2.0 and (f["pos"] as Vector3).distance_to(was.get(id, Vector3.INF)) < 0.004
			stare[id] = float(stare.get(id, 0.0)) + 1.0 / 60.0 if still else 0.0
			most = maxf(most, float(stare[id]))
			was[id] = f["pos"]
		if watch < 0.0 and (tf.runs.values().any(func(x: Dictionary) -> bool: return String(x["what"]) == "watch") or tf._warrant_key() != ""):
			watch = k / 60.0
	var they: Array = _here().map(func(x: ValleyResidents.Agent) -> String: return "%s %s%s" % [x.key, "sits" if x.seated else "stands", " runs" if tf.runs.has(x.eid) else (" fights" if tf.rows.has(x.eid) else "")])
	var sit: Array = _here().filter(func(x: ValleyResidents.Agent) -> bool: return x.seated and x.pos.distance_to(at) < HEARS_M).map(func(x: ValleyResidents.Agent) -> String: return x.key)
	if where == "planted":
		ok("KH5", not sit.is_empty(), "PLANTED: they sit on by the dead", sit)
		return
	if where == "planted: her quirk":
		TownFighters.planted_keeper_walks = false
		var her := res.agent("marta_quillfeather")
		ok("KH3", String(tf.runs.get(her.eid, {}).get("what", "")) != "bar", "PLANTED: held by her habit she hears no alarm, and nobody sends her to her bar", [res.external_hold.get(her.eid, "free"), snappedf(Vector2(her.pos.x, her.pos.z).distance_to(res.places.anchor("inn_bar", "bar")), 0.1)])
		return
	if where == "planted: they forget":
		ok("KH6", anybody == "", "PLANTED: with who is back at his day forgotten, nobody kneels", anybody)
		return
	await _drawn_kneeling()
	if where == "by the bar":
		ok("KH6", knelt, "a friend of the dead who is no fighter kneels by them", friend.key if friend != null else "nobody")
	else:
		ok("KH6", anybody != "", "nobody there is fond of them, and still the one who was nearest kneels", anybody)
	var drinks: Array = _here().filter(func(x: ValleyResidents.Agent) -> bool: return tf._is_guard(x) and x.seated).map(func(x: ValleyResidents.Agent) -> String: return x.key)
	ok("KH3", drinks.is_empty() and res.hush_s > 0.0, "no man of the watch sits over his cup, and nobody talks of the day", [drinks, res.hush_s])
	print("INFO somebody kneels: %s; Marta %s; said '%s'" % [tf.runs.values().filter(func(x: Dictionary) -> bool: return String(x["what"]) == "kneel").map(func(x: Dictionary) -> String: return (x["a"] as ValleyResidents.Agent).key), _inside(res.agent("marta_quillfeather").pos), tf.last_said])
	ok("KH2", (struck >= 0.0 or watch >= 0.0) and most < 4.0, "a killing %s: within ten seconds he is struck at or the watch is sent for, and nobody stands and stares" % where, {"struck_s": struck, "watch_s": watch, "stared_s": snappedf(most, 0.1), "they": they})
	var marta := res.agent("marta_quillfeather")
	var bar_at := res.places.anchor("inn_bar", "bar")
	var from_bar := Vector2(marta.pos.x, marta.pos.z).distance_to(bar_at)
	if from_bar >= 1.0:
		print("INFO Marta is not by her bar: phase %s, held %s, run %s, row %s, bar %s, she %s" % [marta.phase, res.external_hold.get(marta.eid, "no"), tf.runs.get(marta.eid, {}).get("what", "none"), tf.rows.has(marta.eid), bar_at, marta.pos])
	ok("KH3", sit.is_empty() and _inside(marta.pos) and from_bar < 1.0, "nobody sits on by the dead, and Marta is by her bar", [sit, snappedf(from_bar, 0.1)])
	var cups: Array = []
	for x: ValleyResidents.Agent in _here():
		if x.held_r in TownFighters.CUPS and (x == marta or tf.runs.has(x.eid) or tf.rows.has(x.eid) and bool(tf.rows[x.eid]["f"]["aggro"])):
			cups.append(x.key)
	ok("KH3", cups.is_empty(), "nobody fights, runs or stands by with a tankard in the hand", cups)


## KH12: one is struck down in the full hall and the others run: at the door they go one behind the other, and all get out.
func _one_door(planted: bool) -> void:
	TownFighters.planted_through_each_other = planted
	TownFighters.planted_calm = planted
	var scared := {}
	var trips := tf.tripped
	var cups := tf.cups.cups.size()
	var a: ValleyResidents.Agent = null
	for x: ValleyResidents.Agent in _grown():
		if a == null and not tf._is_guard(x) and x.key != "marta_quillfeather":
			a = x
	_bodies()
	for _i in 900:                     # the figures are made one by one
		if _grown().all(func(x: ValleyResidents.Agent) -> bool: return x.rig != null):
			break
		await _physics(1)
	for x: ValleyResidents.Agent in _grown():            # HARNESS: one who will run has a cup in the hand
		if x != a and not tf._is_guard(x) and x.key != "marta_quillfeather" and x.rig != null:
			x.prop = &"tankard"
	await _physics(20)
	if a == null or not await _fell(a):
		ok("KH12", false, "struck down")
		return
	var were := {}                     # pairs who have stood clear of each other once: two on one bench begin nearer
	var nearest := INF
	var who := ""
	var inside_s := 0.0
	var ran := {}
	for k in 60 * 14:
		await _physics(1)
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		var run: Array = tf.runs.values().filter(func(x: Dictionary) -> bool: return String(x["what"]) != "kneel")
		var held := false
		for i in run.size():
			var p: ValleyResidents.Agent = run[i]["a"]
			if _inside(p.pos):
				ran[p.key] = k / 60.0
			for j in range(i + 1, run.size()):
				var q: ValleyResidents.Agent = run[j]["a"]
				var d := p.pos.distance_to(q.pos)
				var pair := "%s and %s" % [p.key, q.key]
				if d > 0.6:
					were[pair] = true
				if were.has(pair) and d < nearest:
					nearest = d
					who = pair
				held = held or were.has(pair) and d < 0.4
		inside_s += 1.0 / 60.0 if held else 0.0
		if k > 90 and tf.in_arms():
			scared["armed"] = int(scared.get("armed", 0)) + 1
			scared["goal"] = v.hud._goal_text
			scared["told"] = int(scared.get("told", 0)) + int(v.hud._goal_text != "" and not v.hud._goal_on_card)
		for x: Dictionary in run:
			var p: ValleyResidents.Agent = x["a"]
			if String(x["what"]) == "away" and float(x["v"]) > 1.0 and p.rig != null and p.rig.visible:
				scared["runs"] = int(scared.get("runs", 0)) + 1
				if p.anim.fear == &"flees" and p.rig._mood == &"afraid":
					scared["shows"] = int(scared.get("shows", 0)) + 1
	TownFighters.planted_through_each_other = false
	TownFighters.planted_calm = false
	var left := res.agents.filter(func(p: ValleyResidents.Agent) -> bool: return p.fear != &"" and not tf.runs.has(p.eid)).size()
	var share := float(scared.get("shows", 0)) / maxf(1.0, float(scared.get("runs", 0)))
	ok("KH13", int(scared.get("runs", 0)) > 60 and left == 0 and (share < 0.05 if planted else share > 0.9), "PLANTED: they flee with calm faces" if planted else "who flees shows it, in face and body, and nobody else does", [scared, left])
	if not planted:
		var fell: Array = tf.cups.cups.slice(cups)
		var lie := fell.filter(func(c: Dictionary) -> bool: return bool(c["still"]) and absf((c["node"] as Node3D).global_basis.z.normalized().y) < 0.1 and absf((c["node"] as Node3D).global_position.y - float(c["floor"])) < 0.1 and not _inside((c["node"] as Node3D).global_position))
		ok("KH14", fell.size() == 1 and lie.size() == 1, "one of them still has a cup in the hand: it falls at the door and lies there", [fell, tf.cups.heard])
		ok("KH15", int(scared.get("armed", 0)) > 60 and int(scared.get("told", 0)) == 0 and String(scared.get("goal", "")) != "", "while the hall is in arms no errand stands on the screen", scared)
		ok("KH14", tf.tripped - trips == 1, "one trips, and only one", tf.tripped - trips)
	var last: float = ran.values().max() if not ran.is_empty() else 0.0
	var got := {"ran": ran.size(), "nearest_m": snappedf(nearest, 0.01), "who": who, "in_each_other_s": snappedf(inside_s, 0.1), "last_out_s": snappedf(last, 0.1)}
	if planted:
		ok("KH12", inside_s > 0.5, "PLANTED: they run through one another at the door", got)
		return
	ok("KH12", ran.size() >= 5 and inside_s < 0.15, "they run for the door and nobody is in the other", got)
	ok("KH12", last < 12.0, "and all who run are out of the hall", got)


## Orin if he is there (QA's own evening), else whoever is. The screen has two lines to read when he is struck.
func _calls_no_more(late: bool) -> void:
	var all := _grown()
	if all.is_empty():
		ok("KH9", false, "somebody grown is in the hall")
		return
	var a: ValleyResidents.Agent = all[0]
	for x: ValleyResidents.Agent in all:
		if x.key.begins_with("orin"):
			a = x
	v.hud.set_blade(false, 99.0)                         # HARNESS: another fight. In one and the same no line comes twice, and _back() loads the same
	v.hud.forget_toasts()                                # evening again: he cries the very words he cried in the half before
	HudT.planted_cry_waits = late
	ValleyDeedsPresenter.planted_dead_wait = late
	var name_ := String(tf._store().call(&"first_name", tf._pid(a))) + ": "
	var seen: Array = []                       # [line, whether he lived when it came]
	var look := func() -> void:
		var lbl: Label = v.hud._status_toast_lbl
		var now := lbl.text if v.hud._status_toast_timer > 0.0 else ""
		if now.contains(name_) and (seen.is_empty() or seen[-1][0] != now):
			seen.append([now, _lives(a.key)])
		elif not now.contains(name_) and not seen.is_empty() and seen[-1][0] != "":
			seen.append(["", true])
	process_frame.connect(look)
	var dp := v._deeds_presenter()
	var down := await _fell(a)
	await _answered()
	dp._cries.clear()
	dp.struck_townsman(a.key)                            # he cries
	for i in 600:                                        # HARNESS: a fight in which an unread line always stands, so that a line that can wait does
		v.hud.set_blade(true, 0.0)
		if v.hud._status_toast_timer <= 0.0 or v.hud._toast_dur - v.hud._status_toast_timer >= HudT.TOAST_READ_S:
			v.hud.show_toast("HARNESS %d: something has happened." % i)
		await _physics(1)
		if dp._cries.any(func(c: Array) -> bool: return int(c[0]) == tf._pid(a)):
			break
	await process_frame
	await process_frame
	var lived := not seen.is_empty() and seen.any(func(s: Array) -> bool: return bool(s[1]) and cried_of(dp).any(func(c: String) -> bool: return String(s[0]).contains(c)))
	var cried := dp._cries.duplicate(true)
	if not late:
		ok("KH11", lived, "what somebody cries while they live is heard, at once", [seen, cried])
	if down:
		tf.dead.died(tf.row_of(a.key))                   # HARNESS: the last cut falls in the next moment
	var waits_on := false                      # a moment after his death it still waits (four lines at most do; what his death sets off pushes it out within half a second)
	for i in 1800:
		await _physics(1)
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		if i == 5:
			waits_on = v.hud._toasts_waiting.any(func(l: String) -> bool: return l.contains(name_))
	process_frame.disconnect(look)
	HudT.planted_cry_waits = false
	ValleyDeedsPresenter.planted_dead_wait = false
	var dead_calls := seen.filter(func(s: Array) -> bool: return String(s[0]) != "" and not bool(s[1]))
	ok("KH9", down and not _lives(a.key) and not cried.is_empty() and (dead_calls.is_empty() and not waits_on) != late, "%s%s" % ["PLANTED: the dead call: " if late else "who is dead calls nobody: ", a.key], [down, _lives(a.key), cried, seen, waits_on, v.hud._toasts_waiting])


func _fog_within() -> void:
	var here := v.player_actor.global_position
	for planted: bool in [false, true]:
		WeWeatherLife.planted_fog_within = planted
		var we := WeWeatherLife.on(v)
		var was := we._eyes
		we._eyes = 0.3                          # HARNESS: thick fog over the valley
		var rows := v._deeds_presenter().observers(false, true).filter(func(o: Dictionary) -> bool: return _inside(o.pos as Vector3))
		var out := v._deeds_presenter().observers(false, true).filter(func(o: Dictionary) -> bool: return not _inside(o.pos as Vector3))
		we._eyes = was
		var dim := rows.filter(func(o: Dictionary) -> bool: return float(o.get("sight", 1.0)) < 0.99).size()
		ok("KH10", _inside(here) and not rows.is_empty() and (dim == rows.size() if planted else dim == 0) and out.all(func(o: Dictionary) -> bool: return float(o.get("sight", 1.0)) < 0.5),
			"PLANTED: the fog goes through the walls" if planted else "the fog hides him from nobody in the hall with him, and from those outside it does", [dim, rows.size(), out.size()])
	WeWeatherLife.planted_fog_within = false


func _youth() -> void:
	var y: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in _here():
		if a.age == "youth":
			y = a
	if y == null:
		var g := _grown()
		if g.is_empty():
			ok("KH4", false, "somebody is in the hall")
			return
		y = g[0]
		y.age = "youth"
		print("INFO no youth in the hall: %s is given the age" % y.key)
	var cried: Array = []
	(v.session.deeds.barks as Object).connect(&"bark", func(_id: int, text: String, _p: int, _k: String, _d: float) -> void: cried.append(text))
	if not await _fell(y):
		ok("KH4", false, "struck down", y.key)
		return
	var called := "; ".join(tf.said)
	await _physics(60)
	for _i in 5:
		await _before(_lies(y))
		await _blow()
	ok("KH4", _lives(y.key) and _kills().is_empty(), "a youth struck down in the hall does not die", y.key)
	ok("KH4", (called.contains(y.speaker.get_slice(" ", 0)) and called.contains("down")) and not cried.any(func(t: String) -> bool: return t.to_lower().contains("murder")), "nobody cries murder over one who lives; who is nearest cries that they are down", [called, cried])
	var gs: Array = res.agents.filter(func(x: ValleyResidents.Agent) -> bool: return tf._is_guard(x) and tf._pid(x) != 0 and x.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK])
	var dp := v._deeds_presenter()
	var named: Array = []
	for g: ValleyResidents.Agent in gs:
		var rec := dp.struck_townsman(g.key)
		var goes := String(rec.get("hue_and_cry", ""))
		if goes == g.key and dp.last_stand.contains("who will come") or goes != "" and tf.is_floored(goes):
			named.append([g.key, goes, dp.last_stand])
	ok("KH8", not gs.is_empty() and named.is_empty(), "a watchman who was struck is not named as the one who will come", [gs.size(), named])
	v.hud._toast_waits("Somebody: Murderer!")
	v.action_quick_load()
	ok("KH7", not v.hud._toasts_waiting.has("Somebody: Murderer!") and not v.hud._status_toast_lbl.text.contains("Murder"), "a save loaded, nothing of the undone evening is still said", v.hud._toasts_waiting)


## Without a screen nobody has a body: from here on they do.
func _bodies() -> void:
	if not res.visuals:
		res._rigs = CrowdRigFactory.new(false, res.culture)
		res._own_rigs = true
		res.visuals = true


## Whom one sees by the dead is on their knees, their eyes under 1.2 m, and not inside the man who stands there: read off the drawn body.
func _drawn_kneeling() -> void:
	for y: Dictionary in tf.runs.values():
		var x: ValleyResidents.Agent = y["a"]
		if String(y["what"]) != "kneel" or x.pose_kind != &"kneel":
			continue
		_bodies()
		for _i in 900:
			y["left"] = 30.0
			await _physics(1)
			if x.rig != null:
				break
		if x.rig == null:
			ok("KH6", false, "who kneels has a body to be seen", x.key)
			return
		await _physics(40)
		var eyes := x.rig.eye_global().y - x.pos.y
		var off := Vector2(x.pos.x - v.player_actor.global_position.x, x.pos.z - v.player_actor.global_position.z).length()
		ok("KH6", eyes < 1.2 and off > 0.6, "who kneels is seen on their knees, and not inside him", [x.key, snappedf(eyes, 0.01), snappedf(off, 0.01)])
		var there: Array = tf.dead.bodies.values()
		if there.is_empty():
			ok("KH6", false, "the body lies there")
			return
		var to := TownDead.middle(there[0]) - x.pos
		var turned := absf(wrapf(atan2(to.x, to.z) - x.yaw, -PI, PI))
		ok("KH6", Vector2(to.x, to.z).length() < 0.95 and turned < 0.35, "close beside the dead, and turned to them", [snappedf(Vector2(to.x, to.z).length(), 0.01), snappedf(turned, 0.01)])
		var guard: ValleyResidents.Agent = res.agent("garren_pike")
		var g := tf.row_of("garren_pike") if not tf.row_of("garren_pike").is_empty() else tf._step_in(guard)
		if not g.is_empty():
			if String(g["f"]["state"]) == "floored":
				g["f"]["state"] = "idle"
			for planted: bool in [true, false]:
				tf.planted_through_the_kneeler = planted
				g["f"]["pos"] = x.pos + Vector3(0.05, 0.0, 0.05)
				tf._round_the_kneeler()
				var m := (g["f"]["pos"] as Vector3).distance_to(x.pos)
				ok("KH6", (m < 0.2) == planted, "PLANTED: a guard springs through them" if planted else "who fights there goes round them", snappedf(m, 0.01))
		TownFighters.planted_kneels_walking = true
		x.phase = ValleyResidents.PH_WALK
		await _physics(40)
		ok("KH6", x.rig.eye_global().y - x.pos.y > 1.3, "PLANTED: still counted as walking they stand upright by the dead", snappedf(x.rig.eye_global().y - x.pos.y, 0.01))
		TownFighters.planted_kneels_walking = false
		return
	ok("KH6", false, "somebody is on their knees by the dead, to be looked at")


static func cried_of(dp: ValleyDeedsPresenter) -> Array:
	return dp._cries.map(func(c: Array) -> String: return String(c[1]))
