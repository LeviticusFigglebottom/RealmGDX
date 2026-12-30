class_name ValleyUpbringing
extends RefCounted
## People tell what house they grew up in, and show what it taught them (cloud WE, spec ledger A120;
## docs/cloud/we/house.md). Two one-line hooks in ValleyTalk, as the family's and the healer's rows have:
##   ask    "What trade did you grow up in?": their house, and how good they still are at it
##   learn  an hour with them in the skill they are best at, once a day (the drill-master's bound "lesson"), paid from
##          the one purse, never past what they know themselves (SkillBook.lesson)
## Keeps nothing: skills are the learner's (SkillBook), the day's bound is ValleySkillLessons', both saved already.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PREFIX := "raised:"
const WORDS_REL := "progression/household.json"
const LESSON_MINUTES := 60

static var _words := {}


static func words() -> Dictionary:
	if _words.is_empty():
		var raw: Variant = ThemeData.load_json(WORDS_REL)
		_words = raw as Dictionary if raw is Dictionary else {}
	return _words


static func _book(talk: ResidentTalk) -> SkillBook:
	return SkillBook.of(talk.host.get(&"session") as Object) if talk.host != null else null


## The resident behind Person `npc` as HouseholdSkills reads them, {} for somebody who is no resident of the town.
static func person(talk: ResidentTalk, npc: int) -> Dictionary:
	var vt := talk as ValleyTalk
	if vt == null:
		return {}
	var rs := vt._residents()
	if rs == null:
		return {}
	var key := vt.talking_key if npc == vt.talking and vt.talking_key != "" else vt._resident_key(npc)
	var a: ValleyResidents.Agent = rs.agent(key) if key != "" else null
	if a == null:
		return {}
	var home := String(a.person.get("home", ""))
	var with: Array = []
	for o: ValleyResidents.Agent in rs.agents:
		if o != a and home != "" and String(o.person.get("home", "")) == home:
			with.append(String(o.person.get("role", "")))
	var job := String(a.person.get("role", ""))
	return {"key": key, "job": job, "age": "child" if job == "child" else (a.age if a.age != "" else "adult"),
		"raised": HouseholdSkills.raised_in(key, job, with)}


## The rows in the talk's menu.
static func talk_decorate(talk: ResidentTalk, resp: Dictionary, npc: int) -> Dictionary:
	if npc == 0 or bool(resp.get("closed", false)) or words().is_empty():
		return resp
	var menu: Array = resp.get("menu", [])
	if menu.is_empty() or menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")).begins_with(PREFIX)):
		return resp
	var p := person(talk, npc)
	if p.is_empty() or String(p["raised"]) == "":
		return resp
	resp["menu"] = _with(menu, {"id": PREFIX + "ask", "label": ScreenWords.row("dialogue.ask.trade", String(words()["ask"]))})
	return resp


static func _with(menu: Array, row: Dictionary) -> Array:
	var m := menu.duplicate()
	var at := m.size()
	for i in m.size():
		var id := String((m[i] as Dictionary).get("id", ""))
		if id == "farewell" or id.begins_with("attitude:"):
			at = i
			break
	m.insert(at, row)
	return m


static func grade_words(level: int, seed_v := 0, talk: ResidentTalk = null) -> String:
	for g_v: Variant in (words().get("grade", []) as Array):
		if level <= int((g_v as Array)[0]):
			return _one(talk, "grade%d" % int((g_v as Array)[0]), (g_v as Array)[1], seed_v)
	return ""


## One of the lines `v` (a line, or a list), and not one the player has heard today from somebody else while another is left.
static func _one(talk: ResidentTalk, pool: String, v: Variant, seed_v: int) -> String:
	if not (v is Array):
		return String(v)
	var ls: Array = v
	var lm := LineMemory.of(talk.host.get(&"session")) if talk != null and talk.host != null else null
	var t := String(lm.pick(talk.player_slot, "upbringing." + pool, ls, {"speaker": seed_v}).get("text", "")) if lm != null else ""
	return t if t != "" else String(ls[seed_v % ls.size()])


## What they answer: their house, then how good they are ([] for nobody).
static func answer(p: Dictionary, talk: ResidentTalk = null) -> Array:
	var trade := String(p["raised"])
	var w := words()
	var seed_v := AiData.key_id(String(p["key"]))
	if String(p["age"]) == "child":
		var kids: Dictionary = w.get("child", {})
		var ks: Array = kids.get(trade, kids.get("default", []))
		return [String(ks[seed_v % ks.size()])]
	var rows: Dictionary = (w.get("raised", {}) as Dictionary).get(trade, {})
	var ls: Array = rows.get("own" if HouseholdSkills.trade_of_job(String(p["job"])) == trade else "left", [])
	if ls.is_empty():
		return []
	return [String(ls[seed_v % ls.size()]), grade_words(int(HouseholdSkills.best(HouseholdSkills.levels(p)).get("level", 0)), seed_v, talk)]


## The lesson `npc` can give `slot` now: {skill, level, own, price_cp, raw_xp, ok, reason}; reason "" | "outgrown" |
## "tired" | "broke" | "child".
static func offer(talk: ResidentTalk, npc: int) -> Dictionary:
	var p := person(talk, npc)
	var b := _book(talk)
	var s := talk.host.get(&"session") as ValleySession if talk.host != null else null
	if p.is_empty() or b == null or s == null or String(p["age"]) == "child":
		return {"ok": false, "reason": "child"}
	var slot := talk.player_slot
	var top := HouseholdSkills.best(HouseholdSkills.levels(p))
	if top.is_empty() or not b.skills.has(String(top["skill"])):
		return {"ok": false, "reason": "child"}
	var own := b.level(slot, String(top["skill"]))
	var out := HouseholdSkills.lesson_worth(int(top["level"]), own)
	out.merge({"skill": String(top["skill"]), "level": int(top["level"]), "own": own, "reason": ""})
	if not bool(out["ok"]):
		out["reason"] = "outgrown"
	elif own >= b.limit(slot, String(top["skill"])):
		out["reason"] = "at_limit"
	elif not bool(ValleySkillLessons.of(s).bound_check(slot, "lesson")["ok"]):
		out["reason"] = "tired"
	elif int(s.surfaces.coin_of(slot)) < int(out["price_cp"]):
		out["reason"] = "broke"
	out["ok"] = out["reason"] == ""
	return out


static func talk_choice(talk: ResidentTalk, choice: String) -> Dictionary:
	var npc := talk.talking
	var p := person(talk, npc)
	if p.is_empty():
		return {}
	var o := offer(talk, npc)
	if choice == PREFIX + "ask":
		var m := _menu(talk, npc)
		if o.has("skill") and String(o["reason"]) != "outgrown":
			m = _with(m, {"id": PREFIX + "learn", "label": String(words()["learn"]) % [_book(talk).word("skills", String(o["skill"])), int(o["price_cp"])]})
		return _resp(talk, npc, answer(p, talk), m, "raised")
	if choice != PREFIX + "learn":
		return {}
	if not bool(o["ok"]):
		return _resp(talk, npc, [_one(talk, String(o["reason"]), words().get(String(o["reason"]), ""), AiData.key_id(String(p["key"])))], _menu(talk, npc), "refused")
	var s := talk.host.get(&"session") as ValleySession
	var slot := talk.player_slot
	var got := _book(talk).lesson(slot, String(o["skill"]), int(o["level"]), float(o["raw_xp"]))
	if float(got.get("gained", 0.0)) <= 0.0:
		return _resp(talk, npc, [String(words()["at_limit"])], _menu(talk, npc), "refused")
	s.surfaces.credit_coin(slot, -int(o["price_cp"]))
	if s.purse != null:
		s.purse.reconcile(slot)
	if s.deeds != null:
		s.deeds.reconcile_purse(slot)
	ValleySkillLessons.of(s).bound_take(slot, "lesson", LESSON_MINUTES)
	var ls: Array = words()["learnt"]
	return _resp(talk, npc, [String(ls[AiData.key_id(String(p["key"])) % ls.size()])], _menu(talk, npc), "learnt")


static func _menu(talk: ResidentTalk, npc: int) -> Array:
	var vt := talk as ValleyTalk
	var svc := vt._service()
	var pid := vt._player_person()
	var c: Dictionary = ResidentTalk.Ctx.build(vt._store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	return svc.call(&"_menu", pid, npc, c, (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {}))


static func _resp(talk: ResidentTalk, npc: int, lines: Array, menu: Array, outcome: String) -> Dictionary:
	var ls: Array = []
	for t: String in lines:
		if t != "":
			ls.append({"who": npc, "text": t, "kind": "raised"})
	return {"npc": npc, "player": (talk as ValleyTalk)._player_person(), "speaker": (talk as ValleyTalk)._giver_name(npc),
		"lines": ls, "menu": menu, "closed": false, "outcome": outcome}


## The heir's bent, for the household's talk: what the parent is best at with the hands is what the child picks up.
static func heir_line(s: Object, slot: int, child_name: String) -> String:
	var b := SkillBook.of(s)
	if b == null or child_name == "" or words().is_empty():
		return ""
	var lv := {}
	for t_v: Variant in (HouseholdSkills.doc().get("trades", {}) as Dictionary).values():
		for k: String in ((t_v as Dictionary)["skills"] as Dictionary):
			lv[k] = b.level(slot, k)
	var top := HouseholdSkills.best(lv)
	return String(words()["heir"]) % [child_name, b.word("skills", String(top["skill"]))] if int(top.get("level", 0)) >= 10 else ""
