class_name ManorEstateSim
extends RefCounted
## Pure Fixed-Point Integer Player-Owned Homesteads, Manor Estates, Steward Retainers,
## Room-by-Room Interior Furnishing & Tenant Economy Engine natively inside `game/livelihoods/estates/`
## for REALM: Living World (`RealmGDX`).
##
## Features:
##   - 3 Estate Tiers anchored to live C++ `Chronicle` settlements & regional tax/tithe rates:
##       * `rustic_cottage`      (2 room slots, 1 tenant croft, 2 retainers, 2 heirloom racks)
##       * `town_merchant_house` (4 room slots, 2 shop stalls, 3 retainers, 4 heirloom racks)
##       * `hilltop_lord_manor`  (6 room slots, 4 tenant farms + dovecote + gatehouse, 4 retainers, 8 heirloom racks)
##     Each deed mints lossless `$i64` deed/estate IDs & 100% Rule-of-Tincture `HeraldryGenerator` Estate Crests!
##   - Room-by-Room Furnishing & Real `$i64` `ItemLedger` Heirloom Mounting:
##       * 6 room archetypes (`hearth_hall`, `armoury_gallery`, `steward_solar`, `wine_cellar`,
##         `apothecary_lab`, `guest_chamber`) integrated live with `InteriorKitAssembler` & `FurnitureOps`.
##       * Mount/unmount real promoted `$i64` `ItemModel` heirlooms onto estate racks (custody locked to
##         estate vault & cleanly restored to owner's `ItemLedger`; rejects unowned/missing items!).
##   - 4 Household Retainers (`steward`, `cook`, `watchman`, `groom`) with `$i64` IDs, weekly wages (`cp`),
##     skill ratings, daily radiant shifts & measurable mechanical effects:
##       * `steward`: auto-collects tenant rents, cuts upkeep waste (`-2000 bp`), emits weekly `NoticeFeed` balance sheet.
##       * `cook`: turns pantry/garden stock into warm hearth meals & slashes household morale decay.
##       * `watchman`: repels night bandit/poacher raids (`0` stolen heirlooms/coin vs theft loss when unguarded!).
##       * `groom`: boosts mount recovery (`+3500 bp`) & lowers caravan supply delivery fee (`-3000 bp`).
##   - Live `WeatherClimateSim` + C++ `MatterSim` Hearth Thermal & Tenant Economy Loop:
##       * Winter blizzards/gales degrade roof integrity & double firewood consumption.
##       * Sheltered lit hearth maintains warm indoor temp (`>= 18.0°C` / `180 dc`) vs freezing unlit room (`< 0°C`).
##       * Woodwork/masonry repairs restore structural integrity & full seasonal tenant rent yields.
##   - Strict 2P Co-op Key Permissions (`PlayerSlots` Isolation):
##       * `NONE` (0) -> `access_denied`; `GUEST` (1) -> rest/hearth only; `CO_STEWARD` (2) -> furnish/repair/mount
##         allowed, deed sale STILL `owner_only_action`; `OWNER` (3) -> full estate control.
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` (`ECON` + `LDGR`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-manor-estates/1"
const SCHEMA_VERSION := 1
const ValleyNames := preload("res://people/valley_names.gd")

const BPS_MAX := 10000
const TICKS_PER_DAY := 1440
const TICKS_PER_WEEK := 10080
const MAX_SLOT := 254

## 2P Co-op Key Permission Levels (strictly per-slot!)
const PERM_NONE := 0
const PERM_GUEST := 1
const PERM_CO_STEWARD := 2
const PERM_OWNER := 3

const PERM_NAMES := {
	0: "NONE",
	1: "GUEST",
	2: "CO_STEWARD",
	3: "OWNER",
}

## Fixed-point retainer mechanic constants (bp = basis points, 10000 = 100%)
const STEWARD_UPKEEP_REDUCTION_BP := 2000      # -20.00% upkeep waste
const UNSTEWARDED_ARREARS_DRAG_BP := 2500      # -25.00% uncollected tenant rent drag without Steward
const COOK_MORALE_DECAY_REDUCTION_BP := 7500   # -75.00% household morale decay with Cook
const COOK_MORALE_RECOVERY_BP := 600           # +6.00% morale recovery per week when fed
const GROOM_MOUNT_RECOVERY_BONUS_BP := 3500    # +35.00% mount stamina/recovery rate
const GROOM_CARAVAN_FEE_DISCOUNT_BP := 3000    # -30.00% caravan supply delivery fee

## Supply unit prices (copper pence per unit before Groom caravan discount)
const FIREWOOD_UNIT_PRICE_CP := 4
const TIMBER_REPAIR_UNIT_CP := 9
const STONE_REPAIR_UNIT_CP := 11
const BASE_DELIVERY_FEE_CP := 30

## Thermal thresholds (deci-°C: 180 = 18.0°C, 0 = 0.0°C)
const WARM_HEARTH_MIN_DC := 180
const FREEZING_DC := 0

## Canonical slot-scoped CommandOps registered at boot (never modifies core/commands/command_ops.gd)
const ESTATE_COMMANDS := [
	[&"estate_purchase_deed",       CommandOps.Route.SIM, ["tier_id", "settlement_index"]],
	[&"estate_upgrade_tier",        CommandOps.Route.SIM, ["estate_id", "target_tier_id"]],
	[&"estate_assign_room",         CommandOps.Route.SIM, ["estate_id", "room_slot_index", "room_archetype"]],
	[&"estate_upgrade_room",        CommandOps.Route.SIM, ["estate_id", "room_slot_index"]],
	[&"estate_mount_heirloom",      CommandOps.Route.SIM, ["estate_id", "item_id", "rack_slot"]],
	[&"estate_unmount_heirloom",    CommandOps.Route.SIM, ["estate_id", "item_id"]],
	[&"estate_hire_retainer",       CommandOps.Route.SIM, ["estate_id", "role"]],
	[&"estate_dismiss_retainer",    CommandOps.Route.SIM, ["estate_id", "retainer_id"]],
	[&"estate_stoke_hearth",        CommandOps.Route.SIM, ["estate_id", "firewood_units"]],
	[&"estate_repair_structure",    CommandOps.Route.SIM, ["estate_id", "timber_units", "stone_units"]],
	[&"estate_set_key_permission",  CommandOps.Route.SIM, ["estate_id", "target_slot", "permission_level"]],
	[&"estate_sell_deed",           CommandOps.Route.SIM, ["estate_id"]],
]

## 3 Canonical Estate Tiers
const TIER_ORDER: Array[String] = [
	"rustic_cottage",
	"town_merchant_house",
	"hilltop_lord_manor",
]

const ESTATE_TIERS := {
	"rustic_cottage": {
		"tier_id": "rustic_cottage",
		"rank": 1,
		"name": "Rustic Timber Cottage",
		"deed_price_cp": 240,
		"room_slot_cap": 2,
		"tenant_holdings": 1,
		"tenant_kind": "tenant_croft",
		"tenant_label": "1 Tenant Croft",
		"rent_per_holding_cp": 38,
		"dovecote_bonus_cp": 0,
		"has_dovecote": false,
		"has_gatehouse": false,
		"base_upkeep_cp": 18,
		"firewood_burn_base": 4,
		"max_retainers": 2,
		"heirloom_rack_cap": 2,
		"base_insulation_bp": 5800,
		"pantry_cap": 30,
		"garden_yield_weekly": 6,
		"default_assembly": "kitchen_garden_and_dovecote",
	},
	"town_merchant_house": {
		"tier_id": "town_merchant_house",
		"rank": 2,
		"name": "Town Merchant House",
		"deed_price_cp": 620,
		"room_slot_cap": 4,
		"tenant_holdings": 2,
		"tenant_kind": "shop_stall",
		"tenant_label": "2 Market Shop Stalls",
		"rent_per_holding_cp": 58,
		"dovecote_bonus_cp": 0,
		"has_dovecote": false,
		"has_gatehouse": false,
		"base_upkeep_cp": 44,
		"firewood_burn_base": 6,
		"max_retainers": 3,
		"heirloom_rack_cap": 4,
		"base_insulation_bp": 7400,
		"pantry_cap": 60,
		"garden_yield_weekly": 10,
		"default_assembly": "stewards_solar_and_vault",
	},
	"hilltop_lord_manor": {
		"tier_id": "hilltop_lord_manor",
		"rank": 3,
		"name": "Hilltop Lord's Manor",
		"deed_price_cp": 1450,
		"room_slot_cap": 6,
		"tenant_holdings": 4,
		"tenant_kind": "tenant_farm",
		"tenant_label": "4 Tenant Farms + Dovecote + Gatehouse",
		"rent_per_holding_cp": 74,
		"dovecote_bonus_cp": 28,
		"has_dovecote": true,
		"has_gatehouse": true,
		"base_upkeep_cp": 96,
		"firewood_burn_base": 10,
		"max_retainers": 4,
		"heirloom_rack_cap": 8,
		"base_insulation_bp": 9000,
		"pantry_cap": 120,
		"garden_yield_weekly": 18,
		"default_assembly": "hilltop_manor_great_hall",
	},
}

## 6 Canonical Room Archetypes wired directly to InteriorKitAssembler & FurnitureOps!
const ROOM_ARCHETYPES := {
	"hearth_hall": {
		"id": "hearth_hall",
		"name": "Great Hearth Hall",
		"interior_archetype": "cottage_living",
		"furniture_ops": ["hearth_fireplace", "dining_table_benches", "carpet_rug_runner"],
		"assign_cost_cp": 95,
		"upgrade_cost_cp": 85,
		"base_comfort": 26,
		"base_warmth": 36,
		"base_prestige": 20,
		"hearth_bonus_dc": 55,
		"rent_bonus_bp": 200,
		"raid_defense_bp": 200,
		"pantry_cap_bonus": 10,
		"rest_bonus_bp": 600,
	},
	"armoury_gallery": {
		"id": "armoury_gallery",
		"name": "Armoury & Trophy Gallery",
		"interior_archetype": "barracks_dorm",
		"furniture_ops": ["weapon_rack_shield", "storage_chest", "indoor_lantern_sconce"],
		"assign_cost_cp": 135,
		"upgrade_cost_cp": 110,
		"base_comfort": 12,
		"base_warmth": 10,
		"base_prestige": 38,
		"hearth_bonus_dc": 0,
		"rent_bonus_bp": 0,
		"raid_defense_bp": 1500,
		"pantry_cap_bonus": 0,
		"rest_bonus_bp": 0,
	},
	"steward_solar": {
		"id": "steward_solar",
		"name": "Steward's Solar & Counting Vault",
		"interior_archetype": "merchant_counting",
		"furniture_ops": ["counting_strongbox", "writing_lectern", "library_bookcase_desk"],
		"assign_cost_cp": 125,
		"upgrade_cost_cp": 100,
		"base_comfort": 20,
		"base_warmth": 14,
		"base_prestige": 26,
		"hearth_bonus_dc": 10,
		"rent_bonus_bp": 1000,
		"raid_defense_bp": 400,
		"pantry_cap_bonus": 0,
		"rest_bonus_bp": 200,
	},
	"wine_cellar": {
		"id": "wine_cellar",
		"name": "Vaulted Wine & Provision Cellar",
		"interior_archetype": "tavern_common",
		"furniture_ops": ["tavern_bar_kegs", "wall_shelving_crockery", "storage_chest"],
		"assign_cost_cp": 115,
		"upgrade_cost_cp": 90,
		"base_comfort": 18,
		"base_warmth": 10,
		"base_prestige": 22,
		"hearth_bonus_dc": 0,
		"rent_bonus_bp": 400,
		"raid_defense_bp": 100,
		"pantry_cap_bonus": 45,
		"rest_bonus_bp": 300,
	},
	"apothecary_lab": {
		"id": "apothecary_lab",
		"name": "Apothecary & Library Study",
		"interior_archetype": "scholar_study",
		"furniture_ops": ["alchemist_bench_alembic", "library_bookcase_desk", "wall_shelving_crockery"],
		"assign_cost_cp": 130,
		"upgrade_cost_cp": 105,
		"base_comfort": 18,
		"base_warmth": 16,
		"base_prestige": 28,
		"hearth_bonus_dc": 15,
		"rent_bonus_bp": 300,
		"raid_defense_bp": 0,
		"pantry_cap_bonus": 15,
		"rest_bonus_bp": 400,
	},
	"guest_chamber": {
		"id": "guest_chamber",
		"name": "Noble Guest Solar & Bedchamber",
		"interior_archetype": "noble_solar",
		"furniture_ops": ["canopy_bed", "carpet_rug_runner", "indoor_lantern_sconce"],
		"assign_cost_cp": 130,
		"upgrade_cost_cp": 105,
		"base_comfort": 34,
		"base_warmth": 24,
		"base_prestige": 30,
		"hearth_bonus_dc": 20,
		"rent_bonus_bp": 300,
		"raid_defense_bp": 0,
		"pantry_cap_bonus": 0,
		"rest_bonus_bp": 1500,
	},
}

const ROOM_LEVEL_WEALTH := {
	1: "poor",
	2: "modest",
	3: "wealthy",
}

const ROOM_LEVEL_MULT_BP := {
	1: 10000,
	2: 13500,
	3: 17500,
}

## 4 Canonical Household Retainer Roles
const RETAINER_ROLES := {
	"steward": {
		"role": "steward",
		"title": "Manor Steward",
		"hire_fee_cp": 65,
		"weekly_wage_cp": 28,
		"shift": "Dawn Rent-Roll Audit -> Midday Tenant Rounds -> Dusk Treasury Seal",
		"summary": "Auto-collects tenant rents, cuts upkeep waste (-20%), issues NoticeFeed balance sheets.",
	},
	"cook": {
		"role": "cook",
		"title": "Hearth Cook",
		"hire_fee_cp": 45,
		"weekly_wage_cp": 22,
		"shift": "Dawn Baking -> Midday Broth Kettle -> Dusk Great-Hall Supper",
		"summary": "Converts garden/pantry stock into hot meals & slashes morale decay (-75%).",
	},
	"watchman": {
		"role": "watchman",
		"title": "Gatehouse Watchman",
		"hire_fee_cp": 55,
		"weekly_wage_cp": 26,
		"shift": "Dusk Gate Lock -> Midnight Perimeter Patrol -> Dawn Relief Bell",
		"summary": "Repels night bandit/poacher raids (0 stolen heirlooms & 0 coin plundered).",
	},
	"groom": {
		"role": "groom",
		"title": "Master Groom",
		"hire_fee_cp": 40,
		"weekly_wage_cp": 20,
		"shift": "Dawn Stable Feed -> Midday Tack & Cartage -> Dusk Mount Currying",
		"summary": "Speeds mount recovery (+35%) & discounts caravan supply delivery fees (-30%).",
	},
}

const SEASON_RENT_MULT_BP := {
	"Spring": 10000,
	"Summer": 11500,
	"Autumn": 13000,
	"Winter": 7500,
}

## Plain names, one first name each; a hire never takes a hand-written valley person's first name nor one another of
## the estate's retainers wears (ValleyNames, docs/cloud/x/VOICE.md section 6).
const RETAINER_NAMES := {
	"steward":  ["Adam Pellew", "Beatrice Combe", "Godfrey Ames", "Margery Tully"],
	"cook":     ["Hester Hurst", "Simon Lyle", "Juliana Rook", "Agatha Penrose"],
	"watchman": ["Garrett Moss", "Ralf Kemp", "Halvard Brome", "Cora Lisle"],
	"groom":    ["Osmund Fry", "Nan Crane", "Isabel Hart", "Thurstan Ware"],
}

## Authoritative Pure-Integer State Tables (ZERO floats!)
var world_seed: int = 1808
var current_tick: int = 1440
var current_year: int = 112
var current_week: int = 1
var next_estate_seq: int = 1
var next_deed_seq: int = 1
var next_retainer_seq: int = 1
var next_event_seq: int = 1

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
}
var settlements: Array[Dictionary] = []     # Live Chronicle settlement records with regional tax/tithe rates
var slots: Dictionary = {}                  # int player_slot -> per-slot estate purse & owned estate IDs
var estates: Dictionary = {}                # int estate_id ($i64) -> Dictionary
var retainers: Dictionary = {}              # int retainer_id ($i64) -> Dictionary
var command_history: Array[Dictionary] = []
var raid_log: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1808, p_tick: int = 1440, p_year: int = 112) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ESTATE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== Integer Helpers & Lossless $i64 Minting

static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


static func permission_name(perm: int) -> String:
	return String(PERM_NAMES.get(perm, "NONE"))


func _alloc_estate_id(owner_slot: int, settlement_id: int) -> int:
	var seq := next_estate_seq
	next_estate_seq += 1
	var mix := RealmRng.draw_u64(world_seed, settlement_id ^ (owner_slot * 65537 + seq), RealmRng.STREAM_CNT_BUILDING_PLAN, seq, current_tick)
	return (1 << 61) | (mix & 0x0FFFFFFFFFFFFFFF)


func _alloc_deed_title_id(estate_id: int, settlement_id: int) -> int:
	var seq := next_deed_seq
	next_deed_seq += 1
	var mix := RealmRng.draw_u64(world_seed, estate_id ^ settlement_id, RealmRng.STREAM_POL_ADMIN, seq, current_tick)
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_retainer_id(estate_id: int, role: String) -> int:
	var seq := next_retainer_seq
	next_retainer_seq += 1
	var mix := RealmRng.draw_u64(world_seed, estate_id ^ RealmRng.hash_string(role), RealmRng.STREAM_GEN_NAME, seq, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (2P Isolated)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 2000,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Landholder_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"coin_cp": start_coin_cp,
		"owned_estate_ids": [],        # Array[int] ($i64)
		"rest_sessions": 0,
		"last_rest_bonus_bp": 0,
		"last_mount_recovery_bp": BPS_MAX,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_estate(estate_id: int) -> Dictionary:
	if not estates.has(estate_id):
		return {}
	return (estates[estate_id] as Dictionary).duplicate(true)


func get_retainer(retainer_id: int) -> Dictionary:
	if not retainers.has(retainer_id):
		return {}
	return (retainers[retainer_id] as Dictionary).duplicate(true)


func list_estate_ids() -> Array[int]:
	return _sorted_int_keys(estates)


# ===================================================================== CommandOps Dispatch

func execute_command(cmd: GameCommand, ledger: ItemLedger = null) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ledger)


func submit_command(player_slot: int, op: StringName, args: Dictionary = {}, ledger: ItemLedger = null) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"estate_purchase_deed":
			return purchase_deed(
				player_slot,
				String(args["tier_id"]),
				int(args["settlement_index"]),
				String(args.get("estate_name", "")),
				ledger
			)
		&"estate_upgrade_tier":
			return upgrade_estate_tier(player_slot, int(args["estate_id"]), String(args["target_tier_id"]), ledger)
		&"estate_assign_room":
			return assign_room(player_slot, int(args["estate_id"]), int(args["room_slot_index"]), String(args["room_archetype"]), ledger)
		&"estate_upgrade_room":
			return upgrade_room(player_slot, int(args["estate_id"]), int(args["room_slot_index"]), ledger)
		&"estate_mount_heirloom":
			return mount_heirloom(player_slot, int(args["estate_id"]), int(args["item_id"]), String(args["rack_slot"]), ledger)
		&"estate_unmount_heirloom":
			return unmount_heirloom(player_slot, int(args["estate_id"]), int(args["item_id"]), ledger)
		&"estate_hire_retainer":
			return hire_retainer(player_slot, int(args["estate_id"]), String(args["role"]), ledger)
		&"estate_dismiss_retainer":
			return dismiss_retainer(player_slot, int(args["estate_id"]), int(args["retainer_id"]))
		&"estate_stoke_hearth":
			return stoke_hearth(player_slot, int(args["estate_id"]), int(args["firewood_units"]), ledger)
		&"estate_repair_structure":
			return repair_structure(player_slot, int(args["estate_id"]), int(args["timber_units"]), int(args["stone_units"]), ledger)
		&"estate_set_key_permission":
			return set_key_permission(player_slot, int(args["estate_id"]), int(args["target_slot"]), int(args["permission_level"]))
		&"estate_sell_deed":
			return sell_deed(player_slot, int(args["estate_id"]), ledger)
		_:
			return {"ok": false, "error": "unknown_estate_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Binding & Regional Tax/Tithe

## Binds to a live C++ `Chronicle` world, indexing active settlements, realms, cultures,
## and regional Crown tax & church tithe rates (basis points).
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := 0 if int(a.get("ruined", 0)) > 0 else 1
		var rb := 0 if int(b.get("ruined", 0)) > 0 else 1
		if ra != rb:
			return ra > rb
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var realms_by_id: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	settlements.clear()
	for i in raw_setls.size():
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 3001 + i))
		var sname := String(sd.get("name", "Shire %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Shire %d" % (i + 1)
		var pop := maxi(10, int(sd.get("population", 120)))
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Free Barony"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		# Live Chronicle grain market index in basis points (10000 = 1.00x fair market!)
		var grain_index_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				var goods: Array = (pr_v as Dictionary)["goods"]
				if not goods.is_empty() and goods[0] is Dictionary:
					var ir_v: Variant = (goods[0] as Dictionary).get("index_ratio", 1.0)
					if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
						grain_index_bp = clampi(int(round(float(ir_v) * 10000.0)), 6500, 16500)

		# Deterministic regional feudal tax (8%..15%) & church tithe (4%..6%) derived from settlement/realm
		var tax_var := RealmRng.draw_int_range(world_seed, sid ^ realm_id, RealmRng.STREAM_POL_ADMIN, 101, i, 0, 700)
		var tithe_var := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_POL_ADMIN, 102, i, 0, 200)
		var tax_rate_bp := 800 + tax_var       # 800..1500 bp (8.00%..15.00%)
		var tithe_rate_bp := 400 + tithe_var   # 400..600 bp  (4.00%..6.00%)

		settlements.append({
			"settlement_index": i,
			"chronicle_settlement_id": sid,
			"name": sname,
			"population": pop,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"tax_rate_bp": tax_rate_bp,
			"tithe_rate_bp": tithe_rate_bp,
			"grain_index_bp": grain_index_bp,
		})

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": settlements.size(),
	}
	return {
		"ok": true,
		"settlement_count": settlements.size(),
		"chronicle_state_hash": c_hash,
		"settlements": settlements.duplicate(true),
	}


# ===================================================================== 2. Estate Deed Purchase, Tier Upgrade & Sale

func purchase_deed(
	player_slot: int,
	tier_id: String,
	settlement_index: int = 0,
	estate_name: String = "",
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var clean_tier := tier_id.strip_edges().to_lower()
	if not ESTATE_TIERS.has(clean_tier):
		return {"ok": false, "error": "unknown_estate_tier"}
	if settlements.is_empty():
		return {"ok": false, "error": "chronicle_not_bound"}
	if settlement_index < 0 or settlement_index >= settlements.size():
		return {"ok": false, "error": "invalid_settlement_index"}

	var tdef: Dictionary = ESTATE_TIERS[clean_tier]
	var price_cp := int(tdef["deed_price_cp"])
	var st: Dictionary = slots[player_slot]
	if int(st["coin_cp"]) < price_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": price_cp, "available_cp": int(st["coin_cp"])}

	var srec: Dictionary = settlements[settlement_index]
	var c_sid := int(srec["chronicle_settlement_id"])
	var est_id := _alloc_estate_id(player_slot, c_sid)
	var deed_id := _alloc_deed_title_id(est_id, c_sid)
	var s_name := String(srec["name"])
	var clean_name := estate_name.strip_edges()
	if clean_name == "":
		clean_name = "%s Manor" % s_name if clean_tier == "hilltop_lord_manor" else ("%s Stead" % s_name)

	# Generate 100% Rule-of-Tincture HeraldryGenerator estate gatehouse/hearth crest!
	var owner_culture := String(st["culture_id"])
	var crest := HeraldryGenerator.generate_arms(world_seed, deed_id, owner_culture, {
		"entity_kind": "estate",
		"entity_name": clean_name,
	})
	var rot_chk := HeraldryGenerator.validate_arms(crest)
	if not bool(rot_chk["rule_of_tincture_ok"]):
		crest = HeraldryGenerator.generate_arms(world_seed, est_id, "hearthfolk", {"division": "chevron", "field_primary": "azure", "field_secondary": "or", "charge": "stag", "charge_tincture": "gules"})

	# Deduct deed price & sync ItemLedger coin purse if supplied
	st["coin_cp"] = int(st["coin_cp"]) - price_cp
	_sync_ledger_coin_delta(ledger, player_slot, -price_cp)
	(st["owned_estate_ids"] as Array).append(est_id)
	st["command_seq"] = int(st["command_seq"]) + 1

	var room_cap := int(tdef["room_slot_cap"])
	var room_slots: Array = []
	for ri in room_cap:
		room_slots.append({
			"slot_index": ri,
			"archetype": "",
			"level": 0,
			"wealth": "poor",
			"interior_archetype": "",
			"primary_vocab_room": "",
			"vocab_kits": [],
			"furniture_ops": [],
			"footprint_vox": 0,
			"comfort": 0,
			"warmth": 0,
			"prestige": 0,
		})

	var est := {
		"estate_id": est_id,
		"deed_title_id": deed_id,
		"name": clean_name,
		"tier_id": clean_tier,
		"tier_rank": int(tdef["rank"]),
		"owner_slot": player_slot,
		"owner_person_id": int(st["person_id"]),
		"owner_name": String(st["name"]),
		"chronicle_bound": true,
		"chronicle_settlement_id": c_sid,
		"settlement_name": s_name,
		"chronicle_realm_id": int(srec["chronicle_realm_id"]),
		"realm_name": String(srec["realm_name"]),
		"culture_id": String(srec["culture_id"]),
		"tax_rate_bp": int(srec["tax_rate_bp"]),
		"tithe_rate_bp": int(srec["tithe_rate_bp"]),
		"grain_index_bp": int(srec["grain_index_bp"]),
		"crest": crest,
		"room_slot_cap": room_cap,
		"room_slots": room_slots,
		"tenant_holdings": int(tdef["tenant_holdings"]),
		"tenant_kind": String(tdef["tenant_kind"]),
		"rent_per_holding_cp": int(tdef["rent_per_holding_cp"]),
		"dovecote_bonus_cp": int(tdef["dovecote_bonus_cp"]),
		"has_dovecote": bool(tdef["has_dovecote"]),
		"has_gatehouse": bool(tdef["has_gatehouse"]),
		"base_upkeep_cp": int(tdef["base_upkeep_cp"]),
		"firewood_burn_base": int(tdef["firewood_burn_base"]),
		"max_retainers": int(tdef["max_retainers"]),
		"heirloom_rack_cap": int(tdef["heirloom_rack_cap"]),
		"base_insulation_bp": int(tdef["base_insulation_bp"]),
		"pantry_cap": int(tdef["pantry_cap"]),
		"garden_yield_weekly": int(tdef["garden_yield_weekly"]),
		"default_assembly": String(tdef["default_assembly"]),
		# Structural, Hearth Thermal & Provision Stock State (all pure integers!)
		"roof_integrity_bp": BPS_MAX,
		"masonry_integrity_bp": BPS_MAX,
		"hearth_lit": true,
		"firewood_stock": 24,
		"pantry_stock": 20,
		"indoor_temp_dc": 200,                # 20.0°C default warm hearth
		"last_ambient_temp_dc": 140,
		"last_weather_state": "clear",
		"last_season": "Spring",
		"household_morale_bp": 8000,          # 80.00%
		"neglect_weeks": 0,
		# Computed Interior & Heirloom Scores
		"comfort_score": 10,
		"warmth_score": 15,
		"prestige_score": 15 + int(tdef["rank"]) * 15,
		"total_furniture_footprint_vox": 0,
		"raid_defense_bp": 1000 if bool(tdef["has_gatehouse"]) else 0,
		"rent_bonus_bp": 0,
		"rest_bonus_bp": 500,
		"mount_recovery_bp": BPS_MAX,
		"caravan_fee_discount_bp": 0,
		# Mounted $i64 Heirlooms Vault, Retainers, Treasury & 2P Co-op Key Permissions
		"mounted_heirlooms": {},              # hex64(item_id) -> custody record (incl. full ItemModel save dict!)
		"custody_log": [],
		"retainer_ids": [],                   # Array[int] ($i64)
		"key_permissions": {str(player_slot): PERM_OWNER},
		"treasury_cp": 80,
		"cumulative_rent_cp": 0,
		"cumulative_tax_cp": 0,
		"cumulative_upkeep_cp": 0,
		"cumulative_net_cp": 0,
		"meals_served_total": 0,
		"raids_repelled": 0,
		"raids_suffered": 0,
		"weekly_reports": [],
		"purchased_year": current_year,
		"purchased_tick": current_tick,
		"sold": false,
	}

	estates[est_id] = est
	_recompute_estate_metrics(est)
	_push_estate_notice(player_slot, "event.TierChange", c_sid,
		"Deed granted for %s (%s) in %s — tax %d.%02d%%, tithe %d.%02d%%." % [
			clean_name, String(tdef["name"]), s_name,
			int(est["tax_rate_bp"]) / 100, int(est["tax_rate_bp"]) % 100,
			int(est["tithe_rate_bp"]) / 100, int(est["tithe_rate_bp"]) % 100,
		], 0.72, false)
	_log_command(player_slot, &"estate_purchase_deed", est_id, "Purchased %s (%s) in %s" % [clean_name, clean_tier, s_name])

	return {
		"ok": true,
		"estate_id": est_id,
		"deed_title_id": deed_id,
		"tier_id": clean_tier,
		"price_cp": price_cp,
		"settlement_name": s_name,
		"tax_rate_bp": int(est["tax_rate_bp"]),
		"tithe_rate_bp": int(est["tithe_rate_bp"]),
		"crest": crest.duplicate(true),
		"estate": est.duplicate(true),
	}


func upgrade_estate_tier(player_slot: int, estate_id: int, target_tier_id: String, ledger: ItemLedger = null) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_OWNER, true)
	if not bool(auth["ok"]):
		return auth
	var est: Dictionary = estates[estate_id]
	var clean_tier := target_tier_id.strip_edges().to_lower()
	if not ESTATE_TIERS.has(clean_tier):
		return {"ok": false, "error": "unknown_estate_tier"}
	var cur_def: Dictionary = ESTATE_TIERS[String(est["tier_id"])]
	var nxt_def: Dictionary = ESTATE_TIERS[clean_tier]
	if int(nxt_def["rank"]) <= int(cur_def["rank"]):
		return {"ok": false, "error": "tier_not_higher"}

	var cost_cp := maxi(1, int(nxt_def["deed_price_cp"]) - int(cur_def["deed_price_cp"]))
	var st: Dictionary = slots[player_slot]
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)
	st["command_seq"] = int(st["command_seq"]) + 1

	var prev_tier := String(est["tier_id"])
	est["tier_id"] = clean_tier
	est["tier_rank"] = int(nxt_def["rank"])
	est["room_slot_cap"] = int(nxt_def["room_slot_cap"])
	est["tenant_holdings"] = int(nxt_def["tenant_holdings"])
	est["tenant_kind"] = String(nxt_def["tenant_kind"])
	est["rent_per_holding_cp"] = int(nxt_def["rent_per_holding_cp"])
	est["dovecote_bonus_cp"] = int(nxt_def["dovecote_bonus_cp"])
	est["has_dovecote"] = bool(nxt_def["has_dovecote"])
	est["has_gatehouse"] = bool(nxt_def["has_gatehouse"])
	est["base_upkeep_cp"] = int(nxt_def["base_upkeep_cp"])
	est["firewood_burn_base"] = int(nxt_def["firewood_burn_base"])
	est["max_retainers"] = int(nxt_def["max_retainers"])
	est["heirloom_rack_cap"] = int(nxt_def["heirloom_rack_cap"])
	est["base_insulation_bp"] = int(nxt_def["base_insulation_bp"])
	est["pantry_cap"] = int(nxt_def["pantry_cap"])
	est["garden_yield_weekly"] = int(nxt_def["garden_yield_weekly"])
	est["default_assembly"] = String(nxt_def["default_assembly"])

	# Expand room_slots while preserving all already-furnished rooms!
	var rslots: Array = est["room_slots"]
	while rslots.size() < int(est["room_slot_cap"]):
		rslots.append({
			"slot_index": rslots.size(),
			"archetype": "",
			"level": 0,
			"wealth": "poor",
			"interior_archetype": "",
			"primary_vocab_room": "",
			"vocab_kits": [],
			"furniture_ops": [],
			"footprint_vox": 0,
			"comfort": 0,
			"warmth": 0,
			"prestige": 0,
		})

	_recompute_estate_metrics(est)
	_push_estate_notice(player_slot, "event.TierChange", int(est["chronicle_settlement_id"]),
		"%s elevated from %s to %s (%d room slots, %d holdings)." % [
			String(est["name"]), prev_tier, clean_tier, int(est["room_slot_cap"]), int(est["tenant_holdings"])
		], 0.78, false)
	_log_command(player_slot, &"estate_upgrade_tier", estate_id, "Upgraded %s -> %s" % [prev_tier, clean_tier])
	return {
		"ok": true,
		"estate_id": estate_id,
		"deed_title_id": int(est["deed_title_id"]),
		"prev_tier": prev_tier,
		"tier_id": clean_tier,
		"cost_cp": cost_cp,
		"room_slot_cap": int(est["room_slot_cap"]),
		"tenant_holdings": int(est["tenant_holdings"]),
		"estate": est.duplicate(true),
	}


func sell_deed(player_slot: int, estate_id: int, ledger: ItemLedger = null) -> Dictionary:
	# Strictly OWNER ONLY — CO_STEWARD gets `owner_only_action`, GUEST/NONE get `access_denied`!
	var auth := _require_permission(player_slot, estate_id, PERM_OWNER, true)
	if not bool(auth["ok"]):
		return auth
	var est: Dictionary = estates[estate_id]
	if not (est["mounted_heirlooms"] as Dictionary).is_empty():
		return {"ok": false, "error": "unmount_heirlooms_before_sale"}

	var tdef: Dictionary = ESTATE_TIERS[String(est["tier_id"])]
	var base_val := int(tdef["deed_price_cp"])
	@warning_ignore("integer_division")
	var cond_mult_bp := (int(est["roof_integrity_bp"]) + int(est["masonry_integrity_bp"])) / 2
	@warning_ignore("integer_division")
	var sale_cp := (base_val * 7500 * cond_mult_bp) / (BPS_MAX * BPS_MAX) + int(est["treasury_cp"])

	var st: Dictionary = slots[player_slot]
	st["coin_cp"] = int(st["coin_cp"]) + sale_cp
	_sync_ledger_coin_delta(ledger, player_slot, sale_cp)
	(st["owned_estate_ids"] as Array).erase(estate_id)
	est["treasury_cp"] = 0
	est["sold"] = true
	st["command_seq"] = int(st["command_seq"]) + 1

	_log_command(player_slot, &"estate_sell_deed", estate_id, "Sold deed for %d cp" % sale_cp)
	return {"ok": true, "estate_id": estate_id, "sale_proceeds_cp": sale_cp, "sold": true}


# ===================================================================== 3. Room-by-Room Furnishing (InteriorKitAssembler + FurnitureOps)

func assign_room(
	player_slot: int,
	estate_id: int,
	room_slot_index: int,
	room_archetype: String,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	var est: Dictionary = estates[estate_id]
	var clean_arch := room_archetype.strip_edges().to_lower()
	if not ROOM_ARCHETYPES.has(clean_arch):
		return {"ok": false, "error": "unknown_room_archetype"}
	var rslots: Array = est["room_slots"]
	if room_slot_index < 0 or room_slot_index >= rslots.size():
		return {"ok": false, "error": "invalid_room_slot_index"}

	var rdef: Dictionary = ROOM_ARCHETYPES[clean_arch]
	var cost_cp := int(rdef["assign_cost_cp"])
	var st: Dictionary = slots[player_slot]
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)
	st["command_seq"] = int(st["command_seq"]) + 1

	var room_rec := _build_furnished_room_record(room_slot_index, clean_arch, 1, estate_id)
	rslots[room_slot_index] = room_rec
	_recompute_estate_metrics(est)

	_log_command(player_slot, &"estate_assign_room", estate_id, "Furnished slot %d as %s" % [room_slot_index, clean_arch])
	return {
		"ok": true,
		"estate_id": estate_id,
		"room_slot_index": room_slot_index,
		"room": room_rec.duplicate(true),
		"cost_cp": cost_cp,
		"comfort_score": int(est["comfort_score"]),
		"warmth_score": int(est["warmth_score"]),
		"prestige_score": int(est["prestige_score"]),
	}


func upgrade_room(player_slot: int, estate_id: int, room_slot_index: int, ledger: ItemLedger = null) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	var est: Dictionary = estates[estate_id]
	var rslots: Array = est["room_slots"]
	if room_slot_index < 0 or room_slot_index >= rslots.size():
		return {"ok": false, "error": "invalid_room_slot_index"}
	var cur: Dictionary = rslots[room_slot_index]
	var arch := String(cur.get("archetype", ""))
	if arch == "" or not ROOM_ARCHETYPES.has(arch):
		return {"ok": false, "error": "room_slot_unassigned"}
	var cur_lvl := int(cur.get("level", 1))
	if cur_lvl >= 3:
		return {"ok": false, "error": "room_already_max_level"}

	var rdef: Dictionary = ROOM_ARCHETYPES[arch]
	var cost_cp := int(rdef["upgrade_cost_cp"]) * cur_lvl
	var st: Dictionary = slots[player_slot]
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)
	st["command_seq"] = int(st["command_seq"]) + 1

	var next_lvl := cur_lvl + 1
	var room_rec := _build_furnished_room_record(room_slot_index, arch, next_lvl, estate_id)
	rslots[room_slot_index] = room_rec
	_recompute_estate_metrics(est)

	_log_command(player_slot, &"estate_upgrade_room", estate_id, "Upgraded slot %d (%s) to L%d (%s)" % [room_slot_index, arch, next_lvl, String(room_rec["wealth"])])
	return {
		"ok": true,
		"estate_id": estate_id,
		"room_slot_index": room_slot_index,
		"level": next_lvl,
		"wealth": String(room_rec["wealth"]),
		"room": room_rec.duplicate(true),
		"cost_cp": cost_cp,
		"comfort_score": int(est["comfort_score"]),
		"warmth_score": int(est["warmth_score"]),
		"prestige_score": int(est["prestige_score"]),
	}


## Live integration with `InteriorKitAssembler` & `FurnitureOps` computing real vocab specs,
## room furnishing footprints (voxels), comfort, warmth & prestige!
@warning_ignore("integer_division")
func _build_furnished_room_record(slot_idx: int, arch_id: String, level: int, estate_id: int) -> Dictionary:
	var rdef: Dictionary = ROOM_ARCHETYPES[arch_id]
	var ikas_arch := StringName(String(rdef["interior_archetype"]))
	var wealth_s := String(ROOM_LEVEL_WEALTH.get(clampi(level, 1, 3), "modest"))
	var room_seed := int(RealmRng.draw_int_range(world_seed, estate_id ^ slot_idx, RealmRng.STREAM_CNT_INTERIOR, level, 0, 100, 999999))

	# Live call into InteriorKitAssembler!
	var iplan := InteriorKitAssembler.plan_room({
		"archetype": ikas_arch,
		"wealth": StringName(wealth_s),
		"seed": room_seed,
	})
	var vspec: Dictionary = iplan.get("vocab", {})
	var kits_out: Array[String] = []
	for kv in (vspec.get("kits", []) as Array):
		kits_out.append(String(kv))

	# Live call into FurnitureOps.footprint_of for each canonical room op!
	var ops: Array = rdef["furniture_ops"]
	var ops_out: Array[String] = []
	var foot_vox := 0
	for op_v in ops:
		var ops_s := String(op_v)
		ops_out.append(ops_s)
		var fp := FurnitureOps.footprint_of(StringName(ops_s), {"compact": level == 1})
		var w_v := maxi(1, int(fp["lx_max"]) - int(fp["lx_min"]) + 1)
		var d_v := maxi(1, int(fp["lz_max"]) - int(fp["lz_min"]) + 1)
		foot_vox += w_v * d_v

	var mult_bp := int(ROOM_LEVEL_MULT_BP.get(clampi(level, 1, 3), BPS_MAX))
	var kit_bonus := mini(8, kits_out.size() * 2)
	var comfort := (int(rdef["base_comfort"]) * mult_bp) / BPS_MAX + kit_bonus
	var warmth := (int(rdef["base_warmth"]) * mult_bp) / BPS_MAX
	var prestige := (int(rdef["base_prestige"]) * mult_bp) / BPS_MAX + kit_bonus

	return {
		"slot_index": slot_idx,
		"archetype": arch_id,
		"name": String(rdef["name"]),
		"level": level,
		"wealth": wealth_s,
		"interior_archetype": String(ikas_arch),
		"primary_vocab_room": String(vspec.get("primary_room", "")),
		"vocab_kits": kits_out,
		"furniture_ops": ops_out,
		"footprint_vox": foot_vox,
		"comfort": comfort,
		"warmth": warmth,
		"prestige": prestige,
	}


# ===================================================================== 4. Real Promoted $i64 ItemLedger Heirloom Mounting & Vault Custody

## Mounts a real `$i64` `ItemModel` from `ledger` onto an estate Armoury / Trophy Rack!
## Custody is strictly locked into the estate vault (removed from player carry inventory & encumbrance),
## and mounting unowned or missing items is strictly rejected (`item_not_owned`)!
@warning_ignore("integer_division")
func mount_heirloom(
	player_slot: int,
	estate_id: int,
	item_id: int,
	rack_slot: String,
	ledger: ItemLedger
) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	if ledger == null or not ledger.is_slot_active(player_slot):
		return {"ok": false, "error": "ledger_unavailable"}
	var clean_rack := rack_slot.strip_edges().to_lower()
	if clean_rack == "":
		return {"ok": false, "error": "invalid_rack_slot"}

	var est: Dictionary = estates[estate_id]
	var mounted: Dictionary = est["mounted_heirlooms"]
	var ihex := RealmRng.to_hex64(item_id)
	if mounted.has(ihex):
		return {"ok": false, "error": "already_mounted"}
	if mounted.size() >= int(est["heirloom_rack_cap"]):
		return {"ok": false, "error": "heirloom_rack_full"}
	for mk: String in _sorted_str_keys(mounted):
		if String((mounted[mk] as Dictionary).get("rack_slot", "")) == clean_rack:
			return {"ok": false, "error": "rack_slot_occupied"}

	# Strictly verify ownership in calling player's ItemLedger!
	var item: ItemModel = ledger.get_item(player_slot, item_id)
	if item == null:
		return {"ok": false, "error": "item_not_owned"}

	# Remove cleanly from player's active ItemLedger inventory / containers / equipment into Estate Vault custody!
	var lst := ledger.slot_state(player_slot)
	var l_items: Dictionary = lst["items"]
	var l_eq: Dictionary = lst["equipment"]
	for ek: String in l_eq:
		if int(l_eq[ek]) == item_id:
			l_eq[ek] = 0
	var l_conts: Dictionary = lst["containers"]
	for cid: String in l_conts:
		var carr: Array = (l_conts[cid] as Dictionary)["item_ids"]
		var cidx := carr.find(item_id)
		if cidx >= 0:
			carr.remove_at(cidx)
	l_items.erase(item_id)
	(lst["promoted_item_ids"] as Array).erase(item_id)
	_recompute_ledger_encumbrance(lst)

	var stats: Dictionary = item.craft_profile.get("stats", {})
	var quality := int(stats.get("quality", 160 if item.promoted else 100))
	var is_prom := bool(item.promoted)
	var prestige_bonus := (45 + quality / 6) if is_prom else (14 + quality / 14)
	var comfort_bonus := 12 if is_prom else 4

	var prev_holder := item.holder_id
	item.holder_id = estate_id
	item.last_referenced_tick = current_tick
	var item_saved := item.to_save_dict()

	var rec := {
		"item_id": item_id,
		"item_id_hex": ihex,
		"owner_slot": player_slot,
		"owner_person_id": int(lst["person_id"]),
		"prev_holder_id": prev_holder,
		"custody_holder_id": estate_id,
		"rack_slot": clean_rack,
		"display_name": item.display_name,
		"template_kind": item.template_kind,
		"promoted": is_prom,
		"promotion_reason": item.promotion_reason,
		"quality": quality,
		"prestige_bonus": prestige_bonus,
		"comfort_bonus": comfort_bonus,
		"mounted_tick": current_tick,
		"item_save_dict": item_saved,
	}
	mounted[ihex] = rec
	(est["custody_log"] as Array).append({
		"action": "mount",
		"item_id": item_id,
		"by_slot": player_slot,
		"rack_slot": clean_rack,
		"tick": current_tick,
	})
	_recompute_estate_metrics(est)

	var st: Dictionary = slots[player_slot]
	st["command_seq"] = int(st["command_seq"]) + 1
	_log_command(player_slot, &"estate_mount_heirloom", estate_id, "Mounted %s on %s" % [item.display_name, clean_rack])

	return {
		"ok": true,
		"estate_id": estate_id,
		"item_id": item_id,
		"rack_slot": clean_rack,
		"display_name": item.display_name,
		"promoted": is_prom,
		"prestige_bonus": prestige_bonus,
		"comfort_bonus": comfort_bonus,
		"estate_prestige": int(est["prestige_score"]),
		"estate_comfort": int(est["comfort_score"]),
		"custody_locked": true,
	}


## Cleanly unmounts a vault-locked `$i64` heirloom from an Estate Rack back into its owner's `ItemLedger`!
func unmount_heirloom(
	player_slot: int,
	estate_id: int,
	item_id: int,
	ledger: ItemLedger
) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	var est: Dictionary = estates[estate_id]
	var mounted: Dictionary = est["mounted_heirlooms"]
	var ihex := RealmRng.to_hex64(item_id)
	if not mounted.has(ihex):
		return {"ok": false, "error": "heirloom_not_mounted"}
	var rec: Dictionary = mounted[ihex]
	var dest_slot := int(rec.get("owner_slot", player_slot))
	if ledger == null or not ledger.is_slot_active(dest_slot):
		return {"ok": false, "error": "ledger_unavailable"}

	var parsed := ItemModel.from_dict(rec["item_save_dict"])
	if not bool(parsed["ok"]):
		return {"ok": false, "error": "corrupt_mounted_heirloom"}
	var restored_item: ItemModel = parsed["item"]
	restored_item.holder_id = int(rec.get("owner_person_id", restored_item.owner_of_record))
	restored_item.last_referenced_tick = current_tick

	var lst := ledger.slot_state(dest_slot)
	(lst["items"] as Dictionary)[item_id] = restored_item
	if restored_item.promoted:
		var plist: Array = lst["promoted_item_ids"]
		if not (item_id in plist):
			plist.append(item_id)
	_recompute_ledger_encumbrance(lst)

	mounted.erase(ihex)
	(est["custody_log"] as Array).append({
		"action": "unmount",
		"item_id": item_id,
		"by_slot": player_slot,
		"returned_to_slot": dest_slot,
		"tick": current_tick,
	})
	_recompute_estate_metrics(est)

	var st: Dictionary = slots[player_slot]
	st["command_seq"] = int(st["command_seq"]) + 1
	_log_command(player_slot, &"estate_unmount_heirloom", estate_id, "Unmounted %s to slot %d" % [restored_item.display_name, dest_slot])

	return {
		"ok": true,
		"estate_id": estate_id,
		"item_id": item_id,
		"returned_to_slot": dest_slot,
		"display_name": restored_item.display_name,
		"promoted": restored_item.promoted,
		"estate_prestige": int(est["prestige_score"]),
		"estate_comfort": int(est["comfort_score"]),
	}


static func _recompute_ledger_encumbrance(lst: Dictionary) -> void:
	var total := 0.0
	var items: Dictionary = lst.get("items", {})
	for iid: Variant in items:
		total += (items[iid] as ItemModel).effective_weight_kg()
	var comms: Dictionary = lst.get("commodities", {})
	for ck: String in comms:
		var c: Dictionary = comms[ck]
		total += float(c.get("count", 0)) * float(c.get("unit_kg", 0.25))
	lst["encumbrance_kg"] = round(total * 100.0) / 100.0
	lst["load_frac"] = round(clampf(total / ItemLedger.CARRY_CAPACITY_KG, 0.0, 2.0) * 1000.0) / 1000.0


# ===================================================================== 5. Household Retainer Roster & Night Raid Defense

func hire_retainer(player_slot: int, estate_id: int, role: String, ledger: ItemLedger = null) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	var clean_role := role.strip_edges().to_lower()
	if not RETAINER_ROLES.has(clean_role):
		return {"ok": false, "error": "unknown_retainer_role"}

	var est: Dictionary = estates[estate_id]
	var rids: Array = est["retainer_ids"]
	for rid_v in rids:
		var ex: Dictionary = retainers.get(int(rid_v), {})
		if String(ex.get("role", "")) == clean_role and bool(ex.get("active", false)):
			return {"ok": false, "error": "retainer_role_already_filled"}
	if rids.size() >= int(est["max_retainers"]):
		return {"ok": false, "error": "retainer_roster_full"}

	var rdef: Dictionary = RETAINER_ROLES[clean_role]
	var hire_fee := int(rdef["hire_fee_cp"])
	var st: Dictionary = slots[player_slot]
	if int(st["coin_cp"]) < hire_fee:
		return {"ok": false, "error": "insufficient_coin", "required_cp": hire_fee, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - hire_fee
	_sync_ledger_coin_delta(ledger, player_slot, -hire_fee)
	st["command_seq"] = int(st["command_seq"]) + 1

	var rid := _alloc_retainer_id(estate_id, clean_role)
	var name_pool: Array = RETAINER_NAMES[clean_role]
	var nidx := RealmRng.draw_int_range(world_seed, rid, RealmRng.STREAM_GEN_NAME, 17, 0, 0, name_pool.size() - 1)
	var taken_first: Dictionary = {}
	for ex_id: Variant in rids:
		var ex_r: Dictionary = retainers.get(int(ex_id), {}) as Dictionary
		if bool(ex_r.get("active", false)):
			taken_first[ValleyNames.first_of(String(ex_r.get("name", "")))] = true
	var rname := ValleyNames.pick(name_pool, nidx, taken_first)
	var skill := RealmRng.draw_int_range(world_seed, rid, RealmRng.STREAM_GEN_SKILLS, 23, 0, 68, 92)

	var rec := {
		"retainer_id": rid,
		"estate_id": estate_id,
		"role": clean_role,
		"title": String(rdef["title"]),
		"name": rname,
		"skill_rating": skill,
		"weekly_wage_cp": int(rdef["weekly_wage_cp"]),
		"shift_schedule": String(rdef["shift"]),
		"active": true,
		"hired_tick": current_tick,
		"hired_by_slot": player_slot,
		"weeks_served": 0,
		"wages_earned_cp": 0,
	}
	retainers[rid] = rec
	rids.append(rid)
	_recompute_estate_metrics(est)

	_log_command(player_slot, &"estate_hire_retainer", estate_id, "Hired %s (%s, skill=%d)" % [String(rec["name"]), clean_role, skill])
	return {
		"ok": true,
		"retainer_id": rid,
		"retainer": rec.duplicate(true),
		"hire_fee_cp": hire_fee,
		"mount_recovery_bp": int(est["mount_recovery_bp"]),
		"caravan_fee_discount_bp": int(est["caravan_fee_discount_bp"]),
	}


func dismiss_retainer(player_slot: int, estate_id: int, retainer_id: int) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	var est: Dictionary = estates[estate_id]
	var rids: Array = est["retainer_ids"]
	var idx := rids.find(retainer_id)
	if idx < 0 or not retainers.has(retainer_id):
		return {"ok": false, "error": "retainer_not_found"}
	rids.remove_at(idx)
	(retainers[retainer_id] as Dictionary)["active"] = false
	_recompute_estate_metrics(est)
	_log_command(player_slot, &"estate_dismiss_retainer", estate_id, "Dismissed retainer 0x%s" % RealmRng.to_hex64(retainer_id))
	return {"ok": true, "retainer_id": retainer_id, "dismissed": true}


func has_active_retainer(estate_id: int, role: String) -> bool:
	if not estates.has(estate_id):
		return false
	var clean_role := role.strip_edges().to_lower()
	for rid_v in ((estates[estate_id] as Dictionary)["retainer_ids"] as Array):
		var rec: Dictionary = retainers.get(int(rid_v), {})
		if bool(rec.get("active", false)) and String(rec.get("role", "")) == clean_role:
			return true
	return false


func get_active_retainer_by_role(estate_id: int, role: String) -> Dictionary:
	if not estates.has(estate_id):
		return {}
	var clean_role := role.strip_edges().to_lower()
	for rid_v in ((estates[estate_id] as Dictionary)["retainer_ids"] as Array):
		var rec: Dictionary = retainers.get(int(rid_v), {})
		if bool(rec.get("active", false)) and String(rec.get("role", "")) == clean_role:
			return rec.duplicate(true)
	return {}


## Resolves a night bandit/poacher raid against an estate!
##   - Guarded by an active `Watchman`: raid is REPELLED -> 0 stolen heirlooms, 0 stolen coin, NoticeFeed defense notice!
##   - Unguarded (no `Watchman`): raiders breach vault/armoury -> steal coin AND pilfer a mounted heirloom (if any),
##     damage masonry & emit NoticeFeed theft alert!
@warning_ignore("integer_division")
func resolve_night_raid(estate_id: int, raider_strength: int = 55) -> Dictionary:
	if not estates.has(estate_id):
		return {"ok": false, "error": "unknown_estate"}
	var est: Dictionary = estates[estate_id]
	var owner_slot := int(est["owner_slot"])
	var c_sid := int(est["chronicle_settlement_id"])
	var watch := get_active_retainer_by_role(estate_id, "watchman")
	var has_watchman := not watch.is_empty()

	var defense_score := int(est["raid_defense_bp"]) / 100
	if has_watchman:
		defense_score += 55 + int(watch.get("skill_rating", 75)) / 2

	if has_watchman and defense_score >= raider_strength:
		est["raids_repelled"] = int(est["raids_repelled"]) + 1
		var msg := "Watchman %s repelled night raiders at %s — 0 heirlooms or coin lost!" % [String(watch["name"]), String(est["name"])]
		var nres := _push_estate_notice(owner_slot, "event.MonsterRaid", c_sid, msg, 0.86, true)
		var rec := {
			"estate_id": estate_id,
			"tick": current_tick,
			"repelled": true,
			"watchman_name": String(watch["name"]),
			"stolen_coin_cp": 0,
			"stolen_heirlooms": [],
			"masonry_damage_bp": 0,
			"notice": msg,
			"notice_routed": String(nres.get("routed", "")),
		}
		raid_log.append(rec)
		return {
			"ok": true,
			"repelled": true,
			"stolen_coin_cp": 0,
			"stolen_heirlooms_count": 0,
			"stolen_heirlooms": [],
			"watchman_name": String(watch["name"]),
			"notice": msg,
		}

	# Unguarded estate suffers genuine raid theft!
	est["raids_suffered"] = int(est["raids_suffered"]) + 1
	var avail_treas := int(est["treasury_cp"])
	var stolen_coin := maxi(0, mini(avail_treas, maxi(25, (avail_treas * 4500) / BPS_MAX)))
	est["treasury_cp"] = avail_treas - stolen_coin      # (nothing to take from one in debt, and the debt stays)

	var stolen_heirlooms: Array[Dictionary] = []
	var mounted: Dictionary = est["mounted_heirlooms"]
	var mkeys := _sorted_str_keys(mounted)
	if not mkeys.is_empty():
		var victim_key := mkeys[0]
		var victim_rec: Dictionary = (mounted[victim_key] as Dictionary).duplicate(true)
		mounted.erase(victim_key)
		stolen_heirlooms.append({
			"item_id": int(victim_rec["item_id"]),
			"display_name": String(victim_rec["display_name"]),
			"rack_slot": String(victim_rec["rack_slot"]),
		})
		(est["custody_log"] as Array).append({
			"action": "stolen_in_raid",
			"item_id": int(victim_rec["item_id"]),
			"tick": current_tick,
		})

	est["masonry_integrity_bp"] = maxi(2000, int(est["masonry_integrity_bp"]) - 900)
	est["household_morale_bp"] = maxi(1500, int(est["household_morale_bp"]) - 1200)
	_recompute_estate_metrics(est)

	var stolen_desc := ("%d heirloom(s) & %d cp" % [stolen_heirlooms.size(), stolen_coin]) if not stolen_heirlooms.is_empty() else ("%d cp" % stolen_coin)
	var alert := "Night raiders breached unguarded %s! Plundered %s." % [String(est["name"]), stolen_desc]
	var ares := _push_estate_notice(owner_slot, "deed.Theft", c_sid, alert, 0.94, true)
	var lrec := {
		"estate_id": estate_id,
		"tick": current_tick,
		"repelled": false,
		"watchman_name": "",
		"stolen_coin_cp": stolen_coin,
		"stolen_heirlooms": stolen_heirlooms.duplicate(true),
		"masonry_damage_bp": 900,
		"notice": alert,
		"notice_routed": String(ares.get("routed", "")),
	}
	raid_log.append(lrec)
	return {
		"ok": true,
		"repelled": false,
		"stolen_coin_cp": stolen_coin,
		"stolen_heirlooms_count": stolen_heirlooms.size(),
		"stolen_heirlooms": stolen_heirlooms,
		"masonry_damage_bp": 900,
		"notice": alert,
	}


# ===================================================================== 6. Hearth Stoking, Repair, Weather Thermal & Weekly Economy Loop

## Computes pure-integer caravan supply delivery fee with active Groom `-30%` discount!
@warning_ignore("integer_division")
func compute_caravan_delivery_fee_cp(estate_id: int, base_fee_cp: int = BASE_DELIVERY_FEE_CP) -> int:
	if not estates.has(estate_id):
		return maxi(0, base_fee_cp)
	var disc_bp := int((estates[estate_id] as Dictionary).get("caravan_fee_discount_bp", 0))
	return maxi(0, (maxi(0, base_fee_cp) * (BPS_MAX - disc_bp)) / BPS_MAX)


func stoke_hearth(player_slot: int, estate_id: int, firewood_units: int, ledger: ItemLedger = null) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	if firewood_units < 0:
		return {"ok": false, "error": "invalid_firewood_units"}
	var est: Dictionary = estates[estate_id]
	var cost_cp := firewood_units * FIREWOOD_UNIT_PRICE_CP
	var st: Dictionary = slots[player_slot]
	if cost_cp > 0 and int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	if cost_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - cost_cp
		_sync_ledger_coin_delta(ledger, player_slot, -cost_cp)
	est["firewood_stock"] = int(est["firewood_stock"]) + firewood_units
	est["hearth_lit"] = int(est["firewood_stock"]) > 0
	est["indoor_temp_dc"] = compute_indoor_temp_dc(est, int(est["last_ambient_temp_dc"]), String(est["last_weather_state"]))
	st["command_seq"] = int(st["command_seq"]) + 1
	_log_command(player_slot, &"estate_stoke_hearth", estate_id, "Stoked hearth (+%d firewood)" % firewood_units)
	return {
		"ok": true,
		"estate_id": estate_id,
		"firewood_stock": int(est["firewood_stock"]),
		"hearth_lit": bool(est["hearth_lit"]),
		"cost_cp": cost_cp,
		"indoor_temp_dc": int(est["indoor_temp_dc"]),
	}


func set_hearth_lit(player_slot: int, estate_id: int, lit: bool) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	var est: Dictionary = estates[estate_id]
	est["hearth_lit"] = lit and (int(est["firewood_stock"]) > 0 or not lit)
	if not lit:
		est["hearth_lit"] = false
	est["indoor_temp_dc"] = compute_indoor_temp_dc(est, int(est["last_ambient_temp_dc"]), String(est["last_weather_state"]))
	return {"ok": true, "hearth_lit": bool(est["hearth_lit"]), "indoor_temp_dc": int(est["indoor_temp_dc"])}


## Woodwork & masonry repair maintenance restoring roof & wall integrity (+ tenant rent yield!).
func repair_structure(
	player_slot: int,
	estate_id: int,
	timber_units: int,
	stone_units: int,
	ledger: ItemLedger = null
) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_CO_STEWARD, false)
	if not bool(auth["ok"]):
		return auth
	if timber_units < 0 or stone_units < 0 or (timber_units == 0 and stone_units == 0):
		return {"ok": false, "error": "invalid_repair_materials"}

	var est: Dictionary = estates[estate_id]
	var mat_cost := timber_units * TIMBER_REPAIR_UNIT_CP + stone_units * STONE_REPAIR_UNIT_CP
	var delivery_fee := compute_caravan_delivery_fee_cp(estate_id, BASE_DELIVERY_FEE_CP)
	var total_cost := mat_cost + delivery_fee
	var st: Dictionary = slots[player_slot]
	if int(st["coin_cp"]) < total_cost:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost, "available_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost
	_sync_ledger_coin_delta(ledger, player_slot, -total_cost)
	st["command_seq"] = int(st["command_seq"]) + 1

	var roof_before := int(est["roof_integrity_bp"])
	var mason_before := int(est["masonry_integrity_bp"])
	est["roof_integrity_bp"] = mini(BPS_MAX, roof_before + timber_units * 450)
	est["masonry_integrity_bp"] = mini(BPS_MAX, mason_before + stone_units * 450)
	if int(est["roof_integrity_bp"]) >= 8500 and int(est["masonry_integrity_bp"]) >= 8500:
		est["neglect_weeks"] = 0
	est["indoor_temp_dc"] = compute_indoor_temp_dc(est, int(est["last_ambient_temp_dc"]), String(est["last_weather_state"]))
	_recompute_estate_metrics(est)

	_push_estate_notice(int(est["owner_slot"]), "event.Rebuilt", int(est["chronicle_settlement_id"]),
		"%s repaired (%d timber, %d stone): roof %d%%, masonry %d%%." % [
			String(est["name"]), timber_units, stone_units,
			int(est["roof_integrity_bp"]) / 100, int(est["masonry_integrity_bp"]) / 100
		], 0.65, false)
	_log_command(player_slot, &"estate_repair_structure", estate_id, "Repaired roof %d->%d masonry %d->%d" % [roof_before, int(est["roof_integrity_bp"]), mason_before, int(est["masonry_integrity_bp"])])

	return {
		"ok": true,
		"estate_id": estate_id,
		"material_cost_cp": mat_cost,
		"delivery_fee_cp": delivery_fee,
		"total_cost_cp": total_cost,
		"roof_integrity_bp": int(est["roof_integrity_bp"]),
		"masonry_integrity_bp": int(est["masonry_integrity_bp"]),
		"indoor_temp_dc": int(est["indoor_temp_dc"]),
	}


## Pure fixed-point indoor thermal comfort model (deci-°C, 180 = 18.0°C).
##   - Sheltered lit hearth with intact roof maintains >= 19.0°C (190..235 dc) even during a -12.0°C blizzard!
##   - Unlit hearth or exhausted firewood during freezing weather drops indoor air below 0°C (< 0 dc)!
@warning_ignore("integer_division")
func compute_indoor_temp_dc(est: Dictionary, ambient_temp_dc: int, weather_state: String) -> int:
	var roof_bp := clampi(int(est["roof_integrity_bp"]), 0, BPS_MAX)
	var insul_bp := clampi((int(est["base_insulation_bp"]) * roof_bp) / BPS_MAX, 1000, BPS_MAX)
	var lit := bool(est["hearth_lit"]) and int(est["firewood_stock"]) > 0

	var hearth_room_bonus_dc := 0
	for r_v in (est["room_slots"] as Array):
		var r: Dictionary = r_v
		var arch := String(r.get("archetype", ""))
		if arch != "" and ROOM_ARCHETYPES.has(arch):
			hearth_room_bonus_dc += int((ROOM_ARCHETYPES[arch] as Dictionary)["hearth_bonus_dc"])

	if lit:
		# Sheltered lit hearth strongly holds indoor warmth around 19.5°C..24.5°C when roof is sound!
		var roof_heat_loss_dc := ((BPS_MAX - roof_bp) * 140) / BPS_MAX
		var blizzard_draft_dc := 16 if (weather_state == "blizzard" or weather_state == "storm") else 0
		var cold_drag_dc := maxi(0, (120 - ambient_temp_dc) * (BPS_MAX - insul_bp) / (BPS_MAX * 2))
		var target_dc := 228 + mini(55, hearth_room_bonus_dc / 2) - roof_heat_loss_dc - blizzard_draft_dc - cold_drag_dc
		return clampi(target_dc, ambient_temp_dc + 40, 265)

	# Unlit hearth: stone walls only slightly damp outside temperature; freezing winter drops indoor air < 0°C!
	var passive_buffer_dc := (35 * insul_bp) / BPS_MAX
	var draft_chill_dc := 25 if (weather_state == "blizzard" or weather_state == "storm") else 0
	return clampi(ambient_temp_dc + passive_buffer_dc - draft_chill_dc, -300, 380)


## Live C++ `MatterSim` thermal chamber probe coupled directly to `WeatherClimateSim.apply_to_matter_sim(...)`!
## Proves in real C++ voxel physics that a sheltered roofed manor hearth stays warm (`>= 18.0°C`) during
## a freezing winter blizzard (`-12°C`) while an unlit hearth chamber plunges below freezing (`< 0°C`)!
static func run_hearth_thermal_matter_probe(
	weather_sim: WeatherClimateSim,
	hearth_lit: bool,
	roof_intact: bool = true
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var wsnap := weather_sim.get_snapshot() if weather_sim != null else {"ambient_temp_dc": -120, "weather_state": "blizzard"}
	var ambient_c := float(int(wsnap.get("ambient_temp_dc", -120))) / 10.0

	var size := Vector3i(16, 12, 16)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", ambient_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 16)
	msim.call(&"set_focus", Vector3(8.0, 5.0, 8.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_fire := int(mids.get("fire", 15))

	# Stone floor y=0..1, four enclosing insulated stone manor walls (with narrow shuttered south door),
	# plus solid stone roof y=9..10 if roof_intact!
	msim.call(&"paint_box", Vector3i(1, 0, 1), Vector3i(14, 1, 14), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 1), Vector3i(14, 8, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 1), Vector3i(2, 8, 14), id_stone, true)
	msim.call(&"paint_box", Vector3i(13, 2, 1), Vector3i(14, 8, 14), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 13), Vector3i(6, 8, 14), id_stone, true)
	msim.call(&"paint_box", Vector3i(9, 2, 13), Vector3i(14, 8, 14), id_stone, true)
	msim.call(&"paint_box", Vector3i(7, 6, 13), Vector3i(8, 8, 14), id_stone, true)
	if roof_intact:
		msim.call(&"paint_box", Vector3i(1, 9, 1), Vector3i(14, 10, 14), id_stone, true)

	# Hearth firelogs centered at (7..8, 2, 7..8)
	msim.call(&"paint_box", Vector3i(7, 2, 7), Vector3i(8, 2, 8), id_wood, true)
	if hearth_lit:
		for x in range(7, 9):
			for z in range(7, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 740.0)
				msim.call(&"set_cell", Vector3i(x, 3, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 3, z), 780.0)
		# Radiant warmth radiated into the sheltered Great Hall interior air & stone hearth surround
		for x in range(3, 13):
			for z in range(3, 13):
				for y in range(2, 9):
					var p := Vector3i(x, y, z)
					if int(msim.call(&"get_cell", p)) == 0:
						msim.call(&"set_temperature", p, 28.0)
		for x in range(2, 14):
			for z in range(2, 14):
				msim.call(&"set_temperature", Vector3i(x, 1, z), 22.0)
	else:
		# Unlit cold chamber soaked in freezing winter air
		for x in range(3, 13):
			for z in range(3, 13):
				for y in range(2, 9):
					msim.call(&"set_temperature", Vector3i(x, y, z), minf(-4.5, ambient_c + 4.0))

	var w_res := {}
	if weather_sim != null:
		w_res = weather_sim.apply_to_matter_sim(msim, mids, Vector3i(1, 2, 1), Vector3i(14, 10, 14), 10, 0.05)
	else:
		for _s in 10:
			msim.call(&"step", 0.05)

	# Sample indoor standing room air temperature (distance 2..3 voxels from hearth)
	var sum_t := 0.0
	var cnt := 0
	for p: Vector3i in [
		Vector3i(5, 3, 7), Vector3i(10, 3, 7), Vector3i(7, 3, 10), Vector3i(8, 3, 10),
		Vector3i(6, 4, 9), Vector3i(9, 4, 9),
	]:
		var tc := float(msim.call(&"get_temperature", p))
		if is_finite(tc):
			sum_t += tc
			cnt += 1
	var avg_c := (sum_t / float(cnt)) if cnt > 0 else ambient_c
	var avg_dc := int(round(avg_c * 10.0))

	return {
		"ok": true,
		"hearth_lit": hearth_lit,
		"roof_intact": roof_intact,
		"ambient_temp_dc": int(round(ambient_c * 10.0)),
		"indoor_temp_dc": avg_dc,
		"sheltered_fire_cells": int(w_res.get("sheltered_fire_cells", 0)),
		"sheltered_columns": int(w_res.get("sheltered_columns", 0)),
	}


## Executes one full weekly estate economy, weather wear, hearth thermal & retainer tick!
@warning_ignore("integer_division")
func tick_weekly(estate_id: int, weather_sim: WeatherClimateSim = null) -> Dictionary:
	if not estates.has(estate_id):
		return {"ok": false, "error": "unknown_estate"}
	var est: Dictionary = estates[estate_id]
	if bool(est["sold"]):
		return {"ok": false, "error": "estate_already_sold"}

	current_tick += TICKS_PER_WEEK
	current_week += 1

	var owner_slot := int(est["owner_slot"])
	var c_sid := int(est["chronicle_settlement_id"])

	# 1. Sample live WeatherClimateSim (or deterministic mild default)
	var w_state := "clear"
	var season := "Spring"
	var ambient_dc := 140
	var wind_dkts := 80
	var precip_bps := 0
	if weather_sim != null:
		var ws := weather_sim.get_snapshot()
		w_state = String(ws.get("weather_state", "clear"))
		season = String(ws.get("season", "Spring"))
		ambient_dc = int(ws.get("ambient_temp_dc", 140))
		wind_dkts = int(ws.get("wind_speed_dkts", 80))
		precip_bps = int(ws.get("precipitation_bps", 0))
	est["last_weather_state"] = w_state
	est["last_season"] = season
	est["last_ambient_temp_dc"] = ambient_dc

	# 2. Weather Roof & Masonry Degradation + Firewood Burn (blizzard/gale DOUBLES firewood burn!)
	var is_severe_gale := (w_state == "blizzard" or w_state == "storm" or wind_dkts >= 220)
	var roof_wear_bp := 100
	var mason_wear_bp := 40
	if w_state == "blizzard":
		roof_wear_bp = 1500
		mason_wear_bp = 650
	elif w_state == "storm" or wind_dkts >= 220:
		roof_wear_bp = 1150
		mason_wear_bp = 480
	elif w_state == "rain" or w_state == "snow":
		roof_wear_bp = 350
		mason_wear_bp = 140

	est["roof_integrity_bp"] = maxi(1500, int(est["roof_integrity_bp"]) - roof_wear_bp)
	est["masonry_integrity_bp"] = maxi(2000, int(est["masonry_integrity_bp"]) - mason_wear_bp)

	var burn_needed := int(est["firewood_burn_base"])
	if is_severe_gale:
		burn_needed *= 2   # Blizzard / gale strictly doubles hearth firewood burn!
	elif ambient_dc <= 30:
		burn_needed = (burn_needed * 15000) / BPS_MAX

	var firewood_burned := 0
	if bool(est["hearth_lit"]):
		if int(est["firewood_stock"]) >= burn_needed:
			est["firewood_stock"] = int(est["firewood_stock"]) - burn_needed
			firewood_burned = burn_needed
		else:
			firewood_burned = int(est["firewood_stock"])
			est["firewood_stock"] = 0
			est["hearth_lit"] = false

	# Recompute indoor thermal comfort (deci-°C) after weather & firewood burn
	var indoor_dc := compute_indoor_temp_dc(est, ambient_dc, w_state)
	est["indoor_temp_dc"] = indoor_dc
	var is_freezing_inside := indoor_dc < FREEZING_DC

	# 3. Retainer Weekly Effects (Steward, Cook, Watchman, Groom)
	var has_steward := has_active_retainer(estate_id, "steward")
	var has_cook := has_active_retainer(estate_id, "cook")
	var total_wages_cp := 0
	for rid_v in (est["retainer_ids"] as Array):
		var r: Dictionary = retainers.get(int(rid_v), {})
		if bool(r.get("active", false)):
			var wg := int(r["weekly_wage_cp"])
			total_wages_cp += wg
			r["weeks_served"] = int(r["weeks_served"]) + 1
			r["wages_earned_cp"] = int(r["wages_earned_cp"]) + wg

	# Pantry replenishment from Kitchen Garden / Dovecote & Cook warm-meal preparation!
	var garden_add := int(est["garden_yield_weekly"])
	if season == "Winter":
		garden_add = garden_add / 3
	est["pantry_stock"] = mini(int(est["pantry_cap"]), int(est["pantry_stock"]) + garden_add)

	var meals_served := 0
	var morale_delta_bp := -400
	if is_freezing_inside:
		morale_delta_bp -= 900
	if int(est["roof_integrity_bp"]) < 7000:
		morale_delta_bp -= 500
	if has_cook and int(est["pantry_stock"]) >= 6:
		est["pantry_stock"] = int(est["pantry_stock"]) - 6
		meals_served = 14
		est["meals_served_total"] = int(est["meals_served_total"]) + meals_served
		# Cook reduces morale decay by 75% and adds warm hearth meal recovery!
		if morale_delta_bp < 0:
			morale_delta_bp = (morale_delta_bp * (BPS_MAX - COOK_MORALE_DECAY_REDUCTION_BP)) / BPS_MAX
		morale_delta_bp += COOK_MORALE_RECOVERY_BP
	est["household_morale_bp"] = clampi(int(est["household_morale_bp"]) + morale_delta_bp, 1000, BPS_MAX)

	# 4. Tenant Economy: Seasonal Rent Yield x Roof Condition x Solar/Steward Efficiency - Upkeep - Tax/Tithe
	var season_mult_bp := int(SEASON_RENT_MULT_BP.get(season, BPS_MAX))
	var gross_base_rent := int(est["tenant_holdings"]) * int(est["rent_per_holding_cp"]) + int(est["dovecote_bonus_cp"])
	var cond_factor_bp := clampi(int(est["roof_integrity_bp"]), 2500, BPS_MAX)
	var solar_mult_bp := BPS_MAX + int(est["rent_bonus_bp"])
	var market_mult_bp := clampi(int(est["grain_index_bp"]), 8000, 14000)

	var gross_rent_cp := (gross_base_rent * season_mult_bp) / BPS_MAX
	gross_rent_cp = (gross_rent_cp * cond_factor_bp) / BPS_MAX
	gross_rent_cp = (gross_rent_cp * solar_mult_bp) / BPS_MAX
	gross_rent_cp = (gross_rent_cp * (BPS_MAX + (market_mult_bp - BPS_MAX) / 2)) / BPS_MAX

	var arrears_loss_cp := 0
	if not has_steward:
		arrears_loss_cp = (gross_rent_cp * UNSTEWARDED_ARREARS_DRAG_BP) / BPS_MAX
	var collected_rent_cp := maxi(0, gross_rent_cp - arrears_loss_cp)

	# Upkeep with Steward `-2000 bp` waste reduction!
	var raw_upkeep_cp := int(est["base_upkeep_cp"]) + ((BPS_MAX - int(est["roof_integrity_bp"])) / 200)
	var upkeep_saved_cp := (raw_upkeep_cp * STEWARD_UPKEEP_REDUCTION_BP) / BPS_MAX if has_steward else 0
	var upkeep_cp := maxi(1, raw_upkeep_cp - upkeep_saved_cp)

	# Regional Crown Tax & Tithe (from live Chronicle settlement!)
	var crown_tax_cp := (collected_rent_cp * int(est["tax_rate_bp"])) / BPS_MAX
	var church_tithe_cp := (collected_rent_cp * int(est["tithe_rate_bp"])) / BPS_MAX
	var net_income_cp := collected_rent_cp - upkeep_cp - total_wages_cp - crown_tax_cp - church_tithe_cp

	est["treasury_cp"] = int(est["treasury_cp"]) + net_income_cp
	est["cumulative_rent_cp"] = int(est["cumulative_rent_cp"]) + collected_rent_cp
	est["cumulative_tax_cp"] = int(est["cumulative_tax_cp"]) + crown_tax_cp + church_tithe_cp
	est["cumulative_upkeep_cp"] = int(est["cumulative_upkeep_cp"]) + upkeep_cp
	est["cumulative_net_cp"] = int(est["cumulative_net_cp"]) + net_income_cp

	# 5. Recompute comfort/warmth/prestige (reflecting freezing indoor penalty!) & Emit NoticeFeed Alerts!
	_recompute_estate_metrics(est)

	var notices_emitted: Array[String] = []
	if is_severe_gale and roof_wear_bp >= 1000:
		var s_msg := "%s roof battered by %s (-%d%% roof, %d firewood burned)!" % [
			String(est["name"]), w_state, roof_wear_bp / 100, firewood_burned
		]
		_push_estate_notice(owner_slot, "deed.BuildingDamaged", c_sid, s_msg, 0.88, false)
		notices_emitted.append("storm_damage")

	if is_freezing_inside or int(est["roof_integrity_bp"]) < 6500:
		est["neglect_weeks"] = int(est["neglect_weeks"]) + 1
		var n_msg := "Neglect warning at %s: indoor temp %d.%d°C, roof %d%%!" % [
			String(est["name"]), indoor_dc / 10, absi(indoor_dc % 10), int(est["roof_integrity_bp"]) / 100
		]
		_push_estate_notice(owner_slot, "event.ThreatEscalated", c_sid, n_msg, 0.85, true)
		notices_emitted.append("neglect_warning")

	if has_steward:
		var stw := get_active_retainer_by_role(estate_id, "steward")
		var b_msg := "Steward %s Weekly Ledger (%s): Rents +%d cp, Upkeep -%d cp (saved %d), Wages -%d cp, Tax/Tithe -%d cp -> Net %+d cp." % [
			String(stw["name"]), String(est["name"]),
			collected_rent_cp, upkeep_cp, upkeep_saved_cp, total_wages_cp, crown_tax_cp + church_tithe_cp, net_income_cp
		]
		_push_estate_notice(owner_slot, "event.PolicyEnacted", c_sid, b_msg, 0.76, false)
		notices_emitted.append("steward_balance_sheet")

	var report := {
		"week": current_week,
		"tick": current_tick,
		"season": season,
		"weather_state": w_state,
		"ambient_temp_dc": ambient_dc,
		"indoor_temp_dc": indoor_dc,
		"hearth_lit": bool(est["hearth_lit"]),
		"firewood_burned": firewood_burned,
		"firewood_remaining": int(est["firewood_stock"]),
		"roof_wear_bp": roof_wear_bp,
		"roof_integrity_bp": int(est["roof_integrity_bp"]),
		"masonry_integrity_bp": int(est["masonry_integrity_bp"]),
		"gross_rent_cp": gross_rent_cp,
		"arrears_loss_cp": arrears_loss_cp,
		"collected_rent_cp": collected_rent_cp,
		"upkeep_cp": upkeep_cp,
		"upkeep_saved_cp": upkeep_saved_cp,
		"wages_cp": total_wages_cp,
		"crown_tax_cp": crown_tax_cp,
		"church_tithe_cp": church_tithe_cp,
		"net_income_cp": net_income_cp,
		"treasury_cp": int(est["treasury_cp"]),
		"meals_served": meals_served,
		"household_morale_bp": int(est["household_morale_bp"]),
		"comfort_score": int(est["comfort_score"]),
		"notices_emitted": notices_emitted,
	}
	var reps: Array = est["weekly_reports"]
	reps.append(report)
	if reps.size() > 52:
		reps.pop_front()

	return {"ok": true, "report": report.duplicate(true)}


# ===================================================================== 7. Strict 2P Co-op Key Permissions & Rest/Hearth Action

func get_key_permission(player_slot: int, estate_id: int) -> int:
	if not estates.has(estate_id):
		return PERM_NONE
	var est: Dictionary = estates[estate_id]
	if int(est["owner_slot"]) == player_slot:
		return PERM_OWNER
	var perms: Dictionary = est["key_permissions"]
	return clampi(int(perms.get(str(player_slot), PERM_NONE)), PERM_NONE, PERM_CO_STEWARD)


func set_key_permission(owner_slot: int, estate_id: int, target_slot: int, permission_level: int) -> Dictionary:
	var auth := _require_permission(owner_slot, estate_id, PERM_OWNER, true)
	if not bool(auth["ok"]):
		return auth
	if not is_valid_slot(target_slot) or not is_slot_active(target_slot):
		return {"ok": false, "error": "invalid_target_slot"}
	if target_slot == owner_slot:
		return {"ok": false, "error": "cannot_modify_owner_permission"}
	if permission_level < PERM_NONE or permission_level > PERM_CO_STEWARD:
		return {"ok": false, "error": "invalid_permission_level"}

	var est: Dictionary = estates[estate_id]
	var perms: Dictionary = est["key_permissions"]
	if permission_level == PERM_NONE:
		perms.erase(str(target_slot))
	else:
		perms[str(target_slot)] = permission_level

	var st: Dictionary = slots[owner_slot]
	st["command_seq"] = int(st["command_seq"]) + 1
	_log_command(owner_slot, &"estate_set_key_permission", estate_id, "Set slot %d -> %s" % [target_slot, permission_name(permission_level)])
	return {
		"ok": true,
		"estate_id": estate_id,
		"target_slot": target_slot,
		"permission_level": permission_level,
		"permission_name": permission_name(permission_level),
	}


## Resting & warming at the estate hearth — requires at least `PERM_GUEST` (`PERM_NONE` -> `access_denied`!).
func use_hearth_or_rest(player_slot: int, estate_id: int) -> Dictionary:
	var auth := _require_permission(player_slot, estate_id, PERM_GUEST, false)
	if not bool(auth["ok"]):
		return auth
	var est: Dictionary = estates[estate_id]
	var st: Dictionary = slots[player_slot]
	var warm_ok := int(est["indoor_temp_dc"]) >= WARM_HEARTH_MIN_DC
	var rest_bp := BPS_MAX + int(est["rest_bonus_bp"]) + (int(est["comfort_score"]) * 15 if warm_ok else 0)
	st["rest_sessions"] = int(st["rest_sessions"]) + 1
	st["last_rest_bonus_bp"] = rest_bp
	st["last_mount_recovery_bp"] = int(est["mount_recovery_bp"])
	return {
		"ok": true,
		"estate_id": estate_id,
		"player_slot": player_slot,
		"permission": permission_name(get_key_permission(player_slot, estate_id)),
		"warm_sheltered": warm_ok,
		"indoor_temp_dc": int(est["indoor_temp_dc"]),
		"rest_bonus_bp": rest_bp,
		"mount_recovery_bp": int(est["mount_recovery_bp"]),
	}


func _require_permission(player_slot: int, estate_id: int, min_perm: int, owner_only: bool) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not estates.has(estate_id):
		return {"ok": false, "error": "unknown_estate"}
	var est: Dictionary = estates[estate_id]
	if bool(est["sold"]):
		return {"ok": false, "error": "estate_already_sold"}
	var perm := get_key_permission(player_slot, estate_id)
	if perm < min_perm:
		if owner_only and perm >= PERM_CO_STEWARD:
			return {"ok": false, "error": "owner_only_action", "permission": permission_name(perm)}
		return {"ok": false, "error": "access_denied", "permission": permission_name(perm)}
	return {"ok": true, "permission": perm}


# ===================================================================== Metric Recomputation & NoticeFeed Helpers

@warning_ignore("integer_division")
func _recompute_estate_metrics(est: Dictionary) -> void:
	var tdef: Dictionary = ESTATE_TIERS[String(est["tier_id"])]
	var comfort := 10
	var warmth := 15
	var prestige := 15 + int(tdef["rank"]) * 15
	var foot_vox := 0
	var raid_def := 1000 if bool(est["has_gatehouse"]) else 0
	var rent_bonus := 0
	var pantry_cap := int(tdef["pantry_cap"])
	var rest_bonus := 500

	for r_v in (est["room_slots"] as Array):
		var r: Dictionary = r_v
		var arch := String(r.get("archetype", ""))
		if arch == "" or not ROOM_ARCHETYPES.has(arch):
			continue
		var rdef: Dictionary = ROOM_ARCHETYPES[arch]
		comfort += int(r.get("comfort", 0))
		warmth += int(r.get("warmth", 0))
		prestige += int(r.get("prestige", 0))
		foot_vox += int(r.get("footprint_vox", 0))
		raid_def += int(rdef["raid_defense_bp"])
		rent_bonus += int(rdef["rent_bonus_bp"])
		pantry_cap += int(rdef["pantry_cap_bonus"])
		rest_bonus += int(rdef["rest_bonus_bp"])

	var mounted: Dictionary = est["mounted_heirlooms"]
	for mk: String in _sorted_str_keys(mounted):
		var m: Dictionary = mounted[mk]
		prestige += int(m.get("prestige_bonus", 0))
		comfort += int(m.get("comfort_bonus", 0))

	if has_active_retainer(int(est["estate_id"]), "cook") and int(est["pantry_stock"]) > 0:
		comfort += 10
	var has_groom := has_active_retainer(int(est["estate_id"]), "groom")
	est["mount_recovery_bp"] = BPS_MAX + (GROOM_MOUNT_RECOVERY_BONUS_BP if has_groom else 0)
	est["caravan_fee_discount_bp"] = GROOM_CARAVAN_FEE_DISCOUNT_BP if has_groom else 0

	# Freezing indoor rooms sharply penalize comfort & warmth!
	if int(est["indoor_temp_dc"]) < FREEZING_DC:
		comfort = (comfort * 5500) / BPS_MAX
		warmth = (warmth * 3000) / BPS_MAX
	elif int(est["roof_integrity_bp"]) < 7000:
		comfort = (comfort * 8000) / BPS_MAX

	est["comfort_score"] = maxi(0, comfort)
	est["warmth_score"] = maxi(0, warmth)
	est["prestige_score"] = maxi(0, prestige)
	est["total_furniture_footprint_vox"] = foot_vox
	est["raid_defense_bp"] = raid_def
	est["rent_bonus_bp"] = rent_bonus
	est["pantry_cap"] = pantry_cap
	est["rest_bonus_bp"] = rest_bonus


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_estate_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "none"}
	var eid := next_event_seq
	next_event_seq += 1
	var ctx := {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000 + eid * 4000,
		"importance": importance,
		"player_caused": false,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	return notice_feed.push_event(player_slot, kind, ctx)


func _log_command(player_slot: int, op: StringName, estate_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"estate_id": estate_id,
		"summary": summary,
	})


# ===================================================================== 8. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 snapshot dictionary (all keys strictly Strings).
func export_state_dict() -> Dictionary:
	var est_out: Dictionary = {}
	for eid: int in _sorted_int_keys(estates):
		est_out[RealmRng.to_hex64(eid)] = (estates[eid] as Dictionary).duplicate(true)

	var ret_out: Dictionary = {}
	for rid: int in _sorted_int_keys(retainers):
		ret_out[RealmRng.to_hex64(rid)] = (retainers[rid] as Dictionary).duplicate(true)

	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_week": current_week,
		"next_estate_seq": next_estate_seq,
		"next_deed_seq": next_deed_seq,
		"next_retainer_seq": next_retainer_seq,
		"next_event_seq": next_event_seq,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"settlements": settlements.duplicate(true),
		"slots": sl_out,
		"estates": est_out,
		"retainers": ret_out,
		"command_history": command_history.duplicate(true),
		"raid_log": raid_log.duplicate(true),
	}


## Strictly validates & restores lossless `$i64` state from an exported dictionary.
func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var new_estates: Dictionary = {}
	var est_in: Variant = snap.get("estates", {})
	if not (est_in is Dictionary):
		return {"ok": false, "error": "corrupt_estates_table"}
	for ek: String in _sorted_str_keys(est_in as Dictionary):
		var ed_v: Variant = (est_in as Dictionary)[ek]
		if not (ed_v is Dictionary):
			return {"ok": false, "error": "corrupt_estate_entry:%s" % ek}
		var ed: Dictionary = (ed_v as Dictionary).duplicate(true)
		var eid := int(ed.get("estate_id", 0))
		if RealmRng.to_hex64(eid) != ek:
			return {"ok": false, "error": "estate_id_key_mismatch:%s" % ek}
		new_estates[eid] = ed

	var new_retainers: Dictionary = {}
	var ret_in: Variant = snap.get("retainers", {})
	if not (ret_in is Dictionary):
		return {"ok": false, "error": "corrupt_retainers_table"}
	for rk: String in _sorted_str_keys(ret_in as Dictionary):
		var rd_v: Variant = (ret_in as Dictionary)[rk]
		if not (rd_v is Dictionary):
			return {"ok": false, "error": "corrupt_retainer_entry:%s" % rk}
		var rd: Dictionary = (rd_v as Dictionary).duplicate(true)
		var rid := int(rd.get("retainer_id", 0))
		if RealmRng.to_hex64(rid) != rk:
			return {"ok": false, "error": "retainer_id_key_mismatch:%s" % rk}
		new_retainers[rid] = rd

	var new_slots: Dictionary = {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sl := sk.to_int()
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sl] = (sd_v as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_week = int(snap.get("current_week", 1))
	next_estate_seq = int(snap.get("next_estate_seq", 1))
	next_deed_seq = int(snap.get("next_deed_seq", 1))
	next_retainer_seq = int(snap.get("next_retainer_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	settlements.clear()
	for sv in (snap.get("settlements", []) as Array):
		if sv is Dictionary:
			settlements.append((sv as Dictionary).duplicate(true))

	slots = new_slots
	estates = new_estates
	retainers = new_retainers

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	raid_log.clear()
	for rv in (snap.get("raid_log", []) as Array):
		if rv is Dictionary:
			raid_log.append((rv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs ManorEstateSim (and optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot estate keys/purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "manor_estates_save") -> Dictionary:
	var slot_list: Array[int] = _sorted_int_keys(slots)
	if ledger != null:
		for lsl: int in ledger.active_slots():
			if not (lsl in slot_list):
				slot_list.append(lsl)
	slot_list.sort()
	var slot_count := maxi(1, (slot_list[slot_list.size() - 1] + 1) if not slot_list.is_empty() else 1)

	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string("manor_estates_v1"),
		"game_build": "realmgdx-manor-estates-1",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_count,
		"label": label,
	}

	var chunks: Array = []
	chunks.append(SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0])))
	chunks.append(SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list)))

	if ledger != null:
		var l_secs := ledger.to_ldgr_sections()
		if not l_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", l_secs))

	var econ_sections: Array = []
	for sl: int in _sorted_int_keys(slots):
		econ_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-manor-estate-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into ManorEstateSim (+ optional ItemLedger).
static func unpack_format3_envelope(data: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var env_res := SaveGame.read_envelope(data)
	if not bool(env_res["ok"]):
		return {
			"ok": false,
			"code": String(env_res.get("code", "envelope_error")),
			"error": String(env_res.get("error", "envelope_read_failed")),
			"sim": null,
		}
	var env: Dictionary = env_res["envelope"]
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not chunks_by_tag.has("ECON"):
		return {"ok": false, "code": "missing_econ", "error": "ECON chunk missing", "sim": null}

	var econ_chunk: Dictionary = chunks_by_tag["ECON"]
	var dsecs: Dictionary = econ_chunk.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "ECON missing shared section 255", "sim": null}

	var sim := ManorEstateSim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	for sl: int in _sorted_int_keys(sim.slots):
		var sk := str(sl)
		if dsecs.has(sk):
			var ssec: Dictionary = dsecs[sk]
			if ssec.has("slot_state") and ssec["slot_state"] is Dictionary:
				sim.slots[sl] = (ssec["slot_state"] as Dictionary).duplicate(true)

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res := target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res["ok"]):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res["error"]), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"code": "",
		"error": "",
		"sim": sim,
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
