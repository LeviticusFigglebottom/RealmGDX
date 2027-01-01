class_name TownKin
extends RefCounted
## Cloud PR part `kin` (G023): the past the player chose meets them. On the first evening of a New Journey the person of
## their opening tie (journey.opening: a real, living person of that town in the Chronicle, the one the first card names)
## comes to them in the street, calls their name, says what is between them, and wants one thing: a debt paid, a candle set
## down, a board read. It is done, put off or refused; the caller thinks better or worse of them, the town hears of it,
## coppers change hands, and for some evenings after the caller says what came of it. A refusal can be thought better of.
## Whoever takes over a life that answers to a lord meets the one they are wed to, else the one their household owes.
## Words and numbers: the theme's `towns/kin.json`. The body is KinCaller; the card is the shared interaction card.
##
## A past made in the creator is with one of the walked town's own (`own` in kin.json; JourneyStart.own_town_tie): nobody calls
## him in the street, for his past is no first errand. He may speak of it to them from the first day (a kept row in their talk),
## and once his first line is over they speak of it themselves. On the first evening whoever it is only greets him, in one breath (`hello`):
## while he has his first worry nobody wants anything of him (_greet). Their words are the talks past_*.json, whose owner this is; the
## sum is the tie's own (`sum`), the same in the creator, on the card, in the journal and in the talk.
##
## Per player slot: TownLifeLog.part(slot, "kin"): {v, sid, kind, pid (String: ids are 64 bits), key (a resident standing
## in, else ""), caller, role, op (-100..100), state (due | asked | taken | done | refused | late | over), step (0 | 1
## done), world (whose words of `by_world`, "" the plain ones; absent in older saves), start (day it was made), day (day of the last word), quiet (minute it may begin)}. Made once, on a fresh journey
## (`journey.kin`, ValleySession.boot); an older save has neither and plays on without it. No draws: which greeting is told
## follows from the world's seed and the person. MULTIPLAYER_READY.

const QuestGoal := preload("res://quests/quest_goal.gd")
const _ThemeData = preload("res://themes/theme_data.gd")
const _JourneyStart = preload("res://scenes/valley/journey_start.gd")
const _PlayerWords = preload("res://ui/kit/player_words.gd")
const SUB := "towns/kin.json"
const PART := "kin"
const WED_ONLY := "wed"           # journey.kin of a life that began by taking over somebody (ValleyOwnLife)
const VERSION := 1
const CARD_NAME := "KinCard"
const CALL_NEAR_M := 9.0
const HEAR_M := 3.0

## Tests only (test_kin_greets, the planted fault): true and nobody ever comes, as before this part.
static var planted_nobody := false
static var planted_no_hello := false
static var _doc: Dictionary = {}

var _t := 0.0
var _want := ""
var _called := false
var _card: InteractionCardPresenter = null
var _lv: Node = null
var _tl: Object = null
var _greets: Dictionary = {}         # who comes up to greet him on the first evening
var _hello_want := ""


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(SUB)
		_doc = v if v is Dictionary else {}
	return _doc


static func kind_doc(rec: Dictionary) -> Dictionary:
	var k := (doc().get("kinds", {}) as Dictionary).get(String(rec.get("kind", "")), {}) as Dictionary
	for w: Dictionary in k.get("by_world", []):       # the same errand in the words of the land he is in
		if String(w["id"]) == String(rec.get("world", "")):
			var out := k.merged(w, true)
			out["step"] = (k.get("step", {}) as Dictionary).merged(w.get("step", {}), true)
			return out
	return k


## Which words of `by_world` this land has ("" for the plain ones): the first whose `need` its facts meet (TownSights.meets).
static func world_of(session: Object, kind: String) -> String:
	var facts := TownWorld.of_session(session)
	for w: Dictionary in ((doc().get("kinds", {}) as Dictionary).get(kind, {}) as Dictionary).get("by_world", []):
		if not facts.is_empty() and TownSights.meets(w["need"], facts):
			return String(w["id"])
	return ""


# ------------------------------------------------------------------ the record

## The slot's caller, {} when nobody of their past is here. Never creates one.
static func record(lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session") if lv != null else null
	if s == null:
		return {}
	var r: Dictionary = (TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"] as Dictionary).get(PART, {}) as Dictionary
	for k: String in ["v", "op", "step", "start", "day", "quiet", "told"]:      # JSON numbers come back as floats
		if r.has(k):
			r[k] = int(r[k])
	return r


## Whether the town the player stands in is the one the caller lives in.
static func here(lv: Node, rec: Dictionary) -> bool:
	return not rec.is_empty() and str(int(lv.get(&"session").get(&"active_settlement_id"))) == String(rec.get("sid", ""))


func _begin(lv: Node) -> void:
	var s: Object = lv.get(&"session")
	var j: Variant = s.get(&"journey")
	if planted_nobody or not (j is Dictionary) or String((j as Dictionary).get("kin", "")) == "":
		return
	var life := ValleyOwnLife.record(lv)
	if String((j as Dictionary)["kin"]) == WED_ONLY and (life.is_empty() or TownLife.today(lv) <= int(life["day"])):
		return                                  # cloud X: who wakes in an existing life was met that morning; the evening after is for the one he is wed to
	var who := caller_of(s, lv) if String((j as Dictionary)["kin"]) != WED_ONLY else _wed_to(s)
	if String((j as Dictionary)["kin"]) == WED_ONLY and (who.is_empty() or str(int(who["pid"])) == String(life["pid"])):
		(j as Dictionary)["kin"] = ""            # nobody, or they stood at his bed already; and a debt nobody has is not made up
		return
	if who.is_empty() or not who.has("own") and OneVoice.held(lv):
		return                                  # nobody lives here yet: next tick; or he has his first worry still, and is called by nobody
	(j as Dictionary)["kin"] = ""
	var today := TownLife.today(lv)
	TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"][PART] = {"v": VERSION, "sid": str(int(s.get(&"active_settlement_id"))), "kind": who["kind"],
		"pid": str(int(who.get("pid", 0))), "key": String(who.get("key", "")), "caller": String(who["name"]), "role": String(who["role"]), "world": world_of(s, String(who["kind"])),
		"op": int(((doc()["kinds"] as Dictionary)[who["kind"]] as Dictionary).get("op", 0)), "state": "due", "step": 0,
		"start": today, "day": today, "quiet": int(TownLife.now_min(lv)) + int(doc().get("start_quiet_min", 30))}
	if who.has("own"):
		TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"][PART].merge({"own": true, "sum": int(who["sum"])})


## Who comes: {kind, pid, name, role, key}. The opening tie's own person where they live here and may walk a street; the
## one the player is wed to, or a neighbour their household owes, for a life with a lord over it; a townsman of the walked
## town where the Chronicle knows nobody.
static func caller_of(s: Object, lv: Node) -> Dictionary:
	var j: Dictionary = s.get(&"journey")
	var op: Dictionary = j.get("opening", {}) as Dictionary if j.get("opening") is Dictionary else {}
	var kinds: Dictionary = doc().get("kinds", {})
	var kind := String(op.get("kind", ""))
	var me := int(j.get("person_id", 0))
	var spouse := 0
	var high := false
	for n: Variant in s.get(&"chronicle").call(&"get_notables", 0):
		if n is Dictionary and int((n as Dictionary).get("id", 0)) == me:
			spouse = int((n as Dictionary).get("spouse", 0))
			high = String((n as Dictionary).get("role", "")) in (doc().get("high_roles", []) as Array)
	if String(op.get("partner_key", "")) != "" and kinds.has(kind):
		var r0 := TownDuty._residents(lv)
		var a0: Object = r0.agent(String(op["partner_key"])) if r0 != null else null
		return {} if a0 == null else {"kind": kind, "pid": 0, "key": String(op["partner_key"]), "name": String(a0.get(&"speaker")), "role": "", "own": true, "sum": int(op.get("sum_cp", 0))}
	var folk: Array = LostPeople.without(s.get(&"chronicle"), _JourneyStart.settlement_residents(s.get(&"chronicle"), int(s.get(&"active_settlement_id")), me)).filter(
		func(p: Dictionary) -> bool: return not String(p.get("role", "")) in ["ruler", "child"] and int(p.get("age", 0)) >= 16)
	if not kinds.has(kind):                       # a lord's own (liege), or a tie this part has no words for
		kind = "tally"
		for p: Dictionary in folk:
			if spouse != 0 and int(p["id"]) == spouse:
				return _row("wed_high" if high else "wed", p)
		for want: Variant in doc().get("tally_roles", []):
			for p: Dictionary in folk:
				if String(p.get("role", "")) == String(want):
					return _row(kind, p)
	for p: Dictionary in folk:
		if int(p["id"]) == int(op.get("partner_id", 0)):
			return _row(kind, p)
	if not folk.is_empty() and kind == "tally":
		return _row(kind, folk[0])
	var r := TownDuty._residents(lv)
	for k: Variant in (doc().get("townsmen", {}) as Dictionary).get(kind, []):
		var a: Object = r.agent(String(k)) if r != null else null
		if a != null:
			return {"kind": kind, "pid": 0, "key": String(k), "name": String(a.get(&"speaker")), "role": ""}
	return {}


## The one he is wed to, where they live in this town; {} for nobody.
static func _wed_to(s: Object) -> Dictionary:
	var me := int((s.get(&"journey") as Dictionary).get("person_id", 0))
	var all: Array = s.get(&"chronicle").call(&"get_notables", 0)
	for n: Dictionary in all:
		if int(n["id"]) == me and int(n.get("spouse", 0)) != 0:
			for p: Dictionary in all:
				if int(p["id"]) == int(n["spouse"]) and int(p.get("residence", 0)) == int(s.get(&"active_settlement_id")) and not LostPeople.is_lost(s.get(&"chronicle"), int(p["id"])):
					return _row("wed_high" if String(n.get("role", "")) in (doc().get("high_roles", []) as Array) else "wed", p)
	return {}


static func _row(kind: String, p: Dictionary) -> Dictionary:
	return {"kind": kind, "pid": int(p["id"]), "name": String(p.get("name", "")), "role": String(p.get("role", ""))}


# ------------------------------------------------------------------ the words

static func full_name(lv: Node) -> String:
	var j: Variant = lv.get(&"session").get(&"journey")
	var bg: Dictionary = (j as Dictionary).get("background", {}) as Dictionary if j is Dictionary and (j as Dictionary).get("background") is Dictionary else {}
	return _PlayerWords.name_for(TownLife._slot(lv), String(bg.get("character_name", "")))


static func say(lv: Node, rec: Dictionary, text: String) -> String:
	var k := kind_doc(rec)
	var full := full_name(lv)
	var role := String(rec["role"]).replace("_", " ")
	var v := {"full": full, "name": full.get_slice(" ", 0), "caller": String(rec["caller"]), "me": String(rec["caller"]).get_slice(" ", 0), "who": String(rec["caller"]) + (" the " + role if role != "" else ""),
		"where": String((doc().get("own", {}) as Dictionary).get(String(rec.get("kind", "")), {}).get("where", "")) if is_own(rec) else String((doc().get("words", {}) as Dictionary).get("where", "")),
		"sum": VoiceWords.money(sum_of(rec)), "gift": VoiceWords.money(int(k.get("gift", 0)))}
	for t: String in v:
		text = text.replace("{%s}" % t, String(v[t]))
	return text


## Is the one of his past a person of the walked town, spoken to in their own talk?
static func is_own(rec: Dictionary) -> bool:
	return bool(rec.get("own", false))


## What is asked of him, in coppers: the tie's own sum, else its kind's.
static func sum_of(rec: Dictionary) -> int:
	return int(rec["sum"]) if int(rec.get("sum", 0)) > 0 else int(kind_doc(rec).get("pay", 0))


## The sum as it is said in a talk: in the words its kind has for it, else in coins.
static func sum_words(rec: Dictionary) -> String:
	var said := String(((doc()["own"] as Dictionary).get(String(rec["kind"]), {}) as Dictionary).get("sum_words", ""))
	return said if said != "" else VoiceWords.money(sum_of(rec))


static func word(lv: Node, rec: Dictionary, key: String) -> String:
	return say(lv, rec, String((doc().get("words", {}) as Dictionary).get(key, "")))


static func line(lv: Node, rec: Dictionary, key: String) -> String:
	return say(lv, rec, String(kind_doc(rec).get(key, "")))


static func greeting(lv: Node, rec: Dictionary) -> String:
	var g: Array = kind_doc(rec).get("greets", [])
	return say(lv, rec, String(g[posmod(TownLife._seed(lv.get(&"session")) + int(String(rec["pid"])), g.size())])) if not g.is_empty() else ""


## The goal line of a word given and not yet kept ("" otherwise). It never stands before the guided road's own.
static func goal(lv: Node) -> String:
	var rec := record(lv)
	if not here(lv, rec) or String(rec["state"]) != "taken" or lost(lv, rec):
		return ""
	if kind_doc(rec).has("pay"):
		return word(lv, rec, "goal_pay")
	return word(lv, rec, "goal_report") if int(rec["step"]) > 0 else say(lv, rec, String((kind_doc(rec)["step"] as Dictionary)["goal"]))


## Where that line sends him: the step's own place, else the caller, or the well they wait by. INF when there is none.
static func goal_pos(lv: Node) -> Vector3:
	var rec := record(lv)
	if goal(lv) == "":
		return Vector3.INF
	if not open_step(rec).is_empty() and not kind_doc(rec).has("pay"):
		return _spot(lv, open_step(rec)["at"])
	var p := where(lv, rec)
	return p if p.is_finite() else _spot(lv, doc().get("spot", []))


# ------------------------------------------------------------------ the day

func tick(tl: Object, lv: Node, dt: float) -> void:
	if lv == null or lv.get(&"session") == null:
		return
	_lv = lv
	_tl = tl
	_t -= dt
	var rec := record(lv)
	if _t <= 0.0:
		_t = 0.25
		if rec.is_empty():
			_begin(lv)
			rec = record(lv)
		_hello_want = _greet(lv, rec)
		if rec.is_empty():
			_want = ""
			return
		_settle(lv, rec, TownLife.today(lv))
		if is_own(rec):
			_in_their_talk(lv, rec)
		_want = wanted(lv, rec)
		if _on_foot(lv, rec) and _step_near(lv, rec, "pass", float(doc().get("pass_reach_m", 6.0))):
			_step_done(lv, rec)
	if rec.is_empty():
		if not _greets.is_empty() and String(_greets["key"]) == "":
			var k := KinCaller.of(lv)
			k.party = _looks(_greets)
			k.step(dt, _hello_want, Vector3.INF)
		return
	if String(rec["key"]) == "":
		var b := KinCaller.of(lv)
		b.party = _looks(rec)
		if _want == "come" and b.called_s > float(doc().get("call_s", 75.0)) and String(rec["state"]) == "due":
			rec["state"] = "asked"                 # not heard: the rest of the day by the well
			rec["day"] = TownLife.today(lv)
			_want = "spot"
			_toast(word(lv, rec, "waits"))
		if _on_foot(lv, rec) or not here(lv, rec):
			b.step(dt, _want, _spot(lv, doc().get("spot", [])))
	if String(rec["state"]) == "due" and not _called and _want != "" and _distance(lv, rec) <= CALL_NEAR_M:
		_called = true
		_toast(word(lv, rec, "arrive"))


static func _looks(rec: Dictionary) -> Dictionary:
	return {"id": posmod(int(String(rec["pid"])), 4096), "role": String((doc().get("looks", {}) as Dictionary).get(String(rec["role"]), "commoner")), "name": String(rec["caller"])}


## The first evening, while his first worry is his: whoever of his past lives here says good evening and who they are, once, and wants
## nothing. One of the townsfolk says it when he comes by; anybody else walks up to him, says it and goes. What is between them comes
## when the line is over. Marta says it in her own hall. Returns what the caller's body does ("come" or "").
func _greet(lv: Node, rec: Dictionary) -> String:
	var j: Variant = lv.get(&"session").get(&"journey")
	if planted_nobody or planted_no_hello or not (j is Dictionary) or bool((j as Dictionary).get("kin_hello", false)) or not rec.is_empty() and not is_own(rec) or not ValleyOwnLife.record(lv).is_empty():
		return ""
	var l := OrientationLine.of(lv.get(&"session"))
	var h := TownLife.hour_of(lv)
	if l == null or l.home_for(TownLife._slot(lv)) >= 0 or not OneVoice.held(lv) or h < float(doc().get("from_hour", 17)) or h >= float(doc().get("until_hour", 22)) \
			or ValleyFirstHour.of(lv).played_min() < int(doc().get("start_quiet_min", 30)) or bool(lv.get(&"_in_dungeon")) or bool(lv.get(&"on_the_road")) or not (lv.get(&"player_actor") is Node3D) \
			or ValleyKeyGate.fight_on(lv) != &"":
		return ""
	if is_own(rec):
		var r := TownDuty._residents(lv)
		var a := r.agent(String(rec["key"])) if r != null else null
		if a != null and String(rec["key"]) != OrientationLine.MARTA and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) and _flat(lv, a.pos) <= float(doc().get("hail_m", 6.0)) \
				and absf(a.pos.y - (lv.get(&"player_actor") as Node3D).global_position.y) < 2.0 and not (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
			_hail(lv, rec, String(((doc()["own"] as Dictionary)[String(rec["kind"])] as Dictionary).get("hello", "")), a.pos)
		return ""
	if _greets.is_empty():
		var who := caller_of(lv.get(&"session"), lv) if String((j as Dictionary).get("kin", "")) != "" else {}
		if who.is_empty() or who.has("own"):
			return ""
		_greets = {"kind": who["kind"], "pid": str(int(who.get("pid", 0))), "key": String(who.get("key", "")), "caller": String(who["name"]), "role": String(who["role"]), "world": ""}
	if String(_greets["key"]) != "":
		return ""
	var b := KinCaller.of(lv)
	if b.state == "here":
		_hail(lv, _greets, line(lv, _greets, "hello"), b.pos)
		return ""
	if b.called_s > float(doc().get("call_s", 75.0)):
		return ""                               # he has other things to do: another hour
	return "come" if b.state in ["walking", "spot"] or _in_town(lv) and not _busy(lv) else ""


func _hail(lv: Node, rec: Dictionary, text: String, at: Vector3) -> void:
	(lv.get(&"session").get(&"journey") as Dictionary)["kin_hello"] = true
	var said := say(lv, rec, text)
	if said == "":
		return
	var over := (lv.get(&"player_actor") as Node3D).get_parent()
	BarkLabel.spawn(over, at + Vector3.UP * 2.0, said, 6.5, 30, hash(String(rec["caller"])))
	WorldSound.utter(over, {"key": String(rec["caller"])}, said, at + Vector3.UP * 1.55)


## What the caller does now: "come" to the player, wait at the "spot", or "" (at home). It keeps clear of a card, of the
## question a journey begins with, of a messenger and of a fight: those first.
static func wanted(lv: Node, rec: Dictionary) -> String:
	if is_own(rec) or not here(lv, rec) or String(rec["state"]) == "over" or lost(lv, rec):
		return ""
	var h := TownLife.hour_of(lv)
	var today := TownLife.today(lv)
	var b := lv.get_node_or_null(KinCaller.NODE_NAME) as KinCaller
	var out := b.state if b != null else ""
	if h >= float(doc().get("until_hour", 22)):
		return ""
	match String(rec["state"]):
		"due":
			var from := float(doc().get("from_hour" if today == int(rec["start"]) else "day_from_hour", 17))
			if h < from or TownLife.now_min(lv) < float(rec["quiet"]):
				return ""
			if out != "" and out != "leaving":
				return "come"
			return "come" if _on_foot(lv, rec) and _in_town(lv) and not _busy(lv) else ""
		"asked", "taken":
			return "spot" if h >= float(doc().get("day_from_hour", 8)) else ""
	return "spot" if h >= float(doc().get("after_from_hour", 17)) and today > int(rec["day"]) else ("spot" if today == int(rec["day"]) and out != "" and out != "leaving" else "")


## The caller is missing (the Chronicle's matter): asks for nobody, and no word given to them runs out meanwhile.
static func lost(lv: Node, rec: Dictionary) -> bool:
	return LostPeople.is_lost(lv.get(&"session").get(&"chronicle"), int(String(rec.get("pid", "0"))))


static func _in_town(lv: Node) -> bool:
	var p: Vector3 = (lv.get(&"player_actor") as Node3D).global_position
	return Vector2(p.x, p.z).length() <= float(doc().get("town_reach_m", 110.0))


static func _busy(lv: Node) -> bool:
	if ValleyArrival.is_arriving(lv) or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		return true
	var w: Variant = lv.get(&"world")           # nobody calls him across the street while he sits in the Flagon's hall
	const INDOORS := &"in_tavern"               # theme-lint: ok (a method's name)
	if w is ValleyWorld and (w as ValleyWorld).landscape != null and (w as ValleyWorld).landscape.has_method(INDOORS) \
			and bool((w as ValleyWorld).landscape.call(INDOORS, (lv.get(&"player_actor") as Node3D).global_position)):
		return true
	var c := lv.get_node_or_null(ValleyWarCampaign.NODE_NAME) as ValleyWarCampaign
	return c != null and (not c.pending().is_empty() or (c.messenger != null and c.messenger.state != ""))


static func _on_foot(lv: Node, rec: Dictionary) -> bool:
	return here(lv, rec) and not bool(lv.get(&"_in_dungeon")) and not bool(lv.get(&"on_the_road")) and lv.get(&"player_actor") is Node3D


## The days go by: a call never answered, a word not kept, and the end of it.
func _settle(lv: Node, rec: Dictionary, today: int) -> void:
	if lost(lv, rec):
		if today != int(rec["day"]):
			rec["start"] = int(rec["start"]) + today - int(rec["day"])
			rec["day"] = today
		return
	var since := today - int(rec["day"])
	if is_own(rec) and String(rec["state"]) != "done":
		return                                  # they live here, and it keeps
	match String(rec["state"]):
		"due", "asked":
			if today - int(rec["start"]) >= int(doc().get("wait_days", 3)):
				_close(lv, rec, "late", int(doc().get("op_late", -20)), 0)
				_toast(word(lv, rec, "gone_unheard"))
				rec["state"] = "over"
		"taken":
			if since > int(doc().get("keep_days", 2)):
				_close(lv, rec, "late", int(doc().get("op_late", -20)), int(doc().get("fame_late", -2)))
				_toast(word(lv, rec, "gone_late"))
		"done", "refused", "late":
			if since > int(doc().get("after_days", 5)):
				rec["state"] = "over"


# ------------------------------------------------------------------ places

static func _spot(lv: Node, at: Array) -> Vector3:
	return TownDuty._spot(lv, {"at": at}) if at.size() == 3 else Vector3.INF


## Where the caller stands, INF while they are not out.
static func where(lv: Node, rec: Dictionary) -> Vector3:
	if String(rec["key"]) != "":
		var r := TownDuty._residents(lv)
		var a := r.agent(String(rec["key"])) if r != null else null
		return a.pos if a != null and wanted(lv, rec) != "" and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) else Vector3.INF
	var b := lv.get_node_or_null(KinCaller.NODE_NAME) as KinCaller
	return b.pos if b != null and b.state != "" and b.state != "leaving" else Vector3.INF


static func _flat(lv: Node, p: Vector3) -> float:
	var me: Vector3 = (lv.get(&"player_actor") as Node3D).global_position
	return Vector2(p.x - me.x, p.z - me.z).length() if p.is_finite() else INF


static func _distance(lv: Node, rec: Dictionary) -> float:
	return _flat(lv, where(lv, rec)) if _on_foot(lv, rec) else INF


static func open_step(rec: Dictionary) -> Dictionary:
	return kind_doc(rec).get("step", {}) as Dictionary if String(rec.get("state", "")) == "taken" and int(rec.get("step", 0)) == 0 else {}


static func _step_near(lv: Node, rec: Dictionary, how: String, reach: float) -> bool:
	var st := open_step(rec)
	return not st.is_empty() and String(st["how"]) == how and _flat(lv, _spot(lv, st["at"])) <= reach


func _step_done(lv: Node, rec: Dictionary) -> void:
	var said := say(lv, rec, String(open_step(rec)["said"]))
	rec["step"] = 1
	_toast(said + " " + word(lv, rec, "tell"))


# ------------------------------------------------------------------ the interact key (TownLife asks its parts: part_candidates,
# part_prompt, part_open; the older `candidates` was asked for no more after a join, and whoever came stood there dumb)

## One thing at a time: the place of the errand where the player stands at it, else the caller.
func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	var rec := record(lv)
	if not _on_foot(lv, rec):
		return []
	var reach := float(doc().get("key_reach_m", 3.0))
	if _step_near(lv, rec, "key", reach):
		return [{"id": "step", "pos": _spot(lv, open_step(rec)["at"]), "reach": reach, "fixed": true, "bias_deg": 30.0}]
	var p := where(lv, rec)
	return [{"id": "caller", "pos": Vector3(p.x, pos.y, p.z), "reach": HEAR_M, "fixed": false}] if p.is_finite() else []


func part_prompt(_tl: Object, lv: Node, _id := "") -> String:
	var rec := record(lv)
	if _step_near(lv, rec, "key", float(doc().get("key_reach_m", 3.0))):
		return "[@interact] " + say(lv, rec, String(open_step(rec)["prompt"]))
	return "[@interact] " + word(lv, rec, "prompt" if String(rec["state"]) == "due" else "prompt_after")


func part_open(tl: Object, lv: Node, _id := "") -> bool:
	var rec := record(lv)
	if not _on_foot(lv, rec):
		return false
	_lv = lv
	_tl = tl
	if _step_near(lv, rec, "key", float(doc().get("key_reach_m", 3.0))):
		_step_done(lv, rec)
		return true
	_hear(lv, rec)
	return true


# ------------------------------------------------------------------ the card

func _hear(lv: Node, rec: Dictionary) -> void:
	_met(lv, rec)
	if String(rec["state"]) == "due":
		rec["state"] = "asked"
		_want = "spot" if _want == "" else _want
		_present(lv, rec, greeting(lv, rec) + "\n\n" + line(lv, rec, "ask"), _choices(lv, rec))
		return
	match String(rec["state"]):
		"asked":
			_present(lv, rec, greeting(lv, rec) + "\n\n" + line(lv, rec, "ask"), _choices(lv, rec))
		"taken":
			_present(lv, rec, line(lv, rec, "ask" if kind_doc(rec).has("pay") else "remind") if int(rec["step"]) == 0 else word(lv, rec, "not_yet"), _choices(lv, rec))
		"done":
			_present(lv, rec, line(lv, rec, "after_done"), _choices(lv, rec))
		_:
			_present(lv, rec, line(lv, rec, "after_refused"), _choices(lv, rec))


func _choices(lv: Node, rec: Dictionary) -> Array:
	var k := kind_doc(rec)
	var out: Array = []
	var st := String(rec["state"])
	if st in ["asked", "taken", "refused", "late"]:
		if k.has("pay"):
			var can := _purse(lv) >= sum_of(rec)
			out.append({"id": "pay", "text": line(lv, rec, "pay_word"), "hint": "" if can else word(lv, rec, "short"), "enabled": can})
			if st == "asked":
				out.append({"id": "later", "text": line(lv, rec, "later_word"), "hint": "", "enabled": true})
		elif st == "taken" and int(rec["step"]) > 0:
			out.append({"id": "report", "text": line(lv, rec, "report"), "hint": "", "enabled": true})
		elif st != "taken":
			out.append({"id": "accept", "text": line(lv, rec, "accept") if st == "asked" else word(lv, rec, "amends"), "hint": "", "enabled": true})
		if st in ["asked", "taken"]:
			out.append({"id": "refuse", "text": line(lv, rec, "refuse"), "hint": "", "enabled": true})
	out.append({"id": "leave", "text": word(lv, rec, "leave" if st == "asked" else "go"), "hint": "", "enabled": true})
	return out


func _present(lv: Node, rec: Dictionary, body: String, choices: Array) -> void:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = CARD_NAME
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_sync)
	_card.bind(lv.get(&"hud_orchestrator"), TownLife._slot(lv))
	_card.present({"title": say(lv, rec, "{who}"), "subtitle": line(lv, rec, "tie"), "body": body,
		"facts": [], "choices": choices, "show_hints": true})
	_sync()


func _sync() -> void:
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var lv := _lv
	var rec := record(lv) if lv != null and is_instance_valid(lv) else {}
	if rec.is_empty() or id == "leave":
		_card.dismiss()
		_sync()
		return
	var body := answer(lv, rec, id)
	if body == "":
		_card.dismiss()
		_sync()
		return
	_present(lv, rec, body, [{"id": "leave", "text": word(lv, rec, "go"), "hint": "", "enabled": true}])


## What the caller says to a choice, and what comes of it. "" where there is nothing to say.
func answer(lv: Node, rec: Dictionary, id: String) -> String:
	var k := kind_doc(rec)
	var st := String(rec["state"])
	var made_good := st == "refused" or st == "late"
	match id:
		"later", "accept":
			if id == "later" and not k.has("pay") or id == "accept" and not k.has("step") or not st in ["asked", "refused", "late"]:
				return ""
			rec["state"] = "taken"
			rec["step"] = 0
			rec["day"] = TownLife.today(lv)
			QuestGoal.word_given(lv, TownLife._slot(lv))
			return line(lv, rec, "later_said" if id == "later" else "remind")
		"refuse":
			if not st in ["asked", "taken"]:
				return ""
			_close(lv, rec, "refused", int(doc().get("op_refused", -30)), int(k.get("fame_refused", 0)))
			return line(lv, rec, "refused")
		"pay":
			if not k.has("pay") or not st in ["asked", "taken", "refused", "late"] or _purse(lv) < sum_of(rec):
				return ""
			_tl.call(&"pay", lv, -sum_of(rec))
			if k.has("item"):
				_give_item(lv, k["item"])
			_toast(word(lv, rec, "bought" if k.has("item") else "paid"))
		"report":
			if st != "taken" or int(rec["step"]) == 0:
				return ""
			if int(k.get("gift", 0)) > 0:
				_tl.call(&"pay", lv, int(k["gift"]))
				_toast(word(lv, rec, "gift"))
		_:
			return ""
	_close(lv, rec, "done", int(doc().get("op_done", 30)), int(k.get("fame_done", 0)))
	if id == "pay":
		_deed(lv, rec, &"Trade")                 # what was owed is paid, or a thing bought back: no gift, and no knight hears of it
	elif not made_good:
		_deed(lv, rec, &"Gift")
	return line(lv, rec, "thanks")


func _purse(lv: Node) -> int:
	return TownLife.money_of(lv.get(&"session"), TownLife._slot(lv))


## The matter is settled one way: what the caller thinks of the player, and what the town hears.
func _close(lv: Node, rec: Dictionary, state: String, op: int, fame: int) -> void:
	rec["state"] = state
	rec["day"] = TownLife.today(lv)
	rec["op"] = clampi(int(rec["op"]) + op, -100, 100)
	_met(lv, rec)
	if fame != 0:
		TownLifeLog.of(lv.get(&"session")).add_fame(TownLife._slot(lv), TownLife.VALLEY_SID, fame)


## The caller among the town's own people (the store its talk and its rumours run on, saved with the journey), thinking of
## the player what the record says. Returns the person there, 0 when that store is not built.
func _met(lv: Node, rec: Dictionary) -> int:
	var dl: Object = lv.get(&"session").get(&"deeds")
	if dl == null:
		return 0
	var st: Object = dl.call(&"ensure")
	var key := String(rec["key"]) if String(rec["key"]) != "" else "kin_" + String(rec["pid"])
	var id := int(dl.call(&"person_by_key", key))
	if id == 0:
		id = int(st.call(&"add_person", {"key": key, "name": String(rec["caller"]), "first": String(rec["caller"]).get_slice(" ", 0), "role": "role.laborer",
			"age_band": "adult", "sex": "x", "wealth": 20, "job": String(rec["role"]).replace("_", " "), "home": st.get(&"venue"), "location": st.get(&"venue")}))
	var me := int(dl.call(&"join_slot", TownLife._slot(lv)))
	var was: Dictionary = st.call(&"rel", id, me)
	# One of the walked town thinks of him already: a friend of old no less than the book says, and then only what he does here is
	# added. To hear them out or to put them off costs nothing.
	var start := int(((doc()["kinds"] as Dictionary).get(String(rec["kind"]), {}) as Dictionary).get("op", 0))
	var thinks := int(rec["op"]) * 10
	if is_own(rec) and not planted_reset:
		thinks = int(was.get("opinion", 0))
		if not rec.has("told"):
			thinks = maxi(thinks, start * 10)
			rec["told"] = start if String(rec["state"]) in ["due", "asked"] or int(rec["day"]) == TownLife.today(lv) else int(rec["op"])
		thinks += (int(rec["op"]) - int(rec["told"])) * 10
		rec["told"] = int(rec["op"])
	st.call(&"set_rel", id, me, thinks, maxi(150, int(was.get("familiarity", 0))), int(was.get("bonds", 0)))
	st.call(&"advance_ticks", 0)
	return id


## What was done for one of the town is a deed there like any other, and is told on: an errand is a kindness, money owed is not.
func _deed(lv: Node, rec: Dictionary, kind: StringName) -> void:
	var id := _met(lv, rec)
	if id != 0:
		lv.get(&"session").get(&"deeds").call(&"record", TownLife._slot(lv), kind, {"victim": id, "magnitude": 0.5, "subkind": "town_kin", "pos": (lv.get(&"player_actor") as Node3D).global_position, "observers": []})


func _give_item(lv: Node, row: Dictionary) -> void:
	var s: Object = lv.get(&"session")
	var led: ItemLedger = s.get(&"m9_world").get(&"item_ledger") as ItemLedger if s.get(&"m9_world") != null else null
	var slot := TownLife._slot(lv)
	if led == null or not led.is_slot_active(slot):
		return
	var ch: Object = s.get(&"chronicle")
	led.add_item(slot, CreatorRules.make_kit_item(String(row["id"]), row, 0, slot, int((s.get(&"journey") as Dictionary).get("person_id", 0)), TownLife._seed(s),
		int(ch.call(&"get_year")), int(ch.call(&"get_tick")), String(s.call(&"settlement_name", int(s.get(&"active_settlement_id"))))))


func _toast(text: String) -> void:
	if _lv != null and is_instance_valid(_lv):
		TownDuty._toast(_lv, text)


# ------------------------------------------------------------------ the talk with one of the walked town (data/quests/talks/past_*.json)

const OWNER := "past"

## A row of their own page while there is something between them: opened by it, the talk stands where the matter stands.
func _in_their_talk(lv: Node, rec: Dictionary) -> void:
	var ts := TalkScenes.of(lv.get(&"session"))
	if ts == null:
		return
	ts.own(OWNER, self)
	var slot := TownLife._slot(lv)
	var own: Dictionary = (doc()["own"] as Dictionary)[String(rec["kind"])]
	if ts.running(slot, String(rec["key"])) == String(own["scene"]) and not (is_instance_valid(ValleyTalk.of(lv).panel) and ValleyTalk.of(lv).panel.visible):
		ts.finish(slot, String(own["scene"]))      # he walked off in the middle of it: they have beds and bread to sell him, and the row waits
	var node := "" if String(rec["state"]) in ["done", "over"] else ("start" if String(rec["state"]) == "due" else "again")
	var now := ts.kept(slot, String(rec["key"])).any(func(r: Dictionary) -> bool: return String(r["id"]) == TalkScenes.KEPT + OWNER)
	if node == "":
		_square(lv)
		if now:
			ts.drop_row(slot, OWNER)
	elif not now or _node != node:
		ts.keep_row(slot, String(rec["key"]), OWNER, String(own["row"]), String(own["scene"]), node)
	_node = node

## What the town's people hold to be open between the two is over when it is settled (a store built anew after a load has it again).
func _square(lv: Node) -> void:
	var st: Object = lv.get(&"session").get(&"deeds").get(&"store")
	var sit: Dictionary = st.call(&"situation", int((ValleyOpening.of(lv).result_for(TownLife._slot(lv)).get("tie", {}) as Dictionary).get("situation", 0))) if st != null else {}
	if not sit.is_empty() and int(sit["state"]) == PeopleEnums.S_OPEN:
		sit["state"] = PeopleEnums.S_CLOSED


static var planted_to_a_spouse := false    # tests only: as it was, his own wife's page was taken by it
static var planted_reset := false          # tests only: as it was, hearing them out set their regard back to what the book says
static var planted_everybody := false      # tests only: as it was, all five of the book spoke to him of a past with them
var _node := ""                       # where the kept row opens their talk


## What their talk asks: where the matter stands, what is in his purse, and the names in the sentences.
func talk_fact(slot: int, name: StringName, person_key: String) -> Variant:
	var lv := _lv
	if lv == null or not is_instance_valid(lv) or slot != TownLife._slot(lv):
		return null
	var rec := record(lv)
	if not is_own(rec) or person_key != String(rec["key"]) and not planted_everybody:
		return null                                # the other four of the book have no such thing with him
	match String(name):
		"raised": return String(rec["state"]) == "due" and not OneVoice.held(lv) \
			and (planted_to_a_spouse or ValleyFamily.of(lv).spouse_key(slot) != person_key)      # they speak of it once his first worry is over; the one he is wed to does not greet him as a pupil come home (the row is there)
		"open": return String(rec["state"]) in ["due", "asked", "taken", "refused", "late"]
		"taken": return String(rec["state"]) == "taken"
		"found": return String(rec["state"]) == "taken" and int(rec["step"]) > 0
		"can_pay": return _purse(lv) >= sum_of(rec)
		"boy_home": return WilkinLine.has(OrientationLine.of(lv.get(&"session")).facts(slot), "home")
		"sum": return sum_words(rec)
		"gift", "name", "full": return say(lv, rec, "{%s}" % name)
	return null


func talk_act(slot: int, name: StringName, person_key: String) -> Dictionary:
	var lv := _lv
	var rec := record(lv) if lv != null and is_instance_valid(lv) and slot == TownLife._slot(lv) else {}
	if not is_own(rec) or person_key != String(rec["key"]) and not planted_everybody:
		return {"ok": false}
	_met(lv, rec)
	if String(rec["state"]) == "due":
		rec["state"] = "asked"
	return {"ok": answer(lv, rec, String(name)) != ""}
