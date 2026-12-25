class_name HardshipImprint
extends RefCounted
## GAPS G-44: Closed-form childhood hardship trait imprint & household-work skill nudges (Pillar P8 NPC-cheap).
##
## Strictly pure, stateless, deterministic integer math:
##   - Zero ongoing per-NPC state machines or per-tick cost.
##   - Evaluates a person's childhood event window `[birth_year, birth_year + childhood_years]` at their
##     settlement from Chronicle events (`get_poi_events()` or caller-supplied event dicts).
##   - Produces bounded trait shifts (`[-15, +15]` per trait), closed-form household/resource skill nudges,
##     imprint tags, and a deterministic bark line via `RealmRng.STREAM_GEN_TRAITS`.
##   - Zero theme nouns hardcoded in GDScript; rules live in `data/progression/hardship_imprint.json`.

const DATA_REL := "progression/hardship_imprint.json"
const TICKS_PER_YEAR := 518400
const DEFAULT_TRAITS := ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]

static var _cache: Dictionary = {}
static var _cache_loaded := false


static func clear_cache() -> void:
	var zzt := Time.get_ticks_usec()
	_cache.clear()
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd clear_cache:23")
	_cache_loaded = false


static func load_rules(override_rules: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not override_rules.is_empty():
		return override_rules
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd load_rules:29")
	if _cache_loaded and not _cache.is_empty():
		return _cache
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd load_rules:31")
	var loaded: Variant = DataPacks.load_json(DATA_REL) if ClassDB.class_exists(&"Object") else null
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd load_rules:32")
	if loaded is Dictionary and not (loaded as Dictionary).is_empty():
		_cache = (loaded as Dictionary).duplicate(true)
		_cache_loaded = true
		return _cache
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd load_rules:36")
	var raw: Variant = DataRoot.load_json(DATA_REL)
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd load_rules:37")
	if raw is Dictionary:
		_cache = (raw as Dictionary).duplicate(true)
		_cache_loaded = true
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd load_rules:40")
	return _cache


## Convenience: extract positioned events directly from a live Chronicle / ChronicleView (`get_poi_events`).
static func events_from_chronicle(chronicle: Object) -> Array:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return []
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd events_from_chronicle:47")
	if chronicle.has_method(&"get_poi_events"):
		var raw: Variant = chronicle.call(&"get_poi_events")
		if raw is Array:
			return raw as Array
	zzt = LoadTrace.zz(zzt, "hardship_imprint.gd events_from_chronicle:51")
	return []


## Pure closed-form hardship imprint for one person at promotion or inspect time.
## `person`: `{id: int, birth_tick?: int, birth_year?: int, residence: int, household_good?: String,
##            traits?: Dictionary | Array[int], resource_yield_bp?: Dictionary}`
## `events`: Array of `{year: int, place: int, event_kind | kind_token: String}` (e.g. `Chronicle.get_poi_events()`).
## Returns `{person_id, childhood_years, matched_hardships, primary_imprint, imprint_tags,
##           trait_deltas, adjusted_traits, skill_nudges, bark, digest}`.
static func evaluate(
	world_seed: int,
	person: Dictionary,
	events: Array,
	override_rules: Dictionary = {}
) -> Dictionary:
	var rules := load_rules(override_rules)
	var pid := int(person.get("id", 0))
	var place_id := int(person.get("residence", person.get("settlement_id", 0)))
	var birth_year := 0
	if person.has("birth_year"):
		birth_year = int(person["birth_year"])
	else:
		var bt := int(person.get("birth_tick", 0))
		birth_year = bt / TICKS_PER_YEAR if bt >= 0 else -((-bt + TICKS_PER_YEAR - 1) / TICKS_PER_YEAR)
	var span_y := int(rules.get("childhood_years", 14))
	var lo_shift := int(rules.get("min_trait_shift", -15))
	var hi_shift := int(rules.get("max_trait_shift", 15))
	var trait_keys: Array = rules.get("trait_keys", DEFAULT_TRAITS)
	var hardships: Array = rules.get("hardships", [])

	# Collect distinct event kinds at the person's settlement inside [birth_year, birth_year + childhood_years].
	var seen_kinds := {}
	var matched_events: Array[Dictionary] = []
	for ev_v: Variant in events:
		if not (ev_v is Dictionary):
			continue
		var ev: Dictionary = ev_v
		if place_id != 0 and int(ev.get("place", 0)) != place_id:
			continue
		var ey := int(ev.get("year", -999999))
		if ey < birth_year or ey > birth_year + span_y:
			continue
		var tok := String(ev.get("kind_token", ev.get("event_kind", "")))
		if tok == "":
			continue
		seen_kinds[tok] = int(seen_kinds.get(tok, 0)) + 1
		matched_events.append({"year": ey, "kind_token": tok})

	# Accumulate bounded trait deltas in canonical rule order (each hardship applies at most once per person).
	var trait_deltas := {}
	for tk_v: Variant in trait_keys:
		trait_deltas[String(tk_v)] = 0

	var matched_hardships: Array[String] = []
	var imprint_tags: Array[String] = []
	var best_weight := -1
	var primary_rule: Dictionary = {}

	for h_v: Variant in hardships:
		if not (h_v is Dictionary):
			continue
		var h: Dictionary = h_v
		var hit := false
		for ek_v: Variant in h.get("event_kinds", []):
			if seen_kinds.has(String(ek_v)):
				hit = true
				break
		if not hit:
			continue
		var hid := String(h.get("id", ""))
		matched_hardships.append(hid)
		var tag := String(h.get("imprint_tag", ""))
		if tag != "" and not (tag in imprint_tags):
			imprint_tags.append(tag)
		var deltas: Dictionary = h.get("trait_deltas", {})
		for tk: String in deltas.keys():
			trait_deltas[tk] = clampi(int(trait_deltas.get(tk, 0)) + int(deltas[tk]), lo_shift, hi_shift)
		var w := int(h.get("weight", 0))
		if w > best_weight:
			best_weight = w
			primary_rule = h

	# Apply shifts onto base traits (supports Dictionary or 8-element Array[int] matching Chronicle traits order).
	var adjusted_traits := {}
	var raw_traits: Variant = person.get("traits", {})
	if raw_traits is Dictionary:
		var td: Dictionary = raw_traits
		for tk_v: Variant in trait_keys:
			var tk := String(tk_v)
			adjusted_traits[tk] = clampi(int(td.get(tk, 0)) + int(trait_deltas.get(tk, 0)), -100, 100)
	elif raw_traits is Array or raw_traits is PackedInt32Array:
		var arr_len := (raw_traits as Array).size() if raw_traits is Array else (raw_traits as PackedInt32Array).size()
		for i: int in trait_keys.size():
			var tk := String(trait_keys[i])
			var base_v := int(raw_traits[i]) if i < arr_len else 0
			adjusted_traits[tk] = clampi(base_v + int(trait_deltas.get(tk, 0)), -100, 100)
	else:
		for tk_v: Variant in trait_keys:
			var tk := String(tk_v)
			adjusted_traits[tk] = int(trait_deltas.get(tk, 0))

	# Closed-form household-work & local resource skill nudges (integer basis points, zero float drift).
	var skill_nudges := derive_household_skills(
		String(person.get("household_good", "")),
		person.get("resource_yield_bp", {}) as Dictionary,
		rules
	)

	# Deterministic bark from primary hardship via RealmRng.STREAM_GEN_TRAITS (never raw RNG).
	var bark := ""
	var primary_imprint := String(primary_rule.get("imprint_tag", ""))
	if not primary_rule.is_empty():
		var barks: Array = primary_rule.get("barks", [])
		if not barks.is_empty():
			var pick := RealmRng.draw_int_range(world_seed, pid, RealmRng.STREAM_GEN_TRAITS, 0x4744, 0, 0, barks.size() - 1)
			bark = String(barks[pick])

	var res := {
		"person_id": pid,
		"place_id": place_id,
		"birth_year": birth_year,
		"childhood_years": span_y,
		"matched_hardships": matched_hardships,
		"primary_imprint": primary_imprint,
		"imprint_tags": imprint_tags,
		"trait_deltas": trait_deltas,
		"adjusted_traits": adjusted_traits,
		"skill_nudges": skill_nudges,
		"bark": bark,
	}
	res["digest"] = RealmRng.hash_variant(res)
	return res


## Closed-form skill offsets from household production good + optional settlement yield bonus (in basis points, 10000 = 1.0x).
static func derive_household_skills(
	household_good: String,
	resource_yield_bp: Dictionary = {},
	override_rules: Dictionary = {}
) -> Dictionary:
	var rules := load_rules(override_rules)
	var by_good: Dictionary = rules.get("household_skill_nudges", {})
	var base: Dictionary = by_good.get(household_good, {})
	var out := {}
	var yield_bp := clampi(int(resource_yield_bp.get(household_good, 10000)), 5000, 20000)
	var keys := base.keys()
	keys.sort()
	for sk_v: Variant in keys:
		var sk := String(sk_v)
		var v := int(base[sk])
		# Integer-rounded scaling by local resource richness (bounded [0, 15]).
		out[sk] = clampi((v * yield_bp + 5000) / 10000, 0, 15)
	return out
