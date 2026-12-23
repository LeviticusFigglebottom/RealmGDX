class_name OutOfPlay
extends RefCounted
## What a player cannot meet in the walked world, read from one list in data (data/ui/out_of_play.json; the table and
## the reasons are docs/cloud/ct/LEDGER.md). The Realm Ledger, the hub, world prompts and New Journey's knobs ask here
## before they offer a page, a realm house, a pillar or a knob. Nothing is deleted: the code and its tests stay, a save
## holding the state still loads and keeps it, and an entry comes back by taking it off the list.
## Stateless apart from the cached file; no RNG, no session.

const DATA_REL := "ui/out_of_play.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_data = raw if raw is Dictionary else {}
		for k: String in ["pages", "house_sims", "pillar_sims", "knobs"]:
			if not (_data.get(k) is Dictionary):
				_data[k] = {}
	return _data


## Drops the cached list (tests that plant a fault in it, data packs).
static func reload() -> void:
	_data = {}


static func page_hidden(page_id: StringName) -> bool:
	return (data()["pages"] as Dictionary).has(String(page_id))


static func house_hidden(sim_id: String) -> bool:
	return (data()["house_sims"] as Dictionary).has(sim_id)


static func pillar_hidden(pillar_id: String) -> bool:
	return (data()["pillar_sims"] as Dictionary).has(pillar_id)


static func knob_hidden(key: String) -> bool:
	return (data()["knobs"] as Dictionary).has(key)


## The business a hidden house's rules went into ("" when none did).
static func joined_into(sim_id: String) -> String:
	var e: Variant = (data()["house_sims"] as Dictionary).get(sim_id, {})
	return String((e as Dictionary).get("joined_into", "")) if e is Dictionary else ""

