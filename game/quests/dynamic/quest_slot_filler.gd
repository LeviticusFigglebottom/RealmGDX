class_name QuestSlotFiller
extends RefCounted
## Fills a story template's roles from real people, and scores templates for a quest (docs/QUESTS.md §7;
## data/quests/predicates.json `slot_filters` and `trait_condition`; story_templates.json `selection`).
##
## Slot filling (predicates.json): candidates are gathered in ascending EntityId order, filtered, then one is
## drawn with QST_Beat, weighted; ties go to the lower id. Filters use the listed terms (role, trait,
## quirk_effect, bond_to, within_km, same_settlement, faction_kind, has_info_about, notable, not_child, alive)
## plus flag and exclude. The structured filter form is the proposal in docs/quests/DYNAMIC_QUESTS.md §4,
## because the templates still describe their slots in prose.
##
## Template fit (story_templates.json selection.frame): weight x fit, fit = 1 + 0.5 per precondition matched on
## a trait with |t| >= 60; x0.25 when the template was used in the same settlement within 30 days; dark
## templates x content.dark_events. A precondition that is false rules the template out. A precondition written
## in prose cannot be checked yet: it neither rules out nor adds fit (today's M5BeatEngine behaviour).
##
## Deterministic: draws only through RealmRng (SplitMix64) on STREAM_QST_BEAT. No Chronicle calls.

const _Rng = preload("res://core/rng.gd")

const STRONG_TRAIT := 60
const STRONG_FIT_BONUS := 0.5
const RECENT_FACTOR := 0.25
const ADULT_AGE := 16
const KNOWN_TERMS: Array[String] = [
	"role", "trait", "quirk_effect", "bond_to", "within_km", "same_settlement", "faction_kind",
	"has_info_about", "notable", "not_child", "alive", "flag", "exclude", "weight_traits",
]
## Key offsets for RealmRng draws (key = tick, n = these + slot index), so slot and frame draws never collide.
const N_SLOT := 100
const N_FRAME := 1

var world_seed := 1


func _init(seed_val: int = 1) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = seed_val


# ------------------------------------------------------------------------------------------------
# Conditions on one person
# ------------------------------------------------------------------------------------------------

## "<= -30" -> ["<=", -30.0]; a number alone means ">=".
static func parse_cmp(v: Variant) -> Array:
	var zzt := Time.get_ticks_usec()
	if v is int or v is float:
		return [">=", float(v)]
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd parse_cmp:48")
	var s := String(v).strip_edges()
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd parse_cmp:49")
	for op: String in ["<=", ">=", "==", "!=", "<", ">"]:
		if s.begins_with(op):
			var rest := s.substr(op.length()).strip_edges()
			if rest.is_valid_float():
				return [op, rest.to_float()]
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd parse_cmp:54")
	return []


static func _cmp(a: float, op: String, b: float) -> bool:
	var zzt := Time.get_ticks_usec()
	match op:
		"<": return a < b
		"<=": return a <= b
		">": return a > b
		">=": return a >= b
		"==": return a == b
		"!=": return a != b
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _cmp:65")
	return false


## One condition on a person row. Returns {"value": true|false|null, "strong": int}.
## Forms: {trait, cmp, value}, {flag}, {quirk_effect}, {role}, {bond, to?}, {any: [...]}, {all: [...]}.
static func check_condition(cond: Dictionary, person: Dictionary, bindings: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if person.is_empty():
		return {"value": null, "strong": 0}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_condition:73")
	if cond.has("any") or cond.has("all"):
		var is_any := cond.has("any")
		var kids: Array = cond.get("any", cond.get("all", []))
		var unknown := false
		var strong := 0
		for k in kids:
			if not (k is Dictionary):
				unknown = true
				continue
			var r := check_condition(k, person, bindings)
			if r["value"] == true:
				strong = maxi(strong, int(r["strong"])) if is_any else strong + int(r["strong"])
				if is_any:
					return {"value": true, "strong": strong}
			elif r["value"] == false:
				if not is_any:
					return {"value": false, "strong": 0}
			else:
				unknown = true
		if is_any:
			return {"value": null if unknown else false, "strong": 0}
		return {"value": null if unknown else true, "strong": strong}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_condition:95")
	if cond.has("trait"):
		var traits: Dictionary = person.get("traits", {})
		var tname := String(cond["trait"])
		if not traits.has(tname):
			return {"value": null, "strong": 0}
		var t := float(traits[tname])
		var op := String(cond.get("cmp", ">="))
		var ok := _cmp(t, op, float(cond.get("value", 0)))
		return {"value": ok, "strong": 1 if ok and absf(t) >= STRONG_TRAIT else 0}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_condition:104")
	if cond.has("flag"):
		return {"value": String(cond["flag"]) in person.get("flags", []), "strong": 0}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_condition:106")
	if cond.has("quirk_effect"):
		if not person.has("quirk_effects"):
			return {"value": null, "strong": 0}
		return {"value": String(cond["quirk_effect"]) in person.get("quirk_effects", []), "strong": 0}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_condition:110")
	if cond.has("role"):
		var roles: Variant = cond["role"]
		var role := String(person.get("role", ""))
		var ok2: bool = (role in roles) if roles is Array else role == String(roles)
		return {"value": ok2, "strong": 0}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_condition:115")
	if cond.has("bond"):
		if not person.has("bonds"):
			return {"value": null, "strong": 0}
		var want_to: Variant = cond.get("to", null)
		if want_to is String and String(want_to).begins_with("$"):
			want_to = bindings.get(want_to, null)
			if want_to == null:
				return {"value": null, "strong": 0}
		for b in person.get("bonds", []):
			if b is Dictionary and String(b.get("kind", "")) == String(cond["bond"]):
				if want_to == null or int(b.get("to", 0)) == int(want_to):
					return {"value": true, "strong": 0}
		return {"value": false, "strong": 0}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_condition:128")
	return {"value": null, "strong": 0}


## A template precondition (story_templates.json / dark_templates.json `preconditions[]`).
## Structured forms on a bound slot ({slot, trait...}, {slot, any...}, {slot, flag}) are checked; others
## ("exists" + prose filter, calendar, site and history rows) come back unknown with why = "prose".
func check_precondition(pre: Dictionary, bindings: Dictionary, facts: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not pre.has("slot"):
		return {"value": null, "strong": 0, "why": "prose"}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:137")
	var slot := String(pre["slot"])
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:138")
	if slot.contains("."):
		return {"value": null, "strong": 0, "why": "slot path %s not resolvable yet" % slot}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:140")
	if not bindings.has(slot):
		return {"value": null, "strong": 0, "why": "slot %s unbound" % slot}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:142")
	var person: Dictionary = facts.get_person(int(bindings[slot])) if facts != null else {}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:143")
	var cond := pre.duplicate()
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:144")
	cond.erase("slot")
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:145")
	if cond.has("has_ambition"):
		cond.erase("has_ambition")   # ambitions are not in the snapshot yet; the trait part still counts
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:147")
	var known := false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:148")
	for k in ["trait", "flag", "quirk_effect", "role", "bond", "any", "all"]:
		if cond.has(k):
			known = true
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:151")
	if not known:
		return {"value": null, "strong": 0, "why": "prose"}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:153")
	var r := check_condition(cond, person, bindings)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:154")
	r["why"] = "" if r["value"] != null else "fact missing"
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd check_precondition:155")
	return r


# ------------------------------------------------------------------------------------------------
# Slot filling
# ------------------------------------------------------------------------------------------------

## Checks a structured filter spec's terms; returns the unknown terms (an empty list means it can run).
static func unsupported_terms(spec: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd unsupported_terms:165")
	for k in spec.keys():
		if not (String(k) in KNOWN_TERMS):
			out.append(String(k))
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd unsupported_terms:168")
	return out


## Candidates for a structured filter, in ascending id order.
## spec: {role: [..] | "..", trait: {name: ">= 40"} | [{trait, cmp, value}], quirk_effect, flag,
##        bond_to: {kind, to: "$slot"}, same_settlement: "$place" | id, within_km: {of: "$place", km: 3},
##        faction_kind, has_info_about: "$slot", notable: bool, not_child: bool, alive: bool (default true),
##        exclude: ["$giver", ...], weight_traits: [names]}
func filter_candidates(spec: Dictionary, bindings: Dictionary, facts: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var errors: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd filter_candidates:178")
	var bad := unsupported_terms(spec)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd filter_candidates:179")
	for b in bad:
		errors.append("unknown filter term '%s'" % b)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd filter_candidates:181")
	if not bad.is_empty():
		return {"ids": [] as Array[int], "errors": errors}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd filter_candidates:183")
	var excluded := {}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd filter_candidates:184")
	for ex in spec.get("exclude", []):
		var v: Variant = bindings.get(String(ex), null) if String(ex).begins_with("$") else ex
		if v != null:
			excluded[int(v)] = true
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd filter_candidates:188")
	var ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd filter_candidates:189")
	for pid: int in facts.person_ids():
		if excluded.has(pid):
			continue
		var p: Dictionary = facts.get_person(pid)
		if _passes(spec, p, bindings):
			ids.append(pid)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd filter_candidates:195")
	return {"ids": ids, "errors": errors}


func _passes(spec: Dictionary, p: Dictionary, bindings: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if bool(spec.get("alive", true)) != bool(p.get("alive", true)):
		return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:201")
	if bool(spec.get("not_child", true)) and p.has("age") and int(p["age"]) < ADULT_AGE:
		return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:203")
	if spec.has("notable") and bool(spec["notable"]) != bool(p.get("notable", false)):
		return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:205")
	if spec.has("role") and check_condition({"role": spec["role"]}, p)["value"] != true:
		return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:207")
	if spec.has("flag") and check_condition({"flag": spec["flag"]}, p)["value"] != true:
		return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:209")
	if spec.has("quirk_effect") and check_condition({"quirk_effect": spec["quirk_effect"]}, p)["value"] != true:
		return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:211")
	if spec.has("trait"):
		for c in _trait_conds(spec["trait"]):
			if check_condition(c, p)["value"] != true:
				return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:215")
	if spec.has("bond_to"):
		var bt: Dictionary = spec["bond_to"] if spec["bond_to"] is Dictionary else {"kind": String(spec["bond_to"])}
		if check_condition({"bond": bt.get("kind", ""), "to": bt.get("to", null)}, p, bindings)["value"] != true:
			return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:219")
	if spec.has("same_settlement"):
		var place: Variant = spec["same_settlement"]
		if place is String:
			place = bindings.get(place, null)
		if place == null or int(p.get("residence", -1)) != int(place):
			return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:225")
	if spec.has("within_km"):
		var wk: Dictionary = spec["within_km"]
		var of: Variant = wk.get("of", "$place")
		if of is String:
			of = bindings.get(of, null)
		var km_map: Dictionary = p.get("km_from", {})
		if of == null or not km_map.has(int(of)) or float(km_map[int(of)]) > float(wk.get("km", 0.0)):
			return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:233")
	if spec.has("faction_kind") and not (String(spec["faction_kind"]) in p.get("faction_kinds", [])):
		return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:235")
	if spec.has("has_info_about"):
		var about: Variant = spec["has_info_about"]
		if about is String:
			about = bindings.get(about, null)
		if about == null or not (int(about) in p.get("info_about", [])):
			return false
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _passes:241")
	return true


static func _trait_conds(raw: Variant) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _trait_conds:246")
	if raw is Dictionary:
		var names: Array = (raw as Dictionary).keys()
		names.sort()
		for n in names:
			var pc := parse_cmp(raw[n])
			if pc.size() == 2:
				out.append({"trait": String(n), "cmp": pc[0], "value": pc[1]})
	elif raw is Array:
		for c in raw:
			if c is Dictionary:
				out.append(c)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd _trait_conds:257")
	return out


## Draw weight of a candidate: 1 + 0.5 per weight trait with |t| >= 60 (strong personalities first).
static func candidate_weight(spec: Dictionary, p: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var w := 1.0
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd candidate_weight:263")
	var traits: Dictionary = p.get("traits", {})
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd candidate_weight:264")
	for t in spec.get("weight_traits", []):
		if absi(int(traits.get(String(t), 0))) >= STRONG_TRAIT:
			w += STRONG_FIT_BONUS
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd candidate_weight:267")
	return w


## Fills one slot. `slot_index` keeps draws for different slots of the same quest independent.
func fill_slot(spec: Dictionary, bindings: Dictionary, facts: Object, situation_id: int, tick: int, slot_index: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fc := filter_candidates(spec, bindings, facts)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slot:273")
	var ids: Array[int] = fc["ids"]
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slot:274")
	if ids.is_empty():
		return {"ok": false, "id": 0, "candidates": ids, "errors": fc["errors"]}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slot:276")
	var weights: Array = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slot:277")
	for pid in ids:
		weights.append(candidate_weight(spec, facts.get_person(pid)))
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slot:279")
	var idx := _Rng.pick_weighted_index(weights, world_seed, situation_id, _Rng.STREAM_QST_BEAT, tick, N_SLOT + slot_index)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slot:280")
	return {"ok": true, "id": ids[clampi(idx, 0, ids.size() - 1)], "candidates": ids, "errors": fc["errors"]}


## Fills slots in the order given (later slots may exclude or refer to earlier ones). A slot already bound
## is kept. Returns {ok, bindings, failed: Array[String], errors: Array[String]}.
func fill_slots(slot_specs: Dictionary, bindings: Dictionary, facts: Object, situation_id: int, tick: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := bindings.duplicate()
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slots:287")
	var failed: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slots:288")
	var errors: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slots:289")
	var i := 0
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slots:290")
	for slot in slot_specs.keys():
		var name := String(slot)
		var spec: Variant = slot_specs[slot]
		i += 1
		if out.has(name):
			continue
		if not (spec is Dictionary):
			failed.append(name)
			errors.append("%s: prose slot, no structured filter" % name)
			continue
		var r := fill_slot(spec, out, facts, situation_id, tick, i)
		for e in r["errors"]:
			errors.append("%s: %s" % [name, e])
		if bool(r["ok"]):
			out[name] = int(r["id"])
		else:
			failed.append(name)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd fill_slots:307")
	return {"ok": failed.is_empty(), "bindings": out, "failed": failed, "errors": errors}


# ------------------------------------------------------------------------------------------------
# Template fit and frame choice
# ------------------------------------------------------------------------------------------------

## id -> template from story_templates.json and dark_templates.json; dark ones get `dark: true`
## (dark_templates.json does not mark them itself).
static func templates_from_data(story_raw: Variant, dark_raw: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd templates_from_data:318")
	for pair in [[story_raw, false], [dark_raw, true]]:
		if not (pair[0] is Dictionary):
			continue
		for t in (pair[0] as Dictionary).get("templates", []):
			if t is Dictionary and t.has("id"):
				var c: Dictionary = t.duplicate(true)
				if bool(pair[1]):
					c["dark"] = true
				out[String(c["id"])] = c
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd templates_from_data:327")
	return out


## Template ids that can frame (or twist) a Situation kind, ascending.
static func templates_for(templates: Dictionary, sit_kind: String, mode := "frame") -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd templates_for:333")
	for tid in templates.keys():
		var t: Dictionary = templates[tid]
		if sit_kind in t.get("applies_to", []) and mode in t.get("modes", ["frame"]):
			if String(t.get("opened_by", "")).is_empty():
				out.append(String(tid))
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd templates_for:338")
	out.sort()
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd templates_for:339")
	return out

## {eligible, fit, weight, unknown: int (preconditions not checkable yet), why: Array[String]}
func template_fit(tpl: Dictionary, bindings: Dictionary, facts: Object, recent: bool = false, dark_events: float = 1.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fit := 1.0
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd template_fit:344")
	var unknown := 0
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd template_fit:345")
	var why: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd template_fit:346")
	for pre in tpl.get("preconditions", []):
		if not (pre is Dictionary):
			unknown += 1
			continue
		var r := check_precondition(pre, bindings, facts)
		if r["value"] == false:
			why.append("precondition false: %s" % JSON.stringify(pre))
			return {"eligible": false, "fit": 0.0, "weight": 0.0, "unknown": unknown, "why": why}
		if r["value"] == null:
			unknown += 1
		else:
			fit += STRONG_FIT_BONUS * float(r["strong"])
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd template_fit:358")
	var w := float(tpl.get("weight", 1.0)) * fit
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd template_fit:359")
	if recent:
		w *= RECENT_FACTOR
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd template_fit:361")
	if bool(tpl.get("dark", false)) or bool(tpl.get("_is_dark", false)):
		w *= maxf(0.0, dark_events)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd template_fit:363")
	return {"eligible": w > 0.0, "fit": fit, "weight": w, "unknown": unknown, "why": why}


## Picks a frame template among `ids` (ascending id order for the draw) on QST_Beat.
## `templates`: id -> template dict. `recent_ids`: used in this settlement within 30 days.
func select_frame(ids: Array, templates: Dictionary, bindings: Dictionary, facts: Object, situation_id: int,
		tick: int, recent_ids: Array = [], dark_events: float = 1.0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sorted_ids: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:371")
	for t in ids:
		sorted_ids.append(String(t))
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:373")
	sorted_ids.sort()
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:374")
	var cands: Array[String] = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:375")
	var weights: Array = []
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:376")
	var fits := {}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:377")
	for tid in sorted_ids:
		if not templates.has(tid):
			continue
		var tf := template_fit(templates[tid], bindings, facts, tid in recent_ids, dark_events)
		fits[tid] = tf
		if bool(tf["eligible"]):
			cands.append(tid)
			weights.append(float(tf["weight"]))
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:385")
	if cands.is_empty():
		return {"id": "", "candidates": cands, "fits": fits}
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:387")
	var idx := _Rng.pick_weighted_index(weights, world_seed, situation_id, _Rng.STREAM_QST_BEAT, tick, N_FRAME)
	zzt = LoadTrace.zz(zzt, "quest_slot_filler.gd select_frame:388")
	return {"id": cands[clampi(idx, 0, cands.size() - 1)], "candidates": cands, "fits": fits}
