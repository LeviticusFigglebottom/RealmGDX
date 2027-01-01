class_name SkillBook
extends RefCounted
## Cloud SK: skill trees. The one owner of a person's attributes, focus, skill levels and chosen perks.
## All rules and every perk are data (`data/progression/skill_trees/`, one file per skill, mod-able through DataPacks);
## names and words are the theme's (`data/themes/<theme>/progression/skill_trees/`, fantasy as the fallback).
##
## Shape (docs/cloud/sk/DESIGN.md):
##   six attributes, each over three or four skills; a skill rises by doing (`use(slot, source)`), at a rate set by
##   its attribute and focus, toward a learning limit set by the same two (the mean the skill settles at; past it
##   learning stops, near it learning slows: the loop back). Every `tier_step` levels a tier opens with a choice
##   between two perks; a choice is kept until a teacher unpicks it (`unchoose`, with a cost the caller charges).
##   Perks are effects on named keys (`fx`), each key bounded by its registry entry (min, max), so no build runs away.
##   Character level comes from all the skill XP earned; each level gives focus, every few levels an attribute point.
##
## Per player slot; no singletons, no RNG, no clock: callers pass what happened. A GameSession subsystem
## ("skill_book", PLYR chunk, per slot). Companions and notables get a pure-function tree (`npc_tree`, rule P8).

const SUB_NAME := "skill_book"
const SCHEMA_VERSION := 1
const DATA_DIR := "progression/skill_trees"
const RULES_REL := "progression/skill_trees/rules.json"
const THEME_DIR := "progression/skill_trees"
const FALLBACK_THEME := "fantasy"  # theme-lint: ok (default theme id, as DataPacks.DEFAULT_THEME)

signal skill_rose(slot: int, skill_id: String, level: int)
signal tier_opened(slot: int, skill_id: String, tier: int)
signal perk_chosen(slot: int, skill_id: String, tier: int, perk_id: String)
signal points_gained(slot: int, kind: String, count: int)
signal used(slot: int, source_id: String)      # a doing the trees know, whatever it taught (ValleySchools: a teacher's drill)

var rules: Dictionary = {}
var attributes: Array = []                 # [{id, skills:[...]}] in order
var skills: Dictionary = {}                # id -> {id, attribute, kind, ...}
var skill_order: Array[String] = []
var perks: Dictionary = {}                 # id -> {id, skill, tier, side, effects:[{key, value, scope}]}
var perk_pairs: Dictionary = {}            # "skill:tier" -> [a_id, b_id]
var sources: Dictionary = {}               # id -> {skill, xp}
var steps: Dictionary = {}                 # skill -> {key, value, ..}: what a teacher of the country shows (progression/schools.json)
var effect_keys: Dictionary = {}           # key -> {op: add|mul, min, max, consumer, scopes}
var words: Dictionary = {}                 # theme words: {attributes, skills, perks, lines}
var rate_mult := 1.0                       # setting: how fast skills rise (progression.skill_speed)
var cap_mult := 1.0                        # setting: how far the learning limit reaches (progression.limit_scale)
var pace_mult := 1.0                       # setting: how far apart the perk tiers stand (player.perk_pace; 2 = twice as far)
var skill_mult: Dictionary = {}            # skill id -> times its rate (magic.learning_speed on the two skills of magic)
var loaded := false
var load_error := ""

var _slots: Dictionary = {}                # slot -> state (see _blank)


# ------------------------------------------------------------------ data

## Reads the rules (`progression/skill_trees/rules.json`) and one file per skill (`progression/skill_trees/<id>.json`,
## each with its sources, effect keys and perks) and the theme's words. `data` may be one merged Dictionary
## {rules, attributes, skills:[...], sources, effect_keys, perks:[...]} (tests, tools); `theme_words` likewise.
func load_data(data: Variant = null, theme_words: Variant = null) -> bool:
	var d: Variant = data if data != null else _read_files()
	if not (d is Dictionary):
		load_error = "missing %s" % RULES_REL
		return false
	var dd: Dictionary = d
	rules = (dd.get("rules", {}) as Dictionary).duplicate(true)
	attributes = (dd.get("attributes", []) as Array).duplicate(true)
	effect_keys = (dd.get("effect_keys", {}) as Dictionary).duplicate(true)
	sources = (dd.get("sources", {}) as Dictionary).duplicate(true)
	steps = (dd.get("steps", {}) as Dictionary).duplicate(true)
	_fx_kept.clear()
	skills.clear()
	skill_order.clear()
	for s_v: Variant in dd.get("skills", []):
		var s: Dictionary = s_v
		skills[String(s["id"])] = s.duplicate(true)
		skill_order.append(String(s["id"]))
	perks.clear()
	perk_pairs.clear()
	for p_v: Variant in dd.get("perks", []):
		var p: Dictionary = p_v
		var pid := String(p["id"])
		perks[pid] = p.duplicate(true)
		var k := "%s:%d" % [String(p["skill"]), int(p["tier"])]
		if not perk_pairs.has(k):
			perk_pairs[k] = ["", ""]
		(perk_pairs[k] as Array)[0 if String(p.get("side", "a")) == "a" else 1] = pid
	words = _load_words(theme_words)
	loaded = true
	load_error = ""
	return true


## Every skill named by the rules' attributes, from its own file, merged into one Dictionary.
static func _read_files() -> Variant:
	var r: Variant = DataPacks.load_json(RULES_REL)
	if not (r is Dictionary):
		return null
	var rd: Dictionary = r
	var out := {"rules": rd.get("rules", {}), "attributes": rd.get("attributes", []), "skills": [], "sources": {},
		"effect_keys": (rd.get("effect_keys", {}) as Dictionary).duplicate(true), "perks": []}
	var sch: Variant = DataPacks.load_json(TownSchools.REL)
	out["steps"] = (sch as Dictionary).get("steps", {}) if sch is Dictionary else {}
	for a_v: Variant in rd.get("attributes", []):
		for s_v: Variant in (a_v as Dictionary).get("skills", []):
			var f: Variant = DataPacks.load_json("%s/%s.json" % [DATA_DIR, String(s_v)])
			if not (f is Dictionary):
				continue
			var fd: Dictionary = f
			var sk: Dictionary = (fd.get("skill", {}) as Dictionary).duplicate(true)
			sk["id"] = String(s_v)
			sk["attribute"] = String((a_v as Dictionary)["id"])
			(out["skills"] as Array).append(sk)
			(out["sources"] as Dictionary).merge(fd.get("sources", {}) as Dictionary, true)
			(out["effect_keys"] as Dictionary).merge(fd.get("effect_keys", {}) as Dictionary, true)
			for p_v: Variant in fd.get("perks", []):
				var p: Dictionary = (p_v as Dictionary).duplicate(true)
				p["skill"] = String(s_v)
				(out["perks"] as Array).append(p)
	return out


static func _merge_words(base: Dictionary, over: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for sect: Variant in over:
		if over[sect] is Dictionary and out.get(sect) is Dictionary:
			for k: Variant in over[sect]:
				var ov: Variant = (over[sect] as Dictionary)[k]
				var cur: Variant = (out[sect] as Dictionary).get(k)
				if ov is Dictionary and cur is Dictionary:
					var m := (cur as Dictionary).duplicate()
					m.merge(ov as Dictionary, true)
					(out[sect] as Dictionary)[k] = m
				else:
					(out[sect] as Dictionary)[k] = ov
		else:
			out[sect] = over[sect]
	return out


## Words of one theme: its rules file (attributes, lines) and one file per skill ({skill:{name, doc, work}, perks:{}}),
## folded into {attributes, skills, perks, lines}.
static func _theme_words(theme: String, skill_ids: Array) -> Dictionary:
	var out := {"attributes": {}, "skills": {}, "perks": {}, "lines": {}}
	var base: Variant = DataPacks.load_json("themes/%s/%s/rules.json" % [theme, THEME_DIR])
	if base is Dictionary:
		out = _merge_words(out, base as Dictionary)
	for s_v: Variant in skill_ids:
		var f: Variant = DataPacks.load_json("themes/%s/%s/%s.json" % [theme, THEME_DIR, String(s_v)])
		if f is Dictionary:
			var fd: Dictionary = f
			var one := {"skills": {String(s_v): fd.get("skill", {})}, "perks": fd.get("perks", {}), "lines": fd.get("lines", {})}
			out = _merge_words(out, one)
	return out


func _load_words(theme_words: Variant) -> Dictionary:
	if theme_words is Dictionary:
		return theme_words
	var out := _theme_words(FALLBACK_THEME, skill_order)
	var active := DataPacks.active_theme()
	if active != FALLBACK_THEME:
		out = _merge_words(out, _theme_words(active, skill_order))
	return out


## Settings: {skill_speed (0.25..4: player.skill_rate), limit_scale (0.5..1.5), perk_pace (0.5..2: player.perk_pace)}.
func configure(opts: Dictionary) -> void:
	rate_mult = clampf(float(opts.get("skill_speed", rate_mult)), 0.25, 4.0)
	cap_mult = clampf(float(opts.get("limit_scale", cap_mult)), 0.5, 1.5)
	pace_mult = clampf(float(opts.get("perk_pace", pace_mult)), 0.5, 2.0)


func _r(path: String, fallback: Variant) -> Variant:
	var cur: Variant = rules
	for part: String in path.split("."):
		if not (cur is Dictionary) or not (cur as Dictionary).has(part):
			return fallback
		cur = (cur as Dictionary)[part]
	return cur


## Levels between two perk tiers, under the journey's perk pace. A choice already made stays made when it changes.
func tier_step() -> int:
	return maxi(1, int(round(float(_r("tier_step", 25)) * pace_mult)))


func tier_count() -> int:
	return int(_r("tiers", 10))


func level_cap() -> int:
	return int(_r("level_cap", 300))


func attribute_of(skill_id: String) -> String:
	return String((skills.get(skill_id, {}) as Dictionary).get("attribute", ""))


func attribute_ids() -> Array[String]:
	var out: Array[String] = []
	for a: Variant in attributes:
		out.append(String((a as Dictionary)["id"]))
	return out


# ------------------------------------------------------------------ words

func word(section: String, id: String, field: String = "name") -> String:
	var sect: Variant = words.get(section, {})
	var e: Variant = (sect as Dictionary).get(id) if sect is Dictionary else null
	if e is Dictionary:
		return String((e as Dictionary).get(field, id if field == "name" else ""))
	if e is String and field == "name":
		return String(e)
	return id if field == "name" else ""


func line(id: String) -> String:
	return String((words.get("lines", {}) as Dictionary).get(id, id))


# ------------------------------------------------------------------ slots

func _blank() -> Dictionary:
	var st := {"attrs": {}, "focus": {}, "xp": {}, "level": {}, "chosen": {}, "free_attr": 0, "free_focus": 0,
		"total_xp": 0.0, "char_level": 1, "unpicks": 0, "practice": {}, "seeded": false, "log": [], "read": []}
	for a: String in attribute_ids():
		st["attrs"][a] = int(_r("attr_start", 2))
	for s: String in skill_order:
		st["focus"][s] = 0
		st["xp"][s] = 0.0
		st["level"][s] = 0
		st["chosen"][s] = {}
	return st


func register_slot(slot: int, opts: Dictionary = {}) -> void:
	if not loaded:
		load_data()
	if not _slots.has(slot):
		_slots[slot] = _blank()
	if not opts.is_empty():
		seed_slot(slot, opts)


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func unregister_slot(slot: int) -> void:
	_slots.erase(slot)


func state(slot: int) -> Dictionary:
	return _slots.get(slot, {})


## Starting tree for a class, a ready-made character or a taken-over person:
## {attrs:{id:n}, focus:{skill:n}, levels:{skill:n}, choices:{skill:{tier:"a"|"b"}}}. Levels are set (with their XP),
## choices are made only for tiers the level has opened. Does not count toward character level (a background, not
## earned XP).
func seed_slot(slot: int, opts: Dictionary) -> void:
	if not _slots.has(slot):
		_slots[slot] = _blank()
	var st: Dictionary = _slots[slot]
	for a: Variant in (opts.get("attrs", {}) as Dictionary):
		if (st["attrs"] as Dictionary).has(String(a)):
			st["attrs"][String(a)] = clampi(int(opts["attrs"][a]), 1, int(_r("attr_max", 10)))
	for s: Variant in (opts.get("focus", {}) as Dictionary):
		if skills.has(String(s)):
			st["focus"][String(s)] = clampi(int(opts["focus"][s]), 0, int(_r("focus_max", 5)))
	for s: Variant in (opts.get("levels", {}) as Dictionary):
		if skills.has(String(s)):
			var lv := clampi(int(opts["levels"][s]), 0, level_cap())
			st["level"][String(s)] = lv
			st["xp"][String(s)] = float(total_xp_for(lv))
	for s: Variant in (opts.get("choices", {}) as Dictionary):
		var ch: Variant = opts["choices"][s]
		if ch is Dictionary:
			for t: Variant in ch:
				choose(slot, String(s), int(t), String((ch as Dictionary)[t]))


# ------------------------------------------------------------------ what changed and why (bounded, saved)

const LOG_MAX := 16
const TAUGHT_MAX := 32        # names kept of a day's teachers, whatever a save says


## Appends {kind, skill, value, why} to the slot's recent changes (newest last, at most LOG_MAX).
func note(slot: int, kind: String, skill_id: String, value: Variant, why: String) -> void:
	if not _slots.has(slot):
		return
	var lg: Array = _slots[slot].get("log", [])
	lg.append({"kind": kind, "skill": skill_id, "value": value, "why": why})
	while lg.size() > LOG_MAX:
		lg.remove_at(0)
	_slots[slot]["log"] = lg


func recent(slot: int) -> Array:
	return (state(slot).get("log", []) as Array).duplicate(true)


# ------------------------------------------------------------------ the curves

## XP from level L to L+1: base + per_level x L + per_level2 x L x L (rounded down).
func xp_step(level: int) -> int:
	return int(float(_r("xp_step.base", 30)) + float(_r("xp_step.per_level", 3)) * level + float(_r("xp_step.per_level2", 0.0)) * level * level)


func total_xp_for(level: int) -> int:
	var n := float(level)
	var base := float(_r("xp_step.base", 30))
	var per := float(_r("xp_step.per_level", 3))
	var per2 := float(_r("xp_step.per_level2", 0.0))
	return int(base * n + per * n * (n - 1.0) / 2.0 + per2 * (n - 1.0) * n * (2.0 * n - 1.0) / 6.0)


func level_for_xp(xp: float) -> int:
	var lv := 0
	while lv < level_cap() and float(total_xp_for(lv + 1)) <= xp + 0.0001:
		lv += 1
	return lv


func attr(slot: int, attr_id: String) -> int:
	return int((state(slot).get("attrs", {}) as Dictionary).get(attr_id, int(_r("attr_start", 2))))


func focus(slot: int, skill_id: String) -> int:
	return int((state(slot).get("focus", {}) as Dictionary).get(skill_id, 0))


func level(slot: int, skill_id: String) -> int:
	return int((state(slot).get("level", {}) as Dictionary).get(skill_id, 0))


func xp(slot: int, skill_id: String) -> float:
	return float((state(slot).get("xp", {}) as Dictionary).get(skill_id, 0.0))


## The learning limit: how far this skill can go with its attribute and focus as they are now (the mean it settles at).
func limit(slot: int, skill_id: String) -> int:
	var a := attr(slot, attribute_of(skill_id))
	var f := focus(slot, skill_id)
	var raw := float(_r("limit.base", 25)) + float(_r("limit.per_attr", 20)) * a + float(_r("limit.per_focus", 30)) * f
	return clampi(int(round(raw * cap_mult)), 0, mini(level_cap(), int(_r("limit.cap", 300))))


## The learning rate multiplier: attribute and focus speed it, the limit slows it (taper band) and stops it.
func rate(slot: int, skill_id: String) -> float:
	var a := attr(slot, attribute_of(skill_id))
	var f := focus(slot, skill_id)
	var base := (float(_r("rate.base", 0.4)) + float(_r("rate.per_attr", 0.2)) * a) * (1.0 + float(_r("rate.per_focus", 0.4)) * f)
	var room := limit(slot, skill_id) - level(slot, skill_id)
	if room <= 0:
		return 0.0
	# A novice learns fast: the first tier comes within the first hour or so of doing the thing (fun first).
	if level(slot, skill_id) < int(_r("rate.novice_level", 0)):
		base *= float(_r("rate.novice_mult", 1.0))
	var band := float(_r("rate.taper_band", 10))
	var taper := clampf(float(room) / band, float(_r("rate.taper_floor", 0.1)), 1.0) if band > 0.0 else 1.0
	return base * taper * rate_mult * float(skill_mult.get(skill_id, 1.0))


# ------------------------------------------------------------------ learning by doing

## A named use (data `sources`): `amount` scales its XP (a sale's value, metres ridden...). Returns practise's result.
func use(slot: int, source_id: String, amount: float = 1.0) -> Dictionary:
	if not sources.has(source_id):
		return {"ok": false, "reason": "unknown_source", "source": source_id}
	var src: Dictionary = sources[source_id]
	var skill_id := String(src.get("skill", ""))
	var raw := float(src.get("xp", 0.0)) * maxf(0.0, amount)
	var cap_amt := float(src.get("max_per_use", 0.0))
	if cap_amt > 0.0:
		raw = minf(raw, cap_amt)
	var out := practise(slot, skill_id, raw, source_id)
	used.emit(slot, source_id)
	return out


## Raw practice XP into a skill; returns {ok, skill, gained, level_before, level, tiers_opened, at_limit}.
func practise(slot: int, skill_id: String, raw_xp: float, source_id: String = "") -> Dictionary:
	if not _slots.has(slot) or not skills.has(skill_id):
		return {"ok": false, "reason": "unknown", "skill": skill_id}
	var st: Dictionary = _slots[slot]
	var before := level(slot, skill_id)
	var r := rate(slot, skill_id)
	var gained := maxf(0.0, raw_xp) * r
	var out := {"ok": true, "skill": skill_id, "source": source_id, "gained": gained, "level_before": before,
		"level": before, "tiers_opened": [], "at_limit": r <= 0.0}
	if gained <= 0.0:
		return out
	# A level is never passed beyond the limit in one gulp.
	var lim_xp := float(total_xp_for(limit(slot, skill_id)))
	var new_xp := minf(xp(slot, skill_id) + gained, maxf(lim_xp, xp(slot, skill_id)))
	gained = new_xp - xp(slot, skill_id)
	st["xp"][skill_id] = new_xp
	out["gained"] = gained
	var now := level_for_xp(new_xp)
	st["level"][skill_id] = now
	out["level"] = now
	if source_id != "":
		var pr: Dictionary = st["practice"]
		pr[source_id] = float(pr.get(source_id, 0.0)) + gained
	_add_character_xp(slot, gained)
	if now > before:
		note(slot, "level", skill_id, now, source_id)
		skill_rose.emit(slot, skill_id, now)
		for t in range(before / tier_step() + 1, now / tier_step() + 1):
			if t >= 1 and t <= tier_count():
				(out["tiers_opened"] as Array).append(t)
				tier_opened.emit(slot, skill_id, t)
	return out


func _add_character_xp(slot: int, gained: float) -> void:
	var st: Dictionary = _slots[slot]
	st["total_xp"] = float(st["total_xp"]) + gained
	var was := int(st["char_level"])
	var now := char_level_for(float(st["total_xp"]))
	if now <= was:
		return
	st["char_level"] = now
	var gained_levels := now - was
	var focus_pts := gained_levels * int(_r("char_level.focus_per_level", 1))
	st["free_focus"] = int(st["free_focus"]) + focus_pts
	note(slot, "char_level", "", now, "")
	points_gained.emit(slot, "focus", focus_pts)
	var every := maxi(1, int(_r("char_level.attr_every", 3)))
	var attr_pts := now / every - was / every
	if attr_pts > 0:
		st["free_attr"] = int(st["free_attr"]) + attr_pts
		points_gained.emit(slot, "attr", attr_pts)


func char_level_for(total: float) -> int:
	var base := float(_r("char_level.xp_base", 600))
	var per := float(_r("char_level.xp_per_level", 200))
	var lv := 1
	var need := base
	var acc := 0.0
	while lv < int(_r("char_level.max", 60)) and total >= acc + need:
		acc += need
		lv += 1
		need = base + per * (lv - 1)
	return lv


func char_level(slot: int) -> int:
	return int(state(slot).get("char_level", 1))


## XP still wanted for the next character level.
func char_xp_to_next(slot: int) -> float:
	var total := float(state(slot).get("total_xp", 0.0))
	var base := float(_r("char_level.xp_base", 600))
	var per := float(_r("char_level.xp_per_level", 200))
	var acc := 0.0
	for lv in range(1, char_level(slot)):
		acc += base + per * (lv - 1)
	return maxf(0.0, acc + base + per * (char_level(slot) - 1) - total)


func free_points(slot: int) -> Dictionary:
	var st := state(slot)
	return {"attr": int(st.get("free_attr", 0)), "focus": int(st.get("free_focus", 0))}


## Spends an attribute point: {ok, reason, attr, value}.
func raise_attribute(slot: int, attr_id: String) -> Dictionary:
	if not _slots.has(slot) or not attribute_ids().has(attr_id):
		return {"ok": false, "reason": "unknown"}
	var st: Dictionary = _slots[slot]
	if int(st["free_attr"]) <= 0:
		return {"ok": false, "reason": "no_points"}
	if attr(slot, attr_id) >= int(_r("attr_max", 10)):
		return {"ok": false, "reason": "max"}
	st["free_attr"] = int(st["free_attr"]) - 1
	st["attrs"][attr_id] = attr(slot, attr_id) + 1
	return {"ok": true, "reason": "", "attr": attr_id, "value": attr(slot, attr_id)}


## Spends a focus point: {ok, reason, skill, value}.
func add_focus(slot: int, skill_id: String) -> Dictionary:
	if not _slots.has(slot) or not skills.has(skill_id):
		return {"ok": false, "reason": "unknown"}
	var st: Dictionary = _slots[slot]
	if int(st["free_focus"]) <= 0:
		return {"ok": false, "reason": "no_points"}
	if focus(slot, skill_id) >= int(_r("focus_max", 5)):
		return {"ok": false, "reason": "max"}
	st["free_focus"] = int(st["free_focus"]) - 1
	st["focus"][skill_id] = focus(slot, skill_id) + 1
	return {"ok": true, "reason": "", "skill": skill_id, "value": focus(slot, skill_id)}


# ------------------------------------------------------------------ perks

func pair(skill_id: String, tier: int) -> Array:
	return perk_pairs.get("%s:%d" % [skill_id, tier], ["", ""])


func chosen(slot: int, skill_id: String, tier: int) -> String:
	var ch: Variant = (state(slot).get("chosen", {}) as Dictionary).get(skill_id, {})
	return String((ch as Dictionary).get(str(tier), "")) if ch is Dictionary else ""


## Tiers opened by level and not yet chosen: [{skill, tier, a, b}], skills in data order, lowest tier first.
func pending(slot: int) -> Array:
	var out: Array = []
	if not _slots.has(slot):
		return out
	for s: String in skill_order:
		var open := mini(tier_count(), level(slot, s) / tier_step())
		for t in range(1, open + 1):
			var pr := pair(s, t)
			if chosen(slot, s, t) == "" and String(pr[0]) != "":
				out.append({"skill": s, "tier": t, "a": String(pr[0]), "b": String(pr[1])})
	return out


## Chooses side "a" or "b" (or a perk id) at an opened tier: {ok, reason, perk}. A made choice stays until unchosen.
func choose(slot: int, skill_id: String, tier: int, side_or_id: String) -> Dictionary:
	if not _slots.has(slot) or not skills.has(skill_id):
		return {"ok": false, "reason": "unknown"}
	var pr := pair(skill_id, tier)
	var pid := side_or_id
	if side_or_id == "a":
		pid = String(pr[0])
	elif side_or_id == "b":
		pid = String(pr[1])
	if pid == "" or not pr.has(pid):
		return {"ok": false, "reason": "not_in_pair"}
	if level(slot, skill_id) < tier * tier_step():
		return {"ok": false, "reason": "locked"}
	if chosen(slot, skill_id, tier) != "":
		return {"ok": false, "reason": "already_chosen", "perk": chosen(slot, skill_id, tier)}
	(_slots[slot]["chosen"][skill_id] as Dictionary)[str(tier)] = pid
	note(slot, "chosen", skill_id, pid, "tier %d" % tier)
	perk_chosen.emit(slot, skill_id, tier, pid)
	return {"ok": true, "reason": "", "perk": pid}


## Unpicks a tier's choice so it can be chosen again (a teacher's retraining; the caller charges the cost).
func unchoose(slot: int, skill_id: String, tier: int) -> Dictionary:
	var was := chosen(slot, skill_id, tier)
	if was == "":
		return {"ok": false, "reason": "nothing_chosen"}
	(_slots[slot]["chosen"][skill_id] as Dictionary).erase(str(tier))
	_slots[slot]["unpicks"] = int(_slots[slot].get("unpicks", 0)) + 1
	note(slot, "unpicked", skill_id, was, "tier %d" % tier)
	return {"ok": true, "reason": "", "perk": was}


func has_perk(slot: int, perk_id: String) -> bool:
	var p: Dictionary = perks.get(perk_id, {})
	return not p.is_empty() and chosen(slot, String(p["skill"]), int(p["tier"])) == perk_id


func chosen_perks(slot: int) -> Array[String]:
	var out: Array[String] = []
	for s: String in skill_order:
		for t in range(1, tier_count() + 1):
			var c := chosen(slot, s, t)
			if c != "":
				out.append(c)
	return out


# ------------------------------------------------------------------ effects (what perks do)

func key_identity(key: String) -> float:
	return 1.0 if String((effect_keys.get(key, {}) as Dictionary).get("op", "add")) == "mul" else 0.0


## The value of effect `key` for `slot` at `scope` ("self", "party", "band", "town"): adds summed or multipliers
## multiplied over the slot's chosen perks, then clamped to the key's registry bounds. Identity (0 or 1) if none.
## Kept until the slot's choices are others (their hash): the saddle asks every step, others every frame, and
## going through every perk of every skill was up to 0.4 ms an answer (6 us kept).
func fx(slot: int, key: String, scope: String = "self") -> float:
	if not _slots.has(slot) or not effect_keys.has(key):
		return key_identity(key)
	var now := fx_sign(slot)
	var memo: Array = _fx_kept.get(slot, [])
	if memo.is_empty() or int(memo[0]) != now:
		memo = [now, {}]
		_fx_kept[slot] = memo
	var kept: Dictionary = memo[1]
	var k := key + "|" + scope
	if not kept.has(k):
		kept[k] = fx_now(slot, key, scope)
	return kept[k]


## What the answers of `fx` hang on: his choices, and the steps he was shown.
func fx_sign(slot: int) -> int:
	return (_slots[slot]["chosen"] as Dictionary).hash() * 31 + (_slots[slot].get("steps", []) as Array).hash()


var _fx_kept := {}                         # slot -> [hash of its choices and steps, {"key|scope": value}]


## `fx` worked out from the slot's perks and the steps its teachers showed it.
func fx_now(slot: int, key: String, scope: String = "self") -> float:
	var reg: Dictionary = effect_keys.get(key, {})
	var mul := String(reg.get("op", "add")) == "mul"
	var v := 1.0 if mul else 0.0
	for pid: String in chosen_perks(slot):
		for e_v: Variant in (perks[pid] as Dictionary).get("effects", []):
			var e: Dictionary = e_v
			if String(e.get("key", "")) != key or String(e.get("scope", "self")) != scope:
				continue
			v = v * float(e["value"]) if mul else v + float(e["value"])
	for s: String in (_slots[slot].get("steps", []) if scope == "self" else []):
		var sr: Dictionary = steps.get(s, {})
		if String(sr.get("key", "")) == key:
			v = v * float(sr["value"]) if mul else v + float(sr["value"])
	return clampf(v, float(reg.get("min", -INF)), float(reg.get("max", INF)))


## True when choosing `pid` now would change nothing: everything it carries stands at its bound already.
func adds_nothing(slot: int, pid: String) -> bool:
	var p: Dictionary = perks.get(pid, {})
	if p.is_empty() or not _slots.has(slot) or String(p.get("legacy", "")) != "":
		return false
	for e: Dictionary in p.get("effects", []):
		var key := String(e["key"])
		var reg: Dictionary = effect_keys.get(key, {})
		var now := fx(slot, key, String(e.get("scope", "self")))
		var then := now * float(e["value"]) if String(reg.get("op", "add")) == "mul" else now + float(e["value"])
		if not is_equal_approx(clampf(then, float(reg.get("min", -INF)), float(reg.get("max", INF))), now):
			return false
	return true


## What a perk not yet chosen says of itself on a card or a page: its doc, and that it would add nothing where so.
func perk_doc(slot: int, pid: String) -> String:
	var doc := word("perks", pid, "doc")
	return doc + "\n" + line("adds_nothing") if adds_nothing(slot, pid) else doc


## True when any chosen perk carries `key` at `scope` (for on/off effects).
func fx_on(slot: int, key: String, scope: String = "self") -> bool:
	return fx(slot, key, scope) != key_identity(key)


# ------------------------------------------------------------------ companions and notables (rule P8: cheap)

## A pure function: a person's tree from an archetype (data `archetypes`), a level hint and a stable id. No state.
## {levels:{skill:n}, perks:[ids]}; choices alternate by the id's parity per skill so two smiths differ.
func npc_tree(archetype: String, level_hint: int, person_id: int) -> Dictionary:
	var arch: Dictionary = (_r("archetypes", {}) as Dictionary).get(archetype, {})
	var levels := {}
	var chosen_ids: Array[String] = []
	for s_v: Variant in (arch.get("skills", {}) as Dictionary):
		var s := String(s_v)
		if not skills.has(s):
			continue
		var w := float((arch["skills"] as Dictionary)[s_v])
		var lv := clampi(int(round(level_hint * w)), 0, level_cap())
		levels[s] = lv
		var lean := String(arch.get("lean", ""))
		for t in range(1, mini(tier_count(), lv / tier_step()) + 1):
			var pr := pair(s, t)
			if String(pr[0]) == "":
				continue
			var side := 0 if lean == "a" else 1 if lean == "b" else ((person_id + t + s.length()) & 1)
			chosen_ids.append(String(pr[side]))
	return {"archetype": archetype, "levels": levels, "perks": chosen_ids}


## Sum / product of `key` at `scope` over an npc tree's perks, bounded as fx.
func npc_fx(tree: Dictionary, key: String, scope: String = "self") -> float:
	var reg: Dictionary = effect_keys.get(key, {})
	if reg.is_empty():
		return key_identity(key)
	var mul := String(reg.get("op", "add")) == "mul"
	var v := 1.0 if mul else 0.0
	for pid_v: Variant in tree.get("perks", []):
		for e_v: Variant in (perks.get(String(pid_v), {}) as Dictionary).get("effects", []):
			var e: Dictionary = e_v
			if String(e.get("key", "")) == key and String(e.get("scope", "self")) == scope:
				v = v * float(e["value"]) if mul else v + float(e["value"])
	return clampf(v, float(reg.get("min", -INF)), float(reg.get("max", INF)))


# ------------------------------------------------------------------ saves (GameSession subsystem, PLYR per slot)

func save_chunk_tag() -> String:
	return "PLYR"


func save_chunk_scope() -> String:
	return "slot"


func on_join_slot(slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	register_slot(slot)


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not _slots.has(slot):
		return {}
	var out: Dictionary = (_slots[slot] as Dictionary).duplicate(true)
	out["schema_version"] = SCHEMA_VERSION
	return out


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PLYR.skill_book needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PLYR[%d].skill_book is not a Dictionary" % s}
	var dd: Dictionary = d
	if dd.is_empty():
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "PLYR[%d].skill_book: bad schema" % s}
	if not loaded:
		load_data()
	# Rebuild from a blank slot so new skills and attributes from data appear and unknown ones are dropped.
	var st := _blank()
	for a: Variant in (dd.get("attrs", {}) as Dictionary):
		if (st["attrs"] as Dictionary).has(String(a)):
			st["attrs"][String(a)] = clampi(int(dd["attrs"][a]), 1, int(_r("attr_max", 10)))
	for s_id: String in skill_order:
		st["focus"][s_id] = clampi(int((dd.get("focus", {}) as Dictionary).get(s_id, 0)), 0, int(_r("focus_max", 5)))
		var x := maxf(0.0, float((dd.get("xp", {}) as Dictionary).get(s_id, 0.0)))
		st["xp"][s_id] = x
		st["level"][s_id] = level_for_xp(x)
		var ch: Variant = (dd.get("chosen", {}) as Dictionary).get(s_id, {})
		if ch is Dictionary:
			for t: Variant in ch:
				var pid := String((ch as Dictionary)[t])
				if perks.has(pid) and String(perks[pid]["skill"]) == s_id and int(perks[pid]["tier"]) == int(t):
					(st["chosen"][s_id] as Dictionary)[str(int(t))] = pid
	st["free_attr"] = maxi(0, int(dd.get("free_attr", 0)))
	st["free_focus"] = maxi(0, int(dd.get("free_focus", 0)))
	st["total_xp"] = maxf(0.0, float(dd.get("total_xp", 0.0)))
	st["char_level"] = maxi(1, int(dd.get("char_level", 1)))
	st["unpicks"] = maxi(0, int(dd.get("unpicks", 0)))
	st["seeded"] = bool(dd.get("seeded", true))
	if dd.has("offered_rest"):
		st["offered_rest"] = maxi(0, int(dd["offered_rest"]))
	var lg: Array = []
	for e_v: Variant in (dd.get("log", []) if dd.get("log") is Array else []):
		if e_v is Dictionary:
			var e: Dictionary = e_v
			var k := String(e.get("kind", ""))
			var val: Variant = int(e.get("value", 0)) if k in ["level", "char_level"] else String(e.get("value", ""))
			lg.append({"kind": k, "skill": String(e.get("skill", "")), "value": val, "why": String(e.get("why", ""))})
	st["log"] = lg.slice(maxi(0, lg.size() - LOG_MAX))
	var rd: Array = []
	for b_v: Variant in (dd.get("read", []) if dd.get("read") is Array else []):
		rd.append(String(b_v))
	st["read"] = rd
	var tg: Variant = dd.get("taught")       # only once a teacher was paid: older saves keep their bytes
	if tg is Dictionary and (tg as Dictionary).get("by") is Array:
		var by: Array = []
		for k_v: Variant in (tg["by"] as Array).slice(0, TAUGHT_MAX):
			by.append(String(k_v))
		st["taught"] = {"day": int((tg as Dictionary).get("day", 0)), "by": by}
	TownSchools.kept(dd, st, steps)          # only once a teacher of the country was asked: older saves keep their bytes
	var pr := {}
	for k: Variant in (dd.get("practice", {}) if dd.get("practice") is Dictionary else {}):
		pr[String(k)] = float(dd["practice"][k])
	st["practice"] = pr
	_slots[s] = st
	return {"ok": true, "error": ""}


func slot_hash(slot: int) -> String:
	return RealmRng.hash_variant(to_dict(slot)) if _slots.has(slot) else ""


# ------------------------------------------------------------------ GameSession registration

## The session's book (registered on first ask). `p_session`: a ValleySession (duck-typed: its `game_session`).
static func of(p_session: Object) -> SkillBook:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is SkillBook:
		return cur as SkillBook
	var b := SkillBook.new()
	b.load_data()
	gs.register_subsystem(SUB_NAME, b)
	return b


## The tree perk that carries an older model's perk (`legacy` field, e.g. WeaponSkills "blade_25"), or "".
func perk_for_legacy(legacy_id: String) -> String:
	for pid: Variant in perks:
		if String((perks[pid] as Dictionary).get("legacy", "")) == legacy_id:
			return String(pid)
	return ""


## The WeaponSkills gate: a legacy perk counts when the tree chose the perk carrying it.
func legacy_allowed(slot: int, legacy_id: String) -> bool:
	var pid := perk_for_legacy(legacy_id)
	return pid != "" and has_perk(slot, pid)


## Whether the slot's start has been put in the book (a class, a creator, or an older save's levels).
func is_seeded(slot: int) -> bool:
	return bool(state(slot).get("seeded", false))


func mark_seeded(slot: int) -> void:
	if _slots.has(slot):
		_slots[slot]["seeded"] = true


# ------------------------------------------------------------------ other ways to learn: teachers, books, rivals

## Copper a teacher asks to unpick one tier's choice.
func unpick_price(tier: int) -> int:
	return int(_r("unpick.base_cp", 40)) + int(_r("unpick.per_tier_cp", 30)) * maxi(1, tier)


## A teacher's retraining: unpicks the tier's choice and costs a day of practice (XP, never below the tier's level so
## the choice stays open). The caller charges `price_cp`. {ok, reason, perk, price_cp, xp_lost}
func retrain(slot: int, skill_id: String, tier: int) -> Dictionary:
	var was := chosen(slot, skill_id, tier)
	if was == "":
		return {"ok": false, "reason": "nothing_chosen", "price_cp": unpick_price(tier)}
	var floor_xp := float(total_xp_for(tier * tier_step()))
	var have := xp(slot, skill_id)
	var lost := minf(float(_r("unpick.day_xp", 120)), maxf(0.0, have - floor_xp))
	_slots[slot]["xp"][skill_id] = have - lost
	_slots[slot]["level"][skill_id] = level_for_xp(have - lost)
	var res := unchoose(slot, skill_id, tier)
	return {"ok": bool(res["ok"]), "reason": "", "perk": was, "price_cp": unpick_price(tier), "xp_lost": lost}


## A lesson from a teacher who knows the skill to `teacher_level`: `raw_xp` of practice, never past the teacher's level
## (nor the learner's limit). {ok, reason, gained, level} ; reason "outgrown" when the learner is at or past the teacher.
func lesson(slot: int, skill_id: String, teacher_level: int, raw_xp: float) -> Dictionary:
	if not _slots.has(slot) or not skills.has(skill_id):
		return {"ok": false, "reason": "unknown"}
	if level(slot, skill_id) >= teacher_level:
		return {"ok": false, "reason": "outgrown", "level": level(slot, skill_id)}
	var cap_xp := float(total_xp_for(teacher_level))
	var r := rate(slot, skill_id)
	var want := minf(raw_xp * r, cap_xp - xp(slot, skill_id))
	var res := practise(slot, skill_id, want / maxf(r, 0.0001) if r > 0.0 else 0.0, "lesson")
	res["reason"] = "" if float(res.get("gained", 0.0)) > 0.0 else "at_limit"
	return res


## What such a lesson would do, without giving it: {gained, level}. gained 0: nothing more to learn of them now.
func lesson_would(slot: int, skill_id: String, teacher_level: int, raw_xp: float) -> Dictionary:
	var have := xp(slot, skill_id)
	if not _slots.has(slot) or not skills.has(skill_id) or level(slot, skill_id) >= teacher_level:
		return {"gained": 0.0, "level": level(slot, skill_id)}
	var cap := maxf(have, float(total_xp_for(mini(teacher_level, limit(slot, skill_id)))))
	var to := minf(have + raw_xp * rate(slot, skill_id), cap)
	return {"gained": to - have, "level": level_for_xp(to)}


## Who has given this slot a lesson on `day` (the caller's own count of days). Only the last day is kept.
func taught_on(slot: int, day: int) -> Array:
	var t: Dictionary = state(slot).get("taught", {})
	return t["by"] if not t.is_empty() and int(t["day"]) == day else []


func note_taught(slot: int, day: int, who: String) -> void:
	if not _slots.has(slot):
		return
	var by := taught_on(slot, day).duplicate()
	if not by.has(who):
		by.append(who)
	_slots[slot]["taught"] = {"day": day, "by": by}


## Whether a teacher has shown this slot the step of `skill_id`, and the showing itself (for good; once).
func has_step(slot: int, skill_id: String) -> bool:
	return (state(slot).get("steps", []) as Array).has(skill_id)


func give_step(slot: int, skill_id: String) -> bool:
	if not _slots.has(slot) or not steps.has(skill_id) or has_step(slot, skill_id):
		return false
	var got: Array = (_slots[slot].get("steps", []) as Array).duplicate()
	got.append(skill_id)
	_slots[slot]["steps"] = got
	return true


## Whether `slot` would get anything of a book now (data `rules.books`: {id: {skill, xp, attr, min, minutes}}):
## {ok, reason, skill, attr, min, minutes}; reason "" | "unknown" | "read_before" | "too_hard" | "at_limit".
func check_book(slot: int, book_id: String) -> Dictionary:
	var bk_v: Variant = (_r("books", {}) as Dictionary).get(book_id)
	if not (bk_v is Dictionary) or not _slots.has(slot):
		return {"ok": false, "reason": "unknown"}
	var bk: Dictionary = bk_v
	var a := String(bk.get("attr", "lore"))
	var out := {"ok": false, "reason": "", "skill": String(bk["skill"]), "attr": a, "min": int(bk.get("min", 1)), "minutes": int(bk.get("minutes", 0))}
	if (_slots[slot].get("read", []) as Array).has(book_id):
		out["reason"] = "read_before"
	elif attr(slot, a) < int(out["min"]):
		out["reason"] = "too_hard"
	elif rate(slot, String(bk["skill"])) <= 0.0:      # nothing would stay with him: the one reading is not spent
		out["reason"] = "at_limit"
	else:
		out["ok"] = true
	return out


## Reads a book, once: needs the attribute at `min`. {ok, reason, gained, level}; reasons as check_book's.
func read_book(slot: int, book_id: String) -> Dictionary:
	var c := check_book(slot, book_id)
	if not bool(c["ok"]):
		return c
	var read: Array = _slots[slot].get("read", [])
	read.append(book_id)
	_slots[slot]["read"] = read
	return practise(slot, String(c["skill"]), float(((_r("books", {}) as Dictionary)[book_id] as Dictionary).get("xp", 0)), "book")


## Learning from a rival: practice against someone better teaches more, against someone worse less (0.5..2).
static func rival_mult(my_level: int, their_level: int) -> float:
	return clampf(1.0 + float(their_level - my_level) / 50.0, 0.5, 2.0)
