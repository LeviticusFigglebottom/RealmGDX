class_name EnvoyAnswer
extends RefCounted
## Cloud MQ, the one small matter of a common man's by which a quiet world gets its war, or is spared it: a strong neighbour's envoy
## lodges at the Flagon, the ruler the player serves has answered him, and somebody has to take him the answer. This is the matter as
## facts and state (node-free); who stands where and speaks is ValleyEnvoyAnswer, and what an answer does in the world is the
## Chronicle's, by cloud W's EnvoyBearer.
##
##   now      the envoy that waits, {} when none does: {key, state, realm_name, ruler_name, our_ruler_name, price_cp, pays, since, until, who, called}
##            state  "waits" nobody has asked him yet; "refused" he was asked and said no (he may still think better of it);
##                   "told" he has the answer and the journal has the matter
##   after    the matters that ended with him in them: the same row with {way, war, day, said, month}. way: one of EnvoyBearer.WAYS, or
##            LATE (he had said yes and never went: a cool letter did it). said: somebody has named it, from the next day on. month: the
##            one sentence a month later has been said; then the row goes
##
## A GameSession subsystem ("envoy_answer", chunk PLYR, per slot). Words: data/quests/envoy_answer.json. MULTIPLAYER_READY. No draws.

const SUB_NAME := "envoy_answer"
const SCHEMA_VERSION := 1
const REL := "quests/envoy_answer.json"
const QUEST := "envoy_answer:"
const TPD := 1440
const LATE := "late"
const DAY_KEEPS := 7                  # days in which what he did is still worth naming in passing
const MONTH_KEEPS := 60               # and the days after the month in which the one sentence still comes
const TEXT_KEYS: Array[String] = ["key", "state", "realm_name", "ruler_name", "our_ruler_name", "who", "way"]
const INT_KEYS: Array[String] = ["price_cp", "since", "until", "day"]      # theme-lint: ok (the bearer's own key)
const FLAG_KEYS: Array[String] = ["pays", "called", "war", "said", "month"]

## Planted faults (tests/war/test_envoy_answer.gd).
static var planted_early := false         # he is asked in the middle of his first evening
static var planted_deaf := false          # whatever he says, it reaches the envoy as it was given
static var planted_forever := false       # the last day goes by and nobody closes the matter
static var planted_unsaved := false       # a save knows nothing of it
static var planted_again := false         # the month's sentence is said and said again

var _slots: Dictionary = {}               # slot -> {now, after}


# ------------------------------------------------------------------ words

static func doc() -> Dictionary:
	var d: Variant = DataRoot.shared_json(REL)
	return d if d is Dictionary else {}


static func word(key: String, args: Dictionary = {}) -> String:
	return WaysDown.begin_well(String((doc().get("words", {}) as Dictionary).get(key, key)), args)


## What the sentences about `m` are filled with.
static func args_of(m: Dictionary) -> Dictionary:
	return {"realm": String(m["realm_name"]), "their_ruler": String(m["ruler_name"]), "our_ruler": String(m["our_ruler_name"]), "who": String(m.get("who", "")),
		"price": VoiceWords.money(int(m["price_cp"])), "last": WordGiven.day_words(last_day(m) * TPD)}      # theme-lint: ok (the bearer's own key)


## The world's day on whose evening he stands there last: he rides at `until`, and that may be the midnight after it.
@warning_ignore("integer_division")
static func last_day(m: Dictionary) -> int:
	return (int(m["until"]) - 1) / TPD


static func yes_no(m: Dictionary) -> String:
	return "yes" if bool(m["pays"]) else "no"


static func hours() -> Array:
	return doc().get("hours", [8, 20])


## The words' key for how `m` ended: "no.bear_kinder", "own", "late.no".
static func how(m: Dictionary) -> String:
	if String(m["way"]) == LATE:
		return "late." + yes_no(m)
	return "own" if String(m["way"]) == EnvoyBearer.PAID else yes_no(m) + "." + String(m["way"])


static func quest_id(m: Dictionary) -> String:
	return QUEST + String(m["key"])


# ------------------------------------------------------------------ the matter

static func register(session: Object) -> EnvoyAnswer:
	var gs: Object = session.get(&"game_session") as Object if session != null else null
	if gs == null:
		return null
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	if cur is EnvoyAnswer:
		return cur as EnvoyAnswer
	var e := EnvoyAnswer.new()
	gs.call(&"register_subsystem", SUB_NAME, e)
	return e


static func of(session: Object) -> EnvoyAnswer:
	return register(session)


func slot(s: int) -> Dictionary:
	if not _slots.has(s):
		_slots[s] = {"now": {}, "after": []}
	return _slots[s]


func now_of(s: int) -> Dictionary:
	return slot(s)["now"]


static func _tick(session: Object) -> int:
	return int(session.get(&"chronicle").call(&"get_tick"))


static func _today(session: Object) -> int:
	@warning_ignore("integer_division")
	return _tick(session) / TPD


## Once a second: an envoy who has come is taken note of, one who has ridden is let go, and if the player had his answer in hand the
## journal says what was done without him.
func look(session: Object, s: int) -> void:
	var st := slot(s)
	var m: Dictionary = st["now"]
	var k := EnvoyBearer.waiting(session, s)
	if not m.is_empty() and String(k.get("key", "")) != String(m["key"]) and not planted_forever:
		if _tick(session) >= int(m["until"]) and _still_asked(session, s, String(m["key"])) and _tick(session) < int(m["until"]) + TPD:
			return                                        # his time is up, and the letter has not gone yet
		_over(session, s, m)
		m = {}
	if m.is_empty() and not k.is_empty():
		m = {"key": String(k["key"]), "state": "waits", "realm_name": String(k["realm_name"]), "ruler_name": String(k["ruler_name"]), "our_ruler_name": String(k["our_ruler_name"]),
			"price_cp": int(k["price_cp"]), "pays": bool(k["pays"]), "since": int(k["since"]), "until": int(k["until"]), "who": "", "called": false}      # theme-lint: ok (the bearer's own key)
		st["now"] = m
	var left: Array = (st["after"] as Array).filter(func(a: Dictionary) -> bool: return not bool(a["month"]) and _today(session) <= int(a["day"]) + int(doc().get("month_days", 30)) + MONTH_KEEPS)
	if left.size() != (st["after"] as Array).size() and not planted_again:
		st["after"] = left


static func _still_asked(session: Object, s: int, key: String) -> bool:
	var desk := session.call(&"directive_desk") as DirectiveDesk
	return desk != null and desk.court_embassies(s).any(func(k: Dictionary) -> bool: return "%d|%d" % [int(k["realm"]), int(k["since"])] == key)


static func _realm(m: Dictionary) -> int:
	return String(m["key"]).get_slice("|", 0).to_int()


func _over(session: Object, s: int, m: Dictionary) -> void:
	slot(s)["now"] = {}
	if String(m["state"]) != "told":
		return
	var ql: PlayerQuestLog = session.get(&"quest_log")
	if _tick(session) < int(m["until"]):                  # a throne has changed or another war has come between: nobody asks any more
		ql.mark_moot(s, quest_id(m), _tick(session), "", word("gone", args_of(m)))
		return
	m.merge({"way": LATE, "war": not bool(m["pays"]) and EnvoyBearer.at_war(session, s, _realm(m)), "day": _today(session), "said": false, "month": false}, true)
	(slot(s)["after"] as Array).append(m)
	_grow(session, s, m)
	ql.fail_quest(s, quest_id(m), _tick(session), word(how(m) + (".war" if bool(m["war"]) else ""), args_of(m)))


## May the hall ask him now? Not in his first evening nor his first ten minutes, not if he wears the crown himself, and not when the
## envoy will not stand there again.
func may_ask(session: Object, s: int) -> bool:
	var m := now_of(s)
	if m.is_empty() or String(m["state"]) != "waits" or not _can_still(session, m):
		return false
	var desk := session.call(&"directive_desk") as DirectiveDesk
	if desk == null or desk.is_ruler(s):
		return false
	if planted_early:
		return true
	var bd: Variant = session.get(&"quest_board")
	return not OrientationLine.holds(session, s) and not (bd is ValleyQuestBoard and (bd as ValleyQuestBoard).errand_book().too_early(s))


static func _can_still(session: Object, m: Dictionary) -> bool:
	return _tick(session) < mini(int(m["until"]), last_day(m) * TPD + (int(hours()[1]) - 1) * 60)


## He has said no once and could still go.
func may_think_better(session: Object, s: int) -> bool:
	return String(now_of(s).get("state", "")) == "refused" and _can_still(session, now_of(s))


func refuse(s: int) -> void:
	if String(now_of(s).get("state", "")) == "waits":
		now_of(s)["state"] = "refused"


## He takes it: the journal has the matter, as large as a town's, due on the envoy's last day.
func take(session: Object, s: int, who: String) -> bool:
	var m := now_of(s)
	if not String(m.get("state", "")) in ["waits", "refused"] or String(EnvoyBearer.waiting(session, s).get("key", "")) != String(m["key"]):
		return false
	m["who"] = who
	var a := args_of(m)
	var yn := yes_no(m)
	var ql: PlayerQuestLog = session.get(&"quest_log")
	var sid := int(session.get(&"active_settlement_id"))
	if not ql.accept_quest(s, {"quest_id": quest_id(m), "state": "active", "state_token": "open", "quest_kind": "realm", "settlement_id": sid, "settlement_name": String(session.call(&"settlement_name", sid)),
			"giver_name": who, "player_linked": true, "clock": {"days_remaining": maxi(0, last_day(m) - _today(session))},
			"surfaces": {"title": word("journal.title", a), "objective": word("aim." + yn, a), "journal_full": word("journal." + yn, a)}}, _tick(session)):
		return false
	m["state"] = "told"
	ql.pin_quest(s, quest_id(m))
	ql.set_task(s, quest_id(m), {"aim": word("aim." + yn, a), "who": who, "why": word("why." + yn, a), "scale": PlayerQuestLog.SCALE_TOWN, "due": last_day(m), "due_hour": int(hours()[1]),
		"if_late": word("if_late", a), "loss": word("loss.no", a) if yn == "no" else ""})
	return true


## He says it to the envoy's face, in one of EnvoyBearer.WAYS. {ok, error, war, text}: what the envoy answers.
func give(session: Object, s: int, way: String) -> Dictionary:
	var m := now_of(s)
	if String(m.get("state", "")) != "told":
		return {"ok": false, "error": "not_told", "war": false, "text": ""}
	var r := EnvoyBearer.carry(session, s, EnvoyBearer.AS_IS if planted_deaf else way)
	if not bool(r["ok"]):
		return r.merged({"text": word("ans.gone", args_of(m)) if String(r["error"]) == "nobody_waits" else ""})
	m.merge({"way": String(r["way"]), "war": bool(r["war"]), "day": _today(session), "said": false, "month": false}, true)
	slot(s)["now"] = {}
	(slot(s)["after"] as Array).append(m)
	var a := args_of(m)
	var key := how(m) + (".war" if bool(m["war"]) else "")
	_grow(session, s, m)
	(session.get(&"quest_log") as PlayerQuestLog).complete_quest(s, quest_id(m), _tick(session), word("did." + key, a))
	return r.merged({"text": word("ans." + key, a)})


## War has come of it: the matter is a realm's now, and the journal keeps it so.
static func _grow(session: Object, s: int, m: Dictionary) -> void:
	if bool(m["war"]) and String(m["way"]) != LATE:
		(session.get(&"quest_log") as PlayerQuestLog).set_task(s, quest_id(m), {"scale": PlayerQuestLog.SCALE_REALM, "why": word("why.war", args_of(m)), "due": -1, "due_hour": -1, "if_late": "", "loss": ""}, false)
	elif bool(m["war"]):
		(session.get(&"quest_log") as PlayerQuestLog).set_task(s, quest_id(m), {"scale": PlayerQuestLog.SCALE_REALM}, false)


# ------------------------------------------------------------------ afterwards

## What somebody in town has to say of it today: {row, part: "said" | "month", text}, {} when nothing. Told is told: `heard`.
func word_of(session: Object, s: int) -> Dictionary:
	var today := _today(session)
	for m: Dictionary in slot(s)["after"]:
		var d := today - int(m["day"])
		if not bool(m["month"]) and d >= int(doc().get("month_days", 30)):
			return {"row": m, "part": "month", "text": word("month." + _turned_out(session, s, m), args_of(m))}
		if not bool(m["said"]) and d >= 1 and d <= DAY_KEEPS:
			var k := "late" if String(m["way"]) == LATE else ("no.war" if bool(m["war"]) else how(m))
			return {"row": m, "part": "said", "text": word("day." + k, args_of(m))}
	return {}


## How it stands a month on, by the wars of that day.
static func _turned_out(session: Object, s: int, m: Dictionary) -> String:
	var war := EnvoyBearer.at_war(session, s, _realm(m))
	if bool(m["pays"]) and String(m["way"]) != EnvoyBearer.PAID:
		return "war_other" if war else "yes"
	if String(m["way"]) == EnvoyBearer.PAID:
		return "war_other" if war else "own"
	var late := "late." if String(m["way"]) == LATE else ""
	if bool(m["war"]):
		return late + ("war" if war else "war_over")
	return "war_other" if war else ("late" if late != "" else "no")


static func heard(w: Dictionary) -> void:
	if not (planted_again and String(w["part"]) == "month"):
		(w["row"] as Dictionary)[String(w["part"])] = true


# ------------------------------------------------------------------ save (PLYR, per slot; docs/SAVES.md)

static func begin_load(session: Object) -> void:
	var e := EnvoyAnswer.of(session)
	if e != null:
		e._slots.clear()


func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_s: int, _person_id: int = 0, _tick_now: int = 0) -> void:
	pass


func on_leave_slot(s: int) -> void:
	_slots.erase(s)


func to_dict(s: int = -1) -> Dictionary:
	if planted_unsaved or not _slots.has(s) or ((_slots[s]["now"] as Dictionary).is_empty() and (_slots[s]["after"] as Array).is_empty()):
		return {}
	var out: Dictionary = (_slots[s] as Dictionary).duplicate(true)
	out["schema_version"] = SCHEMA_VERSION
	return out


func from_dict(s: Variant, d: Variant = null) -> Dictionary:
	if not (s is int) or not (d is Dictionary):
		return {"ok": false, "error": "PLYR.envoy_answer needs a slot and a Dictionary"}
	var si := int(s)
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(si)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].envoy_answer: bad schema" % si}
	var rows: Array = []
	for r: Variant in (dd["after"] as Array if dd.get("after") is Array else []):
		if r is Dictionary and String((r as Dictionary).get("way", "")) in EnvoyBearer.WAYS + [LATE]:
			rows.append(_row(r))
	var n: Variant = dd.get("now")
	_slots[si] = {"now": _row(n) if n is Dictionary and String((n as Dictionary).get("key", "")).contains("|") else {}, "after": rows}
	return {"ok": true, "error": ""}


## A row as the file has it, in its own types (JSON brings whole numbers back as floats).
static func _row(r: Dictionary) -> Dictionary:
	var out := {}
	for k: String in TEXT_KEYS:
		out[k] = String(r.get(k, ""))
	for k: String in INT_KEYS:
		out[k] = int(r.get(k, 0))
	for k: String in FLAG_KEYS:
		out[k] = bool(r.get(k, false))
	return out


func state_hash() -> String:
	return RealmRng.hash_variant(_slots)
