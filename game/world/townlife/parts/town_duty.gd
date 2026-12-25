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
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(SUB)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_duty.gd doc:33")
	return _doc


static func line_of(role: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (doc().get("lines", {}) as Dictionary).get(String((doc().get("roles", {}) as Dictionary).get(role, "")), {}) as Dictionary


static func serves(role: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return not line_of(role).is_empty()


# ------------------------------------------------------------------ the record

## The slot's service, {} when they serve nobody. Never creates one.
static func record(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_duty.gd record:49")
	if s == null:
		return {}
	zzt = LoadTrace.zz(zzt, "town_duty.gd record:51")
	var parts: Dictionary = TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"]
	zzt = LoadTrace.zz(zzt, "town_duty.gd record:52")
	var r: Dictionary = parts.get(PART, {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_duty.gd record:53")
	if r.is_empty() or r.has("ready"):
		return r
	zzt = LoadTrace.zz(zzt, "town_duty.gd record:55")
	for k: String in ["v", "start", "last", "done", "missed", "served", "met"]:      # JSON numbers come back as floats
		r[k] = int(r.get(k, 0))
	zzt = LoadTrace.zz(zzt, "town_duty.gd record:57")
	var t: Dictionary = r.get("task", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_duty.gd record:58")
	if not t.is_empty():
		r["task"] = {"id": String(t.get("id", "")), "day": int(t.get("day", 0)), "step": int(t.get("step", 0))}
	zzt = LoadTrace.zz(zzt, "town_duty.gd record:60")
	return r


func _begin(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "town_duty.gd _begin:65")
	var j: Variant = s.get(&"journey")
	zzt = LoadTrace.zz(zzt, "town_duty.gd _begin:66")
	if not (j is Dictionary) or String((j as Dictionary).get("service", "")) == "":
		return
	zzt = LoadTrace.zz(zzt, "town_duty.gd _begin:68")
	var role := String((j as Dictionary)["service"])
	zzt = LoadTrace.zz(zzt, "town_duty.gd _begin:69")
	var boss := _pick_boss(lv, role)
	zzt = LoadTrace.zz(zzt, "town_duty.gd _begin:70")
	if boss == "":
		return                                   # the people are not out yet: next tick
	zzt = LoadTrace.zz(zzt, "town_duty.gd _begin:72")
	(j as Dictionary)["service"] = ""
	zzt = LoadTrace.zz(zzt, "town_duty.gd _begin:73")
	var today := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd _begin:74")
	TownLifeLog.of(s).slot(TownLife._slot(lv))["parts"][PART] = {"v": VERSION, "role": role, "boss": boss, "sid": str(int(s.get(&"active_settlement_id"))),
		"start": today, "last": today, "done": -1, "missed": 0, "served": 0, "met": 0, "task": {}}


static func _residents(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director") if lv != null else null
	zzt = LoadTrace.zz(zzt, "town_duty.gd _residents:80")
	return (ai as Object).get(&"residents") as ValleyResidents if ai != null and is_instance_valid(ai) else null


static func _pick_boss(lv: Node, role: String) -> String:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd _pick_boss:85")
	if r != null:
		for k: Variant in line_of(role).get("bosses", []):
			if r.agent(String(k)) != null:
				return String(k)
	zzt = LoadTrace.zz(zzt, "town_duty.gd _pick_boss:89")
	return ""


## Whether the town he stands in is the one he serves in.
static func here(lv: Node, rec: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return not rec.is_empty() and str(int(lv.get(&"session").get(&"active_settlement_id"))) == String(rec.get("sid", ""))


static func task_of(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := String((rec.get("task", {}) as Dictionary).get("id", ""))
	zzt = LoadTrace.zz(zzt, "town_duty.gd task_of:99")
	for t: Dictionary in line_of(String(rec.get("role", ""))).get("tasks", []):
		if String(t["id"]) == id:
			return t
	zzt = LoadTrace.zz(zzt, "town_duty.gd task_of:102")
	return {}


## The step still to do, {} when no task is open or all of it is done.
static func step_of(rec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var steps: Array = task_of(rec).get("steps", []) as Array
	zzt = LoadTrace.zz(zzt, "town_duty.gd step_of:108")
	var i := int((rec.get("task", {}) as Dictionary).get("step", 0))
	zzt = LoadTrace.zz(zzt, "town_duty.gd step_of:109")
	return steps[i] as Dictionary if i < steps.size() else {}


static func wage_of(rec: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var up := int(rec.get("served", 0)) / maxi(1, int(doc().get("raise_every", 5))) * int(doc().get("raise_by", 0))
	zzt = LoadTrace.zz(zzt, "town_duty.gd wage_of:114")
	return int(line_of(String(rec["role"])).get("wage", 0)) + mini(up, int(doc().get("raise_max", 0)))


static func is_rest(tl: Object, lv: Node, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var town: Dictionary = tl.call(&"valley_town", lv) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_duty.gd is_rest:119")
	return bool(TownRhythm.day_of(TownLife._seed(lv.get(&"session")), town, day, 12.0).get("rest_day", false))


# ------------------------------------------------------------------ the words

static func lord_of(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var j: Dictionary = lv.get(&"session").get(&"journey") as Dictionary
	zzt = LoadTrace.zz(zzt, "town_duty.gd lord_of:126")
	for t: Variant in (j.get("background", {}) as Dictionary).get("social_ties", []):
		if t is Dictionary and String((t as Dictionary).get("relation", "")) == String(doc().get("lord_tie", "")):
			return String((t as Dictionary).get("person_name", ""))
	zzt = LoadTrace.zz(zzt, "town_duty.gd lord_of:129")
	return ""


static func say(lv: Node, rec: Dictionary, text: String, extra := {}) -> String:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd say:134")
	var a: Object = r.agent(String(rec["boss"])) if r != null else null
	zzt = LoadTrace.zz(zzt, "town_duty.gd say:135")
	var lord := lord_of(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd say:136")
	var v := {"boss": String(a.get(&"speaker")) if a != null else "the one who gives you your work", "lord": lord if lord != "" else "the house",
		"wage": str(wage_of(rec)), "find": String(line_of(String(rec["role"])).get("find", "")), "price": _price(lv)}
	zzt = LoadTrace.zz(zzt, "town_duty.gd say:138")
	v.merge(extra, true)
	zzt = LoadTrace.zz(zzt, "town_duty.gd say:139")
	for k: String in v:
		text = text.replace("{%s}" % k, String(v[k]))
	zzt = LoadTrace.zz(zzt, "town_duty.gd say:141")
	return text


static func word(lv: Node, rec: Dictionary, key: String, extra := {}) -> String:
	var zzt := Time.get_ticks_usec()
	return say(lv, rec, String((doc().get("words", {}) as Dictionary).get(key, "")), extra)


static func _price(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	for g: Dictionary in (lv.get(&"session").call(&"price_board") as Dictionary).get("goods", []):
		if String(g["theme_id"]) == "grain":
			return VoiceWords.money(int(g["shop_buy_cp"]))
	zzt = LoadTrace.zz(zzt, "town_duty.gd _price:152")
	return VoiceWords.money(0)


## The goal line of one who serves: the open step at once (he asked for it), else "" while `idle` is not asked for.
static func goal(tl: Object, lv: Node, idle := false) -> String:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd goal:158")
	if not here(lv, rec):
		return ""
	zzt = LoadTrace.zz(zzt, "town_duty.gd goal:160")
	if not (rec["task"] as Dictionary).is_empty():
		var st := step_of(rec)
		return say(lv, rec, String(st["goal"])) if not st.is_empty() else word(lv, rec, "goal_report")
	zzt = LoadTrace.zz(zzt, "town_duty.gd goal:163")
	if not idle or int(rec["done"]) == TownLife.today(lv) or is_rest(tl, lv, TownLife.today(lv)):
		return ""
	zzt = LoadTrace.zz(zzt, "town_duty.gd goal:165")
	var g := word(lv, rec, "goal_ask")
	zzt = LoadTrace.zz(zzt, "town_duty.gd goal:166")
	return g if g.length() <= GOAL_LETTERS else word(lv, rec, "goal_ask_short")


## What his place means on the card he begins with ("" for everybody else).
static func place_words(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var j: Variant = lv.get(&"session").get(&"journey") if lv != null and lv.get(&"session") != null else null
	zzt = LoadTrace.zz(zzt, "town_duty.gd place_words:172")
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd place_words:173")
	if rec.is_empty() and j is Dictionary and String((j as Dictionary).get("service", "")) != "":
		var role := String((j as Dictionary)["service"])
		rec = {"role": role, "boss": _pick_boss(lv, role), "served": 0}
	zzt = LoadTrace.zz(zzt, "town_duty.gd place_words:176")
	return word(lv, rec, "place") if not rec.is_empty() and String(rec["boss"]) != "" else ""


# ------------------------------------------------------------------ the day

func tick(tl: Object, lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if lv == null or lv.get(&"session") == null:
		return
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:184")
	_t -= dt
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:185")
	if _t > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:187")
	_t = 0.25
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:188")
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:189")
	if rec.is_empty():
		_begin(lv)
		return
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:192")
	if TownLife.hour_of(lv) >= DAWN_H:
		settle(tl, lv, rec, TownLife.today(lv))
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:194")
	var st := step_of(rec)
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:195")
	if st.is_empty() or String(st["how"]) != "pass" or not _afoot(lv, rec):
		return
	zzt = LoadTrace.zz(zzt, "town_duty.gd tick:197")
	if _near(lv, st, float(doc().get("pass_reach_m", 6.0))):
		_step_done(lv, rec, st)


## Counts the working days up to yesterday on which no work was done. Yesterday's open task may still be told today.
func settle(tl: Object, lv: Node, rec: Dictionary, today: int) -> void:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = rec["task"]
	zzt = LoadTrace.zz(zzt, "town_duty.gd settle:204")
	if not t.is_empty() and int(t["day"]) < today - 1:
		rec["task"] = {}
		t = {}
	zzt = LoadTrace.zz(zzt, "town_duty.gd settle:207")
	var upto := today - 1
	zzt = LoadTrace.zz(zzt, "town_duty.gd settle:208")
	if not t.is_empty() and int(t["day"]) == upto:
		upto -= 1
	zzt = LoadTrace.zz(zzt, "town_duty.gd settle:210")
	if upto <= int(rec["last"]):
		return
	zzt = LoadTrace.zz(zzt, "town_duty.gd settle:212")
	var was := int(rec["missed"])
	zzt = LoadTrace.zz(zzt, "town_duty.gd settle:213")
	for d in range(maxi(int(rec["last"]) + 1, upto - SETTLE_MAX_DAYS), upto + 1):
		if not is_rest(tl, lv, d):
			rec["missed"] = int(rec["missed"]) + 1
			if int(rec["missed"]) >= 2 and int(rec["missed"]) <= 1 + int(doc().get("missed_felt_max", 3)):
				TownLifeLog.of(lv.get(&"session")).add_fame(TownLife._slot(lv), TownLife.VALLEY_SID, int(doc().get("fame_missed", 0)))
	zzt = LoadTrace.zz(zzt, "town_duty.gd settle:218")
	rec["last"] = upto
	zzt = LoadTrace.zz(zzt, "town_duty.gd settle:219")
	if int(rec["missed"]) > was:
		ValleyFirstHour.tell(lv, word(lv, rec, "notice_one" if int(rec["missed"]) == 1 else "notice_more", {"days": VoiceWords.count(int(rec["missed"]), "day")}), "news")


func _afoot(lv: Node, rec: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return here(lv, rec) and not bool(lv.get(&"_in_dungeon")) and lv.get(&"player_actor") != null


static func _spot(lv: Node, st: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd _spot:229")
	var at: Array = st["at"]
	zzt = LoadTrace.zz(zzt, "town_duty.gd _spot:230")
	if r == null or r.places == null or not r.places.has_anchor(String(at[0]), String(at[1])):
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "town_duty.gd _spot:232")
	return r.places.ground(r.places.anchor(String(at[0]), String(at[1]), int(at[2])))


func _near(lv: Node, st: Dictionary, reach: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var p := _spot(lv, st)
	zzt = LoadTrace.zz(zzt, "town_duty.gd _near:237")
	var me: Vector3 = (lv.get(&"player_actor") as Node3D).global_position
	zzt = LoadTrace.zz(zzt, "town_duty.gd _near:238")
	return p.is_finite() and Vector2(p.x - me.x, p.z - me.z).length() <= reach


func _step_done(lv: Node, rec: Dictionary, st: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	(rec["task"] as Dictionary)["step"] = int((rec["task"] as Dictionary)["step"]) + 1
	zzt = LoadTrace.zz(zzt, "town_duty.gd _step_done:243")
	TownDuty._toast(lv, say(lv, rec, String(st["said"])) + ("" if not step_of(rec).is_empty() else " " + say(lv, rec, ScreenWords.w("town.duty.now_tell", {"boss": "{boss}"}))))


static func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "town_duty.gd _toast:248")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text)


# ------------------------------------------------------------------ the interact key (TownLife asks its parts)

func part_candidates(_tl: Object, lv: Node, _pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd part_candidates:256")
	var st := step_of(rec) if not rec.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "town_duty.gd part_candidates:257")
	if st.is_empty() or String(st["how"]) != "key" or not _afoot(lv, rec):
		return []
	zzt = LoadTrace.zz(zzt, "town_duty.gd part_candidates:259")
	var p := _spot(lv, st)
	zzt = LoadTrace.zz(zzt, "town_duty.gd part_candidates:260")
	return [{"id": "step", "pos": p, "reach": float(doc().get("key_reach_m", 3.0)), "bias_deg": 30.0}] if p.is_finite() else []


func part_prompt(_tl: Object, lv: Node, _id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "[@interact] " + String(step_of(record(lv)).get("prompt", ""))


func part_open(_tl: Object, lv: Node, _id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd part_open:269")
	var st := step_of(rec)
	zzt = LoadTrace.zz(zzt, "town_duty.gd part_open:270")
	if not st.is_empty():
		_step_done(lv, rec, st)


# ------------------------------------------------------------------ the talk of the one who gives the work

func decorate_talk(tl: Object, lv: Node, out: Dictionary, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd decorate_talk:278")
	if not here(lv, rec) or key != String(rec["boss"]) or String(out.get("outcome", "")).begins_with("duty"):
		return out
	zzt = LoadTrace.zz(zzt, "town_duty.gd decorate_talk:280")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "town_duty.gd decorate_talk:281")
	if (rec["task"] as Dictionary).is_empty():
		rows.append({"id": PREFIX + "ask", "label": word(lv, rec, "ask")})
	elif step_of(rec).is_empty():
		rows.append({"id": PREFIX + "report", "label": say(lv, rec, String(task_of(rec)["report"]))})
	else:
		rows.append({"id": PREFIX + "ask", "label": word(lv, rec, "remind")})
	zzt = LoadTrace.zz(zzt, "town_duty.gd decorate_talk:287")
	out["menu"] = rows + (out.get("menu", []) as Array)
	zzt = LoadTrace.zz(zzt, "town_duty.gd decorate_talk:288")
	return out


## What the giver answers to a "duty:" row: [lines, outcome].
func answer(tl: Object, lv: Node, choice: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var rec := record(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:294")
	if rec.is_empty():
		return [[], ""]
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:296")
	var today := TownLife.today(lv)
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:297")
	settle(tl, lv, rec, today)
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:298")
	var t: Dictionary = rec["task"]
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:299")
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
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:318")
	if not t.is_empty():
		return [[say(lv, rec, String(task_of(rec)["order"]))], "duty_order"]
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:320")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:321")
	if int(rec["met"]) == 0:
		rec["met"] = 1
		out.append(word(lv, rec, "first"))
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:324")
	if int(rec["done"]) == today:
		return [out + [word(lv, rec, "none_today")], "duty_none"]
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:326")
	if int(rec["missed"]) > 0:
		out.append(word(lv, rec, "missed_one" if int(rec["missed"]) == 1 else "missed_more", {"days": VoiceWords.count(int(rec["missed"]), "day")}))
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:328")
	if is_rest(tl, lv, today):
		return [out + [word(lv, rec, "rest")], "duty_none"]
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:330")
	var tasks: Array = line_of(String(rec["role"])).get("tasks", [])
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:331")
	var task: Dictionary = tasks[posmod(today + TownLife._seed(lv.get(&"session")), tasks.size())]
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:332")
	rec["task"] = {"id": String(task["id"]), "day": today, "step": 0}
	zzt = LoadTrace.zz(zzt, "town_duty.gd answer:333")
	return [out + [say(lv, rec, String(task["order"]))], "duty_order"]
