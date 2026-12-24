class_name ValleyCourtDay
extends Node
## A sitting of the town's bench as one sees it (people lane; ValleyCourt holds the law, this the people). The watch
## walks to the accused where they are; the accused, the wronged one, their people and whoever has time come on their own
## feet and take their places (AssemblyFloor "bench"); the wronged one speaks, the accused answers; only then the case's
## card opens. The verdict is seen (Assembly: set free, fined, led off) and everybody goes back to their day with it:
## that evening they speak of it (ValleyCourt.talk_line).
##
## Nobody is dragged: who sleeps, is on the road, is held by somebody else (a talk, the bucket crew, the hue and cry) or
## stands by a fight does not come and is named as missing. Without the accused the case waits. When the lord does not
## come, or goes away, the reeve judges (the town's clerk, then its noble, then its priest; never one of the parties).
## A town whose player has no seat holds its bench by itself at `sit_hour`; one whose player has a seat only on a case's
## last day. A fight by the bench ends the sitting; the case waits.
##
## Who is sentenced is there and nowhere else until it has run: in the stocks on the green, or bound by the watch's post
## (at night the watch takes them in). They can be spoken to, so nobody a quest needs is lost; at their work a word says
## who is away, until when and who stands in (ValleyCourt.absence).
##
## Saved: town["sitting"] {case, step, t, slot, cast, missing, verdict, spoken, lean} rides in the court's state (CRIM).
## After a load it goes on at its step: at `called` and `gathering` they walk again from where the day has them, `sitting` and
## `verdict` stand at their places, `home` is at home.

const NODE_NAME := "ValleyCourtDay"
const TICK_S := 1.0
const PEOPLE_M := 70.0             # who hears of it in time
const HEARERS_A_SIDE := 3
const FETCH_M := 2.3               # so near the guard speaks to them
const FETCH_MOST_S := 150.0
const GATHER_MOST_S := 200.0
const SPEECH_S := 17.0             # hush, the wronged one, the accused
const BY_THE_BENCH_M := 7.0
const LEFT_M := 40.0
const VERDICT_S := 12.5
const LEAD_MOST_S := 180.0
const PACE := {"child": 1.4, "youth": 1.6, "adult": 1.5, "elder": 1.2}
const FREE := ["acquit", "pardon"]

var court: ValleyCourt = null
var host: Node = null
var _st: Dictionary = {}           # the sitting this node plays; the same object as the town's
var _as: Assembly = null
var _held: Dictionary = {}         # person -> ValleyResidents.Agent
var _walks: Dictionary = {}        # person -> {walk: PathWalk, wait, to, repath}
var _there: Dictionary = {}        # person -> true: at their place
var _kept: Dictionary = {}         # person -> Agent: in gaol or in the stocks
var _look_t := 0.0
var _away_s := 0.0
var _last_tick := -1
var _asked := false
var _said: Dictionary = {}


func _process(dt: float) -> void:
	tick(dt)


func _exit_tree() -> void:
	_let_all_go()
	var s := court._session() if court != null and is_instance_valid(court) else null
	if s != null and s.deeds != null:
		s.deeds.court_line_fn = Callable()
		if s.deeds.dialogue != null:
			s.deeds.dialogue.court_line_fn = Callable()


# ------------------------------------------------------------------ who and where

func residents() -> ValleyResidents:
	var d: Variant = host.get(&"ai_director") if host != null and is_instance_valid(host) else null
	if d == null or not is_instance_valid(d):
		return null
	var r: Variant = (d as Object).get(&"residents")
	return r as ValleyResidents if r != null and is_instance_valid(r) else null


## Whether there are people who could come at all; without them the bench judges as a paper court.
func can_sit() -> bool:
	var r := residents()
	return r != null and not r.agents.is_empty() and r.places != null and not _bench().is_empty()


func _bench() -> Dictionary:
	var lp := ValleyLordPlaces.find_lord(host)
	return lp.placed["court_bench"] if lp != null and lp.placed.has("court_bench") else {}


func _agent(id: int) -> ValleyResidents.Agent:
	var store := court._store()
	var r := residents()
	if store == null or r == null or not store.extra.has(id):
		return null
	return r.by_key.get(String((store.extra[id] as Dictionary).get("key", "")), null) as ValleyResidents.Agent


func _person(a: ValleyResidents.Agent) -> int:
	var store := court._store()
	return int(store.person_by_key(StringName(a.key))) if store != null else 0


## Why `id` cannot come now, as a key of the court's words ("" when they can).
func why_not(id: int) -> String:
	var a := _agent(id)
	if a == null:
		return "no_body"
	if _held.get(id) == a:
		return ""
	if a.kept != &"":
		return "locked_up"
	if a.phase == ValleyResidents.PH_AWAY:
		return "on_the_road"
	if a.phase == ValleyResidents.PH_INDOORS and a.activity == "asleep":
		return "abed"
	if residents().external_hold.has(a.eid):
		return "held_up"
	if not Trouble.near(a.pos).is_empty():
		return "in_a_fight"
	return ""


func _name(id: int) -> String:
	var store := court._store()
	return String(store.display_name(id)) if store != null and store.persons.has(id) else ""


## The name one calls them by.
func _short(id: int) -> String:
	var a := _agent(id)
	return (a.speaker if a != null and a.speaker != "" else _name(id)).get_slice(" ", 0)


func _player_near(m: float) -> bool:
	var at: Vector3 = _bench().get("pos", Vector3.INF)
	for p: Vector3 in residents()._player_points():
		if Vector2(p.x - at.x, p.z - at.z).length() <= m:
			return true
	return false


# ------------------------------------------------------------------ calling it

func sitting() -> Dictionary:
	return court.town(court._sid()).get("sitting", {}) as Dictionary


func step() -> String:
	return String(sitting().get("step", ""))


## They all stand: the case can be judged.
func stands_for(case_id: int) -> bool:
	return step() == "sitting" and int(sitting().get("case", 0)) == case_id


## Has the case called for `slot` (-1: for the reeve). {ok, why?, missing}
func call_case(case_id: int, slot: int) -> Dictionary:
	if not sitting().is_empty():
		return {"ok": false, "why": "busy", "missing": []}
	var cs := court.case_by_id(case_id)
	if cs.is_empty() or not can_sit():
		return {"ok": false, "why": "no_case", "missing": []}
	var cast := _cast_for(cs)
	var missing: Array = cast["missing"]
	cast.erase("missing")
	for m: Dictionary in missing:
		if int(m["id"]) == int(cs["accused"]) and String(m["why"]) != "no_body":
			return {"ok": false, "why": String(m["why"]), "missing": [m]}
	if int(cast["judge"]) == 0 and slot < 0:
		return {"ok": false, "why": "no_judge", "missing": missing}
	court.town(court._sid())["sitting"] = {"case": case_id, "step": "called", "t": 0.0, "slot": slot, "cast": cast, "missing": missing,
		"verdict": "", "spoken": 0, "lean": 0}
	_adopt()
	return {"ok": true, "missing": missing}


func _cast_for(cs: Dictionary) -> Dictionary:
	var accused := int(cs["accused"])
	var wronged := int(cs["plaintiff"])
	var store := court._store()
	var missing: Array = []
	var note := func(id: int) -> int:
		var w := why_not(id)
		if w == "":
			return id
		missing.append({"id": id, "name": _name(id), "why": w})
		return 0
	var cast := {"accused": int(note.call(accused)), "wronged": int(note.call(wronged)) if wronged != 0 and wronged != accused else 0,
		"judge": 0, "guards": [], "left": [], "right": []}
	var taken := {accused: true, wronged: true, 0: true}
	var kin := court.kin_of(accused)
	var everyone: Array[ValleyResidents.Agent] = residents().agents
	for role: String in ["role.official", "role.noble", "role.priest"]:
		for a: ValleyResidents.Agent in everyone:
			var id := _person(a)
			if int(cast["judge"]) == 0 and not taken.has(id) and not (id in kin) and court._role(store, id) == role and why_not(id) == "":
				cast["judge"] = id
				taken[id] = true
	var where := _agent(accused)
	var at: Vector3 = where.pos if where != null else _bench()["pos"]
	var watch: Array = []
	for a: ValleyResidents.Agent in everyone:
		var id := _person(a)
		if not taken.has(id) and court._role(store, id) == "role.guard" and why_not(id) == "":
			watch.append([a.pos.distance_to(at), id])
	watch.sort()
	for w: Array in watch.slice(0, 2):
		(cast["guards"] as Array).append(int(w[1]))
		taken[int(w[1])] = true
	for id: int in kin:
		if not taken.has(id) and (cast["left"] as Array).size() < 2:
			taken[id] = true
			if int(note.call(id)) != 0:
				(cast["left"] as Array).append(id)
	# whoever has time and is near: on the side of the one they think better of
	var idle: Array = ValleyCourt.cfg().get("hearers_from", [])
	for a: ValleyResidents.Agent in everyone:
		var id := _person(a)
		if taken.has(id) or a.age == "child" or not (a.activity in idle) or why_not(id) != "" \
				or a.pos.distance_to(_bench()["pos"]) > PEOPLE_M:
			continue
		var fond := int(store.opinion(id, accused)) - (int(store.opinion(id, wronged)) if wronged != 0 else 0)
		var l: Array = cast["left"]
		var r: Array = cast["right"]
		var side := l if fond > 0 or (fond == 0 and l.size() <= r.size()) else r
		if side.size() < HEARERS_A_SIDE:
			side.append(id)
			taken[id] = true
	cast["missing"] = missing
	return cast


func _ids(k: String) -> Array[int]:
	var out: Array[int] = []
	for id: Variant in (_st["cast"] as Dictionary)[k]:
		out.append(int(id))
	return out


func _one(k: String) -> int:
	return int((_st["cast"] as Dictionary)[k])


func _everyone() -> Array[int]:
	var out: Array[int] = []
	for k: String in ["accused", "wronged", "judge"]:
		if _one(k) != 0:
			out.append(_one(k))
	for k: String in ["guards", "left", "right"]:
		out.append_array(_ids(k))
	return out


# ------------------------------------------------------------------ holding them

func _take(id: int) -> void:
	var a := _agent(id)
	if a == null or _held.get(id) == a:
		return
	var r := residents()
	r.external_hold[a.eid] = true
	r.places.release_seat(a.key)
	r._slot_release(a)
	a.seat_id = ""
	a.summoned = true
	a.staged = null
	a.phase = ValleyResidents.PH_WALK
	a.seated = false
	a.pose_kind = &""
	a.glide_to = Vector3.INF
	a.act = {}
	a.prop_l = &""
	a.prop = &"spear" if id in _ids("guards") else (&"staff" if id == _one("judge") else &"")
	_held[id] = a


## Back to their own day, from where they stand.
func _let_go(id: int) -> void:
	var a := _held.get(id) as ValleyResidents.Agent
	_held.erase(id)
	_walks.erase(id)
	_there.erase(id)
	_free(a)


func _free(a: ValleyResidents.Agent) -> void:
	if a == null:
		return
	a.summoned = false
	a.staged = null
	a.kept = &""
	a.speed_now = 0.0
	a.vel = Vector2.ZERO
	a.zone = ""                        # the schedule plans them again on its next pass
	a.activity = ""
	var r := residents()
	if r != null and not r._torn_down:
		r.external_hold.erase(a.eid)
		r._route(a, Vector2(a.pos.x, a.pos.z))


func _let_all_go() -> void:
	for id: int in _held.keys():
		_let_go(id)
	for id: int in _kept.keys():
		_free(_kept[id] as ValleyResidents.Agent)
	_kept.clear()
	_st = {}
	_as = null


## Whoever is in the stocks or in gaol is not at their work: there until the sentence has run, or somebody lets them out.
func _custody() -> void:
	var t := court.town(court._sid())
	var want := {}
	if not (t["stocks"] as Dictionary).is_empty():
		want[int(t["stocks"]["accused"])] = &"stocks"
	for g: Dictionary in t["gaol"]:
		if int(g["until"]) > court._tick():
			want[int(g["accused"])] = &"gaol"
	for id: int in _kept.keys():
		if want.get(id, &"") != (_kept[id] as ValleyResidents.Agent).kept or _agent(id) != _kept[id]:
			_free(_kept[id] as ValleyResidents.Agent)
			_kept.erase(id)
	var hour := posmod(court._tick(), ValleyCourt.DAY) / 60
	for id: int in want:
		var a := _agent(id)
		if a == null or _held.has(id) or (not _kept.has(id) and residents().external_hold.has(a.eid)):
			continue
		if not _kept.has(id):
			var r := residents()
			r.places.release_seat(a.key)
			r._slot_release(a)
			a.seat_id = ""
			a.summoned = true
			a.staged = null
			a.seated = false
			a.act = {}
			a.prop = &""
			a.prop_l = &""
			a.pose_kind = &""
			a.activity = "in_custody"
			a.kept = want[id]
			_kept[id] = a
		var spot := _lock_up(a.kept)
		a.pos = Vector3(spot.x, spot.y, spot.z) if a.kept == &"stocks" else residents().places.ground(Vector2(spot.x, spot.z))
		if not residents().external_hold.has(a.eid):       # (nobody talks with them now)
			a.yaw = spot.w
		a.phase = ValleyResidents.PH_INDOORS if a.kept == &"gaol" and (hour >= 21 or hour < 6) else ValleyResidents.PH_AT


## Being led there now, or not yet: the stocks are still empty.
func on_the_way(id: int) -> bool:
	return _held.has(id)


## Whether `id`'s own body is in the stocks (then no stand-in is needed there).
func in_person(id: int) -> bool:
	return can_sit() and _agent(id) != null


## Where they are kept, and which way they look (w).
func _lock_up(kind: StringName) -> Vector4:
	var lp := ValleyLordPlaces.find_lord(host)
	if kind == &"stocks" and lp != null and lp.placed.has("stocks"):
		var yaw := float(lp.placed["stocks"]["yaw"])
		var p := InStocks.place(lp.placed["stocks"]["pos"])
		return Vector4(p.x, p.y, p.z, yaw)
	var post := residents().places.anchor("crossroads", "watch_post", 0)
	return Vector4(post.x + 1.3, 0.0, post.y + 0.5, 0.0)


# ------------------------------------------------------------------ the sitting

## Plays the sitting the town has now (a new one, or one that came back with a save).
func _adopt() -> void:
	for id: int in _held.keys():
		_let_go(id)
	_st = sitting()
	_as = null
	_asked = false
	_away_s = 0.0
	_said.clear()
	if _st.is_empty():
		return
	var cs := court.case_by_id(int(_st["case"]))
	if String(_st["step"]) == "home" or (cs.is_empty() and String(_st["verdict"]) == ""):
		_over()
		return
	if String(_st["step"]) == "gathering" and (_one("accused") == 0 or why_not(_one("accused")) == ""):
		_begin_gathering()                 # the watch has spoken to them already
		return
	if String(_st["step"]) in ["called", "gathering"]:
		_st["step"] = "called"
		_st["t"] = 0.0
		return
	_set_floor()
	for id: int in _everyone():
		if _agent(id) != null:
			_take(id)
			_arrive(id, false)
	if String(_st["step"]) == "verdict":
		_st["t"] = 0.0
		_show_verdict()


func _set_floor() -> void:
	var l := _ids("left")
	var r := _ids("right")
	var plan := AssemblyFloor.places("bench", "hearthfolk", 0, 2 * maxi(l.size(), r.size()))
	var hearers: Array = []
	var rows: Array = []
	var n := 0
	for row: Dictionary in plan["rows"]:
		if row.place == "hearer":
			var side := l if n % 2 == 0 else r
			if n / 2 < side.size():
				hearers.append(str(side[n / 2]))
				rows.append(row)
			n += 1
		else:
			rows.append(row)
	plan["rows"] = rows
	var one := func(k: String) -> Array: return [str(_one(k))] if _one(k) != 0 else []
	_as = Assembly.new("court", court._session().world_seed * 31 + int(_st["case"]))
	var b := _bench()
	_as.fill(plan, {"judge": one.call("judge"), "accused": one.call("accused"), "wronged": one.call("wronged"),
		"guard": _ids("guards").map(func(id: int) -> String: return str(id)), "hearer": hearers},
		Transform3D(Basis(Vector3.UP, float(b["yaw"])), b["pos"]))


## Their place, standing: a seat is sat down on from before it.
func _place(id: int) -> Vector2:
	var s: Dictionary = _as.seats[str(id)]
	var p: Vector3 = s.home
	if s.sit == &"sit":
		p += Basis(Vector3.UP, float(s.face)) * (s.rise as Vector3)
	return Vector2(p.x, p.z)


func _arrive(id: int, on_foot := true) -> void:
	var a := _held.get(id) as ValleyResidents.Agent
	_walks.erase(id)
	if a == null or not _as.seats.has(str(id)):
		return
	_there[id] = true
	var s: Dictionary = _as.seats[str(id)]
	a.staged = _as
	a.staged_as = str(id)
	a.phase = ValleyResidents.PH_AT
	if on_foot:
		s["yaw"] = a.yaw
		if s.sit != &"":
			s["up"] = Assembly.RISE_S
			s["down"] = false
	else:
		_follow(id, a, 0.0)


## Names who does not come, and goes on without them.
func _miss(id: int, why: String) -> void:
	(_st["missing"] as Array).append({"id": id, "name": _name(id), "why": why})
	var c: Dictionary = _st["cast"]
	for k: String in ["accused", "wronged", "judge"]:
		if int(c[k]) == id:
			c[k] = 0
	for k: String in ["guards", "left", "right"]:
		c[k] = _ids(k).filter(func(o: int) -> bool: return o != id)
	if _as != null:
		_as.leave(str(id))
	if _held.has(id):
		_let_go(id)


static func missing_words(list: Array) -> String:
	var out: PackedStringArray = []
	for m: Dictionary in list:
		if String(m["why"]) != "no_body":
			out.append(ValleyCourt.word("missing_" + String(m["why"]), {"name": m["name"]}))
	return " ".join(out)


## Off to `to`, along the town's ways.
func _send(id: int, to: Vector2, wait := 0.0) -> void:
	var a := _held.get(id) as ValleyResidents.Agent
	if a == null:
		return
	var here := Vector2(a.pos.x, a.pos.z)
	var w: Dictionary = _walks.get(id, {"walk": PathWalk.new(), "wait": wait})
	var nav := residents().nav
	(w["walk"] as PathWalk).start(nav.find_path(here, to) if nav != null else PackedVector2Array([to]), here)
	w["to"] = to
	w["repath"] = 1.5
	_walks[id] = w


## One stretch of the way. True when they are there.
func _walk(id: int, dt: float) -> bool:
	var w: Dictionary = _walks.get(id, {})
	var a := _held.get(id) as ValleyResidents.Agent
	if w.is_empty() or a == null:
		return true
	w["repath"] = float(w["repath"]) - dt
	if float(w["wait"]) > 0.0:
		w["wait"] = float(w["wait"]) - dt
		a.speed_now = 0.0
		return false
	var pw: PathWalk = w["walk"]
	var on := pw.step(dt, float(PACE.get(a.age, 1.5)))
	a.pos = residents().places.ground(pw.pos)
	a.speed_now = pw.speed if on else 0.0
	a.vel = Vector2.ZERO
	if pw.dir != Vector2.ZERO:
		a.yaw = PathWalk.turn(a.yaw, atan2(pw.dir.x, pw.dir.y), dt)
	return not on


## At their place the assembly says where they are.
func _follow(id: int, a: ValleyResidents.Agent, dt: float) -> void:
	var s := _as.stand(str(id))
	var p: Vector3 = s.pos
	var was := Vector2(a.pos.x, a.pos.z)
	a.pos = residents().places.ground(Vector2(p.x, p.z))
	a.yaw = float(s.yaw)
	a.speed_now = float(s.speed)
	a.vel = (Vector2(p.x, p.z) - was) / dt if dt > 0.0 and float(s.speed) > 0.05 else Vector2.ZERO


func tick(dt: float) -> void:
	if court == null or host == null or not bool(host.get(&"_ready_done")) or court._session() == null or not can_sit():
		return
	var saved := sitting()
	if not (_st.is_empty() and saved.is_empty()) and not is_same(_st, saved):
		_adopt()
	_look_t += dt
	var now := court._tick()
	var jumped := _last_tick >= 0 and absi(now - _last_tick) > 65
	_last_tick = now
	if _look_t >= TICK_S:
		_look_t = 0.0
		var deeds: ValleyDeeds = court._session().deeds
		if deeds != null:
			deeds.court_line_fn = court.talk_line
			if deeds.dialogue != null:
				deeds.dialogue.court_line_fn = court.talk_line
		_custody()
		if _st.is_empty():
			_by_itself()
	if _st.is_empty():
		return
	if jumped or host.get(&"_in_dungeon") == true:
		_unseen()
		return
	if String(_st["verdict"]) == "" and not Trouble.near(_bench()["pos"]).is_empty():
		_toast("broken_up", {})
		_over()
		return
	_st["t"] = float(_st["t"]) + dt
	match String(_st["step"]):
		"called":
			_fetch(dt)
		"gathering":
			_gather(dt)
		"sitting", "verdict":
			_sit(dt)
		"home":
			_go_home(dt)


## The bench keeps its hour without the player: every day where nobody at this table has the right, else only for a case
## that would lapse. A newcomer's first day is their own.
func _by_itself() -> void:
	var c := ValleyCourt.cfg()
	var t := court.town(court._sid())
	var now := court._tick()
	var day := now / ValleyCourt.DAY
	if not t.has("first_day"):
		t["first_day"] = day
	if posmod(now, ValleyCourt.DAY) / 60 != int(c.get("sit_hour", 10)) or int(t.get("sat_day", -1)) == day or day <= int(t["first_day"]) \
			or court.closed_why() != "":
		return
	t["sat_day"] = day
	var right := bool(court.may_judge(int(host.get(&"local_slot"))).get("ok", false))
	for cs: Dictionary in court.docket().duplicate():
		if right and day - int(cs["day"]) < int(c.get("docket_days", 3)) - 1:
			continue
		if bool(call_case(int(cs["id"]), -1).get("ok", false)):
			if right:
				_toast("reeve_sits", {"name": cs["name"]})
			return


## The watch goes to where the accused is.
func _fetch(dt: float) -> void:
	var accused := _one("accused")
	if accused == 0:                       # an outlaw the watch holds already has no feet of their own here
		_begin_gathering()
		return
	var a := _agent(accused)
	var why := why_not(accused)
	if a == null or (why != "" and why != "held_up"):
		_miss(accused, why)
		_adjourn()
		return
	var goal := Vector2(a.pos.x, a.pos.z)
	var there := false
	for id: int in _ids("guards"):
		if why_not(id) != "":
			_miss(id, why_not(id))
			continue
		_take(id)
		var g := _held[id] as ValleyResidents.Agent
		if Vector2(g.pos.x, g.pos.z).distance_to(goal) <= FETCH_M:
			there = true
			g.speed_now = move_toward(g.speed_now, 0.0, 4.0 * dt)
			g.yaw = PathWalk.turn(g.yaw, atan2(goal.x - g.pos.x, goal.y - g.pos.z), dt)
			continue
		if not _walks.has(id) or (float(_walks[id]["repath"]) <= 0.0 and (_walks[id]["to"] as Vector2).distance_to(goal) > 1.5):
			_send(id, goal, 0.0 if id == _ids("guards")[0] else 1.1)
		_walk(id, dt)
	var guards := _ids("guards")
	if why == "" and (there or guards.is_empty()):
		if not guards.is_empty():
			_bark(guards[0], "say_fetch", {"name": _short(accused)})
		_begin_gathering()
	elif float(_st["t"]) > FETCH_MOST_S:
		_miss(accused, why if why != "" else "not_found")
		_adjourn()


func _begin_gathering() -> void:
	_st["step"] = "gathering"
	_st["t"] = 0.0
	for id: int in _everyone():
		if why_not(id) != "":
			_miss(id, why_not(id))
	_set_floor()
	var guards := _ids("guards")
	for id: int in _everyone():
		_take(id)
		_walks.erase(id)
		var n := guards.find(id)
		var wait := 1.6 + 1.8 * n if n >= 0 else (2.4 if id == _one("accused") else 1.0 + 6.0 * FigureFaces.roll(id, 31))
		_send(id, _place(id), wait)


func _gather(dt: float) -> void:
	_as.tick(dt)
	var all := true
	for id: int in _everyone():
		if _there.has(id):
			_follow(id, _held[id] as ValleyResidents.Agent, dt)
		elif _walk(id, dt):
			_arrive(id)
		else:
			all = false
	if not all and float(_st["t"]) > GATHER_MOST_S:
		var hers := _one("accused")
		for id: int in _everyone():
			if not _there.has(id):
				_miss(id, "not_found")
		if hers != _one("accused"):
			_adjourn()
			return
		all = true
	if all:
		_st["step"] = "sitting"
		_st["t"] = 0.0
		if int(_st["slot"]) >= 0 and not _player_near(BY_THE_BENCH_M):
			_toast("they_stand", {"name": String(court.case_by_id(int(_st["case"])).get("name", ""))})


func _sit(dt: float) -> void:
	_as.tick(dt)
	for id: int in _held.keys():
		if _there.has(id):
			_follow(id, _held[id] as ValleyResidents.Agent, dt)
			if bool(_as.stand(str(id)).gone):
				_goes(id)
		elif _walk(id, dt):
			_walks.erase(id)
	var t := float(_st["t"])
	if String(_st["step"]) == "verdict":
		if t > VERDICT_S:
			_st["step"] = "home"
			_st["t"] = 0.0
			for id: int in _held.keys():
				if _there.has(id):
					_goes(id)
		return
	var spoken := int(_st["spoken"])
	if spoken == 0:
		_st["spoken"] = 1
		_as.call_for("hush", 3.4)
		_bark(_one("judge"), "say_open", {"name": _short(int(court.case_by_id(int(_st["case"]))["accused"]))})
	elif spoken == 1 and t > 4.0:
		_st["spoken"] = 2
		if _one("wronged") != 0:
			_as.floor_to(str(_one("wronged")), 6.0, 0.5)
			_bark(_one("wronged"), "say_wronged", {})
		else:
			_bark(_one("judge"), "say_wronged_absent", {})
	elif spoken == 2 and t > 11.0:
		_st["spoken"] = 3
		if _one("accused") != 0:
			_as.floor_to(str(_one("accused")), 5.0, 0.3)
			_bark(_one("accused"), "say_accused", {})
	if t < SPEECH_S or court.is_card_open():
		return
	var slot := int(_st["slot"])
	var here := _player_near(BY_THE_BENCH_M)
	if slot >= 0 and here and not _asked and not bool(host.call(&"_is_any_modal_open")):
		_asked = true
		court.open_case(slot, int(_st["case"]))
		return
	_away_s += dt * (0.25 if here else (1.0 if _player_near(LEFT_M) else 2.5))      # beside them one may think it over; who has gone is not waited for
	if _away_s > float(ValleyCourt.cfg().get("lord_wait_s" if slot >= 0 else "reeve_wait_s", 30.0)):
		_reeve_judges()


## The player, without a seat on the bench, speaks for (1) or against (-1) the accused: once a sitting.
func plead(slot: int, side: int) -> bool:
	if step() != "sitting" or int(_st.get("lean", 0)) != 0 or int(_st["slot"]) >= 0:
		return false
	_st["lean"] = side
	var cs := court.case_by_id(int(_st["case"]))
	var me := court._session().deeds.join_slot(slot)
	var store := court._store()
	for id: int in court.kin_of(int(cs["accused"])) + [int(cs["accused"])]:
		store.nudge_rel(id, me, 60 * side, 2)
	if int(cs["plaintiff"]) != 0:
		store.nudge_rel(int(cs["plaintiff"]), me, -60 * side, 2)
	_away_s = maxf(_away_s, float(ValleyCourt.cfg().get("reeve_wait_s", 12.0)) - 1.0)
	return true


func can_plead() -> bool:
	return step() == "sitting" and int(_st.get("slot", 0)) < 0 and int(_st.get("lean", 0)) == 0 and String(_st["verdict"]) == ""


## The reeve's word: what the town saw weighs, and what the player said for or against them. Never gaol.
func reeve_verdict(cs: Dictionary, lean: int) -> String:
	var seen := String(cs["source"]) != "watch"
	var proof := (45 if seen else 15) + ValleyCourt._mix(court._session().world_seed, int(cs["id"]), 4099) % 60 - 30 * lean
	if proof < 45:
		return "acquit"
	if seen and proof > 85 and String(cs["deed"]) in ["Assault", "Wound", "Arson", "Yield"] and (court.town(court._sid())["stocks"] as Dictionary).is_empty():
		return "stocks"
	return "fine"


func _reeve_judges() -> void:
	var cs := court.case_by_id(int(_st["case"]))
	var reeve := _one("judge")
	if cs.is_empty() or reeve == 0:
		_adjourn()
		return
	_st["slot"] = -1
	court.judge(-1, int(cs["id"]), reeve_verdict(cs, int(_st["lean"])), reeve)


## ValleyCourt.judge has spoken: now it is seen.
func verdict_said(verdict: String) -> void:
	if _st.is_empty() or String(_st["verdict"]) != "":
		return
	_st["verdict"] = verdict
	_st["step"] = "verdict"
	_st["t"] = 0.0
	_show_verdict()


func _outcome() -> String:
	var v := String(_st["verdict"])
	return "free" if v in FREE else ("fined" if v == "fine" else "guilty")


func _show_verdict() -> void:
	var accused := _one("accused")
	_as.call_for("verdict", VERDICT_S + 30.0, str(accused) if accused != 0 else "", _outcome())
	if accused != 0:
		_bark(_one("judge"), "say_" + _outcome(), {"name": _short(accused)})


## Whether `id` still has a way to go together: the condemned and the watch.
func _led(id: int) -> bool:
	return _outcome() == "guilty" and _one("accused") != 0 and (id == _one("accused") or id in _ids("guards"))


## Out of the ring: the condemned and the watch on to the stocks or the gaol, everybody else home.
func _goes(id: int) -> void:
	_there.erase(id)
	if not _led(id):
		_let_go(id)
		return
	var a := _held[id] as ValleyResidents.Agent
	a.staged = null
	a.phase = ValleyResidents.PH_WALK
	var spot := _lock_up(&"stocks" if String(_st["verdict"]) == "stocks" else &"gaol")
	var n := _ids("guards").find(id)
	var by := Vector3(1.4 if n == 0 else -1.4, 0.0, 0.5).rotated(Vector3.UP, spot.w)      # the watch on either side of the posts
	_send(id, Vector2(spot.x, spot.z) + (Vector2(by.x, by.z) if n >= 0 else Vector2.ZERO))


func _go_home(dt: float) -> void:
	var done := true
	for id: int in _held.keys():
		if not _walk(id, dt):
			done = false
	if done or float(_st["t"]) > LEAD_MOST_S:
		_over()


## Nobody was there to see it, or the hours were slept away: once they stood it was held all the same.
func _unseen() -> void:
	if String(_st["step"]) == "sitting":
		_reeve_judges()
	if not _st.is_empty():
		_over()


## Without the accused there is nothing to judge: the case waits.
func _adjourn() -> void:
	if int(_st["slot"]) >= 0 or _player_near(BY_THE_BENCH_M):
		_toast("adjourned", {"missing": missing_words(_st["missing"])})
	_over()


func _over() -> void:
	court.town(court._sid())["sitting"] = {}
	for id: int in _held.keys():
		_let_go(id)
	_st = court.town(court._sid())["sitting"]
	_as = null
	_walks.clear()
	_there.clear()
	_custody()
	court.refresh_visuals()


# ------------------------------------------------------------------ what they say

func _toast(key: String, args: Dictionary) -> void:
	court._toast(ValleyCourt.word(key, args).strip_edges())


func _bark(id: int, pool: String, args: Dictionary) -> void:
	var a := _agent(id) if id != 0 else null
	var r := residents()
	if a == null or r.gate == null or _said.has(pool):
		return
	_said[pool] = true
	var pts := r._player_points()
	if pts.is_empty():
		return
	var line := ValleyCourt.pick_line(pool, int(_st["case"]) * 7 + id, args, r.gate.max_chars - a.speaker.length() - 2)
	if line != "":
		r.gate.say(a.speaker, line, {"speaker_pos": a.pos, "listener_pos": pts[0], "head_node": a.rig if a.drawn else null, "head_height": 1.7})
