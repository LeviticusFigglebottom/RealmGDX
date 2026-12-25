class_name ValleyMatters
extends RefCounted
## Cloud MQ, "the world draws him in" (docs/cloud/mq/DRAWN_IN.md): the ValleyLife provider "matters", the half of
## TownMatters a player sees. No marker, no list, no quest page:
##   the quarrel   once a day the matter's two people walk to the market square when he is about, and have it out in his hearing
##                 (AmbientBarkGate, line and answer); the interact key beside them lets him put in a word: a card with both
##                 sides, a word for either, a work for either
##   the paper     work that is a paper for names: the town's people are asked for theirs in their own talk
##   the hearing   the evening before the realm's council votes on it, both stand at the hall's door and he may speak there; a
##                 councillor casts his vote
##   the runner    whoever put himself in is found by somebody of the town with the day of the sitting and with the outcome
##   a week later  both sides have a word about it (in their talk; a keeper at a stall by the interact key)
## The two and the runner are Belorgard's drawn residents, held off their schedule while they are at it (external_hold
## {"matters": true}) and let go after. Everything lasting is in TownMatters. For lv.local_slot; MULTIPLAYER_READY by slot.

const NAME := "matters"
const PREFIX := "matters:"
const HOLD := {"matters": true}
const POLL_S := 1.0
const CALL_M := 42.0             # he is this near the square: they go there
const NEAR_M := 9.0              # the square's own places when he is this near them
const ASIDE_M := 6.5             # else they stop this far from him
const TOWN_M := 45.0             # ... while he is in the town
const LEAVE_M := 65.0            # farther than this: they give it up for now
const FETCH_M := 260.0           # nobody is called from farther off
const UNSEEN_M := 75.0           # farther from him than this nobody sees them walk: whoever comes from beyond is on his way already
const HEAR_M := 10.0             # they begin when he is this near
const WAIT_S := 80.0             # ... or let it be after this
const LINE_S := 4.7              # a caption's life and a breath
const LINGER_S := 28.0           # they stand a while after the last word: time to step up
const REACH_M := 3.4
const COOL_S := 150.0            # after a try that nobody heard
const STRIDE := 1.9
const RUN := 3.2
const FAR_M := 45.0              # out of his sight they step out
const RUN_STOP_M := 1.8
const RUN_LEASH_M := 110.0
const RUN_WAIT_S := 45.0
const STALE_MIN := 200           # game minutes: he waited or slept meanwhile, and nobody stands about for that
const AFTER_M := 2.6


## One held resident on his way to `goal`.
class Walker extends RefCounted:
	var key := ""
	var eid := 0
	var path := PackedVector2Array()
	var i := 0
	var goal := Vector2.INF
	var there := false
	var repath := 0.0


var _poll_t := 0.0
var _cool := 0.0
var _lv_ref: WeakRef = null
var _pair: Array[Walker] = []            # [a, b] while they are at it
var _spot: Array[Vector2] = []           # where a and b stand
var _phase := ""                         # "" | gather | wait | talk | linger
var _hearing := false
var _since := 0                          # the Chronicle minute they set out
var _run_since := 0
var _run_words := "runner_bark"
var _last_runner := ""                   # not the same one twice running
var _why := ""                           # why the last try came to nothing (tests)
var _moved := 0                          # how often they went after him, this time
var _t := 0.0
var _line := 0
var _lines: Array = []
var _run: Walker = null
var _run_t := 0.0
var _run_cool := 0.0
var _run_tries := 0
var _run_called := false
var _card: InteractionCardPresenter = null
var _ctx: Dictionary = {}                # the open card: {kind: "matter"|"hearing"|"news"|"after", ...}
var _said := ""                          # what the last choice brought, at the top of the card
var last: Dictionary = {}                # the last choice's result (tests)
var log: Array[Dictionary] = []          # {day, what, ...}: what happened in his hearing (tests, the thirty days)


# ------------------------------------------------------------------ the day

static func _session(lv: Node) -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q86(lv)
	ValleyLife.QE("valley_matters._session", _qt)
	return _qr


static func _session_q86(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _tm(lv: Node) -> TownMatters:
	var _qt := ValleyLife.QB()
	var _qr: TownMatters = _tm_q86(lv)
	ValleyLife.QE("valley_matters._tm", _qt)
	return _qr


static func _tm_q86(lv: Node) -> TownMatters:
	var s := _session(lv)
	return TownMatters.of(s) if s != null else null


static func _res(lv: Node) -> ValleyResidents:
	var _qt := ValleyLife.QB()
	var _qr: ValleyResidents = _res_q86(lv)
	ValleyLife.QE("valley_matters._res", _qt)
	return _qr


static func _res_q86(lv: Node) -> ValleyResidents:
	var ai: Variant = lv.get(&"ai_director") if lv != null else null
	return (ai as Object).get(&"residents") as ValleyResidents if ai is Object and is_instance_valid(ai) else null


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q86(lv)
	ValleyLife.QE("valley_matters._slot", _qt)
	return _qr


static func _slot_q86(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


## TownMatters' input: today's true things. {} without a Chronicle.
static func snapshot(session: ValleySession) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = snapshot_q86(session)
	ValleyLife.QE("valley_matters.snapshot", _qt)
	return _qr


static func snapshot_q86(session: ValleySession) -> Dictionary:
	var ch: Object = session.chronicle if session != null else null
	if ch == null:
		return {}
	var sid := session.active_settlement_id
	var bands := {}
	for g: Dictionary in (ch.call(&"get_settlement_prices", sid) as Dictionary).get("goods", []):
		bands[String(g.get("theme_id", ""))] = String(g.get("band", ""))
	var sits: Array = []
	for q: Dictionary in ch.call(&"get_active_situations", sid):
		sits.append(str(q.get("kind_token", q.get("kind", ""))))
	var war := false
	var owner := 0
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st["id"]) == sid:
			owner = int(st.get("owner", 0))
	for r: Dictionary in ch.call(&"get_realms"):
		war = war or (int(r["id"]) == owner and owner != 0 and not (r.get("enemies", []) as Array).is_empty())
	var motions := {}
	var closed := {}
	var can: Array = []
	var c := ValleyCouncil.of(session)
	var fid := c.town_faction() if c != null else ""
	if fid != "":
		for m: Dictionary in c.open_motions(fid):
			motions[String(m["motion_kind"])] = String(m["motion_id"])
		for o: Dictionary in c.outcomes:
			if String(o.get("kind", "")) == "sitting":
				closed[String(o["motion_id"])] = bool(o.get("passed", false))
		if c.sits_in_days() >= 3:                    # time for him to hear of it, and for a paper to go round
			for k: String in ValleyCouncil.wired_motions():
				if c.ledger().table_why(fid, k) == "":
					can.append(k)
	return {"seed": session.world_seed, "day": int(ch.call(&"get_tick")) / StoryEngine.TICKS_PER_DAY, "bands": bands, "situations": sits, "war": war,
		"motions": motions, "closed": closed, "can_table": can}


## Brings the matter up to the day. Returns what happened (TownMatters.advance).
func sync(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = sync_q86(lv)
	ValleyLife.QE("valley_matters.sync", _qt)
	return _qr


func sync_q86(lv: Node) -> Array:
	var s := _session(lv)
	var t := _tm(lv)
	if t == null or s.chronicle == null:
		return []
	var c := ValleyCouncil.of(s)
	var today := int(s.chronicle.call(&"get_tick")) / StoryEngine.TICKS_PER_DAY
	var voted := false
	if not t.cur.is_empty() and String(t.cur["motion"]) != "" and c != null:
		voted = String(c.ledger().get_motion(c.town_faction(), String(t.cur["motion"])).get("status", "")) != "open"
	if today <= t.day and not voted:
		return []
	var out := t.advance(snapshot(s))
	t.call_after()
	for e: Dictionary in out:
		if e.has("began"):
			_began(s, t, c)
		else:
			_ended(lv, t, e["ended"])
	if not t.cur.is_empty() and String(t.cur["motion"]) != "" and c != null and c.sits_in_days() == 1 and int(t.cur.get("called", -1)) != today:
		t.cur["called"] = today
		for k in SaveGame.SHARED_SECTION:
			if t.involved(k) or (k == _slot(lv) and (int(t.cur["heard"]) > 0 or bool(t.cur.get("told", false)))):
				t.add_news(k, "sits", String(t.cur["id"]))
	return out


## A matter of the council's: somebody puts it before them, unless it lies there already, and it ends with the vote.
func _began(s: ValleySession, t: TownMatters, c: ValleyCouncil) -> void:
	var _qt := ValleyLife.QB()
	_began_q86(s, t, c)
	ValleyLife.QE("valley_matters._began", _qt)


func _began_q86(s: ValleySession, t: TownMatters, c: ValleyCouncil) -> void:
	var g: Dictionary = TownMatters.matter(String(t.cur["id"])).get("ground", {})
	log.append({"day": t.day, "what": "began", "id": String(t.cur["id"])})
	if not g.has("council") or c == null:
		return
	var fid := c.town_faction()
	for m: Dictionary in c.open_motions(fid):
		if String(m["motion_kind"]) == String(g["council"]):
			t.cur["motion"] = String(m["motion_id"])
	if String(t.cur["motion"]) == "":
		t.cur["motion"] = String(c.ledger().table_motion(fid, String(g["council"])).get("motion_id", ""))
	t.cur["decide"] = t.day + c.sits_in_days()
	if String(t.cur["motion"]) == "":
		t.cur = {}


func _ended(lv: Node, t: TownMatters, row: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_ended_q86(lv, t, row)
	ValleyLife.QE("valley_matters._ended", _qt)


func _ended_q86(lv: Node, t: TownMatters, row: Dictionary) -> void:
	log.append({"day": t.day, "what": "ended", "id": String(row["id"]), "won": String(row["won"])})
	_let_go(lv)
	var his := {}
	for k: Variant in (row["said"] as Dictionary).keys() + (row["worked"] as Dictionary).keys():
		his[int(String(k))] = true
	for k: int in his:
		t.add_news(k, "ends", String(row["id"]), String(row["won"]))
	if not his.has(_slot(lv)) and int(row.get("heard", 0)) > 0:
		ValleyFirstHour.tell(lv, String(row["text"]), "story")
	var s := _session(lv)
	s.call(&"_sync_market_prices_from_chronicle", s.active_settlement_id)   # what the ending left in the prices holds from now


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q86(lv, dt)
	ValleyLife.QE("valley_matters.on_valley_tick", _qt)


func on_valley_tick_q86(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_follow(lv.get(&"living_clock"))
	dt = minf(dt, 0.25)                      # the frame after a night or a load is no time in which anyone walked or waited
	_poll_t -= dt
	_cool = maxf(0.0, _cool - dt)
	_run_cool = maxf(0.0, _run_cool - dt)
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
		if _phase == "" and _cool <= 0.0:
			_call_pair(lv)
		if _run == null and _run_cool <= 0.0:
			_send_runner(lv)
	_tick_pair(lv, dt)
	_tick_runner(lv, dt)


## The day's own turn brings the matter up to the day. Left to the poll below, a night or two passed between two polls was a day no
## matter began on, and which days those were hung on the machine's speed: one seed, and the council had passed a motion in one run
## and not in the next.
func _follow(clock: Variant) -> void:
	var _qt := ValleyLife.QB()
	_follow_q86(clock)
	ValleyLife.QE("valley_matters._follow", _qt)


func _follow_q86(clock: Variant) -> void:
	if clock is Object and is_instance_valid(clock) and (clock as Object).has_signal(&"day_rolled") and not (clock as Object).is_connected(&"day_rolled", _on_day_rolled):
		(clock as Object).connect(&"day_rolled", _on_day_rolled)


func _on_day_rolled(_day_start: int, _days: int) -> void:
	var _qt := ValleyLife.QB()
	_on_day_rolled_q86(_day_start, _days)
	ValleyLife.QE("valley_matters._on_day_rolled", _qt)


func _on_day_rolled_q86(_day_start: int, _days: int) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv != null:
		sync(lv)


static func _now(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _now_q86(lv)
	ValleyLife.QE("valley_matters._now", _qt)
	return _qr


static func _now_q86(lv: Node) -> int:
	var s := _session(lv)
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


static func _hour(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _hour_q86(lv)
	ValleyLife.QE("valley_matters._hour", _qt)
	return _qr


static func _hour_q86(lv: Node) -> float:
	var ai: Variant = lv.get(&"ai_director")
	return (ai as AiDirector).clock.hour_f() if ai is AiDirector and (ai as AiDirector).clock != null else 0.0


static func _player(lv: Node) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _player_q86(lv)
	ValleyLife.QE("valley_matters._player", _qt)
	return _qr


static func _player_q86(lv: Node) -> Vector2:
	var p := lv.get(&"player_actor") as Node3D
	return Vector2(p.global_position.x, p.global_position.z) if p != null and is_instance_valid(p) else Vector2.INF


## Is he somewhere a townsman could speak to him now: on his feet in the open, not fighting?
static func _free(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _free_q86(lv)
	ValleyLife.QE("valley_matters._free", _qt)
	return _qr


static func _free_q86(lv: Node) -> bool:
	if _player(lv) == Vector2.INF or bool(lv.get(&"_in_dungeon")):
		return false
	var ce: Variant = lv.get(&"combat_encounters")
	return not (ce is Object and is_instance_valid(ce) and bool((ce as Object).call(&"is_player_in_combat", _slot(lv))))


## Tonight the council sits: they stand at the hall's door.
func hearing_now(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = hearing_now_q86(lv)
	ValleyLife.QE("valley_matters.hearing_now", _qt)
	return _qr


func hearing_now_q86(lv: Node) -> bool:
	var t := _tm(lv)
	var c := ValleyCouncil.of(_session(lv))
	return t != null and c != null and not t.cur.is_empty() and String(t.cur["motion"]) != "" and c.sits_in_days() == 1 \
		and _hour(lv) >= float(TownMatters.rule("hearing_from")) and _hour(lv) < float(TownMatters.rule("hearing_to"))


## The two places they stand: the hall's door for the hearing, else the pair of places on the square when he is beside it, else a
## few steps from where he is: a quarrel is heard in passing, not looked for.
func _places(lv: Node, res: ValleyResidents, hearing: bool) -> Array[Vector2]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector2] = _places_q86(lv, res, hearing)
	ValleyLife.QE("valley_matters._places", _qt)
	return _qr


func _places_q86(lv: Node, res: ValleyResidents, hearing: bool) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if hearing:
		var hall := (ValleyLife.of(lv).provider("factions") as ValleyFactionHall).hall_pos(lv)
		if hall == Vector3.INF:
			return out
		var town := (res.places.zone_origin("market") - Vector2(hall.x, hall.z)).normalized()
		var mid := Vector2(hall.x, hall.z) + town * 3.2
		var side := town.orthogonal() * 0.75
		out.append(WalkRound.outside(mid + side))
		out.append(WalkRound.outside(mid - side))
		return out
	var best := INF
	for k in range(0, res.places.anchor_count("market", "quarrel") - 1, 2):
		var p := res.places.anchor("market", "quarrel", k)
		var q := res.places.anchor("market", "quarrel", k + 1)
		var d := _player(lv).distance_to((p + q) * 0.5)
		if d < best:
			best = d
			out.assign([p, q])
	if best > NEAR_M:
		var me := _player(lv)
		var town := res.places.zone_origin("market") - me
		if town.length() > TOWN_M:
			return []
		for deg: float in [0.0, 50.0, -50.0, 100.0, -100.0, 150.0]:
			var mid := me + (town.normalized() if town.length() > 1.0 else Vector2.RIGHT).rotated(deg_to_rad(deg)) * ASIDE_M
			var side := (mid - me).normalized().orthogonal() * 0.6
			if WalkRound.outside(mid + side).distance_to(mid + side) < 0.05 and WalkRound.outside(mid - side).distance_to(mid - side) < 0.05 \
					and res.nav.box_index_at(mid + side, 0.4) < 0 and res.nav.box_index_at(mid - side, 0.4) < 0 \
					and absf(res.places.ground_y(mid) - res.places.ground_y(me)) < 1.2:
				out.assign([mid + side, mid - side])
				break
	return out


func _call_pair(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_call_pair_q86(lv)
	ValleyLife.QE("valley_matters._call_pair", _qt)


func _call_pair_q86(lv: Node) -> void:
	var t := _tm(lv)
	var res := _res(lv)
	if t == null or res == null or res.places == null or t.cur.is_empty() or not _free(lv):
		return
	var hearing := hearing_now(lv)
	var h := _hour(lv)
	if hearing:
		if int(t.cur.get("heard_at_hall", -1)) == t.day:
			return
	elif int(t.cur["heard"]) >= TownMatters.rule("hear_times") or (int(t.cur["talked_day"]) >= 0 and t.day < int(t.cur["talked_day"]) + TownMatters.rule("hear_gap_days")) or h < float(TownMatters.rule("from_hour")) or h >= float(TownMatters.rule("to_hour")):
		return
	var at := _places(lv, res, hearing)
	if at.size() != 2 or _player(lv).distance_to((at[0] + at[1]) * 0.5) > CALL_M:
		return
	var m := TownMatters.matter(String(t.cur["id"]))
	var got: Array[Walker] = []
	for k in 2:
		var w := _take(res, String((m[TownMatters.SIDES[k]] as Dictionary)["key"]), at[k], _player(lv))
		if w == null:
			for g: Walker in got:
				_release(res, g)
			_cool = COOL_S
			var who := res.agent(String((m[TownMatters.SIDES[k]] as Dictionary)["key"]))
			_why = "%s: %s" % [who.key if who != null else "nobody", [who.phase, res.external_hold.get(who.eid), who.pos] if who != null else ""]
			return
		got.append(w)
	_pair = got
	_spot = at
	_hearing = hearing
	_phase = "gather"
	_since = _now(lv)
	_t = 0.0
	var talks: Array = m["talk"]
	_lines = m["hearing"] if hearing and m.has("hearing") else talks[posmod(t.count + int(t.cur["heard"]), talks.size())]
	_moved = 0
	_line = 0


## Takes a resident off his day for this; null when he is away, held by another, or too far.
func _take(res: ValleyResidents, key: String, goal: Vector2, me: Vector2) -> Walker:
	var _qt := ValleyLife.QB()
	var _qr: Walker = _take_q86(res, key, goal, me)
	ValleyLife.QE("valley_matters._take", _qt)
	return _qr


func _take_q86(res: ValleyResidents, key: String, goal: Vector2, me: Vector2) -> Walker:
	var a := res.agent(key)
	if a == null or a.phase == ValleyResidents.PH_AWAY or res.external_hold.has(a.eid) or Vector2(a.pos.x, a.pos.z).distance_to(goal) > FETCH_M:
		return null
	var w := Walker.new()
	w.key = key
	w.eid = a.eid
	w.goal = goal
	res.external_hold[a.eid] = HOLD
	res._slot_release(a)
	res.places.release_seat(key)
	a.phase = ValleyResidents.PH_WALK
	a.seated = false
	a.pose_kind = &""
	var here := Vector2(a.pos.x, a.pos.z)
	if here.distance_to(me) > UNSEEN_M and res.nav != null:
		w.path = res.nav.find_path(here, goal)
		w.repath = 1.0
		while w.i < w.path.size() and w.path[w.i].distance_to(me) > UNSEEN_M:
			here = w.path[w.i]
			w.i += 1
		if w.i < w.path.size():                      # along the last leg, up to the edge of what he sees
			var leg := w.path[w.i] - here
			var steps := int(leg.length())
			for n in steps:
				var p := here + leg.normalized()
				if p.distance_to(me) <= UNSEEN_M:
					break
				here = p
		a.pos = res.places.ground(here)
	return w


func _release(res: ValleyResidents, w: Walker) -> void:
	var _qt := ValleyLife.QB()
	_release_q86(res, w)
	ValleyLife.QE("valley_matters._release", _qt)


func _release_q86(res: ValleyResidents, w: Walker) -> void:
	if w == null or res == null or not is_instance_valid(res):
		return
	if res.external_hold.get(w.eid, null) is Dictionary and (res.external_hold[w.eid] as Dictionary).has("matters"):
		res.external_hold.erase(w.eid)
		var a := res.agent(w.key)
		if a != null:
			a.speed_now = 0.0
			a.zone = ""                      # his day plans him again on its next pass
			res._route(a, a.target)


func _let_go(lv: Node, why := "") -> void:
	var _qt := ValleyLife.QB()
	_let_go_q86(lv, why)
	ValleyLife.QE("valley_matters._let_go", _qt)


func _let_go_q86(lv: Node, why := "") -> void:
	_why = why if why != "" else _why
	var res := _res(lv)
	for w: Walker in _pair:
		_release(res, w)
	_pair = []
	_phase = ""


## One frame of walking toward `w.goal`; true when he stands within `stop` of it.
static func _walk(res: ValleyResidents, w: Walker, pace: float, stop: float, dt: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _walk_q86(res, w, pace, stop, dt)
	ValleyLife.QE("valley_matters._walk", _qt)
	return _qr


static func _walk_q86(res: ValleyResidents, w: Walker, pace: float, stop: float, dt: float) -> bool:
	var a := res.agent(w.key)
	var here := Vector2(a.pos.x, a.pos.z)
	if here.distance_to(w.goal) <= stop:
		a.speed_now = 0.0
		return true
	w.repath -= dt
	if w.i >= w.path.size() or (w.repath <= 0.0 and w.path[w.path.size() - 1].distance_to(w.goal) > 1.5):
		w.path = res.nav.find_path(here, w.goal) if res.nav != null else PackedVector2Array([w.goal])
		if w.path.is_empty():
			w.path = PackedVector2Array([w.goal])
		w.i = 0
		w.repath = 1.0
	var step := pace * dt
	while step > 0.0 and w.i < w.path.size():
		var d := here.distance_to(w.path[w.i])
		if d <= step:
			here = w.path[w.i]
			step -= d
			w.i += 1
		else:
			var dir := (w.path[w.i] - here) / d
			here += dir * step
			a.yaw = PathWalk.turn(a.yaw, atan2(dir.x, dir.y), dt)
			step = 0.0
	a.pos = res.places.ground(here)
	a.speed_now = pace
	return false


static func _face(a: ValleyResidents.Agent, to: Vector2, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_face_q86(a, to, dt)
	ValleyLife.QE("valley_matters._face", _qt)


static func _face_q86(a: ValleyResidents.Agent, to: Vector2, dt: float) -> void:
	a.speed_now = 0.0
	a.yaw = PathWalk.turn(a.yaw, atan2(to.x - a.pos.x, to.y - a.pos.z), dt)


func _held(res: ValleyResidents, w: Walker) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _held_q86(res, w)
	ValleyLife.QE("valley_matters._held", _qt)
	return _qr


func _held_q86(res: ValleyResidents, w: Walker) -> bool:
	var h: Variant = res.external_hold.get(w.eid, null)
	return h is Dictionary and (h as Dictionary).has("matters")


func _tick_pair(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_pair_q86(lv, dt)
	ValleyLife.QE("valley_matters._tick_pair", _qt)


func _tick_pair_q86(lv: Node, dt: float) -> void:
	if _phase == "":
		return
	var res := _res(lv)
	var t := _tm(lv)
	var me := _player(lv)
	var mid := (_spot[0] + _spot[1]) * 0.5
	if res == null or t == null or t.cur.is_empty() or not _held(res, _pair[0]) or not _held(res, _pair[1]) or me.distance_to(mid) > LEAVE_M \
			or (_hearing and not hearing_now(lv) and _ctx.is_empty()) or (_now(lv) - _since > STALE_MIN and _ctx.is_empty()):
		_let_go(lv, "off: held %s %s, %.0f m, %d min" % [_held(res, _pair[0]) if res != null else false, _held(res, _pair[1]) if res != null else false, me.distance_to(mid), _now(lv) - _since])  # the watch or the bucket crew took one of them, he walked off, or the night is over
		_cool = COOL_S if _now(lv) - _since <= STALE_MIN else 0.0     # a night between: today is a new day
		return
	_t += dt
	var there := 0
	for k in 2:
		var far := me.distance_to(Vector2(res.agent(_pair[k].key).pos.x, res.agent(_pair[k].key).pos.z)) > FAR_M
		if _walk(res, _pair[k], RUN if far else STRIDE, 0.25, dt):
			there += 1
			var o := res.agent(_pair[1 - k].key)
			_face(res.agent(_pair[k].key), Vector2(o.pos.x, o.pos.z), dt)
	match _phase:
		"gather":
			if there == 2:
				_phase = "wait"
				_t = 0.0
		"wait":
			if me.distance_to(mid) <= HEAR_M:
				_phase = "talk"
				_t = LINE_S
			elif _t > 6.0 and _moved < 3 and not _hearing and me.distance_to(mid) > HEAR_M + 4.0:
				var at := _places(lv, res, false)        # he has gone on: so do they, still at it
				_moved += 1
				_t = 0.0
				if at.size() == 2:
					_spot = at
					for k in 2:
						_pair[k].goal = at[k]
						_pair[k].path = PackedVector2Array()
						_pair[k].i = 0
					_phase = "gather"
			elif _t > WAIT_S:
				_let_go(lv, "nobody listened, %.0f m" % me.distance_to(mid))
				_cool = COOL_S
		"talk":
			if _t >= LINE_S and _speak(lv, res, me):
				_t = 0.0
				_line += 1
				if _line >= _lines.size():
					_phase = "linger"
					_heard(lv, t)
			elif _t > LINE_S * 6.0:          # the strip has been busy all this while: another time
				_let_go(lv, "no gap to speak in")
				_cool = COOL_S
		"linger":
			if not _ctx.is_empty():
				_t = 0.0
			elif _t > (LINGER_S if not _hearing else LINGER_S * 4.0):
				_let_go(lv)


## The next line, over the speaker's head or on the strip. False when the strip has something else up.
func _speak(lv: Node, res: ValleyResidents, _me: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _speak_q86(lv, res, _me)
	ValleyLife.QE("valley_matters._speak", _qt)
	return _qr


func _speak_q86(lv: Node, res: ValleyResidents, _me: Vector2) -> bool:
	var l: Array = _lines[_line]
	var a := res.agent(_pair[0 if String(l[0]) == "a" else 1].key)
	var m := TownMatters.matter(String(_tm(lv).cur["id"]))
	var body := lv.get(&"player_actor") as Node3D
	var said := res.gate != null and res.gate.say(String((m[String(l[0])] as Dictionary)["name"]), String(l[1]), {"exchange": true, "speaker_pos": a.pos, "listener_pos": body.global_position,
		"head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7})
	if said and a.rig != null and is_instance_valid(a.rig) and (a.rig as Object).has_method(&"talk"):
		a.rig.call(&"talk", minf(LINE_S - 0.8, VoxelRig.speech_secs(String(l[1]))))
	return said


## They have had it out in his hearing: once a day, once at the hall; the journal's rumours keep who and what.
func _heard(lv: Node, t: TownMatters) -> void:
	var _qt := ValleyLife.QB()
	_heard_q86(lv, t)
	ValleyLife.QE("valley_matters._heard", _qt)


func _heard_q86(lv: Node, t: TownMatters) -> void:
	if _hearing:
		t.cur["heard_at_hall"] = t.day
	else:
		t.cur["talked_day"] = t.day
	t.cur["heard"] = int(t.cur["heard"]) + 1
	log.append({"day": t.day, "what": "hearing" if _hearing else "heard", "id": String(t.cur["id"])})
	var s := _session(lv)
	if s.quest_log != null:
		s.quest_log.record_rumor(_slot(lv), {"rumor_id": "matter_%s_%d" % [String(t.cur["id"]), int(t.cur["began"])], "settlement_id": s.active_settlement_id,
			"tick": int(s.chronicle.call(&"get_tick")), "text": TownMatters.word("rumour", names(String(t.cur["id"])))})


static func names(id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = names_q86(id)
	ValleyLife.QE("valley_matters.names", _qt)
	return _qr


static func names_q86(id: String) -> Dictionary:
	var m := TownMatters.matter(id)
	return {"a": String((m["a"] as Dictionary)["name"]), "b": String((m["b"] as Dictionary)["name"]), "title": String(m["title"])}


# ------------------------------------------------------------------ the runner

## Somebody of the town is on his way to the player now (WarMessenger waits for him).
static func runner_out(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = runner_out_q86(lv)
	ValleyLife.QE("valley_matters.runner_out", _qt)
	return _qr


static func runner_out_q86(lv: Node) -> bool:
	if lv == null or not lv.has_meta(ValleyLife.META):
		return false
	var vm := ValleyLife.of(lv).provider(NAME) as ValleyMatters
	return vm != null and vm._run != null


func _send_runner(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_send_runner_q86(lv)
	ValleyLife.QE("valley_matters._send_runner", _qt)


func _send_runner_q86(lv: Node) -> void:
	var t := _tm(lv)
	var res := _res(lv)
	if t == null or res == null or not _free(lv) or not _ctx.is_empty() or WarMessenger.afoot(lv, _slot(lv)):
		return
	var n := t.next_news(_slot(lv))
	if n.is_empty() or _hour(lv) < 7.0 or _hour(lv) >= 21.0:
		return
	var m := TownMatters.matter(String(n["id"]))
	var me := _player(lv)
	var best := RUN_LEASH_M
	var key := ""
	if String(n["kind"]) == "after":
		key = t.seeker(_slot(lv), n)
		if key == "":
			t.news_told(_slot(lv))               # he has heard it from that one already
			return
	for a: ValleyResidents.Agent in res.agents:
		if String(n["kind"]) == "after":
			break
		if (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK) or res.external_hold.has(a.eid) or a.seated or a.speaker == "" or a.age == "child" or a.key == _last_runner \
				or String(a.person.get("role", "")) in ((TownMatters.data()["rules"] as Dictionary)["runner_not"] as Array) or a.activity == "stall_front" or a.key in [String((m["a"] as Dictionary)["key"]), String((m["b"] as Dictionary)["key"])]:
			continue
		var d := me.distance_to(Vector2(a.pos.x, a.pos.z))
		if d < best:
			best = d
			key = a.key
	if key != "":
		_run = _take(res, key, me, me)
		_run_words = "after_bark" if String(n["kind"]) == "after" else "runner_bark"
		_last_runner = key
		_run_since = _now(lv)
	_run_t = 0.0
	_run_called = false
	_run_cool = 20.0


func _tick_runner(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_tick_runner_q86(lv, dt)
	ValleyLife.QE("valley_matters._tick_runner", _qt)


func _tick_runner_q86(lv: Node, dt: float) -> void:
	if _run == null:
		return
	var res := _res(lv)
	var t := _tm(lv)
	var me := _player(lv)
	if res == null or t == null or (_now(lv) - _run_since > STALE_MIN and _ctx.is_empty()) or not _held(res, _run) or (not _free(lv)) or t.next_news(_slot(lv)).is_empty() and String(_ctx.get("kind", "")) != "news":
		_end_run(lv)
		return
	var a := res.agent(_run.key)
	var here := Vector2(a.pos.x, a.pos.z)
	if here.distance_to(me) > RUN_LEASH_M:
		_end_run(lv)
		_run_cool = COOL_S
		return
	_run.goal = WalkRound.outside(me)
	if _walk(res, _run, RUN if here.distance_to(me) > 7.0 else STRIDE, RUN_STOP_M, dt):
		_face(a, me, dt)
		_run_t += dt
		if not _run_called and res.gate != null:
			_run_called = res.gate.say(a.speaker, TownMatters.word(_run_words), {"exchange": true, "speaker_pos": a.pos, "listener_pos": (lv.get(&"player_actor") as Node3D).global_position,
				"head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7})
		if _run_t > RUN_WAIT_S and _ctx.is_empty():
			_end_run(lv)                     # he would not listen: he tries again later, and the third time calls it out
			_run_cool = COOL_S
			_run_tries += 1
			if _run_tries >= 3:
				ValleyFirstHour.tell(lv, news_text(t, t.next_news(_slot(lv)), _slot(lv)), "story")
				t.news_told(_slot(lv))
				_run_tries = 0


func _end_run(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_end_run_q86(lv)
	ValleyLife.QE("valley_matters._end_run", _qt)


func _end_run_q86(lv: Node) -> void:
	_release(_res(lv), _run)
	_run = null
	_run_called = false


static func news_text(t: TownMatters, n: Dictionary, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = news_text_q86(t, n, slot)
	ValleyLife.QE("valley_matters.news_text", _qt)
	return _qr


static func news_text_q86(t: TownMatters, n: Dictionary, slot: int) -> String:
	if n.is_empty():
		return ""
	var id := String(n["id"])
	if String(n["kind"]) == "after":
		return "\"%s\"" % String(t.after_line(slot, t.seeker(slot, n)).get("text", ""))
	var m := TownMatters.matter(id)
	var won := String(n.get("won", ""))
	var s := String((t.cur.get("said", {}) as Dictionary).get(str(slot), "a")) if String(n["kind"]) == "sits" else won
	var args := names(id)
	for row: Dictionary in t.past:               # his own side sends to him, won or lost
		if String(n["kind"]) == "ends" and String(row["id"]) == id and int(row["day"]) == int(n["day"]):
			s = String((row["worked"] as Dictionary).get(str(slot), (row["said"] as Dictionary).get(str(slot), won)))
	args["who"] = String((m[s if s != "" else "a"] as Dictionary)["name"])
	if String(n["kind"]) == "sits":
		return TownMatters.word("runner_sits", args)
	args["text"] = String(((m["ends"] as Dictionary)[won] as Dictionary)["text"])
	return TownMatters.word("runner_ends" if s == won else "runner_lost", args)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q86(lv, pos, _fwd)
	ValleyLife.QE("valley_matters.interact_candidates", _qt)
	return _qr


func interact_candidates_q86(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var res := _res(lv)
	var t := _tm(lv)
	if res == null or t == null:
		return out
	if _phase in ["talk", "linger"] and not t.cur.is_empty():
		var mid := (_spot[0] + _spot[1]) * 0.5
		out.append({"id": PREFIX + "pair", "what": "pair", "pos": Vector3(mid.x, pos.y, mid.y), "reach": REACH_M, "fixed": true, "bias_deg": 60.0})
	if _run != null and _run_called:
		var a := res.agent(_run.key)
		out.append({"id": PREFIX + "runner", "what": "runner", "who": a.speaker, "pos": Vector3(a.pos.x, pos.y, a.pos.z), "reach": 3.2, "fixed": true, "bias_deg": 60.0})
	for p: Dictionary in t.past:                 # a week later: a keeper at his stall (the others in their own talk)
		for s: String in TownMatters.SIDES:
			var k := String((TownMatters.matter(String(p["id"]))[s] as Dictionary)["key"])
			var a := res.agent(k)
			if a == null or a.activity != "stall_front" or a.phase != ValleyResidents.PH_AT or a.pos.distance_to(pos) > 8.0 or t.after_line(_slot(lv), k).is_empty():
				continue
			out.append({"id": PREFIX + "after:" + k, "what": "after", "key": k, "who": a.speaker, "pos": Vector3(a.pos.x, pos.y, a.pos.z), "reach": AFTER_M, "fixed": true, "bias_deg": 30.0})
	return out


func interact_prompt(lv: Node, c: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q86(lv, c)
	ValleyLife.QE("valley_matters.interact_prompt", _qt)
	return _qr


func interact_prompt_q86(lv: Node, c: Dictionary) -> String:
	match String(c.get("what", "")):
		"pair":
			var t := _tm(lv)
			return "" if t.cur.is_empty() else "[@interact] " + TownMatters.word("hearing_prompt" if _hearing else "prompt", names(String(t.cur["id"])))
		"runner", "after":
			return "[@interact] " + TownMatters.word("runner_prompt", {"who": String(c.get("who", ""))})
	return ""


func use_interact_target(lv: Node, c: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q86(lv, c)
	ValleyLife.QE("valley_matters.use_interact_target", _qt)
	return _qr


func use_interact_target_q86(lv: Node, c: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	var t := _tm(lv)
	_said = ""
	match String(c.get("what", "")):
		"pair":
			if t.cur.is_empty():
				return false
			_ctx = {"kind": "hearing" if _hearing else "matter"}
			if _phase == "talk":                 # he broke in: they turn to him
				_phase = "linger"
				_heard(lv, t)
		"runner":
			var n := t.next_news(_slot(lv))
			if n.is_empty():
				return false
			_ctx = {"kind": "news", "who": String(c.get("who", "")), "text": news_text(t, n, _slot(lv)), "id": String(n["id"])}
			if String(n["kind"]) == "after":
				var al := t.after_line(_slot(lv), t.seeker(_slot(lv), n))
				t.told(_slot(lv), int(al.get("row", -1)), String(al.get("side", "a")))
				log.append({"day": t.day, "what": "after", "id": String(n["id"]), "yours": bool(al.get("yours", false))})
			t.news_told(_slot(lv))
			_run_tries = 0
			log.append({"day": t.day, "what": "news", "id": String(n["id"]), "of": String(n["kind"])})
		"after":
			var al := t.after_line(_slot(lv), String(c["key"]))
			if al.is_empty():
				return false
			t.told(_slot(lv), int(al["row"]), String(al["side"]))
			_ctx = {"kind": "after", "who": String(c.get("who", "")), "text": "\"%s\"" % String(al["text"]), "id": String(al["id"])}
			log.append({"day": t.day, "what": "after", "id": String(al["id"]), "yours": bool(al["yours"])})
		_:
			return false
	_present(lv)
	return true


# ------------------------------------------------------------------ the card

static func _choice(id: String, text: String, hint := "", enabled := true) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _choice_q86(id, text, hint, enabled)
	ValleyLife.QE("valley_matters._choice", _qt)
	return _qr


static func _choice_q86(id: String, text: String, hint := "", enabled := true) -> Dictionary:
	return {"id": id, "text": text, "hint": hint, "enabled": enabled}


## Why his work for `s` cannot be done now, "" when it can.
static func work_refused(lv: Node, s: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = work_refused_q86(lv, s)
	ValleyLife.QE("valley_matters.work_refused", _qt)
	return _qr


static func work_refused_q86(lv: Node, s: String) -> String:
	var t := _tm(lv)
	var why := t.work_why(_slot(lv), s)
	if why != "":
		return why
	if t.task_of(_slot(lv)) == s:
		return "done"
	var w: Dictionary = (TownMatters.matter(String(t.cur["id"]))["work"] as Dictionary)[s]
	if String(w["do"]) in ["buy_grain", "pay_in"] and ValleyManor.of(_session(lv)).purse_of(_slot(lv)) < int(w["cost"]):
		return "cost"
	if String(w["do"]) == "give_grain" and _session(lv).deeds.pack_grain(_slot(lv)) < int(w["grain"]):
		return "grain"
	return ""


static func when_text(t: TownMatters) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = when_text_q86(t)
	ValleyLife.QE("valley_matters.when_text", _qt)
	return _qr


static func when_text_q86(t: TownMatters) -> String:
	var n := int(t.cur["decide"]) - t.day
	return TownMatters.word("today" if n <= 0 else ("tomorrow" if n == 1 else "days"), {"n": n})


## Which way the councillors lean now, in words.
static func leans(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = leans_q86(lv)
	ValleyLife.QE("valley_matters.leans", _qt)
	return _qr


static func leans_q86(lv: Node) -> String:
	var t := _tm(lv)
	var c := ValleyCouncil.of(_session(lv))
	if t.cur.is_empty() or c == null or String(t.cur["motion"]) == "":
		return ""
	var v := c.ledger().leaning(c.town_faction(), String(t.cur["motion"]))
	return TownMatters.word("leans_even" if v.x == v.y else ("leans_a" if v.x > v.y else "leans_b"), names(String(t.cur["id"])))


func card_spec(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q86(lv)
	ValleyLife.QE("valley_matters.card_spec", _qt)
	return _qr


func card_spec_q86(lv: Node) -> Dictionary:
	var kind := String(_ctx.get("kind", ""))
	if kind in ["news", "after"]:
		return {"title": TownMatters.word("runner_title") if kind == "news" else String(_ctx["who"]), "subtitle": String(_ctx["who"]) if kind == "news" else _cap(String(names(String(_ctx["id"]))["title"])),
			"body": String(_ctx["text"]), "choices": [_choice("close", TownMatters.word("runner_close", {"who": String(_ctx["who"]).get_slice(" ", 0)}))], "show_hints": true}
	var t := _tm(lv)
	if t.cur.is_empty():
		return {"title": "", "body": _said, "choices": [_choice("close", TownMatters.word("leave"))], "show_hints": true}
	var slot := _slot(lv)
	var id := String(t.cur["id"])
	var m := TownMatters.matter(id)
	var body := String(m["about"])
	if kind == "hearing":
		body = TownMatters.word("hearing", {"leans": leans(lv)}) + "\n\n" + body
	if _said != "":
		body = _said + "\n\n" + (TownMatters.word("hearing", {"leans": leans(lv)}) if kind == "hearing" else "")
	var facts: Array = [{"k": TownMatters.word("fact_when"), "v": when_text(t)}, {"k": TownMatters.word("fact_money"), "v": str(ValleyManor.of(_session(lv)).purse_of(slot))},
		{"k": TownMatters.word("fact_grain"), "v": str(_session(lv).deeds.pack_grain(slot))}]
	var choices: Array = []
	for s: String in TownMatters.SIDES:
		var p: Dictionary = m[s]
		if not (t.cur["said"] as Dictionary).has(str(slot)):
			choices.append(_choice("side:" + s, TownMatters.word("side", {"who": p["name"]}), String(p["want"])))
		var why := work_refused(lv, s)
		var w: Dictionary = (m["work"] as Dictionary)[s]
		if why != "done" and kind == "matter":
			choices.append(_choice("work:" + s, String(w["label"]), String(p["want"]) if why == "" else TownMatters.word("why_" + why), why == ""))
		if kind == "hearing" and _may_vote(lv):
			choices.append(_choice("vote:" + s, TownMatters.word("vote", {"who": p["name"]}), TownMatters.word("vote_hint")))
	choices.append(_choice("close", TownMatters.word("leave")))
	return {"title": _cap(String(m["title"])), "subtitle": TownMatters.word("subtitle", names(id)), "body": body, "facts": facts, "choices": choices, "show_hints": true}


static func _cap(s: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _cap_q86(s)
	ValleyLife.QE("valley_matters._cap", _qt)
	return _qr


static func _cap_q86(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _rank(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _rank_q86(lv)
	ValleyLife.QE("valley_matters._rank", _qt)
	return _qr


static func _rank_q86(lv: Node) -> int:
	var c := ValleyCouncil.of(_session(lv))
	return int(c.ledger().get_faction_rep(_slot(lv), c.town_faction()).get("rank_index", 0)) if c != null and c.ledger() != null else 0


## A councillor of this realm who has not voted on it.
static func _may_vote(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _may_vote_q86(lv)
	ValleyLife.QE("valley_matters._may_vote", _qt)
	return _qr


static func _may_vote_q86(lv: Node) -> bool:
	var c := ValleyCouncil.of(_session(lv))
	var t := _tm(lv)
	return c != null and String(t.cur.get("motion", "")) != "" and _rank(lv) >= int((FactionLedger.RANK_VERBS["cast_council_vote"] as Dictionary)["min_rank"]) \
		and not (c.ledger().get_motion(c.town_faction(), String(t.cur["motion"])).get("player_votes", {}) as Dictionary).has(str(_slot(lv)))


func _present(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_present_q86(lv)
	ValleyLife.QE("valley_matters._present", _qt)


func _present_q86(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MattersCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(func() -> void: _ctx = {})
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card.present(card_spec(lv))
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_card_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q86(id)
	ValleyLife.QE("valley_matters._on_card_choice", _qt)


func _on_card_choice_q86(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv != null:
		choose(lv, id)


## One choice of the card for the local slot (its buttons call this).
func choose(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q86(lv, id)
	ValleyLife.QE("valley_matters.choose", _qt)
	return _qr


func choose_q86(lv: Node, id: String) -> Dictionary:
	if id == "close":
		var was_run := String(_ctx.get("kind", "")) == "news"
		if _card != null and is_instance_valid(_card):
			_card.dismiss()
		_ctx = {}
		if was_run:
			_end_run(lv)
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		return {"ok": true}
	last = act(lv, id)
	_said = String(last.get("text", ""))
	if _card != null and is_instance_valid(_card) and not _ctx.is_empty():
		_present(lv)
	return last


## His word, his work or his vote: what it does to the matter and to the world. {ok, why, text}
func act(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = act_q86(lv, id)
	ValleyLife.QE("valley_matters.act", _qt)
	return _qr


func act_q86(lv: Node, id: String) -> Dictionary:
	var t := _tm(lv)
	var s := id.get_slice(":", 1)
	if t.cur.is_empty() or not (s in TownMatters.SIDES):
		return {"ok": false, "why": "none"}
	var slot := _slot(lv)
	var who := String((TownMatters.matter(String(t.cur["id"]))[s] as Dictionary)["name"])
	match id.get_slice(":", 0):
		"side":
			var strength := clampi(_rank(lv), 0, 2)
			var r := t.side(slot, s, strength)
			if not bool(r["ok"]):
				return r
			_sway(lv, s, int(((TownMatters.data()["rules"] as Dictionary)["sway"]["word"] as Array)[strength]))
			log.append({"day": t.day, "what": "side", "id": String(t.cur["id"]), "side": s})
			return {"ok": true, "text": TownMatters.word("side_said", {"who": who})}
		"work":
			return _work(lv, t, s)
		"vote":
			if not _may_vote(lv):
				return {"ok": false, "why": "rank"}
			var v := ValleyCouncil.of(_session(lv)).vote(slot, String(t.cur["motion"]), "aye" if s == "a" else "nay")
			return {"ok": bool(v.get("ok", false)), "text": TownMatters.word("voted", {"who": who}) if bool(v.get("ok", false)) else String(v.get("text", ""))}
	return {"ok": false, "why": "none"}


## A matter of the council's: what was said for or against moves the councillors, within the ledger's bounds.
static func _sway(lv: Node, s: String, by: int) -> void:
	var _qt := ValleyLife.QB()
	_sway_q86(lv, s, by)
	ValleyLife.QE("valley_matters._sway", _qt)


static func _sway_q86(lv: Node, s: String, by: int) -> void:
	var t := _tm(lv)
	var c := ValleyCouncil.of(_session(lv))
	if c != null and String(t.cur.get("motion", "")) != "":
		c.ledger().petition(c.town_faction(), String(t.cur["motion"]), by if s == "a" else -by)


func _work(lv: Node, t: TownMatters, s: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _work_q86(lv, t, s)
	ValleyLife.QE("valley_matters._work", _qt)
	return _qr


func _work_q86(lv: Node, t: TownMatters, s: String) -> Dictionary:
	var why := work_refused(lv, s)
	if why != "":
		return {"ok": false, "why": why, "text": TownMatters.word("why_" + why)}
	var ses := _session(lv)
	var slot := _slot(lv)
	var id := String(t.cur["id"])
	var m := TownMatters.matter(id)
	var w: Dictionary = (m["work"] as Dictionary)[s]
	var text := String(w["text"])
	if String(w["do"]) == "names":
		t.take_task(slot, s)
		log.append({"day": t.day, "what": "paper", "id": id, "side": s})
		return {"ok": true, "text": text}
	var money := int(w.get("pay", 0)) - int(w.get("cost", 0))
	var body := lv.get(&"player_actor") as Node3D
	var dp: Variant = lv.get(&"deeds_presenter")
	var eyes: Array = (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter and is_instance_valid(dp) else []
	var to := String((m[s] as Dictionary)["key"])
	var opts := {"victim_key": to, "pos": body.global_position, "observers": eyes, "magnitude": 0.7, "coin": absi(money), "subkind": "matter"}  # theme-lint: ok (ValleyDeeds.record option key)
	match String(w["do"]):
		"give_grain":
			ses.deeds.deliver_grain(slot, body.global_position, eyes, int(w["grain"]))
		"buy_grain":
			if not ValleyManor.of(ses).purse_move(slot, money):
				return {"ok": false, "why": "cost", "text": TownMatters.word("why_cost")}
			ses.deeds._pack_adjust(slot, 0, int(w["grain"]), String(w["label"]), text)
			ses.deeds.record(slot, &"Trade", opts)
		_:
			if not ValleyManor.of(ses).purse_move(slot, money):
				return {"ok": false, "why": "cost", "text": TownMatters.word("why_cost")}
			if String(w["do"]) == "lie":
				opts["victim_key"] = String((m[TownMatters.other(s)] as Dictionary)["key"])
			ses.deeds.record(slot, {"lie": &"Lie", "pay_in": &"Gift"}.get(String(w["do"]), &"Trade"), opts)
	t.work(slot, s)
	log.append({"day": t.day, "what": "work", "id": id, "side": s})
	return {"ok": true, "text": text}


# ------------------------------------------------------------------ in a resident's own talk

static func _of_talk(talk: Object) -> ValleyMatters:
	var _qt := ValleyLife.QB()
	var _qr: ValleyMatters = _of_talk_q86(talk)
	ValleyLife.QE("valley_matters._of_talk", _qt)
	return _qr


static func _of_talk_q86(talk: Object) -> ValleyMatters:
	var host: Node = talk.get(&"host") as Node if talk != null else null
	var vl := ValleyLife.of(host) if host != null else null
	return vl.provider(NAME) as ValleyMatters if vl != null else null


## ValleyTalk._decorate: a word about a matter a week old; for the two of one that he has heard, "what is it between you";
## for the rest, who is at odds and whom they hold with, and the paper he carries.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_decorate_q86(talk, out, npc, opening)
	ValleyLife.QE("valley_matters.talk_decorate", _qt)
	return _qr


static func talk_decorate_q86(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var vm := _of_talk(talk)
	if vm == null or bool(out.get("closed", false)):
		return out
	var lv := talk.get(&"host") as Node
	var t := _tm(lv)
	var key := String(talk.get(&"talking_key"))
	var slot := _slot(lv)
	if t == null or key == "":
		return out
	if opening:
		var al := t.after_line(slot, key)
		if not al.is_empty():
			t.told(slot, int(al["row"]), String(al["side"]))
			var lines: Array = out.get("lines", [])
			lines.append({"who": npc, "text": String(al["text"]), "kind": "matters"})
			out["lines"] = lines
			vm.log.append({"day": t.day, "what": "after", "id": String(al["id"]), "yours": bool(al["yours"])})
		elif not t.cur.is_empty() and not vm._folk_said.has(_folk_key(t, key)) and _side_of(t, key) == "":
			var nth: int = vm._folk_said.size() + t.count      # not the same words from two mouths running
			vm._folk_said[_folk_key(t, key)] = true
			t.cur["told"] = true
			var says: Array = (TownMatters.data()["words"] as Dictionary)["folk_open"]
			var ls: Array = out.get("lines", [])
			ls.append({"who": npc, "text": String(says[posmod(nth, says.size())]).format(_folk_args(t, key)), "kind": "matters"})
			out["lines"] = ls
			vm.log.append({"day": t.day, "what": "folk", "id": String(t.cur["id"]), "key": key})
	out["menu"] = _with_rows(lv, out.get("menu", []), key, false)
	return out


var _folk_said: Dictionary = {}          # who has brought up which matter to him (once each)


static func _folk_key(t: TownMatters, key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _folk_key_q86(t, key)
	ValleyLife.QE("valley_matters._folk_key", _qt)
	return _qr


static func _folk_key_q86(t: TownMatters, key: String) -> String:
	return "%s:%d:%s" % [String(t.cur["id"]), int(t.cur["began"]), key]


## "a" or "b" when `key` is one of the two, else "".
static func _side_of(t: TownMatters, key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _side_of_q86(t, key)
	ValleyLife.QE("valley_matters._side_of", _qt)
	return _qr


static func _side_of_q86(t: TownMatters, key: String) -> String:
	for s: String in TownMatters.SIDES:
		if String((TownMatters.matter(String(t.cur["id"]))[s] as Dictionary)["key"]) == key:
			return s
	return ""


static func _folk_args(t: TownMatters, key: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _folk_args_q86(t, key)
	ValleyLife.QE("valley_matters._folk_args", _qt)
	return _qr


static func _folk_args_q86(t: TownMatters, key: String) -> Dictionary:
	var args := names(String(t.cur["id"]))
	args["Title"] = _cap(String(args["title"]))
	args["who"] = String((TownMatters.matter(String(t.cur["id"]))[t.holds_with(key)] as Dictionary)["name"])
	args["when"] = when_text(t)
	return args


## A word in passing about the matter that is on, for the residents' own barks ("" when none is on or it is too long).
static func town_bark(lv: Node, key: String, max_chars: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = town_bark_q86(lv, key, max_chars)
	ValleyLife.QE("valley_matters.town_bark", _qt)
	return _qr


static func town_bark_q86(lv: Node, key: String, max_chars: int) -> String:
	var t := _tm(lv)
	if t != null and not t.after_line(_slot(lv), key).is_empty():
		var call := TownMatters.word("after_bark")
		return call if call.length() <= max_chars else ""
	if t == null or t.cur.is_empty() or _side_of(t, key) != "" or posmod(t.day + key.hash(), 3) != 0:
		return ""
	var says: Array = (TownMatters.data()["words"] as Dictionary)["folk_barks"]
	var out := String(says[posmod(key.hash() + t.day, says.size())]).format(_folk_args(t, key))
	return out if out.length() <= max_chars else ""


static func _with_rows(lv: Node, menu_in: Array, key: String, about: bool) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _with_rows_q86(lv, menu_in, key, about)
	ValleyLife.QE("valley_matters._with_rows", _qt)
	return _qr


static func _with_rows_q86(lv: Node, menu_in: Array, key: String, about: bool) -> Array:
	var t := _tm(lv)
	var slot := _slot(lv)
	var rows: Array = []
	if not t.cur.is_empty():
		var m := TownMatters.matter(String(t.cur["id"]))
		for s: String in TownMatters.SIDES:
			if String((m[s] as Dictionary)["key"]) != key:
				continue
			if not about:
				rows.append({"id": PREFIX + "about", "label": TownMatters.word("about_row", {"other": (m[TownMatters.other(s)] as Dictionary)["name"]})})
				continue
			if not (t.cur["said"] as Dictionary).has(str(slot)):
				rows.append({"id": PREFIX + "side:" + s, "label": TownMatters.word("side_row")})
			if work_refused(lv, s) == "":
				rows.append({"id": PREFIX + "work:" + s, "label": String(((m["work"] as Dictionary)[s] as Dictionary)["label"])})
		if _side_of(t, key) == "" and not about:
			rows.append({"id": PREFIX + "folk", "label": TownMatters.word("folk_row", names(String(t.cur["id"])))})
		var task := t.task_of(slot)
		if task != "" and not (t.cur["worked"] as Dictionary).has(str(slot)) and not (key in t.names_on(slot)) and not (key in t.asked(slot)) \
				and key != String((m["a"] as Dictionary)["key"]) and key != String((m["b"] as Dictionary)["key"]):
			rows.append({"id": PREFIX + "name", "label": TownMatters.word("names_row", {"who": (m[task] as Dictionary)["name"]})})
	if rows.is_empty():
		return menu_in
	var menu := menu_in.filter(func(r: Dictionary) -> bool: return not String(r.get("id", "")).begins_with(PREFIX))
	var at := menu.size()
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
			break
	for k in rows.size():
		menu.insert(at + k, rows[k])
	return menu


## ValleyTalk._scene_choice: the rows above. {} when it is not ours.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_choice_q86(talk, choice)
	ValleyLife.QE("valley_matters.talk_choice", _qt)
	return _qr


static func talk_choice_q86(talk: Object, choice: String) -> Dictionary:
	var vm := _of_talk(talk)
	if vm == null or not choice.begins_with(PREFIX):
		return {}
	var lv := talk.get(&"host") as Node
	var t := _tm(lv)
	var slot := _slot(lv)
	var key := String(talk.get(&"talking_key"))
	var svc: Object = talk.call(&"_service")
	var npc := int(talk.get(&"talking"))
	var pid := int(talk.call(&"_player_person"))
	if t.cur.is_empty() or svc == null or npc == 0:
		return {}
	var m := TownMatters.matter(String(t.cur["id"]))
	var what := choice.trim_prefix(PREFIX)
	var text := ""
	if what == "about":
		text = String(m["about"]) + " " + when_text(t)
	elif what == "folk":
		text = String(m["about"]) + " " + TownMatters.word("folk_holds", _folk_args(t, key))
	elif what == "name":
		text = vm.ask_name(lv, key)
	else:
		text = String(vm.act(lv, what).get("text", "")).replace("\"", "")
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": text, "kind": "matters"}],
		"menu": _with_rows(lv, svc.call(&"_menu", pid, npc, c, sess), key, what != "name"), "closed": false, "outcome": "matters"}


## `key` is asked for his name on the paper; the answer in words. The last name needed is the work done.
func ask_name(lv: Node, key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = ask_name_q86(lv, key)
	ValleyLife.QE("valley_matters.ask_name", _qt)
	return _qr


func ask_name_q86(lv: Node, key: String) -> String:
	var t := _tm(lv)
	var slot := _slot(lv)
	var s := t.task_of(slot)
	if s == "":
		return ""
	var m := TownMatters.matter(String(t.cur["id"]))
	var who := String((m[s] as Dictionary)["name"])
	if not t.would_sign(key, s):
		t.refuse_name(slot, key)
		return TownMatters.word("names_no")
	var r := t.add_name(slot, key)
	if not bool(r["ok"]):
		return ""
	log.append({"day": t.day, "what": "name", "id": String(t.cur["id"]), "n": int(r["n"])})
	var out := TownMatters.word("names_yes", {"who": who}) + " "
	if bool(r["full"]):
		_sway(lv, s, int((TownMatters.data()["rules"] as Dictionary)["sway"]["work"]))
		log.append({"day": t.day, "what": "work", "id": String(t.cur["id"]), "side": s})
		return out + TownMatters.word("names_full", {"who": who})
	return out + TownMatters.word("names_count", {"n": r["n"], "need": r["need"], "who": who})


## Tests: what the pair is doing now.
func state() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = state_q86()
	ValleyLife.QE("valley_matters.state", _qt)
	return _qr


func state_q86() -> Dictionary:
	return {"phase": _phase, "hearing": _hearing, "spot": _spot, "runner": _run.key if _run != null else "", "called": _run_called, "why": _why}
