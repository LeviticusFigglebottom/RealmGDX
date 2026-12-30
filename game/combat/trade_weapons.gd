class_name TradeWeapons
extends RefCounted
## What a townsman who fights back has in his hand (data/combat/trade_weapons.json). `of` gives the keys a spec of
## ValleyCombatEncounters.spawn_battle_fighter takes: {weapon_id, archetype, material_tier, shield_kind}.

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	if _doc.is_empty():
		var v: Variant = DataRoot.load_json("combat/trade_weapons.json")
		_doc = v if v is Dictionary else {}
	return _doc


static func of(trade: String) -> Dictionary:
	var id := String((doc().get("trades", {}) as Dictionary).get(trade, doc().get("default", "")))
	return {"weapon_id": id, "archetype": WeaponMeshFactory.map_weapon_id_to_archetype(id) if id != "" else WeaponLoadoutController.UNARMED,
		"material_tier": "iron", "shield_kind": ""}
