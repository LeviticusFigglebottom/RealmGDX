class_name SiegeWatch
extends RefCounted
## Who asks him to help a besieged town (cloud U; docs/cloud/u/SIEGE_ASKED.md; the lead's one standard for every quest). Until now a siege
## was told by notices and answered on a card that lay at the besiegers' own banner: nobody asked, nobody said why, how long there was or
## what had come of it. ValleySiege owns one of these; the siege, its fights and its numbers stay ValleySiege's.
##
##   ASKS    the serjeant of the watch at the town's works (ValleySiegeLook's two spearmen): how many they are, why the war came, why him,
##           about how many days there are, and what becomes of the town then. His answers are the town's two: the wall, and grain. The other
##           two, the besiegers' pay and the captain's terms, are to be had at their banner, and only there.
##   TASK    once he has given his hand it stands in the journal with size and day (PlayerQuestLog.set_task). Nothing pops up: he has just
##           said yes to it. The day moves with the Chronicle's siege, so a wall that held is seen in it.
##   END     one notice, the journal's, in place of the siege's. The serjeant stays at the works FAREWELL_DAYS for whoever stood there with
##           him and says what it was worth, once. Not in a town that has fallen.
## Whoever went at the walls with the besiegers is sent away.
## SAVE: ValleySiege.State.slots[slot] (TRVL), whole numbers with the head "w_". MULTIPLAYER_READY: per slot. No draws.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const DAY := 1440
const QUEST := "siege:"
const REACH_M := 2.6
const FAREWELL_DAYS := 3
const ENDS: Array[String] = ["raised", "yielded", "sacked", "taken"]

static var planted := ""      # tests: "mute" nobody asks, "no_day" the record has no day, "twice" every end is told by notice as well

var vs: ValleySiege = null


func _init(p_vs: ValleySiege = null) -> void:
	vs = p_vs


static func words(key: String) -> String:
	return ValleySiege.words("watch." + key)


# ------------------------------------------------------------------ what he has done in this siege

## The slot's own record of the siege that stands; of another siege it is forgotten.
func mine(slot: int) -> Dictionary:
	var ss := vs.state().slot_state(slot)
	var sg := vs.state().siege
	if not sg.is_empty() and (int(ss.get("w_sid", 0)) != int(sg.sid) or int(ss.get("w_since", -1)) != int(sg.since_tick)):
		ss.merge({"w_sid": int(sg.sid), "w_since": int(sg.since_tick), "w_stood": 0, "w_held": 0, "w_grain": 0, "w_foe": 0, "w_met": 0, "w_owed": 0, "w_end": 0}, true)
	return ss


func count(slot: int, what: String) -> void:
	var m := mine(slot)
	m["w_" + what] = int(m.get("w_" + what, 0)) + 1


## The town thinks the better of whoever held its wall: most for the first time in a siege (data `stood_for`).
func stood_for(slot: int, sid: int) -> void:
	var s := vs._session()
	var led := SiegeTurncoat._ledger(s)
	var d: Dictionary = ValleySiege.doc().get("stood_for", {})
	if led == null or d.is_empty() or not led.settlements.has(sid):
		return
	(s.get(&"progression") as ProgressionWorld).dispatch_deed(slot, String((led.settlements[sid] as Dictionary).get("controlling_faction", "")), String(d["ledger_deed"]), sid,
		float(d["magnitude" if int(mine(slot).w_held) <= 1 else "again_magnitude"]), {"note": "siege_wall"})


func helped(slot: int) -> bool:
	var m := vs.state().slot_state(slot)
	return int(m.get("w_stood", 0)) + int(m.get("w_grain", 0)) > 0


## The serjeant still stands there for him: the siege is over, and he has not been thanked.
func owes(slot: int) -> bool:
	var st := vs.state()
	if st == null or not st.slots.has(slot) or not st.siege.is_empty():
		return false
	var m: Dictionary = st.slots[slot]
	return int(m.get("w_owed", 0)) > ValleySiege._tick_of(vs._session()) and int(m.get("w_sid", 0)) == int(vs._session().get(&"active_settlement_id"))


# ------------------------------------------------------------------ how long the town has

## The Chronicle's own siege, looked at every time the clock moves: how much of it a day brings.
static func watch_pace(sg: Dictionary, now: int) -> void:
	var bp := int(sg.get("done_bp", 0))
	if not sg.has("pace_tick") or bp < int(sg.get("pace_bp", 0)):        # a fight has set them back: measured anew
		sg["pace_tick"] = now
		sg["pace_bp"] = bp
	elif now - int(sg["pace_tick"]) >= 360:
		if bp > int(sg["pace_bp"]):
			sg["pace_day"] = (bp - int(sg["pace_bp"])) * DAY / (now - int(sg["pace_tick"]))
		sg["pace_tick"] = now
		sg["pace_bp"] = bp


## Days until they are over the works if nobody does anything, -1 while nobody can tell.
static func days_left(sg: Dictionary) -> int:
	var pace := int(sg.get("pace_day", 0))
	return -1 if pace <= 0 else maxi(1, ceili(float(10000 - int(sg.get("done_bp", 0))) / float(pace)))


# ------------------------------------------------------------------ the serjeant

func post() -> Vector3:
	var row: Array = ValleySiegeLook.of(vs.host).look.get("watch", [])
	return (row[0] as Dictionary)["pos"] if not row.is_empty() else Vector3.INF


func near(slot: int) -> bool:
	var a := vs._leader()
	if planted == "mute" or a == null or not (owes(slot) or vs.is_besieged() and vs.command.side(slot) == ""):
		return false
	var at := post()
	if at == Vector3.INF:
		return false
	var d := Vector2(a.global_position.x - at.x, a.global_position.z - at.z).length()
	return d <= REACH_M and not ValleyKeyGate.yields(vs.host, d, "", vs.is_besieged())


## {body, facts, choices} of his card.
func card(slot: int) -> Dictionary:
	var s := vs._session()
	var leave := {"id": "leave", "text": vs.words("leave"), "hint": "", "enabled": true}
	if owes(slot):
		return {"body": thanks(slot), "facts": [], "choices": [leave]}
	var sg := vs.state().siege
	var m := mine(slot)
	if int(m.w_foe) > 0:
		return {"body": words("foe"), "facts": [], "choices": [leave]}
	var left := days_left(sg)
	var body := ""
	if int(m.w_met) == 0:
		var because := why(s, int(sg.sid))
		body = words("ask") % [vs.command.defenders(), vs._troops(s)] + ((" " + because) if because != "" else "") + " " + words("why_you")
	else:
		body = words("again." + ("held" if int(m.w_held) > 0 else ("stood" if int(m.w_stood) > 0 else ("grain" if int(m.w_grain) > 0 else "none"))))
	body += " " + (words("left") % VoiceWords.count(left, "day") if left > 0 else words("left_unknown"))
	m["w_met"] = 1
	return {"body": body, "facts": [{"k": ScreenWords.w("valley.siege.breaches"), "v": str(int(sg.breaches))}],
		"choices": vs.choices(slot).filter(func(c: Dictionary) -> bool: return String(c.id) in ["defend", "sneak"]) + [leave]}


## Why the host came, as the Chronicle has it: the event behind the siege; "" where it names none.
static func why(s: Object, sid: int) -> String:
	var ch: Variant = s.get(&"chronicle") if s != null else null
	if not (ch is Object) or not (ch as Object).has_method(&"why_events"):
		return ""
	var laid := 0
	for ev: Dictionary in (ch as Object).call(&"events_since", maxi(0, int((ch as Object).call(&"event_count")) - TownReasons.BACK), 0.0, false):
		if PeopleEnums.EVENT_KINDS[int(ev.get("kind", 0))] == &"SiegeLaid" and int(ev.get("place", 0)) == sid:
			laid = int(ev.id)
	var chain: Array = (ch as Object).call(&"why_events", laid) if laid != 0 else []
	# The war itself he knows of: what he may want to hear is what lies behind it.
	var e: Dictionary = {}
	for c: Dictionary in chain.slice(1):
		if PeopleEnums.EVENT_KINDS[int(c.get("kind", 0))] != &"WarDeclared":
			e = c
			break
	if e.is_empty():
		return words("because_none")
	return words("because") % ValleyWarCampaign._sentence(DirectiveDesk._body(String(e.get("text", "")), int(e.get("tick", 0))))


## What he says when it is over, by what was done and how it ended.
func thanks(slot: int) -> String:
	var m := vs.state().slot_state(slot)
	var did := "held" if int(m.get("w_held", 0)) > 0 else ("stood" if int(m.get("w_stood", 0)) > 0 else "grain")
	return words("end." + ENDS[clampi(int(m.get("w_end", 0)), 0, ENDS.size() - 1)]) + " " + words("did." + did)


func thanked(slot: int) -> void:
	vs.state().slot_state(slot)["w_owed"] = 0


# ------------------------------------------------------------------ the journal

static func quest_id(sid: int, since: int) -> String:
	return "%s%d:%d" % [QUEST, sid, since]


func _log() -> PlayerQuestLog:
	return vs._session().get(&"quest_log") as PlayerQuestLog


## He has given his hand: the siege stands in his journal.
func take(slot: int) -> void:
	var ql := _log()
	var s := vs._session()
	var sg := vs.state().siege
	if ql == null or sg.is_empty():
		return
	var qid := quest_id(int(sg.sid), int(sg.since_tick))
	var town := String(s.call(&"settlement_name", int(sg.sid)))
	ql.ensure_slot(slot)
	if ql.accepted_entry(slot, qid).is_empty():
		ql.accept_quest(slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "story", "settlement_id": int(sg.sid), "settlement_name": town,
			"giver_name": words("who"), "player_linked": true, "heard": true, "clock": {},
			"surfaces": {"title": words("title") % town, "objective": words("aim") % town, "journal_full": words("journal") % [vs._realm_name(s, int(sg.besieger_realm)), town]}}, ValleySiege._tick_of(s))
		ql.pin_quest(slot, qid)
	refresh(slot)


## The aim of the day and the day itself, as the siege stands now.
func refresh(slot: int) -> void:
	var ql := _log()
	var s := vs._session()
	var sg := vs.state().siege
	if ql == null or sg.is_empty() or not ql.has_slot(slot):
		return
	var qid := quest_id(int(sg.sid), int(sg.since_tick))
	if ql.accepted_entry(slot, qid).is_empty():
		return
	var town := String(s.call(&"settlement_name", int(sg.sid)))
	var today := ValleySiege._tick_of(s) / DAY
	ql.set_objective(slot, qid, words("aim_tomorrow" if int(sg.get("assault_day", -1)) == today else "aim") % town)
	var left := days_left(sg) if planted != "no_day" else -1
	ql.set_task(slot, qid, {"who": words("who"), "why": words("task_why") % town, "scale": PlayerQuestLog.SCALE_TOWN, "gain": words("gain") % town, "loss": words("loss"),
		"due": today + left if left > 0 else -1, "due_what": words("due_what") if left > 0 else "", "if_late": words("if_late") % town})


## The siege `sg` is over. True when the journal has said so: then no other notice does.
func over(slot: int, sg: Dictionary, outcome: String, now: int) -> bool:
	var s := vs._session()
	var m := vs.state().slot_state(slot)
	if int(m.get("w_sid", 0)) == int(sg.sid) and int(m.get("w_since", -1)) == int(sg.since_tick) and helped(slot) and int(m.get("w_foe", 0)) == 0 and outcome != "taken":
		m["w_owed"] = now + FAREWELL_DAYS * DAY
		m["w_end"] = maxi(0, ENDS.find(outcome))
	var ql := _log()
	var qid := quest_id(int(sg.sid), int(sg.since_tick))
	if ql == null or not ql.has_slot(slot) or String(ql.accepted_entry(slot, qid).get("status", "")) != "active":
		return false
	var town := String(s.call(&"settlement_name", int(sg.sid)))
	var note := words("over." + outcome) % town
	var told := ql.complete_quest(slot, qid, now, note) if outcome in ["raised", "yielded"] else ql.fail_quest(slot, qid, now, note)
	return told and planted != "twice"
