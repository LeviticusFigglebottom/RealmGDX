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
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


static func _tick(s: ValleySession) -> int:
	var zzt := Time.get_ticks_usec()
	return int(s.chronicle.call(&"get_tick"))


static func today(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return _tick(_session(lv)) / 1440


static func book(lv: Node) -> HamletBook:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd book:60")
	return HamletBook.of(s) if s != null else null


static func of(lv: Node) -> ValleyHamlets:
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv) if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd of:65")
	return vl.provider(NAME) as ValleyHamlets if vl != null else null


static func _flat(v: Vector3) -> Vector2:
	var zzt := Time.get_ticks_usec()
	return Vector2(v.x, v.z)


static func _hero(lv: Node) -> Node3D:
	var zzt := Time.get_ticks_usec()
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _hero:74")
	return a as Node3D if a is Node3D and is_instance_valid(a) and (a as Node3D).is_inside_tree() else null


## The crowd's town of a settlement record's id.
static func town(lv: Node, rec_id: String) -> SettlementCrowd.Town:
	var zzt := Time.get_ticks_usec()
	var sc := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd town:80")
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if String(t.rec["id"]) == rec_id:
			return t
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd town:83")
	return null


# ------------------------------------------------------------------ the days

func on_loaded(_lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	_in = ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_loaded:90")
	_reply = {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_loaded:91")
	_bark_day.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_loaded:92")
	_spots.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_loaded:93")
	_body_sig = "?"
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_loaded:94")
	_card_hid = ""


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:99")
	_now += dt
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:100")
	_poll_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:101")
	if _poll_t > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:103")
	_poll_t = POLL_S
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:104")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:105")
	var body := _hero(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:106")
	if s == null or s.chronicle == null or s.quest_log == null or body == null or SettlementTalk.crowd_of(lv) == null or bool(lv.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:108")
	var at := _flat(body.global_position)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:109")
	var was := _in
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:110")
	_in = _hamlet_at(lv, at)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:111")
	if _in != was and _in != "":
		enter(lv, _in)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:113")
	_post(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:114")
	sync(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:115")
	_call(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:116")
	_overheard(lv, body)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd on_valley_tick:117")
	_sync_bodies(lv, at)


## The hamlet he stands in: in from its rim and a little more, out again only well past it.
func _hamlet_at(lv: Node, at: Vector2) -> String:
	var zzt := Time.get_ticks_usec()
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns:
		var hid := String(t.rec["hamlet_id"])
		if at.distance_to(t.rec["pos"]) <= float(t.rec["radius"]) + HamletBook.rule("out_m" if hid == _in else "in_m"):
			return hid
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _hamlet_at:126")
	return ""


## He rides into `hid`: its matter begins, the first time.
func enter(lv: Node, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd enter:132")
	var have := b.run_of(_slot(lv), hid)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd enter:133")
	if String(have.get("state", "")) == "posted":          # he comes of himself, or took the notice for hearsay
		have["state"] = "seen"
		have["day"] = today(lv)
		log.append({"day": have["day"], "hid": hid, "what": "seen", "matter": have["matter"]})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd enter:137")
	if not have.is_empty():
		return have
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd enter:139")
	var ctx := context(lv, hid)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd enter:140")
	if ctx.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd enter:142")
	var run := b.begin(_slot(lv), ctx)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd enter:143")
	if not run.is_empty():
		log.append({"day": int(run["day"]), "hid": hid, "what": "seen", "matter": run["matter"]})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd enter:145")
	return run


## What HamletBook.begin wants to know of the hamlet `hid`, {} when it stands alone.
static func context(lv: Node, hid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sc := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:151")
	var me: SettlementCrowd.Town = null
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:152")
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if String(t.rec["hamlet_id"]) == hid:
			me = t
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:155")
	if me == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:157")
	var next: SettlementCrowd.Town = null
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:158")
	for t: SettlementCrowd.Town in sc.towns:
		if t != me and (next == null or (t.rec["pos"] as Vector2).distance_to(me.rec["pos"]) < (next.rec["pos"] as Vector2).distance_to(me.rec["pos"])):
			next = t
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:161")
	if next == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:163")
	var head := ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:164")
	for r: Dictionary in me.cast["residents"]:
		if int(r.get("person", 0)) != 0 and r.has("office") and head == "":
			head = String(r["name"])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd context:167")
	return {"seed": _session(lv).world_seed, "day": today(lv), "rec": me.rec, "cast": me.cast, "other": {"rec": next.rec, "cast": next.cast},
		"place": place_between(lv, me.rec, next.rec), "head": head}


## The place of the country (Y's) that lies best between two hamlets: the least way round by it, not in either, nobody's den. {id, title, pos}.
static func place_between(lv: Node, a: Dictionary, b: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd place_between:174")
	if vp == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd place_between:176")
	vp.ensure_plan(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd place_between:177")
	var not_by: Array = (HamletBook.data().get("rules", {}) as Dictionary).get("not_by", [])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd place_between:178")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd place_between:179")
	var best_m := INF
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd place_between:180")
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
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd place_between:191")
	return best


## The runs brought up to the day: one he let be ends when he is in neither village, the journal and the map say what is next.
func sync(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd sync:197")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd sync:198")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd sync:199")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd sync:200")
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
	var zzt := Time.get_ticks_usec()
	var qid := HamletBook.QUEST + String(run["hid"])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _way_there:213")
	var mk := MapKnowledge.of(s)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _way_there:214")
	var a := HamletBook.args(run)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _way_there:215")
	var words := ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _way_there:216")
	var at := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _way_there:217")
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
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _way_there:227")
	var m := mk.mark_of(slot, ID + String(run["hid"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _way_there:228")
	if at == Vector3.INF:
		if not m.is_empty() and String(m.get("state", "")) != "faded":
			mk.confirm(slot, ID + String(run["hid"]), "faded", "", _tick(s))
	elif m.is_empty() or String(m.get("state", "")) == "faded" or String(m.get("words", "")) != words:
		mk.mark(slot, {"id": ID + String(run["hid"]), "kind": "story", "pos": at, "words": words, "source": NAME, "state": "known", "tick": _tick(s)})


## Where the next step is (QuestWhere): the person where they stand, or where they will stand at their hour; the thing outside.
static func goal_pos(lv: Node, run: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var g := HamletBook.goal(run)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd goal_pos:238")
	if g.is_empty():
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd goal_pos:240")
	if String(g["who"]) == HamletBook.TRACE:
		return of(lv).trace_spot(lv, run)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd goal_pos:242")
	return person_pos(lv, run, String(g["who"]))


static func person_pos(lv: Node, run: Dictionary, role: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = run["people"][role]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd person_pos:247")
	var a := agent(lv, String(p["key"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd person_pos:248")
	if a != null and a.phase != SettlementCrowd.PH_INDOORS:
		return a.pos
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd person_pos:250")
	var t := town(lv, String(run["other"] if int(p["far"]) == 1 else run["id"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd person_pos:251")
	if t == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd person_pos:253")
	var c: Vector2 = t.rec["pos"]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd person_pos:254")
	var h := WildEncounters.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd person_pos:255")
	for span: Array in p["hours"]:
		if h < float(span[1]) or span == (p["hours"] as Array).back():
			for b: Dictionary in t.rec["buildings"]:
				if String(b["id"]) == String(span[3]):
					c = b["door"]
			for pc: Dictionary in t.rec.get("centre_pieces", []):
				if String(span[2]) == "centre" and String(pc["type"]) == String(span[3]):
					c = pc["pos"]
			break
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd person_pos:264")
	return _ground(lv, c)


static func agent(lv: Node, key: String) -> SettlementCrowd.Agent:
	var zzt := Time.get_ticks_usec()
	var sc := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd agent:269")
	return sc.agent(key) if sc != null else null


static func _ground(lv: Node, p: Vector2) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(p.x, float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.y)), p.y)


## QuestWhere: {"at": {pos, person, tall}} of the journal entry `qid`, {} when it is none of these.
static func quest_at(lv: Node, slot: int, qid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd quest_at:279")
	var e := b.errand_by_quest(slot, qid) if b != null else {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd quest_at:280")
	if not e.is_empty():
		var as_run := {"id": e["rec"], "other": e["rec"], "people": {"who": {"key": e["key"], "far": 0, "hours": e["hours"]}}}
		var x := agent(lv, String(e["key"]))
		var seen := x != null and x.phase != SettlementCrowd.PH_INDOORS
		return {"at": {"pos": person_pos(lv, as_run, "who"), "person": seen, "tall": 1.7 if seen else 0.0}} if String(e["state"]) == "taken" else {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd quest_at:285")
	var run := b.run_by_quest(slot, qid) if b != null else {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd quest_at:286")
	if run.is_empty() or String(run["state"]) != "asked" or of(lv) == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd quest_at:288")
	var g := HamletBook.goal(run)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd quest_at:289")
	var a: SettlementCrowd.Agent = null if String(g["who"]) == HamletBook.TRACE else agent(lv, String(run["people"][String(g["who"])]["key"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd quest_at:290")
	var there := a != null and a.phase != SettlementCrowd.PH_INDOORS
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd quest_at:291")
	return {"at": {"pos": goal_pos(lv, run), "person": there, "tall": 1.7 if there else 0.0}}


# ------------------------------------------------------------------ what hangs on the board at home, and the way out

## Once a day, when nobody guides him any more and he is at home: a notice from one of the villages (HamletBook.post), the nearest first.
func _post(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _post:299")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _post:300")
	if _in != "" or today(lv) <= int(b.posts(slot)["day"]) or guided(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _post:302")
	var near: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _post:303")
	var dirs := {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _post:304")
	for t: SettlementCrowd.Town in _by_nearness(lv, HOME):
		var ctx := context(lv, String(t.rec["hamlet_id"]))
		if not ctx.is_empty():
			near.append(ctx)
			dirs[String(t.rec["hamlet_id"])] = _dir(lv, HOME, t.rec["pos"])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _post:309")
	var got := b.post(slot, near, dirs, today(lv), _session(lv).world_seed)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _post:310")
	if not got.is_empty():
		log.append({"day": today(lv), "hid": got["hid"], "what": "posted", "kind": got["kind"]})


const HOME := Vector2.ZERO


## Still on the guided road, or in the first hour of a journey that has not been asked yet whether it wants one.
static func guided(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var o := lv.get_node_or_null("ValleyOrientation") as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd guided:320")
	var l := o.line() if o != null else null                    # (in a journey's first moment neither is there)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd guided:321")
	if l != null and l.is_finished(_slot(lv)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd guided:323")
	return (l != null and (l.is_active(_slot(lv)) or l.offer_pending(_slot(lv)))) or ValleyFirstHour.of(lv).played_min() < 60


static func _by_nearness(lv: Node, at: Vector2) -> Array:
	var zzt := Time.get_ticks_usec()
	var sc := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _by_nearness:328")
	var out: Array = sc.towns.duplicate() if sc != null else []
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _by_nearness:329")
	out.sort_custom(func(a: SettlementCrowd.Town, b: SettlementCrowd.Town) -> bool: return (a.rec["pos"] as Vector2).distance_to(at) < (b.rec["pos"] as Vector2).distance_to(at))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _by_nearness:330")
	return out


## "north-west": the way from one place to another in a word.
static func _dir(lv: Node, from: Vector2, to: Vector2) -> String:
	var zzt := Time.get_ticks_usec()
	var vp := ValleyLife.of(lv).provider("places") as ValleyPlaces
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _dir:336")
	return vp._dir_word(Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y)) if vp != null else ""


## ValleyQuestBoard.notices: the rows that hang there for `slot`.
static func notices(session: Object, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var b := HamletBook.of(session)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd notices:342")
	return (b.board_rows(slot) if b != null else []).map(func(r: Dictionary) -> Dictionary:
		return r.merged({"source": NAME, "clock": HamletBook.word("posted", {"village": r["settlement_name"]}), "days_remaining": 3, "stage": "simmer", "local": true}))


## ValleyQuestBoard.accept: taken from the board, the journal says whom to see there.
static func accept(session: Object, slot: int, qid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var b := HamletBook.of(session)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:349")
	var run := b.run_by_quest(slot, qid)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:350")
	var tick := int(session.get(&"chronicle").call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:351")
	if not run.is_empty() and String(run["state"]) in ["posted", "seen"]:
		run["state"] = "asked"
		run["day"] = tick / 1440
		HamletBook.mark(run, "notice")
		_enter_journal(session, slot, run, tick)
		return {"ok": true, "quest_id": qid, "source": NAME}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:357")
	var e := b.errand_by_quest(slot, qid)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:358")
	if e.is_empty() or String(e["state"]) != "posted":
		return {"ok": false, "error": "no such notice", "quest_id": qid}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:360")
	e["state"] = "taken"
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:361")
	var ql: PlayerQuestLog = session.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:362")
	ql.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "errand", "settlement_id": String(e["sid"]).to_int(), "settlement_name": e["v"]["village"], "player_linked": true,
		"surfaces": {"title": HamletBook.errand_text(e, "title"), "objective": HamletBook.errand_objective(e), "journal_full": HamletBook.errand_text(e, "offer")}, "clock": {"days_remaining": 14}}, tick)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:364")
	ql.pin_quest(slot, qid)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd accept:365")
	return {"ok": true, "quest_id": qid, "source": NAME}


func _errand_done(lv: Node, slot: int, key: String, id: String, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:370")
	var e := book(lv).errand_by_quest(slot, HamletBook.QUEST + id)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:371")
	if e.is_empty() or String(e["state"]) != "taken" or String(e["key"]) != key:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:373")
	e["state"] = "done"
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:374")
	ValleyManor.of(s).purse_move(slot, int(e["pay"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:375")
	var paid := HamletBook.word("errand_paid", {"title": HamletBook.errand_text(e, "title"), "pay": VoiceWords.money(int(e["pay"]))})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:376")
	s.quest_log.complete_quest(slot, HamletBook.QUEST + id, _tick(s), paid, [], true, slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:377")
	ValleyFirstHour.tell(lv, paid, "story")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:378")
	log.append({"day": today(lv), "hid": e["hid"], "what": "errand", "kind": e["kind"]})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:379")
	var out := resp.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:380")
	out["lines"] = [{"who": int(resp.get("npc", 0)), "text": HamletBook.errand_text(e, "say"), "kind": "deed"}]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:381")
	out["menu"] = (resp.get("menu", []) as Array).filter(func(m: Dictionary) -> bool: return String(m.get("id", "")) != ERRAND + id)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _errand_done:382")
	return out


## The last word of the guided road: a village, the way there, and why anybody would go. "" where the country is closed.
static func way_out(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	return _words_of_nearest(lv, "out_there")


static func _words_of_nearest(lv: Node, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	if SettlementTalk.crowd_of(lv) == null or book(lv) == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _words_of_nearest:393")
	for t: SettlementCrowd.Town in _by_nearness(lv, HOME):
		var m := HamletBook.matter_of_trade(String(t.rec["trade"]))
		if not m.is_empty() and String(book(lv).run_of(_slot(lv), String(t.rec["hamlet_id"])).get("state", "posted")) == "posted":
			return HamletBook.word(key, {"village": t.rec["name"], "dir": _dir(lv, HOME, t.rec["pos"]), "breath": m["breath"]})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _words_of_nearest:397")
	return ""


## Where the free goal line leads (ValleyStories._wayfind: the compass): into the village it names; once he is in it, the
## workhouse the matter stands before. INF when it is none of these lines.
static func free_point(lv: Node, goal: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var words := free_goal(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_point:404")
	for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns if words != "" else []:
		var nm := String(t.rec["name"])
		if not words.contains(nm) or not goal.contains(nm):
			continue
		if String(t.rec["hamlet_id"]) != of(lv)._in:
			return _ground(lv, t.rec["pos"])          # its middle: the edge lies outside of what counts as being there
		var run := book(lv).run_of(_slot(lv), of(lv)._in)
		return _ground(lv, _workhouse(t.rec, run)["at"]) if HamletBook.open(run) else Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_point:412")
	return Vector3.INF


const HOME_M := 170.0


## The goal line of one who has nothing in hand, by where he stands: a village and what is on everybody's mind there; the road and
## where it goes; at home the village he has not been to, and why he would go. "" when nothing is known (the line's old words).
static func free_goal(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var hero := _hero(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_goal:422")
	var vh := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_goal:423")
	if hero == null or vh == null or book(lv) == null or SettlementTalk.crowd_of(lv) == null or guided(lv):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_goal:425")
	var at := _flat(hero.global_position)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_goal:426")
	if vh._in != "":
		var run := book(lv).run_of(_slot(lv), vh._in)
		for t: SettlementCrowd.Town in SettlementTalk.crowd_of(lv).towns:
			if String(t.rec["hamlet_id"]) == vh._in:
				return HamletBook.word("free_here" if HamletBook.open(run) else "free_here_done", {"village": t.rec["name"], "about": HamletBook.def(run).get("about", "")})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_goal:431")
	if at.distance_to(HOME) < HOME_M:
		return _words_of_nearest(lv, "free_home")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_goal:433")
	var near := _by_nearness(lv, at)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_goal:434")
	if near.is_empty() or (near[0].rec["pos"] as Vector2).distance_to(at) > at.distance_to(HOME) * 3.0:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd free_goal:436")
	return HamletBook.word("free_road", {"village": near[0].rec["name"], "dir": _dir(lv, at, near[0].rec["pos"])})


# ------------------------------------------------------------------ what he overhears

## Two of the village speak of it, once a day, while he is near enough to hear it. The crisis of a town goes first (PlaceTroubles).
func _overheard(lv: Node, body: Node3D) -> void:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:444")
	var gate: AmbientBarkGate = (ai as Object).get(&"gate") as AmbientBarkGate if ai is Object and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:445")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:446")
	if _in == "" or gate == null or b == null:
		_reply = {}
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:449")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:450")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:451")
	var pos := body.global_position
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:452")
	var run := b.run_of(slot, _in)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:453")
	if run.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:455")
	var near: Array = SettlementTalk.crowd_of(lv).drawn_agents().filter(func(a: SettlementCrowd.Agent) -> bool:
		return a.age != "child" and a.pos.distance_to(pos) < CALL_M)
	# The two neighbours first, then whoever is nearest.
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:458")
	var two: Array = (run["talkers"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:459")
	near.sort_custom(func(x: SettlementCrowd.Agent, y: SettlementCrowd.Agent) -> bool:
		return x.pos.distance_to(pos) + (0.0 if x.key in two else 100.0) < y.pos.distance_to(pos) + (0.0 if y.key in two else 100.0))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:461")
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
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:471")
	quiet_why = "nobody" if near.size() < 2 else ("said" if int(_bark_day.get(_in, -1)) == day else ("crisis" if _trouble_first(lv, slot, run) else ""))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:472")
	if quiet_why != "":
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:474")
	var pairs: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:475")
	if HamletBook.open(run):
		pairs = HamletBook.def(run)["overheard"]
	elif day > int(run["end_day"]):
		pairs = [HamletBook.end_of(run)["bark"]]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:479")
	if pairs.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:481")
	var pair: Array = pairs[int(run["heard"]) % pairs.size()]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:482")
	for a: SettlementCrowd.Agent in near:
		if not near.any(func(o: SettlementCrowd.Agent) -> bool: return o != a and o.pos.distance_to(a.pos) < PAIR_M):
			continue
		if _say(gate, a, HamletBook.fill(run, String(pair[0])), body, false):
			run["heard"] = int(run["heard"]) + 1
			_bark_day[_in] = day
			_reply = {"text": HamletBook.fill(run, String(pair[1])), "not": a.key, "until": _now + REPLY_S}
			log.append({"day": day, "hid": _in, "what": "overheard", "text": HamletBook.fill(run, String(pair[0])), "who": a.key})
			return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _overheard:491")
	quiet_why = "gate" if gate.has_room() else "strip"


static func _say(gate: AmbientBarkGate, a: SettlementCrowd.Agent, line: String, body: Node3D, exchange: bool) -> bool:
	var zzt := Time.get_ticks_usec()
	var nm := a.name if a.name.length() + line.length() + 2 <= gate.max_chars else a.name.get_slice(" ", 0)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _say:496")
	return gate.say(nm, line, {"speaker_pos": a.pos, "listener_pos": body.global_position, "exchange": exchange, "priority": AmbientBarkGate.PRIORITY_BARK,
		"head_node": a.rig, "head_height": a.rig.height if a.rig != null else 1.7})


static func _trouble_first(lv: Node, slot: int, run: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var rec: Dictionary = EnteringLog.of(_session(lv)).towns(slot).get(String(run["sid"]), {})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _trouble_first:502")
	var pt := PlaceTroubles._of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _trouble_first:503")
	return pt != null and pt._tries > 0 and not rec.is_empty() and bool(rec["open"]) and not bool(rec["heard"])


# ------------------------------------------------------------------ in the talk (SettlementTalk)

## The runs a resident of the hamlet `rec_id` can speak of, their own village's first.
static func _runs_here(b: HamletBook, slot: int, rec_id: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var rs := b.runs(slot).values()
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _runs_here:511")
	return rs.filter(func(r: Dictionary) -> bool: return String(r["id"]) == rec_id) + rs.filter(func(r: Dictionary) -> bool: return String(r["other"]) == rec_id)


## The rows and the words of the matters in the talk with the resident `key` of the hamlet `rec_id`.
static func decorate(lv: Node, slot: int, rec_id: String, key: String, resp: Dictionary, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vh := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:517")
	var b := book(lv) if vh != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:518")
	if b == null or rec_id == "" or bool(resp.get("closed", false)):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:520")
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:521")
	var narrow: bool = not menu.any(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "topic:smalltalk")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:522")
	var lines: Array = resp.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:523")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:524")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:525")
	for run: Dictionary in _runs_here(b, slot, rec_id):
		var role := HamletBook.role_of(run, key)
		if HamletBook.open(run):
			if role != "" and (int(run["people"][role]["far"]) == 0 or not (run["marks"] as Array).is_empty()):
				rows.append_array(_way_rows(run, role))
			if (role != "" and (int(run["people"][role]["far"]) == 0 or String(run["state"]) == "asked")) or (role == "" and String(run["id"]) == rec_id):
				rows.append({"id": ASK + String(run["hid"]), "label": HamletBook.word("ask", HamletBook.args(run))})
		elif opening and HamletBook.over(run):
			vh._speaks_of_it(lv, run, rec_id, role, day, lines, int(resp.get("npc", 0)))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:534")
	for e: Dictionary in b.errands(slot):
		if String(e["state"]) == "taken" and String(e["key"]) == key:
			rows.append({"id": ERRAND + String(e["id"]), "label": HamletBook.errand_text(e, "label")})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:537")
	resp["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:538")
	if rows.is_empty() or narrow:                         # a narrower talk (who they know, an arrest) has no room for a row of ours
		return resp
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:540")
	resp["menu"] = rows + menu.filter(func(m: Dictionary) -> bool: return not String(m.get("id", "")).begins_with("hamlet:"))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd decorate:541")
	return resp


static func _way_rows(run: Dictionary, role: String) -> Array:
	var zzt := Time.get_ticks_usec()
	return HamletBook.ways(run, role).map(func(w: Dictionary) -> Dictionary: return {"id": "%s%s:%s" % [DO, run["hid"], w["id"]], "label": w["label"]})


## A week after: the one who has a word for him says it. Else the first of the village he speaks with that day says what it is like now.
func _speaks_of_it(lv: Node, run: Dictionary, rec_id: String, role: String, day: int, lines: Array, npc: int) -> void:
	var zzt := Time.get_ticks_usec()
	var w := HamletBook.after(run, day)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _speaks_of_it:551")
	if role != "" and String(w.get("role", "")) == role:
		lines.append({"who": npc, "text": w["say"], "kind": "deed"})
		if int(w["give"]) > 0:
			ValleyManor.of(_session(lv)).purse_move(_slot(lv), int(w["give"]))
		run["state"] = "said"
		log.append({"day": day, "hid": run["hid"], "what": "after", "role": role, "text": w["say"], "give": w["give"]})
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _speaks_of_it:558")
	var k := "folk_day" if String(run["id"]) == rec_id else "other_day"
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _speaks_of_it:559")
	var text := HamletBook.folk(run, rec_id)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _speaks_of_it:560")
	if day <= int(run["end_day"]) or int(run[k]) == day or text == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _speaks_of_it:562")
	run[k] = day
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _speaks_of_it:563")
	lines.append({"who": npc, "text": text, "kind": "place"})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _speaks_of_it:564")
	log.append({"day": day, "hid": run["hid"], "what": "folk", "text": text, "at": rec_id})


## One of the rows above chosen: the talk's next response, {} when it is not ours.
static func answer(lv: Node, slot: int, rec_id: String, key: String, choice: String, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vh := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:570")
	if vh != null and choice.begins_with(ERRAND):
		return vh._errand_done(lv, slot, key, choice.trim_prefix(ERRAND), resp)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:572")
	if vh == null or not (choice.begins_with(ASK) or choice.begins_with(DO)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:574")
	var run := book(lv).run_of(slot, choice.trim_prefix(ASK).trim_prefix(DO).get_slice(":", 0))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:575")
	if run.is_empty() or not HamletBook.open(run):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:577")
	var role := HamletBook.role_of(run, key)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:578")
	var said := ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:579")
	if choice.begins_with(DO):
		said = vh.act(lv, run, role, choice.get_slice(":", 3))
	elif role != "":
		said = HamletBook.ask(run, role)
		vh.log.append({"day": today(lv), "hid": run["hid"], "what": "asked", "role": role})
	else:
		said = HamletBook.hint(run)
		run["state"] = "asked"
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:587")
	vh._journal(lv, run)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:588")
	var out := resp.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:589")
	out["lines"] = [{"who": int(resp.get("npc", 0)), "text": said, "kind": "deed"}]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:590")
	out["menu"] = (_way_rows(run, role) if role != "" else []) + [{"id": "topic:menu", "label": HamletBook.word("back")}] \
		+ (resp.get("menu", []) as Array).filter(func(m: Dictionary) -> bool: return String(m.get("id", "")) == "farewell")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd answer:592")
	return out


## The way `id` before `role` (or at the thing outside): paid, done, and the hours it takes gone by. What is said to it.
func act(lv: Node, run: Dictionary, role: String, id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:598")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:599")
	var open: Array = HamletBook.ways(run, role).filter(func(w: Dictionary) -> bool: return String(w["id"]) == id)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:600")
	if open.is_empty():
		last = {"ok": false, "why": "shut", "way": id}
		return ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:603")
	var w: Dictionary = open[0]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:604")
	var purse := maxi(0, ValleyManor.of(s).purse_of(slot))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:605")
	if int(w["cost"]) > 0 and (purse < int(w["cost"]) or not ValleyManor.of(s).purse_move(slot, -int(w["cost"]))):
		last = {"ok": false, "why": "cost", "way": id}
		return HamletBook.word("no_money", {"sum": VoiceWords.money(int(w["cost"]))})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:608")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:609")
	var said := HamletBook.take(run, role, id, day)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:610")
	if int(w["pay"]) > 0:
		ValleyManor.of(s).purse_move(slot, int(w["pay"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:612")
	last = {"ok": true, "way": id, "end": String(run["end"]), "paid": w["cost"], "got": w["pay"]}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:613")
	log.append({"day": day, "hid": run["hid"], "what": "way", "way": id, "end": String(run["end"])})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:614")
	if int(w["hours"]) > 0:
		ValleyPleas._hours_pass(lv, int(w["hours"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:616")
	if not HamletBook.open(run):
		_journal(lv, run)
		s.quest_log.complete_quest(slot, HamletBook.QUEST + String(run["hid"]), _tick(s), String(run["sum"]), [], true, slot)
		ValleyFirstHour.tell(lv, HamletBook.word("done", HamletBook.args(run)), "story")
		_body_sig = "?"
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd act:621")
	return said


## Whoever has asked has it in the journal, and the goal line leads to the next of them.
func _journal(lv: Node, run: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _journal:627")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _journal:628")
	if s.quest_log.accepted_entry(slot, HamletBook.QUEST + String(run["hid"])).is_empty():
		_enter_journal(s, slot, run, _tick(s))
	elif HamletBook.open(run):
		s.quest_log.set_objective(slot, HamletBook.QUEST + String(run["hid"]), HamletBook.objective(run))


static func _enter_journal(session: Object, slot: int, run: Dictionary, tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	var qid := HamletBook.QUEST + String(run["hid"])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _enter_journal:636")
	var ql: PlayerQuestLog = session.get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _enter_journal:637")
	ql.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": String(run["sid"]).to_int(),
		"settlement_name": run["v"]["village"], "player_linked": true, "surfaces": {"title": HamletBook.word("journal", HamletBook.args(run)), "objective": HamletBook.objective(run),
		"journal_full": HamletBook.word("seen", HamletBook.args(run))}, "clock": {"days_remaining": int(HamletBook.rule("asked_days"))}}, tick)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _enter_journal:640")
	ql.pin_quest(slot, qid)


# ------------------------------------------------------------------ what lies outside (the interact key)

## A few steps from the place, on the village's side, on dry level ground with nothing standing on it.
func trace_spot(lv: Node, run: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var hid := String(run["hid"])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:648")
	if _spots.has(hid):
		return _spots[hid]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:650")
	var c := Vector2(float(run["place"]["cm"][0]), float(run["place"]["cm"][1])) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:651")
	var t := town(lv, String(run["id"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:652")
	var to: Vector2 = ((t.rec["pos"] as Vector2) - c).normalized() if t != null else Vector2.RIGHT
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:653")
	var r := HamletBook.rule("trace_off_m")
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:654")
	var res := ValleyPleas._residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:655")
	var from := _ground(lv, c)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:656")
	var out := _ground(lv, c + to * r)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:657")
	for i in 36:
		var turn := deg_to_rad(30.0 * float((i % 12 + 1) / 2) * (1.0 if i % 2 == 0 else -1.0))
		var q := c + to.rotated(turn) * r * (1.0 + 0.5 * float(i / 12))
		if ValleyPleas._clear(lv, res, _ground(lv, q), _ground(lv, q + to * 2.0)):
			out = _ground(lv, q)
			break
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:663")
	if ValleyPleas._near(lv, from):
		_spots[hid] = out
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd trace_spot:665")
	return out


const TALK_M := 2.8
const PERSON_FIRST_DEG := 40.0


## The residents his business is with now: of the open matters he has asked about (and the two who speak of one he has ridden into), one with a word for him, and of his errands.
static func wanted(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd wanted:675")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd wanted:676")
	for run: Dictionary in b.runs(_slot(lv)).values():
		if String(run["state"]) == "asked":
			for p: Dictionary in (run["people"] as Dictionary).values():
				out.append(String(p["key"]))
		if HamletBook.open(run):                              # the two he hears talking of it
			out.append_array((run["talkers"] as Array).map(func(x: Dictionary) -> String: return String(x["key"])))
		var w := HamletBook.after(run, today(lv))
		if not w.is_empty():
			out.append(String(run["people"][String(w["role"])]["key"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd wanted:685")
	for e: Dictionary in b.errands(_slot(lv)):
		if String(e["state"]) == "taken":
			out.append(String(e["key"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd wanted:688")
	return out


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd interact_candidates:693")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd interact_candidates:694")
	if b == null or bool(lv.get(&"_in_dungeon")):
		return out
	# Whoever a matter needs stands at a door of the village, and that door has a card of its own: they come first.
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd interact_candidates:697")
	for key: String in wanted(lv):
		var a := agent(lv, key)
		if a != null and a.drawn and a.phase != SettlementCrowd.PH_INDOORS and _flat(a.pos).distance_to(_flat(pos)) <= TALK_M:
			out.append({"id": ID + "person:" + key, "key": key, "who": a.name, "pos": a.pos, "reach": TALK_M, "fixed": true, "bias_deg": PERSON_FIRST_DEG})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd interact_candidates:701")
	for run: Dictionary in b.runs(_slot(lv)).values():
		if not HamletBook.trace_open(run):
			continue
		var c := Vector2(float(run["place"]["cm"][0]), float(run["place"]["cm"][1])) / 100.0
		if c.distance_to(_flat(pos)) > 40.0:
			continue
		var at := trace_spot(lv, run)
		if _flat(at).distance_to(_flat(pos)) <= REACH_M * 2.0:
			out.append({"id": ID + String(run["hid"]), "hid": run["hid"], "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd interact_candidates:710")
	return out


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if t.has("key"):
		return HamletBook.word("person_prompt", {"who": t["who"]})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd interact_prompt:716")
	var run := book(lv).run_of(_slot(lv), String(t.get("hid", "")))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd interact_prompt:717")
	return HamletBook.word("trace_prompt", {"thing": HamletBook.def(run)["trace"]["name"]}) if not run.is_empty() else ""


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:722")
	if t.has("key"):
		return not SettlementTalk.of(lv).talk_to_key(String(t["key"])).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:724")
	var run := book(lv).run_of(_slot(lv), String(t.get("hid", "")))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:725")
	if run.is_empty() or not HamletBook.trace_open(run):
		return false
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:727")
	_card_hid = String(run["hid"])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:728")
	_card_said = ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:729")
	for m: String in HamletBook.def(run)["trace"]["marks"]:
		HamletBook.mark(run, m)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:731")
	run["state"] = "asked"
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:732")
	log.append({"day": today(lv), "hid": run["hid"], "what": HamletBook.TRACE})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:733")
	_journal(lv, run)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:734")
	_present(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd use_interact_target:735")
	return true


func card_spec(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var run := book(lv).run_of(_slot(lv), _card_hid)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd card_spec:740")
	var tr: Dictionary = HamletBook.def(run)["trace"]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd card_spec:741")
	var nm := String(tr["name"])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd card_spec:742")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd card_spec:743")
	for w: Dictionary in HamletBook.ways(run, HamletBook.TRACE):
		choices.append({"id": w["id"], "text": w["label"], "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd card_spec:745")
	choices.append({"id": "close", "text": HamletBook.word("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd card_spec:746")
	return {"title": nm.left(1).to_upper() + nm.substr(1), "subtitle": HamletBook.word("trace_sub", HamletBook.args(run)), "body": _card_said if _card_said != "" else HamletBook.fill(run, String(tr["say"])),
		"facts": [], "choices": choices, "show_hints": true}


func _present(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "HamletsCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _present:756")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _present:757")
	_card.present(card_spec(lv))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _present:758")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_card_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _on_card_choice:764")
	if lv == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _on_card_choice:766")
	var run := book(lv).run_of(_slot(lv), _card_hid)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _on_card_choice:767")
	if id == "close" or run.is_empty():
		_card.dismiss()
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _on_card_choice:772")
	_card_said = act(lv, run, HamletBook.TRACE, id)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _on_card_choice:773")
	_journal(lv, run)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _on_card_choice:774")
	_present(lv)


# ------------------------------------------------------------------ what others ask of it

## The people of the matters are called to their hours in each hamlet (lane N, SettlementCrowd.call_out), whoever has gone for good
## to a house nobody sees them leave. Called again whenever it is another list: another day, an end, a load.
func _call(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var sc := SettlementTalk.crowd_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _call:783")
	var all := book(lv).bidden_errands(_slot(lv), book(lv).bidden(_slot(lv), today(lv)))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _call:784")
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
	var zzt := Time.get_ticks_usec()
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd road_line:797")
	if b == null or of(lv) == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd road_line:799")
	var day := today(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd road_line:800")
	for run: Dictionary in b.runs(_slot(lv)).values():
		var told: Array = run["road"]
		if not HamletBook.over(run) or day <= int(run["end_day"]) or day - int(run["end_day"]) > int(HamletBook.rule("road_days")) or told.size() >= 2 or told.has(teller):
			continue
		told.append(teller)
		var text := HamletBook.text_of(run, HamletBook.end_of(run)["road"])
		of(lv).log.append({"day": day, "hid": run["hid"], "what": "road", "text": text})
		return text
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd road_line:808")
	return ""


## Everything that stands before the workhouses now: [{rec, model, pos: Vector3, yaw}], and the things outside.
func things(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd things:814")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd things:815")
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
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd things:828")
	return out


## {at, out, side} of the door the matter stands before: its first person's workhouse, else the first workhouse there, else the inn.
static func _workhouse(rec: Dictionary, run: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var bid := ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _workhouse:834")
	if not run.is_empty():
		var first: Dictionary = (run["people"] as Dictionary).values()[0]
		bid = String(((first["hours"] as Array)[0] as Array)[3])
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _workhouse:837")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _workhouse:838")
	for role: String in ["work", "inn", "home"]:      # theme-lint: ok (roles of the planner)
		for b: Dictionary in rec["buildings"]:
			if best.is_empty() and (String(b["id"]) == bid or (bid == "" and String(b.get("role", "")) == role)):
				best = b
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _workhouse:842")
	if best.is_empty():
		return {"at": rec["pos"], "out": Vector2(0, 1), "side": Vector2(1, 0)}
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _workhouse:844")
	var out: Vector2 = ((best["door"] as Vector2) - Vector2(best["pos"])).normalized()
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _workhouse:845")
	if out == Vector2.ZERO:
		out = Vector2(0, 1)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _workhouse:847")
	return {"at": best["door"], "out": out, "side": Vector2(-out.y, out.x)}


func _sync_bodies(lv: Node, at: Vector2) -> void:
	var zzt := Time.get_ticks_usec()
	if not StandIns.shown():
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _sync_bodies:853")
	var near: Array = things(lv).filter(func(t: Dictionary) -> bool: return _flat(t["pos"]).distance_to(at) < DRAW_M)
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _sync_bodies:854")
	var sig := ""
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _sync_bodies:855")
	for t: Dictionary in near:
		sig += "%s:%s|" % [t["model"], (t["pos"] as Vector3).snapped(Vector3.ONE * 0.1)]
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _sync_bodies:857")
	if sig == _body_sig:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _sync_bodies:859")
	_body_sig = sig
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _sync_bodies:860")
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _sync_bodies:862")
	_bodies = StandIns.make(lv, "HamletThings%d" % (Time.get_ticks_msec() % 100000))
	zzt = LoadTrace.zz(zzt, "valley_hamlets.gd _sync_bodies:863")
	for t: Dictionary in near:
		_bodies.prop(String(t["model"]), StandIns.low_ground(lv.get(&"world"), t["pos"], 0.5), float(t["yaw"]), true)
