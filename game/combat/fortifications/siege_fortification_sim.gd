class_name SiegeFortificationSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Siege-Mining Sappers, Acoustic Counter-Tunnels,
## Boiling-Oil Murder-Holes, Black-Powder Petards & Castle Fortification Engineering Engine
## natively inside `game/combat/fortifications/` for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside `game/combat/fortifications/`):
##   - Live C++ `Chronicle` GDExtension: anchors real border castles & frontier keeps with
##     100% Rule-of-Tincture `HeraldryGenerator` Royal Ordnance & Castle Garrison banners.
##   - `CathedralMegaprojectSim`: dressed ashlar limestone quarry sourcing & structural wall
##     counter-thrust masonry scaling (`timber_palisade < rubble_curtain < dressed_ashlar_bastion < star_angle_barbican`).
##   - `MiningFoundrySim`: subterranean strata telemetry, oak pit-prop timber shoring, and
##     sulfur/charcoal/saltpeter mineral intake (`75/15/10` corned black powder).
##   - `MercenaryCompanySim`: chartered Free Company siege sappers (`roster["sappers"]`) and
##     garrison engineers accelerating undermine galleries or acoustic counter-mine interception.
##   - `WeatherClimateSim` & Live C++ `MatterSim`:
##       * Dry sapper prop-firing & `75/15/10` black-powder petard blast reaches `>= 680.0°C`
##         (`>= 6800 dc`), burns out timber shoring props & breaches curtain walls (`wall_breached = true`)!
##       * Damp groundwater seepage or rainstorm (`WeatherClimateSim`) saturates the powder train
##         -> `MatterSim` stays cool (`< 90.0°C` / `< 900 dc`, `0` ignition, `0` wall damage, `wet_powder_misfire`)!
##       * Unshored sapper tunnels collapse (`tunnel_cave_in_collapse`), and shallow mines under
##         a `water_filled_moat` flood immediately (`moat_seepage_flooded`)!
##       * Defenders' Bronze Listening Water-Bowls & Parchment Pea-Drums detect pick-strokes
##         (`acoustic_ripple_detected = true`) -> intercepting Counter-Mine pumps live `MatterSim`
##         sulfur-brimstone smoke-bellows (`sappers_intercepted_smoked = true`), saving the wall intact!
##       * Gatehouse Murder-Hole Boiling Oil / Molten Pitch (`>= 220.0°C` / `>= 2200 dc` live `MatterSim`
##         thermal cascade) halts armored battering-ram breach damage by exact `-80%` (`-8000 bp`),
##         whereas cold unheated oil (`< 45.0°C` / `< 450 dc`) fails (`0%` deterrence)!
##   - `TrialSim`, `NoticeFeed` & `$i64` `ItemLedger`:
##       * Licensed Royal Master-of-Ordnance mints promoted `$i64` `ItemLedger` **Royal Master-of-Ordnance Charter**,
##         **Bronze-Banded Petard Keg**, and **Star-Bastion Fortification Deed** (`0 cp` drift!).
##       * Storing unlicensed powder kegs in a `timber_town_cellar` instead of a vaulted `stone_royal_magazine`
##         triggers live `TrialSim` prosecution (`seditious_powder_hoarding`, exact `380 cp` fine +
##         full keg confiscation + `NoticeFeed` Royal Ordnance Proclamation!).
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` bleed!),
##     pure integer `$i64` copper accounting (`0 cp` drift), lossless `$i64` `export_state_dict()` /
##     `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`, ZERO floats in authoritative state.

const SCHEMA_FORMAT := "realm-siege-fortifications/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-Bit Positive 64-Bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in Format-3 `.rlmsav`
const FORTRESS_ID_TAG := 0x51 << 56
const MINE_ID_TAG     := 0x52 << 56
const COUNTER_ID_TAG  := 0x53 << 56
const OIL_ID_TAG      := 0x54 << 56
const AUDIT_ID_TAG    := 0x55 << 56
const CHARTER_ID_TAG  := 0x56 << 56

## Physical Thermal, Engineering & Legal Thresholds (Pure Fixed-Point Integers — ZERO floats!)
const MINE_BLAST_MIN_DC := 6800             # >= 680.0°C live C++ MatterSim prop-firing / black-powder blast!
const WET_MISFIRE_MAX_DC := 900             # < 90.0°C wet-powder misfire ceiling (0 ignition, 0 breach!)
const BOILING_OIL_MIN_DC := 2200            # >= 220.0°C scalding pitch/oil murder-hole thermal cascade!
const COLD_OIL_MAX_DC := 450                # < 45.0°C cold unheated oil ineffective against armored rams!
const BOILING_OIL_RAM_CUT_BP := 8000        # Exact -80.00% battering-ram breach deterrence when oil >= 220°C!
const WET_MOAT_MAX_FLOOD_DEPTH_M := 10      # Shallow mines (<= 10m) under water_filled_moat flood immediately!
const RAIN_SATURATION_BPS := 5000           # >= 50.00% rain/storm precipitation saturates open/shallow powder train!
const ACOUSTIC_DETECT_THRESHOLD_BP := 3200  # Minimum pick-stroke vibration to ripple water-bowl / bounce peas!

## Exact Black-Powder Corned Ratio Constants (75% Saltpeter / 15% Charcoal / 10% Sulfur)
const POWDER_SALTPETER_PCT := 75
const POWDER_CHARCOAL_PCT := 15
const POWDER_SULFUR_PCT := 10

## Exact Zero-Drift Copper Economy Constants (`0 cp` conservation drift!)
const INITIAL_CROWN_TREASURY_CP := 2400
const INITIAL_ORDNANCE_GUILD_CP := 1600
const ORDNANCE_CHARTER_FEE_CP := 240        # Crown Royal Master-of-Ordnance Charter fee -> crown_treasury_cp
const POWDER_HOARDING_FINE_CP := 380        # Exact 380 cp Crown fine for unlicensed town-cellar powder hoarding!
const TIMBER_SHORE_COST_CP := 45            # Oak pit-props & gallery cribbing timber -> materials_sink_cp
const POWDER_KEG_COST_CP := 36              # Corned 75/15/10 black-powder petard keg -> materials_sink_cp
const LISTENING_VAULT_COST_CP := 55         # Bronze Water-Bowl & Parchment Pea-Drum vault -> materials_sink_cp
const SMOKE_BELLOWS_COST_CP := 48           # Twin leather bellows & yellow brimstone sulfur charge -> materials_sink_cp
const OIL_HEATING_FUEL_CP := 34             # Pitch, rendered oil & brick brazier coal -> materials_sink_cp
const MOAT_FLOODING_COST_CP := 85           # Sluice excavation & wet-moat diversion works -> materials_sink_cp

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never modifies game/core/commands/command_ops.gd)
const FORTIFICATION_COMMANDS := [
	[&"fort_fortify_curtain", CommandOps.Route.SIM,
		["fortress_id", "grade_id", "moat_kind"],
		{"fortress_id": TYPE_INT, "grade_id": TYPE_STRING, "moat_kind": TYPE_STRING}],
	[&"fort_dig_or_fire_sapper_mine", CommandOps.Route.SIM,
		["fortress_id", "action", "shored_timber", "powder_kegs"],
		{"fortress_id": TYPE_INT, "action": TYPE_STRING, "shored_timber": TYPE_BOOL, "powder_kegs": TYPE_INT}],
	[&"fort_deploy_counter_tunnel", CommandOps.Route.SIM,
		["fortress_id", "action", "listening_device"],
		{"fortress_id": TYPE_INT, "action": TYPE_STRING, "listening_device": TYPE_STRING}],
	[&"fort_heat_murder_hole_oil", CommandOps.Route.SIM,
		["fortress_id", "action", "target_temp_dc"],
		{"fortress_id": TYPE_INT, "action": TYPE_STRING, "target_temp_dc": TYPE_INT}],
	[&"fort_audit_powder_magazine", CommandOps.Route.SIM,
		["fortress_id", "action", "storage_location", "keg_count"],
		{"fortress_id": TYPE_INT, "action": TYPE_STRING, "storage_location": TYPE_STRING, "keg_count": TYPE_INT}],
]

## 4 Concentric Castle Curtain Masonry Grades (strictly monotonic masonry_strength_bp!)
const GRADE_ORDER: Array[String] = [
	"timber_palisade",
	"rubble_curtain",
	"dressed_ashlar_bastion",
	"star_angle_barbican",
]

const GRADE_SPECS := {
	"timber_palisade": {
		"id": "timber_palisade",
		"tier": 1,
		"label": "Timber Palisade & Earth Ditch",
		"masonry_strength_bp": 3200,
		"mine_resist_bp": 2400,
		"ram_resist_bp": 2600,
		"upgrade_cost_cp": 120,
		"wall_height_cm": 650,
		"buttress_pairs": 0,
		"uses_ashlar": false,
		"diorama_id": "sapper_undermine_cutaway_gallery",
	},
	"rubble_curtain": {
		"id": "rubble_curtain",
		"tier": 2,
		"label": "Mortared Rubble-Core Curtain Wall",
		"masonry_strength_bp": 5800,
		"mine_resist_bp": 4800,
		"ram_resist_bp": 5200,
		"upgrade_cost_cp": 220,
		"wall_height_cm": 1200,
		"buttress_pairs": 2,
		"uses_ashlar": false,
		"diorama_id": "sapper_undermine_cutaway_gallery",
	},
	"dressed_ashlar_bastion": {
		"id": "dressed_ashlar_bastion",
		"tier": 3,
		"label": "Dressed Ashlar Concentric Bastion",
		"masonry_strength_bp": 8400,
		"mine_resist_bp": 7400,
		"ram_resist_bp": 7900,
		"upgrade_cost_cp": 380,
		"wall_height_cm": 1650,
		"buttress_pairs": 5,
		"uses_ashlar": true,
		"diorama_id": "gatehouse_murder_hole_and_oil_cauldron",
	},
	"star_angle_barbican": {
		"id": "star_angle_barbican",
		"tier": 4,
		"label": "Trace Italienne Star-Angle Barbican",
		"masonry_strength_bp": 10000,
		"mine_resist_bp": 9000,
		"ram_resist_bp": 9400,
		"upgrade_cost_cp": 560,
		"wall_height_cm": 1950,
		"buttress_pairs": 8,
		"uses_ashlar": true,
		"diorama_id": "royal_saltpeter_and_petard_magazine",
	},
}

const VALID_MOAT_KINDS: Array[String] = [
	"dry_ditch",
	"water_filled_moat",
]

const VALID_MINE_ACTIONS: Array[String] = [
	"dig_gallery",
	"fire_mine",
	"detonate_petard",
]

const VALID_COUNTER_ACTIONS: Array[String] = [
	"install_listening_vault",
	"listen_acoustic",
	"intercept_smoke_bellows",
]

const LISTENING_DEVICES := {
	"bronze_water_bowl": {
		"id": "bronze_water_bowl",
		"label": "Polished Bronze Acoustic Water-Bowl",
		"sensitivity_bp": 8400,
		"cost_cp": 40,
	},
	"parchment_pea_drum": {
		"id": "parchment_pea_drum",
		"label": "Taut Parchment Dried-Pea Drum",
		"sensitivity_bp": 8800,
		"cost_cp": 42,
	},
	"dual_bowl_and_drum": {
		"id": "dual_bowl_and_drum",
		"label": "Dual Bronze Water-Bowl & Parchment Pea-Drum Vault",
		"sensitivity_bp": 9600,
		"cost_cp": LISTENING_VAULT_COST_CP,
	},
}

const VALID_OIL_ACTIONS: Array[String] = [
	"heat_cauldron",
	"pour_on_ram",
]

const VALID_AUDIT_ACTIONS: Array[String] = [
	"grant_ordnance_charter",
	"store_kegs",
	"crown_inspect",
]

const VALID_STORAGE_LOCATIONS: Array[String] = [
	"stone_royal_magazine",
	"timber_town_cellar",
]

const FALLBACK_FORTRESSES := [
	{"id": 6101, "name": "Ironmarch Keep",     "owner": 401, "population": 1680, "culture": "imperial",   "grade": "dressed_ashlar_bastion", "moat": "dry_ditch"},
	{"id": 6102, "name": "Mirewatch Citadel",  "owner": 401, "population": 1440, "culture": "hearthfolk", "grade": "rubble_curtain",         "moat": "water_filled_moat"},
	{"id": 6103, "name": "Cragspire Barbican", "owner": 402, "population": 1920, "culture": "forgefolk",  "grade": "rubble_curtain",         "moat": "dry_ditch"},
	{"id": 6104, "name": "Valenford Gate",     "owner": 403, "population": 1350, "culture": "hearthfolk", "grade": "timber_palisade",        "moat": "dry_ditch"},
]

const FALLBACK_REALMS := [
	{"id": 401, "name": "Crown March of Valenmere", "alive": true},
	{"id": 402, "name": "Ironbound Margraviate",    "alive": true},
	{"id": 403, "name": "Border Barony of Oakhaven","alive": true},
]

const FORTRESS_HERALDRY_PRESETS := [
	{"division": "quarterly", "field_primary": "gules",  "field_secondary": "or",     "charge": "tower", "charge_tincture": "sable"},
	{"division": "chevron",   "field_primary": "azure",  "field_secondary": "argent", "charge": "crown", "charge_tincture": "gules"},
	{"division": "saltire",   "field_primary": "sable",  "field_secondary": "or",     "charge": "anvil", "charge_tincture": "gules"},
	{"division": "cross",     "field_primary": "vert",   "field_secondary": "argent", "charge": "lion",  "charge_tincture": "gules"},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 8901890189018901
var current_tick: int = 1440 * 18
var current_day: int = 18
var current_year: int = 119
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_fortress_seq: int = 1
var next_mine_seq: int = 1
var next_counter_seq: int = 1
var next_oil_seq: int = 1
var next_audit_seq: int = 1
var next_charter_seq: int = 1
var _notice_seq: int = 1

## Exact Zero-Drift Copper Conservation Ledgers (`0 cp` drift!)
var total_initial_coin_cp: int = 0
var crown_treasury_cp: int = 0
var ordnance_guild_treasury_cp: int = 0
var materials_sink_cp: int = 0

var realms: Dictionary = {}               # int realm_id -> Dictionary
var fortresses: Dictionary = {}           # int ($i64) fortress_id -> Castle Fortification Dictionary
var fortress_order: Array[int] = []       # Deterministic ordered fortress IDs
var slots: Dictionary = {}                # int player_slot (0..254) -> Strictly Isolated Engineer State
var mines: Dictionary = {}                # int ($i64) mine_id -> Sapper Undermine Gallery Dictionary
var mine_order: Array[int] = []

var counter_tunnel_log: Array[Dictionary] = []
var murder_hole_log: Array[Dictionary] = []
var magazine_audit_log: Array[Dictionary] = []
var breach_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Optional Non-Owning Live Cross-Subsystem References (re-attachable; never serialized inside state dict)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var mining_sim: MiningFoundrySim = null
var cathedral_sim: CathedralMegaprojectSim = null
var merc_sim: MercenaryCompanySim = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 8901890189018901, p_tick: int = 1440 * 18, p_year: int = 119) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	crown_treasury_cp = INITIAL_CROWN_TREASURY_CP
	ordnance_guild_treasury_cp = INITIAL_ORDNANCE_GUILD_CP
	total_initial_coin_cp = crown_treasury_cp + ordnance_guild_treasury_cp
	ensure_commands_registered()
	_seed_fallback_fortresses()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in FORTIFICATION_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


func _alloc_id64(tag: int, salt_id: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, (salt_id + 19) * 263 + seq * 47, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_mining_sim: MiningFoundrySim = null,
	p_cathedral_sim: CathedralMegaprojectSim = null,
	p_merc_sim: MercenaryCompanySim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_trial_sim: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_mining_sim != null:
		mining_sim = p_mining_sim
	if p_cathedral_sim != null:
		cathedral_sim = p_cathedral_sim
	if p_merc_sim != null:
		merc_sim = p_merc_sim
	if p_weather_sim != null:
		weather_sim = p_weather_sim
	if p_trial_sim != null:
		trial_sim = p_trial_sim
	if notice_feed != null:
		for sl: int in active_slots():
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ==============================================================================
# 1. Live Chronicle Anchoring (Border Castles, Frontier Keeps & RoT Heraldry)
# ==============================================================================

func _seed_fallback_fortresses() -> void:
	realms.clear()
	fortresses.clear()
	fortress_order.clear()
	next_fortress_seq = 1
	for rd: Dictionary in FALLBACK_REALMS:
		realms[int(rd["id"])] = rd.duplicate(true)
	for i in FALLBACK_FORTRESSES.size():
		var fb: Dictionary = FALLBACK_FORTRESSES[i]
		_create_fortress_record(
			i,
			fb,
			realms.get(int(fb["owner"]), {}),
			String(fb["culture"]),
			String(fb["grade"]),
			String(fb["moat"])
		)


@warning_ignore("integer_division")
func sync_from_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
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

	var new_realms: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 0))
					new_realms[rid] = {
						"id": rid,
						"name": String(rd.get("name", "Realm %d" % rid)),
						"alive": bool(rd.get("alive", true)),
					}

	realms = new_realms
	fortresses.clear()
	fortress_order.clear()
	next_fortress_seq = 1

	var init_grades := ["dressed_ashlar_bastion", "rubble_curtain", "rubble_curtain", "timber_palisade"]
	var init_moats := ["dry_ditch", "water_filled_moat", "dry_ditch", "dry_ditch"]
	var count := mini(raw_setls.size(), 6)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 6101 + i))
		var rid := int(sd.get("owner", 0))
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		_create_fortress_record(
			i,
			sd,
			realms.get(rid, {}),
			cult,
			init_grades[i % init_grades.size()],
			init_moats[i % init_moats.size()]
		)

	chronicle_bound = true
	chronicle_state_hash = c_hash
	return {
		"ok": true,
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"fortress_count": fortress_order.size(),
		"fortress_ids": fortress_order.duplicate(),
	}


func _create_fortress_record(
	idx: int,
	sd: Dictionary,
	rd: Dictionary,
	culture_id: String,
	grade_id: String,
	moat_kind: String
) -> int:
	var setl_id := int(sd.get("id", 6101 + idx))
	var setl_name := String(sd.get("name", "Border Keep %d" % (idx + 1))).strip_edges()
	if setl_name == "":
		setl_name = "Border Keep %d" % (idx + 1)
	var realm_id := int(sd.get("owner", 0))
	var realm_name := String(rd.get("name", "Crown March of Valenmere"))
	var gspec: Dictionary = GRADE_SPECS.get(grade_id, GRADE_SPECS["rubble_curtain"])
	var fort_id := _alloc_id64(FORTRESS_ID_TAG, setl_id ^ (realm_id * 31 + idx * 17), next_fortress_seq)
	next_fortress_seq += 1

	var fort_title := "Border Citadel of %s" % setl_name if (idx % 2 == 0) else "Frontier Keep of %s" % setl_name
	var hp: Dictionary = FORTRESS_HERALDRY_PRESETS[posmod(idx, FORTRESS_HERALDRY_PRESETS.size())]
	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 43 + idx * 19 + 5, culture_id, {
		"entity_kind": "royal_ordnance_castle",
		"entity_name": fort_title,
		"banner_shape": "swallowtail",
		"division": String(hp["division"]),
		"field_primary": String(hp["field_primary"]),
		"field_secondary": String(hp["field_secondary"]),
		"charge": String(hp["charge"]),
		"charge_tincture": String(hp["charge_tincture"]),
	})

	var masonry_bp := int(gspec["masonry_strength_bp"])
	var garrison_bp := 6800 + RealmRng.draw_int_range(world_seed, setl_id, RealmRng.STREAM_POL_WAR, 512, idx, 0, 1200)
	var cathedral_thrust := CathedralMegaprojectSim.evaluate_vault_thrust(
		int(gspec["wall_height_cm"]), 1000, int(gspec["buttress_pairs"]), int(gspec["buttress_pairs"]) * 2, BPS_SCALE
	)

	fortresses[fort_id] = {
		"fortress_id": fort_id,
		"fortress_index": idx,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"fortress_name": fort_title,
		"realm_id": realm_id,
		"realm_name": realm_name,
		"culture_id": culture_id,
		"arms": arms,
		"blazon": String(arms.get("blazon", "")),
		"grade_id": String(gspec["id"]),
		"grade_tier": int(gspec["tier"]),
		"grade_label": String(gspec["label"]),
		"moat_kind": moat_kind if (moat_kind in VALID_MOAT_KINDS) else "dry_ditch",
		"masonry_strength_bp": masonry_bp,
		"wall_integrity_bp": BPS_SCALE,
		"gatehouse_integrity_bp": BPS_SCALE,
		"garrison_strength_bp": garrison_bp,
		"cathedral_capacity_kn_bp": int(cathedral_thrust["capacity_kn_bp"]),
		"cathedral_coupled": false,
		"cathedral_quarry_name": "",
		"wall_breached": false,
		"breach_count": 0,
		"listening_vault_installed": false,
		"listening_device": "",
		"listening_sensitivity_bp": 0,
		"acoustic_ripple_detected": false,
		"detected_mine_id": 0,
		"sappers_intercepted_count": 0,
		"cauldron_temp_dc": 220,              # Ambient 22.0°C until heated!
		"cauldron_boiling_ready": false,
		"murder_hole_pours": 0,
		"royal_magazine_kegs": 0,
		"cellar_illegal_kegs": 0,
		"last_breach_temp_dc": 0,
	}
	fortress_order.append(fort_id)
	return fort_id


func list_fortress_ids() -> Array[int]:
	return fortress_order.duplicate()


func get_fortress(fortress_id: int) -> Dictionary:
	if not fortresses.has(fortress_id):
		return {}
	return (fortresses[fortress_id] as Dictionary).duplicate(true)


func fortress_id_for_moat(moat_kind: String) -> int:
	for fid: int in fortress_order:
		if String((fortresses[fid] as Dictionary)["moat_kind"]) == moat_kind:
			return fid
	return fortress_order[0] if not fortress_order.is_empty() else 0


func get_mine(mine_id: int) -> Dictionary:
	if not mines.has(mine_id):
		return {}
	return (mines[mine_id] as Dictionary).duplicate(true)


# ==============================================================================
# 2. Per-Slot Player Lifecycle & GameSession Hooks (Strict 2P Co-op Isolation)
# ==============================================================================

func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if not slots.has(slot):
		register_slot(slot, "Ordnance_Engineer_%d" % slot, "imperial", 4500, person_id)
	else:
		var st: Dictionary = slots[slot]
		st["active"] = true
		if person_id != 0:
			st["person_id"] = person_id


func on_leave_slot(slot: int) -> void:
	if slots.has(slot):
		(slots[slot] as Dictionary)["active"] = false


func register_slot(
	slot_id: int,
	display_name: String,
	culture_id: String = "imperial",
	start_coin_cp: int = 4500,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	if slots.has(slot_id):
		return {"ok": false, "error": "slot_already_registered"}

	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Ordnance_Master_%d" % slot_id
	var pid := person_id if person_id > 0 else (89000 + slot_id)
	total_initial_coin_cp += start_coin_cp

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": culture_id.strip_edges().to_lower(),
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"has_royal_ordnance_charter": false,
		"ordnance_charter_id": 0,
		"ordnance_charter_item_id": 0,       # Promoted $i64 ItemLedger: Royal Master-of-Ordnance Charter
		"petard_keg_item_id": 0,             # Promoted $i64 ItemLedger: Bronze-Banded Petard Keg
		"star_bastion_deed_item_id": 0,      # Promoted $i64 ItemLedger: Star-Bastion Fortification Deed
		"licensed_magazine_kegs": 0,
		"illegal_cellar_kegs": 0,
		"kegs_confiscated_total": 0,
		"fortifications_upgraded": 0,
		"mines_dug": 0,
		"walls_breached": 0,
		"tunnel_collapses_suffered": 0,
		"moat_floods_suffered": 0,
		"wet_misfires_suffered": 0,
		"counter_interceptions_won": 0,
		"murder_hole_defenses_won": 0,
		"hoarding_prosecutions": 0,
		"fines_paid_cp": 0,
		"charter_fees_paid_cp": 0,
		"materials_spent_cp": 0,
		"owned_mine_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "display_name": clean_name}


func is_slot_active(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for sl_id: int in _sorted_int_keys(slots):
		if is_slot_active(sl_id):
			out.append(sl_id)
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	return RealmRng.hash_variant(get_slot_state(slot_id))


# ==============================================================================
# 3. Canonical Slot-Scoped CommandOps Dispatch (5 Fortification SIM Ops)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"fort_fortify_curtain":
			return _cmd_fortify_curtain(
				slot_id,
				int(args["fortress_id"]),
				String(args["grade_id"]),
				String(args["moat_kind"]),
				int(args.get("cathedral_id", 0))
			)
		&"fort_dig_or_fire_sapper_mine":
			return _cmd_dig_or_fire_sapper_mine(
				slot_id,
				int(args["fortress_id"]),
				String(args["action"]),
				bool(args["shored_timber"]),
				int(args["powder_kegs"]),
				args
			)
		&"fort_deploy_counter_tunnel":
			return _cmd_deploy_counter_tunnel(
				slot_id,
				int(args["fortress_id"]),
				String(args["action"]),
				String(args["listening_device"]),
				args
			)
		&"fort_heat_murder_hole_oil":
			return _cmd_heat_murder_hole_oil(
				slot_id,
				int(args["fortress_id"]),
				String(args["action"]),
				int(args["target_temp_dc"]),
				args
			)
		&"fort_audit_powder_magazine":
			return _cmd_audit_powder_magazine(
				slot_id,
				int(args["fortress_id"]),
				String(args["action"]),
				String(args["storage_location"]),
				int(args["keg_count"]),
				args
			)
		_:
			return {"ok": false, "error": "unknown_fortification_command:%s" % String(op)}


# ==============================================================================
# 4. Castle Curtain Masonry, Wet Moat & Live CathedralMegaprojectSim Coupling
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_fortify_curtain(
	slot_id: int,
	fortress_id: int,
	grade_id_raw: String,
	moat_kind_raw: String,
	requested_cathedral_id: int = 0
) -> Dictionary:
	if not fortresses.has(fortress_id):
		return {"ok": false, "error": "unknown_fortress_id"}
	var grade_id := grade_id_raw.strip_edges().to_lower()
	if not GRADE_SPECS.has(grade_id):
		return {"ok": false, "error": "unknown_grade_id:%s" % grade_id}
	var moat_kind := moat_kind_raw.strip_edges().to_lower()
	if not (moat_kind in VALID_MOAT_KINDS):
		return {"ok": false, "error": "unknown_moat_kind:%s" % moat_kind}

	var ft: Dictionary = fortresses[fortress_id]
	var sl: Dictionary = slots[slot_id]
	var gspec: Dictionary = GRADE_SPECS[grade_id]

	var moat_cost := MOAT_FLOODING_COST_CP if (moat_kind == "water_filled_moat" and String(ft["moat_kind"]) != "water_filled_moat") else 0
	var total_cost_cp := int(gspec["upgrade_cost_cp"]) + moat_cost
	if int(sl["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(sl["coin_cp"])}

	# Query live CathedralMegaprojectSim dressed-ashlar limestone quarry & structural wall capacity!
	var used_live_cathedral := false
	var quarry_name := "%s Limestone Escarpment" % String(ft["settlement_name"])
	var ashlar_bonus_bp := 0
	var thrust_info := CathedralMegaprojectSim.evaluate_vault_thrust(
		int(gspec["wall_height_cm"]), 1000, int(gspec["buttress_pairs"]), int(gspec["buttress_pairs"]) * 2, BPS_SCALE
	)
	if cathedral_sim != null:
		var cids := cathedral_sim.list_cathedral_ids()
		var chosen_cid := requested_cathedral_id if (requested_cathedral_id != 0 and not cathedral_sim.get_cathedral(requested_cathedral_id).is_empty()) else (cids[0] if not cids.is_empty() else 0)
		if chosen_cid != 0:
			var crec := cathedral_sim.get_cathedral(chosen_cid)
			var qid := int(crec.get("quarry_id", 0))
			var qrec := cathedral_sim.get_quarry(qid)
			used_live_cathedral = true
			quarry_name = String(qrec.get("quarry_name", crec.get("quarry_name", quarry_name)))
			if bool(gspec["uses_ashlar"]):
				var stab := clampi(int(crec.get("wall_stability_bp", BPS_SCALE)), 6000, BPS_SCALE)
				thrust_info = CathedralMegaprojectSim.evaluate_vault_thrust(
					int(gspec["wall_height_cm"]), 1000, int(gspec["buttress_pairs"]), int(gspec["buttress_pairs"]) * 2, stab
				)
				ashlar_bonus_bp = 350

	sl["coin_cp"] = int(sl["coin_cp"]) - total_cost_cp
	sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + total_cost_cp
	materials_sink_cp += total_cost_cp
	current_tick += 360
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	sl["fortifications_upgraded"] = int(sl["fortifications_upgraded"]) + 1

	var new_masonry_bp := mini(BPS_SCALE + 600, int(gspec["masonry_strength_bp"]) + ashlar_bonus_bp)
	ft["grade_id"] = grade_id
	ft["grade_tier"] = int(gspec["tier"])
	ft["grade_label"] = String(gspec["label"])
	ft["moat_kind"] = moat_kind
	ft["masonry_strength_bp"] = new_masonry_bp
	ft["wall_integrity_bp"] = BPS_SCALE
	ft["gatehouse_integrity_bp"] = BPS_SCALE
	ft["wall_breached"] = false
	ft["cathedral_capacity_kn_bp"] = int(thrust_info["capacity_kn_bp"])
	ft["cathedral_coupled"] = used_live_cathedral
	ft["cathedral_quarry_name"] = quarry_name

	# Upgrading to pinnacle `star_angle_barbican` mints promoted `$i64` Star-Bastion Fortification Deed!
	var deed_item_id := 0
	if grade_id == "star_angle_barbican":
		deed_item_id = _mint_fortification_masterwork(
			slot_id,
			ft,
			"fort.star_bastion_deed",
			"Star-Bastion Fortification Deed of %s" % String(ft["settlement_name"]),
			"oolitic_limestone",
			["fortification", "star_bastion", "royal_ordnance", "deed"],
			"Royal Engineering Patent certifying %s's trace-italienne dressed-ashlar star-angle barbican & counter-mine vaults." % String(ft["fortress_name"]),
			580.0,
			0.45
		)
		sl["star_bastion_deed_item_id"] = deed_item_id
		_emit_notice_event(slot_id, "event.Founded", int(ft["settlement_id"]),
			"STAR-BASTION FORTIFICATION DEED SEALED at %s! Dressed ashlar from %s reinforces wall capacity to %d kN (%d bp masonry)!" % [
				String(ft["fortress_name"]), quarry_name, int(thrust_info["capacity_kn_bp"]) / 100, new_masonry_bp
			], true)

	_log_cmd(slot_id, &"fort_fortify_curtain", fortress_id,
		"grade=%s moat=%s masonry=%dbp cathedral=%s" % [grade_id, moat_kind, new_masonry_bp, str(used_live_cathedral)])

	return {
		"ok": true,
		"fortress_id": fortress_id,
		"grade_id": grade_id,
		"grade_tier": int(gspec["tier"]),
		"moat_kind": moat_kind,
		"masonry_strength_bp": new_masonry_bp,
		"cathedral_capacity_kn_bp": int(thrust_info["capacity_kn_bp"]),
		"used_live_cathedral_sim": used_live_cathedral,
		"quarry_name": quarry_name,
		"cost_cp": total_cost_cp,
		"star_bastion_deed_item_id": deed_item_id,
	}


# ==============================================================================
# 5. Live C++ MatterSim Thermal Probes (Sapper Blast, Wet Misfire, Smoke Bellows, Boiling Oil)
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


## Runs a LIVE C++ `MatterSim` Sapper Undermine Prop-Firing & Corned 75/15/10 Black-Powder Petard Probe!
##   - Dry shored gallery + grease-soaked brushwood & petard kegs: ignites a real `MatterSim` thermal flash
##     `>= 680.0°C` (`>= 6800 dc`), burning out oak pit-props & collapsing the foundation masonry above!
##   - Wet rainstorm or groundwater seepage (`wet_saturated == true`): `MatterSim` water cells douse the
##     powder train -> stays strictly cool `< 90.0°C` (`< 900 dc`), `0` fire cells, `wet_powder_misfire`!
static func run_sapper_mine_matter_probe(
	powder_kegs: int,
	wet_saturated: bool,
	ambient_c: float = 16.0
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 10, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("corned_powder") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["corned_powder"] = {
			"name": "corned_powder",
			"phase": "powder",
			"density": 1.05,
			"slide": 0.45,
			"heat_capacity": 0.85,
			"conductivity": 0.65,
			"ignite": 260.0,
			"fuel": 9.5,
			"burn_temp": 960.0,
			"burn_into": "ash",
			"flame": "fire",
			"smoke": "smoke",
			"oxidizer": 0.95,
			"glow_temp": 480.0,
		}
		reg.order.append("corned_powder")
		reg.meta["corned_powder"] = {
			"source": "fortifications_probe", "school": "", "doc": "75/15/10 corned black powder",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", ambient_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 4.0, 6.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_thatch := int(mids.get("thatch", 5))
	var id_water := int(mids.get("water", 9))
	var id_fire := int(mids.get("fire", 15))
	var id_smoke := int(mids.get("smoke", 16))
	var id_char := int(mids.get("char", 17))
	var id_powder := int(mids.get("corned_powder", id_thatch))

	# Castle curtain wall stone foundation slab above (y=7..9) + subterranean gallery floor/walls
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(13, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 7, 0), Vector3i(13, 9, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(1, 6, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(12, 2, 0), Vector3i(13, 6, 11), id_stone, true)

	# Heavy oak shoring pit-props supporting the foundation slab (x=4 & x=9, y=2..6, z=4..7)
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(4, 6, 7), id_wood, true)
	msim.call(&"paint_box", Vector3i(9, 2, 4), Vector3i(9, 6, 7), id_wood, true)
	# Grease-soaked brushwood faggots + 75/15/10 corned black-powder petard keg charge (x=5..8, y=2..3, z=5..6)
	msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 2, 6), id_powder, false)
	msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 3, 6), id_thatch, true)

	var target_flash_c := ambient_c
	if not wet_saturated:
		# Dry slow-match ignites corned 75/15/10 powder + grease-soaked oak props -> 740°C..910°C thermal flash!
		target_flash_c = clampf(740.0 + float(clampi(powder_kegs, 1, 8)) * 22.0, 740.0, 910.0)
		for x in range(5, 9):
			for z in range(5, 7):
				msim.call(&"set_temperature", Vector3i(x, 2, z), target_flash_c)
				msim.call(&"set_temperature", Vector3i(x, 3, z), target_flash_c - 35.0)
				msim.call(&"set_cell", Vector3i(x, 4, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 4, z), target_flash_c)
		for z in range(4, 8):
			msim.call(&"set_temperature", Vector3i(4, 3, z), 540.0)
			msim.call(&"set_temperature", Vector3i(9, 3, z), 540.0)
	else:
		# Rain/groundwater seepage floods powder train with cold water cells -> damp fizzle strictly < 70°C!
		for x in range(5, 9):
			for z in range(4, 8):
				msim.call(&"set_cell", Vector3i(x, 3, z), id_water, false)
				msim.call(&"set_temperature", Vector3i(x, 2, z), 38.0)
				msim.call(&"set_temperature", Vector3i(x, 3, z), 24.0)
		msim.call(&"set_temperature", Vector3i(6, 4, 5), 62.0)

	var peak_c := ambient_c
	var fire_cells_max := 0
	var smoke_char_max := 0
	var props_burned := 0
	var curve_dc: Array[int] = []

	for step_i in range(12):
		if not wet_saturated and step_i < 6:
			for x in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 3, 5), target_flash_c - 20.0)
				msim.call(&"set_temperature", Vector3i(x, 4, 5), target_flash_c)
		msim.call(&"step", 0.05)

		var step_peak := ambient_c
		var step_fires := 0
		var step_sc := 0
		var wood_alive := 0
		for x in range(3, 11):
			for y in range(2, 7):
				for z in range(3, 9):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc > step_peak:
						step_peak = tc
					var cid := int(msim.call(&"get_cell", p))
					if cid == id_fire:
						step_fires += 1
					elif cid == id_smoke or cid == id_char:
						step_sc += 1
					elif cid == id_wood:
						wood_alive += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if step_fires > fire_cells_max:
			fire_cells_max = step_fires
		if step_sc > smoke_char_max:
			smoke_char_max = step_sc
		props_burned = maxi(props_burned, maxi(0, 40 - wood_alive))
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var ignited := (not wet_saturated) and (peak_dc >= MINE_BLAST_MIN_DC) and (fire_cells_max > 0)
	return {
		"ok": true,
		"wet_saturated": wet_saturated,
		"powder_kegs": powder_kegs,
		"peak_temp_dc": peak_dc,
		"fire_cells": fire_cells_max,
		"smoke_char_cells": smoke_char_max,
		"props_burned": props_burned,
		"ignited": ignited,
		"thermal_curve_dc": curve_dc,
	}


## Runs a LIVE C++ `MatterSim` Counter-Tunnel Sulfur-Brimstone Smoke-Bellows Interception Probe!
## Pumps choking yellow-brimstone smoke gas directly into the enemy sapper shaft (`smoke_cells > 0`).
static func run_smoke_bellows_matter_probe(bellows_active: bool = true) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 8, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 15.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 4.0, 5.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_char := int(mids.get("char", 17))
	var id_smoke := int(mids.get("smoke", 16))

	# Intercepting counter-mine duct (x=2..11, y=2..5, z=3..6) enclosed in bedrock
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(13, 1, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 6, 0), Vector3i(13, 7, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(13, 5, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 7), Vector3i(13, 5, 9), id_stone, true)

	# Glowing sulfur-brimstone smoke pot at counter-tunnel mouth (x=2..3)
	if bellows_active:
		msim.call(&"paint_box", Vector3i(2, 2, 4), Vector3i(3, 2, 5), id_char, true)
		for x in range(2, 4):
			for z in range(4, 6):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 420.0)

	var max_smoke_cells := 0
	var peak_c := 15.0
	for step_i in range(10):
		if bellows_active and step_i < 8:
			# Twin leather bellows drive brimstone smoke plumes across the enemy sapper chamber (x=4..11)!
			var reach_x := mini(11, 4 + step_i)
			for sx in range(4, reach_x + 1):
				for sz in range(4, 6):
					msim.call(&"set_cell", Vector3i(sx, 3, sz), id_smoke, false)
					msim.call(&"set_cell", Vector3i(sx, 4, sz), id_smoke, false)
					msim.call(&"set_temperature", Vector3i(sx, 3, sz), 165.0)
		msim.call(&"step", 0.05)

		var sc := 0
		for x in range(4, 12):
			for y in range(2, 6):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					if int(msim.call(&"get_cell", p)) == id_smoke:
						sc += 1
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc > peak_c:
						peak_c = tc
		if sc > max_smoke_cells:
			max_smoke_cells = sc

	return {
		"ok": true,
		"bellows_active": bellows_active,
		"smoke_cells": max_smoke_cells,
		"peak_temp_dc": int(round(peak_c * 10.0)),
		"shaft_flooded_with_smoke": bellows_active and max_smoke_cells >= 8,
	}


## Runs a LIVE C++ `MatterSim` Gatehouse Murder-Hole Boiling Oil / Molten Pitch Thermal Cascade Probe!
##   - Heated iron cauldron >= 220.0°C (`>= 2200 dc`): pours scalding molten pitch down stone murder-holes
##     onto timber battering-ram roof (`wood`), reaching >= 220°C thermal cascade -> `-80%` ram deterrence!
##   - Unheated cold oil < 45.0°C (`< 450 dc`): spills harmlessly across wet-hide ram roof -> `0%` deterrence!
static func run_murder_hole_oil_matter_probe(cauldron_temp_dc: int) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("boiling_pitch") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["boiling_pitch"] = {
			"name": "boiling_pitch",
			"phase": "liquid",
			"density": 0.96,
			"viscosity": 0.42,
			"heat_capacity": 2.4,
			"conductivity": 0.85,
			"boil": 390.0,
			"boil_into": "smoke",
			"ignite": 290.0,
			"fuel": 5.5,
			"burn_temp": 640.0,
			"flame": "fire",
			"smoke": "smoke",
		}
		reg.order.append("boiling_pitch")
		reg.meta["boiling_pitch"] = {
			"source": "fortifications_probe", "school": "", "doc": "Molten gatehouse pitch/oil",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 18.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_iron := int(mids.get("iron", 7))
	var id_pitch := int(mids.get("boiling_pitch", int(mids.get("water", 9))))

	# Stone cobbled gateway floor (y=0..1), timber battering-ram roof below (x=4..7, y=2..3, z=4..7),
	# stone machicolation murder-hole floor above (y=8..9) with central drop-chute opening (x=5..6, z=5..6)!
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(11, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(7, 3, 7), id_wood, true)
	msim.call(&"paint_box", Vector3i(0, 8, 0), Vector3i(11, 9, 11), id_stone, true)
	# Cut square stone murder-hole chute + iron ladle rim
	msim.call(&"paint_box", Vector3i(5, 8, 5), Vector3i(6, 9, 6), 0, true)
	msim.call(&"paint_box", Vector3i(4, 10, 4), Vector3i(7, 10, 4), id_iron, true)

	var pour_c := clampf(float(cauldron_temp_dc) / 10.0, 15.0, 340.0)
	var hot_enough := (cauldron_temp_dc >= BOILING_OIL_MIN_DC)

	# Pour boiling pitch / cold oil down the murder-hole column onto the battering-ram roof!
	for py in range(4, 10):
		for px in range(5, 7):
			for pz in range(5, 7):
				msim.call(&"set_cell", Vector3i(px, py, pz), id_pitch, false)
				msim.call(&"set_temperature", Vector3i(px, py, pz), pour_c)

	var peak_ram_c := 18.0
	var pitch_contact_cells := 0
	var curve_dc: Array[int] = []

	for step_i in range(10):
		if step_i < 5:
			for px in range(5, 7):
				for pz in range(5, 7):
					msim.call(&"set_cell", Vector3i(px, 8, pz), id_pitch, false)
					msim.call(&"set_temperature", Vector3i(px, 8, pz), pour_c)
					if step_i >= 2:
						msim.call(&"set_temperature", Vector3i(px, 4, pz), pour_c * 0.96)
						msim.call(&"set_temperature", Vector3i(px, 3, pz), pour_c * 0.94)
		msim.call(&"step", 0.05)

		var step_max := 18.0
		var contact := 0
		for x in range(4, 8):
			for y in range(2, 6):
				for z in range(4, 8):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc > step_max:
						step_max = tc
					if int(msim.call(&"get_cell", p)) == id_pitch:
						contact += 1
		if step_max > peak_ram_c:
			peak_ram_c = step_max
		if contact > pitch_contact_cells:
			pitch_contact_cells = contact
		curve_dc.append(int(round(step_max * 10.0)))

	var peak_dc := int(round(peak_ram_c * 10.0))
	var scalding := hot_enough and peak_dc >= BOILING_OIL_MIN_DC
	return {
		"ok": true,
		"cauldron_temp_dc": cauldron_temp_dc,
		"peak_ram_temp_dc": peak_dc,
		"pitch_contact_cells": pitch_contact_cells,
		"scalding_cascade": scalding,
		"ram_deterrence_bp": BOILING_OIL_RAM_CUT_BP if scalding else 0,
		"thermal_curve_dc": curve_dc,
	}


# ==============================================================================
# 6. Sapper Undermine Galleries, Timber-Shoring, Wet Moat Flood & Mine Firing
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_dig_or_fire_sapper_mine(
	slot_id: int,
	fortress_id: int,
	action_raw: String,
	shored_timber: bool,
	powder_kegs: int,
	args: Dictionary
) -> Dictionary:
	if not fortresses.has(fortress_id):
		return {"ok": false, "error": "unknown_fortress_id"}
	var act := action_raw.strip_edges().to_lower()
	if not (act in VALID_MINE_ACTIONS):
		return {"ok": false, "error": "unknown_mine_action:%s" % act}
	var kegs := clampi(powder_kegs, 0, 12)

	var ft: Dictionary = fortresses[fortress_id]
	var sl: Dictionary = slots[slot_id]
	var run_live := bool(args.get("run_live_matter", true))
	var depth_m := clampi(int(args.get("depth_m", 8)), 4, 30)

	# Query live MiningFoundrySim (strata pit-prop & sulfur/charcoal intake!)
	var used_live_mining := false
	var mining_stratum := "shallow_drift" if depth_m <= 12 else "mid_gallery"
	var mining_claim_id := int(args.get("mining_claim_id", 0))
	var mineral_grade_bp := 7200
	if mining_sim != null:
		var cids := mining_sim.list_claim_ids()
		if mining_claim_id == 0 and not cids.is_empty():
			mining_claim_id = cids[0]
		if mining_claim_id != 0:
			var cl := mining_sim.get_claim(mining_claim_id)
			if not cl.is_empty():
				used_live_mining = true
				mining_stratum = String(cl.get("stratum_id", mining_stratum))
				mineral_grade_bp = clampi(int(cl.get("purity_bp", 7400)), 5500, 9600)
		elif MiningFoundrySim.STRATA_SPECS.has(mining_stratum):
			used_live_mining = true

	# Query live MercenaryCompanySim (siege sapper company roster!)
	var used_live_merc := false
	var sapper_crew_count := 4
	var sapper_siege_bp := BPS_SCALE
	var merc_comp_id := int(args.get("merc_company_id", 0))
	if merc_sim != null:
		var comp := {}
		if merc_comp_id != 0:
			comp = merc_sim.get_company(merc_comp_id)
		else:
			var comps := merc_sim.list_companies_for_slot(slot_id)
			if not comps.is_empty():
				comp = comps[0]
				merc_comp_id = int(comp.get("company_id", 0))
		if not comp.is_empty() and not bool(comp.get("company_mutinied", false)):
			var roster: Dictionary = comp.get("roster", {})
			var totals := MercenaryCompanySim.compute_roster_totals(roster)
			sapper_crew_count = maxi(2, int(roster.get("sappers", 4)))
			sapper_siege_bp = int(totals.get("avg_siege_bp", BPS_SCALE))
			used_live_merc = true

	if act == "dig_gallery":
		var shore_cost := TIMBER_SHORE_COST_CP if shored_timber else 12
		var keg_cost := kegs * POWDER_KEG_COST_CP
		var total_cost := shore_cost + keg_cost
		if int(sl["coin_cp"]) < total_cost:
			return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost, "available_cp": int(sl["coin_cp"])}

		sl["coin_cp"] = int(sl["coin_cp"]) - total_cost
		sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + total_cost
		materials_sink_cp += total_cost
		current_tick += 240
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
		sl["command_seq"] = int(sl["command_seq"]) + 1
		sl["mines_dug"] = int(sl["mines_dug"]) + 1

		var mine_id := _alloc_id64(MINE_ID_TAG, fortress_id ^ (slot_id * 97 + next_mine_seq), next_mine_seq)
		next_mine_seq += 1

		# Check 1: Wet Moat Flooding (`moat_seepage_flooded`) on shallow undermine beneath `water_filled_moat`!
		if String(ft["moat_kind"]) == "water_filled_moat" and depth_m <= WET_MOAT_MAX_FLOOD_DEPTH_M:
			sl["moat_floods_suffered"] = int(sl["moat_floods_suffered"]) + 1
			var mrec_f := {
				"mine_id": mine_id,
				"fortress_id": fortress_id,
				"owner_slot": slot_id,
				"depth_m": depth_m,
				"shored_timber": shored_timber,
				"powder_kegs": kegs,
				"powder_formula": "75/15/10",
				"status": "moat_seepage_flooded",
				"pick_noise_bp": 0,
				"used_live_mining_sim": used_live_mining,
				"used_live_merc_sim": used_live_merc,
				"sapper_crew_count": sapper_crew_count,
				"created_tick": current_tick,
			}
			mines[mine_id] = mrec_f
			mine_order.append(mine_id)
			(sl["owned_mine_ids"] as Array).append(mine_id)
			_emit_notice_event(slot_id, "deed.BuildingDamaged", int(ft["settlement_id"]),
				"MOAT SEEPAGE FLOODED! Shallow %dm sapper gallery beneath %s breached the water-filled moat — tunnel aborted!" % [
					depth_m, String(ft["fortress_name"])
				], true)
			_log_cmd(slot_id, &"fort_dig_or_fire_sapper_mine", fortress_id, "moat_seepage_flooded depth=%dm" % depth_m)
			return {
				"ok": false,
				"error": "moat_seepage_flooded",
				"event_code": "moat_seepage_flooded",
				"mine_id": mine_id,
				"fortress_id": fortress_id,
				"depth_m": depth_m,
				"moat_kind": String(ft["moat_kind"]),
				"cost_cp": total_cost,
			}

		# Check 2: Unshored Gallery Collapse (`tunnel_cave_in_collapse`) when `shored_timber == false`!
		if not shored_timber:
			sl["tunnel_collapses_suffered"] = int(sl["tunnel_collapses_suffered"]) + 1
			var mrec_c := {
				"mine_id": mine_id,
				"fortress_id": fortress_id,
				"owner_slot": slot_id,
				"depth_m": depth_m,
				"shored_timber": false,
				"powder_kegs": kegs,
				"powder_formula": "75/15/10",
				"status": "tunnel_cave_in_collapse",
				"pick_noise_bp": 0,
				"used_live_mining_sim": used_live_mining,
				"used_live_merc_sim": used_live_merc,
				"sapper_crew_count": sapper_crew_count,
				"created_tick": current_tick,
			}
			mines[mine_id] = mrec_c
			mine_order.append(mine_id)
			(sl["owned_mine_ids"] as Array).append(mine_id)
			_emit_notice_event(slot_id, "deed.BuildingDamaged", int(ft["settlement_id"]),
				"TUNNEL CAVE-IN COLLAPSE! Unshored %dm sapper gallery beneath %s collapsed before prop-firing!" % [
					depth_m, String(ft["fortress_name"])
				], true)
			_log_cmd(slot_id, &"fort_dig_or_fire_sapper_mine", fortress_id, "tunnel_cave_in_collapse depth=%dm" % depth_m)
			return {
				"ok": false,
				"error": "tunnel_cave_in_collapse",
				"event_code": "tunnel_cave_in_collapse",
				"mine_id": mine_id,
				"fortress_id": fortress_id,
				"shored_timber": false,
				"cost_cp": total_cost,
			}

		# Clean Timber-Shored Sapper Gallery ready under enemy curtain wall foundation!
		var pick_noise_bp := clampi(5800 + sapper_crew_count * 260 - depth_m * 60, 4200, 9200)
		var mrec := {
			"mine_id": mine_id,
			"fortress_id": fortress_id,
			"owner_slot": slot_id,
			"depth_m": depth_m,
			"shored_timber": true,
			"powder_kegs": maxi(1, kegs),
			"powder_formula": "75/15/10",
			"mineral_grade_bp": mineral_grade_bp,
			"status": "digging_ready",
			"pick_noise_bp": pick_noise_bp,
			"used_live_mining_sim": used_live_mining,
			"mining_claim_id": mining_claim_id,
			"mining_stratum": mining_stratum,
			"used_live_merc_sim": used_live_merc,
			"merc_company_id": merc_comp_id,
			"sapper_crew_count": sapper_crew_count,
			"sapper_siege_bp": sapper_siege_bp,
			"created_tick": current_tick,
		}
		mines[mine_id] = mrec
		mine_order.append(mine_id)
		(sl["owned_mine_ids"] as Array).append(mine_id)

		_log_cmd(slot_id, &"fort_dig_or_fire_sapper_mine", fortress_id,
			"dig_gallery mine=0x%s depth=%dm kegs=%d sappers=%d" % [
				RealmRng.to_hex64(mine_id).substr(0, 10), depth_m, int(mrec["powder_kegs"]), sapper_crew_count
			])
		return {
			"ok": true,
			"event_code": "gallery_shored_ready",
			"mine_id": mine_id,
			"fortress_id": fortress_id,
			"depth_m": depth_m,
			"shored_timber": true,
			"powder_kegs": int(mrec["powder_kegs"]),
			"pick_noise_bp": pick_noise_bp,
			"used_live_mining_sim": used_live_mining,
			"used_live_merc_sim": used_live_merc,
			"sapper_crew_count": sapper_crew_count,
			"cost_cp": total_cost,
		}

	# Action == "fire_mine" or "detonate_petard": locate active timber-shored mine (or auto-pack petard)
	var mine_id := int(args.get("mine_id", 0))
	if mine_id == 0:
		for mid: int in mine_order:
			var cand: Dictionary = mines[mid]
			if int(cand["fortress_id"]) == fortress_id and int(cand["owner_slot"]) == slot_id and String(cand["status"]) == "digging_ready":
				mine_id = mid
				break
	if mine_id == 0 or not mines.has(mine_id):
		return {"ok": false, "error": "no_ready_sapper_mine"}
	var mrec: Dictionary = mines[mine_id]
	if int(mrec["owner_slot"]) != slot_id:
		return {"ok": false, "error": "mine_not_owned"}
	if String(mrec["status"]) != "digging_ready":
		return {"ok": false, "error": "mine_not_ready:%s" % String(mrec["status"])}

	var eff_kegs := maxi(int(mrec["powder_kegs"]), kegs)
	var extra_kegs := maxi(0, eff_kegs - int(mrec["powder_kegs"]))
	var extra_cost := extra_kegs * POWDER_KEG_COST_CP
	if extra_cost > 0:
		if int(sl["coin_cp"]) < extra_cost:
			return {"ok": false, "error": "insufficient_coin_for_kegs", "required_cp": extra_cost}
		sl["coin_cp"] = int(sl["coin_cp"]) - extra_cost
		sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + extra_cost
		materials_sink_cp += extra_cost
		mrec["powder_kegs"] = eff_kegs

	current_tick += 90
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Check live WeatherClimateSim for rain/storm saturation OR groundwater seepage!
	var weather_state := "clear"
	var precip_bps := 0
	var ambient_c := 16.0
	var used_live_weather := false
	if weather_sim != null:
		used_live_weather = true
		var wsnap := weather_sim.get_snapshot()
		weather_state = String(wsnap.get("weather_state", "clear"))
		precip_bps = int(wsnap.get("precipitation_bps", 0))
		ambient_c = clampf(float(wsnap.get("ambient_temp_dc", 160)) / 10.0, 2.0, 36.0)

	var force_damp := bool(args.get("force_damp_seepage", false))
	var wet_saturated := force_damp or (precip_bps >= RAIN_SATURATION_BPS) or (weather_state in ["rain", "storm"])

	# Run LIVE C++ MatterSim Prop-Firing / Corned Black-Powder Blast Probe!
	var probe := {}
	if run_live:
		probe = run_sapper_mine_matter_probe(eff_kegs, wet_saturated, ambient_c)
	else:
		probe = {
			"ok": true,
			"wet_saturated": wet_saturated,
			"peak_temp_dc": 420 if wet_saturated else (7600 + eff_kegs * 200),
			"fire_cells": 0 if wet_saturated else 12,
			"props_burned": 0 if wet_saturated else 18,
			"ignited": not wet_saturated,
		}

	var peak_dc := int(probe.get("peak_temp_dc", 380))
	var fire_cells := int(probe.get("fire_cells", 0))
	var ignited := bool(probe.get("ignited", false))
	var wall_before := int(ft["wall_integrity_bp"])

	if not ignited:
		# NEGATIVE CONTROL: Wet powder misfire (< 90°C, 0 ignition, 0 wall damage!)
		mrec["status"] = "wet_powder_misfire"
		mrec["peak_temp_dc"] = peak_dc
		sl["wet_misfires_suffered"] = int(sl["wet_misfires_suffered"]) + 1
		var brec_m := {
			"mine_id": mine_id,
			"fortress_id": fortress_id,
			"slot_id": slot_id,
			"event_code": "wet_powder_misfire",
			"weather_state": weather_state,
			"precipitation_bps": precip_bps,
			"peak_temp_dc": peak_dc,
			"fire_cells": fire_cells,
			"wall_before_bp": wall_before,
			"wall_after_bp": wall_before,
			"wall_damage_bp": 0,
			"wall_breached": false,
			"tick": current_tick,
		}
		breach_log.append(brec_m)
		_emit_notice_event(slot_id, "event.FireStarted", int(ft["settlement_id"]),
			"WET POWDER MISFIRE beneath %s! %s rain/seepage saturated the 75/15/10 powder train (%d.%d°C, 0 ignition, 0 wall damage)!" % [
				String(ft["fortress_name"]), weather_state, peak_dc / 10, peak_dc % 10
			], true)
		_log_cmd(slot_id, &"fort_dig_or_fire_sapper_mine", fortress_id,
			"wet_powder_misfire temp=%ddc weather=%s" % [peak_dc, weather_state])
		return {
			"ok": true,
			"event_code": "wet_powder_misfire",
			"mine_id": mine_id,
			"fortress_id": fortress_id,
			"ignited": false,
			"peak_temp_dc": peak_dc,
			"fire_cells": fire_cells,
			"wall_before_bp": wall_before,
			"wall_after_bp": wall_before,
			"wall_damage_bp": 0,
			"wall_breached": false,
			"weather_state": weather_state,
			"used_live_weather_sim": used_live_weather,
			"matter_probe": probe,
		}

	# DRY BLAST SUCCESS (>= 680°C live MatterSim prop-firing + petard blast -> CURTAIN WALL BREACHED!)
	var gspec: Dictionary = GRADE_SPECS.get(String(ft["grade_id"]), GRADE_SPECS["rubble_curtain"])
	var resist_bp := int(gspec["mine_resist_bp"])
	var raw_blast_bp := 6600 + eff_kegs * 1250 + (int(mrec.get("sapper_siege_bp", BPS_SCALE)) - BPS_SCALE) / 4
	var wall_dmg_bp := clampi((raw_blast_bp * (BPS_SCALE + 3200 - resist_bp)) / BPS_SCALE, 5200, wall_before)
	var wall_after := maxi(0, wall_before - wall_dmg_bp)
	var breached := wall_after <= 5000

	ft["wall_integrity_bp"] = wall_after
	ft["wall_breached"] = breached
	ft["last_breach_temp_dc"] = peak_dc
	if breached:
		ft["breach_count"] = int(ft["breach_count"]) + 1
		sl["walls_breached"] = int(sl["walls_breached"]) + 1
	mrec["status"] = "detonated_breach"
	mrec["peak_temp_dc"] = peak_dc
	mrec["wall_damage_bp"] = wall_dmg_bp

	var brec := {
		"mine_id": mine_id,
		"fortress_id": fortress_id,
		"slot_id": slot_id,
		"event_code": "curtain_wall_breached" if breached else "foundation_shaken",
		"weather_state": weather_state,
		"precipitation_bps": precip_bps,
		"powder_kegs": eff_kegs,
		"peak_temp_dc": peak_dc,
		"fire_cells": fire_cells,
		"props_burned": int(probe.get("props_burned", 0)),
		"wall_before_bp": wall_before,
		"wall_after_bp": wall_after,
		"wall_damage_bp": wall_dmg_bp,
		"wall_breached": breached,
		"tick": current_tick,
	}
	breach_log.append(brec)
	_emit_notice_event(slot_id, "event.FireStarted", int(ft["settlement_id"]),
		"CURTAIN WALL BREACHED at %s! Sapper prop-firing & %d corned 75/15/10 kegs flashed %d.%d°C -> wall %d%% -> %d%%!" % [
			String(ft["fortress_name"]), eff_kegs, peak_dc / 10, peak_dc % 10, wall_before / 100, wall_after / 100
		], true)
	_log_cmd(slot_id, &"fort_dig_or_fire_sapper_mine", fortress_id,
		"BLAST temp=%ddc wall=%d->%dbp breached=%s" % [peak_dc, wall_before, wall_after, str(breached)])

	return {
		"ok": true,
		"event_code": "curtain_wall_breached" if breached else "foundation_shaken",
		"mine_id": mine_id,
		"fortress_id": fortress_id,
		"ignited": true,
		"peak_temp_dc": peak_dc,
		"fire_cells": fire_cells,
		"props_burned": int(probe.get("props_burned", 0)),
		"wall_before_bp": wall_before,
		"wall_after_bp": wall_after,
		"wall_damage_bp": wall_dmg_bp,
		"wall_breached": breached,
		"used_live_weather_sim": used_live_weather,
		"used_live_mining_sim": bool(mrec.get("used_live_mining_sim", false)),
		"used_live_merc_sim": bool(mrec.get("used_live_merc_sim", false)),
		"matter_probe": probe,
	}


# ==============================================================================
# 7. Acoustic Counter-Tunnel Detection & Live MatterSim Smoke-Bellows Interception
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_deploy_counter_tunnel(
	slot_id: int,
	fortress_id: int,
	action_raw: String,
	device_raw: String,
	args: Dictionary
) -> Dictionary:
	if not fortresses.has(fortress_id):
		return {"ok": false, "error": "unknown_fortress_id"}
	var act := action_raw.strip_edges().to_lower()
	if not (act in VALID_COUNTER_ACTIONS):
		return {"ok": false, "error": "unknown_counter_action:%s" % act}
	var dev := device_raw.strip_edges().to_lower()
	if not LISTENING_DEVICES.has(dev):
		return {"ok": false, "error": "unknown_listening_device:%s" % dev}

	var ft: Dictionary = fortresses[fortress_id]
	var sl: Dictionary = slots[slot_id]
	var dspec: Dictionary = LISTENING_DEVICES[dev]
	var run_live := bool(args.get("run_live_matter", true))

	match act:
		"install_listening_vault":
			var cost := int(dspec["cost_cp"])
			if int(sl["coin_cp"]) < cost:
				return {"ok": false, "error": "insufficient_coin", "required_cp": cost}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost
			sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + cost
			materials_sink_cp += cost
			current_tick += 120
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			ft["listening_vault_installed"] = true
			ft["listening_device"] = dev
			ft["listening_sensitivity_bp"] = int(dspec["sensitivity_bp"])
			_log_cmd(slot_id, &"fort_deploy_counter_tunnel", fortress_id, "install_listening_vault device=%s" % dev)
			return {
				"ok": true,
				"action": act,
				"fortress_id": fortress_id,
				"listening_device": dev,
				"sensitivity_bp": int(dspec["sensitivity_bp"]),
				"cost_cp": cost,
			}

		"listen_acoustic":
			if not bool(ft["listening_vault_installed"]):
				# Auto-install listening device on first acoustic sweep if affordable!
				var inst := _cmd_deploy_counter_tunnel(slot_id, fortress_id, "install_listening_vault", dev, args)
				if not bool(inst.get("ok", false)):
					return inst

			current_tick += 30
			sl["command_seq"] = int(sl["command_seq"]) + 1
			var sens_bp := int(ft["listening_sensitivity_bp"])

			# Find any active enemy sapper gallery digging under this fortress!
			var active_mine := {}
			var active_mid := int(args.get("mine_id", 0))
			if active_mid != 0 and mines.has(active_mid):
				var cand: Dictionary = mines[active_mid]
				if int(cand["fortress_id"]) == fortress_id and String(cand["status"]) == "digging_ready":
					active_mine = cand
			else:
				for mid: int in mine_order:
					var cand: Dictionary = mines[mid]
					if int(cand["fortress_id"]) == fortress_id and String(cand["status"]) == "digging_ready":
						active_mine = cand
						active_mid = mid
						break

			var vibration_bp := 0
			var detected := false
			if not active_mine.is_empty():
				vibration_bp = (int(active_mine["pick_noise_bp"]) * sens_bp) / BPS_SCALE
				detected = vibration_bp >= ACOUSTIC_DETECT_THRESHOLD_BP

			ft["acoustic_ripple_detected"] = detected
			ft["detected_mine_id"] = active_mid if detected else 0

			var rec := {
				"counter_id": _alloc_id64(COUNTER_ID_TAG, fortress_id ^ (slot_id * 37 + next_counter_seq), next_counter_seq),
				"action": act,
				"slot_id": slot_id,
				"fortress_id": fortress_id,
				"listening_device": String(ft["listening_device"]),
				"vibration_bp": vibration_bp,
				"acoustic_ripple_detected": detected,
				"detected_mine_id": int(ft["detected_mine_id"]),
				"tick": current_tick,
			}
			next_counter_seq += 1
			counter_tunnel_log.append(rec)
			if detected:
				_emit_notice_event(slot_id, "event.SiegeStarted", int(ft["settlement_id"]),
					"ACOUSTIC RIPPLE DETECTED at %s! Bronze Water-Bowl & Parchment Pea-Drum registered sapper pick-strokes (%d bp)!" % [
						String(ft["fortress_name"]), vibration_bp
					], true)
			_log_cmd(slot_id, &"fort_deploy_counter_tunnel", fortress_id,
				"listen_acoustic detected=%s vib=%dbp" % [str(detected), vibration_bp])
			return {
				"ok": true,
				"action": act,
				"fortress_id": fortress_id,
				"listening_device": String(ft["listening_device"]),
				"vibration_bp": vibration_bp,
				"acoustic_ripple_detected": detected,
				"detected_mine_id": int(ft["detected_mine_id"]),
			}

		"intercept_smoke_bellows":
			if not bool(ft["acoustic_ripple_detected"]) or int(ft["detected_mine_id"]) == 0:
				return {"ok": false, "error": "no_detected_sapper_tunnel_to_intercept"}
			var target_mid := int(ft["detected_mine_id"])
			if not mines.has(target_mid):
				return {"ok": false, "error": "detected_mine_missing"}
			var mrec: Dictionary = mines[target_mid]
			if String(mrec["status"]) != "digging_ready":
				return {"ok": false, "error": "sapper_mine_already_resolved"}

			if int(sl["coin_cp"]) < SMOKE_BELLOWS_COST_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": SMOKE_BELLOWS_COST_CP}
			sl["coin_cp"] = int(sl["coin_cp"]) - SMOKE_BELLOWS_COST_CP
			sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + SMOKE_BELLOWS_COST_CP
			materials_sink_cp += SMOKE_BELLOWS_COST_CP
			current_tick += 90
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			var probe := {}
			if run_live:
				probe = run_smoke_bellows_matter_probe(true)
			else:
				probe = {"ok": true, "bellows_active": true, "smoke_cells": 24, "peak_temp_dc": 1650, "shaft_flooded_with_smoke": true}

			var intercepted := bool(probe.get("shaft_flooded_with_smoke", false))
			if intercepted:
				mrec["status"] = "intercepted_smoked"
				mrec["intercepted_by_slot"] = slot_id
				ft["acoustic_ripple_detected"] = false
				ft["detected_mine_id"] = 0
				ft["sappers_intercepted_count"] = int(ft["sappers_intercepted_count"]) + 1
				sl["counter_interceptions_won"] = int(sl["counter_interceptions_won"]) + 1

			var cid := _alloc_id64(COUNTER_ID_TAG, fortress_id ^ (target_mid & 0xFFFF) ^ slot_id, next_counter_seq)
			next_counter_seq += 1
			var rec := {
				"counter_id": cid,
				"action": act,
				"slot_id": slot_id,
				"fortress_id": fortress_id,
				"target_mine_id": target_mid,
				"smoke_cells": int(probe.get("smoke_cells", 0)),
				"sappers_intercepted_smoked": intercepted,
				"wall_integrity_saved_bp": int(ft["wall_integrity_bp"]),
				"wall_breached": bool(ft["wall_breached"]),
				"cost_cp": SMOKE_BELLOWS_COST_CP,
				"tick": current_tick,
			}
			counter_tunnel_log.append(rec)
			if intercepted:
				_emit_notice_event(slot_id, "event.SiegeEnded", int(ft["settlement_id"]),
					"COUNTER-MINE INTERCEPTION AT %s! Sulfur-brimstone smoke bellows flooded the sapper gallery (%d smoke cells) — curtain wall saved intact!" % [
						String(ft["fortress_name"]), int(probe.get("smoke_cells", 0))
					], true)
			_log_cmd(slot_id, &"fort_deploy_counter_tunnel", fortress_id,
				"intercept_smoke_bellows intercepted=%s smoke_cells=%d wall_breached=%s" % [
					str(intercepted), int(probe.get("smoke_cells", 0)), str(ft["wall_breached"])
				])
			return {
				"ok": true,
				"action": act,
				"counter_id": cid,
				"fortress_id": fortress_id,
				"target_mine_id": target_mid,
				"sappers_intercepted_smoked": intercepted,
				"smoke_cells": int(probe.get("smoke_cells", 0)),
				"wall_integrity_bp": int(ft["wall_integrity_bp"]),
				"wall_breached": bool(ft["wall_breached"]),
				"cost_cp": SMOKE_BELLOWS_COST_CP,
				"matter_probe": probe,
			}

	return {"ok": false, "error": "unhandled_counter_action"}


# ==============================================================================
# 8. Gatehouse Murder-Hole Boiling Oil / Molten Pitch Defense (Live MatterSim)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_heat_murder_hole_oil(
	slot_id: int,
	fortress_id: int,
	action_raw: String,
	target_temp_dc: int,
	args: Dictionary
) -> Dictionary:
	if not fortresses.has(fortress_id):
		return {"ok": false, "error": "unknown_fortress_id"}
	var act := action_raw.strip_edges().to_lower()
	if not (act in VALID_OIL_ACTIONS):
		return {"ok": false, "error": "unknown_oil_action:%s" % act}

	var ft: Dictionary = fortresses[fortress_id]
	var sl: Dictionary = slots[slot_id]
	var run_live := bool(args.get("run_live_matter", true))

	if act == "heat_cauldron":
		var clamped_dc := clampi(target_temp_dc, 180, 3200)
		var fuel_cost := OIL_HEATING_FUEL_CP if clamped_dc >= BOILING_OIL_MIN_DC else 6
		if int(sl["coin_cp"]) < fuel_cost:
			return {"ok": false, "error": "insufficient_coin", "required_cp": fuel_cost}
		sl["coin_cp"] = int(sl["coin_cp"]) - fuel_cost
		sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + fuel_cost
		materials_sink_cp += fuel_cost
		current_tick += 60
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
		sl["command_seq"] = int(sl["command_seq"]) + 1

		ft["cauldron_temp_dc"] = clamped_dc
		ft["cauldron_boiling_ready"] = clamped_dc >= BOILING_OIL_MIN_DC
		_log_cmd(slot_id, &"fort_heat_murder_hole_oil", fortress_id, "heat_cauldron temp=%ddc" % clamped_dc)
		return {
			"ok": true,
			"action": act,
			"fortress_id": fortress_id,
			"cauldron_temp_dc": clamped_dc,
			"cauldron_boiling_ready": bool(ft["cauldron_boiling_ready"]),
			"cost_cp": fuel_cost,
		}

	# Action == "pour_on_ram": run LIVE C++ MatterSim boiling pitch vs cold oil cascade!
	var pour_dc := clampi(target_temp_dc if target_temp_dc > 0 else int(ft["cauldron_temp_dc"]), 180, 3200)
	ft["cauldron_temp_dc"] = pour_dc
	ft["cauldron_boiling_ready"] = pour_dc >= BOILING_OIL_MIN_DC

	var ram_force_bp := clampi(int(args.get("ram_force_bp", 4000)), 1000, 8000)
	current_tick += 30
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var probe := {}
	if run_live:
		probe = run_murder_hole_oil_matter_probe(pour_dc)
	else:
		var hot := pour_dc >= BOILING_OIL_MIN_DC
		probe = {
			"ok": true,
			"cauldron_temp_dc": pour_dc,
			"peak_ram_temp_dc": pour_dc - 80 if hot else pour_dc,
			"pitch_contact_cells": 12,
			"scalding_cascade": hot,
			"ram_deterrence_bp": BOILING_OIL_RAM_CUT_BP if hot else 0,
		}

	var scalding := bool(probe.get("scalding_cascade", false))
	var deterrence_bp := int(probe.get("ram_deterrence_bp", 0))
	var ram_damage_after_bp := (ram_force_bp * (BPS_SCALE - deterrence_bp)) / BPS_SCALE
	var gate_before := int(ft["gatehouse_integrity_bp"])
	var gate_after := maxi(0, gate_before - ram_damage_after_bp)
	ft["gatehouse_integrity_bp"] = gate_after
	ft["murder_hole_pours"] = int(ft["murder_hole_pours"]) + 1
	if scalding:
		sl["murder_hole_defenses_won"] = int(sl["murder_hole_defenses_won"]) + 1

	var oid := _alloc_id64(OIL_ID_TAG, fortress_id ^ (slot_id * 71 + next_oil_seq), next_oil_seq)
	next_oil_seq += 1
	var orec := {
		"oil_event_id": oid,
		"fortress_id": fortress_id,
		"slot_id": slot_id,
		"cauldron_temp_dc": pour_dc,
		"peak_ram_temp_dc": int(probe.get("peak_ram_temp_dc", pour_dc)),
		"scalding_cascade": scalding,
		"ram_force_bp": ram_force_bp,
		"ram_deterrence_bp": deterrence_bp,
		"ram_damage_applied_bp": ram_damage_after_bp,
		"gatehouse_before_bp": gate_before,
		"gatehouse_after_bp": gate_after,
		"event_code": "boiling_oil_ram_halted" if scalding else "cold_oil_ineffective",
		"tick": current_tick,
	}
	murder_hole_log.append(orec)

	if scalding:
		_emit_notice_event(slot_id, "event.FireStarted", int(ft["settlement_id"]),
			"MURDER-HOLE BOILING OIL CASCADE at %s! Scalding %d.%d°C molten pitch halted the battering ram (-80%% breach damage)!" % [
				String(ft["fortress_name"]), int(orec["peak_ram_temp_dc"]) / 10, int(orec["peak_ram_temp_dc"]) % 10
			], true)
	_log_cmd(slot_id, &"fort_heat_murder_hole_oil", fortress_id,
		"pour_on_ram temp=%ddc scalding=%s deterrence=%dbp dmg=%dbp" % [
			pour_dc, str(scalding), deterrence_bp, ram_damage_after_bp
		])

	return {
		"ok": true,
		"action": act,
		"oil_event_id": oid,
		"fortress_id": fortress_id,
		"event_code": String(orec["event_code"]),
		"cauldron_temp_dc": pour_dc,
		"peak_ram_temp_dc": int(orec["peak_ram_temp_dc"]),
		"scalding_cascade": scalding,
		"ram_force_bp": ram_force_bp,
		"ram_deterrence_bp": deterrence_bp,
		"ram_damage_applied_bp": ram_damage_after_bp,
		"gatehouse_before_bp": gate_before,
		"gatehouse_after_bp": gate_after,
		"matter_probe": probe,
	}


# ==============================================================================
# 9. Crown Saltpeter Monopoly, Promoted $i64 Ordnance & Unlicensed Powder Hoarding
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_audit_powder_magazine(
	slot_id: int,
	fortress_id: int,
	action_raw: String,
	storage_raw: String,
	keg_count: int,
	args: Dictionary
) -> Dictionary:
	if not fortresses.has(fortress_id):
		return {"ok": false, "error": "unknown_fortress_id"}
	var act := action_raw.strip_edges().to_lower()
	if not (act in VALID_AUDIT_ACTIONS):
		return {"ok": false, "error": "unknown_audit_action:%s" % act}
	var loc := storage_raw.strip_edges().to_lower()
	if not (loc in VALID_STORAGE_LOCATIONS):
		return {"ok": false, "error": "unknown_storage_location:%s" % loc}

	var ft: Dictionary = fortresses[fortress_id]
	var sl: Dictionary = slots[slot_id]

	match act:
		"grant_ordnance_charter":
			if bool(sl["has_royal_ordnance_charter"]):
				return {"ok": false, "error": "charter_already_held"}
			if int(sl["coin_cp"]) < ORDNANCE_CHARTER_FEE_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": ORDNANCE_CHARTER_FEE_CP}

			sl["coin_cp"] = int(sl["coin_cp"]) - ORDNANCE_CHARTER_FEE_CP
			sl["charter_fees_paid_cp"] = int(sl["charter_fees_paid_cp"]) + ORDNANCE_CHARTER_FEE_CP
			crown_treasury_cp += ORDNANCE_CHARTER_FEE_CP
			current_tick += 60
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			var cid := _alloc_id64(CHARTER_ID_TAG, fortress_id ^ (slot_id * 113 + next_charter_seq), next_charter_seq)
			next_charter_seq += 1
			var charter_iid := _mint_fortification_masterwork(
				slot_id,
				ft,
				"fort.royal_ordnance_charter",
				"Royal Master-of-Ordnance Charter of %s" % String(ft["settlement_name"]),
				"vellum_wax_seal",
				["royal_ordnance", "saltpeter_monopoly", "charter", "crown_patent"],
				"Crown Patent licensing %s to refine 75/15/10 corned black powder & govern stone vaulted Royal Powder Magazines." % String(sl["display_name"]),
				420.0,
				0.25
			)
			sl["has_royal_ordnance_charter"] = true
			sl["ordnance_charter_id"] = cid
			sl["ordnance_charter_item_id"] = charter_iid

			_emit_notice_event(slot_id, "event.Founded", int(ft["settlement_id"]),
				"ROYAL MASTER-OF-ORDNANCE CHARTER GRANTED to %s at %s (%d cp Crown seal, vaulted stone magazine authorized)!" % [
					String(sl["display_name"]), String(ft["fortress_name"]), ORDNANCE_CHARTER_FEE_CP
				], true)
			_log_cmd(slot_id, &"fort_audit_powder_magazine", fortress_id,
				"grant_ordnance_charter charter=0x%s" % RealmRng.to_hex64(charter_iid).substr(0, 10))
			return {
				"ok": true,
				"action": act,
				"fortress_id": fortress_id,
				"charter_id": cid,
				"ordnance_charter_item_id": charter_iid,
				"fee_cp": ORDNANCE_CHARTER_FEE_CP,
			}

		"store_kegs":
			var kegs := clampi(keg_count, 1, 24)
			var keg_cost := kegs * POWDER_KEG_COST_CP
			if int(sl["coin_cp"]) < keg_cost:
				return {"ok": false, "error": "insufficient_coin", "required_cp": keg_cost}

			sl["coin_cp"] = int(sl["coin_cp"]) - keg_cost
			sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + keg_cost
			materials_sink_cp += keg_cost
			current_tick += 45
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			var compliant := (loc == "stone_royal_magazine") and bool(sl["has_royal_ordnance_charter"])
			var petard_iid := 0
			if compliant:
				sl["licensed_magazine_kegs"] = int(sl["licensed_magazine_kegs"]) + kegs
				ft["royal_magazine_kegs"] = int(ft["royal_magazine_kegs"]) + kegs
				petard_iid = _mint_fortification_masterwork(
					slot_id,
					ft,
					"fort.bronze_banded_petard_keg",
					"Bronze-Banded Petard Keg (75/15/10 Corned Powder)",
					"bronze_oak",
					["royal_ordnance", "petard", "black_powder", "siege_engineering"],
					"Copper-studded spark-proof oak keg & bronze bell-petard charged with Royal Saltpeter 75/15/10 corned black powder.",
					340.0,
					14.5
				)
				sl["petard_keg_item_id"] = petard_iid
			else:
				# Illicit hoarding in a timber town cellar (or without Crown Saltpeter Charter)!
				sl["illegal_cellar_kegs"] = int(sl["illegal_cellar_kegs"]) + kegs
				ft["cellar_illegal_kegs"] = int(ft["cellar_illegal_kegs"]) + kegs

			_log_cmd(slot_id, &"fort_audit_powder_magazine", fortress_id,
				"store_kegs loc=%s kegs=%d compliant=%s" % [loc, kegs, str(compliant)])
			return {
				"ok": true,
				"action": act,
				"fortress_id": fortress_id,
				"storage_location": loc,
				"keg_count": kegs,
				"compliant": compliant,
				"cost_cp": keg_cost,
				"petard_keg_item_id": petard_iid,
			}

		"crown_inspect":
			var accused_slot := int(args.get("accused_slot", slot_id))
			if not slots.has(accused_slot):
				return {"ok": false, "error": "unknown_accused_slot"}
			var acc_sl: Dictionary = slots[accused_slot]
			current_tick += 60
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			var audit_id := _alloc_id64(AUDIT_ID_TAG, fortress_id ^ (accused_slot * 149 + next_audit_seq), next_audit_seq)
			next_audit_seq += 1

			var illegal_kegs := int(acc_sl["illegal_cellar_kegs"])
			var is_violation := (loc == "timber_town_cellar" and illegal_kegs > 0) \
				or (illegal_kegs > 0) \
				or (not bool(acc_sl["has_royal_ordnance_charter"]) and int(acc_sl["licensed_magazine_kegs"]) > 0)

			if not is_violation:
				var arec_ok := {
					"audit_id": audit_id,
					"fortress_id": fortress_id,
					"inspector_slot": slot_id,
					"accused_slot": accused_slot,
					"storage_location": loc,
					"event_code": "royal_magazine_compliant",
					"compliant": true,
					"fine_cp": 0,
					"kegs_confiscated": 0,
					"used_live_trial_sim": false,
					"trial_verdict": "compliant",
					"tick": current_tick,
				}
				magazine_audit_log.append(arec_ok)
				_log_cmd(slot_id, &"fort_audit_powder_magazine", fortress_id, "crown_inspect compliant=true")
				return {
					"ok": true,
					"action": act,
					"audit_id": audit_id,
					"event_code": "royal_magazine_compliant",
					"compliant": true,
					"fine_cp": 0,
					"kegs_confiscated": 0,
				}

			# VIOLATION: Unlicensed powder hoarding in timber town cellar -> live TrialSim prosecution (`seditious_powder_hoarding`)!
			var fine_paid := mini(int(acc_sl["coin_cp"]), POWDER_HOARDING_FINE_CP)
			acc_sl["coin_cp"] = int(acc_sl["coin_cp"]) - fine_paid
			acc_sl["fines_paid_cp"] = int(acc_sl["fines_paid_cp"]) + fine_paid
			crown_treasury_cp += fine_paid

			var confiscated := maxi(illegal_kegs, maxi(1, keg_count))
			acc_sl["illegal_cellar_kegs"] = 0
			acc_sl["kegs_confiscated_total"] = int(acc_sl["kegs_confiscated_total"]) + confiscated
			acc_sl["hoarding_prosecutions"] = int(acc_sl["hoarding_prosecutions"]) + 1
			ft["cellar_illegal_kegs"] = maxi(0, int(ft["cellar_illegal_kegs"]) - confiscated)

			var trial_res := _escalate_powder_hoarding_trial(
				accused_slot,
				ft,
				confiscated,
				POWDER_HOARDING_FINE_CP
			)

			var arec := {
				"audit_id": audit_id,
				"fortress_id": fortress_id,
				"inspector_slot": slot_id,
				"accused_slot": accused_slot,
				"storage_location": loc,
				"event_code": "seditious_powder_hoarding",
				"compliant": false,
				"fine_cp": fine_paid,
				"kegs_confiscated": confiscated,
				"used_live_trial_sim": bool(trial_res.get("used_live_trial_sim", false)),
				"trial_crime_id": int(trial_res.get("crime_id", 0)),
				"trial_verdict": String(trial_res.get("verdict", "fined")),
				"tick": current_tick,
			}
			magazine_audit_log.append(arec)

			_emit_notice_event(accused_slot, "event.BountyPosted", int(ft["settlement_id"]),
				"ROYAL ORDNANCE PROCLAMATION at %s! Unlicensed black-powder kegs (%d) seized from timber town cellar — seditious_powder_hoarding fined %d cp!" % [
					String(ft["fortress_name"]), confiscated, fine_paid
				], true)
			_log_cmd(slot_id, &"fort_audit_powder_magazine", fortress_id,
				"PROSECUTED seditious_powder_hoarding slot=%d fine=%dcp confiscated=%d" % [accused_slot, fine_paid, confiscated])

			return {
				"ok": true,
				"action": act,
				"audit_id": audit_id,
				"fortress_id": fortress_id,
				"accused_slot": accused_slot,
				"event_code": "seditious_powder_hoarding",
				"compliant": false,
				"fine_cp": fine_paid,
				"kegs_confiscated": confiscated,
				"used_live_trial_sim": bool(arec["used_live_trial_sim"]),
				"trial_crime_id": int(arec["trial_crime_id"]),
				"trial_verdict": String(arec["trial_verdict"]),
			}

	return {"ok": false, "error": "unhandled_audit_action"}


func _escalate_powder_hoarding_trial(
	accused_slot: int,
	ft: Dictionary,
	confiscated_kegs: int,
	fine_cp: int
) -> Dictionary:
	if trial_sim == null or not is_valid_slot(accused_slot):
		return {"used_live_trial_sim": false, "crime_id": 0, "verdict": "unattached"}
	trial_sim.ensure_slot(accused_slot, 2000, 0)
	var rec_r := trial_sim.record_crime(accused_slot, {
		"deed_kind": "Smuggling",
		"subtype": "seditious_powder_hoarding",
		"faction_id": "crown_watch",
		"hops": 0,
		"confidence": 250,
		"bounty_delta": fine_cp,
		"witness_ids": [8901, 8902],
		"tick": current_tick,
		"traced": true,
	})
	if not bool(rec_r.get("ok", false)):
		return {"used_live_trial_sim": false, "crime_id": 0, "verdict": "error"}

	var crime_id := int((rec_r["crime"] as Dictionary).get("crime_id", 0))
	var judge := {
		"judge_id": 8910,
		"name": "Crown Master of Ordnance Magistrate",
		"culture_id": "hearthfolk",
		"honest": 80,
		"cruel": 15,
		"greedy": -10,
		"lawful": 90,
	}
	var witnesses := [
		{"witness_id": 8901, "name": "Royal Saltpeter Inspector", "hops": 0, "confidence": 248, "distortion": 4, "credibility": 1.40},
		{"witness_id": 8902, "name": "Town Fire-Watch Captain", "hops": 0, "confidence": 240, "distortion": 8, "credibility": 1.32},
	]
	var evidence := [
		{
			"item_id": "ordnance_seizure_%d_%d" % [crime_id, current_tick],
			"label": "%d unlicensed 75/15/10 powder kegs seized from timber cellar near %s" % [confiscated_kegs, String(ft["settlement_name"])],
			"weight": 28.0,
		},
	]
	var beg := trial_sim.begin_trial(accused_slot, "crown_watch", judge, witnesses, evidence, "arrested", current_tick)
	if not bool(beg.get("ok", false)):
		return {"used_live_trial_sim": true, "crime_id": crime_id, "verdict": "indicted"}
	var res := trial_sim.resolve_trial(accused_slot)
	return {
		"used_live_trial_sim": true,
		"crime_id": crime_id,
		"verdict": String(res.get("verdict", "fined")),
	}


# ==============================================================================
# 10. Exact Zero-Drift Copper Conservation Audit & ItemLedger / NoticeFeed Helpers
# ==============================================================================

func audit_copper_accounting() -> Dictionary:
	var sum_slot_coin := 0
	for sl_id: int in _sorted_int_keys(slots):
		sum_slot_coin += int((slots[sl_id] as Dictionary)["coin_cp"])
	var current_total := sum_slot_coin + crown_treasury_cp + ordnance_guild_treasury_cp + materials_sink_cp
	var drift := absi(current_total - total_initial_coin_cp)
	return {
		"ok": drift == 0,
		"total_drift_cp": drift,
		"initial_total_cp": total_initial_coin_cp,
		"current_total_cp": current_total,
		"slot_coin_cp": sum_slot_coin,
		"crown_treasury_cp": crown_treasury_cp,
		"ordnance_guild_treasury_cp": ordnance_guild_treasury_cp,
		"materials_sink_cp": materials_sink_cp,
	}


func _mint_fortification_masterwork(
	slot_id: int,
	ft: Dictionary,
	loot_id: String,
	display_name: String,
	material: String,
	tags: Array,
	doc: String,
	val_cp: float,
	weight_kg: float
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		var fid := _alloc_id64(CHARTER_ID_TAG, slot_id * 59 + int(ft["settlement_id"]), next_charter_seq)
		next_charter_seq += 1
		return fid
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"fortress_id": int(ft["fortress_id"]),
		"settlement_id": int(ft["settlement_id"]),
		"material": material,
		"tags": tags,
		"uses": ["siege_engineering", "royal_ordnance"],
		"doc": doc,
		"value": val_cp,
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": String(ft["settlement_name"]),
		"display_name": display_name,
		"weight_kg": weight_kg,
		"volume_l": 1.6,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(ft["fortress_name"]),
	})
	item.promote(
		"royal_ordnance_fortification_masterwork",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(ft["fortress_name"])
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x5E << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.90,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _log_cmd(slot_id: int, op: StringName, fortress_id: int, detail: String) -> void:
	command_history.append({
		"op": String(op),
		"slot": slot_id,
		"fortress_id": fortress_id,
		"detail": detail,
		"tick": current_tick,
	})


# ==============================================================================
# 11. Deterministic Hashing & Lossless `$i64` Format-3 `.rlmsav` Persistence
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var forts_out: Array = []
	for fid: int in fortress_order:
		if fortresses.has(fid):
			forts_out.append((fortresses[fid] as Dictionary).duplicate(true))

	var mines_out: Array = []
	for mid: int in mine_order:
		if mines.has(mid):
			mines_out.append((mines[mid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl_id: int in _sorted_int_keys(slots):
		slots_out[str(sl_id)] = (slots[sl_id] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_fortress_seq": next_fortress_seq,
		"next_mine_seq": next_mine_seq,
		"next_counter_seq": next_counter_seq,
		"next_oil_seq": next_oil_seq,
		"next_audit_seq": next_audit_seq,
		"next_charter_seq": next_charter_seq,
		"notice_seq": _notice_seq,
		"total_initial_coin_cp": total_initial_coin_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"ordnance_guild_treasury_cp": ordnance_guild_treasury_cp,
		"materials_sink_cp": materials_sink_cp,
		"realms": realms_out,
		"fortresses": forts_out,
		"mines": mines_out,
		"slots": slots_out,
		"counter_tunnel_log": counter_tunnel_log.duplicate(true),
		"murder_hole_log": murder_hole_log.duplicate(true),
		"magazine_audit_log": magazine_audit_log.duplicate(true),
		"breach_log": breach_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `SiegeFortificationSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_fortification_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	if not (d.get("fortresses") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_forts: Dictionary = {}
	var new_fort_order: Array[int] = []
	for fv in (d["fortresses"] as Array):
		if not (fv is Dictionary):
			return {"ok": false, "error": "invalid_fortress_row"}
		var fd: Dictionary = (fv as Dictionary).duplicate(true)
		var fid := int(fd["fortress_id"])
		new_forts[fid] = fd
		new_fort_order.append(fid)

	var new_mines: Dictionary = {}
	var new_mine_order: Array[int] = []
	for mv in (d.get("mines", []) as Array):
		if mv is Dictionary:
			var md: Dictionary = (mv as Dictionary).duplicate(true)
			var mid := int(md["mine_id"])
			new_mines[mid] = md
			new_mine_order.append(mid)

	var new_slots: Dictionary = {}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk).strip_edges()
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sks}
		var sl_i := sks.to_int()
		if not is_valid_slot(sl_i):
			return {"ok": false, "error": "slot_out_of_range:%d" % sl_i}
		var sv: Variant = (d["slots"] as Dictionary)[sk]
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_slot_record:%d" % sl_i}
		new_slots[sl_i] = (sv as Dictionary).duplicate(true)

	# Atomic commit
	world_seed = int(d.get("world_seed", 1))
	current_tick = maxi(0, int(d.get("current_tick", 0)))
	current_day = maxi(1, int(d.get("current_day", 1)))
	current_year = maxi(1, int(d.get("current_year", 119)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_fortress_seq = maxi(1, int(d.get("next_fortress_seq", 1)))
	next_mine_seq = maxi(1, int(d.get("next_mine_seq", 1)))
	next_counter_seq = maxi(1, int(d.get("next_counter_seq", 1)))
	next_oil_seq = maxi(1, int(d.get("next_oil_seq", 1)))
	next_audit_seq = maxi(1, int(d.get("next_audit_seq", 1)))
	next_charter_seq = maxi(1, int(d.get("next_charter_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_initial_coin_cp = int(d.get("total_initial_coin_cp", 0))
	crown_treasury_cp = int(d.get("crown_treasury_cp", 0))
	ordnance_guild_treasury_cp = int(d.get("ordnance_guild_treasury_cp", 0))
	materials_sink_cp = int(d.get("materials_sink_cp", 0))
	realms = new_realms
	fortresses = new_forts
	fortress_order = new_fort_order
	mines = new_mines
	mine_order = new_mine_order
	slots = new_slots
	counter_tunnel_log = _copy_dict_array(d.get("counter_tunnel_log", []))
	murder_hole_log = _copy_dict_array(d.get("murder_hole_log", []))
	magazine_audit_log = _copy_dict_array(d.get("magazine_audit_log", []))
	breach_log = _copy_dict_array(d.get("breach_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `SiegeFortificationSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `PROG` mixed sectioned chunk with shared section 255 + per-slot sections, `END_`).
func pack_format3_envelope(slot_list: Array = [0, 1]) -> Dictionary:
	var slots_clean: Array[int] = []
	var src: Array = slot_list if not slot_list.is_empty() else active_slots()
	for sv: Variant in src:
		var si := int(sv)
		if is_valid_slot(si) and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-siege-fortifications",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "siege_fortifications_state",
	}

	var prog_sections: Array = []
	prog_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		prog_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("PROG", prog_sections, 1, SaveGame.F_OPTIONAL),
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `SiegeFortificationSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"error": String(read_res.get("error", "read_envelope_failed")),
			"code": String(read_res.get("code", "")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("PROG"):
		return {"ok": false, "error": "missing_PROG_chunk"}
	var prog_ch: Dictionary = by_tag["PROG"]
	var decoded: Dictionary = prog_ch.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_PROG_shared_section_255"}

	var shared_dict: Variant = decoded[shared_key]
	var wseed := int((shared_dict as Dictionary).get("world_seed", 1)) if (shared_dict is Dictionary) else 1
	var sim := SiegeFortificationSim.new(wseed)
	var imp := sim.import_state_dict(shared_dict, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
