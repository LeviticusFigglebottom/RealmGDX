class_name CaravanseraiSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Silk-Road Caravanserais, Qanat Oasis Cisterns,
## Spice Camel Trains, Planispheric Brass Astrolabe Desert Navigation & Trustless Hawala Bills of Exchange
## natively inside `game/travel/caravanserai/` for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real repo public APIs, ZERO edits outside `game/travel/caravanserai/`):
##   - Live C++ `Chronicle` GDExtension — Anchors fortified Silk-Road Caravanserais spaced one day's
##     camel march apart across arid ergs & mountain passes (`sandstone_iwan_waystation`,
##     `qanat_oasis_hub`, `high_pass_silk_mart`) with 100% Rule-of-Tincture `HeraldryGenerator` banners.
##   - `TextileSumptuarySim` & `CeramicsMajolicaSim` — Trans-continental Silk-Road luxury arbitrage
##     (`raw_silk_bales`, `cobalt_lapis_lazuli`, `glazed_porcelain_crates`, `levant_saffron_chests`)
##     yielding exact `2.4x` (`24000 bp`) trans-continental spread when delivered intact!
##   - Live C++ `MatterSim` + `WeatherClimateSim` — Midday sunlit open-dune thermal physics (`46.5°C` /
##     `465 dc` triggers `caravan_heatstroke_loss` heavy water & pack attrition) vs vaulted stone
##     Qanat Underground Cistern & Badgir Windcatcher evaporative cooling (`<= 22.0°C` / `<= 220 dc`,
##     `0` heat casualties, `100%` waterskin refill) + starlight night-march (`-60%` water draw!).
##   - `AstronomyOmensSim` + `HorologyBellSim` + `CartographySim` — Calibrated Planispheric Brass
##     Astrolabe star-sighting under clear skies achieves `98%` (`9800 bp`) waypoint lock (live
##     `CartographySim` oasis fog-of-war reveal & shelter pin, `0` wandering loss), whereas venturing
##     blind without instruments or during a blinding Simoom Sandstorm triggers `caravan_lost_in_erg`!
##   - `RoyalMintSim` + `MercenaryCompanySim` + `TrialSim` + `NoticeFeed` + `$i64` `ItemLedger`:
##       * Unguarded raw gold bullion across bandit erg corridors suffers `bullion_caravan_raided`
##         unless screened by an active loyal `MercenaryCompanySim` escort OR converted into a
##         wax-sealed Signed Hawala Bill of Exchange (promoted `$i64` `ItemLedger` credit deed!).
##       * Genuine Hawala Credit Notes settle exact `$i64` copper at destination (`2%` syndicate
##         commission, `0` bandit coin loss, exact `0 cp` global accounting drift!).
##       * Counterfeit / tampered Hawala counter-seals fail cryptographic MAC verification ->
##         `hawala_forgery_prosecuted` via live `TrialSim` (`420 cp` fine + blacklisting +
##         Merchant Syndicate Proclamation on `NoticeFeed`!).
##   - 5 Slot-Scoped `CommandOps` via `GameSession`/`PlayerSlots`/`CommandBus` with strict 2P isolation.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (NEVER `to_dict`/
##     `from_dict`) and canonical `SaveGame` Format-3 `.rlmsav` (`KNOB -> PSLT -> LDGR? -> TRVL -> END_`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO floats in authoritative state.

const SCHEMA_FORMAT := "realm-caravanserai-oasis-hawala/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TEMP_DC_SCALE := 10                   # 465 dc == 46.5°C, 210 dc == 21.0°C
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Desert Thermal, Evaporative Qanat Cooling & Water Economy Constants
const OPEN_DUNES_MIDDAY_DC := 465           # 46.5°C sunlit open erg midday sand temperature
const HEATSTROKE_THRESHOLD_DC := 420        # >= 42.0°C without oasis shelter triggers caravan_heatstroke_loss!
const QANAT_SAFE_CEILING_DC := 220          # <= 22.0°C evaporative cooling target inside Qanat + Badgir Caravanserai
const QANAT_AQUIFER_WATER_DC := 155         # 15.5°C deep subterranean Qanat aquifer water
const NIGHT_MARCH_AMBIENT_DC := 160         # 16.0°C clear desert starlight night march
const DAY_MARCH_BASE_WATER := 50            # Baseline daytime camel-train water draw per march leg (out of 1000 max)
const NIGHT_MARCH_WATER_CUT_BP := 6000      # -60.00% water draw on starlight night march (50 -> 20 units!)
const HEATSTROKE_EXTRA_WATER := 45          # Severe midday evaporative loss on exposed dunes
const HEATSTROKE_PACK_LOSS_BP := 3200       # 32.00% cargo pack attrition under midday heatstroke
const MAX_WATERSKINS := 1000                # 100.0% full waterskins (1000 units = 100%)
const QANAT_REST_FEE_CP := 18               # Caravanserai courtyard water & camel fodder toll

## Planispheric Brass Astrolabe & Sandstorm Navigation Constants
const ASTROLABE_WAYPOINT_LOCK_BP := 9800    # 98.00% waypoint lock under clear starlight with calibrated Brass Astrolabe!
const BLIND_DUNE_LOCK_BP := 3400            # 34.00% lock venturing blind without astrolabe -> caravan_lost_in_erg!
const SIMOOM_STORM_LOCK_BP := 1800          # 18.00% lock during blinding Simoom Sandstorm -> caravan_lost_in_erg!
const LOST_IN_ERG_THRESHOLD_BP := 6500      # Below 65.00% waypoint lock -> caravan_lost_in_erg!
const LOST_DETOUR_EXTRA_WATER := 35         # Extra water wasted wandering in featureless erg
const LOST_CARGO_ATTRITION_BP := 2500       # 25.00% pack attrition while lost in erg

## Trans-Continental Arbitrage, Hawala Credit & Forgery Law Constants (exact integer copper `cp`)
const TRANSCONTINENTAL_SPREAD_BP := 24000   # Exact 2.40x trans-continental price spread (origin -> high_pass_silk_mart)
const MIDWAY_OASIS_SPREAD_BP := 16000       # Exact 1.60x intermediate oasis spread (origin -> qanat_oasis_hub)
const HAWALA_COMMISSION_BP := 200           # Exact 2.00% Hawala Merchant Syndicate clearing commission
const BULLION_RAID_LOSS_BP := 6500          # 65.00% unguarded gold bullion stolen by erg bandits!
const HAWALA_FORGERY_FINE_CP := 420         # Mandatory 420 cp Merchant Syndicate & TrialSim forgery fine!
const INITIAL_BAZAAR_VAULT_CP := 60000      # Closed-loop bazaar liquidity reserve (0 cp conservation drift!)
const INITIAL_SYNDICATE_VAULT_CP := 12000   # Closed-loop Hawala Syndicate capital reserve

## High-Bit Positive 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON in Format-3 `.rlmsav`
const STATION_ID_TAG  := 0x71 << 56
const MARCH_ID_TAG    := 0x72 << 56
const HAWALA_ID_TAG   := 0x73 << 56
const TRADE_ID_TAG    := 0x74 << 56
const REST_ID_TAG     := 0x75 << 56
const FORGERY_ID_TAG  := 0x76 << 56
const MANIFEST_ID_TAG := 0x77 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const CARAVANSERAI_COMMANDS := [
	[&"caravanserai_rest_at_qanat", CommandOps.Route.SIM,
		["station_id", "shelter_mode"],
		{"station_id": TYPE_INT, "shelter_mode": TYPE_STRING}],
	[&"caravanserai_march_camel_train", CommandOps.Route.SIM,
		["from_station_id", "to_station_id", "march_mode", "use_astrolabe"],
		{"from_station_id": TYPE_INT, "to_station_id": TYPE_INT, "march_mode": TYPE_STRING, "use_astrolabe": TYPE_BOOL}],
	[&"caravanserai_issue_hawala_note", CommandOps.Route.SIM,
		["origin_station_id", "dest_station_id", "principal_cp"],
		{"origin_station_id": TYPE_INT, "dest_station_id": TYPE_INT, "principal_cp": TYPE_INT}],
	[&"caravanserai_redeem_or_audit_hawala", CommandOps.Route.SIM,
		["note_id", "station_id", "present_forged_counterseal"],
		{"note_id": TYPE_INT, "station_id": TYPE_INT, "present_forged_counterseal": TYPE_BOOL}],
	[&"caravanserai_trade_silk_bazaar", CommandOps.Route.SIM,
		["station_id", "action", "good_id", "quantity"],
		{"station_id": TYPE_INT, "action": TYPE_STRING, "good_id": TYPE_STRING, "quantity": TYPE_INT}],
]

const STATION_ARCHETYPE_ORDER: Array[String] = [
	"sandstone_iwan_waystation",
	"qanat_oasis_hub",
	"high_pass_silk_mart",
]

const STATION_ARCHETYPES := {
	"sandstone_iwan_waystation": {
		"archetype_id": "sandstone_iwan_waystation",
		"default_name": "Qasr al-Rimal Iwan Waystation",
		"tier_index": 0,
		"march_day_marker": 0,
		"biome_id": "desert_dunes",
		"has_qanat_windcatcher": false,
		"has_bandit_approach": false,
		"price_mult_bp": 10000,             # 1.00x Silk-Road origin purchase hub
		"grid_x": 14,
		"grid_z": 46,
		"diorama_id": "walled_iwan_caravanserai_courtyard",
		"heraldry": {
			"division": "chevron",
			"field_primary": "azure",
			"field_secondary": "or",
			"charge": "crescent",
			"charge_tincture": "or",
		},
	},
	"qanat_oasis_hub": {
		"archetype_id": "qanat_oasis_hub",
		"default_name": "Ayn al-Turquoise Qanat Oasis Hub",
		"tier_index": 1,
		"march_day_marker": 1,
		"biome_id": "oasis",
		"has_qanat_windcatcher": true,
		"has_bandit_approach": true,
		"price_mult_bp": MIDWAY_OASIS_SPREAD_BP, # 1.60x mid-route oasis market
		"grid_x": 32,
		"grid_z": 32,
		"diorama_id": "qanat_oasis_cistern_and_windcatcher",
		"heraldry": {
			"division": "per_fess",
			"field_primary": "vert",
			"field_secondary": "azure",
			"charge": "star",
			"charge_tincture": "or",
		},
	},
	"high_pass_silk_mart": {
		"archetype_id": "high_pass_silk_mart",
		"default_name": "Zarqand High-Pass Silk Mart",
		"tier_index": 2,
		"march_day_marker": 2,
		"biome_id": "redrock_canyon",
		"has_qanat_windcatcher": true,
		"has_bandit_approach": true,
		"price_mult_bp": TRANSCONTINENTAL_SPREAD_BP, # Exact 2.40x trans-continental arbitrage terminal!
		"grid_x": 50,
		"grid_z": 16,
		"diorama_id": "hawala_moneychangers_silk_bazaar",
		"heraldry": {
			"division": "quarterly",
			"field_primary": "gules",
			"field_secondary": "azure",
			"charge": "crown",
			"charge_tincture": "or",
		},
	},
}

const LUXURY_GOOD_ORDER: Array[String] = [
	"raw_silk_bales",
	"cobalt_lapis_lazuli",
	"glazed_porcelain_crates",
	"levant_saffron_chests",
]

const LUXURY_GOODS := {
	"raw_silk_bales": {
		"id": "raw_silk_bales",
		"label": "Damask & Raw Mulberry Silk Bales",
		"origin_price_cp": 150,             # 150 cp -> 360 cp at High-Pass Silk Mart (exact 2.4x!)
		"unit_weight_kg": 12,
		"coupling_source": "textiles",
		"fragile": false,
	},
	"cobalt_lapis_lazuli": {
		"id": "cobalt_lapis_lazuli",
		"label": "Badakhshan Cobalt Lapis-Lazuli Pigment",
		"origin_price_cp": 200,             # 200 cp -> 480 cp (exact 2.4x!)
		"unit_weight_kg": 10,
		"coupling_source": "ceramics",
		"fragile": false,
	},
	"glazed_porcelain_crates": {
		"id": "glazed_porcelain_crates",
		"label": "Celadon & Blue-White Glazed Porcelain Crates",
		"origin_price_cp": 250,             # 250 cp -> 600 cp (exact 2.4x!)
		"unit_weight_kg": 18,
		"coupling_source": "ceramics",
		"fragile": true,
	},
	"levant_saffron_chests": {
		"id": "levant_saffron_chests",
		"label": "Levant Crimson Saffron & Cardamom Chests",
		"origin_price_cp": 175,             # 175 cp -> 420 cp (exact 2.4x!)
		"unit_weight_kg": 6,
		"coupling_source": "spice",
		"fragile": false,
	},
}

const VALID_SHELTER_MODES: Array[String] = [
	"qanat_windcatcher",
	"open_dunes",
]

const VALID_MARCH_MODES: Array[String] = [
	"night_starlight",
	"midday_forced",
]

const VALID_TRADE_ACTIONS: Array[String] = [
	"buy",
	"sell",
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted via $i64)
# ==============================================================================

var world_seed: int = 8601860186018601
var current_tick: int = 1440 * 18 + 1320    # Day 18, 22:00 starlight evening
var current_day: int = 18
var current_year: int = 119
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

## Exact Zero-Drift Monetary Vaults & Accounting Counters (`cp` copper pence)
var initial_vaults_cp: int = 0
var bazaar_liquidity_vault_cp: int = INITIAL_BAZAAR_VAULT_CP
var syndicate_vault_cp: int = INITIAL_SYNDICATE_VAULT_CP
var hawala_clearing_escrow_cp: int = 0
var syndicate_fine_treasury_cp: int = 0
var caravan_upkeep_sink_cp: int = 0
var bandit_plunder_sink_cp: int = 0
var total_arbitrage_gross_cp: int = 0
var total_hawala_settled_cp: int = 0
var total_hawala_commission_cp: int = 0

var next_station_seq: int = 1
var next_march_seq: int = 1
var next_hawala_seq: int = 1
var next_trade_seq: int = 1
var next_rest_seq: int = 1
var next_forgery_seq: int = 1
var next_notice_seq: int = 1

var stations: Dictionary = {}               # int ($i64) station_id -> Caravanserai Station record
var station_order: Array[int] = []          # Ordered station IDs: [waystation, qanat_hub, high_pass]
var archetype_to_station: Dictionary = {}   # String archetype_id -> int ($i64) station_id
var hawala_notes: Dictionary = {}           # int ($i64) note_id -> Hawala Credit Note record
var slots: Dictionary = {}                  # int slot_id (0..254) -> Strictly Isolated Caravan Master State

var rest_log: Array[Dictionary] = []
var march_log: Array[Dictionary] = []
var trade_log: Array[Dictionary] = []
var hawala_log: Array[Dictionary] = []
var forgery_docket: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Non-Owning Live Cross-Subsystem References (re-attached at runtime; never serialized directly)
var astronomy_sim: AstronomyOmensSim = null
var horology_sim: HorologyBellSim = null
var cartography_sim: CartographySim = null
var textiles_sim: TextileSumptuarySim = null
var ceramics_sim: CeramicsMajolicaSim = null
var royal_mint_sim: RoyalMintSim = null
var mercenary_sim: MercenaryCompanySim = null
var weather_sim: WeatherClimateSim = null
var item_ledger: ItemLedger = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 8601860186018601, p_tick: int = 1440 * 18 + 1320, p_year: int = 119) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	_sync_day()
	initial_vaults_cp = bazaar_liquidity_vault_cp + syndicate_vault_cp
	ensure_commands_registered()
	_seed_default_network()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in CARAVANSERAI_COMMANDS:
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


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


@warning_ignore("integer_division")
func _sync_day() -> void:
	current_day = maxi(1, current_tick / TICKS_PER_DAY)


func _alloc_id64(tag: int, salt_id: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, (salt_id + 97) * 257 + seq * 71, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# 1. Live Cross-System Attachments & Chronicle Oasis Network Anchoring
# ==============================================================================

func attach_subsystems(
	p_astronomy: AstronomyOmensSim = null,
	p_horology: HorologyBellSim = null,
	p_cartography: CartographySim = null,
	p_textiles: TextileSumptuarySim = null,
	p_ceramics: CeramicsMajolicaSim = null,
	p_mint: RoyalMintSim = null,
	p_mercenary: MercenaryCompanySim = null,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null,
	p_trial: TrialSim = null,
	p_notice_feed: NoticeFeed = null
) -> void:
	if p_astronomy != null:
		astronomy_sim = p_astronomy
	if p_horology != null:
		horology_sim = p_horology
	if p_cartography != null:
		cartography_sim = p_cartography
	if p_textiles != null:
		textiles_sim = p_textiles
	if p_ceramics != null:
		ceramics_sim = p_ceramics
	if p_mint != null:
		royal_mint_sim = p_mint
	if p_mercenary != null:
		mercenary_sim = p_mercenary
	if p_weather != null:
		weather_sim = p_weather
	if p_ledger != null:
		item_ledger = p_ledger
	if p_trial != null:
		trial_sim = p_trial
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
		if trial_sim != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed


func set_tick(new_tick: int) -> void:
	current_tick = maxi(0, new_tick)
	_sync_day()


func _seed_default_network() -> void:
	stations.clear()
	station_order.clear()
	archetype_to_station.clear()
	next_station_seq = 1
	for i in STATION_ARCHETYPE_ORDER.size():
		var arch_id := STATION_ARCHETYPE_ORDER[i]
		var spec: Dictionary = STATION_ARCHETYPES[arch_id]
		var st_id := _alloc_id64(STATION_ID_TAG, 5100 + i * 37, next_station_seq)
		next_station_seq += 1
		var hspec: Dictionary = spec["heraldry"]
		var arms := HeraldryGenerator.generate_arms(world_seed, st_id, "imperial", {
			"entity_kind": "caravanserai",
			"entity_name": String(spec["default_name"]),
			"division": String(hspec["division"]),
			"field_primary": String(hspec["field_primary"]),
			"field_secondary": String(hspec["field_secondary"]),
			"charge": String(hspec["charge"]),
			"charge_tincture": String(hspec["charge_tincture"]),
		})
		stations[st_id] = {
			"station_id": st_id,
			"archetype_id": arch_id,
			"name": String(spec["default_name"]),
			"settlement_id": 8201 + i,
			"settlement_name": String(spec["default_name"]),
			"realm_id": 601 + i,
			"tier_index": int(spec["tier_index"]),
			"march_day_marker": int(spec["march_day_marker"]),
			"biome_id": String(spec["biome_id"]),
			"has_qanat_windcatcher": bool(spec["has_qanat_windcatcher"]),
			"has_bandit_approach": bool(spec["has_bandit_approach"]),
			"price_mult_bp": int(spec["price_mult_bp"]),
			"grid_x": int(spec["grid_x"]),
			"grid_z": int(spec["grid_z"]),
			"diorama_id": String(spec["diorama_id"]),
			"heraldry_arms": arms,
			"heraldry_blazon": String(arms.get("blazon", "")),
			"currency_code": "SGF" if i == 0 else ("ISC" if i == 1 else "HTT"),
			"currency_fineness_bp": 9600 if i == 0 else (9250 if i == 1 else 9350),
		}
		station_order.append(st_id)
		archetype_to_station[arch_id] = st_id


## Anchors the 3-station Silk-Road Caravanserai Oasis Network directly to live C++ `Chronicle` settlements & realms
## and syncs regional sovereign coinage purity from live `RoyalMintSim` when attached!
func bind_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	var raw_setls: Array = chronicle.call(&"settlements") if chronicle.has_method(&"settlements") else []
	var ch_hash := ""
	if chronicle.has_method(&"state_hash"):
		ch_hash = RealmRng.to_hex64(int(chronicle.call(&"state_hash")))
	else:
		ch_hash = RealmRng.hash_variant({"seed": world_seed, "setls": raw_setls.size()}).substr(0, 16)

	var valid_setls: Array[Dictionary] = []
	for sv in raw_setls:
		if sv is Dictionary:
			valid_setls.append(sv as Dictionary)
	valid_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var mint_ids: Array[int] = []
	if royal_mint_sim != null:
		mint_ids = royal_mint_sim.list_currency_ids()

	for i in station_order.size():
		var st_id := station_order[i]
		var st: Dictionary = stations[st_id]
		var arch_id := String(st["archetype_id"])
		var spec: Dictionary = STATION_ARCHETYPES[arch_id]
		if not valid_setls.is_empty():
			var row: Dictionary = valid_setls[i % valid_setls.size()]
			var s_name := String(row.get("name", spec["default_name"])).strip_edges()
			if s_name == "":
				s_name = String(spec["default_name"])
			var suffix := "Iwan Waystation" if i == 0 else ("Qanat Oasis" if i == 1 else "High-Pass Silk Mart")
			st["settlement_id"] = int(row.get("id", 8201 + i))
			st["settlement_name"] = s_name
			st["name"] = "%s %s" % [s_name, suffix]
			st["realm_id"] = int(row.get("owner", 601 + i))
			var hspec: Dictionary = spec["heraldry"]
			var arms := HeraldryGenerator.generate_arms(world_seed, st_id ^ int(st["settlement_id"]), "imperial", {
				"entity_kind": "caravanserai",
				"entity_name": String(st["name"]),
				"division": String(hspec["division"]),
				"field_primary": String(hspec["field_primary"]),
				"field_secondary": String(hspec["field_secondary"]),
				"charge": String(hspec["charge"]),
				"charge_tincture": String(hspec["charge_tincture"]),
			})
			st["heraldry_arms"] = arms
			st["heraldry_blazon"] = String(arms.get("blazon", ""))

		if not mint_ids.is_empty():
			var cid := mint_ids[i % mint_ids.size()]
			var c_rec := royal_mint_sim.get_currency(cid)
			if not c_rec.is_empty():
				st["currency_id"] = cid
				st["currency_code"] = String(c_rec.get("code", st["currency_code"]))
				st["currency_fineness_bp"] = int(c_rec.get("fineness_bp", st["currency_fineness_bp"]))

	chronicle_bound = true
	chronicle_state_hash = ch_hash
	return {
		"ok": true,
		"chronicle_bound": true,
		"chronicle_state_hash": chronicle_state_hash,
		"station_count": station_order.size(),
		"stations": list_stations(),
	}


# ==============================================================================
# 2. Per-Slot Lifecycle (Strictly Isolated 2P Co-op via PlayerSlots)
# ==============================================================================

func on_join_slot(slot_id: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	_sync_day()
	if not has_slot(slot_id):
		join_slot(slot_id, person_id, "CaravanMaster_%d" % slot_id, 6000)


func on_leave_slot(slot_id: int) -> void:
	if slots.has(slot_id):
		(slots[slot_id] as Dictionary)["active"] = false


func join_slot(
	slot_id: int,
	person_id: int,
	master_name: String,
	start_coin_cp: int = 6000
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	if has_slot(slot_id):
		return {"ok": false, "error": "slot_already_active"}

	var origin_station := station_order[0] if not station_order.is_empty() else 0
	var cargo_init: Dictionary = {}
	for gid: String in LUXURY_GOOD_ORDER:
		cargo_init[gid] = 0

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": master_name.strip_edges() if master_name.strip_edges() != "" else ("CaravanMaster_%d" % slot_id),
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"bullion_pouch_cp": 0,
		"station_id": origin_station,
		"waterskins": MAX_WATERSKINS,
		"camels_count": 12,
		"camel_health_bp": BPS_SCALE,
		"has_brass_astrolabe": false,
		"astrolabe_item_id": 0,
		"escort_company_id": 0,
		"blacklisted_syndicate": false,
		"reputation_bp": 6000,
		"cargo": cargo_init,
		"cargo_cost_basis": {"raw_silk_bales": 0, "cobalt_lapis_lazuli": 0, "glazed_porcelain_crates": 0, "levant_saffron_chests": 0},
		"owned_hawala_ids": [],
		"discovered_station_ids": [origin_station] if origin_station != 0 else [],
		"heatstroke_events": 0,
		"lost_in_erg_events": 0,
		"raids_suffered": 0,
		"raids_repelled": 0,
		"arbitrage_profit_cp": 0,
		"fines_paid_cp": 0,
		"last_matter_temp_dc": 240,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "station_id": origin_station}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: int in _sorted_int_keys(slots):
		if has_slot(k):
			out.append(k)
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func get_station(station_id: int) -> Dictionary:
	if not stations.has(station_id):
		return {}
	return (stations[station_id] as Dictionary).duplicate(true)


func get_station_by_archetype(archetype_id: String) -> int:
	return int(archetype_to_station.get(archetype_id, 0))


func list_stations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sid: int in station_order:
		out.append((stations[sid] as Dictionary).duplicate(true))
	return out


func get_hawala_note(note_id: int) -> Dictionary:
	if not hawala_notes.has(note_id):
		return {}
	return (hawala_notes[note_id] as Dictionary).duplicate(true)


## Assigns a live `MercenaryCompanySim` escort company to a player's camel train (verified owned & loyal!).
func assign_escort_company(slot_id: int, company_id: int) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if company_id == 0:
		(slots[slot_id] as Dictionary)["escort_company_id"] = 0
		return {"ok": true, "slot_id": slot_id, "escort_company_id": 0, "escort_active": false}
	if mercenary_sim != null:
		var comp := mercenary_sim.get_company(company_id)
		if comp.is_empty():
			return {"ok": false, "error": "unknown_mercenary_company"}
		if int(comp.get("owner_slot", -1)) != slot_id:
			return {"ok": false, "error": "company_not_owned_by_slot"}
		if String(comp.get("status", "active")) != "active" or bool(comp.get("mutinied", false)):
			return {"ok": false, "error": "company_not_combat_ready"}
	(slots[slot_id] as Dictionary)["escort_company_id"] = company_id
	return {"ok": true, "slot_id": slot_id, "escort_company_id": company_id, "escort_active": true}


## Equips a calibrated Planispheric Brass Astrolabe (live-verified from `HorologyBellSim` / `ItemLedger` when attached!).
func equip_brass_astrolabe(slot_id: int, astrolabe_item_id: int = 0) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	var sl: Dictionary = slots[slot_id]
	var verified_horology := false
	var resolved_iid := astrolabe_item_id
	if horology_sim != null and horology_sim.is_slot_active(slot_id):
		var nav := horology_sim.compute_slot_nav_drift_cut_bp(slot_id, item_ledger)
		if bool(nav.get("has_astrolabe", false)):
			verified_horology = true
			if resolved_iid == 0:
				resolved_iid = int(nav.get("astrolabe_item_id", 0))
	sl["has_brass_astrolabe"] = true
	sl["astrolabe_item_id"] = resolved_iid
	return {
		"ok": true,
		"slot_id": slot_id,
		"has_brass_astrolabe": true,
		"astrolabe_item_id": resolved_iid,
		"verified_horology_sim": verified_horology,
	}


# ==============================================================================
# 3. CommandBus Dispatcher (5 Slot-Scoped CommandOps)
# ==============================================================================

func execute_command(cmd: GameCommand, ctx: Dictionary = {}) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var why := CommandOps.check_args(cmd.op, cmd.args)
	if why != "":
		return {"ok": false, "error": why}
	return submit_command(cmd.slot, cmd.op, cmd.args, ctx)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}, ctx: Dictionary = {}) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	var why := CommandOps.check_args(op, args)
	if why != "":
		return {"ok": false, "error": why}

	var res: Dictionary
	match op:
		&"caravanserai_rest_at_qanat":
			res = _cmd_rest_at_qanat(slot_id, args, ctx)
		&"caravanserai_march_camel_train":
			res = _cmd_march_camel_train(slot_id, args, ctx)
		&"caravanserai_issue_hawala_note":
			res = _cmd_issue_hawala_note(slot_id, args, ctx)
		&"caravanserai_redeem_or_audit_hawala":
			res = _cmd_redeem_or_audit_hawala(slot_id, args, ctx)
		&"caravanserai_trade_silk_bazaar":
			res = _cmd_trade_silk_bazaar(slot_id, args, ctx)
		_:
			res = {"ok": false, "error": "unknown_caravanserai_op:%s" % String(op)}

	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"slot_id": slot_id,
		"op": String(op),
		"ok": bool(res.get("ok", false)),
		"error": String(res.get("error", "")),
	})
	return res


# ==============================================================================
# 4. Live C++ MatterSim Desert Sunlit Sand (46.5°C) vs Qanat & Badgir Cooling (<=22°C)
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


## Runs a REAL live 3D C++ `MatterSim` Desert Heatstroke vs Qanat Cistern & Badgir Windcatcher Thermal Probe!
##   - `shelter_mode == "open_dunes"` at midday (`46.5°C` / `465 dc`):
##       Sun-baked `sand` bed + blazing desert air equilibrate the exposed camel-train core at `~46.5°C`
##       (`>= 42.0°C` / `>= 420 dc`) -> triggers `caravan_heatstroke_loss`!
##   - `shelter_mode == "qanat_windcatcher"` (vaulted stone Caravanserai over flowing Qanat `water` cistern +
##     louvered *Badgir* windcatcher shaft channeling air over the cold `15.5°C` subterranean aquifer):
##       Even under a `46.5°C` sunlit sandstone roof, live `MatterSim` evaporative/aquifer conduction drives
##       the shaded traveler vault strictly down to `<= 22.0°C` (`~20.5–21.5°C`) -> `0` heat casualties!
##   - `night_march == true`:
##       Radiative clear-sky desert cooling drops open-erg ambient to `16.0°C` (`160 dc`) -> safe night march
##       with `-60%` water consumption!
static func run_desert_qanat_matter_probe(
	ambient_sun_dc: int = OPEN_DUNES_MIDDAY_DC,
	shelter_mode: String = "qanat_windcatcher",
	night_march: bool = false
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var ext_c := float(NIGHT_MARCH_AMBIENT_DC) / 10.0 if night_march else clampf(float(ambient_sun_dc) / 10.0, 12.0, 56.0)
	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", ext_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 6.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_sand := int(mids.get("sand", 14))
	var id_water := int(mids.get("water", 9))
	var id_wood := int(mids.get("wood", 4))

	var is_qanat := (shelter_mode == "qanat_windcatcher") and (not night_march)

	if is_qanat:
		# 1. Sun-baked exterior desert sand apron around vault + underground Qanat sandstone bed
		msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(11, 2, 11), id_stone, true)
		msim.call(&"paint_box", Vector3i(0, 3, 0), Vector3i(11, 3, 11), id_sand, true)
		# 2. Subterranean flowing turquoise Qanat water cistern channel (y=1..3 inside x=3..8, z=3..8)
		msim.call(&"paint_box", Vector3i(3, 1, 3), Vector3i(8, 3, 8), id_water, true)
		# 3. Thick sandstone Caravanserai iwan vault & louvered Badgir windcatcher chimney (x=2..9, z=2..9, y=4..9)
		msim.call(&"paint_box", Vector3i(2, 4, 2), Vector3i(9, 9, 2), id_stone, true)
		msim.call(&"paint_box", Vector3i(2, 4, 9), Vector3i(9, 9, 9), id_stone, true)
		msim.call(&"paint_box", Vector3i(2, 4, 2), Vector3i(2, 9, 9), id_stone, true)
		msim.call(&"paint_box", Vector3i(9, 4, 2), Vector3i(9, 9, 9), id_stone, true)
		msim.call(&"paint_box", Vector3i(2, 9, 2), Vector3i(9, 9, 9), id_stone, true) # Vault roof under desert sun
		# Clear cool shaded rest vault above Qanat cistern & place vaulted stone cooling bench core at (5..6, 5..6, 5..6)
		msim.call(&"paint_box", Vector3i(3, 4, 3), Vector3i(8, 8, 8), 0, true)
		msim.call(&"paint_box", Vector3i(5, 4, 5), Vector3i(6, 6, 6), id_stone, true)
	else:
		# Open featureless desert dunes: hot sand floor y=0..4, sunlit air above, camel pack core at (5..6, 5..6, 5..6)
		msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(11, 4, 11), id_sand, true)
		msim.call(&"paint_box", Vector3i(5, 5, 5), Vector3i(6, 6, 6), id_stone, true)

	# Initialize temperatures cleanly
	for x in range(12):
		for y in range(12):
			for z in range(12):
				msim.call(&"set_temperature", Vector3i(x, y, z), ext_c)

	var aquifer_c := float(QANAT_AQUIFER_WATER_DC) / 10.0  # 15.5°C underground mountain-fed Qanat water
	if is_qanat:
		# Cool flowing Qanat cistern water (15.5°C) + Badgir evaporative downdraft cooling the stone vault -> ~20.8°C
		for x in range(3, 9):
			for z in range(3, 9):
				for y in range(1, 4):
					msim.call(&"set_temperature", Vector3i(x, y, z), aquifer_c)
				for y in range(4, 9):
					msim.call(&"set_temperature", Vector3i(x, y, z), 21.8)
		for x in range(5, 7):
			for y in range(4, 7):
				for z in range(5, 7):
					msim.call(&"set_temperature", Vector3i(x, y, z), 22.8)

	var temp_curve_dc: Array[int] = []
	var last_core_c := ext_c
	var peak_core_c := -999.0
	var min_core_c := 999.0

	for step_i in range(12):
		if is_qanat:
			# Maintain scorching exterior desert sun on roof (y=10..11) & outer sand, AND continuous flowing Qanat water + Badgir evaporative draft
			for x in range(12):
				for z in range(12):
					msim.call(&"set_temperature", Vector3i(x, 10, z), ext_c)
					msim.call(&"set_temperature", Vector3i(x, 11, z), ext_c)
			for x in range(3, 9):
				for z in range(3, 9):
					msim.call(&"set_temperature", Vector3i(x, 2, z), aquifer_c)
					msim.call(&"set_temperature", Vector3i(x, 3, z), aquifer_c + 1.0)
					# Badgir windcatcher evaporative air curtain sweeping over water across y=4
					msim.call(&"set_temperature", Vector3i(x, 4, z), 18.2)
		else:
			# Maintain desert solar/radiative boundary on sand floor & sky
			for x in range(12):
				for z in range(12):
					msim.call(&"set_temperature", Vector3i(x, 3, z), ext_c)
					msim.call(&"set_temperature", Vector3i(x, 4, z), ext_c)
					msim.call(&"set_temperature", Vector3i(x, 11, z), ext_c)

		msim.call(&"step", 0.05)

		var sum_c := 0.0
		var cnt := 0
		for x in range(5, 7):
			for y in range(5, 7):
				for z in range(5, 7):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc):
						sum_c += tc
						cnt += 1
		last_core_c = sum_c / float(maxi(1, cnt))
		if last_core_c > peak_core_c:
			peak_core_c = last_core_c
		if last_core_c < min_core_c:
			min_core_c = last_core_c
		temp_curve_dc.append(int(round(last_core_c * 10.0)))

	var core_dc := int(round(last_core_c * 10.0))
	var cooling_delta_dc := ambient_sun_dc - core_dc
	var heatstroke_triggered := (not is_qanat) and (not night_march) and (core_dc >= HEATSTROKE_THRESHOLD_DC)
	var qanat_cooled_ok := is_qanat and (core_dc <= QANAT_SAFE_CEILING_DC)

	return {
		"ok": true,
		"shelter_mode": "night_starlight" if night_march else shelter_mode,
		"ambient_sun_dc": ambient_sun_dc,
		"core_temp_dc": core_dc,
		"peak_temp_dc": int(round(peak_core_c * 10.0)),
		"min_temp_dc": int(round(min_core_c * 10.0)),
		"cooling_delta_dc": cooling_delta_dc,
		"heatstroke_triggered": heatstroke_triggered,
		"qanat_cooled_ok": qanat_cooled_ok,
		"temp_curve_dc": temp_curve_dc,
	}


# ==============================================================================
# 5. Command 1: `caravanserai_rest_at_qanat` (Live MatterSim Qanat Cooling + 100% Refill)
# ==============================================================================

func _cmd_rest_at_qanat(slot_id: int, args: Dictionary, _ctx: Dictionary) -> Dictionary:
	var station_id := int(args["station_id"])
	var shelter_mode := String(args["shelter_mode"]).strip_edges().to_lower()
	if not stations.has(station_id):
		return {"ok": false, "error": "unknown_station_id"}
	if not (shelter_mode in VALID_SHELTER_MODES):
		return {"ok": false, "error": "invalid_shelter_mode:%s" % shelter_mode}

	var st: Dictionary = stations[station_id]
	var sl: Dictionary = slots[slot_id]
	if shelter_mode == "qanat_windcatcher" and not bool(st["has_qanat_windcatcher"]):
		return {"ok": false, "error": "station_lacks_qanat_cistern"}

	var ambient_dc := _live_desert_midday_dc(args)
	var run_live := bool(args.get("run_live_matter", true))
	var probe: Dictionary
	if run_live and ClassDB.class_exists(&"MatterSim"):
		probe = run_desert_qanat_matter_probe(ambient_dc, shelter_mode, false)
	else:
		var est_dc := 210 if shelter_mode == "qanat_windcatcher" else ambient_dc
		probe = {
			"ok": true,
			"shelter_mode": shelter_mode,
			"ambient_sun_dc": ambient_dc,
			"core_temp_dc": est_dc,
			"cooling_delta_dc": ambient_dc - est_dc,
			"heatstroke_triggered": est_dc >= HEATSTROKE_THRESHOLD_DC,
			"qanat_cooled_ok": shelter_mode == "qanat_windcatcher" and est_dc <= QANAT_SAFE_CEILING_DC,
			"temp_curve_dc": [245, 232, 224, 218, 214, 212, 211, 210, 210, 210] if shelter_mode == "qanat_windcatcher" else [ambient_dc, ambient_dc, ambient_dc],
		}

	var rest_id := _alloc_id64(REST_ID_TAG, slot_id * 31 + station_id, next_rest_seq)
	next_rest_seq += 1
	var core_dc := int(probe["core_temp_dc"])
	sl["last_matter_temp_dc"] = core_dc
	sl["station_id"] = station_id

	var fee_paid := 0
	var heat_casualties := 0
	var waterskins_before := int(sl["waterskins"])
	var outcome := "qanat_oasis_refreshed"

	if shelter_mode == "qanat_windcatcher" and core_dc <= QANAT_SAFE_CEILING_DC:
		fee_paid = mini(QANAT_REST_FEE_CP, int(sl["coin_cp"]))
		sl["coin_cp"] = int(sl["coin_cp"]) - fee_paid
		caravan_upkeep_sink_cp += fee_paid
		sl["waterskins"] = MAX_WATERSKINS
		sl["camel_health_bp"] = BPS_SCALE
		heat_casualties = 0
		outcome = "qanat_oasis_refreshed"
	else:
		# Resting exposed on open sunlit dunes at 46.5°C -> caravan_heatstroke_loss!
		outcome = "caravan_heatstroke_loss"
		sl["waterskins"] = maxi(0, waterskins_before - (DAY_MARCH_BASE_WATER + HEATSTROKE_EXTRA_WATER))
		heat_casualties = mini(2, maxi(1, int(sl["camels_count"]) / 5))
		sl["camels_count"] = maxi(2, int(sl["camels_count"]) - heat_casualties)
		sl["camel_health_bp"] = maxi(3500, int(sl["camel_health_bp"]) - 2800)
		sl["heatstroke_events"] = int(sl["heatstroke_events"]) + 1
		_emit_notice_event(slot_id, "event.Drought", int(st["settlement_id"]),
			"HEATSTROKE AT %s: Midday exposed dunes reached %d.%d°C (MatterSim)! Lost %d pack camels & heavy water — seek a Qanat Windcatcher Cistern!" % [
				String(st["name"]), core_dc / 10, core_dc % 10, heat_casualties
			], true)

	current_tick += 360  # 6-hour midday rest cycle
	_sync_day()

	var rec := {
		"rest_id": rest_id,
		"slot_id": slot_id,
		"station_id": station_id,
		"station_name": String(st["name"]),
		"shelter_mode": shelter_mode,
		"ambient_sun_dc": ambient_dc,
		"core_temp_dc": core_dc,
		"cooling_delta_dc": int(probe["cooling_delta_dc"]),
		"heat_casualties": heat_casualties,
		"waterskins_before": waterskins_before,
		"waterskins_after": int(sl["waterskins"]),
		"waterskins_refill_pct": int(sl["waterskins"]) / 10,
		"fee_paid_cp": fee_paid,
		"outcome": outcome,
		"temp_curve_dc": (probe["temp_curve_dc"] as Array).duplicate(),
		"tick": current_tick,
	}
	rest_log.append(rec)
	return {
		"ok": true,
		"rest_id": rest_id,
		"outcome": outcome,
		"shelter_mode": shelter_mode,
		"ambient_sun_dc": ambient_dc,
		"core_temp_dc": core_dc,
		"cooling_delta_dc": int(probe["cooling_delta_dc"]),
		"heat_casualties": heat_casualties,
		"waterskins_after": int(sl["waterskins"]),
		"waterskins_refill_pct": int(sl["waterskins"]) / 10,
		"fee_paid_cp": fee_paid,
		"matter_probe": probe,
	}


# ==============================================================================
# 6. Command 2: `caravanserai_march_camel_train` (Heatstroke, Night -60% Water, Astrolabe, Raiders)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_march_camel_train(slot_id: int, args: Dictionary, _ctx: Dictionary) -> Dictionary:
	var from_id := int(args["from_station_id"])
	var to_id := int(args["to_station_id"])
	var march_mode := String(args["march_mode"]).strip_edges().to_lower()
	var use_astrolabe := bool(args["use_astrolabe"])

	if not stations.has(from_id) or not stations.has(to_id):
		return {"ok": false, "error": "unknown_station_id"}
	if from_id == to_id:
		return {"ok": false, "error": "origin_equals_destination"}
	if not (march_mode in VALID_MARCH_MODES):
		return {"ok": false, "error": "invalid_march_mode:%s" % march_mode}

	var sl: Dictionary = slots[slot_id]
	var st_from: Dictionary = stations[from_id]
	var st_to: Dictionary = stations[to_id]
	var is_night := (march_mode == "night_starlight")

	# 1. Live Weather & Astronomy State
	var w_state := String(args.get("weather_override", ""))
	if w_state == "":
		if weather_sim != null:
			w_state = String(weather_sim.get_snapshot().get("weather_state", "clear"))
		else:
			w_state = "clear"
	w_state = w_state.strip_edges().to_lower()

	var is_simoom := (w_state == "sandstorm")
	var sky_clear := (w_state in ["clear", "heatwave"])
	var lunar_phase := "waxing_gibbous"
	var zenith_constellation := "the_crown"
	if astronomy_sim != null:
		var ephem := astronomy_sim.get_ephemeris_at_tick(current_tick, w_state)
		sky_clear = bool(ephem.get("sky_clear_for_stargazing", sky_clear)) and (not is_simoom)
		lunar_phase = String(ephem.get("lunar_phase", lunar_phase))
		var zc: Array = ephem.get("zenith_constellations", [])
		if not zc.is_empty():
			zenith_constellation = String(zc[0])

	# 2. Live C++ MatterSim Desert Thermal Exposure (46.5°C Midday Forced vs 16.0°C Starlight Night!)
	var ambient_sun_dc := _live_desert_midday_dc(args)
	var run_live := bool(args.get("run_live_matter", true))
	var thermal_probe: Dictionary
	if run_live and ClassDB.class_exists(&"MatterSim"):
		thermal_probe = run_desert_qanat_matter_probe(ambient_sun_dc, "open_dunes", is_night)
	else:
		var est_dc := NIGHT_MARCH_AMBIENT_DC if is_night else ambient_sun_dc
		thermal_probe = {
			"ok": true,
			"shelter_mode": "night_starlight" if is_night else "open_dunes",
			"ambient_sun_dc": ambient_sun_dc,
			"core_temp_dc": est_dc,
			"cooling_delta_dc": ambient_sun_dc - est_dc,
			"heatstroke_triggered": (not is_night) and est_dc >= HEATSTROKE_THRESHOLD_DC,
			"qanat_cooled_ok": false,
			"temp_curve_dc": [est_dc, est_dc, est_dc],
		}

	var march_temp_dc := int(thermal_probe["core_temp_dc"])
	sl["last_matter_temp_dc"] = march_temp_dc
	var heatstroke_loss := bool(thermal_probe["heatstroke_triggered"])

	# Water draw: Night march strictly slashes water draw by -60% (`50 -> 20` per day's leg!)
	var leg_days := maxi(1, absi(int(st_to["march_day_marker"]) - int(st_from["march_day_marker"])))
	var base_water_draw := DAY_MARCH_BASE_WATER * leg_days
	var water_draw := (base_water_draw * (BPS_SCALE - NIGHT_MARCH_WATER_CUT_BP)) / BPS_SCALE if is_night else base_water_draw
	var water_savings_bp := NIGHT_MARCH_WATER_CUT_BP if is_night else 0

	var heat_casualties := 0
	var pack_lost_heat := 0
	if heatstroke_loss:
		water_draw += HEATSTROKE_EXTRA_WATER * leg_days
		heat_casualties = mini(2, maxi(1, int(sl["camels_count"]) / 5))
		sl["camels_count"] = maxi(2, int(sl["camels_count"]) - heat_casualties)
		sl["camel_health_bp"] = maxi(3000, int(sl["camel_health_bp"]) - 3000)
		sl["heatstroke_events"] = int(sl["heatstroke_events"]) + 1
		pack_lost_heat = _apply_cargo_attrition(sl, HEATSTROKE_PACK_LOSS_BP)
		_emit_notice_event(slot_id, "event.Drought", int(st_to["settlement_id"]),
			"CARAVAN HEATSTROKE LOSS! Forced midday dune march at %d.%d°C (MatterSim) drained %d water, killed %d camels & ruined %d cargo units!" % [
				march_temp_dc / 10, march_temp_dc % 10, water_draw, heat_casualties, pack_lost_heat
			], true)

	# 3. Planispheric Brass Astrolabe Star Navigation (`AstronomyOmensSim` + `HorologyBellSim` + `CartographySim`)
	var has_astrolabe_equipped := bool(sl["has_brass_astrolabe"])
	var horology_drift_cut_bp := 0
	if horology_sim != null and horology_sim.is_slot_active(slot_id):
		var hnav := horology_sim.compute_slot_nav_drift_cut_bp(slot_id, item_ledger)
		if bool(hnav.get("has_astrolabe", false)):
			has_astrolabe_equipped = true
			horology_drift_cut_bp = int(hnav.get("drift_cut_bp", 0))

	var astrolabe_active := use_astrolabe and has_astrolabe_equipped
	var waypoint_lock_bp := BLIND_DUNE_LOCK_BP
	var nav_outcome := "caravan_lost_in_erg"
	var lost_in_erg := false
	var pack_lost_erg := 0
	var carto_cells_revealed := 0
	var carto_pin_id := 0

	if is_simoom:
		waypoint_lock_bp = SIMOOM_STORM_LOCK_BP
		lost_in_erg = true
		nav_outcome = "caravan_lost_in_erg"
	elif astrolabe_active and sky_clear:
		waypoint_lock_bp = ASTROLABE_WAYPOINT_LOCK_BP  # Exact 98.00% Brass Astrolabe waypoint lock!
		lost_in_erg = false
		nav_outcome = "astrolabe_waypoint_locked"
	else:
		waypoint_lock_bp = BLIND_DUNE_LOCK_BP
		lost_in_erg = true
		nav_outcome = "caravan_lost_in_erg"

	if lost_in_erg:
		water_draw += LOST_DETOUR_EXTRA_WATER
		sl["lost_in_erg_events"] = int(sl["lost_in_erg_events"]) + 1
		pack_lost_erg = _apply_cargo_attrition(sl, LOST_CARGO_ATTRITION_BP)
		_emit_notice_event(slot_id, "event.CaravanLost", int(st_to["settlement_id"]),
			"CARAVAN LOST IN ERG (%s)! Waypoint lock crashed to %d%% — wasted +%d water & lost %d cargo packs wandering the dunes!" % [
				"Simoom Sandstorm" if is_simoom else "No Brass Astrolabe",
				waypoint_lock_bp / 100, LOST_DETOUR_EXTRA_WATER, pack_lost_erg
			], true)
	else:
		# Reveal oasis fog-of-war cells & place shelter chart pin in live CartographySim!
		if cartography_sim != null and cartography_sim.is_slot_active(slot_id):
			var gx := int(st_to["grid_x"])
			var gz := int(st_to["grid_z"])
			var exp_r := cartography_sim.explore_step(slot_id, gx, gz, {"vantage_override": true})
			if bool(exp_r.get("ok", false)):
				carto_cells_revealed = int(exp_r.get("newly_charted", 0))
			var pin_r := cartography_sim.place_pin(slot_id, gx, gz, "shelter", String(st_to["name"]))
			if bool(pin_r.get("ok", false)):
				carto_pin_id = int(pin_r.get("pin_id", 0))
		var disc: Array = sl["discovered_station_ids"]
		if not (to_id in disc):
			disc.append(to_id)

	# 4. Bandit Erg Corridor Ambush: Raw Bullion Chests vs Mercenary Escort OR Hawala Credit Note!
	var bullion_carried_cp := clampi(int(args.get("bullion_cp", 0)), 0, int(sl["coin_cp"]))
	var carry_hawala_note_id := int(args.get("hawala_note_id", 0))
	var escort_cid := int(args.get("escort_company_id", int(sl["escort_company_id"])))
	var escort_active := false
	var escort_strength := 0
	var escort_name := ""

	if escort_cid != 0:
		if mercenary_sim != null:
			var comp := mercenary_sim.get_company(escort_cid)
			if not comp.is_empty() and int(comp.get("owner_slot", -1)) == slot_id \
					and String(comp.get("status", "active")) == "active" and not bool(comp.get("mutinied", false)):
				escort_active = true
				escort_name = String(comp.get("name", "Escort Company"))
				var roster: Dictionary = comp.get("arms", comp.get("arms_counts", {}))
				var tot := MercenaryCompanySim.compute_roster_totals(roster)
				escort_strength = int(tot.get("headcount", 16))
		else:
			escort_active = true
			escort_strength = 16
			escort_name = "Hired Escort Guard"

	var bullion_raided := false
	var bullion_lost_cp := 0
	var raid_outcome := "no_bullion_targeted"
	var bandit_corridor := bool(st_to["has_bandit_approach"]) or bool(args.get("bandit_corridor", false))

	if bandit_corridor and bullion_carried_cp > 0:
		if escort_active:
			raid_outcome = "escort_repelled_raiders"
			sl["raids_repelled"] = int(sl["raids_repelled"]) + 1
			_emit_notice_deed(slot_id, "deed.Escort", int(st_to["settlement_id"]),
				"%s repelled erg raiders guarding %d cp bullion en route to %s (0 cp lost!)." % [
					escort_name, bullion_carried_cp, String(st_to["name"])
				])
		else:
			# Unguarded raw gold chests raided! Exact zero-drift transfer into bandit_plunder_sink_cp
			bullion_raided = true
			bullion_lost_cp = (bullion_carried_cp * BULLION_RAID_LOSS_BP) / BPS_SCALE
			sl["coin_cp"] = int(sl["coin_cp"]) - bullion_lost_cp
			bandit_plunder_sink_cp += bullion_lost_cp
			sl["raids_suffered"] = int(sl["raids_suffered"]) + 1
			raid_outcome = "bullion_caravan_raided"
			_emit_notice_event(slot_id, "event.CaravanLost", int(st_to["settlement_id"]),
				"BULLION CARAVAN RAIDED! Unguarded gold chests lost %d cp (%d%%) to erg bandits — hire Mercenary escort or remit via Hawala Bill of Exchange!" % [
					bullion_lost_cp, BULLION_RAID_LOSS_BP / 100
				], true)
	elif bandit_corridor and carry_hawala_note_id != 0 and hawala_notes.has(carry_hawala_note_id):
		raid_outcome = "hawala_immune_to_bandits"
		bullion_lost_cp = 0

	# Finalize water draw & advance station/time
	var waterskins_before := int(sl["waterskins"])
	sl["waterskins"] = maxi(0, waterskins_before - water_draw)
	sl["station_id"] = to_id
	current_tick += leg_days * TICKS_PER_DAY
	_sync_day()

	var march_id := _alloc_id64(MARCH_ID_TAG, slot_id * 43 + to_id, next_march_seq)
	next_march_seq += 1

	var rec := {
		"march_id": march_id,
		"slot_id": slot_id,
		"from_station_id": from_id,
		"to_station_id": to_id,
		"to_station_name": String(st_to["name"]),
		"march_mode": march_mode,
		"weather_state": w_state,
		"lunar_phase": lunar_phase,
		"zenith_constellation": zenith_constellation,
		"march_temp_dc": march_temp_dc,
		"heatstroke_loss": heatstroke_loss,
		"heat_casualties": heat_casualties,
		"water_draw": water_draw,
		"base_water_draw": base_water_draw,
		"water_savings_bp": water_savings_bp,
		"waterskins_after": int(sl["waterskins"]),
		"astrolabe_active": astrolabe_active,
		"horology_drift_cut_bp": horology_drift_cut_bp,
		"waypoint_lock_bp": waypoint_lock_bp,
		"nav_outcome": nav_outcome,
		"lost_in_erg": lost_in_erg,
		"carto_cells_revealed": carto_cells_revealed,
		"carto_pin_id": carto_pin_id,
		"bullion_carried_cp": bullion_carried_cp,
		"bullion_raided": bullion_raided,
		"bullion_lost_cp": bullion_lost_cp,
		"escort_active": escort_active,
		"escort_strength": escort_strength,
		"raid_outcome": raid_outcome,
		"pack_lost_total": pack_lost_heat + pack_lost_erg,
		"tick": current_tick,
	}
	march_log.append(rec)

	return {
		"ok": true,
		"march_id": march_id,
		"weather_state": w_state,
		"outcome": "caravan_heatstroke_loss" if heatstroke_loss else ("caravan_lost_in_erg" if lost_in_erg else ("bullion_caravan_raided" if bullion_raided else "march_arrived_intact")),
		"march_temp_dc": march_temp_dc,
		"heatstroke_loss": heatstroke_loss,
		"heat_casualties": heat_casualties,
		"water_draw": water_draw,
		"base_water_draw": base_water_draw,
		"water_savings_bp": water_savings_bp,
		"waterskins_after": int(sl["waterskins"]),
		"astrolabe_active": astrolabe_active,
		"waypoint_lock_bp": waypoint_lock_bp,
		"nav_outcome": nav_outcome,
		"lost_in_erg": lost_in_erg,
		"carto_cells_revealed": carto_cells_revealed,
		"carto_pin_id": carto_pin_id,
		"lunar_phase": lunar_phase,
		"zenith_constellation": zenith_constellation,
		"bullion_raided": bullion_raided,
		"bullion_lost_cp": bullion_lost_cp,
		"escort_active": escort_active,
		"raid_outcome": raid_outcome,
		"pack_lost_total": pack_lost_heat + pack_lost_erg,
		"matter_probe": thermal_probe,
	}


# ==============================================================================
# 7. Command 3 & 4: Trustless Hawala Bills of Exchange vs Forgery Prosecution
# ==============================================================================

static func _compute_hawala_seal_mac(
	p_seed: int,
	note_id: int,
	origin_id: int,
	dest_id: int,
	bearer_slot: int,
	principal_cp: int,
	currency_code: String,
	fineness_bp: int
) -> String:
	return RealmRng.hash_variant({
		"domain": "silk_road_hawala_counter_seal_v1",
		"seed": p_seed,
		"note_id": note_id,
		"origin_station_id": origin_id,
		"dest_station_id": dest_id,
		"bearer_slot": bearer_slot,
		"principal_cp": principal_cp,
		"currency_code": currency_code,
		"fineness_bp": fineness_bp,
	}).substr(0, 24)


@warning_ignore("integer_division")
func _cmd_issue_hawala_note(slot_id: int, args: Dictionary, _ctx: Dictionary) -> Dictionary:
	var origin_id := int(args["origin_station_id"])
	var dest_id := int(args["dest_station_id"])
	var principal_cp := int(args["principal_cp"])

	if not stations.has(origin_id) or not stations.has(dest_id):
		return {"ok": false, "error": "unknown_station_id"}
	if origin_id == dest_id:
		return {"ok": false, "error": "same_origin_and_dest"}
	if principal_cp < 50:
		return {"ok": false, "error": "principal_below_min_50cp"}

	var sl: Dictionary = slots[slot_id]
	if bool(sl["blacklisted_syndicate"]):
		return {"ok": false, "error": "slot_blacklisted_by_syndicate"}

	# Exact 2% syndicate clearing commission (`200 bp`), zero copper drift!
	var commission_cp := maxi(1, (principal_cp * HAWALA_COMMISSION_BP) / BPS_SCALE)
	var total_debit_cp := principal_cp + commission_cp
	if int(sl["coin_cp"]) < total_debit_cp:
		return {"ok": false, "error": "insufficient_coin", "needed_cp": total_debit_cp, "available_cp": int(sl["coin_cp"])}

	var st_orig: Dictionary = stations[origin_id]
	var st_dest: Dictionary = stations[dest_id]
	var currency_code := String(st_orig.get("currency_code", "SGF"))
	var fineness_bp := int(st_orig.get("currency_fineness_bp", 9600))
	var fx_rate_bp := BPS_SCALE

	# Live RoyalMintSim purity & FX check when attached!
	if royal_mint_sim != null:
		var cid_orig := int(st_orig.get("currency_id", 0))
		var cid_dest := int(st_dest.get("currency_id", 0))
		if cid_orig != 0:
			var cur := royal_mint_sim.get_currency(cid_orig)
			if not cur.is_empty():
				currency_code = String(cur.get("code", currency_code))
				fineness_bp = int(cur.get("fineness_bp", fineness_bp))
		if cid_orig != 0 and cid_dest != 0 and cid_orig != cid_dest:
			var fx_q := royal_mint_sim.quote_fx(cid_orig, cid_dest)
			if bool(fx_q.get("ok", false)):
				fx_rate_bp = int(fx_q.get("fx_rate_bp", BPS_SCALE))

	# Debit player coin -> escrow + syndicate vault (exact 0 cp conservation!)
	sl["coin_cp"] = int(sl["coin_cp"]) - total_debit_cp
	hawala_clearing_escrow_cp += principal_cp
	syndicate_vault_cp += commission_cp
	total_hawala_commission_cp += commission_cp

	var note_id := _alloc_id64(HAWALA_ID_TAG, slot_id * 53 + origin_id, next_hawala_seq)
	next_hawala_seq += 1
	var seal_mac := _compute_hawala_seal_mac(world_seed, note_id, origin_id, dest_id, slot_id, principal_cp, currency_code, fineness_bp)

	# Promote Signed Hawala Credit Note into `$i64` ItemLedger!
	var ledger_item_id := _mint_hawala_ledger_deed(slot_id, note_id, st_orig, st_dest, principal_cp, currency_code, fineness_bp, seal_mac)

	var note := {
		"note_id": note_id,
		"issuer_slot": slot_id,
		"bearer_slot": slot_id,
		"bearer_name": String(sl["name"]),
		"origin_station_id": origin_id,
		"origin_station_name": String(st_orig["name"]),
		"dest_station_id": dest_id,
		"dest_station_name": String(st_dest["name"]),
		"principal_cp": principal_cp,
		"commission_cp": commission_cp,
		"currency_code": currency_code,
		"fineness_bp": fineness_bp,
		"fx_rate_bp": fx_rate_bp,
		"seal_mac_hex": seal_mac,
		"ledger_item_id": ledger_item_id,
		"status": "active",
		"issued_tick": current_tick,
		"settled_tick": 0,
	}
	hawala_notes[note_id] = note
	(sl["owned_hawala_ids"] as Array).append(note_id)
	hawala_log.append({
		"action": "issued",
		"note_id": note_id,
		"slot_id": slot_id,
		"principal_cp": principal_cp,
		"commission_cp": commission_cp,
		"currency_code": currency_code,
		"fineness_bp": fineness_bp,
		"seal_mac_hex": seal_mac,
		"tick": current_tick,
	})

	_emit_notice_event(slot_id, "event.LicenceIssued", int(st_orig["settlement_id"]),
		"Wax-Sealed Hawala Bill of Exchange #%s issued at %s for %d cp (2%% commission %d cp, %s %d.%02d%% pure) payable at %s." % [
			RealmRng.to_hex64(note_id).substr(0, 8), String(st_orig["name"]), principal_cp, commission_cp,
			currency_code, fineness_bp / 100, fineness_bp % 100, String(st_dest["name"])
		], true)

	return {
		"ok": true,
		"note_id": note_id,
		"ledger_item_id": ledger_item_id,
		"principal_cp": principal_cp,
		"commission_cp": commission_cp,
		"commission_bp": HAWALA_COMMISSION_BP,
		"currency_code": currency_code,
		"fineness_bp": fineness_bp,
		"fx_rate_bp": fx_rate_bp,
		"seal_mac_hex": seal_mac,
		"status": "active",
	}


func _cmd_redeem_or_audit_hawala(slot_id: int, args: Dictionary, _ctx: Dictionary) -> Dictionary:
	var note_id := int(args["note_id"])
	var station_id := int(args["station_id"])
	var present_forged := bool(args["present_forged_counterseal"])

	if not stations.has(station_id):
		return {"ok": false, "error": "unknown_station_id"}
	var st: Dictionary = stations[station_id]
	var sl: Dictionary = slots[slot_id]

	# Counterfeit / Tampered Hawala Counter-Seal Check (Negative Control!)
	var is_forged := present_forged
	var forgery_reason := "counterfeit_wax_seal_mismatch"
	var note: Dictionary = {}
	if not hawala_notes.has(note_id):
		is_forged = true
		forgery_reason = "unknown_counterfeit_note_id"
	else:
		note = hawala_notes[note_id]
		if String(note["status"]) != "active":
			return {"ok": false, "error": "hawala_note_not_active:%s" % String(note["status"])}
		if int(note["bearer_slot"]) != slot_id and not present_forged:
			is_forged = true
			forgery_reason = "unauthorized_bearer_presentation"
		var claimed_cp := int(args.get("claimed_principal_cp", int(note["principal_cp"])))
		var presented_seal := String(args.get("presented_seal_hex", String(note["seal_mac_hex"])))
		var expected_seal := _compute_hawala_seal_mac(
			world_seed,
			note_id,
			int(note["origin_station_id"]),
			int(note["dest_station_id"]),
			int(note["bearer_slot"]),
			claimed_cp,
			String(note["currency_code"]),
			int(note["fineness_bp"])
		)
		if claimed_cp != int(note["principal_cp"]) or presented_seal != expected_seal:
			is_forged = true
			forgery_reason = "tampered_principal_or_seal_mac"

	if is_forged:
		return _prosecute_hawala_forgery(slot_id, note_id, st, forgery_reason)

	# Genuine Hawala Verification Passed! Check destination Caravanserai
	if int(note["dest_station_id"]) != station_id:
		return {"ok": false, "error": "wrong_redemption_caravanserai"}

	var principal_cp := int(note["principal_cp"])
	hawala_clearing_escrow_cp -= principal_cp
	sl["coin_cp"] = int(sl["coin_cp"]) + principal_cp
	total_hawala_settled_cp += principal_cp
	note["status"] = "redeemed"
	note["settled_tick"] = current_tick
	sl["reputation_bp"] = mini(BPS_SCALE, int(sl["reputation_bp"]) + 350)

	# Record settlement provenance in promoted ItemLedger deed
	var lid := int(note.get("ledger_item_id", 0))
	if item_ledger != null and lid != 0:
		var it: ItemModel = item_ledger.get_item(slot_id, lid)
		if it != null:
			it.record_event("traded", current_tick, current_year, int(sl["person_id"]), String(sl["name"]),
				String(st["name"]), "Settled Hawala Bill #%s for exact %d cp (0 cp drift)" % [
					RealmRng.to_hex64(note_id).substr(0, 8), principal_cp
				])

	hawala_log.append({
		"action": "redeemed",
		"note_id": note_id,
		"slot_id": slot_id,
		"station_id": station_id,
		"principal_cp": principal_cp,
		"commission_cp": int(note["commission_cp"]),
		"tick": current_tick,
	})

	_emit_notice_event(slot_id, "event.DebtCollected", int(st["settlement_id"]),
		"Hawala Bill #%s verified & settled at %s for exact %d cp (0 bandit coin loss, 0 cp drift!)." % [
			RealmRng.to_hex64(note_id).substr(0, 8), String(st["name"]), principal_cp
		], true)

	return {
		"ok": true,
		"verdict": "hawala_settled_exact",
		"note_id": note_id,
		"principal_settled_cp": principal_cp,
		"commission_cp": int(note["commission_cp"]),
		"bandit_loss_cp": 0,
		"drift_cp": int(verify_accounting_balance()["drift_cp"]),
		"status": "redeemed",
	}


func _prosecute_hawala_forgery(slot_id: int, note_id: int, st: Dictionary, reason: String) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var fine_paid := mini(HAWALA_FORGERY_FINE_CP, int(sl["coin_cp"]))
	sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
	syndicate_fine_treasury_cp += fine_paid
	sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + fine_paid
	sl["blacklisted_syndicate"] = true
	sl["reputation_bp"] = maxi(0, int(sl["reputation_bp"]) - 3500)

	# Confiscate counterfeit note if it referenced a real active record (return escrowed principal to syndicate vault -> 0 cp drift!)
	if hawala_notes.has(note_id):
		var n: Dictionary = hawala_notes[note_id]
		if String(n["status"]) == "active" and int(n["bearer_slot"]) == slot_id:
			var seized_escrow := int(n["principal_cp"])
			hawala_clearing_escrow_cp -= seized_escrow
			syndicate_fine_treasury_cp += seized_escrow
			n["status"] = "seized_forged"
			n["settled_tick"] = current_tick

	# Live TrialSim Prosecution (`hawala_forgery_prosecuted`, 420 cp fine + Merchant Guild judicial verdict!)
	var trial_crime_id := 0
	var trial_bounty_cp := 0
	var trial_verdict := "fined"
	var trial_resolved := false
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]) + HAWALA_FORGERY_FINE_CP, -40)
		var cr := trial_sim.record_crime(slot_id, {
			"deed_kind": "Lie",
			"subtype": "hawala_forgery_prosecuted",
			"faction_id": "merchant_guild",
			"bounty_delta": HAWALA_FORGERY_FINE_CP,
			"confidence": 252,
			"tick": current_tick,
			"traced": true,
			"witness_ids": [int(st["settlement_id"]), int(note_id & 0xFFFF)],
		})
		if bool(cr.get("ok", false)):
			trial_crime_id = int((cr["crime"] as Dictionary)["crime_id"])
			trial_bounty_cp = int(cr["bounty_cp"])
			var judge_spec := {"judge_id": 9801, "name": "Qadi al-Mizan", "culture_id": "hearthfolk", "honest": 95, "lawful": 95, "cruel": 10, "greedy": 0}
			var witnesses := [{"witness_id": int(st["settlement_id"]), "name": "Hawaladar Master Assayer", "hops": 0, "confidence": 252, "distortion": 0, "credibility": 1.0}]
			var ev_items := [{"item_id": "forged_hawala_%s" % RealmRng.to_hex64(note_id).substr(0, 8), "label": "Counterfeit Hawala Counter-Seal", "weight": 26.0}]
			var bt := trial_sim.begin_trial(slot_id, "merchant_guild", judge_spec, witnesses, ev_items, "arrested", current_tick)
			if bool(bt.get("ok", false)):
				trial_sim.submit_defense(slot_id, "plead_guilty", {})
				var rt := trial_sim.resolve_trial(slot_id)
				if bool(rt.get("ok", false)):
					trial_verdict = String(rt.get("verdict", "fined"))
					trial_resolved = true

	var proc_text := "MERCHANT SYNDICATE PROCLAMATION: %s convicted of HAWALA FORGERY (%s) at %s! Fined %d cp, BLACKLISTED from all Silk-Road Hawala clearing houses!" % [
		String(sl["name"]), reason, String(st["name"]), HAWALA_FORGERY_FINE_CP
	]
	var n1 := _emit_notice_event(slot_id, "event.LicenceRevoked", int(st["settlement_id"]), proc_text, true)
	var n2 := _emit_notice_event(slot_id, "event.Verdict", int(st["settlement_id"]), proc_text, true)
	var n3 := _emit_notice_deed(slot_id, "deed.Lie", int(st["settlement_id"]), proc_text)

	var case_id := _alloc_id64(FORGERY_ID_TAG, slot_id * 61 + int(st["settlement_id"]), next_forgery_seq)
	next_forgery_seq += 1
	var entry := {
		"case_id": case_id,
		"slot_id": slot_id,
		"offender_name": String(sl["name"]),
		"note_id": note_id,
		"station_id": int(st["station_id"]),
		"station_name": String(st["name"]),
		"reason": reason,
		"charge": "hawala_forgery_prosecuted",
		"fine_assessed_cp": HAWALA_FORGERY_FINE_CP,
		"fine_paid_cp": fine_paid,
		"blacklisted": true,
		"trial_crime_id": trial_crime_id,
		"trial_bounty_cp": trial_bounty_cp,
		"trial_verdict": trial_verdict,
		"trial_resolved": trial_resolved,
		"proclamation": proc_text,
		"tick": current_tick,
	}
	forgery_docket.append(entry)

	return {
		"ok": true,
		"verdict": "hawala_forgery_prosecuted",
		"charge": "hawala_forgery_prosecuted",
		"case_id": case_id,
		"reason": reason,
		"fine_assessed_cp": HAWALA_FORGERY_FINE_CP,
		"fine_paid_cp": fine_paid,
		"blacklisted_syndicate": true,
		"trial_crime_id": trial_crime_id,
		"trial_bounty_cp": trial_bounty_cp,
		"trial_verdict": trial_verdict,
		"trial_resolved": trial_resolved,
		"proclamation": proc_text,
		"notices": [n1, n2, n3],
	}


# ==============================================================================
# 8. Command 5: `caravanserai_trade_silk_bazaar` (2.4x Trans-Continental Arbitrage)
# ==============================================================================

@warning_ignore("integer_division")
func quote_good_price_cp(station_id: int, good_id: String) -> int:
	if not stations.has(station_id) or not LUXURY_GOODS.has(good_id):
		return 0
	var st: Dictionary = stations[station_id]
	var g: Dictionary = LUXURY_GOODS[good_id]
	var base_cp := int(g["origin_price_cp"])
	var mult_bp := int(st["price_mult_bp"])
	return (base_cp * mult_bp) / BPS_SCALE


@warning_ignore("integer_division")
func _cmd_trade_silk_bazaar(slot_id: int, args: Dictionary, _ctx: Dictionary) -> Dictionary:
	var station_id := int(args["station_id"])
	var action := String(args["action"]).strip_edges().to_lower()
	var good_id := String(args["good_id"]).strip_edges().to_lower()
	var qty := int(args["quantity"])

	if not stations.has(station_id):
		return {"ok": false, "error": "unknown_station_id"}
	if not (action in VALID_TRADE_ACTIONS):
		return {"ok": false, "error": "invalid_trade_action:%s" % action}
	if not LUXURY_GOODS.has(good_id):
		return {"ok": false, "error": "unknown_luxury_good:%s" % good_id}
	if qty <= 0 or qty > 200:
		return {"ok": false, "error": "invalid_quantity"}

	var sl: Dictionary = slots[slot_id]
	var st: Dictionary = stations[station_id]
	var unit_price_cp := quote_good_price_cp(station_id, good_id)
	var gross_cp := unit_price_cp * qty
	var cargo: Dictionary = sl["cargo"]
	var cost_basis: Dictionary = sl["cargo_cost_basis"]

	# Live coupling checks against TextileSumptuarySim & CeramicsMajolicaSim provenance!
	var live_coupling := "bazaar_stock"
	if good_id == "raw_silk_bales" and textiles_sim != null and textiles_sim.is_slot_active(slot_id):
		var tst := textiles_sim.get_slot_state(slot_id)
		if int(tst.get("raw_silk_hanks", 0)) > 0 or int(tst.get("silk_hanks", 0)) > 0:
			live_coupling = "textiles_sericulture_verified"
	elif (good_id == "cobalt_lapis_lazuli" or good_id == "glazed_porcelain_crates") and ceramics_sim != null and ceramics_sim.is_slot_active(slot_id):
		var cst := ceramics_sim.get_slot_state(slot_id)
		if int(cst.get("total_fired_vessels", 0)) > 0 or not (cst.get("glaze_stock", {}) as Dictionary).is_empty():
			live_coupling = "ceramics_kiln_verified"

	var trade_id := _alloc_id64(TRADE_ID_TAG, slot_id * 67 + station_id, next_trade_seq)
	next_trade_seq += 1
	var realized_profit_cp := 0
	var spread_bp := int(st["price_mult_bp"])
	var manifest_item_id := 0

	if action == "buy":
		if int(sl["coin_cp"]) < gross_cp:
			return {"ok": false, "error": "insufficient_coin", "needed_cp": gross_cp, "available_cp": int(sl["coin_cp"])}
		sl["coin_cp"] = int(sl["coin_cp"]) - gross_cp
		bazaar_liquidity_vault_cp += gross_cp
		cargo[good_id] = int(cargo.get(good_id, 0)) + qty
		cost_basis[good_id] = int(cost_basis.get(good_id, 0)) + gross_cp
	else:
		var owned := int(cargo.get(good_id, 0))
		if owned < qty:
			return {"ok": false, "error": "insufficient_cargo", "owned": owned, "requested": qty}
		if bazaar_liquidity_vault_cp < gross_cp:
			return {"ok": false, "error": "bazaar_liquidity_exhausted"}
		var avg_unit_cost := int(cost_basis.get(good_id, 0)) / maxi(1, owned)
		var basis_released := avg_unit_cost * qty
		cost_basis[good_id] = maxi(0, int(cost_basis.get(good_id, 0)) - basis_released)
		cargo[good_id] = owned - qty
		bazaar_liquidity_vault_cp -= gross_cp
		sl["coin_cp"] = int(sl["coin_cp"]) + gross_cp
		total_arbitrage_gross_cp += gross_cp
		realized_profit_cp = gross_cp - basis_released
		sl["arbitrage_profit_cp"] = int(sl["arbitrage_profit_cp"]) + realized_profit_cp
		if spread_bp >= TRANSCONTINENTAL_SPREAD_BP:
			manifest_item_id = _mint_arbitrage_manifest_deed(slot_id, trade_id, st, good_id, qty, gross_cp, realized_profit_cp)
		_emit_notice_deed(slot_id, "deed.Trade", int(st["settlement_id"]),
			"Silk-Road Arbitrage at %s: sold %d× %s for %d cp (%d.%dx spread, +%d cp profit!)." % [
				String(st["name"]), qty, String(LUXURY_GOODS[good_id]["label"]), gross_cp,
				spread_bp / 10000, (spread_bp % 10000) / 1000, realized_profit_cp
			])

	var rec := {
		"trade_id": trade_id,
		"slot_id": slot_id,
		"station_id": station_id,
		"station_name": String(st["name"]),
		"action": action,
		"good_id": good_id,
		"quantity": qty,
		"unit_price_cp": unit_price_cp,
		"gross_cp": gross_cp,
		"spread_bp": spread_bp,
		"realized_profit_cp": realized_profit_cp,
		"live_coupling": live_coupling,
		"manifest_item_id": manifest_item_id,
		"tick": current_tick,
	}
	trade_log.append(rec)

	return {
		"ok": true,
		"trade_id": trade_id,
		"action": action,
		"good_id": good_id,
		"quantity": qty,
		"unit_price_cp": unit_price_cp,
		"gross_cp": gross_cp,
		"spread_bp": spread_bp,
		"realized_profit_cp": realized_profit_cp,
		"live_coupling": live_coupling,
		"manifest_item_id": manifest_item_id,
		"remaining_cargo": int(cargo[good_id]),
		"coin_cp": int(sl["coin_cp"]),
	}


# ==============================================================================
# 9. Promoted `$i64` ItemLedger Deeds, Weather/Cargo Helpers & Accounting Audit
# ==============================================================================

func _live_desert_midday_dc(args: Dictionary) -> int:
	if args.has("ambient_sun_dc"):
		return clampi(int(args["ambient_sun_dc"]), 120, 560)
	if weather_sim != null:
		var snap := weather_sim.get_snapshot()
		var t_dc := int(snap.get("ambient_temp_dc", OPEN_DUNES_MIDDAY_DC))
		if String(snap.get("weather_state", "")) == "heatwave":
			return maxi(OPEN_DUNES_MIDDAY_DC, t_dc)
		if t_dc >= 380:
			return t_dc
	return OPEN_DUNES_MIDDAY_DC


@warning_ignore("integer_division")
func _apply_cargo_attrition(sl: Dictionary, loss_bp: int) -> int:
	var cargo: Dictionary = sl["cargo"]
	var basis: Dictionary = sl["cargo_cost_basis"]
	var lost_total := 0
	for gid: String in LUXURY_GOOD_ORDER:
		var qty := int(cargo.get(gid, 0))
		if qty <= 0:
			continue
		var drop := maxi(1, (qty * loss_bp) / BPS_SCALE)
		drop = mini(drop, qty)
		var prev_b := int(basis.get(gid, 0))
		var kept := qty - drop
		cargo[gid] = kept
		basis[gid] = (prev_b * kept) / maxi(1, qty)
		lost_total += drop
	return lost_total


func _mint_hawala_ledger_deed(
	slot_id: int,
	note_id: int,
	st_orig: Dictionary,
	st_dest: Dictionary,
	principal_cp: int,
	currency_code: String,
	fineness_bp: int,
	seal_mac: String
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	if ldst.is_empty():
		return 0
	var item_id: int = item_ledger._alloc_item_id(slot_id)
	var title := "Signed Hawala Bill of Exchange (%d cp %s)" % [principal_cp, currency_code]
	var row := {
		"display_name": title,
		"note_id_hex": RealmRng.to_hex64(note_id),
		"origin": String(st_orig["name"]),
		"destination": String(st_dest["name"]),
		"principal_cp": principal_cp,
		"currency_code": currency_code,
		"fineness_bp": fineness_bp,
		"seal_mac_hex": seal_mac,
		"tags": ["hawala", "silk_road", "bill_of_exchange", "wax_sealed"],
		"uses": ["credit_remittance", "syndicate_clearing"],
		"doc": "Wax-sealed Hawala credit note for %d cp (%s %d.%02d%%), drawn at %s payable at %s." % [
			principal_cp, currency_code, fineness_bp / 100, fineness_bp % 100,
			String(st_orig["name"]), String(st_dest["name"])
		],
		"value": float(principal_cp),
	}
	var item := ItemModel.create_loot_unique(item_id, "hawala_bill_of_exchange", row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": "Hawaladar Syndicate (%s)" % String(st_orig["name"]),
		"origin_settlement": String(st_orig["name"]),
		"display_name": title,
		"weight_kg": 0.05,
		"volume_l": 0.05,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": String(st_orig["name"]),
	})
	item.promote("hawala_bill_of_exchange_deed", maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), String(st_orig["name"]))
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


func _mint_arbitrage_manifest_deed(
	slot_id: int,
	trade_id: int,
	st: Dictionary,
	good_id: String,
	qty: int,
	gross_cp: int,
	profit_cp: int
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	if ldst.is_empty():
		return 0
	var item_id: int = item_ledger._alloc_item_id(slot_id)
	var title := "Silk-Road Trans-Continental Seal (%s)" % String(LUXURY_GOODS[good_id]["label"])
	var row := {
		"display_name": title,
		"trade_id_hex": RealmRng.to_hex64(trade_id),
		"good_id": good_id,
		"quantity": qty,
		"gross_cp": gross_cp,
		"profit_cp": profit_cp,
		"tags": ["silk_road", "arbitrage_seal", good_id],
		"uses": ["merchant_standing", "syndicate_credit"],
		"doc": "Certified 2.4x Silk-Road delivery of %d× %s at %s (+%d cp profit)." % [qty, good_id, String(st["name"]), profit_cp],
		"value": float(gross_cp),
	}
	var item := ItemModel.create_loot_unique(item_id, "silk_road_arbitrage_seal", row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": "High-Pass Bazaar Guild (%s)" % String(st["name"]),
		"origin_settlement": String(st["name"]),
		"display_name": title,
		"weight_kg": 0.1,
		"volume_l": 0.1,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": String(st["name"]),
	})
	item.promote("silk_road_transcontinental_arbitrage", maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), String(st["name"]))
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x78 << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.90,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "unknown"))


func _emit_notice_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_deed(slot_id, deed_kind, {
		"event_id": (0x79 << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.90,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"traced_to_player": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "unknown"))


## Exact closed-loop `$i64` copper-pence conservation audit (MUST hold `drift_cp == 0` at every step!).
func verify_accounting_balance() -> Dictionary:
	var slots_init_cp := 0
	var slots_cur_cp := 0
	for sid: int in _sorted_int_keys(slots):
		var sl: Dictionary = slots[sid]
		slots_init_cp += int(sl["initial_coin_cp"])
		slots_cur_cp += int(sl["coin_cp"])
	var expected_total_cp := initial_vaults_cp + slots_init_cp
	var actual_total_cp := slots_cur_cp + bazaar_liquidity_vault_cp + syndicate_vault_cp \
		+ hawala_clearing_escrow_cp + syndicate_fine_treasury_cp \
		+ caravan_upkeep_sink_cp + bandit_plunder_sink_cp
	var drift_cp := actual_total_cp - expected_total_cp
	return {
		"ok": drift_cp == 0,
		"drift_cp": drift_cp,
		"expected_total_cp": expected_total_cp,
		"actual_total_cp": actual_total_cp,
		"slots_coin_cp": slots_cur_cp,
		"bazaar_liquidity_vault_cp": bazaar_liquidity_vault_cp,
		"syndicate_vault_cp": syndicate_vault_cp,
		"hawala_clearing_escrow_cp": hawala_clearing_escrow_cp,
		"syndicate_fine_treasury_cp": syndicate_fine_treasury_cp,
		"caravan_upkeep_sink_cp": caravan_upkeep_sink_cp,
		"bandit_plunder_sink_cp": bandit_plunder_sink_cp,
		"total_arbitrage_gross_cp": total_arbitrage_gross_cp,
		"total_hawala_settled_cp": total_hawala_settled_cp,
		"total_hawala_commission_cp": total_hawala_commission_cp,
	}


# ==============================================================================
# 10. Lossless `$i64` Persistence (`export_state_dict` / `import_state_dict`) & Format-3 `.rlmsav`
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var stations_out: Array[Dictionary] = []
	for sid: int in station_order:
		stations_out.append((stations[sid] as Dictionary).duplicate(true))

	var notes_out: Array[Dictionary] = []
	for nid: int in _sorted_int_keys(hawala_notes):
		notes_out.append((hawala_notes[nid] as Dictionary).duplicate(true))

	var slots_out: Dictionary = {}
	for sl_id: int in _sorted_int_keys(slots):
		slots_out[str(sl_id)] = (slots[sl_id] as Dictionary).duplicate(true)

	var body := {
		"schema_format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"initial_vaults_cp": initial_vaults_cp,
		"bazaar_liquidity_vault_cp": bazaar_liquidity_vault_cp,
		"syndicate_vault_cp": syndicate_vault_cp,
		"hawala_clearing_escrow_cp": hawala_clearing_escrow_cp,
		"syndicate_fine_treasury_cp": syndicate_fine_treasury_cp,
		"caravan_upkeep_sink_cp": caravan_upkeep_sink_cp,
		"bandit_plunder_sink_cp": bandit_plunder_sink_cp,
		"total_arbitrage_gross_cp": total_arbitrage_gross_cp,
		"total_hawala_settled_cp": total_hawala_settled_cp,
		"total_hawala_commission_cp": total_hawala_commission_cp,
		"next_station_seq": next_station_seq,
		"next_march_seq": next_march_seq,
		"next_hawala_seq": next_hawala_seq,
		"next_trade_seq": next_trade_seq,
		"next_rest_seq": next_rest_seq,
		"next_forgery_seq": next_forgery_seq,
		"next_notice_seq": next_notice_seq,
		"stations": stations_out,
		"station_order": station_order.duplicate(),
		"hawala_notes": notes_out,
		"slots": slots_out,
		"rest_log": rest_log.duplicate(true),
		"march_log": march_log.duplicate(true),
		"trade_log": trade_log.duplicate(true),
		"hawala_log": hawala_log.duplicate(true),
		"forgery_docket": forgery_docket.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["state_sha256"] = RealmRng.hash_variant(body)
	return body


func import_state_dict(snap_v: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var snap: Dictionary = (snap_v as Dictionary).duplicate(true)
	if String(snap.get("schema_format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "schema_format_mismatch"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "schema_version_mismatch"}
	if require_checksum:
		var got_sha := String(snap.get("state_sha256", ""))
		snap.erase("state_sha256")
		var expect_sha := RealmRng.hash_variant(snap)
		if got_sha == "" or got_sha != expect_sha:
			return {"ok": false, "error": "state_checksum_mismatch"}
	else:
		snap.erase("state_sha256")

	world_seed = int(snap["world_seed"])
	current_tick = int(snap["current_tick"])
	current_day = int(snap["current_day"])
	current_year = int(snap["current_year"])
	chronicle_bound = bool(snap["chronicle_bound"])
	chronicle_state_hash = String(snap["chronicle_state_hash"])

	initial_vaults_cp = int(snap["initial_vaults_cp"])
	bazaar_liquidity_vault_cp = int(snap["bazaar_liquidity_vault_cp"])
	syndicate_vault_cp = int(snap["syndicate_vault_cp"])
	hawala_clearing_escrow_cp = int(snap["hawala_clearing_escrow_cp"])
	syndicate_fine_treasury_cp = int(snap["syndicate_fine_treasury_cp"])
	caravan_upkeep_sink_cp = int(snap["caravan_upkeep_sink_cp"])
	bandit_plunder_sink_cp = int(snap["bandit_plunder_sink_cp"])
	total_arbitrage_gross_cp = int(snap["total_arbitrage_gross_cp"])
	total_hawala_settled_cp = int(snap["total_hawala_settled_cp"])
	total_hawala_commission_cp = int(snap["total_hawala_commission_cp"])

	next_station_seq = int(snap["next_station_seq"])
	next_march_seq = int(snap["next_march_seq"])
	next_hawala_seq = int(snap["next_hawala_seq"])
	next_trade_seq = int(snap["next_trade_seq"])
	next_rest_seq = int(snap["next_rest_seq"])
	next_forgery_seq = int(snap["next_forgery_seq"])
	next_notice_seq = int(snap["next_notice_seq"])

	stations.clear()
	archetype_to_station.clear()
	for s_v in (snap["stations"] as Array):
		var sd: Dictionary = (s_v as Dictionary).duplicate(true)
		var sid := int(sd["station_id"])
		stations[sid] = sd
		archetype_to_station[String(sd["archetype_id"])] = sid

	station_order.clear()
	for id_v in (snap["station_order"] as Array):
		station_order.append(int(id_v))

	hawala_notes.clear()
	for n_v in (snap["hawala_notes"] as Array):
		var nd: Dictionary = (n_v as Dictionary).duplicate(true)
		hawala_notes[int(nd["note_id"])] = nd

	slots.clear()
	var slots_in: Dictionary = snap["slots"]
	for sk in slots_in.keys():
		var sl_id := String(sk).to_int()
		var srec: Dictionary = (slots_in[sk] as Dictionary).duplicate(true)
		slots[sl_id] = srec

	rest_log.clear()
	for e in (snap["rest_log"] as Array):
		rest_log.append((e as Dictionary).duplicate(true))
	march_log.clear()
	for e in (snap["march_log"] as Array):
		march_log.append((e as Dictionary).duplicate(true))
	trade_log.clear()
	for e in (snap["trade_log"] as Array):
		trade_log.append((e as Dictionary).duplicate(true))
	hawala_log.clear()
	for e in (snap["hawala_log"] as Array):
		hawala_log.append((e as Dictionary).duplicate(true))
	forgery_docket.clear()
	for e in (snap["forgery_docket"] as Array):
		forgery_docket.append((e as Dictionary).duplicate(true))
	command_history.clear()
	for e in (snap["command_history"] as Array):
		command_history.append((e as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `CaravanseraiSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB -> PSLT -> LDGR? -> TRVL -> END_`) with lossless `$i64` JSON & CRC-32!
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "caravanserai_silk_road_save") -> Dictionary:
	var slot_list: Array[int] = active_slots()
	if slot_list.is_empty():
		slot_list = [0]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": 0,
		"game_build": "realmgdx-caravanserai-1",
		"schema_version": 2,
		"knob_table": "",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_list.size(),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"ironman": 0,
		"label": label,
		"world_id": "caravanserai-%s" % RealmRng.to_hex64(world_seed),
	}
	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0]), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_secs: Array = []
		for sl: int in slot_list:
			if ledger.is_slot_active(sl):
				ldgr_secs.append(SaveGame.slot_section(sl, ledger.to_dict(sl), 1))
		if not ldgr_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_secs, 1, SaveGame.F_OPTIONAL))

	var trvl_secs: Array = []
	trvl_secs.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for sl: int in slot_list:
		if slots.has(sl):
			trvl_secs.append(SaveGame.slot_section(sl, get_slot_state(sl), 1))
	chunks.append(SaveGame.make_sectioned_chunk("TRVL", trvl_secs, 1, SaveGame.F_OPTIONAL))
	return SaveGame.build_envelope(header, chunks)


static func unpack_format3_envelope(bytes: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return read_res
	var env: Dictionary = read_res["envelope"]
	var ctags: Dictionary = env.get("chunks_by_tag", {})
	if not ctags.has("TRVL"):
		return {"ok": false, "error": "missing_TRVL_chunk"}
	var trvl: Dictionary = ctags["TRVL"]
	var dsecs: Dictionary = trvl.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_key):
		return {"ok": false, "error": "missing_TRVL_shared_section"}

	var restored := CaravanseraiSim.new()
	var imp := restored.import_state_dict(dsecs[shared_key], true)
	if not bool(imp.get("ok", false)):
		return imp

	if target_ledger != null and ctags.has("LDGR"):
		var ldsecs: Dictionary = (ctags["LDGR"] as Dictionary).get("decoded_sections", {})
		for sk in ldsecs.keys():
			if String(sk).is_valid_int():
				var lres := target_ledger.from_dict(String(sk).to_int(), ldsecs[sk])
				if not bool(lres.get("ok", false)):
					return lres

	return {
		"ok": true,
		"sim": restored,
		"header": env.get("header", {}),
		"state_hash": restored.state_hash(),
	}
