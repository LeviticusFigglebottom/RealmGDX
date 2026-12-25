class_name ValleyUpbringing
extends RefCounted
## People tell what house they grew up in, and show what it taught them (cloud WE, spec ledger A120;
## docs/cloud/we/house.md). Two one-line hooks in ValleyTalk, as the family's and the healer's rows have:
##   ask    "What trade did you grow up in?": their house, and how good they still are at it
##   learn  an hour with them in the skill they are best at, once a day (the drill-master's bound "lesson"), paid from
##          the one purse, never past what they know themselves (SkillBook.lesson)
## Keeps nothing: skills are the learner's (SkillBook), the day's bound is ValleySkillLessons', both saved already.

const PREFIX := "raised:"
const WORDS_REL := "progression/household.json"
const LESSON_MINUTES := 60

static var _words := {}


static func words() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _words.is_empty():
		var raw: Variant = ThemeData.load_json(WORDS_REL)
		_words = raw as Dictionary if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd words:21")
	return _words


static func _book(talk: ResidentTalk) -> SkillBook:
	var zzt := Time.get_ticks_usec()
	return SkillBook.of(talk.host.get(&"session") as Object) if talk.host != null else null


## The resident behind Person `npc` as HouseholdSkills reads them, {} for somebody who is no resident of the town.
static func person(talk: ResidentTalk, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vt := talk as ValleyTalk
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:31")
	if vt == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:33")
	var rs := vt._residents()
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:34")
	if rs == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:36")
	var key := vt.talking_key if npc == vt.talking and vt.talking_key != "" else vt._resident_key(npc)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:37")
	var a: ValleyResidents.Agent = rs.agent(key) if key != "" else null
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:38")
	if a == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:40")
	var home := String(a.person.get("home", ""))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:41")
	var with: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:42")
	for o: ValleyResidents.Agent in rs.agents:
		if o != a and home != "" and String(o.person.get("home", "")) == home:
			with.append(String(o.person.get("role", "")))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:45")
	var job := String(a.person.get("role", ""))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd person:46")
	return {"key": key, "job": job, "age": "child" if job == "child" else (a.age if a.age != "" else "adult"),
		"raised": HouseholdSkills.raised_in(key, job, with)}


## The rows in the talk's menu.
static func talk_decorate(talk: ResidentTalk, resp: Dictionary, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if npc == 0 or bool(resp.get("closed", false)) or words().is_empty():
		return resp
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_decorate:54")
	var menu: Array = resp.get("menu", [])
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_decorate:55")
	if menu.is_empty() or menu.any(func(r: Dictionary) -> bool: return String(r.get("id", "")).begins_with(PREFIX)):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_decorate:57")
	var p := person(talk, npc)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_decorate:58")
	if p.is_empty() or String(p["raised"]) == "":
		return resp
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_decorate:60")
	resp["menu"] = _with(menu, {"id": PREFIX + "ask", "label": String(words()["ask"])})
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_decorate:61")
	return resp


static func _with(menu: Array, row: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var m := menu.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _with:66")
	var at := m.size()
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _with:67")
	for i in m.size():
		var id := String((m[i] as Dictionary).get("id", ""))
		if id == "farewell" or id.begins_with("attitude:"):
			at = i
			break
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _with:72")
	m.insert(at, row)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _with:73")
	return m


static func grade_words(level: int, seed_v := 0, talk: ResidentTalk = null) -> String:
	var zzt := Time.get_ticks_usec()
	for g_v: Variant in (words().get("grade", []) as Array):
		if level <= int((g_v as Array)[0]):
			return _one(talk, "grade%d" % int((g_v as Array)[0]), (g_v as Array)[1], seed_v)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd grade_words:80")
	return ""


## One of the lines `v` (a line, or a list), and not one the player has heard today from somebody else while another is left.
static func _one(talk: ResidentTalk, pool: String, v: Variant, seed_v: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not (v is Array):
		return String(v)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _one:87")
	var ls: Array = v
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _one:88")
	var lm := LineMemory.of(talk.host.get(&"session")) if talk != null and talk.host != null else null
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _one:89")
	var t := String(lm.pick(talk.player_slot, "upbringing." + pool, ls, {"speaker": seed_v}).get("text", "")) if lm != null else ""
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _one:90")
	return t if t != "" else String(ls[seed_v % ls.size()])


## What they answer: their house, then how good they are ([] for nobody).
static func answer(p: Dictionary, talk: ResidentTalk = null) -> Array:
	var zzt := Time.get_ticks_usec()
	var trade := String(p["raised"])
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd answer:96")
	var w := words()
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd answer:97")
	var seed_v := AiData.key_id(String(p["key"]))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd answer:98")
	if String(p["age"]) == "child":
		var kids: Dictionary = w.get("child", {})
		var ks: Array = kids.get(trade, kids.get("default", []))
		return [String(ks[seed_v % ks.size()])]
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd answer:102")
	var rows: Dictionary = (w.get("raised", {}) as Dictionary).get(trade, {})
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd answer:103")
	var ls: Array = rows.get("own" if HouseholdSkills.trade_of_job(String(p["job"])) == trade else "left", [])
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd answer:104")
	if ls.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd answer:106")
	return [String(ls[seed_v % ls.size()]), grade_words(int(HouseholdSkills.best(HouseholdSkills.levels(p)).get("level", 0)), seed_v, talk)]


## The lesson `npc` can give `slot` now: {skill, level, own, price_cp, raw_xp, ok, reason}; reason "" | "outgrown" |
## "tired" | "broke" | "child".
static func offer(talk: ResidentTalk, npc: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p := person(talk, npc)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:113")
	var b := _book(talk)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:114")
	var s := talk.host.get(&"session") as ValleySession if talk.host != null else null
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:115")
	if p.is_empty() or b == null or s == null or String(p["age"]) == "child":
		return {"ok": false, "reason": "child"}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:117")
	var slot := talk.player_slot
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:118")
	var top := HouseholdSkills.best(HouseholdSkills.levels(p))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:119")
	if top.is_empty() or not b.skills.has(String(top["skill"])):
		return {"ok": false, "reason": "child"}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:121")
	var own := b.level(slot, String(top["skill"]))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:122")
	var out := HouseholdSkills.lesson_worth(int(top["level"]), own)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:123")
	out.merge({"skill": String(top["skill"]), "level": int(top["level"]), "own": own, "reason": ""})
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:124")
	if not bool(out["ok"]):
		out["reason"] = "outgrown"
	elif own >= b.limit(slot, String(top["skill"])):
		out["reason"] = "at_limit"
	elif not bool(ValleySkillLessons.of(s).bound_check(slot, "lesson")["ok"]):
		out["reason"] = "tired"
	elif int(s.surfaces.coin_of(slot)) < int(out["price_cp"]):
		out["reason"] = "broke"
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:132")
	out["ok"] = out["reason"] == ""
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd offer:133")
	return out


static func talk_choice(talk: ResidentTalk, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var npc := talk.talking
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:138")
	var p := person(talk, npc)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:139")
	if p.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:141")
	var o := offer(talk, npc)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:142")
	if choice == PREFIX + "ask":
		var m := _menu(talk, npc)
		if o.has("skill") and String(o["reason"]) != "outgrown":
			m = _with(m, {"id": PREFIX + "learn", "label": String(words()["learn"]) % [_book(talk).word("skills", String(o["skill"])), int(o["price_cp"])]})
		return _resp(talk, npc, answer(p, talk), m, "raised")
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:147")
	if choice != PREFIX + "learn":
		return {}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:149")
	if not bool(o["ok"]):
		return _resp(talk, npc, [_one(talk, String(o["reason"]), words().get(String(o["reason"]), ""), AiData.key_id(String(p["key"])))], _menu(talk, npc), "refused")
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:151")
	var s := talk.host.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:152")
	var slot := talk.player_slot
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:153")
	var got := _book(talk).lesson(slot, String(o["skill"]), int(o["level"]), float(o["raw_xp"]))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:154")
	if float(got.get("gained", 0.0)) <= 0.0:
		return _resp(talk, npc, [String(words()["at_limit"])], _menu(talk, npc), "refused")
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:156")
	s.surfaces.credit_coin(slot, -int(o["price_cp"]))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:157")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:159")
	if s.deeds != null:
		s.deeds.reconcile_purse(slot)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:161")
	ValleySkillLessons.of(s).bound_take(slot, "lesson", LESSON_MINUTES)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:162")
	var ls: Array = words()["learnt"]
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd talk_choice:163")
	return _resp(talk, npc, [String(ls[AiData.key_id(String(p["key"])) % ls.size()])], _menu(talk, npc), "learnt")


static func _menu(talk: ResidentTalk, npc: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var vt := talk as ValleyTalk
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _menu:168")
	var svc := vt._service()
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _menu:169")
	var pid := vt._player_person()
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _menu:170")
	var c: Dictionary = ResidentTalk.Ctx.build(vt._store(), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _menu:171")
	return svc.call(&"_menu", pid, npc, c, (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {}))


static func _resp(talk: ResidentTalk, npc: int, lines: Array, menu: Array, outcome: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ls: Array = []
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _resp:176")
	for t: String in lines:
		if t != "":
			ls.append({"who": npc, "text": t, "kind": "raised"})
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd _resp:179")
	return {"npc": npc, "player": (talk as ValleyTalk)._player_person(), "speaker": (talk as ValleyTalk)._giver_name(npc),
		"lines": ls, "menu": menu, "closed": false, "outcome": outcome}


## The heir's bent, for the household's talk: what the parent is best at with the hands is what the child picks up.
static func heir_line(s: Object, slot: int, child_name: String) -> String:
	var zzt := Time.get_ticks_usec()
	var b := SkillBook.of(s)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd heir_line:186")
	if b == null or child_name == "" or words().is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd heir_line:188")
	var lv := {}
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd heir_line:189")
	for t_v: Variant in (HouseholdSkills.doc().get("trades", {}) as Dictionary).values():
		for k: String in ((t_v as Dictionary)["skills"] as Dictionary):
			lv[k] = b.level(slot, k)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd heir_line:192")
	var top := HouseholdSkills.best(lv)
	zzt = LoadTrace.zz(zzt, "valley_upbringing.gd heir_line:193")
	return String(words()["heir"]) % [child_name, b.word("skills", String(top["skill"]))] if int(top.get("level", 0)) >= 10 else ""
