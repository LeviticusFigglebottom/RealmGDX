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


## The row for a whole kind of monster (data/monsters/archetypes.json id), for the species without a row of their own.
static func kind(archetype_id: String) -> Dictionary:
	var b: Dictionary = (doc().get("encounters", {}) as Dictionary).get("barrow", {})
	return (b.get("kinds", {}) as Dictionary).get(archetype_id, {})


## What a blow must do to be told of, and what silver is worth (barrow.bite).
static func bite() -> Dictionary:
	var b: Dictionary = (doc().get("encounters", {}) as Dictionary).get("barrow", {})
	return b.get("bite", {})


## What the dwellers below do when they are shot at (barrow.under_fire).
static func under_fire() -> Dictionary:
	var b: Dictionary = (doc().get("encounters", {}) as Dictionary).get("barrow", {})
	return b.get("under_fire", {})


## Caught mid-swing: the damage multiplier for a blow on `target` now (1.0 unless it is the hero, his own attack
## is in one of counter_hit.states (winding up or swinging), and it began after the attacker's wind-up had run
## after_tell_s: `attacker_age` is seconds since the attacker's wind-up began). Data: encounter_tuning.counter_hit.
static func counter_mult(target: Object, attacker_age := INF) -> float:
	if target == null or not target.has_method("is_player") or not bool(target.call("is_player")):
		return 1.0
	var fsm: Variant = target.get("fsm")
	if fsm == null or not bool((fsm as Object).call("is_attack")):
		return 1.0
	var ch: Dictionary = doc().get("counter_hit", {})
	var st := int((fsm as Object).get("state"))
	var hit_state := false
	for n: Variant in ch.get("states", ["windup", "active", "recover"]):
		if ActionFSM.State.has(String(n).to_upper()) and int(ActionFSM.State[String(n).to_upper()]) == st:
			hit_state = true
	if not hit_state:
		return 1.0
	if (fsm as Object).has_method("windup_sec"):
		var age := float((fsm as Object).get("state_t"))
		if st != ActionFSM.State.WINDUP:
			age += float((fsm as Object).call("windup_sec"))
		if st == ActionFSM.State.RECOVER and (fsm as Object).has_method("attack_frames"):
			age += float(((fsm as Object).call("attack_frames") as Dictionary).get("a", 6)) * ActionFSM.FRAME
		if age + float(ch.get("after_tell_s", 0.0)) > attacker_age:
			return 1.0                     # his swing was already going when the tell began: a trade, not a mistake
	return maxf(1.0, float(ch.get("mult", 1.0)))


## Seconds since an ActionFSM's attack began (its wind-up and, past it, its active time). INF if it is not attacking.
static func attack_age(fsm: Object) -> float:
	if fsm == null:
		return INF
	var st := int(fsm.get("state"))
	if st == ActionFSM.State.WINDUP:
		return float(fsm.get("state_t"))
	if st == ActionFSM.State.ACTIVE:
		return float(fsm.call("windup_sec")) + float(fsm.get("state_t"))
	return INF


static func counter_poise_mult() -> float:
	return maxf(1.0, float((doc().get("counter_hit", {}) as Dictionary).get("poise_mult", 1.0)))


## Drops the cache (tests that edit the dictionary in place, and the fight-log tool's sweeps).
static func reload() -> void:
	_doc = {}
	CombatData._cache.erase("combat/encounter_tuning.json")
