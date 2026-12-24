class_name HomesteadBusinessSim
extends RefCounted
## M11 Plan-Based Homestead Construction, Interior Furnishing & Player Business Simulation
## (GAME_PLAN §6 M11, GAPS G-1 & G-20).
##   - Plan-based building: staged material delivery -> build progress -> real `BuildingPlan`
##   - Interior furnishing slots: bed, hearth, workbench, shelves, table, rug, lantern, chest -> comfort bonus
##   - Player businesses: tavern / bakery / smithy / farmstall with pricing, hired staff, daily upkeep,
##     live `Chronicle` demand/price sensitivity, and persistent profit ledger!
##
## Strictly multiplayer-ready (MULTIPLAYER_READY.md): zero player singletons!

const SCHEMA_VERSION := 1

const BUILD_STAGES: Array[String] = ["surveyed", "foundation", "timber_frame", "walls_roof", "complete"]

## Plan-based homestead blueprints with stage material bills and canonical BuildingPlan params.
const HOMESTEAD_PLANS := {
	"cottage_small": {
		"name": "Hearthfolk Timber Cottage",
		"bays_x": 3,
		"bays_z": 2,
		"culture": &"hearthfolk",
		"slot_types": ["bed", "hearth", "workbench", "shelves", "rug", "chest"],
		"stages": [
			{"stone": 12},                       # 0 -> 1 foundation
			{"timber": 16, "iron": 2},           # 1 -> 2 timber_frame
			{"timber": 10, "thatch": 14},        # 2 -> 3 walls_roof
			{"clay": 8, "iron": 2},              # 3 -> 4 complete
		],
	},
	"farmhouse_hearth": {
		"name": "Meadow Stead Farmhouse",
		"bays_x": 4,
		"bays_z": 3,
		"culture": &"hearthfolk",
		"slot_types": ["bed", "hearth", "workbench", "shelves", "table", "rug", "lantern", "chest"],
		"stages": [
			{"stone": 18},
			{"timber": 24, "iron": 4},
			{"timber": 14, "thatch": 20},
			{"clay": 10, "iron": 4},
		],
	},
	"riverside_hall": {
		"name": "Lakeside Boathouse Hall",
		"bays_x": 4,
		"bays_z": 3,
		"culture": &"fjordfolk",
		"slot_types": ["bed", "hearth", "workbench", "shelves", "table", "rug", "lantern", "chest"],
		"stages": [
			{"stone": 22},
			{"timber": 28, "iron": 6},
			{"timber": 16, "thatch": 18},
			{"clay": 8, "iron": 6},
		],
	},
	"workshop_croft": {
		"name": "Artisan Stone Croft",
		"bays_x": 3,
		"bays_z": 3,
		"culture": &"forgefolk",
		"slot_types": ["bed", "hearth", "workbench", "shelves", "chest", "lantern"],
		"stages": [
			{"stone": 24},
			{"timber": 18, "iron": 6},
			{"stone": 12, "thatch": 14},
			{"clay": 10, "iron": 6},
		],
	},
	# lane N home: the three plans the valley's plan board offers on a bought plot (ValleyHomestead). Bills in the
	# market's own goods (stone, timber, iron), so every stage can be bought at the market or carried in.
	"plot_cottage": {
		"name": "Plot Cottage",
		"bays_x": 3,
		"bays_z": 2,
		"culture": &"hearthfolk",
		"slot_types": ["bed", "hearth", "chest", "workbench"],
		"stages": [
			{"stone": 6},
			{"timber": 8},
			{"timber": 4, "stone": 2},
			{"iron": 1},
		],
	},
	"plot_workshop": {
		"name": "Plot Workshop",
		"bays_x": 3,
		"bays_z": 3,
		"culture": &"forgefolk",
		"slot_types": ["bed", "hearth", "chest", "workbench"],
		"stages": [
			{"stone": 8},
			{"timber": 10, "iron": 1},
			{"timber": 4, "stone": 4},
			{"iron": 2},
		],
	},
	"plot_shopfront": {
		"name": "Plot Shopfront",
		"bays_x": 4,
		"bays_z": 2,
		"culture": &"hearthfolk",
		"slot_types": ["bed", "hearth", "chest", "workbench", "shelves"],
		"stages": [
			{"stone": 8},
			{"timber": 12},
			{"timber": 6, "stone": 2},
			{"iron": 2},
		],
	},
}

## Interior furnishings catalogue (bay-snapped slots -> comfort, rest, hearth, craft, storage).
const FURNISHINGS := {
	"straw_bed": {"name": "Straw Pallet Bed", "slot_type": "bed", "comfort": 10, "rest_mult": 1.15, "hearth_strength": 0.0, "craft_bonus": 0.0, "storage": 0, "cost_cp": 20},
	"oak_fourposter": {"name": "Oak Featherbed", "slot_type": "bed", "comfort": 24, "rest_mult": 1.45, "hearth_strength": 0.0, "craft_bonus": 0.0, "storage": 0, "cost_cp": 85},
	"stone_hearth": {"name": "Fieldstone Hearth", "slot_type": "hearth", "comfort": 18, "rest_mult": 0.10, "hearth_strength": 1.35, "craft_bonus": 0.05, "storage": 0, "cost_cp": 60},
	"tiled_hearth": {"name": "Glazed Tile Hearth", "slot_type": "hearth", "comfort": 28, "rest_mult": 0.15, "hearth_strength": 1.75, "craft_bonus": 0.10, "storage": 0, "cost_cp": 140},
	"carpenter_bench": {"name": "Oak Workbench", "slot_type": "workbench", "comfort": 8, "rest_mult": 0.0, "hearth_strength": 0.0, "craft_bonus": 0.18, "storage": 15, "cost_cp": 55},
	"forge_anvil_bench": {"name": "Smith's Anvil Bench", "slot_type": "workbench", "comfort": 6, "rest_mult": 0.0, "hearth_strength": 0.25, "craft_bonus": 0.28, "storage": 10, "cost_cp": 110},
	"oak_shelves": {"name": "Larder & Oak Shelves", "slot_type": "shelves", "comfort": 10, "rest_mult": 0.0, "hearth_strength": 0.0, "craft_bonus": 0.05, "storage": 45, "cost_cp": 35},
	"trestle_table": {"name": "Turned Trestle Table", "slot_type": "table", "comfort": 12, "rest_mult": 0.05, "hearth_strength": 0.0, "craft_bonus": 0.0, "storage": 5, "cost_cp": 40},
	"woven_rug": {"name": "Madder Wool Rug", "slot_type": "rug", "comfort": 14, "rest_mult": 0.08, "hearth_strength": 0.10, "craft_bonus": 0.0, "storage": 0, "cost_cp": 45},
	"brass_lantern": {"name": "Hanging Brass Lantern", "slot_type": "lantern", "comfort": 8, "rest_mult": 0.0, "hearth_strength": 0.05, "craft_bonus": 0.04, "storage": 0, "cost_cp": 25},
	"iron_chest": {"name": "Ironbound Strongbox", "slot_type": "chest", "comfort": 6, "rest_mult": 0.0, "hearth_strength": 0.0, "craft_bonus": 0.0, "storage": 90, "cost_cp": 70},
}

## Player business archetypes tied to Chronicle's 8 canonical goods indices (0=grain,1=meat/fish,2=timber,3=stone,4=iron,5=tools,6=cloth,7=luxury).
const BUSINESS_TYPES := {
	"tavern": {
		"name": "Hearth Tavern",
		"goods_index": 0,
		"base_demand": 18,
		"base_price_cp": 14,
		"wholesale_cost_cp": 5,
		"daily_upkeep_cp": 18,
		"default_wage_cp": 12,
		"base_capacity": 16,
		"staff_capacity_bonus": 10,
		"requires_slot": "hearth",
	},
	"bakery": {
		"name": "Village Bakery",
		"goods_index": 0,
		"base_demand": 24,
		"base_price_cp": 9,
		"wholesale_cost_cp": 3,
		"daily_upkeep_cp": 12,
		"default_wage_cp": 10,
		"base_capacity": 22,
		"staff_capacity_bonus": 12,
		"requires_slot": "",
	},
	"smithy": {
		"name": "Homestead Smithy",
		"goods_index": 5,
		"base_demand": 9,
		"base_price_cp": 36,
		"wholesale_cost_cp": 14,
		"daily_upkeep_cp": 22,
		"default_wage_cp": 16,
		"base_capacity": 8,
		"staff_capacity_bonus": 6,
		"requires_slot": "workbench",
	},
	"farmstall": {
		"name": "Produce & Fish Stall",
		"goods_index": 1,
		"base_demand": 20,
		"base_price_cp": 11,
		"wholesale_cost_cp": 4,
		"daily_upkeep_cp": 7,
		"default_wage_cp": 8,
		"base_capacity": 18,
		"staff_capacity_bonus": 10,
		"requires_slot": "",
	},
}

var world_seed: int = 1
var _slots: Dictionary = {}   # valid player_slot (0..254) -> slot state Dictionary


func _init(p_seed: int = 1) -> void:
	world_seed = p_seed


static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot < SaveGame.SHARED_SECTION


static func _finite_float(v: Variant, fallback: float) -> float:
	if (v is bool) or not (v is float or v is int):
		return fallback
	var fv := float(v)
	return fv if is_finite(fv) else fallback


func _new_slot_state(player_slot: int) -> Dictionary:
	return {
		"player_slot": player_slot,
		"homesteads": {},       # homestead_id (String) -> homestead Dictionary
		"businesses": {},       # business_id (String) -> business Dictionary
		"next_staff_id": 1,
	}


func register_slot(player_slot: int) -> bool:
	if not is_valid_slot(player_slot):
		return false
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return true


func unregister_slot(player_slot: int) -> void:
	_slots.erase(player_slot)


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


func slot_ids() -> Array[int]:
	var out: Array[int] = []
	for k in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func ensure_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if not _slots.has(player_slot):
		_slots[player_slot] = _new_slot_state(player_slot)
	return _slots[player_slot]


func state_of(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	if _slots.has(player_slot):
		return (_slots[player_slot] as Dictionary).duplicate(true)
	return _new_slot_state(player_slot)


# ==============================================================================
# Plan-Based Homestead Construction & Interior Furnishing
# ==============================================================================

func start_homestead(
	player_slot: int,
	homestead_id: String,
	plan_id: String,
	settlement_id: int,
	site_name: String,
	owner_name: String = "",
	biome_id: String = "temperate_meadow"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var hid := homestead_id.strip_edges()
	if hid == "":
		return {"ok": false, "error": "empty_homestead_id"}
	if not HOMESTEAD_PLANS.has(plan_id):
		return {"ok": false, "error": "unknown_plan"}
	var st := ensure_slot(player_slot)
	var homes: Dictionary = st["homesteads"]
	if homes.has(hid):
		return {"ok": false, "error": "homestead_exists"}
	var pdef: Dictionary = HOMESTEAD_PLANS[plan_id]
	var total_req := _sum_plan_materials(pdef["stages"])
	var delivered := {}
	for mk in total_req.keys():
		delivered[String(mk)] = 0
	var slots_map := {}
	for stype_v in (pdef["slot_types"] as Array):
		slots_map[String(stype_v)] = ""
	var h := {
		"homestead_id": hid,
		"owner_slot": player_slot,
		"owner_name": owner_name,
		"plan_id": plan_id,
		"settlement_id": settlement_id,
		"site_name": site_name,
		"biome_id": biome_id,
		"stage": 0,
		"stage_name": BUILD_STAGES[0],
		"completed": false,
		"build_progress": 0.0,
		"required_materials": total_req,
		"delivered_materials": delivered,
		"furnishings": slots_map,
		"comfort_score": 0,
		"rest_mult": 1.0,
		"hearth_strength": 0.0,
		"craft_bonus": 0.0,
		"storage_capacity": 40,
		"plan_seed": int(RealmRng.draw_int_range(world_seed, RealmRng.hash_string(hid), RealmRng.STREAM_CNT_BUILDING_PLAN, player_slot, 0, 1, 999999)),
	}
	homes[hid] = h
	return {"ok": true, "homestead": h.duplicate(true)}


func deliver_materials(player_slot: int, homestead_id: String, materials: Dictionary) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var homes: Dictionary = st["homesteads"]
	if not homes.has(homestead_id):
		return {"ok": false, "error": "unknown_homestead"}
	var h: Dictionary = homes[homestead_id]
	if bool(h["completed"]):
		return {"ok": false, "error": "already_complete"}
	if materials.is_empty():
		return {"ok": false, "error": "empty_delivery"}

	var req: Dictionary = h["required_materials"]
	var deliv: Dictionary = h["delivered_materials"]
	var accepted := {}
	for k in materials.keys():
		var mk := String(k)
		var qv: Variant = materials[k]
		if (qv is bool) or not (qv is int) or int(qv) <= 0:
			return {"ok": false, "error": "invalid_material_qty:%s" % mk}
		if not req.has(mk):
			return {"ok": false, "error": "material_not_needed:%s" % mk}
	for k in materials.keys():
		var mk := String(k)
		var need := int(req[mk]) - int(deliv.get(mk, 0))
		var add := mini(need, int(materials[k]))
		if add > 0:
			deliv[mk] = int(deliv.get(mk, 0)) + add
			accepted[mk] = add

	var pdef: Dictionary = HOMESTEAD_PLANS[String(h["plan_id"])]
	var stage_bills: Array = pdef["stages"]
	var cum := {}
	var new_stage := 0
	for si in stage_bills.size():
		var sb: Dictionary = stage_bills[si]
		for mk in sb.keys():
			cum[String(mk)] = int(cum.get(String(mk), 0)) + int(sb[mk])
		var stage_met := true
		for mk in cum.keys():
			if int(deliv.get(String(mk), 0)) < int(cum[mk]):
				stage_met = false
				break
		if stage_met:
			new_stage = si + 1
		else:
			break

	var total_need := 0
	var total_have := 0
	for mk in req.keys():
		total_need += int(req[mk])
		total_have += mini(int(req[mk]), int(deliv.get(mk, 0)))

	h["stage"] = new_stage
	h["stage_name"] = BUILD_STAGES[clampi(new_stage, 0, BUILD_STAGES.size() - 1)]
	h["build_progress"] = clampf(float(total_have) / maxf(1.0, float(total_need)), 0.0, 1.0)
	h["completed"] = (new_stage >= stage_bills.size())
	return {
		"ok": true,
		"accepted": accepted,
		"stage": int(h["stage"]),
		"stage_name": String(h["stage_name"]),
		"build_progress": float(h["build_progress"]),
		"completed": bool(h["completed"]),
	}


func place_furnishing(player_slot: int, homestead_id: String, slot_key: String, item_id: String) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var homes: Dictionary = st["homesteads"]
	if not homes.has(homestead_id):
		return {"ok": false, "error": "unknown_homestead"}
	var h: Dictionary = homes[homestead_id]
	if not bool(h["completed"]):
		return {"ok": false, "error": "homestead_incomplete"}
	if not FURNISHINGS.has(item_id):
		return {"ok": false, "error": "unknown_furnishing"}
	var fslots: Dictionary = h["furnishings"]
	if not fslots.has(slot_key):
		return {"ok": false, "error": "unknown_furnishing_slot"}
	var fdef: Dictionary = FURNISHINGS[item_id]
	if String(fdef["slot_type"]) != slot_key:
		return {"ok": false, "error": "furnishing_slot_mismatch"}
	fslots[slot_key] = item_id
	_recompute_comfort(h)
	return {
		"ok": true,
		"homestead_id": homestead_id,
		"slot_key": slot_key,
		"item_id": item_id,
		"comfort_score": int(h["comfort_score"]),
		"rest_mult": float(h["rest_mult"]),
		"hearth_strength": float(h["hearth_strength"]),
		"storage_capacity": int(h["storage_capacity"]),
	}


func remove_furnishing(player_slot: int, homestead_id: String, slot_key: String) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var homes: Dictionary = st["homesteads"]
	if not homes.has(homestead_id):
		return {"ok": false, "error": "unknown_homestead"}
	var h: Dictionary = homes[homestead_id]
	var fslots: Dictionary = h["furnishings"]
	if not fslots.has(slot_key):
		return {"ok": false, "error": "unknown_furnishing_slot"}
	var prev := String(fslots[slot_key])
	fslots[slot_key] = ""
	_recompute_comfort(h)
	return {"ok": true, "removed": prev, "comfort_score": int(h["comfort_score"])}


func _recompute_comfort(h: Dictionary) -> void:
	var comfort := 0
	var rest_mult := 1.0
	var hearth := 0.0
	var craft := 0.0
	var storage := 40
	var fslots: Dictionary = h["furnishings"]
	for sk in fslots.keys():
		var fid := String(fslots[sk])
		if fid == "" or not FURNISHINGS.has(fid):
			continue
		var fd: Dictionary = FURNISHINGS[fid]
		comfort += int(fd["comfort"])
		if String(fd["slot_type"]) == "bed":
			rest_mult = maxf(rest_mult, float(fd["rest_mult"]))
		else:
			rest_mult += float(fd["rest_mult"])
		hearth += float(fd["hearth_strength"])
		craft += float(fd["craft_bonus"])
		storage += int(fd["storage"])
	h["comfort_score"] = clampi(comfort, 0, 100)
	h["rest_mult"] = clampf(rest_mult, 1.0, 2.0)
	h["hearth_strength"] = clampf(hearth, 0.0, 2.0)
	h["craft_bonus"] = clampf(craft, 0.0, 0.75)
	h["storage_capacity"] = storage


## Produces a canonical `BuildingPlan` consumable by `CottageBuilder` from a completed homestead.
func to_building_plan(player_slot: int, homestead_id: String) -> BuildingPlan:
	if not is_valid_slot(player_slot):
		return null
	var st := ensure_slot(player_slot)
	var homes: Dictionary = st["homesteads"]
	if not homes.has(homestead_id):
		return null
	var h: Dictionary = homes[homestead_id]
	var pdef: Dictionary = HOMESTEAD_PLANS[String(h["plan_id"])]
	var plan := BuildingPlan.from_reference_cottage()
	plan.seed = int(h["plan_seed"])
	plan.culture = pdef["culture"]
	plan.kit = &"town"
	plan.bays_x = int(pdef["bays_x"])
	plan.bays_z = int(pdef["bays_z"])
	if plan.bays_x == 3:
		plan.facade = {
			"south": ["window", "door", "window"],
			"north": ["brace_l", "window", "brace_r"],
			"west": ["brace_l", "window"] if plan.bays_z == 2 else ["brace_l", "window", "brace_r"],
			"east": ["plain", "brace_r"] if plan.bays_z == 2 else ["brace_l", "plain", "brace_r"],
		}
	return plan


# ==============================================================================
# Running a Player Business (Live Chronicle Price/Demand Sensitivity + Ledger)
# ==============================================================================

func open_business(
	player_slot: int,
	business_id: String,
	homestead_id: String,
	kind: String,
	business_name: String,
	initial_price_cp: int = -1,
	starting_float_cp: int = 120
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var bid := business_id.strip_edges()
	if bid == "" or not BUSINESS_TYPES.has(kind):
		return {"ok": false, "error": "invalid_business_spec"}
	var st := ensure_slot(player_slot)
	var homes: Dictionary = st["homesteads"]
	if not homes.has(homestead_id):
		return {"ok": false, "error": "unknown_homestead"}
	var h: Dictionary = homes[homestead_id]
	if not bool(h["completed"]):
		return {"ok": false, "error": "homestead_incomplete"}
	var bdef: Dictionary = BUSINESS_TYPES[kind]
	var req_slot := String(bdef["requires_slot"])
	if req_slot != "":
		var fslots: Dictionary = h["furnishings"]
		if String(fslots.get(req_slot, "")) == "":
			return {"ok": false, "error": "missing_required_furnishing:%s" % req_slot}
	var biz_map: Dictionary = st["businesses"]
	if biz_map.has(bid):
		return {"ok": false, "error": "business_exists"}

	var price := initial_price_cp if initial_price_cp > 0 else int(bdef["base_price_cp"])
	var biz := {
		"business_id": bid,
		"homestead_id": homestead_id,
		"settlement_id": int(h["settlement_id"]),
		"owner_slot": player_slot,
		"owner_name": String(h["owner_name"]),
		"kind": kind,
		"name": business_name if business_name.strip_edges() != "" else String(bdef["name"]),
		"unit_price_cp": price,
		"stock_units": 20,
		"auto_restock": true,
		"staff": [],               # Array[{staff_id, name, role, skill, daily_wage_cp}]
		"treasury_cp": maxi(0, starting_float_cp),
		"cumulative_revenue_cp": 0,
		"cumulative_expense_cp": 0,
		"cumulative_profit_cp": 0,
		"reputation": 35.0,
		"open": true,
		"ledger": [],              # Array[Dictionary] daily profit statements
	}
	biz_map[bid] = biz
	return {"ok": true, "business": biz.duplicate(true)}


## lane N home: a shop the player stocks by hand (ValleyHomestead): no wholesale restock from its till and no free
## opening stock, so it sells only what the player puts on the counter.
func set_hand_stocked(player_slot: int, business_id: String) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var biz_map: Dictionary = ensure_slot(player_slot)["businesses"]
	if not biz_map.has(business_id):
		return {"ok": false, "error": "unknown_business"}
	var biz: Dictionary = biz_map[business_id]
	biz["auto_restock"] = false
	biz["stock_units"] = 0
	biz["open"] = false
	return {"ok": true}


## lane N home: opens or shuts a business (a shut one has no trading day and pays no upkeep: tick_business_day).
func set_business_open(player_slot: int, business_id: String, is_open: bool) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var biz_map: Dictionary = ensure_slot(player_slot)["businesses"]
	if not biz_map.has(business_id):
		return {"ok": false, "error": "unknown_business"}
	(biz_map[business_id] as Dictionary)["open"] = is_open
	return {"ok": true, "open": is_open}


func set_business_price(player_slot: int, business_id: String, unit_price_cp: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if unit_price_cp < 1 or unit_price_cp > 5000:
		return {"ok": false, "error": "invalid_price"}
	var st := ensure_slot(player_slot)
	var biz_map: Dictionary = st["businesses"]
	if not biz_map.has(business_id):
		return {"ok": false, "error": "unknown_business"}
	var biz: Dictionary = biz_map[business_id]
	biz["unit_price_cp"] = unit_price_cp
	return {"ok": true, "unit_price_cp": unit_price_cp}


func stock_business(player_slot: int, business_id: String, units: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	if units <= 0:
		return {"ok": false, "error": "invalid_units"}
	var st := ensure_slot(player_slot)
	var biz_map: Dictionary = st["businesses"]
	if not biz_map.has(business_id):
		return {"ok": false, "error": "unknown_business"}
	var biz: Dictionary = biz_map[business_id]
	biz["stock_units"] = int(biz["stock_units"]) + units
	return {"ok": true, "stock_units": int(biz["stock_units"])}


func hire_staff(player_slot: int, business_id: String, staff_name: String, role: String = "hand", skill: int = 2, daily_wage_cp: int = -1) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var biz_map: Dictionary = st["businesses"]
	if not biz_map.has(business_id):
		return {"ok": false, "error": "unknown_business"}
	var biz: Dictionary = biz_map[business_id]
	var staff: Array = biz["staff"]
	if staff.size() >= 6:
		return {"ok": false, "error": "staff_limit_reached"}
	var bdef: Dictionary = BUSINESS_TYPES[String(biz["kind"])]
	var sid := int(st["next_staff_id"])
	st["next_staff_id"] = sid + 1
	var wage := daily_wage_cp if daily_wage_cp >= 0 else int(bdef["default_wage_cp"])   # 0: paid by the week elsewhere (ValleyHands)
	var rec := {
		"staff_id": sid,
		"name": staff_name.strip_edges() if staff_name.strip_edges() != "" else ("Hireling #%d" % sid),
		"role": role,
		"skill": clampi(skill, 1, 5),
		"daily_wage_cp": wage,
	}
	staff.append(rec)
	return {"ok": true, "staff": rec.duplicate(true), "staff_count": staff.size()}


func fire_staff(player_slot: int, business_id: String, staff_id: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var biz_map: Dictionary = st["businesses"]
	if not biz_map.has(business_id):
		return {"ok": false, "error": "unknown_business"}
	var staff: Array = (biz_map[business_id] as Dictionary)["staff"]
	for i in staff.size():
		if int((staff[i] as Dictionary)["staff_id"]) == staff_id:
			staff.remove_at(i)
			return {"ok": true, "staff_count": staff.size()}
	return {"ok": false, "error": "unknown_staff"}


## Simulates one operating day for a player business, querying live `Chronicle` prices & demand!
func tick_business_day(
	player_slot: int,
	business_id: String,
	day: int,
	chronicle: Object = null,
	market_override: Dictionary = {}
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_slot"}
	var st := ensure_slot(player_slot)
	var biz_map: Dictionary = st["businesses"]
	if not biz_map.has(business_id):
		return {"ok": false, "error": "unknown_business"}
	var biz: Dictionary = biz_map[business_id]
	if not bool(biz["open"]):
		return {"ok": true, "closed": true}

	var bdef: Dictionary = BUSINESS_TYPES[String(biz["kind"])]
	var homes: Dictionary = st["homesteads"]
	var h: Dictionary = homes.get(String(biz["homestead_id"]), {})
	var comfort := int(h.get("comfort_score", 0))

	# Pull live settlement market index & demand from C++ Chronicle when available
	var market_idx := 1.0
	var market_band := "fair"
	var demand_mult := 1.0
	var source := "baseline"
	if chronicle != null and chronicle.has_method(&"prices"):
		var raw: Variant = chronicle.call(&"prices", int(biz["settlement_id"]))
		if raw is Dictionary and (raw as Dictionary).has("goods"):
			var goods: Array = (raw as Dictionary)["goods"]
			var gidx := int(bdef["goods_index"])
			if gidx >= 0 and gidx < goods.size():
				var grow: Dictionary = goods[gidx]
				market_idx = clampf(_finite_float(grow.get("index_ratio", 1.0), 1.0), 0.25, 4.0)
				market_band = String(grow.get("band", "fair"))
				var gdem := _finite_float(grow.get("demand", 100.0), 100.0)
				var gstk := _finite_float(grow.get("stock", 100.0), 100.0)
				demand_mult = clampf((gdem + 10.0) / (gstk + 10.0), 0.55, 2.2)
				source = "live_chronicle"
	if market_override.has("index_ratio"):
		market_idx = clampf(_finite_float(market_override["index_ratio"], market_idx), 0.25, 4.0)
		source = "override"
	if market_override.has("demand_mult"):
		demand_mult = clampf(_finite_float(market_override["demand_mult"], demand_mult), 0.35, 2.5)

	# Staff capacity, skill quality, and daily wages
	var staff: Array = biz["staff"]
	var total_wages := 0
	var skill_sum := 0
	for s_v in staff:
		var sr: Dictionary = s_v
		total_wages += int(sr["daily_wage_cp"])
		skill_sum += int(sr["skill"])
	var max_capacity := int(bdef["base_capacity"]) + staff.size() * int(bdef["staff_capacity_bonus"]) + skill_sum * 2

	# Price elasticity relative to live Chronicle market price (blends craft/labor overhead + commodity index)
	var fair_price := maxf(2.0, float(bdef["base_price_cp"]) * (0.50 + 0.50 * market_idx))
	var set_price := float(int(biz["unit_price_cp"]))
	var price_ratio := set_price / fair_price
	var elasticity := 1.0
	if price_ratio <= 1.0:
		elasticity = clampf(1.0 + (1.0 - price_ratio) * 0.90, 1.0, 1.55)
	else:
		# Steep customer drop-off when gouging above fair Chronicle market rate
		elasticity = clampf(pow(1.0 / price_ratio, 2.6), 0.04, 1.0)

	var comfort_mult := 1.0 + float(comfort) * 0.0045
	var rep_mult := 0.75 + clampf(float(biz["reputation"]), 0.0, 100.0) * 0.005
	var eid := RealmRng.hash_string("biz:%d:%s" % [player_slot, business_id])
	var noise := 1.0 + RealmRng.draw_bell(world_seed, eid, RealmRng.STREAM_ECO_TRADE, day, 0.08, 0)

	var raw_demand := float(bdef["base_demand"]) * demand_mult * elasticity * comfort_mult * rep_mult * noise
	var wanted_units := clampi(int(round(raw_demand)), 0, max_capacity)

	# Auto-restock wholesale goods if enabled and treasury can cover it
	var stock := int(biz["stock_units"])
	var wholesale_unit := maxi(1, int(round(float(bdef["wholesale_cost_cp"]) * clampf(market_idx, 0.5, 2.5))))
	var restock_cost := 0
	if bool(biz["auto_restock"]) and stock < wanted_units:
		var need_u := wanted_units - stock
		var affordable := int(biz["treasury_cp"]) / wholesale_unit
		var bought := mini(need_u, maxi(0, affordable))
		stock += bought
		restock_cost = bought * wholesale_unit

	var sold := mini(wanted_units, stock)
	biz["stock_units"] = stock - sold

	var revenue := sold * int(biz["unit_price_cp"])
	var upkeep := int(bdef["daily_upkeep_cp"])
	var expenses := upkeep + total_wages + restock_cost
	var net_profit := revenue - expenses

	biz["treasury_cp"] = int(biz["treasury_cp"]) + net_profit
	biz["cumulative_revenue_cp"] = int(biz["cumulative_revenue_cp"]) + revenue
	biz["cumulative_expense_cp"] = int(biz["cumulative_expense_cp"]) + expenses
	biz["cumulative_profit_cp"] = int(biz["cumulative_profit_cp"]) + net_profit

	# Reputation drifts up with fair value + comfort, down on price gouging
	var rep_delta := 0.0
	if price_ratio > 1.35:
		rep_delta = -3.0 * (price_ratio - 1.25)
	elif sold > 0:
		rep_delta = 1.2 + float(comfort) * 0.02 + float(skill_sum) * 0.15
	biz["reputation"] = clampf(float(biz["reputation"]) + rep_delta, 0.0, 100.0)

	var entry := {
		"day": day,
		"source": source,
		"market_band": market_band,
		"market_index_ratio": snappedf(market_idx, 0.001),
		"fair_price_cp": snappedf(fair_price, 0.01),
		"unit_price_cp": int(biz["unit_price_cp"]),
		"units_sold": sold,
		"revenue_cp": revenue,
		"upkeep_cp": upkeep,
		"wages_cp": total_wages,
		"restock_cost_cp": restock_cost,
		"net_profit_cp": net_profit,
		"treasury_cp": int(biz["treasury_cp"]),
	}
	var ledger: Array = biz["ledger"]
	ledger.append(entry)
	if ledger.size() > 90:
		ledger.pop_front()
	return {"ok": true, "ledger_entry": entry.duplicate(true), "business": biz.duplicate(true)}


## Updates owner names on all homesteads and businesses during Heir succession.
func transfer_ownership_to_heir(player_slot: int, new_owner_name: String) -> Array[String]:
	if not is_valid_slot(player_slot):
		return []
	var st := ensure_slot(player_slot)
	var transferred: Array[String] = []
	var homes: Dictionary = st["homesteads"]
	var hkeys := homes.keys()
	hkeys.sort()
	for hk in hkeys:
		var h: Dictionary = homes[hk]
		h["owner_name"] = new_owner_name
		transferred.append("homestead:" + String(hk))
	var biz_map: Dictionary = st["businesses"]
	var bkeys := biz_map.keys()
	bkeys.sort()
	for bk in bkeys:
		var b: Dictionary = biz_map[bk]
		b["owner_name"] = new_owner_name
		transferred.append("business:" + String(bk))
	return transferred


static func _sum_plan_materials(stages: Array) -> Dictionary:
	var tot := {}
	for sb_v in stages:
		var sb: Dictionary = sb_v
		for mk in sb.keys():
			tot[String(mk)] = int(tot.get(String(mk), 0)) + int(sb[mk])
	return tot


# ==============================================================================
# Lossless Per-Slot Serialization & Deterministic Digest
# ==============================================================================

func to_dict(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {}
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"homesteads": (st["homesteads"] as Dictionary).duplicate(true),
		"businesses": (st["businesses"] as Dictionary).duplicate(true),
		"next_staff_id": int(st["next_staff_id"]),
	}


func from_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "homestead_business snapshot must be a Dictionary"}
	var snap: Dictionary = d
	var ver_v: Variant = snap.get("schema_version", null)
	if (ver_v is bool) or not (ver_v is int) or int(ver_v) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported homestead_business schema_version %s" % str(ver_v)}
	if not (snap.get("homesteads") is Dictionary) or not (snap.get("businesses") is Dictionary):
		return {"ok": false, "error": "homestead_business snapshot missing collections"}

	var homes_in: Dictionary = snap["homesteads"]
	for hk in homes_in.keys():
		if not (homes_in[hk] is Dictionary):
			return {"ok": false, "error": "homestead entry must be Dictionary"}
		var h: Dictionary = homes_in[hk]
		for fk: String in ["build_progress", "rest_mult", "hearth_strength", "craft_bonus"]:
			var fv: Variant = h.get(fk, null)
			if (fv is bool) or not (fv is float or fv is int) or not is_finite(float(fv)):
				return {"ok": false, "error": "homestead.%s must be finite" % fk}

	var biz_in: Dictionary = snap["businesses"]
	for bk in biz_in.keys():
		if not (biz_in[bk] is Dictionary):
			return {"ok": false, "error": "business entry must be Dictionary"}
		var b: Dictionary = biz_in[bk]
		var rv: Variant = b.get("reputation", null)
		if (rv is bool) or not (rv is float or rv is int) or not is_finite(float(rv)):
			return {"ok": false, "error": "business.reputation must be finite"}

	var ns_v: Variant = snap.get("next_staff_id", 1)
	if (ns_v is bool) or not (ns_v is int) or int(ns_v) < 1:
		return {"ok": false, "error": "homestead_business.next_staff_id must be >= 1"}

	var st := _new_slot_state(player_slot)
	st["homesteads"] = homes_in.duplicate(true)
	st["businesses"] = biz_in.duplicate(true)
	st["next_staff_id"] = int(ns_v)
	_slots[player_slot] = st
	return {"ok": true, "error": ""}


func slot_digest(player_slot: int) -> String:
	if not is_valid_slot(player_slot):
		return ""
	var st: Dictionary = _slots[player_slot] if _slots.has(player_slot) else _new_slot_state(player_slot)
	var h_out := {}
	var hkeys := (st["homesteads"] as Dictionary).keys()
	hkeys.sort()
	for hk in hkeys:
		var h: Dictionary = (st["homesteads"] as Dictionary)[hk]
		h_out[String(hk)] = {
			"owner": String(h["owner_name"]),
			"stage": int(h["stage"]),
			"done": bool(h["completed"]),
			"comfort": int(h["comfort_score"]),
			"furn": h["furnishings"],
		}
	var b_out := {}
	var bkeys := (st["businesses"] as Dictionary).keys()
	bkeys.sort()
	for bk in bkeys:
		var b: Dictionary = (st["businesses"] as Dictionary)[bk]
		b_out[String(bk)] = {
			"owner": String(b["owner_name"]),
			"price": int(b["unit_price_cp"]),
			"stock": int(b["stock_units"]),
			"treasury": int(b["treasury_cp"]),
			"profit": int(b["cumulative_profit_cp"]),
			"staff_n": (b["staff"] as Array).size(),
			"ledger_n": (b["ledger"] as Array).size(),
		}
	return RealmRng.hash_variant({"slot": player_slot, "homesteads": h_out, "businesses": b_out})


func state_digest() -> String:
	var slots_d := {}
	for s: int in slot_ids():
		slots_d[str(s)] = slot_digest(s)
	return RealmRng.hash_variant({"world_seed": world_seed, "slots": slots_d})
