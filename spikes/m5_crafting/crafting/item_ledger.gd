class_name ItemLedger
extends RefCounted
## Strictly multiplayer-ready Per-Player Item Ledger, Inventory, Containers & Crafting Knowledge
## (MULTIPLAYER_READY.md Rules 1, 2, 4, 6, 7, 9; data/crafting/inventory.json; knowledge.json).
##   - ZERO player singletons; ALL state strictly keyed by `player_slot: int` (0..N-1).
##   - Every mutation enters via `submit_command(player_slot, kind, args)` with monotonic client_seq.
##   - Bounded promotion (`promoted_cap`, default 64 per player) with LRU demotion.
##   - Full deterministic JSON save/load snapshot + 64-bit state hash integrity verification.

const SCHEMA_FORMAT := "realm-item-ledger/1"
const SCHEMA_VERSION := 1
const MAX_CONTAINER_DEPTH := 2
const CARRY_CAPACITY_KG := 40.0

const EQUIP_SLOTS: Array[String] = [
	"main_hand",
	"off_hand",
	"back_0",
	"back_1",
	"belt_0",
	"belt_1",
	"ring_0",
	"ring_1",
	"neck",
	"head:under",
	"head:mid",
	"head:over",
	"torso:under",
	"torso:mid",
	"torso:over",
	"arms:mid",
	"arms:over",
	"hands:mid",
	"hands:over",
	"legs:mid",
	"legs:over",
	"feet:mid",
	"feet:over",
	"cloak:cloak",
	"cloak:over",
]

var data: CraftingData
var world_seed: int = 1
var current_tick: int = 100
var current_year: int = 100
var promoted_cap: int = 64

var _slots: Dictionary = {}              # player_slot: int -> SlotState Dictionary
var _next_item_seq: int = 1
var command_log: Array[Dictionary] = []


func _init(p_data: CraftingData, p_world_seed: int = 1, p_year: int = 100, p_tick: int = 100) -> void:
	data = p_data
	world_seed = p_world_seed
	current_year = p_year
	current_tick = p_tick


## Register / activate a PlayerSlot (no singleton assumption; supports 0..N-1 concurrent slots).
func join_player(
	player_slot: int,
	person_id: int,
	display_name: String,
	settlement: String = "Harrow Ford",
	culture: String = "hearthfolk",
	start_coin: int = 100
) -> Dictionary:
	if player_slot < 0:
		return {"ok": false, "error": "player_slot must be >= 0"}
	if start_coin < 0:
		return {"ok": false, "error": "start_coin must be >= 0"}
	if is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is already active" % player_slot}
	var default_containers: Dictionary = {}
	for cid: String in ["ct.belt_pouch", "ct.pack", "ct.salt_box"]:
		var cdef: Dictionary = data.containers.get(cid, {"volume_l": 8.0, "max_kg": 10.0, "flags": []})
		default_containers[cid] = {
			"id": cid,
			"type_id": cid,
			"volume_l": float(cdef.get("volume_l", 8.0)),
			"max_kg": float(cdef.get("max_kg", 10.0)),
			"flags": (cdef.get("flags", []) as Array).duplicate(),
			"depth": 0,
			"parent_id": "",
			"item_ids": [],
		}
	var eq: Dictionary = {}
	for es: String in EQUIP_SLOTS:
		eq[es] = 0
	_slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": display_name,
		"settlement": settlement,
		"culture": culture,
		"coin": start_coin,
		"client_seq": 0,
		"craft_serial": 0,
		"meal_serial": 0,
		"items": {},                 # item_id: int -> ItemModel
		"commodities": {},           # stack_key -> {id, count, freshness_state, quality_band, unit_kg}
		"containers": default_containers,
		"equipment": eq,
		"encumbrance_kg": 0.0,
		"load_frac": 0.0,
		"promoted_item_ids": [],
		"knowledge": {
			"discovery_mode": "journal",
			"material_axes": {},     # mat_id -> {axis -> level}
			"craft_counts": {},      # mat_id -> int
			"known_patterns": [],    # Array[Dictionary]
			"discovered_quirks": [], # Array[String]
			"journal": [],           # Array[Dictionary]
			"npc_observations": {},  # pattern_key -> int
			"skills": {"craft": 40.0, "cooking": 40.0, "alchemy": 35.0},
		},
	}
	return {"ok": true, "player_slot": player_slot}


func leave_player(player_slot: int) -> void:
	if _slots.has(player_slot):
		(_slots[player_slot] as Dictionary)["active"] = false


func is_slot_active(player_slot: int) -> bool:
	return _slots.has(player_slot) and bool((_slots[player_slot] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	var ks := _slots.keys()
	ks.sort()
	for k: Variant in ks:
		var sl := int(k)
		if is_slot_active(sl):
			out.append(sl)
	return out


func slot_state(player_slot: int) -> Dictionary:
	return _slots.get(player_slot, {})


func get_item(player_slot: int, item_id: int) -> ItemModel:
	if not _slots.has(player_slot):
		return null
	var items: Dictionary = (_slots[player_slot] as Dictionary)["items"]
	return items.get(item_id, null)


func list_items(player_slot: int) -> Array[ItemModel]:
	var out: Array[ItemModel] = []
	if not _slots.has(player_slot):
		return out
	var items: Dictionary = (_slots[player_slot] as Dictionary)["items"]
	var ids := items.keys()
	ids.sort()
	for iid: Variant in ids:
		out.append(items[iid] as ItemModel)
	return out


## Authoritative command entry point (MULTIPLAYER_READY Rule 2).
func submit_command(player_slot: int, kind: String, args: Dictionary = {}) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "player_slot %d is not active" % player_slot}
	var st: Dictionary = _slots[player_slot]
	var next_seq := int(st["client_seq"]) + 1
	var prev_tick := current_tick
	current_tick += 1

	var res: Dictionary
	match kind:
		"forge_item":
			res = _cmd_forge_item(player_slot, st, args)
		"cook_dish":
			res = _cmd_cook_dish(player_slot, st, args)
		"brew_potion":
			res = _cmd_brew_potion(player_slot, st, args)
		"add_loot_hoard":
			res = _cmd_add_loot_hoard(player_slot, st, args)
		"equip_item":
			res = _cmd_equip_item(st, args)
		"unequip_item":
			res = _cmd_unequip_item(st, args)
		"store_in_container":
			res = _cmd_store_in_container(st, args)
		"remove_from_container":
			res = _cmd_remove_from_container(st, args)
		"add_container":
			res = _cmd_add_container(st, args)
		"wear_item":
			res = _cmd_wear_item(st, args)
		"corrode_item":
			res = _cmd_corrode_item(st, args)
		"repair_item":
			res = _cmd_repair_item(st, args)
		"name_item":
			res = _cmd_name_item(st, args)
		"record_slay":
			res = _cmd_record_slay(st, args)
		"transfer_item":
			res = _cmd_transfer_item(player_slot, st, args)
		"observe_npc_craft":
			res = _cmd_observe_npc_craft(st, args)
		"assay_material":
			res = _cmd_assay_material(st, args)
		"save_pattern":
			res = _cmd_save_pattern(st, args)
		"set_discovery_mode":
			res = _cmd_set_discovery_mode(st, args)
		_:
			current_tick = prev_tick
			return {"ok": false, "error": "unknown ledger command '%s'" % kind}

	if res.get("ok", false):
		st["client_seq"] = next_seq
		_recompute_encumbrance(st)
		command_log.append({
			"player_slot": player_slot,
			"client_seq": next_seq,
			"tick": current_tick,
			"kind": kind,
		})
	else:
		current_tick = prev_tick
	return res


func _alloc_item_id(player_slot: int) -> int:
	var seq := _next_item_seq
	_next_item_seq += 1
	return (CraftRng.draw_u64(world_seed, player_slot + 1, 0x0E10, seq, 0) & 0x000fffffffffffff) | (seq << 52)


func _cmd_forge_item(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var spec: Dictionary = args.duplicate(true)
	spec["world_seed"] = world_seed
	spec["crafter_id"] = int(st["person_id"])
	spec["craft_serial"] = int(st["craft_serial"]) + 1
	if not spec.has("culture"):
		spec["culture"] = String(st["culture"])
	var prof := CraftProfile.derive_forge(data, spec)
	if not prof.ok:
		return {"ok": false, "error": "; ".join(prof.get("errors", ["forge failed"]))}

	st["craft_serial"] = int(st["craft_serial"]) + 1
	var iid := _alloc_item_id(player_slot)
	var item := ItemModel.create_forged(data, iid, spec, prof, {
		"maker_id": int(st["person_id"]),
		"maker_name": String(st["name"]),
		"origin_settlement": String(args.get("settlement", st["settlement"])),
		"origin_biome": String(args.get("biome", "fen")),
		"year": current_year,
		"tick": current_tick,
		"owner_of_record": int(st["person_id"]),
		"holder_id": int(st["person_id"]),
	})
	(st["items"] as Dictionary)[iid] = item
	_record_craft_knowledge(st, "forge", spec, prof, item)
	return {"ok": true, "item_id": iid, "item": item, "profile": prof}


func _cmd_cook_dish(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var spec: Dictionary = args.duplicate(true)
	if not spec.has("eater_culture"):
		spec["eater_culture"] = String(st["culture"])
	var prof := CraftProfile.derive_cook(data, spec)
	if not prof.ok:
		return {"ok": false, "error": "; ".join(prof.get("errors", ["cook failed"]))}

	st["meal_serial"] = int(st["meal_serial"]) + 1
	var iid := _alloc_item_id(player_slot)
	var item := ItemModel.create_cooked(data, iid, spec, prof, {
		"world_seed": world_seed,
		"maker_id": int(st["person_id"]),
		"maker_name": String(st["name"]),
		"origin_settlement": String(args.get("settlement", st["settlement"])),
		"origin_biome": String(args.get("biome", "fen")),
		"year": current_year,
		"tick": current_tick,
		"owner_of_record": int(st["person_id"]),
		"holder_id": int(st["person_id"]),
	})
	(st["items"] as Dictionary)[iid] = item
	_record_craft_knowledge(st, "cook", spec, prof, item)
	return {"ok": true, "item_id": iid, "item": item, "profile": prof}


func _cmd_brew_potion(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var spec: Dictionary = args.duplicate(true)
	var prof := CraftProfile.derive_alchemy(data, spec)
	if not prof.ok:
		return {"ok": false, "error": "; ".join(prof.get("errors", ["alchemy failed"]))}

	st["craft_serial"] = int(st["craft_serial"]) + 1
	var iid := _alloc_item_id(player_slot)
	var item := ItemModel.create_alchemical(data, iid, spec, prof, {
		"world_seed": world_seed,
		"maker_id": int(st["person_id"]),
		"maker_name": String(st["name"]),
		"origin_settlement": String(args.get("settlement", st["settlement"])),
		"origin_biome": String(args.get("biome", "fen")),
		"year": current_year,
		"tick": current_tick,
		"owner_of_record": int(st["person_id"]),
		"holder_id": int(st["person_id"]),
	})
	(st["items"] as Dictionary)[iid] = item
	_record_craft_knowledge(st, "alchemy", spec, prof, item)
	return {"ok": true, "item_id": iid, "item": item, "profile": prof}


func _cmd_add_loot_hoard(player_slot: int, st: Dictionary, args: Dictionary) -> Dictionary:
	var hoard_id := String(args.get("hoard_id", "goblin_hoard"))
	var lair_id := int(args.get("lair_id", 101))
	var biome := String(args.get("biome", "fen"))
	var rich_v: Variant = args.get("loot_richness", 1.0)
	if not CraftingData.is_finite_number(rich_v) or float(rich_v) <= 0.0:
		return {"ok": false, "error": "invalid loot_richness %s" % str(rich_v)}
	var preview_id_base := (CraftRng.draw_u64(world_seed, player_slot + 1, 0x0E10, _next_item_seq, lair_id) & 0x0000ffffffffffff)
	var rolled := LootRoller.roll_hoard(data, hoard_id, world_seed, lair_id, biome,
			String(args.get("origin_settlement", st["settlement"])), current_year, current_tick, {
				"loot_richness": float(rich_v),
				"looter_id": int(st["person_id"]),
				"looter_name": String(st["name"]),
				"found_place": String(args.get("found_place", hoard_id.replace("_", " "))),
				"item_id_base": preview_id_base,
			})
	if not rolled.ok:
		return rolled
	st["coin"] = int(st["coin"]) + int(rolled.coin_cp)
	var added_ids: Array[int] = []
	for it: ItemModel in rolled.items:
		var uid := _alloc_item_id(player_slot)
		it.item_id = uid
		(st["items"] as Dictionary)[uid] = it
		added_ids.append(uid)
		if it.promoted:
			_track_promotion(st, uid)
	for comm: Dictionary in rolled.commodities:
		var skey := "%s|fresh|common" % String(comm["id"])
		var comms: Dictionary = st["commodities"]
		if comms.has(skey):
			(comms[skey] as Dictionary)["count"] = int((comms[skey] as Dictionary)["count"]) + int(comm["count"])
		else:
			comms[skey] = {
				"id": String(comm["id"]),
				"count": int(comm["count"]),
				"freshness_state": "fresh",
				"quality_band": "common",
				"unit_kg": 0.25,
			}
	return {
		"ok": true,
		"hoard_id": hoard_id,
		"coin_cp": int(rolled.coin_cp),
		"item_ids": added_ids,
		"commodities_count": (rolled.commodities as Array).size(),
	}


func _cmd_equip_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var eq_slot := String(args.get("equip_slot", "main_hand"))
	if not (eq_slot in EQUIP_SLOTS):
		return {"ok": false, "error": "unknown equip slot '%s'" % eq_slot}
	var items: Dictionary = st["items"]
	if not items.has(iid):
		return {"ok": false, "error": "item %d not in slot inventory" % iid}
	var it: ItemModel = items[iid]
	# Remove from any container first
	_remove_item_from_all_containers(st, iid)
	# Clear previous slot if already equipped elsewhere
	var eq: Dictionary = st["equipment"]
	for k: String in eq:
		if int(eq[k]) == iid:
			eq[k] = 0
	eq[eq_slot] = iid
	it.last_referenced_tick = current_tick
	return {"ok": true, "equip_slot": eq_slot, "item_id": iid}


func _cmd_unequip_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var eq_slot := String(args.get("equip_slot", ""))
	var eq: Dictionary = st["equipment"]
	if not eq.has(eq_slot):
		return {"ok": false, "error": "unknown equip slot '%s'" % eq_slot}
	var prev := int(eq[eq_slot])
	eq[eq_slot] = 0
	return {"ok": true, "equip_slot": eq_slot, "unequipped_item_id": prev}


func _cmd_add_container(st: Dictionary, args: Dictionary) -> Dictionary:
	var cid := String(args.get("container_id", ""))
	var type_id := String(args.get("type_id", cid))
	var parent_id := String(args.get("parent_id", ""))
	if not data.containers.has(type_id):
		return {"ok": false, "error": "unknown container type '%s'" % type_id}
	var containers: Dictionary = st["containers"]
	if cid == "":
		cid = type_id
	if containers.has(cid):
		return {"ok": false, "error": "container '%s' already exists" % cid}
	var depth := 0
	if parent_id != "":
		if not containers.has(parent_id):
			return {"ok": false, "error": "parent container '%s' does not exist" % parent_id}
		depth = int((containers[parent_id] as Dictionary)["depth"]) + 1
		if depth >= MAX_CONTAINER_DEPTH:
			return {"ok": false, "error": "container nesting depth exceeds max (%d)" % MAX_CONTAINER_DEPTH}
	var cdef: Dictionary = data.containers[type_id]
	containers[cid] = {
		"id": cid,
		"type_id": type_id,
		"volume_l": float(cdef.get("volume_l", 5.0)),
		"max_kg": float(cdef.get("max_kg", 8.0)),
		"flags": (cdef.get("flags", []) as Array).duplicate(),
		"depth": depth,
		"parent_id": parent_id,
		"item_ids": [],
	}
	return {"ok": true, "container_id": cid, "depth": depth}


func _cmd_store_in_container(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var cid := String(args.get("container_id", "ct.pack"))
	var items: Dictionary = st["items"]
	var containers: Dictionary = st["containers"]
	if not items.has(iid):
		return {"ok": false, "error": "item %d not found in slot" % iid}
	if not containers.has(cid):
		return {"ok": false, "error": "container '%s' not found" % cid}
	var it: ItemModel = items[iid]
	var cont: Dictionary = containers[cid]
	if it.bulky and String(cont["type_id"]) in ["ct.pack", "ct.belt_pouch", "ct.satchel", "ct.bandolier"]:
		return {"ok": false, "error": "bulky item (>1.2m) cannot fit inside '%s' (use back slot)" % cid}
	# Check volume & weight limits
	var used_l := 0.0
	var used_kg := 0.0
	for existing_id: Variant in cont["item_ids"]:
		if int(existing_id) == iid:
			return {"ok": true, "container_id": cid, "item_id": iid}
		var ex_it: ItemModel = items.get(int(existing_id), null)
		if ex_it != null:
			used_l += ex_it.volume_l
			used_kg += ex_it.effective_weight_kg()
	if used_l + it.volume_l > float(cont["volume_l"]) + 1e-6:
		return {"ok": false, "error": "container '%s' volume exceeded (%.2f + %.2f > %.2f l)" % [cid, used_l, it.volume_l, float(cont["volume_l"])]}
	if used_kg + it.effective_weight_kg() > float(cont["max_kg"]) + 1e-6:
		return {"ok": false, "error": "container '%s' max_kg exceeded (%.2f + %.2f > %.2f kg)" % [cid, used_kg, it.effective_weight_kg(), float(cont["max_kg"])]}
	_remove_item_from_all_containers(st, iid)
	var eq: Dictionary = st["equipment"]
	for k: String in eq:
		if int(eq[k]) == iid:
			eq[k] = 0
	(cont["item_ids"] as Array).append(iid)
	return {"ok": true, "container_id": cid, "item_id": iid}


func _cmd_remove_from_container(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	if not (st["items"] as Dictionary).has(iid):
		return {"ok": false, "error": "item %d not found in slot" % iid}
	if not _remove_item_from_all_containers(st, iid):
		return {"ok": false, "error": "item %d is not stored in any container" % iid}
	return {"ok": true, "item_id": iid}


func _remove_item_from_all_containers(st: Dictionary, iid: int) -> bool:
	var removed := false
	var containers: Dictionary = st["containers"]
	for cid: String in containers:
		var arr: Array = (containers[cid] as Dictionary)["item_ids"]
		var idx := arr.find(iid)
		if idx >= 0:
			arr.remove_at(idx)
			removed = true
	return removed


func _cmd_wear_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var hits := int(args.get("hits_lost", 0))
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	return it.apply_wear(hits, current_tick, current_year, int(st["person_id"]), String(st["name"]),
			String(args.get("place", st["settlement"])), String(args.get("details", "")))


func _cmd_corrode_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var steps := int(args.get("steps", 1))
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	return it.apply_corrosion(steps, current_tick, current_year,
			String(args.get("place", st["settlement"])), String(args.get("cause", "rot_ooze")))


func _cmd_repair_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	return it.repair(int(args.get("smith_id", st["person_id"])), String(args.get("smith_name", st["name"])),
			String(args.get("settlement", st["settlement"])), current_tick, current_year)


func _cmd_name_item(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var new_name := String(args.get("name", "")).strip_edges()
	if new_name == "":
		return {"ok": false, "error": "name cannot be empty"}
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	it.set_custom_name(data, new_name, current_tick, current_year, int(st["person_id"]), String(st["name"]), String(st["settlement"]))
	return {"ok": true, "item_id": iid, "display_name": it.display_name}


func _cmd_record_slay(st: Dictionary, args: Dictionary) -> Dictionary:
	var iid := int(args.get("item_id", 0))
	var victim := String(args.get("victim_name", "")).strip_edges()
	if victim == "":
		return {"ok": false, "error": "victim_name required"}
	var it: ItemModel = (st["items"] as Dictionary).get(iid, null)
	if it == null:
		return {"ok": false, "error": "item %d not found" % iid}
	it.record_slay(data, victim, current_tick, current_year, int(st["person_id"]), String(st["name"]),
			String(args.get("place", st["settlement"])))
	if it.promoted:
		_track_promotion(st, iid)
	return {"ok": true, "item_id": iid, "display_name": it.display_name, "promoted": it.promoted}


## Transfer/trade an item between two active player slots (leaves all other slots 100% untouched!).
func _cmd_transfer_item(from_slot: int, from_st: Dictionary, args: Dictionary) -> Dictionary:
	var to_slot := int(args.get("to_slot", -1))
	var iid := int(args.get("item_id", 0))
	var price_v: Variant = args.get("price_cp", 0)
	if not CraftingData.is_finite_number(price_v) or int(price_v) < 0:
		return {"ok": false, "error": "price_cp must be a non-negative integer"}
	var price_cp := int(price_v)
	if to_slot == from_slot or not is_slot_active(to_slot):
		return {"ok": false, "error": "invalid target player_slot %d" % to_slot}
	var from_items: Dictionary = from_st["items"]
	if not from_items.has(iid):
		return {"ok": false, "error": "item %d not in slot %d" % [iid, from_slot]}
	var to_st: Dictionary = _slots[to_slot]
	if (to_st["items"] as Dictionary).has(iid):
		return {"ok": false, "error": "duplicate item_id %d already exists in slot %d" % [iid, to_slot]}
	if price_cp > int(to_st["coin"]):
		return {"ok": false, "error": "target slot %d cannot afford %d cp" % [to_slot, price_cp]}

	var it: ItemModel = from_items[iid]
	_remove_item_from_all_containers(from_st, iid)
	var eq: Dictionary = from_st["equipment"]
	for k: String in eq:
		if int(eq[k]) == iid:
			eq[k] = 0
	from_items.erase(iid)
	(from_st["promoted_item_ids"] as Array).erase(iid)

	if price_cp > 0:
		to_st["coin"] = int(to_st["coin"]) - price_cp
		from_st["coin"] = int(from_st["coin"]) + price_cp

	it.holder_id = int(to_st["person_id"])
	it.owner_of_record = int(to_st["person_id"])
	it.record_event("traded", current_tick, current_year, int(from_st["person_id"]), String(from_st["name"]),
			String(args.get("place", from_st["settlement"])),
			"Transferred to %s (slot %d) for %d cp" % [String(to_st["name"]), to_slot, price_cp])

	# Bounded promotion trigger (inventory.json): leaving player's hands when fine+, masterwork, or quirked
	var stats: Dictionary = it.craft_profile.get("stats", {})
	var band := String(stats.get("band", "common"))
	if not it.promoted and (band in ["fine", "masterwork"] or not it.quirks.is_empty()):
		it.promote("traded_notable_item", current_tick, current_year, int(to_st["person_id"]), String(to_st["name"]), String(from_st["settlement"]))

	(to_st["items"] as Dictionary)[iid] = it
	if it.promoted:
		_track_promotion(to_st, iid)
	_recompute_encumbrance(to_st)
	return {"ok": true, "item_id": iid, "from_slot": from_slot, "to_slot": to_slot, "promoted": it.promoted}


func _track_promotion(st: Dictionary, iid: int) -> void:
	var cap := maxi(0, promoted_cap)
	var plist: Array = st["promoted_item_ids"]
	var idx := plist.find(iid)
	if idx >= 0:
		plist.remove_at(idx)
	plist.append(iid)
	while plist.size() > cap:
		var demote_id := int(plist.pop_front())
		var old_it: ItemModel = (st["items"] as Dictionary).get(demote_id, null)
		if old_it != null:
			old_it.promoted = false


func _cmd_observe_npc_craft(st: Dictionary, args: Dictionary) -> Dictionary:
	var pkey := String(args.get("pattern_key", "")).strip_edges()
	var label := String(args.get("label", pkey))
	if pkey == "":
		return {"ok": false, "error": "pattern_key required"}
	var kn: Dictionary = st["knowledge"]
	var obs: Dictionary = kn["npc_observations"]
	var cnt := int(obs.get(pkey, 0)) + 1
	obs[pkey] = cnt
	var unlocked := false
	if cnt == 3:
		unlocked = true
		(kn["known_patterns"] as Array).append({"pattern_key": pkey, "label": label, "source": "npc_observation", "tick": current_tick})
	return {"ok": true, "pattern_key": pkey, "count": cnt, "unlocked": unlocked}


func _cmd_assay_material(st: Dictionary, args: Dictionary) -> Dictionary:
	var mid := String(args.get("material", ""))
	var tool := String(args.get("tool", "handle"))
	if not data.materials.has(mid) and not data.ingredients.has(mid):
		return {"ok": false, "error": "unknown material '%s'" % mid}
	var kn: Dictionary = st["knowledge"]
	var axes_map: Dictionary = kn["material_axes"]
	if not axes_map.has(mid):
		axes_map[mid] = {}
	var ma: Dictionary = axes_map[mid]
	var revealed: Array[String] = []
	match tool:
		"handle":
			revealed = ["density"]
		"touchstone":
			revealed = ["purity", "lustre"]
		"lodestone":
			revealed = ["electric"]
		"candle":
			revealed = ["ignite", "fuel"]
		"master_lesson":
			revealed = ["density", "hardness", "brittle", "resist", "toughness", "edge", "flex", "purity", "hardenability"]
		_:
			return {"ok": false, "error": "unknown assay tool '%s'" % tool}
	for ax: String in revealed:
		ma[ax] = "known"
	return {"ok": true, "material": mid, "revealed": revealed}


func _cmd_save_pattern(st: Dictionary, args: Dictionary) -> Dictionary:
	var label := String(args.get("label", "")).strip_edges()
	var craft_key_hex := String(args.get("craft_key_hex", ""))
	if label == "" or craft_key_hex == "":
		return {"ok": false, "error": "label and craft_key_hex required"}
	var kn: Dictionary = st["knowledge"]
	(kn["known_patterns"] as Array).append({"pattern_key": craft_key_hex, "label": label, "source": "experimentation", "tick": current_tick})
	return {"ok": true, "label": label}


func _cmd_set_discovery_mode(st: Dictionary, args: Dictionary) -> Dictionary:
	var mode := String(args.get("mode", "journal"))
	if not (mode in ["open", "journal", "hidden"]):
		return {"ok": false, "error": "invalid discovery mode '%s'" % mode}
	(st["knowledge"] as Dictionary)["discovery_mode"] = mode
	return {"ok": true, "mode": mode}


func _record_craft_knowledge(st: Dictionary, domain: String, spec: Dictionary, prof: Dictionary, item: ItemModel) -> void:
	var kn: Dictionary = st["knowledge"]
	var ccounts: Dictionary = kn["craft_counts"]
	var axes_map: Dictionary = kn["material_axes"]
	for inp: Variant in spec.get("inputs", []):
		if inp is Dictionary:
			var mid := String((inp as Dictionary).get("material", (inp as Dictionary).get("ingredient", "")))
			if mid == "":
				continue
			var n := int(ccounts.get(mid, 0)) + 1
			ccounts[mid] = n
			if not axes_map.has(mid):
				axes_map[mid] = {}
			var lvl := "known" if n >= 3 else "hinted"
			for ax: String in ["hardness", "edge", "toughness", "brittle", "purity"]:
				if String((axes_map[mid] as Dictionary).get(ax, "")) != "known":
					(axes_map[mid] as Dictionary)[ax] = lvl

	var disc_q: Array = kn["discovered_quirks"]
	var skills: Dictionary = kn["skills"]
	var sk_key := "craft" if domain == "forge" else ("cooking" if domain == "cook" else "alchemy")
	var new_discoveries: Array[String] = []
	for q: String in item.quirks:
		if not (q in disc_q):
			disc_q.append(q)
			new_discoveries.append(q)
			skills[sk_key] = minf(100.0, float(skills.get(sk_key, 40.0)) + 2.0)

	(kn["journal"] as Array).append({
		"tick": current_tick,
		"year": current_year,
		"domain": domain,
		"craft_key_hex": CraftRng.to_hex64(item.craft_key),
		"display_name": item.display_name,
		"quirks": item.quirks.duplicate(),
		"new_discoveries": new_discoveries,
		"near_misses": (prof.get("near_misses", []) as Array).duplicate(true),
	})


func _recompute_encumbrance(st: Dictionary) -> void:
	var total := 0.0
	var items: Dictionary = st["items"]
	for iid: Variant in items:
		total += (items[iid] as ItemModel).effective_weight_kg()
	var comms: Dictionary = st["commodities"]
	for ck: String in comms:
		var c: Dictionary = comms[ck]
		total += float(c.get("count", 0)) * float(c.get("unit_kg", 0.25))
	st["encumbrance_kg"] = round(total * 100.0) / 100.0
	st["load_frac"] = round(clampf(total / CARRY_CAPACITY_KG, 0.0, 2.0) * 1000.0) / 1000.0


## Canonical deterministic hash of a single PlayerSlot's entire ledger state.
func slot_hash(player_slot: int) -> int:
	if not _slots.has(player_slot):
		return 0
	return CraftRng.hash_variant(_serialize_slot(_slots[player_slot]))


## Canonical deterministic hash of the entire multi-slot ledger.
func state_hash() -> int:
	return CraftRng.hash_variant(_snapshot_body())


func _serialize_slot(st: Dictionary) -> Dictionary:
	var items_ser: Dictionary = {}
	var items: Dictionary = st["items"]
	var ids := items.keys()
	ids.sort()
	for iid: Variant in ids:
		var hex_k := CraftRng.to_hex64(int(iid))
		items_ser[hex_k] = (items[iid] as ItemModel).to_dict()

	var eq_ser: Dictionary = {}
	var eq: Dictionary = st["equipment"]
	for es: String in EQUIP_SLOTS:
		eq_ser[es] = CraftRng.to_hex64(int(eq.get(es, 0)))

	var cont_ser: Dictionary = {}
	var conts: Dictionary = st["containers"]
	var ckeys := conts.keys()
	ckeys.sort()
	for cid: String in ckeys:
		var c: Dictionary = conts[cid]
		var hex_ids: Array[String] = []
		for iid: Variant in c["item_ids"]:
			hex_ids.append(CraftRng.to_hex64(int(iid)))
		cont_ser[cid] = {
			"id": String(c["id"]),
			"type_id": String(c["type_id"]),
			"volume_l": float(c["volume_l"]),
			"max_kg": float(c["max_kg"]),
			"flags": (c["flags"] as Array).duplicate(),
			"depth": int(c["depth"]),
			"parent_id": String(c["parent_id"]),
			"item_ids_hex": hex_ids,
		}

	var prom_hex: Array[String] = []
	for pid: Variant in st["promoted_item_ids"]:
		prom_hex.append(CraftRng.to_hex64(int(pid)))

	return {
		"player_slot": int(st["player_slot"]),
		"active": bool(st["active"]),
		"person_id_hex": CraftRng.to_hex64(int(st["person_id"])),
		"name": String(st["name"]),
		"settlement": String(st["settlement"]),
		"culture": String(st["culture"]),
		"coin": int(st["coin"]),
		"client_seq": int(st["client_seq"]),
		"craft_serial": int(st["craft_serial"]),
		"meal_serial": int(st["meal_serial"]),
		"items": items_ser,
		"commodities": (st["commodities"] as Dictionary).duplicate(true),
		"containers": cont_ser,
		"equipment": eq_ser,
		"encumbrance_kg": float(st["encumbrance_kg"]),
		"load_frac": float(st["load_frac"]),
		"promoted_item_ids_hex": prom_hex,
		"knowledge": (st["knowledge"] as Dictionary).duplicate(true),
	}


func _snapshot_body() -> Dictionary:
	var slots_ser: Dictionary = {}
	var keys := _slots.keys()
	keys.sort()
	for k: Variant in keys:
		slots_ser[str(int(k))] = _serialize_slot(_slots[k])
	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"promoted_cap": promoted_cap,
		"next_item_seq": _next_item_seq,
		"slots": slots_ser,
		"command_log": command_log.duplicate(true),
	}


## Export versioned deterministic snapshot with embedded 64-bit state_hash checksum.
func save_snapshot() -> Dictionary:
	var body := _snapshot_body()
	var h := CraftRng.hash_variant(body)
	var out := body.duplicate(true)
	out["state_hash_hex"] = CraftRng.to_hex64(h)
	return out


func save_json() -> String:
	return JSON.stringify(save_snapshot(), "  ", true)


## Reload and verify checksum + schema + structural invariants + every item record from a snapshot.
static func load_snapshot(p_data: CraftingData, snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "ledger": null, "error": "snapshot is not a Dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT or int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "ledger": null, "error": "unsupported snapshot format/version"}
	if not snap.has("state_hash_hex") or not snap.has("slots"):
		return {"ok": false, "ledger": null, "error": "missing state_hash_hex or slots in snapshot"}

	var expected_hex := String(snap["state_hash_hex"])
	var p_exp := CraftRng.from_hex64(expected_hex)
	if not p_exp.ok:
		return {"ok": false, "ledger": null, "error": "malformed state_hash_hex"}

	var cap_v: Variant = snap.get("promoted_cap", 64)
	var seq_v: Variant = snap.get("next_item_seq", 1)
	if not CraftingData.is_finite_number(cap_v) or int(cap_v) < 0 or not CraftingData.is_finite_number(seq_v) or int(seq_v) < 1:
		return {"ok": false, "ledger": null, "error": "invalid promoted_cap or next_item_seq in snapshot"}

	var ledger := ItemLedger.new(
		p_data,
		int(snap.get("world_seed", 1)),
		int(snap.get("current_year", 100)),
		int(snap.get("current_tick", 0))
	)
	ledger.promoted_cap = int(cap_v)
	ledger._next_item_seq = int(seq_v)
	ledger.command_log.clear()
	var clog_v: Variant = snap.get("command_log", [])
	if not (clog_v is Array):
		return {"ok": false, "ledger": null, "error": "command_log must be an Array"}
	for cl: Variant in (clog_v as Array):
		if not (cl is Dictionary):
			return {"ok": false, "ledger": null, "error": "command_log entry must be a Dictionary"}
		var cld: Dictionary = cl
		ledger.command_log.append({
			"player_slot": int(cld.get("player_slot", 0)),
			"client_seq": int(cld.get("client_seq", 0)),
			"tick": int(cld.get("tick", 0)),
			"kind": String(cld.get("kind", "")),
		})

	var slots_in: Variant = snap["slots"]
	if not (slots_in is Dictionary):
		return {"ok": false, "ledger": null, "error": "slots field must be Dictionary"}
	for sk: Variant in (slots_in as Dictionary):
		var sraw: Variant = (slots_in as Dictionary)[sk]
		if not (sraw is Dictionary):
			return {"ok": false, "ledger": null, "error": "corrupted slot entry '%s'" % String(sk)}
		var sd: Dictionary = sraw
		var sl_num_v: Variant = sd.get("player_slot", int(String(sk)))
		if not CraftingData.is_finite_number(sl_num_v) or int(sl_num_v) < 0:
			return {"ok": false, "ledger": null, "error": "invalid player_slot '%s'" % String(sk)}
		var sl_num := int(sl_num_v)
		if String(sk) != str(sl_num):
			return {"ok": false, "ledger": null, "error": "slot key '%s' mismatches player_slot %d" % [String(sk), sl_num]}
		var coin_v: Variant = sd.get("coin", 0)
		if not CraftingData.is_finite_number(coin_v) or int(coin_v) < 0:
			return {"ok": false, "ledger": null, "error": "negative or invalid coin in slot %d" % sl_num}
		var p_pid := CraftRng.from_hex64(String(sd.get("person_id_hex", "")))
		if not p_pid.ok:
			return {"ok": false, "ledger": null, "error": "corrupted person_id_hex in slot '%s'" % String(sk)}

		var items_out: Dictionary = {}
		var items_in: Variant = sd.get("items", {})
		if not (items_in is Dictionary):
			return {"ok": false, "ledger": null, "error": "items field must be Dictionary"}
		for ik: Variant in (items_in as Dictionary):
			var parsed_it := ItemModel.from_dict((items_in as Dictionary)[ik])
			if not parsed_it.ok:
				return {"ok": false, "ledger": null, "error": "corrupted item '%s': %s" % [String(ik), parsed_it.error]}
			var it_obj: ItemModel = parsed_it.item
			if String(ik) != CraftRng.to_hex64(it_obj.item_id):
				return {"ok": false, "ledger": null, "error": "item key '%s' mismatches item_id_hex '%s'" % [String(ik), CraftRng.to_hex64(it_obj.item_id)]}
			if items_out.has(it_obj.item_id):
				return {"ok": false, "ledger": null, "error": "duplicate item_id '%s' in slot %d" % [String(ik), sl_num]}
			items_out[it_obj.item_id] = it_obj

		var eq_out: Dictionary = {}
		var eq_in_v: Variant = sd.get("equipment", {})
		if not (eq_in_v is Dictionary):
			return {"ok": false, "ledger": null, "error": "equipment field must be Dictionary"}
		var eq_in: Dictionary = eq_in_v
		var equipped_ids: Dictionary = {}
		for es: String in EQUIP_SLOTS:
			var p_eq := CraftRng.from_hex64(String(eq_in.get(es, "0000000000000000")))
			if not p_eq.ok:
				return {"ok": false, "ledger": null, "error": "corrupted equipment hex64 on '%s'" % es}
			var eq_iid := int(p_eq.value)
			if eq_iid != 0:
				if not items_out.has(eq_iid):
					return {"ok": false, "ledger": null, "error": "equipment slot '%s' references missing item" % es}
				if equipped_ids.has(eq_iid):
					return {"ok": false, "ledger": null, "error": "duplicate item equipped across multiple slots"}
				equipped_ids[eq_iid] = true
			eq_out[es] = eq_iid

		var cont_out: Dictionary = {}
		var cont_in_v: Variant = sd.get("containers", {})
		if not (cont_in_v is Dictionary):
			return {"ok": false, "ledger": null, "error": "containers field must be Dictionary"}
		var cont_in: Dictionary = cont_in_v
		var contained_ids: Dictionary = {}
		for cid: Variant in cont_in:
			var c_v: Variant = cont_in[cid]
			if not (c_v is Dictionary):
				return {"ok": false, "ledger": null, "error": "container '%s' must be Dictionary" % String(cid)}
			var c: Dictionary = c_v
			var flags_v: Variant = c.get("flags", [])
			var iids_v: Variant = c.get("item_ids_hex", [])
			if not (flags_v is Array) or not (iids_v is Array):
				return {"ok": false, "ledger": null, "error": "malformed container fields on '%s'" % String(cid)}
			var vol_v: Variant = c.get("volume_l", 8.0)
			var mkg_v: Variant = c.get("max_kg", 10.0)
			if not CraftingData.is_finite_number(vol_v) or float(vol_v) <= 0.0 or not CraftingData.is_finite_number(mkg_v) or float(mkg_v) <= 0.0:
				return {"ok": false, "ledger": null, "error": "invalid container capacity on '%s'" % String(cid)}
			var c_ids: Array = []
			for h_id: Variant in (iids_v as Array):
				var p_cid := CraftRng.from_hex64(String(h_id))
				if not p_cid.ok:
					return {"ok": false, "ledger": null, "error": "corrupted container item_id"}
				var ciid := int(p_cid.value)
				if not items_out.has(ciid):
					return {"ok": false, "ledger": null, "error": "container '%s' references missing item" % String(cid)}
				if contained_ids.has(ciid) or equipped_ids.has(ciid):
					return {"ok": false, "ledger": null, "error": "item duplicated across containers/equipment in slot %d" % sl_num}
				contained_ids[ciid] = true
				c_ids.append(ciid)
			cont_out[String(cid)] = {
				"id": String(c.get("id", cid)),
				"type_id": String(c.get("type_id", cid)),
				"volume_l": float(vol_v),
				"max_kg": float(mkg_v),
				"flags": (flags_v as Array).duplicate(),
				"depth": int(c.get("depth", 0)),
				"parent_id": String(c.get("parent_id", "")),
				"item_ids": c_ids,
			}

		# Validate container parent graph: no missing parents, no cycles, and depth < MAX_CONTAINER_DEPTH
		for cid: String in cont_out:
			var cur_id := cid
			var visited: Dictionary = {cur_id: true}
			var chain_depth := 0
			while true:
				var p_id_s := String((cont_out[cur_id] as Dictionary)["parent_id"])
				if p_id_s == "":
					break
				if not cont_out.has(p_id_s):
					return {"ok": false, "ledger": null, "error": "container '%s' references missing parent '%s'" % [cid, p_id_s]}
				if visited.has(p_id_s):
					return {"ok": false, "ledger": null, "error": "circular container parent chain involving '%s'" % cid}
				visited[p_id_s] = true
				chain_depth += 1
				if chain_depth >= MAX_CONTAINER_DEPTH:
					return {"ok": false, "ledger": null, "error": "container '%s' nesting depth exceeds max (%d)" % [cid, MAX_CONTAINER_DEPTH]}
				cur_id = p_id_s
			if chain_depth != int((cont_out[cid] as Dictionary)["depth"]):
				return {"ok": false, "ledger": null, "error": "container '%s' stored depth mismatch" % cid}

		var prom_out: Array = []
		var prom_v: Variant = sd.get("promoted_item_ids_hex", [])
		if not (prom_v is Array):
			return {"ok": false, "ledger": null, "error": "promoted_item_ids_hex must be Array"}
		for h_p: Variant in (prom_v as Array):
			var p_pr := CraftRng.from_hex64(String(h_p))
			if not p_pr.ok:
				return {"ok": false, "ledger": null, "error": "corrupted promoted_item_ids_hex"}
			prom_out.append(int(p_pr.value))

		var comms_out: Dictionary = {}
		var comms_in_v: Variant = sd.get("commodities", {})
		if not (comms_in_v is Dictionary):
			return {"ok": false, "ledger": null, "error": "commodities field must be Dictionary"}
		var comms_in: Dictionary = comms_in_v
		for ck: Variant in comms_in:
			var cm_v: Variant = comms_in[ck]
			if not (cm_v is Dictionary):
				return {"ok": false, "ledger": null, "error": "commodity '%s' must be Dictionary" % String(ck)}
			var cm: Dictionary = cm_v
			var cnt_v: Variant = cm.get("count", 0)
			var ukg_v: Variant = cm.get("unit_kg", 0.25)
			if not CraftingData.is_finite_number(cnt_v) or int(cnt_v) < 0 or not CraftingData.is_finite_number(ukg_v) or float(ukg_v) < 0.0:
				return {"ok": false, "ledger": null, "error": "negative commodity count or unit_kg on '%s'" % String(ck)}
			comms_out[String(ck)] = {
				"id": String(cm.get("id", "")),
				"count": int(cnt_v),
				"freshness_state": String(cm.get("freshness_state", "fresh")),
				"quality_band": String(cm.get("quality_band", "common")),
				"unit_kg": float(ukg_v),
			}

		var kn_raw: Variant = sd.get("knowledge", {})
		if not (kn_raw is Dictionary):
			return {"ok": false, "ledger": null, "error": "knowledge field must be Dictionary"}
		var kn_in: Dictionary = (kn_raw as Dictionary).duplicate(true)
		# Normalise int counts inside knowledge after JSON float parse
		var cc_v: Variant = kn_in.get("craft_counts", {})
		if cc_v is Dictionary:
			var cc: Dictionary = cc_v
			for m_k: Variant in cc:
				cc[m_k] = int(cc[m_k])
		var obs_v: Variant = kn_in.get("npc_observations", {})
		if obs_v is Dictionary:
			var obs: Dictionary = obs_v
			for o_k: Variant in obs:
				obs[o_k] = int(obs[o_k])
		var j_v: Variant = kn_in.get("journal", [])
		if j_v is Array:
			for je: Variant in (j_v as Array):
				if je is Dictionary:
					(je as Dictionary)["tick"] = int((je as Dictionary).get("tick", 0))
					(je as Dictionary)["year"] = int((je as Dictionary).get("year", 0))
		var kp_v: Variant = kn_in.get("known_patterns", [])
		if kp_v is Array:
			for kp: Variant in (kp_v as Array):
				if kp is Dictionary:
					(kp as Dictionary)["tick"] = int((kp as Dictionary).get("tick", 0))

		ledger._slots[sl_num] = {
			"player_slot": sl_num,
			"active": bool(sd.get("active", true)),
			"person_id": int(p_pid.value),
			"name": String(sd.get("name", "")),
			"settlement": String(sd.get("settlement", "")),
			"culture": String(sd.get("culture", "hearthfolk")),
			"coin": int(coin_v),
			"client_seq": int(sd.get("client_seq", 0)),
			"craft_serial": int(sd.get("craft_serial", 0)),
			"meal_serial": int(sd.get("meal_serial", 0)),
			"items": items_out,
			"commodities": comms_out,
			"containers": cont_out,
			"equipment": eq_out,
			"encumbrance_kg": float(sd.get("encumbrance_kg", 0.0)),
			"load_frac": float(sd.get("load_frac", 0.0)),
			"promoted_item_ids": prom_out,
			"knowledge": kn_in,
		}

	var recomputed_hex := CraftRng.to_hex64(ledger.state_hash())
	if recomputed_hex != expected_hex:
		return {
			"ok": false,
			"ledger": null,
			"error": "checksum mismatch (expected %s, got %s)" % [expected_hex, recomputed_hex],
		}
	return {"ok": true, "ledger": ledger, "error": ""}


static func load_json(p_data: CraftingData, raw_json: String) -> Dictionary:
	var parser := JSON.new()
	var err := parser.parse(raw_json)
	if err != OK or not (parser.data is Dictionary):
		return {"ok": false, "ledger": null, "error": "malformed JSON snapshot (line %d: %s)" % [parser.get_error_line(), parser.get_error_message()]}
	return load_snapshot(p_data, parser.data as Dictionary)
