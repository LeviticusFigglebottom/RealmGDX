class_name ValleyHamlets
extends RefCounted
## Cloud MQ, the hamlets of the near country (docs/cloud/mq/HAMLETS.md): the ValleyLife provider "hamlets". Whoever rides into one of them
## finds something that is not as it should be: it stands before the workhouse, and two people speak of it. The rest is a row in the
## talk of the residents it concerns (SettlementTalk: `decorate`, `answer`), one thing lying by a place in the country, and a third person in
## the neighbour hamlet. What he says there ends it, or he lets it be and it ends without him; the village, its neighbour, their
## prices and the travellers' talk are what that end made of them.
##
## State and rules are HamletBook's (saved, per slot). For lv.local_slot; MULTIPLAYER_READY by slot. The people are the crowd's own;
## when they are to be met is told to it (SettlementCrowd.call_out). Props are StandIns, drawn only with a display.

const NAME := "hamlets"
const ID := "hamlets:"
const ASK := "hamlet:ask:"
const DO := "hamlet:do:"
const ERRAND := "hamlet:errand:"
const POLL_S := 1.0
const REACH_M := 2.6
const CALL_M := 11.0
const PAIR_M := 9.0                   # two who speak with each other stand no further apart
const DRAW_M := 220.0                 # nearer than this the things before a workhouse stand there
const REPLY_S := 12.0                 # an answer later than this answers nothing

var last: Dictionary = {}             # the last thing done (tests)
var quiet_why := ""                   # why nobody was overheard at the last look (tests)
var log: Array[Dictionary] = []       # {day, hid, what, ...} (tests, the measure)

var _poll_t := 0.0
var _now := 0.0
var _lv_ref: WeakRef = null
var _in := ""                         # the hamlet he is in, "" on the road
var _reply: Dictionary = {}           # the second half of what is overheard: {hid, text, not, until}
var _bark_day: Dictionary = {}        # hamlet id -> the day its people were last overheard
var _card: InteractionCardPresenter = null
var _card_hid := ""
var _card_said := ""
var _bodies: StandIns = null
var _body_sig := ""
var _spots: Dictionary = {}           # hamlet id -> where the thing outside lies, once he is near enough to know the ground


static func _session(lv: Node) -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q106(lv)
	ValleyLife.QE("valley_hamlets._session", _qt)
	return _qr


static func _session_q106(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q106(lv)
	ValleyLife.QE("valley_hamlets._slot", _qt)
	return _qr


static func _slot_q106(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _tick(s: ValleySession) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_q106(s)
	ValleyLife.QE("valley_hamlets._tick", _qt)
	return _qr


static func _tick_q106(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick"))


static func today(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = today_q106(lv)
	ValleyLife.QE("valley_hamlets.today", _qt)
	return _qr


static func today_q106(lv: Node) -> int:
	return _tick(_session(lv)) / 1440


static func book(lv: Node) -> HamletBook:
	var _qt := ValleyLife.QB()
	var _qr: HamletBook = book_q106(lv)
	ValleyLife.QE("valley_hamlets.book", _qt)
	return _qr


static func book_q106(lv: Node) -> HamletBook:
	var s := _session(lv)
	return HamletBook.of(s) if s != null else null


static func of(lv: Node) -> ValleyHamlets:
	var _qt := ValleyLife.QB()
	var _qr: ValleyHamlets = of_q106(lv)
	ValleyLife.QE("valley_hamlets.of", _qt)
	return _qr


static func of_q106(lv: Node) -> ValleyHamlets:
	var vl := ValleyLife.of(lv) if lv != null else null
	return vl.provider(NAME) as ValleyHamlets if vl != null else null


static func _flat(v: Vector3) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _flat_q106(v)
	ValleyLife.QE("valley_hamlets._flat", _qt)
	return _qr


static func _flat_q106(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func _hero(lv: Node) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _hero_q106(lv)
	ValleyLife.QE("valley_hamlets._hero", _qt)
	return _qr


static func _hero_q106(lv: Node) -> Node3D:
	var a: Variant = lv.get(&"player_actor")
	return a as Node3D if a is Node3D and is_instance_valid(a) and (a as Node3D).is_inside_tree() else null


## The crowd's town of a settlement record's id.
static func town(lv: Node, rec_id: String) -> SettlementCrowd.Town:
	var _qt := ValleyLife.QB()
	var _qr: SettlementCrowd.Town = town_q106(lv, rec_id)
	ValleyLife.QE("valley_hamlets.town", _qt)
	return _qr


static func town_q106(lv: Node, rec_id: String) -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(lv)
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if String(t.rec["id"]) == rec_id:
			return t
	return null


# ------------------------------------------------------------------ the days

func on_loaded(_lv: Node) -> void:
	var _qt := ValleyLife.QB()
	on_loaded_q106(_lv)
	ValleyLife.QE("valley_hamlets.on_loaded", _qt)


func on_loaded_q106(_lv: Node) -> void:
	_in = ""
	_reply = {}
	_bark_day.clear()
	_spots.clear()
	_body_sig = "?"
	_card_hid = ""


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q106(lv, dt)
	ValleyLife.QE("valley_hamlets.on_valley_tick", _qt)


func on_valley_tick_q106(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_now += dt
	_poll_t -= dt
	if _poll_t > 0.0:
		return
	_poll_t = POLL_S
	var s := _session(lv)
	var body := _hero(lv)
	if s == null or s.chronicle == null or s.quest_log == null or body == null or SettlementTalk.crowd_of(lv) == null or bool(lv.get(&"_in_dungeon")):
		return
	var at := _flat(body.global_position)
	var was := _in
	_in = _hamlet_at(lv, at)
	if _in != was and _in != "":
		enter(lv, _in)
	_post(lv)
	sync(lv)
	_call(lv)
	_overheard(lv, body)
	_sync_bodies(lv, at)


## The hamlet he stands in: in from its rim and a little more, out again only well past it.
func _hamlet_at(lv: Node, at: Vector2) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _hamlet_at_q106(lv, at)
	ValleyLife.QE("valley_hamlets._hamlet_at", _qt)
	return _qr


func _hamlet_at_q106(lv: Node, at: Vector2) -> String:
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns:
		var hid := String(t.rec["hamlet_id"])
		if at.distance_to(t.rec["pos"]) <= float(t.rec["radius"]) + HamletBook.rule("out_m" if hid == _in else "in_m"):
			return hid
	return ""


## He rides into `hid`: its matter begins, the first time.
func enter(lv: Node, hid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = enter_q106(lv, hid)
	ValleyLife.QE("valley_hamlets.enter", _qt)
	return _qr


func enter_q106(lv: Node, hid: String) -> Dictionary:
	var b := book(lv)
	var have := b.run_of(_slot(lv), hid)
	if String(have.get("state", "")) == "posted":          # he comes of himself, or took the notice for hearsay
		have["state"] = "seen"
		have["day"] = today(lv)
		log.append({"day": have["day"], "hid": hid, "what": "seen", "matter": have["matter"]})
	if not have.is_empty():
		return have
	var ctx := context(lv, hid)
	if ctx.is_empty():
		return {}
	var run := b.begin(_slot(lv), ctx)
	if not run.is_empty():
		log.append({"day": int(run["day"]), "hid": hid, "what": "seen", "matter": run["matter"]})
	return run


## What HamletBook.begin wants to know of the hamlet `hid`, {} when it stands alone.
static func context(lv: Node, hid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = context_q106(lv, hid)
	ValleyLife.QE("valley_hamlets.context", _qt)
	return _qr


static func context_q106(lv: Node, hid: String) -> Dictionary:
	var sc := SettlementTalk.crowd_of(lv)
	var me: SettlementCrowd.Town = null
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if String(t.rec["hamlet_id"]) == hid:
			me = t
	if me == null:
		return {}
	var next: SettlementCrowd.Town = null
	for t: SettlementCrowd.Town in sc.towns:
		if t != me and (next == null or (t.rec["pos"] as Vector2).distance_to(me.rec["pos"]) < (next.rec["pos"] as Vector2).distance_to(me.rec["pos"])):
			next = t
	if next == null:
		return {}
	var head := ""
	for r: Dictionary in me.cast["residents"]:
		if int(r.get("person", 0)) != 0 and r.has("office") and head == "":
			head = String(r["name"])
	return {"seed": _session(lv).world_seed, "day": today(lv), "rec": me.rec, "cast": me.cast, "other": {"rec": next.rec, "cast": next.cast},
		"place": place_between(lv, me.rec, next.rec), "head": head}


## The place of the country (Y's) that lies best between two hamlets: the least way round by it, not in either, nobody's den. {id, title, pos}.
static func place_between(lv: Node, a: Dictionary, b: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = place_between_q106(lv, a, b)
	ValleyLife.QE("valley_hamlets.place_between", _qt)
	return _qr


static func place_between_q106(lv: Node, a: Dictionary, b: Dictionary) -> Dictionary:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	if vp == null:
		return {}
	vp.ensure_plan(lv)
	var not_by: Array = (HamletBook.data().get("rules", {}) as Dictionary).get("not_by", [])
	var best: Dictionary = {}
	var best_m := INF
	for row: Dictionary in vp.country_list:
		var p := _flat(row["pos"])
		var poi := String(row["poi"])
		var da := p.distance_to(a["pos"])
		var title := String((vp.wp.places.get(poi, {}) as Dictionary).get("title", ""))
		if title == "" or poi in not_by or da < float(a["radius"]) + 30.0 or p.distance_to(b["pos"]) < float(b["radius"]) + 30.0:
			continue
		var m := da * 1.3 + p.distance_to(b["pos"])           # rather nearer to the village whose matter it is
		if m < best_m:
			best_m = m
			best = {"id": String(row["id"]), "title": title, "pos": row["pos"]}
	return best


## The runs brought up to the day: one he let be ends when he is in neither village, the journal and the map say what is next.
func sync(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	sync_q106(lv)
	ValleyLife.QE("valley_hamlets.sync", _qt)


func sync_q106(lv: Node) -> void:
	var s := _session(lv)
	var b := book(lv)
	var slot := _slot(lv)
	var day := today(lv)
	for hid: String in b.runs(slot):
		var run: Dictionary = b.runs(slot)[hid]
		if HamletBook.due_left(run, day) and _in == "":
			var asked := String(run["state"]) == "asked"
			HamletBook.close(run, HamletBook.LEFT, day)
			log.append({"day": day, "hid": hid, "what": "ended", "end": HamletBook.LEFT})
			if asked:
				s.quest_log.mark_moot(slot, HamletBook.QUEST + hid, _tick(s), "left", String(run["sum"]))
		_way_there(lv, s, slot, run, day)


func _way_there(lv: Node, s: ValleySession, slot: int, run: Dictionary, day: int) -> void:
	var _qt := ValleyLife.QB()
	_way_there_q106(lv, s, slot, run, day)
	ValleyLife.QE("valley_hamlets._way_there", _qt)


func _way_there_q106(lv: Node, s: ValleySession, slot: int, run: Dictionary, day: int) -> void:
	var qid := HamletBook.QUEST + String(run["hid"])
	var mk := MapKnowledge.of(s)
	var a := HamletBook.args(run)
	var words := ""
	var at := Vector3.INF
	if String(run["state"]) == "asked":
		var g := HamletBook.goal(run)
		s.quest_log.set_objective(slot, qid, HamletBook.objective(run))
		at = goal_pos(lv, run)
		words = HamletBook.word("pin_trace", a) if String(g["who"]) == HamletBook.TRACE else HamletBook.word("pin", a.merged({"who": a[String(g["who"])]}))
	else:
		var w := HamletBook.after(run, day)
		if not w.is_empty():
			at = person_pos(lv, run, String(w["role"]))
			words = HamletBook.word("pin", a.merged({"who": a[String(w["role"])]}))
	var m := mk.mark_of(slot, ID + String(run["hid"]))
	if at == Vector3.INF:
		if not m.is_empty() and String(m.get("state", "")) != "faded":
			mk.confirm(slot, ID + String(run["hid"]), "faded", "", _tick(s))
	elif m.is_empty() or String(m.get("state", "")) == "faded" or String(m.get("words", "")) != words:
		mk.mark(slot, {"id": ID + String(run["hid"]), "kind": "story", "pos": at, "words": words, "source": NAME, "state": "known", "tick": _tick(s)})


## Where the next step is (QuestWhere): the person where they stand, or where they will stand at their hour; the thing outside.
static func goal_pos(lv: Node, run: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = goal_pos_q106(lv, run)
	ValleyLife.QE("valley_hamlets.goal_pos", _qt)
	return _qr


static func goal_pos_q106(lv: Node, run: Dictionary) -> Vector3:
	var g := HamletBook.goal(run)
	if g.is_empty():
		return Vector3.INF
	if String(g["who"]) == HamletBook.TRACE:
		return of(lv).trace_spot(lv, run)
	return person_pos(lv, run, String(g["who"]))


static func person_pos(lv: Node, run: Dictionary, role: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = person_pos_q106(lv, run, role)
	ValleyLife.QE("valley_hamlets.person_pos", _qt)
	return _qr


static func person_pos_q106(lv: Node, run: Dictionary, role: String) -> Vector3:
	var p: Dictionary = run["people"][role]
	var a := agent(lv, String(p["key"]))
	if a != null and (a.drawn or a.town.live) and a.phase != SettlementCrowd.PH_INDOORS:
		SettlementTalk.crowd_of(lv).stand(a)      # (one not drawn has his day's place, but his body is where it was last seen)
		return a.pos
	var t := town(lv, String(run["other"] if int(p["far"]) == 1 else run["id"]))
	if t == null:
		return Vector3.INF
	var c: Vector2 = t.rec["pos"]
	var h := WildEncounters.hour_of(lv)
	for span: Array in p["hours"]:
		if h < float(span[1]) or span == (p["hours"] as Array).back():
			for b: Dictionary in t.rec["buildings"]:
				if String(b["id"]) == String(span[3]):
					c = b["door"]
			for pc: Dictionary in t.rec.get("centre_pieces", []):
				if String(span[2]) == "centre" and String(pc["type"]) == String(span[3]):
					c = pc["pos"]
			break
	return _ground(lv, c)


static func agent(lv: Node, key: String) -> SettlementCrowd.Agent:
	var _qt := ValleyLife.QB()
	var _qr: SettlementCrowd.Agent = agent_q106(lv, key)
	ValleyLife.QE("valley_hamlets.agent", _qt)
	return _qr


static func agent_q106(lv: Node, key: String) -> SettlementCrowd.Agent:
	var sc := SettlementTalk.crowd_of(lv)
	return sc.agent(key) if sc != null else null


static func _ground(lv: Node, p: Vector2) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _ground_q106(lv, p)
	ValleyLife.QE("valley_hamlets._ground", _qt)
	return _qr


static func _ground_q106(lv: Node, p: Vector2) -> Vector3:
	return Vector3(p.x, float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.y)), p.y)


## QuestWhere: {"at": {pos, person, tall}} of the journal entry `qid`, {} when it is none of these.
static func quest_at(lv: Node, slot: int, qid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = quest_at_q106(lv, slot, qid)
	ValleyLife.QE("valley_hamlets.quest_at", _qt)
	return _qr


static func quest_at_q106(lv: Node, slot: int, qid: String) -> Dictionary:
	var b := book(lv)
	var e := b.errand_by_quest(slot, qid) if b != null else {}
	if not e.is_empty():
		var as_run := {"id": e["rec"], "other": e["rec"], "people": {"who": {"key": e["key"], "far": 0, "hours": e["hours"]}}}
		var x := agent(lv, String(e["key"]))
		var seen := x != null and x.phase != SettlementCrowd.PH_INDOORS
		return {"at": {"pos": person_pos(lv, as_run, "who"), "person": seen, "tall": 1.7 if seen else 0.0}} if String(e["state"]) == "taken" else {}
	var run := b.run_by_quest(slot, qid) if b != null else {}
	if run.is_empty() or String(run["state"]) != "asked" or of(lv) == null:
		return {}
	var g := HamletBook.goal(run)
	var a: SettlementCrowd.Agent = null if String(g["who"]) == HamletBook.TRACE else agent(lv, String(run["people"][String(g["who"])]["key"]))
	var there := a != null and a.phase != SettlementCrowd.PH_INDOORS
	return {"at": {"pos": goal_pos(lv, run), "person": there, "tall": 1.7 if there else 0.0}}


# ------------------------------------------------------------------ what hangs on the board at home, and the way out

## Once a day, when nobody guides him any more and he is at home: a notice from one of the villages (HamletBook.post), the nearest first.
func _post(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_post_q106(lv)
	ValleyLife.QE("valley_hamlets._post", _qt)


func _post_q106(lv: Node) -> void:
	var b := book(lv)
	var slot := _slot(lv)
	if _in != "" or today(lv) <= int(b.posts(slot)["day"]) or guided(lv):
		return
	var near: Array = []
	var dirs := {}
	for t: SettlementCrowd.Town in _by_nearness(lv, HOME):
		var ctx := context(lv, String(t.rec["hamlet_id"]))
		if not ctx.is_empty():
			near.append(ctx)
			dirs[String(t.rec["hamlet_id"])] = _dir(lv, HOME, t.rec["pos"])
	var got := b.post(slot, near, dirs, today(lv), _session(lv).world_seed)
	if not got.is_empty():
		log.append({"day": today(lv), "hid": got["hid"], "what": "posted", "kind": got["kind"]})


const HOME := Vector2.ZERO


## Still on the guided road, or in the first hour of a journey that has not been asked yet whether it wants one.
static func guided(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = guided_q106(lv)
	ValleyLife.QE("valley_hamlets.guided", _qt)
	return _qr


static func guided_q106(lv: Node) -> bool:
	var o := lv.get_node_or_null("ValleyOrientation") as ValleyOrientation
	var l := o.line() if o != null else null                    # (in a journey's first moment neither is there)
	if l != null and l.is_finished(_slot(lv)):
		return false
	return (l != null and (l.is_active(_slot(lv)) or l.offer_pending(_slot(lv)))) or ValleyFirstHour.of(lv).played_min() < 60


static func _by_nearness(lv: Node, at: Vector2) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _by_nearness_q106(lv, at)
	ValleyLife.QE("valley_hamlets._by_nearness", _qt)
	return _qr


static func _by_nearness_q106(lv: Node, at: Vector2) -> Array:
	var sc := SettlementTalk.crowd_of(lv)
	var out: Array = sc.towns.duplicate() if sc != null else []
	out.sort_custom(func(a: SettlementCrowd.Town, b: SettlementCrowd.Town) -> bool: return (a.rec["pos"] as Vector2).distance_to(at) < (b.rec["pos"] as Vector2).distance_to(at))
	return out


## "north-west": the way from one place to another in a word.
static func _dir(lv: Node, from: Vector2, to: Vector2) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _dir_q106(lv, from, to)
	ValleyLife.QE("valley_hamlets._dir", _qt)
	return _qr


static func _dir_q106(lv: Node, from: Vector2, to: Vector2) -> String:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	return vp._dir_word(Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y)) if vp != null else ""


## ValleyQuestBoard.notices: the rows that hang there for `slot`.
static func notices(session: Object, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = notices_q106(session, slot)
	ValleyLife.QE("valley_hamlets.notices", _qt)
	return _qr


static func notices_q106(session: Object, slot: int) -> Array:
	var b := HamletBook.of(session)
	return (b.board_rows(slot) if b != null else []).map(func(r: Dictionary) -> Dictionary:
		return r.merged({"source": NAME, "clock": HamletBook.word("posted", {"village": r["settlement_name"]}), "days_remaining": 3, "stage": "simmer", "local": true}))


## ValleyQuestBoard.accept: taken from the board, the journal says whom to see there.
static func accept(session: Object, slot: int, qid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = accept_q106(session, slot, qid)
	ValleyLife.QE("valley_hamlets.accept", _qt)
	return _qr


static func accept_q106(session: Object, slot: int, qid: String) -> Dictionary:
	var b := HamletBook.of(session)
	var run := b.run_by_quest(slot, qid)
	var tick := int(session.get(&"chronicle").call(&"get_tick"))
	if not run.is_empty() and String(run["state"]) in ["posted", "seen"]:
		run["state"] = "asked"
		run["day"] = tick / 1440
		HamletBook.mark(run, "notice")
		_enter_journal(session, slot, run, tick)
		return {"ok": true, "quest_id": qid, "source": NAME}
	var e := b.errand_by_quest(slot, qid)
	if e.is_empty() or String(e["state"]) != "posted":
		return {"ok": false, "error": "no such notice", "quest_id": qid}
	e["state"] = "taken"
	var ql: PlayerQuestLog = session.get(&"quest_log")
	ql.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "errand", "settlement_id": String(e["sid"]).to_int(), "settlement_name": e["v"]["village"], "player_linked": true,
		"surfaces": {"title": HamletBook.errand_text(e, "title"), "objective": HamletBook.errand_objective(e), "journal_full": HamletBook.errand_text(e, "offer")}, "clock": {"days_remaining": 14}}, tick)
	ql.pin_quest(slot, qid)
	return {"ok": true, "quest_id": qid, "source": NAME}


func _errand_done(lv: Node, slot: int, key: String, id: String, resp: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _errand_done_q106(lv, slot, key, id, resp)
	ValleyLife.QE("valley_hamlets._errand_done", _qt)
	return _qr


func _errand_done_q106(lv: Node, slot: int, key: String, id: String, resp: Dictionary) -> Dictionary:
	var s := _session(lv)
	var e := book(lv).errand_by_quest(slot, HamletBook.QUEST + id)
	if e.is_empty() or String(e["state"]) != "taken" or String(e["key"]) != key:
		return {}
	e["state"] = "done"
	ValleyManor.of(s).purse_move(slot, int(e["pay"]))
	var paid := HamletBook.word("errand_paid", {"title": HamletBook.errand_text(e, "title"), "pay": VoiceWords.money(int(e["pay"]))})
	s.quest_log.complete_quest(slot, HamletBook.QUEST + id, _tick(s), paid, [], true, slot)
	ValleyFirstHour.tell(lv, paid, "story")
	log.append({"day": today(lv), "hid": e["hid"], "what": "errand", "kind": e["kind"]})
	var out := resp.duplicate(true)
	out["lines"] = [{"who": int(resp.get("npc", 0)), "text": HamletBook.errand_text(e, "say"), "kind": "deed"}]
	out["menu"] = (resp.get("menu", []) as Array).filter(func(m: Dictionary) -> bool: return String(m.get("id", "")) != ERRAND + id)
	return out


## The last word of the guided road: a village, the way there, and why anybody would go. "" where the country is closed.
static func way_out(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = way_out_q106(lv)
	ValleyLife.QE("valley_hamlets.way_out", _qt)
	return _qr


static func way_out_q106(lv: Node) -> String:
	return _words_of_nearest(lv, "out_there")


static func _words_of_nearest(lv: Node, key: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _words_of_nearest_q106(lv, key)
	ValleyLife.QE("valley_hamlets._words_of_nearest", _qt)
	return _qr


static func _words_of_nearest_q106(lv: Node, key: String) -> String:
	if SettlementTalk.crowd_of(lv) == null or book(lv) == null:
		return ""
	for t: SettlementCrowd.Town in _by_nearness(lv, HOME):
		var m := HamletBook.matter_of_trade(String(t.rec["trade"]))
		if not m.is_empty() and String(book(lv).run_of(_slot(lv), String(t.rec["hamlet_id"])).get("state", "posted")) == "posted":
			return HamletBook.word(key, {"village": t.rec["name"], "dir": _dir(lv, HOME, t.rec["pos"]), "breath": m["breath"]})
	return ""


## Where the free goal line leads (ValleyStories._wayfind: the compass): into the village it names; once he is in it, the
## one the line names, who speaks to him at once. INF when it is none of these lines.
static func free_point(lv: Node, goal: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = free_point_q106(lv, goal)
	ValleyLife.QE("valley_hamlets.free_point", _qt)
	return _qr


static func free_point_q106(lv: Node, goal: String) -> Vector3:
	var words := free_goal(lv)
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns if words != "" else []:
		var nm := String(t.rec["name"])
		if not words.contains(nm) or not goal.contains(nm):
			continue
		if String(t.rec["hamlet_id"]) != of(lv)._in:
			return _ground(lv, t.rec["pos"])          # its middle: the edge lies outside of what counts as being there
		var run := book(lv).run_of(_slot(lv), of(lv)._in)
		return person_pos(lv, run, HamletBook.first_of(run)) if HamletBook.open(run) else Vector3.INF
	return Vector3.INF


const HOME_M := 170.0
const CALLED_REACH := 1.5      # so far out, in lengths of its own way from home, a village that called is still where he is bound


## The village that has called him and that he has not been to, or the one whose matter he has taken up; the nearest to home first. null: none.
static func _called(lv: Node) -> SettlementCrowd.Town:
	var _qt := ValleyLife.QB()
	var _qr: SettlementCrowd.Town = _called_q106(lv)
	ValleyLife.QE("valley_hamlets._called", _qt)
	return _qr


static func _called_q106(lv: Node) -> SettlementCrowd.Town:
	for t: SettlementCrowd.Town in _by_nearness(lv, HOME):
		if not HamletBook.matter_of_trade(String(t.rec["trade"])).is_empty() and String(book(lv).run_of(_slot(lv), String(t.rec["hamlet_id"])).get("state", "posted")) in ["posted", "asked"]:
			return t
	return null


## The goal line of one who has nothing in hand, by where he stands: a village and what is on everybody's mind there; the road and
## where it goes; at home the village he has not been to, and why he would go. "" when nothing is known (the line's old words).
static func free_goal(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = free_goal_q106(lv)
	ValleyLife.QE("valley_hamlets.free_goal", _qt)
	return _qr


static func free_goal_q106(lv: Node) -> String:
	var hero := _hero(lv)
	var vh := of(lv)
	if hero == null or vh == null or book(lv) == null or SettlementTalk.crowd_of(lv) == null or guided(lv):
		return ""
	var at := _flat(hero.global_position)
	if vh._in != "":
		var run := book(lv).run_of(_slot(lv), vh._in)
		for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns:
			if String(t.rec["hamlet_id"]) == vh._in:
				return HamletBook.fill(run, String(HamletBook.def(run)["arrive"])) if HamletBook.open(run) else ""      # over: its houses that have work (free_goal.gd)
	if at.distance_to(HOME) < HOME_M:
		return _words_of_nearest(lv, "free_home")
	var called := _called(lv)
	if called != null and at.distance_to(HOME) < (called.rec["pos"] as Vector2).distance_to(HOME) * CALLED_REACH:      # who has set out for one is not turned to another on the way
		return HamletBook.word("free_called", {"village": called.rec["name"], "dir": _dir(lv, at, called.rec["pos"]), "breath": HamletBook.matter_of_trade(String(called.rec["trade"]))["breath"]})
	var near := _by_nearness(lv, at)
	if near.is_empty() or (near[0].rec["pos"] as Vector2).distance_to(at) > at.distance_to(HOME) * 3.0:
		return ""
	return HamletBook.word("free_road", {"village": near[0].rec["name"], "dir": _dir(lv, at, near[0].rec["pos"])})


# ------------------------------------------------------------------ what he overhears

## Two of the village speak of it, once a day, while he is near enough to hear it. The crisis of a town goes first (PlaceTroubles).
func _overheard(lv: Node, body: Node3D) -> void:
	var _qt := ValleyLife.QB()
	_overheard_q106(lv, body)
	ValleyLife.QE("valley_hamlets._overheard", _qt)


func _overheard_q106(lv: Node, body: Node3D) -> void:
	var ai: Variant = lv.get(&"ai_director")
	var gate: AmbientBarkGate = (ai as Object).get(&"gate") as AmbientBarkGate if ai is Object and is_instance_valid(ai) else null
	var b := book(lv)
	if _in == "" or gate == null or b == null:
		_reply = {}
		return
	var slot := _slot(lv)
	var day := today(lv)
	var pos := body.global_position
	var run := b.run_of(slot, _in)
	if run.is_empty():
		return
	var near: Array = SettlementTalk.crowd_of(lv).drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool:
		return a.age != "child" and a.pos.distance_to(pos) < CALL_M)
	# The two neighbours first, then whoever is nearest.
	var two: Array = (run["talkers"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	near.sort_custom(func(x: SettlementCrowd.Agent, y: SettlementCrowd.Agent) -> bool:
		return x.pos.distance_to(pos) + (0.0 if x.key in two else 100.0) < y.pos.distance_to(pos) + (0.0 if y.key in two else 100.0))
	if not _reply.is_empty():
		if _now > float(_reply["until"]):
			_reply = {}
			return
		for a: SettlementCrowd.Agent in near:
			if a.key != String(_reply["not"]) and _say(gate, a, String(_reply["text"]), body, true):
				log.append({"day": day, "hid": _in, "what": "overheard", "text": _reply["text"], "who": a.key})
				_reply = {}
				return
		return
	quiet_why = "nobody" if near.size() < 2 else ("said" if int(_bark_day.get(_in, -1)) == day else ("crisis" if _trouble_first(lv, slot, run) else ""))
	if quiet_why != "":
		return
	var pairs: Array = []
	if HamletBook.open(run):
		pairs = HamletBook.def(run)["overheard"]
	elif day > int(run["end_day"]):
		pairs = [HamletBook.end_of(run)["bark"]]
	if pairs.is_empty():
		return
	var pair: Array = pairs[int(run["heard"]) % pairs.size()]
	for a: SettlementCrowd.Agent in near:
		if not near.any(func(o: SettlementCrowd.Agent) -> bool: return o != a and o.pos.distance_to(a.pos) < PAIR_M):
			continue
		if _say(gate, a, HamletBook.fill(run, String(pair[0])), body, false):
			run["heard"] = int(run["heard"]) + 1
			_bark_day[_in] = day
			_reply = {"text": HamletBook.fill(run, String(pair[1])), "not": a.key, "until": _now + REPLY_S}
			log.append({"day": day, "hid": _in, "what": "overheard", "text": HamletBook.fill(run, String(pair[0])), "who": a.key})
			return
	quiet_why = "gate" if gate.has_room() else "strip"


static func _say(gate: AmbientBarkGate, a: SettlementCrowd.Agent, line: String, body: Node3D, exchange: bool) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _say_q106(gate, a, line, body, exchange)
	ValleyLife.QE("valley_hamlets._say", _qt)
	return _qr


static func _say_q106(gate: AmbientBarkGate, a: SettlementCrowd.Agent, line: String, body: Node3D, exchange: bool) -> bool:
	var nm := a.name if a.name.length() + line.length() + 2 <= gate.max_chars else a.name.get_slice(" ", 0)
	return gate.say(nm, line, {"speaker_pos": a.pos, "listener_pos": body.global_position, "exchange": exchange, "priority": AmbientBarkGate.PRIORITY_BARK,
		"head_node": a.rig, "head_height": a.rig.height if a.rig != null else 1.7})


static func _trouble_first(lv: Node, slot: int, run: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _trouble_first_q106(lv, slot, run)
	ValleyLife.QE("valley_hamlets._trouble_first", _qt)
	return _qr


static func _trouble_first_q106(lv: Node, slot: int, run: Dictionary) -> bool:
	var rec: Dictionary = EnteringLog.of(_session(lv)).towns(slot).get(String(run["sid"]), {})
	var pt := PlaceTroubles._of(lv)
	return pt != null and pt._tries > 0 and not rec.is_empty() and bool(rec["open"]) and not bool(rec["heard"])


# ------------------------------------------------------------------ in the talk (SettlementTalk)

## The runs a resident of the hamlet `rec_id` can speak of, their own village's first.
static func _runs_here(b: HamletBook, slot: int, rec_id: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _runs_here_q106(b, slot, rec_id)
	ValleyLife.QE("valley_hamlets._runs_here", _qt)
	return _qr


static func _runs_here_q106(b: HamletBook, slot: int, rec_id: String) -> Array:
	var rs := b.runs(slot).values()
	return rs.filter(func(r: Dictionary) -> bool: return String(r["id"]) == rec_id) + rs.filter(func(r: Dictionary) -> bool: return String(r["other"]) == rec_id)


## The rows and the words of the matters in the talk with the resident `key` of the hamlet `rec_id`.
static func decorate(lv: Node, slot: int, rec_id: String, key: String, resp: Dictionary, opening: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = decorate_q106(lv, slot, rec_id, key, resp, opening)
	ValleyLife.QE("valley_hamlets.decorate", _qt)
	return _qr


static func decorate_q106(lv: Node, slot: int, rec_id: String, key: String, resp: Dictionary, opening: bool) -> Dictionary:
	var vh := of(lv)
	var b := book(lv) if vh != null else null
	if b == null or rec_id == "" or bool(resp.get("closed", false)):
		return resp
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	var narrow: bool = not menu.any(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "topic:smalltalk")
	var lines: Array = resp.get("lines", [])
	var rows: Array = []
	var day := today(lv)
	for run: Dictionary in _runs_here(b, slot, rec_id):
		var role := HamletBook.role_of(run, key)
		if HamletBook.open(run):
			# Whoever it concerns begins of themselves, the first time he stands before them (two fresh readers: "make arrival deliver").
			if opening and not narrow and role != "" and not HamletBook.has(run, "met_" + role) and not _trouble_first(lv, slot, run) \
					and (int(run["people"][role]["far"]) == 0 or String(run["state"]) == "asked"):
				lines.append({"who": int(resp.get("npc", 0)), "text": HamletBook.ask(run, role), "kind": "deed"})
				vh.log.append({"day": day, "hid": run["hid"], "what": "asked", "role": role})
				vh._journal(lv, run)
			if role != "" and (int(run["people"][role]["far"]) == 0 or not (run["marks"] as Array).is_empty()):
				rows.append_array(_way_rows(run, role))
			if (role != "" and (int(run["people"][role]["far"]) == 0 or String(run["state"]) == "asked")) or (role == "" and String(run["id"]) == rec_id):
				rows.append({"id": ASK + String(run["hid"]), "label": HamletBook.word("ask", HamletBook.args(run))})
		elif opening and HamletBook.over(run):
			vh._speaks_of_it(lv, run, rec_id, role, day, lines, int(resp.get("npc", 0)))
	for e: Dictionary in b.errands(slot):
		if String(e["state"]) == "taken" and String(e["key"]) == key:
			rows.append({"id": ERRAND + String(e["id"]), "label": HamletBook.errand_text(e, "label")})
	resp["lines"] = lines
	if rows.is_empty() or narrow:                         # a narrower talk (who they know, an arrest) has no room for a row of ours
		return resp
	resp["menu"] = rows + menu.filter(func(m: Dictionary) -> bool: return not String(m.get("id", "")).begins_with("hamlet:"))
	return resp


static func _way_rows(run: Dictionary, role: String) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _way_rows_q106(run, role)
	ValleyLife.QE("valley_hamlets._way_rows", _qt)
	return _qr


static func _way_rows_q106(run: Dictionary, role: String) -> Array:
	return HamletBook.ways(run, role).map(func(w: Dictionary) -> Dictionary: return {"id": "%s%s:%s" % [DO, run["hid"], w["id"]], "label": w["label"]})


## A week after: the one who has a word for him says it. Else the first of the village he speaks with that day says what it is like now.
func _speaks_of_it(lv: Node, run: Dictionary, rec_id: String, role: String, day: int, lines: Array, npc: int) -> void:
	var _qt := ValleyLife.QB()
	_speaks_of_it_q106(lv, run, rec_id, role, day, lines, npc)
	ValleyLife.QE("valley_hamlets._speaks_of_it", _qt)


func _speaks_of_it_q106(lv: Node, run: Dictionary, rec_id: String, role: String, day: int, lines: Array, npc: int) -> void:
	var w := HamletBook.after(run, day)
	if role != "" and String(w.get("role", "")) == role:
		lines.append({"who": npc, "text": w["say"], "kind": "deed"})
		if int(w["give"]) > 0:
			ValleyManor.of(_session(lv)).purse_move(_slot(lv), int(w["give"]))
		run["state"] = "said"
		log.append({"day": day, "hid": run["hid"], "what": "after", "role": role, "text": w["say"], "give": w["give"]})
		return
	var k := "folk_day" if String(run["id"]) == rec_id else "other_day"
	var text := HamletBook.folk(run, rec_id)
	if day <= int(run["end_day"]) or int(run[k]) == day or text == "":
		return
	run[k] = day
	lines.append({"who": npc, "text": text, "kind": "place"})
	log.append({"day": day, "hid": run["hid"], "what": "folk", "text": text, "at": rec_id})


## One of the rows above chosen: the talk's next response, {} when it is not ours.
static func answer(lv: Node, slot: int, rec_id: String, key: String, choice: String, resp: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = answer_q106(lv, slot, rec_id, key, choice, resp)
	ValleyLife.QE("valley_hamlets.answer", _qt)
	return _qr


static func answer_q106(lv: Node, slot: int, rec_id: String, key: String, choice: String, resp: Dictionary) -> Dictionary:
	var vh := of(lv)
	if vh != null and choice.begins_with(ERRAND):
		return vh._errand_done(lv, slot, key, choice.trim_prefix(ERRAND), resp)
	if vh == null or not (choice.begins_with(ASK) or choice.begins_with(DO)):
		return {}
	var run := book(lv).run_of(slot, choice.trim_prefix(ASK).trim_prefix(DO).get_slice(":", 0))
	if run.is_empty() or not HamletBook.open(run):
		return {}
	var role := HamletBook.role_of(run, key)
	var said := ""
	if choice.begins_with(DO):
		said = vh.act(lv, run, role, choice.get_slice(":", 3))
	elif role != "":
		said = HamletBook.ask(run, role)
		vh.log.append({"day": today(lv), "hid": run["hid"], "what": "asked", "role": role})
	else:
		said = HamletBook.hint(run)
		run["state"] = "asked"
	vh._journal(lv, run)
	var out := resp.duplicate(true)
	out["lines"] = [{"who": int(resp.get("npc", 0)), "text": said, "kind": "deed"}]
	out["menu"] = (_way_rows(run, role) if role != "" else []) + [{"id": "topic:menu", "label": HamletBook.word("back")}] \
		+ (resp.get("menu", []) as Array).filter(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "farewell")
	return out


## The way `id` before `role` (or at the thing outside): paid, done, and the hours it takes gone by. What is said to it.
func act(lv: Node, run: Dictionary, role: String, id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = act_q106(lv, run, role, id)
	ValleyLife.QE("valley_hamlets.act", _qt)
	return _qr


func act_q106(lv: Node, run: Dictionary, role: String, id: String) -> String:
	var s := _session(lv)
	var slot := _slot(lv)
	var open: Array = HamletBook.ways(run, role).filter(func(w: Dictionary) -> bool: return String(w["id"]) == id)
	if open.is_empty():
		last = {"ok": false, "why": "shut", "way": id}
		return ""
	var w: Dictionary = open[0]
	var purse := maxi(0, ValleyManor.of(s).purse_of(slot))
	if int(w["cost"]) > 0 and (purse < int(w["cost"]) or not ValleyManor.of(s).purse_move(slot, -int(w["cost"]))):
		last = {"ok": false, "why": "cost", "way": id}
		return HamletBook.word("no_money", {"sum": VoiceWords.money(int(w["cost"]))})
	var day := today(lv)
	var said := HamletBook.take(run, role, id, day)
	if int(w["pay"]) > 0:
		ValleyManor.of(s).purse_move(slot, int(w["pay"]))
	last = {"ok": true, "way": id, "end": String(run["end"]), "paid": w["cost"], "got": w["pay"]}
	log.append({"day": day, "hid": run["hid"], "what": "way", "way": id, "end": String(run["end"])})
	if int(w["hours"]) > 0:
		ValleyPleas._hours_pass(lv, int(w["hours"]))
	if not HamletBook.open(run):
		_journal(lv, run)
		s.quest_log.complete_quest(slot, HamletBook.QUEST + String(run["hid"]), _tick(s), String(run["sum"]), [], true, slot)
		ValleyFirstHour.tell(lv, HamletBook.word("done", HamletBook.args(run)), "story")
		_body_sig = "?"
	return said


## Whoever has asked has it in the journal, and the goal line leads to the next of them.
func _journal(lv: Node, run: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_journal_q106(lv, run)
	ValleyLife.QE("valley_hamlets._journal", _qt)


func _journal_q106(lv: Node, run: Dictionary) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	if s.quest_log.accepted_entry(slot, HamletBook.QUEST + String(run["hid"])).is_empty():
		_enter_journal(s, slot, run, _tick(s))
	elif HamletBook.open(run):
		s.quest_log.set_objective(slot, HamletBook.QUEST + String(run["hid"]), HamletBook.objective(run))


static func _enter_journal(session: Object, slot: int, run: Dictionary, tick: int) -> void:
	var _qt := ValleyLife.QB()
	_enter_journal_q106(session, slot, run, tick)
	ValleyLife.QE("valley_hamlets._enter_journal", _qt)


static func _enter_journal_q106(session: Object, slot: int, run: Dictionary, tick: int) -> void:
	var qid := HamletBook.QUEST + String(run["hid"])
	var ql: PlayerQuestLog = session.get(&"quest_log")
	ql.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": String(run["sid"]).to_int(),
		"settlement_name": run["v"]["village"], "player_linked": true, "surfaces": {"title": HamletBook.word("journal", HamletBook.args(run)), "objective": HamletBook.objective(run),
		"journal_full": HamletBook.word("seen", HamletBook.args(run))}, "clock": {"days_remaining": int(HamletBook.rule("asked_days"))}}, tick)
	ql.pin_quest(slot, qid)


# ------------------------------------------------------------------ what lies outside (the interact key)

## A few steps from the place, on the village's side, on dry level ground with nothing standing on it.
func trace_spot(lv: Node, run: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = trace_spot_q106(lv, run)
	ValleyLife.QE("valley_hamlets.trace_spot", _qt)
	return _qr


func trace_spot_q106(lv: Node, run: Dictionary) -> Vector3:
	var hid := String(run["hid"])
	if _spots.has(hid):
		return _spots[hid]
	var c := Vector2(float(run["place"]["cm"][0]), float(run["place"]["cm"][1])) / 100.0
	var t := town(lv, String(run["id"]))
	var to: Vector2 = ((t.rec["pos"] as Vector2) - c).normalized() if t != null else Vector2.RIGHT
	var r := HamletBook.rule("trace_off_m")
	var res := ValleyPleas._residents(lv)
	var from := _ground(lv, c)
	var out := _ground(lv, c + to * r)
	for i in 36:
		var turn := deg_to_rad(30.0 * float((i % 12 + 1) / 2) * (1.0 if i % 2 == 0 else -1.0))
		var q := c + to.rotated(turn) * r * (1.0 + 0.5 * float(i / 12))
		if ValleyPleas._clear(lv, res, _ground(lv, q), _ground(lv, q + to * 2.0)):
			out = _ground(lv, q)
			break
	if ValleyPleas._near(lv, from):
		_spots[hid] = out
	return out


const TALK_M := 2.8
const PERSON_FIRST_DEG := 40.0


## The residents his business is with now: of the open matters he has asked about (and the two who speak of one he has ridden into), one with a word for him, and of his errands.
static func wanted(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = wanted_q106(lv)
	ValleyLife.QE("valley_hamlets.wanted", _qt)
	return _qr


static func wanted_q106(lv: Node) -> Array:
	var b := book(lv)
	var out: Array = []
	for run: Dictionary in b.runs(_slot(lv)).values():
		if String(run["state"]) == "asked":
			for p: Dictionary in (run["people"] as Dictionary).values():
				out.append(String(p["key"]))
		if HamletBook.open(run):                              # the one who waits for somebody to ask, and the two he hears talking of it
			out.append(String(run["people"][HamletBook.first_of(run)]["key"]))
			out.append_array((run["talkers"] as Array).map(func(x: Dictionary) -> String: return String(x["key"])))
		var w := HamletBook.after(run, today(lv))
		if not w.is_empty():
			out.append(String(run["people"][String(w["role"])]["key"]))
	for e: Dictionary in b.errands(_slot(lv)):
		if String(e["state"]) == "taken":
			out.append(String(e["key"]))
	return out


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q106(lv, pos, _fwd)
	ValleyLife.QE("valley_hamlets.interact_candidates", _qt)
	return _qr


func interact_candidates_q106(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	var b := book(lv)
	if b == null or bool(lv.get(&"_in_dungeon")):
		return out
	# Whoever a matter needs stands at a door of the village, and that door has a card of its own: they come first.
	for key: String in wanted(lv):
		var a := agent(lv, key)
		if a != null and a.drawn and a.phase != SettlementCrowd.PH_INDOORS and _flat(a.pos).distance_to(_flat(pos)) <= TALK_M:
			out.append({"id": ID + "person:" + key, "key": key, "who": a.name, "pos": a.pos, "reach": TALK_M, "fixed": true, "bias_deg": PERSON_FIRST_DEG})
	for run: Dictionary in b.runs(_slot(lv)).values():
		if not HamletBook.trace_open(run):
			continue
		var c := Vector2(float(run["place"]["cm"][0]), float(run["place"]["cm"][1])) / 100.0
		if c.distance_to(_flat(pos)) > 40.0:
			continue
		var at := trace_spot(lv, run)
		if _flat(at).distance_to(_flat(pos)) <= REACH_M * 2.0:
			out.append({"id": ID + String(run["hid"]), "hid": run["hid"], "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q106(lv, t)
	ValleyLife.QE("valley_hamlets.interact_prompt", _qt)
	return _qr


func interact_prompt_q106(lv: Node, t: Dictionary) -> String:
	if t.has("key"):
		return HamletBook.word("person_prompt", {"who": t["who"]})
	var run := book(lv).run_of(_slot(lv), String(t.get("hid", "")))
	return HamletBook.word("trace_prompt", {"thing": HamletBook.def(run)["trace"]["name"]}) if not run.is_empty() else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q106(lv, t)
	ValleyLife.QE("valley_hamlets.use_interact_target", _qt)
	return _qr


func use_interact_target_q106(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	if t.has("key"):
		return not SettlementTalk.of(lv).talk_to_key(String(t["key"])).is_empty()
	var run := book(lv).run_of(_slot(lv), String(t.get("hid", "")))
	if run.is_empty() or not HamletBook.trace_open(run):
		return false
	_card_hid = String(run["hid"])
	_card_said = ""
	for m: String in HamletBook.def(run)["trace"]["marks"]:
		HamletBook.mark(run, m)
	run["state"] = "asked"
	log.append({"day": today(lv), "hid": run["hid"], "what": HamletBook.TRACE})
	_journal(lv, run)
	_present(lv)
	return true


func card_spec(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q106(lv)
	ValleyLife.QE("valley_hamlets.card_spec", _qt)
	return _qr


func card_spec_q106(lv: Node) -> Dictionary:
	var run := book(lv).run_of(_slot(lv), _card_hid)
	var tr: Dictionary = HamletBook.def(run)["trace"]
	var nm := String(tr["name"])
	var choices: Array = []
	for w: Dictionary in HamletBook.ways(run, HamletBook.TRACE):
		choices.append({"id": w["id"], "text": w["label"], "hint": "", "enabled": true})
	choices.append({"id": "close", "text": HamletBook.word("leave"), "hint": "", "enabled": true})
	return {"title": nm.left(1).to_upper() + nm.substr(1), "subtitle": HamletBook.word("trace_sub", HamletBook.args(run)), "body": _card_said if _card_said != "" else HamletBook.fill(run, String(tr["say"])),
		"facts": [], "choices": choices, "show_hints": true}


func _present(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_present_q106(lv)
	ValleyLife.QE("valley_hamlets._present", _qt)


func _present_q106(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HamletsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card.present(card_spec(lv))
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_card_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q106(id)
	ValleyLife.QE("valley_hamlets._on_card_choice", _qt)


func _on_card_choice_q106(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv == null:
		return
	var run := book(lv).run_of(_slot(lv), _card_hid)
	if id == "close" or run.is_empty():
		_card.dismiss()
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		return
	_card_said = act(lv, run, HamletBook.TRACE, id)
	_journal(lv, run)
	_present(lv)


# ------------------------------------------------------------------ what others ask of it

## The people of the matters are called to their hours in each hamlet (lane N, SettlementCrowd.call_out), whoever has gone for good
## to a house nobody sees them leave. Called again whenever it is another list: another day, an end, a load.
func _call(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_call_q106(lv)
	ValleyLife.QE("valley_hamlets._call", _qt)


func _call_q106(lv: Node) -> void:
	var sc := SettlementTalk.crowd_of(lv)
	var all := book(lv).bidden_errands(_slot(lv), book(lv).bidden(_slot(lv), today(lv)))
	for t: SettlementCrowd.Town in sc.towns:
		var pre := String(t.rec["id"]) + "_p"
		var here := {}
		for k: String in all:
			if k.begins_with(pre):
				here[k] = all[k]
		if t.called != here:
			sc.call_out(int(t.rec.get("settlement_id", 0)), here)


## A traveller on the road tells what came of one of them: one he has not heard from `teller`, twice at most. "" when there is none.
static func road_line(lv: Node, teller: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = road_line_q106(lv, teller)
	ValleyLife.QE("valley_hamlets.road_line", _qt)
	return _qr


static func road_line_q106(lv: Node, teller: String) -> String:
	var b := book(lv)
	if b == null or of(lv) == null:
		return ""
	var day := today(lv)
	for run: Dictionary in b.runs(_slot(lv)).values():
		var told: Array = run["road"]
		if not HamletBook.over(run) or day <= int(run["end_day"]) or day - int(run["end_day"]) > int(HamletBook.rule("road_days")) or told.size() >= 2 or told.has(teller):
			continue
		told.append(teller)
		var text := HamletBook.text_of(run, HamletBook.end_of(run)["road"])
		of(lv).log.append({"day": day, "hid": run["hid"], "what": "road", "text": text})
		return text
	return ""


## Everything that stands before the workhouses now: [{rec, model, pos: Vector3, yaw}], and the things outside.
func things(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = things_q106(lv)
	ValleyLife.QE("valley_hamlets.things", _qt)
	return _qr


func things_q106(lv: Node) -> Array:
	var out: Array = []
	var b := book(lv)
	for run: Dictionary in b.runs(_slot(lv)).values():
		for rec_id: String in [String(run["id"]), String(run["other"])]:
			var t := town(lv, rec_id)
			if t == null:
				continue
			var door := _workhouse(t.rec, run if rec_id == String(run["id"]) else {})
			for p: Array in HamletBook.look(run, rec_id):
				var q: Vector2 = (door["at"] as Vector2) + (door["side"] as Vector2) * float(p[1]) + (door["out"] as Vector2) * float(p[2])
				out.append({"rec": rec_id, "model": String(p[0]), "pos": _ground(lv, q), "yaw": atan2((door["out"] as Vector2).x, (door["out"] as Vector2).y) + deg_to_rad(float(p[3]))})
		if HamletBook.trace_open(run):
			var c := trace_spot(lv, run)
			for p: Array in HamletBook.def(run)["trace"]["prop"]:
				out.append({"rec": HamletBook.TRACE, "model": String(p[0]), "pos": _ground(lv, _flat(c) + Vector2(float(p[1]), float(p[2]))), "yaw": deg_to_rad(float(p[3]))})
	return out


## {at, out, side} of the door the matter stands before: its first person's workhouse, else the first workhouse there, else the inn.
static func _workhouse(rec: Dictionary, run: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _workhouse_q106(rec, run)
	ValleyLife.QE("valley_hamlets._workhouse", _qt)
	return _qr


static func _workhouse_q106(rec: Dictionary, run: Dictionary) -> Dictionary:
	var bid := ""
	if not run.is_empty():
		var first: Dictionary = (run["people"] as Dictionary).values()[0]
		bid = String(((first["hours"] as Array)[0] as Array)[3])
	var best: Dictionary = {}
	for role: String in ["work", "inn", "home"]:      # theme-lint: ok (roles of the planner)
		for b: Dictionary in rec["buildings"]:
			if best.is_empty() and (String(b["id"]) == bid or (bid == "" and String(b.get("role", "")) == role)):
				best = b
	if best.is_empty():
		return {"at": rec["pos"], "out": Vector2(0, 1), "side": Vector2(1, 0)}
	var out: Vector2 = ((best["door"] as Vector2) - Vector2(best["pos"])).normalized()
	if out == Vector2.ZERO:
		out = Vector2(0, 1)
	return {"at": best["door"], "out": out, "side": Vector2(-out.y, out.x)}


func _sync_bodies(lv: Node, at: Vector2) -> void:
	var _qt := ValleyLife.QB()
	_sync_bodies_q106(lv, at)
	ValleyLife.QE("valley_hamlets._sync_bodies", _qt)


func _sync_bodies_q106(lv: Node, at: Vector2) -> void:
	if not StandIns.shown():
		return
	var near: Array = things(lv).filter(func(t: Dictionary) -> bool: return _flat(t["pos"]).distance_to(at) < DRAW_M)
	var sig := ""
	for t: Dictionary in near:
		sig += "%s:%s|" % [t["model"], (t["pos"] as Vector3).snapped(Vector3.ONE * 0.1)]
	if sig == _body_sig:
		return
	_body_sig = sig
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = StandIns.make(lv, "HamletThings%d" % (Time.get_ticks_msec() % 100000))
	for t: Dictionary in near:
		_bodies.prop(String(t["model"]), StandIns.low_ground(lv.get(&"world"), t["pos"], 0.5), float(t["yaw"]), true)
