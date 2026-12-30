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
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is ValleySkillLessons:
		(cur as ValleySkillLessons).session = p_session
		return cur as ValleySkillLessons
	var v := ValleySkillLessons.new()
	v.session = p_session
	gs.register_subsystem(SUB_NAME, v)
	return v


static func of(p_session: Object) -> ValleySkillLessons:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is ValleySkillLessons:
		return cur as ValleySkillLessons
	return register(p_session)


static func price_cp(level: int) -> int:
	return BASE_PRICE_CP + PRICE_PER_LEVEL_CP * maxi(0, level)


func today() -> int:
	return now_tick() / TICKS_PER_DAY


func now_tick() -> int:
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


## The first DAWN_HOUR strictly after `tick`.
static func next_dawn_after(tick: int) -> int:
	var t := tick - posmod(tick, TICKS_PER_DAY) + DAWN_HOUR * 60
	return t if t > tick else t + TICKS_PER_DAY


## "06:00" for a tick.
static func clock_words(tick: int) -> String:
	var m := posmod(tick, TICKS_PER_DAY)
	return "%02d:%02d" % [m / 60, m % 60]


## Whether `slot` may take the bound `key` now: {ok, next_tick, at ("06:00", the hour it opens again)}.
func bound_check(slot: int, key: String) -> Dictionary:
	var nxt := int((_st(slot)["bounds"] as Dictionary).get(key, -1))
	var ok := planted_off or nxt < 0 or now_tick() >= nxt
	return {"ok": ok, "next_tick": nxt, "at": clock_words(nxt) if nxt >= 0 else ""}


## Takes the bound `key` for work of `minutes`: refused ({ok false}) while it is not open; else it closes until the
## first dawn after the work ends and the clock is owed `minutes`.
func bound_take(slot: int, key: String, minutes: int) -> Dictionary:
	var chk := bound_check(slot, key)
	if not bool(chk["ok"]):
		return chk
	var m := clampi(minutes, 0, MAX_OWED_MIN)
	var nxt := next_dawn_after(now_tick() + m)
	(_st(slot)["bounds"] as Dictionary)[key] = nxt
	owe_minutes(slot, m)
	return {"ok": true, "next_tick": nxt, "at": clock_words(nxt)}


## Practice at one of the town's pieces: it takes its minutes every time and teaches once a day. Returns whether this
## time teaches (the bound `key` was open; it is taken now).
func practise(slot: int, key: String, minutes: int) -> bool:
	if bool(bound_take(slot, key, minutes)["ok"]):
		return true
	owe_minutes(slot, minutes)
	return false


## The clock owes `slot` the minutes of work bounded elsewhere (the road watch's night and shift: ValleyRankVerbs).
func owe_minutes(slot: int, minutes: int) -> void:
	_owed[slot] = clampi(int(_owed.get(slot, 0)) + minutes, 0, MAX_OWED_MIN)


## The minutes the clock owes `slot` for work taken, and forgets them (the valley pays them on its clock).
func take_owed_minutes(slot: int) -> int:
	var m := int(_owed.get(slot, 0))
	_owed.erase(slot)
	return m


## What the player is told when a bound refuses.
func refusal_line(slot: int, key: String) -> String:
	var at := String(bound_check(slot, key)["at"])
	match key:
		"shift":
			return ScreenWords.w("valley.skill_lessons.you_have_worked_your_shift", {"at": at})
		"groom":
			return ScreenWords.w("valley.skill_lessons.the_horse_is_groomed_for_today", {"at": at})
		"lesson":
			return ScreenWords.w("valley.skill_lessons.your_arms_are_lead_come_back", {"at": at})
	return ScreenWords.w("valley.skill_lessons.not_again_today_after_dawn", {"at": at})


func _st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"day": -1, "today": 0, "taken": 0, "spent_cp": 0, "bounds": {}}
	return _slots[slot]


## Lessons the slot may still take before the next dawn (0 or 1: the day's bound "lesson").
func left_today(slot: int) -> int:
	return 1 if bool(bound_check(slot, "lesson")["ok"]) else 0


func taken(slot: int) -> int:
	return int(_st(slot)["taken"])


func spent_cp(slot: int) -> int:
	return int(_st(slot)["spent_cp"])


func _ws() -> WeaponSkills:
	var prog: Variant = session.get(&"progression") if session != null else null
	return (prog as ProgressionWorld).weapon_skills if prog is ProgressionWorld else null


func _surfaces() -> Object:
	return session.get(&"surfaces") as Object if session != null else null


## Whether `slot` may take a lesson in `family` now: {ok, reason, price_cp, level}. reason: "cap" | "today" | "broke"
## | "unknown". "at" is the hour he teaches again ("06:00") when the reason is "today".
func can_take(slot: int, family: String) -> Dictionary:
	var ws := _ws()
	var surf := _surfaces()
	if ws == null or surf == null or not ws.has_slot(slot) or not WeaponSkills.CANONICAL_FAMILIES.has(family):
		return {"ok": false, "reason": "unknown", "price_cp": 0, "level": 0}
	var lvl := int(ws.get_skill(slot, family).get("level", 0))
	var price := price_cp(lvl)
	var out := {"ok": false, "reason": "", "price_cp": price, "level": lvl}
	if lvl >= LESSON_MAX_LEVEL:
		out["reason"] = "cap"
	elif left_today(slot) <= 0:
		out["reason"] = "today"
		out["at"] = String(bound_check(slot, "lesson")["at"])
	elif int(surf.call(&"coin_of", slot)) < price:
		out["reason"] = "broke"
	else:
		out["ok"] = true
	return out


## One lesson: pays, records the XP, closes the day's bound and owes the clock its hour. {ok, reason, price_cp, level, xp_gained, family}. Nothing changes on a refusal.
func take(slot: int, family: String) -> Dictionary:
	var chk := can_take(slot, family)
	if not bool(chk["ok"]):
		return chk
	var ws := _ws()
	var lvl := int(chk["level"])
	var price := int(chk["price_cp"])
	var want := WeaponSkills.xp_for_level_step(lvl)
	# A sparring use: the model's sparring rate (0.45) and its level cap stay in force; xp_override is sized so the
	# lesson is about one level's step at the default skill rate.
	var risk := float(WeaponSkills.TARGET_RISK_MULT["sparring_partner"])
	var res := ws.record_combat_use(slot, family, "parry", {"target_kind": "sparring_partner", "xp_override": (float(want) + 0.49) / risk})
	if not bool(res.get("ok", false)):
		return {"ok": false, "reason": "unknown", "price_cp": price, "level": lvl}
	var surf := _surfaces()
	surf.call(&"credit_coin", slot, -price)
	var purse: Object = session.get(&"purse") as Object
	if purse != null and purse.has_method(&"reconcile"):
		purse.call(&"reconcile", slot)
	var st := _st(slot)
	var d := today()
	if int(st["day"]) != d:
		st["day"] = d
		st["today"] = 0
	st["today"] = int(st["today"]) + 1
	st["taken"] = int(st["taken"]) + 1
	st["spent_cp"] = int(st["spent_cp"]) + price
	bound_take(slot, "lesson", LESSON_MINUTES)
	return {"ok": true, "reason": "", "price_cp": price, "level": int(res.get("level", lvl)), "prev_level": lvl,
		"xp_gained": int(res.get("xp_gained", 0)), "family": family, "newly_unlocked_perks": res.get("newly_unlocked_perks", [])}


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"  # l10n: ok (a tag of the save file)


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)
	_owed.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not _slots.has(slot):
		return {}
	var st: Dictionary = _slots[slot]
	var out := {"schema_version": SCHEMA_VERSION, "day": int(st["day"]), "today": int(st["today"]), "taken": int(st["taken"]),
		"spent_cp": int(st["spent_cp"])}
	var b: Dictionary = st.get("bounds", {})
	if not b.is_empty():      # only once a bound was taken: older saves and untouched slots keep their bytes
		var bo := {}
		for k: String in BOUND_KEYS:
			if b.has(k):
				bo[k] = int(b[k])
		out["bounds"] = bo
	return out


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.skill_lessons needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].skill_lessons is not a Dictionary" % s}
	var dd: Dictionary = d
	_owed.erase(int(slot))      # a load forgets work owed to the clock before it
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].skill_lessons: bad schema" % s}
	var bounds := {}
	var bi: Variant = dd.get("bounds", {})
	if bi is Dictionary:
		for k: String in BOUND_KEYS:
			if (bi as Dictionary).has(k):
				bounds[k] = int((bi as Dictionary)[k])
	# A save from before the lesson had its bound: a lesson taken that day holds until the dawn after it.
	if not bounds.has("lesson") and int(dd.get("today", 0)) > 0 and int(dd.get("day", -1)) >= 0:
		bounds["lesson"] = next_dawn_after((int(dd["day"]) + 1) * TICKS_PER_DAY - 1)
	_slots[s] = {"day": int(dd.get("day", -1)), "today": maxi(0, int(dd.get("today", 0))),
		"taken": maxi(0, int(dd.get("taken", 0))), "spent_cp": maxi(0, int(dd.get("spent_cp", 0))), "bounds": bounds}
	return {"ok": true, "error": ""}
