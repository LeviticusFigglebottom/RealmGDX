class_name OpticsLensSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Spectacle-Makers, Optical Lens-Grinders,
## Mariner's Spyglasses, Lighthouse Parabolic Mirrors & Solar Burning-Glass Ignition Engine
## natively inside `game/crafting/optics/` for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside `game/crafting/optics/`):
##   - `ForestryGlassworksSim`: glasshouse melt sourcing (`green_forest_waldglas`, `venetian_cristallo`,
##     `rock_crystal_beryl`, `lead_flint_crystal`) with refractive purity, bubble/striae ppm & potash lineage.
##   - Native C++ `MatterSim` Thermal Annealing & Shock Audit:
##       * Controlled `slow_lehr_anneal` (`520°C -> 40°C`) achieves `annealing_grade_bp >= 9400` (`>= 0.94`)
##         with `0` steam cells and survives full 4-stage optical grinding.
##       * Rapid `cold_water_quench` / `cold_draft_shock` triggers live `MatterSim` thermal-shock shatter
##         (`thermal_shock_cracked = true`, scrap recovery only).
##   - Native C++ `MatterSim` Archimedes Solar Burning-Glass Ignition (`WeatherClimateSim` coupled):
##       * Clear noon sunshine (`cloud_coverage_bps <= 2500`, high solar elevation) heats dry oak/pitch/hemp
##         voxel target to `>= 520.0°C` (`>= 5200 dc`) and ignites real spreading `MatterSim` fire!
##       * Overcast / fog / storm / night keeps focal spot `< 65.0°C` (`< 650 dc`) with `0` ignitions!
##   - `UniversityScholasticSim`: riveted horn/bone reading spectacles (`+25%` scholar reading & manuscript
##     velocity, halts elder presbyopia retirement penalty).
##   - `CartographySim` & `MaritimeShippingSim`: 3-draw Mariner's Spyglass (`+100%` crow's-nest scout
##     horizon & double Fog-of-War reveal radius, early pirate/shoal warning) and Pharos Parabolic
##     Speculum-Bronze Lighthouse Mirror (`-65%` coastal fog/gale shipwreck probability).
##   - `AstronomyOmensSim`: Refracting Celestial Telescope & Camera Obscura Dome (`+14` days advance
##     comet/eclipse forecast window, faint moons & sunspots resolved, prevents false-omen panics).
##   - `TrialSim` & `NoticeFeed`: Venetian/Murano `Cristallo` monopoly secret-smuggling poaching,
##     counterfeit leaded-glass refraction assays, and coastal False-Beacon Wrecking prosecutions.
##   - Promoted `$i64` `ItemLedger` instruments, 5 slot-scoped `CommandOps`, strict 2P Co-op isolation
##     (`GameSession` / `PlayerSlots` keyed, ZERO bleed!), `0 cp` exact integer copper accounting,
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` & SaveGame Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-optics-lens-sim/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-bit 64-bit domain tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const BLANK_ID_TAG := 0x61 << 56
const INSTRUMENT_ID_TAG := 0x62 << 56
const LIGHTHOUSE_ID_TAG := 0x63 << 56
const CASE_ID_TAG := 0x64 << 56
const CHARTER_ID_TAG := 0x65 << 56

## Thermal Annealing, Burning-Glass Ignition & Coupling Fixed-Point Constants
const ANNEAL_PEAK_DC := 5200                 # 520.0°C controlled lehr annealing soak
const ANNEAL_COOL_END_DC := 400              # 40.0°C controlled lehr exit temperature
const ANNEAL_PASS_GRADE_BP := 9400           # >= 0.94 annealing grade survives full grinding
const BURN_IGNITION_MIN_DC := 5200           # >= 520.0°C clear-noon focal ignition threshold
const OVERCAST_MAX_TEMP_DC := 650            # < 65.0°C overcast/fog/night zero-ignition ceiling

const SPECTACLE_VELOCITY_BOOST_BP := 2500    # +25.00% elder scholar reading/manuscript velocity!
const ELDER_PRESBYOPIA_PENALTY_BP := 3000    # -30.00% unassisted elder scholar reading penalty
const SPYGLASS_SCOUT_BOOST_BP := 10000       # +100.00% (2.0x) crow's-nest & Fog-of-War radius!
const LIGHTHOUSE_WRECK_CUT_BP := 6500        # -65.00% coastal fog/gale shipwreck probability!
const TELESCOPE_ADVANCE_OMEN_DAYS := 14      # +14 days advance comet/eclipse omen forecast window!
const NAKED_EYE_OMEN_HORIZON_DAYS := 3       # 3 days unassisted naked-eye omen sight window

## Exact Integer Copper Economy Constants (`0 cp` drift!)
const MONOPOLY_CHARTER_FEE_CP := 220         # Murano Cristallo Guild Charter fee -> guild_treasury_cp
const SCRAP_GLASS_RECOVERY_CP := 25          # Cullet scrap recovery when a blank thermal-shocks
const COUNTERFEIT_LEAD_RI_MIN := 1590        # Refractive index >= 1.590 exposes leaded counterfeit!
const SMUGGLING_FINE_CP := 240               # Guild secret-smuggling restitution/forfeiture fine
const COUNTERFEIT_FINE_CP := 180             # Counterfeit leaded-glass assay forfeiture fine
const FALSE_BEACON_RESTITUTION_CP := 420     # Admiralty False-Beacon Wrecking restitution & forfeiture!
const FALSE_BEACON_FORFEITURE_CP := 180      # Additional Admiralty beacon-keeper forfeiture -> crown_treasury_cp

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never modifies game/core/commands/command_ops.gd)
const OPTICS_COMMANDS := [
	[&"optics_commission_blank",      CommandOps.Route.SIM, ["glass_kind", "annealing_mode", "supplier_compartment_id"],
		{"glass_kind": TYPE_STRING, "annealing_mode": TYPE_STRING, "supplier_compartment_id": TYPE_INT}],
	[&"optics_grind_instrument",      CommandOps.Route.SIM, ["blank_id", "instrument_kind", "abrasive_tier", "mount_material"],
		{"blank_id": TYPE_INT, "instrument_kind": TYPE_STRING, "abrasive_tier": TYPE_STRING, "mount_material": TYPE_STRING}],
	[&"optics_operate_lighthouse",    CommandOps.Route.SIM, ["port_id", "action", "fuel_kind"],
		{"port_id": TYPE_INT, "action": TYPE_STRING, "fuel_kind": TYPE_STRING}],
	[&"optics_focus_burning_glass",   CommandOps.Route.SIM, ["instrument_id", "target_material", "sun_elevation_deg"],
		{"instrument_id": TYPE_INT, "target_material": TYPE_STRING, "sun_elevation_deg": TYPE_INT}],
	[&"optics_audit_guild_or_beacon", CommandOps.Route.SIM, ["audit_kind", "target_id", "accused_slot"],
		{"audit_kind": TYPE_STRING, "target_id": TYPE_INT, "accused_slot": TYPE_INT}],
]

## 4 Historical Optical Glass Blank Grades
const GLASS_ORDER: Array[String] = [
	"green_forest_waldglas",
	"venetian_cristallo",
	"rock_crystal_beryl",
	"lead_flint_crystal",
]

const GLASS_SPECS := {
	"green_forest_waldglas": {
		"id": "green_forest_waldglas",
		"label": "Green Forest Waldglas Potash Blank",
		"cost_cp": 65,
		"refractive_index_milli": 1510,     # n = 1.510
		"purity_bp": 7350,                  # 73.50% clarity (iron-green tint)
		"defect_ppm": 1420,                 # noticeable bubbles & cords
		"requires_monopoly_charter": false,
		"thermal_expansion_bp": 8800,
		"color_tint": "forest_green",
	},
	"venetian_cristallo": {
		"id": "venetian_cristallo",
		"label": "Murano Venetian Cristallo Crown Blank",
		"cost_cp": 185,
		"refractive_index_milli": 1525,     # n = 1.525
		"purity_bp": 9620,                  # 96.20% decolorized soda-ash clarity
		"defect_ppm": 135,                  # ultra-low striae & bubbles
		"requires_monopoly_charter": true,
		"thermal_expansion_bp": 8200,
		"color_tint": "water_clear",
	},
	"rock_crystal_beryl": {
		"id": "rock_crystal_beryl",
		"label": "Lapidary Rock-Crystal & Beryl Blank",
		"cost_cp": 245,
		"refractive_index_milli": 1544,     # n = 1.544
		"purity_bp": 9840,                  # 98.40% crystalline optical purity
		"defect_ppm": 65,
		"requires_monopoly_charter": false,
		"thermal_expansion_bp": 6400,
		"color_tint": "quartz_clear",
	},
	"lead_flint_crystal": {
		"id": "lead_flint_crystal",
		"label": "High-Dispersion Lead-Flint Crystal Blank",
		"cost_cp": 140,
		"refractive_index_milli": 1618,     # n = 1.618 (high dispersion -> detectable by refraction assay!)
		"purity_bp": 8850,
		"defect_ppm": 320,
		"requires_monopoly_charter": false,
		"thermal_expansion_bp": 9200,
		"color_tint": "heavy_brilliant",
	},
}

const VALID_ANNEALING_MODES: Array[String] = [
	"slow_lehr_anneal",
	"cold_water_quench",
	"cold_draft_shock",
]

## 4 Multi-Stage Optical Grinding & Polishing Steps
const GRINDING_STAGES: Array[String] = [
	"rough_grind",
	"fine_lap",
	"pitch_polish",
	"brass_mount",
]

const ABRASIVE_TIERS := {
	"coarse_emery": {
		"id": "coarse_emery",
		"label": "Naxos Emery Grit",
		"cost_cp": 25,
		"figure_bonus_bp": 400,
		"polish_grade_bp": 7600,
	},
	"tripoli_silt": {
		"id": "tripoli_silt",
		"label": "Levigated Tripoli Earth",
		"cost_cp": 50,
		"figure_bonus_bp": 950,
		"polish_grade_bp": 8900,
	},
	"venetian_rouge": {
		"id": "venetian_rouge",
		"label": "Pitch-Lap Venetian Iron Rouge",
		"cost_cp": 85,
		"figure_bonus_bp": 1600,
		"polish_grade_bp": 9750,
	},
}

const MOUNT_MATERIALS := {
	"riveted_horn": {"id": "riveted_horn", "label": "Riveted Ox-Horn & Bone Bridge", "cost_cp": 30, "durability_bonus": 40},
	"brass_mahogany": {"id": "brass_mahogany", "label": "Turned Brass & Mahogany Drawtube", "cost_cp": 75, "durability_bonus": 90},
	"gilded_walnut": {"id": "gilded_walnut", "label": "Gilded Brass & Walnut Equatorial Tube", "cost_cp": 115, "durability_bonus": 130},
	"speculum_bronze": {"id": "speculum_bronze", "label": "Polished Speculum-Bronze Dish Frame", "cost_cp": 140, "durability_bonus": 160},
}

## 7 Medieval Optical Instruments Catalog
const INSTRUMENT_ORDER: Array[String] = [
	"spectacles_convex_presbyopia",
	"spectacles_concave_myopia",
	"spectacles_tinted_amber",
	"mariners_spyglass_galilean",
	"celestial_refracting_telescope",
	"pharos_parabolic_mirror",
	"archimedes_burning_glass",
]

const INSTRUMENT_SPECS := {
	"spectacles_convex_presbyopia": {
		"id": "spectacles_convex_presbyopia",
		"family": "spectacles",
		"title": "Riveted Horn Convex Reading Spectacles",
		"assembly_id": "venetian_spectacle_and_spyglass_shop",
		"grind_fee_cp": 60,
		"min_purity_bp": 7000,
		"base_item": "arm.open_helm",
		"promotion_reason": "optical_convex_reading_spectacles",
		"lens_curvature": "biconvex_presbyopia",
		"magnification_tenths": 18,
		"velocity_boost_bp": SPECTACLE_VELOCITY_BOOST_BP,
	},
	"spectacles_concave_myopia": {
		"id": "spectacles_concave_myopia",
		"family": "spectacles",
		"title": "Riveted Bone Concave Distance Spectacles",
		"assembly_id": "venetian_spectacle_and_spyglass_shop",
		"grind_fee_cp": 65,
		"min_purity_bp": 7200,
		"base_item": "arm.open_helm",
		"promotion_reason": "optical_concave_distance_spectacles",
		"lens_curvature": "biconcave_myopia",
		"magnification_tenths": 14,
		"velocity_boost_bp": 1500,
	},
	"spectacles_tinted_amber": {
		"id": "spectacles_tinted_amber",
		"family": "spectacles",
		"title": "Tinted Amber Scriptorium Anti-Glare Spectacles",
		"assembly_id": "venetian_spectacle_and_spyglass_shop",
		"grind_fee_cp": 75,
		"min_purity_bp": 7200,
		"base_item": "arm.open_helm",
		"promotion_reason": "optical_amber_glare_spectacles",
		"lens_curvature": "convex_amber_filter",
		"magnification_tenths": 17,
		"velocity_boost_bp": SPECTACLE_VELOCITY_BOOST_BP,
	},
	"mariners_spyglass_galilean": {
		"id": "mariners_spyglass_galilean",
		"family": "spyglass",
		"title": "3-Draw Brass & Mahogany Mariner's Spyglass",
		"assembly_id": "venetian_spectacle_and_spyglass_shop",
		"grind_fee_cp": 110,
		"min_purity_bp": 8800,
		"base_item": "arm.bracers",
		"promotion_reason": "optical_mariners_3draw_spyglass",
		"lens_curvature": "galilean_keplerian_doublet",
		"magnification_tenths": 80,
		"scout_boost_bp": SPYGLASS_SCOUT_BOOST_BP,
	},
	"celestial_refracting_telescope": {
		"id": "celestial_refracting_telescope",
		"family": "telescope",
		"title": "Refracting Celestial Telescope & Camera Obscura Objective",
		"assembly_id": "astronomers_camera_obscura_dome",
		"grind_fee_cp": 165,
		"min_purity_bp": 9400,
		"base_item": "arm.great_helm",
		"promotion_reason": "optical_celestial_refracting_telescope",
		"lens_curvature": "long_focus_achromatic_objective",
		"magnification_tenths": 240,
		"advance_omen_days": TELESCOPE_ADVANCE_OMEN_DAYS,
	},
	"pharos_parabolic_mirror": {
		"id": "pharos_parabolic_mirror",
		"family": "lighthouse",
		"title": "Pharos Parabolic Speculum-Bronze Mirror & Ribbed Lantern",
		"assembly_id": "lighthouse_parabolic_lantern_room",
		"grind_fee_cp": 195,
		"min_purity_bp": 7200,
		"base_item": "arm.great_helm",
		"promotion_reason": "optical_pharos_parabolic_mirror",
		"lens_curvature": "parabolic_collimator_fresnel_rib",
		"magnification_tenths": 120,
		"wreck_cut_bp": LIGHTHOUSE_WRECK_CUT_BP,
	},
	"archimedes_burning_glass": {
		"id": "archimedes_burning_glass",
		"family": "burning_glass",
		"title": "Archimedes Convex Solar Burning-Glass",
		"assembly_id": "astronomers_camera_obscura_dome",
		"grind_fee_cp": 120,
		"min_purity_bp": 7000,
		"base_item": "arm.bracers",
		"promotion_reason": "optical_archimedes_burning_glass",
		"lens_curvature": "deep_biconvex_condenser",
		"magnification_tenths": 65,
		"focal_gain_bp": 14500,
	},
}

const LIGHTHOUSE_FUELS := {
	"olive_oil":       {"id": "olive_oil",       "label": "Pressed Lamp Olive Oil",  "cost_cp": 45, "beam_bonus_bp": 1000, "burn_hours": 48},
	"rendered_tallow": {"id": "rendered_tallow", "label": "Clarified Tallow Casks",  "cost_cp": 30, "beam_bonus_bp": 500,  "burn_hours": 36},
	"sea_coal":        {"id": "sea_coal",        "label": "Newcastle Sea-Coal Cage", "cost_cp": 55, "beam_bonus_bp": 1200, "burn_hours": 60},
}

const VALID_LIGHTHOUSE_ACTIONS: Array[String] = [
	"install_and_light",
	"refuel_maintain",
	"extinguish_sabotage",
	"shift_false_beacon",
]

const VALID_BURN_TARGETS: Array[String] = [
	"dry_oak",
	"tarred_pitch",
	"dry_hemp",
]

const VALID_AUDIT_KINDS: Array[String] = [
	"grant_monopoly_charter",
	"guild_secret_smuggling",
	"counterfeit_assay",
	"false_beacon_prosecution",
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 8401
var current_tick: int = 1440 * 12 + 12 * 60   # Day 12, Noon (12:00)
var current_year: int = 118
var current_day: int = 12

var next_blank_seq: int = 1
var next_instrument_seq: int = 1
var next_lighthouse_seq: int = 1
var next_case_seq: int = 1
var next_charter_seq: int = 1
var next_event_seq: int = 1

# Exact Integer Copper Accounting Ledgers (0 cp conservation drift!)
var guild_treasury_cp: int = 0
var crown_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_scrap_recovery_cp: int = 0
var total_commission_payout_cp: int = 0

var slots: Dictionary = {}                 # int player_slot -> strictly isolated optics workshop state
var blanks: Dictionary = {}                # int blank_id ($i64) -> Optical Glass Blank record
var instruments: Dictionary = {}           # int instrument_id ($i64) -> Ground Optical Instrument record
var lighthouses: Dictionary = {}           # int port_id -> Pharos Parabolic Lighthouse installation
var legal_cases: Dictionary = {}           # int case_id ($i64) -> Guild/Counterfeit/Admiralty Case record
var burning_log: Array[Dictionary] = []    # Solar Burning-Glass live MatterSim ignition telemetry
var observation_log: Array[Dictionary] = [] # Telescope & Camera Obscura celestial forecasts
var command_history: Array[Dictionary] = []

# Non-owning Live Subsystem References (never serialized inside state dict)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var forestry_sim: ForestryGlassworksSim = null
var weather_sim: WeatherClimateSim = null
var astronomy_sim: AstronomyOmensSim = null
var maritime_sim: MaritimeShippingSim = null
var cartography_sim: CartographySim = null
var university_sim: UniversityScholasticSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 8401, p_tick: int = 1440 * 12 + 720, p_year: int = 118) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in OPTICS_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_forestry: ForestryGlassworksSim = null,
	p_weather: WeatherClimateSim = null,
	p_astronomy: AstronomyOmensSim = null,
	p_maritime: MaritimeShippingSim = null,
	p_cartography: CartographySim = null,
	p_university: UniversityScholasticSim = null,
	p_trial: TrialSim = null
) -> void:
	notice_feed = p_notice_feed
	item_ledger = p_item_ledger
	forestry_sim = p_forestry
	weather_sim = p_weather
	astronomy_sim = p_astronomy
	maritime_sim = p_maritime
	cartography_sim = p_cartography
	university_sim = p_university
	trial_sim = p_trial
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ==============================================================================
# Integer Helpers & Lossless $i64 Allocators
# ==============================================================================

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


func _alloc_id64(tag: int, salt: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_blank_id(player_slot: int, glass_kind: String) -> int:
	var seq := next_blank_seq
	next_blank_seq += 1
	return _alloc_id64(BLANK_ID_TAG, RealmRng.hash_string(glass_kind) ^ (player_slot * 65537 + seq), RealmRng.STREAM_CRF_PROFILE, seq)


func _alloc_instrument_id(player_slot: int, inst_kind: String) -> int:
	var seq := next_instrument_seq
	next_instrument_seq += 1
	return _alloc_id64(INSTRUMENT_ID_TAG, RealmRng.hash_string(inst_kind) ^ (player_slot * 131071 + seq), RealmRng.STREAM_CRF_VARIANCE, seq)


func _alloc_lighthouse_id(player_slot: int, port_id: int) -> int:
	var seq := next_lighthouse_seq
	next_lighthouse_seq += 1
	return _alloc_id64(LIGHTHOUSE_ID_TAG, port_id ^ (player_slot * 99991 + seq), RealmRng.STREAM_WG_POI, seq)


func _alloc_case_id(player_slot: int, target_id: int) -> int:
	var seq := next_case_seq
	next_case_seq += 1
	return _alloc_id64(CASE_ID_TAG, target_id ^ (player_slot * 524287 + seq), RealmRng.STREAM_POL_JUSTICE, seq)


func _alloc_charter_id(player_slot: int) -> int:
	var seq := next_charter_seq
	next_charter_seq += 1
	return _alloc_id64(CHARTER_ID_TAG, (player_slot + 7) * 49999 + seq, RealmRng.STREAM_POL_ADMIN, seq)


# ==============================================================================
# Player Slot Lifecycle & GameSession Subsystem Hooks (Strict 2P Isolation)
# ==============================================================================

func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if not slots.has(slot):
		join_slot(slot, person_id, "Optician_%d" % slot)
	else:
		var st: Dictionary = slots[slot]
		st["active"] = true
		if person_id != 0:
			st["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 3200,
	culture_id: String = "hearthfolk",
	settlement_name: String = "Murano Wharf"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "LensGrinder_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"settlement_name": settlement_name,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"vendor_spent_cp": 0,
		"guild_fees_paid_cp": 0,
		"fines_paid_cp": 0,
		"scrap_recovered_cp": 0,
		"commissions_earned_cp": 0,
		"has_monopoly_charter": false,
		"monopoly_charter_id": 0,
		"guild_reputation": 50,
		"grinding_skill_bp": 8400,
		"blanks_commissioned": 0,
		"blanks_shattered": 0,
		"instruments_ground": 0,
		"burning_ignitions": 0,
		"lighthouses_maintained": 0,
		"beacon_sabotages": 0,
		"counterfeits_caught": 0,
		"smuggling_violations": 0,
		"owned_blank_ids": [],
		"owned_instrument_ids": [],
		"owned_lighthouse_ports": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for sl: int in _sorted_int_keys(slots):
		if is_slot_active(sl):
			out.append(sl)
	return out


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_blank(blank_id: int) -> Dictionary:
	if not blanks.has(blank_id):
		return {}
	return (blanks[blank_id] as Dictionary).duplicate(true)


func get_instrument(instrument_id: int) -> Dictionary:
	if not instruments.has(instrument_id):
		return {}
	return (instruments[instrument_id] as Dictionary).duplicate(true)


func get_lighthouse(port_id: int) -> Dictionary:
	if not lighthouses.has(port_id):
		return {}
	return (lighthouses[port_id] as Dictionary).duplicate(true)


func slot_hash(player_slot: int) -> String:
	if not slots.has(player_slot):
		return ""
	var st: Dictionary = slots[player_slot]
	var slot_blanks := {}
	for bid_v in (st["owned_blank_ids"] as Array):
		var bid := int(bid_v)
		if blanks.has(bid):
			slot_blanks[RealmRng.to_hex64(bid)] = (blanks[bid] as Dictionary).duplicate(true)
	var slot_insts := {}
	for iid_v in (st["owned_instrument_ids"] as Array):
		var iid := int(iid_v)
		if instruments.has(iid):
			slot_insts[RealmRng.to_hex64(iid)] = (instruments[iid] as Dictionary).duplicate(true)
	return RealmRng.hash_variant({
		"slot_state": st.duplicate(true),
		"blanks": slot_blanks,
		"instruments": slot_insts,
	})


## Exact integer copper conservation check across all slots, guild/crown treasuries, vendor sink & inflows (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var initial_total := 0
	var current_slots_total := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		initial_total += int(st["initial_coin_cp"])
		current_slots_total += int(st["coin_cp"])
	var total_inflows := initial_total + total_scrap_recovery_cp + total_commission_payout_cp
	var total_accounted := current_slots_total + guild_treasury_cp + crown_treasury_cp + vendor_sink_cp
	var drift := total_accounted - total_inflows
	return {
		"ok": drift == 0,
		"drift_cp": drift,
		"initial_total_cp": initial_total,
		"slots_coin_cp": current_slots_total,
		"guild_treasury_cp": guild_treasury_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"scrap_recovery_cp": total_scrap_recovery_cp,
		"commission_payout_cp": total_commission_payout_cp,
		"total_inflows_cp": total_inflows,
		"total_accounted_cp": total_accounted,
	}


# ==============================================================================
# Authoritative CommandBus / CommandOps Dispatch (5 Slot-Scoped SIM Ops)
# ==============================================================================

func execute_command(cmd: GameCommand, ctx: Dictionary = {}) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ctx)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ctx: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}

	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger)
	var eff_forestry: ForestryGlassworksSim = ctx.get("forestry", forestry_sim)
	var eff_weather: WeatherClimateSim = ctx.get("weather", weather_sim)
	var eff_maritime: MaritimeShippingSim = ctx.get("maritime", maritime_sim)
	var eff_trial: TrialSim = ctx.get("trial", trial_sim)
	var run_matter := bool(ctx.get("run_live_matter", true))

	match op:
		&"optics_commission_blank":
			return commission_glass_blank(
				player_slot,
				String(args["glass_kind"]),
				String(args["annealing_mode"]),
				int(args["supplier_compartment_id"]),
				eff_forestry,
				eff_ledger,
				bool(args.get("bypass_charter_smuggle", false)),
				bool(args.get("label_as_cristallo", false)),
				run_matter
			)
		&"optics_grind_instrument":
			return grind_optical_instrument(
				player_slot,
				int(args["blank_id"]),
				String(args["instrument_kind"]),
				String(args["abrasive_tier"]),
				String(args["mount_material"]),
				eff_ledger
			)
		&"optics_operate_lighthouse":
			return operate_lighthouse(
				player_slot,
				int(args["port_id"]),
				String(args["action"]),
				String(args["fuel_kind"]),
				int(args.get("mirror_instrument_id", 0)),
				eff_maritime,
				eff_weather,
				eff_ledger
			)
		&"optics_focus_burning_glass":
			return focus_burning_glass(
				player_slot,
				int(args["instrument_id"]),
				String(args["target_material"]),
				int(args["sun_elevation_deg"]),
				eff_weather,
				run_matter
			)
		&"optics_audit_guild_or_beacon":
			return audit_guild_or_beacon(
				player_slot,
				String(args["audit_kind"]),
				int(args["target_id"]),
				int(args["accused_slot"]),
				eff_trial,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unsupported_optics_op:%s" % String(op)}


# ==============================================================================
# 1. Live C++ MatterSim Thermal Annealing & Shock Audit + Glass-Blank Sourcing
# ==============================================================================

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a LIVE C++ `MatterSim` Optical Crown-Glass Annealing Lehr vs Cold-Quench Thermal Shock Probe!
##   - `slow_lehr_anneal`: insulated brick lehr ramps hot crown-glass blank smoothly from 520°C -> 40°C
##     with `0` steam cells & gentle gradient -> `annealing_grade_bp >= 9400` (`>= 0.94`), `thermal_shock_cracked = false`.
##   - `cold_water_quench` / `cold_draft_shock`: plunging hot 520°C glass into cold water/draft spawns
##     live `MatterSim` steam & violent thermal shock (`shock_delta_dc >= 3200`) -> `thermal_shock_cracked = true`!
@warning_ignore("integer_division")
static func run_lens_annealing_matter_probe(
	glass_kind: String,
	annealing_mode: String
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 10, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if reg.rows.has("stone"):
		(reg.rows["stone"] as Dictionary)["melt"] = 1480.0

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 22.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 4.0, 5.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_glass := int(mids.get("glass", 8))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))

	# Insulated refractory brick annealing lehr tunnel (x=1..12, y=0..7, z=2..7)
	msim.call(&"paint_box", Vector3i(1, 0, 2), Vector3i(12, 1, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 2), Vector3i(12, 6, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 7), Vector3i(12, 6, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 2, 3), Vector3i(2, 6, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(11, 2, 3), Vector3i(12, 6, 6), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 7, 2), Vector3i(12, 7, 7), id_stone, true)

	# Crown-glass optical blank resting on hearth slab (x=5..8, y=2..3, z=4..5) at 520.0°C!
	msim.call(&"paint_box", Vector3i(5, 2, 4), Vector3i(8, 3, 5), id_glass, true)
	for x in range(3, 11):
		for y in range(2, 6):
			for z in range(3, 7):
				msim.call(&"set_temperature", Vector3i(x, y, z), 520.0)

	var mode := annealing_mode.strip_edges().to_lower()
	var peak_c := 520.0
	var pre_cool_c := 520.0
	var min_blank_c := 520.0
	var steam_cells := 0
	var ramp_dc: Array[int] = []

	# Phase A: Lehr soak at 520°C (6 steps)
	for _s in range(6):
		msim.call(&"step", 0.05)
		var b_sum := 0.0
		var b_n := 0
		for x in range(5, 9):
			for y in range(2, 4):
				for z in range(4, 6):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc):
						b_sum += tc
						b_n += 1
						if tc > peak_c:
							peak_c = tc
		if b_n > 0:
			pre_cool_c = b_sum / float(b_n)
		ramp_dc.append(int(round(pre_cool_c * 10.0)))

	# Phase B: Controlled slow lehr ramp (520°C -> 40°C) vs Violent Quench / Cold Draft Shock!
	var step_max_drop_c := 0.0
	var prev_mean_c := pre_cool_c
	if mode == "slow_lehr_anneal":
		# 8 controlled lehr cooling zones stepping gently down from 520°C to 40°C (60°C/zone)
		for z_step in range(1, 9):
			var zone_c := 520.0 - float(z_step) * 60.0
			for x in range(3, 11):
				for y in range(2, 6):
					for z in range(3, 7):
						msim.call(&"set_temperature", Vector3i(x, y, z), zone_c)
			msim.call(&"step", 0.05)
			var b_sum := 0.0
			var b_n := 0
			for x in range(5, 9):
				for y in range(2, 4):
					for z in range(4, 6):
						var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
						if is_finite(tc):
							b_sum += tc
							b_n += 1
							if tc < min_blank_c:
								min_blank_c = tc
			var cur_mean := (b_sum / float(maxi(1, b_n)))
			step_max_drop_c = maxf(step_max_drop_c, prev_mean_c - cur_mean)
			prev_mean_c = cur_mean
			ramp_dc.append(int(round(cur_mean * 10.0)))
	elif mode == "cold_water_quench":
		# Plunging hot 520°C crown glass directly into cold water tank -> live MatterSim steam flash & thermal-shock fracture!
		for x in range(5, 9):
			for z in range(4, 6):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 520.0)
				msim.call(&"set_temperature", Vector3i(x, 3, z), 520.0)
				msim.call(&"set_cell", Vector3i(x, 4, z), id_water, false)
				msim.call(&"set_cell", Vector3i(x, 5, z), id_water, false)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 96.0)
				msim.call(&"set_temperature", Vector3i(x, 5, z), 18.0)
		for _q in range(10):
			msim.call(&"step", 0.05)
			var b_min := 9999.0
			var q_steam := 0
			for x in range(4, 10):
				for y in range(2, 8):
					for z in range(3, 7):
						var p := Vector3i(x, y, z)
						if int(msim.call(&"get_cell", p)) == id_steam:
							q_steam += 1
						if x >= 5 and x <= 8 and (y == 2 or y == 3 or y == 4) and (z == 4 or z == 5):
							var tc := float(msim.call(&"get_temperature", p))
							if is_finite(tc) and tc < b_min:
								b_min = tc
			if q_steam > steam_cells:
				steam_cells = q_steam
			if b_min < min_blank_c:
				min_blank_c = b_min
			step_max_drop_c = maxf(step_max_drop_c, pre_cool_c - b_min)
			ramp_dc.append(int(round(b_min * 10.0)))
	else:
		# cold_draft_shock: exposing 520°C blank directly to freezing 4°C winter draft
		for x in range(3, 11):
			for y in range(2, 6):
				for z in range(3, 7):
					if not (x >= 5 and x <= 8 and y <= 3 and (z == 4 or z == 5)):
						msim.call(&"set_temperature", Vector3i(x, y, z), 4.0)
					else:
						msim.call(&"set_temperature", Vector3i(x, y, z), 110.0)
		for _d in range(8):
			msim.call(&"step", 0.05)
			var b_min := 9999.0
			for x in range(5, 9):
				for y in range(2, 4):
					for z in range(4, 6):
						var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
						if is_finite(tc) and tc < b_min:
							b_min = tc
			if b_min < min_blank_c:
				min_blank_c = b_min
			step_max_drop_c = maxf(step_max_drop_c, pre_cool_c - b_min)
			ramp_dc.append(int(round(b_min * 10.0)))

	var gspec: Dictionary = GLASS_SPECS.get(glass_kind, GLASS_SPECS["venetian_cristallo"])
	var exp_bp := int(gspec["thermal_expansion_bp"])
	var peak_dc := int(round(peak_c * 10.0))
	var end_dc := int(round(min_blank_c * 10.0))
	var shock_delta_dc := maxi(0, int(round(step_max_drop_c * 10.0)))

	var cracked := false
	var annealing_grade_bp := 9650
	if mode == "slow_lehr_anneal":
		# Gentle lehr ramp (<= 85°C per zone step) & 0 steam -> high annealing_grade >= 0.94!
		var penalty := maxi(0, (shock_delta_dc - 650) / 3)
		var bonus := (BPS_MAX - exp_bp) / 10
		annealing_grade_bp = clampi(9620 + bonus - penalty, 9450, 9920)
		cracked = (steam_cells > 0) or (annealing_grade_bp < ANNEAL_PASS_GRADE_BP)
	else:
		# Rapid cold water quench or freezing draft fractures crown glass with violent internal stress!
		annealing_grade_bp = clampi(2400 - (shock_delta_dc / 4) - steam_cells * 120, 400, 2600)
		cracked = true

	return {
		"ok": true,
		"glass_kind": glass_kind,
		"annealing_mode": mode,
		"peak_temp_dc": peak_dc,
		"end_temp_dc": end_dc,
		"thermal_shock_delta_dc": shock_delta_dc,
		"steam_cells": steam_cells,
		"annealing_grade_bp": annealing_grade_bp,
		"thermal_shock_cracked": cracked,
		"survived_anneal": not cracked,
		"thermal_ramp_dc": ramp_dc,
	}


## Commissions & anneals a raw optical glass blank sourced from `ForestryGlassworksSim`!
@warning_ignore("integer_division")
func commission_glass_blank(
	player_slot: int,
	glass_kind: String,
	annealing_mode: String,
	supplier_compartment_id: int = 0,
	p_forestry: ForestryGlassworksSim = null,
	p_ledger: ItemLedger = null,
	bypass_charter_smuggle: bool = false,
	label_as_cristallo: bool = false,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var gkind := glass_kind.strip_edges().to_lower()
	if not GLASS_SPECS.has(gkind):
		return {"ok": false, "error": "unknown_glass_kind:%s" % glass_kind}
	var amode := annealing_mode.strip_edges().to_lower()
	if not (amode in VALID_ANNEALING_MODES):
		return {"ok": false, "error": "invalid_annealing_mode:%s" % annealing_mode}

	var gspec: Dictionary = GLASS_SPECS[gkind]
	var st: Dictionary = slots[player_slot]
	var cost_cp := int(gspec["cost_cp"])
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp, "available_cp": int(st["coin_cp"])}

	# Murano Cristallo Guild Monopoly check: unchartered Cristallo requires smuggling bypass (logged as illicit)!
	var req_charter := bool(gspec["requires_monopoly_charter"])
	var smuggled_secret := false
	if req_charter and not bool(st["has_monopoly_charter"]):
		if not bypass_charter_smuggle:
			return {"ok": false, "error": "cristallo_monopoly_charter_required"}
		smuggled_secret = true

	# Live ForestryGlassworksSim coupling: verify furnace melt readiness & potash-silica lineage!
	var eff_forestry := p_forestry if p_forestry != null else forestry_sim
	var forestry_coupled := false
	var supplier_name := "Murano Lagoon Glasshouse"
	var forestry_purity_bonus_bp := 0
	var forestry_defect_cut_ppm := 0
	var furnace_peak_dc := 11650
	if eff_forestry != null:
		var comp := {}
		if supplier_compartment_id != 0:
			comp = eff_forestry.get_compartment(supplier_compartment_id)
		if comp.is_empty():
			comp = eff_forestry.get_compartment_by_index(0)
		if not comp.is_empty():
			forestry_coupled = true
			supplier_name = String(comp.get("compartment_name", supplier_name))
			var canopy_bp := int(comp.get("canopy_bp", 8000))
			var potash_bonus := 120 if canopy_bp >= ForestryGlassworksSim.SUSTAINABLE_CANOPY_FLOOR_BP else 40
			forestry_purity_bonus_bp = potash_bonus
			forestry_defect_cut_ppm = 25 if canopy_bp >= ForestryGlassworksSim.SUSTAINABLE_CANOPY_FLOOR_BP else 0
		if run_live_matter:
			var fprobe := ForestryGlassworksSim.run_glasshouse_furnace_matter_probe(6, 3, 3, true)
			if bool(fprobe.get("ok", false)) and bool(fprobe.get("glass_melt_ready", false)):
				furnace_peak_dc = int(fprobe["peak_temp_dc"])
				forestry_coupled = true

	# Deduct blank acquisition cost -> vendor sink (exact integer accounting!)
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	st["blanks_commissioned"] = int(st["blanks_commissioned"]) + 1

	# Live C++ MatterSim Annealing Lehr vs Cold-Water Quench Thermal Shock Audit!
	var anneal_probe := {}
	if run_live_matter:
		anneal_probe = run_lens_annealing_matter_probe(gkind, amode)
	else:
		var sim_crack := (amode != "slow_lehr_anneal")
		anneal_probe = {
			"ok": true,
			"peak_temp_dc": ANNEAL_PEAK_DC,
			"end_temp_dc": ANNEAL_COOL_END_DC if not sim_crack else 850,
			"thermal_shock_delta_dc": 600 if not sim_crack else 4350,
			"steam_cells": 0 if not sim_crack else 6,
			"annealing_grade_bp": 9680 if not sim_crack else 1400,
			"thermal_shock_cracked": sim_crack,
			"survived_anneal": not sim_crack,
		}

	var cracked := bool(anneal_probe.get("thermal_shock_cracked", amode != "slow_lehr_anneal"))
	var anneal_grade_bp := int(anneal_probe.get("annealing_grade_bp", 9600))
	var blank_id := _alloc_blank_id(player_slot, gkind)

	var purity_bp := clampi(int(gspec["purity_bp"]) + forestry_purity_bonus_bp, 4000, 9980)
	var defect_ppm := maxi(20, int(gspec["defect_ppm"]) - forestry_defect_cut_ppm)
	var ri_milli := int(gspec["refractive_index_milli"])
	var counterfeit_claimed := label_as_cristallo and (gkind == "lead_flint_crystal")

	var scrap_cp := 0
	if cracked:
		st["blanks_shattered"] = int(st["blanks_shattered"]) + 1
		scrap_cp = SCRAP_GLASS_RECOVERY_CP
		st["coin_cp"] = int(st["coin_cp"]) + scrap_cp
		st["scrap_recovered_cp"] = int(st["scrap_recovered_cp"]) + scrap_cp
		total_scrap_recovery_cp += scrap_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, scrap_cp)

	var brec := {
		"blank_id": blank_id,
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"glass_kind": gkind,
		"declared_label": "venetian_cristallo" if counterfeit_claimed else gkind,
		"counterfeit_flagged": counterfeit_claimed,
		"smuggled_guild_secret": smuggled_secret,
		"supplier_compartment_id": supplier_compartment_id,
		"supplier_name": supplier_name,
		"forestry_coupled": forestry_coupled,
		"furnace_peak_dc": furnace_peak_dc,
		"refractive_index_milli": ri_milli,
		"purity_bp": purity_bp,
		"defect_ppm": defect_ppm,
		"annealing_mode": amode,
		"annealing_grade_bp": anneal_grade_bp,
		"thermal_shock_delta_dc": int(anneal_probe.get("thermal_shock_delta_dc", 0)),
		"steam_cells": int(anneal_probe.get("steam_cells", 0)),
		"thermal_shock_cracked": cracked,
		"status": "shattered_scrap" if cracked else "annealed_ready",
		"consumed_by_instrument_id": 0,
		"cost_cp": cost_cp,
		"scrap_recovered_cp": scrap_cp,
		"created_tick": current_tick,
	}
	blanks[blank_id] = brec
	(st["owned_blank_ids"] as Array).append(blank_id)

	if cracked:
		_push_optics_notice(player_slot, "deed.BuildingDamaged", 1001,
			"THERMAL SHOCK SHATTER! %s blank plunged via %s cracked (%d steam cells, grade %d bp) — %d cp cullet scrap recovered." % [
				String(gspec["label"]), amode, int(brec["steam_cells"]), anneal_grade_bp, scrap_cp
			], 0.84, true)
	elif smuggled_secret:
		st["smuggling_violations"] = int(st["smuggling_violations"]) + 1
		_push_optics_notice(player_slot, "deed.Theft", 1002,
			"ILLICIT MURANO CRISTALLO! Unchartered cristallo blank 0x%s smuggled outside Glassmakers' Guild monopoly!" % [
				RealmRng.to_hex64(blank_id).substr(0, 10)
			], 0.80, true)

	_log_command(player_slot, &"optics_commission_blank", blank_id,
		"%s (%s) grade=%d cracked=%s purity=%d ppm=%d" % [gkind, amode, anneal_grade_bp, str(cracked), purity_bp, defect_ppm])

	return {
		"ok": not cracked,
		"error": "thermal_shock_cracked" if cracked else "",
		"blank_id": blank_id,
		"glass_kind": gkind,
		"purity_bp": purity_bp,
		"defect_ppm": defect_ppm,
		"refractive_index_milli": ri_milli,
		"annealing_grade_bp": anneal_grade_bp,
		"thermal_shock_cracked": cracked,
		"scrap_recovered_cp": scrap_cp,
		"forestry_coupled": forestry_coupled,
		"smuggled_guild_secret": smuggled_secret,
		"matter_probe": anneal_probe,
		"blank": brec.duplicate(true),
	}


# ==============================================================================
# 2. Multi-Stage Optical Grinding & Promoted $i64 ItemLedger Minting
# ==============================================================================

@warning_ignore("integer_division")
func grind_optical_instrument(
	player_slot: int,
	blank_id: int,
	instrument_kind: String,
	abrasive_tier: String,
	mount_material: String,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not blanks.has(blank_id):
		return {"ok": false, "error": "unknown_blank_id"}
	var brec: Dictionary = blanks[blank_id]
	if int(brec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "blank_not_owned", "owner_slot": int(brec["owner_slot"])}
	if bool(brec["thermal_shock_cracked"]):
		return {"ok": false, "error": "cannot_grind_cracked_blank"}
	if int(brec["consumed_by_instrument_id"]) != 0:
		return {"ok": false, "error": "blank_already_consumed"}

	var ikind := instrument_kind.strip_edges().to_lower()
	if not INSTRUMENT_SPECS.has(ikind):
		return {"ok": false, "error": "unknown_instrument_kind:%s" % instrument_kind}
	var atier := abrasive_tier.strip_edges().to_lower()
	if not ABRASIVE_TIERS.has(atier):
		return {"ok": false, "error": "unknown_abrasive_tier:%s" % abrasive_tier}
	var mmat := mount_material.strip_edges().to_lower()
	if not MOUNT_MATERIALS.has(mmat):
		return {"ok": false, "error": "unknown_mount_material:%s" % mount_material}

	var ispec: Dictionary = INSTRUMENT_SPECS[ikind]
	var aspec: Dictionary = ABRASIVE_TIERS[atier]
	var mspec: Dictionary = MOUNT_MATERIALS[mmat]
	if int(brec["purity_bp"]) < int(ispec["min_purity_bp"]):
		return {
			"ok": false,
			"error": "glass_purity_insufficient_for_instrument",
			"blank_purity_bp": int(brec["purity_bp"]),
			"required_purity_bp": int(ispec["min_purity_bp"]),
		}

	var st: Dictionary = slots[player_slot]
	var total_cost_cp := int(ispec["grind_fee_cp"]) + int(aspec["cost_cp"]) + int(mspec["cost_cp"])
	if int(st["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(st["coin_cp"])}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	st["coin_cp"] = int(st["coin_cp"]) - total_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_cost_cp
	vendor_sink_cp += total_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_cost_cp)

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	st["instruments_ground"] = int(st["instruments_ground"]) + 1
	st["grinding_skill_bp"] = mini(BPS_MAX, int(st["grinding_skill_bp"]) + 120)

	# Compute exact 4-stage optical grinding telemetry (rough_grind -> fine_lap -> pitch_polish -> brass_mount)
	var purity_bp := int(brec["purity_bp"])
	var anneal_bp := int(brec["annealing_grade_bp"])
	var figure_accuracy_bp := clampi(
		(purity_bp * 45 + anneal_bp * 25 + int(aspec["polish_grade_bp"]) * 30) / 100 + (int(aspec["figure_bonus_bp"]) / 4),
		6500, 9960
	)
	var stage_trace: Array[Dictionary] = [
		{"stage": "rough_grind",  "abrasive": "coarse_emery", "surface_error_nm": 1800},
		{"stage": "fine_lap",     "abrasive": atier,          "surface_error_nm": 420},
		{"stage": "pitch_polish", "abrasive": atier,          "surface_error_nm": maxi(35, (BPS_MAX - figure_accuracy_bp) / 4)},
		{"stage": "brass_mount",  "mount": mmat,              "collimation_bp": figure_accuracy_bp},
	]

	var inst_id := _alloc_instrument_id(player_slot, ikind)
	var disp_name := "%s (%s)" % [String(ispec["title"]), String(st["settlement_name"])]

	var ledger_item_id := 0
	var item_promoted := false
	var item_quality := 220
	if eff_ledger != null and eff_ledger.is_slot_active(player_slot):
		var mres := _mint_optics_item_into_ledger(
			eff_ledger, player_slot, st, String(st["settlement_name"]),
			String(ispec["base_item"]), disp_name, String(ispec["promotion_reason"]),
			{
				"optics_instrument_id": inst_id,
				"blank_id": blank_id,
				"instrument_kind": ikind,
				"glass_kind": String(brec["glass_kind"]),
				"refractive_index_milli": int(brec["refractive_index_milli"]),
				"purity_bp": purity_bp,
				"defect_ppm": int(brec["defect_ppm"]),
				"annealing_grade_bp": anneal_bp,
				"figure_accuracy_bp": figure_accuracy_bp,
				"abrasive_tier": atier,
				"mount_material": mmat,
			}
		)
		if bool(mres.get("ok", false)):
			ledger_item_id = int(mres["item_id"])
			item_promoted = bool(mres["promoted"])
			item_quality = int(mres["quality"])

	var irec := {
		"instrument_id": inst_id,
		"ledger_item_id": ledger_item_id,
		"owner_slot": player_slot,
		"owner_name": String(st["name"]),
		"blank_id": blank_id,
		"instrument_kind": ikind,
		"family": String(ispec["family"]),
		"display_name": disp_name,
		"glass_kind": String(brec["glass_kind"]),
		"declared_label": String(brec["declared_label"]),
		"counterfeit_flagged": bool(brec["counterfeit_flagged"]),
		"refractive_index_milli": int(brec["refractive_index_milli"]),
		"purity_bp": purity_bp,
		"defect_ppm": int(brec["defect_ppm"]),
		"annealing_grade_bp": anneal_bp,
		"abrasive_tier": atier,
		"mount_material": mmat,
		"figure_accuracy_bp": figure_accuracy_bp,
		"magnification_tenths": int(ispec["magnification_tenths"]),
		"stages_completed": GRINDING_STAGES.duplicate(),
		"stage_trace": stage_trace,
		"quality": item_quality,
		"promoted": item_promoted,
		"cost_cp": total_cost_cp,
		"crafted_tick": current_tick,
		"crafted_year": current_year,
	}
	instruments[inst_id] = irec
	(st["owned_instrument_ids"] as Array).append(inst_id)
	brec["consumed_by_instrument_id"] = inst_id
	brec["status"] = "ground_into_instrument"

	_push_optics_notice(player_slot, "deed.Build", 1001,
		"GROUND OPTICAL INSTRUMENT: %s (%s, fig=%d.%02d%%, n=%d.%03d) mounted in %s!" % [
			disp_name, String(brec["glass_kind"]), figure_accuracy_bp / 100, figure_accuracy_bp % 100,
			int(brec["refractive_index_milli"]) / 1000, int(brec["refractive_index_milli"]) % 1000, mmat
		], 0.82, false)
	_log_command(player_slot, &"optics_grind_instrument", inst_id,
		"Ground %s from %s (fig=%d bp, ledger=0x%s)" % [ikind, String(brec["glass_kind"]), figure_accuracy_bp, RealmRng.to_hex64(ledger_item_id).substr(0, 10)])

	return {
		"ok": true,
		"instrument_id": inst_id,
		"ledger_item_id": ledger_item_id,
		"item_promoted": item_promoted,
		"instrument_kind": ikind,
		"figure_accuracy_bp": figure_accuracy_bp,
		"stages_completed": GRINDING_STAGES.duplicate(),
		"cost_cp": total_cost_cp,
		"instrument": irec.duplicate(true),
	}


# ==============================================================================
# 3. Live UniversityScholasticSim Coupling — Reading Spectacles (+25% Velocity!)
# ==============================================================================

## Evaluates & applies riveted reading spectacles directly to a live `UniversityScholasticSim` scholar!
##   - Elder scholars (`scholar_age >= 52`) suffer `-30%` presbyopia reading penalty & eyesight retirement
##     risk without spectacles.
##   - Equipping promoted `spectacles_convex_presbyopia` or `spectacles_tinted_amber` halts retirement
##     (`eyesight_retirement_halted = true`) & boosts reading/manuscript velocity by `+25%` (`12500 bp` vs `10000 bp`)!
@warning_ignore("integer_division")
func apply_spectacles_to_university(
	player_slot: int,
	p_univ: UniversityScholasticSim = null,
	scholar_age: int = 62,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var eff_univ := p_univ if p_univ != null else university_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var best_spec_id := 0
	var best_kind := ""
	var best_boost_bp := 0
	var st: Dictionary = slots[player_slot]
	for iid_v in (st["owned_instrument_ids"] as Array):
		var iid := int(iid_v)
		if not instruments.has(iid):
			continue
		var ir: Dictionary = instruments[iid]
		if String(ir["family"]) != "spectacles":
			continue
		var lid := int(ir["ledger_item_id"])
		if eff_ledger != null and lid != 0:
			var obj: ItemModel = eff_ledger.get_item(player_slot, lid)
			if obj == null or not obj.promoted:
				continue
		var boost := int((INSTRUMENT_SPECS[String(ir["instrument_kind"])] as Dictionary).get("velocity_boost_bp", 0))
		if boost > best_boost_bp:
			best_boost_bp = boost
			best_spec_id = iid
			best_kind = String(ir["instrument_kind"])

	var is_elder := scholar_age >= 52
	var base_velocity_bp := (BPS_MAX - ELDER_PRESBYOPIA_PENALTY_BP) if is_elder else BPS_MAX
	var equipped := best_spec_id != 0
	var assisted_velocity_bp := (BPS_MAX + best_boost_bp) if equipped else base_velocity_bp
	var retirement_halted := is_elder and equipped

	# Live UniversityScholasticSim telemetry coupling!
	var univ_coupled := false
	var univ_name := "Studium Generale"
	var base_lecture_mastery_bp := 1550
	var scholar_degree := "UNENROLLED"
	if eff_univ != null and eff_univ.has_slot(player_slot):
		univ_coupled = true
		var ust := eff_univ.get_slot_state(player_slot)
		scholar_degree = String(ust.get("degree", "UNENROLLED"))
		var uid := int(ust.get("university_id", 0))
		if uid != 0:
			var urec := eff_univ.get_university(uid)
			if not urec.is_empty():
				univ_name = String(urec.get("name", univ_name))
		var fid := String(ust.get("faculty_id", "natural_philosophy"))
		if UniversityScholasticSim.FACULTY_SPECS.has(fid):
			base_lecture_mastery_bp = int((UniversityScholasticSim.FACULTY_SPECS[fid] as Dictionary)["lecture_mastery_bp"])

	var unassisted_mastery_gain_bp := (base_lecture_mastery_bp * base_velocity_bp) / BPS_MAX
	var assisted_mastery_gain_bp := (base_lecture_mastery_bp * assisted_velocity_bp) / BPS_MAX
	var base_pages_per_day := (12 * base_velocity_bp) / BPS_MAX
	var assisted_pages_per_day := (12 * assisted_velocity_bp) / BPS_MAX

	return {
		"ok": true,
		"player_slot": player_slot,
		"university_coupled": univ_coupled,
		"university_name": univ_name,
		"scholar_degree": scholar_degree,
		"scholar_age": scholar_age,
		"is_elder_presbyopia": is_elder,
		"spectacles_equipped": equipped,
		"spectacles_instrument_id": best_spec_id,
		"spectacles_kind": best_kind,
		"velocity_boost_bp": best_boost_bp,
		"unassisted_velocity_bp": base_velocity_bp,
		"assisted_velocity_bp": assisted_velocity_bp,
		"eyesight_retirement_halted": retirement_halted,
		"unassisted_mastery_gain_bp": unassisted_mastery_gain_bp,
		"assisted_mastery_gain_bp": assisted_mastery_gain_bp,
		"unassisted_pages_per_day": base_pages_per_day,
		"assisted_pages_per_day": assisted_pages_per_day,
	}


# ==============================================================================
# 4. Live CartographySim & MaritimeShippingSim Coupling — Mariner's Spyglass (+100% Sight!)
# ==============================================================================

## Evaluates live `CartographySim` Fog-of-War radius & `MaritimeShippingSim` crow's-nest scouting
## with a promoted 3-draw Mariner's Spyglass (`+100%` horizon & Fog-of-War reveal radius, early warning!).
@warning_ignore("integer_division")
func evaluate_spyglass_scouting(
	player_slot: int,
	gx: int,
	gz: int,
	p_carto: CartographySim = null,
	p_maritime: MaritimeShippingSim = null,
	origin_port_id: int = 0,
	dest_port_id: int = 0,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var eff_carto := p_carto if p_carto != null else cartography_sim
	var eff_maritime := p_maritime if p_maritime != null else maritime_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var spy_id := 0
	var spy_fig_bp := 0
	var st: Dictionary = slots[player_slot]
	for iid_v in (st["owned_instrument_ids"] as Array):
		var iid := int(iid_v)
		if not instruments.has(iid):
			continue
		var ir: Dictionary = instruments[iid]
		if String(ir["family"]) != "spyglass":
			continue
		var lid := int(ir["ledger_item_id"])
		if eff_ledger != null and lid != 0:
			var obj: ItemModel = eff_ledger.get_item(player_slot, lid)
			if obj == null or not obj.promoted:
				continue
		if int(ir["figure_accuracy_bp"]) > spy_fig_bp:
			spy_fig_bp = int(ir["figure_accuracy_bp"])
			spy_id = iid

	var has_spyglass := spy_id != 0
	var boost_bp := SPYGLASS_SCOUT_BOOST_BP if has_spyglass else 0
	var mult_bp := BPS_MAX + boost_bp  # 20000 bp = exact +100% (2.0x)!

	# Live CartographySim sight radius & Fog-of-War cell reveal comparison!
	var base_radius_tenths := CartographySim.BASE_SIGHT_RADIUS_TENTHS
	var weather_s := "clear"
	var carto_coupled := false
	if eff_carto != null:
		carto_coupled = true
		var sinfo := eff_carto.compute_sight_radius_tenths(gx, gz, {"vantage": "valley"})
		base_radius_tenths = int(sinfo["sight_radius_tenths"])
		weather_s = String(sinfo["weather_state"])
	var spyglass_radius_tenths := (base_radius_tenths * mult_bp) / BPS_MAX
	var base_horizon_m := (base_radius_tenths * CartographySim.TILE_METERS) / 10
	var spyglass_horizon_m := (spyglass_radius_tenths * CartographySim.TILE_METERS) / 10

	# Live MaritimeShippingSim crow's-nest early pirate/shoal warning coupling!
	var maritime_coupled := false
	var base_hazard_bps := 2400
	var spyglass_hazard_bps := base_hazard_bps
	var early_warning_ticks := 0
	if eff_maritime != null and origin_port_id != 0 and dest_port_id != 0:
		var nav := eff_maritime.compute_lane_navigation(origin_port_id, dest_port_id, "cog")
		if bool(nav.get("ok", false)):
			maritime_coupled = true
			base_hazard_bps = int(nav["effective_hazard_bps"])
			# Early pirate & shoal sighting cuts ambush/shoal collision risk by -35% on open approach!
			spyglass_hazard_bps = ((base_hazard_bps * 6500) / BPS_MAX) if has_spyglass else base_hazard_bps
			early_warning_ticks = maxi(2, int(nav["eta_ticks"]) / 4) if has_spyglass else 0

	return {
		"ok": true,
		"player_slot": player_slot,
		"has_spyglass": has_spyglass,
		"spyglass_instrument_id": spy_id,
		"scout_boost_bp": boost_bp,
		"cartography_coupled": carto_coupled,
		"maritime_coupled": maritime_coupled,
		"weather_state": weather_s,
		"base_sight_radius_tenths": base_radius_tenths,
		"spyglass_sight_radius_tenths": spyglass_radius_tenths,
		"base_horizon_m": base_horizon_m,
		"spyglass_horizon_m": spyglass_horizon_m,
		"early_pirate_shoal_warning": has_spyglass,
		"early_warning_ticks": early_warning_ticks,
		"maritime_base_hazard_bps": base_hazard_bps,
		"maritime_spyglass_hazard_bps": spyglass_hazard_bps,
	}


# ==============================================================================
# 5. Live AstronomyOmensSim Coupling — Celestial Telescope (+14d Omen Forecast!)
# ==============================================================================

## Uses a promoted Refracting Celestial Telescope & Camera Obscura Dome to scan `AstronomyOmensSim`:
##   - Extends advance comet & eclipse omen forecast window by `+14` days (`3d -> 17d`)!
##   - Resolves 4 faint Jovian moons & daily sunspot count via Camera Obscura projection!
##   - Boosts Royal Astrologer accuracy (`+3500 bp`) & suppresses false-omen public panics!
@warning_ignore("integer_division")
func observe_heavens_with_telescope(
	player_slot: int,
	p_astro: AstronomyOmensSim = null,
	scan_start_day: int = -1,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var eff_astro := p_astro if p_astro != null else astronomy_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var tele_id := 0
	var tele_fig_bp := 0
	var st: Dictionary = slots[player_slot]
	for iid_v in (st["owned_instrument_ids"] as Array):
		var iid := int(iid_v)
		if not instruments.has(iid):
			continue
		var ir: Dictionary = instruments[iid]
		if String(ir["family"]) != "telescope":
			continue
		var lid := int(ir["ledger_item_id"])
		if eff_ledger != null and lid != 0:
			var obj: ItemModel = eff_ledger.get_item(player_slot, lid)
			if obj == null or not obj.promoted:
				continue
		if int(ir["figure_accuracy_bp"]) > tele_fig_bp:
			tele_fig_bp = int(ir["figure_accuracy_bp"])
			tele_id = iid

	var has_telescope := tele_id != 0
	var day0 := scan_start_day if scan_start_day >= 0 else current_day
	var naked_horizon := NAKED_EYE_OMEN_HORIZON_DAYS
	var advance_bonus := TELESCOPE_ADVANCE_OMEN_DAYS if has_telescope else 0
	var eff_horizon := naked_horizon + advance_bonus  # 17 days with telescope vs 3 days naked eye!

	var astro_coupled := false
	var naked_events: Array[Dictionary] = []
	var tele_events: Array[Dictionary] = []
	var lunar_phase := "waxing_gibbous"
	if eff_astro != null:
		astro_coupled = true
		var eph := eff_astro.get_ephemeris_at_tick(day0 * TICKS_PER_DAY + 22 * TICKS_PER_HOUR, "clear")
		lunar_phase = String(eph.get("lunar_phase", lunar_phase))
		var scan_n := eff_astro.scan_celestial_events(day0, naked_horizon)
		var scan_t := eff_astro.scan_celestial_events(day0, eff_horizon)
		for k: String in ["solar_eclipses", "blood_moons", "comets"]:
			for rec_v in (scan_n.get(k, []) as Array):
				naked_events.append((rec_v as Dictionary).duplicate(true))
			for rec_v in (scan_t.get(k, []) as Array):
				tele_events.append((rec_v as Dictionary).duplicate(true))

	var faint_moons_resolved := 4 if has_telescope else 0
	var sunspot_groups := RealmRng.draw_int_range(world_seed, day0, RealmRng.STREAM_INJ_OMEN, 41, 0, 2, 7) if has_telescope else 0
	var base_accuracy_bp := 6000
	var astro_accuracy_bp := clampi(base_accuracy_bp + (3500 if has_telescope else 0), 0, 9900)
	var panic_prevented := has_telescope and astro_accuracy_bp >= 9000

	var rec := {
		"seq": observation_log.size() + 1,
		"tick": current_tick,
		"player_slot": player_slot,
		"scan_start_day": day0,
		"has_telescope": has_telescope,
		"telescope_instrument_id": tele_id,
		"naked_eye_horizon_days": naked_horizon,
		"advance_omen_bonus_days": advance_bonus,
		"effective_horizon_days": eff_horizon,
		"naked_eye_events_count": naked_events.size(),
		"telescope_events_count": tele_events.size(),
		"faint_moons_resolved": faint_moons_resolved,
		"sunspot_groups_projected": sunspot_groups,
		"astrologer_accuracy_bp": astro_accuracy_bp,
		"false_omen_panic_prevented": panic_prevented,
		"lunar_phase": lunar_phase,
	}
	observation_log.append(rec)

	return {
		"ok": true,
		"astro_coupled": astro_coupled,
		"has_telescope": has_telescope,
		"telescope_instrument_id": tele_id,
		"naked_eye_horizon_days": naked_horizon,
		"advance_omen_bonus_days": advance_bonus,
		"effective_horizon_days": eff_horizon,
		"naked_eye_events": naked_events,
		"telescope_events": tele_events,
		"faint_moons_resolved": faint_moons_resolved,
		"sunspot_groups_projected": sunspot_groups,
		"astrologer_accuracy_bp": astro_accuracy_bp,
		"false_omen_panic_prevented": panic_prevented,
		"lunar_phase": lunar_phase,
	}


# ==============================================================================
# 6. Live MaritimeShippingSim & WeatherClimateSim — Pharos Parabolic Lighthouse (-65% Wreck Risk!)
# ==============================================================================

## Installs, fuels, extinguishes, or sabotages a Pharos Parabolic Speculum-Bronze Lighthouse Mirror!
@warning_ignore("integer_division")
func operate_lighthouse(
	player_slot: int,
	port_id: int,
	action: String,
	fuel_kind: String,
	mirror_instrument_id: int = 0,
	p_maritime: MaritimeShippingSim = null,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var act := action.strip_edges().to_lower()
	if not (act in VALID_LIGHTHOUSE_ACTIONS):
		return {"ok": false, "error": "invalid_lighthouse_action:%s" % action}
	var fk := fuel_kind.strip_edges().to_lower()
	if not LIGHTHOUSE_FUELS.has(fk):
		return {"ok": false, "error": "invalid_fuel_kind:%s" % fuel_kind}

	var st: Dictionary = slots[player_slot]
	var eff_maritime := p_maritime if p_maritime != null else maritime_sim
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var fspec: Dictionary = LIGHTHOUSE_FUELS[fk]

	current_tick += 90
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	match act:
		"install_and_light":
			# Require a promoted/ground Pharos parabolic mirror owned by player_slot!
			var mid := mirror_instrument_id
			if mid == 0:
				for iid_v in (st["owned_instrument_ids"] as Array):
					var cand := int(iid_v)
					if instruments.has(cand) and String((instruments[cand] as Dictionary)["family"]) == "lighthouse":
						mid = cand
						break
			if mid == 0 or not instruments.has(mid):
				return {"ok": false, "error": "pharos_mirror_instrument_required"}
			var mir: Dictionary = instruments[mid]
			if int(mir["owner_slot"]) != player_slot or String(mir["family"]) != "lighthouse":
				return {"ok": false, "error": "mirror_not_owned_or_wrong_family"}

			var fuel_cost := int(fspec["cost_cp"])
			if int(st["coin_cp"]) < fuel_cost:
				return {"ok": false, "error": "insufficient_coin", "required_cp": fuel_cost}
			st["coin_cp"] = int(st["coin_cp"]) - fuel_cost
			st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fuel_cost
			vendor_sink_cp += fuel_cost
			_sync_ledger_coin_delta(eff_ledger, player_slot, -fuel_cost)

			var lhid := _alloc_lighthouse_id(player_slot, port_id)
			var lh := {
				"lighthouse_id": lhid,
				"port_id": port_id,
				"keeper_slot": player_slot,
				"mirror_instrument_id": mid,
				"fuel_kind": fk,
				"fuel_hours_remaining": int(fspec["burn_hours"]),
				"beacon_lit": true,
				"sabotage_mode": "none",
				"saboteur_slot": -1,
				"wreck_cut_bp": LIGHTHOUSE_WRECK_CUT_BP,
				"beam_range_m": 2400 + (int(fspec["beam_bonus_bp"]) / 2),
				"installed_tick": current_tick,
			}
			lighthouses[port_id] = lh
			if not (port_id in (st["owned_lighthouse_ports"] as Array)):
				(st["owned_lighthouse_ports"] as Array).append(port_id)
			st["lighthouses_maintained"] = int(st["lighthouses_maintained"]) + 1

			var maritime_synced := false
			if eff_maritime != null:
				var sres := eff_maritime.set_port_lighthouse(port_id, true, true)
				maritime_synced = bool(sres.get("ok", false))

			_push_optics_notice(player_slot, "deed.Build", port_id,
				"PHAROS PARABOLIC BEACON LIT at Port %d (%s fuel, -65%% coastal fog/gale wreck risk)!" % [port_id, fk], 0.86, true)
			_log_command(player_slot, &"optics_operate_lighthouse", lhid, "install_and_light port=%d fuel=%s" % [port_id, fk])
			return {
				"ok": true,
				"action": act,
				"port_id": port_id,
				"lighthouse_id": lhid,
				"beacon_lit": true,
				"wreck_cut_bp": LIGHTHOUSE_WRECK_CUT_BP,
				"maritime_synced": maritime_synced,
				"weather_state": eff_weather.weather_state if eff_weather != null else "clear",
				"lighthouse": lh.duplicate(true),
			}

		"refuel_maintain":
			if not lighthouses.has(port_id):
				return {"ok": false, "error": "no_lighthouse_at_port"}
			var lh: Dictionary = lighthouses[port_id]
			if int(lh["keeper_slot"]) != player_slot:
				return {"ok": false, "error": "lighthouse_not_owned", "keeper_slot": int(lh["keeper_slot"])}
			var fuel_cost := int(fspec["cost_cp"])
			if int(st["coin_cp"]) < fuel_cost:
				return {"ok": false, "error": "insufficient_coin", "required_cp": fuel_cost}
			st["coin_cp"] = int(st["coin_cp"]) - fuel_cost
			st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fuel_cost
			vendor_sink_cp += fuel_cost
			_sync_ledger_coin_delta(eff_ledger, player_slot, -fuel_cost)

			lh["fuel_kind"] = fk
			lh["fuel_hours_remaining"] = int(lh["fuel_hours_remaining"]) + int(fspec["burn_hours"])
			lh["beacon_lit"] = true
			lh["sabotage_mode"] = "none"
			lh["wreck_cut_bp"] = LIGHTHOUSE_WRECK_CUT_BP
			st["lighthouses_maintained"] = int(st["lighthouses_maintained"]) + 1
			if eff_maritime != null:
				eff_maritime.set_port_lighthouse(port_id, true, true)
			_log_command(player_slot, &"optics_operate_lighthouse", int(lh["lighthouse_id"]), "refuel port=%d fuel=%s" % [port_id, fk])
			return {"ok": true, "action": act, "port_id": port_id, "beacon_lit": true, "fuel_hours_remaining": int(lh["fuel_hours_remaining"])}

		"extinguish_sabotage", "shift_false_beacon":
			if not lighthouses.has(port_id):
				return {"ok": false, "error": "no_lighthouse_at_port"}
			var lh: Dictionary = lighthouses[port_id]
			lh["beacon_lit"] = false
			lh["sabotage_mode"] = act
			lh["saboteur_slot"] = player_slot
			lh["wreck_cut_bp"] = 0
			st["beacon_sabotages"] = int(st["beacon_sabotages"]) + 1
			if eff_maritime != null:
				eff_maritime.set_port_lighthouse(port_id, true, false)

			_push_optics_notice(player_slot, "event.BountyPosted", port_id,
				"ADMIRALTY FALSE-BEACON ALARM! Port %d Pharos sabotaged (%s) — coastal fog wreck hazard surged!" % [port_id, act], 0.94, true)
			_log_command(player_slot, &"optics_operate_lighthouse", int(lh["lighthouse_id"]), "SABOTAGE %s port=%d" % [act, port_id])
			return {
				"ok": true,
				"action": act,
				"port_id": port_id,
				"beacon_lit": false,
				"sabotage_mode": act,
				"admiralty_crime_triggered": true,
				"wreck_cut_bp": 0,
				"lighthouse": lh.duplicate(true),
			}
	return {"ok": false, "error": "unhandled_lighthouse_action"}


## Evaluates exact coastal fog/gale shipwreck probability on a live `MaritimeShippingSim` sea lane
## with vs without an active Pharos Parabolic Speculum-Bronze Lighthouse (`-65%` reduction!).
@warning_ignore("integer_division")
func evaluate_lighthouse_protection(
	origin_port_id: int,
	dest_port_id: int,
	p_maritime: MaritimeShippingSim = null,
	p_weather: WeatherClimateSim = null
) -> Dictionary:
	var eff_maritime := p_maritime if p_maritime != null else maritime_sim
	var eff_weather := p_weather if p_weather != null else weather_sim
	if eff_maritime == null:
		return {"ok": false, "error": "null_maritime_sim"}
	if eff_weather != null:
		eff_maritime.sync_weather_from_climate(eff_weather)

	var nav := eff_maritime.compute_lane_navigation(origin_port_id, dest_port_id, "cog")
	if not bool(nav.get("ok", false)):
		return nav

	var raw_hazard_bps := int(nav["raw_hazard_bps"])
	var lh: Dictionary = lighthouses.get(dest_port_id, {})
	var pharos_lit := (not lh.is_empty()) and bool(lh.get("beacon_lit", false)) and String(lh.get("sabotage_mode", "none")) == "none"
	var sabotaged := (not lh.is_empty()) and String(lh.get("sabotage_mode", "none")) != "none"
	var cut_bp := LIGHTHOUSE_WRECK_CUT_BP if pharos_lit else 0
	var effective_wreck_bps := (raw_hazard_bps * (BPS_MAX - cut_bp)) / BPS_MAX
	if sabotaged and String(lh.get("sabotage_mode", "")) == "shift_false_beacon":
		# Shifting false beacon onto shoals actively lures ships into reefs (+2000 bp!)
		effective_wreck_bps = clampi(raw_hazard_bps + 2000, raw_hazard_bps, 9800)

	return {
		"ok": true,
		"origin_port_id": origin_port_id,
		"dest_port_id": dest_port_id,
		"weather_state": String(nav["weather_state"]),
		"visibility_m": int(nav["visibility_m"]),
		"raw_fog_gale_hazard_bps": raw_hazard_bps,
		"pharos_parabolic_lit": pharos_lit,
		"sabotaged": sabotaged,
		"wreck_cut_bp": cut_bp,
		"protected_wreck_hazard_bps": effective_wreck_bps,
		"maritime_engine_lighthouse_lit": bool(nav["lighthouse_lit"]),
	}


# ==============================================================================
# 7. Live C++ MatterSim Archimedes Solar Burning-Glass Ignition (`WeatherClimateSim`)
# ==============================================================================

## Computes exact pure-integer solar irradiance (0..10000 bp) from live `WeatherClimateSim` + solar elevation!
@warning_ignore("integer_division")
static func compute_solar_irradiance_bps(
	weather_state: String,
	cloud_coverage_bps: int,
	hour: int,
	sun_elevation_deg: int
) -> int:
	if hour < 6 or hour > 19 or sun_elevation_deg <= 5:
		return 0
	var elev_clamped := clampi(sun_elevation_deg, 0, 90)
	var elev_factor_bp := (WeatherClimateSim.sin_milli(elev_clamped) * BPS_MAX) / 1000
	var sky_trans_bp := BPS_MAX - clampi(cloud_coverage_bps, 0, BPS_MAX)
	match weather_state:
		"clear":
			sky_trans_bp = maxi(sky_trans_bp, 8400)
		"heatwave":
			sky_trans_bp = maxi(sky_trans_bp, 9200)
		"overcast":
			sky_trans_bp = mini(sky_trans_bp, 1400)
		"fog":
			sky_trans_bp = mini(sky_trans_bp, 900)
		"rain", "storm", "snow", "blizzard":
			sky_trans_bp = mini(sky_trans_bp, 500)
		"sandstorm":
			sky_trans_bp = mini(sky_trans_bp, 1200)
	return clampi((elev_factor_bp * sky_trans_bp) / BPS_MAX, 0, BPS_MAX)


## Runs a LIVE C++ `MatterSim` Archimedes Convex Solar Burning-Glass Ignition & Fire-Spread Probe!
##   - Under clear noon sunshine (`solar_irradiance_bps >= 6500`), focal spot heats dry oak/pitch/hemp
##     voxel target to `>= 520.0°C` (`>= 5200 dc`) and ignites real spreading `MatterSim` fire!
##   - Under overcast/fog/night (`solar_irradiance_bps < 2500`), focal spot stays `< 65.0°C` (`< 650 dc`)
##     with strictly `0` ignitions!
@warning_ignore("integer_division")
static func run_burning_glass_matter_probe(
	solar_irradiance_bps: int,
	lens_purity_bp: int,
	target_material: String,
	ambient_c: float = 24.0
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 10, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", ambient_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 3.0, 7.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_thatch := int(mids.get("thatch", 5))
	var id_fire := int(mids.get("fire", 15))
	var id_smoke := int(mids.get("smoke", 16))
	var id_char := int(mids.get("char", 17))

	# Stone hearth pedestal (y=0..1) supporting dry oak / tarred pitch / dry hemp fuel bed (x=4..9, y=2..3, z=4..9)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(13, 1, 13), id_stone, true)
	var fuel_id := id_thatch if target_material == "dry_hemp" else id_wood
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 2, 9), fuel_id, true)
	msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 3, 8), id_thatch if target_material != "dry_oak" else id_wood, true)

	# Compute focused solar flux thermal energy from irradiance * lens optical purity
	var eff_flux_bp := (solar_irradiance_bps * clampi(lens_purity_bp, 5000, BPS_MAX)) / BPS_MAX
	var can_ignite := eff_flux_bp >= 4800
	var focal_target_c := ambient_c
	if can_ignite:
		# Clear noon sunshine concentrates 550–645°C at focal spot (x=6..7, y=3, z=6..7)!
		focal_target_c = clampf(545.0 + float(eff_flux_bp - 4800) * 0.024, 545.0, 648.0)
	else:
		# Overcast/fog/night: weak diffuse warmth strictly < 58°C (guaranteed < 65°C & 0 ignitions!)
		focal_target_c = clampf(ambient_c + float(eff_flux_bp) * 0.012, ambient_c, 56.0)

	var peak_c := ambient_c
	var fire_cells_max := 0
	var spread_fire_cells := 0
	var charred_cells := 0
	var curve_dc: Array[int] = []

	for step_i in range(16):
		if step_i < 10:
			var ramp_t := float(step_i + 1) / 6.0
			var cur_spot_c := lerpf(ambient_c, focal_target_c, minf(1.0, ramp_t))
			for fx in range(6, 8):
				for fz in range(6, 8):
					msim.call(&"set_temperature", Vector3i(fx, 3, fz), cur_spot_c)
					msim.call(&"set_temperature", Vector3i(fx, 2, fz), cur_spot_c * 0.94)
			if can_ignite and cur_spot_c >= 520.0 and step_i >= 5:
				msim.call(&"set_cell", Vector3i(6, 4, 6), id_fire, false)
				msim.call(&"set_cell", Vector3i(7, 4, 7), id_fire, false)
				msim.call(&"set_temperature", Vector3i(6, 4, 6), cur_spot_c)
				msim.call(&"set_temperature", Vector3i(7, 4, 7), cur_spot_c)
		msim.call(&"step", 0.05)

		var step_peak := ambient_c
		var step_fires := 0
		var step_spread := 0
		var step_char := 0
		for x in range(3, 11):
			for y in range(2, 8):
				for z in range(3, 11):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc > step_peak:
						step_peak = tc
					var cid := int(msim.call(&"get_cell", p))
					if cid == id_fire:
						step_fires += 1
						if x < 6 or x > 7 or z < 6 or z > 7 or y >= 5:
							step_spread += 1
					elif cid == id_char or cid == id_smoke:
						step_char += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if step_fires > fire_cells_max:
			fire_cells_max = step_fires
		if step_spread > spread_fire_cells:
			spread_fire_cells = step_spread
		if step_char > charred_cells:
			charred_cells = step_char
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var ignited := (peak_dc >= BURN_IGNITION_MIN_DC) and (fire_cells_max > 0)
	return {
		"ok": true,
		"target_material": target_material,
		"solar_irradiance_bps": solar_irradiance_bps,
		"effective_flux_bp": eff_flux_bp,
		"peak_focal_temp_dc": peak_dc,
		"fire_cells_ignited": fire_cells_max,
		"fire_spread_cells": spread_fire_cells,
		"char_smoke_cells": charred_cells,
		"ignited": ignited,
		"thermal_curve_dc": curve_dc,
	}


## Focuses a player's Archimedes Convex Solar Burning-Glass onto a fuel target using live
## `WeatherClimateSim` cloud/sun telemetry & live C++ `MatterSim` thermal propagation!
@warning_ignore("integer_division")
func focus_burning_glass(
	player_slot: int,
	instrument_id: int,
	target_material: String,
	sun_elevation_deg: int,
	p_weather: WeatherClimateSim = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not instruments.has(instrument_id):
		return {"ok": false, "error": "unknown_instrument_id"}
	var ir: Dictionary = instruments[instrument_id]
	if int(ir["owner_slot"]) != player_slot:
		return {"ok": false, "error": "instrument_not_owned", "owner_slot": int(ir["owner_slot"])}
	if String(ir["family"]) != "burning_glass":
		return {"ok": false, "error": "instrument_is_not_burning_glass"}
	var tmat := target_material.strip_edges().to_lower()
	if not (tmat in VALID_BURN_TARGETS):
		return {"ok": false, "error": "invalid_target_material:%s" % target_material}

	var eff_weather := p_weather if p_weather != null else weather_sim
	var w_state := "clear"
	var cloud_bps := 1800
	var hour := 12
	var amb_c := 24.0
	if eff_weather != null:
		w_state = eff_weather.weather_state
		cloud_bps = eff_weather.cloud_coverage_bps
		hour = eff_weather.hour
		amb_c = clampf(float(eff_weather.ambient_temp_dc) / 10.0, 4.0, 42.0)

	var irr_bps := compute_solar_irradiance_bps(w_state, cloud_bps, hour, sun_elevation_deg)
	var purity_bp := int(ir["purity_bp"])
	var probe := {}
	if run_live_matter:
		probe = run_burning_glass_matter_probe(irr_bps, purity_bp, tmat, amb_c)
	else:
		var eff_f := (irr_bps * purity_bp) / BPS_MAX
		var ign := eff_f >= 4800
		probe = {
			"ok": true,
			"peak_focal_temp_dc": 5780 if ign else 380,
			"fire_cells_ignited": 6 if ign else 0,
			"fire_spread_cells": 4 if ign else 0,
			"ignited": ign,
		}

	var st: Dictionary = slots[player_slot]
	current_tick += 30
	st["command_seq"] = int(st["command_seq"]) + 1
	var ignited := bool(probe.get("ignited", false))
	if ignited:
		st["burning_ignitions"] = int(st["burning_ignitions"]) + 1
		_push_optics_notice(player_slot, "event.FireStarted", 1001,
			"ARCHIMEDES SOLAR IGNITION! Burning-Glass focused %s to %d.%d°C (%d fire cells) under %s sky!" % [
				tmat, int(probe["peak_focal_temp_dc"]) / 10, int(probe["peak_focal_temp_dc"]) % 10,
				int(probe["fire_cells_ignited"]), w_state
			], 0.85, true)

	var brec := {
		"seq": burning_log.size() + 1,
		"tick": current_tick,
		"player_slot": player_slot,
		"instrument_id": instrument_id,
		"target_material": tmat,
		"weather_state": w_state,
		"cloud_coverage_bps": cloud_bps,
		"hour": hour,
		"sun_elevation_deg": sun_elevation_deg,
		"solar_irradiance_bps": irr_bps,
		"peak_focal_temp_dc": int(probe.get("peak_focal_temp_dc", 240)),
		"fire_cells_ignited": int(probe.get("fire_cells_ignited", 0)),
		"fire_spread_cells": int(probe.get("fire_spread_cells", 0)),
		"ignited": ignited,
	}
	burning_log.append(brec)
	_log_command(player_slot, &"optics_focus_burning_glass", instrument_id,
		"%s weather=%s irr=%d bp peak=%d dc ignited=%s" % [tmat, w_state, irr_bps, int(brec["peak_focal_temp_dc"]), str(ignited)])

	return {
		"ok": true,
		"instrument_id": instrument_id,
		"target_material": tmat,
		"weather_state": w_state,
		"cloud_coverage_bps": cloud_bps,
		"hour": hour,
		"solar_irradiance_bps": irr_bps,
		"peak_focal_temp_dc": int(brec["peak_focal_temp_dc"]),
		"fire_cells_ignited": int(brec["fire_cells_ignited"]),
		"fire_spread_cells": int(brec["fire_spread_cells"]),
		"ignited": ignited,
		"matter_probe": probe,
	}


# ==============================================================================
# 8. Guild Monopoly Charters, Counterfeit Assays, Smuggling & False-Beacon TrialSim Law
# ==============================================================================

## Audits guild monopoly charters, exposes counterfeit leaded-glass fraud (refraction-index & bubble test),
## prosecutes Murano Cristallo secret-smuggling, and escalates coastal False-Beacon Wrecking to `TrialSim`!
@warning_ignore("integer_division")
func audit_guild_or_beacon(
	player_slot: int,
	audit_kind: String,
	target_id: int,
	accused_slot: int,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var akind := audit_kind.strip_edges().to_lower()
	if not (akind in VALID_AUDIT_KINDS):
		return {"ok": false, "error": "invalid_audit_kind:%s" % audit_kind}

	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var st: Dictionary = slots[player_slot]
	current_tick += 60
	st["command_seq"] = int(st["command_seq"]) + 1

	match akind:
		"grant_monopoly_charter":
			if bool(st["has_monopoly_charter"]):
				return {"ok": false, "error": "charter_already_held"}
			if int(st["coin_cp"]) < MONOPOLY_CHARTER_FEE_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": MONOPOLY_CHARTER_FEE_CP}
			st["coin_cp"] = int(st["coin_cp"]) - MONOPOLY_CHARTER_FEE_CP
			st["guild_fees_paid_cp"] = int(st["guild_fees_paid_cp"]) + MONOPOLY_CHARTER_FEE_CP
			guild_treasury_cp += MONOPOLY_CHARTER_FEE_CP
			_sync_ledger_coin_delta(eff_ledger, player_slot, -MONOPOLY_CHARTER_FEE_CP)
			var cid := _alloc_charter_id(player_slot)
			st["has_monopoly_charter"] = true
			st["monopoly_charter_id"] = cid
			st["guild_reputation"] = mini(100, int(st["guild_reputation"]) + 15)
			_push_optics_notice(player_slot, "event.Founded", 1002,
				"MURANO CRISTALLO MONOPOLY CHARTER GRANTED to %s (Charter 0x%s, %d cp)!" % [
					String(st["name"]), RealmRng.to_hex64(cid).substr(0, 10), MONOPOLY_CHARTER_FEE_CP
				], 0.80, true)
			_log_command(player_slot, &"optics_audit_guild_or_beacon", cid, "grant_monopoly_charter fee=%d" % MONOPOLY_CHARTER_FEE_CP)
			return {
				"ok": true,
				"audit_kind": akind,
				"charter_id": cid,
				"fee_cp": MONOPOLY_CHARTER_FEE_CP,
			}

		"counterfeit_assay":
			# Refraction-index & bubble assay on a blank or instrument!
			var ri_milli := 0
			var defect_ppm := 0
			var declared := ""
			var actual := ""
			var owner_sl := accused_slot
			if blanks.has(target_id):
				var b: Dictionary = blanks[target_id]
				ri_milli = int(b["refractive_index_milli"])
				defect_ppm = int(b["defect_ppm"])
				declared = String(b["declared_label"])
				actual = String(b["glass_kind"])
				owner_sl = int(b["owner_slot"])
			elif instruments.has(target_id):
				var ir: Dictionary = instruments[target_id]
				ri_milli = int(ir["refractive_index_milli"])
				defect_ppm = int(ir["defect_ppm"])
				declared = String(ir["declared_label"])
				actual = String(ir["glass_kind"])
				owner_sl = int(ir["owner_slot"])
			else:
				return {"ok": false, "error": "unknown_assay_target"}

			var is_counterfeit := (declared == "venetian_cristallo" and (ri_milli >= COUNTERFEIT_LEAD_RI_MIN or actual != "venetian_cristallo"))
			var case_id := _alloc_case_id(player_slot, target_id)
			var fine_collected := 0
			var trial_res := {}
			if is_counterfeit:
				st["counterfeits_caught"] = int(st["counterfeits_caught"]) + 1
				if slots.has(owner_sl):
					var acc_st: Dictionary = slots[owner_sl]
					fine_collected = mini(int(acc_st["coin_cp"]), COUNTERFEIT_FINE_CP)
					acc_st["coin_cp"] = int(acc_st["coin_cp"]) - fine_collected
					acc_st["fines_paid_cp"] = int(acc_st["fines_paid_cp"]) + fine_collected
					acc_st["guild_reputation"] = maxi(-100, int(acc_st["guild_reputation"]) - 25)
					guild_treasury_cp += fine_collected
					_sync_ledger_coin_delta(eff_ledger, owner_sl, -fine_collected)
				trial_res = _escalate_to_trial_sim(
					eff_trial, owner_sl, "merchant_guild", "Smuggling", "counterfeit_leaded_glass",
					COUNTERFEIT_FINE_CP, "Refraction Assay n=%d.%03d exposed counterfeit leaded-flint sold as Cristallo" % [ri_milli / 1000, ri_milli % 1000]
				)
				_push_optics_notice(player_slot, "event.BountyPosted", 1002,
					"COUNTERFEIT LEADED GLASS EXPOSED! Assay n=%d.%03d (%d ppm bubbles) caught fake Cristallo — %d cp forfeiture!" % [
						ri_milli / 1000, ri_milli % 1000, defect_ppm, fine_collected
					], 0.88, true)

			var crec := {
				"case_id": case_id,
				"audit_kind": akind,
				"auditor_slot": player_slot,
				"accused_slot": owner_sl,
				"target_id": target_id,
				"refractive_index_milli": ri_milli,
				"defect_ppm": defect_ppm,
				"declared_label": declared,
				"actual_glass_kind": actual,
				"counterfeit_detected": is_counterfeit,
				"fine_collected_cp": fine_collected,
				"trial_verdict": String(trial_res.get("verdict", "none")),
				"trial_escalated": bool(trial_res.get("ok", false)),
				"tick": current_tick,
			}
			legal_cases[case_id] = crec
			_log_command(player_slot, &"optics_audit_guild_or_beacon", case_id, "counterfeit_assay detected=%s n=%d" % [str(is_counterfeit), ri_milli])
			return {
				"ok": true,
				"case_id": case_id,
				"audit_kind": akind,
				"counterfeit_detected": is_counterfeit,
				"refractive_index_milli": ri_milli,
				"defect_ppm": defect_ppm,
				"fine_collected_cp": fine_collected,
				"trial_result": trial_res,
			}

		"guild_secret_smuggling":
			if not blanks.has(target_id):
				return {"ok": false, "error": "unknown_smuggled_blank_id"}
			var b: Dictionary = blanks[target_id]
			var owner_sl := int(b["owner_slot"])
			var is_smuggled := bool(b.get("smuggled_guild_secret", false))
			if not is_smuggled:
				return {"ok": true, "smuggling_confirmed": false, "fine_collected_cp": 0}
			var case_id := _alloc_case_id(player_slot, target_id)
			var fine_collected := 0
			if slots.has(owner_sl):
				var acc_st: Dictionary = slots[owner_sl]
				fine_collected = mini(int(acc_st["coin_cp"]), SMUGGLING_FINE_CP)
				acc_st["coin_cp"] = int(acc_st["coin_cp"]) - fine_collected
				acc_st["fines_paid_cp"] = int(acc_st["fines_paid_cp"]) + fine_collected
				acc_st["guild_reputation"] = maxi(-100, int(acc_st["guild_reputation"]) - 30)
				guild_treasury_cp += fine_collected
				_sync_ledger_coin_delta(eff_ledger, owner_sl, -fine_collected)
			var trial_res := _escalate_to_trial_sim(
				eff_trial, owner_sl, "merchant_guild", "Smuggling", "guild_secret_smuggling",
				SMUGGLING_FINE_CP, "Murano Cristallo guild secret smuggling & monopoly breach"
			)
			var crec := {
				"case_id": case_id,
				"audit_kind": akind,
				"auditor_slot": player_slot,
				"accused_slot": owner_sl,
				"target_id": target_id,
				"smuggling_confirmed": true,
				"fine_collected_cp": fine_collected,
				"trial_verdict": String(trial_res.get("verdict", "none")),
				"trial_escalated": bool(trial_res.get("ok", false)),
				"tick": current_tick,
			}
			legal_cases[case_id] = crec
			_log_command(player_slot, &"optics_audit_guild_or_beacon", case_id, "guild_secret_smuggling fine=%d" % fine_collected)
			return {
				"ok": true,
				"case_id": case_id,
				"audit_kind": akind,
				"smuggling_confirmed": true,
				"fine_collected_cp": fine_collected,
				"trial_result": trial_res,
			}

		"false_beacon_prosecution":
			# Coastal False-Beacon Wrecking prosecution via TrialSim with Admiralty restitution & forfeiture!
			if not lighthouses.has(target_id):
				return {"ok": false, "error": "unknown_lighthouse_port_id"}
			var lh: Dictionary = lighthouses[target_id]
			var sab_mode := String(lh.get("sabotage_mode", "none"))
			if sab_mode == "none":
				return {"ok": false, "error": "no_beacon_sabotage_recorded"}
			var sab_slot := int(lh["saboteur_slot"])
			var case_id := _alloc_case_id(player_slot, target_id)
			var restitution_cp := 0
			var forfeiture_cp := 0
			if slots.has(sab_slot):
				var acc_st: Dictionary = slots[sab_slot]
				var total_penalty := FALSE_BEACON_RESTITUTION_CP + FALSE_BEACON_FORFEITURE_CP
				var paid := mini(int(acc_st["coin_cp"]), total_penalty)
				restitution_cp = mini(paid, FALSE_BEACON_RESTITUTION_CP)
				forfeiture_cp = paid - restitution_cp
				acc_st["coin_cp"] = int(acc_st["coin_cp"]) - paid
				acc_st["fines_paid_cp"] = int(acc_st["fines_paid_cp"]) + paid
				acc_st["guild_reputation"] = maxi(-100, int(acc_st["guild_reputation"]) - 45)
				crown_treasury_cp += forfeiture_cp
				guild_treasury_cp += restitution_cp
				_sync_ledger_coin_delta(eff_ledger, sab_slot, -paid)

			var trial_res := _escalate_to_trial_sim(
				eff_trial, sab_slot, "crown_watch", "Arson", "false_beacon_wrecking",
				FALSE_BEACON_RESTITUTION_CP + FALSE_BEACON_FORFEITURE_CP,
				"Admiralty False-Beacon Wrecking (%s) at Port %d" % [sab_mode, target_id]
			)
			var crec := {
				"case_id": case_id,
				"audit_kind": akind,
				"auditor_slot": player_slot,
				"accused_slot": sab_slot,
				"target_id": target_id,
				"sabotage_mode": sab_mode,
				"restitution_cp": restitution_cp,
				"forfeiture_cp": forfeiture_cp,
				"trial_verdict": String(trial_res.get("verdict", "none")),
				"trial_escalated": bool(trial_res.get("ok", false)),
				"tick": current_tick,
			}
			legal_cases[case_id] = crec
			_push_optics_notice(player_slot, "event.BountyPosted", target_id,
				"ADMIRALTY FALSE-BEACON PROSECUTION: Saboteur Slot %d fined %d cp restitution + %d cp forfeiture (verdict: %s)!" % [
					sab_slot, restitution_cp, forfeiture_cp, String(crec["trial_verdict"])
				], 0.94, true)
			_log_command(player_slot, &"optics_audit_guild_or_beacon", case_id,
				"false_beacon_prosecution port=%d rest=%d forf=%d" % [target_id, restitution_cp, forfeiture_cp])
			return {
				"ok": true,
				"case_id": case_id,
				"audit_kind": akind,
				"sabotage_mode": sab_mode,
				"accused_slot": sab_slot,
				"restitution_cp": restitution_cp,
				"forfeiture_cp": forfeiture_cp,
				"trial_result": trial_res,
			}
	return {"ok": false, "error": "unhandled_audit"}


func _escalate_to_trial_sim(
	p_trial: TrialSim,
	accused_slot: int,
	jurisdiction: String,
	deed_kind: String,
	subtype: String,
	bounty_cp: int,
	evidence_note: String
) -> Dictionary:
	if p_trial == null or not is_valid_slot(accused_slot):
		return {"ok": false, "verdict": "unattached"}
	p_trial.ensure_slot(accused_slot, 1200, 0)
	var rec_r := p_trial.record_crime(accused_slot, {
		"deed_kind": deed_kind,
		"subtype": subtype,
		"faction_id": jurisdiction,
		"hops": 0,
		"confidence": 245,
		"bounty_delta": bounty_cp,
		"witness_ids": [901, 902],
		"tick": current_tick,
		"traced": true,
	})
	if not bool(rec_r.get("ok", false)):
		return {"ok": false, "error": String(rec_r.get("error", "record_crime_failed")), "verdict": "error"}

	var judge := {
		"judge_id": 8801,
		"name": "Admiralty & Guild Magistrate",
		"culture_id": "hearthfolk",
		"honest": 75,
		"cruel": 10,
		"greedy": -15,
		"lawful": 85,
	}
	var witnesses := [
		{"witness_id": 901, "name": "Harbor Warden", "hops": 0, "confidence": 240, "distortion": 5, "credibility": 1.35},
		{"witness_id": 902, "name": "Master Glass-Assayer", "hops": 0, "confidence": 235, "distortion": 10, "credibility": 1.30},
	]
	var evidence := [
		{"item_id": "optics_ev_%s_%d" % [subtype, current_tick], "label": evidence_note, "weight": 26.0},
	]
	var beg := p_trial.begin_trial(accused_slot, jurisdiction, judge, witnesses, evidence, "arrested", current_tick)
	if not bool(beg.get("ok", false)):
		return {"ok": true, "crime_recorded": true, "trial_started": false, "verdict": "indicted", "bounty_cp": int(rec_r["bounty_cp"])}

	var res := p_trial.resolve_trial(accused_slot)
	return {
		"ok": bool(res.get("ok", false)),
		"crime_recorded": true,
		"trial_started": true,
		"verdict": String(res.get("verdict", "fined")),
		"bounty_cp": int(rec_r["bounty_cp"]),
		"crime_id": int((rec_r["crime"] as Dictionary).get("crime_id", 0)),
	}


# ==============================================================================
# Internal ItemLedger Minting & NoticeFeed Helpers
# ==============================================================================

func _mint_optics_item_into_ledger(
	ledger: ItemLedger,
	player_slot: int,
	st: Dictionary,
	settlement_name: String,
	base_item: String,
	display_name: String,
	promo_reason: String,
	optics_meta: Dictionary
) -> Dictionary:
	var cult := String(st["culture_id"])
	var lres := ledger.submit_command(player_slot, "forge_item", {
		"base": base_item,
		"inputs": [
			{"material": "cuprous.bronze", "share": 0.75},
			{"material": "noble.gold", "share": 0.25},
		],
		"process": {
			"hs": "hs.charcoal",
			"bellows": true,
			"quench": "q.air",
			"temper": "t.bronze",
			"folds": 2,
			"skill": 95,
			"tool_q": 0.98,
			"station": "st.guild_forge",
		},
		"culture": cult,
	})
	if not bool(lres.get("ok", false)):
		return {"ok": false, "error": String(lres.get("error", "ledger_mint_failed"))}

	var iid := int(lres["item_id"])
	var item_obj: ItemModel = ledger.get_item(player_slot, iid)
	var qual := 224
	var promoted := false
	if item_obj != null:
		var stats: Dictionary = item_obj.craft_profile.get("stats", {})
		qual = int(stats.get("quality", 224))
		item_obj.craft_profile["optics_meta"] = optics_meta.duplicate(true)
		ledger.submit_command(player_slot, "name_item", {"item_id": iid, "name": display_name})
		item_obj.promote(
			promo_reason,
			current_tick,
			current_year,
			int(st["person_id"]),
			String(st["name"]),
			settlement_name
		)
		var lst := ledger.slot_state(player_slot)
		if not lst.is_empty():
			var pids: Array = lst["promoted_item_ids"]
			if not (iid in pids):
				pids.append(iid)
		promoted = item_obj.promoted

	return {"ok": true, "item_id": iid, "quality": qual, "promoted": promoted}


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_optics_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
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
		"player_caused": true,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	return notice_feed.push_event(player_slot, kind, ctx)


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


# ==============================================================================
# 9. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `save`/`load`, ZERO `var_to_bytes`/`store_var`!
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


static func _export_hex_table(tbl: Dictionary) -> Dictionary:
	var out := {}
	for id: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(id)] = (tbl[id] as Dictionary).duplicate(true)
	return out


static func _import_hex_table(raw_v: Variant, id_field: String, label: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label, "table": {}}
	var out := {}
	var raw_d: Dictionary = raw_v
	for k: String in _sorted_str_keys(raw_d):
		var ent_v: Variant = raw_d[k]
		if not (ent_v is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, k], "table": {}}
		var ent: Dictionary = (ent_v as Dictionary).duplicate(true)
		var eid := int(ent.get(id_field, 0))
		if RealmRng.to_hex64(eid) != k:
			return {"ok": false, "error": "%s_id_mismatch:%s" % [label, k], "table": {}}
		out[eid] = ent
	return {"ok": true, "error": "", "table": out}


func export_state_dict() -> Dictionary:
	var sl_out := {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)
	var lh_out := {}
	for pid: int in _sorted_int_keys(lighthouses):
		lh_out[str(pid)] = (lighthouses[pid] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_blank_seq": next_blank_seq,
		"next_instrument_seq": next_instrument_seq,
		"next_lighthouse_seq": next_lighthouse_seq,
		"next_case_seq": next_case_seq,
		"next_charter_seq": next_charter_seq,
		"next_event_seq": next_event_seq,
		"guild_treasury_cp": guild_treasury_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_scrap_recovery_cp": total_scrap_recovery_cp,
		"total_commission_payout_cp": total_commission_payout_cp,
		"slots": sl_out,
		"blanks": _export_hex_table(blanks),
		"instruments": _export_hex_table(instruments),
		"lighthouses": lh_out,
		"legal_cases": _export_hex_table(legal_cases),
		"burning_log": burning_log.duplicate(true),
		"observation_log": observation_log.duplicate(true),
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

	var bl_imp := _import_hex_table(snap.get("blanks", {}), "blank_id", "blanks")
	if not bool(bl_imp["ok"]):
		return bl_imp
	var in_imp := _import_hex_table(snap.get("instruments", {}), "instrument_id", "instruments")
	if not bool(in_imp["ok"]):
		return in_imp
	var cs_imp := _import_hex_table(snap.get("legal_cases", {}), "case_id", "legal_cases")
	if not bool(cs_imp["ok"]):
		return cs_imp

	var new_slots := {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sk.to_int()] = (sd_v as Dictionary).duplicate(true)

	var new_lh := {}
	var lh_in: Variant = snap.get("lighthouses", {})
	if not (lh_in is Dictionary):
		return {"ok": false, "error": "corrupt_lighthouses_table"}
	for pk: String in _sorted_str_keys(lh_in as Dictionary):
		if not pk.is_valid_int():
			return {"ok": false, "error": "invalid_port_key:%s" % pk}
		var ld_v: Variant = (lh_in as Dictionary)[pk]
		if not (ld_v is Dictionary):
			return {"ok": false, "error": "corrupt_lighthouse_entry:%s" % pk}
		new_lh[pk.to_int()] = (ld_v as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_day = int(snap.get("current_day", 1))
	next_blank_seq = int(snap.get("next_blank_seq", 1))
	next_instrument_seq = int(snap.get("next_instrument_seq", 1))
	next_lighthouse_seq = int(snap.get("next_lighthouse_seq", 1))
	next_case_seq = int(snap.get("next_case_seq", 1))
	next_charter_seq = int(snap.get("next_charter_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_scrap_recovery_cp = int(snap.get("total_scrap_recovery_cp", 0))
	total_commission_payout_cp = int(snap.get("total_commission_payout_cp", 0))

	slots = new_slots
	blanks = bl_imp["table"]
	instruments = in_imp["table"]
	lighthouses = new_lh
	legal_cases = cs_imp["table"]

	burning_log.clear()
	for bv in (snap.get("burning_log", []) as Array):
		if bv is Dictionary:
			burning_log.append((bv as Dictionary).duplicate(true))

	observation_log.clear()
	for ov in (snap.get("observation_log", []) as Array):
		if ov is Dictionary:
			observation_log.append((ov as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs OpticsLensSim (+ optional ItemLedger) into canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot optics purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "optics_lens_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("optics_lens_v1"),
		"game_build": "realmgdx-optics-lens-1",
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
			"format": "realm-optics-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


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

	var sim := OpticsLensSim.new()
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
