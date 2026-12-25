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
## Per player slot: TownLifeLog.part(slot, "kin"): {v, sid, kind, pid (String: ids are 64 bits), key (a resident standing
## in, else ""), caller, role, op (-100..100), state (due | asked | taken | done | refused | late | over), step (0 | 1
## done), start (day it was made), day (day of the last word), quiet (minute it may begin)}. Made once, on a fresh journey
## (`journey.kin`, ValleySession.boot); an older save has neither and plays on without it. No draws: which greeting is told
## follows from the world's seed and the person. MULTIPLAYER_READY.

const _ThemeData = preload("res://themes/theme_data.gd")
const _JourneyStart = preload("res://scenes/valley/journey_start.gd")
const _PlayerWords = preload("res://ui/kit/player_words.gd")
const SUB := "towns/kin.json"
const PART := "kin"
const VERSION := 1
const CARD_NAME := "KinCard"
const CALL_NEAR_M := 9.0
const HEAR_M := 3.0

## Tests only (test_kin_greets, the planted fault): true and nobody ever comes, as before this part.
static var planted_nobody := false
static var _doc: Dictionary = {}

var _t := 0.0
var _want := ""
var _called := false
var _card: InteractionCardPresenter = null
var _lv: Node = null
var _tl: Object = null


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(SUB)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_kin.gd doc:43")
	return _doc


static func kind_doc(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (doc().get("kinds", {}) as Dictionary).get(String(rec.get("kind", "")), {}) as Dictionary


# ------------------------------------------------------------------ the record

## The slot's caller, {} when nobody of their past is here. Never creates one.
static func record(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_kin.gd record:55")
	if s == null:
		return {}
	zzt = LoadTrace.zz(zzt, "town_kin.gd record:57")
	var r: Dictionary = (TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"] as Dictionary).get(PART, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_kin.gd record:58")
	for k: String in ["v", "op", "step", "start", "day", "quiet"]:      # JSON numbers come back as floats
		if r.has(k):
			r[k] = int(r[k])
	zzt = LoadTrace.zz(zzt, "town_kin.gd record:61")
	return r


## Whether the town the player stands in is the one the caller lives in.
static func here(lv: Node, rec: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return not rec.is_empty() and str(int(lv.get(&"session").get(&"active_settlement_id"))) == String(rec.get("sid", ""))


func _begin(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_kin.gd _begin:71")
	var j: Variant = s.get(&"journey")
	zzt = LoadTrace.zz(zzt, "town_kin.gd _begin:72")
	if planted_nobody or not (j is Dictionary) or String((j as Dictionary).get("kin", "")) == "":
		return
	zzt = LoadTrace.zz(zzt, "town_kin.gd _begin:74")
	var who := caller_of(s, lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _begin:75")
	if who.is_empty():
		return                                  # nobody lives here yet: next tick
	zzt = LoadTrace.zz(zzt, "town_kin.gd _begin:77")
	(j as Dictionary)["kin"] = ""
	zzt = LoadTrace.zz(zzt, "town_kin.gd _begin:78")
	var today := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _begin:79")
	TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"][PART] = {"v": VERSION, "sid": str(int(s.get(&"active_settlement_id"))), "kind": who["kind"],
		"pid": str(int(who.get("pid", 0))), "key": String(who.get("key", "")), "caller": String(who["name"]), "role": String(who["role"]),
		"op": int(((doc()["kinds"] as Dictionary)[who["kind"]] as Dictionary).get("op", 0)), "state": "due", "step": 0,
		"start": today, "day": today, "quiet": int(TownLife.now_min(lv)) + int(doc().get("start_quiet_min", 30))}


## Who comes: {kind, pid, name, role, key}. The opening tie's own person where they live here and may walk a street; the
## one the player is wed to, or a neighbour their household owes, for a life with a lord over it; a townsman of the walked
## town where the Chronicle knows nobody.
static func caller_of(s: Object, lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var j: Dictionary = s.get(&"journey")
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:90")
	var op: Dictionary = j.get("opening", {}) as Dictionary if j.get("opening") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:91")
	var kinds: Dictionary = doc().get("kinds", {})
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:92")
	var kind := String(op.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:93")
	var me := int(j.get("person_id", 0))
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:94")
	var spouse := 0
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:95")
	var high := false
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:96")
	for n: Variant in s.get(&"chronicle").call(&"get_notables", 0):
		if n is Dictionary and int((n as Dictionary).get("id", 0)) == me:
			spouse = int((n as Dictionary).get("spouse", 0))
			high = String((n as Dictionary).get("role", "")) in (doc().get("high_roles", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:100")
	var folk: Array = _JourneyStart.settlement_residents(s.get(&"chronicle"), int(s.get(&"active_settlement_id")), me).filter(
		func(p: Dictionary) -> bool: return not String(p.get("role", "")) in ["ruler", "child"] and int(p.get("age", 0)) >= 16)
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:102")
	if not kinds.has(kind):                       # a lord's own (liege), or a tie this part has no words for
		kind = "tally"
		for p: Dictionary in folk:
			if spouse != 0 and int(p["id"]) == spouse:
				return _row("wed_high" if high else "wed", p)
		for want: Variant in doc().get("tally_roles", []):
			for p: Dictionary in folk:
				if String(p.get("role", "")) == String(want):
					return _row(kind, p)
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:111")
	for p: Dictionary in folk:
		if int(p["id"]) == int(op.get("partner_id", 0)):
			return _row(kind, p)
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:114")
	if not folk.is_empty() and kind == "tally":
		return _row(kind, folk[0])
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:116")
	var r := TownDuty._residents(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:117")
	for k: Variant in (doc().get("townsmen", {}) as Dictionary).get(kind, []):
		var a: Object = r.agent(String(k)) if r != null else null
		if a != null:
			return {"kind": kind, "pid": 0, "key": String(k), "name": String(a.get(&"speaker")), "role": ""}
	zzt = LoadTrace.zz(zzt, "town_kin.gd caller_of:121")
	return {}


static func _row(kind: String, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"kind": kind, "pid": int(p["id"]), "name": String(p.get("name", "")), "role": String(p.get("role", ""))}


# ------------------------------------------------------------------ the words

static func full_name(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var j: Variant = lv.get(&"session").get(&"journey")
	zzt = LoadTrace.zz(zzt, "town_kin.gd full_name:132")
	var bg: Dictionary = (j as Dictionary).get("background", {}) as Dictionary if j is Dictionary and (j as Dictionary).get("background") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_kin.gd full_name:133")
	return _PlayerWords.name_for(TownLife._slot(lv), String(bg.get("character_name", "")))


static func say(lv: Node, rec: Dictionary, text: String) -> String:
	var zzt := Time.get_ticks_usec()
	var k := kind_doc(rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd say:138")
	var full := full_name(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd say:139")
	var role := String(rec["role"]).replace("_", " ")
	zzt = LoadTrace.zz(zzt, "town_kin.gd say:140")
	var v := {"full": full, "name": full.get_slice(" ", 0), "caller": String(rec["caller"]), "who": String(rec["caller"]) + (" the " + role if role != "" else ""),
		"sum": VoiceWords.money(int(k.get("pay", 0))), "gift": VoiceWords.money(int(k.get("gift", 0)))}
	zzt = LoadTrace.zz(zzt, "town_kin.gd say:142")
	for t: String in v:
		text = text.replace("{%s}" % t, String(v[t]))
	zzt = LoadTrace.zz(zzt, "town_kin.gd say:144")
	return text


static func word(lv: Node, rec: Dictionary, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return say(lv, rec, String((doc().get("words", {}) as Dictionary).get(key, "")))


static func line(lv: Node, rec: Dictionary, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return say(lv, rec, String(kind_doc(rec).get(key, "")))


static func greeting(lv: Node, rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var g: Array = kind_doc(rec).get("greets", [])
	zzt = LoadTrace.zz(zzt, "town_kin.gd greeting:157")
	return say(lv, rec, String(g[posmod(TownLife._seed(lv.get(&"session")) + int(String(rec["pid"])), g.size())])) if not g.is_empty() else ""


## The goal line of a word given and not yet kept ("" otherwise). It never stands before the guided road's own.
static func goal(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd goal:163")
	if not here(lv, rec) or String(rec["state"]) != "taken":
		return ""
	zzt = LoadTrace.zz(zzt, "town_kin.gd goal:165")
	if kind_doc(rec).has("pay"):
		return word(lv, rec, "goal_pay")
	zzt = LoadTrace.zz(zzt, "town_kin.gd goal:167")
	return word(lv, rec, "goal_report") if int(rec["step"]) > 0 else say(lv, rec, String((kind_doc(rec)["step"] as Dictionary)["goal"]))


# ------------------------------------------------------------------ the day

func tick(tl: Object, lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if lv == null or lv.get(&"session") == null:
		return
	zzt = LoadTrace.zz(zzt, "town_kin.gd tick:175")
	_lv = lv
	zzt = LoadTrace.zz(zzt, "town_kin.gd tick:176")
	_tl = tl
	zzt = LoadTrace.zz(zzt, "town_kin.gd tick:177")
	_t -= dt
	zzt = LoadTrace.zz(zzt, "town_kin.gd tick:178")
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd tick:179")
	if _t <= 0.0:
		_t = 0.25
		if rec.is_empty():
			_begin(lv)
			rec = record(lv)
		if rec.is_empty():
			return
		_settle(lv, rec, TownLife.today(lv))
		_want = wanted(lv, rec)
		if _on_foot(lv, rec) and _step_near(lv, rec, "pass", float(doc().get("pass_reach_m", 6.0))):
			_step_done(lv, rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd tick:190")
	if rec.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "town_kin.gd tick:192")
	if String(rec["key"]) == "":
		var b := KinCaller.of(lv)
		b.party = {"id": posmod(int(String(rec["pid"])), 4096), "role": String((doc().get("looks", {}) as Dictionary).get(String(rec["role"]), "commoner")), "name": String(rec["caller"])}
		if _want == "come" and b.called_s > float(doc().get("call_s", 75.0)) and String(rec["state"]) == "due":
			rec["state"] = "asked"                 # not heard: the rest of the day by the well
			rec["day"] = TownLife.today(lv)
			_want = "spot"
			_toast(word(lv, rec, "waits"))
		if _on_foot(lv, rec) or not here(lv, rec):
			b.step(dt, _want, _spot(lv, doc().get("spot", [])))
	zzt = LoadTrace.zz(zzt, "town_kin.gd tick:202")
	if String(rec["state"]) == "due" and not _called and _want != "" and _distance(lv, rec) <= CALL_NEAR_M:
		_called = true
		_toast(word(lv, rec, "arrive"))


## What the caller does now: "come" to the player, wait at the "spot", or "" (at home). It keeps clear of a card, of the
## question a journey begins with, of a messenger and of a fight: those first.
static func wanted(lv: Node, rec: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if not here(lv, rec) or String(rec["state"]) == "over":
		return ""
	zzt = LoadTrace.zz(zzt, "town_kin.gd wanted:212")
	var h := TownLife.hour_of(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd wanted:213")
	var today := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd wanted:214")
	var b := lv.get_node_or_null(KinCaller.NODE_NAME) as KinCaller
	zzt = LoadTrace.zz(zzt, "town_kin.gd wanted:215")
	var out := b.state if b != null else ""
	zzt = LoadTrace.zz(zzt, "town_kin.gd wanted:216")
	if h >= float(doc().get("until_hour", 22)):
		return ""
	zzt = LoadTrace.zz(zzt, "town_kin.gd wanted:218")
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
	zzt = LoadTrace.zz(zzt, "town_kin.gd wanted:228")
	return "spot" if h >= float(doc().get("after_from_hour", 17)) and today > int(rec["day"]) else ("spot" if today == int(rec["day"]) and out != "" and out != "leaving" else "")


static func _in_town(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var p: Vector3 = (lv.get(&"player_actor") as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "town_kin.gd _in_town:233")
	return Vector2(p.x, p.z).length() <= float(doc().get("town_reach_m", 110.0))


static func _busy(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if ValleyArrival.is_arriving(lv) or (lv.has_method(&"_is_any_modal_open") and bool(lv.call(&"_is_any_modal_open"))):
		return true
	zzt = LoadTrace.zz(zzt, "town_kin.gd _busy:239")
	var c := lv.get_node_or_null(ValleyWarCampaign.NODE_NAME) as ValleyWarCampaign
	zzt = LoadTrace.zz(zzt, "town_kin.gd _busy:240")
	return c != null and (not c.pending().is_empty() or (c.messenger != null and c.messenger.state != ""))


static func _on_foot(lv: Node, rec: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return here(lv, rec) and not bool(lv.get(&"_in_dungeon")) and not bool(lv.get(&"on_the_road")) and lv.get(&"player_actor") is Node3D


## The days go by: a call never answered, a word not kept, and the end of it.
func _settle(lv: Node, rec: Dictionary, today: int) -> void:
	var zzt := Time.get_ticks_usec()
	var since := today - int(rec["day"])
	zzt = LoadTrace.zz(zzt, "town_kin.gd _settle:250")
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
	var zzt := Time.get_ticks_usec()
	return TownDuty._spot(lv, {"at": at}) if at.size() == 3 else Vector3.INF


## Where the caller stands, INF while they are not out.
static func where(lv: Node, rec: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if String(rec["key"]) != "":
		var r := TownDuty._residents(lv)
		var a := r.agent(String(rec["key"])) if r != null else null
		return a.pos if a != null and wanted(lv, rec) != "" and (a.phase == ValleyResidents.PH_AT or a.phase == ValleyResidents.PH_WALK) else Vector3.INF
	zzt = LoadTrace.zz(zzt, "town_kin.gd where:277")
	var b := lv.get_node_or_null(KinCaller.NODE_NAME) as KinCaller
	zzt = LoadTrace.zz(zzt, "town_kin.gd where:278")
	return b.pos if b != null and b.state != "" and b.state != "leaving" else Vector3.INF


static func _flat(lv: Node, p: Vector3) -> float:
	var zzt := Time.get_ticks_usec()
	var me: Vector3 = (lv.get(&"player_actor") as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "town_kin.gd _flat:283")
	return Vector2(p.x - me.x, p.z - me.z).length() if p.is_finite() else INF


static func _distance(lv: Node, rec: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	return _flat(lv, where(lv, rec)) if _on_foot(lv, rec) else INF


static func open_step(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return kind_doc(rec).get("step", {}) as Dictionary if String(rec.get("state", "")) == "taken" and int(rec.get("step", 0)) == 0 else {}


static func _step_near(lv: Node, rec: Dictionary, how: String, reach: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var st := open_step(rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _step_near:296")
	return not st.is_empty() and String(st["how"]) == how and _flat(lv, _spot(lv, st["at"])) <= reach


func _step_done(lv: Node, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var said := say(lv, rec, String(open_step(rec)["said"]))
	zzt = LoadTrace.zz(zzt, "town_kin.gd _step_done:301")
	rec["step"] = 1
	zzt = LoadTrace.zz(zzt, "town_kin.gd _step_done:302")
	_toast(said + " " + word(lv, rec, "tell"))


# ------------------------------------------------------------------ the interact key (TownLife asks its parts)

## One thing at a time: the place of the errand where the player stands at it, else the caller.
## What he may walk up to, in TownLife's form for a part (part_candidates, part_prompt, part_open).
func part_candidates(_tl: Object, lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_candidates:311")
	if not _on_foot(lv, rec):
		return []
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_candidates:313")
	var reach := float(doc().get("key_reach_m", 3.0))
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_candidates:314")
	if _step_near(lv, rec, "key", reach):
		return [{"id": "step", "pos": _spot(lv, open_step(rec)["at"]), "reach": reach, "bias_deg": 30.0}]
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_candidates:316")
	var p := where(lv, rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_candidates:317")
	return [{"id": "caller", "pos": Vector3(p.x, pos.y, p.z), "reach": HEAR_M}] if p.is_finite() else []


func part_prompt(_tl: Object, lv: Node, _id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_prompt:322")
	if _step_near(lv, rec, "key", float(doc().get("key_reach_m", 3.0))):
		return "[@interact] " + say(lv, rec, String(open_step(rec)["prompt"]))
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_prompt:324")
	return "[@interact] " + word(lv, rec, "prompt" if String(rec["state"]) == "due" else "prompt_after")


func part_open(tl: Object, lv: Node, _id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_open:329")
	if not _on_foot(lv, rec):
		return false
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_open:331")
	_lv = lv
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_open:332")
	_tl = tl
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_open:333")
	if _step_near(lv, rec, "key", float(doc().get("key_reach_m", 3.0))):
		_step_done(lv, rec)
		return true
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_open:336")
	_hear(lv, rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd part_open:337")
	return true


# ------------------------------------------------------------------ the card

func _hear(lv: Node, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_met(lv, rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _hear:344")
	if String(rec["state"]) == "due":
		rec["state"] = "asked"
		_want = "spot" if _want == "" else _want
		_present(lv, rec, greeting(lv, rec) + "\n\n" + line(lv, rec, "ask"), _choices(lv, rec))
		return
	zzt = LoadTrace.zz(zzt, "town_kin.gd _hear:349")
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
	var zzt := Time.get_ticks_usec()
	var k := kind_doc(rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _choices:362")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_kin.gd _choices:363")
	var st := String(rec["state"])
	zzt = LoadTrace.zz(zzt, "town_kin.gd _choices:364")
	if st in ["asked", "taken", "refused", "late"]:
		if k.has("pay"):
			var can := _purse(lv) >= int(k["pay"])
			out.append({"id": "pay", "text": line(lv, rec, "pay_word"), "hint": "" if can else word(lv, rec, "short"), "enabled": can})
			if st == "asked":
				out.append({"id": "later", "text": line(lv, rec, "later_word"), "hint": "", "enabled": true})
		elif st == "taken" and int(rec["step"]) > 0:
			out.append({"id": "report", "text": line(lv, rec, "report"), "hint": "", "enabled": true})
		elif st != "taken":
			out.append({"id": "accept", "text": line(lv, rec, "accept") if st == "asked" else word(lv, rec, "amends"), "hint": "", "enabled": true})
		if st in ["asked", "taken"]:
			out.append({"id": "refuse", "text": line(lv, rec, "refuse"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "town_kin.gd _choices:376")
	out.append({"id": "leave", "text": word(lv, rec, "leave" if st == "asked" else "go"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "town_kin.gd _choices:377")
	return out


func _present(lv: Node, rec: Dictionary, body: String, choices: Array) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = CARD_NAME
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_sync)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _present:387")
	_card.bind(lv.get(&"hud_orchestrator"), TownLife._slot(lv))
	zzt = LoadTrace.zz(zzt, "town_kin.gd _present:388")
	_card.present({"title": say(lv, rec, "{who}"), "subtitle": line(lv, rec, "tie"), "body": body,
		"facts": [], "choices": choices, "show_hints": true})
	zzt = LoadTrace.zz(zzt, "town_kin.gd _present:390")
	_sync()


func _sync() -> void:
	var zzt := Time.get_ticks_usec()
	if _lv != null and is_instance_valid(_lv) and _lv.has_method(&"sync_modal_input_state"):
		_lv.call(&"sync_modal_input_state", true)


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := _lv
	zzt = LoadTrace.zz(zzt, "town_kin.gd _on_choice:400")
	var rec := record(lv) if lv != null and is_instance_valid(lv) else {}
	zzt = LoadTrace.zz(zzt, "town_kin.gd _on_choice:401")
	if rec.is_empty() or id == "leave":
		_card.dismiss()
		_sync()
		return
	zzt = LoadTrace.zz(zzt, "town_kin.gd _on_choice:405")
	var body := answer(lv, rec, id)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _on_choice:406")
	if body == "":
		_card.dismiss()
		_sync()
		return
	zzt = LoadTrace.zz(zzt, "town_kin.gd _on_choice:410")
	_present(lv, rec, body, [{"id": "leave", "text": word(lv, rec, "go"), "hint": "", "enabled": true}])


## What the caller says to a choice, and what comes of it. "" where there is nothing to say.
func answer(lv: Node, rec: Dictionary, id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var k := kind_doc(rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd answer:416")
	var st := String(rec["state"])
	zzt = LoadTrace.zz(zzt, "town_kin.gd answer:417")
	var made_good := st == "refused" or st == "late"
	zzt = LoadTrace.zz(zzt, "town_kin.gd answer:418")
	match id:
		"later", "accept":
			if id == "later" and not k.has("pay") or id == "accept" and not k.has("step") or not st in ["asked", "refused", "late"]:
				return ""
			rec["state"] = "taken"
			rec["step"] = 0
			rec["day"] = TownLife.today(lv)
			return line(lv, rec, "later_said" if id == "later" else "remind")
		"refuse":
			if not st in ["asked", "taken"]:
				return ""
			_close(lv, rec, "refused", int(doc().get("op_refused", -30)), int(k.get("fame_refused", 0)))
			return line(lv, rec, "refused")
		"pay":
			if not k.has("pay") or not st in ["asked", "taken", "refused", "late"] or _purse(lv) < int(k["pay"]):
				return ""
			_tl.call(&"pay", lv, -int(k["pay"]))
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
	zzt = LoadTrace.zz(zzt, "town_kin.gd answer:446")
	_close(lv, rec, "done", int(doc().get("op_done", 30)), int(k.get("fame_done", 0)))
	zzt = LoadTrace.zz(zzt, "town_kin.gd answer:447")
	if not made_good:
		_kindness(lv, rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd answer:449")
	return line(lv, rec, "thanks")


func _purse(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return TownLife.money_of(lv.get(&"session"), TownLife._slot(lv))


## The matter is settled one way: what the caller thinks of the player, and what the town hears.
func _close(lv: Node, rec: Dictionary, state: String, op: int, fame: int) -> void:
	var zzt := Time.get_ticks_usec()
	rec["state"] = state
	zzt = LoadTrace.zz(zzt, "town_kin.gd _close:459")
	rec["day"] = TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _close:460")
	rec["op"] = clampi(int(rec["op"]) + op, -100, 100)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _close:461")
	_met(lv, rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _close:462")
	if fame != 0:
		TownLifeLog.of(lv.get(&"session")).add_fame(TownLife._slot(lv), TownLife.VALLEY_SID, fame)


## The caller among the town's own people (the store its talk and its rumours run on, saved with the journey), thinking of
## the player what the record says. Returns the person there, 0 when that store is not built.
func _met(lv: Node, rec: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var dl: Object = lv.get(&"session").get(&"deeds")
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:470")
	if dl == null:
		return 0
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:472")
	var st: Object = dl.call(&"ensure")
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:473")
	var key := String(rec["key"]) if String(rec["key"]) != "" else "kin_" + String(rec["pid"])
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:474")
	var id := int(dl.call(&"person_by_key", key))
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:475")
	if id == 0:
		id = int(st.call(&"add_person", {"key": key, "name": String(rec["caller"]), "first": String(rec["caller"]).get_slice(" ", 0), "role": "role.laborer",
			"age_band": "adult", "sex": "x", "wealth": 20, "job": String(rec["role"]).replace("_", " "), "home": st.get(&"venue"), "location": st.get(&"venue")}))
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:478")
	var me := int(dl.call(&"join_slot", TownLife._slot(lv)))
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:479")
	var was: Dictionary = st.call(&"rel", id, me)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:480")
	st.call(&"set_rel", id, me, int(rec["op"]) * 10, maxi(150, int(was.get("familiarity", 0))), int(was.get("bonds", 0)))
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:481")
	st.call(&"advance_ticks", 0)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _met:482")
	return id


## A thing done for one of the town is a deed of kindness there, like any other: it is told on.
func _kindness(lv: Node, rec: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var id := _met(lv, rec)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _kindness:488")
	if id != 0:
		lv.get(&"session").get(&"deeds").call(&"record", TownLife._slot(lv), &"Gift", {"victim": id, "magnitude": 0.5, "subkind": "town_kin", "pos": (lv.get(&"player_actor") as Node3D).global_position, "observers": []})


func _give_item(lv: Node, row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_kin.gd _give_item:494")
	var led: ItemLedger = s.get(&"m9_world").get(&"item_ledger") as ItemLedger if s.get(&"m9_world") != null else null
	zzt = LoadTrace.zz(zzt, "town_kin.gd _give_item:495")
	var slot := TownLife._slot(lv)
	zzt = LoadTrace.zz(zzt, "town_kin.gd _give_item:496")
	if led == null or not led.is_slot_active(slot):
		return
	zzt = LoadTrace.zz(zzt, "town_kin.gd _give_item:498")
	var ch: Object = s.get(&"chronicle")
	zzt = LoadTrace.zz(zzt, "town_kin.gd _give_item:499")
	led.add_item(slot, CreatorRules.make_kit_item(String(row["id"]), row, 0, slot, int((s.get(&"journey") as Dictionary).get("person_id", 0)), TownLife._seed(s),
		int(ch.call(&"get_year")), int(ch.call(&"get_tick")), String(s.call(&"settlement_name", int(s.get(&"active_settlement_id"))))))


func _toast(text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if _lv != null and is_instance_valid(_lv):
		TownDuty._toast(_lv, text)
