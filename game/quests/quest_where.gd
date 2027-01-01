extends RefCounted
## Where the present step of a quest of cloud MQ's is: the people's pleas, the residents' errands, the work one person gives,
## grain for another town, the shift promised to the watch (lead, 23 December: every quest says where its step is, so that the
## compass can point there; a step with no place says so on purpose). QuestGoal.place asks here first.
##   of(lv, slot, e)   {} when the journal entry `e` is none of these (QuestGoal knows the others);
##                     {"stall": good, "why": "shut"} a kept stall that sells it, QuestGoal.place finds which;
##                     {"at": {pos, person, tall}} its place now; {"at": {}, "why": word} none now, and why:
##                     "away" whoever it is about cannot be met now, "no_way" a town no road leads to,
##                     "shut" nobody sells what it wants at this hour. Whoever is at home
##                     has their own door for a place, and the word "indoors" beside it
##   people(lv, slot, e)  the residents (their keys) an errand's present step can be done with; [] for every other entry
##   why_none(...)     the same word for any entry whose place is empty, "" when nobody can say: the gate's fault
##                     (tests/ui/test_quest_where.gd)
## Reads the world when asked and keeps nothing. Per player slot; no singletons.

const WATCH_PROMISE := "watch_promise_"
const PATROL := "road_patrol"

static var planted_giver := false          # tests: the old rule, whoever gave it
static var planted_no_door := false        # tests: as it was, no mark while they are at home


static func of(lv: Node, slot: int, e: Dictionary) -> Dictionary:
	var s := lv.get(&"session") as ValleySession
	var qid := String(e.get("quest_id", ""))
	if s == null or qid == "" or planted_giver:
		return {}
	var run := PleaBook.of(s).run_of(slot, qid)
	if not run.is_empty() and String(run["state"]) == "asked":
		return _plea(lv, run)
	if qid.begins_with(WaysBook.QUEST):                         # cloud SK: the first lessons
		return ValleyWays.goal_at(lv, slot, qid)
	if ValleyErrands.is_errand_quest(qid):
		return _errand(lv, s, slot, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX))
	for j: Dictionary in WaysDown.jobs():                    # the work under the hills: who asks for it, the door, the thing down there
		if qid == WaysDown.quest_id(String(j["id"])):
			var to := ValleyWaysDown.goal_of(lv, String(j["id"])) if not AwayTown.is_away(s) else Vector3.INF
			if to == Vector3.INF:
				return {"at": {}, "why": "away"}
			return {"at": {"pos": to} if ValleyWorld.in_dungeon(to) else _ground(lv, to)}
	if String(e.get("quest_kind", "")) == ThemeLife.QUEST_KIND:
		return _theme_work(lv, s, slot)
	if qid.begins_with(RoadDen.QUEST):
		var den := RoadDen.quest_at(lv, slot, qid)
		return {"at": _ground(lv, den)} if den != Vector3.INF else {"at": {}, "why": "away"}
	if qid.begins_with(WordGiven.QUEST):
		var kept := WordGiven.quest_at(lv, qid, int(e.get("settlement_id", 0)))
		return {"at": _ground(lv, kept)} if kept != Vector3.INF else {}
	if qid.begins_with(HamletBook.QUEST):
		return ValleyHamlets.quest_at(lv, slot, qid)
	if qid.begins_with(ValleyOwnTasks.PREFIX):
		return ValleyOwnTasks.place(lv, slot, e)
	if qid.begins_with(ValleyLawTasks.PREFIX):
		return TaskKeeper.place(lv, slot, e)
	if qid.begins_with(SiegeWatch.QUEST) and int(e.get("settlement_id", 0)) == int(s.active_settlement_id):      # the serjeant at the works (elsewhere: that town)
		var works := ValleySiege.of(lv).asks.post()
		return {"at": {"pos": works, "person": true, "tall": 1.7}} if works != Vector3.INF else {"at": {}, "why": "away"}
	if qid.begins_with(WATCH_PROMISE):
		var at: Variant = ValleyGroundedProps.use_point_of(lv, PATROL)
		return {"at": {"pos": at}} if at is Vector3 else {}
	match grain_step(s, slot, e):                       # grain for another town: to a stall, then to the carters; on the road it needs nobody
		"buy":
			return {"stall": "grain", "why": "shut"}                    # (QuestGoal knows which is kept; none: nobody sells it at this hour)
		"give":
			return {"at": _ground(lv, ValleyDeeds.GRANARY_POS)}         # the carters load there
		"sent":
			return {"at": {}, "why": "waits"}
	return {}


## The one his business is with next (PleaBook.goal), where they stand or, by night, will stand.
static func _plea(lv: Node, run: Dictionary) -> Dictionary:
	var vp := ValleyLife.of(lv).provider(ValleyPleas.NAME) as ValleyPleas
	var g := PleaBook.goal(run)
	if vp == null or g.is_empty() or AwayTown.is_away(lv.get(&"session")):
		return {}
	var role := String(g["who"])
	var there := ValleyPleas.by_day(lv) or bool((PleaBook.run_def(run)["people"][role] as Dictionary).get("always", false))
	return {"at": {"pos": vp.spot(lv, run, role), "person": there, "tall": 1.7 if there else 0.0}}


static func people(lv: Node, slot: int, e: Dictionary) -> Array:
	var s := lv.get(&"session") as ValleySession
	var qid := String(e.get("quest_id", ""))
	return _keys(s, slot, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX)) if s != null and ValleyErrands.is_errand_quest(qid) else []


static func _errand(lv: Node, s: ValleySession, slot: int, id: String) -> Dictionary:
	var keys := _keys(s, slot, id)
	return _with(lv, keys) if not keys.is_empty() else {}      # none: the board's own, or goods to buy: a stall, then the board (QuestGoal)


static func _keys(s: ValleySession, slot: int, id: String) -> Array:
	var book := s.quest_board.errand_book() if s.quest_board != null else null
	var r := book.row(id) if book != null else {}
	if r.is_empty():
		return []
	if r.has("ways"):
		var st := book.asked_state(slot, id)
		var step: Dictionary = r.get("step", {})
		if not step.is_empty() and not bool(st.get("step", false)):
			return [String(step["at"])]
		return (r["ways"] as Array).map(func(w: Dictionary) -> String: return String(w["at"]))
	if not r.has("giver"):
		return []
	if book.goal_met(slot, id):
		return [String(r["giver"])]
	var tell := String((r["goal"] as Dictionary).get("tell", ""))
	return [tell] if tell != "" else []


const SPOTS_REL := "quests/spots.json"
static var planted_no_spot := false      # tests: as it was, the errand's sentence with a first name in it, and no word of who that is or where


## The errand's sentence with where it leads to now, and the one who is there by their full name: "At the forge: get Garren's whistle back
## from Orin Hartley." A newcomer knows neither the first name nor the place. The sentence alone when nobody can be met now (the line then
## says from when).
static func said(lv: Node, slot: int, id: String, task: String) -> String:
	var s := lv.get(&"session") as ValleySession
	var a := _nearest(lv, _keys(s, slot, id)) if s != null else null
	var doc: Dictionary = ThemeData.table(SPOTS_REL)
	var spot := String((doc.get("zones", {}) as Dictionary).get(a.zone, "")) if a != null else ""
	if spot == "" or planted_no_spot or task == "":
		return task
	var named := task
	if not task.contains(a.speaker):
		for part: String in a.speaker.split(" "):              # "Orin", or "Aldric" of Ser Aldric: whatever the sentence calls them by
			var i := task.find(part)
			if i >= 0 and part.length() > 2:
				named = task.left(i) + a.speaker + task.substr(i + part.length())
				break
	var first := named.get_slice(" ", 0)
	return String(doc["line"]).format({"where": spot.left(1).to_upper() + spot.substr(1), "task": named if a.speaker.split(" ").has(first) else first.to_lower() + named.substr(first.length())})


## The work of a theme's own days: where its good is to be had until he carries enough, then the nearest place it can be ended at.
static func _theme_work(lv: Node, s: ValleySession, slot: int) -> Dictionary:
	var ts := ThemeSites.of(lv)
	var w := ThemeLife.in_hand(s, slot)
	if ts == null or w.is_empty():
		return {}
	var good := "" if ThemeLife.carries(s, slot, w) else String((w["need"] as Dictionary).get("good", ""))
	var hero := (lv.get(&"player_actor") as Node3D).global_position
	var best := Vector3.INF
	for pass_: int in 2:
		for t: Dictionary in ts.sites:
			var id := String(t["id"])
			if not ts.shown(t) or not (String(((t.get("spec", {}) as Dictionary).get("gather", {}) as Dictionary).get("good", "")) == good if good != "" else not ThemeLife.ends_at(s, slot, id).is_empty()):
				continue
			var at := ts.spot_of(t)
			if best == Vector3.INF or at.distance_squared_to(hero) < best.distance_squared_to(hero):
				best = at
		if best != Vector3.INF or good == "":
			break
		good = ""                                          # to be had nowhere here: where it is to be brought
	return {"at": _ground(lv, best)} if best != Vector3.INF else {"at": {}, "why": "away"}


static func _res(lv: Node) -> ValleyResidents:
	var ai: Variant = lv.get(&"ai_director")
	return (ai as Object).get(&"residents") as ValleyResidents if is_instance_valid(ai) else null


## The nearest of these residents who can be met now, null when none can.
static func _nearest(lv: Node, keys: Array) -> ValleyResidents.Agent:
	var res := _res(lv)
	var hero := lv.get(&"player_actor") as Node3D
	var best: ValleyResidents.Agent = null
	for k: String in keys:
		var a := res.agent(k) if res != null else null
		if a != null and not (a.phase in [ValleyResidents.PH_AWAY, ValleyResidents.PH_INDOORS]) and (best == null or a.pos.distance_squared_to(hero.global_position) < best.pos.distance_squared_to(hero.global_position)):
			best = a
	return best


## The same as a place for the mark; when none can be met, the door of the first who is at home, or why not.
static func _with(lv: Node, keys: Array) -> Dictionary:
	var best := _nearest(lv, keys)
	if best != null:
		return {"at": {"pos": best.pos, "person": true, "tall": (best.rig.height if best.rig != null else 1.7) * (0.74 if best.seated else 1.0)}}
	var res := _res(lv)
	for k: String in keys:
		var a := res.agent(k) if res != null else null
		if a != null and a.phase == ValleyResidents.PH_INDOORS and not planted_no_door:
			return {"at": {"pos": a.pos, "at_home": a.speaker}, "why": "indoors"}      # his own door
	return {"at": {}, "why": "away"}


static func _ground(lv: Node, p: Vector3) -> Dictionary:
	return {"pos": Vector3(p.x, float((lv.get(&"world") as Object).call(&"ground_y_at", p.x, p.z)), p.z)}


static func why_none(lv: Node, slot: int, e: Dictionary) -> String:
	var w := of(lv, slot, e)
	if w.has("why"):
		return String(w["why"])
	var s := lv.get(&"session") as ValleySession
	var qid := String(e.get("quest_id", ""))
	if qid.begins_with("story:"):
		var se := StoryEngine.of(s)
		return "waits" if se != null and not se.run_of(slot, qid.trim_prefix("story:")).is_empty() else ""       # days off, or the news has to come
	if s.quest_board != null and s.quest_board.errand_book().still_wanted(slot, qid) != "":
		return "shut"                                      # no stall that sells it is kept at this hour
	var sid := int(e.get("settlement_id", 0))
	if sid != 0 and sid != AwayTown.home_of(s) and s.quest_board != null and s.quest_board.roads_shut:
		return "no_way"
	return ""


# ------------------------------------------------------------------ grain for another town, step by step (cloud W; QA, AUDIT_17)

static var planted_one_step := false        # tests: as it was, the notice's whole sentence and, while the roads are open, no mark


## Where he is with the grain the town of entry `e` wants: "buy", "give", "sent" (a load of his is on its way there); "" for any other entry,
## and in that town itself, where its people take it (ValleyCarters._brings).
static func grain_step(s: ValleySession, slot: int, e: Dictionary) -> String:
	var sid := int(e.get("settlement_id", 0))
	if planted_one_step or s == null or s.deeds == null or s.quest_director == null or sid == 0 or String(e.get("situation_kind", "")) != "shortage" \
			or sid in [int(s.active_settlement_id), int(s.slot_locations.get(slot, 0)), AwayTown.home_of(s)] or not ValleyQuestBoard.wants_grain(s.quest_director.get_quest(String(e.get("quest_id", "")))):
		return ""
	if s.deeds.pack_grain(slot) > 0:
		return "give"
	var gc := GrainCarts.of(s)
	return "sent" if gc != null and gc.loads.any(func(l: Dictionary) -> bool: return int(l["slot"]) == slot and int(l["sid"]) == sid) else "buy"


static func grain_line(s: ValleySession, slot: int, e: Dictionary) -> String:
	var at := grain_step(s, slot, e)
	return GrainCarts.word("goal_" + at, {"place": s.settlement_name(int(e["settlement_id"]))}) if at != "" else ""
