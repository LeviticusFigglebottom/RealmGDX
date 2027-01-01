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
var _greet_day: Dictionary = {}       # hamlet id -> the day somebody there last called out to him
var _bark_day: Dictionary = {}        # hamlet id -> the day its people were last overheard
var _card: InteractionCardPresenter = null
var _card_hid := ""
var _card_said := ""
var _card_plain: Dictionary = {}      # a card with nothing to choose on it, as it is shown
var _bodies: StandIns = null
var _body_sig := ""
var company := RoadCompany.new()      # whom he meets on the road between the villages
var _spots: Dictionary = {}           # hamlet id -> where the thing outside lies, once he is near enough to know the ground


static func _session(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _tick(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick"))


static func today(lv: Node) -> int:
	return _tick(_session(lv)) / 1440


static func book(lv: Node) -> HamletBook:
	var s := _session(lv)
	return HamletBook.of(s) if s != null else null


static func of(lv: Node) -> ValleyHamlets:
	var vl := ValleyLife.of(lv) if lv != null else null
	return vl.provider(NAME) as ValleyHamlets if vl != null else null


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func _hero(lv: Node) -> Node3D:
	var a: Variant = lv.get(&"player_actor")
	return a as Node3D if a is Node3D and is_instance_valid(a) and (a as Node3D).is_inside_tree() else null


## The crowd's town of a settlement record's id.
static func town(lv: Node, rec_id: String) -> SettlementCrowd.Town:
	var sc := SettlementTalk.crowd_of(lv)
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if String(t.rec["id"]) == rec_id:
			return t
	return null


# ------------------------------------------------------------------ the days

func on_loaded(_lv: Node) -> void:
	_in = ""
	_reply = {}
	_bark_day.clear()
	_greet_day.clear()
	_spots.clear()
	_body_sig = "?"
	_card_hid = ""


func on_valley_tick(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_now += dt
	if _session(lv) != null and _hero(lv) != null and SettlementTalk.crowd_of(lv) != null and not bool(lv.get(&"_in_dungeon")):
		company.tick(lv, self, _flat(_hero(lv).global_position), dt)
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
	company.look(lv, self, at)
	_post(lv)
	sync(lv)
	_call(lv)
	_overheard(lv, body)
	_sync_bodies(lv, at)


## The hamlet he stands in: in from its rim and a little more, out again only well past it.
func _hamlet_at(lv: Node, at: Vector2) -> String:
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns:
		var hid := String(t.rec["hamlet_id"])
		if at.distance_to(t.rec["pos"]) <= float(t.rec["radius"]) + HamletBook.rule("out_m" if hid == _in else "in_m"):
			return hid
	return ""


## He rides into `hid`: its matter begins, the first time.
func enter(lv: Node, hid: String) -> Dictionary:
	var b := book(lv)
	var have := b.run_of(_slot(lv), hid)
	if String(have.get("state", "")) == "posted":          # he comes of himself, or took the notice for hearsay
		have["state"] = "seen"
		have["day"] = today(lv)
		log.append({"day": have["day"], "hid": hid, "what": "seen", "matter": have["matter"]})
	if not have.is_empty():
		_shut_out(lv, have)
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
	var s := _session(lv)
	var b := book(lv)
	var slot := _slot(lv)
	var day := today(lv)
	for hid: String in b.runs(slot):
		var run: Dictionary = b.runs(slot)[hid]
		if HamletBook.due_left(run, day) and _in == "":
			var asked := String(run["state"]) == "asked"
			HamletBook.close(run, HamletBook.LEFT, day)
			run["end_tick"] = _tick(s)
			log.append({"day": day, "hid": hid, "what": "ended", "end": HamletBook.LEFT})
			if asked:
				s.quest_log.mark_moot(slot, HamletBook.QUEST + hid, _tick(s), "left", String(run["sum"]))
		_way_there(lv, s, slot, run, day)
	for e: Dictionary in b.errands(slot):
		if String(e["state"]) == "taken":
			var qid := HamletBook.QUEST + String(e["id"])
			var to: Variant = (quest_at(lv, slot, qid).get("at", {}) as Dictionary).get("pos", Vector3.INF)
			s.quest_log.set_objective(slot, qid, HamletBook.errand_objective(e, way_to(lv, to), WildEncounters.hour_of(lv)))


func _way_there(lv: Node, s: ValleySession, slot: int, run: Dictionary, day: int) -> void:
	var qid := HamletBook.QUEST + String(run["hid"])
	var mk := MapKnowledge.of(s)
	var a := HamletBook.args(run)
	var words := ""
	var at := Vector3.INF
	if String(run["state"]) == "asked":
		var g := HamletBook.goal(run)
		at = goal_pos(lv, run)
		_page(s.quest_log, slot, run)
		s.quest_log.set_objective(slot, qid, HamletBook.objective(run, way_to(lv, at), WildEncounters.hour_of(lv)))
		if String(g["who"]) == HamletBook.HANDS:
			words = HamletBook.word("pin_hands", a.merged({"why": g["why"]}))
		else:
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


const HERE_M := 150.0


## Which way that is from where he stands, for the goal line; "" when he is as good as there, or nobody knows.
static func way_to(lv: Node, at: Vector3) -> String:
	var hero := _hero(lv)
	if hero == null or not at.is_finite() or _flat(hero.global_position).distance_to(_flat(at)) <= HERE_M:
		return ""
	return _dir(lv, _flat(hero.global_position), _flat(at))


## Where the next step is (QuestWhere): the person where they stand, or where they will stand at their hour; the thing outside.
static func goal_pos(lv: Node, run: Dictionary) -> Vector3:
	var g := HamletBook.goal(run)
	if g.is_empty():
		return Vector3.INF
	if String(g["who"]) == HamletBook.TRACE:
		return of(lv).trace_spot(lv, run)
	if String(g["who"]) == HamletBook.HANDS:
		return of(lv).work_spots(lv, run)[0] if not RoadCompany.walks(run) else _ground(lv, RoadCompany.stands_at(run))
	return person_pos(lv, run, String(g["who"]))


static func person_pos(lv: Node, run: Dictionary, role: String) -> Vector3:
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
	var sc := SettlementTalk.crowd_of(lv)
	return sc.agent(key) if sc != null else null


static func _ground(lv: Node, p: Vector2) -> Vector3:
	return Vector3(p.x, float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.y)), p.y)


## QuestWhere: {"at": {pos, person, tall}} of the journal entry `qid`, {} when it is none of these.
static func quest_at(lv: Node, slot: int, qid: String) -> Dictionary:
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
	var a: SettlementCrowd.Agent = null if String(g["who"]) in [HamletBook.TRACE, HamletBook.HANDS] else agent(lv, String(run["people"][String(g["who"])]["key"]))
	var there := a != null and a.phase != SettlementCrowd.PH_INDOORS
	return {"at": {"pos": goal_pos(lv, run), "person": there, "tall": 1.7 if there else 0.0}}


# ------------------------------------------------------------------ what hangs on the board at home, and the way out

## Once a day, when nobody guides him any more and he is at home: a notice from one of the villages (HamletBook.post), the nearest first.
func _post(lv: Node) -> void:
	var b := book(lv)
	var slot := _slot(lv)
	if _in != "" or today(lv) <= int(b.posts(slot)["day"]) or guided(lv):
		return
	var near: Array = []
	var dirs := {}
	for t: SettlementCrowd.Town in _calling(lv):
		var ctx := context(lv, String(t.rec["hamlet_id"]))
		if not ctx.is_empty():
			near.append(ctx)
			dirs[String(t.rec["hamlet_id"])] = _dir(lv, HOME, t.rec["pos"])
	var got := b.post(slot, near, dirs, today(lv), _session(lv).world_seed)
	if not got.is_empty():
		log.append({"day": today(lv), "hid": got["hid"], "what": "posted", "kind": got["kind"]})


const HOME := Vector2.ZERO


static var planted_still_guided := false      # tests: as it was from 31 December, the open world was an hour without a word of a village


## Still on the guided road, or in the first hour of a journey that has not been asked yet whether it wants one.
static func guided(lv: Node) -> bool:
	var o := lv.get_node_or_null("ValleyOrientation") as ValleyOrientation
	var l := o.line() if o != null else null                    # (in a journey's first moment neither is there)
	if l != null and (l.is_finished(_slot(lv)) or (l.status(_slot(lv)) == OrientationLine.ST_WAITING and not planted_still_guided) or l.rests(_slot(lv))):
		return false                                            # he has gone his own way: the villages may call at once
	return (l != null and (l.is_active(_slot(lv)) or l.offer_pending(_slot(lv)))) or ValleyFirstHour.of(lv).played_min() < 60


static func _by_nearness(lv: Node, at: Vector2) -> Array:
	var sc := SettlementTalk.crowd_of(lv)
	var out: Array = sc.towns.duplicate() if sc != null else []
	out.sort_custom(func(a: SettlementCrowd.Town, b: SettlementCrowd.Town) -> bool: return (a.rec["pos"] as Vector2).distance_to(at) < (b.rec["pos"] as Vector2).distance_to(at))
	return out


const CALL_FAR := 1.6      # so many times as far as the nearest a village may lie and still be the first that calls


## The villages in the order in which they call for him: the seed picks the first among those near enough, so that two journeys do
## not begin alike (QA, audit 10); then by nearness to home.
static func _calling(lv: Node) -> Array:
	var out := _by_nearness(lv, HOME)
	var near: Array = out.filter(func(t: SettlementCrowd.Town) -> bool: return (t.rec["pos"] as Vector2).distance_to(HOME) <= (out[0].rec["pos"] as Vector2).distance_to(HOME) * CALL_FAR)
	if near.size() > 1:
		var first: SettlementCrowd.Town = near[RealmRng.draw_int_range(_session(lv).world_seed, 11, RealmRng.STREAM_QST_TWIST, 73, 0, 0, near.size() - 1)]
		out.erase(first)
		out.push_front(first)
	return out


## "north-west": the way from one place to another in a word.
static func _dir(lv: Node, from: Vector2, to: Vector2) -> String:
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	return vp._dir_word(Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y)) if vp != null else ""


## ValleyQuestBoard.notices: the rows that hang there for `slot`.
static func notices(session: Object, slot: int) -> Array:
	var b := HamletBook.of(session)
	return (b.board_rows(slot) if b != null else []).map(func(r: Dictionary) -> Dictionary:
		return r.merged({"source": NAME, "clock": HamletBook.word("posted", {"village": r["settlement_name"]}), "days_remaining": 3, "stage": "simmer", "local": true}))


## ValleyQuestBoard.accept: taken from the board, the journal says whom to see there.
static func accept(session: Object, slot: int, qid: String) -> Dictionary:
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
	ql.set_task(slot, qid, {"who": String(e["v"]["village"]), "why": HamletBook.errand_text(e, "offer"), "scale": PlayerQuestLog.SCALE_ERRAND, "due": tick / 1440 + 14})
	ql.pin_quest(slot, qid)
	return {"ok": true, "quest_id": qid, "source": NAME}


func _errand_done(lv: Node, slot: int, key: String, id: String, resp: Dictionary) -> Dictionary:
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


static func _words_of_nearest(lv: Node, key: String) -> String:
	if SettlementTalk.crowd_of(lv) == null or book(lv) == null:
		return ""
	for t: SettlementCrowd.Town in _calling(lv):
		var m := HamletBook.matter_for(t.rec, int(_session(lv).get(&"world_seed")))
		if not m.is_empty() and String(book(lv).run_of(_slot(lv), String(t.rec["hamlet_id"])).get("state", "posted")) == "posted":
			return HamletBook.word(key, {"village": t.rec["name"], "dir": _dir(lv, HOME, t.rec["pos"]), "breath": m["breath"]})
	return ""


## Where the free goal line leads (ValleyStories._wayfind: the compass): into the village it names; once he is in it, the
## one the line names, who speaks to him at once. INF when it is none of these lines.
static func free_point(lv: Node, goal: String) -> Vector3:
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


## The village he stands in, when its matter is begun and nobody has been asked yet: the goal line says "Go and ask." "" for none.
static func to_ask(lv: Node, slot: int) -> String:
	var vh := of(lv)
	var b := book(lv) if vh != null else null
	return vh._in if b != null and vh._in != "" and String(b.run_of(slot, vh._in).get("state", "")) == "seen" else ""


const HOME_M := 170.0
const CALLED_REACH := 1.5      # so far out, in lengths of its own way from home, a village that called is still where he is bound


## The village that has called him and that he has not been to, or the one whose matter he has taken up; in the order in which they call. null: none.
static func _called(lv: Node) -> SettlementCrowd.Town:
	for t: SettlementCrowd.Town in _calling(lv):
		if not HamletBook.matter_for(t.rec, int(_session(lv).get(&"world_seed"))).is_empty() and String(book(lv).run_of(_slot(lv), String(t.rec["hamlet_id"])).get("state", "posted")) in ["posted", "asked"]:
			return t
	return null


## The goal line of one who has nothing in hand, by where he stands: a village and what is on everybody's mind there; the road and
## where it goes; at home the village he has not been to, and why he would go. "" when nothing is known (the line's old words).
static func free_goal(lv: Node) -> String:
	var hero := _hero(lv)
	var vh := of(lv)
	if hero == null or vh == null or book(lv) == null or SettlementTalk.crowd_of(lv) == null or guided(lv):
		return ""
	var at := _flat(hero.global_position)
	if vh._in != "":
		var run := book(lv).run_of(_slot(lv), vh._in)
		for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns:
			if String(t.rec["hamlet_id"]) == vh._in:
				return HamletBook.word("free_here", {"arrive": HamletBook.fill(run, String(HamletBook.def(run)["arrive"]))}) if HamletBook.open(run) else ""      # over: its houses that have work (free_goal.gd)
	if at.distance_to(HOME) < HOME_M:
		return _words_of_nearest(lv, "free_home")
	var called := _called(lv)
	if called != null and at.distance_to(HOME) < (called.rec["pos"] as Vector2).distance_to(HOME) * CALLED_REACH:      # who has set out for one is not turned to another on the way
		return HamletBook.word("free_called", {"village": called.rec["name"], "dir": _dir(lv, at, called.rec["pos"]), "breath": HamletBook.matter_for(called.rec, int(_session(lv).get(&"world_seed")))["breath"]})
	var near := _by_nearness(lv, at)
	if near.is_empty() or (near[0].rec["pos"] as Vector2).distance_to(at) > at.distance_to(HOME) * 3.0:
		return ""
	return HamletBook.word("free_road", {"village": near[0].rec["name"], "dir": _dir(lv, at, near[0].rec["pos"])})


# ------------------------------------------------------------------ what he overhears

## Two of the village speak of it, once a day, while he is near enough to hear it. The crisis of a town goes first (PlaceTroubles).
func _overheard(lv: Node, body: Node3D) -> void:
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
	# Over, they know him: somebody calls out to him before they go back to talking of it (the lead: a payoff that stays).
	if HamletBook.over(run) and int(_greet_day.get(_in, -1)) != day:
		for a: SettlementCrowd.Agent in near:
			if _say(gate, a, HamletBook.fill(run, String(HamletBook.end_of(run)["greet"])), body, false):
				_greet_day[_in] = day
				log.append({"day": day, "hid": _in, "what": "greeted", "text": HamletBook.end_of(run)["greet"], "who": a.key})
				return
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
	var nm := a.name if a.name.length() + line.length() + 2 <= gate.max_chars else a.name.get_slice(" ", 0)
	return gate.say(nm, line, {"speaker_pos": a.pos, "listener_pos": body.global_position, "exchange": exchange, "priority": AmbientBarkGate.PRIORITY_BARK,
		"head_node": a.rig, "head_height": a.rig.height if a.rig != null else 1.7})


static func _trouble_first(lv: Node, slot: int, run: Dictionary) -> bool:
	var rec: Dictionary = EnteringLog.of(_session(lv)).towns(slot).get(String(run["sid"]), {})
	var pt := PlaceTroubles._of(lv)
	return pt != null and pt._tries > 0 and not rec.is_empty() and bool(rec["open"]) and not bool(rec["heard"])


# ------------------------------------------------------------------ in the talk (SettlementTalk)

## The runs a resident of the hamlet `rec_id` can speak of, their own village's first.
static func _runs_here(b: HamletBook, slot: int, rec_id: String) -> Array:
	var rs := b.runs(slot).values()
	return rs.filter(func(r: Dictionary) -> bool: return String(r["id"]) == rec_id) + rs.filter(func(r: Dictionary) -> bool: return String(r["other"]) == rec_id)


## The rows and the words of the matters in the talk with the resident `key` of the hamlet `rec_id`.
static func decorate(lv: Node, slot: int, rec_id: String, key: String, resp: Dictionary, opening: bool) -> Dictionary:
	var vh := of(lv)
	var b := book(lv) if vh != null else null
	if b == null or rec_id == "" or bool(resp.get("closed", false)):
		return resp
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	var narrow: bool = not menu.any(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "topic:smalltalk")
	var lines: Array = resp.get("lines", [])
	var rows: Array = []                                  # what he came for, then what this one knows of
	var asks: Array = []
	var day := today(lv)
	for run: Dictionary in _runs_here(b, slot, rec_id):
		if RoadCompany.is_road(run) and HamletBook.open(run) and not HamletBook.has(run, "found"):      # nobody has told him of it yet
			continue
		var role := HamletBook.role_of(run, key)
		if HamletBook.open(run):
			# Whoever it concerns begins of themselves, the first time he stands before them (two fresh readers: "make arrival deliver").
			if opening and not narrow and role != "" and not HamletBook.has(run, "met_" + role) and not _trouble_first(lv, slot, run) \
					and (int(run["people"][role]["far"]) == 0 or String(run["state"]) == "asked"):
				lines = [{"who": int(resp.get("npc", 0)), "text": HamletBook.ask(run, role), "kind": "deed"}]      # alone: no greeting before it
				resp["grave"] = true                       # and nothing of the day after it (QA AUDIT_11, 1; SettlementTalk keeps to it)
				run["spoke_day"] = day
				vh.log.append({"day": day, "hid": run["hid"], "what": "asked", "role": role})
				vh._journal(lv, run)
			if role != "" and (int(run["people"][role]["far"]) == 0 or not (run["marks"] as Array).is_empty()):
				rows.append_array(_way_rows(run, role))
			if (role != "" and HamletBook.has_news(run, role) and (int(run["people"][role]["far"]) == 0 or String(run["state"]) == "asked")) or (role == "" and String(run["id"]) == rec_id and HamletBook.heard_of(run)):
				(asks if role == "" else rows).append({"id": ASK + String(run["hid"]), "label": HamletBook.word("ask", HamletBook.args(run))}.merged({"anew": true} if role != "" else {}))      # anew: there is something he has not heard from this one (TalkMenu)
		elif HamletBook.over(run) and HamletBook.ever(run, role, day) != "" and String(HamletBook.after(run, day).get("role", "")) != role:
			# one who never comes round: that, and nothing else; whose door is shut to him has no more to say than that
			if opening:
				lines = [{"who": int(resp.get("npc", 0)), "text": HamletBook.ever(run, role, day), "kind": "deed"}]
				resp["grave"] = true
				vh.log.append({"day": day, "hid": run["hid"], "what": "ever", "role": role, "text": lines[0]["text"]})
			if not HamletBook.shut(run).is_empty():
				resp["lines"] = lines
				resp["menu"] = menu.filter(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "farewell")
				return resp
		elif opening and HamletBook.over(run):
			if vh._speaks_of_it(lv, run, rec_id, key, day, lines, int(resp.get("npc", 0))):
				resp["grave"] = true
	var kept: Dictionary = (b.posts(slot).get("minds", {}) as Dictionary).get(rec_id, {})
	if opening and not kept.is_empty() and int(kept["said"]) != day and day - int(kept["day"]) <= int(HamletBook.rule("minds_days")):
		kept["said"] = day
		lines.append({"who": int(resp.get("npc", 0)), "text": kept["text"], "kind": "hamlet"})
		vh.log.append({"day": day, "hid": "", "what": "mind", "text": kept["text"], "at": rec_id})
	for e: Dictionary in b.errands(slot):
		if String(e["state"]) == "taken" and String(e["key"]) == key:
			rows.append({"id": ERRAND + String(e["id"]), "label": HamletBook.errand_text(e, "label")})
	rows.append_array(asks)
	resp["lines"] = lines
	if rows.is_empty() or narrow:                         # a narrower talk (who they know, an arrest) has no room for a row of ours
		return resp
	resp["menu"] = rows + menu.filter(func(m: Dictionary) -> bool: return not String(m.get("id", "")).begins_with("hamlet:"))
	return resp


static func _way_rows(run: Dictionary, role: String) -> Array:
	return HamletBook.ways(run, role).map(func(w: Dictionary) -> Dictionary: return {"id": "%s%s:%s" % [DO, run["hid"], w["id"]], "label": w["label"]})


## Tests only: the villages thank him with coin alone, as they did.
static var planted_coin_only := false


## The thing a village thanks him with (lane W's TownSavedFor), and its name; "" where it cannot be given (he has that bed already, or no
## house there keeps one, or his pack cannot take it): then it is the coin, with the words for the coin.
static func _thanks(lv: Node, g: Dictionary) -> String:
	if g.is_empty() or planted_coin_only:
		return ""
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	if tl == null or ((SavedFor.thing(String(g["id"])).get("gives", {}) as Dictionary).has("bed") and TownSavedFor.house_of(tl, lv, "s%d" % int(g["sid"]), String(g["id"])).is_empty()):
		return ""
	var r := TownSavedFor.give(lv, String(g["id"]), int(g["sid"]), String(g["by"]))
	if not bool(r.get("ok", false)):
		return ""
	var hud: Object = lv.get(&"hud")
	if hud != null and is_instance_valid(hud):
		hud.call(&"show_toast", HamletBook.word("got", {"name": r["name"]}))
	return String(r["name"])


## A week after: the one who has a word for him says it. Else the first of the village he speaks with that day says what it is like now.
func _speaks_of_it(lv: Node, run: Dictionary, rec_id: String, key: String, day: int, lines: Array, npc: int) -> bool:
	var role := HamletBook.role_of(run, key)
	var w := HamletBook.after(run, day)
	if role != "" and String(w.get("role", "")) == role:
		var got := _thanks(lv, w["gift"])
		if got != "":
			w["say"] = w["gift"]["say"]
			w["give"] = 0
			run["got"] = got
		lines.assign([{"who": npc, "text": w["say"], "kind": "deed"}])
		if int(w["give"]) > 0:
			ValleyManor.of(_session(lv)).purse_move(_slot(lv), int(w["give"]))
		run["state"] = "said"
		log.append({"day": day, "hid": run["hid"], "what": "after", "role": role, "text": w["say"], "give": w["give"], "got": got})
		return true
	var k := "folk_day" if String(run["id"]) == rec_id else "other_day"
	var text := HamletBook.says_of_it(run, rec_id, _tick(_session(lv)))
	if int(run[k]) == day or text == "" or HamletBook.names_them(run, key, text):
		return false
	run[k] = day
	# What has become of the village, said once a day by the first he speaks with: no small talk of the place (TalkMenu), and to his face if he did it.
	lines.append({"who": npc, "text": text, "kind": "hamlet"}.merged({"his": true, "deed": "village:" + String(run["hid"])} if String(run["end"]) != HamletBook.LEFT else {}))
	log.append({"day": day, "hid": run["hid"], "what": "folk", "text": text, "at": rec_id})
	return true


## Whether the resident `key` has told him something grave today (a matter's own words): then nothing of the day is hung on what they say.
static func grave_for(lv: Node, key: String) -> bool:
	var b := book(lv)
	for run: Dictionary in (b.runs(_slot(lv)).values() if b != null else []):
		if HamletBook.role_of(run, key) != "" and (int(run.get("spoke_day", -1)) == today(lv) and HamletBook.has(run, "met_" + HamletBook.role_of(run, key)) or int(run["end_day"]) == today(lv)):
			return true
	return false


## One of the rows above chosen: the talk's next response, {} when it is not ours.
static func answer(lv: Node, slot: int, rec_id: String, key: String, choice: String, resp: Dictionary) -> Dictionary:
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
		run["spoke_day"] = today(lv)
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
	var s := _session(lv)
	var slot := _slot(lv)
	var open: Array = HamletBook.ways(run, role).filter(func(w: Dictionary) -> bool: return String(w["id"]) == id)
	if open.is_empty():
		last = {"ok": false, "why": "shut", "way": id}
		return ""
	var w: Dictionary = open[0]
	if bool(w[HamletBook.HANDS]):                       # no word does it: he sets to
		last = {"ok": true, "way": id, "end": "", "paid": 0, "got": 0}
		log.append({"day": today(lv), "hid": run["hid"], "what": "set_to", "way": id})
		_body_sig = "?"
		return HamletBook.set_to(run, role, id)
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
	_done(lv, run, int(w["hours"]))
	return said


## After a way is done: the hours it takes gone by, and where it was an end, the journal, the word of it, and what they think of him.
func _done(lv: Node, run: Dictionary, hours: int) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	if hours > 0:
		ValleyPleas._hours_pass(lv, hours)
	if not HamletBook.open(run):
		run["end_tick"] = _tick(s)
		_regard(lv, run)
		_journal(lv, run)
		s.quest_log.complete_quest(slot, HamletBook.QUEST + String(run["hid"]), _tick(s), String(run["sum"]), [], true, slot)
		ValleyFirstHour.tell(lv, HamletBook.word("done", HamletBook.args(run)), "story")
		_body_sig = "?"


## Every house of the village thinks better or worse of him for the end (TownLifeLog: "They think of you").
func _regard(lv: Node, run: Dictionary) -> void:
	think(lv, "s" + String(run["sid"]), int(HamletBook.end_of(run).get("regard", 0)))
	_shut_out(lv, run)


## The house of one he has made an enemy of serves him no more, whatever time and money mend elsewhere (TownLife.banned).
func _shut_out(lv: Node, run: Dictionary) -> void:
	var p := HamletBook.shut(run)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	if p.is_empty() or tl == null:
		return
	var sid := "s" + String(run["other_sid" if int(p["far"]) == 1 else "sid"])
	for e: Dictionary in tl.towns(lv):
		for b: Dictionary in (e["businesses"] as Array if String((e["town"] as Dictionary).get("sid", "")) == sid else []):
			if String(b.get("keeper", "")) == String(p["name"]):
				var st := tl.state_of(lv, b)
				tl._friend(st, -200)
				TownLifeLog.of(_session(lv)).set_biz(_slot(lv), String(b["bid"]), st)


static func think(lv: Node, sid: String, n: int) -> void:
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	if tl == null or n == 0:
		return
	var book_of := TownLifeLog.of(_session(lv))
	book_of.add_fame(_slot(lv), sid, n / 2)
	for e: Dictionary in tl.towns(lv):
		for b: Dictionary in (e["businesses"] as Array if String((e["town"] as Dictionary).get("sid", "")) == sid else []):
			var st := tl.state_of(lv, b)
			tl._friend(st, n)
			book_of.set_biz(_slot(lv), String(b["bid"]), st)


## Something he did there for others (a great line's people, ValleyStories effect "village"): its houses think so of him, and the first
## he speaks with on a day has `text` for him, some days long. `at`: {rec, ...} of ValleyStories.out_village.
static func mind(lv: Node, at: Dictionary, n: int, text: String) -> bool:
	var t := town(lv, String(at.get("rec", "")))
	if t == null or book(lv) == null:
		return false
	think(lv, "s" + str(int(t.rec.get("settlement_id", 0))), n)
	if text != "":
		(book(lv).posts(_slot(lv)).get_or_add("minds", {}) as Dictionary)[String(t.rec["id"])] = {"text": text, "day": today(lv), "said": -1}
	return true


## Whoever has asked has it in the journal, and the goal line leads to the next of them.
func _journal(lv: Node, run: Dictionary) -> void:
	var s := _session(lv)
	var slot := _slot(lv)
	if s.quest_log.accepted_entry(slot, HamletBook.QUEST + String(run["hid"])).is_empty():
		_enter_journal(s, slot, run, _tick(s))
	elif HamletBook.open(run):
		s.quest_log.set_objective(slot, HamletBook.QUEST + String(run["hid"]), HamletBook.objective(run))
		_page(s.quest_log, slot, run)


## The journal's page of a matter: who spoke of it, and what he knows by now.
static func _page(ql: PlayerQuestLog, slot: int, run: Dictionary) -> void:
	var e := ql.accepted_entry(slot, HamletBook.QUEST + String(run["hid"]))
	if not e.is_empty():
		e["giver_name"] = HamletBook.asker(run)
		e["notes"] = HamletBook.learnt(run)
		ql.set_task(slot, String(e["quest_id"]), {"who": HamletBook.asker(run), "why": HamletBook.learnt(run).back()})      # why now: the last thing he has learnt


static func _enter_journal(session: Object, slot: int, run: Dictionary, tick: int) -> void:
	var qid := HamletBook.QUEST + String(run["hid"])
	var ql: PlayerQuestLog = session.get(&"quest_log")
	ql.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": String(run["sid"]).to_int(),
		"settlement_name": run["v"]["village"], "player_linked": true, "surfaces": {"title": HamletBook.word("journal", HamletBook.args(run)), "objective": HamletBook.objective(run),
		"journal_full": HamletBook.learnt(run)[0]}, "clock": {"days_remaining": int(HamletBook.rule("asked_days"))}}, tick)
	ql.set_task(slot, qid, {"scale": PlayerQuestLog.SCALE_TOWN, "due": tick / 1440 + int(HamletBook.rule("asked_days")), "if_late": HamletBook.word("if_late")})
	_page(ql, slot, run)
	ql.pin_quest(slot, qid)


# ------------------------------------------------------------------ what lies outside (the interact key)

## A few steps from the place, on the village's side, on dry level ground with nothing standing on it.
func trace_spot(lv: Node, run: Dictionary) -> Vector3:
	var hid := String(run["hid"])
	if _spots.has(hid):
		return _spots[hid]
	var c := Vector2(float(run["place"]["cm"][0]), float(run["place"]["cm"][1])) / 100.0
	if RoadCompany.is_road(run):
		return _ground(lv, c)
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
const GOAL_FIRST_DEG := 90.0          # the one the goal line or the compass names, before any door they stand at
const WORK_FIRST_DEG := 60.0
const WORK_M := 1.9


## The resident the goal names now: of the matter he follows, or the one of the village he is in with whom it begins. "" for none.
func named(lv: Node) -> Array:
	var out: Array = []
	for run: Dictionary in book(lv).runs(_slot(lv)).values():
		var who := String(HamletBook.goal(run).get("who", ""))
		if (run["people"] as Dictionary).has(who) and (String(run["state"]) == "asked" or String(run["hid"]) == _in):
			out.append(String(run["people"][who]["key"]))
	for e: Dictionary in book(lv).errands(_slot(lv)):
		if String(e["state"]) == "taken":
			out.append(String(e["key"]))
	return out


## Where the pieces of the work in hand lie, the next one first: before the workhouse of his village or of the neighbours, or by the
## place outside. Never empty while there is work.
func work_spots(lv: Node, run: Dictionary) -> Array:
	var h := HamletBook.hands(run)
	var c := Vector2.ZERO
	var side := Vector2.RIGHT
	var ahead := Vector2.DOWN
	if String(h["at"]) == HamletBook.TRACE:
		c = _flat(trace_spot(lv, run))
	else:
		var here := String(h["at"]) == "here"
		var t := town(lv, String(run["id"] if here else run["other"]))
		var door := _workhouse(t.rec, run if here else {})
		c = door["at"]
		side = door["side"]
		ahead = door["out"]
	var n := 1 if bool(h.get("one", false)) else int(h["n"])
	var sig := "%s:%s" % [run["hid"], h["way"]]
	var all: Array = _spots.get(sig, [])
	if all.is_empty():
		var res := ValleyPleas._residents(lv)
		var from := _ground(lv, c + ahead * 2.0)
		for far: float in [3.6, 5.0, 6.4, 7.8, 9.2]:
			for off: float in [-1.5, 1.5, -3.5, 3.5, -5.5, 5.5, -7.5, 7.5]:
				var q := _ground(lv, c + ahead * far + side * off)
				if all.size() < n and ValleyPleas._clear(lv, res, q, from):
					all.append(q)
		while all.size() < n:
			all.append(_ground(lv, c + ahead * 3.0 + side * (float(all.size()) - 1.5)))
		if ValleyPleas._near(lv, from):
			_spots[sig] = all
	return all if n == 1 else all.slice(int(h["done"]))


## The residents his business is with now: of the open matters he has asked about (and the two who speak of one he has ridden into), one with a word for him, and of his errands.
static func wanted(lv: Node) -> Array:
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
	var out: Array = []
	var b := book(lv)
	if b == null or bool(lv.get(&"_in_dungeon")):
		return out
	# Whoever a matter needs stands at a door of the village, and that door has a card of its own: they come first.
	var first := named(lv)
	for key: String in wanted(lv):
		var a := agent(lv, key)
		if a != null and a.drawn and a.phase != SettlementCrowd.PH_INDOORS and _flat(a.pos).distance_to(_flat(pos)) <= TALK_M:
			out.append({"id": ID + "person:" + key, "key": key, "who": a.name, "pos": a.pos, "reach": TALK_M, "fixed": true, "person": true, "bias_deg": GOAL_FIRST_DEG if key in first else PERSON_FIRST_DEG})
	for run: Dictionary in b.runs(_slot(lv)).values():
		if not HamletBook.hands(run).is_empty() and not RoadCompany.walks(run):
			for q: Vector3 in work_spots(lv, run):
				if _flat(q).distance_to(_flat(pos)) <= WORK_M * 2.0:
					out.append({"id": ID + "work:%s:%s" % [run["hid"], q], "hid": run["hid"], "work": true, "pos": Vector3(q.x, pos.y, q.z), "reach": WORK_M, "fixed": true, "bias_deg": WORK_FIRST_DEG})
		var kept := keep_spot(lv, run)
		if kept.is_finite() and _flat(kept).distance_to(_flat(pos)) <= WORK_M * 2.0:
			out.append({"id": ID + "keep:" + String(run["hid"]), "hid": run["hid"], "keep": true, "pos": Vector3(kept.x, pos.y, kept.z), "reach": WORK_M, "fixed": true})
		if not HamletBook.trace_open(run):
			continue
		var c := Vector2(float(run["place"]["cm"][0]), float(run["place"]["cm"][1])) / 100.0
		if c.distance_to(_flat(pos)) > 40.0:
			continue
		var at := trace_spot(lv, run)
		if _flat(at).distance_to(_flat(pos)) <= REACH_M * 2.0:
			out.append({"id": ID + String(run["hid"]), "hid": run["hid"], "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	return out


## Where the thing stands that stays of it, INF for none: the first of what stands before the workhouse since.
static func keep_spot(lv: Node, run: Dictionary) -> Vector3:
	var t := town(lv, String(run["id"]))
	if t == null or HamletBook.keep(run).is_empty():
		return Vector3.INF
	var p: Array = HamletBook.look(run, String(run["id"]))[0]
	var door := _workhouse(t.rec, run)
	return _ground(lv, (door["at"] as Vector2) + (door["side"] as Vector2) * float(p[1]) + (door["out"] as Vector2) * float(p[2]))


func interact_prompt(lv: Node, t: Dictionary) -> String:
	if t.has("key"):
		return HamletBook.word("person_prompt", {"who": t["who"]})
	var run := book(lv).run_of(_slot(lv), String(t.get("hid", "")))
	if t.has("keep"):
		return HamletBook.word("keep_prompt", {"thing": HamletBook.keep(run)["name"]})
	if t.has("work"):
		return HamletBook.fill(run, String(HamletBook.hands(run).get("prompt", "")))
	if run.is_empty():
		return ""
	var tr: Dictionary = HamletBook.def(run)["trace"]
	return HamletBook.fill(run, String(tr["prompt"])) if tr.has("prompt") else HamletBook.word("trace_prompt", {"thing": tr["name"]})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	if t.has("key"):
		return not SettlementTalk.of(lv).talk_to_key(String(t["key"])).is_empty()
	var run := book(lv).run_of(_slot(lv), String(t.get("hid", "")))
	if t.has("work"):
		return _work(lv, run)
	if t.has("keep") and not HamletBook.keep(run).is_empty():
		_show(lv, run, String(HamletBook.keep(run)["name"]), String(HamletBook.keep(run)["say"]))
		return true
	if run.is_empty() or not HamletBook.trace_open(run):
		return false
	_card_plain = {}
	_card_hid = String(run["hid"])
	_card_said = ""
	for m: String in HamletBook.def(run)["trace"]["marks"]:
		HamletBook.mark(run, m)
	run["state"] = "asked"
	log.append({"day": today(lv), "hid": run["hid"], "what": HamletBook.TRACE})
	_journal(lv, run)
	_present(lv)
	return true


## What whoever walks with him says next; with the last of it they are there, and that is on a card.
func company_says(lv: Node, run: Dictionary) -> void:
	var got := HamletBook.lend_a_hand(run, today(lv))
	if got.is_empty():
		return
	log.append({"day": today(lv), "hid": run["hid"], "what": "work", "way": got["way"], "text": got["say"]})
	if String(got["over"]) == "":
		ValleyFirstHour.tell(lv, String(got["say"]), "story", 7.0)
		return
	log.append({"day": today(lv), "hid": run["hid"], "what": "way", "way": got["way"], "end": String(run["end"])})
	_journal(lv, run)
	_show(lv, run, String(HamletBook.args(run)["title"]), "%s\n\n%s" % [got["say"], got["over"]])


## One piece of the work by the key: its words; after the last, what came of it on a card, and the hours the rest took.
func _work(lv: Node, run: Dictionary) -> bool:
	var got := HamletBook.lend_a_hand(run, today(lv))
	if got.is_empty():
		return false
	_body_sig = "?"
	log.append({"day": today(lv), "hid": run["hid"], "what": "work", "way": got["way"], "text": got["say"]})
	if String(got["over"]) == "":
		ValleyFirstHour.tell(lv, String(got["say"]), "story")
		_journal(lv, run)
		return true
	log.append({"day": today(lv), "hid": run["hid"], "what": "way", "way": got["way"], "end": String(run["end"])})
	var title := String(HamletBook.args(run)["title"])
	_done(lv, run, int(got["hours"]))
	_journal(lv, run)
	_show(lv, run, title, "%s\n\n%s" % [got["say"], got["over"]])
	return true


## A card with nothing to choose on it.
func _show(lv: Node, run: Dictionary, title: String, body: String) -> void:
	_card_hid = String(run["hid"])
	_card_plain = {"title": title.left(1).to_upper() + title.substr(1), "subtitle": String(run["v"]["village"]), "body": body, "facts": [],
		"choices": [{"id": "close", "text": HamletBook.word("go_on"), "hint": "", "enabled": true}], "show_hints": true}
	_present(lv)


func card_spec(lv: Node) -> Dictionary:
	if not _card_plain.is_empty():
		return _card_plain
	var run := book(lv).run_of(_slot(lv), _card_hid)
	var tr: Dictionary = HamletBook.def(run)["trace"]
	var nm := HamletBook.fill(run, String(tr["name"]))
	var choices: Array = []
	for w: Dictionary in (HamletBook.ways(run, HamletBook.TRACE) if not RoadCompany.walks(run) else []):
		choices.append({"id": w["id"], "text": w["label"], "hint": "", "enabled": true})
	choices.append({"id": "close", "text": HamletBook.word("leave"), "hint": "", "enabled": true})
	return {"title": nm.left(1).to_upper() + nm.substr(1), "subtitle": HamletBook.word("road_sub" if RoadCompany.is_road(run) else "trace_sub", HamletBook.args(run)), "body": _card_said if _card_said != "" else HamletBook.fill(run, String(tr["say"])),
		"facts": [], "choices": choices, "show_hints": true}


func _present(lv: Node) -> void:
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
		var h := HamletBook.hands(run)
		for q: Vector3 in (work_spots(lv, run) if not h.is_empty() and not RoadCompany.walks(run) else []):
			out.append({"rec": HamletBook.HANDS, "model": String(h["model"]), "pos": q, "yaw": fposmod(q.x * 1.7, TAU)})
		if HamletBook.trace_open(run):
			var c := trace_spot(lv, run)
			for p: Array in HamletBook.def(run)["trace"]["prop"]:
				out.append({"rec": HamletBook.TRACE, "model": String(p[0]), "pos": _ground(lv, _flat(c) + Vector2(float(p[1]), float(p[2]))), "yaw": deg_to_rad(float(p[3]))})
	return out


## {at, out, side} of the door the matter stands before: its first person's workhouse, else the first workhouse there, else the inn.
static func _workhouse(rec: Dictionary, run: Dictionary) -> Dictionary:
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


## The name of the nearest place of the country that is more than a hamlet, "" where none is walked: where the town's people send
## a wagon for what they do not make.
static func nearest_market(lv: Node) -> String:
	for t: SettlementCrowd.Town in _by_nearness(lv, HOME):
		if String(t.rec.get("tier", "")) != "hamlet" and String(t.rec.get("name", "")) != "":
			return String(t.rec["name"])
	return ""
