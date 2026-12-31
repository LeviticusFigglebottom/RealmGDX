extends RefCounted
## Where the present step of a quest of cloud MQ's is: the people's pleas, the residents' errands, the work one person gives,
## grain for another town, the shift promised to the watch (lead, 23 December: every quest says where its step is, so that the
## compass can point there; a step with no place says so on purpose). QuestGoal.place asks here first.
##   of(lv, slot, e)   {} when the journal entry `e` is none of these (QuestGoal knows the others);
##                     {"at": {pos, person, tall}} its place now; {"at": {}, "why": word} none now, and why:
##                     "indoors" / "away" whoever it is about cannot be met now, "no_way" a town no road leads to
##   why_none(...)     the same word for any entry whose place is empty, "" when nobody can say: the gate's fault
##                     (tests/ui/test_quest_where.gd)
## Reads the world when asked and keeps nothing. Per player slot; no singletons.

const WATCH_PROMISE := "watch_promise_"
const PATROL := "road_patrol"

static var planted_giver := false          # tests: the old rule, whoever gave it


static func of(lv: Node, slot: int, e: Dictionary) -> Dictionary:
	var s := lv.get(&"session") as ValleySession
	var qid := String(e.get("quest_id", ""))
	if s == null or qid == "" or planted_giver:
		return {}
	var run := PleaBook.of(s).run_of(slot, qid)
	if not run.is_empty() and String(run["state"]) == "asked":
		return _plea(lv, run)
	if ValleyErrands.is_errand_quest(qid):
		return _errand(lv, s, slot, qid.trim_prefix(ValleyErrands.ERRAND_PREFIX))
	if qid.begins_with(HamletBook.QUEST):
		return ValleyHamlets.quest_at(lv, slot, qid)
	if qid.begins_with(TownTrial.QUEST):
		return {"at": TownTrial.where(lv, qid)}
	if qid.begins_with(WATCH_PROMISE):
		var at: Variant = ValleyGroundedProps.use_point_of(lv, PATROL)
		return {"at": {"pos": at}} if at is Vector3 else {}
	if String(e.get("situation_kind", "")) == "shortage" and int(e.get("settlement_id", 0)) != int(s.active_settlement_id):
		var b := s.quest_board
		if b != null and b.roads_shut and ValleyQuestBoard.wants_grain(s.quest_director.get_quest(qid)):
			return {"at": _ground(lv, ValleyDeeds.GRANARY_POS)}         # the carters load there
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


static func _errand(lv: Node, s: ValleySession, slot: int, id: String) -> Dictionary:
	var book := s.quest_board.errand_book() if s.quest_board != null else null
	var r := book.row(id) if book != null else {}
	if r.is_empty():
		return {}
	if r.has("ways"):
		var st := book.asked_state(slot, id)
		var step: Dictionary = r.get("step", {})
		if not step.is_empty() and not bool(st.get("step", false)):
			return _with(lv, [String(step["at"])])
		return _with(lv, (r["ways"] as Array).map(func(w: Dictionary) -> String: return String(w["at"])))
	if not r.has("giver"):
		return {}                                            # the board's own: a stall, then the board (QuestGoal)
	if book.goal_met(slot, id):
		return _with(lv, [String(r["giver"])])
	var tell := String((r["goal"] as Dictionary).get("tell", ""))
	return _with(lv, [tell]) if tell != "" else {}           # goods to buy: a stall (QuestGoal)


## The nearest of these residents who can be met now; when none can, why.
static func _with(lv: Node, keys: Array) -> Dictionary:
	var ai: Variant = lv.get(&"ai_director")
	var res := (ai as Object).get(&"residents") as ValleyResidents if is_instance_valid(ai) else null
	var hero := lv.get(&"player_actor") as Node3D
	var best: ValleyResidents.Agent = null
	var why := "away"
	for k: String in keys:
		var a := res.agent(k) if res != null else null
		if a == null or a.phase == ValleyResidents.PH_AWAY:
			continue
		if a.phase == ValleyResidents.PH_INDOORS:
			why = "indoors"
			continue
		if best == null or a.pos.distance_squared_to(hero.global_position) < best.pos.distance_squared_to(hero.global_position):
			best = a
	if best == null:
		return {"at": {}, "why": why}
	return {"at": {"pos": best.pos, "person": true, "tall": (best.rig.height if best.rig != null else 1.7) * (0.74 if best.seated else 1.0)}}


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
	var sid := int(e.get("settlement_id", 0))
	if sid != 0 and sid != AwayTown.home_of(s) and s.quest_board != null and s.quest_board.roads_shut:
		return "no_way"
	return ""
