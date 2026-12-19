class_name DefeatRules
extends RefCounted
## Defeat becomes a situation (owner decision 5, COMBAT §12). data/combat/defeat.json is the ONE definition:
## victor kinds, outcome weights, personality modifiers, and the contract Situation kind each outcome
## creates. The Bubble journals a Defeat Deed (CombatDeeds); the SIM draws the outcome on `combat.defeat`
## (TRV_Defeat). This class is the shared reading of the table:
##   - weights(victor_kind, traits, enabled)  -> {outcome: weight}  (what the sim's applier reads)
##   - situation_kind(outcome)                 -> StringName         (the hook quests/director key on)
##   - preview(...)                            -> a LOCAL draw for single-player tests and the UI before a
##                                                Chronicle exists. Never journaled; the sim's draw wins.

const FALLBACK := &"rescued"


static func victor_kinds() -> Array:
	return (CombatData.defeat().get("resolution", {}) as Dictionary).get("victor_kinds", [])


## Outcome weights for a victor kind, filtered by combat.defeat_outcomes (`enabled`), shifted by the
## victor's traits ({greedy: -1..1, kind: .., hot: ..}; trait names lower-case, personality_mods keys).
## "none" (brawls) is a fixed brawl result and always allowed for brawl victors.
static func weights(victor_kind: StringName, traits := {}, enabled: Array = []) -> Dictionary:
	var res: Dictionary = CombatData.defeat().get("resolution", {})
	var table: Dictionary = (res.get("outcome_weights", {}) as Dictionary).get(String(victor_kind), {})
	var out := {}
	for k: String in table:
		if k == "doc" or k == "terms":
			continue
		if not enabled.is_empty() and not (k in enabled) and k != "none":
			continue
		out[StringName(k)] = float(table[k])
	var mods: Dictionary = res.get("personality_mods", {})
	for key: String in mods:
		var tr := key.trim_suffix("+").trim_suffix("-")
		var v := float(traits.get(tr, 0.0))
		var on := (key.ends_with("+") and v > 0.0) or (key.ends_with("-") and v < 0.0)
		if not on:
			continue
		for o: String in mods[key]:
			if out.has(StringName(o)) and (mods[key][o] is float or mods[key][o] is int):
				out[StringName(o)] = float(out[StringName(o)]) * float(mods[key][o])
	return out


## The Situation kind an outcome creates (defeat.json outcomes[].situation_kind); &"" for none.
static func situation_kind(outcome: StringName) -> StringName:
	for o: Dictionary in CombatData.defeat().get("outcomes", []):
		if o.get("id", "") == String(outcome):
			var sk: Variant = o.get("situation_kind", "")
			return StringName(sk) if sk is String else &""
	return &""


## A local draw (combat.local-style seeded RNG): {outcome, situation_kind, weights}. For previews/tests only.
static func preview(victor_kind: StringName, traits: Dictionary, enabled: Array, rng_seed: int) -> Dictionary:
	var w := weights(victor_kind, traits, enabled)
	var total := 0.0
	for k in w:
		total += float(w[k])
	var pick := FALLBACK
	if total > 0.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = rng_seed
		var r := rng.randf() * total
		var keys := w.keys()
		# by text: a bare sort() orders StringNames by where they lie in memory, so the pick changed with load order
		keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
		for k: StringName in keys:
			r -= float(w[k])
			if r <= 0.0 and float(w[k]) > 0.0:
				pick = k
				break
	return {outcome = pick, situation_kind = situation_kind(pick), weights = w}
