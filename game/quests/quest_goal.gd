extends RefCounted
## Where the tracked quest leads now: the one answer the compass, the sign in the world and the map all draw.
##   tracked(lv, slot)  the quest the goal line speaks of: a great line's meeting that is due, else the one pinned in the
##                      journal (a story's only while the guided road is over), else the guided road's step,
##                      else the first open quest. {} when there is none.
##   goal(lv, slot)     {key, title, pos (world), person, way} or {} when that quest has no one place now (ask around,
##                      wait for an answer, a matter in a town nobody can walk to): no mark is better than a false one.
##                      `person`: pos is a living body and moves with it. `way`: "" the place itself, "out" the way up
##                      out of the dungeon the hero is in, when the goal is above ground.
##   pin(lv, slot)      the player's own mark from the map, or {}.
## Read from the world when asked; only the stall he was sent to is remembered, while it is kept: a load, a new tracked quest or a finished step show at once.
## Per player slot; no singletons.

const LineT := preload("res://quests/orientation/orientation_line.gd")
const Where := preload("res://quests/quest_where.gd")
const STORY_PREFIX := "story:"
const CAPTAIN := "bandit_cleaver"
const STRAW_MAN := "dummy_mail"          # the middle one of the three: one mark, whichever he strikes


static func _log(lv: Node) -> PlayerQuestLog:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _log:23")
	return (s as Object).get(&"quest_log") as PlayerQuestLog if s is Object else null


static func _line(lv: Node) -> OrientationLine:
	var zzt := Time.get_ticks_usec()
	var o := lv.get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _line:28")
	return o.line() if o != null else null


static func tracked(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ql := _log(lv)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:33")
	if ql == null or not ql.has_slot(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:35")
	var due := ValleyStories.due_quest(lv, slot)           # a great line's meeting he has agreed to: somebody stands there and waits
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:36")
	var e := ql.get_entry(slot, due if due != "" else ql.get_pinned_quest_id(slot))
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:37")
	var l := _line(lv)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:38")
	var waits := due == "" and String(e.get("quest_id", "")).begins_with(STORY_PREFIX) and l != null and l.is_active(slot)   # days off: the road goes on meanwhile
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:39")
	if String(e.get("status", "")) == "active" and not waits:
		return e
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:41")
	if l != null and l.is_active(slot):
		e = ql.get_entry(slot, LineT.QUEST_PREFIX + l.current_step_id(slot))
		if not e.is_empty():
			return e
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:45")
	for q: Dictionary in ql.get_entries(slot, "active"):
		return q
	zzt = LoadTrace.zz(zzt, "quest_goal.gd tracked:47")
	return {}


static func goal(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := tracked(lv, slot)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd goal:52")
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd goal:53")
	var hero: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd goal:54")
	if e.is_empty() or not is_instance_valid(w) or not is_instance_valid(hero):
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd goal:56")
	var at := place(lv, slot, e)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd goal:57")
	if at.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd goal:59")
	var p: Vector3 = at["pos"]
	zzt = LoadTrace.zz(zzt, "quest_goal.gd goal:60")
	var out := {"key": String(e["quest_id"]), "title": String(e.get("title", "")), "pos": p, "person": bool(at.get("person", false)),
		"tall": float(at.get("tall", 0.0)), "way": ""}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd goal:62")
	return _from_here(w as ValleyWorld, hero as Node3D, out)


## What is to be known before he sets out to whoever the tracked quest leads to: that they sleep, and till when. "" while they are up.
static func sleeps(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var e := tracked(lv, slot)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd sleeps:68")
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd sleeps:69")
	if e.is_empty() or not is_instance_valid(w):
		return ""
	zzt = LoadTrace.zz(zzt, "quest_goal.gd sleeps:71")
	var who: Dictionary = place(lv, slot, e).get("who", {})
	zzt = LoadTrace.zz(zzt, "quest_goal.gd sleeps:72")
	if not bool(who.get("asleep", false)):
		return ""
	zzt = LoadTrace.zz(zzt, "quest_goal.gd sleeps:74")
	return UiPanelModel.shared_strings().tr_key("hud.goal.asleep", {"who": String(who["name"]).get_slice(" ", 0), "until": int(who["until"])})


## A place that asks for him while he follows nothing (ValleyStories: a lead's first meeting).
static func lead(lv: Node, at: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd lead:80")
	var hero: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd lead:81")
	if not is_instance_valid(w) or not is_instance_valid(hero):
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd lead:83")
	var p: Dictionary = _at(w as ValleyWorld, at)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd lead:84")
	return _from_here(w as ValleyWorld, hero as Node3D, {"key": "lead", "title": "", "pos": p["pos"], "person": false, "tall": 0.0, "way": ""})


## Below ground, or in another level than the goal's, the mark is the way out.
static func _from_here(w: ValleyWorld, hero: Node3D, out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var level := ValleyWorld.dungeon_slot_at(hero.global_position)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _from_here:90")
	if level >= 0 and ValleyWorld.dungeon_slot_at(out["pos"]) != level:
		out["pos"] = w.dungeon_entry(level).origin
		out["person"] = false
		out["way"] = "out"
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _from_here:94")
	return out


## The place a journal entry names, {pos, person?}, or {}.
static func place(lv: Node, slot: int, e: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var qid := String(e.get("quest_id", ""))
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:100")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:101")
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:102")
	if qid.begins_with(LineT.QUEST_PREFIX):
		return _step_place(lv, slot, qid.trim_prefix(LineT.QUEST_PREFIX))
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:104")
	if qid.begins_with(STORY_PREFIX):
		var se := StoryEngine.of(s)
		for m: Dictionary in (se.meetings(slot) if se != null else []):
			if String(m["line"]) == qid.trim_prefix(STORY_PREFIX) and String(m["at"]) != "":
				return _at(w, ValleyStories.anchor_pos(String(m["at"])))
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:110")
	var mine := Where.of(lv, slot, e)              # pleas, residents' errands, one person's work, grain by cart, the watch's shift
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:111")
	if mine.has("at"):
		return mine["at"]
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:113")
	var sid := int(e.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:114")
	if sid != 0 and s.get(&"valley_map") != null and sid != int((s.get(&"valley_map") as ValleyMap).hub_settlement_id()):
		var q := _quest(s, qid)
		var t := SettlementReasons.target(s, sid, int(q.get("giver_id", 0)))       # {} when the country is not walked
		if t.is_empty():
			return {}
		var at := _at(w, t["pos"])
		var cr := SettlementCrowd.of_world(w)
		var who := cr.whereabouts(sid, int(q.get("giver_id", 0))) if cr != null and int(q.get("giver_id", 0)) != 0 else {}
		if not who.is_empty():                       # lane N: himself where he goes, his door while he is within
			at["who"] = who
			var a := cr.agent(String(who["key"]))
			if a != null and a.drawn:
				at.merge({"pos": a.pos, "person": true, "tall": a.rig.height if a.rig != null else 1.7}, true)
		return at
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:128")
	if ValleyErrands.is_errand_quest(qid):
		var board: Variant = s.get(&"quest_board")
		var errands: ValleyErrands = (board as Object).call(&"errand_book") if board is Object else null      # theme-lint: ok (a method's name)
		if errands != null and not errands.goal_met(slot, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX)):
			var st := _stall(lv, slot)
			if not st.is_empty():
				return st                              # else the board: no stall is kept
		return _at(w, ValleyDeeds.NOTICE_BOARD_POS)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:136")
	match String(e.get("situation_kind", "")):
		"shortage":
			return _at(w, ValleyDeeds.GRANARY_POS)
		"threat":
			return _foe(lv, [CAPTAIN])
	zzt = LoadTrace.zz(zzt, "quest_goal.gd place:141")
	return _resident(lv, String(e.get("giver_name", "")))


static func _quest(s: Object, qid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var qd: Variant = s.get(&"quest_director")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _quest:146")
	var q: Dictionary = (qd as Object).call(&"get_quest", qid) if qd is Object else {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _quest:147")
	var board: Variant = s.get(&"quest_board")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _quest:148")
	var dens: Variant = (board as Object).get(&"density") if board is Object else null
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _quest:149")
	if q.is_empty() and dens is Object:
		q = ((dens as Object).get(&"beat_engine") as Object).call(&"get_quest", qid)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _quest:151")
	return q


## The guided day: each step's own place, and where a step has several, the one that is still to do.
static func _step_place(lv: Node, slot: int, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := lv.get(&"world") as ValleyWorld
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _step_place:157")
	var l := _line(lv)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _step_place:158")
	match String(LineT.step_def(sid).get("place", "")):
		"flagon":
			var d := FlagonDoor.of(lv).entry()
			if d.get("door") is Vector3:
				return _at(w, d["door"])
		"market":
			if l != null and l.count(slot, sid, "bought") < 1:
				var st := _stall(lv, slot)
				if not st.is_empty():
					return st
			return _at(w, ValleyDeeds.NOTICE_BOARD_POS)
		"yard":
			if l != null and l.next_lesson(slot) in LineT.ON_STRAW and not planted_nearest:
				var straw := _foe(lv, [STRAW_MAN])
				if not straw.is_empty():
					straw["person"] = false
					return straw
			var al := _foe(lv, [ValleyOrientation.DUELIST_ID])
			if not al.is_empty():
				return al
		"crag":
			var f := _foe(lv, ValleyOrientation.CRAG_OUTLAWS)
			return f if not f.is_empty() else _at(w, w.watchtower_pos)
		"stable":
			var m: Object = ValleyMounts.of(lv)
			if m != null:
				return _at(w, m.call(&"stable_anchor"))
		"barrow":                             # theme-lint: ok (a place id of orientation.json)
			return _at(w, w.barrow_pos)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _step_place:187")
	return _at(w, l.place_pos(String(LineT.step_def(sid).get("place", "")))) if l != null else {}


## A fixed place, on its ground.
static func _at(w: ValleyWorld, p: Vector3) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not p.is_finite():
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _at:194")
	return {"pos": p if not is_zero_approx(p.y) else Vector3(p.x, w.ground_y_at(p.x, p.z), p.z)}


## The nearest of these fighters still on his feet and there.
static func _foe(lv: Node, ids: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _foe:200")
	if not is_instance_valid(ce):
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _foe:202")
	var hero := (lv.get(&"player_actor") as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _foe:203")
	var best := {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _foe:204")
	for id: String in ids:
		var t: Dictionary = (ce as Object).call(&"get_target_status", id)
		if t.is_empty() or not bool(t["alive"]) or not bool(t["present"]):
			continue
		if best.is_empty() or hero.distance_squared_to(t["pos"]) < hero.distance_squared_to(best["pos"]):
			best = {"pos": t["pos"], "person": true, "tall": float(t["figure_m"])}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _foe:210")
	return best


static func _residents(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _residents:215")
	return (ai as Object).get(&"residents") as ValleyResidents if is_instance_valid(ai) else null


## Someone of the town by the name the quest gives; {} when he is out of the valley or nobody the town knows.
static func _resident(lv: Node, nm: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _resident:221")
	if r == null or nm.strip_edges() == "":
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _resident:223")
	for a: ValleyResidents.Agent in r.agents:
		if a.speaker == nm and a.phase != ValleyResidents.PH_AWAY:
			return {"pos": a.pos, "person": true, "tall": (a.rig.height if a.rig != null else 1.7) * (0.74 if a.seated else 1.0)}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _resident:226")
	return {}


## Planted fault for the tests: the rule as it was, the nearest stall, kept or not.
static var planted_nearest := false
const LOOK_FRAMES := 30          # the stalls are looked over again after so many frames, not in every one


## The stalls whose keeper stands behind the counter now, by the same rule as the interact key: [index]. None while the
## stalls are packed away for a siege.
static func kept_stalls(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:238")
	if not (s is Object) or not ((s as Object).get(&"deeds") is Object) or ValleySiegeLook.stalls_shut(s as Object):
		return []
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:240")
	var f := Engine.get_process_frames()
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:241")
	var seen: Dictionary = lv.get_meta(&"goal_stalls_seen", {})
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:242")
	if not seen.is_empty() and f - int(seen["at"]) < LOOK_FRAMES:
		return seen["kept"]
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:244")
	var dp := lv.call(&"_deeds_presenter") as ValleyDeedsPresenter
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:245")
	var folk := dp.observers()
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:246")
	var kept: Array = []
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:247")
	for i in _fronts(lv).size():
		if ValleyPeople.stall_keeper_near(((s as Object).get(&"deeds") as Object).call(&"ensure"), folk, _fronts(lv)[i], ValleyDeedsPresenter.KEEPER_REACH_M) != 0:
			kept.append(i)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:250")
	lv.set_meta(&"goal_stalls_seen", {"at": f, "kept": kept})
	zzt = LoadTrace.zz(zzt, "quest_goal.gd kept_stalls:251")
	return kept


static func _fronts(lv: Node) -> PackedVector3Array:
	var zzt := Time.get_ticks_usec()
	var out := PackedVector3Array()
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _fronts:256")
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _fronts:257")
	var places: Variant = r.get(&"places") if r != null else null
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _fronts:258")
	if places is Object and bool((places as Object).call(&"has_anchor", "market", "stall_front")):
		for i in int((places as Object).call(&"anchor_count", "market", "stall_front")):
			var f: Vector2 = (places as Object).call(&"anchor", "market", "stall_front", i)
			out.append(Vector3(f.x, 0.0, f.y))
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _fronts:262")
	return out


## The front of a market stall that is kept now: the nearest to him when he sets out, and the same one for as long as it is
## kept, so the mark does not hop from stall to stall as he walks. {} when nobody stands behind any counter.
static func _stall(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fronts := _fronts(lv)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _stall:269")
	var kept: Array = range(fronts.size()) if planted_nearest else kept_stalls(lv)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _stall:270")
	if kept.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _stall:272")
	var held: Dictionary = lv.get_meta(&"goal_stall", {})
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _stall:273")
	var best := int(held.get(slot, -1))
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _stall:274")
	if planted_nearest or not kept.has(best):
		var hero := (lv.get(&"player_actor") as Node3D).global_position
		best = int(kept[0])
		for i: int in kept:
			if Vector2(fronts[i].x - hero.x, fronts[i].z - hero.z).length_squared() < Vector2(fronts[best].x - hero.x, fronts[best].z - hero.z).length_squared():
				best = i
		held[slot] = best
		lv.set_meta(&"goal_stall", held)
	zzt = LoadTrace.zz(zzt, "quest_goal.gd _stall:282")
	return _at(lv.get(&"world") as ValleyWorld, fronts[best])


static func pin(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd pin:287")
	var mk := MapKnowledge.of(s as Object) if s is Object else null
	zzt = LoadTrace.zz(zzt, "quest_goal.gd pin:288")
	if mk == null or not mk.has_slot(slot) or (mk.slot(slot)["pins"] as Array).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd pin:290")
	var hero: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "quest_goal.gd pin:291")
	if is_instance_valid(hero) and ValleyWorld.in_dungeon((hero as Node3D).global_position):
		return {}
	zzt = LoadTrace.zz(zzt, "quest_goal.gd pin:293")
	var row: Dictionary = (mk.slot(slot)["pins"] as Array).back()
	zzt = LoadTrace.zz(zzt, "quest_goal.gd pin:294")
	return {"id": int(row["id"]), "title": String(row["label"]), "pos": _at(lv.get(&"world") as ValleyWorld, Vector3(float(row["pos"][0]), 0.0, float(row["pos"][1])))["pos"]}
