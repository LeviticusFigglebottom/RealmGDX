class_name ValleyPleas
extends RefCounted
## Cloud MQ, what people ask of him (docs/cloud/mq/GENERATED.md): the ValleyLife provider "pleas". The people a notice of his own
## town is about stand in the town and by its roads: the one who asks, by day, whether or not he has read the board; the other
## side, the missing one, the driver with the broken wheel, once he has given his word or been told of them. The interact key
## opens a card: what they say, and the ways out with their price. What he does is carried out by the systems that own it (the
## purse, ValleyDeeds.record with the Chronicle's own deed, the density director's branch, the journal, the board), and a week
## later somebody it concerned stands before the Flagon with a word for him.
##
## State and rules are PleaBook's (saved, per slot). For lv.local_slot; MULTIPLAYER_READY by slot. Bodies are StandIns.

const NAME := "pleas"
const PREFIX := "pleas:"
const REACH_M := 2.6
const POLL_S := 1.0
const TPD := 1440
const NEAR_STEP_M := 2.6              # who stands beside another
const CALL_M := 9.0
const LAID_OUT_M := 48.0              # nearer to him than this what is solid is there to be asked: a spot is settled only then
const FIGHT_HP := 85.0
const FIGHT_DAMAGE := 12.0
const FIGHT_GIVE_UP_M := 45.0

var last: Dictionary = {}             # the last way taken (tests)
var log: Array[Dictionary] = []       # {day, qid, what, ...} (tests, the measure)

var _poll_t := 0.0
var _lv_ref: WeakRef = null
var _card: InteractionCardPresenter = null
var _ctx: Dictionary = {}             # the open card: {qid, role, after}
var _said := ""
var _fight: Dictionary = {}           # {qid, end, fid, at, fall}
var _bodies: StandIns = null
var _body_sig := ""
var _board_sig: Array = []
var _on_board: Dictionary = {}        # quest ids of the notices, as last read
var _spots: Dictionary = {}           # "anchor:k" -> Vector3


static func _session(lv: Node) -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q111(lv)
	ValleyLife.QE("valley_pleas._session", _qt)
	return _qr


static func _session_q111(lv: Node) -> ValleySession:
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q111(lv)
	ValleyLife.QE("valley_pleas._slot", _qt)
	return _qr


static func _slot_q111(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


static func _tick(s: ValleySession) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_q111(s)
	ValleyLife.QE("valley_pleas._tick", _qt)
	return _qr


static func _tick_q111(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick"))


static func book(lv: Node) -> PleaBook:
	var _qt := ValleyLife.QB()
	var _qr: PleaBook = book_q111(lv)
	ValleyLife.QE("valley_pleas.book", _qt)
	return _qr


static func book_q111(lv: Node) -> PleaBook:
	var s := _session(lv)
	return PleaBook.of(s) if s != null else null


## By day they stand about; the lost and the robbed have nowhere to go.
static func _hour(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _hour_q111(lv)
	ValleyLife.QE("valley_pleas._hour", _qt)
	return _qr


static func _hour_q111(lv: Node) -> float:
	return WildEncounters.hour_of(lv)


static func by_day(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = by_day_q111(lv)
	ValleyLife.QE("valley_pleas.by_day", _qt)
	return _qr


static func by_day_q111(lv: Node) -> bool:
	return _hour(lv) >= PleaBook.rule("from_hour") and _hour(lv) < PleaBook.rule("to_hour")


# ------------------------------------------------------------------ the days

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q111(lv, dt)
	ValleyLife.QE("valley_pleas.on_valley_tick", _qt)


func on_valley_tick_q111(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_poll_t -= dt
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
		_sync_bodies(lv)
		_call_out(lv)
	_watch_fight(lv)


## Brings the runs up to the board and the journal: a new notice of this town has its people, a quest that others ended lets them
## go, the journal and the map say who is next.
func sync(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	sync_q111(lv)
	ValleyLife.QE("valley_pleas.sync", _qt)


func sync_q111(lv: Node) -> void:
	var s := _session(lv)
	var b := book(lv)
	if b == null or s.chronicle == null or s.quest_board == null or s.quest_log == null or PleaBook.planted_nobody or AwayTown.is_away(s):
		return
	var slot := _slot(lv)
	var rs := b.runs(slot)
	var day := _tick(s) / TPD
	# The board is read when something can have changed on it: the Chronicle's hour, a quest more or less, a journal entry.
	var dn: Object = s.quest_board.density
	var sig := [_tick(s), s.quest_director._quests.size(), hash(dn.beat_engine._quests.values().map(func(q: Dictionary) -> String: return String(q["state"]))) if dn != null else 0,
		rs.size(), s.quest_log.get_entries(slot, "active").size(), b.get_instance_id(), slot]
	if sig != _board_sig:
		_board_sig = sig
		_on_board.clear()
		var l := b.left_of(slot)
		if int(l["first_day"]) < 0:
			l["first_day"] = day
		for qid: String in (l["seen"] as Dictionary).keys():
			b.look_back(slot, quest(s, qid), day)
		for n: Dictionary in s.quest_board.notices(slot, AwayTown.home_of(s)):
			var qid := String(n["quest_id"])
			_on_board[qid] = true
			if String(n["source"]) == "errand" or rs.has(qid):
				continue
			var q := quest(s, qid)
			if not PleaBook.kind_def(String(q.get("situation_kind", ""))).is_empty():
				b.begin(slot, q, _ctx_of(s, q, day))
	for qid: String in rs:
		var run: Dictionary = rs[qid]
		var st := String(run["state"])
		var e := s.quest_log.get_entry(slot, qid)
		if st == "open" and not e.is_empty() and String(e.get("status", "")) == "active":
			run["state"] = "asked"
			st = "asked"
			log.append({"day": day, "qid": qid, "what": "asked", "scene": run["scene"]})
		if st in ["open", "asked"] and String(run["scene"]) == "threat_wolves":
			_watch_den(lv, s, run)
			st = String(run["state"])
		if st == "asked" and String(e.get("status", "")) == "completed" and (PleaBook.run_def(run)["ends"] as Dictionary).has("other"):
			PleaBook.close(run, "other", day, s.world_seed)       # he did it another way (the crag's captain, a cart walked in): they know
			log.append({"day": day, "qid": qid, "what": "ended", "scene": run["scene"], "variant": run["variant"], "end": "other", "pay": 0})
		elif (st == "open" and not _on_board.has(qid)) or (st == "asked" and String(e.get("status", "")) != "active"):
			run["state"] = "lapsed"                 # others ended it, or its time ran out: the journal says so
			log.append({"day": day, "qid": qid, "what": "lapsed", "scene": run["scene"]})
		elif st == "ended" and day > int(run["end_day"]) + int(PleaBook.rule("after_days") + PleaBook.rule("after_for")):
			run["state"] = "said"
		_way_there(lv, s, slot, run, day)


const DEN_ID := "deepwood_wolf_den"          # surfacing/wild_nests.json: the walked valley's own wolves


static func den_cleared(s: ValleySession) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = den_cleared_q111(s)
	ValleyLife.QE("valley_pleas.den_cleared", _qt)
	return _qr


static func den_cleared_q111(s: ValleySession) -> bool:
	var st := WildPlacesStore.of(s)
	var ns: Dictionary = st.nests.get(DEN_ID, {}) if st != null else {}
	return not ns.is_empty() and float(ns.get("n", 0.0)) <= 0.0


## The wolves of a notice are those of the den in the deepwood. When it is emptied while the notice hangs, the Chronicle hears of
## it; whoever had given his word has kept it. (A den that was empty before is no answer to it: they come from elsewhere.)
func _watch_den(lv: Node, s: ValleySession, run: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_watch_den_q111(lv, s, run)
	ValleyLife.QE("valley_pleas._watch_den", _qt)


func _watch_den_q111(lv: Node, s: ValleySession, run: Dictionary) -> void:
	if not den_cleared(s):
		run["den"] = 1
	elif int(run.get("den", 0)) == 1:
		run["den"] = 0
		if String(run["state"]) == "asked":
			_end(lv, s, run, "other", 0)
		else:
			_town_sees(lv, s, run, "Rescue", _chron_opts(quest(s, String(run["qid"])), run, (PleaBook.run_def(run)["ends"] as Dictionary)["other"]))


static func quest(s: ValleySession, qid: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = quest_q111(s, qid)
	ValleyLife.QE("valley_pleas.quest", _qt)
	return _qr


static func quest_q111(s: ValleySession, qid: String) -> Dictionary:
	var q := s.quest_director.get_quest(qid)
	if q.is_empty() and s.quest_board.density != null:
		q = s.quest_board.density.beat_engine.get_quest(qid)
	return q


static func _ctx_of(s: ValleySession, q: Dictionary, day: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _ctx_of_q111(s, q, day)
	ValleyLife.QE("valley_pleas._ctx_of", _qt)
	return _qr


static func _ctx_of_q111(s: ValleySession, q: Dictionary, day: int) -> Dictionary:
	var out := {"seed": s.world_seed, "day": day, "names": {"giver": _bare(String(q.get("giver_name", "")), q)}, "ids": {"giver": int(q.get("giver_id", 0))}, "subkind": 0,
		"origin": String(q.get("origin_name", "")), "goal": String(q.get("goal_name", "")), "good": String(q.get("good_name", "")), "item": "", "place": String(q.get("settlement_name", "")),
		"urgency": float((q.get("clock", {}) as Dictionary).get("urgency", 0.4))}
	var subs: Array = q.get("subject_names", [])
	if q.has("subject_ids"):
		var ids: Array = q["subject_ids"]
		for k in mini(2, subs.size()):
			out["names"]["s%d" % k] = _bare(String(subs[k]), q)
			out["ids"]["s%d" % k] = int(ids[k]) if k < ids.size() else 0
		for sit: Dictionary in s.chronicle.call(&"get_active_situations", int(q.get("settlement_id", 0))):
			if int(sit.get("id", 0)) == int(q.get("situation_id", 0)):
				out["subkind"] = int(sit.get("subkind", 0))
	else:
		var d: Dictionary = s.quest_board.density.beat_engine.drawn_names(int(q.get("situation_id", 0)))
		out["names"].merge({"s0": d["s0"], "s1": d["s1"]})
		out["item"] = String(d["item"])
		if String(q.get("situation_kind", "")) == "caravan_missing":
			out.merge(s.quest_board.density.load_of(q), true)
	return out


## "Alden of Belorgard" is Alden to Belorgard.
static func _bare(nm: String, q: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _bare_q111(nm, q)
	ValleyLife.QE("valley_pleas._bare", _qt)
	return _qr


static func _bare_q111(nm: String, q: Dictionary) -> String:
	return nm.trim_suffix(" of " + String(q.get("settlement_name", "")))


# ------------------------------------------------------------------ what he left to others

## He reads the board (ValleyDeedsPresenter.open_board) or is offered work in a talk: these he has seen.
static func saw(session: Object, slot: int, rows: Array) -> void:
	var _qt := ValleyLife.QB()
	saw_q111(session, slot, rows)
	ValleyLife.QE("valley_pleas.saw", _qt)


static func saw_q111(session: Object, slot: int, rows: Array) -> void:
	var b := PleaBook.of(session)
	for n: Dictionary in rows if b != null else []:
		b.saw(slot, String(n.get("quest_id", "")))


## ValleyTalk._decorate: whoever he speaks with first that day has heard how it ended.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = talk_decorate_q111(talk, out, npc, opening)
	ValleyLife.QE("valley_pleas.talk_decorate", _qt)
	return _qr


static func talk_decorate_q111(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var lv: Node = talk.get(&"host") as Node if talk != null else null
	var vl := ValleyLife.of(lv) if lv != null else null
	var vp := vl.provider(NAME) as ValleyPleas if vl != null else null
	if vp == null or not opening or bool(out.get("closed", false)) or OneVoice.spoken(out) or AwayTown.is_away(_session(lv)):
		return out
	var day := _tick(_session(lv)) / TPD
	var w := book(lv).left_word(_slot(lv), day)
	if w.is_empty():
		return out
	var lines: Array = out.get("lines", [])
	lines.append({"who": npc, "text": String(w["text"]), "kind": "pleas"})
	out["lines"] = lines
	vp._say_left(lv, w, day, "talk", String(talk.get(&"talking_key")))
	return out


func _say_left(lv: Node, w: Dictionary, day: int, way_of: String, who: String) -> void:
	var _qt := ValleyLife.QB()
	_say_left_q111(lv, w, day, way_of, who)
	ValleyLife.QE("valley_pleas._say_left", _qt)


func _say_left_q111(lv: Node, w: Dictionary, day: int, way_of: String, who: String) -> void:
	book(lv).left_told(_slot(lv), day)
	log.append({"day": day, "qid": w["qid"], "what": "left", "how": w["how"], "ended": w["day"], "by": way_of, "who": who, "text": w["text"] if way_of == "talk" else w["short"]})


## He has spoken with nobody since: the day after, one who passes him says it, short.
func _call_out(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_call_out_q111(lv)
	ValleyLife.QE("valley_pleas._call_out", _qt)


func _call_out_q111(lv: Node) -> void:
	var s := _session(lv)
	var b := book(lv)
	var res := _residents(lv)
	var body := lv.get(&"player_actor") as Node3D
	if b == null or res == null or res.gate == null or body == null or not by_day(lv) or _hour(lv) < PleaBook.rule("left_call_hour") or AwayTown.is_away(s) or bool(lv.get(&"_in_dungeon")):
		return
	var day := _tick(s) / TPD
	var w := b.left_word(_slot(lv), day, true)
	if w.is_empty():
		return
	for a: ValleyResidents.Agent in res.agents:
		if a.speaker == "" or a.age == "child" or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or a.pos.distance_to(body.global_position) > CALL_M:
			continue
		if res.gate.say(a.speaker, String(w["short"]), {"speaker_pos": a.pos, "listener_pos": body.global_position, "head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7}):
			_say_left(lv, w, day, "passing", a.key)
			return


# ------------------------------------------------------------------ the way to them

func _way_there(lv: Node, s: ValleySession, slot: int, run: Dictionary, day: int) -> void:
	var _qt := ValleyLife.QB()
	_way_there_q111(lv, s, slot, run, day)
	ValleyLife.QE("valley_pleas._way_there", _qt)


func _way_there_q111(lv: Node, s: ValleySession, slot: int, run: Dictionary, day: int) -> void:
	var mk := MapKnowledge.of(s)
	var qid := String(run["qid"])
	var id := PREFIX + qid
	var st := String(run["state"])
	var a := PleaBook.after(run, day) if st == "ended" else {}
	var who := ""
	var at := Vector3.INF
	var words := ""
	if st == "asked":
		var g := PleaBook.goal(run)
		if not g.is_empty():
			var role := String(g["who"])
			who = String(run["people"][role]["name"])
			at = spot(lv, run, role)
			var def: Dictionary = PleaBook.run_def(run)["people"][role]
			s.quest_log.set_objective(slot, qid, PleaBook.word("objective" if bool(def.get("always", false)) or by_day(lv) else "objective_day",
				{"who": who, "where": StoryEngine.word("anchors.%s.name" % String(run["people"][role]["at"])), "why": PleaBook.fill(run, String(g["why"]))}))
			words = PleaBook.word("pin", {"who": who, "title": run["title"]})
	elif st == "open":
		var first := PleaBook.present(run)
		if not first.is_empty() and bool(run.get("met", 0)):    # he has been spoken to and is thinking about it
			who = String(run["people"][first[0]]["name"])
			at = spot(lv, run, first[0])
			words = PleaBook.word("pin_asks", {"who": who, "title": run["title"]})
	elif not a.is_empty():
		who = String(run["people"][String(a["who"])]["name"])
		at = after_spot(lv, run, a)
		words = PleaBook.word("pin_after", {"who": who, "title": run["title"]})
		if not bool(run.get("told", 0)):
			run["told"] = 1
			ValleyFirstHour.tell(lv, PleaBook.word("after_told", {"who": who, "where": StoryEngine.word("anchors.%s.name" % String(a["at"]))}), "story")
	var m := mk.mark_of(slot, id)
	if at == Vector3.INF:
		if not m.is_empty() and String(m.get("state", "")) != "faded":
			mk.confirm(slot, id, "faded", "", _tick(s))
		return
	if m.is_empty() or String(m.get("state", "")) == "faded" or String(m.get("words", "")) != words or (m.get("pos", []) as Array) != [roundi(at.x), roundi(at.z)]:
		mk.mark(slot, {"id": id, "kind": "story", "pos": at, "words": words, "source": NAME, "state": "known", "tick": _tick(s)})


## Where the HUD's goal line points when it names one of these (ValleyStories._wayfind asks): INF when it does not.
static func goal_point(lv: Node, goal: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = goal_point_q111(lv, goal)
	ValleyLife.QE("valley_pleas.goal_point", _qt)
	return _qr


static func goal_point_q111(lv: Node, goal: String) -> Vector3:
	var vp := ValleyLife.of(lv).provider(NAME) as ValleyPleas
	var b := book(lv)
	if vp == null or b == null or goal == "":
		return Vector3.INF
	for run: Dictionary in b.runs(_slot(lv)).values():
		if String(run["state"]) != "asked":
			continue
		var g := PleaBook.goal(run)
		if not g.is_empty() and goal.begins_with(String(run["people"][String(g["who"])]["name"]) + ", "):
			return vp.spot(lv, run, String(g["who"]))
	return Vector3.INF


## Open ground a few steps from one of the great stories' places (each walked to by test_story_anchor_reach), clear of the one
## who may be standing there: the k-th such spot round it.
func _by_anchor(lv: Node, at: String, k: int) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _by_anchor_q111(lv, at, k)
	ValleyLife.QE("valley_pleas._by_anchor", _qt)
	return _qr


func _by_anchor_q111(lv: Node, at: String, k: int) -> Vector3:
	var key := "%s:%d" % [at, k]
	if _spots.has(key):
		return _spots[key]
	var c := ValleyStories.anchor_pos(at)
	var res := _residents(lv)
	var out := c
	var n := 0
	var r := PleaBook.rule("ring_m")
	var start := absi(hash(at)) % 12
	for i in 24:
		var ang := TAU * float((start + (i % 12) * 5) % 12) / 12.0
		var p := c + Vector3(cos(ang), 0.0, sin(ang)) * (r if i < 12 else r * 1.5)
		if _clear(lv, res, p, c):
			if n == k:
				out = p
				break
			n += 1
	out.y = float((lv.get(&"world") as Object).call(&"ground_y_at", out.x, out.z))
	if _near(lv, c):
		_spots[key] = out
	return out


static func _near(lv: Node, at: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _near_q111(lv, at)
	ValleyLife.QE("valley_pleas._near", _qt)
	return _qr


static func _near_q111(lv: Node, at: Vector3) -> bool:
	var p := lv.get(&"player_actor") as Node3D
	return p != null and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < LAID_OUT_M


static func _residents(lv: Node) -> ValleyResidents:
	var _qt := ValleyLife.QB()
	var _qr: ValleyResidents = _residents_q111(lv)
	ValleyLife.QE("valley_pleas._residents", _qt)
	return _qr


static func _residents_q111(lv: Node) -> ValleyResidents:
	var ai: Variant = lv.get(&"ai_director")
	return (ai as Object).get(&"residents") as ValleyResidents if ai is Object and is_instance_valid(ai) else null


## Dry, level, nothing built on it, and a straight step from the anchor.
static func _clear(lv: Node, res: ValleyResidents, p: Vector3, from: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _clear_q111(lv, res, p, from)
	ValleyLife.QE("valley_pleas._clear", _qt)
	return _qr


static func _clear_q111(lv: Node, res: ValleyResidents, p: Vector3, from: Vector3) -> bool:
	var w: Object = lv.get(&"world")
	var ls: Object = w.get(&"landscape")
	if ls != null and ((ls.call(&"_query_river_info", p.x, p.z) as Vector2).x < 2.0 or not bool(ls.call(&"_is_building_clear", p.x, p.z))):
		return false
	var y := float(w.call(&"ground_y_at", p.x, p.z))
	if absf(y - float(w.call(&"ground_y_at", from.x, from.z))) > 1.2:
		return false
	var q := Vector2(p.x, p.z)
	if WalkRound.outside(q).distance_to(q) > 0.05 or (res != null and res.nav != null and res.nav.box_index_at(q, 0.7) >= 0):
		return false
	for a: Variant in StoryEngine.anchors().keys():
		var o := ValleyStories.anchor_pos(String(a))
		if Vector2(o.x, o.z).distance_to(q) < 3.2:
			return false
	var body := lv.get(&"player_actor") as CollisionObject3D
	if body != null and body.is_inside_tree():
		var sp := body.get_world_3d().direct_space_state
		var rq := PhysicsRayQueryParameters3D.create(Vector3(from.x, y + 1.0, from.z), Vector3(p.x, y + 1.0, p.z))
		rq.exclude = [body.get_rid()]
		if not sp.intersect_ray(rq).is_empty():
			return false
		var sh := SphereShape3D.new()
		sh.radius = 0.5
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = sh
		sq.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, y + 1.2, p.z))
		sq.exclude = [body.get_rid()]
		if not sp.intersect_shape(sq, 1).is_empty():
			return false
	return true


## Where `role` of `run` stands. Kept with the run (whole centimetres), so nobody moves when another run ends.
func spot(lv: Node, run: Dictionary, role: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = spot_q111(lv, run, role)
	ValleyLife.QE("valley_pleas.spot", _qt)
	return _qr


func spot_q111(lv: Node, run: Dictionary, role: String) -> Vector3:
	var p: Dictionary = run["people"][role]
	if not p.has("cm"):
		var def: Dictionary = PleaBook.run_def(run)["people"][role]
		var out := Vector3.INF
		if def.has("near"):
			var o := spot(lv, run, String(def["near"]))
			var c := ValleyStories.anchor_pos(String(p["at"]))
			var side := Vector3(-(c.z - o.z), 0.0, c.x - o.x).normalized() * NEAR_STEP_M
			for v: Vector3 in [side, -side, (o - c).normalized() * NEAR_STEP_M]:
				if out == Vector3.INF and _clear(lv, _residents(lv), o + v, o):
					out = o + v
			if out == Vector3.INF:
				out = o + side
		else:
			var taken := {}
			for r: Dictionary in book(lv).runs(_slot(lv)).values():
				for x: String in (r["people"] as Dictionary):
					var xp: Dictionary = r["people"][x]
					if xp.has("cm") and String(r["state"]) in ["open", "asked"]:
						taken["%s:%s" % [xp["cm"][0], xp["cm"][1]]] = true
			for k in 6:
				out = _by_anchor(lv, String(p["at"]), k)
				if not taken.has("%s:%s" % [roundi(out.x * 100.0), roundi(out.z * 100.0)]):
					break
		if not _near(lv, ValleyStories.anchor_pos(String(p["at"]))):
			return out                                   # about there: exactly where, when he comes near
		p["cm"] = [roundi(out.x * 100.0), roundi(out.z * 100.0)]
	var x := float(p["cm"][0]) / 100.0
	var z := float(p["cm"][1]) / 100.0
	return Vector3(x, float((lv.get(&"world") as Object).call(&"ground_y_at", x, z)), z)


func after_spot(lv: Node, run: Dictionary, a: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = after_spot_q111(lv, run, a)
	ValleyLife.QE("valley_pleas.after_spot", _qt)
	return _qr


func after_spot_q111(lv: Node, run: Dictionary, a: Dictionary) -> Vector3:
	return _by_anchor(lv, String(a["at"]), absi(hash(String(run["qid"]))) % 2)


## One of a notice's people is missing himself by another notice: he stands about for nobody.
static func lost_elsewhere(s: ValleySession, run: Dictionary, role: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = lost_elsewhere_q111(s, run, role)
	ValleyLife.QE("valley_pleas.lost_elsewhere", _qt)
	return _qr


static func lost_elsewhere_q111(s: ValleySession, run: Dictionary, role: String) -> bool:
	return not String(run["scene"]).begins_with("missing") and LostPeople.is_lost(s.chronicle, int(String((run["people"][role] as Dictionary).get("id", "0"))))


## Everybody who stands about now for the local slot: [{qid, role, pos, who, after}].
func spots(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = spots_q111(lv)
	ValleyLife.QE("valley_pleas.spots", _qt)
	return _qr


func spots_q111(lv: Node) -> Array:
	var out: Array = []
	var s := _session(lv)
	var b := book(lv)
	if b == null or PleaBook.planted_nobody or AwayTown.is_away(s) or bool(lv.get(&"_in_dungeon")):
		return out
	var day := _tick(s) / TPD
	for run: Dictionary in b.runs(_slot(lv)).values():
		if String(_fight.get("qid", "")) == String(run["qid"]):
			continue
		for role: String in PleaBook.present(run):
			if lost_elsewhere(s, run, role):
				continue
			if bool((PleaBook.run_def(run)["people"][role] as Dictionary).get("always", false)) or by_day(lv):
				out.append({"qid": run["qid"], "role": role, "pos": spot(lv, run, role), "who": run["people"][role]["name"], "after": false})
		var a := PleaBook.after(run, day)
		if not a.is_empty() and by_day(lv) and not lost_elsewhere(s, run, String(a["who"])):
			out.append({"qid": run["qid"], "role": a["who"], "pos": after_spot(lv, run, a), "who": run["people"][String(a["who"])]["name"], "after": true})
	return out


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q111(lv, pos, _fwd)
	ValleyLife.QE("valley_pleas.interact_candidates", _qt)
	return _qr


func interact_candidates_q111(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	for s: Dictionary in spots(lv):
		var at: Vector3 = s["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= REACH_M * 2.0:
			out.append({"id": "%s%s:%s" % [PREFIX, s["qid"], s["role"]], "qid": s["qid"], "role": s["role"], "who": s["who"], "after": s["after"],
				"pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	return out


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q111(_lv, t)
	ValleyLife.QE("valley_pleas.interact_prompt", _qt)
	return _qr


func interact_prompt_q111(_lv: Node, t: Dictionary) -> String:
	return PleaBook.word("prompt_after" if bool(t.get("after", false)) else "prompt", {"who": t.get("who", "")})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q111(lv, t)
	ValleyLife.QE("valley_pleas.use_interact_target", _qt)
	return _qr


func use_interact_target_q111(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	var run := book(lv).run_of(_slot(lv), String(t.get("qid", "")))
	if run.is_empty():
		return false
	_ctx = {"qid": run["qid"], "role": String(t["role"]), "after": bool(t.get("after", false))}
	_said = ""
	if not _ctx["after"]:
		run["met"] = 1
		book(lv).saw(_slot(lv), String(run["qid"]))
		PleaBook.mark(run, "met_" + String(t["role"]))
	_present(lv)
	return true


# ------------------------------------------------------------------ the card

static func _choice(id: String, text: String, hint := "", enabled := true) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _choice_q111(id, text, hint, enabled)
	ValleyLife.QE("valley_pleas._choice", _qt)
	return _qr


static func _choice_q111(id: String, text: String, hint := "", enabled := true) -> Dictionary:
	return {"id": id, "text": text, "hint": hint, "enabled": enabled}


static func purse(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = purse_q111(lv)
	ValleyLife.QE("valley_pleas.purse", _qt)
	return _qr


static func purse_q111(lv: Node) -> int:
	return maxi(0, ValleyManor.of(_session(lv)).purse_of(_slot(lv)))


func card_spec(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q111(lv)
	ValleyLife.QE("valley_pleas.card_spec", _qt)
	return _qr


func card_spec_q111(lv: Node) -> Dictionary:
	var s := _session(lv)
	var run := book(lv).run_of(_slot(lv), String(_ctx.get("qid", "")))
	var role := String(_ctx.get("role", ""))
	var who := String((run["people"][role] as Dictionary)["name"])
	var facts: Array = [{"k": PleaBook.word("fact_money"), "v": VoiceWords.money(purse(lv))}]
	var choices: Array = []
	if bool(_ctx["after"]):
		var a := PleaBook.after(run, _tick(s) / TPD)
		var body := String(a.get("body", ""))
		for w: Dictionary in a.get("ways", []) if _said == "" else []:
			var cost := int((run["money"] as Dictionary).get(String(w.get("cost", "")), 0))
			var ok := cost <= purse(lv)
			choices.append(_choice(String(w["id"]), PleaBook.fill(run, String(w["label"])), PleaBook.fill(run, String(w["hint"])) + ("" if ok else " " + PleaBook.word("why_cost")), ok))
		if choices.is_empty():
			choices.append(_choice("close", PleaBook.word("close")))
		return {"title": who, "subtitle": PleaBook.word("after_sub", {"title": run["title"]}), "body": _said if _said != "" else body, "facts": facts, "choices": choices, "show_hints": true}
	var days := int((quest(s, String(run["qid"])).get("clock", {}) as Dictionary).get("days_remaining", 0))
	if String(run["state"]) in ["open", "asked"]:
		facts.append({"k": PleaBook.word("fact_time"), "v": PleaBook.word("days_none") if days <= 0 else (PleaBook.word("days_one") if days == 1 else PleaBook.word("days_many", {"n": days}))})
	var text := PleaBook.says(run, role)
	if _said != "":
		text = _said
	if String(run["state"]) == "open":
		choices.append(_choice("take", PleaBook.word("take"), PleaBook.word("take_hint")))
		choices.append(_choice("close", PleaBook.word("later")))
	else:
		if String(run["state"]) == "asked":
			for w: Dictionary in PleaBook.ways(run, role, purse(lv)):
				choices.append(_choice(String(w["id"]), String(w["label"]), String(w["hint"]), bool(w["enabled"])))
		choices.append(_choice("close", PleaBook.word("leave")))
	return {"title": who, "subtitle": String(run["title"]), "body": text, "facts": facts, "choices": choices, "show_hints": true}


func _present(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_present_q111(lv)
	ValleyLife.QE("valley_pleas._present", _qt)


func _present_q111(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "PleasCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	_card.present(card_spec(lv))
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _close(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_close_q111(lv)
	ValleyLife.QE("valley_pleas._close", _qt)


func _close_q111(lv: Node) -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_leave_word(lv)
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", false)


func _on_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q111()
	ValleyLife.QE("valley_pleas._on_dismissed", _qt)


func _on_dismissed_q111() -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv != null:
		_leave_word(lv)


## The card is gone, by its button or by Esc: a word of a week later that asks nothing of him is said.
func _leave_word(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_leave_word_q111(lv)
	ValleyLife.QE("valley_pleas._leave_word", _qt)


func _leave_word_q111(lv: Node) -> void:
	if bool(_ctx.get("after", false)) and book(lv) != null:
		var run := book(lv).run_of(_slot(lv), String(_ctx["qid"]))
		if String(run.get("state", "")) == "ended" and (_said != "" or (PleaBook.after(run, _tick(_session(lv)) / TPD).get("ways", []) as Array).is_empty()):
			_heard_out(lv, run)
	_ctx = {}


func _on_card_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q111(id)
	ValleyLife.QE("valley_pleas._on_card_choice", _qt)


func _on_card_choice_q111(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv != null:
		choose(lv, id)


## One choice of the open card for the local slot (its buttons call this). {ok, why, end}
func choose(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q111(lv, id)
	ValleyLife.QE("valley_pleas.choose", _qt)
	return _qr


func choose_q111(lv: Node, id: String) -> Dictionary:
	if id == "close" or _ctx.is_empty():
		_close(lv)
		return {"ok": true}
	var s := _session(lv)
	var run := book(lv).run_of(_slot(lv), String(_ctx["qid"]))
	if run.is_empty():
		_close(lv)
		return {"ok": false, "why": "gone"}
	if bool(_ctx["after"]):
		last = _answer(lv, s, run, id)
	elif id == "take":
		var r := s.quest_board.accept(_slot(lv), String(run["qid"]))
		last = {"ok": bool(r.get("ok", false)), "way": "take"}
		sync(lv)
	else:
		last = _take(lv, s, run, id)
	if _card != null and is_instance_valid(_card) and not _ctx.is_empty():
		_present(lv)
	return last


## One way taken before the person he stands with.
func _take(lv: Node, s: ValleySession, run: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _take_q111(lv, s, run, id)
	ValleyLife.QE("valley_pleas._take", _qt)
	return _qr


func _take_q111(lv: Node, s: ValleySession, run: Dictionary, id: String) -> Dictionary:
	var slot := _slot(lv)
	var open: Array = PleaBook.ways(run, String(_ctx["role"]), purse(lv)).filter(func(w: Dictionary) -> bool: return String(w["id"]) == id and bool(w["enabled"]))
	if String(run["state"]) != "asked" or open.is_empty():
		return {"ok": false, "why": "shut"}
	var w := PleaBook.way(run, id)
	if w.has("fight"):
		return _draw_on(lv, run, w)
	var cost := int((run["money"] as Dictionary).get(String(w.get("cost", "")), 0))
	var pay := int((run["money"] as Dictionary).get(String(w.get("pay", "")), 0))
	if cost > 0 and not ValleyManor.of(s).purse_move(slot, -cost):
		return {"ok": false, "why": "cost"}
	for m: String in w.get("marks", []):
		PleaBook.mark(run, m)
	_said = PleaBook.fill(run, String(w["text"]))
	log.append({"day": _tick(s) / TPD, "qid": run["qid"], "what": "way", "scene": run["scene"], "way": id})
	if w.has("people"):
		_town_sees(lv, s, run, String(w["people"]), {})
	if w.has("end"):
		_end(lv, s, run, String(w["end"]), pay)
	if w.has("hours"):
		_hours_pass(lv, int(w["hours"]))
	return {"ok": true, "way": id, "end": String(w.get("end", "")), "paid": cost, "got": pay}


## The hours the work takes, by the one way time passes on purpose. (They held the sky at the hour they ended with, and it stood
## still from there on.)
static func _hours_pass(lv: Node, hours: int) -> void:
	var _qt := ValleyLife.QB()
	_hours_pass_q111(lv, hours)
	ValleyLife.QE("valley_pleas._hours_pass", _qt)


static func _hours_pass_q111(lv: Node, hours: int) -> void:
	if lv.get(&"living_clock") is LivingClock:
		ValleyOrientation.pass_minutes(lv, hours * 60)


## The matter ends his way: his journal, the Chronicle, the town's memory, the board, the purse.
func _end(lv: Node, s: ValleySession, run: Dictionary, end: String, pay: int) -> void:
	var _qt := ValleyLife.QB()
	_end_q111(lv, s, run, end, pay)
	ValleyLife.QE("valley_pleas._end", _qt)


func _end_q111(lv: Node, s: ValleySession, run: Dictionary, end: String, pay: int) -> void:
	var slot := _slot(lv)
	var qid := String(run["qid"])
	var day := _tick(s) / TPD
	var q := quest(s, qid)
	var e := PleaBook.close(run, end, day, s.world_seed)
	if pay > 0:
		ValleyManor.of(s).purse_move(slot, pay)
	s.quest_log.complete_quest(slot, qid, _tick(s), String(run["sum"]), [], true, slot)
	var chron := String(e.get("chron", ""))
	if q.has("subject_ids") and chron != "":
		var opts := _chron_opts(q, run, e)
		if chron == "escort_caravan":
			var cart := _cart_of(s, q)
			if cart == 0:                                # the cart stands at home by the Chronicle: its load is what comes in
				opts.erase("chronicle")
				s.quest_director.deed_deliver_goods(s.chronicle, slot, int(run["place"]), String(q.get("good_theme_id", "grain")), 400, s.quest_log)
			opts["caravan_id"] = cart
		_town_sees(lv, s, run, String(e.get("people", "")), opts)
	else:
		_town_sees(lv, s, run, String(e.get("people", "")), {})
		var dk := String(e.get("dk", {"settle_debt": "TRADE", "mediate_feud": "MEDIATE", "rescue_missing": "RESCUE", "escort_caravan": "ESCORT", "kill_bandit_captain": "KILL"}.get(chron, "")))
		var target := String((run["people"].get(String(e.get("target", "")), {}) as Dictionary).get("id", "0")).to_int()
		var vs := ValleyLife.of(lv).provider(ValleyStories.NAME) as ValleyStories
		if vs != null and ValleyStories.DK.has(dk):
			vs._deed(lv, int(ValleyStories.DK[dk]), target)
	if not q.has("subject_ids") and s.quest_board.density != null:
		s.quest_board.density.resolve_quest_branch(slot, qid, String(e.get("m5", "")))
	s.quest_board.answered(qid, String(run["title"]), int(run["place"]), String(run["sum"]))
	log.append({"day": day, "qid": qid, "what": "ended", "scene": run["scene"], "variant": run["variant"], "end": end, "pay": pay})


## What the Chronicle is told of end `e` of its own quest `q`.
static func _chron_opts(q: Dictionary, run: Dictionary, e: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _chron_opts_q111(q, run, e)
	ValleyLife.QE("valley_pleas._chron_opts", _qt)
	return _qr


static func _chron_opts_q111(q: Dictionary, run: Dictionary, e: Dictionary) -> Dictionary:
	var opts := {"chronicle": String(e["chron"]), "sit_id": int(q.get("situation_id", 0)), "settlement_id": int(run["place"])}
	if bool(e.get("quarry", false)) and (q.get("subject_ids", []) as Array).size() > 1:
		opts["target_id"] = int(q["subject_ids"][1])
	return opts


## The Chronicle's cart of a quest about late wagons, while it is on the road; else another bound for the same town, whose
## coming in answers the notice as well (0: there is none).
static func _cart_of(s: ValleySession, q: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _cart_of_q111(s, q)
	ValleyLife.QE("valley_pleas._cart_of", _qt)
	return _qr


static func _cart_of_q111(s: ValleySession, q: Dictionary) -> int:
	var id := int((q["subject_ids"] as Array)[0]) if not (q["subject_ids"] as Array).is_empty() else 0
	var other := 0
	for c: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		var row: Dictionary = c if c is Dictionary else {}
		var to := int(row.get("destination", 0))
		if to == 0:
			continue
		if int(row.get("id", 0)) == id and String(row.get("status", "idle")) != "idle":
			return id
		if other == 0 and to == int(q.get("settlement_id", 0)) and String(row.get("order_token", "")) in ["trade", "return"]:
			other = int(row["id"])
	return other


## What he did, as the town knows it (whoever saw it), with the Chronicle's own deed when `more` names one.
func _town_sees(lv: Node, s: ValleySession, run: Dictionary, kind: String, more: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_town_sees_q111(lv, s, run, kind, more)
	ValleyLife.QE("valley_pleas._town_sees", _qt)


func _town_sees_q111(lv: Node, s: ValleySession, run: Dictionary, kind: String, more: Dictionary) -> void:
	if kind == "" and not more.has("chronicle"):
		return
	var dp: Variant = lv.get(&"deeds_presenter")
	var eyes: Array = (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter and is_instance_valid(dp) else []
	var opts := {"pos": (lv.get(&"player_actor") as Node3D).global_position, "observers": eyes, "magnitude": 0.8, "subkind": "plea"}
	if kind == "Kill":
		opts["flags"] = PeopleEnums.DF_SELF_DEFENCE
	opts.merge(more)
	if kind == "":
		kind = "Trade"
		opts["observers"] = []
	s.deeds.record(_slot(lv), StringName(kind), opts)
	if String(run.get("scene", "")) != "" and more.has("chronicle"):
		s.sync_all()


## A week later: `id` answers the one who came to him.
func _answer(lv: Node, s: ValleySession, run: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _answer_q111(lv, s, run, id)
	ValleyLife.QE("valley_pleas._answer", _qt)
	return _qr


func _answer_q111(lv: Node, s: ValleySession, run: Dictionary, id: String) -> Dictionary:
	for w: Dictionary in PleaBook.after(run, _tick(s) / TPD).get("ways", []):
		if String(w["id"]) != id:
			continue
		var cost := int((run["money"] as Dictionary).get(String(w.get("cost", "")), 0))
		if cost > 0 and not ValleyManor.of(s).purse_move(_slot(lv), -cost):
			return {"ok": false, "why": "cost"}
		_said = PleaBook.fill(run, String(w["text"]))
		_town_sees(lv, s, run, String(w.get("people", "")), {})
		log.append({"day": _tick(s) / TPD, "qid": run["qid"], "what": "answered", "way": id})
		return {"ok": true, "way": id, "paid": cost}
	return {"ok": false, "why": "none"}


func _heard_out(lv: Node, run: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_heard_out_q111(lv, run)
	ValleyLife.QE("valley_pleas._heard_out", _qt)


func _heard_out_q111(lv: Node, run: Dictionary) -> void:
	var s := _session(lv)
	var a := PleaBook.after(run, _tick(s) / TPD)
	if int(a.get("give", 0)) > 0:
		ValleyManor.of(s).purse_move(_slot(lv), int(a["give"]))
	log.append({"day": _tick(s) / TPD, "qid": run["qid"], "what": "after", "who": a.get("who", ""), "end": run["end"], "text": a.get("body", "")})
	run["state"] = "said"


# ------------------------------------------------------------------ a fight

func _draw_on(lv: Node, run: Dictionary, w: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _draw_on_q111(lv, run, w)
	ValleyLife.QE("valley_pleas._draw_on", _qt)
	return _qr


func _draw_on_q111(lv: Node, run: Dictionary, w: Dictionary) -> Dictionary:
	var enc: Object = lv.get(&"combat_encounters")
	if enc == null or not is_instance_valid(enc):
		return {"ok": false, "why": "nobody"}
	var f: Dictionary = w["fight"]
	var role := String(f["name"])
	var at := spot(lv, run, role)
	var fid := "plea_%s_%d" % [String(run["qid"]), Time.get_ticks_msec() % 100000]
	var spec := {"id": fid, "display_name": String(run["people"][role]["name"]), "kind": "bandit", "faction": "plea", "role": &"bandit", "gear_kit": &"outlaw", "archetype": "falchion",
		"material_tier": "iron", "shield_kind": "", "armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh", "hp": FIGHT_HP, "poise": 30.0,  # theme-lint: ok (combat spec keys and material tier ids)
		"attack_damage": FIGHT_DAMAGE, "attack_poise": 12.0, "windup_sec": 0.55, "active_sec": 0.15, "recover_sec": 0.55, "guard_break": false, "move_speed": 3.0, "hostile": true,
		"pos": at, "patrol_points": [at], "person_seed": absi(hash(String(run["people"][role]["name"]))) % 1000003, "loot_index": 0, "with_trail": false, "side": "b", "brain_id": "bandit_cleaver"}
	var fr: Dictionary = enc.call(&"spawn_battle_fighter", spec)
	if fr.is_empty():
		return {"ok": false, "why": "nobody"}
	fr["aggro"] = true
	fr["state"] = "chase"
	_fight = {"qid": run["qid"], "end": String(f["won"]), "fid": fid, "at": at, "fall": lv.get(&"last_defeat")}
	_close(lv)
	return {"ok": true, "way": String(w["id"]), "fid": fid}


func fight_id() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = fight_id_q111()
	ValleyLife.QE("valley_pleas.fight_id", _qt)
	return _qr


func fight_id_q111() -> String:
	return String(_fight.get("fid", ""))


func _watch_fight(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_watch_fight_q111(lv)
	ValleyLife.QE("valley_pleas._watch_fight", _qt)


func _watch_fight_q111(lv: Node) -> void:
	if _fight.is_empty():
		return
	var enc: Object = lv.get(&"combat_encounters")
	var run := book(lv).run_of(_slot(lv), String(_fight["qid"]))
	if enc == null or not is_instance_valid(enc) or String(run.get("state", "")) != "asked":
		_fight = {}
		return
	var st: Dictionary = enc.call(&"get_target_status", String(_fight["fid"]))
	var won := not st.is_empty() and not bool(st.get("alive", true))
	var body := lv.get(&"player_actor") as Node3D
	var gone := st.is_empty() or (body != null and body.global_position.distance_to(_fight["at"]) > FIGHT_GIVE_UP_M)
	var downed := not is_same(lv.get(&"last_defeat"), _fight["fall"])
	if not (won or gone or downed):
		return
	var end := String(_fight["end"])
	if not won:
		enc.call(&"remove_battle_fighter", String(_fight["fid"]))
	_fight = {}
	if won:
		_end(lv, _session(lv), run, end, int((run["money"] as Dictionary).get("pay", 0)))
	ValleyFirstHour.tell(lv, (PleaBook.word("fight_won") + " " + String(run["sum"])) if won else PleaBook.word("fight_lost"), "story")


# ------------------------------------------------------------------ bodies (visuals on only)

func _sync_bodies(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_sync_bodies_q111(lv)
	ValleyLife.QE("valley_pleas._sync_bodies", _qt)


func _sync_bodies_q111(lv: Node) -> void:
	var enc: Object = lv.get(&"combat_encounters")
	if not StandIns.shown() or enc == null or not is_instance_valid(enc) or not bool(enc.get(&"visuals_built")):
		return
	var sp := spots(lv)
	var sig := ""
	for s: Dictionary in sp:
		sig += "%s:%s:%s|" % [s["qid"], s["role"], s["after"]]
	if sig == _body_sig and _bodies != null and is_instance_valid(_bodies):
		return
	_body_sig = sig
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	_bodies = StandIns.make(lv, "PleaBodies%d" % (Time.get_ticks_msec() % 100000))
	for s: Dictionary in sp:
		var run := book(lv).run_of(_slot(lv), String(s["qid"]))
		var def: Dictionary = PleaBook.run_def(run)["people"][String(s["role"])]
		var at := StandIns.low_ground(lv.get(&"world"), s["pos"])
		var c := ValleyStories.anchor_pos(String(run["people"][String(s["role"])]["at"]))
		var look := {"person_seed": absi(hash(String(s["who"]))) % 1000003 + 1}
		for k: String in (def.get("look", {}) as Dictionary):
			look[k] = StringName(String(def["look"][k]))
		_bodies.person("%s:%s" % [s["qid"], s["role"]], look, at, StandIns.yaw_to(at, c), StringName(String(def.get("pose", "idle_look"))))
		if def.has("prop") and not bool(s["after"]):
			_bodies.prop(String(def["prop"]), StandIns.low_ground(lv.get(&"world"), at + (at - c).normalized() * 1.8, 0.6), StandIns.yaw_to(at, c) + 1.2, true)
