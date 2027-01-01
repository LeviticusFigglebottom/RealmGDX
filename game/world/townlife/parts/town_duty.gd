class_name TownDuty
extends RefCounted
## Cloud PR part `duty`: "Serve a Household" keeps its promise of a lord above you. One who serves (a guard, a clerk, a
## hand of the town) has somebody in the walked town who gives him the day's work in the lord's name, in their own talk:
## one task each working day by his line of work, a wage when he has told them it is done, and a word when he stays away
## (from the second day running the town thinks less of him, at most `missed_felt_max` times; he never loses his place).
## Days of rest (TownRhythm) ask for nothing. Tasks and words: the theme's `towns/duty.json`.
##
## Per player slot: TownLifeLog.part(slot, "duty"): {v, role, boss, sid (String: ids are 64 bits), start, last (last day
## settled), done (day last worked), missed (in a row), served, met, task {id, day, step}}. The record is made once, on a
## fresh journey whose person serves (`journey.service`, ValleySession.boot_new_game); an older save has neither and
## plays on without it. Days are TownLife.today. No draws: the task is the day's turn. MULTIPLAYER_READY.

const QuestGoal := preload("res://quests/quest_goal.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _ThemeData = preload("res://themes/theme_data.gd")
const SUB := "towns/duty.json"
const PART := "duty"
const VERSION := 1
const PREFIX := "duty:"
const DAWN_H := 5.0
const SETTLE_MAX_DAYS := 40
const GOAL_LETTERS := 96

static var _doc: Dictionary = {}

var _t := 0.0


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(SUB)
		_doc = v if v is Dictionary else {}
	return HomeCast.told_doc(SUB, _doc)


static func line_of(role: String) -> Dictionary:
	return (doc().get("lines", {}) as Dictionary).get(String((doc().get("roles", {}) as Dictionary).get(role, "")), {}) as Dictionary


static func serves(role: String) -> bool:
	return not line_of(role).is_empty()


# ------------------------------------------------------------------ the record

## The slot's service, {} when they serve nobody. Never creates one.
static func record(lv: Node) -> Dictionary:
	var s: Object = lv.get(&"session") if lv != null else null
	if s == null:
		return {}
	var parts: Dictionary = TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"]
	var r: Dictionary = parts.get(PART, {}) as Dictionary
	if r.is_empty() or r.has("ready"):
		return r
	for k: String in ["v", "start", "last", "done", "missed", "served", "met"]:      # JSON numbers come back as floats
		r[k] = int(r.get(k, 0))
	var t: Dictionary = r.get("task", {}) as Dictionary
	if not t.is_empty():
		r["task"] = {"id": String(t.get("id", "")), "day": int(t.get("day", 0)), "step": int(t.get("step", 0))}
	return r


func _begin(lv: Node) -> void:
	var s: Object = lv.get(&"session")
	var j: Variant = s.get(&"journey")
	if not (j is Dictionary) or String((j as Dictionary).get("service", "")) == "":
		return
	var role := String((j as Dictionary)["service"])
	var boss := _pick_boss(lv, role)
	if boss == "":
		return                                   # the people are not out yet: next tick
	(j as Dictionary)["service"] = ""
	var today := TownLife.today(lv)
	TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"][PART] = {"v": VERSION, "role": role, "boss": boss, "sid": str(int(s.get(&"active_settlement_id"))),
		"start": today, "last": today, "done": -1, "missed": 0, "served": 0, "met": 0, "task": {}}


static func _residents(lv: Node) -> ValleyResidents:
	var ai: Variant = lv.get(&"ai_director") if lv != null else null
	return (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null


static func _pick_boss(lv: Node, role: String) -> String:
	var r := _residents(lv)
	if r != null:
		for k: Variant in line_of(role).get("bosses", []):
			if r.agent(String(k)) != null:
				return String(k)
	return ""


## Whether the town he stands in is the one he serves in.
static func here(lv: Node, rec: Dictionary) -> bool:
	return not rec.is_empty() and str(int(lv.get(&"session").get(&"active_settlement_id"))) == String(rec.get("sid", ""))


static func task_of(rec: Dictionary) -> Dictionary:
	var id := String((rec.get("task", {}) as Dictionary).get("id", ""))
	for t: Dictionary in line_of(String(rec.get("role", ""))).get("tasks", []):
		if String(t["id"]) == id:
			return t
	return {}


## The step still to do, {} when no task is open or all of it is done.
static func step_of(rec: Dictionary) -> Dictionary:
	var steps: Array = task_of(rec).get("steps", []) as Array
	var i := int((rec.get("task", {}) as Dictionary).get("step", 0))
	return steps[i] as Dictionary if i < steps.size() else {}


static func wage_of(rec: Dictionary) -> int:
	var up := int(rec.get("served", 0)) / maxi(1, int(doc().get("raise_every", 5))) * int(doc().get("raise_by", 0))
	return int(line_of(String(rec["role"])).get("wage", 0)) + mini(up, int(doc().get("raise_max", 0)))


static func is_rest(tl: Object, lv: Node, day: int) -> bool:
	var town: Dictionary = tl.call(&"valley_town", lv) as Dictionary
	return bool(TownRhythm.day_of(TownLife._seed(lv.get(&"session")), town, day, 12.0).get("rest_day", false))


# ------------------------------------------------------------------ the words

static func lord_of(lv: Node) -> String:
	var j: Dictionary = lv.get(&"session").get(&"journey") as Dictionary
	for t: Variant in (j.get("background", {}) as Dictionary).get("social_ties", []):
		if t is Dictionary and String((t as Dictionary).get("relation", "")) == String(doc().get("lord_tie", "")):
			return String((t as Dictionary).get("person_name", ""))
	return ""


static func say(lv: Node, rec: Dictionary, text: String, extra := {}) -> String:
	var r := _residents(lv)
	var a: Object = r.agent(String(rec["boss"])) if r != null else null
	var lord := lord_of(lv)
	var v := {"boss": String(a.get(&"speaker")) if a != null else "the one who gives you your work", "lord": lord if lord != "" else "the house",
		"wage": str(wage_of(rec)), "find": String(line_of(String(rec["role"])).get("find", "")), "price": _price(lv)}
	v.merge(extra, true)
	for k: String in v:
		text = text.replace("{%s}" % k, String(v[k]))
	return text


static func word(lv: Node, rec: Dictionary, key: String, extra := {}) -> String:
	return say(lv, rec, String((doc().get("words", {}) as Dictionary).get(key, "")), extra)


static func _price(lv: Node) -> String:
	for g: Dictionary in (lv.get(&"session").call(&"price_board") as Dictionary).get("goods", []):
		if String(g["theme_id"]) == "grain":
			return VoiceWords.money(int(g["shop_buy_cp"]))
	return VoiceWords.money(0)


## The goal line of one who serves: the open step at once (he asked for it), else "" while `idle` is not asked for.
static func goal(tl: Object, lv: Node, idle := false) -> String:
	var rec := record(lv)
	if not here(lv, rec):
		return ""
	if not (rec["task"] as Dictionary).is_empty():
		var st := step_of(rec)
		return say(lv, rec, String(st["goal"])) if not st.is_empty() else word(lv, rec, "goal_report")
	if not idle or int(rec["done"]) == TownLife.today(lv) or is_rest(tl, lv, TownLife.today(lv)):
		return ""
	var g := word(lv, rec, "goal_ask")
	return g if g.length() <= GOAL_LETTERS else word(lv, rec, "goal_ask_short")


## Where that line sends him: the open step's place, else the one who gives the work (INF while they are not about).
static func goal_pos(lv: Node) -> Vector3:
	var rec := record(lv)
	var st := step_of(rec)
	if not st.is_empty():
		return _spot(lv, st)
	var r := _residents(lv)
	var a := r.agent(String(rec.get("boss", ""))) if r != null else null
	return a.pos if a != null and a.phase != ValleyResidents.PH_AWAY else Vector3.INF


## What his place means on the card he begins with ("" for everybody else).
static func place_words(lv: Node) -> String:
	var j: Variant = lv.get(&"session").get(&"journey") if lv != null and lv.get(&"session") != null else null
	var rec := record(lv)
	if rec.is_empty() and j is Dictionary and String((j as Dictionary).get("service", "")) != "":
		var role := String((j as Dictionary)["service"])
		rec = {"role": role, "boss": _pick_boss(lv, role), "served": 0}
	return word(lv, rec, "place") if not rec.is_empty() and String(rec["boss"]) != "" else ""


# ------------------------------------------------------------------ the day

func tick(tl: Object, lv: Node, dt: float) -> void:
	if lv == null or lv.get(&"session") == null:
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.25
	var rec := record(lv)
	if rec.is_empty():
		_begin(lv)
		return
	if TownLife.hour_of(lv) >= DAWN_H:
		settle(tl, lv, rec, TownLife.today(lv))
	var st := step_of(rec)
	if st.is_empty() or String(st["how"]) != "pass" or not _afoot(lv, rec):
		return
	if _near(lv, st, float(doc().get("pass_reach_m", 6.0))):
		_step_done(lv, rec, st)


## Counts the working days up to yesterday on which no work was done. Yesterday's open task may still be told today.
func settle(tl: Object, lv: Node, rec: Dictionary, today: int) -> void:
	var t: Dictionary = rec["task"]
	if not t.is_empty() and int(t["day"]) < today - 1:
		rec["task"] = {}
		t = {}
	var upto := today - 1
	if not t.is_empty() and int(t["day"]) == upto:
		upto -= 1
	if upto <= int(rec["last"]):
		return
	var was := int(rec["missed"])
	for d in range(maxi(int(rec["last"]) + 1, upto - SETTLE_MAX_DAYS), upto + 1):
		if not is_rest(tl, lv, d):
			rec["missed"] = int(rec["missed"]) + 1
			if int(rec["missed"]) >= 2 and int(rec["missed"]) <= 1 + int(doc().get("missed_felt_max", 3)):
				TownLifeLog.of(lv.get(&"session")).add_fame(TownLife._slot(lv), TownLife.VALLEY_SID, int(doc().get("fame_missed", 0)))
	rec["last"] = upto
	if int(rec["missed"]) > was:
		ValleyFirstHour.tell(lv, word(lv, rec, "notice_one" if int(rec["missed"]) == 1 else "notice_more", {"days": VoiceWords.count(int(rec["missed"]), "day")}), "news")


func _afoot(lv: Node, rec: Dictionary) -> bool:
	return here(lv, rec) and not bool(lv.get(&"_in_dungeon")) and lv.get(&"player_actor") != null


static func _spot(lv: Node, st: Dictionary) -> Vector3:
	var r := _residents(lv)
	var at: Array = st["at"]
	if r == null or r.places == null or not r.places.has_anchor(String(at[0]), String(at[1])):
		return Vector3.INF
	return r.places.ground(r.places.anchor(String(at[0]), String(at[1]), int(at[2])))


func _near(lv: Node, st: Dictionary, reach: float) -> bool:
	var p := _spot(lv, st)
	var me: Vector3 = (lv.get(&"player_actor") as Node3D).global_position
	return p.is_finite() and Vector2(p.x - me.x, p.z - me.z).length() <= reach


func _step_done(lv: Node, rec: Dictionary, st: Dictionary) -> void:
	(rec["task"] as Dictionary)["step"] = int((rec["task"] as Dictionary)["step"]) + 1
	TownDuty._toast(lv, say(lv, rec, String(st["said"])) + ("" if not step_of(rec).is_empty() else " " + say(lv, rec, ScreenWords.w("town.duty.now_tell", {"boss": "{boss}"}))))


static func _toast(lv: Node, text: String) -> void:
	var hud: Variant = lv.get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ the interact key (TownLife asks its parts)

func part_candidates(_tl: Object, lv: Node, _pos: Vector3) -> Array:
	var rec := record(lv)
	var st := step_of(rec) if not rec.is_empty() else {}
	if st.is_empty() or String(st["how"]) != "key" or not _afoot(lv, rec):
		return []
	var p := _spot(lv, st)
	return [{"id": "step", "pos": p, "reach": float(doc().get("key_reach_m", 3.0)), "bias_deg": 30.0}] if p.is_finite() else []


func part_prompt(_tl: Object, lv: Node, _id: String) -> String:
	return "[@interact] " + String(step_of(record(lv)).get("prompt", ""))


func part_open(_tl: Object, lv: Node, _id: String) -> void:
	var rec := record(lv)
	var st := step_of(rec)
	if not st.is_empty():
		_step_done(lv, rec, st)


# ------------------------------------------------------------------ the talk of the one who gives the work

func decorate_talk(tl: Object, lv: Node, out: Dictionary, key: String) -> Dictionary:
	var rec := record(lv)
	if not here(lv, rec) or key != String(rec["boss"]) or String(out.get("outcome", "")).begins_with("duty"):
		return out
	var rows: Array = []
	if (rec["task"] as Dictionary).is_empty():
		rows.append({"id": PREFIX + "ask", "label": word(lv, rec, "ask")})
	elif step_of(rec).is_empty():
		rows.append({"id": PREFIX + "report", "label": say(lv, rec, String(task_of(rec)["report"]))})
	else:
		rows.append({"id": PREFIX + "ask", "label": word(lv, rec, "remind")})
	out["menu"] = rows + (out.get("menu", []) as Array)
	return out


## What the giver answers to a "duty:" row: [lines, outcome].
func answer(tl: Object, lv: Node, choice: String) -> Array:
	var rec := record(lv)
	if rec.is_empty():
		return [[], ""]
	var today := TownLife.today(lv)
	settle(tl, lv, rec, today)
	var t: Dictionary = rec["task"]
	if choice == PREFIX + "report":
		if t.is_empty() or not step_of(rec).is_empty():
			return [[word(lv, rec, "late")], "duty_late"]
		var wage := wage_of(rec)
		var lines := [say(lv, rec, String(task_of(rec)["thanks"]))]
		tl.call(&"pay", lv, wage)
		rec["done"] = int(t["day"])
		rec["last"] = maxi(int(rec["last"]), int(t["day"]))
		rec["missed"] = 0
		rec["served"] = int(rec["served"]) + 1
		rec["task"] = {}
		_toast(lv, word(lv, rec, "paid", {"wage": str(wage)}))
		var s: Object = lv.get(&"session")
		TownLifeLog.of(s).add_fame(TownLife._slot(lv), TownLife.VALLEY_SID, int(doc().get("fame_done", 1)))
		if int(rec["served"]) % maxi(1, int(doc().get("raise_every", 5))) == 0:
			tl.call(&"_deed", lv, TownLife._slot(lv), {}, "standing", String(doc().get("standing_kind", "")))
			if wage_of(rec) > wage:
				lines.append(word(lv, rec, "raised", {"more": str(wage_of(rec) - wage)}))
		return [lines, "duty_paid"]
	if not t.is_empty():
		return [[say(lv, rec, String(task_of(rec)["order"]))], "duty_order"]
	var out: Array = []
	if int(rec["met"]) == 0:
		rec["met"] = 1
		out.append(word(lv, rec, "first"))
	if int(rec["done"]) == today:
		return [out + [word(lv, rec, "none_today")], "duty_none"]
	if int(rec["missed"]) > 0:
		out.append(word(lv, rec, "missed_one" if int(rec["missed"]) == 1 else "missed_more", {"days": VoiceWords.count(int(rec["missed"]), "day")}))
	if is_rest(tl, lv, today):
		return [out + [word(lv, rec, "rest")], "duty_none"]
	var tasks: Array = line_of(String(rec["role"])).get("tasks", [])
	var task: Dictionary = tasks[posmod(today + TownLife._seed(lv.get(&"session")), tasks.size())]
	rec["task"] = {"id": String(task["id"]), "day": today, "step": 0}
	QuestGoal.word_given(lv, TownLife._slot(lv))
	return [out + [say(lv, rec, String(task["order"]))], "duty_order"]
