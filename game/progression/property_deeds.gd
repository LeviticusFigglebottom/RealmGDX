class_name PropertyDeeds
extends RefCounted
## Integrated Property Ownership — Buy or Inherit a Generated House (Step 5 / M7).
## - Per-slot property deed ledger referencing real CottageGrammar / Chronicle SiteDescriptor dwellings
##   (settlement_id, building_id, lot [x0,z0,x1,z1], acquisition: "purchased" | "inherited",
##    deed_value, upkeep_cp, hearth_home, storage_chest_id, tax_status)
## - Supports Purchasing available dwellings & Inheriting upon a kin/patron notable's death
## - Enforces SIM_CONTRACT §6.5 lot_overlaps() == 0 & strict zero duplicate ownership across slots
## - Live Chronicle SiteDescriptor building binding (64-bit building_id/settlement_id/plan_seed) & NoticeFeed surfacing
## Strictly MULTIPLAYER_READY.md compliant: zero player singletons, zero raw RNG, lossless $i64 JSON.

const SCHEMA_VERSION := 1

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

const _INT64_MAX_STR := "9223372036854775807"

var property_upkeep_mult: float = 1.0
var notice_feed: NoticeFeed = null
var properties: Dictionary = {}   # building_id (int64) -> Dictionary
var _slots: Dictionary = {}       # player_slot (0..254) -> {player_slot, coin_cp, hearth_building_id, deed_ids, history}
## cloud W ledger (one inventory): when an ItemLedger is bound, a house's chest is the owner's ItemLedger AWAY
## container `storage_chest_id`. Goods put in it move out of the carried stacks (a transfer, not a copy) and weigh
## nothing; money lies in it as a goods row STASH_COIN_ID taken from the ledger purse; unique items are put away /
## taken up with the ledger's own commands. The deed's `stash` Dictionary is then always empty: it is only the store
## of a PropertyDeeds that has no ledger (the bare model tests) and the shape an old save brings, migrated once.
const STASH_COIN_ID := "money_cp"
const _LEGACY_GOOD_PREFIX := "good:"   # how the valley's house card keyed a market good in the old stash
var item_ledger: ItemLedger = null


func _init() -> void:
	var zzt := Time.get_ticks_usec()
	_load_schema_defaults()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _init:49")
	_init_default_generated_houses()


static func _is_valid_finite_number(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if v is bool:
		return false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _is_valid_finite_number:55")
	if v is int:
		return true
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _is_valid_finite_number:57")
	if v is float:
		return is_finite(float(v))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _is_valid_finite_number:59")
	return false


static func _is_valid_int(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if v is bool:
		return false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _is_valid_int:65")
	if v is int:
		return true
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _is_valid_int:67")
	if v is float:
		var f := float(v)
		return is_finite(f) and absf(f - round(f)) < 1e-9 and absf(f) <= float(RealmRng.MAX_JSON_SAFE_INT)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _is_valid_int:70")
	return false


static func is_valid_slot(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	if not _is_valid_int(v):
		return false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd is_valid_slot:76")
	var s := int(v)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd is_valid_slot:77")
	return s >= 0 and s < SaveGame.SHARED_SECTION


static func _add_int_safe(a: int, b: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if b > 0 and a > RealmRng.INT64_MAX - b:
		return {"ok": false, "value": 0, "error": "int64 overflow"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _add_int_safe:83")
	if b < 0 and a < RealmRng.INT64_MIN - b:
		return {"ok": false, "value": 0, "error": "int64 underflow"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _add_int_safe:85")
	return {"ok": true, "value": a + b, "error": ""}


static func _parse_slot_key(k: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (k is String or k is StringName or k is int) or k is bool:
		return {"ok": false, "slot": -1, "error": "slot key must be String or int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_slot_key:91")
	var s := str(k)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_slot_key:92")
	if s.is_empty() or s != s.strip_edges() or (s.length() > 1 and s.unicode_at(0) == 48) or s.length() > 3:
		return {"ok": false, "slot": -1, "error": "invalid slot key: %s" % s}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_slot_key:94")
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return {"ok": false, "slot": -1, "error": "non-digit slot key: %s" % s}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_slot_key:98")
	var val := s.to_int()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_slot_key:99")
	if val < 0 or val >= SaveGame.SHARED_SECTION or str(val) != s:
		return {"ok": false, "slot": -1, "error": "slot key out of range: %s" % s}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_slot_key:101")
	return {"ok": true, "slot": val, "error": ""}


static func _parse_pos_i64_key(k: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (k is String or k is StringName or k is int) or k is bool:
		return {"ok": false, "id": 0, "error": "id key must be String or int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_pos_i64_key:107")
	var s := str(k)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_pos_i64_key:108")
	if s.is_empty() or s != s.strip_edges() or (s.length() > 1 and s.unicode_at(0) == 48) or s.length() > 19:
		return {"ok": false, "id": 0, "error": "invalid id key: %s" % s}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_pos_i64_key:110")
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return {"ok": false, "id": 0, "error": "non-digit id key: %s" % s}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_pos_i64_key:114")
	if s.length() == 19 and s > _INT64_MAX_STR:
		return {"ok": false, "id": 0, "error": "id key int64 overflow: %s" % s}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_pos_i64_key:116")
	var val := s.to_int()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_pos_i64_key:117")
	if val <= 0 or str(val) != s:
		return {"ok": false, "id": 0, "error": "id key must be positive: %s" % s}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _parse_pos_i64_key:119")
	return {"ok": true, "id": val, "error": ""}


func _load_schema_defaults() -> void:
	var zzt := Time.get_ticks_usec()
	var sch: Variant = DataRoot.load_json("config/schema.json")
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _load_schema_defaults:124")
	if sch is Dictionary and (sch as Dictionary).get("knobs") is Array:
		for kb_v: Variant in (sch as Dictionary)["knobs"]:
			if kb_v is Dictionary and String((kb_v as Dictionary).get("key", "")) == "player.property_upkeep":
				if _is_valid_finite_number((kb_v as Dictionary).get("default")):
					property_upkeep_mult = clampf(float((kb_v as Dictionary)["default"]), 0.0, 3.0)


func _init_default_generated_houses() -> void:
	var zzt := Time.get_ticks_usec()
	properties.clear()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _init_default_generated_houses:133")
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
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _init_default_generated_houses:156")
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
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _init_default_generated_houses:179")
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
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _init_default_generated_houses:202")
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
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _init_default_generated_houses:225")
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


## Bind live generated dwellings from Chronicle's SiteDescriptor (exact 64-bit building_id, settlement_id, plan_seed).
func bind_chronicle(chronicle: Object, clear_defaults: bool = false, max_buildings: int = 24) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not chronicle.has_method(&"get_settlements") or not chronicle.has_method(&"get_site_descriptor"):
		return {"ok": false, "error": "invalid Chronicle object", "building_ids": []}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd bind_chronicle:254")
	if clear_defaults:
		properties.clear()
		for sid: int in active_slots():
			_slots[sid]["deed_ids"] = []
			_slots[sid]["hearth_building_id"] = -1

	zzt = LoadTrace.zz(zzt, "property_deeds.gd bind_chronicle:260")
	var setls: Array = chronicle.call(&"get_settlements")
	zzt = LoadTrace.zz(zzt, "property_deeds.gd bind_chronicle:261")
	var bound_ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd bind_chronicle:262")
	var bound_sids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd bind_chronicle:263")
	for s_v: Variant in setls:
		if bound_ids.size() >= max_buildings:
			break
		if not (s_v is Dictionary):
			continue
		var sid := int((s_v as Dictionary).get("id", 0))
		if sid <= 0:
			continue
		var sd: Dictionary = chronicle.call(&"get_site_descriptor", sid)
		if sd.is_empty():
			continue
		var sname := String(sd.get("name", "Settlement"))
		var biome := String(sd.get("biome", "temperate_meadow"))
		var blds: Array = sd.get("buildings", [])
		for b_v: Variant in blds:
			if bound_ids.size() >= max_buildings:
				break
			if not (b_v is Dictionary):
				continue
			var b: Dictionary = b_v
			var btype := String(b.get("type", ""))
			if not DWELLING_TYPES.has(btype):
				continue
			var bid := int(b.get("id", 0))
			if bid <= 0 or properties.has(bid):
				continue
			var flags: Array = b.get("flags", [])
			var is_ruined := false
			for fl: Variant in flags:
				if String(fl) == "ruined":
					is_ruined = true
					break
			var cond := "ruined" if is_ruined else ("new" if int(b.get("condition", 200)) >= 160 else "worn")
			var storeys := clampi(int(b.get("storeys", 1)), 1, 2)
			var reg := register_property({
				"building_id": bid,
				"settlement_id": sid,
				"settlement_name": sname,
				"label": "%s %s #%d" % [sname, btype.capitalize(), int(b.get("slot", 0))],
				"building_type": btype,
				"culture": "hearthfolk",
				"biome": biome,
				"lot": b.get("lot", []),
				"storeys": storeys,
				"plan_seed": int(b.get("plan_seed", 1)),
				"condition": cond,
				"deed_value": 360 + storeys * 120,
				"upkeep_cp": 14 + storeys * 6,
				"min_standing": 0,
				"available_for_sale": not is_ruined,
				"storage_chest_id": "chest_%s_%s" % [RealmRng.to_hex64(sid), RealmRng.to_hex64(bid)],
				"npc_owner_id": maxi(0, int(b.get("owner", 0))),
				"npc_owner_name": "Chronicle Holder",
				"npc_alive": true,
				"will_heir_slot": -1,
				"will_heir_relation": "",
			})
			if bool(reg["ok"]):
				bound_ids.append(bid)
				if not bound_sids.has(sid):
					bound_sids.append(sid)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd bind_chronicle:324")
	return {"ok": true, "bound_count": bound_ids.size(), "building_ids": bound_ids, "settlement_ids": bound_sids}


static func _lots_overlap(a: Array, b: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(a[0]) < int(b[2]) and int(b[0]) < int(a[2]) and int(a[1]) < int(b[3]) and int(b[1]) < int(a[3])


func lot_overlaps() -> int:
	var zzt := Time.get_ticks_usec()
	var ids: Array = properties.keys()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd lot_overlaps:333")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd lot_overlaps:334")
	var overlaps := 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd lot_overlaps:335")
	for i in ids.size():
		var la: Array = (properties[ids[i]] as Dictionary)["lot"]
		for j in range(i + 1, ids.size()):
			var lb: Array = (properties[ids[j]] as Dictionary)["lot"]
			if _lots_overlap(la, lb):
				overlaps += 1
	zzt = LoadTrace.zz(zzt, "property_deeds.gd lot_overlaps:341")
	return overlaps


func register_property(spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _is_valid_int(spec.get("building_id")) or int(spec["building_id"]) <= 0:
		return {"ok": false, "error": "building_id must be a positive int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:347")
	var bid := int(spec["building_id"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:348")
	if properties.has(bid):
		return {"ok": false, "error": "duplicate building_id: %d" % bid}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:350")
	if not _is_valid_int(spec.get("settlement_id")) or int(spec["settlement_id"]) <= 0:
		return {"ok": false, "error": "settlement_id must be a positive int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:352")
	var bt_v: Variant = spec.get("building_type", "cottage")
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:353")
	if not (bt_v is String or bt_v is StringName):
		return {"ok": false, "error": "building_type must be a String"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:355")
	var btype := String(bt_v)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:356")
	if not DWELLING_TYPES.has(btype):
		return {"ok": false, "error": "non-dwelling building_type refused: %s" % btype}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:359")
	var raw_lot: Variant = spec.get("lot")
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:360")
	var lot: Array[int] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:361")
	if raw_lot is PackedInt32Array:
		var pia: PackedInt32Array = raw_lot
		if pia.size() != 4:
			return {"ok": false, "error": "lot must be [x0, z0, x1, z1]"}
		for i in 4:
			lot.append(int(pia[i]))
	elif raw_lot is Array:
		var la: Array = raw_lot
		if la.size() != 4:
			return {"ok": false, "error": "lot must be [x0, z0, x1, z1]"}
		for lv: Variant in la:
			if not _is_valid_int(lv):
				return {"ok": false, "error": "lot coordinates must be integers"}
			lot.append(int(lv))
	else:
		return {"ok": false, "error": "lot must be [x0, z0, x1, z1]"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:378")
	if lot[2] - lot[0] < 96 or lot[3] - lot[1] < 96:
		return {"ok": false, "error": "lot too small for CottageGrammar dwelling (< 96x96 vox)"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:380")
	for ex_id: Variant in properties.keys():
		if _lots_overlap(lot, (properties[ex_id] as Dictionary)["lot"] as Array):
			return {"ok": false, "error": "lot overlaps existing building #%d" % int(ex_id)}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:384")
	if not _is_valid_int(spec.get("deed_value")) or int(spec["deed_value"]) <= 0:
		return {"ok": false, "error": "deed_value must be positive int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:386")
	if not _is_valid_int(spec.get("upkeep_cp", 10)) or int(spec.get("upkeep_cp", 10)) < 0:
		return {"ok": false, "error": "upkeep_cp must be non-negative int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:388")
	if spec.has("storeys") and (not _is_valid_int(spec["storeys"]) or int(spec["storeys"]) < 1 or int(spec["storeys"]) > 2):
		return {"ok": false, "error": "storeys must be int in 1..2"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:390")
	if spec.has("plan_seed") and not _is_valid_int(spec["plan_seed"]):
		return {"ok": false, "error": "plan_seed must be int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:392")
	if spec.has("min_standing") and not _is_valid_int(spec["min_standing"]):
		return {"ok": false, "error": "min_standing must be int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:394")
	if spec.has("available_for_sale") and not (spec["available_for_sale"] is bool):
		return {"ok": false, "error": "available_for_sale must be bool"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:396")
	if spec.has("npc_owner_id") and (not _is_valid_int(spec["npc_owner_id"]) or int(spec["npc_owner_id"]) < 0):
		return {"ok": false, "error": "npc_owner_id must be non-negative int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:398")
	if spec.has("npc_alive") and not (spec["npc_alive"] is bool):
		return {"ok": false, "error": "npc_alive must be bool"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:400")
	if spec.has("will_heir_slot") and (not _is_valid_int(spec["will_heir_slot"]) or int(spec["will_heir_slot"]) < -1 or int(spec["will_heir_slot"]) >= SaveGame.SHARED_SECTION):
		return {"ok": false, "error": "will_heir_slot must be int in -1..254"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:403")
	var sid := int(spec["settlement_id"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:404")
	var chest_id := String(spec.get("storage_chest_id", "chest_s%d_b%d" % [sid, bid]))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:405")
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
		"stash": {},
	}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:436")
	properties[bid] = rec
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_property:437")
	return {"ok": true, "building_id": bid}


func register_slot(player_slot: int, starting_coin_cp: int = 1000) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_slot:443")
	if not _is_valid_int(starting_coin_cp) or starting_coin_cp < 0:
		return {"ok": false, "error": "starting_coin_cp must be non-negative int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_slot:445")
	if _slots.has(player_slot):
		return {"ok": false, "error": "player_slot already registered"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_slot:447")
	_slots[player_slot] = {
		"player_slot": player_slot,
		"coin_cp": starting_coin_cp,
		"hearth_building_id": -1,
		"deed_ids": [],
		"history": [],
	}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd register_slot:454")
	return {"ok": true, "player_slot": player_slot, "coin_cp": starting_coin_cp}


func unregister_slot(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd unregister_slot:460")
	var deed_ids: Array = (_slots[player_slot]["deed_ids"] as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd unregister_slot:461")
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
				_empty_chest(player_slot, prop)   # the house is lost: what lay in its chest is lost with it
				prop["available_for_sale"] = ((int(prop["npc_owner_id"]) == 0 or not bool(prop["npc_alive"])) and String(prop["condition"]) != "ruined")
	zzt = LoadTrace.zz(zzt, "property_deeds.gd unregister_slot:474")
	_slots.erase(player_slot)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd unregister_slot:475")
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return is_valid_slot(player_slot) and _slots.has(player_slot)


func active_slots() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd active_slots:484")
	for k: Variant in _slots.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd active_slots:486")
	out.sort()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd active_slots:487")
	return out


func get_coin(player_slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return -1
	zzt = LoadTrace.zz(zzt, "property_deeds.gd get_coin:493")
	return int(_slots[player_slot]["coin_cp"])


func adjust_coin(player_slot: int, delta_cp: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd adjust_coin:499")
	if not _is_valid_int(delta_cp):
		return {"ok": false, "error": "delta_cp must be an int"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd adjust_coin:501")
	var cur := int(_slots[player_slot]["coin_cp"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd adjust_coin:502")
	var added := _add_int_safe(cur, delta_cp)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd adjust_coin:503")
	if not bool(added["ok"]):
		return {"ok": false, "error": "coin_overflow"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd adjust_coin:505")
	var next_val := int(added["value"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd adjust_coin:506")
	if next_val < 0:
		return {"ok": false, "error": "insufficient_coin"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd adjust_coin:508")
	_slots[player_slot]["coin_cp"] = next_val
	zzt = LoadTrace.zz(zzt, "property_deeds.gd adjust_coin:509")
	return {"ok": true, "coin_cp": next_val}


func configure_upkeep(mult: float) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _is_valid_finite_number(mult) or mult < 0.0 or mult > 3.0:
		return {"ok": false, "error": "property_upkeep_mult must be finite in [0.0, 3.0]"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd configure_upkeep:515")
	property_upkeep_mult = mult
	zzt = LoadTrace.zz(zzt, "property_deeds.gd configure_upkeep:516")
	return {"ok": true, "property_upkeep_mult": property_upkeep_mult}


## Why `player_slot` may not buy `building_id` now, as purchase_property would answer it ({ok false, error, ...}); {} when
## it may. The one rule for the sale and for the button that offers it.
func purchase_refusal(player_slot: int, building_id: int, settlement_standing: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:524")
	if not _is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id: %d" % building_id}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:526")
	if not _is_valid_int(settlement_standing):
		return {"ok": false, "error": "invalid settlement_standing"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:529")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:530")
	if int(prop["owner_slot"]) >= 0:
		return {"ok": false, "error": "already_owned", "owner_slot": int(prop["owner_slot"]), "building_id": building_id}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:532")
	if String(prop["condition"]) == "ruined":
		return {"ok": false, "error": "building_ruined_uninhabitable", "building_id": building_id}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:534")
	if not bool(prop["available_for_sale"]):
		return {"ok": false, "error": "not_for_sale", "building_id": building_id}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:536")
	if settlement_standing < int(prop["min_standing"]):
		return {
			"ok": false,
			"error": "standing_too_low",
			"required_standing": int(prop["min_standing"]),
			"current_standing": settlement_standing,
		}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:544")
	var price := int(prop["deed_value"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:545")
	var purse := int((_slots[player_slot] as Dictionary)["coin_cp"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:546")
	if purse < price:
		return {"ok": false, "error": "insufficient_coin", "required_cp": price, "available_cp": purse}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_refusal:548")
	return {}


func purchase_property(player_slot: int, building_id: int, settlement_standing: int = 0, tick: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var no := purchase_refusal(player_slot, building_id, settlement_standing)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:553")
	if not no.is_empty():
		return no
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:555")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:556")
	var sdata: Dictionary = _slots[player_slot]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:557")
	var price := int(prop["deed_value"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:558")
	sdata["coin_cp"] = int(sdata["coin_cp"]) - price
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:559")
	prop["owner_slot"] = player_slot
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:560")
	prop["acquisition"] = "purchased"
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:561")
	prop["available_for_sale"] = false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:562")
	prop["tax_status"] = "current"
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:563")
	prop["tax_arrears_cp"] = 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:564")
	var set_hearth := (int(sdata["hearth_building_id"]) < 0)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:565")
	if set_hearth:
		prop["hearth_home"] = true
		sdata["hearth_building_id"] = building_id
	else:
		prop["hearth_home"] = false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:570")
	(sdata["deed_ids"] as Array).append(building_id)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:571")
	(sdata["deed_ids"] as Array).sort()

	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:573")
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
	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:583")
	(sdata["history"] as Array).append(receipt)

	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:585")
	if notice_feed != null and notice_feed.has_slot(player_slot):
		notice_feed.push_event(player_slot, "event.Judgement", {
			"settlement_id": int(prop["settlement_id"]),
			"player_caused": true,
			"importance": 0.70,
			"tick": tick,
			"text": "Property deed registered: %s purchased for %d cp." % [String(prop["label"]), price],
		})

	zzt = LoadTrace.zz(zzt, "property_deeds.gd purchase_property:594")
	return {"ok": true, "deed": _public_deed(prop), "receipt": receipt}


## A living notable names `heir_slot` in their will for every house of theirs that nobody holds. Returns how many.
func set_will(npc_owner_id: int, heir_slot: int, relation: String) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd set_will:600")
	if npc_owner_id <= 0 or not is_valid_slot(heir_slot):
		return n
	zzt = LoadTrace.zz(zzt, "property_deeds.gd set_will:602")
	for bid_v: Variant in properties:
		var prop: Dictionary = properties[bid_v]
		if int(prop["npc_owner_id"]) == npc_owner_id and int(prop["owner_slot"]) < 0 and bool(prop["npc_alive"]):
			prop["will_heir_slot"] = heir_slot
			prop["will_heir_relation"] = relation
			n += 1
	zzt = LoadTrace.zz(zzt, "property_deeds.gd set_will:608")
	return n


## A notable died and left no will: the town sells their house at its price.
func escheat_to_town(building_id: int, death_tick: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var prop: Dictionary = properties.get(building_id, {})
	zzt = LoadTrace.zz(zzt, "property_deeds.gd escheat_to_town:614")
	if prop.is_empty() or int(prop["owner_slot"]) >= 0 or not bool(prop["npc_alive"]):
		return false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd escheat_to_town:616")
	prop["npc_alive"] = false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd escheat_to_town:617")
	prop["death_tick"] = maxi(0, death_tick)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd escheat_to_town:618")
	prop["will_heir_slot"] = -1
	zzt = LoadTrace.zz(zzt, "property_deeds.gd escheat_to_town:619")
	prop["will_heir_relation"] = ""
	zzt = LoadTrace.zz(zzt, "property_deeds.gd escheat_to_town:620")
	prop["available_for_sale"] = true
	zzt = LoadTrace.zz(zzt, "property_deeds.gd escheat_to_town:621")
	return true


func record_notable_death(npc_owner_id: int, death_tick: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _is_valid_int(npc_owner_id) or npc_owner_id <= 0:
		return {"ok": false, "error": "invalid npc_owner_id"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd record_notable_death:627")
	if not _is_valid_int(death_tick) or death_tick < 0:
		return {"ok": false, "error": "invalid death_tick"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd record_notable_death:630")
	var probated: Array[int] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd record_notable_death:631")
	var ids: Array = properties.keys()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd record_notable_death:632")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd record_notable_death:633")
	for bid_v: Variant in ids:
		var prop: Dictionary = properties[bid_v]
		if int(prop["npc_owner_id"]) == npc_owner_id and int(prop["owner_slot"]) < 0 and bool(prop["npc_alive"]):
			prop["npc_alive"] = false
			prop["probate_open"] = true
			prop["death_tick"] = death_tick
			probated.append(int(bid_v))
			var heir_slot := int(prop["will_heir_slot"])
			if notice_feed != null and is_valid_slot(heir_slot) and notice_feed.has_slot(heir_slot):
				notice_feed.push_event(heir_slot, "event.Death", {
					"settlement_id": int(prop["settlement_id"]),
					"player_caused": false,
					"importance": 0.80,
					"tick": death_tick,
					"text": "%s is dead, and has left you %s in %s. The will is on its door." % [String(prop["npc_owner_name"]), String(prop["label"]), String(prop["settlement_name"])],
				})

	zzt = LoadTrace.zz(zzt, "property_deeds.gd record_notable_death:650")
	if probated.is_empty():
		return {"ok": false, "error": "no_unclaimed_properties_for_notable", "npc_owner_id": npc_owner_id}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd record_notable_death:652")
	return {"ok": true, "npc_owner_id": npc_owner_id, "death_tick": death_tick, "probated_buildings": probated}


## Why `player_slot` may not take a house left by will now, as claim_inheritance answers it; {} when it may.
func inheritance_refusal(player_slot: int, building_id: int, inheritance_tax_rate: float = 0.10) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:659")
	if not _is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id: %d" % building_id}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:661")
	if not _is_valid_finite_number(inheritance_tax_rate) or inheritance_tax_rate < 0.0 or inheritance_tax_rate > 0.50:
		return {"ok": false, "error": "inheritance_tax_rate must be finite in [0.0, 0.50]"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:664")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:665")
	if int(prop["owner_slot"]) >= 0:
		return {"ok": false, "error": "already_owned", "owner_slot": int(prop["owner_slot"])}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:667")
	if bool(prop["npc_alive"]) or not bool(prop["probate_open"]):
		return {"ok": false, "error": "patron_alive_or_probate_closed", "building_id": building_id}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:669")
	if int(prop["will_heir_slot"]) != player_slot:
		return {
			"ok": false,
			"error": "not_designated_heir",
			"building_id": building_id,
			"expected_heir_slot": int(prop["will_heir_slot"]),
			"claiming_slot": player_slot,
		}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:678")
	var tax_cp := int(round(float(prop["deed_value"]) * inheritance_tax_rate))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:679")
	var purse := int((_slots[player_slot] as Dictionary)["coin_cp"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:680")
	if purse < tax_cp:
		return {"ok": false, "error": "insufficient_coin_for_inheritance_tax", "tax_cp": tax_cp, "available_cp": purse}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd inheritance_refusal:682")
	return {}


func claim_inheritance(player_slot: int, building_id: int, inheritance_tax_rate: float = 0.10, bind_hearth: bool = true, tick: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var no := inheritance_refusal(player_slot, building_id, inheritance_tax_rate)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:687")
	if not no.is_empty():
		return no
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:689")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:690")
	var sdata: Dictionary = _slots[player_slot]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:691")
	var tax_cp := int(round(float(prop["deed_value"]) * inheritance_tax_rate))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:692")
	sdata["coin_cp"] = int(sdata["coin_cp"]) - tax_cp
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:693")
	prop["owner_slot"] = player_slot
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:694")
	prop["acquisition"] = "inherited"
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:695")
	prop["probate_open"] = false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:696")
	prop["available_for_sale"] = false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:697")
	prop["tax_status"] = "current"
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:698")
	prop["tax_arrears_cp"] = 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:699")
	(sdata["deed_ids"] as Array).append(building_id)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:700")
	(sdata["deed_ids"] as Array).sort()

	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:702")
	if bind_hearth or int(sdata["hearth_building_id"]) < 0:
		_bind_hearth_internal(player_slot, building_id)

	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:705")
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
	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:717")
	(sdata["history"] as Array).append(receipt)

	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:719")
	if notice_feed != null and notice_feed.has_slot(player_slot):
		notice_feed.push_event(player_slot, "event.Succession", {
			"settlement_id": int(prop["settlement_id"]),
			"player_caused": true,
			"importance": 0.78,
			"tick": tick,
			"text": "%s is yours by the will of %s. The town took %s." % [String(prop["label"]), String(prop["npc_owner_name"]), VoiceWords.money(tax_cp)],
		})
		notice_feed.push_event(player_slot, "event.Inheritance", {
			"settlement_id": int(prop["settlement_id"]),
			"player_caused": true,
			"tick": tick,
		})

	zzt = LoadTrace.zz(zzt, "property_deeds.gd claim_inheritance:733")
	return {"ok": true, "deed": _public_deed(prop), "receipt": receipt}


func _bind_hearth_internal(player_slot: int, building_id: int) -> void:
	var zzt := Time.get_ticks_usec()
	var sdata: Dictionary = _slots[player_slot]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _bind_hearth_internal:738")
	var prev_id := int(sdata["hearth_building_id"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _bind_hearth_internal:739")
	if prev_id >= 0 and properties.has(prev_id) and int((properties[prev_id] as Dictionary)["owner_slot"]) == player_slot:
		(properties[prev_id] as Dictionary)["hearth_home"] = false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _bind_hearth_internal:741")
	(properties[building_id] as Dictionary)["hearth_home"] = true
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _bind_hearth_internal:742")
	sdata["hearth_building_id"] = building_id


func set_hearth_home(player_slot: int, building_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd set_hearth_home:748")
	if not _is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd set_hearth_home:750")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd set_hearth_home:751")
	if int(prop["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_property_owner"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd set_hearth_home:753")
	_bind_hearth_internal(player_slot, building_id)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd set_hearth_home:754")
	return {"ok": true, "player_slot": player_slot, "hearth_building_id": building_id}


## Charges `months` cycles of upkeep (upkeep_cp x property_upkeep_mult each) on the slot's deeds, or only on
## `only_building_ids` when given (B2: the walked town's homes run their own weekly cycle, the manor its own sheet).
func run_upkeep_cycle(player_slot: int, months: int = 1, only_building_ids: Array = []) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd run_upkeep_cycle:762")
	if not _is_valid_int(months) or months <= 0 or months > 120:
		return {"ok": false, "error": "months must be int in 1..120"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd run_upkeep_cycle:765")
	var sdata: Dictionary = _slots[player_slot]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd run_upkeep_cycle:766")
	var total_due := 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd run_upkeep_cycle:767")
	var total_paid := 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd run_upkeep_cycle:768")
	var delinquent_ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd run_upkeep_cycle:769")
	for bid_v: Variant in sdata["deed_ids"]:
		var bid := int(bid_v)
		if not only_building_ids.is_empty() and not only_building_ids.has(bid):
			continue
		var prop: Dictionary = properties[bid]
		var cost := int(round(float(prop["upkeep_cp"]) * property_upkeep_mult)) * months
		total_due += cost
		var purse := int(sdata["coin_cp"])
		if purse >= cost:
			sdata["coin_cp"] = purse - cost
			total_paid += cost
			prop["tax_status"] = "current" if int(prop["tax_arrears_cp"]) == 0 else "due"
		else:
			var next_arr := _add_int_safe(int(prop["tax_arrears_cp"]), cost)
			prop["tax_arrears_cp"] = int(next_arr["value"]) if bool(next_arr["ok"]) else RealmRng.INT64_MAX
			prop["tax_status"] = "delinquent"
			delinquent_ids.append(bid)

	zzt = LoadTrace.zz(zzt, "property_deeds.gd run_upkeep_cycle:787")
	return {
		"ok": true,
		"player_slot": player_slot,
		"months": months,
		"total_due_cp": total_due,
		"total_paid_cp": total_paid,
		"remaining_coin_cp": int(sdata["coin_cp"]),
		"delinquent_buildings": delinquent_ids,
	}


## Puts `qty` of `item_id` in the owner's house chest. With a ledger bound it is moved out of what the owner carries
## (STASH_COIN_ID: out of the ledger purse) into the chest container, and refused when he carries fewer; without one
## the bare model's stash counts it.
func stash_deposit(player_slot: int, building_id: int, item_id: String, qty: int = 1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _stash_check(player_slot, building_id, item_id, qty)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:803")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:805")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:806")
	if _ledger_on(player_slot):
		var cid := _chest(player_slot, prop)
		var have := _carried(player_slot, item_id)
		if have < qty:
			return {"ok": false, "error": "stash_short_carried", "have": have}
		if item_id == STASH_COIN_ID:
			var st := item_ledger.slot_state(player_slot)
			st["coin"] = have - qty
			item_ledger.add_goods(player_slot, STASH_COIN_ID, qty, {"unit_kg": 0.0}, cid)
		elif item_ledger.move_goods(player_slot, item_id, qty, "", cid) != qty:
			return {"ok": false, "error": "stash_move_failed"}
		return {"ok": true, "building_id": building_id, "storage_chest_id": cid, "item_id": item_id,
			"qty": item_ledger.goods_count(player_slot, item_id, cid)}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:819")
	var stash: Dictionary = prop["stash"]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:820")
	var cur_qty := int(stash.get(item_id, 0))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:821")
	var next_qty := _add_int_safe(cur_qty, qty)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:822")
	if not bool(next_qty["ok"]):
		return {"ok": false, "error": "stash_quantity_overflow"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:824")
	stash[item_id] = int(next_qty["value"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_deposit:825")
	return {
		"ok": true,
		"building_id": building_id,
		"storage_chest_id": String(prop["storage_chest_id"]),
		"item_id": item_id,
		"qty": int(stash[item_id]),
	}


## B2: takes `qty` of `item_id` back out of the owner's stash (refuses a stranger, an unknown item or more than is
## there). The entry is erased when it reaches zero. With a ledger bound the goods move from the chest container back
## into what the owner carries (STASH_COIN_ID: into the ledger purse), keeping their marks.
func stash_withdraw(player_slot: int, building_id: int, item_id: String, qty: int = 1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _stash_check(player_slot, building_id, item_id, qty)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_withdraw:839")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_withdraw:841")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_withdraw:842")
	if _ledger_on(player_slot):
		var cid := _chest(player_slot, prop)
		var in_chest := item_ledger.goods_count(player_slot, item_id, cid)
		if in_chest < qty:
			return {"ok": false, "error": "stash_short", "have": in_chest}
		if item_id == STASH_COIN_ID:
			item_ledger.take_goods(player_slot, STASH_COIN_ID, qty, cid)
			var st := item_ledger.slot_state(player_slot)
			st["coin"] = int(st.get("coin", 0)) + qty
		elif item_ledger.move_goods(player_slot, item_id, qty, cid, "") != qty:
			return {"ok": false, "error": "stash_move_failed"}
		return {"ok": true, "building_id": building_id, "item_id": item_id, "qty": in_chest - qty, "taken": qty}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_withdraw:854")
	var stash: Dictionary = prop["stash"]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_withdraw:855")
	var cur_qty := int(stash.get(item_id, 0))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_withdraw:856")
	if cur_qty < qty:
		return {"ok": false, "error": "stash_short", "have": cur_qty}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_withdraw:858")
	if cur_qty == qty:
		stash.erase(item_id)
	else:
		stash[item_id] = cur_qty - qty
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_withdraw:862")
	return {"ok": true, "building_id": building_id, "item_id": item_id, "qty": cur_qty - qty, "taken": qty}


func _stash_check(player_slot: int, building_id: int, item_id: String, qty: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _stash_check:868")
	if not _is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _stash_check:870")
	if item_id.strip_edges().is_empty() or not _is_valid_int(qty) or qty <= 0:
		return {"ok": false, "error": "invalid item_id or qty"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _stash_check:872")
	if int((properties[building_id] as Dictionary)["owner_slot"]) != player_slot:
		return {"ok": false, "error": "stash_access_denied_not_owner"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _stash_check:874")
	migrate_stashes()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _stash_check:875")
	return {"ok": true}


## Puts one of the owner's unique items (a minted ItemModel) in the house chest (ItemLedger `put_away`).
func stash_put_item(player_slot: int, building_id: int, item_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _stash_check(player_slot, building_id, "item", 1)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_put_item:881")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_put_item:883")
	if not _ledger_on(player_slot):
		return {"ok": false, "error": "no_item_ledger"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_put_item:885")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_put_item:886")
	var cid := _chest(player_slot, prop)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_put_item:887")
	return item_ledger.submit_command(player_slot, "put_away", {"item_id": item_id, "container_id": cid,
		"place": _chest_place(prop)})


## Takes a unique item that lies in this house's chest back up (ItemLedger `take_up`).
func stash_take_item(player_slot: int, building_id: int, item_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := _stash_check(player_slot, building_id, "item", 1)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_take_item:894")
	if not bool(chk["ok"]):
		return chk
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_take_item:896")
	if not _ledger_on(player_slot):
		return {"ok": false, "error": "no_item_ledger"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_take_item:898")
	var cid := _chest(player_slot, properties[building_id] as Dictionary)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_take_item:899")
	var here := false
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_take_item:900")
	for it: ItemModel in item_ledger.list_away(player_slot, cid):
		if int(it.item_id) == item_id:
			here = true
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_take_item:903")
	if not here:
		return {"ok": false, "error": "stash_short", "have": 0}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_take_item:905")
	return item_ledger.submit_command(player_slot, "take_up", {"item_id": item_id})


## What lies in a house's chest as {id: count} (the owner's view; the ledger container when bound, else the stash).
func stash_view(building_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not properties.has(building_id):
		return {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_view:912")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_view:913")
	var slot := int(prop["owner_slot"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_view:914")
	if slot < 0 or not _ledger_on(slot):
		return (prop["stash"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_view:916")
	migrate_stashes()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_view:917")
	var out := {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_view:918")
	for r: Dictionary in item_ledger.goods_rows(slot, String(prop["storage_chest_id"])):
		out[String(r["id"])] = int(out.get(String(r["id"]), 0)) + int(r["count"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_view:920")
	return out


## The unique items lying in a house's chest (ledger bound; else none).
func stash_items(building_id: int) -> Array[ItemModel]:
	var zzt := Time.get_ticks_usec()
	var out: Array[ItemModel] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_items:926")
	if not properties.has(building_id):
		return out
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_items:928")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_items:929")
	var slot := int(prop["owner_slot"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_items:930")
	if slot >= 0 and _ledger_on(slot):
		out = item_ledger.list_away(slot, String(prop["storage_chest_id"]))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd stash_items:932")
	return out


## Binds the owners' ItemLedger: the house chests become its containers and any old stash is moved into them.
func bind_ledger(led: ItemLedger) -> void:
	var zzt := Time.get_ticks_usec()
	item_ledger = led
	zzt = LoadTrace.zz(zzt, "property_deeds.gd bind_ledger:938")
	migrate_stashes()


## Old saves (and a stash filled before the ledger was bound) carry chest goods in the deed's `stash`: they move once
## into the owner's chest container (a "good:<id>" key becomes the goods id <id>) and the stash is emptied. A stash
## whose owner has no active ledger slot yet waits. Returns the count moved.
func migrate_stashes() -> int:
	var zzt := Time.get_ticks_usec()
	if item_ledger == null:
		return 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd migrate_stashes:947")
	var moved := 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd migrate_stashes:948")
	for bid: Variant in properties:
		var prop: Dictionary = properties[bid]
		var slot := int(prop["owner_slot"])
		var stash: Dictionary = prop["stash"]
		if stash.is_empty() or slot < 0 or not _ledger_on(slot):
			continue
		var cid := _chest(slot, prop)
		var ks := stash.keys()
		ks.sort()
		for k: Variant in ks:
			var id := String(k).trim_prefix(_LEGACY_GOOD_PREFIX)
			var opts := {"unit_kg": 0.0} if id == STASH_COIN_ID else {}
			moved += item_ledger.add_goods(slot, id, int(stash[k]), opts, cid)
		stash.clear()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd migrate_stashes:962")
	return moved


func _ledger_on(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return item_ledger != null and item_ledger.is_slot_active(player_slot)


## The owner's chest container for `prop` (made on first use).
func _chest(player_slot: int, prop: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var cid := String(prop["storage_chest_id"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _chest:972")
	item_ledger.ensure_away(player_slot, cid, _chest_place(prop))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _chest:973")
	return cid


static func _chest_place(prop: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"kind": "house_chest", "building_id": int(prop["building_id"]), "settlement_id": int(prop["settlement_id"])}


func _carried(player_slot: int, item_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	if item_id == STASH_COIN_ID:
		return int(item_ledger.slot_state(player_slot).get("coin", 0))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _carried:983")
	return item_ledger.goods_count(player_slot, item_id)


## The house is lost to its owner: its chest's goods and items leave the owner's ledger. Returns the counts removed.
func _empty_chest(player_slot: int, prop: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _ledger_on(player_slot):
		return {"goods": 0, "items": 0}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _empty_chest:990")
	var cid := String(prop["storage_chest_id"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _empty_chest:991")
	var goods := 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _empty_chest:992")
	for r: Dictionary in item_ledger.goods_rows(player_slot, cid):
		for t: Dictionary in item_ledger.take_goods(player_slot, String(r["id"]), int(r["count"]), cid):
			goods += int(t["count"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _empty_chest:995")
	var items := 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _empty_chest:996")
	for it: ItemModel in item_ledger.list_away(player_slot, cid):
		if item_ledger.remove_item(player_slot, int(it.item_id)) != null:
			items += 1
	zzt = LoadTrace.zz(zzt, "property_deeds.gd _empty_chest:999")
	return {"goods": goods, "items": items}


## B2: pays a house's upkeep arrears in full from the slot's coin and brings its tax status back to current.
func settle_arrears(player_slot: int, building_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1006")
	if not _is_valid_int(building_id) or not properties.has(building_id):
		return {"ok": false, "error": "unknown building_id"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1008")
	var prop: Dictionary = properties[building_id]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1009")
	if int(prop["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_property_owner"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1011")
	var owed := int(prop["tax_arrears_cp"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1012")
	if owed <= 0:
		return {"ok": true, "paid_cp": 0, "remaining_coin_cp": int(_slots[player_slot]["coin_cp"])}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1014")
	var purse := int(_slots[player_slot]["coin_cp"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1015")
	if purse < owed:
		return {"ok": false, "error": "insufficient_funds", "required_cp": owed, "available_cp": purse}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1017")
	_slots[player_slot]["coin_cp"] = purse - owed
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1018")
	prop["tax_arrears_cp"] = 0
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1019")
	prop["tax_status"] = "current"
	zzt = LoadTrace.zz(zzt, "property_deeds.gd settle_arrears:1020")
	return {"ok": true, "paid_cp": owed, "remaining_coin_cp": purse - owed}


func get_property(building_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not properties.has(building_id):
		return {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd get_property:1026")
	return _public_deed(properties[building_id] as Dictionary)


func get_slot_deeds(player_slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd get_slot_deeds:1031")
	if not has_slot(player_slot):
		return out
	zzt = LoadTrace.zz(zzt, "property_deeds.gd get_slot_deeds:1033")
	for bid_v: Variant in (_slots[player_slot]["deed_ids"] as Array):
		var bid := int(bid_v)
		if properties.has(bid):
			out.append(_public_deed(properties[bid] as Dictionary))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd get_slot_deeds:1037")
	return out


func _public_deed(prop: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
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
		"stash": stash_view(int(prop["building_id"])),
		"npc_owner_name": String(prop["npc_owner_name"]),
		"npc_alive": bool(prop["npc_alive"]),
		"probate_open": bool(prop["probate_open"]),
		"will_heir_slot": int(prop["will_heir_slot"]),
		"will_heir_relation": String(prop["will_heir_relation"]),
	}


# ---- Deterministic Hashing via Canonical RealmRng ----

func slot_hash(player_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return ""
	zzt = LoadTrace.zz(zzt, "property_deeds.gd slot_hash:1075")
	return RealmRng.hash_variant(to_slot_save_dict(player_slot))


func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(to_save_dict())


# ---- Lossless $i64 Serialization (SaveGame PROG Chunk; plain 64-bit ints, ZERO *_hex keys) ----

## Section 255 shared world property catalog & probate state (per-slot ownership lives in slot sections 0..254).
func to_shared_save_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var props_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_shared_save_dict:1087")
	var pids: Array = properties.keys()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_shared_save_dict:1088")
	pids.sort()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_shared_save_dict:1089")
	for bid_v: Variant in pids:
		var bid := int(bid_v)
		var p: Dictionary = properties[bid]
		props_out[str(bid)] = {
			"building_id": bid,
			"settlement_id": int(p["settlement_id"]),
			"settlement_name": String(p["settlement_name"]),
			"label": String(p["label"]),
			"building_type": String(p["building_type"]),
			"culture": String(p["culture"]),
			"biome": String(p["biome"]),
			"lot": (p["lot"] as Array).duplicate(),
			"storeys": int(p["storeys"]),
			"plan_seed": int(p["plan_seed"]),
			"condition": String(p["condition"]),
			"deed_value": int(p["deed_value"]),
			"upkeep_cp": int(p["upkeep_cp"]),
			"min_standing": int(p["min_standing"]),
			"available_for_sale": bool(p["available_for_sale"]),
			"storage_chest_id": String(p["storage_chest_id"]),
			"npc_owner_id": int(p["npc_owner_id"]),
			"npc_owner_name": String(p["npc_owner_name"]),
			"npc_alive": bool(p["npc_alive"]),
			"probate_open": bool(p["probate_open"]),
			"death_tick": int(p["death_tick"]),
			"will_heir_slot": int(p["will_heir_slot"]),
			"will_heir_relation": String(p["will_heir_relation"]),
		}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_shared_save_dict:1117")
	return {
		"schema_version": SCHEMA_VERSION,
		"property_upkeep_mult": property_upkeep_mult,
		"properties": props_out,
	}


func from_shared_save_dict(d: Variant, clear_slots: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary):
		return {"ok": false, "error": "property_deeds shared snapshot must be a Dictionary"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1127")
	var snap: Dictionary = d
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1128")
	if not _is_valid_int(snap.get("schema_version")) or int(snap["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported property_deeds schema_version"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1130")
	if not _is_valid_finite_number(snap.get("property_upkeep_mult")) or float(snap["property_upkeep_mult"]) < 0.0 or float(snap["property_upkeep_mult"]) > 3.0:
		return {"ok": false, "error": "invalid property_upkeep_mult"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1132")
	if not (snap.get("properties") is Dictionary):
		return {"ok": false, "error": "missing properties dictionary"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1135")
	var parsed_props: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1136")
	var raw_p: Dictionary = snap["properties"]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1137")
	for pk: Variant in raw_p.keys():
		var ppk := _parse_pos_i64_key(pk)
		if not bool(ppk["ok"]):
			return {"ok": false, "error": "invalid building_id key: %s" % str(pk)}
		var bid := int(ppk["id"])
		var pv: Variant = raw_p[pk]
		if not (pv is Dictionary):
			return {"ok": false, "error": "malformed property entry"}
		var p: Dictionary = (pv as Dictionary).duplicate(true)
		if p.has("building_id") and (not _is_valid_int(p["building_id"]) or int(p["building_id"]) != bid):
			return {"ok": false, "error": "mismatched building_id in property #%d" % bid}
		if not (p.get("building_type") is String) or not DWELLING_TYPES.has(String(p["building_type"])):
			return {"ok": false, "error": "invalid building_type in snapshot"}
		if not (p.get("lot") is Array) or (p["lot"] as Array).size() != 4:
			return {"ok": false, "error": "invalid lot in snapshot"}
		var clean_lot: Array[int] = []
		for lv: Variant in p["lot"]:
			if not _is_valid_int(lv):
				return {"ok": false, "error": "non-int lot coord"}
			clean_lot.append(int(lv))
		if clean_lot[2] - clean_lot[0] < 96 or clean_lot[3] - clean_lot[1] < 96:
			return {"ok": false, "error": "invalid or inverted lot dimensions in snapshot"}
		if not _is_valid_int(p.get("settlement_id")) or int(p["settlement_id"]) <= 0:
			return {"ok": false, "error": "invalid settlement_id in property"}
		if not _is_valid_int(p.get("storeys", 1)) or int(p.get("storeys", 1)) < 1 or int(p.get("storeys", 1)) > 2:
			return {"ok": false, "error": "invalid storeys in property"}
		if not _is_valid_int(p.get("plan_seed", 1)):
			return {"ok": false, "error": "invalid plan_seed in property"}
		if not _is_valid_int(p.get("deed_value")) or int(p["deed_value"]) <= 0:
			return {"ok": false, "error": "invalid deed_value in property"}
		if not _is_valid_int(p.get("upkeep_cp", 10)) or int(p.get("upkeep_cp", 10)) < 0:
			return {"ok": false, "error": "invalid upkeep_cp in property"}
		if not _is_valid_int(p.get("min_standing", 0)):
			return {"ok": false, "error": "invalid min_standing in property"}
		if not _is_valid_int(p.get("npc_owner_id", 0)) or int(p.get("npc_owner_id", 0)) < 0:
			return {"ok": false, "error": "invalid npc_owner_id in property"}
		if not _is_valid_int(p.get("death_tick", -1)) or int(p.get("death_tick", -1)) < -1:
			return {"ok": false, "error": "invalid death_tick in property"}
		if not _is_valid_int(p.get("will_heir_slot", -1)) or int(p.get("will_heir_slot", -1)) < -1 or int(p.get("will_heir_slot", -1)) >= SaveGame.SHARED_SECTION:
			return {"ok": false, "error": "invalid will_heir_slot in property"}
		if p.has("available_for_sale") and not (p["available_for_sale"] is bool):
			return {"ok": false, "error": "available_for_sale must be bool"}
		if p.has("npc_alive") and not (p["npc_alive"] is bool):
			return {"ok": false, "error": "npc_alive must be bool"}
		if p.has("probate_open") and not (p["probate_open"] is bool):
			return {"ok": false, "error": "probate_open must be bool"}

		parsed_props[bid] = {
			"building_id": bid,
			"settlement_id": int(p["settlement_id"]),
			"settlement_name": String(p.get("settlement_name", "Settlement")),
			"label": String(p.get("label", "House #%d" % bid)),
			"building_type": String(p["building_type"]),
			"culture": String(p.get("culture", "hearthfolk")),
			"biome": String(p.get("biome", "temperate_meadow")),
			"lot": clean_lot,
			"storeys": int(p.get("storeys", 1)),
			"plan_seed": int(p.get("plan_seed", 1)),
			"condition": String(p.get("condition", "new")),
			"deed_value": int(p["deed_value"]),
			"upkeep_cp": int(p.get("upkeep_cp", 10)),
			"min_standing": int(p.get("min_standing", 0)),
			"available_for_sale": bool(p.get("available_for_sale", true)),
			"storage_chest_id": String(p.get("storage_chest_id", "chest_%d" % bid)),
			"owner_slot": -1,
			"acquisition": "",
			"hearth_home": false,
			"tax_status": "exempt",
			"tax_arrears_cp": 0,
			"npc_owner_id": int(p.get("npc_owner_id", 0)),
			"npc_owner_name": String(p.get("npc_owner_name", "")),
			"npc_alive": bool(p.get("npc_alive", true)),
			"probate_open": bool(p.get("probate_open", false)),
			"death_tick": int(p.get("death_tick", -1)),
			"will_heir_slot": int(p.get("will_heir_slot", -1)),
			"will_heir_relation": String(p.get("will_heir_relation", "")),
			"stash": {},
		}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1216")
	var pkeys: Array = parsed_props.keys()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1217")
	pkeys.sort()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1218")
	for i in pkeys.size():
		for j in range(i + 1, pkeys.size()):
			if _lots_overlap((parsed_props[pkeys[i]] as Dictionary)["lot"] as Array, (parsed_props[pkeys[j]] as Dictionary)["lot"] as Array):
				return {"ok": false, "error": "snapshot contains overlapping property lots"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1223")
	property_upkeep_mult = float(snap["property_upkeep_mult"])
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1224")
	properties = parsed_props
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1225")
	if clear_slots:
		_slots.clear()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_shared_save_dict:1227")
	return {"ok": true, "error": ""}


## Per-slot deeds, coin, hearth home, tax status, and private storage stashes (PROG section 0..254).
func to_slot_save_dict(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(player_slot):
		return {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_slot_save_dict:1234")
	var sd: Dictionary = _slots[player_slot]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_slot_save_dict:1235")
	var owned_deeds: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_slot_save_dict:1236")
	var d_ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_slot_save_dict:1237")
	for bid_v: Variant in sd["deed_ids"]:
		var bid := int(bid_v)
		d_ids.append(bid)
		if properties.has(bid):
			var p: Dictionary = properties[bid]
			owned_deeds[str(bid)] = {
				"building_id": bid,
				"acquisition": String(p["acquisition"]),
				"hearth_home": bool(p["hearth_home"]),
				"tax_status": String(p["tax_status"]),
				"tax_arrears_cp": int(p["tax_arrears_cp"]),
				"stash": (p["stash"] as Dictionary).duplicate(true),
			}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_slot_save_dict:1250")
	d_ids.sort()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_slot_save_dict:1251")
	return {
		"schema_version": SCHEMA_VERSION,
		"player_slot": player_slot,
		"coin_cp": int(sd["coin_cp"]),
		"hearth_building_id": int(sd["hearth_building_id"]),
		"deed_ids": d_ids,
		"owned_deeds": owned_deeds,
		"history": (sd["history"] as Array).duplicate(true),
	}


func from_slot_save_dict(player_slot: int, d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1265")
	if not (d is Dictionary):
		return {"ok": false, "error": "property_deeds slot snapshot must be a Dictionary"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1267")
	var sd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1268")
	if sd.has("schema_version") and (not _is_valid_int(sd["schema_version"]) or int(sd["schema_version"]) != SCHEMA_VERSION):
		return {"ok": false, "error": "unsupported property_deeds slot schema_version"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1270")
	if sd.has("player_slot") and (not _is_valid_int(sd["player_slot"]) or int(sd["player_slot"]) != player_slot):
		return {"ok": false, "error": "mismatched player_slot in property_deeds"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1272")
	if not _is_valid_int(sd.get("coin_cp")) or int(sd["coin_cp"]) < 0:
		return {"ok": false, "error": "invalid negative or non-int coin_cp"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1274")
	if not (sd.get("deed_ids") is Array):
		return {"ok": false, "error": "deed_ids must be an Array"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1276")
	if not (sd.get("owned_deeds") is Dictionary):
		return {"ok": false, "error": "owned_deeds must be a Dictionary"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1279")
	var clean_deeds: Array[int] = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1280")
	var seen_deeds: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1281")
	for dv: Variant in sd["deed_ids"]:
		if not _is_valid_int(dv) or not properties.has(int(dv)):
			return {"ok": false, "error": "slot references unknown building_id"}
		var bid := int(dv)
		if seen_deeds.has(bid):
			return {"ok": false, "error": "duplicate building_id #%d in slot deed_ids" % bid}
		var cur_owner := int((properties[bid] as Dictionary)["owner_slot"])
		if cur_owner >= 0 and cur_owner != player_slot:
			return {"ok": false, "error": "duplicate property ownership across slots for building #%d" % bid}
		seen_deeds[bid] = true
		clean_deeds.append(bid)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1292")
	clean_deeds.sort()

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1294")
	if not _is_valid_int(sd.get("hearth_building_id", -1)) or int(sd.get("hearth_building_id", -1)) < -1:
		return {"ok": false, "error": "invalid hearth_building_id"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1296")
	var hearth_id := int(sd.get("hearth_building_id", -1))
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1297")
	if hearth_id >= 0 and not clean_deeds.has(hearth_id):
		return {"ok": false, "error": "hearth_building_id not owned by slot"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1300")
	var raw_owned: Dictionary = sd["owned_deeds"]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1301")
	if raw_owned.size() != clean_deeds.size():
		return {"ok": false, "error": "owned_deeds count mismatch with deed_ids"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1303")
	var staged_deeds: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1304")
	for bid: int in clean_deeds:
		var bkey := str(bid)
		if not (raw_owned.get(bkey) is Dictionary):
			return {"ok": false, "error": "missing owned_deeds entry for building #%d" % bid}
		var od: Dictionary = raw_owned[bkey]
		if not (od.get("acquisition") is String) or not (String(od["acquisition"]) in ["purchased", "inherited"]):
			return {"ok": false, "error": "invalid acquisition for building #%d" % bid}
		if not (od.get("hearth_home") is bool):
			return {"ok": false, "error": "hearth_home must be bool on building #%d" % bid}
		var expected_hearth := (bid == hearth_id)
		if bool(od["hearth_home"]) != expected_hearth:
			return {"ok": false, "error": "hearth_home flag mismatch on building #%d" % bid}
		if not (od.get("tax_status") is String) or not VALID_TAX_STATUSES.has(String(od["tax_status"])):
			return {"ok": false, "error": "invalid tax_status on building #%d" % bid}
		if not _is_valid_int(od.get("tax_arrears_cp", 0)) or int(od.get("tax_arrears_cp", 0)) < 0:
			return {"ok": false, "error": "invalid tax_arrears_cp on building #%d" % bid}
		var clean_stash: Dictionary = {}
		if od.has("stash"):
			if not (od["stash"] is Dictionary):
				return {"ok": false, "error": "property stash must be Dictionary"}
			for stk: Variant in (od["stash"] as Dictionary).keys():
				if not (stk is String) or String(stk).strip_edges().is_empty():
					return {"ok": false, "error": "invalid stash item key"}
				var stv: Variant = (od["stash"] as Dictionary)[stk]
				if not _is_valid_int(stv) or int(stv) <= 0:
					return {"ok": false, "error": "invalid stash item qty"}
				clean_stash[String(stk)] = int(stv)
		staged_deeds[bid] = {
			"acquisition": String(od["acquisition"]),
			"hearth_home": expected_hearth,
			"tax_status": String(od["tax_status"]),
			"tax_arrears_cp": int(od.get("tax_arrears_cp", 0)),
			"stash": clean_stash,
		}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1339")
	var clean_hist: Array = []
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1340")
	if sd.has("history"):
		if not (sd["history"] is Array):
			return {"ok": false, "error": "property slot history must be Array"}
		for hv: Variant in sd["history"]:
			if not (hv is Dictionary):
				return {"ok": false, "error": "malformed property history entry"}
			var hd: Dictionary = (hv as Dictionary).duplicate(true)
			for ik: String in ["building_id", "settlement_id", "paid_cp", "remaining_coin_cp", "inheritance_tax_cp"]:
				if hd.has(ik):
					if not _is_valid_int(hd[ik]):
						return {"ok": false, "error": "invalid int field %s in property history" % ik}
					hd[ik] = int(hd[ik])
			clean_hist.append(hd)

	# Release any previously owned deeds for this slot before re-binding
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1355")
	if _slots.has(player_slot):
		for old_bid_v: Variant in (_slots[player_slot]["deed_ids"] as Array):
			var obid := int(old_bid_v)
			if properties.has(obid) and int((properties[obid] as Dictionary)["owner_slot"]) == player_slot:
				var op: Dictionary = properties[obid]
				op["owner_slot"] = -1
				op["acquisition"] = ""
				op["hearth_home"] = false
				op["tax_status"] = "exempt"
				op["tax_arrears_cp"] = 0
				(op["stash"] as Dictionary).clear()

	# Commit ownership atomically
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1368")
	for bid: int in clean_deeds:
		var prop: Dictionary = properties[bid]
		var stg: Dictionary = staged_deeds[bid]
		prop["owner_slot"] = player_slot
		prop["acquisition"] = String(stg["acquisition"])
		prop["hearth_home"] = bool(stg["hearth_home"])
		prop["tax_status"] = String(stg["tax_status"])
		prop["tax_arrears_cp"] = int(stg["tax_arrears_cp"])
		prop["stash"] = stg["stash"]
		prop["available_for_sale"] = false

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1379")
	_slots[player_slot] = {
		"player_slot": player_slot,
		"coin_cp": int(sd["coin_cp"]),
		"hearth_building_id": hearth_id,
		"deed_ids": clean_deeds,
		"history": clean_hist,
	}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_slot_save_dict:1386")
	return {"ok": true, "error": ""}


func to_save_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slots_out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_save_dict:1391")
	for sid: int in active_slots():
		slots_out[str(sid)] = to_slot_save_dict(sid)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd to_save_dict:1393")
	return {
		"schema_version": SCHEMA_VERSION,
		"shared": to_shared_save_dict(),
		"slots": slots_out,
	}


func from_save_dict(snap: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (snap is Dictionary):
		return {"ok": false, "error": "property snapshot must be a Dictionary"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1403")
	var d: Dictionary = snap
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1404")
	if not _is_valid_int(d.get("schema_version")) or int(d["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported property_deeds schema_version"}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1406")
	if not (d.get("shared") is Dictionary) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing shared or slots in property_deeds"}

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1409")
	var staged := PropertyDeeds.new()
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1410")
	var sres := staged.from_shared_save_dict(d["shared"], true)
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1411")
	if not bool(sres["ok"]):
		return sres

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1414")
	var raw_s: Dictionary = d["slots"]
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1415")
	var seen_slots: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1416")
	for sk: Variant in raw_s.keys():
		var pk := _parse_slot_key(sk)
		if not bool(pk["ok"]):
			return {"ok": false, "error": String(pk["error"])}
		var slot_id := int(pk["slot"])
		if seen_slots.has(slot_id):
			return {"ok": false, "error": "duplicate slot_id %d in property_deeds" % slot_id}
		seen_slots[slot_id] = true
		var lr := staged.from_slot_save_dict(slot_id, raw_s[sk])
		if not bool(lr["ok"]):
			return lr

	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1428")
	property_upkeep_mult = staged.property_upkeep_mult
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1429")
	properties = staged.properties
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1430")
	_slots = staged._slots
	zzt = LoadTrace.zz(zzt, "property_deeds.gd from_save_dict:1431")
	return {"ok": true, "error": ""}
