class_name EncounterTuning
extends RefCounted
## P3 fight design: the first three fights' numbers as data (data/combat/encounter_tuning.json). Static, pure.
##   fighter(spec)        a ValleyCombatEncounters fighter spec with its tuning row laid over it
##   species(species_id)  the barrow row for an occupant species ({} when untuned)


static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		_doc = CombatData.combat("encounter_tuning")
	return _doc


## Which encounter tunes this fighter id, or "".
static func encounter_of(fighter_id: String) -> String:
	var encs: Dictionary = doc().get("encounters", {})
	for e: String in encs.keys():
		if ((encs[e] as Dictionary).get("fighters", {}) as Dictionary).has(fighter_id):
			return e
	return ""


static func fighter_row(fighter_id: String) -> Dictionary:
	var e := encounter_of(fighter_id)
	if e == "":
		return {}
	return (((doc().encounters as Dictionary)[e] as Dictionary).get("fighters", {}) as Dictionary).get(fighter_id, {})


## The spec with every key of its tuning row laid over it (a copy; the input is untouched).
static func fighter(spec: Dictionary) -> Dictionary:
	var row := fighter_row(String(spec.get("id", "")))
	if row.is_empty():
		return spec
	var out := spec.duplicate()
	for k: String in row.keys():
		if k != "doc":
			out[k] = row[k]
	return out


## A whole encounter's block ({} when unknown): e.g. barrow.gap_between_attackers_s.
static func encounter(id: String) -> Dictionary:
	return (doc().get("encounters", {}) as Dictionary).get(id, {})


static func species(species_id: String) -> Dictionary:
	var b: Dictionary = (doc().get("encounters", {}) as Dictionary).get("barrow", {})
	return (b.get("species", {}) as Dictionary).get(species_id, {})


## Drops the cache (tests that edit the dictionary in place, and the fight-log tool's sweeps).
static func reload() -> void:
	_doc = {}
	CombatData._cache.erase("combat/encounter_tuning.json")
