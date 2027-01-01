extends RefCounted
## Where the tracked quest leads now: the one answer the compass, the sign in the world and the map all draw.
##   tracked(lv, slot)  the quest the goal line speaks of: a great line's meeting that is due, else the one pinned in the
##                      journal (a story's only while the guided road is over), else the guided road's step,
##                      else the first open quest. {} when there is none.
##   goal(lv, slot)     {key, title, pos (world), person, way} or {} when that quest has no one place now (ask around,
##                      wait for an answer, a matter in a town nobody can walk to): no mark is better than a false one.
##                      `person`: pos is a living body and moves with it. `way`: "" the place itself, "out" the way up
##                      out of the dungeon the hero is in, when the goal is above ground.
##   given(lv, slot)    a word given that stands in no journal (the caller of his past, his master's work of the day), when the goal
##                      line speaks of it: the mark is that one's, never another errand's
##   pin(lv, slot)      the player's own mark from the map, or {}; in a dungeon the stone that a riddle he has looked at speaks of.
## Read from the world when asked; only the stall he was sent to is remembered, while it is kept: a load, a new tracked quest or a finished step show at once.
## Per player slot; no singletons.

const LineT := preload("res://quests/orientation/orientation_line.gd")
const RiddleMemory := preload("res://ui/hud/riddle_memory.gd")
const Where := preload("res://quests/quest_where.gd")
const STORY_PREFIX := "story:"
const CAPTAIN := "bandit_cleaver"
const BY_HAND := "followed_by_hand"       # on a journal entry: he said himself "follow this", so no word given stands before it


static func _log(lv: Node) -> PlayerQuestLog:
	var s: Variant = lv.get(&"session")
	return (s as Object).get(&"quest_log") as PlayerQuestLog if s is Object else null


static func _line(lv: Node) -> OrientationLine:
	var o := lv.get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation
	return o.line() if o != null else null


static func tracked(lv: Node, slot: int) -> Dictionary:
	var ql := _log(lv)
	if ql == null or not ql.has_slot(slot):
		return {}
	var due := ValleyStories.due_quest(lv, slot)           # a great line's meeting he has agreed to: somebody stands there and waits
	var e := ql.get_entry(slot, due if due != "" else ql.get_pinned_quest_id(slot))
	var l := _line(lv)
	var waits := due == "" and String(e.get("quest_id", "")).begins_with(STORY_PREFIX) and l != null and l.is_active(slot)   # days off: the road goes on meanwhile
	if String(e.get("status", "")) == "active" and not waits and not resting_first(lv, slot, e):
		return e
	if l != null and l.is_active(slot) and not l.rests(slot):
		e = ql.get_entry(slot, l.entry_id(slot))
		if not e.is_empty():
			return e
	for q: Dictionary in ql.get_entries(slot, "active"):
		if not resting_first(lv, slot, q):
			return q
	return {}


## The first line's entry, untouched for a week, and not chosen in the journal by his own hand.
static func resting_first(lv: Node, slot: int, e: Dictionary) -> bool:
	var l := _line(lv)
	return l != null and l.rests(slot) and String(e.get("quest_id", "")) == l.entry_id(slot) and not e.has(BY_HAND)


static var planted_any_row := false        # tests: as it was, whatever lane added its row last stood first


## The rows of a talk with what he came for on top (QA AUDIT_14, point 7): those of the quest the goal line speaks of, marked "sent". The
## others keep their order. Every talk ends its rows with this, so that no kind of quest needs a rule of its own.
static func sent_first(lv: Node, slot: int, menu: Array) -> Array:
	if menu.is_empty() or lv == null or planted_any_row:
		return menu
	var keys := row_keys(String(tracked(lv, slot).get("quest_id", "")))
	if keys.is_empty() and ValleyHamlets.to_ask(lv, slot) != "":       # nothing in hand for this one: the goal line sends him to ask anybody here
		keys = row_keys(HamletBook.QUEST + ValleyHamlets.to_ask(lv, slot))
	var his: Array = []
	var rest: Array = []
	for r: Dictionary in menu:
		var id := String(r.get("id", "")) + ":"
		if keys.any(func(k: String) -> bool: return id.begins_with(k)):
			r["sent"] = true
			his.append(r)
		else:
			r.erase("sent")
			rest.append(r)
	return his + rest


const SENT_DEG := 25.0                     # as whoever has a meeting with him in a story (ValleyStories.MEET_FIRST_DEG)
static var planted_as_anybody := false     # tests: as it was, the shop door behind her had the key


## How far the one he was sent to goes before a fixed thing in the same line of his look (InteractPick's bias): she waits in the queue before a shop,
## and the key was the shop's (test_hamlet_board HO6, one time in three). 0 for anybody else.
static func sent_deg(lv: Node, slot: int, key: String) -> float:
	return SENT_DEG if key != "" and not planted_as_anybody and key in sent_to(lv, slot) else 0.0


## The keys of those to whom the followed quest sends him now: of a village's matter or errand, of a resident's errand.
static func sent_to(lv: Node, slot: int) -> Array:
	var e := tracked(lv, slot)
	var qid := String(e.get("quest_id", ""))
	if not qid.begins_with(HamletBook.QUEST):
		return Where.people(lv, slot, e) if not e.is_empty() else []
	var b := HamletBook.of(lv.get(&"session"))
	var small := b.errand_by_quest(slot, qid) if b != null else {}
	if not small.is_empty():
		return [String(small["key"])]
	var run := b.run_by_quest(slot, qid) if b != null else {}
	var who := String(HamletBook.goal(run).get("who", "")) if not run.is_empty() and HamletBook.open(run) else ""
	return [String(run["people"][who]["key"])] if who != "" and (run["people"] as Dictionary).has(who) else []


## With what the ids of the rows begin that belong to the quest `qid`.
static func row_keys(qid: String) -> Array[String]:
	if qid.begins_with(HamletBook.QUEST):
		var h := qid.trim_prefix(HamletBook.QUEST)
		return [ValleyHamlets.DO + h + ":", ValleyHamlets.ASK + h + ":", ValleyHamlets.ERRAND + h + ":"]
	if ValleyErrands.is_errand_quest(qid):
		return [ValleyErrandTalk.PREFIX + "say:" + qid.trim_prefix(ValleyErrands.ERRAND_PREFIX) + ":", "hook:turn_in:"]
	return []


static func _flat2(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Did he choose himself, in the journal, what to follow?
static func by_hand(lv: Node, slot: int) -> bool:
	var ql := _log(lv)
	return ql != null and ql.has_slot(slot) and ql.get_entry(slot, ql.get_pinned_quest_id(slot)).has(BY_HAND)


## A word has just been given: it goes before what he chose earlier, until he chooses again.
static func word_given(lv: Node, slot: int) -> void:
	var ql := _log(lv)
	if ql != null and ql.has_slot(slot):
		ql.accepted_entry(slot, ql.get_pinned_quest_id(slot)).erase(BY_HAND)


## {line, key, pos (INF: no one place now)} of the word given that the goal line speaks of, {} when it speaks of a journal's errand.
## `resting`: also who has work for him today, when nothing else is in hand.
static func given(lv: Node, slot: int, resting := false) -> Dictionary:
	if planted_wordless or ValleyStories.due_quest(lv, slot) != "":
		return {}
	var waits := ValleyOwnLife.waits(lv)           # a life taken over: whoever came to his bed or his door speaks first
	if not waits.is_empty():
		return {"line": UiPanelModel.shared_strings().tr_key("hud.goal.own_life", {"who": String(waits["who"])}), "key": "given:own_life", "pos": waits["at"]}
	var life := ValleyLife.of(lv)
	var tl: Object = life.provider("townlife") if life != null else null
	if tl != null and (resting or not by_hand(lv, slot)):
		var g := TownDuty.goal(tl, lv, resting)
		if g != "":
			return {"line": g, "key": "given:duty", "pos": TownDuty.goal_pos(lv)}
	if resting or by_hand(lv, slot) or String(tracked(lv, slot).get("quest_kind", "")) in [LineT.QUEST_KIND, WaysBook.KIND]:      # (what he has just said yes to)
		return {}
	var k := TownKin.goal(lv)
	return {"line": k, "key": "given:kin", "pos": TownKin.goal_pos(lv)} if k != "" else {}


static func goal(lv: Node, slot: int) -> Dictionary:
	var e := tracked(lv, slot)
	var w: Variant = lv.get(&"world")
	var hero: Variant = lv.get(&"player_actor")
	var beside := WordGiven.cart(lv) if ValleyStories.due_quest(lv, slot) == "" else {}      # cloud W: the line speaks of the cart he walks beside
	if not beside.is_empty() and is_instance_valid(w) and is_instance_valid(hero):
		return _from_here(w as ValleyWorld, hero as Node3D, {"key": "word:beside", "title": "", "pos": beside["pos"], "person": false, "tall": 0.0, "way": ""})
	if is_instance_valid(w) and is_instance_valid(hero):
		var word := given(lv, slot)
		if word.is_empty() and e.is_empty():
			word = given(lv, slot, true)
		if not word.is_empty():
			var spot := _at(w as ValleyWorld, word["pos"])
			return _from_here(w as ValleyWorld, hero as Node3D, {"key": String(word["key"]), "title": "", "pos": spot["pos"], "person": false, "tall": 0.0, "way": ""}) if not spot.is_empty() else {}
	if e.is_empty() or not is_instance_valid(w) or not is_instance_valid(hero):
		return {}
	var at := place(lv, slot, e)
	if at.is_empty():
		return {}
	var p: Vector3 = at["pos"]
	var out := {"key": String(e["quest_id"]), "title": String(e.get("title", "")), "pos": p, "person": bool(at.get("person", false)),
		"tall": float(at.get("tall", 0.0)), "way": ""}
	return _from_here(w as ValleyWorld, hero as Node3D, out)


## What is to be known before he sets out to whoever the tracked quest leads to: that they sleep, and till when. "" while they are up.
static func sleeps(lv: Node, slot: int) -> String:
	var e := tracked(lv, slot)
	var w: Variant = lv.get(&"world")
	if e.is_empty() or not is_instance_valid(w):
		return ""
	var at := place(lv, slot, e)
	if String(at.get("at_home", "")) != "":
		var r := _residents(lv)
		var from := r.out_from(String(at["at_home"])) if r != null else -1
		if from >= 0:
			return UiPanelModel.shared_strings().tr_key("hud.goal.at_home_till", {"who": String(at["at_home"]).get_slice(" ", 0), "from": from})
		return UiPanelModel.shared_strings().tr_key("hud.goal.at_home", {"who": String(at["at_home"]).get_slice(" ", 0)})
	var who: Dictionary = at.get("who", {})
	if not bool(who.get("asleep", false)):
		return ""
	return UiPanelModel.shared_strings().tr_key("hud.goal.asleep", {"who": String(who["name"]).get_slice(" ", 0), "until": int(who["until"])})


## A place that asks for him while he follows nothing (ValleyStories: a lead's first meeting).
static func lead(lv: Node, at: Vector3) -> Dictionary:
	var w: Variant = lv.get(&"world")
	var hero: Variant = lv.get(&"player_actor")
	if not is_instance_valid(w) or not is_instance_valid(hero):
		return {}
	var p: Dictionary = _at(w as ValleyWorld, at)
	return _from_here(w as ValleyWorld, hero as Node3D, {"key": "lead", "title": "", "pos": p["pos"], "person": false, "tall": 0.0, "way": ""})


## Below ground, or in another level than the goal's, the mark is the way out.
static func _from_here(w: ValleyWorld, hero: Node3D, out: Dictionary) -> Dictionary:
	var level := ValleyWorld.dungeon_slot_at(hero.global_position)
	if level >= 0 and ValleyWorld.dungeon_slot_at(out["pos"]) != level:
		out["pos"] = w.dungeon_entry(level).origin
		out["person"] = false
		out["way"] = "out"
	return out


## The place a journal entry names, {pos, person?}, or {}.
static func place(lv: Node, slot: int, e: Dictionary) -> Dictionary:
	var qid := String(e.get("quest_id", ""))
	var s: Object = lv.get(&"session")
	var w := lv.get(&"world") as ValleyWorld
	if qid == LineT.QUEST_PREFIX + WilkinLine.ENTRY_HOWE:
		return _at(w, _line(lv).howe_pos()) if _line(lv) != null else {}
	if qid.begins_with(LineT.QUEST_PREFIX):
		return _step_place(lv, slot)
	if qid.begins_with(STORY_PREFIX):
		var se := StoryEngine.of(s)
		for m: Dictionary in (se.meetings(slot) if se != null else []):
			if String(m["line"]) == qid.trim_prefix(STORY_PREFIX) and String(m["at"]) != "":
				return _at(w, ValleyStories.anchor_pos(String(m["at"])))
		return {}
	var mine := Where.of(lv, slot, e)              # pleas, residents' errands, one person's work, grain by cart, the watch's shift
	if mine.has("at"):
		return mine["at"]
	var sid := int(e.get("settlement_id", 0))
	if ValleyErrands.is_errand_quest(qid) and sid != AwayTown.home_of(s) and TownWorkPlace.country(s, sid):
		return _town_work(lv, slot, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX), sid)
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
	if ValleyErrands.is_errand_quest(qid):
		var board: Variant = s.get(&"quest_board")
		var errands: ValleyErrands = (board as Object).call(&"errand_book") if board is Object else null      # theme-lint: ok (a method's name)
		if errands != null and not errands.goal_met(slot, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX)):
			var good := String((errands.row(qid.trim_prefix(ValleyErrands.ERRAND_PREFIX)).get("goal", {}) as Dictionary).get("good", ""))
			var st := _stall(lv, slot, good)
			if not st.is_empty():
				return st                              # else the board: no stall is kept
			if good != "" and not planted_any_goods:
				return {}                              # nobody sells it at this hour: the line says when, and no mark is better than a false one
		return _at(w, ValleyDeeds.NOTICE_BOARD_POS)
	match String(e.get("situation_kind", "")):
		"shortage":
			return _at(w, ValleyDeeds.GRANARY_POS)
		"threat":
			return _foe(lv, [CAPTAIN])
	return _resident(lv, String(e.get("giver_name", "")))


## The work of a country town's board: the stall that sells what it wants, there or in the town the notice names; then its board.
static func _town_work(lv: Node, slot: int, id: String, sid: int) -> Dictionary:
	var s: Object = lv.get(&"session")
	var errands: ValleyErrands = (s.get(&"quest_board") as Object).call(&"errand_book")      # theme-lint: ok (a method's name)
	var r := errands.row(id)
	if r.is_empty():
		return {}
	var at := TownWorkPlace.board_pos(s, sid)
	if not errands.goal_met(slot, id):
		at = TownWorkPlace.stall_pos(s, int(r.get("from", sid)), String((r["goal"] as Dictionary)["good"]), (lv.get(&"player_actor") as Node3D).global_position)
	return _at(lv.get(&"world") as ValleyWorld, at)


static func _quest(s: Object, qid: String) -> Dictionary:
	var qd: Variant = s.get(&"quest_director")
	var q: Dictionary = (qd as Object).call(&"get_quest", qid) if qd is Object else {}
	var board: Variant = s.get(&"quest_board")
	var dens: Variant = (board as Object).get(&"density") if board is Object else null
	if q.is_empty() and dens is Object:
		q = ((dens as Object).get(&"beat_engine") as Object).call(&"get_quest", qid)
	return q


## Where the first line leads now (WilkinLine.PLACE), and to whom.
static func _step_place(lv: Node, slot: int) -> Dictionary:
	var w := lv.get(&"world") as ValleyWorld
	var l := _line(lv)
	var sid := l.current_step_id(slot) if l != null else ""
	var o := lv.get_node_or_null(ValleyOrientation.NODE_NAME) as ValleyOrientation
	if o != null and o.badly_hurt():                     # the aim says: have it seen to first
		var edyth := _by_key(lv, ValleyNeeds.HEALER_KEY) if o.healer() != "" else {}
		if not edyth.is_empty():
			return edyth
		sid = "flagon"
	if sid == "aldric" and WilkinLine.is_late(ValleyOrientation.visible_minute(lv)):
		if o != null and o.aldric_in() and ValleyOrientation.in_the_flagon(lv):
			var him := _by_key(lv, LineT.ALDRIC)          # the aim says: he is here tonight
			if not him.is_empty():
				return him
		sid = "flagon"                                   # the aim says: sleep first
	match String(WilkinLine.PLACE.get(sid, "")):
		"flagon":
			var marta := _by_key(lv, LineT.MARTA) if FlagonDoor.of(lv).own_hall() and ValleyOrientation.in_the_flagon(lv) else {}
			if not marta.is_empty():
				return marta
			var d := FlagonDoor.of(lv).entry()
			if d.get("door") is Vector3:
				return _at(w, d["door"])
		"yard":
			var al := _foe(lv, [ValleyOrientation.DUELIST_ID])
			if al.is_empty() and sid == "aldric":
				al = _by_key(lv, LineT.ALDRIC)            # on his way there: the mark is where he is
			return al if not al.is_empty() else _at(w, l.place_pos("yard"))
		"crag":
			return _at(w, ValleyWagon.place(lv))         # the wagon, not the nearest of the men who stand about it
		"barrow" when ValleyWilkin.heard_at(lv) != Vector3.INF:      # theme-lint: ok (a place id of orientation.json); he is down there himself, and so is the one he looks for
			return {"pos": ValleyWilkin.heard_at(lv)}
		"barrow":                             # theme-lint: ok (a place id of orientation.json)
			return _at(w, w.barrow_pos)
	return {}


## A fixed place, on its ground.
static func _at(w: ValleyWorld, p: Vector3) -> Dictionary:
	if not p.is_finite():
		return {}
	return {"pos": p if not is_zero_approx(p.y) else Vector3(p.x, w.ground_y_at(p.x, p.z), p.z)}


## The nearest of these fighters still on his feet and there.
static func _foe(lv: Node, ids: Array) -> Dictionary:
	var ce: Variant = lv.get(&"combat_encounters")
	if not is_instance_valid(ce):
		return {}
	var hero := (lv.get(&"player_actor") as Node3D).global_position
	var best := {}
	for id: String in ids:
		var t: Dictionary = (ce as Object).call(&"get_target_status", id)
		if t.is_empty() or not bool(t["alive"]) or not bool(t["present"]):
			continue
		if best.is_empty() or hero.distance_squared_to(t["pos"]) < hero.distance_squared_to(best["pos"]):
			best = {"pos": t["pos"], "person": true, "tall": float(t["figure_m"])}
	return best


static func _residents(lv: Node) -> ValleyResidents:
	var ai: Variant = lv.get(&"ai_director")
	return (ai as Object).get(&"residents") as ValleyResidents if is_instance_valid(ai) else null


## Somebody of the town by key, where he stands; {} when he is out of the valley.
static func _by_key(lv: Node, key: String) -> Dictionary:
	var r := _residents(lv)
	var a := r.agent(key) if r != null else null
	if a == null or a.phase == ValleyResidents.PH_AWAY:
		return {}
	return {"pos": a.pos, "person": true, "tall": (a.rig.height if a.rig != null else 1.7) * (0.74 if a.seated else 1.0)}


## Someone of the town by the name the quest gives; {} when he is out of the valley or nobody the town knows.
static func _resident(lv: Node, nm: String) -> Dictionary:
	var r := _residents(lv)
	if r == null or nm.strip_edges() == "":
		return {}
	for a: ValleyResidents.Agent in r.agents:
		if a.speaker == nm and a.phase != ValleyResidents.PH_AWAY:
			return {"pos": a.pos, "person": true, "tall": (a.rig.height if a.rig != null else 1.7) * (0.74 if a.seated else 1.0)}
	return {}


static var planted_any_goods := false    # tests: as it was, any kept stall for any good
static var planted_wordless := false     # tests: as it was, the compass knew nothing of a word given
## Planted fault for the tests: the rule as it was, the nearest stall, kept or not.
static var planted_nearest := false
const LOOK_FRAMES := 30          # the stalls are looked over again after so many frames, not in every one


## The stalls whose keeper stands behind the counter now, by the same rule as the interact key: [index]. None while the
## stalls are packed away for a siege.
static func kept_stalls(lv: Node) -> Array:
	var s: Variant = lv.get(&"session")
	if not (s is Object) or not ((s as Object).get(&"deeds") is Object) or ValleySiegeLook.stalls_shut(s as Object):
		return []
	var f := Engine.get_process_frames()
	var seen: Dictionary = lv.get_meta(&"goal_stalls_seen", {})
	if not seen.is_empty() and f - int(seen["at"]) < LOOK_FRAMES:
		return seen["kept"]
	var dp := lv.call(&"_deeds_presenter") as ValleyDeedsPresenter
	var folk := dp.observers()
	var kept: Array = []
	for i in _fronts(lv).size():
		if ValleyPeople.stall_keeper_near(((s as Object).get(&"deeds") as Object).call(&"ensure"), folk, _fronts(lv)[i], ValleyDeedsPresenter.KEEPER_REACH_M) != 0:
			kept.append(i)
	lv.set_meta(&"goal_stalls_seen", {"at": f, "kept": kept})
	return kept


static func _fronts(lv: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	var r := _residents(lv)
	var places: Variant = r.get(&"places") if r != null else null
	if places is Object and bool((places as Object).call(&"has_anchor", "market", "stall_front")):
		for i in int((places as Object).call(&"anchor_count", "market", "stall_front")):
			var f: Vector2 = (places as Object).call(&"anchor", "market", "stall_front", i)
			out.append(Vector3(f.x, 0.0, f.y))
	return out


## The front of a market stall that is kept now: the nearest to him when he sets out, and the same one for as long as it is
## kept, so the mark does not hop from stall to stall as he walks. {} when nobody stands behind any counter.
## `good`: only a stall that sells it (S32: the mark led him who was to buy iron to a counter with grain, timber and stone).
static func _stall(lv: Node, slot: int, good := "") -> Dictionary:
	var fronts := _fronts(lv)
	var kept: Array = range(fronts.size()) if planted_nearest else kept_stalls(lv)
	if good != "" and not planted_nearest and not planted_any_goods:
		var dp := lv.call(&"_deeds_presenter") as ValleyDeedsPresenter
		kept = kept.filter(func(i: int) -> bool: return dp.goods_at(i).has(good))
	if kept.is_empty():
		return {}
	var held: Dictionary = lv.get_meta(&"goal_stall", {})
	var best := int(held.get(slot, -1))
	if planted_nearest or not kept.has(best):
		var hero := (lv.get(&"player_actor") as Node3D).global_position
		best = int(kept[0])
		for i: int in kept:
			if Vector2(fronts[i].x - hero.x, fronts[i].z - hero.z).length_squared() < Vector2(fronts[best].x - hero.x, fronts[best].z - hero.z).length_squared():
				best = i
		held[slot] = best
		lv.set_meta(&"goal_stall", held)
	return _at(lv.get(&"world") as ValleyWorld, fronts[best])


static func pin(lv: Node, slot: int) -> Dictionary:
	var who: Variant = lv.get(&"player_actor")
	if is_instance_valid(who) and ValleyWorld.dungeon_slot_at((who as Node3D).global_position) > 0:      # below, the stone a riddle he has looked at speaks of
		return RiddleMemory.pin(lv, slot)
	var s: Variant = lv.get(&"session")
	var mk := MapKnowledge.of(s as Object) if s is Object else null
	if mk == null or not mk.has_slot(slot) or (mk.slot(slot)["pins"] as Array).is_empty():
		return {}
	var hero: Variant = lv.get(&"player_actor")
	if is_instance_valid(hero) and ValleyWorld.in_dungeon((hero as Node3D).global_position):
		return {}
	var row: Dictionary = (mk.slot(slot)["pins"] as Array).back()
	return {"id": int(row["id"]), "title": String(row["label"]), "pos": _at(lv.get(&"world") as ValleyWorld, Vector3(float(row["pos"][0]), 0.0, float(row["pos"][1])))["pos"]}
