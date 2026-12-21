class_name SettlementVariants
extends RefCounted
## A town's repeated buildings as variants (requests/worldgen.md, the perf lane's spec): at most `variants.per_type` grown
## prefabs for each (type, culture, wealth, look), each drawn as instances of one mesh by RegionSites.build. A part stamped
## here carries `variant`, its prefab's own `seed`, and per instance a `tint` and a `wear` (0..1).
## Interim file of the worldgen lane: the perf lane owns this contract.

const S_VARIANT := 71


static func stamp(part: Dictionary, rules: Dictionary, plot_seed: int, wealth: int, unique: bool, plain := false) -> void:
	if unique:
		return
	var vr: Dictionary = rules.get("variants", {})
	var cap := 1 if plain else maxi(1, int(vr.get("per_type", 3)))
	var v := mini(int(RealmRng.draw_f01(plot_seed, 0, S_VARIANT, 0) * float(cap)), cap - 1)
	part["variant"] = v
	if plain:
		return                                      # a wall's runs are all one stone
	var st: Dictionary = part.get("style", {})
	var lk: Dictionary = st.get("look", {})
	part["seed"] = 101 + absi(RealmRng.hash_string("%s|%s|%d|%s/%s|%d" % [String(part["type"]), String(st.get("culture", "")), int(st.get("wealth", 1)),
		String(lk.get("walls", "")), String(lk.get("roof", "")), v])) % 9973
	var val := 1.0 + (RealmRng.draw_f01(plot_seed, 0, S_VARIANT, 1) - 0.5) * 2.0 * float(vr.get("tint_value", 0.06))
	var warm := (RealmRng.draw_f01(plot_seed, 0, S_VARIANT, 2) - 0.5) * 2.0 * float(vr.get("tint_hue", 0.03))
	part["tint"] = Color(val * (1.0 + warm), val, val * (1.0 - warm))
	part["wear"] = clampf(0.25 * float(3 - wealth) * (0.5 + RealmRng.draw_f01(plot_seed, 0, S_VARIANT, 3)), 0.0, 1.0)
