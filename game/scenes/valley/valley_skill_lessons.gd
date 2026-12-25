class_name ValleySkillLessons
extends RefCounted
## B2 (cloud X skills): paid lessons from the drill-master at the drill ring. A lesson is about one level of a
## weapon family's XP, recorded through WeaponSkills.record_combat_use as a sparring use (so the sparring cap and
## the training-dummy anti-cheese rules still hold), and it is bounded every way:
##   price      price_cp(level) = BASE_PRICE_CP + PRICE_PER_LEVEL_CP * level copper, paid from the one purse; refused
##              (nothing paid, nothing learned) when the purse cannot cover it
##   per day    one a day per slot, over all families, and it takes its hour (AUDIT_2 #6: two lessons in one game
##              minute, clock +0): the day's bound "lesson" below, as the forge's shift is bound
##   level cap  no lesson at or past LESSON_MAX_LEVEL: the rest is learned in real fights
## A GameSession subsystem ("skill_lessons", PLYR chunk, per slot): the day of the last lesson, lessons that day,
## lessons taken and copper spent in all. Strictly per player slot; no singletons; no RNG.
##
## The day's bounds (AUDIT_1 item 4): the one rule for work and care that pays or bonds by the press. A bound
## (BOUND_KEYS: "shift" = a day's labour at any workplace, by any route through the session's router; "groom" = a
## mount groomed, at the Royal Stables' card or the ledger; "lesson" = an hour with the drill-master) is taken once and then refused until the first dawn
## (DAWN_HOUR) after the work is done. The town's practice pieces (S12: "pin", "feel" and "trap" at the guild's lock,
## "ring" at the stables) are bounded the same way in what they teach, never in the doing: practise() below. Taking it owes the clock its minutes: the walked valley's skills provider pays
## them through the living clock (ValleyLawLife.pass_minutes, the path sleep and waits use), so a six-hour shift
## takes six hours. The bound's next tick is saved per slot with the lessons; what is owed is paid the next frame.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SUB_NAME := "skill_lessons"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const LESSON_MINUTES := 60
## Unlearning an edge with him is the whole of the day's lesson: a day of drill (S12: it took his price and no time).
const UNPICK_MINUTES := 8 * 60
const LESSON_MAX_LEVEL := 30
## AUDIT_1 round 2 (R7): 20 + 4 a level asked 120 of a level-25 fighter with 130 in his purse; half that now (60 at
## level 25, 68 at 29): a lesson is a day's two shifts and some, not the whole purse.
const BASE_PRICE_CP := 10
const PRICE_PER_LEVEL_CP := 2
const DAWN_HOUR := 6
const BOUND_KEYS: Array[String] = ["shift", "groom", "lesson", "pin", "feel", "trap", "ring"]
const MAX_OWED_MIN := 24 * 60
const GROOM_MINUTES := 60
## Tests only (test_fix_forge, the planted fault): true lets every bound through, as before the fix.
static var planted_off := false

var session: Object = null               # ValleySession (duck-typed)
var _slots: Dictionary = {}               # slot -> {day, today, taken, spent_cp, bounds {key: next tick}}
var _owed: Dictionary = {}                # slot -> minutes the clock owes for work taken (not saved: paid next frame)


static func register(p_session: Object) -> ValleySkillLessons:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd register:48")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd register:50")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd register:51")
	if cur is ValleySkillLessons:
		(cur as ValleySkillLessons).session = p_session
		return cur as ValleySkillLessons
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd register:54")
	var v := ValleySkillLessons.new()
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd register:55")
	v.session = p_session
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd register:56")
	gs.register_subsystem(SUB_NAME, v)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd register:57")
	return v


static func of(p_session: Object) -> ValleySkillLessons:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd of:62")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd of:64")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd of:65")
	if cur is ValleySkillLessons:
		return cur as ValleySkillLessons
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd of:67")
	return register(p_session)


static func price_cp(level: int) -> int:
	var zzt := Time.get_ticks_usec()
	return BASE_PRICE_CP + PRICE_PER_LEVEL_CP * maxi(0, level)


func today() -> int:
	var zzt := Time.get_ticks_usec()
	return now_tick() / TICKS_PER_DAY


func now_tick() -> int:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd now_tick:80")
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


## The first DAWN_HOUR strictly after `tick`.
static func next_dawn_after(tick: int) -> int:
	var zzt := Time.get_ticks_usec()
	var t := tick - posmod(tick, TICKS_PER_DAY) + DAWN_HOUR * 60
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd next_dawn_after:86")
	return t if t > tick else t + TICKS_PER_DAY


## "06:00" for a tick.
static func clock_words(tick: int) -> String:
	var zzt := Time.get_ticks_usec()
	var m := posmod(tick, TICKS_PER_DAY)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd clock_words:92")
	return "%02d:%02d" % [m / 60, m % 60]


## Whether `slot` may take the bound `key` now: {ok, next_tick, at ("06:00", the hour it opens again)}.
func bound_check(slot: int, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var nxt := int((_st(slot)["bounds"] as Dictionary).get(key, -1))
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd bound_check:98")
	var ok := planted_off or nxt < 0 or now_tick() >= nxt
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd bound_check:99")
	return {"ok": ok, "next_tick": nxt, "at": clock_words(nxt) if nxt >= 0 else ""}


## Takes the bound `key` for work of `minutes`: refused ({ok false}) while it is not open; else it closes until the
## first dawn after the work ends and the clock is owed `minutes`.
func bound_take(slot: int, key: String, minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := bound_check(slot, key)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd bound_take:106")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd bound_take:108")
	var m := clampi(minutes, 0, MAX_OWED_MIN)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd bound_take:109")
	var nxt := next_dawn_after(now_tick() + m)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd bound_take:110")
	(_st(slot)["bounds"] as Dictionary)[key] = nxt
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd bound_take:111")
	owe_minutes(slot, m)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd bound_take:112")
	return {"ok": true, "next_tick": nxt, "at": clock_words(nxt)}


## Practice at one of the town's pieces: it takes its minutes every time and teaches once a day. Returns whether this
## time teaches (the bound `key` was open; it is taken now).
func practise(slot: int, key: String, minutes: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if bool(bound_take(slot, key, minutes)["ok"]):
		return true
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd practise:120")
	owe_minutes(slot, minutes)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd practise:121")
	return false


## The clock owes `slot` the minutes of work bounded elsewhere (the road watch's night and shift: ValleyRankVerbs).
func owe_minutes(slot: int, minutes: int) -> void:
	var zzt := Time.get_ticks_usec()
	_owed[slot] = clampi(int(_owed.get(slot, 0)) + minutes, 0, MAX_OWED_MIN)


## The minutes the clock owes `slot` for work taken, and forgets them (the valley pays them on its clock).
func take_owed_minutes(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var m := int(_owed.get(slot, 0))
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take_owed_minutes:132")
	_owed.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take_owed_minutes:133")
	return m


## What the player is told when a bound refuses.
func refusal_line(slot: int, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var at := String(bound_check(slot, key)["at"])
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd refusal_line:139")
	match key:
		"shift":
			return ScreenWords.w("valley.skill_lessons.you_have_worked_your_shift", {"at": at})
		"groom":
			return ScreenWords.w("valley.skill_lessons.the_horse_is_groomed_for_today", {"at": at})
		"lesson":
			return ScreenWords.w("valley.skill_lessons.your_arms_are_lead_come_back", {"at": at})
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd refusal_line:146")
	return ScreenWords.w("valley.skill_lessons.not_again_today_after_dawn", {"at": at})


func _st(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {"day": -1, "today": 0, "taken": 0, "spent_cp": 0, "bounds": {}}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd _st:152")
	return _slots[slot]


## Lessons the slot may still take before the next dawn (0 or 1: the day's bound "lesson").
func left_today(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return 1 if bool(bound_check(slot, "lesson")["ok"]) else 0


func taken(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_st(slot)["taken"])


func spent_cp(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(_st(slot)["spent_cp"])


func _ws() -> WeaponSkills:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression") if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd _ws:170")
	return (prog as ProgressionWorld).weapon_skills if prog is ProgressionWorld else null


func _surfaces() -> Object:
	var zzt := Time.get_ticks_usec()
	return session.get(&"surfaces") as Object if session != null else null


## Whether `slot` may take a lesson in `family` now: {ok, reason, price_cp, level}. reason: "cap" | "today" | "broke"
## | "unknown". "at" is the hour he teaches again ("06:00") when the reason is "today".
func can_take(slot: int, family: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ws := _ws()
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd can_take:181")
	var surf := _surfaces()
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd can_take:182")
	if ws == null or surf == null or not ws.has_slot(slot) or not WeaponSkills.CANONICAL_FAMILIES.has(family):
		return {"ok": false, "reason": "unknown", "price_cp": 0, "level": 0}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd can_take:184")
	var lvl := int(ws.get_skill(slot, family).get("level", 0))
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd can_take:185")
	var price := price_cp(lvl)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd can_take:186")
	var out := {"ok": false, "reason": "", "price_cp": price, "level": lvl}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd can_take:187")
	if lvl >= LESSON_MAX_LEVEL:
		out["reason"] = "cap"
	elif left_today(slot) <= 0:
		out["reason"] = "today"
		out["at"] = String(bound_check(slot, "lesson")["at"])
	elif int(surf.call(&"coin_of", slot)) < price:
		out["reason"] = "broke"
	else:
		out["ok"] = true
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd can_take:196")
	return out


## One lesson: pays, records the XP, closes the day's bound and owes the clock its hour. {ok, reason, price_cp, level, xp_gained, family}. Nothing changes on a refusal.
func take(slot: int, family: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := can_take(slot, family)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:202")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:204")
	var ws := _ws()
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:205")
	var lvl := int(chk["level"])
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:206")
	var price := int(chk["price_cp"])
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:207")
	var want := WeaponSkills.xp_for_level_step(lvl)
	# A sparring use: the model's sparring rate (0.45) and its level cap stay in force; xp_override is sized so the
	# lesson is about one level's step at the default skill rate.
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:210")
	var risk := float(WeaponSkills.TARGET_RISK_MULT["sparring_partner"])
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:211")
	var res := ws.record_combat_use(slot, family, "parry", {"target_kind": "sparring_partner", "xp_override": (float(want) + 0.49) / risk})
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:212")
	if not bool(res.get("ok", false)):
		return {"ok": false, "reason": "unknown", "price_cp": price, "level": lvl}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:214")
	var surf := _surfaces()
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:215")
	surf.call(&"credit_coin", slot, -price)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:216")
	var purse: Object = session.get(&"purse") as Object
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:217")
	if purse != null and purse.has_method(&"reconcile"):
		purse.call(&"reconcile", slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:219")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:220")
	var d := today()
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:221")
	if int(st["day"]) != d:
		st["day"] = d
		st["today"] = 0
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:224")
	st["today"] = int(st["today"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:225")
	st["taken"] = int(st["taken"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:226")
	st["spent_cp"] = int(st["spent_cp"]) + price
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:227")
	bound_take(slot, "lesson", LESSON_MINUTES)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd take:228")
	return {"ok": true, "reason": "", "price_cp": price, "level": int(res.get("level", lvl)), "prev_level": lvl,
		"xp_gained": int(res.get("xp_gained", 0)), "family": family, "newly_unlocked_perks": res.get("newly_unlocked_perks", [])}


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PLYR"  # l10n: ok (a tag of the save file)


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd on_leave_slot:248")
	_owed.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or not _slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd to_dict:254")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd to_dict:255")
	var out := {"schema_version": SCHEMA_VERSION, "day": int(st["day"]), "today": int(st["today"]), "taken": int(st["taken"]),
		"spent_cp": int(st["spent_cp"])}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd to_dict:257")
	var b: Dictionary = st.get("bounds", {})
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd to_dict:258")
	if not b.is_empty():      # only once a bound was taken: older saves and untouched slots keep their bytes
		var bo := {}
		for k: String in BOUND_KEYS:
			if b.has(k):
				bo[k] = int(b[k])
		out["bounds"] = bo
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd to_dict:264")
	return out


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot is int):
		return {"ok": false, "error": "PLYR.skill_lessons needs a slot"}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:270")
	var s := int(slot)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:271")
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].skill_lessons is not a Dictionary" % s}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:273")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:274")
	_owed.erase(int(slot))      # a load forgets work owed to the clock before it
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:275")
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:278")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].skill_lessons: bad schema" % s}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:280")
	var bounds := {}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:281")
	var bi: Variant = dd.get("bounds", {})
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:282")
	if bi is Dictionary:
		for k: String in BOUND_KEYS:
			if (bi as Dictionary).has(k):
				bounds[k] = int((bi as Dictionary)[k])
	# A save from before the lesson had its bound: a lesson taken that day holds until the dawn after it.
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:287")
	if not bounds.has("lesson") and int(dd.get("today", 0)) > 0 and int(dd.get("day", -1)) >= 0:
		bounds["lesson"] = next_dawn_after((int(dd["day"]) + 1) * TICKS_PER_DAY - 1)
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:289")
	_slots[s] = {"day": int(dd.get("day", -1)), "today": maxi(0, int(dd.get("today", 0))),
		"taken": maxi(0, int(dd.get("taken", 0))), "spent_cp": maxi(0, int(dd.get("spent_cp", 0))), "bounds": bounds}
	zzt = LoadTrace.zz(zzt, "valley_skill_lessons.gd from_dict:291")
	return {"ok": true, "error": ""}
