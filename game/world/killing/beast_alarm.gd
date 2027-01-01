class_name BeastAlarm
extends RefCounted
## The people of villages and towns when a beast of the wild is among them (cloud U; the rule itself is cloud WE's BeastFear, one for the
## road and for the place). One of these belongs to each TownFighters: Belorgard's, and the country's (LandFighters).
##
##   startled   whoever is out of doors and sees or hears it starts back, and one of them cries out what it is;
##   run        most run to the nearest door that does not lead past it; a grown one waits for the child beside them and takes it along;
##   stand      the watch goes between it and the others, and stays while it is there;
##   in         they keep behind that door till it is over;
##   over       one after another they come out of it again and walk back to what they did, and tell of it: here the same day, in the
##              next place some days later (TownMemory "beast"), and as a rumour with its place on the map (ValleyRumours.hear_event).
##              What the road's parties ran from is told the same way (BeastFear.hears).
##
## Who sleeps or sits indoors notices nothing, nor does anybody further off than they can see or hear: no whole town runs at once.
## Whoever he strikes, or who runs from him, is TownFighters' and not taken up here. Nothing of it is saved but what is told.

const ASK_S := 0.35
const ROUND_M := 110.0                 # a beast further from him than this meets nobody who is about (LandFolk.NEAR_M and its hearing)
const NEAR_M := 32.0                   # further than this from every beast nobody is asked: wider than BeastFear's own distance
const KID_M := 12.0                    # a grown one this near takes the child along,
const KID_WAIT_S := 3.0                # and waits so long for it
const HAND_M := 1.9
const ON_M := 38.0                     # who found no door runs on while it is this near,
const BREATH_S := 1.5                  # a breath between
const STAND_OFF_M := 6.0               # the watch stands so far before it
const STEP_M := 2.5                    # ... and moves when its place has moved by this
const OUT_EACH_S := 1.3                # one after another they come out
const AGAIN_S := 20.0                  # who was startled so lately runs without starting back
const CALL_M := 45.0                   # so far the cry is heard by the watch
const LONG := 1.0e9
const ScreenWords := preload("res://ui/kit/screen_words.gd")

static var planted_blind := false      # op_lint: static ok, tests only: nobody takes notice, as until 1 January
static var planted_stay_in := false    # op_lint: static ok, tests only: nobody comes out again

var stirred := {}                      # eid -> {a, st: "start"|"wait"|"fetch"|"run"|"in"|"stand", t, from: Vector3, door: Vector2, kid, guide, fear}
var last := {"cry": "", "told": ""}    # tests
var cost_us := 0                       # tests: what the last look round cost, without the one cry (its label and its voice: cry_us)
var cry_us := 0
var _cry_us := 0
var _tf: WeakRef = null
var _ask := 0.0
var _clear := 0.0
var _was := {}                         # eid -> when they were last startled
var _cried := false
var _called := false
var _out_n := 0                        # so many have come out again
var _t := 0.0


func _init(tf: TownFighters) -> void:
	_tf = weakref(tf)
	if not BeastFear.hears.has(BeastAlarm.told_of):
		BeastFear.hears.append(BeastAlarm.told_of)        # the road's tale goes the way of the villages' (cloud WE)


func up() -> bool:
	return not stirred.is_empty()


## Before the runs of this tick are run on.
func tick(dt: float) -> void:
	_t += dt
	var tf := _tf.get_ref() as TownFighters
	var lv := tf.valley()
	var res := tf._res()
	_ask -= dt
	if _ask <= 0.0:
		_ask = ASK_S
		var t0 := Time.get_ticks_usec()
		if not planted_blind and WildBestiary.at_hand(lv, lv.player_actor.global_position, ROUND_M):
			_look(tf, lv, res)
		cost_us = Time.get_ticks_usec() - t0 - _cry_us
		_cry_us = 0
		_is_it_over(lv)
	for e: int in stirred.keys():
		_go_on(tf, lv, res, stirred[e], dt)


## Who is out of doors, and in nobody else's hand?
func _about(tf: TownFighters, res: ValleyResidents, a: ValleyResidents.Agent) -> bool:
	if not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or a.summoned or a.hidden_as_duelist or stirred.has(a.eid) or tf.rows.has(a.eid) \
			or tf.dead.fallen().has(a.key) or tf._in_hall(a.pos):
		return false
	if res is LandFolk and (res as LandFolk).evening != null and (res as LandFolk).evening.seated.has(a.key):
		return false
	if tf.runs.has(a.eid):
		return String(tf.runs[a.eid]["what"]) in ["away", "look"]
	return not res.external_hold.has(a.eid)


func _look(tf: TownFighters, lv: LivingValley, res: ValleyResidents) -> void:
	var kids: Array = []
	var where := _beasts(lv)
	for a: ValleyResidents.Agent in res.agents:
		if not where.any(func(p: Vector3) -> bool: return p.distance_squared_to(a.pos) < NEAR_M * NEAR_M) or not _about(tf, res, a):
			continue
		var b := BeastFear.near(lv, a.pos)
		if b.is_empty():
			continue
		var does := BeastFear.answer("guard" if tf._is_guard(a) else role_of(res, a), a.age)
		if does == &"with":
			kids.append([a, b])
		else:
			_startle(res, a, b, "stand" if does == &"stand" else "run")
	_call_the_watch(tf, res)
	for k: Array in kids:
		var a: ValleyResidents.Agent = k[0]
		_startle(res, a, k[1], "run")
		var g := _guide(a)
		if g != 0:
			stirred[a.eid]["guide"] = g
			stirred[g]["kid"] = a.eid


## The cry brings the nearest of the watch out of doors within CALL_M, whether they have seen it or not; one is enough.
func _call_the_watch(tf: TownFighters, res: ValleyResidents) -> void:
	if not _cried or _called or stirred.is_empty():
		return
	var first: Dictionary = stirred.values()[0]
	var at: Vector3 = (first["a"] as ValleyResidents.Agent).pos
	if stirred.values().any(func(x: Dictionary) -> bool: return String(x["does"]) == "stand"):
		_called = true
		return
	var best: ValleyResidents.Agent = null
	for a: ValleyResidents.Agent in res.agents:
		if a.pos.distance_to(at) < (CALL_M if best == null else best.pos.distance_to(at)) and tf._is_guard(a) and _about(tf, res, a):
			best = a
	_called = true
	if best != null:
		_startle(res, best, {"pos": first["from"], "species": first["species"], "m": best.pos.distance_to(first["from"])}, "stand")


## Where the beasts about him are now: only who is near one of these is asked what they see.
static func _beasts(lv: LivingValley) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for b: WildBestiary in lv.world.wild_monsters.all():
		if b.nearest_m(lv.player_actor.global_position) < ROUND_M:
			for r: Dictionary in b.occupants:
				if bool(r.alive):
					out.append(b.cell_to_world(r.cell))
	return out


static func role_of(res: ValleyResidents, a: ValleyResidents.Agent) -> String:
	if res is LandFolk:
		var c: SettlementCrowd.Agent = (res as LandFolk).figures.get(a.key)
		return String(c.r.get("role", "")) if c != null else ""
	return String((a.person.get("look", {}) as Dictionary).get("role", ""))


## Who takes this child along: one of its own house before others, then the nearest; 0 when nobody grown runs beside it.
func _guide(kid: ValleyResidents.Agent) -> int:
	var best := 0
	var bd := INF
	for e: int in stirred:
		var x: Dictionary = stirred[e]
		var g: ValleyResidents.Agent = x["a"]
		if g == kid or g.age == "child" or String(x["does"]) != "run" or String(x["st"]) != "start" or x.has("kid"):
			continue
		var d := g.pos.distance_to(kid.pos)
		if d > KID_M:
			continue
		if String(g.person.get("home", "")) == String(kid.person.get("home", "-")):
			d -= KID_M
		if d < bd:
			bd = d
			best = e
	return best


func _startle(res: ValleyResidents, a: ValleyResidents.Agent, b: Dictionary, does: String) -> void:
	var again := _t - float(_was.get(a.eid, -INF)) < AGAIN_S
	_was[a.eid] = _t
	var tf := _tf.get_ref() as TownFighters
	tf.runs.erase(a.eid)
	res.external_hold[a.eid] = TownFighters.HOLD
	if res.places != null:
		res.places.release_seat(a.key)
	a.seated = false
	a.pose_kind = &""
	if a.prop in TownFighters.CUPS:
		a.prop = &""
	a.phase = ValleyResidents.PH_AT
	a.speed_now = 0.0
	# not all in the same moment: the nearest first
	stirred[a.eid] = {"a": a, "does": does, "st": "start", "t": 0.0 if again else BeastFear.num("startled_s") * (0.8 + 0.02 * float(b["m"])), "from": b["pos"], "species": String(b["species"])}
	if not _cried and a.age != "child":
		_cried = true
		_cry(a, "cry", 3, {"beast": RumourMill.cap(beast_name(String(b["species"])))})


func _go_on(tf: TownFighters, lv: LivingValley, res: ValleyResidents, x: Dictionary, dt: float) -> void:
	var a: ValleyResidents.Agent = x["a"]
	if res.agent(a.key) != a or tf.rows.has(a.eid) or a.hidden_as_duelist:      # out of reach, or he has struck them: that is another matter
		_drop(res, a)
		return
	x["t"] = float(x["t"]) - dt
	match String(x["st"]):
		"start":
			_hold(res, a, x["from"], dt)
			_fear(res, a, &"startled")
			if float(x["t"]) <= 0.0:
				_off(tf, lv, x)
		"wait":                          # the child comes to them
			var kid: Dictionary = stirred.get(int(x["kid"]), {})
			_hold(res, a, x["from"] if kid.is_empty() else (kid["a"] as ValleyResidents.Agent).pos, dt)
			if kid.is_empty() or String(kid["st"]) in ["run", "in"] or float(x["t"]) <= 0.0 or (kid["a"] as ValleyResidents.Agent).pos.distance_to(a.pos) <= HAND_M:
				_run(tf, x)
				if not kid.is_empty() and String(kid["st"]) in ["start", "fetch"]:
					kid["door"] = x["door"]
					_run(tf, kid)
		"fetch":
			_fear(res, a, &"flees")
			if not stirred.has(int(x["guide"])):
				_run(tf, x)
		"run", "away":
			_fear(res, a, &"flees")
			if not tf.runs.has(a.eid):
				if a.phase == ValleyResidents.PH_INDOORS or String(x["st"]) == "run":      # (Belorgard's own day has them out again in that very tick)
					_fear(res, a, &"")
					x["st"] = "in"
				else:
					_drop(res, a)
			elif String(x["st"]) == "away" and int(tf.runs[a.eid]["i"]) >= (tf.runs[a.eid]["way"] as PackedVector2Array).size():
				if float(x["t"]) <= 0.0:              # out of breath, and it is still about: on, and by now a door may lie before them
					x["t"] = BREATH_S
					var b := BeastFear.near(lv, a.pos, ON_M, true)
					if not b.is_empty():
						x["from"] = b["pos"]
						_run(tf, x)
			elif not (String(tf.runs[a.eid]["what"]) in ["home", "away"]):
				stirred.erase(a.eid)            # somebody else has sent them on their way (the alarm for him)
				_fear(res, a, &"")
		"in":
			_keep_in(res, a)
		"stand":
			_stand(tf, lv, res, x, dt)


## The fright is over: each to what fits them.
func _off(tf: TownFighters, lv: LivingValley, x: Dictionary) -> void:
	var a: ValleyResidents.Agent = x["a"]
	_fear(tf._res(), a, &"")
	if String(x["does"]) == "stand":
		x["st"] = "stand"
		x["at"] = Vector2.INF
		_cry(a, "watch", 2, {})
		return
	if x.has("guide") and stirred.has(int(x["guide"])):
		x["st"] = "fetch"
		var g: ValleyResidents.Agent = stirred[int(x["guide"])]["a"]
		tf._run(a, Vector2(g.pos.x, g.pos.z), "away")["mps"] = BeastFear.num("run_mps")
		return
	x["door"] = _door(tf, lv, a, x["from"])
	if x.has("kid") and stirred.has(int(x["kid"])):
		x["st"] = "wait"
		x["t"] = KID_WAIT_S
		return
	_run(tf, x)


## Where they run to: the door BeastFear names (one in sight), else the nearest of the place's houses they know of, none that leads past it or
## toward it; Vector2.INF when there is none.
const KNOWN_M := 120.0                 # (from the fields too)
func _door(tf: TownFighters, lv: LivingValley, a: ValleyResidents.Agent, from: Vector3) -> Vector2:
	var r := BeastFear.refuge(lv, a.pos, from)
	if not r.is_empty():
		var p: Vector3 = r["pos"]
		return Vector2(p.x, p.z)
	var res := tf._res()
	if res.places == null:
		return Vector2.INF
	var me := Vector2(a.pos.x, a.pos.z)
	var it := Vector2(from.x, from.z)
	var best := Vector2.INF
	for d: Vector2 in _doors_of(res, a):
		if me.distance_to(d) < KNOWN_M and me.distance_to(d) < me.distance_to(best) and leads_off(me, d, it):
			best = d
	return best


## The way from `me` to `door` does not come nearer to `beast` than he stands, nor end nearer to it (pure).
static func leads_off(me: Vector2, door: Vector2, beast: Vector2) -> bool:
	return Geometry2D.get_closest_point_to_segment(beast, me, door).distance_to(beast) >= me.distance_to(beast) - 1.0 and door.distance_to(beast) >= me.distance_to(beast)


## The doors of the houses people of this place live in.
static func _doors_of(res: ValleyResidents, a: ValleyResidents.Agent) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var lots := {}
	if res is LandFolk:
		var tw := (res as LandFolk).town_of_key(a.key)
		for lot: String in tw.doors if tw != null else {}:
			lots[lot] = true
	else:
		for o: ValleyResidents.Agent in res.agents:
			lots[String(o.person.get("home", ""))] = true
	for lot: String in lots:
		if lot != "":
			out.append((res.places.home(lot) as Dictionary).get("door", Vector2.INF))
	return out


func _run(tf: TownFighters, x: Dictionary) -> void:
	var a: ValleyResidents.Agent = x["a"]
	var door: Vector2 = x.get("door", Vector2.INF)
	if not door.is_finite():
		door = _door(tf, tf.valley(), a, x["from"])
	if door.is_finite():
		x["st"] = "run"
		x["door"] = door
		tf._run(a, door, "home")["mps"] = BeastFear.num("run_mps")
	else:
		x["st"] = "away"
		tf._get_away(a, x["from"])


func _hold(res: ValleyResidents, a: ValleyResidents.Agent, at: Vector3, dt: float) -> void:
	res.external_hold[a.eid] = TownFighters.HOLD
	a.speed_now = 0.0
	a.yaw = PathWalk.turn(a.yaw, atan2(at.x - a.pos.x, at.z - a.pos.z), dt, 9.0)


func _keep_in(res: ValleyResidents, a: ValleyResidents.Agent) -> void:
	a.phase = ValleyResidents.PH_INDOORS
	a.speed_now = 0.0
	if res is LandFolk:
		(res as LandFolk).stay_in(a.key, LONG)
	else:
		res.external_hold[a.eid] = TownFighters.HOLD


## Between it and the others, spear or no spear, and eyes on it.
func _stand(tf: TownFighters, lv: LivingValley, res: ValleyResidents, x: Dictionary, dt: float) -> void:
	var a: ValleyResidents.Agent = x["a"]
	if float(x["t"]) <= 0.0:
		x["t"] = 1.0
		var b := BeastFear.near(lv, a.pos, BeastFear.num("clear_m"), true)      # he keeps it before him, behind whatever corner it goes
		if not b.is_empty():
			x["from"] = b["pos"]
		var to := between(x["from"], a.pos, _others(x))
		if not (x["at"] as Vector2).is_finite() or to.distance_to(x["at"]) > STEP_M:
			x["at"] = to
			if to.distance_to(Vector2(a.pos.x, a.pos.z)) > 1.0:
				var r := tf._run(a, to, "stand")
				r["left"] = LONG
				r["mps"] = BeastFear.num("run_mps")
	if tf.runs.has(a.eid):
		if int(tf.runs[a.eid]["i"]) < (tf.runs[a.eid]["way"] as PackedVector2Array).size():
			return
		tf.runs.erase(a.eid)
	a.phase = ValleyResidents.PH_AT
	_hold(res, a, x["from"], dt)


## Where the watch stands: STAND_OFF_M before the beast, on the side of those it covers (pure).
static func between(beast: Vector3, me: Vector3, others: Vector3) -> Vector2:
	var b := Vector2(beast.x, beast.z)
	var to := Vector2(others.x, others.z) if others.is_finite() else Vector2(me.x, me.z)
	var d := to - b
	if d.length() < 0.5:
		d = Vector2(me.x, me.z) - b
	return b + (d.normalized() if d.length() > 0.1 else Vector2.RIGHT) * STAND_OFF_M


## The middle of those who still run from the same beast.
func _others(x: Dictionary) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for y: Dictionary in stirred.values():
		if String(y["does"]) == "run" and String(y["st"]) != "in":
			sum += (y["a"] as ValleyResidents.Agent).pos
			n += 1
	return sum / float(n) if n > 0 else (x["a"] as ValleyResidents.Agent).pos


# ------------------------------------------------------------------ over

func _is_it_over(lv: LivingValley) -> void:
	if stirred.is_empty():
		_clear = 0.0
		_cried = false
		_called = false
		return
	var gone := not planted_stay_in
	for x: Dictionary in stirred.values():
		if not BeastFear.over(lv, (x["a"] as ValleyResidents.Agent).pos):
			gone = false
			break
	_clear = _clear + ASK_S if gone else 0.0
	if _clear < BeastFear.num("clear_s"):
		return
	var tf := _tf.get_ref() as TownFighters
	var res := tf._res()
	var i := int((_clear - BeastFear.num("clear_s")) / OUT_EACH_S)
	if i < _out_n:
		return
	_out_n = i + 1
	var e: int = stirred.keys()[0]
	var x: Dictionary = stirred[e]
	if _out_n == 1 and String(x["st"]) == "in":
		_cry(x["a"], "gone", 3, {})
	if String(x["species"]) != "":
		told_of(lv, (x["a"] as ValleyResidents.Agent).pos, String(x["species"]))
	_drop(res, x["a"])
	if stirred.is_empty():
		_out_n = 0


## Back to their day, out of whatever this had them at.
func _drop(res: ValleyResidents, a: ValleyResidents.Agent) -> void:
	var x: Dictionary = stirred.get(a.eid, {})
	stirred.erase(a.eid)
	_fear(res, a, &"")
	var tf := _tf.get_ref() as TownFighters
	if res.agent(a.key) != a or tf.rows.has(a.eid) or a.hidden_as_duelist or x.is_empty():
		return
	tf.runs.erase(a.eid)
	if a.phase == ValleyResidents.PH_INDOORS and res is LandFolk:
		(res as LandFolk)._in.erase(a.key)
	a.phase = ValleyResidents.PH_AT
	res.back_to_day(a)


func clear() -> void:
	stirred.clear()
	_clear = 0.0
	_out_n = 0
	_cried = false
	_called = false


# ------------------------------------------------------------------ what one sees and hears of it

func _fear(res: ValleyResidents, a: ValleyResidents.Agent, kind: StringName) -> void:
	if stirred.has(a.eid):
		stirred[a.eid]["fear"] = kind
	var an: RigAnimator = a.anim
	if res is LandFolk:
		var c: SettlementCrowd.Agent = (res as LandFolk).figures.get(a.key)
		an = c.anim if c != null else null
	if an != null:
		an.fear = kind


func _cry(a: ValleyResidents.Agent, what: String, n: int, with: Dictionary) -> void:
	var tf := _tf.get_ref() as TownFighters
	var t0 := Time.get_ticks_usec()
	var line := ScreenWords.w("valley.beast_alarm.%s_%d" % [what, 1 + posmod(a.eid, n)], with)
	last[what] = line
	BarkLabel.spawn(tf._res(), a.pos + Vector3(0.0, 1.95, 0.0), line, 3.2, 90, a.eid)
	WorldSound.utter(tf.valley(), {"id": a.eid, "sex": String((a.person.get("look", {}) as Dictionary).get("sex", "m"))}, line, a.pos + Vector3.UP * 1.55, true)
	_cry_us += Time.get_ticks_usec() - t0
	cry_us = maxi(cry_us, _cry_us)


## "wolf", as people call it.
static func beast_name(species: String) -> String:
	var row: Dictionary = (ThemeData.table("monsters/species.json").get("species", {}) as Dictionary).get(species, {})
	return String(row.get("name", species.replace("_", " "))).to_lower()


## Somebody got away from a beast at `at`, and tells of it: whoever lives in that place today, the next places after some days, and as a
## rumour that leads there. Once a day and place. True when it was news.
static func told_of(lv: LivingValley, at: Vector3, species: String) -> bool:
	if lv == null or lv.session == null:
		return false
	var life := ValleyLife.of(lv)
	var ru := (life.provider("rumours") as ValleyRumours) if life != null else null
	var sid := 0
	var town := ""
	var crowd := SettlementTalk.crowd_of(lv)
	for tw: SettlementCrowd.Town in crowd.towns if crowd != null else []:
		if Vector2(at.x, at.z).distance_to(tw.rec["pos"]) <= float(tw.rec.get("radius", 60.0)) + 60.0:
			sid = int(tw.rec.get("settlement_id", 0))
			town = SettlementServices.place_name(tw.rec)
	if sid == 0 and ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(at.x, at.z)):
		town = String(lv.session.settlement_name(int(lv.session.active_settlement_id)))       # his own town, which keeps no TownMemory: the rumour tells of it
	var beast := beast_name(species)
	if sid != 0:
		var mem: Array = (TownMemory.of(lv.session).town(lv.local_slot, sid).get(TownMemory.ALL, {}) as Dictionary).get("beast", [])
		@warning_ignore("integer_division")
		if mem.is_empty() or int(mem[1]) / TownMemory.DAY != TownMemory.tick_of(lv.session) / TownMemory.DAY:
			TownMemory.note(lv.session, lv.local_slot, sid, TownMemory.ALL, "beast", "%s|%s" % [("an " if beast.left(1) in ["a", "e", "i", "o", "u"] else "a ") + beast, town])
	return ru != null and ru.hear_event(lv, {"kind": "beast_at_doors", "pos": at, "level": 1, "id": "beast_seen:%s:%d:%d" % [str(sid) if sid != 0 else "%d:%d" % [roundi(at.x / 200.0), roundi(at.z / 200.0)], ValleyRumours.today(lv), hash(species) & 0xffff], "name": town, "words": beast})
