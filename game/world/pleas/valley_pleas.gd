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
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as ValleySession if lv != null else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


static func _tick(s: ValleySession) -> int:
	var zzt := Time.get_ticks_usec()
	return int(s.chronicle.call(&"get_tick"))


static func book(lv: Node) -> PleaBook:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd book:54")
	return PleaBook.of(s) if s != null else null


## By day they stand about; the lost and the robbed have nowhere to go.
static func _hour(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	return WildEncounters.hour_of(lv)


static func by_day(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return _hour(lv) >= PleaBook.rule("from_hour") and _hour(lv) < PleaBook.rule("to_hour")


# ------------------------------------------------------------------ the days

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd on_valley_tick:70")
	_poll_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd on_valley_tick:71")
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
		_sync_bodies(lv)
		_call_out(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd on_valley_tick:76")
	_watch_fight(lv)


## Brings the runs up to the board and the journal: a new notice of this town has its people, a quest that others ended lets them
## go, the journal and the map say who is next.
func sync(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:83")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:84")
	if b == null or s.chronicle == null or s.quest_board == null or s.quest_log == null or PleaBook.planted_nobody or AwayTown.is_away(s):
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:86")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:87")
	var rs := b.runs(slot)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:88")
	var day := _tick(s) / TPD
	# The board is read when something can have changed on it: the Chronicle's hour, a quest more or less, a journal entry.
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:90")
	var dn: Object = s.quest_board.density
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:91")
	var sig := [_tick(s), s.quest_director._quests.size(), hash(dn.beat_engine._quests.values().map(func(q: Dictionary) -> String: return String(q["state"]))) if dn != null else 0,
		rs.size(), s.quest_log.get_entries(slot, "active").size(), b.get_instance_id(), slot]
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:93")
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
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd sync:109")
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
	var zzt := Time.get_ticks_usec()
	var st := WildPlacesStore.of(s)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd den_cleared:136")
	var ns: Dictionary = st.nests.get(DEN_ID, {}) if st != null else {}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd den_cleared:137")
	return not ns.is_empty() and float(ns.get("n", 0.0)) <= 0.0


## The wolves of a notice are those of the den in the deepwood. When it is emptied while the notice hangs, the Chronicle hears of
## it; whoever had given his word has kept it. (A den that was empty before is no answer to it: they come from elsewhere.)
func _watch_den(lv: Node, s: ValleySession, run: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if not den_cleared(s):
		run["den"] = 1
	elif int(run.get("den", 0)) == 1:
		run["den"] = 0
		if String(run["state"]) == "asked":
			_end(lv, s, run, "other", 0)
		else:
			_town_sees(lv, s, run, "Rescue", _chron_opts(quest(s, String(run["qid"])), run, (PleaBook.run_def(run)["ends"] as Dictionary)["other"]))


static func quest(s: ValleySession, qid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var q := s.quest_director.get_quest(qid)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd quest:155")
	if q.is_empty() and s.quest_board.density != null:
		q = s.quest_board.density.beat_engine.get_quest(qid)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd quest:157")
	return q


static func _ctx_of(s: ValleySession, q: Dictionary, day: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"seed": s.world_seed, "day": day, "names": {"giver": _bare(String(q.get("giver_name", "")), q)}, "ids": {"giver": int(q.get("giver_id", 0))}, "subkind": 0,
		"origin": String(q.get("origin_name", "")), "goal": String(q.get("goal_name", "")), "good": String(q.get("good_name", "")), "item": "", "place": String(q.get("settlement_name", "")),
		"urgency": float((q.get("clock", {}) as Dictionary).get("urgency", 0.4))}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _ctx_of:164")
	var subs: Array = q.get("subject_names", [])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _ctx_of:165")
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
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _ctx_of:179")
	return out


## "Alden of Belorgard" is Alden to Belorgard.
static func _bare(nm: String, q: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return nm.trim_suffix(" of " + String(q.get("settlement_name", "")))


# ------------------------------------------------------------------ what he left to others

## He reads the board (ValleyDeedsPresenter.open_board) or is offered work in a talk: these he has seen.
static func saw(session: Object, slot: int, rows: Array) -> void:
	var zzt := Time.get_ticks_usec()
	var b := PleaBook.of(session)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd saw:192")
	for n: Dictionary in rows if b != null else []:
		b.saw(slot, String(n.get("quest_id", "")))


## ValleyTalk._decorate: whoever he speaks with first that day has heard how it ended.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv: Node = talk.get(&"host") as Node if talk != null else null
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:199")
	var vl := ValleyLife.of(lv) if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:200")
	var vp := vl.provider(NAME) as ValleyPleas if vl != null else null
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:201")
	if vp == null or not opening or bool(out.get("closed", false)) or OneVoice.spoken(out) or AwayTown.is_away(_session(lv)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:203")
	var day := _tick(_session(lv)) / TPD
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:204")
	var w := book(lv).left_word(_slot(lv), day)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:205")
	if w.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:207")
	var lines: Array = out.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:208")
	lines.append({"who": npc, "text": String(w["text"]), "kind": "pleas"})
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:209")
	out["lines"] = lines
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:210")
	vp._say_left(lv, w, day, "talk", String(talk.get(&"talking_key")))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd talk_decorate:211")
	return out


func _say_left(lv: Node, w: Dictionary, day: int, way_of: String, who: String) -> void:
	var zzt := Time.get_ticks_usec()
	book(lv).left_told(_slot(lv), day)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _say_left:216")
	log.append({"day": day, "qid": w["qid"], "what": "left", "how": w["how"], "ended": w["day"], "by": way_of, "who": who, "text": w["text"] if way_of == "talk" else w["short"]})


## He has spoken with nobody since: the day after, one who passes him says it, short.
func _call_out(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _call_out:222")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _call_out:223")
	var res := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _call_out:224")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _call_out:225")
	if b == null or res == null or res.gate == null or body == null or not by_day(lv) or _hour(lv) < PleaBook.rule("left_call_hour") or AwayTown.is_away(s) or bool(lv.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _call_out:227")
	var day := _tick(s) / TPD
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _call_out:228")
	var w := b.left_word(_slot(lv), day, true)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _call_out:229")
	if w.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _call_out:231")
	for a: ValleyResidents.Agent in res.agents:
		if a.speaker == "" or a.age == "child" or not (a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK]) or a.pos.distance_to(body.global_position) > CALL_M:
			continue
		if res.gate.say(a.speaker, String(w["short"]), {"speaker_pos": a.pos, "listener_pos": body.global_position, "head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7}):
			_say_left(lv, w, day, "passing", a.key)
			return


# ------------------------------------------------------------------ the way to them

func _way_there(lv: Node, s: ValleySession, slot: int, run: Dictionary, day: int) -> void:
	var zzt := Time.get_ticks_usec()
	var mk := MapKnowledge.of(s)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:243")
	var qid := String(run["qid"])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:244")
	var id := PREFIX + qid
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:245")
	var st := String(run["state"])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:246")
	var a := PleaBook.after(run, day) if st == "ended" else {}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:247")
	var who := ""
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:248")
	var at := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:249")
	var words := ""
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:250")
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
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:273")
	var m := mk.mark_of(slot, id)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:274")
	if at == Vector3.INF:
		if not m.is_empty() and String(m.get("state", "")) != "faded":
			mk.confirm(slot, id, "faded", "", _tick(s))
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _way_there:278")
	if m.is_empty() or String(m.get("state", "")) == "faded" or String(m.get("words", "")) != words or (m.get("pos", []) as Array) != [roundi(at.x), roundi(at.z)]:
		mk.mark(slot, {"id": id, "kind": "story", "pos": at, "words": words, "source": NAME, "state": "known", "tick": _tick(s)})


## Where the HUD's goal line points when it names one of these (ValleyStories._wayfind asks): INF when it does not.
static func goal_point(lv: Node, goal: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var vp := ValleyLife.of(lv).provider(NAME) as ValleyPleas
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd goal_point:285")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd goal_point:286")
	if vp == null or b == null or goal == "":
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd goal_point:288")
	for run: Dictionary in b.runs(_slot(lv)).values():
		if String(run["state"]) != "asked":
			continue
		var g := PleaBook.goal(run)
		if not g.is_empty() and goal.begins_with(String(run["people"][String(g["who"])]["name"]) + ", "):
			return vp.spot(lv, run, String(g["who"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd goal_point:294")
	return Vector3.INF


## Open ground a few steps from one of the great stories' places (each walked to by test_story_anchor_reach), clear of the one
## who may be standing there: the k-th such spot round it.
func _by_anchor(lv: Node, at: String, k: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var key := "%s:%d" % [at, k]
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:301")
	if _spots.has(key):
		return _spots[key]
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:303")
	var c := ValleyStories.anchor_pos(at)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:304")
	var res := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:305")
	var out := c
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:306")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:307")
	var r := PleaBook.rule("ring_m")
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:308")
	var start := absi(hash(at)) % 12
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:309")
	for i in 24:
		var ang := TAU * float((start + (i % 12) * 5) % 12) / 12.0
		var p := c + Vector3(cos(ang), 0.0, sin(ang)) * (r if i < 12 else r * 1.5)
		if _clear(lv, res, p, c):
			if n == k:
				out = p
				break
			n += 1
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:317")
	out.y = float((lv.get(&"world") as Object).call(&"ground_y_at", out.x, out.z))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:318")
	if _near(lv, c):
		_spots[key] = out
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _by_anchor:320")
	return out


static func _near(lv: Node, at: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _near:325")
	return p != null and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < LAID_OUT_M


static func _residents(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _residents:330")
	return (ai as Object).get(&"residents") as ValleyResidents if ai is Object and is_instance_valid(ai) else null


## Dry, level, nothing built on it, and a straight step from the anchor.
static func _clear(lv: Node, res: ValleyResidents, p: Vector3, from: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:336")
	var ls: Object = w.get(&"landscape")
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:337")
	if ls != null and ((ls.call(&"_query_river_info", p.x, p.z) as Vector2).x < 2.0 or not bool(ls.call(&"_is_building_clear", p.x, p.z))):
		return false
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:339")
	var y := float(w.call(&"ground_y_at", p.x, p.z))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:340")
	if absf(y - float(w.call(&"ground_y_at", from.x, from.z))) > 1.2:
		return false
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:342")
	var q := Vector2(p.x, p.z)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:343")
	if WalkRound.outside(q).distance_to(q) > 0.05 or (res != null and res.nav != null and res.nav.box_index_at(q, 0.7) >= 0):
		return false
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:345")
	for a: Variant in StoryEngine.anchors().keys():
		var o := ValleyStories.anchor_pos(String(a))
		if Vector2(o.x, o.z).distance_to(q) < 3.2:
			return false
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:349")
	var body := lv.get(&"player_actor") as CollisionObject3D
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:350")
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
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _clear:364")
	return true


## Where `role` of `run` stands. Kept with the run (whole centimetres), so nobody moves when another run ends.
func spot(lv: Node, run: Dictionary, role: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = run["people"][role]
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spot:370")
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
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spot:396")
	var x := float(p["cm"][0]) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spot:397")
	var z := float(p["cm"][1]) / 100.0
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spot:398")
	return Vector3(x, float((lv.get(&"world") as Object).call(&"ground_y_at", x, z)), z)


func after_spot(lv: Node, run: Dictionary, a: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return _by_anchor(lv, String(a["at"]), absi(hash(String(run["qid"]))) % 2)


## Everybody who stands about now for the local slot: [{qid, role, pos, who, after}].
func spots(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spots:408")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spots:409")
	var b := book(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spots:410")
	if b == null or PleaBook.planted_nobody or AwayTown.is_away(s) or bool(lv.get(&"_in_dungeon")):
		return out
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spots:412")
	var day := _tick(s) / TPD
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spots:413")
	for run: Dictionary in b.runs(_slot(lv)).values():
		if String(_fight.get("qid", "")) == String(run["qid"]):
			continue
		for role: String in PleaBook.present(run):
			if bool((PleaBook.run_def(run)["people"][role] as Dictionary).get("always", false)) or by_day(lv):
				out.append({"qid": run["qid"], "role": role, "pos": spot(lv, run, role), "who": run["people"][role]["name"], "after": false})
		var a := PleaBook.after(run, day)
		if not a.is_empty() and by_day(lv):
			out.append({"qid": run["qid"], "role": a["who"], "pos": after_spot(lv, run, a), "who": run["people"][String(a["who"])]["name"], "after": true})
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd spots:422")
	return out


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd interact_candidates:429")
	for s: Dictionary in spots(lv):
		var at: Vector3 = s["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= REACH_M * 2.0:
			out.append({"id": "%s%s:%s" % [PREFIX, s["qid"], s["role"]], "qid": s["qid"], "role": s["role"], "who": s["who"], "after": s["after"],
				"pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true})
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd interact_candidates:434")
	return out


func interact_prompt(_lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return PleaBook.word("prompt_after" if bool(t.get("after", false)) else "prompt", {"who": t.get("who", "")})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd use_interact_target:443")
	var run := book(lv).run_of(_slot(lv), String(t.get("qid", "")))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd use_interact_target:444")
	if run.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd use_interact_target:446")
	_ctx = {"qid": run["qid"], "role": String(t["role"]), "after": bool(t.get("after", false))}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd use_interact_target:447")
	_said = ""
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd use_interact_target:448")
	if not _ctx["after"]:
		run["met"] = 1
		book(lv).saw(_slot(lv), String(run["qid"]))
		PleaBook.mark(run, "met_" + String(t["role"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd use_interact_target:452")
	_present(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd use_interact_target:453")
	return true


# ------------------------------------------------------------------ the card

static func _choice(id: String, text: String, hint := "", enabled := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": id, "text": text, "hint": hint, "enabled": enabled}


static func purse(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(0, ValleyManor.of(_session(lv)).purse_of(_slot(lv)))


func card_spec(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:468")
	var run := book(lv).run_of(_slot(lv), String(_ctx.get("qid", "")))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:469")
	var role := String(_ctx.get("role", ""))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:470")
	var who := String((run["people"][role] as Dictionary)["name"])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:471")
	var facts: Array = [{"k": PleaBook.word("fact_money"), "v": VoiceWords.money(purse(lv))}]
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:472")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:473")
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
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:483")
	var days := int((quest(s, String(run["qid"])).get("clock", {}) as Dictionary).get("days_remaining", 0))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:484")
	if String(run["state"]) in ["open", "asked"]:
		facts.append({"k": PleaBook.word("fact_time"), "v": PleaBook.word("days_none") if days <= 0 else (PleaBook.word("days_one") if days == 1 else PleaBook.word("days_many", {"n": days}))})
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:486")
	var text := PleaBook.says(run, role)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:487")
	if _said != "":
		text = _said
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:489")
	if String(run["state"]) == "open":
		choices.append(_choice("take", PleaBook.word("take"), PleaBook.word("take_hint")))
		choices.append(_choice("close", PleaBook.word("later")))
	else:
		if String(run["state"]) == "asked":
			for w: Dictionary in PleaBook.ways(run, role, purse(lv)):
				choices.append(_choice(String(w["id"]), String(w["label"]), String(w["hint"]), bool(w["enabled"])))
		choices.append(_choice("close", PleaBook.word("leave")))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd card_spec:497")
	return {"title": who, "subtitle": String(run["title"]), "body": text, "facts": facts, "choices": choices, "show_hints": true}


func _present(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "PleasCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _present:507")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _present:508")
	_card.present(card_spec(lv))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _present:509")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _close(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _close:516")
	_leave_word(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _close:517")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", false)


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _on_dismissed:523")
	if lv != null:
		_leave_word(lv)


## The card is gone, by its button or by Esc: a word of a week later that asks nothing of him is said.
func _leave_word(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if bool(_ctx.get("after", false)) and book(lv) != null:
		var run := book(lv).run_of(_slot(lv), String(_ctx["qid"]))
		if String(run.get("state", "")) == "ended" and (_said != "" or (PleaBook.after(run, _tick(_session(lv)) / TPD).get("ways", []) as Array).is_empty()):
			_heard_out(lv, run)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _leave_word:533")
	_ctx = {}


func _on_card_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _on_card_choice:538")
	if lv != null:
		choose(lv, id)


## One choice of the open card for the local slot (its buttons call this). {ok, why, end}
func choose(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if id == "close" or _ctx.is_empty():
		_close(lv)
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd choose:547")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd choose:548")
	var run := book(lv).run_of(_slot(lv), String(_ctx["qid"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd choose:549")
	if run.is_empty():
		_close(lv)
		return {"ok": false, "why": "gone"}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd choose:552")
	if bool(_ctx["after"]):
		last = _answer(lv, s, run, id)
	elif id == "take":
		var r := s.quest_board.accept(_slot(lv), String(run["qid"]))
		last = {"ok": bool(r.get("ok", false)), "way": "take"}
		sync(lv)
	else:
		last = _take(lv, s, run, id)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd choose:560")
	if _card != null and is_instance_valid(_card) and not _ctx.is_empty():
		_present(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd choose:562")
	return last


## One way taken before the person he stands with.
func _take(lv: Node, s: ValleySession, run: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:568")
	var open: Array = PleaBook.ways(run, String(_ctx["role"]), purse(lv)).filter(func(w: Dictionary) -> bool: return String(w["id"]) == id and bool(w["enabled"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:569")
	if String(run["state"]) != "asked" or open.is_empty():
		return {"ok": false, "why": "shut"}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:571")
	var w := PleaBook.way(run, id)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:572")
	if w.has("fight"):
		return _draw_on(lv, run, w)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:574")
	var cost := int((run["money"] as Dictionary).get(String(w.get("cost", "")), 0))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:575")
	var pay := int((run["money"] as Dictionary).get(String(w.get("pay", "")), 0))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:576")
	if cost > 0 and not ValleyManor.of(s).purse_move(slot, -cost):
		return {"ok": false, "why": "cost"}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:578")
	for m: String in w.get("marks", []):
		PleaBook.mark(run, m)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:580")
	_said = PleaBook.fill(run, String(w["text"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:581")
	log.append({"day": _tick(s) / TPD, "qid": run["qid"], "what": "way", "scene": run["scene"], "way": id})
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:582")
	if w.has("people"):
		_town_sees(lv, s, run, String(w["people"]), {})
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:584")
	if w.has("end"):
		_end(lv, s, run, String(w["end"]), pay)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:586")
	if w.has("hours"):
		_hours_pass(lv, int(w["hours"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _take:588")
	return {"ok": true, "way": id, "end": String(w.get("end", "")), "paid": cost, "got": pay}


## The hours the work takes, by the one way time passes on purpose. (They held the sky at the hour they ended with, and it stood
## still from there on.)
static func _hours_pass(lv: Node, hours: int) -> void:
	var zzt := Time.get_ticks_usec()
	if lv.get(&"living_clock") is LivingClock:
		ValleyOrientation.pass_minutes(lv, hours * 60)


## The matter ends his way: his journal, the Chronicle, the town's memory, the board, the purse.
func _end(lv: Node, s: ValleySession, run: Dictionary, end: String, pay: int) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:601")
	var qid := String(run["qid"])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:602")
	var day := _tick(s) / TPD
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:603")
	var q := quest(s, qid)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:604")
	var e := PleaBook.close(run, end, day, s.world_seed)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:605")
	if pay > 0:
		ValleyManor.of(s).purse_move(slot, pay)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:607")
	s.quest_log.complete_quest(slot, qid, _tick(s), String(run["sum"]), [], true, slot)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:608")
	var chron := String(e.get("chron", ""))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:609")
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
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:625")
	if not q.has("subject_ids") and s.quest_board.density != null:
		s.quest_board.density.resolve_quest_branch(slot, qid, String(e.get("m5", "")))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:627")
	s.quest_board.answered(qid, String(run["title"]), int(run["place"]), String(run["sum"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _end:628")
	log.append({"day": day, "qid": qid, "what": "ended", "scene": run["scene"], "variant": run["variant"], "end": end, "pay": pay})


## What the Chronicle is told of end `e` of its own quest `q`.
static func _chron_opts(q: Dictionary, run: Dictionary, e: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var opts := {"chronicle": String(e["chron"]), "sit_id": int(q.get("situation_id", 0)), "settlement_id": int(run["place"])}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _chron_opts:634")
	if bool(e.get("quarry", false)) and (q.get("subject_ids", []) as Array).size() > 1:
		opts["target_id"] = int(q["subject_ids"][1])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _chron_opts:636")
	return opts


## The Chronicle's cart of a quest about late wagons, while it is on the road; else another bound for the same town, whose
## coming in answers the notice as well (0: there is none).
static func _cart_of(s: ValleySession, q: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var id := int((q["subject_ids"] as Array)[0]) if not (q["subject_ids"] as Array).is_empty() else 0
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _cart_of:643")
	var other := 0
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _cart_of:644")
	for c: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		var row: Dictionary = c if c is Dictionary else {}
		var to := int(row.get("destination", 0))
		if to == 0:
			continue
		if int(row.get("id", 0)) == id and String(row.get("status", "idle")) != "idle":
			return id
		if other == 0 and to == int(q.get("settlement_id", 0)) and String(row.get("order_token", "")) in ["trade", "return"]:
			other = int(row["id"])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _cart_of:653")
	return other


## What he did, as the town knows it (whoever saw it), with the Chronicle's own deed when `more` names one.
func _town_sees(lv: Node, s: ValleySession, run: Dictionary, kind: String, more: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if kind == "" and not more.has("chronicle"):
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _town_sees:660")
	var dp: Variant = lv.get(&"deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _town_sees:661")
	var eyes: Array = (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter and is_instance_valid(dp) else []
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _town_sees:662")
	var opts := {"pos": (lv.get(&"player_actor") as Node3D).global_position, "observers": eyes, "magnitude": 0.8, "subkind": "plea"}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _town_sees:663")
	if kind == "Kill":
		opts["flags"] = PeopleEnums.DF_SELF_DEFENCE
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _town_sees:665")
	opts.merge(more)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _town_sees:666")
	if kind == "":
		kind = "Trade"
		opts["observers"] = []
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _town_sees:669")
	s.deeds.record(_slot(lv), StringName(kind), opts)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _town_sees:670")
	if String(run.get("scene", "")) != "" and more.has("chronicle"):
		s.sync_all()


## A week later: `id` answers the one who came to him.
func _answer(lv: Node, s: ValleySession, run: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _answer:686")
	return {"ok": false, "why": "none"}


func _heard_out(lv: Node, run: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _heard_out:691")
	var a := PleaBook.after(run, _tick(s) / TPD)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _heard_out:692")
	if int(a.get("give", 0)) > 0:
		ValleyManor.of(s).purse_move(_slot(lv), int(a["give"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _heard_out:694")
	log.append({"day": _tick(s) / TPD, "qid": run["qid"], "what": "after", "who": a.get("who", ""), "end": run["end"], "text": a.get("body", "")})
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _heard_out:695")
	run["state"] = "said"


# ------------------------------------------------------------------ a fight

func _draw_on(lv: Node, run: Dictionary, w: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var enc: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:702")
	if enc == null or not is_instance_valid(enc):
		return {"ok": false, "why": "nobody"}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:704")
	var f: Dictionary = w["fight"]
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:705")
	var role := String(f["name"])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:706")
	var at := spot(lv, run, role)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:707")
	var fid := "plea_%s_%d" % [String(run["qid"]), Time.get_ticks_msec() % 100000]
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:708")
	var spec := {"id": fid, "display_name": String(run["people"][role]["name"]), "kind": "bandit", "faction": "plea", "role": &"bandit", "gear_kit": &"outlaw", "archetype": "falchion",
		"material_tier": "iron", "shield_kind": "", "armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh", "hp": FIGHT_HP, "poise": 30.0,  # theme-lint: ok (combat spec keys and material tier ids)
		"attack_damage": FIGHT_DAMAGE, "attack_poise": 12.0, "windup_sec": 0.55, "active_sec": 0.15, "recover_sec": 0.55, "guard_break": false, "move_speed": 3.0, "hostile": true,
		"pos": at, "patrol_points": [at], "person_seed": absi(hash(String(run["people"][role]["name"]))) % 1000003, "loot_index": 0, "with_trail": false, "side": "b", "brain_id": "bandit_cleaver"}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:712")
	var fr: Dictionary = enc.call(&"spawn_battle_fighter", spec)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:713")
	if fr.is_empty():
		return {"ok": false, "why": "nobody"}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:715")
	fr["aggro"] = true
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:716")
	fr["state"] = "chase"
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:717")
	_fight = {"qid": run["qid"], "end": String(f["won"]), "fid": fid, "at": at, "fall": lv.get(&"last_defeat")}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:718")
	_close(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _draw_on:719")
	return {"ok": true, "way": String(w["id"]), "fid": fid}


func fight_id() -> String:
	var zzt := Time.get_ticks_usec()
	return String(_fight.get("fid", ""))


func _watch_fight(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _fight.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:729")
	var enc: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:730")
	var run := book(lv).run_of(_slot(lv), String(_fight["qid"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:731")
	if enc == null or not is_instance_valid(enc) or String(run.get("state", "")) != "asked":
		_fight = {}
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:734")
	var st: Dictionary = enc.call(&"get_target_status", String(_fight["fid"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:735")
	var won := not st.is_empty() and not bool(st.get("alive", true))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:736")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:737")
	var gone := st.is_empty() or (body != null and body.global_position.distance_to(_fight["at"]) > FIGHT_GIVE_UP_M)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:738")
	var downed := not is_same(lv.get(&"last_defeat"), _fight["fall"])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:739")
	if not (won or gone or downed):
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:741")
	var end := String(_fight["end"])
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:742")
	if not won:
		enc.call(&"remove_battle_fighter", String(_fight["fid"]))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:744")
	_fight = {}
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:745")
	if won:
		_end(lv, _session(lv), run, end, int((run["money"] as Dictionary).get("pay", 0)))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _watch_fight:747")
	ValleyFirstHour.tell(lv, (PleaBook.word("fight_won") + " " + String(run["sum"])) if won else PleaBook.word("fight_lost"), "story")


# ------------------------------------------------------------------ bodies (visuals on only)

func _sync_bodies(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var enc: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:754")
	if not StandIns.shown() or enc == null or not is_instance_valid(enc) or not bool(enc.get(&"visuals_built")):
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:756")
	var sp := spots(lv)
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:757")
	var sig := ""
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:758")
	for s: Dictionary in sp:
		sig += "%s:%s:%s|" % [s["qid"], s["role"], s["after"]]
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:760")
	if sig == _body_sig and _bodies != null and is_instance_valid(_bodies):
		return
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:762")
	_body_sig = sig
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:763")
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:765")
	_bodies = StandIns.make(lv, "PleaBodies%d" % (Time.get_ticks_msec() % 100000))
	zzt = LoadTrace.zz(zzt, "valley_pleas.gd _sync_bodies:766")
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
