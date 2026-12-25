class_name RoyalBanquetSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Royal Banquets, Great-Hall Sugar Subtleties,
## Exotic Spicery Guilds, Cupbearer Poison-Tasting & Diplomatic Peace Feasts natively inside
## `game/livelihoods/banquets/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Great-Hall & Royal Spicery Anchoring:
##       * Anchors real Chronicle settlements & sovereign realms into Great Halls with 100%
##         Rule-of-Tincture `HeraldryGenerator` royal tapestries & sculpted sugar-castle arms,
##         reading regional wine/spice price indices and settlement tiers.
##   - Exotic Spicery Guild & 4-Pillar Course Sourcing (`MaritimeShippingSim` + `ViticultureSim`
##     + `SaltworksFisherySim` + `FaunaEcologySim`):
##       * Sources authentic medieval high-table provisions directly from live sibling simulations:
##         Levantine spice cargos (`saffron`, `clove`, `nutmeg`, `cinnamon`, `refined_sugar_loaf`)
##         via `MaritimeShippingSim`, Grand Cru Burgundy & Spiced Hippocras via `ViticultureSim`,
##         Hanseatic smoked herring pies via `SaltworksFisherySim`, and roasted wild boar & red-stag
##         venison via `FaunaEcologySim`.
##       * Counterfeit saffron dyed with safflower/chalk (`saffron_adulterated_bp > 0`) fails the
##         Spicery Guild water-steep & mortar purity assay -> **`spice_adulteration_caught`**
##         (seizure, exact guild fine, live `TrialSim` conviction & `NoticeFeed` proclamation!).
##   - Live C++ `MatterSim` Great-Hall Spit-Roast Hearth & Confectioner's Sugar-Castle Subtlety:
##       * **Spit-Roasting Wild Boar & Red-Stag Venison (`180°C–200°C` / `1800..2000 dc`):**
##         live `MatterSim` radiant hearth heat produces golden roasted feast meats
##         (`roast_done = true`, `foodborne_illness = 0`); under-cooking `< 65°C` (`< 650 dc`)
##         triggers **`undercooked_boar_taint`** foodborne sickness!
##       * **Confectioner's Sculpted Sugar-Castle Subtlety (`155°C–170°C` / `1550..1700 dc`):**
##         live `MatterSim` copper sugar-pan caramelizes refined cane-sugar into an architectural
##         gilded **Heraldic Sugar-Castle Subtlety** (`subtlety_grade_bp >= 9500`, `+900 bp`
##         banquet spectacle!); overheating pan `>= 235°C` (`>= 2350 dc`) burns the sugar into acrid
##         black charcoal with live `MatterSim` smoke & fire (`subtlety_burnt_ruin = true`, `0` spectacle!).
##   - Royal Cupbearer Bezoar & Narwhal-Horn Poison-Tasting Protocol (`HerbalismSim` + `TrialSim` + `NoticeFeed`):
##       * Rival-house covert assassination plot slips live `HerbalismSim` `marsh_nightshade` / `hemlock`
##         alkaloids into the spiced Hippocras ewer!
##       * **With Royal Cupbearer & Assay Ewer Active (`cupbearer_assay_active = true`):**
##         detects bitter alkaloid taint via silver-gilt tasting spoon, bezoar stone & spiraled
##         narwhal horn -> **`assassin_poison_intercepted = true`**, `0` royal casualties, live
##         `TrialSim` high-treason prosecution **`banquet_poison_treason`** + **`500 cp`** forfeiture
##         + `NoticeFeed` Royal Court Scandal proclamation!
##       * **Negative Control (`cupbearer_assay_active = false`):**
##         poisoned goblet reaches the High Table -> **`high_table_poisoned_scandal`** (`-2800 bp`
##         dynasty standing disaster in live `NobleDynastySim` & feast collapsed!).
##   - Diplomatic Peace Banquet & Promoted `$i64` `ItemLedger` Trophies (`NobleDynastySim` + `ChivalricOrderSim`):
##       * Hosting a full 3-Remove Royal Peace Banquet with Grand Cru wine, intact Sugar-Castle
##         Subtlety, and clean Cupbearer assay lifts live `NobleDynastySim` truce/alliance standing
##         by **`+2600 bp`**, `ChivalricOrderSim` courtly knightly renown by **`+900 bp`**, and mints
##         3 promoted `$i64` `ItemLedger` masterworks (**Gilded Silver Nef Salt-Cellar**,
##         **Royal Spicery Guild Charter**, and **Illuminated Feast Menu Scroll**) with exact `0 cp` drift!
##   - 5 Slot-Scoped `CommandOps` (`CommandBus` compatible) & Strict 2P Co-op `PlayerSlots` Isolation.
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO
## `var_to_bytes`, ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`.

const SCHEMA_FORMAT := "realm-royal-banquets/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Live C++ MatterSim Thermal Thresholds (deci-°C; 10 dc = 1.0°C)
const ROAST_RAW_TAINT_MAX_DC := 650          # < 65.0°C -> undercooked_boar_taint sickness!
const ROAST_GOLDEN_MIN_DC := 1800            # 180.0°C lower Great-Hall spit-roast hearth band
const ROAST_GOLDEN_IDEAL_DC := 1900          # 190.0°C ideal crisp golden boar/venison roast
const ROAST_GOLDEN_MAX_DC := 2000            # 200.0°C upper Great-Hall spit-roast hearth band

const SUBTLETY_CARAMEL_MIN_DC := 1550        # 155.0°C lower copper pan caramelization band
const SUBTLETY_CARAMEL_IDEAL_DC := 1650      # 165.0°C ideal spun golden Sugar-Castle Subtlety!
const SUBTLETY_CARAMEL_MAX_DC := 1700        # 170.0°C upper copper pan caramelization band
const SUBTLETY_BURN_RUIN_MIN_DC := 2350      # >= 235.0°C -> subtlety_burnt_ruin black char & smoke!

## Diplomatic, Chivalric, Spectacle & Judicial Constants (exact integers in bp & cp!)
const SUBTLETY_SPECTACLE_BONUS_BP := 900     # +900 bp banquet spectacle for intact gilded Sugar-Castle!
const SUBTLETY_MIN_GRADE_BP := 9500          # >= 9500 bp architectural heraldic subtlety grade
const PEACE_DYNASTY_UPLIFT_BP := 2600        # +2600 bp NobleDynastySim truce/alliance standing uplift!
const PEACE_CHIVALRY_UPLIFT_BP := 900        # +900 bp ChivalricOrderSim courtly knightly renown uplift!
const HIGH_TABLE_POISON_DISASTER_BP := 2800  # -2800 bp dynasty standing catastrophe when tasting skipped!
const POISON_TREASON_FORFEITURE_CP := 500    # Exact 500 cp high-treason forfeiture in TrialSim!
const SPICE_FRAUD_BASE_FINE_CP := 220        # Spicery Guild counterfeit saffron fine base
const GUILD_EXCISE_RATE_BP := 600            # 6.00% Spicery & Royal Steward Guild excise (0 cp drift!)

## Unit Costs & Royal Patronage Stipends (exact copper pence)
const SPICE_BUNDLE_BASE_CP := 48
const WINE_CASK_BASE_CP := 65
const GAME_PORTION_BASE_CP := 22
const HERRING_PIE_BASE_CP := 16
const HEARTH_OAK_FUEL_CP := 28
const SUGAR_PAN_CHARCOAL_CP := 34
const CUPBEARER_STIPEND_CP := 30
const ROYAL_FEAST_PATRONAGE_BASE_CP := 1480

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const HALL_ID_TAG := 0x41 << 56
const SPICERY_LOT_ID_TAG := 0x42 << 56
const COURSE_ID_TAG := 0x43 << 56
const SUBTLETY_ID_TAG := 0x44 << 56
const ASSAY_ID_TAG := 0x45 << 56
const FEAST_ID_TAG := 0x46 << 56
const AUDIT_ID_TAG := 0x47 << 56

## 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const BANQUET_COMMANDS := [
	[&"banquet_source_spicery_and_wine",  CommandOps.Route.SIM, ["hall_id", "spice_bundle", "wine_casks", "game_portions", "herring_pies"]],
	[&"banquet_roast_or_sculpt_subtlety", CommandOps.Route.SIM, ["hall_id", "task_kind", "target_temp_dc", "hearth_mode"]],
	[&"banquet_cupbearer_assay",          CommandOps.Route.SIM, ["hall_id", "cupbearer_assay_active", "poison_plot_active", "toxin_species"]],
	[&"banquet_host_peace_feast",         CommandOps.Route.SIM, ["hall_id", "guest_realm_id", "guest_house_id", "course_id", "subtlety_id", "assay_id"]],
	[&"banquet_audit_spicery_purity",     CommandOps.Route.SIM, ["hall_id", "spicery_lot_id", "run_guild_assay"]],
]

const LEVANTINE_SPICES: Array[String] = [
	"saffron",
	"clove",
	"nutmeg",
	"cinnamon",
	"refined_sugar_loaf",
]

const VALID_ROAST_TASKS: Array[String] = [
	"spit_roast_boar",
	"spit_roast_venison",
	"sugar_castle_subtlety",
]

const VALID_HEARTH_MODES: Array[String] = [
	"spit_roast_golden",
	"underheated_hearth",
	"copper_caramel_pan",
	"overheated_scorch",
]

const TOXIN_PROFILES := {
	"marsh_nightshade": {
		"id": "marsh_nightshade",
		"label": "Marsh Reed Nightshade",
		"latin": "Solanum Palustris",
		"herbalism_species": "marsh_nightshade",
		"alkaloid_bp": 8400,
		"bezoar_reaction": "Violent emerald foam & silver-spoon blackening",
	},
	"hemlock": {
		"id": "hemlock",
		"label": "Spotted Water Hemlock",
		"latin": "Conium Maculatum",
		"herbalism_species": "marsh_nightshade",
		"alkaloid_bp": 8900,
		"bezoar_reaction": "Acrid bitter film & narwhal-horn condensation sweat",
	},
	"none": {
		"id": "none",
		"label": "Pure Spiced Hippocras",
		"latin": "Vinum Aromaticum",
		"herbalism_species": "",
		"alkaloid_bp": 0,
		"bezoar_reaction": "Clear ruby sheen, sweet cinnamon bouquet",
	},
}

const FALLBACK_HALLS := [
	{"id": 6101, "name": "High Keep of Aethelgard", "owner": 101, "tier": 3, "population": 2600, "culture": "imperial"},
	{"id": 6102, "name": "Port Valen Spice-Exchange", "owner": 102, "tier": 2, "population": 1950, "culture": "hearthfolk"},
	{"id": 6103, "name": "Clos-d'Or Ducal Palace", "owner": 103, "tier": 3, "population": 2150, "culture": "imperial"},
]

## Authoritative Pure-Integer Simulation State (ZERO floats!)
var world_seed: int = 8808808808808808
var current_tick: int = 1440 * 12
var current_year: int = 128
var current_day: int = 12

var next_hall_seq: int = 1
var next_spicery_seq: int = 1
var next_course_seq: int = 1
var next_subtlety_seq: int = 1
var next_assay_seq: int = 1
var next_feast_seq: int = 1
var next_audit_seq: int = 1
var next_event_seq: int = 1

## Exact Zero-Drift Global Copper Conservation Ledgers
var guild_treasury_cp: int = 0
var crown_forfeiture_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"hall_count": 0,
	"realm_count": 0,
}

var great_halls: Dictionary = {}             # int ($i64) hall_id -> Great Hall & Royal Spicery Hub
var hall_order: Array[int] = []              # Ordered Great Hall IDs
var chronicle_realms: Array[Dictionary] = [] # Anchored Chronicle Realms with 100% RoT Heraldry
var spicery_lots: Dictionary = {}            # int ($i64) spicery_lot_id -> Sourced Spices + Wine + Herring + Game
var roast_courses: Dictionary = {}           # int ($i64) course_id -> MatterSim Spit-Roast Course Record
var sugar_subtleties: Dictionary = {}        # int ($i64) subtlety_id -> MatterSim Sugar-Castle Entremet Record
var cupbearer_assays: Dictionary = {}        # int ($i64) assay_id -> Cupbearer Bezoar & Narwhal-Horn Assay Record
var banquets: Dictionary = {}                # int ($i64) feast_id -> 3-Remove Diplomatic Peace Banquet Record
var spicery_audits: Dictionary = {}          # int ($i64) audit_id -> Spicery Guild Purity Assay Record
var slots: Dictionary = {}                   # int player_slot (0..254) -> Strictly Isolated Per-Slot Banquet State
var incident_log: Array[Dictionary] = []     # Adulteration frauds, burnt subtleties, undercooked taints & poison plots
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References (re-attached at runtime; never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var maritime_sim: MaritimeShippingSim = null
var viticulture_sim: ViticultureSim = null
var saltworks_sim: SaltworksFisherySim = null
var fauna_sim: FaunaEcologySim = null
var herbal_sim: HerbalismSim = null
var dynasty_sim: NobleDynastySim = null
var chivalry_sim: ChivalricOrderSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 8808808808808808, p_tick: int = 1440 * 12, p_year: int = 128) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()
	_seed_fallback_halls()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in BANQUET_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-Subsystem Attachments

func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_maritime: MaritimeShippingSim = null,
	p_viticulture: ViticultureSim = null,
	p_saltworks: SaltworksFisherySim = null,
	p_fauna: FaunaEcologySim = null,
	p_herbal: HerbalismSim = null,
	p_dynasty: NobleDynastySim = null,
	p_chivalry: ChivalricOrderSim = null,
	p_trial: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_maritime != null:
		maritime_sim = p_maritime
	if p_viticulture != null:
		viticulture_sim = p_viticulture
	if p_saltworks != null:
		saltworks_sim = p_saltworks
	if p_fauna != null:
		fauna_sim = p_fauna
	if p_herbal != null:
		herbal_sim = p_herbal
	if p_dynasty != null:
		dynasty_sim = p_dynasty
	if p_chivalry != null:
		chivalry_sim = p_chivalry
	if p_trial != null:
		trial_sim = p_trial
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed


func attach_notice_feed(feed: NoticeFeed) -> void:
	attach_subsystems(feed)


func attach_item_ledger(ledger: ItemLedger) -> void:
	attach_subsystems(null, ledger)


# ===================================================================== Pure Integer Helpers & $i64 Allocators

static func is_valid_slot(player_slot: Variant) -> bool:
	return (player_slot is int) and not (player_slot is bool) and int(player_slot) >= 0 and int(player_slot) <= MAX_SLOT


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


func _alloc_id64(tag: int, seq: int, ent: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent ^ (seq * 4099), RealmRng.STREAM_CRF_FEAST, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _seed_fallback_halls() -> void:
	great_halls.clear()
	hall_order.clear()
	chronicle_realms.clear()
	next_hall_seq = 1
	for i in range(FALLBACK_HALLS.size()):
		var fd: Dictionary = FALLBACK_HALLS[i]
		var sid := int(fd["id"])
		var sname := String(fd["name"])
		var fid := int(fd["owner"])
		var cult := String(fd["culture"])
		var arms := HeraldryGenerator.generate_arms(world_seed, sid * 37 + i * 19, cult, {
			"entity_kind": "royal_hall",
			"entity_name": sname,
			"preferred_charge": "crown" if i == 0 else ("lion" if i == 1 else "tower"),
		})
		var val := HeraldryGenerator.validate_arms(arms)
		chronicle_realms.append({
			"realm_id": fid,
			"realm_name": "Court of %s" % sname,
			"culture_id": cult,
			"arms": arms,
			"blazon": String(arms.get("blazon", HeraldryGenerator.format_blazon(arms))),
			"arms_hash": String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms))),
			"rule_of_tincture_ok": bool(val.get("rule_of_tincture_ok", false)),
		})
		var hid := _alloc_id64(HALL_ID_TAG, next_hall_seq, sid)
		next_hall_seq += 1
		great_halls[hid] = {
			"hall_id": hid,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"hall_name": "Great Hall of %s" % sname,
			"realm_id": fid,
			"realm_name": "Court of %s" % sname,
			"culture_id": cult,
			"tier": int(fd["tier"]),
			"population": int(fd["population"]),
			"price_index_bp": 10500 + i * 350,
			"guild_excise_bp": GUILD_EXCISE_RATE_BP,
			"heraldry_arms": arms,
			"rule_of_tincture_ok": bool(val.get("rule_of_tincture_ok", false)),
			"banquets_hosted": 0,
			"poisons_intercepted": 0,
			"spice_frauds_seized": 0,
		}
		hall_order.append(hid)


# ===================================================================== Player Slot Lifecycle & Exact Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 8000,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "RoyalSteward_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"spicery_standing": 100,
		"court_spectacle_bp": 0,
		"spicery_lot_ids": [],
		"course_ids": [],
		"subtlety_ids": [],
		"assay_ids": [],
		"feast_ids": [],
		"audit_ids": [],
		"promoted_ledger_ids": [],
		"banquets_completed": 0,
		"banquets_collapsed": 0,
		"subtleties_sculpted": 0,
		"subtleties_burnt": 0,
		"roasts_golden": 0,
		"roasts_undercooked": 0,
		"poisons_intercepted": 0,
		"high_table_poisonings": 0,
		"spice_frauds_caught": 0,
		"spice_audits_passed": 0,
		"dynasty_uplift_total_bp": 0,
		"chivalry_uplift_total_bp": 0,
		"guild_excise_paid_cp": 0,
		"spice_fines_paid_cp": 0,
		"treason_forfeitures_paid_cp": 0,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"vendor_spent_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not slots.has(slot):
		join_slot(slot, person_id, "RoyalSteward_%d" % slot)
	else:
		(slots[slot] as Dictionary)["active"] = true


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


func is_slot_active(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_hall(hall_id: int) -> Dictionary:
	if not great_halls.has(hall_id):
		return {}
	return (great_halls[hall_id] as Dictionary).duplicate(true)


func list_hall_ids() -> Array[int]:
	return hall_order.duplicate()


func get_chronicle_realm(idx: int = 0) -> Dictionary:
	if chronicle_realms.is_empty():
		return {}
	return (chronicle_realms[clampi(idx, 0, chronicle_realms.size() - 1)] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Spicery Guild Treasury + Crown Forfeiture + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_gross := 0
	var sum_excise := 0
	var sum_fines := 0
	var sum_forfeiture := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_excise += int(st["guild_excise_paid_cp"])
		sum_fines += int(st["spice_fines_paid_cp"])
		sum_forfeiture += int(st["treason_forfeitures_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current + guild_treasury_cp + crown_forfeiture_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0
			and (sum_excise + sum_fines) == guild_treasury_cp
			and sum_forfeiture == crown_forfeiture_cp
			and sum_vendor == vendor_sink_cp
			and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current,
		"guild_treasury_cp": guild_treasury_cp,
		"guild_excise_cp": sum_excise,
		"spice_fines_cp": sum_fines,
		"crown_forfeiture_cp": crown_forfeiture_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandBus / CommandOps Dispatch

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(player_slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"banquet_source_spicery_and_wine":
			return source_spicery_and_wine(
				player_slot,
				int(args["hall_id"]),
				int(args["spice_bundle"]),
				int(args["wine_casks"]),
				int(args["game_portions"]),
				int(args["herring_pies"]),
				int(args.get("saffron_adulterated_bp", 0)),
				int(args.get("port_id", 0)),
				int(args.get("cellar_lot_id", 0))
			)
		&"banquet_roast_or_sculpt_subtlety":
			return roast_or_sculpt_subtlety(
				player_slot,
				int(args["hall_id"]),
				String(args["task_kind"]),
				int(args["target_temp_dc"]),
				String(args["hearth_mode"]),
				bool(args.get("run_live_matter", true))
			)
		&"banquet_cupbearer_assay":
			return run_cupbearer_assay(
				player_slot,
				int(args["hall_id"]),
				bool(args["cupbearer_assay_active"]),
				bool(args["poison_plot_active"]),
				String(args["toxin_species"]),
				int(args.get("suspect_slot", player_slot)),
				int(args.get("guest_realm_id", 0)),
				int(args.get("guest_house_id", 0))
			)
		&"banquet_host_peace_feast":
			return host_peace_feast(
				player_slot,
				int(args["hall_id"]),
				int(args["guest_realm_id"]),
				int(args["guest_house_id"]),
				int(args["course_id"]),
				int(args["subtlety_id"]),
				int(args["assay_id"]),
				int(args.get("spicery_lot_id", 0)),
				int(args.get("knight_slot", player_slot))
			)
		&"banquet_audit_spicery_purity":
			return audit_spicery_purity(
				player_slot,
				int(args["hall_id"]),
				int(args["spicery_lot_id"]),
				bool(args["run_guild_assay"])
			)
		_:
			return {"ok": false, "error": "unknown_banquet_command:%s" % String(op)}


# ===================================================================== 1. Live C++ Chronicle Great-Hall Anchoring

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
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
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
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var realms_by_id := {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	chronicle_realms.clear()
	var seen_realms := {}
	for sd: Dictionary in raw_setls:
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		if seen_realms.has(fid):
			continue
		seen_realms[fid] = true
		var rdict: Dictionary = realms_by_id.get(fid, {})
		var rname := String(rdict.get("name", "Royal Court of %s" % String(sd.get("name", "Aethelgard"))))
		var cult := "imperial"
		var sid := int(sd.get("id", 0))
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		var arms := HeraldryGenerator.generate_arms(world_seed, fid ^ 0x5B4A, cult, {
			"entity_kind": "royal_banquet_realm",
			"entity_name": rname,
			"preferred_charge": "crown",
			"data_dir": data_dir,
		})
		var val := HeraldryGenerator.validate_arms(arms)
		chronicle_realms.append({
			"realm_id": fid,
			"realm_name": rname,
			"culture_id": cult,
			"arms": arms,
			"blazon": String(arms.get("blazon", HeraldryGenerator.format_blazon(arms))),
			"arms_hash": String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms))),
			"rule_of_tincture_ok": bool(val.get("rule_of_tincture_ok", false)),
		})
	chronicle_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["realm_id"]) < int(b["realm_id"]))

	great_halls.clear()
	hall_order.clear()
	var cap := mini(raw_setls.size(), 6)
	for i in range(cap):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 6200 + i))
		var sname := String(sd.get("name", "Keep_%d" % sid)).strip_edges()
		if sname == "":
			sname = "Keep_%d" % sid
		var tier := clampi(int(sd.get("tier", 2)), 0, 4)
		var pop := maxi(120, int(sd.get("population", 400)))
		var fid := int(sd.get("owner", 1))
		if fid == 0:
			fid = 1
		var realm_rec := get_chronicle_realm(i)
		for rr: Dictionary in chronicle_realms:
			if int(rr["realm_id"]) == fid:
				realm_rec = rr
				break

		var price_index_bp := 10600 + tier * 300
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				for gv in ((pr_v as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var gname := String((gv as Dictionary).get("name", (gv as Dictionary).get("id", ""))).to_lower()
						var ir_v: Variant = (gv as Dictionary).get("index_ratio", 1.0)
						if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
							if gname.contains("spice") or gname.contains("wine") or gname.contains("salt"):
								price_index_bp = clampi(int(round(float(ir_v) * 10000.0)), 9200, 14800)

		var hid := _alloc_id64(HALL_ID_TAG, next_hall_seq, sid)
		next_hall_seq += 1
		var hall_arms: Dictionary = (realm_rec.get("arms", {}) as Dictionary).duplicate(true)
		var hall_rot := bool(HeraldryGenerator.validate_arms(hall_arms).get("rule_of_tincture_ok", false))
		great_halls[hid] = {
			"hall_id": hid,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"hall_name": "Royal Great Hall of %s" % sname,
			"realm_id": fid,
			"realm_name": String(realm_rec.get("realm_name", "Court of %s" % sname)),
			"culture_id": String(realm_rec.get("culture_id", "imperial")),
			"tier": tier,
			"population": pop,
			"price_index_bp": price_index_bp,
			"guild_excise_bp": GUILD_EXCISE_RATE_BP,
			"heraldry_arms": hall_arms,
			"rule_of_tincture_ok": hall_rot,
			"banquets_hosted": 0,
			"poisons_intercepted": 0,
			"spice_frauds_seized": 0,
		}
		hall_order.append(hid)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"hall_count": hall_order.size(),
		"realm_count": chronicle_realms.size(),
	}
	return {
		"ok": true,
		"hall_count": hall_order.size(),
		"hall_ids": hall_order.duplicate(),
		"realm_count": chronicle_realms.size(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Exotic Spicery Guild & 4-Pillar Course Sourcing

## Evaluates Spicery Guild water-steep & mortar saffron purity assay!
## Pure Levant saffron yields deep crimson-gold infusion (`purity_bp >= 9700`); saffron cut with
## safflower petals or chalk sediment fails -> `spice_adulteration_caught`!
@warning_ignore("integer_division")
static func evaluate_spicery_purity_assay(saffron_adulterated_bp: int) -> Dictionary:
	var adul := clampi(saffron_adulterated_bp, 0, BPS_MAX)
	if adul == 0:
		return {
			"passed": true,
			"pure_levant_saffron": true,
			"adulteration_bp": 0,
			"purity_bp": 9850,
			"chalk_sediment_bp": 0,
			"verdict": "SPICE_GUILD_CERTIFIED",
		}
	var chalk_bp := clampi(1200 + (adul * 65) / 100, 1200, 9200)
	var purity_bp := maxi(1000, BPS_MAX - adul - (chalk_bp / 4))
	return {
		"passed": false,
		"pure_levant_saffron": false,
		"adulteration_bp": adul,
		"purity_bp": purity_bp,
		"chalk_sediment_bp": chalk_bp,
		"verdict": "SPICE_ADULTERATION_CAUGHT",
	}


## Command 1 (`banquet_source_spicery_and_wine`):
## Sources Levantine spices (`MaritimeShippingSim`), Grand Cru / Spiced Hippocras wine (`ViticultureSim`),
## Hanseatic smoked herring pies (`SaltworksFisherySim`), and roasted wild boar & red-stag venison (`FaunaEcologySim`).
@warning_ignore("integer_division")
func source_spicery_and_wine(
	player_slot: int,
	hall_id: int,
	spice_bundle: int,
	wine_casks: int,
	game_portions: int,
	herring_pies: int,
	saffron_adulterated_bp: int = 0,
	port_id: int = 0,
	cellar_lot_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not great_halls.has(hall_id):
		return {"ok": false, "error": "unknown_hall_id"}
	if spice_bundle <= 0 or spice_bundle > 40 or wine_casks <= 0 or wine_casks > 20 \
			or game_portions <= 0 or game_portions > 60 or herring_pies <= 0 or herring_pies > 60:
		return {"ok": false, "error": "invalid_provision_quantities"}
	if saffron_adulterated_bp < 0 or saffron_adulterated_bp > 9000:
		return {"ok": false, "error": "invalid_saffron_adulterated_bp"}

	var hall: Dictionary = great_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var c_sid := int(hall["chronicle_settlement_id"])

	# --- Bridge A: Live MaritimeShippingSim Levantine Exotic Spice Cargo ---
	var maritime_bridged := false
	var spice_unit_cp := SPICE_BUNDLE_BASE_CP
	var source_port_id := port_id
	var source_port_name := "Levantine Wharf"
	if maritime_sim != null and not maritime_sim.ports.is_empty():
		var pkeys := _sorted_int_keys(maritime_sim.ports)
		if source_port_id == 0 or not maritime_sim.ports.has(source_port_id):
			source_port_id = pkeys[0]
		var port_d: Dictionary = maritime_sim.ports[source_port_id]
		source_port_name = String(port_d.get("name", source_port_name))
		spice_unit_cp = maxi(28, maritime_sim.get_port_price_cp(source_port_id, "spices"))
		var pstk: Dictionary = port_d.get("stock", {})
		if pstk.has("spices"):
			pstk["spices"] = maxi(0, int(pstk["spices"]) - spice_bundle)
		maritime_bridged = true

	# --- Bridge B: Live ViticultureSim Grand Cru Burgundy & Spiced Hippocras ---
	var viticulture_bridged := false
	var wine_vintage_label := "Grand Cru Burgundy & Spiced Hippocras"
	var wine_bouquet_bp := 12000
	var linked_cellar_lot_id := cellar_lot_id
	var linked_hippocras_id := 0
	if viticulture_sim != null:
		if linked_cellar_lot_id != 0 and viticulture_sim.cellar_lots.has(linked_cellar_lot_id):
			var cl: Dictionary = viticulture_sim.cellar_lots[linked_cellar_lot_id]
			wine_vintage_label = String(cl.get("display_name", wine_vintage_label))
			wine_bouquet_bp = maxi(wine_bouquet_bp, int(cl.get("bouquet_bp", 12000)))
			viticulture_bridged = true
		else:
			for cid: int in _sorted_int_keys(viticulture_sim.cellar_lots):
				var cl: Dictionary = viticulture_sim.cellar_lots[cid]
				if not bool(cl.get("heat_spoiled", false)) and not bool(cl.get("adulterated_lead", false)):
					linked_cellar_lot_id = cid
					wine_vintage_label = String(cl.get("display_name", wine_vintage_label))
					wine_bouquet_bp = maxi(wine_bouquet_bp, int(cl.get("bouquet_bp", 12000)))
					viticulture_bridged = true
					break
		for hid: int in _sorted_int_keys(viticulture_sim.hippocras_lots):
			var hl: Dictionary = viticulture_sim.hippocras_lots[hid]
			if int(hl.get("owner_slot", -1)) == player_slot or linked_hippocras_id == 0:
				linked_hippocras_id = hid
				wine_bouquet_bp += 600
				viticulture_bridged = true
				break

	# --- Bridge C: Live SaltworksFisherySim Hanseatic Smoked Herring Pies ---
	var saltworks_bridged := false
	var herring_source_label := "Hanseatic Alder-Smoked Herring"
	if saltworks_sim != null:
		if saltworks_sim.is_slot_active(player_slot):
			var sw_st: Dictionary = saltworks_sim.slots[player_slot]
			var cured := int(sw_st.get("cured_herring_stock", 0))
			var casks := int(sw_st.get("crown_herring_casks", 0))
			if cured > 0:
				var take := mini(cured, herring_pies)
				sw_st["cured_herring_stock"] = cured - take
				saltworks_bridged = true
			elif casks > 0:
				saltworks_bridged = true
		if not saltworks_bridged and not saltworks_sim.sites.is_empty():
			var first_sid := saltworks_sim.list_site_ids()[0]
			herring_source_label = "Hanseatic Smoked Herring (%s)" % String((saltworks_sim.sites[first_sid] as Dictionary).get("site_title", "Baltic Saltern"))
			saltworks_bridged = true

	# --- Bridge D: Live FaunaEcologySim Wild Boar, Red Stag Venison & Marsh Fowl ---
	var fauna_bridged := false
	var game_species_sourced: Array[String] = []
	if fauna_sim != null:
		for hid: int in fauna_sim.herd_ids():
			var hr: Dictionary = fauna_sim.herds[hid]
			var sp := String(hr.get("species_id", ""))
			if sp in ["wild_boar", "red_stag", "marsh_heron"] and not (sp in game_species_sourced):
				game_species_sourced.append(sp)
				fauna_bridged = true
		if fauna_sim.is_slot_active(player_slot):
			var fst := fauna_sim.get_slot_state(player_slot)
			if int(fst.get("total_meat_harvested", 0)) > 0:
				fauna_bridged = true
	if game_species_sourced.is_empty():
		game_species_sourced = ["wild_boar", "red_stag"]

	# Compute exact integer provisioning cost (`0 cp` drift!)
	var total_cost_cp := spice_bundle * spice_unit_cp \
		+ wine_casks * WINE_CASK_BASE_CP \
		+ game_portions * GAME_PORTION_BASE_CP \
		+ herring_pies * HERRING_PIE_BASE_CP
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_provisions", "required_cp": total_cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -total_cost_cp)

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var lot_id := _alloc_id64(SPICERY_LOT_ID_TAG, next_spicery_seq, hall_id ^ (player_slot * 65537))
	next_spicery_seq += 1

	var spice_manifest := {
		"saffron": spice_bundle * 2,
		"clove": spice_bundle * 3,
		"nutmeg": spice_bundle * 2,
		"cinnamon": spice_bundle * 3,
		"refined_sugar_loaf": spice_bundle * 4,
	}

	var rec := {
		"spicery_lot_id": lot_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"spice_bundle": spice_bundle,
		"spice_manifest": spice_manifest,
		"saffron_adulterated_bp": saffron_adulterated_bp,
		"wine_casks": wine_casks,
		"wine_vintage_label": wine_vintage_label,
		"wine_bouquet_bp": wine_bouquet_bp,
		"linked_cellar_lot_id": linked_cellar_lot_id,
		"linked_hippocras_id": linked_hippocras_id,
		"game_portions": game_portions,
		"game_species_sourced": game_species_sourced,
		"herring_pies": herring_pies,
		"herring_source_label": herring_source_label,
		"source_port_id": source_port_id,
		"source_port_name": source_port_name,
		"maritime_bridged": maritime_bridged,
		"viticulture_bridged": viticulture_bridged,
		"saltworks_bridged": saltworks_bridged,
		"fauna_bridged": fauna_bridged,
		"cost_cp": total_cost_cp,
		"audited": false,
		"purity_certified": false,
		"seized": false,
		"purity_bp": 0,
		"created_tick": current_tick,
	}
	spicery_lots[lot_id] = rec
	(st["spicery_lot_ids"] as Array).append(lot_id)

	_push_banquet_notice(
		player_slot,
		"event.Crafted",
		c_sid,
		"ROYAL SPICERY PROVISIONED AT %s: %d Levantine spice chests (%s), %d Grand Cru casks (%s), %d game haunches & %d Hanseatic herring pies (%d cp)." % [
			String(hall["hall_name"]), spice_bundle, source_port_name, wine_casks, wine_vintage_label, game_portions, herring_pies, total_cost_cp
		],
		0.74,
		false
	)
	_log_command(player_slot, &"banquet_source_spicery_and_wine", lot_id,
		"Sourced %d spice bundles, %d wine casks, %d game, %d herring (cost=%d cp, bridges M:%s V:%s S:%s F:%s)" % [
			spice_bundle, wine_casks, game_portions, herring_pies, total_cost_cp,
			str(maritime_bridged), str(viticulture_bridged), str(saltworks_bridged), str(fauna_bridged)
		])

	return {
		"ok": true,
		"spicery_lot_id": lot_id,
		"cost_cp": total_cost_cp,
		"spice_manifest": spice_manifest.duplicate(true),
		"wine_vintage_label": wine_vintage_label,
		"wine_bouquet_bp": wine_bouquet_bp,
		"maritime_bridged": maritime_bridged,
		"viticulture_bridged": viticulture_bridged,
		"saltworks_bridged": saltworks_bridged,
		"fauna_bridged": fauna_bridged,
		"spicery_lot": rec.duplicate(true),
	}


## Command 5 (`banquet_audit_spicery_purity`):
## Audits a sourced spice bundle in the Spicery Guild Assay Vault!
## Pure Levant saffron passes (`SPICE_GUILD_CERTIFIED`, `purity_bp >= 9800`); counterfeit saffron
## dyed with safflower/chalk triggers **`spice_adulteration_caught`** -> seizure + guild fine + TrialSim + NoticeFeed!
@warning_ignore("integer_division")
func audit_spicery_purity(
	player_slot: int,
	hall_id: int,
	spicery_lot_id: int,
	run_guild_assay: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not great_halls.has(hall_id):
		return {"ok": false, "error": "unknown_hall_id"}
	if not spicery_lots.has(spicery_lot_id):
		return {"ok": false, "error": "unknown_spicery_lot"}
	var lot: Dictionary = spicery_lots[spicery_lot_id]
	if int(lot["owner_slot"]) != player_slot:
		return {"ok": false, "error": "spicery_lot_not_owned_by_slot", "owner_slot": int(lot["owner_slot"])}

	var hall: Dictionary = great_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var c_sid := int(hall["chronicle_settlement_id"])

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var adul_bp := int(lot["saffron_adulterated_bp"])
	var eval_res := evaluate_spicery_purity_assay(adul_bp)
	var audit_id := _alloc_id64(AUDIT_ID_TAG, next_audit_seq, spicery_lot_id ^ (player_slot * 131071))
	next_audit_seq += 1

	lot["audited"] = true
	lot["purity_bp"] = int(eval_res["purity_bp"])

	if not run_guild_assay:
		return {
			"ok": true,
			"audit_id": audit_id,
			"assay_skipped": true,
			"purity_bp": int(eval_res["purity_bp"]),
		}

	var arec := {
		"audit_id": audit_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"spicery_lot_id": spicery_lot_id,
		"adulteration_bp": adul_bp,
		"purity_bp": int(eval_res["purity_bp"]),
		"chalk_sediment_bp": int(eval_res["chalk_sediment_bp"]),
		"passed": bool(eval_res["passed"]),
		"verdict": String(eval_res["verdict"]),
		"fine_paid_cp": 0,
		"trial_verdict": "",
		"tick": current_tick,
	}

	if not bool(eval_res["passed"]):
		# COUNTERFEIT SAFFRON CAUGHT! Seize lot, fine guild member (0 cp drift!), convict in TrialSim!
		lot["seized"] = true
		lot["purity_certified"] = false
		var raw_fine_cp := SPICE_FRAUD_BASE_FINE_CP + (adul_bp / 25) + int(lot["spice_bundle"]) * 8
		var paid_fine_cp := mini(int(st["coin_cp"]), raw_fine_cp)
		st["coin_cp"] = int(st["coin_cp"]) - paid_fine_cp
		st["spice_fines_paid_cp"] = int(st["spice_fines_paid_cp"]) + paid_fine_cp
		guild_treasury_cp += paid_fine_cp
		_sync_ledger_coin_delta(item_ledger, player_slot, -paid_fine_cp)

		st["spice_frauds_caught"] = int(st["spice_frauds_caught"]) + 1
		st["spicery_standing"] = maxi(-500, int(st["spicery_standing"]) - 65)
		hall["spice_frauds_seized"] = int(hall["spice_frauds_seized"]) + 1

		var trial_verdict := ""
		var trial_crime_id := 0
		if trial_sim != null:
			trial_sim.ensure_slot(player_slot, maxi(int(st["coin_cp"]) + paid_fine_cp, raw_fine_cp), 10)
			var cr := trial_sim.record_crime(player_slot, {
				"deed_kind": "Fraud",
				"subtype": "spice_adulteration_caught",
				"faction_id": "merchant_guild",
				"hops": 0,
				"confidence": 250,
				"bounty_delta": raw_fine_cp,
				"fine_cp": raw_fine_cp,
				"witness_ids": [701, 702],
				"tick": current_tick,
				"traced": true,
			})
			if bool(cr.get("ok", false)):
				trial_crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
				var bt := trial_sim.begin_trial(
					player_slot,
					"merchant_guild",
					{"judge_id": 7701, "name": "Master Warden of the Pepperers & Spicers", "culture_id": "imperial", "honest": 85, "cruel": 10, "greedy": 5, "lawful": 92},
					[{"witness_id": 701, "name": "Guild Saffron Garbler", "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.35}],
					[{"item_id": "saffron_assay_%d" % audit_id, "label": "Chalk & Safflower Adulterated Saffron (%d bp)" % adul_bp, "weight": 22.0}],
					"arrested",
					current_tick
				)
				if bool(bt.get("ok", false)):
					trial_sim.submit_defense(player_slot, "plead_guilty", {})
					var rv := trial_sim.resolve_trial(player_slot)
					if bool(rv.get("ok", false)):
						trial_verdict = String((rv.get("docket", {}) as Dictionary).get("verdict", "fined"))

		arec["fine_paid_cp"] = paid_fine_cp
		arec["trial_verdict"] = trial_verdict
		spicery_audits[audit_id] = arec
		(st["audit_ids"] as Array).append(audit_id)

		var msg := "SPICE ADULTERATION CAUGHT at %s! Counterfeit saffron dyed with safflower & chalk (%d bp adulteration) seized by Pepperers' Guild — fined %d cp!" % [
			String(hall["hall_name"]), adul_bp, paid_fine_cp
		]
		_push_banquet_notice(player_slot, "deed.Accuse", c_sid, msg, 0.94, true)
		_push_banquet_notice(player_slot, "event.BountyPosted", c_sid, msg, 0.90, true)
		_record_incident(player_slot, audit_id, "spice_adulteration_caught", adul_bp, msg)
		_log_command(player_slot, &"banquet_audit_spicery_purity", audit_id,
			"FRAUD spice_adulteration_caught (adul=%d bp, fine=%d cp, trial=%s)" % [adul_bp, paid_fine_cp, trial_verdict])

		return {
			"ok": false,
			"error": "spice_adulteration_caught",
			"status": "spice_adulteration_caught",
			"audit_id": audit_id,
			"spicery_lot_id": spicery_lot_id,
			"adulteration_bp": adul_bp,
			"purity_bp": int(eval_res["purity_bp"]),
			"chalk_sediment_bp": int(eval_res["chalk_sediment_bp"]),
			"fine_assessed_cp": raw_fine_cp,
			"fine_paid_cp": paid_fine_cp,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"seized": true,
			"audit": arec.duplicate(true),
		}

	# PURE LEVANT SAFFRON CERTIFIED!
	lot["purity_certified"] = true
	lot["seized"] = false
	spicery_audits[audit_id] = arec
	(st["audit_ids"] as Array).append(audit_id)
	st["spice_audits_passed"] = int(st["spice_audits_passed"]) + 1
	st["spicery_standing"] = int(st["spicery_standing"]) + 35

	_push_banquet_notice(
		player_slot,
		"event.Crafted",
		c_sid,
		"SPICERY GUILD ASSAY PASSED at %s: Pure Levantine saffron & cane-sugar loaves certified (%d.%02d%% purity)!" % [
			String(hall["hall_name"]), int(eval_res["purity_bp"]) / 100, int(eval_res["purity_bp"]) % 100
		],
		0.76,
		false
	)
	_log_command(player_slot, &"banquet_audit_spicery_purity", audit_id,
		"CERTIFIED pure Levantine spices (purity=%d bp)" % int(eval_res["purity_bp"]))

	return {
		"ok": true,
		"status": "spice_guild_certified",
		"audit_id": audit_id,
		"spicery_lot_id": spicery_lot_id,
		"purity_bp": int(eval_res["purity_bp"]),
		"passed": true,
		"audit": arec.duplicate(true),
	}


# ===================================================================== 3. Live C++ MatterSim Great-Hall Spit-Roast & Sugar-Castle Subtlety

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` Great-Hall Spit-Roast Hearth Probe!
##   - Golden Roast (`180°C–200°C`, `spit_roast_golden`): radiant brick hearth embers warm the turning
##     boar/venison haunch cleanly into `1800..2000 dc` (`roast_done = true`, `foodborne_illness = 0`)!
##   - Underheated Hearth (`< 65°C`, `underheated_hearth`): cold/smothered hearth leaves meat core raw ->
##     **`undercooked_boar_taint`** (`roast_done = false`, `foodborne_illness = 1`)!
@warning_ignore("integer_division")
static func run_hearth_roast_matter_probe(target_temp_dc: int, hearth_mode: String = "spit_roast_golden") -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	var hmode := hearth_mode.strip_edges().to_lower()
	var target_c := clampf(float(target_temp_dc) / 10.0, 20.0, 320.0)
	if hmode == "underheated_hearth" and target_c > 62.0:
		target_c = 52.0
	if not reg.rows.has("roast_boar_haunch") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["roast_boar_haunch"] = {
			"name": "roast_boar_haunch",
			"phase": "solid",
			"density": 1.05,
			"heat_capacity": 2.4,
			"conductivity": 0.45,
			"ignite": 295.0,
			"fuel": 4.0,
			"burn_temp": 520.0,
			"burn_into": "char",
			"flame": "fire",
			"smoke": "smoke",
			"smoke_rate": 0.35,
		}
		reg.order.append("roast_boar_haunch")
		reg.meta["roast_boar_haunch"] = {
			"source": "royal_banquet_hearth_probe", "school": "", "doc": "Spit-roasted Great-Hall wild boar & venison",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 5.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_smoke := int(mids.get("smoke", 16))
	var id_fire := int(mids.get("fire", 15))
	var id_haunch := int(mids.get("roast_boar_haunch", int(mids.get("wood", 4))))

	# Brick Great-Hall fireplace floor & back masonry + iron spit-rod + suspended boar haunch!
	msim.call(&"paint_box", Vector3i(1, 0, 1), Vector3i(10, 1, 8), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 1), Vector3i(10, 9, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 5, 5), Vector3i(9, 5, 5), id_iron, true)
	msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 6, 6), id_haunch, true)

	var peak_c := 20.0
	var smoke_cells := 0
	var fire_cells := 0
	var thermal_curve_dc: Array[int] = []

	for step_i in range(20):
		var ramp := minf(1.0, float(step_i + 1) / 10.0)
		var cur_c := 20.0 + (target_c - 20.0) * ramp
		for x in range(4, 8):
			for y in range(4, 7):
				for z in range(4, 7):
					msim.call(&"set_temperature", Vector3i(x, y, z), cur_c)
		if hmode == "spit_roast_golden" and cur_c >= 160.0 and step_i >= 8:
			msim.call(&"set_cell", Vector3i(5, 8, 5), id_smoke, false)
		msim.call(&"step", 0.05)

		var step_max := 20.0
		var step_sm := 0
		var step_fr := 0
		for x in range(3, 9):
			for y in range(3, 10):
				for z in range(3, 8):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_smoke:
						step_sm += 1
					if mid == id_fire:
						step_fr += 1
					if x >= 4 and x <= 7 and y >= 4 and y <= 6 and z >= 4 and z <= 6:
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > step_max:
							step_max = tc
		if step_sm > smoke_cells:
			smoke_cells = step_sm
		if step_fr > fire_cells:
			fire_cells = step_fr
		if step_max > peak_c:
			peak_c = step_max
		thermal_curve_dc.append(int(round(step_max * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var undercooked := peak_dc < ROAST_RAW_TAINT_MAX_DC
	var roast_done := (not undercooked) and peak_dc >= ROAST_GOLDEN_MIN_DC and peak_dc <= ROAST_GOLDEN_MAX_DC + 25 and fire_cells == 0

	return {
		"ok": true,
		"hearth_mode": hmode,
		"target_temp_dc": target_temp_dc,
		"peak_temp_dc": peak_dc,
		"smoke_cells": smoke_cells,
		"fire_cells": fire_cells,
		"roast_done": roast_done,
		"undercooked_taint": undercooked,
		"foodborne_illness": 1 if undercooked else 0,
		"thermal_curve_dc": thermal_curve_dc,
	}


## Runs a LIVE C++ `MatterSim` Confectioner's Copper Sugar-Pan Caramelization Probe!
##   - Golden Caramelization (`155°C–170°C`, `copper_caramel_pan`): melts Levantine cane-sugar cleanly
##     at `165°C` into an architectural gilded **Heraldic Sugar-Castle Subtlety** (`subtlety_grade_bp >= 9500`,
##     `+900 bp` spectacle, `0` char/fire cells)!
##   - Overheated Pan (`>= 235°C`, `overheated_scorch`): ignites sugar charge into acrid black charcoal
##     with live `MatterSim` `fire` & `smoke` (`subtlety_burnt_ruin = true`, `spectacle_bp = 0`)!
@warning_ignore("integer_division")
static func run_sugar_subtlety_matter_probe(target_temp_dc: int, hearth_mode: String = "copper_caramel_pan") -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	var hmode := hearth_mode.strip_edges().to_lower()
	var is_overheat := (hmode == "overheated_scorch") or (target_temp_dc >= SUBTLETY_BURN_RUIN_MIN_DC)
	var target_c := clampf(float(target_temp_dc) / 10.0, 22.0, 380.0)
	if hmode == "overheated_scorch" and target_c < 250.0:
		target_c = 260.0
	if reg.rows.has("fire"):
		(reg.rows["fire"] as Dictionary)["spawn_temp"] = maxf(target_c + 45.0, 260.0)
		(reg.rows["fire"] as Dictionary)["emit_temp"] = maxf(target_c + 45.0, 260.0)
	if not reg.rows.has("cane_sugar_melt") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["cane_sugar_melt"] = {
			"name": "cane_sugar_melt",
			"phase": "solid",
			"density": 1.35,
			"heat_capacity": 1.8,
			"conductivity": 0.55,
			"ignite": 215.0,
			"fuel": 6.0,
			"burn_temp": 480.0,
			"burn_into": "char",
			"flame": "fire",
			"smoke": "smoke",
			"smoke_rate": 0.65,
		}
		reg.order.append("cane_sugar_melt")
		reg.meta["cane_sugar_melt"] = {
			"source": "royal_banquet_sugar_probe", "school": "", "doc": "Refined Levantine cane-sugar in copper confectioner pan",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 5.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_thatch := int(mids.get("thatch", 5))
	var id_sugar := int(mids.get("cane_sugar_melt", id_thatch))
	var id_char := int(mids.get("char", int(mids.get("ash", 13))))
	var id_smoke := int(mids.get("smoke", 16))
	var id_fire := int(mids.get("fire", 15))

	# Stone charcoal confectioner brazier + copper sugar-pan bowl (`iron` high-conductivity shell)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(9, 2, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 1, 4), Vector3i(7, 2, 5), 0, true)
	msim.call(&"paint_box", Vector3i(3, 3, 3), Vector3i(8, 6, 6), id_iron, true)
	msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 6, 5), 0, true)
	msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 5, 5), id_sugar, false)

	var peak_c := 20.0
	var smoke_cells := 0
	var fire_cells := 0
	var char_cells := 0
	var thermal_curve_dc: Array[int] = []

	for step_i in range(20):
		var ramp := minf(1.0, float(step_i + 1) / 10.0)
		var cur_c := 22.0 + (target_c - 22.0) * ramp
		if is_overheat and step_i >= 6:
			msim.call(&"paint_box", Vector3i(4, 1, 4), Vector3i(7, 2, 5), id_fire, false)
		for x in range(3, 9):
			for z in range(3, 7):
				msim.call(&"set_temperature", Vector3i(x, 3, z), cur_c)
				if x >= 4 and x <= 7 and (z == 4 or z == 5):
					msim.call(&"set_temperature", Vector3i(x, 4, z), cur_c)
					msim.call(&"set_temperature", Vector3i(x, 5, z), cur_c * (1.0 if is_overheat else 0.99))
		msim.call(&"step", 0.05)

		var step_max := 20.0
		var step_sm := 0
		var step_fr := 0
		var step_ch := 0
		for x in range(3, 9):
			for y in range(3, 11):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_smoke:
						step_sm += 1
					if mid == id_fire:
						step_fr += 1
					if mid == id_char:
						step_ch += 1
					if x >= 4 and x <= 7 and y >= 4 and y <= 5 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > step_max:
							step_max = tc
		if step_sm > smoke_cells:
			smoke_cells = step_sm
		if step_fr > fire_cells:
			fire_cells = step_fr
		if step_ch > char_cells:
			char_cells = step_ch
		if step_max > peak_c:
			peak_c = step_max
		thermal_curve_dc.append(int(round(step_max * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var burnt_ruin := (peak_dc >= SUBTLETY_BURN_RUIN_MIN_DC) or (is_overheat and (fire_cells > 0 or smoke_cells > 0 or char_cells > 0))
	var caramel_ok := (not burnt_ruin) and peak_dc >= SUBTLETY_CARAMEL_MIN_DC and peak_dc <= SUBTLETY_CARAMEL_MAX_DC + 25

	return {
		"ok": true,
		"hearth_mode": hmode,
		"target_temp_dc": target_temp_dc,
		"peak_temp_dc": peak_dc,
		"smoke_cells": smoke_cells,
		"fire_cells": fire_cells,
		"char_cells": char_cells,
		"caramel_ok": caramel_ok,
		"subtlety_burnt_ruin": burnt_ruin,
		"thermal_curve_dc": thermal_curve_dc,
	}


## Command 2 (`banquet_roast_or_sculpt_subtlety`):
## Executes either Great-Hall Spit-Roasting (`spit_roast_boar` / `spit_roast_venison`) or
## Confectioner's Sugar-Castle Subtlety caramelization (`sugar_castle_subtlety`) via live C++ `MatterSim`!
@warning_ignore("integer_division")
func roast_or_sculpt_subtlety(
	player_slot: int,
	hall_id: int,
	task_kind: String,
	target_temp_dc: int,
	hearth_mode: String,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not great_halls.has(hall_id):
		return {"ok": false, "error": "unknown_hall_id"}
	var tk := task_kind.strip_edges().to_lower()
	if not (tk in VALID_ROAST_TASKS):
		return {"ok": false, "error": "unknown_task_kind:%s" % task_kind}
	var hm := hearth_mode.strip_edges().to_lower()
	if not (hm in VALID_HEARTH_MODES):
		return {"ok": false, "error": "unknown_hearth_mode:%s" % hearth_mode}

	var hall: Dictionary = great_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var c_sid := int(hall["chronicle_settlement_id"])
	var fuel_cost_cp := SUGAR_PAN_CHARCOAL_CP if tk == "sugar_castle_subtlety" else HEARTH_OAK_FUEL_CP
	if int(st["coin_cp"]) < fuel_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_hearth", "required_cp": fuel_cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - fuel_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fuel_cost_cp
	vendor_sink_cp += fuel_cost_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, -fuel_cost_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# ---- Path A: Great-Hall Spit-Roasting Wild Boar / Red-Stag Venison (`180..200°C` vs `< 65°C`) ----
	if tk == "spit_roast_boar" or tk == "spit_roast_venison":
		var probe := {}
		if run_live_matter:
			probe = run_hearth_roast_matter_probe(target_temp_dc, hm)
			if not bool(probe.get("ok", false)):
				return probe
		else:
			var is_raw := hm == "underheated_hearth" or target_temp_dc < ROAST_RAW_TAINT_MAX_DC
			probe = {
				"ok": true,
				"hearth_mode": hm,
				"target_temp_dc": target_temp_dc,
				"peak_temp_dc": 480 if is_raw else 1900,
				"smoke_cells": 0 if is_raw else 4,
				"fire_cells": 0,
				"roast_done": not is_raw,
				"undercooked_taint": is_raw,
				"foodborne_illness": 1 if is_raw else 0,
				"thermal_curve_dc": [480] if is_raw else [1900],
			}

		var course_id := _alloc_id64(COURSE_ID_TAG, next_course_seq, hall_id ^ (player_slot * 49999))
		next_course_seq += 1
		var peak_dc := int(probe["peak_temp_dc"])

		if bool(probe["undercooked_taint"]) or peak_dc < ROAST_RAW_TAINT_MAX_DC:
			st["roasts_undercooked"] = int(st["roasts_undercooked"]) + 1
			var crec_bad := {
				"course_id": course_id,
				"owner_slot": player_slot,
				"hall_id": hall_id,
				"task_kind": tk,
				"hearth_mode": hm,
				"peak_temp_dc": peak_dc,
				"roast_done": false,
				"undercooked_boar_taint": true,
				"foodborne_illness": 1,
				"roast_grade_bp": 1800,
				"status": "undercooked_boar_taint",
				"tick": current_tick,
			}
			roast_courses[course_id] = crec_bad
			(st["course_ids"] as Array).append(course_id)
			var msg := "UNDERCOOKED BOAR TAINT at %s! Spit-roast peaked at only %d.%d°C (< 65°C) — raw meat risks foodborne banquet sickness!" % [
				String(hall["hall_name"]), peak_dc / 10, absi(peak_dc % 10)
			]
			_push_banquet_notice(player_slot, "event.FeastSickness", c_sid, msg, 0.90, true)
			_record_incident(player_slot, course_id, "undercooked_boar_taint", peak_dc, msg)
			_log_command(player_slot, &"banquet_roast_or_sculpt_subtlety", course_id, "TAINT undercooked_boar_taint (%d.%d°C)" % [peak_dc / 10, absi(peak_dc % 10)])
			return {
				"ok": false,
				"error": "undercooked_boar_taint",
				"status": "undercooked_boar_taint",
				"course_id": course_id,
				"peak_temp_dc": peak_dc,
				"roast_done": false,
				"undercooked_boar_taint": true,
				"foodborne_illness": 1,
				"matter_probe": probe,
				"course": crec_bad.duplicate(true),
			}

		var dist_ideal := absi(peak_dc - ROAST_GOLDEN_IDEAL_DC)
		var roast_grade_bp := clampi(9750 - dist_ideal * 3, 9200, 9900)
		var crec_ok := {
			"course_id": course_id,
			"owner_slot": player_slot,
			"hall_id": hall_id,
			"task_kind": tk,
			"hearth_mode": hm,
			"peak_temp_dc": peak_dc,
			"roast_done": true,
			"undercooked_boar_taint": false,
			"foodborne_illness": 0,
			"roast_grade_bp": roast_grade_bp,
			"status": "golden_spit_roast_done",
			"tick": current_tick,
		}
		roast_courses[course_id] = crec_ok
		(st["course_ids"] as Array).append(course_id)
		st["roasts_golden"] = int(st["roasts_golden"]) + 1
		_log_command(player_slot, &"banquet_roast_or_sculpt_subtlety", course_id,
			"Roasted %s golden at %d.%d°C (grade=%d bp, 0 illness)" % [tk, peak_dc / 10, absi(peak_dc % 10), roast_grade_bp])
		return {
			"ok": true,
			"status": "golden_spit_roast_done",
			"course_id": course_id,
			"task_kind": tk,
			"peak_temp_dc": peak_dc,
			"roast_done": true,
			"undercooked_boar_taint": false,
			"foodborne_illness": 0,
			"roast_grade_bp": roast_grade_bp,
			"matter_probe": probe,
			"course": crec_ok.duplicate(true),
		}

	# ---- Path B: Confectioner's Sculpted Sugar-Castle Subtlety (`155..170°C` vs `>= 235°C` Char!) ----
	var sprobe := {}
	if run_live_matter:
		sprobe = run_sugar_subtlety_matter_probe(target_temp_dc, hm)
		if not bool(sprobe.get("ok", false)):
			return sprobe
	else:
		var is_burn := hm == "overheated_scorch" or target_temp_dc >= SUBTLETY_BURN_RUIN_MIN_DC
		sprobe = {
			"ok": true,
			"hearth_mode": hm,
			"target_temp_dc": target_temp_dc,
			"peak_temp_dc": 2600 if is_burn else 1650,
			"smoke_cells": 6 if is_burn else 0,
			"fire_cells": 4 if is_burn else 0,
			"char_cells": 6 if is_burn else 0,
			"caramel_ok": not is_burn,
			"subtlety_burnt_ruin": is_burn,
			"thermal_curve_dc": [2600] if is_burn else [1650],
		}

	var subtlety_id := _alloc_id64(SUBTLETY_ID_TAG, next_subtlety_seq, hall_id ^ (player_slot * 8191))
	next_subtlety_seq += 1
	var speak_dc := int(sprobe["peak_temp_dc"])

	if bool(sprobe["subtlety_burnt_ruin"]) or speak_dc >= SUBTLETY_BURN_RUIN_MIN_DC:
		st["subtleties_burnt"] = int(st["subtleties_burnt"]) + 1
		var srec_bad := {
			"subtlety_id": subtlety_id,
			"owner_slot": player_slot,
			"hall_id": hall_id,
			"hearth_mode": hm,
			"peak_temp_dc": speak_dc,
			"smoke_cells": int(sprobe["smoke_cells"]),
			"fire_cells": int(sprobe["fire_cells"]),
			"char_cells": int(sprobe["char_cells"]),
			"subtlety_grade_bp": 0,
			"spectacle_bonus_bp": 0,
			"subtlety_burnt_ruin": true,
			"heraldry_blazon": "",
			"status": "subtlety_burnt_ruin",
			"tick": current_tick,
		}
		sugar_subtleties[subtlety_id] = srec_bad
		(st["subtlety_ids"] as Array).append(subtlety_id)
		var msg := "SUGAR SUBTLETY BURNT TO RUIN at %s! Copper sugar-pan overheated to %d.%d°C (>= 235°C, fire=%d smoke=%d) — acrid black charcoal!" % [
			String(hall["hall_name"]), speak_dc / 10, absi(speak_dc % 10), int(sprobe["fire_cells"]), int(sprobe["smoke_cells"])
		]
		_push_banquet_notice(player_slot, "event.FireStarted", c_sid, msg, 0.88, true)
		_record_incident(player_slot, subtlety_id, "subtlety_burnt_ruin", speak_dc, msg)
		_log_command(player_slot, &"banquet_roast_or_sculpt_subtlety", subtlety_id, "BURNT subtlety_burnt_ruin (%d.%d°C)" % [speak_dc / 10, absi(speak_dc % 10)])
		return {
			"ok": false,
			"error": "subtlety_burnt_ruin",
			"status": "subtlety_burnt_ruin",
			"subtlety_id": subtlety_id,
			"peak_temp_dc": speak_dc,
			"smoke_cells": int(sprobe["smoke_cells"]),
			"fire_cells": int(sprobe["fire_cells"]),
			"char_cells": int(sprobe["char_cells"]),
			"subtlety_grade_bp": 0,
			"spectacle_bonus_bp": 0,
			"subtlety_burnt_ruin": true,
			"matter_probe": sprobe,
			"subtlety": srec_bad.duplicate(true),
		}

	if not bool(sprobe["caramel_ok"]):
		return {
			"ok": false,
			"error": "sugar_pan_out_of_caramel_band",
			"peak_temp_dc": speak_dc,
			"matter_probe": sprobe,
		}

	var sdist := absi(speak_dc - SUBTLETY_CARAMEL_IDEAL_DC)
	var subtlety_grade_bp := clampi(9820 - sdist * 2, SUBTLETY_MIN_GRADE_BP, 9950)
	var hall_arms: Dictionary = hall.get("heraldry_arms", {})
	var blazon := String(hall_arms.get("blazon", HeraldryGenerator.format_blazon(hall_arms)))
	var srec_ok := {
		"subtlety_id": subtlety_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"hearth_mode": hm,
		"peak_temp_dc": speak_dc,
		"smoke_cells": int(sprobe["smoke_cells"]),
		"fire_cells": int(sprobe["fire_cells"]),
		"char_cells": int(sprobe["char_cells"]),
		"subtlety_grade_bp": subtlety_grade_bp,
		"spectacle_bonus_bp": SUBTLETY_SPECTACLE_BONUS_BP,
		"subtlety_burnt_ruin": false,
		"heraldry_blazon": blazon,
		"rule_of_tincture_ok": bool(hall.get("rule_of_tincture_ok", true)),
		"status": "gilded_sugar_castle_subtlety_ready",
		"tick": current_tick,
	}
	sugar_subtleties[subtlety_id] = srec_ok
	(st["subtlety_ids"] as Array).append(subtlety_id)
	st["subtleties_sculpted"] = int(st["subtleties_sculpted"]) + 1
	st["court_spectacle_bp"] = int(st["court_spectacle_bp"]) + SUBTLETY_SPECTACLE_BONUS_BP

	_push_banquet_notice(
		player_slot,
		"event.Crafted",
		c_sid,
		"GILDED HERALDIC SUGAR-CASTLE SUBTLETY SCULPTED at %s (%d.%d°C caramel -> %d bp grade, +%d bp banquet spectacle)!" % [
			String(hall["hall_name"]), speak_dc / 10, absi(speak_dc % 10), subtlety_grade_bp, SUBTLETY_SPECTACLE_BONUS_BP
		],
		0.84,
		false
	)
	_log_command(player_slot, &"banquet_roast_or_sculpt_subtlety", subtlety_id,
		"Sculpted Heraldic Sugar-Castle Subtlety at %d.%d°C (grade=%d bp, +%d bp spectacle)" % [
			speak_dc / 10, absi(speak_dc % 10), subtlety_grade_bp, SUBTLETY_SPECTACLE_BONUS_BP
		])

	return {
		"ok": true,
		"status": "gilded_sugar_castle_subtlety_ready",
		"subtlety_id": subtlety_id,
		"peak_temp_dc": speak_dc,
		"subtlety_grade_bp": subtlety_grade_bp,
		"spectacle_bonus_bp": SUBTLETY_SPECTACLE_BONUS_BP,
		"subtlety_burnt_ruin": false,
		"heraldry_blazon": blazon,
		"matter_probe": sprobe,
		"subtlety": srec_ok.duplicate(true),
	}


# ===================================================================== 4. Royal Cupbearer Bezoar & Narwhal-Horn Poison-Tasting Protocol

## Command 3 (`banquet_cupbearer_assay`):
## Runs the Royal Cupbearer Bezoar & Narwhal-Horn Poison-Tasting protocol on the Spiced Hippocras ewer!
##   - Reads live `HerbalismSim` toxin catalog (`marsh_nightshade` / `hemlock`) & foraged herb stock.
##   - If `poison_plot_active == true` AND `cupbearer_assay_active == true`:
##       * `assassin_poison_intercepted = true`, `royal_casualties = 0`, `assay_clean = true` (fresh carafe swapped!)
##       * Prosecutes conspirator in live `TrialSim` (`banquet_poison_treason`) + `500 cp` exact forfeiture + `NoticeFeed` Court Scandal!
##   - If `poison_plot_active == true` AND `cupbearer_assay_active == false` (Negative Control):
##       * **`high_table_poisoned_scandal`**, feast collapsed, `-2800 bp` dynasty standing disaster in live `NobleDynastySim`!
@warning_ignore("integer_division")
func run_cupbearer_assay(
	player_slot: int,
	hall_id: int,
	cupbearer_assay_active: bool,
	poison_plot_active: bool,
	toxin_species: String,
	suspect_slot: int = -1,
	guest_realm_id: int = 0,
	guest_house_id: int = 0
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not great_halls.has(hall_id):
		return {"ok": false, "error": "unknown_hall_id"}
	var tsp := toxin_species.strip_edges().to_lower()
	if not TOXIN_PROFILES.has(tsp):
		return {"ok": false, "error": "unknown_toxin_species:%s" % toxin_species}

	var hall: Dictionary = great_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var c_sid := int(hall["chronicle_settlement_id"])
	var tprof: Dictionary = TOXIN_PROFILES[tsp]

	# Bridge to live HerbalismSim (`game/world/botany/herbalism_sim.gd`) for real botanical alkaloid potency!
	var herbalism_bridged := false
	var alkaloid_bp := int(tprof["alkaloid_bp"])
	var toxin_latin := String(tprof["latin"])
	if poison_plot_active and herbal_sim != null:
		var hkey := String(tprof["herbalism_species"])
		if HerbalismSim.FLORA_CATALOG.has(hkey):
			var fentry: Dictionary = HerbalismSim.FLORA_CATALOG[hkey]
			alkaloid_bp = maxi(alkaloid_bp, int(fentry.get("base_potency_bps", alkaloid_bp)))
			if tsp == "marsh_nightshade":
				toxin_latin = String(fentry.get("latin_name", toxin_latin))
			herbalism_bridged = true
		for pid: int in _sorted_int_keys(herbal_sim.patches):
			var pdict: Dictionary = herbal_sim.patches[pid]
			if String(pdict.get("species_id", "")) == hkey:
				alkaloid_bp = maxi(alkaloid_bp, int(pdict.get("effective_potency_bps", alkaloid_bp)))
				herbalism_bridged = true
				break

	# Cupbearer stipend cost (only paid when Cupbearer & Assay Ewer are staffed; 0 cp drift!)
	var stipend_cp := CUPBEARER_STIPEND_CP if cupbearer_assay_active else 0
	if stipend_cp > 0:
		if int(st["coin_cp"]) < stipend_cp:
			return {"ok": false, "error": "insufficient_coin_for_cupbearer", "required_cp": stipend_cp}
		st["coin_cp"] = int(st["coin_cp"]) - stipend_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + stipend_cp
		vendor_sink_cp += stipend_cp
		_sync_ledger_coin_delta(item_ledger, player_slot, -stipend_cp)

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var assay_id := _alloc_id64(ASSAY_ID_TAG, next_assay_seq, hall_id ^ (player_slot * 32749))
	next_assay_seq += 1

	# ---- CASE A: No Poison Plot -> Clean Sealed Ewer ----
	if not poison_plot_active or tsp == "none":
		var arec_clean := {
			"assay_id": assay_id,
			"owner_slot": player_slot,
			"hall_id": hall_id,
			"cupbearer_assay_active": cupbearer_assay_active,
			"poison_plot_active": false,
			"toxin_species": "none",
			"toxin_latin": "Vinum Aromaticum",
			"alkaloid_bp": 0,
			"herbalism_bridged": herbalism_bridged,
			"assassin_poison_intercepted": false,
			"high_table_poisoned_scandal": false,
			"assay_clean": true,
			"royal_casualties": 0,
			"forfeiture_cp": 0,
			"trial_verdict": "",
			"verdict": "EWER_PURE_SEALED",
			"tick": current_tick,
		}
		cupbearer_assays[assay_id] = arec_clean
		(st["assay_ids"] as Array).append(assay_id)
		_log_command(player_slot, &"banquet_cupbearer_assay", assay_id, "Ewer assayed clean (0 toxins, 0 casualties)")
		return {
			"ok": true,
			"status": "ewer_pure_sealed",
			"assay_id": assay_id,
			"assay_clean": true,
			"assassin_poison_intercepted": false,
			"high_table_poisoned_scandal": false,
			"royal_casualties": 0,
			"assay": arec_clean.duplicate(true),
		}

	# ---- CASE B: Assassination Plot Active + Royal Cupbearer Active -> INTERCEPTED & PROSECUTED! ----
	if cupbearer_assay_active:
		var eff_suspect := suspect_slot if is_valid_slot(suspect_slot) else player_slot
		var forfeiture_paid_cp := 0
		if slots.has(eff_suspect):
			var sus_st: Dictionary = slots[eff_suspect]
			forfeiture_paid_cp = mini(int(sus_st["coin_cp"]), POISON_TREASON_FORFEITURE_CP)
			sus_st["coin_cp"] = int(sus_st["coin_cp"]) - forfeiture_paid_cp
			sus_st["treason_forfeitures_paid_cp"] = int(sus_st["treason_forfeitures_paid_cp"]) + forfeiture_paid_cp
			crown_forfeiture_cp += forfeiture_paid_cp
			_sync_ledger_coin_delta(item_ledger, eff_suspect, -forfeiture_paid_cp)
		else:
			# Rival NPC conspirator forfeits estate bond directly into Crown Forfeiture? Keep 0-drift exact:
			# when suspect is a registered slot, exact coin moves from suspect_slot -> crown_forfeiture_cp;
			# if suspect is not a slot, charge conspirator bond onto player_slot only if specified.
			forfeiture_paid_cp = 0

		# Live TrialSim High-Treason Prosecution (`banquet_poison_treason` + 500 cp forfeiture!)
		var trial_verdict := ""
		var trial_crime_id := 0
		var trial_fine_cp := POISON_TREASON_FORFEITURE_CP
		if trial_sim != null:
			trial_sim.ensure_slot(eff_suspect, maxi(POISON_TREASON_FORFEITURE_CP * 2, 1200), 10)
			var cr := trial_sim.record_crime(eff_suspect, {
				"deed_kind": "Poisoning",
				"subtype": "banquet_poison_treason",
				"faction_id": "crown_watch",
				"hops": 0,
				"confidence": 255,
				"bounty_delta": POISON_TREASON_FORFEITURE_CP,
				"fine_cp": POISON_TREASON_FORFEITURE_CP,
				"witness_ids": [801, 802, 803],
				"tick": current_tick,
				"traced": true,
			})
			if bool(cr.get("ok", false)):
				trial_crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
				var bt := trial_sim.begin_trial(
					eff_suspect,
					"crown_watch",
					{"judge_id": 8901, "name": "Lord High Steward of the Royal Household", "culture_id": "imperial", "honest": 90, "cruel": 25, "greedy": 0, "lawful": 95},
					[
						{"witness_id": 801, "name": "Royal Cupbearer", "hops": 0, "confidence": 255, "distortion": 0, "credibility": 1.4},
						{"witness_id": 802, "name": "Master of the Ewery", "hops": 0, "confidence": 245, "distortion": 0, "credibility": 1.3},
					],
					[{"item_id": "bezoar_ewer_%d" % assay_id, "label": "Tainted Hippocras Ewer & Blackened Silver Assay Spoon (%s)" % toxin_latin, "weight": 28.0}],
					"arrested",
					current_tick
				)
				if bool(bt.get("ok", false)):
					trial_sim.submit_defense(eff_suspect, "plead_guilty", {})
					var rv := trial_sim.resolve_trial(eff_suspect)
					if bool(rv.get("ok", false)):
						var dk: Dictionary = rv.get("docket", {})
						trial_verdict = String(dk.get("verdict", "fined"))
						trial_fine_cp = int(dk.get("fine_due_cp", POISON_TREASON_FORFEITURE_CP))

		st["poisons_intercepted"] = int(st["poisons_intercepted"]) + 1
		hall["poisons_intercepted"] = int(hall["poisons_intercepted"]) + 1

		var arec_int := {
			"assay_id": assay_id,
			"owner_slot": player_slot,
			"hall_id": hall_id,
			"suspect_slot": eff_suspect,
			"cupbearer_assay_active": true,
			"poison_plot_active": true,
			"toxin_species": tsp,
			"toxin_label": String(tprof["label"]),
			"toxin_latin": toxin_latin,
			"alkaloid_bp": alkaloid_bp,
			"bezoar_reaction": String(tprof["bezoar_reaction"]),
			"herbalism_bridged": herbalism_bridged,
			"assassin_poison_intercepted": true,
			"high_table_poisoned_scandal": false,
			"assay_clean": true,
			"royal_casualties": 0,
			"forfeiture_assessed_cp": POISON_TREASON_FORFEITURE_CP,
			"forfeiture_paid_cp": forfeiture_paid_cp,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"trial_fine_cp": trial_fine_cp,
			"verdict": "ASSASSIN_POISON_INTERCEPTED",
			"tick": current_tick,
		}
		cupbearer_assays[assay_id] = arec_int
		(st["assay_ids"] as Array).append(assay_id)

		var msg := "COURT SCANDAL — ASSASSIN POISON INTERCEPTED at %s! Royal Cupbearer detected %s (%s, %d bp alkaloid) via gilded bezoar & narwhal-horn assay — 0 royal casualties; conspirator prosecuted for banquet_poison_treason (%d cp forfeiture)!" % [
			String(hall["hall_name"]), String(tprof["label"]), toxin_latin, alkaloid_bp, POISON_TREASON_FORFEITURE_CP
		]
		_push_banquet_notice(player_slot, "deed.Accuse", c_sid, msg, 0.98, true)
		_push_banquet_notice(player_slot, "event.BountyPosted", c_sid, msg, 0.94, true)
		if eff_suspect != player_slot and notice_feed != null and notice_feed.has_slot(eff_suspect):
			_push_banquet_notice(eff_suspect, "deed.Accuse", c_sid, msg, 0.98, true)
		_record_incident(player_slot, assay_id, "assassin_poison_intercepted", alkaloid_bp, msg)
		_log_command(player_slot, &"banquet_cupbearer_assay", assay_id,
			"INTERCEPTED %s poison plot (0 casualties, banquet_poison_treason, forfeiture=%d cp)" % [tsp, forfeiture_paid_cp])

		return {
			"ok": true,
			"status": "assassin_poison_intercepted",
			"assay_id": assay_id,
			"assassin_poison_intercepted": true,
			"high_table_poisoned_scandal": false,
			"assay_clean": true,
			"royal_casualties": 0,
			"toxin_species": tsp,
			"toxin_latin": toxin_latin,
			"alkaloid_bp": alkaloid_bp,
			"herbalism_bridged": herbalism_bridged,
			"forfeiture_assessed_cp": POISON_TREASON_FORFEITURE_CP,
			"forfeiture_paid_cp": forfeiture_paid_cp,
			"trial_crime_id": trial_crime_id,
			"trial_verdict": trial_verdict,
			"trial_subtype": "banquet_poison_treason",
			"assay": arec_int.duplicate(true),
		}

	# ---- CASE C (NEGATIVE CONTROL): Skipped Cupbearer Tasting -> HIGH TABLE POISONED SCANDAL (-2800 bp)! ----
	st["high_table_poisonings"] = int(st["high_table_poisonings"]) + 1
	st["banquets_collapsed"] = int(st["banquets_collapsed"]) + 1

	var dynasty_penalty_applied_bp := 0
	var realm_homage_before := 0
	var realm_homage_after := 0
	var house_prestige_before := 0
	var house_prestige_after := 0
	if dynasty_sim != null:
		var target_rid := guest_realm_id
		if target_rid == 0 or not dynasty_sim.realms.has(target_rid):
			var rkeys := _sorted_int_keys(dynasty_sim.realms)
			if not rkeys.is_empty():
				target_rid = rkeys[0]
		if target_rid != 0 and dynasty_sim.realms.has(target_rid):
			var rrec: Dictionary = dynasty_sim.realms[target_rid]
			realm_homage_before = int(rrec["homage_bp"])
			rrec["homage_bp"] = maxi(0, realm_homage_before - HIGH_TABLE_POISON_DISASTER_BP)
			realm_homage_after = int(rrec["homage_bp"])
			dynasty_penalty_applied_bp = realm_homage_after - realm_homage_before
			var target_hid := guest_house_id if (guest_house_id != 0 and dynasty_sim.houses.has(guest_house_id)) else int(rrec.get("ruling_house_id", 0))
			if target_hid != 0 and dynasty_sim.houses.has(target_hid):
				var hrec: Dictionary = dynasty_sim.houses[target_hid]
				house_prestige_before = int(hrec["prestige_bp"])
				hrec["prestige_bp"] = maxi(0, house_prestige_before - HIGH_TABLE_POISON_DISASTER_BP)
				house_prestige_after = int(hrec["prestige_bp"])

	var arec_cat := {
		"assay_id": assay_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"cupbearer_assay_active": false,
		"poison_plot_active": true,
		"toxin_species": tsp,
		"toxin_label": String(tprof["label"]),
		"toxin_latin": toxin_latin,
		"alkaloid_bp": alkaloid_bp,
		"herbalism_bridged": herbalism_bridged,
		"assassin_poison_intercepted": false,
		"high_table_poisoned_scandal": true,
		"feast_collapsed": true,
		"assay_clean": false,
		"royal_casualties": 2,
		"dynasty_standing_delta_bp": -HIGH_TABLE_POISON_DISASTER_BP,
		"realm_homage_before_bp": realm_homage_before,
		"realm_homage_after_bp": realm_homage_after,
		"house_prestige_before_bp": house_prestige_before,
		"house_prestige_after_bp": house_prestige_after,
		"verdict": "HIGH_TABLE_POISONED_SCANDAL",
		"tick": current_tick,
	}
	cupbearer_assays[assay_id] = arec_cat
	(st["assay_ids"] as Array).append(assay_id)

	var cmsg := "HIGH TABLE POISONED SCANDAL at %s! Cupbearer tasting was skipped — %s (%s) reached the sovereign's goblet (-%d bp dynasty disaster & banquet collapsed)!" % [
		String(hall["hall_name"]), String(tprof["label"]), toxin_latin, HIGH_TABLE_POISON_DISASTER_BP
	]
	_push_banquet_notice(player_slot, "event.FeastSickness", c_sid, cmsg, 1.0, true)
	_push_banquet_notice(player_slot, "event.ThreatEscalated", c_sid, cmsg, 0.98, true)
	_record_incident(player_slot, assay_id, "high_table_poisoned_scandal", -HIGH_TABLE_POISON_DISASTER_BP, cmsg)
	_log_command(player_slot, &"banquet_cupbearer_assay", assay_id,
		"CATASTROPHE high_table_poisoned_scandal (-%d bp dynasty disaster, feast collapsed)" % HIGH_TABLE_POISON_DISASTER_BP)

	return {
		"ok": false,
		"error": "high_table_poisoned_scandal",
		"status": "high_table_poisoned_scandal",
		"assay_id": assay_id,
		"assassin_poison_intercepted": false,
		"high_table_poisoned_scandal": true,
		"feast_collapsed": true,
		"assay_clean": false,
		"royal_casualties": 2,
		"dynasty_standing_delta_bp": -HIGH_TABLE_POISON_DISASTER_BP,
		"dynasty_penalty_applied_bp": dynasty_penalty_applied_bp,
		"realm_homage_before_bp": realm_homage_before,
		"realm_homage_after_bp": realm_homage_after,
		"house_prestige_before_bp": house_prestige_before,
		"house_prestige_after_bp": house_prestige_after,
		"assay": arec_cat.duplicate(true),
	}


# ===================================================================== 5. 3-Remove Diplomatic Peace Banquet & Promoted $i64 ItemLedger Trophies

## Command 4 (`banquet_host_peace_feast`):
## Hosts a full 3-Remove Medieval Diplomatic Peace Banquet paired with Grand Cru wine, intact
## gilded Sugar-Castle Subtlety, and clean Cupbearer assay!
##   - Lifts live `NobleDynastySim` truce/alliance standing by **`+2600 bp`**!
##   - Lifts live `ChivalricOrderSim` courtly knightly renown by **`+900 bp`**!
##   - Mints 3 promoted `$i64` `ItemLedger` Trophies:
##       1. **Gilded Silver Nef Salt-Cellar**
##       2. **Royal Spicery Guild Charter**
##       3. **Illuminated Feast Menu Scroll**
##   - Exact `0 cp` accounting drift across all slots, Spicery Guild Treasury, Crown Forfeiture & Vendor Sinks!
@warning_ignore("integer_division")
func host_peace_feast(
	player_slot: int,
	hall_id: int,
	guest_realm_id: int,
	guest_house_id: int,
	course_id: int,
	subtlety_id: int,
	assay_id: int,
	spicery_lot_id: int = 0,
	knight_slot: int = -1
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not great_halls.has(hall_id):
		return {"ok": false, "error": "unknown_hall_id"}
	if not roast_courses.has(course_id):
		return {"ok": false, "error": "unknown_course_id"}
	if not sugar_subtleties.has(subtlety_id):
		return {"ok": false, "error": "unknown_subtlety_id"}
	if not cupbearer_assays.has(assay_id):
		return {"ok": false, "error": "unknown_assay_id"}

	var course: Dictionary = roast_courses[course_id]
	var subtlety: Dictionary = sugar_subtleties[subtlety_id]
	var assay: Dictionary = cupbearer_assays[assay_id]

	# Strict 2P Co-op per-slot ownership enforcement!
	if int(course["owner_slot"]) != player_slot:
		return {"ok": false, "error": "course_not_owned_by_slot", "owner_slot": int(course["owner_slot"])}
	if int(subtlety["owner_slot"]) != player_slot:
		return {"ok": false, "error": "subtlety_not_owned_by_slot", "owner_slot": int(subtlety["owner_slot"])}
	if int(assay["owner_slot"]) != player_slot:
		return {"ok": false, "error": "assay_not_owned_by_slot", "owner_slot": int(assay["owner_slot"])}

	# Reject tainted roasts, charred subtleties, or un-assayed poisoned goblets!
	if not bool(course["roast_done"]) or bool(course["undercooked_boar_taint"]):
		return {"ok": false, "error": "undercooked_boar_taint_rejected", "course_id": course_id}
	if bool(subtlety["subtlety_burnt_ruin"]) or int(subtlety["subtlety_grade_bp"]) < SUBTLETY_MIN_GRADE_BP:
		return {"ok": false, "error": "burnt_subtlety_rejected", "subtlety_id": subtlety_id}
	if bool(assay["high_table_poisoned_scandal"]) or not bool(assay["assay_clean"]):
		return {"ok": false, "error": "high_table_poisoned_scandal", "assay_id": assay_id}

	# Verify optional spicery lot ownership & purity (if passed or resolve slot's latest certified lot)
	var eff_lot_id := spicery_lot_id
	var st: Dictionary = slots[player_slot]
	if eff_lot_id == 0:
		var s_lots: Array = st["spicery_lot_ids"]
		for i in range(s_lots.size() - 1, -1, -1):
			var lid := int(s_lots[i])
			if spicery_lots.has(lid) and not bool((spicery_lots[lid] as Dictionary)["seized"]):
				eff_lot_id = lid
				break
	var wine_label := "Grand Cru Burgundy & Spiced Hippocras"
	var wine_bouquet_bp := 12000
	if eff_lot_id != 0 and spicery_lots.has(eff_lot_id):
		var lot: Dictionary = spicery_lots[eff_lot_id]
		if int(lot["owner_slot"]) != player_slot:
			return {"ok": false, "error": "spicery_lot_not_owned_by_slot"}
		if bool(lot["seized"]):
			return {"ok": false, "error": "seized_adulterated_spices_rejected"}
		wine_label = String(lot["wine_vintage_label"])
		wine_bouquet_bp = int(lot["wine_bouquet_bp"])

	var hall: Dictionary = great_halls[hall_id]
	var c_sid := int(hall["chronicle_settlement_id"])

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# ---- Live NobleDynastySim Diplomatic Peace Standing Uplift (`+2600 bp`!) ----
	var dynasty_bridged := false
	var target_rid := guest_realm_id
	var target_hid := guest_house_id
	var guest_realm_name := String(hall["realm_name"])
	var guest_house_name := "House Valenmere"
	var realm_homage_before := 0
	var realm_homage_after := 0
	var house_prestige_before := 0
	var house_prestige_after := 0
	if dynasty_sim != null and not dynasty_sim.realms.is_empty():
		if target_rid == 0 or not dynasty_sim.realms.has(target_rid):
			target_rid = _sorted_int_keys(dynasty_sim.realms)[0]
		var rrec: Dictionary = dynasty_sim.realms[target_rid]
		guest_realm_name = String(rrec.get("name", guest_realm_name))
		realm_homage_before = int(rrec["homage_bp"])
		rrec["homage_bp"] = mini(BPS_MAX, realm_homage_before + PEACE_DYNASTY_UPLIFT_BP)
		rrec["peace_truce_standing_bp"] = int(rrec.get("peace_truce_standing_bp", 0)) + PEACE_DYNASTY_UPLIFT_BP
		realm_homage_after = int(rrec["homage_bp"])

		if target_hid == 0 or not dynasty_sim.houses.has(target_hid):
			target_hid = int(rrec.get("ruling_house_id", 0))
		if target_hid != 0 and dynasty_sim.houses.has(target_hid):
			var hrec: Dictionary = dynasty_sim.houses[target_hid]
			guest_house_name = String(hrec.get("name", guest_house_name))
			house_prestige_before = int(hrec["prestige_bp"])
			hrec["prestige_bp"] = mini(BPS_MAX, house_prestige_before + PEACE_DYNASTY_UPLIFT_BP)
			hrec["alliance_standing_bp"] = int(hrec.get("alliance_standing_bp", 0)) + PEACE_DYNASTY_UPLIFT_BP
			house_prestige_after = int(hrec["prestige_bp"])
		dynasty_bridged = true

	# ---- Live ChivalricOrderSim Courtly Knightly Renown Uplift (`+900 bp`!) ----
	var chivalry_bridged := false
	var eff_kslot := knight_slot if is_valid_slot(knight_slot) else player_slot
	var knight_honor_before := 0
	var knight_honor_after := 0
	if chivalry_sim != null and chivalry_sim.has_slot(eff_kslot):
		var kst: Dictionary = chivalry_sim.slots[eff_kslot]
		knight_honor_before = int(kst["honor_bp"])
		kst["honor_bp"] = mini(ChivalricOrderSim.MAX_HONOR_BP, knight_honor_before + PEACE_CHIVALRY_UPLIFT_BP)
		knight_honor_after = int(kst["honor_bp"])
		chivalry_bridged = true

	# ---- Exact Copper-Pence Royal Patronage & Guild Excise (`0 cp` drift!) ----
	var spectacle_bp := int(subtlety["spectacle_bonus_bp"]) + int(course["roast_grade_bp"]) / 10
	var gross_cp := (ROYAL_FEAST_PATRONAGE_BASE_CP * int(hall["price_index_bp"])) / BPS_MAX
	if bool(assay["assassin_poison_intercepted"]):
		gross_cp += 240  # Sovereign gratitude bonus for thwarting high-table assassination!
	var excise_cp := (gross_cp * int(hall["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["guild_excise_paid_cp"] = int(st["guild_excise_paid_cp"]) + excise_cp
	guild_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(item_ledger, player_slot, net_cp)

	var feast_id := _alloc_id64(FEAST_ID_TAG, next_feast_seq, hall_id ^ target_rid ^ (player_slot * 104729))
	next_feast_seq += 1

	# ---- Mint All 3 Promoted `$i64` `ItemLedger` Banquet Trophies! ----
	var setl_name := String(hall["settlement_name"])
	var nef_iid := _mint_promoted_banquet_item(
		item_ledger,
		player_slot,
		"gilded_silver_nef_salt_cellar",
		"Gilded Silver Nef Salt-Cellar — %s (%s)" % [guest_realm_name, setl_name],
		{
			"feast_id_hex": RealmRng.to_hex64(feast_id),
			"hall_name": String(hall["hall_name"]),
			"guest_realm": guest_realm_name,
			"guest_house": guest_house_name,
			"dynasty_uplift_bp": PEACE_DYNASTY_UPLIFT_BP,
			"chivalry_uplift_bp": PEACE_CHIVALRY_UPLIFT_BP,
			"quality": 250,
			"purity": 0.99,
			"durability_hits": 480,
			"tags": ["royal_banquet", "silver_nef", "salt_cellar", "diplomatic_trophy", "high_table"],
			"uses": ["high_table_centerpiece", "dynastic_heirloom", "peace_treaty_pledge"],
			"doc": "Gilded ship-shaped Silver Nef salt-cellar cast for the 3-Remove Peace Banquet of %s (+%d bp truce standing)." % [guest_realm_name, PEACE_DYNASTY_UPLIFT_BP],
			"value": float(gross_cp),
		},
		"diplomatic_peace_banquet_nef",
		setl_name,
		4.2,
		3.6
	)
	var charter_iid := _mint_promoted_banquet_item(
		item_ledger,
		player_slot,
		"royal_spicery_guild_charter",
		"Royal Spicery Guild Charter — %s (Pure Levant Seal)" % setl_name,
		{
			"feast_id_hex": RealmRng.to_hex64(feast_id),
			"spices": LEVANTINE_SPICES.duplicate(),
			"purity_certified": true,
			"quality": 246,
			"purity": 0.985,
			"durability_hits": 440,
			"tags": ["royal_banquet", "spicery_guild", "royal_charter", "levant_spices"],
			"uses": ["guild_monopoly", "saffron_assay_warrant", "customs_privilege"],
			"doc": "Wax-sealed Royal Spicery Guild Charter granting saffron, clove, nutmeg, cinnamon & cane-sugar purveyance at %s." % setl_name,
			"value": float(gross_cp / 2),
		},
		"royal_spicery_charter_sealed",
		setl_name,
		0.8,
		0.7
	)
	var menu_iid := _mint_promoted_banquet_item(
		item_ledger,
		player_slot,
		"illuminated_feast_menu_scroll",
		"Illuminated Feast Menu Scroll — 3-Remove Peace Banquet of %s" % guest_realm_name,
		{
			"feast_id_hex": RealmRng.to_hex64(feast_id),
			"remove_1": "Spiced Hanseatic Herring Pies & %s" % wine_label,
			"remove_2": "Spit-Roasted Golden Wild Boar & Red-Stag Venison (%d.%d°C)" % [int(course["peak_temp_dc"]) / 10, absi(int(course["peak_temp_dc"]) % 10)],
			"remove_3": "Heraldic Sugar-Castle Subtlety (%d.%d°C, grade %d bp, +%d bp spectacle)" % [
				int(subtlety["peak_temp_dc"]) / 10, absi(int(subtlety["peak_temp_dc"]) % 10),
				int(subtlety["subtlety_grade_bp"]), int(subtlety["spectacle_bonus_bp"])
			],
			"wine_bouquet_bp": wine_bouquet_bp,
			"heraldry_blazon": String(subtlety["heraldry_blazon"]),
			"quality": 244,
			"purity": 0.98,
			"durability_hits": 420,
			"tags": ["royal_banquet", "illuminated_scroll", "feast_menu", "sugar_subtlety"],
			"uses": ["court_chronicle", "diplomatic_archive", "culinary_masterwork"],
			"doc": "Gold-leaf illuminated 3-Remove banquet roll commemorating the Royal Peace Feast of %s." % guest_realm_name,
			"value": float(gross_cp / 3),
		},
		"illuminated_banquet_menu_scroll",
		setl_name,
		0.4,
		0.5
	)

	var minted_ids: Array[int] = []
	for iid: int in [nef_iid, charter_iid, menu_iid]:
		if iid != 0:
			minted_ids.append(iid)
			(st["promoted_ledger_ids"] as Array).append(iid)

	var frec := {
		"feast_id": feast_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"hall_name": String(hall["hall_name"]),
		"guest_realm_id": target_rid,
		"guest_realm_name": guest_realm_name,
		"guest_house_id": target_hid,
		"guest_house_name": guest_house_name,
		"course_id": course_id,
		"subtlety_id": subtlety_id,
		"assay_id": assay_id,
		"spicery_lot_id": eff_lot_id,
		"removes_served": 3,
		"wine_vintage_label": wine_label,
		"roast_temp_dc": int(course["peak_temp_dc"]),
		"subtlety_temp_dc": int(subtlety["peak_temp_dc"]),
		"subtlety_grade_bp": int(subtlety["subtlety_grade_bp"]),
		"spectacle_bp": spectacle_bp,
		"poison_intercepted": bool(assay["assassin_poison_intercepted"]),
		"royal_casualties": 0,
		"dynasty_bridged": dynasty_bridged,
		"dynasty_uplift_bp": PEACE_DYNASTY_UPLIFT_BP,
		"realm_homage_before_bp": realm_homage_before,
		"realm_homage_after_bp": realm_homage_after,
		"house_prestige_before_bp": house_prestige_before,
		"house_prestige_after_bp": house_prestige_after,
		"chivalry_bridged": chivalry_bridged,
		"chivalry_uplift_bp": PEACE_CHIVALRY_UPLIFT_BP,
		"knight_honor_before_bp": knight_honor_before,
		"knight_honor_after_bp": knight_honor_after,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"nef_item_id": nef_iid,
		"charter_item_id": charter_iid,
		"menu_scroll_item_id": menu_iid,
		"promoted_item_ids": minted_ids,
		"status": "peace_banquet_triumph",
		"tick": current_tick,
	}
	banquets[feast_id] = frec
	(st["feast_ids"] as Array).append(feast_id)
	st["banquets_completed"] = int(st["banquets_completed"]) + 1
	st["dynasty_uplift_total_bp"] = int(st["dynasty_uplift_total_bp"]) + PEACE_DYNASTY_UPLIFT_BP
	st["chivalry_uplift_total_bp"] = int(st["chivalry_uplift_total_bp"]) + PEACE_CHIVALRY_UPLIFT_BP
	st["spicery_standing"] = int(st["spicery_standing"]) + 75
	hall["banquets_hosted"] = int(hall["banquets_hosted"]) + 1

	_push_banquet_notice(
		player_slot,
		"event.Promoted",
		c_sid,
		"DIPLOMATIC PEACE BANQUET TRIUMPH at %s! 3-Remove Royal Feast with %s lifted %s truce standing +%d bp & knightly renown +%d bp (+%d cp net)!" % [
			String(hall["hall_name"]), guest_house_name, guest_realm_name, PEACE_DYNASTY_UPLIFT_BP, PEACE_CHIVALRY_UPLIFT_BP, net_cp
		],
		0.92,
		true
	)
	_log_command(player_slot, &"banquet_host_peace_feast", feast_id,
		"Hosted 3-Remove Peace Banquet for %s (+%d bp dynasty, +%d bp chivalry, +%d cp net, 3 $i64 trophies)" % [
			guest_realm_name, PEACE_DYNASTY_UPLIFT_BP, PEACE_CHIVALRY_UPLIFT_BP, net_cp
		])

	return {
		"ok": true,
		"status": "peace_banquet_triumph",
		"feast_id": feast_id,
		"removes_served": 3,
		"guest_realm_name": guest_realm_name,
		"guest_house_name": guest_house_name,
		"dynasty_bridged": dynasty_bridged,
		"dynasty_uplift_bp": PEACE_DYNASTY_UPLIFT_BP,
		"realm_homage_before_bp": realm_homage_before,
		"realm_homage_after_bp": realm_homage_after,
		"house_prestige_before_bp": house_prestige_before,
		"house_prestige_after_bp": house_prestige_after,
		"chivalry_bridged": chivalry_bridged,
		"chivalry_uplift_bp": PEACE_CHIVALRY_UPLIFT_BP,
		"knight_honor_before_bp": knight_honor_before,
		"knight_honor_after_bp": knight_honor_after,
		"gross_revenue_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_revenue_cp": net_cp,
		"nef_item_id": nef_iid,
		"charter_item_id": charter_iid,
		"menu_scroll_item_id": menu_iid,
		"promoted_item_ids": minted_ids,
		"feast": frec.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_banquet_item(
	ledger: ItemLedger,
	slot_id: int,
	item_kind: String,
	disp_name: String,
	row: Dictionary,
	promotion_reason: String,
	origin_place: String,
	weight_kg: float,
	volume_l: float
) -> int:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = ledger.slot_state(slot_id)
	var item_id := ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, item_kind, full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": weight_kg,
		"volume_l": volume_l,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": origin_place,
	})
	item.promote(promotion_reason, tick_now, current_year, int(sl["person_id"]), String(sl["name"]), origin_place)
	if not (item.craft_profile.get("stats") is Dictionary):
		item.craft_profile["stats"] = {}
	(item.craft_profile["stats"] as Dictionary)["quality"] = int(row.get("quality", 245))
	if not (item.craft_profile.get("property_table") is Dictionary):
		item.craft_profile["property_table"] = {}
	(item.craft_profile["property_table"] as Dictionary)["purity"] = float(row.get("purity", 0.985))
	var dur_h := int(row.get("durability_hits", 440))
	item.condition["durability_hits"] = dur_h
	item.condition["max_durability_hits"] = dur_h
	item.condition["state"] = "sound"
	(ldst["items"] as Dictionary)[item_id] = item
	ledger._track_promotion(ldst, item_id)
	ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_banquet_notice(
	player_slot: int,
	kind: String,
	settlement_id: int,
	text: String,
	importance: float,
	immediate_toast: bool
) -> Dictionary:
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


func _record_incident(player_slot: int, ref_id: int, kind: String, metric: int, summary: String) -> void:
	incident_log.append({
		"seq": incident_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"ref_id": ref_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, ref_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"ref_id": ref_id,
		"summary": summary,
	})


# ===================================================================== 6. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


func _pack_id_table(tbl: Dictionary) -> Dictionary:
	var out := {}
	for k: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(k)] = (tbl[k] as Dictionary).duplicate(true)
	return out


func export_state_dict() -> Dictionary:
	var sl_out := {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_hall_seq": next_hall_seq,
		"next_spicery_seq": next_spicery_seq,
		"next_course_seq": next_course_seq,
		"next_subtlety_seq": next_subtlety_seq,
		"next_assay_seq": next_assay_seq,
		"next_feast_seq": next_feast_seq,
		"next_audit_seq": next_audit_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"crown_forfeiture_cp": crown_forfeiture_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"hall_order": hall_order.duplicate(),
		"chronicle_realms": chronicle_realms.duplicate(true),
		"great_halls": _pack_id_table(great_halls),
		"spicery_lots": _pack_id_table(spicery_lots),
		"roast_courses": _pack_id_table(roast_courses),
		"sugar_subtleties": _pack_id_table(sugar_subtleties),
		"cupbearer_assays": _pack_id_table(cupbearer_assays),
		"banquets": _pack_id_table(banquets),
		"spicery_audits": _pack_id_table(spicery_audits),
		"slots": sl_out,
		"incident_log": incident_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var tables_spec := [
		["great_halls", "hall_id"],
		["spicery_lots", "spicery_lot_id"],
		["roast_courses", "course_id"],
		["sugar_subtleties", "subtlety_id"],
		["cupbearer_assays", "assay_id"],
		["banquets", "feast_id"],
		["spicery_audits", "audit_id"],
	]
	var parsed_tables := {}
	for row: Array in tables_spec:
		var tname := String(row[0])
		var id_field := String(row[1])
		var raw_t: Variant = snap.get(tname, {})
		if not (raw_t is Dictionary):
			return {"ok": false, "error": "corrupt_table:%s" % tname}
		var out_t := {}
		for hk: String in _sorted_str_keys(raw_t as Dictionary):
			var rv: Variant = (raw_t as Dictionary)[hk]
			if not (rv is Dictionary):
				return {"ok": false, "error": "corrupt_entry:%s:%s" % [tname, hk]}
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			var rid := int(rd.get(id_field, 0))
			if RealmRng.to_hex64(rid) != hk:
				return {"ok": false, "error": "id_key_mismatch:%s:%s" % [tname, hk]}
			out_t[rid] = rd
		parsed_tables[tname] = out_t

	var new_slots := {}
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
	current_day = int(snap.get("current_day", 1))
	next_hall_seq = int(snap.get("next_hall_seq", 1))
	next_spicery_seq = int(snap.get("next_spicery_seq", 1))
	next_course_seq = int(snap.get("next_course_seq", 1))
	next_subtlety_seq = int(snap.get("next_subtlety_seq", 1))
	next_assay_seq = int(snap.get("next_assay_seq", 1))
	next_feast_seq = int(snap.get("next_feast_seq", 1))
	next_audit_seq = int(snap.get("next_audit_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	crown_forfeiture_cp = int(snap.get("crown_forfeiture_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	hall_order.clear()
	for hv in (snap.get("hall_order", []) as Array):
		hall_order.append(int(hv))

	chronicle_realms.clear()
	for rv in (snap.get("chronicle_realms", []) as Array):
		if rv is Dictionary:
			chronicle_realms.append((rv as Dictionary).duplicate(true))

	great_halls = parsed_tables["great_halls"]
	spicery_lots = parsed_tables["spicery_lots"]
	roast_courses = parsed_tables["roast_courses"]
	sugar_subtleties = parsed_tables["sugar_subtleties"]
	cupbearer_assays = parsed_tables["cupbearer_assays"]
	banquets = parsed_tables["banquets"]
	spicery_audits = parsed_tables["spicery_audits"]
	slots = new_slots

	incident_log.clear()
	for iv in (snap.get("incident_log", []) as Array):
		if iv is Dictionary:
			incident_log.append((iv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs RoyalBanquetSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot banquet ledgers + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "royal_banquets_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("royal_banquets_v1"),
		"game_build": "realmgdx-royal-banquets-1",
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
			"format": "realm-royal-banquets-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into RoyalBanquetSim (+ optional ItemLedger).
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
		return {"ok": false, "code": "missing_shared_section", "error": "ECON shared section 255 missing", "sim": null}

	var sim := RoyalBanquetSim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed")), "sim": null}

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res: Dictionary = target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res.get("ok", false)):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res.get("error", "ldgr_failed")), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
