class_name M7PropertyDeeds
extends RefCounted
## Property Ownership — Buy or Inherit a Generated House.
## - Per-slot property deed ledger referencing real CottageGrammar / SiteDescriptor dwelling specs
##   (settlement_id, building_id, lot [x0,z0,x1,z1], acquisition: "purchased" | "inherited",
##    deed_value, upkeep_cp, hearth_home, storage_chest_id, tax_status)
## - Supports Purchasing an available generated cottage (coin check, settlement standing check,
##   deed issuance, monthly upkeep cycle, private stash)
## - Supports Inheriting a generated house upon a kin/patron notable's death (death/probate check,
##   will/heir verification, inheritance tax, deed transfer, hearth-home binding)
## - Enforces SIM_CONTRACT §6.5 lot_overlaps() == 0 & strict zero duplicate ownership across slots!
## Strictly MULTIPLAYER_READY.md compliant: zero player singletons, zero global RNG.

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/progression_rng.gd")

const FORMAT_TAG := "realm-m7-property-deeds"
const FORMAT_VERSION := 1

## Valid CottageGrammar dwelling types from docs/COTTAGE_GRAMMAR.md §1.1
const DWELLING_TYPES: Array[String] = [
	"cottage",
	"longhouse",
	"croft",
	"townhouse",
	"smithy_house",
	"shop_house",
	"farmstead",
]

const VALID_TAX_STATUSES: Array[String] = [
	"exempt",
	"current",
	"due",
	"delinquent",
]

var property_upkeep_mult: float = 1.0
var properties: Dictionary = {}   # building_id (int) -> Dictionary (shared world property registry)
var _slots: Dictionary = {}       # player_slot (int) -> {player_slot, coin_cp, hearth_building_id, deed_ids, history}


func _init() -> void:
	_load_schema_defaults()
	_init_default_generated_houses()


func _load_schema_defaults() -> void:
	var sch: Variant = _DataRoot.load_json("config/schema.json")
	if sch is Dictionary and (sch as Dictionary).get("knobs") is Array:
		for kb_v: Variant in (sch as Dictionary)["knobs"]:
			if kb_v is Dictionary and String((kb_v as Dictionary).get("key", "")) == "player.property_upkeep":
				if _Rng.is_valid_finite_number((kb_v as Dictionary).get("default")):
					property_upkeep_mult = clampf(float((kb_v as Dictionary)["default"]), 0.0, 3.0)


func _init_default_generated_houses() -> void:
	properties.clear()
	# Real CottageGrammar / SiteDescriptor dwellings with non-overlapping voxel lots (lot_overlaps == 0)
	register_property({
		"building_id": 12,
		"settlement_id": 1001,
		"settlement_name": "Draidor",
		"label": "Oaklane Cottage #12",
		"building_type": "cottage",
		"culture": "hearthfolk",
		"biome": "temperate_meadow",
		"lot": [64, 64, 288, 288],
		"storeys": 1,
		"plan_seed": 1096216914,
		"condition": "new",
		"deed_value": 450,
		"upkeep_cp": 18,
		"min_standing": 100,
		"available_for_sale": true,
		"storage_chest_id": "chest_s1001_b12",
		"npc_owner_id": 0,
		"npc_owner_name": "Town Bailiff",
		"npc_alive": true,
		"will_heir_slot": -1,
		"will_heir_relation": "",
	})
	register_property({
		"building_id": 19,
		"settlement_id": 1001,
		"settlement_name": "Draidor",
		"label": "Chalkridge Townhouse #19",
		"building_type": "townhouse",
		"culture": "hearthfolk",
		"biome": "chalk_downs",
		"lot": [320, 64, 544, 288],
		"storeys": 2,
		"plan_seed": 2140987312,
		"condition": "rebuilt",
		"deed_value": 720,
		"upkeep_cp": 28,
		"min_standing": 0,
		"available_for_sale": false,
		"storage_chest_id": "chest_s1001_b19",
		"npc_owner_id": 72057594037929019,
		"npc_owner_name": "Patron Edric Vale",
		"npc_alive": true,
		"will_heir_slot": 0,
		"will_heir_relation": "patron_will",
	})
	register_property({
		"building_id": 24,
		"settlement_id": 1002,
		"settlement_name": "Belorgard",
		"label": "Coppergate Smithy-House #24",
		"building_type": "smithy_house",
		"culture": "imperial",
		"biome": "temperate_meadow",
		"lot": [64, 384, 288, 608],
		"storeys": 2,
		"plan_seed": 3188421004,
		"condition": "new",
		"deed_value": 520,
		"upkeep_cp": 22,
		"min_standing": 50,
		"available_for_sale": true,
		"storage_chest_id": "chest_s1002_b24",
		"npc_owner_id": 0,
		"npc_owner_name": "Guild Factor",
		"npc_alive": true,
		"will_heir_slot": -1,
		"will_heir_relation": "",
	})
	register_property({
		"building_id": 31,
		"settlement_id": 1003,
		"settlement_name": "Wilarwyn",
		"label": "Moorstone Croft #31",
		"building_type": "croft",
		"culture": "clanfolk",
		"biome": "highland_moor",
		"lot": [384, 384, 608, 608],
		"storeys": 1,
		"plan_seed": 1844201997,
		"condition": "worn",
		"deed_value": 340,
		"upkeep_cp": 12,
		"min_standing": 0,
		"available_for_sale": true,
		"storage_chest_id": "chest_s1003_b31",
		"npc_owner_id": 0,
		"npc_owner_name": "Clan Elder",
		"npc_alive": true,
		"will_heir_slot": -1,
		"will_heir_relation": "",
	})
	register_property({
		"building_id": 44,
		"settlement_id": 1003,
		"settlement_name": "Wilarwyn",
		"label": "Scorched Ruin #44",
		"building_type": "cottage",
		"culture": "clanfolk",
		"biome": "pine_upland",
		"lot": [640, 384, 864, 608],
		"storeys": 1,
		"plan_seed": 904412311,
		"condition": "ruined",
		"deed_value": 200,
		"upkeep_cp": 8,
		"min_standing": 0,
		"available_for_sale": true,
		"storage_chest_id": "chest_s1003_b44",
		"npc_owner_id": 0,
		"npc_owner_name": "Unclaimed",
		"npc_alive": true,
		"will_heir_slot": -1,
		"will_heir_relation": "",
	})


static func _lots_overlap(a: Array, b: Array) -> bool:
	return int(a[0]) < int(b[2]) and int(b[0]) < int(a[2]) and int(a[1]) < int(b[3]) and int(b[1]) < int(a[3])


func lot_overlaps() -> int:
	var ids: Array = properties.keys()
	ids.sort()
	var overlaps := 0
	for i in ids.size():
		var la: Array = (properties[ids[i]] as Dictionary)["lot"]
		for j in range(i + 1, ids.size()):
			var lb: Array = (properties[ids[j]] as Dictionary)["lot"]
			if _lots_overlap(la, lb):
				overlaps += 1
	return overlaps


func register_property(spec: Dictionary) -> Dictionary:
	if not _Rng.is_valid_int(spec.get("building_id")) or int(spec["building_id"]) <= 0:
		return {"ok": false, "error": "building_id must be a positive int"}
	var bid := int(spec["building_id"])
	if properties.has(bid):
		return {"ok": false, "error": "duplicate building_id: %d" % bid}
	if not _Rng.is_valid_int(spec.get("settlement_id")) or int(spec["settlement_id"]) <= 0:
		return {"ok": false, "error": "settlement_id must be a positive int"}
	if not (spec.get("building_type", "cottage") is String):
		return {"ok": false, "error": "building_type must be a String"}
	var btype := String(spec.get("building_type", "cottage"))
	if not DWELLING_TYPES.has(btype):
		return {"ok": false, "error": "non-dwelling building_type refused: %s" % btype}
	var raw_lot: Variant = spec.get("lot")
	if not (raw_lot is Array) or (raw_lot as Array).size() != 4:
		return {"ok": false, "error": "lot must be [x0, z0, x1, z1]"}
	var lot: Array[int] = []
	for lv: Variant in (raw_lot as Array):
		if not _Rng.is_valid_int(lv):
			return {"ok": false, "error": "lot coordinates must be integers"}
		lot.append(int(lv))
	if lot[2] - lot[0] < 96 or lot[3] - lot[1] < 96:
		return {"ok": false, "error": "lot too small for CottageGrammar dwelling (< 96x96 vox)"}
	for ex_id: Variant in properties.keys():
		if _lots_overlap(lot, (properties[ex_id] as Dictionary)["lot"] as Array):
			return {"ok": false, "error": "lot overlaps existing building #%d" % int(ex_id)}

	if not _Rng.is_valid_int(spec.get("deed_value")) or int(spec["deed_value"]) <= 0:
		return {"ok": false, "error": "deed_value must be positive int"}
	if not _Rng.is_valid_int(spec.get("upkeep_cp", 10)) or int(spec.get("upkeep_cp", 10)) < 0:
		return {"ok": false, "error": "upkeep_cp must be non-negative int"}
	if spec.has("storeys") and (not _Rng.is_valid_int(spec["storeys"]) or int(spec["storeys"]) < 1 or int(spec["storeys"]) > 2):
		return {"ok": false, "error": "storeys must be int in 1..2"}
	if spec.has("plan_seed") and not _Rng.is_valid_int(spec["plan_seed"]):
		return {"ok": false, "error": "plan_seed must be int"}
	if spec.has("min_standing") and not _Rng.is_valid_int(spec["min_standing"]):
		return {"ok": false, "error": "min_standing must be int"}
	if spec.has("available_for_sale") and not (spec["available_for_sale"] is bool):
		return {"ok": false, "error": "available_for_sale must be bool"}
	if spec.has("npc_owner_id") and (not _Rng.is_valid_int(spec["npc_owner_id"]) or int(spec["npc_owner_id"]) < 0):
		return {"ok": false, "error": "npc_owner_id must be non-negative int"}
	if spec.has("npc_alive") and not (spec["npc_alive"] is bool):
		return {"ok": false, "error": "npc_alive must be bool"}
	if spec.has("will_heir_slot") and (not _Rng.is_valid_int(spec["will_heir_slot"]) or int(spec["will_heir_slot"]) < -1):
		return {"ok": false, "error": "will_heir_slot must be int >= -1"}

	var sid := int(spec["settlement_id"])
	var chest_id := String(spec.get("storage_chest_id", "chest_s%d_b%d" % [sid, bid]))
	var rec := {
		"building_id": bid,
		"settlement_id": sid,
		"settlement_name": String(spec.get("settlement_name", "Settlement #%d" % sid)),
		"label": String(spec.get("label", "%s #%d" % [btype.capitalize(), bid])),
		"building_type": btype,
		"culture": String(spec.get("culture", "hearthfolk")),
		"biome": String(spec.get("biome", "temperate_meadow")),
		"lot": lot,
		"storeys": clampi(int(spec.get("storeys", 1)), 1, 2),
		"plan_seed": int(spec.get("plan_seed", 1)),
		"condition": String(spec.get("condition", "new")),
		"deed_value": int(spec["deed_value"]),
		"upkeep_cp": int(spec.get("upkeep_cp", 10)),
		"min_standing": int(spec.get("min_standing", 0)),
		"available_for_sale": bool(spec.get("available_for_sale", true)),
		"storage_chest_id": chest_id,
		"owner_slot": -1,
		"acquisition": "",
		"hearth_home": false,
		"tax_status": "exempt",
		"tax_arrears_cp": 0,
		"npc_owner_id": int(spec.get("npc_owner_id", 0)),
		"npc_owner_name": String(spec.get("npc_owner_name", "")),
		"npc_alive": bool(spec.get("npc_alive", true)),
		"probate_open": false,
		"death_tick": -1,
		"will_heir_slot": int(spec.get("will_heir_slot", -1)),
		"will_heir_relation": String(spec.get("will_heir_relation", "")),
		"stash": {},   # item_id -> qty (accessible strictly by owner_slot)
	}
	properties[bid] = rec
	return {"ok": true, "building_id": bid}


func register_slot(player_slot: int, starting_coin_cp: int = 1000) -> Dictionary:
	if not _Rng.is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot"}
	if not _Rng.is_valid_int(starting_coin_cp) or starting_coin_cp < 0:
		return {"ok": false, "error": "starting_coin_cp must be non-negative int"}
	if _slots.has(player_slot):
		return {"ok": false, "error": "player_slot already registered"}
	_slots[player_slot] = {
		"player_slot": player_slot,
		"coin_cp": starting_coin_cp,
		"hearth_building_id": -1,
		"deed_ids": [],
		"history": [],
	}
	return {"ok": true, "player_slot": player_slot, "coin_cp": starting_coin_cp}


func unregister_slot(player_slot: int) -> Dictionary:
	if not _Rng.is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	# Cleanly release any properties owned by this departing slot so no dangling owner_slot remains
	var deed_ids: Array = (_slots[player_slot]["deed_ids"] as Array).duplicate()
	for bid_v: Variant in deed_ids:
		var bid := int(bid_v)
		if properties.has(bid):
			var prop: Dictionary = properties[bid]
			if int(prop["owner_slot"]) == player_slot:
				prop["owner_slot"] = -1
				prop["acquisition"] = ""
				prop["hearth_home"] = false
				prop["tax_status"] = "exempt"
				prop["tax_arrears_cp"] = 0
				(prop["stash"] as Dictionary).clear()
				prop["available_for_sale"] = (int(prop["npc_owner_id"]) == 0 and String(prop["condition"]) != "ruined")
	_slots.erase(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return _Rng.is_valid_slot(player_slot) and _slots.has(player_slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func get_coin(player_slot: int) -> int:
	if not has_slot(player_slot):
		return -1
	return int(_slots[player_slot]["coin_cp"])


func adjust_coin(player_slot: int, delta_cp: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	if not _Rng.is_valid_int(delta_cp):
		return {"ok": false, "error": "delta_cp must be an int"}
	var cur := int(_slots[player_slot]["coin_cp"])
	var added := _Rng.add_int_safe(cur, delta_cp)
	if not bool(added["ok"]):
		return {"ok": false, "error": "coin_overflow"}
	var next_val := int(added["value"])
	if next_val < 0:
		return {"ok": false, "error": "insufficient_coin"}
	_slots[player_slot]["coin_cp"] = next_val
	return {"ok": true, "coin_cp": next_val}


func configure_upkeep(mult: float) -> Dictionary:
	if not _Rng.is_valid_finite_number(mult) or mult < 0.0 or mult > 3.0:
		return {"ok": false, "error": "property_upkeep_mult must be finite in [0.0, 3.0]"}
	property_upkeep_mult = mult
	return {"ok": true, "property_upkeep_mult": property_upkeep_mult}


## Purchase an available generated CottageGrammar dwelling (atomic: coin + standing + unique ownership).
func purchase_property(player_slot: int, building_id: int, settlement_standing: int = 0) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not _Rng.is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id: %d" % building_id}
	if not _Rng.is_valid_int(settlement_standing):
		return {"ok": false, "error": "invalid settlement_standing"}

	var prop: Dictionary = properties[building_id]
	if int(prop["owner_slot"]) >= 0:
		return {"ok": false, "error": "already_owned", "owner_slot": int(prop["owner_slot"]), "building_id": building_id}
	if String(prop["condition"]) == "ruined":
		return {"ok": false, "error": "building_ruined_uninhabitable", "building_id": building_id}
	if not bool(prop["available_for_sale"]):
		return {"ok": false, "error": "not_for_sale", "building_id": building_id}
	if settlement_standing < int(prop["min_standing"]):
		return {
			"ok": false,
			"error": "standing_too_low",
			"required_standing": int(prop["min_standing"]),
			"current_standing": settlement_standing,
		}

	var sdata: Dictionary = _slots[player_slot]
	var price := int(prop["deed_value"])
	var purse := int(sdata["coin_cp"])
	if purse < price:
		return {"ok": false, "error": "insufficient_coin", "required_cp": price, "available_cp": purse}

	# Atomic commit
	sdata["coin_cp"] = purse - price
	prop["owner_slot"] = player_slot
	prop["acquisition"] = "purchased"
	prop["available_for_sale"] = false
	prop["tax_status"] = "current"
	prop["tax_arrears_cp"] = 0
	var set_hearth := (int(sdata["hearth_building_id"]) < 0)
	if set_hearth:
		prop["hearth_home"] = true
		sdata["hearth_building_id"] = building_id
	else:
		prop["hearth_home"] = false
	(sdata["deed_ids"] as Array).append(building_id)
	(sdata["deed_ids"] as Array).sort()

	var receipt := {
		"event": "purchased",
		"building_id": building_id,
		"settlement_id": int(prop["settlement_id"]),
		"label": String(prop["label"]),
		"paid_cp": price,
		"remaining_coin_cp": int(sdata["coin_cp"]),
		"hearth_home": bool(prop["hearth_home"]),
		"storage_chest_id": String(prop["storage_chest_id"]),
	}
	(sdata["history"] as Array).append(receipt)
	return {"ok": true, "deed": _public_deed(prop), "receipt": receipt}


## Record death of an NPC patron/kin notable, opening probate on any bequeathed houses.
func record_notable_death(npc_owner_id: int, death_tick: int) -> Dictionary:
	if not _Rng.is_valid_int(npc_owner_id) or npc_owner_id <= 0:
		return {"ok": false, "error": "invalid npc_owner_id"}
	if not _Rng.is_valid_int(death_tick) or death_tick < 0:
		return {"ok": false, "error": "invalid death_tick"}

	var probated: Array[int] = []
	var ids: Array = properties.keys()
	ids.sort()
	for bid_v: Variant in ids:
		var prop: Dictionary = properties[bid_v]
		if int(prop["npc_owner_id"]) == npc_owner_id and int(prop["owner_slot"]) < 0 and bool(prop["npc_alive"]):
			prop["npc_alive"] = false
			prop["probate_open"] = true
			prop["death_tick"] = death_tick
			probated.append(int(bid_v))

	if probated.is_empty():
		return {"ok": false, "error": "no_unclaimed_properties_for_notable", "npc_owner_id": npc_owner_id}
	return {"ok": true, "npc_owner_id": npc_owner_id, "death_tick": death_tick, "probated_buildings": probated}


## Claim inheritance of a bequeathed generated house after the patron/kin notable's death.
func claim_inheritance(player_slot: int, building_id: int, inheritance_tax_rate: float = 0.10, bind_hearth: bool = true) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not _Rng.is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id: %d" % building_id}
	if not _Rng.is_valid_finite_number(inheritance_tax_rate) or inheritance_tax_rate < 0.0 or inheritance_tax_rate > 0.50:
		return {"ok": false, "error": "inheritance_tax_rate must be finite in [0.0, 0.50]"}

	var prop: Dictionary = properties[building_id]
	if int(prop["owner_slot"]) >= 0:
		return {"ok": false, "error": "already_owned", "owner_slot": int(prop["owner_slot"])}
	if bool(prop["npc_alive"]) or not bool(prop["probate_open"]):
		return {"ok": false, "error": "patron_alive_or_probate_closed", "building_id": building_id}
	if int(prop["will_heir_slot"]) != player_slot:
		return {
			"ok": false,
			"error": "not_designated_heir",
			"building_id": building_id,
			"expected_heir_slot": int(prop["will_heir_slot"]),
			"claiming_slot": player_slot,
		}

	var sdata: Dictionary = _slots[player_slot]
	var tax_cp := int(round(float(prop["deed_value"]) * inheritance_tax_rate))
	var purse := int(sdata["coin_cp"])
	if purse < tax_cp:
		return {"ok": false, "error": "insufficient_coin_for_inheritance_tax", "tax_cp": tax_cp, "available_cp": purse}

	# Atomic transfer
	sdata["coin_cp"] = purse - tax_cp
	prop["owner_slot"] = player_slot
	prop["acquisition"] = "inherited"
	prop["probate_open"] = false
	prop["available_for_sale"] = false
	prop["tax_status"] = "current"
	prop["tax_arrears_cp"] = 0
	(sdata["deed_ids"] as Array).append(building_id)
	(sdata["deed_ids"] as Array).sort()

	if bind_hearth or int(sdata["hearth_building_id"]) < 0:
		_bind_hearth_internal(player_slot, building_id)

	var receipt := {
		"event": "inherited",
		"building_id": building_id,
		"settlement_id": int(prop["settlement_id"]),
		"label": String(prop["label"]),
		"from_notable": String(prop["npc_owner_name"]),
		"relation": String(prop["will_heir_relation"]),
		"inheritance_tax_cp": tax_cp,
		"remaining_coin_cp": int(sdata["coin_cp"]),
		"hearth_home": bool(prop["hearth_home"]),
		"storage_chest_id": String(prop["storage_chest_id"]),
	}
	(sdata["history"] as Array).append(receipt)
	return {"ok": true, "deed": _public_deed(prop), "receipt": receipt}


func _bind_hearth_internal(player_slot: int, building_id: int) -> void:
	var sdata: Dictionary = _slots[player_slot]
	var prev_id := int(sdata["hearth_building_id"])
	if prev_id >= 0 and properties.has(prev_id) and int((properties[prev_id] as Dictionary)["owner_slot"]) == player_slot:
		(properties[prev_id] as Dictionary)["hearth_home"] = false
	(properties[building_id] as Dictionary)["hearth_home"] = true
	sdata["hearth_building_id"] = building_id


func set_hearth_home(player_slot: int, building_id: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	if not _Rng.is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id"}
	var prop: Dictionary = properties[building_id]
	if int(prop["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_property_owner"}
	_bind_hearth_internal(player_slot, building_id)
	return {"ok": true, "player_slot": player_slot, "hearth_building_id": building_id}


## Run monthly property upkeep & tax assessment for player_slot's deeds.
func run_upkeep_cycle(player_slot: int, months: int = 1) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	if not _Rng.is_valid_int(months) or months <= 0 or months > 120:
		return {"ok": false, "error": "months must be int in 1..120"}

	var sdata: Dictionary = _slots[player_slot]
	var total_due := 0
	var total_paid := 0
	var delinquent_ids: Array[int] = []
	for bid_v: Variant in sdata["deed_ids"]:
		var bid := int(bid_v)
		var prop: Dictionary = properties[bid]
		var cost := int(round(float(prop["upkeep_cp"]) * property_upkeep_mult)) * months
		total_due += cost
		var purse := int(sdata["coin_cp"])
		if purse >= cost:
			sdata["coin_cp"] = purse - cost
			total_paid += cost
			prop["tax_status"] = "current" if int(prop["tax_arrears_cp"]) == 0 else "due"
		else:
			var next_arr := _Rng.add_int_safe(int(prop["tax_arrears_cp"]), cost)
			prop["tax_arrears_cp"] = int(next_arr["value"]) if bool(next_arr["ok"]) else _Rng.INT64_MAX
			prop["tax_status"] = "delinquent"
			delinquent_ids.append(bid)

	return {
		"ok": true,
		"player_slot": player_slot,
		"months": months,
		"total_due_cp": total_due,
		"total_paid_cp": total_paid,
		"remaining_coin_cp": int(sdata["coin_cp"]),
		"delinquent_buildings": delinquent_ids,
	}


## Store items in a house's bound storage chest (strictly owner-only!).
func stash_deposit(player_slot: int, building_id: int, item_id: String, qty: int = 1) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	if not _Rng.is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id"}
	if item_id.strip_edges().is_empty() or not _Rng.is_valid_int(qty) or qty <= 0:
		return {"ok": false, "error": "invalid item_id or qty"}
	var prop: Dictionary = properties[building_id]
	if int(prop["owner_slot"]) != player_slot:
		return {"ok": false, "error": "stash_access_denied_not_owner"}
	var stash: Dictionary = prop["stash"]
	var cur_qty := int(stash.get(item_id, 0))
	var next_qty := _Rng.add_int_safe(cur_qty, qty)
	if not bool(next_qty["ok"]):
		return {"ok": false, "error": "stash_quantity_overflow"}
	stash[item_id] = int(next_qty["value"])
	return {
		"ok": true,
		"building_id": building_id,
		"storage_chest_id": String(prop["storage_chest_id"]),
		"item_id": item_id,
		"qty": int(stash[item_id]),
	}


func get_property(building_id: int) -> Dictionary:
	if not properties.has(building_id):
		return {}
	return _public_deed(properties[building_id] as Dictionary)


func get_slot_deeds(player_slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not has_slot(player_slot):
		return out
	for bid_v: Variant in (_slots[player_slot]["deed_ids"] as Array):
		var bid := int(bid_v)
		if properties.has(bid):
			out.append(_public_deed(properties[bid] as Dictionary))
	return out


func _public_deed(prop: Dictionary) -> Dictionary:
	return {
		"building_id": int(prop["building_id"]),
		"settlement_id": int(prop["settlement_id"]),
		"settlement_name": String(prop["settlement_name"]),
		"label": String(prop["label"]),
		"building_type": String(prop["building_type"]),
		"culture": String(prop["culture"]),
		"biome": String(prop["biome"]),
		"lot": (prop["lot"] as Array).duplicate(),
		"storeys": int(prop["storeys"]),
		"plan_seed": int(prop["plan_seed"]),
		"condition": String(prop["condition"]),
		"owner_slot": int(prop["owner_slot"]),
		"acquisition": String(prop["acquisition"]),
		"deed_value": int(prop["deed_value"]),
		"upkeep_cp": int(prop["upkeep_cp"]),
		"hearth_home": bool(prop["hearth_home"]),
		"storage_chest_id": String(prop["storage_chest_id"]),
		"tax_status": String(prop["tax_status"]),
		"tax_arrears_cp": int(prop["tax_arrears_cp"]),
		"stash": (prop["stash"] as Dictionary).duplicate(true),
		"npc_owner_name": String(prop["npc_owner_name"]),
		"npc_alive": bool(prop["npc_alive"]),
		"probate_open": bool(prop["probate_open"]),
		"will_heir_slot": int(prop["will_heir_slot"]),
		"will_heir_relation": String(prop["will_heir_relation"]),
	}


func slot_hash(player_slot: int) -> String:
	if not has_slot(player_slot):
		return ""
	var payload := {
		"slot": _slots[player_slot],
		"deeds": get_slot_deeds(player_slot),
	}
	return _Rng.to_hex64(_Rng.hash_variant(payload))


func state_hash() -> String:
	return _Rng.to_hex64(_Rng.hash_variant(to_dict(false)))


func to_dict(include_checksum: bool = true) -> Dictionary:
	var props_out: Dictionary = {}
	var pids: Array = properties.keys()
	pids.sort()
	for bid_v: Variant in pids:
		var bid := int(bid_v)
		var pd: Dictionary = (properties[bid] as Dictionary).duplicate(true)
		pd["npc_owner_id_hex"] = _Rng.to_hex64(int(pd["npc_owner_id"]))
		pd["death_tick_hex"] = _Rng.to_hex64(int(pd["death_tick"]))
		pd["plan_seed_hex"] = _Rng.to_hex64(int(pd["plan_seed"]))
		pd.erase("npc_owner_id")
		pd.erase("death_tick")
		pd.erase("plan_seed")
		props_out[str(bid)] = pd

	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		var sd: Dictionary = (_slots[sid] as Dictionary).duplicate(true)
		sd.erase("player_slot")
		sd["player_slot_hex"] = _Rng.to_hex64(sid)
		slots_out[str(sid)] = sd

	var snap := {
		"format": FORMAT_TAG,
		"version": FORMAT_VERSION,
		"property_upkeep_mult": property_upkeep_mult,
		"properties": props_out,
		"slots": slots_out,
	}
	if include_checksum:
		snap["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(snap))
	return snap


func from_dict(snap: Variant, require_checksum: bool = false) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "property snapshot must be a Dictionary"}
	var d: Dictionary = snap
	if not (d.get("format") is String) or String(d["format"]) != FORMAT_TAG or not _Rng.is_valid_int(d.get("version")) or int(d["version"]) != FORMAT_VERSION:
		return {"ok": false, "error": "incompatible property_deeds snapshot format/version"}

	if require_checksum or d.has("state_hash_hex"):
		if not (d.get("state_hash_hex") is String):
			return {"ok": false, "error": "property_deeds state_hash_hex must be String"}
		var claimed := String(d["state_hash_hex"])
		var cp := d.duplicate(true)
		cp.erase("state_hash_hex")
		if claimed != _Rng.to_hex64(_Rng.hash_variant(cp)):
			return {"ok": false, "error": "property_deeds checksum mismatch"}

	if not _Rng.is_valid_finite_number(d.get("property_upkeep_mult")) or float(d["property_upkeep_mult"]) < 0.0 or float(d["property_upkeep_mult"]) > 3.0:
		return {"ok": false, "error": "invalid property_upkeep_mult"}
	if not (d.get("properties") is Dictionary) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing properties or slots"}

	var parsed_props: Dictionary = {}
	var raw_p: Dictionary = d["properties"]
	for pk: Variant in raw_p.keys():
		var ppk := _Rng.parse_slot_key(pk)
		if not bool(ppk["ok"]) or int(ppk["slot"]) <= 0:
			return {"ok": false, "error": "invalid building_id key: %s" % str(pk)}
		var bid := int(ppk["slot"])
		var pv: Variant = raw_p[pk]
		if not (pv is Dictionary):
			return {"ok": false, "error": "malformed property entry"}
		var p: Dictionary = (pv as Dictionary).duplicate(true)
		if not (p.get("building_type") is String) or not DWELLING_TYPES.has(String(p["building_type"])):
			return {"ok": false, "error": "invalid building_type in snapshot"}
		if not (p.get("tax_status") is String) or not VALID_TAX_STATUSES.has(String(p["tax_status"])):
			return {"ok": false, "error": "invalid tax_status in snapshot"}
		if not (p.get("lot") is Array) or (p["lot"] as Array).size() != 4:
			return {"ok": false, "error": "invalid lot in snapshot"}
		var clean_lot: Array[int] = []
		for lv: Variant in p["lot"]:
			if not _Rng.is_valid_int(lv):
				return {"ok": false, "error": "non-int lot coord"}
			clean_lot.append(int(lv))
		if clean_lot[2] - clean_lot[0] < 96 or clean_lot[3] - clean_lot[1] < 96:
			return {"ok": false, "error": "invalid or inverted lot dimensions in snapshot"}
		var npc_id := 0
		if p.has("npc_owner_id_hex"):
			var nhx := _Rng.from_hex64(p["npc_owner_id_hex"])
			if not bool(nhx["ok"]) or int(nhx["value"]) < 0:
				return {"ok": false, "error": "invalid npc_owner_id_hex"}
			npc_id = int(nhx["value"])
		elif p.has("npc_owner_id"):
			if not _Rng.is_valid_int(p["npc_owner_id"]) or int(p["npc_owner_id"]) < 0:
				return {"ok": false, "error": "invalid npc_owner_id"}
			npc_id = int(p["npc_owner_id"])
		var dt_val := -1
		if p.has("death_tick_hex"):
			var dhx := _Rng.from_hex64(p["death_tick_hex"])
			if not bool(dhx["ok"]) or int(dhx["value"]) < -1:
				return {"ok": false, "error": "invalid death_tick_hex"}
			dt_val = int(dhx["value"])
		elif p.has("death_tick"):
			if not _Rng.is_valid_int(p["death_tick"]) or int(p["death_tick"]) < -1:
				return {"ok": false, "error": "invalid death_tick"}
			dt_val = int(p["death_tick"])
		var pseed := 1
		if p.has("plan_seed_hex"):
			var pshx := _Rng.from_hex64(p["plan_seed_hex"])
			if not bool(pshx["ok"]):
				return {"ok": false, "error": "invalid plan_seed_hex"}
			pseed = int(pshx["value"])
		elif p.has("plan_seed"):
			if not _Rng.is_valid_int(p["plan_seed"]):
				return {"ok": false, "error": "invalid plan_seed"}
			pseed = int(p["plan_seed"])
		if not _Rng.is_valid_int(p.get("owner_slot", -1)):
			return {"ok": false, "error": "invalid owner_slot"}
		var owner_s := int(p.get("owner_slot", -1))
		if owner_s < -1:
			return {"ok": false, "error": "invalid owner_slot < -1"}
		if not _Rng.is_valid_int(p.get("settlement_id", 1001)) or int(p.get("settlement_id", 1001)) <= 0:
			return {"ok": false, "error": "invalid settlement_id in property"}
		if not _Rng.is_valid_int(p.get("storeys", 1)) or int(p.get("storeys", 1)) < 1 or int(p.get("storeys", 1)) > 2:
			return {"ok": false, "error": "invalid storeys in property"}
		if not _Rng.is_valid_int(p.get("deed_value")) or int(p["deed_value"]) <= 0:
			return {"ok": false, "error": "invalid deed_value in property"}
		if not _Rng.is_valid_int(p.get("upkeep_cp", 10)) or int(p.get("upkeep_cp", 10)) < 0:
			return {"ok": false, "error": "invalid upkeep_cp in property"}
		if not _Rng.is_valid_int(p.get("min_standing", 0)):
			return {"ok": false, "error": "invalid min_standing in property"}
		if not _Rng.is_valid_int(p.get("tax_arrears_cp", 0)) or int(p.get("tax_arrears_cp", 0)) < 0:
			return {"ok": false, "error": "invalid tax_arrears_cp in property"}
		if not _Rng.is_valid_int(p.get("will_heir_slot", -1)) or int(p.get("will_heir_slot", -1)) < -1:
			return {"ok": false, "error": "invalid will_heir_slot in property"}
		if p.has("hearth_home") and not (p["hearth_home"] is bool):
			return {"ok": false, "error": "hearth_home must be bool"}
		if p.has("available_for_sale") and not (p["available_for_sale"] is bool):
			return {"ok": false, "error": "available_for_sale must be bool"}
		if p.has("npc_alive") and not (p["npc_alive"] is bool):
			return {"ok": false, "error": "npc_alive must be bool"}
		if p.has("probate_open") and not (p["probate_open"] is bool):
			return {"ok": false, "error": "probate_open must be bool"}
		if not (p.get("acquisition", "") is String):
			return {"ok": false, "error": "acquisition must be String"}
		var acq := String(p.get("acquisition", ""))
		if not (acq in ["", "purchased", "inherited"]):
			return {"ok": false, "error": "invalid acquisition value: %s" % acq}
		if (owner_s >= 0 and acq.is_empty()) or (owner_s < 0 and not acq.is_empty()):
			return {"ok": false, "error": "inconsistent owner_slot/acquisition on building #%d" % bid}
		if owner_s < 0 and bool(p.get("hearth_home", false)):
			return {"ok": false, "error": "unowned building #%d cannot be hearth_home" % bid}
		var clean_stash: Dictionary = {}
		if p.has("stash"):
			if not (p["stash"] is Dictionary):
				return {"ok": false, "error": "property stash must be Dictionary"}
			for stk: Variant in (p["stash"] as Dictionary).keys():
				if not (stk is String) or String(stk).strip_edges().is_empty():
					return {"ok": false, "error": "invalid stash item key"}
				var stv: Variant = (p["stash"] as Dictionary)[stk]
				if not _Rng.is_valid_int(stv) or int(stv) <= 0:
					return {"ok": false, "error": "invalid stash item qty"}
				clean_stash[String(stk)] = int(stv)
		p.erase("npc_owner_id_hex")
		p.erase("death_tick_hex")
		p.erase("plan_seed_hex")
		p["building_id"] = bid
		p["settlement_id"] = int(p.get("settlement_id", 1001))
		p["lot"] = clean_lot
		p["storeys"] = int(p.get("storeys", 1))
		p["plan_seed"] = pseed
		p["deed_value"] = int(p["deed_value"])
		p["upkeep_cp"] = int(p.get("upkeep_cp", 10))
		p["min_standing"] = int(p.get("min_standing", 0))
		p["owner_slot"] = owner_s
		p["acquisition"] = acq
		p["hearth_home"] = bool(p.get("hearth_home", false))
		p["tax_arrears_cp"] = int(p.get("tax_arrears_cp", 0))
		p["npc_owner_id"] = npc_id
		p["death_tick"] = dt_val
		p["will_heir_slot"] = int(p.get("will_heir_slot", -1))
		p["stash"] = clean_stash
		parsed_props[bid] = p

	# Verify lot non-overlap invariant on loaded properties
	var pkeys: Array = parsed_props.keys()
	pkeys.sort()
	for i in pkeys.size():
		for j in range(i + 1, pkeys.size()):
			if _lots_overlap((parsed_props[pkeys[i]] as Dictionary)["lot"] as Array, (parsed_props[pkeys[j]] as Dictionary)["lot"] as Array):
				return {"ok": false, "error": "snapshot contains overlapping property lots"}

	var parsed_slots: Dictionary = {}
	var claimed_buildings: Dictionary = {} # building_id -> owning slot (enforces zero duplicate ownership!)
	var raw_s: Dictionary = d["slots"]
	for sk: Variant in raw_s.keys():
		var spk := _Rng.parse_slot_key(sk)
		if not bool(spk["ok"]):
			return {"ok": false, "error": String(spk["error"])}
		var slot_id := int(spk["slot"])
		var sv: Variant = raw_s[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "property slot must be a Dictionary"}
		var sd: Dictionary = sv
		if sd.has("player_slot_hex"):
			var hx := _Rng.from_hex64(sd["player_slot_hex"])
			if not bool(hx["ok"]) or int(hx["value"]) < 0 or int(hx["value"]) != slot_id:
				return {"ok": false, "error": "invalid or mismatched player_slot_hex"}
		if parsed_slots.has(slot_id):
			return {"ok": false, "error": "duplicate slot_id %d in property_deeds" % slot_id}
		if not _Rng.is_valid_int(sd.get("coin_cp")) or int(sd["coin_cp"]) < 0:
			return {"ok": false, "error": "invalid negative or non-int coin_cp"}
		if not (sd.get("deed_ids") is Array):
			return {"ok": false, "error": "deed_ids must be an Array"}
		var clean_deeds: Array[int] = []
		for dv: Variant in sd["deed_ids"]:
			if not _Rng.is_valid_int(dv) or not parsed_props.has(int(dv)):
				return {"ok": false, "error": "slot references unknown building_id"}
			var bid := int(dv)
			if claimed_buildings.has(bid):
				return {"ok": false, "error": "duplicate property ownership across slots for building #%d" % bid}
			if int((parsed_props[bid] as Dictionary)["owner_slot"]) != slot_id:
				return {"ok": false, "error": "owner_slot mismatch for building #%d" % bid}
			claimed_buildings[bid] = slot_id
			clean_deeds.append(bid)
		clean_deeds.sort()
		if not _Rng.is_valid_int(sd.get("hearth_building_id", -1)) or int(sd.get("hearth_building_id", -1)) < -1:
			return {"ok": false, "error": "invalid hearth_building_id"}
		var hearth_id := int(sd.get("hearth_building_id", -1))
		if hearth_id >= 0 and not clean_deeds.has(hearth_id):
			return {"ok": false, "error": "hearth_building_id not owned by slot"}
		# Verify exact 1-to-1 consistency between slot hearth_building_id and deed hearth_home flags
		for bid: int in clean_deeds:
			var expected_hearth := (bid == hearth_id)
			if bool((parsed_props[bid] as Dictionary)["hearth_home"]) != expected_hearth:
				return {"ok": false, "error": "hearth_home flag mismatch on building #%d" % bid}
		var clean_hist: Array = []
		if sd.has("history"):
			if not (sd["history"] is Array):
				return {"ok": false, "error": "property slot history must be Array"}
			for hv: Variant in sd["history"]:
				if not (hv is Dictionary):
					return {"ok": false, "error": "malformed property history entry"}
				var hd: Dictionary = (hv as Dictionary).duplicate(true)
				for ik: String in ["building_id", "settlement_id", "paid_cp", "remaining_coin_cp", "inheritance_tax_cp"]:
					if hd.has(ik):
						if not _Rng.is_valid_int(hd[ik]):
							return {"ok": false, "error": "invalid int field %s in property history" % ik}
						hd[ik] = int(hd[ik])
				clean_hist.append(hd)
		parsed_slots[slot_id] = {
			"player_slot": slot_id,
			"coin_cp": int(sd["coin_cp"]),
			"hearth_building_id": hearth_id,
			"deed_ids": clean_deeds,
			"history": clean_hist,
		}

	# Verify bidirectional property ownership consistency (no dangling owner_slot)
	for bid_v: Variant in parsed_props.keys():
		var bid := int(bid_v)
		var os := int((parsed_props[bid] as Dictionary)["owner_slot"])
		if os >= 0:
			if not parsed_slots.has(os) or not claimed_buildings.has(bid) or int(claimed_buildings[bid]) != os:
				return {"ok": false, "error": "dangling or inconsistent owner_slot on building #%d" % bid}

	# Atomic swap
	property_upkeep_mult = float(d["property_upkeep_mult"])
	properties = parsed_props
	_slots = parsed_slots
	return {"ok": true}
