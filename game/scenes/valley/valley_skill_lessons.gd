class_name ValleySkillLessons
extends RefCounted
## B2 (cloud X skills): paid lessons from the drill-master at the drill ring. A lesson is about one level of a
## weapon family's XP, recorded through WeaponSkills.record_combat_use as a sparring use (so the sparring cap and
## the training-dummy anti-cheese rules still hold), and it is bounded every way:
##   price      price_cp(level) = BASE_PRICE_CP + PRICE_PER_LEVEL_CP * level copper, paid from the one purse; refused
##              (nothing paid, nothing learned) when the purse cannot cover it
##   per day    LESSONS_PER_DAY a Chronicle day per slot, over all families
##   level cap  no lesson at or past LESSON_MAX_LEVEL: the rest is learned in real fights
## A GameSession subsystem ("skill_lessons", PLYR chunk, per slot): the day of the last lesson, lessons that day,
## lessons taken and copper spent in all. Strictly per player slot; no singletons; no RNG.

const SUB_NAME := "skill_lessons"
const SCHEMA_VERSION := 1
const TICKS_PER_DAY := 1440
const LESSONS_PER_DAY := 2
const LESSON_MAX_LEVEL := 30
const BASE_PRICE_CP := 20
const PRICE_PER_LEVEL_CP := 4

var session: Object = null               # ValleySession (duck-typed)
var _slots: Dictionary = {}               # slot -> {day, today, taken, spent_cp}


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
	var ch: Object = session.get(&"chronicle") as Object if session != null else null
	var tick := int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0
	return tick / TICKS_PER_DAY


func _st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"day": -1, "today": 0, "taken": 0, "spent_cp": 0}
	return _slots[slot]


## Lessons the slot may still take today.
func left_today(slot: int) -> int:
	var st := _st(slot)
	return LESSONS_PER_DAY - (int(st["today"]) if int(st["day"]) == today() else 0)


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
## | "unknown".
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
	elif int(surf.call(&"coin_of", slot)) < price:
		out["reason"] = "broke"
	else:
		out["ok"] = true
	return out


## One lesson: pays, then records the XP. {ok, reason, price_cp, level, xp_gained, family}. Nothing changes on a refusal.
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
	return {"ok": true, "reason": "", "price_cp": price, "level": int(res.get("level", lvl)), "prev_level": lvl,
		"xp_gained": int(res.get("xp_gained", 0)), "family": family, "newly_unlocked_perks": res.get("newly_unlocked_perks", [])}


# ------------------------------------------------------------------ GameSession subsystem (PLYR, per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not _slots.has(slot):
		return {}
	var st: Dictionary = _slots[slot]
	return {"schema_version": SCHEMA_VERSION, "day": int(st["day"]), "today": int(st["today"]), "taken": int(st["taken"]),
		"spent_cp": int(st["spent_cp"])}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.skill_lessons needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].skill_lessons is not a Dictionary" % s}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].skill_lessons: bad schema" % s}
	_slots[s] = {"day": int(dd.get("day", -1)), "today": clampi(int(dd.get("today", 0)), 0, LESSONS_PER_DAY),
		"taken": maxi(0, int(dd.get("taken", 0))), "spent_cp": maxi(0, int(dd.get("spent_cp", 0)))}
	return {"ok": true, "error": ""}
