class_name WarBandData
extends RefCounted
## Cached access to data/combat/warband.json (P6: the band's words are data; P3: its fighting numbers are data).

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var raw: Variant = DataRoot.load_json("combat/warband.json")
		_doc = raw if raw is Dictionary else {}
	return _doc


static func order_ids() -> Array:
	return doc().get("order_ids", ["follow", "hold", "charge", "fall_back"])


static func order(id: String) -> Dictionary:
	return (doc().get("orders", {}) as Dictionary).get(id, {})


static func fight() -> Dictionary:
	return doc().get("fight", {})


static func fight_f(key: String, fallback: float) -> float:
	return float(fight().get(key, fallback))


static func morale() -> Dictionary:
	return doc().get("morale", {})


static func muster() -> Dictionary:
	return doc().get("muster", {})


static func formation(order_id: String) -> Dictionary:
	return (doc().get("formation", {}) as Dictionary).get(order_id, {})


static func caption(key: String) -> String:
	return String((doc().get("captions", {}) as Dictionary).get(key, ""))


static func barks(key: String) -> Array:
	return (doc().get("barks", {}) as Dictionary).get(key, [])


static func retainer_kinds() -> Array:
	return doc().get("retainer_kinds", [])


static func retainer_kind(id: String) -> Dictionary:
	for k_v: Variant in retainer_kinds():
		if k_v is Dictionary and String((k_v as Dictionary).get("id", "")) == id:
			return k_v
	return {}


static func companion_kit(weapon_family: String) -> Dictionary:
	var kits: Dictionary = doc().get("companion_kits", {})
	return kits.get(weapon_family, kits.get("default", {}))


## A deterministic pick from `lines` (RealmRng counter draw: entity = `who`, key = `n`, draw = `k`).
static func pick(lines: Variant, seed: int, who: int, n: int, k: int = 0) -> String:
	if not (lines is Array) or (lines as Array).is_empty():
		return ""
	var arr: Array = lines
	return String(arr[RealmRng.draw_int_range(seed, who + 1, WarBand.STREAM, n, k, 0, arr.size() - 1)])


## "Edric Ashford": a retainer's name from the theme's name lists, by (seed, slot, member number).
static func retainer_name(seed: int, slot: int, num: int) -> String:
	var nm: Dictionary = doc().get("names", {})
	var first := pick(nm.get("first", ["Sword"]), seed, slot * 1000 + num, 7, 0)
	var by := pick(nm.get("by", [""]), seed, slot * 1000 + num, 7, 1)
	return ("%s %s" % [first, by]).strip_edges()
