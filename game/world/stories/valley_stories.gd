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
const HANDS_M := 1.9                 # a piece of the work he does himself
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
var _fights := 0                          # fights begun since the journey was opened
var _bodies: Node3D = null
var _body_sig := ""
var _hand_spots := {}                 # "<line>:<choice>" -> where the pieces of that work lie
var _told: Dictionary = {}                # "line:stage" journal lines already written to the quest log
var last_result: Dictionary = {}
var applied: Array[Dictionary] = []       # every world effect carried out {do, ok, ...} (tests and the doc read it)
## Tests only (test_story_play_* --planted): true switches the way to the meetings off (no map marks, no compass goal,
## no lead told), as before the play pass.
static var planted_no_way := false


# ------------------------------------------------------------------ the Chronicle snapshot

## StoryEngine's input from the live Chronicle and the journey. {} when no Chronicle.
static func snapshot(session: Object) -> Dictionary:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	if ch == null:
		return {}
	var sid := AwayTown.home_of(session) if AwayTown.is_away(session) else int(session.get(&"active_settlement_id"))   # cloud Y: theirs is the home town
	var setl := {}
	var realm := 0
	for s_v: Variant in ch.call(&"get_settlements"):
		var s: Dictionary = s_v
		setl[int(s["id"])] = {"x": int(s.get("x", 0)), "z": int(s.get("z", 0)), "unrest": float(s.get("unrest", 0.0)), "name": String(s.get("name", "")),
			"owner": int(s.get("owner", 0)), "ruined": int(s.get("ruined", 0)), "besieged": bool(s.get("besieged", false)), "famine": bool(s.get("famine", false)),
			"prosperity": float(s.get("prosperity", 0.0)), "population": int(s.get("population", 0)), "food_days": float(s.get("food_days", 0.0))}
		if int(s["id"]) == sid:
			realm = int(s.get("owner", 0))
	var realms: Array = ch.call(&"get_realms")
	var realm_name := ""
	for r: Variant in realms:
		if int((r as Dictionary).get("id", 0)) == realm:
			realm_name = String((r as Dictionary).get("name", ""))
	var home_name := String(session.call(&"settlement_name", sid)) if session.has_method(&"settlement_name") else ""
	var journey: Dictionary = session.get(&"journey") if session.get(&"journey") is Dictionary else {}
	var op: Dictionary = journey.get("opening", {}) if journey.get("opening") is Dictionary else {}
	var bg: Dictionary = journey.get("background", {}) if journey.get("background") is Dictionary else {}
	var past := {"family": String(bg.get("archetype", "")), "preset": String(op.get("preset", "")), "tie": String(op.get("kind", "")),
		"partner_id": int(op.get("partner_id", 0)), "partner_name": String(op.get("partner_name", "")), "title": String(bg.get("title", ""))}
	var players: Array = []
	for row: Variant in ch.call(&"players"):
		if row is Dictionary and int((row as Dictionary).get("person", 0)) != 0:
			players.append(int((row as Dictionary)["person"]))
	# cloud PR: how many guilds this world keeps, and the man who buys up the town's trade (the villains are cast first)
	var guilds := int(TownWorld.levels(TownWorld.JK.overrides_of(session))["guilds"])  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
	var master := 0
	var roll := VillainRoll.of(session)
	if roll != null and VillainRoll.trade_rule(realms.filter(func(r: Variant) -> bool: return int((r as Dictionary).get("id", 0)) == realm).reduce(func(_a: Variant, r: Variant) -> Variant: return r, {})):
		if roll.day < 0:
			roll.advance(ValleyVillains.snapshot(session))
		if roll.live_of("monopolist") != "":
			master = int((roll.villains[roll.live_of("monopolist")] as Dictionary)["person"])
	var lost := {}                       # whom a notice calls missing: not cast, and asks for nobody
	var qd: Object = session.get(&"quest_director")
	for q: Dictionary in (qd.call(&"get_quests_by_state", "active") if qd != null else []):
		if String(q.get("situation_kind", "")) == "missing_person" and q.get("subject_ids") is Array and not (q["subject_ids"] as Array).is_empty():
			lost[int(q["subject_ids"][0])] = true
	var pb := PleaBook.of(session)       # who lost by him, and whom he helped (StoryCauses.LEFT)
	var own := {}
	for sl: int in (pb._slots.keys() if pb != null else []):
		own[sl] = []
		for run: Dictionary in pb.runs(sl).values():
			(own[sl] as Array).append_array(StoryCauses.past_rows(run))
	return {"own": own, "news": StoryCauses.news(ch, int(ch.call(&"get_tick")) / StoryEngine.TICKS_PER_DAY), "missing": lost, "hungry": TownWorld.is_hungry(TownWorld.JK.overrides_of(session)), "rules": TownWorld.JK.overrides_of(session), "guilds": guilds, "trade_master": master, "players": players, "seed": int(session.get(&"world_seed")), "day": int(ch.call(&"get_tick")) / StoryEngine.TICKS_PER_DAY, "tick": int(ch.call(&"get_tick")), "home": sid,  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
		"home_name": home_name, "realm": realm, "realm_name": realm_name, "settlements": setl, "realms": realms,
		"done": done_by(session), "notables": ch.call(&"get_notables", 0), "sites": ch.call(&"get_sites", ""), "parties": ch.call(&"get_parties"), "past": past}


## The small matters each slot has ended himself, out of which a great line may grow: {slot: [{of, end, day, there, whom}]}. A notice
## of the board ("plea:<kind>"), a village's matter ("village:<matter>"), a resident's errand ("errand:<id>"). What others ended, and what he let be, is none.
static func done_by(session: Object) -> Dictionary:
	var out := {}
	var qb: Object = session.get(&"quest_board") as Object
	var eng := StoryEngine.of(session)
	for slot: int in (eng.slots.keys() if eng != null else []):
		var l: Array = []
		for r: Dictionary in PleaBook.of(session).runs(slot).values():
			if String(r.get("end", "")) != "" and int(r.get("end_day", -1)) >= 0:
				var asks: Dictionary = (r["people"] as Dictionary).get(String((PleaBook.run_def(r).get("first", [""]) as Array)[0]), {})
				l.append({"of": "plea:" + String(r["scene"]), "end": String(r["end"]), "day": int(r["end_day"]), "there": "", "whom": String(asks.get("name", "")).get_slice(" ", 0)})
		for r: Dictionary in HamletBook.of(session).runs(slot).values():
			if HamletBook.over(r) and String(r["end"]) != HamletBook.LEFT:
				l.append({"of": "village:" + String(r["matter"]), "end": String(r["end"]), "day": int(r["end_day"]), "there": String(r["v"]["village"]), "whom": ""})
		for k: String in (qb.get(&"asked_state") as Dictionary if qb != null else {}):
			var st: Dictionary = qb.get(&"asked_state")[k]
			if k.get_slice(":", 0).to_int() == slot and st.has("done") and st.has("way"):
				l.append({"of": "errand:" + k.get_slice(":", 1), "end": String(st["way"]), "day": int(st["done"]), "there": "", "whom": ""})
		out[slot] = l
	return out


## The stories' lasting price term (StoryEngine.price_bp, within +-25%) on every good of the town's price board, after
## the Chronicle's prices and a siege's are set (ValleySession._sync_market_prices_from_chronicle).
static func apply_market(session: Object) -> void:
	var e := StoryEngine.of(session)
	var surf: Variant = session.get(&"surfaces") if session != null else null
	if e == null or (e.price_bp == 0 and e.good_bp.is_empty()) or not (surf is Object) or surf == null:
		return
	var m: Dictionary = (surf as Object).get(&"market").price_mult_bp
	for g: Variant in m.keys():
		m[g] = clampi(int(m[g]) * (ValleySurfaces.BP + e.price_bp + int(e.good_bp.get(String(g), 0))) / ValleySurfaces.BP, ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP)


static func _engine(lv: Node) -> StoryEngine:
	var s: Variant = lv.get(&"session") if lv != null else null
	return StoryEngine.of(s as Object) if s is Object else null


## Brings the stories up to the Chronicle's day, carries out what the world's answer queued, writes the journal.
func sync(lv: Node) -> int:
	var e := _engine(lv)
	if e == null:
		return 0
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	if ch == null:
		return 0
	var slot := int(lv.get(&"local_slot"))
	e.join(slot)
	_door = FlagonDoor.of(lv).entry() if lv is LivingValley and (lv as LivingValley).world != null else {}
	_out = out_village(lv)
	StoryEngine.village = String(_out.get("name", ""))
	var cur_tick := int(ch.call(&"get_tick"))
	var cur_day := cur_tick / StoryEngine.TICKS_PER_DAY
	var ad: Variant = lv.get(&"ai_director")
	var ck: Variant = (ad as Object).get(&"clock") if ad is Object and is_instance_valid(ad) else null
	var market: Array = []
	if ck is ValleyClock:                # the town's market day, which the sky's clock counts, in the Chronicle's days
		var every := (ck as ValleyClock).market_day_every
		market = [every, cur_day + posmod((ck as ValleyClock).market_day_offset - (ck as ValleyClock).day(), every)]
	var n := 0
	var need_full := e.day < 0 or cur_day > e.day
	if not need_full:
		var cur_min := cur_day * StoryEngine.TICKS_PER_DAY + posmod(cur_tick, StoryEngine.TICKS_PER_DAY)
		for s_v: Variant in e.slots.keys():
			var sl: Dictionary = e.slots[s_v]
			var q := int(sl.get("quiet_until", -1))
			if not bool(sl.get("asked", false)) and q >= 0 and e.now_min < q and cur_min >= q:
				need_full = true
				break
		if not need_full:
			var qd: Object = s.get(&"quest_director")
			if qd != null:
				for q_v: Variant in qd.call(&"get_quests_by_state", "active"):
					if q_v is Dictionary and String((q_v as Dictionary).get("situation_kind", "")) == "missing_person":
						need_full = true
						break
	if need_full:
		var snap := snapshot(s)
		if snap.is_empty():
			return 0
		if not market.is_empty():
			snap["market"] = market
		if e.day < 0 or int(snap["day"]) > e.day:
			n = e.advance(snap)
			StoryWishes.poll(lv)        # once a day: what he could have by now, and nobody has told him
		else:
			e.see_hour(snap)         # the hour moves within the day: a night meeting comes and goes, the first hour ends
	else:
		var light := {"tick": cur_tick, "day": cur_day}
		if not market.is_empty():
			light["market"] = market
		e.see_clock(light)
	for o: Dictionary in e.drain(slot):
		apply_effects(lv, o.get("effects", []))
	_tell(lv, e, slot)
	_wayfind(lv, e, slot)
	return n


func on_valley_tick(lv: Node, dt: float) -> void:
	_lv_ref = weakref(lv)
	_poll_t -= dt
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
		_sync_bodies(lv)
		_call_out(lv)
		_tell_him(lv)
	_watch_fight(lv)


## A thing he had taken up and then let run out is told to him once, on a card, when nothing else asks for him: who said "the
## wall" and slept through the night read of it on the notice board or not at all.
func _tell_him(lv: Node) -> void:
	var e := _engine(lv)
	if e == null or planted_no_way or bool(lv.get(&"_in_dungeon")) or (_card != null and is_instance_valid(_card) and not _ctx.is_empty()) \
			or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		return
	var slot := int(lv.get(&"local_slot"))
	var run := e.untold(slot)
	var ce: Variant = lv.get(&"combat_encounters")
	if run.is_empty() or (ce is Object and is_instance_valid(ce) and bool((ce as Object).call(&"is_player_in_combat", slot))):
		return
	run["untold"] = 0
	_ctx = {"line": String(run["line"])}
	last_result = {"line": String(run["line"]), "text": StoryEngine.last_note(run)}
	_present(lv)


## The one who asks for him calls out the first time he comes by, in the bark strip's own rules (never over another's words, not
## in a talk or over a card). A hook that is "told" is not said by anybody: the small hand in his purse.
func _call_out(lv: Node) -> void:
	var body := lv.get(&"player_actor") as Node3D
	var ai: Variant = lv.get(&"ai_director")
	var e := _engine(lv)
	if body == null or e == null or planted_no_way or not (ai is AiDirector) or (_card != null and is_instance_valid(_card)):
		return
	var slot := int(lv.get(&"local_slot"))
	for s: Dictionary in spots(lv):
		if not bool(s.get("lead", false)) or StoryEngine.beside(String(s["line"])):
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
## the current meeting (what he is to do, where, at what hour, why) and whose notes grow by one line a stage; an ending settles it; a line put
## aside is marked moot. A lead is not in the journal: it is a person you have not yet spoken to.
func _tell(lv: Node, e: StoryEngine, slot: int) -> void:
	var session: Object = lv.get(&"session")
	var ql: Object = session.get(&"quest_log") if session != null else null
	if ql == null or not ql.has_method(&"ensure_slot"):
		return
	var tick := e.day * StoryEngine.TICKS_PER_DAY
	var sid := int(session.get(&"active_settlement_id"))
	var accepted: Dictionary = (ql.call(&"ensure_slot", slot) as Dictionary).get("accepted", {})
	for j: Dictionary in e.journal(slot):
		var qid := "story:" + String(j["line"])
		var state := String(j["state"])
		if state == "lead":
			continue
		if state == "asleep":               # a mod's story, and the mod is off: the journal says so
			if accepted.has(qid) and String((accepted[qid] as Dictionary).get("status", "")) == "active":
				(accepted[qid] as Dictionary)["objective"] = String(j["why"])
			continue
		if state == "active" and String((accepted.get(qid, {}) as Dictionary).get("status", "")) != "active":
			_come_again(accepted, qid, String(j["line"]))
		var key := "%s:%s:%s" % [String(j["line"]), String(j["stage"]), state]
		var obj := StoryEngine.goal_words(String(j["title"]), String(j["task"]), String(j["spot"]), String(j["why"]))
		var left := int(j["clock_days"])
		var task := {"aim": StoryEngine.word("journal.aim", {"task": String(j["task"]), "spot": String(j["spot"])}), "who": String(j["who"]), "why": String(j["why"]), "scale": int(j["scale"]),
			"due": e.day + left if left >= 0 else -1, "if_late": StoryEngine.word("if_late") if left >= 0 else "", "fresh": bool(j["sent"])}
		if _told.has(key):
			# play: the objective counts the days of a wait down (the goal line says when, not only where)
			if state == "active" and accepted.has(qid) and String((accepted[qid] as Dictionary).get("status", "")) == "active":
				(accepted[qid] as Dictionary)["objective"] = obj
				_clock(accepted[qid], int(j["clock_days"]))
				ql.call(&"set_task", slot, qid, task.merged({"fresh": false}, true))
			continue
		_told[key] = true
		var at_once := state == "done" and not accepted.has(qid) and StoryEngine.answered(e.run_of(slot, String(j["line"])))     # begun and ended on one card
		if state == "active" or at_once:
			if not accepted.has(qid):
				ql.call(&"accept_quest", slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": sid,
					"giver_name": String(j["who"]), "player_linked": true,
					"surfaces": {"title": String(j["title"]), "objective": obj, "journal_full": String(j["why"])},
					"clock": {"clock_kind": "standard" if int(j["clock_days"]) >= 0 else "none", "days_remaining": maxi(0, int(j["clock_days"]))}}, tick)
				if not at_once:
					ql.call(&"pin_quest", slot, qid)  # play: the line the player just said yes to is the goal line's business
			else:
				var q: Dictionary = accepted[qid]
				if String(q.get("status", "")) == "active":
					q["objective"] = obj
					q["giver_name"] = String(j["who"])
					_clock(q, int(j["clock_days"]))
					var notes: Array = q.get("notes", [])
					if not (String(j["why"]) in notes):
						notes.append(String(j["why"]))
						ql.call(&"turn_aim", slot, qid)        # (a new stage; after a load the same words stand there already)
			ql.call(&"set_task", slot, qid, task)
		if state != "active" and accepted.has(qid) and String((accepted[qid] as Dictionary).get("status", "")) == "active":
			if state == "done":
				ql.call(&"complete_quest", slot, qid, tick, String(j.get("ending_title", "")) + ": " + String(j.get("ending_text", "")))
			else:
				ql.call(&"mark_moot", slot, qid, tick, "left", StoryEngine.word("put_aside_done"))


## A short story that comes round again (StoryEngine.SEASON_AGAIN_DAYS), or one put aside and taken up after all, has a page of its own: the
## one that is settled keeps its place among the settled, under its own day, and what was told then is told anew.
func _come_again(accepted: Dictionary, qid: String, line: String) -> void:
	if accepted.has(qid):
		var old: Dictionary = accepted[qid]
		var was := "%s@%d" % [qid, int(old.get("closed_tick", 0))]
		old["quest_id"] = was
		accepted[was] = old
		accepted.erase(qid)
	for k: String in _told.keys():            # also of a first time that ended without him: else the second could never end in the journal
		if k.begins_with(line + ":"):
			_told.erase(k)


## The days a journal entry shows: they count down, and a stage nothing presses shows none (it read "0 days left", QA 30 Dec).
static func _clock(entry: Dictionary, days: int) -> void:
	entry["clock_kind"] = "standard" if days >= 0 else "none"
	entry["days_remaining"] = maxi(0, days)


## " (tomorrow)" / " (in 3 days)" / "" for a meeting that waits `days` more days.
static func when_words(days: int) -> String:
	if days <= 0:
		return ""
	return StoryEngine.word("when.one") if days == 1 else StoryEngine.word("when.many", {"days": days})


## What a pin says of the hour: ", in 2 days", ", after dark" when the meeting keeps hours that are not now, else "".
static func pin_when(e: StoryEngine, run: Dictionary) -> String:
	var st := e.stage_of(run)
	var days := maxi(0, e.due_day(run) - e.day)
	if days > 0:
		return when_words(days)
	if e.minutes_to_hours(st) > 0:
		return ", " + String(StoryEngine.span(String(st["hours"])).get("when", ""))
	return ""


## Who of the great lines asks for the local player now, in the words he was told it with; "" for nobody.
static func calling(lv: Node) -> String:
	var e := StoryEngine.of(lv.get(&"session") as Object) if lv != null and lv.get(&"session") != null else null
	if e == null:
		return ""
	var slot := int(lv.get(&"local_slot"))
	for j: Dictionary in e.journal(slot):
		if String(j["state"]) == "lead" and not e.hushed(slot, String(j["line"])) and not StoryEngine.beside(String(j["line"])):
			return _lead_words(j)
	return ""


static func _lead_words(j: Dictionary) -> String:
	return StoryEngine.word("lead_told", {"who": String(j["who"]), "where": String(j["where"])})


## Play (docs/cloud/mq/PLAY.md): a way to every meeting. One map mark per line (MapKnowledge, id "story:<line>") at
## the anchor of its current meeting, or of the lead's first, named "who (title)"; faded when the line closes. A new
## lead is told once ("X is asking for you, at Y", paced by the first hour's gate). The compass ribbon's goal mark
## (ValleyHUD.goal_point) points at the meeting the goal line names, else at the lead when the goal line is idle.
func _wayfind(lv: Node, e: StoryEngine, slot: int) -> void:
	var session: Object = lv.get(&"session")
	if session == null or planted_no_way:
		return
	var mk := MapKnowledge.of(session)
	var tick := e.day * StoryEngine.TICKS_PER_DAY
	var hud: Variant = lv.get(&"hud")
	var goal := String((hud as Object).call(&"goal_text")) if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"goal_text") else ""
	var point := Vector3.INF
	var lead_point := Vector3.INF
	var first := OrientationLine.of(session)
	for j: Dictionary in e.journal(slot):
		var line_id := String(j["line"])
		var id := "story:" + line_id
		var state := String(j["state"])
		if not (state in ["lead", "active"]):
			if StoryEngine.word_waiting(e.run_of(slot, line_id)) != "":
				_wayfind_after(lv, e, slot, line_id, String(j["title"]), mk, tick)
				continue
			if not mk.mark_of(slot, id).is_empty() and String(mk.mark_of(slot, id).get("state", "")) != "faded":
				mk.confirm(slot, id, "faded", "", tick)
			continue
		if state == "lead" and e.hushed(slot, line_id):
			if not mk.mark_of(slot, id).is_empty() and String(mk.mark_of(slot, id).get("state", "")) != "faded":
				mk.confirm(slot, id, "faded", "", tick)      # marked on the first tick, before his own line had begun
			continue                    # the first hour's quiet (MQ night): this lead is not offered yet
		if state == "lead" and StoryEngine.beside(line_id):
			continue                    # it hangs on the board, and nobody runs after him with it
		var where := anchor_pos(e.next_at(e.run_of(slot, line_id)))
		# play: the pin says when, too; while the guided road holds the goal line nothing else on screen does (PLAY.md G12), and a lead has no goal line at all
		var words := StoryEngine.word("pin.lead" if state == "lead" else "pin.meet", {"who": String(j["who"]), "title": String(j["title"]),
			"when": pin_when(e, e.run_of(slot, line_id))})
		if not StoryEngine.hands_of(e.run_of(slot, line_id)).is_empty():       # his own work lies there, and nobody waits
			words = StoryEngine.word("pin.hands", {"task": String(j["task"]).left(1).to_upper() + String(j["task"]).substr(1), "title": String(j["title"])})
		var m := mk.mark_of(slot, id)
		if m.is_empty() or String(m.get("state", "")) == "faded" or String(m.get("words", "")) != words or (m.get("pos", []) as Array) != [roundi(where.x), roundi(where.z)]:
			mk.mark(slot, {"id": id, "kind": "story", "pos": where, "words": words, "source": NAME, "state": "known", "tick": tick})
		if state == "lead":
			lead_point = where
			if first != null and first.rests(slot):
				e.run_of(slot, line_id)["came"] = true
			if goal != "" and _lead_words(j).begins_with(goal):
				point = where
			var tkey := "lead:%s:%d" % [line_id, int(e.run_of(slot, line_id).get("started", 0))]
			if not _told.has(tkey) and (e.active_count(slot) == 0 or not e.story_day(slot)):      # not over a meeting of the line he is in
				_told[tkey] = true
				ValleyFirstHour.tell(lv, _lead_words(j), "story")
		elif goal != "" and goal.begins_with(String(j["title"]) + ":"):
			point = where
		if state == "active":
			_tell_when_due(lv, e, e.run_of(slot, line_id), j)
	if point == Vector3.INF:
		point = ValleyPleas.goal_point(lv, goal)     # the goal line names somebody a notice is about
	if point == Vector3.INF and goal == UiPanelModel.shared_strings().tr_key("hud.goal.free"):
		point = lead_point
	elif point == Vector3.INF and goal != "":
		var idle := FreeGoal.read(lv)
		if String(idle["words"]).begins_with(goal):
			point = idle["at"]           # INF when nothing is known of a place: no mark
	if hud is Object and is_instance_valid(hud) and "goal_point" in (hud as Object):
		(hud as Object).set(&"goal_point", point)


## Where to go next, and because of what: the stage's journal sentence says who sends him or which deed of his leads there (`why`), then who,
## where and when. The one he spoke to does not say it: half of them would never have ("Look for ...", said the man he had just fought).
static func next_words(why: String, next: Dictionary, where: String) -> String:
	var way := StoryEngine.word("next_meeting", {"who": String(next.get("name", "")), "where": where})
	return way if why == "" or planted_no_cause else why + "\n\n" + way


static var planted_no_cause := false      # tests: as it was, the next one's name and place, and no reason to go there


## A meeting he has waited for is told once when its day and hour come: while the guided road holds the goal line nothing
## else on the screen says so (docs/cloud/mq/PLAY.md G16). One that is due the moment it is agreed was told by the card.
func _tell_when_due(lv: Node, e: StoryEngine, run: Dictionary, j: Dictionary) -> void:
	var key := "due:%s:%s" % [String(run["line"]), String(run["stage"])]
	if not e.ready(run):
		_told[key] = false
	elif _told.has(key) and not bool(_told[key]):
		_told[key] = true
		ValleyFirstHour.tell(lv, StoryEngine.word("due_told", {"who": String(j["who"]), "where": String(j["where"]), "title": String(j["title"])}), "story")


## The morning after an ending, and a week after it (StoryEngine.WORDS): one map mark at the one who has a word for the player, told once; no goal line, no compass.
func _wayfind_after(lv: Node, e: StoryEngine, slot: int, line_id: String, title: String, mk: MapKnowledge, tick: int) -> void:
	var run := e.run_of(slot, line_id)
	var which := StoryEngine.word_waiting(run)
	var af := StoryEngine.after_of(run, which)
	var who := String(((run["cast"] as Dictionary).get(String(af.get("who", "")), {}) as Dictionary).get("name", ""))
	var id := "story:" + line_id
	var where := anchor_pos(String(af.get("at", "")))
	var words := StoryEngine.word("pin.after", {"who": who, "title": title})
	var m := mk.mark_of(slot, id)
	if m.is_empty() or String(m.get("words", "")) != words or String(m.get("state", "")) == "faded":
		mk.mark(slot, {"id": id, "kind": "story", "pos": where, "words": words, "source": NAME, "state": "known", "tick": tick})
	var tkey := which + ":" + line_id
	if not _told.has(tkey):
		_told[tkey] = true
		ValleyFirstHour.tell(lv, StoryEngine.word("after.told", {"who": who, "where": StoryEngine.where_name(String(af.get("at", "")))}), "story")


## The goal line's words for the local slot when a great line it has taken up has its meeting now, "" when none has: the
## pinned line's first, else the one that has waited longest. It goes before the guided road's errand, which keeps
## (ValleyFirstHour.goal): somebody stands there and waits, and may not wait long.
static func due_goal(lv: Node) -> String:
	var slot := int(lv.get(&"local_slot"))
	var id := due_quest(lv, slot)
	if id == "":
		return ""
	return String(((lv.get(&"session") as Object).get(&"quest_log") as PlayerQuestLog).get_entry(slot, id).get("objective", ""))


## That meeting's journal id ("story:<line>"), "" when none is due: what the goal line, the compass and the mark in the world
## all follow (QuestGoal.tracked).
static func due_quest(lv: Node, slot: int) -> String:
	var e := _engine(lv)
	if e == null or planted_no_way or AwayTown.is_away(lv):
		return ""
	var ql: Variant = (lv.get(&"session") as Object).get(&"quest_log")
	if not e.slots.has(slot) or not (ql is PlayerQuestLog) or not (ql as PlayerQuestLog).has_slot(slot):
		return ""
	var pin := (ql as PlayerQuestLog).get_pinned_quest_id(slot)
	var best := ""
	var since := 1 << 30
	for lid: String in e.runs(slot).keys():
		var run: Dictionary = e.runs(slot)[lid]
		var id := "story:" + lid
		if String(run.get("state", "")) != "active" or not e.ready(run) or String((ql as PlayerQuestLog).get_entry(slot, id).get("status", "")) != "active":
			continue
		var day_due := -1 if id == pin else e.due_day(run)
		if day_due < since:
			since = day_due
			best = id
	return best


const PEACE_M := 45.0
## Tests only (test_story_den): beasts care nothing for a meeting, as before.
static var planted_no_peace := false


## Does a meeting somebody has agreed to stand open within PEACE_M of `at`? The beasts that live there start on nobody meanwhile
## (ValleyPlaces._calm_pack): the wood sent him to the stones to stand still, and the wolves' den is twenty metres off. From the
## morning of its day, so that he may come early; until it is held. A blow still wakes them.
static func keeps_peace(lv: Node, at: Vector3) -> bool:
	var e := _engine(lv)
	if e == null or planted_no_peace or AwayTown.is_away(lv):
		return false
	for slot: Variant in e.slots:
		for run: Dictionary in (e.runs(int(slot)) as Dictionary).values():
			if String(run.get("state", "")) != "active" or e.due_day(run) > e.day:
				continue
			var a := anchor_pos(String(e.stage_of(run).get("at", "")))
			if Vector2(a.x - at.x, a.z - at.z).length() <= PEACE_M:
				return true
	return false


## The soonest meeting he has agreed to that is not held yet: {who, minutes}, {} when there is none (the wait card).
static func next_meeting_in(lv: Node) -> Dictionary:
	var e := _engine(lv)
	if e == null or AwayTown.is_away(lv):
		return {}
	var slot := int(lv.get(&"local_slot"))
	var best := {}
	for run: Dictionary in (e.runs(slot) as Dictionary).values() if e.slots.has(slot) else []:
		if String(run.get("state", "")) != "active":
			continue
		if e.ready(run):
			return {}                                 # somebody waits for him already
		var m := e.minutes_to_meeting(run)
		if m > 0 and (best.is_empty() or m + 5 < int(best["minutes"])):
			best = {"minutes": m + 5, "who": String(((run["cast"] as Dictionary).get(String(e.stage_of(run).get("who", "")), {}) as Dictionary).get("name", ""))}
	return best


# ------------------------------------------------------------------ where they are met

## An anchor with "door" [aside, out] stands that many metres from the Flagon's own door, wherever this town has it
## (_door, read off FlagonDoor at every sync); "at" is for a world without one.
static var _door: Dictionary = {}
## An anchor with "village" stands where the road comes into the village nearest home, beside it, and looks along to its middle
## (_out, read off the country at every sync: {pos, face, name, rec, hid}); "at" is for a world without a country.
static var _out: Dictionary = {}
const OUT_ASIDE_M := 3.6


## The village a line's people go out to: the nearest to the town, whatever is going on there. {} without a country.
static func out_village(lv: Node) -> Dictionary:
	var sc := SettlementTalk.crowd_of(lv)
	var best: Dictionary = {}
	for t: SettlementCrowd.Town in (sc.towns if sc != null else []):
		if best.is_empty() or (t.rec["pos"] as Vector2).length_squared() < (best["pos"] as Vector2).length_squared():
			best = t.rec
	if best.is_empty():
		return {}
	var c: Vector2 = best["pos"]
	var gate: Vector2 = best["arrival"]
	var back := (gate - c).normalized()
	var at := gate + back * 2.0 + back.orthogonal() * OUT_ASIDE_M
	return {"pos": Vector3(at.x, 0.0, at.y), "face": Vector3(c.x, 0.0, c.y), "name": String(best["name"]), "rec": String(best["id"]), "hid": String(best["hamlet_id"])}


## Where the one who stands at an anchor looks.
static func anchor_face(anchor_id: String) -> Vector3:
	var a: Dictionary = StoryEngine.anchors().get(anchor_id, {})
	if a.has("village") and not _out.is_empty():
		return _out["face"]
	if a.has("door") and _door.has("door"):
		return _door["door"]
	var f: Array = a.get("face", [0, 0])
	return Vector3(float(f[0]), 0.0, float(f[1]))


static func anchor_pos(anchor_id: String) -> Vector3:
	var a: Dictionary = StoryEngine.anchors().get(anchor_id, {})
	if a.has("door") and _door.has("door"):
		var od: Vector3 = _door["out_dir"]
		var by: Array = a["door"]
		var at: Vector3 = (_door["door"] as Vector3) + od.cross(Vector3.UP).normalized() * float(by[0]) + od * float(by[1])
		return Vector3(at.x, 0.0, at.z)
	if a.has("village") and not _out.is_empty():
		return _out["pos"]
	var p: Array = a.get("at", [0, 0])
	return Vector3(float(p[0]), 0.0, float(p[1]))


## Today's meetings for the local slot, each at its anchor: [{line, at, pos, who, lead}]. Two lines meeting at one
## anchor share it (the card offers the first; the next waits its turn): one body per anchor.
func spots(lv: Node) -> Array:
	var e := _engine(lv)
	if e == null or AwayTown.is_away(lv):   # cloud Y: they are met in the home town
		return []
	var out: Array = []
	var used := {}
	for m: Dictionary in e.meetings(int(lv.get(&"local_slot"))):
		var at := String(m["at"])
		if used.has(at) or (not _fight.is_empty() and String(_fight.get("line", "")) == String(m["line"])):
			continue
		used[at] = true
		m["pos"] = anchor_pos(at)
		out.append(m)
	for m: Dictionary in e.about(int(lv.get(&"local_slot"))) if _fight.is_empty() else []:      # on business of their own, where nobody waits for him
		if not used.has(String(m["at"])):
			used[String(m["at"])] = true
			m["pos"] = anchor_pos(String(m["at"]))
			out.append(m)
	if not e.songs.is_empty() or _sings_tonight(lv, e):
		out.append({"line": "", "singer": true, "at": "singer", "pos": anchor_pos("singer"), "who": {"name": StoryEngine.word("singer.name")}})
	return out


## Who waits for him tonight at an hour when nobody else is about: their name, "" for nobody. (The curfew's "reason", RealmLawLife:
## no story sends a man out after dark to be fined for going.)
static func night_call(lv: Node) -> String:
	var e := _engine(lv)
	if e == null or AwayTown.is_away(lv):
		return ""
	var slot := int(lv.get(&"local_slot"))
	for m: Dictionary in e.meetings(slot):
		if not bool(m.get("lead", false)) and not bool(m.get("after", false)) and String(e.stage_of(e.run_of(slot, String(m["line"]))).get("hours", "")) == "night":
			return String((m.get("who", {}) as Dictionary).get("name", ""))
	return ""


const SEASON_DAYS := 28
const SONG_KINDS := {"WarDeclared": "war", "Battle": "battle", "FellInBattle": "battle", "Sacked": "battle", "SettlementCaptured": "battle", "Massacre": "battle", "Succession": "seat", "SuccessionCrisis": "seat", "RealmFell": "seat",
	"Revolt": "seat", "Coronation": "seat", "Death": "death", "Killed": "death", "Execution": "death", "Famine": "hunger", "PlagueDeath": "hunger", "FireStarted": "fire", "BuildingBurned": "fire"}
static var _season_cache: Dictionary = {}


## Cloud MQ (SPEC_LEDGER G026): the song of this season (28 days): the biggest thing the Chronicle holds of the year before the
## season began, in its own names; the same all season, the next one another. "" when the year held nothing.
static func season_song(session: Object, day: int) -> String:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	if ch == null or day < 0:
		return ""
	var n := day / SEASON_DAYS
	var key := "%d:%d:%d" % [int(session.get(&"world_seed")), n, ch.get_instance_id()]
	if _season_cache.has(key):
		return String(_season_cache[key])
	var best := _year_song(ch, n)
	if n > 0 and not best.is_empty() and int(best["id"]) == int(_year_song(ch, n - 1).get("id", -1)):
		best = _year_song(ch, n, 1)                  # not what they sang all last season
	var out := ""
	if not best.is_empty():
		var words: Dictionary = TownMatters.data().get("ballads", {})
		var what := PeopleTies.news_words(String(best["text"]))
		out = String(words.get(String(SONG_KINDS.get(String(PeopleEnums.EVENT_KINDS[int(best["kind"])]), "any")), words.get("any", ""))).format({"event": what.left(1).to_upper() + what.substr(1)})
	_season_cache[key] = out
	return out


## Of the biggest things of the year before season `n` (at most four), the one whose turn it is.
static func _year_song(ch: Object, n: int, skip := 0) -> Dictionary:
	var until := n * SEASON_DAYS * StoryEngine.TICKS_PER_DAY
	var top: Array = []
	for ev: Dictionary in ch.call(&"events_since", 0, 0.3, false):
		var t := int(ev.get("tick", 0))
		var k := int(ev.get("kind", 0))
		if t >= until - 365 * StoryEngine.TICKS_PER_DAY and t < until and k > 0 and k < PeopleEnums.EVENT_KINDS.size() and PeopleTies.news_words(String(ev.get("text", ""))) != "":
			top.append(ev)
	top.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var x := float(a.get("importance", 0.0))
		var y := float(b.get("importance", 0.0))
		return x > y if not is_equal_approx(x, y) else int(a["id"]) < int(b["id"]))
	top = top.slice(0, 4)
	return top[posmod(n + skip, top.size())] if not top.is_empty() else {}


## The singer has a season's song from his third evening on, at the Flagon's porch.
static func _sings_tonight(lv: Node, e: StoryEngine) -> bool:
	var ai := lv.get(&"ai_director") as AiDirector
	var h := ai.clock.hour_f() if ai != null and ai.clock != null else 0.0
	return h >= 17.0 and h < 23.5 and not e.quiet(int(lv.get(&"local_slot"))) and season_song(lv.get(&"session"), e.day) != ""


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var out: Array = []
	for s: Dictionary in spots(lv):
		var at: Vector3 = s["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() > REACH_M * 3.0:
			continue
		if bool(s.get("about", false)):
			out.append({"id": "%sabout:%s:%s" % [ID_PREFIX, s["line"], s["role"]], "line": String(s["line"]), "about": String(s["role"]), "pos": Vector3(at.x, pos.y, at.z),
				"reach": REACH_M, "fixed": true, "person": true, "bias_deg": 0.0})
			continue
		out.append({"id": "%s%s" % [ID_PREFIX, String(s["line"]) if String(s["line"]) != "" else "singer"], "line": String(s["line"]),
			"after": bool(s.get("after", false)), "singer": bool(s.get("singer", false)), "pos": Vector3(at.x, pos.y, at.z), "reach": REACH_M, "fixed": true, "person": true,
			"bias_deg": 0.0 if bool(s.get("singer", false)) else MEET_FIRST_DEG})
	for w: Dictionary in works(lv):
		for q: Vector3 in w["pos"]:
			if Vector2(q.x - pos.x, q.z - pos.z).length() <= HANDS_M * 2.0:
				out.append({"id": "%shands:%s:%s" % [ID_PREFIX, w["line"], q], "line": w["line"], "hands": true, "pos": Vector3(q.x, pos.y, q.z), "reach": HANDS_M, "fixed": true, "bias_deg": MEET_FIRST_DEG})
	for m: Dictionary in marks(lv):
		var at: Vector3 = m["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= MARK_REACH_M:
			out.append({"id": "%smark:%s" % [ID_PREFIX, m["line"]], "line": m["line"], "mark": true, "pos": Vector3(at.x, pos.y, at.z), "reach": MARK_REACH_M,
				"fixed": true, "bias_deg": -MARK_LAST_DEG})
	return out


## The work he does with his own hands (StoryEngine.hands_of), each with the places where its pieces lie, the next one first:
## [{line, model, pos: [Vector3]}]. Beside the anchor, where one can stand; a `one` stays in one place till it is done.
func works(lv: Node) -> Array:
	var out: Array = []
	var e := _engine(lv)
	if e == null or AwayTown.is_away(lv):
		return out
	var slot := int(lv.get(&"local_slot"))
	for line_id: String in e.runs(slot):
		var h := StoryEngine.hands_of(e.run_of(slot, line_id))
		if h.is_empty():
			continue
		var n := 1 if bool(h.get("one", false)) else int(h["n"])
		var sig := "%s:%s" % [line_id, h["choice"]]
		var all: Array = _hand_spots.get(sig, [])
		if all.size() != n:
			all = _lay_out(lv, String(h["at"]), n)
			_hand_spots[sig] = all
		out.append({"line": line_id, "model": String(h["model"]), "pos": all if n == 1 else all.slice(int(h["done"]))})
	return out


static func _lay_out(lv: Node, anchor_id: String, n: int) -> Array:
	var world: Object = lv.get(&"world")
	var c := anchor_pos(anchor_id)
	var ahead := anchor_face(anchor_id) - c
	ahead = Vector3(ahead.x, 0.0, ahead.z).normalized() if Vector2(ahead.x, ahead.z).length() > 0.1 else Vector3.BACK
	var side := ahead.cross(Vector3.UP)
	var res := ValleyPleas._residents(lv)
	var from := StandIns.low_ground(world, c + ahead * 1.5)
	var all: Array = []
	for far: float in [3.4, 4.8, 6.2, 7.6]:
		for off: float in [-1.5, 1.5, -3.2, 3.2, -4.9, 4.9]:
			var q := StandIns.low_ground(world, c + ahead * far + side * off)
			if all.size() < n and ValleyPleas._clear(lv, res, q, from):
				all.append(q)
	while all.size() < n:                                # nowhere clear: round the anchor itself, so that the work can always be done
		all.append(StandIns.low_ground(world, c + ahead * 1.6 + side * (float(all.size()) - 0.5 * (n - 1)) * 1.2))
	return all


## A piece of it done: its words, and with the last the choice itself, on a card.
func lend_a_hand(lv: Node, line_id: String) -> bool:
	var e := _engine(lv)
	var got := e.lend_a_hand(int(lv.get(&"local_slot")), line_id) if e != null else {}
	if got.is_empty():
		return false
	var over: Dictionary = got["over"]
	if over.is_empty():
		ValleyFirstHour.tell(lv, String(got["say"]), "story")
		sync(lv)
		return true
	apply_effects(lv, over.get("effects", []))
	_ctx = {"line": line_id}
	_present(lv)
	_moved_on(lv, line_id, "", over.merged({"text": "%s\n\n%s" % [got["say"], over.get("text", "")]}, true))
	return true


## What the ended lines have left to be seen in the home town (StoryEngine.marks_left), each beside its anchor.
func marks(lv: Node) -> Array:
	var e := _engine(lv)
	if e == null or AwayTown.is_away(lv):
		return []
	var out := e.marks_left() + WishPleas.marks_left(lv)      # and what the townspeople's own wishes have come to
	for m: Dictionary in out:
		var a := anchor_pos(String(m["at"]))
		m["pos"] = Vector3(a.x + float(m["off"][0]), 0.0, a.z + float(m["off"][1]))
	return out


## What stands about a meeting while it waits for him ("sight": the cage by the cottage, the tents at the stones): [{line, prop, pos, at}].
func sights(lv: Node) -> Array:
	var out: Array = []
	var e := _engine(lv)
	for s: Dictionary in spots(lv) if e != null and not planted_bare else []:
		if String(s["line"]) == "" or bool(s.get("after", false)) or bool(s.get("about", false)):
			continue
		var a := anchor_pos(String(s["at"]))
		for g: Dictionary in e.stage_of(e.run_of(int(lv.get(&"local_slot")), String(s["line"]))).get("sight", []):
			out.append({"line": s["line"], "prop": String(g["prop"]), "at": String(s["at"]), "pos": Vector3(a.x + float(g["off"][0]), 0.0, a.z + float(g["off"][1]))})
	return out


static var planted_bare := false      # tests: as it was, a story's places were words only


func _mark_of(lv: Node, line_id: String) -> Dictionary:
	for m: Dictionary in marks(lv):
		if String(m["line"]) == line_id:
			return m
	return {}


func interact_prompt(lv: Node, t: Dictionary) -> String:
	if bool(t.get("hands", false)):
		var he := _engine(lv)
		var hr := he.run_of(int(lv.get(&"local_slot")), String(t["line"]))
		return he.fmt(int(lv.get(&"local_slot")), hr, String(StoryEngine.hands_of(hr).get("prompt", "")))
	if bool(t.get("mark", false)):
		return StoryEngine.word("prompt_custom", {"text": String(_mark_of(lv, String(t["line"])).get("prompt", ""))})
	if bool(t.get("singer", false)):
		return StoryEngine.word("singer.prompt")
	var e := _engine(lv)
	if e == null:
		return ""
	var slot := int(lv.get(&"local_slot"))
	var run := e.run_of(slot, String(t.get("line", "")))
	if run.is_empty():
		return ""
	var st := e.stage_of(run) if not bool(t.get("after", false)) else {"who": StoryEngine.after_of(run, StoryEngine.word_waiting(run)).get("who", "")}
	if t.has("about"):
		st = {"who": t["about"]}
	var p := String(st.get("prompt", ""))
	if p == "":
		var role := String(st.get("who", ""))
		var label := String((((StoryEngine.line(String(run["line"])).get("roles", {}) as Dictionary).get(role, {})) as Dictionary).get("label", ""))
		return StoryEngine.word("prompt", {"who": e.fmt(slot, run, "{%s}" % role), "label": label})
	return StoryEngine.word("prompt_custom", {"text": e.fmt(slot, run, p)})


func use_interact_target(lv: Node, t: Dictionary) -> bool:
	_lv_ref = weakref(lv)
	sync(lv)
	if bool(t.get("hands", false)):
		return lend_a_hand(lv, String(t["line"]))
	if bool(t.get("singer", false)):
		_ctx = {"singer": true}
	elif bool(t.get("mark", false)):
		_ctx = {"line": String(t["line"]), "mark": true}
	elif t.has("about"):
		_ctx = {}
		for m: Dictionary in spots(lv):
			if bool(m.get("about", false)) and String(m["line"]) == String(t["line"]) and String(m["role"]) == String(t["about"]):
				_ctx = {"line": String(t["line"]), "about": m}
		if not _ctx.has("about"):
			return false                                # they have gone on meanwhile
	else:
		var line_id := String(t.get("line", ""))
		if line_id == "":
			return false
		_ctx = {"line": line_id}
		if bool(t.get("after", false)):
			_ctx["after"] = _engine(lv).meet_after(int(lv.get(&"local_slot")), line_id)
	last_result = {}
	_present(lv)
	return true


# ------------------------------------------------------------------ the cards

func _purse(lv: Node) -> int:
	var mn := ValleyManor.of(lv.get(&"session"))
	return mn.purse_of(int(lv.get(&"local_slot"))) if mn != null else 0


func _purse_move(lv: Node, delta: int) -> bool:
	var mn := ValleyManor.of(lv.get(&"session"))
	return mn.purse_move(int(lv.get(&"local_slot")), delta) if mn != null else false


func _choice(id: String, text: String, hint := "", enabled := true, harm := false) -> Dictionary:
	return {"id": id, "text": text, "hint": hint, "enabled": enabled, "harm": harm}


func card_spec(lv: Node) -> Dictionary:
	var e := _engine(lv)
	var slot := int(lv.get(&"local_slot"))
	if bool(_ctx.get("singer", false)):
		var lines_txt: Array[String] = []
		var season := season_song(lv.get(&"session"), e.day)
		if season != "":
			lines_txt.append(season)
		for sg: Dictionary in e.songs:
			lines_txt.append(String(sg.get("text", "")))
		return {"title": StoryEngine.word("singer.title"), "subtitle": StoryEngine.word("singer.subtitle", {"home": String(e.names.get("home", ""))}),
			"body": "\n\n".join(lines_txt) if not lines_txt.is_empty() else StoryEngine.word("singer.none"), "choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	var line_id := String(_ctx.get("line", ""))
	var run := e.run_of(slot, line_id)
	var def := StoryEngine.line(line_id)
	if bool(_ctx.get("mark", false)):
		var mk := _mark_of(lv, line_id)
		return {"title": String(mk.get("title", "")), "subtitle": String(mk.get("of", def.get("title", ""))), "body": String(mk.get("look", "")),
			"choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	if _ctx.has("about"):
		var ab: Dictionary = _ctx["about"]
		return {"title": String(ab["who"]["name"]), "subtitle": String((((def.get("roles", {}) as Dictionary).get(String(ab["role"]), {})) as Dictionary).get("label", "")),
			"body": String(ab["say"]), "choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	var which := String(_ctx.get("after", ""))
	if which != "" and not run.is_empty():
		var af := StoryEngine.after_of(run, which)
		return {"title": e.fmt(slot, run, String(af.get("title", ""))), "subtitle": StoryEngine.word(which + ".subtitle", {"title": String(def.get("title", ""))}),
			"body": e.fmt(slot, run, String(af.get("body", ""))), "choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	if run.is_empty() or not e.ready(run):
		var body := String(last_result.get("text", ""))
		var en: Dictionary = (def.get("endings", {}) as Dictionary).get(String(run.get("ending", "")), {})
		if not en.is_empty():
			body = (body + "\n\n" if body != "" else "") + e.fmt(slot, run, String(en.get("text", "")))
		if body == "" and String(run.get("state", "")) == "refused":
			body = StoryEngine.word("refused_done")  # play: a "no" with no words of its own left the card blank
		return {"title": e.fmt(slot, run, String(en.get("title", def.get("title", "")))) if not run.is_empty() else "", "subtitle": String(def.get("title", "")),
			"body": body, "choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true}
	var st := e.stage_of(run)
	var who: Dictionary = (run["cast"] as Dictionary).get(String(st.get("who", "")), {})
	var facts: Array = [{"k": StoryEngine.word("facts.who"), "v": String(who.get("name", ""))},
		{"k": StoryEngine.word("facts.where"), "v": StoryEngine.where_name(String(st.get("at", "")))},
		{"k": StoryEngine.word("facts.purse"), "v": "%d" % _purse(lv)}]  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	var due := int(run.get("clock_due", -1))
	if due >= 0:
		facts.append({"k": StoryEngine.word("facts.clock"), "v": StoryEngine.word("days", {"days": maxi(0, due - e.day)})})
	if String(st.get("hours", "")) != "":
		facts.insert(2, {"k": StoryEngine.word("facts.when"), "v": String(StoryEngine.span(String(st["hours"])).get("when", ""))})
	var body := e.fmt(slot, run, String(st.get("body", "")))
	if String(run.get("cause_text", "")) != "" and String(run.get("stage", "")) == String(def.get("start", "")) and not String(st.get("body", "")).contains("{cause}"):
		body = String(run["cause_text"]) + "\n\n" + body              # why it begins now
	var since: Array[String] = []
	for n: Dictionary in run.get("notes", []):
		if int(n.get("day", 0)) >= int(run.get("seen", 0)):
			since.append(String(n.get("text", "")))
	if not since.is_empty():
		body = StoryEngine.word("since", {"text": " ".join(since)}) + "\n\n" + body
	var him := e.why_him(slot, run)
	if him != "":
		body = him + "\n\n" + body
	if String(last_result.get("text", "")) != "" and String(last_result.get("line", "")) == line_id:
		body = String(last_result["text"]) + "\n\n" + body
	var choices: Array = []
	for c: Dictionary in e.choices_of(slot, run, {"purse": _purse(lv)}):  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
		var hint := String(c["hint"])
		if not bool(c["enabled"]):
			hint = (hint + " " if hint != "" else "") + StoryEngine.word("why." + String(c["why"]))
		choices.append(_choice(String(c["id"]), String(c["text"]), hint, bool(c["enabled"]), bool(c.get("harm", false))))
	if String(run["state"]) == "active":
		choices.append(_choice("story:leave", StoryEngine.word("put_aside"), StoryEngine.word("put_aside_hint"), true, true))   # it ends the story: never the first focus
	choices.append(_choice("close", StoryEngine.word("later")))
	var sub := StoryEngine.word("act", {"title": String(def.get("title", "")), "act": int(st.get("act", 1))})
	return {"title": e.fmt(slot, run, String(st.get("title", ""))), "subtitle": sub, "body": body, "facts": facts, "choices": choices,
		"show_hints": true, "realm_material": String(def.get("material", "forge_iron"))}  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)


func _present(lv: Node) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "StoriesCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(lv.get(&"hud_orchestrator"), int(lv.get(&"local_slot")))
	_card.present(card_spec(lv))
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _close(lv: Node) -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()
	_ctx = {}
	if lv != null and lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", false)


func _on_card_dismissed() -> void:
	_ctx = {}


func _on_card_choice(id: String) -> void:
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	if lv == null:
		return
	choose(lv, id)


## One card choice for the local slot (the card's buttons call this). Returns the engine's result.
func choose(lv: Node, id: String) -> Dictionary:
	var e := _engine(lv)
	var slot := int(lv.get(&"local_slot"))
	if id == "close":
		last_result = {}
		_close(lv)
		return {"ok": true, "choice": id}
	var line_id := String(_ctx.get("line", ""))
	if e == null or line_id == "":
		return {"ok": false, "why": "no_card"}
	if id == "story:along":
		return go_along(lv, line_id) if bool(_ctx.get("along", false)) else {"ok": false, "why": "bad_choice"}
	var run := e.run_of(slot, line_id)
	if not run.is_empty():
		run["seen"] = e.day + 1
	if id == "story:leave":
		var r := e.leave(slot, line_id)
		last_result = {"line": line_id, "text": StoryEngine.word("put_aside_done")} if bool(r.get("ok", false)) else {}
		_close(lv)
		return r
	# play: where this meeting is, read before the choice moves the run on (run is the engine's live dictionary)
	var at_before := String(e.stage_of(run).get("at", ""))
	var res := e.choose(slot, line_id, id, {"purse": _purse(lv), "by_hand": true})  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
	if not bool(res.get("ok", false)):
		return res
	apply_effects(lv, res.get("effects", []))
	if not (res.get("fight", {}) as Dictionary).is_empty():
		res["fight_started"] = start_fight(lv, line_id, res["fight"])
		last_result = res
		_close(lv)
		return res
	if bool(res.get("hands", false)):                    # he has said he will: what they answer, and the work waits for him
		last_result = res
		if _card != null and is_instance_valid(_card) and not _ctx.is_empty():
			_card.present({"title": String(StoryEngine.line(line_id).get("title", "")), "body": String(res["text"]), "choices": [_choice("close", StoryEngine.word("leave"))], "show_hints": true})
		sync(lv)
		return res
	return _moved_on(lv, line_id, at_before, res)


## After a choice: the next meeting at the same place, today, follows on the same card; anything else says where to go and closes it.
func _moved_on(lv: Node, line_id: String, at_before: String, res: Dictionary) -> Dictionary:
	var e := _engine(lv)
	var slot := int(lv.get(&"local_slot"))
	last_result = res
	var nrun := e.run_of(slot, line_id)
	if _card != null and is_instance_valid(_card) and not _ctx.is_empty():
		var same := e.ready(nrun) and String(e.stage_of(nrun).get("at", "")) == at_before and String(nrun.get("state", "")) == "active"
		if same or String(nrun.get("state", "")) in ["done", "left", "refused"]:
			_present(lv)
		else:
			var note := String(res.get("text", ""))
			# play: the one who spoke says where to go next, and when (the next meeting may wait days)
			var nst := e.stage_of(nrun)
			var ncast: Dictionary = (nrun["cast"] as Dictionary).get(String(nst.get("who", "")), {})
			var wait_left := maxi(0, e.due_day(nrun) - e.day)
			var j := next_words(e.fmt(slot, nrun, e.why_of(nrun)), ncast, StoryEngine.spot_of(nst, wait_left))
			var ways: Array = [_choice("close", StoryEngine.word("leave"))]
			var al: Dictionary = nst.get("along", {})
			var mins := e.minutes_to_meeting(nrun)
			if not al.is_empty() and mins > 0:
				# his own time first, and said as plainly what the other way takes from him (the lead, 30 December)
				_ctx["along"] = true
				var where := StoryEngine.where_of(nst)
				ways = [_choice("close", StoryEngine.word("stay_until"), StoryEngine.word("stay_hint", {"where": where.left(1).to_upper() + where.substr(1), "when": when_words(wait_left)})),
					_choice("story:along", e.fmt(slot, nrun, String(al["text"])), along_words(e.now_min, mins, lapses(lv, e, slot, line_id, mins)))]
			_card.present({"title": String(StoryEngine.line(line_id).get("title", "")), "body": (note + "\n\n" if note != "" else "") + j,
				"choices": ways, "show_hints": true})
	sync(lv)
	return res


## What going along takes from him: the hours that pass at once, and what of his own runs out in them.
static func along_words(from_min: int, mins: int, lost: Array[String]) -> String:
	var h0 := posmod(from_min, StoryEngine.TICKS_PER_DAY) / 60.0
	var nights := (from_min + mins) / StoryEngine.TICKS_PER_DAY - from_min / StoryEngine.TICKS_PER_DAY
	var part := "both"
	if mins <= 16 * 60:
		part = "night" if nights > 0 or h0 < 5.0 else "day"
	var out := StoryEngine.word("along_gone." + part)
	if not lost.is_empty():
		out += " " + StoryEngine.word("along_lost", {"things": StoryEngine.word("along_and").join(lost)})
	return out


## The titles of what he has taken on (notices of the board, his other stories) that will be settled without him within `mins`.
static func lapses(lv: Node, e: StoryEngine, slot: int, line_id: String, mins: int) -> Array[String]:
	var out: Array[String] = []
	var till := (e.now_min + mins) / StoryEngine.TICKS_PER_DAY
	for lid: String in e.runs(slot):
		var run: Dictionary = e.runs(slot)[lid]
		if lid != line_id and String(run.get("state", "")) == "active" and int(run.get("clock_due", -1)) >= 0 and int(run["clock_due"]) <= till:
			out.append(String(StoryEngine.line(lid).get("title", "")))
	var s: Object = lv.get(&"session")
	var board: Object = s.get(&"quest_board") as Object if s != null else null
	if board != null:
		for n: Dictionary in board.call(&"notices", slot):
			if bool(n.get("accepted", false)) and String(n.get("source", "")) != "story" and String(n.get("clock", "")) != "" and int(n.get("days_remaining", -1)) >= 0 \
					and int(n["days_remaining"]) * StoryEngine.TICKS_PER_DAY < mins:
				out.append(String(n.get("title", "")))
	return out.slice(0, 3)


## He goes with the line's people to its next meeting (a march, a night in the tent) instead of waiting for its day in town:
## the days pass behind the card (ValleyPassage), he eats and sleeps as they do, and stands before the one he is to meet.
func go_along(lv: Node, line_id: String) -> Dictionary:
	var e := _engine(lv)
	var slot := int(lv.get(&"local_slot"))
	var run := e.run_of(slot, line_id)
	var why := ValleyRest.fight_refusal(lv, slot)
	if why != "":
		(lv.get(&"hud") as Object).call(&"show_toast", why)
		return {"ok": false, "why": "fight"}
	sync(lv)
	var minutes := e.minutes_to_meeting(run)
	var st := e.stage_of(run)
	_close(lv)
	last_result = {}
	ValleyPassage.go(lv, minutes, String(StoryEngine.line(line_id).get("title", "")), e.fmt(slot, run, String((st.get("along", {}) as Dictionary).get("note", ""))),
		_arrive_along.bind(lv, line_id, String(run["stage"])))
	return {"ok": true, "choice": "story:along", "minutes": minutes}


func _arrive_along(lv: Node, line_id: String, stage: String) -> void:
	var slot := int(lv.get(&"local_slot"))
	ValleyNeeds.of(lv).lived_along(slot)
	sync(lv)
	var run := _engine(lv).run_of(slot, line_id)
	if String(run.get("state", "")) != "active" or String(run.get("stage", "")) != stage:
		return                                       # the world moved the line on meanwhile: he is where he was
	var at := anchor_pos(String(_engine(lv).stage_of(run).get("at", "")))
	var out := (anchor_face(String(_engine(lv).stage_of(run).get("at", ""))) - at).normalized()     # on the side the other one looks to
	var stand := StandIns.low_ground(lv.get(&"world"), at + out * 1.8)
	(lv.get(&"world") as Object).call(&"teleport_player", lv.get(&"player_actor"), stand + Vector3(0.0, 0.1, 0.0))
	(lv.get(&"player_actor") as Node3D).set(&"velocity", Vector3.ZERO)
	var ctrl: Variant = lv.get(&"player_ctrl")
	if ctrl is Object and is_instance_valid(ctrl):
		(ctrl as Object).set(&"cam_yaw", atan2(-(at.x - stand.x), -(at.z - stand.z)))


# ------------------------------------------------------------------ asking for work (the first hour's way in)

## Does this talk partner keep the Flagon? (Belorgard's resident with the role "tavernkeep": the innkeeper)
static func _keeps_the_flagon(talk: Object) -> bool:
	var host: Node = talk.get(&"host") as Node if talk != null else null
	var key := String(talk.get(&"talking_key")) if talk != null else ""
	var ai: Variant = host.get(&"ai_director") if host != null else null
	var res: Object = (ai as Object).get(&"residents") as Object if ai is Object and ai != null and is_instance_valid(ai) else null
	if res == null or key == "" or not res.has_method(&"agent"):
		return false
	var a: Object = res.call(&"agent", key)
	return a != null and String((a.get(&"person") as Dictionary).get("role", "")) == "tavernkeep"


## ValleyTalk._decorate hook: the innkeeper can be asked "Anyone need a hand?" (before farewell).
## Before it, when a talk opens: one line of what the town makes of a great line that has ended (StoryEngine.town_line).
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening := false) -> Dictionary:
	if opening and talk != null and talk.get(&"host") is LivingValley:      # he has met them today (his own past brings back only whom he knows)
		var known := _engine(talk.get(&"host"))
		if known != null:
			known.saw(int((talk.get(&"host") as LivingValley).local_slot), npc)
	if opening and not bool(out.get("closed", false)) and not OneVoice.spoken(out):
		_town_says(talk, out, npc)
	if bool(out.get("closed", false)) or not _keeps_the_flagon(talk):
		return out
	out["menu"] = _with_ask(out.get("menu", []))
	return out


## Puts the town's word on an ended line, if it has one today, into the opening of this talk; the engine keeps that it was said.
static func _town_says(talk: Object, out: Dictionary, npc: int) -> void:
	var lv := talk.get(&"host") as LivingValley if talk != null else null
	var e := _engine(lv) if lv != null else null
	if e == null or AwayTown.is_away(lv):
		return
	var slot := int(lv.local_slot)
	var snap := snapshot(lv.session)
	var t := e.town_line(slot, snap, String(out.get("speaker", "")))
	if t.is_empty():
		var risen := TownRiot.part_of(lv)                    # a hungry town before its granary, here or in the next one
		var at := lv.player_actor.global_position if lv.player_actor != null else Vector3.ZERO
		t = {"text": risen.word_of(lv, int(snap.get("home", 0)), Vector2(at.x, at.z), npc) if risen != null else ""}
		if String(t["text"]) == "":
			t = {"text": TownYear.line(e, slot, lv.session.chronicle, int(snap.get("home", 0)), String(out.get("speaker", "")))}   # the town's own cradles and burials
		if String(t["text"]) == "":
			return
	else:
		e.town_told(slot, t)
	var lines: Array = out.get("lines", [])
	lines.append({"who": npc, "text": String(t["text"]), "kind": "stories"})
	out["lines"] = lines


## ValleyTalk._scene_choice hook: "stories:ask" ends the first hour's quiet for this slot and the innkeeper names who
## is asking for help and where. {} when it is not ours.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	if choice != ASK_ID or talk == null:
		return {}
	var host: Node = talk.get(&"host") as Node
	var vl := ValleyLife.of(host) if host != null else null
	var vs: Variant = vl.provider(NAME) if vl != null else null
	var svc: Object = talk.call(&"_service")
	var npc := int(talk.get(&"talking"))
	var pid := int(talk.call(&"_player_person"))
	if not (vs is ValleyStories) or svc == null or npc == 0:
		return {}
	var said := (vs as ValleyStories).ask(host)
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": [{"who": npc, "text": said, "kind": "request"}],
		"menu": _with_ask(svc.call(&"_menu", pid, npc, c, sess), true), "closed": false, "outcome": "stories_ask"}


# The innkeeper keeps her bar inside the Flagon in the evening (InnEvening, a scene of its own; the valley waits parked
# behind its door with the journey's session): the same row on her talk there, answered by the valley's stories.

static var _inn_said: Dictionary = {}          # the inn talk's last answer, for its menu


static func _behind_the_door(inn: Node) -> Node:
	var l: Node = FlagonDoor.launcher_of(inn) if inn != null and bool(inn.call(&"is_interior")) else null
	var v: Variant = l.get(&"_parked_valley") if l != null else null
	return v as Node if v is Node and is_instance_valid(v) else null


## The inn talk's answer `resp` with the row "Anyone need a hand?" before farewell, when it is the innkeeper who speaks.
static func inn_decorate(inn: Node, resp: Dictionary) -> Dictionary:
	_inn_said = resp
	var bubble: Object = inn.get(&"bubble")
	if bool(resp.get("closed", false)) or bubble == null or int(resp.get("npc", 0)) != int(bubble.get(&"store").call(&"person_by_key", &"marta")) \
			or _behind_the_door(inn) == null:
		return resp
	var out := resp.duplicate()
	out["menu"] = _with_ask(resp.get("menu", []))
	return out


## `again`: she has just named one; the row now asks for another (StoryEngine.ask_again).
static func _with_ask(menu_in: Array, again := false) -> Array:
	var menu := menu_in.duplicate()
	var at := menu.size()
	for i in menu.size():
		var id := String((menu[i] as Dictionary).get("id", ""))
		if id == ASK_ID:
			return menu
		if id == "farewell":
			at = i
			break
	menu.insert(at, {"id": ASK_ID, "label": StoryEngine.word("ask.label_again" if again else "ask.label")})
	return menu


## Her answer: who asks for help and where; the talk goes on with the menu it had.
static func inn_answer(inn: Node, npc: int) -> Dictionary:
	var lv := _behind_the_door(inn)
	var vl := ValleyLife.of(lv) if lv != null else null
	var vs: Variant = vl.provider(NAME) if vl != null else null
	var out := _inn_said.duplicate()
	if vs is ValleyStories:
		out["lines"] = [{"who": npc, "text": (vs as ValleyStories).ask(lv), "kind": "request"}]
		out["menu"] = _with_ask(out.get("menu", []), true)
	return out


## The local slot asks for work: StoryEngine.ask, then the words the innkeeper answers with (who and where, or why
## not).
func ask(lv: Node) -> String:
	var e := _engine(lv)
	if e == null:
		return StoryEngine.word("ask.none")
	var slot := int(lv.get(&"local_slot"))
	e.join(slot)
	var was := String(e.slots[slot].get("lead", ""))
	var lid := e.ask_again(slot, snapshot(lv.get(&"session")))
	var other := was != "" and lid != was
	if other and lv.get(&"session") != null:             # the one he left aside: its mark on the map fades
		var mk := MapKnowledge.of(lv.get(&"session"))
		if not mk.mark_of(slot, "story:" + was).is_empty():
			mk.confirm(slot, "story:" + was, "faded", "", e.day * StoryEngine.TICKS_PER_DAY)
	sync(lv)
	var run := e.run_of(slot, lid)
	if lid == "" or run.is_empty():
		return StoryEngine.word("ask.busy" if e.active_count(slot) >= StoryEngine.MAX_ACTIVE else "ask.none")
	var st := e.stage_of(run)
	var who := String(((run["cast"] as Dictionary).get(String(st.get("who", "")), {}) as Dictionary).get("name", ""))
	var where := StoryEngine.where_of(st)
	return StoryEngine.word("ask.other" if other else "ask.lead", {"who": who, "where": where.left(1).to_upper() + where.substr(1)})


# ------------------------------------------------------------------ effects on the world

## Carries out the world effects a choice, a clock or an ending handed back (the engine already applied its own).
func apply_effects(lv: Node, effects: Array) -> void:
	for ef_v: Variant in effects:
		var ef: Dictionary = ef_v
		var ok := _apply_one(lv, ef)
		var row := ef.duplicate()
		row["ok"] = ok
		applied.append(row)
		if applied.size() > 200:
			applied.remove_at(0)


func _apply_one(lv: Node, ef: Dictionary) -> bool:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var cast: Dictionary = ef.get("cast", {})
	var person := int(cast.get("ref", 0)) if String(cast.get("kind", "")) == "person" else 0
	var tick := int(s.get(&"chronicle").call(&"get_tick")) if s != null and s.get(&"chronicle") != null else 0
	var sid := int(s.get(&"active_settlement_id")) if s != null else 0
	var brief := {"short": String(ef["short"])} if String(ef.get("short", "")) != "" else {}      # absent where nobody wrote one: the journal then makes its own
	match String(ef.get("do", "")):
		"purse":  # theme-lint: ok (story data keys, Chronicle role tokens and the UI skin id, not words shown)
			return _purse_move(lv, int(ef.get("by", 0)))
		"village":                           # the village the line went out to (anchor "village") thinks so much better or worse of him, and has a word for it
			return not _out.is_empty() and ValleyHamlets.mind(lv, _out, int(ef.get("by", 0)), String(ef.get("text", "")))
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
				"tick": tick, "text": String(ef.get("text", ""))}.merged(brief)))
		"notice":
			var nf: Object = s.get(&"notice_feed")
			if nf == null or not nf.has_method(&"push_notice"):
				return false
			nf.call(&"push_notice", slot, "event.Story", {"text": String(ef.get("text", "")), "settlement_id": sid, "player_settlement_id": sid,
				"in_settlement": true, "tick": tick, "importance": 0.7}.merged(brief))
			return true
		"proclaim":
			var bd: Variant = s.get(&"quest_board")
			if not (bd is Object) or bd == null:
				return false
			var procs: Array = (bd as Object).get(&"proclamations")
			procs.push_front({"quest_id": "story:%d:%d" % [tick, String(ef.get("text", "")).hash()], "kind": "story", "source": NAME,
				"title": String(ef.get("title", StoryEngine.word("proclaim_title"))), "text": String(ef.get("text", "")), "tick": tick,
				"date": ChronicleFormat.format_calendar_tick(tick), "settlement_id": sid}.merged(brief))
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
	return false


## Records an act in the Chronicle (submit_deed by numeric kind, the slot's next client seq from QuestDirector).
func _deed(lv: Node, kind: int, target: int) -> bool:
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle") if s != null else null
	if ch == null or kind == 0:
		return false
	var slot := int(lv.get(&"local_slot"))
	var actor := 0
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			actor = int(row.get("person", 0))
	if actor == 0:
		return false
	var qd: Object = s.get(&"quest_director")
	var seq := int(qd.call(&"_next_seq_for_slot", ch, slot, s.get(&"quest_log"))) if qd != null and qd.has_method(&"_next_seq_for_slot") else 1
	var targets: Array = [target] if target != 0 else []
	return bool(ch.call(&"submit_deed", {"slot": slot, "bubble_seq": seq, "agent": actor, "kind": kind, "targets": targets,
		"place": int(s.get(&"active_settlement_id")), "witnesses": [actor], "magnitude": 1.0}))


## The last seating asked of the Chronicle: {claimant, realm, ok, reason} (reason: the Chronicle's seat_check token,
## or "figure" when the claimant is a story figure the Chronicle does not know, "no_binding" without the lever).
var last_seat: Dictionary = {}


## Seats the named claimant on their realm's throne (Chronicle submit_seat, OP_P_SEAT; the Chronicle names the
## realm's open plot or its last succession as the cause). Refused with the Chronicle's reason when the claimant is dead, already rules, or is a player's person.
func _seat(lv: Node, claimant: int) -> bool:
	var s: Object = lv.get(&"session")
	var ch: Object = s.get(&"chronicle") if s != null else null
	var slot := int(lv.get(&"local_slot"))
	last_seat = {"claimant": claimant, "realm": 0, "ok": false, "reason": "figure"}
	if ch == null or claimant == 0:
		return false
	if not ch.has_method(&"submit_seat"):
		last_seat["reason"] = "no_binding"
		return false
	var realm := 0
	for n_v: Variant in ch.call(&"get_notables", 0):
		if n_v is Dictionary and int((n_v as Dictionary).get("id", 0)) == claimant:
			realm = int((n_v as Dictionary).get(StoryCast.FIELD_REALM_OF, 0))
	if realm == 0:
		realm = int(snapshot(s).get("realm", 0))
	last_seat["realm"] = realm
	var actor := 0
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot:
			actor = int(row.get("person", 0))
	var chk: Dictionary = ch.call(&"seat_check", actor, realm, claimant)   # signal_fit: ok the Chronicle's own (chronicle/src, OP_P_SEAT), asked for by has_method above
	last_seat["reason"] = String(chk.get("reason", ""))
	if not bool(chk.get("ok", false)):
		return false
	var qd: Object = s.get(&"quest_director")
	if qd == null or not qd.has_method(&"_next_seq_for_slot"):
		last_seat["reason"] = "no_seq"
		return false
	var seq := int(qd.call(&"_next_seq_for_slot", ch, slot, s.get(&"quest_log")))
	last_seat["ok"] = bool(ch.call(&"submit_seat", actor, slot, realm, claimant, 0, seq))
	last_seat["seq"] = seq
	return bool(last_seat["ok"])


# ------------------------------------------------------------------ a fight in a story

func fight_id() -> String:
	return String(_fight.get("fid", ""))


## Puts a cast member on the ground before the player as a real fighter; the fight's end moves the story.
func start_fight(lv: Node, line_id: String, f: Dictionary) -> Dictionary:
	var enc: Object = lv.get(&"combat_encounters")
	if enc == null or not is_instance_valid(enc):
		var e := _engine(lv)
		if e != null:
			apply_effects(lv, e.fight_over(int(lv.get(&"local_slot")), line_id, false).get("effects", []))
		return {}
	var cast: Dictionary = f.get("cast", {})
	var player: Node3D = lv.get(&"player_actor") as Node3D
	var from := player.global_position if player != null else Vector3.ZERO
	var fwd := Vector3(sin(float(player.get(&"face_yaw"))), 0.0, cos(float(player.get(&"face_yaw")))) if player != null else Vector3.FORWARD
	var at := from + fwd * 2.4
	var world: Object = lv.get(&"world")
	if world != null and world.get(&"landscape") != null:
		at.y = float(world.get(&"landscape").call(&"ground_y_at", at.x, at.z))
	# His blade and his pack are drawn from this name: the journey's own minute and the fights since it was opened make it,
	# never the machine's clock, or the same journey played the same way gives another blade.
	_fights += 1
	var s: Object = lv.get(&"session") as Object
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	var fid := ValleyPleas.foe_name(enc, "story_%s_%d" % [line_id, int(ch.call(&"get_tick")) if ch != null else 0], _fights)
	var spec := {"id": fid, "display_name": String(cast.get("name", "")), "kind": "chief", "faction": "story_" + line_id, "role": &"bandit",
		"gear_kit": StringName(String(f.get("gear", "outlaw"))), "archetype": String(f.get("archetype", "falchion")), "material_tier": "iron", "shield_kind": "",  # theme-lint: ok (combat spec keys and material tier ids)
		"armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh", "hp": float(f.get("hp", FIGHT_HP)), "poise": 30.0,  # theme-lint: ok (combat spec keys)
		"attack_damage": float(f.get("damage", FIGHT_DAMAGE)), "attack_poise": 12.0, "windup_sec": 0.55, "active_sec": 0.15, "recover_sec": 0.55,
		"guard_break": false, "move_speed": 3.0, "hostile": true, "pos": at, "patrol_points": [at], "person_seed": maxi(1, int(cast.get("ref", 7)) % 1000003),
		"loot_index": 0, "with_trail": false, "side": "b", "brain_id": "bandit_cleaver"}
	var fr: Dictionary = enc.call(&"spawn_battle_fighter", spec)
	if fr.is_empty():
		return {}
	fr["aggro"] = true
	fr["state"] = "chase"
	_fight = {"line": line_id, "fid": fid, "slot": int(lv.get(&"local_slot")), "at": at, "fall": lv.get(&"last_defeat")}
	return {"fid": fid, "pos": at}


func _watch_fight(lv: Node) -> void:
	if _fight.is_empty():
		return
	var enc: Object = lv.get(&"combat_encounters")
	var e := _engine(lv)
	var line_id := String(_fight["line"])
	if enc == null or not is_instance_valid(enc) or e == null:
		_fight = {}
		return
	var st: Dictionary = enc.call(&"get_target_status", String(_fight["fid"]))
	var won := not st.is_empty() and not bool(st.get("alive", true))
	var player: Node3D = lv.get(&"player_actor") as Node3D
	var gone := st.is_empty() or (player != null and player.global_position.distance_to(_fight["at"]) > FIGHT_GIVE_UP_M)
	var downed := not is_same(lv.get(&"last_defeat"), _fight["fall"])   # a fall is a new record (LivingValley.last_defeat), wherever he wakes
	if won or gone or downed:
		var slot := int(_fight["slot"])
		if not won and enc.has_method(&"remove_battle_fighter"):      # the victor goes his way: a second try must not find two of him
			enc.call(&"remove_battle_fighter", String(_fight["fid"]))
		_fight = {}
		var r := e.fight_over(slot, line_id, won)
		apply_effects(lv, r.get("effects", []))
		last_result = {"line": line_id, "text": String(r.get("text", ""))}
		ValleyFirstHour.tell(lv, "%s: %s" % [String(StoryEngine.line(line_id).get("title", "")), String(last_result["text"])], "story")
		sync(lv)


# ------------------------------------------------------------------ bodies (visuals on only)

func _sync_bodies(lv: Node) -> void:
	var enc: Object = lv.get(&"combat_encounters")
	if not StandIns.shown() or enc == null or not is_instance_valid(enc) or not bool(enc.get(&"visuals_built")):
		return
	var sp := spots(lv)
	var sig := ""
	for s: Dictionary in sp:
		sig += "%s:%s:%s|" % [String(s["line"]) + String(s["role"] if s.has("about") else ""), String(s["at"]), String((s.get("who", {}) as Dictionary).get("name", ""))]
	var about := sights(lv)
	for g: Dictionary in about:
		sig += "%s:%s|" % [g["line"], g["prop"]]
	var left := marks(lv)
	for m: Dictionary in left:
		sig += "%s:%s|" % [m["line"], m["ending"]]
	var work := works(lv)
	for w: Dictionary in work:
		sig += "%s:%s:%d|" % [w["line"], w["model"], (w["pos"] as Array).size()]
	if sig == _body_sig and _bodies != null and is_instance_valid(_bodies):
		return
	_body_sig = sig
	if _bodies != null and is_instance_valid(_bodies):
		_bodies.queue_free()
	var si := StandIns.make(lv, "StoryBodies%d" % (Time.get_ticks_msec() % 100000))
	_bodies = si
	var world: Object = lv.get(&"world")
	var e := _engine(lv)
	for s: Dictionary in sp:
		var at := StandIns.low_ground(world, s["pos"])
		var yaw := StandIns.yaw_to(at, anchor_face(String(s["at"])))
		var who: Dictionary = s.get("who", {})
		var look := {"role": &"commoner", "person_seed": maxi(1, int(who.get("ref", 0)) % 1000003)}
		if String(s["line"]) != "":
			var run := e.run_of(int(lv.get(&"local_slot")), String(s["line"]))
			var role := String(s.get("role", e.stage_of(run).get("who", "")))
			var spec: Dictionary = ((StoryEngine.line(String(s["line"])).get("roles", {}) as Dictionary).get(role, {}) as Dictionary)
			var lk: Dictionary = spec.get("look", {})
			for k: String in lk.keys():
				look[k] = StringName(String(lk[k])) if k in ["role", "gear_kit", "wealth", "sex", "age_band"] else lk[k]
			si.person("story_" + String(s["line"]) + ("_" + role if s.has("about") else ""), look, at, yaw, StringName(String(spec.get("pose", "idle_look"))), StringName(String(spec.get("holds", ""))))
		else:
			si.person("story_singer", {"role": &"commoner", "wealth": &"poor"}, at, yaw, &"idle_look", &"lute")
	for w: Dictionary in work:
		for q: Vector3 in w["pos"]:
			var up := float((AiVoxelModels.model(w["model"]).get("origin", [0, 0, 0]) as Array)[1]) * AiVoxelModels.voxel_m(AiVoxelModels.model(w["model"]))
			si.prop(String(w["model"]), StandIns.low_ground(world, q, 0.4) + Vector3(0.0, up, 0.0), fposmod(q.x * 1.7, TAU))
	for m: Dictionary in about + left:
		var model := String(m["prop"])
		var lift := float((AiVoxelModels.model(model).get("origin", [0, 0, 0]) as Array)[1]) * AiVoxelModels.voxel_m(AiVoxelModels.model(model))   # a thing made to be held stands on the ground here
		var at := StandIns.low_ground(world, m["pos"], 0.4)
		si.prop(model, at + Vector3(0.0, lift, 0.0), StandIns.yaw_to(at, anchor_pos(String(m["at"]))))
