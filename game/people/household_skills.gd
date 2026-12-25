class_name HouseholdSkills
extends RefCounted
## Skills follow the household (spec ledger A120, GAPS G-44; cloud WE, docs/cloud/we/house.md): what somebody is good at
## comes from the house they grew up in, how rich the country is in what that house worked with, whether they still live
## by it, and their years. Pure and closed form (rule P8): the same person is always the same, nothing is kept.
## The household rule itself is HardshipImprint.derive_household_skills; this gives it trades, levels on the skill trees'
## own scale (SkillBook) and a lesson's worth. Data: data/progression/household_trades.json.

const DATA_REL := "progression/household_trades.json"

static var _doc := {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_doc = raw as Dictionary if raw is Dictionary else {}
	return _doc


## The trade somebody's own work is ("" none that is taught).
static func trade_of_job(job: String) -> String:
	return String((doc().get("jobs", {}) as Dictionary).get(job, ""))


## The trade of the house `key` grew up in: written for the named, else the work of those they live with (`home_jobs`,
## the first by name that is a trade), else their own.
static func raised_in(key: String, job: String, home_jobs: Array = []) -> String:
	var named: Dictionary = doc().get("raised", {})
	if named.has(key):
		return String(named[key])
	var js := home_jobs.duplicate()
	js.sort()
	for j_v: Variant in js:
		var t := trade_of_job(String(j_v))
		if t != "":
			return t
	return trade_of_job(job)


## {skill id: level} of a person: {raised, job, age, yield_bp {good: bp}}.
static func levels(person: Dictionary) -> Dictionary:
	var d := doc()
	var raised := String(person.get("raised", ""))
	var now := trade_of_job(String(person.get("job", "")))
	var mult := float((d.get("age_mult", {}) as Dictionary).get(String(person.get("age", "adult")), 1.0))
	var out := {}
	var house := _nudges(raised, person.get("yield_bp", {}) as Dictionary)
	for s: String in house:
		if int(house[s]) > 0:
			out[s] = float(d.get("raised_base", 0)) + float(house[s]) * float(d.get("raised_step", 0))
	var own := _nudges(now, person.get("yield_bp", {}) as Dictionary)
	for s: String in own:                       # what they live by now, whoever raised them
		out[s] = float(out.get(s, 0.0)) + float(d.get("worked", 0)) * float(own[s]) / 8.0
	for s: String in out.keys():
		out[s] = clampi(roundi(float(out[s]) * mult), 0, int(d.get("max_level", 70)))
	return out


static func _nudges(trade: String, yield_bp: Dictionary) -> Dictionary:
	var t: Dictionary = (doc().get("trades", {}) as Dictionary).get(trade, {})
	if t.is_empty():
		return {}
	return HardshipImprint.derive_household_skills(String(t["good"]), yield_bp, {"household_skill_nudges": {String(t["good"]): t["skills"]}})


## The skill they are best at: {skill, level}, {} none. Ties go by name.
static func best(lv: Dictionary) -> Dictionary:
	var ks := lv.keys()
	ks.sort()
	var out := {}
	for k: String in ks:
		if out.is_empty() or int(lv[k]) > int(out["level"]):
			out = {"skill": k, "level": int(lv[k])}
	return out


## An hour shown by somebody at `teacher_level` to somebody at `own`: {ok, raw_xp, price_cp}. The better the teacher,
## the more an hour gives, and the more it costs.
static func lesson_worth(teacher_level: int, own: int) -> Dictionary:
	var l: Dictionary = doc().get("lesson", {})
	return {"ok": teacher_level - own >= int(l.get("min_lead", 1)),
		"raw_xp": minf(float(l.get("raw_xp_max", 0.0)), float(l.get("raw_xp_per_level", 0.0)) * float(teacher_level)),
		"price_cp": int(l.get("price_base_cp", 0)) + int(l.get("price_per_level_cp", 0)) * teacher_level}
