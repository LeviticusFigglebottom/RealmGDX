class_name ValleyStories
extends RefCounted
## Cloud MQ part 1: the ValleyLife provider "stories" (docs/cloud/mq/STORIES.md). In the walked valley the player
## meets the great stories through people: StoryEngine says who waits where today (one gentle lead at a time, then
## each line's current meeting), this provider puts them at their anchor (data/stories/stories.json "anchors"), names
## them on the HUD, opens their card and carries out what a choice does to the world:
##   purse (ValleyManor), deeds in the Chronicle (submit_deed), a death (DEED_KILL_BANDIT_CAPTAIN through
##   QuestDirector: the person dies there), a trait nudge (Chronicle.nudge), a price on the head (the law), rumours
##   in the journal, notices, the board's proclamations, map pins, R's plot desk, and a real fight
##   (ValleyCombatEncounters.spawn_battle_fighter) whose end moves the story.
## The engine's shared mood and price terms reach the town through TownPressure ("story", ValleyDeeds) and the price
## board; the songs are sung at the Flagon by the singer (an anchor of its own).
##
## MULTIPLAYER_READY: everything is for lv.local_slot; the lines' lasting marks are StoryEngine's shared state.

const FreeGoal := preload("res://scenes/valley/free_goal.gd")
const NAME := "stories"
const ASK_ID := "stories:ask"
const ID_PREFIX := "stories:"
const REACH_M := 2.6
const MARK_REACH_M := 2.4
const MEET_FIRST_DEG := 25.0      # who has a meeting with him goes before a passer-by or a companion who has stopped beside them
const MARK_LAST_DEG := 40.0       # a thing to look at gives way to anybody who stands there to be spoken to (InteractPick score)
const POLL_S := 1.0
const CALL_M := 11.0              # so near, the one who asks for him calls out, once
## DeedKind (chronicle/src/core_tokens.h): the names a line's "deed" effect may use.
const DK := {"KILL": 1, "WOUND": 2, "ASSAULT": 3, "THEFT": 4, "ARSON": 5, "VANDALISM": 6, "RESCUE": 8, "HEAL": 9, "GIFT": 10,
	"TRADE": 11, "BRIBE": 12, "THREATEN": 13, "LIE": 14, "DESECRATE": 15, "CONSECRATE": 16, "FREE": 17, "IMPRISON": 18,
	"BUILD": 20, "REPAIR": 21, "SPARED": 24, "ACCUSE": 25, "RECRUIT": 26, "ESCORT": 27, "MEDIATE": 28, "INFORM": 29,
	"BETRAY": 30, "DEFEAT": 33, "YIELD": 34, "POISON": 35}
const FIGHT_HP := 80.0
const FIGHT_DAMAGE := 12.0
const FIGHT_GIVE_UP_M := 45.0     # walk this far from a fight and it is lost (the story moves on)

var _poll_t := 0.0
var _card: InteractionCardPresenter = null
var _lv_ref: WeakRef = null
var _ctx: Dictionary = {}                 # the open card: {line} or {singer: true}
var _fight: Dictionary = {}               # {line, fid, slot, at}
var _bodies: Node3D = null
var _body_sig := ""
var _told: Dictionary = {}                # "line:stage" journal lines already written to the quest log
var last_result: Dictionary = {}
var applied: Array[Dictionary] = []       # every world effect carried out {do, ok, ...} (tests and the doc read it)
## Tests only (test_story_play_* --planted): true switches the way to the meetings off (no map marks, no compass goal,
## no lead told), as before the play pass.
static var planted_no_way := false


# ------------------------------------------------------------------ the Chronicle snapshot

## StoryEngine's input from the live Chronicle and the journey. {} when no Chronicle.
static func snapshot(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:55")
	if ch == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:57")
	var sid := AwayTown.home_of(session) if AwayTown.is_away(session) else int(session.get(&"active_settlement_id"))   # cloud Y: theirs is the home town
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:58")
	var setl := {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:59")
	var realm := 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:60")
	for s_v: Variant in ch.call(&"get_settlements"):
		var s: Dictionary = s_v
		setl[int(s["id"])] = {"x": int(s.get("x", 0)), "z": int(s.get("z", 0)), "unrest": float(s.get("unrest", 0.0)), "name": String(s.get("name", "")),
			"owner": int(s.get("owner", 0)), "ruined": int(s.get("ruined", 0)), "besieged": bool(s.get("besieged", false)), "famine": bool(s.get("famine", false)),
			"prosperity": float(s.get("prosperity", 0.0)), "population": int(s.get("population", 0))}
		if int(s["id"]) == sid:
			realm = int(s.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:67")
	var realms: Array = ch.call(&"get_realms")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:68")
	var realm_name := ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:69")
	for r: Variant in realms:
		if int((r as Dictionary).get("id", 0)) == realm:
			realm_name = String((r as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:72")
	var home_name := String(session.call(&"settlement_name", sid)) if session.has_method(&"settlement_name") else ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:73")
	var journey: Dictionary = session.get(&"journey") if session.get(&"journey") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:74")
	var op: Dictionary = journey.get("opening", {}) if journey.get("opening") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:75")
	var bg: Dictionary = journey.get("background", {}) if journey.get("background") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:76")
	var past := {"family": String(bg.get("archetype", "")), "preset": String(op.get("preset", "")), "tie": String(op.get("kind", "")),
		"partner_id": int(op.get("partner_id", 0)), "partner_name": String(op.get("partner_name", "")), "title": String(bg.get("title", ""))}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:78")
	var players: Array = []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:79")
	for row: Variant in ch.call(&"players"):
		if row is Dictionary and int((row as Dictionary).get("person", 0)) != 0:
			players.append(int((row as Dictionary)["person"]))
	# cloud PR: how many guilds this world keeps, and the man who buys up the town's trade (the villains are cast first)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:83")
	var guilds := int(TownWorld.levels(TownWorld.JK.overrides_of(session))["guilds"])  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:84")
	var master := 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:85")
	var roll := VillainRoll.of(session)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:86")
	if roll != null and VillainRoll.trade_rule(realms.filter(func(r: Variant) -> bool: return int((r as Dictionary).get("id", 0)) == realm).reduce(func(_a: Variant, r: Variant) -> Variant: return r, {})):
		if roll.day < 0:
			roll.advance(ValleyVillains.snapshot(session))
		if roll.live_of("monopolist") != "":
			master = int((roll.villains[roll.live_of("monopolist")] as Dictionary)["person"])
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:91")
	var lost := {}                       # whom a notice calls missing: not cast, and asks for nobody
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:92")
	var qd: Object = session.get(&"quest_director")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:93")
	for q: Dictionary in (qd.call(&"get_quests_by_state", "active") if qd != null else []):
		if String(q.get("situation_kind", "")) == "missing_person" and q.get("subject_ids") is Array and not (q["subject_ids"] as Array).is_empty():
			lost[int(q["subject_ids"][0])] = true
	zzt = LoadTrace.zz(zzt, "valley_stories.gd snapshot:96")
	return {"missing": lost, "guilds": guilds, "trade_master": master, "players": players, "seed": int(session.get(&"world_seed")), "day": int(ch.call(&"get_tick")) / StoryEngine.TICKS_PER_DAY, "tick": int(ch.call(&"get_tick")), "home": sid,  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
		"home_name": home_name, "realm": realm, "realm_name": realm_name, "settlements": setl, "realms": realms,
		"notables": ch.call(&"get_notables", 0), "sites": ch.call(&"get_sites", ""), "parties": ch.call(&"get_parties"), "past": past}


## The stories' lasting price term (StoryEngine.price_bp, within +-25%) on every good of the town's price board, after
## the Chronicle's prices and a siege's are set (ValleySession._sync_market_prices_from_chronicle).
static func apply_market(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var e := StoryEngine.of(session)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd apply_market:105")
	var surf: Variant = session.get(&"surfaces") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd apply_market:106")
	if e == null or (e.price_bp == 0 and e.good_bp.is_empty()) or not (surf is Object) or surf == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd apply_market:108")
	var m: Dictionary = (surf as Object).get(&"market").price_mult_bp
	zzt = LoadTrace.zz(zzt, "valley_stories.gd apply_market:109")
	for g: Variant in m.keys():
		m[g] = clampi(int(m[g]) * (ValleySurfaces.BP + e.price_bp + int(e.good_bp.get(String(g), 0))) / ValleySurfaces.BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)


static func _engine(lv: Node) -> StoryEngine:
	var zzt := Time.get_ticks_usec()
	var s: Variant = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _engine:115")
	return StoryEngine.of(s as Object) if s is Object else null


## Brings the stories up to the Chronicle's day, carries out what the world's answer queued, writes the journal.
func sync(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:121")
	if e == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:123")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:124")
	e.join(slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:125")
	_door = FlagonDoor.of(lv).entry() if lv is LivingValley and (lv as LivingValley).world != null else {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:126")
	var snap := snapshot(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:127")
	if snap.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:129")
	var ad: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:130")
	var ck: Variant = (ad as Object).get(&"clock") if ad is Object and is_instance_valid(ad) else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:131")
	if ck is ValleyClock:                # the town's market day, which the sky's clock counts, in the Chronicle's days
		var every := (ck as ValleyClock).market_day_every
		snap["market"] = [every, int(snap["day"]) + posmod((ck as ValleyClock).market_day_offset - (ck as ValleyClock).day(), every)]
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:134")
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:135")
	if e.day < 0 or int(snap["day"]) > e.day:
		n = e.advance(snap)
	else:
		e.see_hour(snap)         # the hour moves within the day: a night meeting comes and goes, the first hour ends
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:139")
	for o: Dictionary in e.drain(slot):
		apply_effects(lv, o.get("effects", []))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:141")
	_tell(lv, e, slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:142")
	_wayfind(lv, e, slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd sync:143")
	return n


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd on_valley_tick:148")
	_poll_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_stories.gd on_valley_tick:149")
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
		_sync_bodies(lv)
		_call_out(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd on_valley_tick:154")
	_watch_fight(lv)


## The one who asks for him calls out the first time he comes by, in the bark strip's own rules (never over another's words, not
## in a talk or over a card). A hook that is "told" is not said by anybody: the small hand in his purse.
func _call_out(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _call_out:161")
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _call_out:162")
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _call_out:163")
	if body == null or e == null or planted_no_way or not (ai is AiDirector) or (_card != null and is_instance_valid(_card)):
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _call_out:165")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _call_out:166")
	for s: Dictionary in spots(lv):
		if not bool(s.get("lead", false)):
			continue
		var lid := String(s["line"])
		var text := e.call_line(slot, lid)
		var at := Vector3((s["pos"] as Vector3).x, body.global_position.y, (s["pos"] as Vector3).z)
		if text == "" or at.distance_to(body.global_position) > CALL_M:
			continue
		var who := String((s.get("who", {}) as Dictionary).get("name", ""))
		if who.length() + text.length() + 2 > 48:            # the strip's width: then by the first name
			who = who.get_slice(" ", 0)
		if bool((StoryEngine.line(lid).get("hook", {}) as Dictionary).get("told", false)):
			if at.distance_to(body.global_position) > REACH_M * 1.5:
				continue
			ValleyFirstHour.tell(lv, text, "story")
		elif (ai as AiDirector).residents == null or not (ai as AiDirector).residents.gate.say(who, text, {"exchange": true, "speaker_pos": at, "listener_pos": body.global_position}):
			continue
		e.called(slot, lid)


## The journal (the J screen's Active and Settled tabs): an open line is a quest "story:<line>" whose objective is
## the current meeting (who, where, why) and whose notes grow by one line a stage; an ending settles it; a line put
## aside is marked moot. A lead is not in the journal: it is a person you have not yet spoken to.
func _tell(lv: Node, e: StoryEngine, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var session: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _tell:191")
	var ql: Object = session.get(&"quest_log") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _tell:192")
	if ql == null or not ql.has_method(&"ensure_slot"):
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _tell:194")
	var tick := e.day * StoryEngine.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _tell:195")
	var sid := int(session.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _tell:196")
	var accepted: Dictionary = (ql.call(&"ensure_slot", slot) as Dictionary).get("accepted", {})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _tell:197")
	for j: Dictionary in e.journal(slot):
		var qid := "story:" + String(j["line"])
		var state := String(j["state"])
		if state == "lead":
			continue
		if state == "asleep":               # a mod's story, and the mod is off: the journal says so
			if accepted.has(qid) and String((accepted[qid] as Dictionary).get("status", "")) == "active":
				(accepted[qid] as Dictionary)["objective"] = String(j["why"])
			continue
		var key := "%s:%s:%s" % [String(j["line"]), String(j["stage"]), state]
		var obj := StoryEngine.word("journal.line", {"title": String(j["title"]), "who": String(j["who"]), "where": String(j["where"]),
			"when": when_words(int(j.get("waiting_days", 0))), "why": String(j["why"])})
		if _told.has(key):
			# play: the objective counts the days of a wait down (the goal line says when, not only where)
			if state == "active" and accepted.has(qid) and String((accepted[qid] as Dictionary).get("status", "")) == "active":
				(accepted[qid] as Dictionary)["objective"] = obj
			continue
		_told[key] = true
		if state == "active":
			if not accepted.has(qid):
				ql.call(&"accept_quest", slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": sid,
					"giver_name": String(j["who"]), "player_linked": true,
					"surfaces": {"title": String(j["title"]), "objective": obj, "journal_full": String(j["why"])},
					"clock": {"days_remaining": maxi(0, int(j["clock_days"]))}}, tick)
				ql.call(&"pin_quest", slot, qid)  # play: the line the player just said yes to is the goal line's business
			else:
				var q: Dictionary = accepted[qid]
				if String(q.get("status", "")) == "active":
					q["objective"] = obj
					q["giver_name"] = String(j["who"])
					q["days_remaining"] = maxi(0, int(j["clock_days"]))
					var notes: Array = q.get("notes", [])
					if not (String(j["why"]) in notes):
						notes.append(String(j["why"]))
		elif accepted.has(qid) and String((accepted[qid] as Dictionary).get("status", "")) == "active":
			if state == "done":
				ql.call(&"complete_quest", slot, qid, tick, String(j.get("ending_title", "")) + ": " + String(j.get("ending_text", "")))
			else:
				ql.call(&"mark_moot", slot, qid, tick, "left", StoryEngine.word("put_aside_done"))


## " (tomorrow)" / " (in 3 days)" / "" for a meeting that waits `days` more days.
static func when_words(days: int) -> String:
	var zzt := Time.get_ticks_usec()
	if days <= 0:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd when_words:242")
	return StoryEngine.word("when.one") if days == 1 else StoryEngine.word("when.many", {"days": days})


## What a pin says of the hour: ", in 2 days", ", after dark" when the meeting keeps hours that are not now, else "".
static func pin_when(e: StoryEngine, run: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var st := e.stage_of(run)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd pin_when:248")
	var days := maxi(0, e.due_day(run) - e.day)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd pin_when:249")
	if days > 0:
		return when_words(days)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd pin_when:251")
	if e.minutes_to_hours(st) > 0:
		return ", " + String(StoryEngine.span(String(st["hours"])).get("when", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd pin_when:253")
	return ""


## Play (docs/cloud/mq/PLAY.md): a way to every meeting. One map mark per line (MapKnowledge, id "story:<line>") at
## the anchor of its current meeting, or of the lead's first, named "who (title)"; faded when the line closes. A new
## lead is told once ("X is asking for you, at Y", paced by the first hour's gate). The compass ribbon's goal mark
## (ValleyHUD.goal_point) points at the meeting the goal line names, else at the lead when the goal line is idle.
func _wayfind(lv: Node, e: StoryEngine, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var session: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:262")
	if session == null or planted_no_way:
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:264")
	var mk := MapKnowledge.of(session)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:265")
	var tick := e.day * StoryEngine.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:266")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:267")
	var goal := String((hud as Object).call(&"goal_text")) if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"goal_text") else ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:268")
	var point := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:269")
	var lead_point := Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:270")
	for j: Dictionary in e.journal(slot):
		var line_id := String(j["line"])
		var id := "story:" + line_id
		var state := String(j["state"])
		if not (state in ["lead", "active"]):
			if state == "done" and String(e.run_of(slot, line_id).get("after", "")) == "waiting":
				_wayfind_after(lv, e, slot, line_id, String(j["title"]), mk, tick)
				continue
			if not mk.mark_of(slot, id).is_empty() and String(mk.mark_of(slot, id).get("state", "")) != "faded":
				mk.confirm(slot, id, "faded", "", tick)
			continue
		if state == "lead" and e.quiet(slot) and not bool((StoryEngine.line(line_id).get("lead", {}) as Dictionary).get("first_hour", false)):
			continue                    # the first hour's quiet (MQ night): this lead is not offered yet
		var at := String(e.stage_of(e.run_of(slot, line_id)).get("at", ""))
		var where := anchor_pos(at)
		# play: the pin says when, too; while the guided road holds the goal line nothing else on screen does (PLAY.md G12)
		var words := StoryEngine.word("pin.lead" if state == "lead" else "pin.meet", {"who": String(j["who"]), "title": String(j["title"]),
			"when": pin_when(e, e.run_of(slot, line_id)) if state == "active" else ""})
		var m := mk.mark_of(slot, id)
		if m.is_empty() or String(m.get("state", "")) == "faded" or String(m.get("words", "")) != words or (m.get("pos", []) as Array) != [roundi(where.x), roundi(where.z)]:
			mk.mark(slot, {"id": id, "kind": "story", "pos": where, "words": words, "source": NAME, "state": "known", "tick": tick})
		if state == "lead":
			lead_point = where
			var tkey := "lead:%s:%d" % [line_id, int(e.run_of(slot, line_id).get("started", 0))]
			if not _told.has(tkey) and (e.active_count(slot) == 0 or not e.story_day(slot)):      # not over a meeting of the line he is in
				_told[tkey] = true
				ValleyFirstHour.tell(lv, StoryEngine.word("lead_told", {"who": String(j["who"]), "where": String(j["where"])}), "story")
		elif goal != "" and goal.begins_with(String(j["title"]) + ":"):
			point = where
		if state == "active":
			_tell_when_due(lv, e, e.run_of(slot, line_id), j)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:301")
	if point == Vector3.INF:
		point = ValleyPleas.goal_point(lv, goal)     # the goal line names somebody a notice is about
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:303")
	if point == Vector3.INF and goal == UiPanelModel.shared_strings().tr_key("hud.goal.free"):
		point = lead_point
	elif point == Vector3.INF and goal != "":
		var idle := FreeGoal.read(lv)
		if String(idle["words"]).begins_with(goal):
			point = idle["at"]           # INF when nothing is known of a place: no mark
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind:309")
	if hud is Object and is_instance_valid(hud) and "goal_point" in (hud as Object):
		(hud as Object).set(&"goal_point", point)


## Where to go next, said by the one he spoke to. A place says nothing (the den in the hills): then it is only told.
static func next_words(spoke: Dictionary, next: Dictionary, where: String, when: String) -> String:
	var zzt := Time.get_ticks_usec()
	var id := "next_meeting_told" if String(spoke.get("kind", "")) == "site" else ("next_meeting_self" if spoke.get("name", "") == next.get("name", "") else "next_meeting")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd next_words:316")
	return StoryEngine.word(id, {"speaker": String(spoke.get("name", "")), "who": String(next.get("name", "")), "where": where.left(1).to_upper() + where.substr(1), "when": when})


## A meeting he has waited for is told once when its day and hour come: while the guided road holds the goal line nothing
## else on the screen says so (docs/cloud/mq/PLAY.md G16). One that is due the moment it is agreed was told by the card.
func _tell_when_due(lv: Node, e: StoryEngine, run: Dictionary, j: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var key := "due:%s:%s" % [String(run["line"]), String(run["stage"])]
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _tell_when_due:323")
	if not e.ready(run):
		_told[key] = false
	elif _told.has(key) and not bool(_told[key]):
		_told[key] = true
		ValleyFirstHour.tell(lv, StoryEngine.word("due_told", {"who": String(j["who"]), "where": String(j["where"]), "title": String(j["title"])}), "story")


## A week after an ending: one map mark at the one who has a word for the player, told once; no goal line, no compass.
func _wayfind_after(lv: Node, e: StoryEngine, slot: int, line_id: String, title: String, mk: MapKnowledge, tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	var run := e.run_of(slot, line_id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:333")
	var af := StoryEngine.after_of(run)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:334")
	var who := String(((run["cast"] as Dictionary).get(String(af.get("who", "")), {}) as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:335")
	var id := "story:" + line_id
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:336")
	var where := anchor_pos(String(af.get("at", "")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:337")
	var words := StoryEngine.word("pin.after", {"who": who, "title": title})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:338")
	var m := mk.mark_of(slot, id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:339")
	if m.is_empty() or String(m.get("words", "")) != words or String(m.get("state", "")) == "faded":
		mk.mark(slot, {"id": id, "kind": "story", "pos": where, "words": words, "source": NAME, "state": "known", "tick": tick})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:341")
	var tkey := "after:" + line_id
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _wayfind_after:342")
	if not _told.has(tkey):
		_told[tkey] = true
		ValleyFirstHour.tell(lv, StoryEngine.word("after.told", {"who": who, "where": StoryEngine.word("anchors.%s.name" % String(af.get("at", "")))}), "story")


## The goal line's words for the local slot when a great line it has taken up has its meeting now, "" when none has: the
## pinned line's first, else the one that has waited longest. It goes before the guided road's errand, which keeps
## (ValleyFirstHour.goal): somebody stands there and waits, and may not wait long.
static func due_goal(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_goal:352")
	var id := due_quest(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_goal:353")
	if id == "":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_goal:355")
	return String(((lv.get(&"session") as Object).get(&"quest_log") as PlayerQuestLog).get_entry(slot, id).get("objective", ""))


## That meeting's journal id ("story:<line>"), "" when none is due: what the goal line, the compass and the mark in the world
## all follow (QuestGoal.tracked).
static func due_quest(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_quest:362")
	if e == null or planted_no_way or AwayTown.is_away(lv):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_quest:364")
	var ql: Variant = (lv.get(&"session") as Object).get(&"quest_log")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_quest:365")
	if not e.slots.has(slot) or not (ql is PlayerQuestLog) or not (ql as PlayerQuestLog).has_slot(slot):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_quest:367")
	var pin := (ql as PlayerQuestLog).get_pinned_quest_id(slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_quest:368")
	var best := ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_quest:369")
	var since := 1 << 30
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_quest:370")
	for lid: String in e.runs(slot).keys():
		var run: Dictionary = e.runs(slot)[lid]
		var id := "story:" + lid
		if String(run.get("state", "")) != "active" or not e.ready(run) or String((ql as PlayerQuestLog).get_entry(slot, id).get("status", "")) != "active":
			continue
		var day_due := -1 if id == pin else e.due_day(run)
		if day_due < since:
			since = day_due
			best = id
	zzt = LoadTrace.zz(zzt, "valley_stories.gd due_quest:379")
	return best


const PEACE_M := 45.0
## Tests only (test_story_den): beasts care nothing for a meeting, as before.
static var planted_no_peace := false


## Does a meeting somebody has agreed to stand open within PEACE_M of `at`? The beasts that live there start on nobody meanwhile
## (ValleyPlaces._calm_pack): the wood sent him to the stones to stand still, and the wolves' den is twenty metres off. From the
## morning of its day, so that he may come early; until it is held. A blow still wakes them.
static func keeps_peace(lv: Node, at: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd keeps_peace:392")
	if e == null or planted_no_peace or AwayTown.is_away(lv):
		return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd keeps_peace:394")
	for slot: Variant in e.slots:
		for run: Dictionary in (e.runs(int(slot)) as Dictionary).values():
			if String(run.get("state", "")) != "active" or e.due_day(run) > e.day:
				continue
			var a := anchor_pos(String(e.stage_of(run).get("at", "")))
			if Vector2(a.x - at.x, a.z - at.z).length() <= PEACE_M:
				return true
	zzt = LoadTrace.zz(zzt, "valley_stories.gd keeps_peace:401")
	return false


## The soonest meeting he has agreed to that is not held yet: {who, minutes}, {} when there is none (the wait card).
static func next_meeting_in(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd next_meeting_in:407")
	if e == null or AwayTown.is_away(lv):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd next_meeting_in:409")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd next_meeting_in:410")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd next_meeting_in:411")
	for run: Dictionary in (e.runs(slot) as Dictionary).values() if e.slots.has(slot) else []:
		if String(run.get("state", "")) != "active":
			continue
		if e.ready(run):
			return {}                                 # somebody waits for him already
		var m := e.minutes_to_meeting(run)
		if m > 0 and (best.is_empty() or m + 5 < int(best["minutes"])):
			best = {"minutes": m + 5, "who": String(((run["cast"] as Dictionary).get(String(e.stage_of(run).get("who", "")), {}) as Dictionary).get("name", ""))}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd next_meeting_in:419")
	return best


# ------------------------------------------------------------------ where they are met

## An anchor with "door" [aside, out] stands that many metres from the Flagon's own door, wherever this town has it
## (_door, read off FlagonDoor at every sync); "at" is for a world without one.
static var _door: Dictionary = {}


static func anchor_pos(anchor_id: String) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var a: Dictionary = StoryEngine.anchors().get(anchor_id, {})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd anchor_pos:431")
	if a.has("door") and _door.has("door"):
		var od: Vector3 = _door["out_dir"]
		var by: Array = a["door"]
		var at: Vector3 = (_door["door"] as Vector3) + od.cross(Vector3.UP).normalized() * float(by[0]) + od * float(by[1])
		return Vector3(at.x, 0.0, at.z)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd anchor_pos:436")
	var p: Array = a.get("at", [0, 0])
	zzt = LoadTrace.zz(zzt, "valley_stories.gd anchor_pos:437")
	return Vector3(float(p[0]), 0.0, float(p[1]))


## Today's meetings for the local slot, each at its anchor: [{line, at, pos, who, lead}]. Two lines meeting at one
## anchor share it (the card offers the first; the next waits its turn): one body per anchor.
func spots(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd spots:444")
	if e == null or AwayTown.is_away(lv):   # cloud Y: they are met in the home town
		return []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd spots:446")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd spots:447")
	var used := {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd spots:448")
	for m: Dictionary in e.meetings(int(lv.get(&"local_slot"))):
		var at := String(m["at"])
		if used.has(at) or (not _fight.is_empty() and String(_fight.get("line", "")) == String(m["line"])):
			continue
		used[at] = true
		m["pos"] = anchor_pos(at)
		out.append(m)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd spots:455")
	if not e.songs.is_empty() or _sings_tonight(lv, e):
		out.append({"line": "", "singer": true, "at": "singer", "pos": anchor_pos("singer"), "who": {"name": StoryEngine.word("singer.name")}})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd spots:457")
	return out


const SEASON_DAYS := 28
const SONG_KINDS := {"WarDeclared": "war", "Battle": "battle", "FellInBattle": "battle", "Sacked": "battle", "SettlementCaptured": "battle", "Massacre": "battle", "Succession": "seat", "SuccessionCrisis": "seat", "RealmFell": "seat",
	"Revolt": "seat", "Coronation": "seat", "Death": "death", "Killed": "death", "Execution": "death", "Famine": "hunger", "PlagueDeath": "hunger", "FireStarted": "fire", "BuildingBurned": "fire"}
static var _season_cache: Dictionary = {}


## Cloud MQ (SPEC_LEDGER G026): the song of this season (28 days): the biggest thing the Chronicle holds of the year before the
## season began, in its own names; the same all season, the next one another. "" when the year held nothing.
static func season_song(session: Object, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:470")
	if ch == null or day < 0:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:472")
	var n := day / SEASON_DAYS
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:473")
	var key := "%d:%d:%d" % [int(session.get(&"world_seed")), n, ch.get_instance_id()]
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:474")
	if _season_cache.has(key):
		return String(_season_cache[key])
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:476")
	var best := _year_song(ch, n)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:477")
	if n > 0 and not best.is_empty() and int(best["id"]) == int(_year_song(ch, n - 1).get("id", -1)):
		best = _year_song(ch, n, 1)                  # not what they sang all last season
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:479")
	var out := ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:480")
	if not best.is_empty():
		var words: Dictionary = TownMatters.data().get("ballads", {})
		var what := PeopleTies.news_words(String(best["text"]))
		out = String(words.get(String(SONG_KINDS.get(String(PeopleEnums.EVENT_KINDS[int(best["kind"])]), "any")), words.get("any", ""))).format({"event": what.left(1).to_upper() + what.substr(1)})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:484")
	_season_cache[key] = out
	zzt = LoadTrace.zz(zzt, "valley_stories.gd season_song:485")
	return out


## Of the biggest things of the year before season `n` (at most four), the one whose turn it is.
static func _year_song(ch: Object, n: int, skip := 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var until := n * SEASON_DAYS * StoryEngine.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _year_song:491")
	var top: Array = []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _year_song:492")
	for ev: Dictionary in ch.call(&"events_since", 0, 0.3, false):
		var t := int(ev.get("tick", 0))
		var k := int(ev.get("kind", 0))
		if t >= until - 365 * StoryEngine.TICKS_PER_DAY and t < until and k > 0 and k < PeopleEnums.EVENT_KINDS.size() and PeopleTies.news_words(String(ev.get("text", ""))) != "":
			top.append(ev)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _year_song:497")
	top.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := float(a.get("importance", 0.0))
		var y := float(b.get("importance", 0.0))
		return x > y if not is_equal_approx(x, y) else int(a["id"]) < int(b["id"]))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _year_song:501")
	top = top.slice(0, 4)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _year_song:502")
	return top[posmod(n + skip, top.size())] if not top.is_empty() else {}


## The singer has a season's song from his third evening on, at the Flagon's porch.
static func _sings_tonight(lv: Node, e: StoryEngine) -> bool:
	var zzt := Time.get_ticks_usec()
	var ai := lv.get(&"ai_director") as AiDirector
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sings_tonight:508")
	var h := ai.clock.hour_f() if ai != null and ai.clock != null else 0.0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sings_tonight:509")
	return h >= 17.0 and h < 23.5 and not e.quiet(int(lv.get(&"local_slot"))) and season_song(lv.get(&"session"), e.day) != ""


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_candidates:514")
	for s: Dictionary in spots(lv):
		var at: Vector3 = s["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() > REACH_M * 3.0:
			continue
		out.append({"id": "%s%s" % [ID_PREFIX, String(s["line"]) if String(s["line"]) != "" else "singer"], "line": String(s["line"]),
			"after": bool(s.get("after", false)), "singer": bool(s.get("singer", false)), "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true,
			"bias_deg": 0.0 if bool(s.get("singer", false)) else MEET_FIRST_DEG})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_candidates:521")
	for m: Dictionary in marks(lv):
		var at: Vector3 = m["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= MARK_REACH_M:
			out.append({"id": "%smark:%s" % [ID_PREFIX, m["line"]], "line": m["line"], "mark": true, "pos": Vector3(at.x, pos.y, at.z), "reach": MARK_REACH_M,
				"fixed": true, "bias_deg": -MARK_LAST_DEG})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_candidates:526")
	return out


## What the ended lines have left to be seen in the home town (StoryEngine.marks_left), each beside its anchor.
func marks(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd marks:532")
	if e == null or AwayTown.is_away(lv):
		return []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd marks:534")
	var out := e.marks_left()
	zzt = LoadTrace.zz(zzt, "valley_stories.gd marks:535")
	for m: Dictionary in out:
		var a := anchor_pos(String(m["at"]))
		m["pos"] = Vector3(a.x + float(m["off"][0]), 0.0, a.z + float(m["off"][1]))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd marks:538")
	return out


func _mark_of(lv: Node, line_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for m: Dictionary in marks(lv):
		if String(m["line"]) == line_id:
			return m
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _mark_of:545")
	return {}


func interact_prompt(lv: Node, t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if bool(t.get("mark", false)):
		return StoryEngine.word("prompt_custom", {"text": String(_mark_of(lv, String(t["line"])).get("prompt", ""))})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:551")
	if bool(t.get("singer", false)):
		return StoryEngine.word("singer.prompt")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:553")
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:554")
	if e == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:556")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:557")
	var run := e.run_of(slot, String(t.get("line", "")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:558")
	if run.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:560")
	var st := e.stage_of(run) if not bool(t.get("after", false)) else {"who": StoryEngine.after_of(run).get("who", "")}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:561")
	var p := String(st.get("prompt", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:562")
	if p == "":
		var role := String(st.get("who", ""))
		var label := String((((StoryEngine.line(String(run["line"])).get("roles", {}) as Dictionary).get(role, {})) as Dictionary).get("label", ""))
		return StoryEngine.word("prompt", {"who": e.fmt(slot, run, "{%s}" % role), "label": label})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd interact_prompt:566")
	return StoryEngine.word("prompt_custom", {"text": e.fmt(slot, run, p)})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd use_interact_target:571")
	sync(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd use_interact_target:572")
	if bool(t.get("singer", false)):
		_ctx = {"singer": true}
	elif bool(t.get("mark", false)):
		_ctx = {"line": String(t["line"]), "mark": true}
	else:
		var line_id := String(t.get("line", ""))
		if line_id == "":
			return false
		_ctx = {"line": line_id}
		if bool(t.get("after", false)):
			_ctx["after"] = _engine(lv).meet_after(int(lv.get(&"local_slot")), line_id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd use_interact_target:583")
	last_result = {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd use_interact_target:584")
	_present(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd use_interact_target:585")
	return true


# ------------------------------------------------------------------ the cards

func _purse(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var mn := ValleyManor.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _purse:592")
	return mn.purse_of(int(lv.get(&"local_slot"))) if mn != null else 0


func _purse_move(lv: Node, delta: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var mn := ValleyManor.of(lv.get(&"session"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _purse_move:597")
	return mn.purse_move(int(lv.get(&"local_slot")), delta) if mn != null else false


func _choice(id: String, text: String, hint := "", enabled := true, harm := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": id, "text": text, "hint": hint, "enabled": enabled, "harm": harm}


func card_spec(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:606")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:607")
	if bool(_ctx.get("singer", false)):
		var lines_txt: Array[String] = []
		var season := season_song(lv.get(&"session"), e.day)
		if season != "":
			lines_txt.append(season)
		for sg: Dictionary in e.songs:
			lines_txt.append(String(sg.get("text", "")))
		return {"title": StoryEngine.word("singer.title"), "subtitle": StoryEngine.word("singer.subtitle", {"home": String(e.names.get("home", ""))}),
			"body": "\n\n".join(lines_txt) if not lines_txt.is_empty() else StoryEngine.word("singer.none"), "choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:616")
	var line_id := String(_ctx.get("line", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:617")
	var run := e.run_of(slot, line_id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:618")
	var def := StoryEngine.line(line_id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:619")
	if bool(_ctx.get("mark", false)):
		var mk := _mark_of(lv, line_id)
		return {"title": String(mk.get("title", "")), "subtitle": String(def.get("title", "")), "body": String(mk.get("look", "")),
			"choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:623")
	if bool(_ctx.get("after", false)) and not run.is_empty():
		var af := StoryEngine.after_of(run)
		return {"title": e.fmt(slot, run, String(af.get("title", ""))), "subtitle": StoryEngine.word("after.subtitle", {"title": String(def.get("title", ""))}),
			"body": e.fmt(slot, run, String(af.get("body", ""))), "choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:627")
	if run.is_empty() or not e.ready(run):
		var body := String(last_result.get("text", ""))
		var en: Dictionary = (def.get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
		if not en.is_empty():
			body = (body + "\n\n" if body != "" else "") + e.fmt(slot, run, String(en.get("text", "")))
		if body == "" and String(run.get("state", "")) == "refused":
			body = StoryEngine.word("refused_done")  # play: a "no" with no words of its own left the card blank
		return {"title": e.fmt(slot, run, String(en.get("title", def.get("title", "")))) if not run.is_empty() else "", "subtitle": String(def.get("title", "")),
			"body": body, "choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:636")
	var st := e.stage_of(run)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:637")
	var who: Dictionary = (run["cast"] as Dictionary).get(String(st.get("who", "")), {})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:638")
	var facts: Array = [{"k": StoryEngine.word("facts.who"), "v": String(who.get("name", ""))},
		{"k": StoryEngine.word("facts.where"), "v": StoryEngine.word("anchors.%s.name" % String(st.get("at", "")))},
		{"k": StoryEngine.word("facts.purse"), "v": "%d" % _purse(lv)}]  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:641")
	var due := int(run.get("clock_due", -1))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:642")
	if due >= 0:
		facts.append({"k": StoryEngine.word("facts.clock"), "v": StoryEngine.word("days", {"days": maxi(0, due - e.day)})})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:644")
	if String(st.get("hours", "")) != "":
		facts.insert(2, {"k": StoryEngine.word("facts.when"), "v": String(StoryEngine.span(String(st["hours"])).get("when", ""))})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:646")
	var body := e.fmt(slot, run, String(st.get("body", "")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:647")
	var since: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:648")
	for n: Dictionary in run.get("notes", []):
		if int(n.get("day", 0)) >= int(run.get("seen", 0)):
			since.append(String(n.get("text", "")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:651")
	if not since.is_empty():
		body = StoryEngine.word("since", {"text": " ".join(since)}) + "\n\n" + body
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:653")
	if String(last_result.get("text", "")) != "" and String(last_result.get("line", "")) == line_id:
		body = String(last_result["text"]) + "\n\n" + body
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:655")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:656")
	for c: Dictionary in e.choices_of(slot, run, {"purse": _purse(lv)}):  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
		var hint := String(c["hint"])
		if not bool(c["enabled"]):
			hint = (hint + " " if hint != "" else "") + StoryEngine.word("why." + String(c["why"]))
		choices.append(_choice(String(c["id"]), String(c["text"]), hint, bool(c["enabled"]), bool(c.get("harm", false))))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:661")
	if String(run["state"]) == "active":
		choices.append(_choice("story:leave", StoryEngine.word("put_aside"), StoryEngine.word("put_aside_hint"), true, true))   # it ends the story: never the first focus
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:663")
	choices.append(_choice("close", StoryEngine.word("later")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:664")
	var sub := StoryEngine.word("act", {"title": String(def.get("title", "")), "act": int(st.get("act", 1))})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd card_spec:665")
	return {"title": e.fmt(slot, run, String(st.get("title", ""))), "subtitle": sub, "body": body, "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": String(def.get("material", "forge_iron"))}  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)


func _present(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "StoriesCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _present:676")
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _present:677")
	_card.present(card_spec(lv))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _present:678")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _close(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _close:685")
	_ctx = {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _close:686")
	if lv != null and lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", false)


func _on_card_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	_ctx = {}


func _on_card_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _on_card_choice:696")
	if lv == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _on_card_choice:698")
	choose(lv, id)


## One card choice for the local slot (the card's buttons call this). Returns the engine's result.
func choose(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:704")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:705")
	if id == "close":
		last_result = {}
		_close(lv)
		return {"ok": true, "choice": id}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:709")
	var line_id := String(_ctx.get("line", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:710")
	if e == null or line_id == "":
		return {"ok": false, "why": "no_card"}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:712")
	if id == "story:along":
		return go_along(lv, line_id) if bool(_ctx.get("along", false)) else {"ok": false, "why": "bad_choice"}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:714")
	var run := e.run_of(slot, line_id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:715")
	if not run.is_empty():
		run["seen"] = e.day + 1
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:717")
	if id == "story:leave":
		var r := e.leave(slot, line_id)
		last_result = {"line": line_id, "text": StoryEngine.word("put_aside_done")} if bool(r.get("ok", false)) else {}
		_close(lv)
		return r
	# play: where this meeting is, read before the choice moves the run on (run is the engine's live dictionary)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:723")
	var at_before := String(e.stage_of(run).get("at", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:724")
	var res := e.choose(slot, line_id, id, {"purse": _purse(lv)})  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:725")
	if not bool(res.get("ok", false)):
		return res
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:727")
	apply_effects(lv, res.get("effects", []))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:728")
	if not (res.get("fight", {}) as Dictionary).is_empty():
		res["fight_started"] = start_fight(lv, line_id, res["fight"])
		last_result = res
		_close(lv)
		return res
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:733")
	last_result = res
	# the next meeting at the same place, today, follows on the same card; anything else closes it
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:735")
	var nrun := e.run_of(slot, line_id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:736")
	if _card != null and is_instance_valid(_card) and not _ctx.is_empty():
		var same := e.ready(nrun) and String(e.stage_of(nrun).get("at", "")) == at_before and String(nrun.get("state", "")) == "active"
		if same or String(nrun.get("state", "")) in ["done", "left", "refused"]:
			_present(lv)
		else:
			var note := String(res.get("text", ""))
			# play: the one who spoke says where to go next, and when (the next meeting may wait days)
			var nst := e.stage_of(nrun)
			var ncast: Dictionary = (nrun["cast"] as Dictionary).get(String(nst.get("who", "")), {})
			var was: Dictionary = ((StoryEngine.line(line_id).get("stages", {}) as Dictionary).get(String(res.get("stage", "")), {}) as Dictionary)
			var spk: Dictionary = (nrun["cast"] as Dictionary).get(String(was.get("who", "")), {})
			var where := StoryEngine.where_of(nst)
			var wait_left := maxi(0, e.due_day(nrun) - e.day)
			var j := next_words(spk, ncast, where, when_words(wait_left))
			var ways: Array = [_choice("close", StoryEngine.word("leave"))]
			var al: Dictionary = nst.get("along", {})
			if not al.is_empty() and wait_left > 0:
				_ctx["along"] = true
				ways.push_front(_choice("story:along", e.fmt(slot, nrun, String(al["text"])), StoryEngine.word("along_hint_one") if wait_left == 1 else StoryEngine.word("along_hint", {"days": wait_left})))
			_card.present({"title": String(StoryEngine.line(line_id).get("title", "")), "body": (note + "\n\n" if note != "" else "") + j,
				"choices": ways, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:757")
	sync(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd choose:758")
	return res


## He goes with the line's people to its next meeting (a march, a night in the tent) instead of waiting for its day in town:
## the days pass behind the card (ValleyPassage), he eats and sleeps as they do, and stands before the one he is to meet.
func go_along(lv: Node, line_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:765")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:766")
	var run := e.run_of(slot, line_id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:767")
	var why := ValleyRest.fight_refusal(lv, slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:768")
	if why != "":
		(lv.get(&"hud") as Object).call(&"show_toast", why)
		return {"ok": false, "why": "fight"}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:771")
	sync(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:772")
	var minutes := e.minutes_to_meeting(run)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:773")
	var st := e.stage_of(run)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:774")
	_close(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:775")
	last_result = {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:776")
	ValleyPassage.go(lv, minutes, String(StoryEngine.line(line_id).get("title", "")), e.fmt(slot, run, String((st.get("along", {}) as Dictionary).get("note", ""))),
		_arrive_along.bind(lv, line_id, String(run["stage"])))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd go_along:778")
	return {"ok": true, "choice": "story:along", "minutes": minutes}


func _arrive_along(lv: Node, line_id: String, stage: String) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:783")
	ValleyNeeds.of(lv).lived_along(slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:784")
	sync(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:785")
	var run := _engine(lv).run_of(slot, line_id)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:786")
	if String(run.get("state", "")) != "active" or String(run.get("stage", "")) != stage:
		return                                       # the world moved the line on meanwhile: he is where he was
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:788")
	var a: Dictionary = StoryEngine.anchors().get(String(_engine(lv).stage_of(run).get("at", "")), {})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:789")
	var at := anchor_pos(String(_engine(lv).stage_of(run).get("at", "")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:790")
	var face: Array = a.get("face", [at.x, at.z + 1.0])
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:791")
	var out := (Vector3(float(face[0]), 0.0, float(face[1])) - at).normalized()     # on the side the other one looks to
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:792")
	var stand := StandIns.low_ground(lv.get(&"world"), at + out * 1.8)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:793")
	(lv.get(&"world") as Object).call(&"teleport_player", lv.get(&"player_actor"), stand + Vector3(0.0, 0.1, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:794")
	(lv.get(&"player_actor") as Node3D).set(&"velocity", Vector3.ZERO)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:795")
	var ctrl: Variant = lv.get(&"player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _arrive_along:796")
	if ctrl is Object and is_instance_valid(ctrl):
		(ctrl as Object).set(&"cam_yaw", atan2(-(at.x - stand.x), -(at.z - stand.z)))


# ------------------------------------------------------------------ asking for work (the first hour's way in)

## Does this talk partner keep the Flagon? (Belorgard's resident with the role "tavernkeep": the innkeeper)
static func _keeps_the_flagon(talk: Object) -> bool:
	var zzt := Time.get_ticks_usec()
	var host: Node = talk.get(&"host") as Node if talk != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _keeps_the_flagon:805")
	var key := String(talk.get(&"talking_key")) if talk != null else ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _keeps_the_flagon:806")
	var ai: Variant = host.get(&"ai_director") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _keeps_the_flagon:807")
	var res: Object = (ai as Object).get(&"residents") as Object if ai is Object and ai != null and is_instance_valid(ai) else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _keeps_the_flagon:808")
	if res == null or key == "" or not res.has_method(&"agent"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _keeps_the_flagon:810")
	var a: Object = res.call(&"agent", key)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _keeps_the_flagon:811")
	return a != null and String((a.get(&"person") as Dictionary).get("role", "")) == "tavernkeep"


## ValleyTalk._decorate hook: the innkeeper can be asked "Anyone need a hand?" (before farewell).
## Before it, when a talk opens: one line of what the town makes of a great line that has ended (StoryEngine.town_line).
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if opening and not bool(out.get("closed", false)) and not OneVoice.spoken(out):
		_town_says(talk, out, npc)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_decorate:819")
	if bool(out.get("closed", false)) or not _keeps_the_flagon(talk):
		return out
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_decorate:821")
	out["menu"] = _with_ask(out.get("menu", []))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_decorate:822")
	return out


## Puts the town's word on an ended line, if it has one today, into the opening of this talk; the engine keeps that it was said.
static func _town_says(talk: Object, out: Dictionary, npc: int) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := talk.get(&"host") as LivingValley if talk != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:828")
	var e := _engine(lv) if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:829")
	if e == null or AwayTown.is_away(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:831")
	var slot := int(lv.local_slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:832")
	var t := e.town_line(slot, snapshot(lv.session), String(out.get("speaker", "")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:833")
	if t.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:835")
	e.town_told(slot, t)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:836")
	var lines: Array = out.get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:837")
	lines.append({"who": npc, "text": String(t["text"]), "kind": "stories"})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _town_says:838")
	out["lines"] = lines


## ValleyTalk._scene_choice hook: "stories:ask" ends the first hour's quiet for this slot and the innkeeper names who
## is asking for help and where. {} when it is not ours.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if choice != ASK_ID or talk == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:846")
	var host: Node = talk.get(&"host") as Node
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:847")
	var vl := ValleyLife.of(host) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:848")
	var vs: Variant = vl.provider(NAME) if vl != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:849")
	var svc: Object = talk.call(&"_service")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:850")
	var npc := int(talk.get(&"talking"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:851")
	var pid := int(talk.call(&"_player_person"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:852")
	if not (vs is ValleyStories) or svc == null or npc == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:854")
	var said := (vs as ValleyStories).ask(host)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:855")
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:856")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd talk_choice:857")
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": said, "kind": "request"}],
		"menu": _with_ask(svc.call(&"_menu", pid, npc, c, sess), true), "closed": false, "outcome": "stories_ask"}


# The innkeeper keeps her bar inside the Flagon in the evening (InnEvening, a scene of its own; the valley waits parked
# behind its door with the journey's session): the same row on her talk there, answered by the valley's stories.

static var _inn_said: Dictionary = {}          # the inn talk's last answer, for its menu


static func _behind_the_door(inn: Node) -> Node:
	var zzt := Time.get_ticks_usec()
	var l: Node = FlagonDoor.launcher_of(inn) if inn != null and bool(inn.call(&"is_interior")) else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _behind_the_door:869")
	var v: Variant = l.get(&"_parked_valley") if l != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _behind_the_door:870")
	return v as Node if v is Node and is_instance_valid(v) else null


## The inn talk's answer `resp` with the row "Anyone need a hand?" before farewell, when it is the innkeeper who speaks.
static func inn_decorate(inn: Node, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_inn_said = resp
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_decorate:876")
	var bubble: Object = inn.get(&"bubble")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_decorate:877")
	if bool(resp.get("closed", false)) or bubble == null or int(resp.get("npc", 0)) != int(bubble.get(&"store").call(&"person_by_key", &"marta")) \
			or _behind_the_door(inn) == null:
		return resp
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_decorate:880")
	var out := resp.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_decorate:881")
	out["menu"] = _with_ask(resp.get("menu", []))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_decorate:882")
	return out


## `again`: she has just named one; the row now asks for another (StoryEngine.ask_again).
static func _with_ask(menu_in: Array, again := false) -> Array:
	var zzt := Time.get_ticks_usec()
	var menu := menu_in.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _with_ask:888")
	var at := menu.size()
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _with_ask:889")
	for i in menu.size():
		var id := String((menu[i] as Dictionary).get("id", ""))
		if id == ASK_ID:
			return menu
		if id == "farewell":
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _with_ask:896")
	menu.insert(at, {"id": ASK_ID, "label": StoryEngine.word("ask.label_again" if again else "ask.label")})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _with_ask:897")
	return menu


## Her answer: who asks for help and where; the talk goes on with the menu it had.
static func inn_answer(inn: Node, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var lv := _behind_the_door(inn)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_answer:903")
	var vl := ValleyLife.of(lv) if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_answer:904")
	var vs: Variant = vl.provider(NAME) if vl != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_answer:905")
	var out := _inn_said.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_answer:906")
	if vs is ValleyStories:
		out["lines"] = [{"who": npc, "text": (vs as ValleyStories).ask(lv), "kind": "request"}]
		out["menu"] = _with_ask(out.get("menu", []), true)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd inn_answer:909")
	return out


## The local slot asks for work: StoryEngine.ask, then the words the innkeeper answers with (who and where, or why
## not).
func ask(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:916")
	if e == null:
		return StoryEngine.word("ask.none")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:918")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:919")
	e.join(slot)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:920")
	var was := String(e.slots[slot].get("lead", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:921")
	var lid := e.ask_again(slot, snapshot(lv.get(&"session")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:922")
	var other := was != "" and lid != was
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:923")
	if other and lv.get(&"session") != null:             # the one he left aside: its mark on the map fades
		var mk := MapKnowledge.of(lv.get(&"session"))
		if not mk.mark_of(slot, "story:" + was).is_empty():
			mk.confirm(slot, "story:" + was, "faded", "", e.day * StoryEngine.TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:927")
	sync(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:928")
	var run := e.run_of(slot, lid)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:929")
	if lid == "" or run.is_empty():
		return StoryEngine.word("ask.busy" if e.active_count(slot) >= StoryEngine.MAX_ACTIVE else "ask.none")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:931")
	var st := e.stage_of(run)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:932")
	var who := String(((run["cast"] as Dictionary).get(String(st.get("who", "")), {}) as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:933")
	var where := StoryEngine.where_of(st)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd ask:934")
	return StoryEngine.word("ask.other" if other else "ask.lead", {"who": who, "where": where.left(1).to_upper() + where.substr(1)})


# ------------------------------------------------------------------ effects on the world

## Carries out the world effects a choice, a clock or an ending handed back (the engine already applied its own).
func apply_effects(lv: Node, effects: Array) -> void:
	var zzt := Time.get_ticks_usec()
	for ef_v: Variant in effects:
		var ef: Dictionary = ef_v
		var ok := _apply_one(lv, ef)
		var row := ef.duplicate()
		row["ok"] = ok
		applied.append(row)
		if applied.size() > 200:
			applied.remove_at(0)


func _apply_one(lv: Node, ef: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _apply_one:953")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _apply_one:954")
	var cast: Dictionary = ef.get("cast", {})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _apply_one:955")
	var person := int(cast.get("ref", 0)) if String(cast.get("kind", "")) == "person" else 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _apply_one:956")
	var tick := int(s.get(&"chronicle").call(&"get_tick")) if s != null and s.get(&"chronicle") != null else 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _apply_one:957")
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _apply_one:958")
	match String(ef.get("do", "")):
		"purse":  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
			return _purse_move(lv, int(ef.get("by", 0)))
		"standing":                          # the realm that holds the town hears of it (the road's own path to it)
			return not WildEncounters.new()._standing(s, slot, String(ef.get("deed", "civic_service")), float(ef.get("by", 1.0))).is_empty()
		"expose":                            # a villain's false names are read out: the watch and the halls are after him
			var roll := VillainRoll.of(s)
			for vid: String in roll.active_ids() if roll != null and person != 0 else []:
				if int((roll.villains[vid] as Dictionary)["person"]) == person:
					roll.add_evidence(slot, vid)
					return bool(roll.act(slot, vid, "expose").get("ok", false)) and _deed(lv, int(DK["ACCUSE"]), person)
			return false
		"deed":
			return _deed(lv, int(DK.get(String(ef.get("kind", "")), 0)), person if person != 0 else int(ef.get("target", 0)))
		"kill":
			if person == 0:
				return false
			var qd: Object = s.get(&"quest_director")
			if qd == null:
				return false
			var r: Dictionary = qd.call(&"deed_kill_bandit_captain", s.get(&"chronicle"), slot, sid, person, s.get(&"quest_log"))
			return bool(r.get("ok", false))
		"nudge":
			var ch: Object = s.get(&"chronicle")
			if ch == null or person == 0:
				return false
			return bool(ch.call(&"nudge", person, int(StoryCast.TRAIT_IDS.get(String(ef.get("trait", "")), 0)), int(ef.get("by", 0))))
		"bounty":
			var res: Variant = ValleyCausalRipples._record_trial_crime(s, slot, {"deed_kind": String(ef.get("crime", "Assault")), "subtype": "story",
				"bounty_delta": int(ef.get("by", 50)), "confidence": 200, "traced": true, "witness_ids": []})
			return res != null
		"rumour":
			var ql: Object = s.get(&"quest_log")
			return ql != null and bool(ql.call(&"record_rumor", slot, {"rumor_id": "story_r_%d_%d" % [tick, String(ef.get("text", "")).hash()], "settlement_id": sid,
				"tick": tick, "text": String(ef.get("text", ""))}))
		"notice":
			var nf: Object = s.get(&"notice_feed")
			if nf == null or not nf.has_method(&"push_notice"):
				return false
			nf.call(&"push_notice", slot, "event.Story", {"text": String(ef.get("text", "")), "settlement_id": sid, "player_settlement_id": sid,
				"in_settlement": true, "tick": tick, "importance": 0.7})
			return true
		"proclaim":
			var bd: Variant = s.get(&"quest_board")
			if not (bd is Object) or bd == null:
				return false
			var procs: Array = (bd as Object).get(&"proclamations")
			procs.push_front({"quest_id": "story:%d:%d" % [tick, String(ef.get("text", "")).hash()], "kind": "story", "source": NAME,
				"title": String(ef.get("title", StoryEngine.word("proclaim_title"))), "text": String(ef.get("text", "")), "tick": tick,
				"date": ChronicleFormat.format_calendar_tick(tick), "settlement_id": sid})
			if procs.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
				procs.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)
			return true
		"pin":
			var surf: Variant = s.get(&"surfaces")
			if not (surf is Object):
				return false
			var ap := anchor_pos(String(ef.get("at", "")))  # play: the surfaces take a Vector2i (a Vector3 was refused, so no pin ever showed)
			(surf as Object).call(&"submit", slot, &"add_map_pin", {pos = Vector2i(roundi(ap.x), roundi(ap.z)), label = String(ef.get("label", ef.get("text", ""))), confidence = 80})
			(surf as Object).call(&"flush")
			return true
		"seat":
			return _seat(lv, person)
		"plot":
			if not s.has_method(&"plot_desk"):
				return false
			var desk: Object = s.call(&"plot_desk")
			if desk == null or not desk.has_method(&"issue"):
				return false
			var out: Dictionary = desk.call(&"issue", slot, String(ef.get("act", "start")))
			return bool(out.get("ok", false))
		"item":      # something to learn from, as pay (cloud SK): {do: item, thing: an id of data/magic/walked.json}
			var craft := ValleyMagicLife.craft(lv)
			return craft != null and craft.give_thing(slot, String(ef.get("thing", ""))) != 0
		"fight":
			return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _apply_one:1034")
	return false


## Records an act in the Chronicle (submit_deed by numeric kind, the slot's next client seq from QuestDirector).
func _deed(lv: Node, kind: int, target: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1040")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1041")
	if ch == null or kind == 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1043")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1044")
	var actor := 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1045")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			actor = int(row.get("person", 0))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1049")
	if actor == 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1051")
	var qd: Object = s.get(&"quest_director")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1052")
	var seq := int(qd.call(&"_next_seq_for_slot", ch, slot, s.get(&"quest_log"))) if qd != null and qd.has_method(&"_next_seq_for_slot") else 1
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1053")
	var targets: Array = [target] if target != 0 else []
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _deed:1054")
	return bool(ch.call(&"submit_deed", {"slot": slot, "bubble_seq": seq, "agent": actor, "kind": kind, "targets": targets,
		"place": int(s.get(&"active_settlement_id")), "witnesses": [actor], "magnitude": 1.0}))


## The last seating asked of the Chronicle: {claimant, realm, ok, reason} (reason: the Chronicle's seat_check token,
## or "figure" when the claimant is a story figure the Chronicle does not know, "no_binding" without the lever).
var last_seat: Dictionary = {}


## Seats the named claimant on their realm's throne (Chronicle submit_seat, OP_P_SEAT; the Chronicle names the
## realm's open plot or its last succession as the cause). Refused with the Chronicle's reason when the claimant is dead, already rules, or is a player's person.
func _seat(lv: Node, claimant: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1067")
	var ch: Object = s.get(&"chronicle") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1068")
	var slot := int(lv.get(&"local_slot"))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1069")
	last_seat = {"claimant": claimant, "realm": 0, "ok": false, "reason": "figure"}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1070")
	if ch == null or claimant == 0:
		return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1072")
	if not ch.has_method(&"submit_seat"):
		last_seat["reason"] = "no_binding"
		return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1075")
	var realm := 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1076")
	for n_v: Variant in ch.call(&"get_notables", 0):
		if n_v is Dictionary and int((n_v as Dictionary).get("id", 0)) == claimant:
			realm = int((n_v as Dictionary).get(StoryCast.FIELD_REALM_OF, 0))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1079")
	if realm == 0:
		realm = int(snapshot(s).get("realm", 0))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1081")
	last_seat["realm"] = realm
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1082")
	var actor := 0
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1083")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			actor = int(row.get("person", 0))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1087")
	var chk: Dictionary = ch.call(&"seat_check", actor, realm, claimant)   # signal_fit: ok the Chronicle's own (chronicle/src, OP_P_SEAT), asked for by has_method above
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1088")
	last_seat["reason"] = String(chk.get("reason", ""))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1089")
	if not bool(chk.get("ok", false)):
		return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1091")
	var qd: Object = s.get(&"quest_director")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1092")
	if qd == null or not qd.has_method(&"_next_seq_for_slot"):
		last_seat["reason"] = "no_seq"
		return false
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1095")
	var seq := int(qd.call(&"_next_seq_for_slot", ch, slot, s.get(&"quest_log")))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1096")
	last_seat["ok"] = bool(ch.call(&"submit_seat", actor, slot, realm, claimant, 0, seq))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1097")
	last_seat["seq"] = seq
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _seat:1098")
	return bool(last_seat["ok"])


# ------------------------------------------------------------------ a fight in a story

func fight_id() -> String:
	var zzt := Time.get_ticks_usec()
	return String(_fight.get("fid", ""))


## Puts a cast member on the ground before the player as a real fighter; the fight's end moves the story.
func start_fight(lv: Node, line_id: String, f: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var enc: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1110")
	if enc == null or not is_instance_valid(enc):
		var e := _engine(lv)
		if e != null:
			apply_effects(lv, e.fight_over(int(lv.get(&"local_slot")), line_id, false).get("effects", []))
		return {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1115")
	var cast: Dictionary = f.get("cast", {})
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1116")
	var player: Node3D = lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1117")
	var from := player.global_position if player != null else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1118")
	var fwd := Vector3(sin(float(player.get(&"face_yaw"))), 0.0, cos(float(player.get(&"face_yaw")))) if player != null else Vector3.FORWARD
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1119")
	var at := from + fwd * 2.4
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1120")
	var world: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1121")
	if world != null and world.get(&"landscape") != null:
		at.y = float(world.get(&"landscape").call(&"ground_y_at", at.x, at.z))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1123")
	var fid := "story_%s_%d" % [line_id, Time.get_ticks_msec() % 100000]
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1124")
	var spec := {"id": fid, "display_name": String(cast.get("name", "")), "kind": "chief", "faction": "story_" + line_id, "role": &"bandit",
		"gear_kit": StringName(String(f.get("gear", "outlaw"))), "archetype": String(f.get("archetype", "falchion")), "material_tier": "iron", "shield_kind": "",  # theme-lint: ok (combat spec keys and material tier ids)
		"armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh", "hp": float(f.get("hp", FIGHT_HP)), "poise": 30.0,  # theme-lint: ok (combat spec keys)
		"attack_damage": float(f.get("damage", FIGHT_DAMAGE)), "attack_poise": 12.0, "windup_sec": 0.55, "active_sec": 0.15, "recover_sec": 0.55,
		"guard_break": false, "move_speed": 3.0, "hostile": true, "pos": at, "patrol_points": [at], "person_seed": maxi(1, int(cast.get("ref", 7)) % 1000003),
		"loot_index": 0, "with_trail": false, "side": "b", "brain_id": "bandit_cleaver"}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1130")
	var fr: Dictionary = enc.call(&"spawn_battle_fighter", spec)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1131")
	if fr.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1133")
	fr["aggro"] = true
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1134")
	fr["state"] = "chase"
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1135")
	_fight = {"line": line_id, "fid": fid, "slot": int(lv.get(&"local_slot")), "at": at, "fall": lv.get(&"last_defeat")}
	zzt = LoadTrace.zz(zzt, "valley_stories.gd start_fight:1136")
	return {"fid": fid, "pos": at}


func _watch_fight(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _fight.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1142")
	var enc: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1143")
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1144")
	var line_id := String(_fight["line"])
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1145")
	if enc == null or not is_instance_valid(enc) or e == null:
		_fight = {}
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1148")
	var st: Dictionary = enc.call(&"get_target_status", String(_fight["fid"]))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1149")
	var won := not st.is_empty() and not bool(st.get("alive", true))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1150")
	var player: Node3D = lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1151")
	var gone := st.is_empty() or (player != null and player.global_position.distance_to(_fight["at"]) > FIGHT_GIVE_UP_M)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1152")
	var downed := not is_same(lv.get(&"last_defeat"), _fight["fall"])   # a fall is a new record (LivingValley.last_defeat), wherever he wakes
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _watch_fight:1153")
	if won or gone or downed:
		var slot := int(_fight["slot"])
		if not won and enc.has_method(&"remove_battle_fighter"):      # the victor goes his way: a second try must not find two of him
			enc.call(&"remove_battle_fighter", String(_fight["fid"]))
		_fight = {}
		var r := e.fight_over(slot, line_id, won)
		apply_effects(lv, r.get("effects", []))
		last_result = {"line": line_id, "text": StoryEngine.word("fight.won" if won else "fight.lost")}
		ValleyFirstHour.tell(lv, "%s: %s" % [String(StoryEngine.line(line_id).get("title", "")), String(last_result["text"])], "story")
		sync(lv)


# ------------------------------------------------------------------ bodies (visuals on only)

func _sync_bodies(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var enc: Object = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1169")
	if not StandIns.shown() or enc == null or not is_instance_valid(enc) or not bool(enc.get(&"visuals_built")):
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1171")
	var sp := spots(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1172")
	var sig := ""
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1173")
	for s: Dictionary in sp:
		sig += "%s:%s:%s|" % [String(s["line"]), String(s["at"]), String((s.get("who", {}) as Dictionary).get("name", ""))]
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1175")
	var left := marks(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1176")
	for m: Dictionary in left:
		sig += "%s:%s|" % [m["line"], m["ending"]]
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1178")
	if sig == _body_sig and _bodies != null and is_instance_valid(_bodies):
		return
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1180")
	_body_sig = sig
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1181")
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1183")
	var si := StandIns.make(lv, "StoryBodies%d" % (Time.get_ticks_msec() % 100000))
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1184")
	_bodies = si
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1185")
	var world: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1186")
	var e := _engine(lv)
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1187")
	for s: Dictionary in sp:
		var at := StandIns.low_ground(world, s["pos"])
		var a: Dictionary = StoryEngine.anchors().get(String(s["at"]), {})
		var face_v: Array = a.get("face", [0, 0])
		var yaw := StandIns.yaw_to(at, _door["door"] if a.has("door") and _door.has("door") else Vector3(float(face_v[0]), 0.0, float(face_v[1])))
		var who: Dictionary = s.get("who", {})
		var look := {"role": &"commoner", "person_seed": maxi(1, int(who.get("ref", 0)) % 1000003)}
		if String(s["line"]) != "":
			var run := e.run_of(int(lv.get(&"local_slot")), String(s["line"]))
			var role := String(s.get("role", e.stage_of(run).get("who", "")))
			var spec: Dictionary = ((StoryEngine.line(String(s["line"])).get("roles", {}) as Dictionary).get(role, {}) as Dictionary)
			var lk: Dictionary = spec.get("look", {})
			for k: String in lk.keys():
				look[k] = StringName(String(lk[k])) if k in ["role", "gear_kit", "wealth", "sex", "age_band"] else lk[k]
			si.person("story_" + String(s["line"]), look, at, yaw, StringName(String(spec.get("pose", "idle_look"))), StringName(String(spec.get("holds", ""))))
		else:
			si.person("story_singer", {"role": &"commoner", "wealth": &"poor"}, at, yaw, &"idle_look", &"lute")
	zzt = LoadTrace.zz(zzt, "valley_stories.gd _sync_bodies:1204")
	for m: Dictionary in left:
		var model := String(m["prop"])
		var lift := float((AiVoxelModels.model(model).get("origin", [0, 0, 0]) as Array)[1]) * AiVoxelModels.voxel_m(AiVoxelModels.model(model))   # a thing made to be held stands on the ground here
		var at := StandIns.low_ground(world, m["pos"], 0.4)
		si.prop(model, at + Vector3(0.0, lift, 0.0), StandIns.yaw_to(at, anchor_pos(String(m["at"]))))
