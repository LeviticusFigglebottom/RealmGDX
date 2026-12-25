class_name RoyalMenagerieSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Royal Menageries, Exotic Beast Parks, Diplomatic Beast
## Gifts, Climate-Specific Enclosure Care (`WeatherClimateSim` + live C++ `MatterSim`),
## Veterinary Diet/Sanitation (`FullNeedsDiseaseSim` + `HerbalismSim`) & Escape Crises
## (`game/world/menagerie/`).
##
## Units (100% deterministic pure integer math — ZERO floats in authoritative sim state!):
##   - `cp` : copper pence (exact zero-drift conservation across Park Tolls, Upkeep, Counter-Gifts & Fines)
##   - `bp` : basis points (`10000` = `100.00%`)
##   - `dc` : deci-degrees Celsius (`180` = `+18.0°C`, `-80` = `-8.0°C`, `340` = `+34.0°C`)
##
## Features:
##   - 5 Exotic Royal Species (`barbary_lion`, `arctic_white_bear`, `royal_peacock_flock`,
##     `spotted_hunting_pard`, `war_dromedary`) anchored to live C++ `Chronicle` sovereign capitals
##     & foreign diplomatic courts.
##   - Ethical Acquisition via Sanctioned Royal Expeditions (`WildernessExpeditionSim` + `FaunaEcologySim`)
##     or Diplomatic Exchange — strictly rejecting endangered-species poaching (`poaching_forbidden`)!
##   - Real Live C++ `MatterSim` + `WeatherClimateSim` Thermal Enclosure Physics:
##       * Tropical Lions & Pards require winter heated stone floor braziers (`>= 18.0°C` live `MatterSim`
##         -> healthy & vigorous!); unheated `-8.0°C` winter enclosures trigger **`exotic_hypothermia`**
##         (illness & prestige loss!).
##       * Arctic White Bears thrive in snow while overheating in summer (`+34.0°C`) without cold
##         spring-water bathing pools -> **`arctic_heat_stress`**!
##   - Veterinary Diet & Sanitation (`FullNeedsDiseaseSim` + `HerbalismSim`):
##       * Species-tailored meat/fish/grain rations + sanitation prevent beast murrain/mange; herbal
##         poultices cure sick specimens cleanly back to full vigor.
##   - Diplomatic Beast Gifting (`NobleDynastySim` + promoted `$i64` `ItemLedger` Charter):
##       * Presenting a healthy specimen mints a promoted `$i64` **Royal Diplomatic Beast Charter**,
##         boosts foreign alliance standing **`+2400 bp`**, unlocks Trade Privileges & awards a Royal
##         Counter-Gift (`0 cp` drift!).
##       * Gifting a sick/hypothermic/heat-stressed beast is rejected with **`diplomatic_insult_sick_beast`**
##         (`-1200 bp` alliance standing!).
##   - Iron-Lock Maintenance & Escape Crisis (`NoticeFeed` + `HerbalismSim`):
##       * Neglecting cage locks (`lock_integrity_bp < 2500`) triggers **`beast_escaped_rampage`**
##         (`NoticeFeed` citywide alarm + market panic); resolve via **Herbal Sedative Live Recapture**
##         (0 beast loss!) vs **Lethal Guard Cull**.
##   - 5 Slot-Scoped `CommandOps` (`PlayerSlots` / `CommandBus` compatible) & Strict 2P Co-op Isolation.
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-royal-menagerie/1"
const SCHEMA_VERSION := 1

const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
const BPS_SCALE := 10000
const MAX_SLOT := 254

# 64-bit Domain Tags (> 2^53 - 1, strictly positive int64 -> exercises lossless `$i64` JSON!)
const PARK_ID_TAG := 0x61 << 56
const BEAST_ID_TAG := 0x62 << 56
const COURT_ID_TAG := 0x63 << 56
const CHARTER_REC_TAG := 0x64 << 56
const CRISIS_ID_TAG := 0x65 << 56

# Thermal, Diplomatic, Lock & Economic Constants (pure fixed-point integers!)
const LION_WINTER_SAFE_MIN_DC := 180          # >= +18.0°C heated winter brazier floor target!
const TROPICAL_HYPOTHERMIA_DC := 60           # < +6.0°C triggers exotic_hypothermia!
const ARCTIC_POOL_COOL_MAX_DC := 160          # <= +16.0°C spring-water bathing pool safe band!
const ARCTIC_HEAT_STRESS_DC := 220            # > +22.0°C dry summer heat triggers arctic_heat_stress!

const HYPOTHERMIA_HEALTH_LOSS_BP := 3600
const HYPOTHERMIA_PRESTIGE_LOSS_BP := 900
const HEAT_STRESS_HEALTH_LOSS_BP := 3200
const HEAT_STRESS_PRESTIGE_LOSS_BP := 800
const MURRAIN_HEALTH_LOSS_BP := 2800
const SANITATION_DISEASE_FLOOR_BP := 3500

const DIPLOMATIC_GIFT_ALLIANCE_BOOST_BP := 2400   # +2400 bp alliance standing for healthy exotic gift!
const DIPLOMATIC_INSULT_PENALTY_BP := 1200        # -1200 bp standing penalty for gifting sick beast!
const DIPLOMATIC_TRADE_DISCOUNT_BP := 1500        # 15.0% foreign tariff reduction unlocked!
const DIPLOMATIC_COUNTER_GIFT_CP := 350           # Exact zero-drift Royal Counter-Gift purse!
const HEALTHY_GIFT_MIN_BP := 8000                 # >= 80.0% health required for diplomatic presentation

const LOCK_FAILURE_THRESHOLD_BP := 2500           # < 2500 bp rusted iron cage locks -> beast_escaped_rampage!
const LOCK_DAILY_WEAR_BP := 950                   # Daily rust/strain wear when neglected
const LOCK_REPAIR_TARGET_BP := 9600
const ESCAPE_MARKET_DISRUPTION_BP := 3500         # Citywide market panic during rampage!
const LETHAL_CULL_PRESTIGE_LOSS_BP := 1800

# Exact Zero-Drift Economy Tariffs (cp)
const PARK_CHARTER_FEE_CP := 150
const BRAZIER_FUEL_CP := 22
const COOLING_POOL_FILL_CP := 18
const VET_DIET_SANITATION_CP := 26
const VET_POULTICE_FEE_CP := 34
const LOCK_REPAIR_FEE_CP := 28
const SEDATIVE_RECAPTURE_FEE_CP := 40
const LETHAL_CULL_INDEMNITY_CP := 120
const CROWN_MAINTENANCE_STIPEND_CP := 260

## Canonical 5 Exotic Royal Menagerie Species (all fixed-point integer biology & economy!)
const EXOTIC_SPECIES := {
	"barbary_lion": {
		"id": "barbary_lion",
		"display_name": "Atlas Barbary Lion",
		"origin_theatre": "salt_waste_erg",
		"origin_biome": "desert_dunes",
		"climate_profile": "tropical_warm",
		"min_safe_dc": 180,             # Requires >= 18.0°C winter heated brazier!
		"hypothermia_dc": 60,           # < 6.0°C -> exotic_hypothermia
		"max_safe_dc": 380,
		"diet_kind": "fresh_meat",
		"daily_feed_cp": 18,
		"acquisition_fee_cp": 220,
		"exhibition_toll_cp": 48,
		"prestige_bp": 2800,
		"escape_danger_bp": 9200,
		"diorama_id": "royal_stone_lion_pavilion",
		"charter_title": "Royal Barbary Lion Diplomatic Charter",
	},
	"arctic_white_bear": {
		"id": "arctic_white_bear",
		"display_name": "Boreal Arctic White Bear",
		"origin_theatre": "polar_glacier_strait",
		"origin_biome": "glacier",
		"climate_profile": "arctic_cold",
		"min_safe_dc": -280,            # Thrives in deep snow!
		"hypothermia_dc": -400,
		"max_safe_dc": 220,             # > 22.0°C without spring-water pool -> arctic_heat_stress!
		"diet_kind": "fish_and_meat",
		"daily_feed_cp": 20,
		"acquisition_fee_cp": 240,
		"exhibition_toll_cp": 44,
		"prestige_bp": 2600,
		"escape_danger_bp": 8800,
		"diorama_id": "keepers_veterinary_and_meat_lodge",
		"charter_title": "Boreal White Bear Diplomatic Charter",
	},
	"royal_peacock_flock": {
		"id": "royal_peacock_flock",
		"display_name": "Iridescent Royal Peacock Flock",
		"origin_theatre": "sunken_jungle_citadel",
		"origin_biome": "blossom_vale",
		"climate_profile": "aviary_temperate",
		"min_safe_dc": 100,
		"hypothermia_dc": 20,
		"max_safe_dc": 340,
		"diet_kind": "grain_and_herbs",
		"daily_feed_cp": 10,
		"acquisition_fee_cp": 140,
		"exhibition_toll_cp": 32,
		"prestige_bp": 1900,
		"escape_danger_bp": 2200,
		"diorama_id": "domed_peacock_and_songbird_aviary",
		"charter_title": "Imperial Peacock Aviary Diplomatic Charter",
	},
	"spotted_hunting_pard": {
		"id": "spotted_hunting_pard",
		"display_name": "Royal Spotted Hunting Pard",
		"origin_theatre": "sunken_jungle_citadel",
		"origin_biome": "oasis",
		"climate_profile": "tropical_warm",
		"min_safe_dc": 160,
		"hypothermia_dc": 60,
		"max_safe_dc": 380,
		"diet_kind": "fresh_meat",
		"daily_feed_cp": 16,
		"acquisition_fee_cp": 200,
		"exhibition_toll_cp": 42,
		"prestige_bp": 2500,
		"escape_danger_bp": 8200,
		"diorama_id": "travelling_diplomatic_beast_wagon",
		"charter_title": "Royal Hunting Pard Diplomatic Charter",
	},
	"war_dromedary": {
		"id": "war_dromedary",
		"display_name": "Imperial War Dromedary",
		"origin_theatre": "salt_waste_erg",
		"origin_biome": "desert_dunes",
		"climate_profile": "arid_warm",
		"min_safe_dc": 100,
		"hypothermia_dc": 20,
		"max_safe_dc": 460,
		"diet_kind": "grain_and_forage",
		"daily_feed_cp": 14,
		"acquisition_fee_cp": 170,
		"exhibition_toll_cp": 36,
		"prestige_bp": 2100,
		"escape_danger_bp": 4600,
		"diorama_id": "travelling_diplomatic_beast_wagon",
		"charter_title": "Imperial War Dromedary Diplomatic Charter",
	},
}

const ALL_SPECIES_IDS: Array[String] = [
	"barbary_lion",
	"arctic_white_bear",
	"royal_peacock_flock",
	"spotted_hunting_pard",
	"war_dromedary",
]

const SANCTIONED_ACQUISITION_METHODS: Array[String] = [
	"royal_expedition",
	"diplomatic_exchange",
]

const FORBIDDEN_POACHING_METHODS: Array[String] = [
	"poach",
	"poaching",
	"black_market_poach",
	"illegal_snare",
	"endangered_poach",
]

## Exact 5 Canonical Slot-Scoped CommandOps (registered at boot; zero edits outside game/world/menagerie/)
const MENAGERIE_COMMANDS := [
	[&"menagerie_charter_park",         CommandOps.Route.SIM, ["park_id", "action"],                       {"park_id": TYPE_INT, "action": TYPE_STRING}],
	[&"menagerie_acquire_specimen",     CommandOps.Route.SIM, ["park_id", "species_id", "method"],         {"park_id": TYPE_INT, "species_id": TYPE_STRING, "method": TYPE_STRING}],
	[&"menagerie_tend_enclosure",       CommandOps.Route.SIM, ["park_id", "beast_id", "action"],           {"park_id": TYPE_INT, "beast_id": TYPE_INT, "action": TYPE_STRING}],
	[&"menagerie_gift_diplomatic_beast",CommandOps.Route.SIM, ["park_id", "beast_id", "court_id"],         {"park_id": TYPE_INT, "beast_id": TYPE_INT, "court_id": TYPE_INT}],
	[&"menagerie_resolve_escape",       CommandOps.Route.SIM, ["park_id", "beast_id", "resolution_mode"],  {"park_id": TYPE_INT, "beast_id": TYPE_INT, "resolution_mode": TYPE_STRING}],
]

const FALLBACK_CAPITALS := [
	{"id": 6101, "name": "Aurelia Crown City",  "owner": 301, "realm": "Empire of Aurelia",    "sovereign": "Emperor Cassian",    "culture": "imperial"},
	{"id": 6102, "name": "Valenford Citadel",   "owner": 302, "realm": "Kingdom of Valenford", "sovereign": "Queen Isolde",       "culture": "hearthfolk"},
	{"id": 6103, "name": "Solaria Palatine",    "owner": 303, "realm": "Sultanate of Solaria", "sovereign": "Sovereign Rashid",   "culture": "imperial"},
	{"id": 6104, "name": "Nordheim Hold",       "owner": 304, "realm": "High Crown of Nordheim","sovereign": "High King Torvald", "culture": "hearthfolk"},
]

const HERALDRY_PRESETS := [
	{"division": "chevron",   "field_primary": "gules",   "field_secondary": "or",     "charge": "lion",  "charge_tincture": "or"},
	{"division": "per_pale",  "field_primary": "azure",   "field_secondary": "argent", "charge": "eagle", "charge_tincture": "or"},
	{"division": "quarterly", "field_primary": "purpure", "field_secondary": "or",     "charge": "crown", "charge_tincture": "argent"},
	{"division": "cross",     "field_primary": "vert",    "field_secondary": "argent", "charge": "stag",  "charge_tincture": "or"},
]

# ==============================================================================
# AUTHORITATIVE FIXED-POINT SIMULATION STATE (ZERO FLOATS!)
# ==============================================================================

var world_seed: int = 8383838383838383
var current_tick: int = 1440 * 35
var current_day: int = 35
var current_year: int = 114

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_park_seq: int = 1
var next_beast_seq: int = 1
var next_court_seq: int = 1
var next_charter_seq: int = 1
var next_crisis_seq: int = 1
var _notice_seq: int = 1

var realms: Dictionary = {}              # int chronicle_realm_id -> Dictionary
var parks: Dictionary = {}               # int park_id ($i64) -> Royal Menagerie Park Dictionary
var park_order: Array[int] = []          # Ordered park IDs
var foreign_courts: Dictionary = {}      # int court_id ($i64) -> Foreign Sovereign Diplomatic Court Dictionary
var court_order: Array[int] = []         # Ordered court IDs
var beasts: Dictionary = {}              # int beast_id ($i64) -> Exotic Specimen Enclosure Dictionary
var charters: Dictionary = {}            # int charter_rec_id ($i64) -> Diplomatic Beast Charter Record
var crises: Dictionary = {}              # int crisis_id ($i64) -> Escape Crisis Record
var slots: Dictionary = {}               # int slot_id (0..254) -> Strictly Isolated Per-Slot State

var thermal_log: Array[Dictionary] = []
var diplomatic_log: Array[Dictionary] = []
var crisis_log: Array[Dictionary] = []
var poaching_audit_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Exact Zero-Drift Copper Conservation Counters
var total_exhibition_tolls_cp: int = 0
var total_counter_gifts_cp: int = 0
var total_crown_stipends_cp: int = 0
var total_expedition_fees_cp: int = 0
var total_upkeep_sink_cp: int = 0
var total_crisis_fines_cp: int = 0

# Optional Live Cross-Subsystem References (non-owning; attached at runtime)
var weather_sim: WeatherClimateSim = null
var fauna_sim: FaunaEcologySim = null
var expedition_sim: WildernessExpeditionSim = null
var needs_disease_sim: FullNeedsDiseaseSim = null
var herbalism_sim: HerbalismSim = null
var dynasty_sim: NobleDynastySim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var player_slots: PlayerSlots = null


func _init(p_world_seed: int = 8383838383838383, p_start_tick: int = 1440 * 35, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_parks_and_courts()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in MENAGERIE_COMMANDS:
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


func _alloc_id64(tag: int, slot_salt: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, (slot_salt + 5) * 263 + seq * 47, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# Live Cross-System Subsystem Bridges
# ==============================================================================

func attach_subsystems(
	p_weather: WeatherClimateSim = null,
	p_fauna: FaunaEcologySim = null,
	p_expeditions: WildernessExpeditionSim = null,
	p_needs_disease: FullNeedsDiseaseSim = null,
	p_herbalism: HerbalismSim = null,
	p_dynasty: NobleDynastySim = null,
	p_notice: NoticeFeed = null,
	p_ledger: ItemLedger = null,
	p_player_slots: PlayerSlots = null
) -> void:
	if p_weather != null:
		weather_sim = p_weather
	if p_fauna != null:
		fauna_sim = p_fauna
	if p_expeditions != null:
		expedition_sim = p_expeditions
	if p_needs_disease != null:
		needs_disease_sim = p_needs_disease
		for sl: int in _sorted_int_keys(slots):
			if FullNeedsDiseaseSim.is_valid_slot(sl) and not needs_disease_sim.has_slot(sl):
				needs_disease_sim.register_slot(sl)
	if p_herbalism != null:
		herbalism_sim = p_herbalism
	if p_dynasty != null:
		dynasty_sim = p_dynasty
		_link_courts_to_dynasty_sim()
	if p_notice != null:
		notice_feed = p_notice
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_ledger != null:
		item_ledger = p_ledger
	if p_player_slots != null:
		player_slots = p_player_slots


func _link_courts_to_dynasty_sim() -> void:
	if dynasty_sim == null or dynasty_sim.realms.is_empty():
		return
	var dyn_rids := _sorted_int_keys(dynasty_sim.realms)
	for i in court_order.size():
		var cid := court_order[i]
		if not foreign_courts.has(cid):
			continue
		var court: Dictionary = foreign_courts[cid]
		var target_dyn_rid := 0
		for drid: int in dyn_rids:
			var dr: Dictionary = dynasty_sim.realms[drid]
			if int(dr.get("chronicle_realm_id", 0)) == int(court.get("chronicle_realm_id", -1)):
				target_dyn_rid = drid
				break
		if target_dyn_rid == 0 and not dyn_rids.is_empty():
			target_dyn_rid = dyn_rids[i % dyn_rids.size()]
		if target_dyn_rid != 0:
			var dr: Dictionary = dynasty_sim.realms[target_dyn_rid]
			court["dynasty_realm_id"] = target_dyn_rid
			court["dynasty_sovereign_id"] = int(dr.get("sovereign_id", 0))
			court["dynasty_house_id"] = int(dr.get("ruling_house_id", 0))


## Binds this sim as `CommandBus.sim_sink` and actor executor for every active slot in `PlayerSlots` (0 singletons!).
func bind_command_bus(bus: CommandBus, p_slots: PlayerSlots = null) -> Array[int]:
	var registered: Array[int] = []
	if bus == null:
		return registered
	if p_slots != null:
		player_slots = p_slots
		bus.slots = p_slots
	bus.sim_sink = func(cmd: GameCommand) -> void: execute_command(cmd)
	var slot_ids_to_bind := active_slots()
	if player_slots != null:
		for row_v in player_slots.players():
			if row_v is Dictionary:
				var sl := int((row_v as Dictionary).get("slot", -1))
				if is_valid_slot(sl) and not (sl in slot_ids_to_bind):
					slot_ids_to_bind.append(sl)
	slot_ids_to_bind.sort()
	for sl: int in slot_ids_to_bind:
		var actor_id := int((slots[sl] as Dictionary).get("person_id", 83000 + sl)) if slots.has(sl) else (player_slots.person_of(sl) if player_slots != null else (83000 + sl))
		if actor_id > 0:
			bus.register_actor(actor_id, func(cmd: GameCommand) -> void: execute_command(cmd))
			registered.append(actor_id)
	return registered


func _seed_fallback_parks_and_courts() -> void:
	realms.clear()
	parks.clear()
	park_order.clear()
	foreign_courts.clear()
	court_order.clear()
	next_park_seq = 1
	next_court_seq = 1

	for i in FALLBACK_CAPITALS.size():
		var fb: Dictionary = FALLBACK_CAPITALS[i]
		var rid := int(fb["owner"])
		realms[rid] = {
			"id": rid,
			"name": String(fb["realm"]),
			"leader_name": String(fb["sovereign"]),
			"alive": true,
		}
		var park := _create_royal_park(
			int(fb["id"]),
			String(fb["name"]),
			rid,
			String(fb["realm"]),
			String(fb["sovereign"]),
			String(fb["culture"]),
			i
		)
		var pid := int(park["park_id"])
		parks[pid] = park
		park_order.append(pid)

		var court := _create_foreign_court(
			rid,
			String(fb["realm"]),
			String(fb["sovereign"]),
			String(fb["name"]),
			String(fb["culture"]),
			i
		)
		var cid := int(court["court_id"])
		foreign_courts[cid] = court
		court_order.append(cid)


func _create_royal_park(
	setl_id: int,
	setl_name: String,
	owner_realm: int,
	realm_name: String,
	sovereign_name: String,
	culture_id: String,
	idx: int
) -> Dictionary:
	var pseq := next_park_seq
	next_park_seq += 1
	var pid := _alloc_id64(PARK_ID_TAG, idx, pseq)
	var hp: Dictionary = HERALDRY_PRESETS[posmod(idx, HERALDRY_PRESETS.size())]
	var park_name := "Royal Menagerie of %s" % setl_name

	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 59 + pseq * 23, culture_id, {
		"entity_kind": "royal_menagerie",
		"entity_name": park_name,
		"banner_shape": "swallowtail",
		"division": String(hp["division"]),
		"field_primary": String(hp["field_primary"]),
		"field_secondary": String(hp["field_secondary"]),
		"charge": String(hp["charge"]),
		"charge_tincture": String(hp["charge_tincture"]),
	})

	return {
		"park_id": pid,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"park_name": park_name,
		"owner_realm": owner_realm,
		"realm_name": realm_name,
		"sovereign_patron": sovereign_name,
		"culture_id": culture_id,
		"arms": arms,
		"owner_slot": -1,
		"exhibition_open": false,
		"treasury_cp": 0,
		"beast_ids": [],
		"prestige_bp": 1200,
		"market_disruption_bp": 0,
		"active_escapes": 0,
		"tolls_collected_cp": 0,
		"gifts_dispatched": 0,
		"insults_suffered": 0,
		"escapes_triggered": 0,
		"live_recaptures": 0,
		"lethal_culls": 0,
	}


func _create_foreign_court(
	realm_id: int,
	realm_name: String,
	sovereign_name: String,
	capital_name: String,
	culture_id: String,
	idx: int
) -> Dictionary:
	var cseq := next_court_seq
	next_court_seq += 1
	var cid := _alloc_id64(COURT_ID_TAG, idx + 11, cseq)
	var hp: Dictionary = HERALDRY_PRESETS[posmod(idx + 2, HERALDRY_PRESETS.size())]
	var arms := HeraldryGenerator.generate_arms(world_seed, realm_id * 71 + cseq * 29, culture_id, {
		"entity_kind": "foreign_court",
		"entity_name": realm_name,
		"banner_shape": "swallowtail",
		"division": String(hp["division"]),
		"field_primary": String(hp["field_primary"]),
		"field_secondary": String(hp["field_secondary"]),
		"charge": String(hp["charge"]),
		"charge_tincture": String(hp["charge_tincture"]),
	})

	return {
		"court_id": cid,
		"chronicle_realm_id": realm_id,
		"realm_name": realm_name,
		"sovereign_name": sovereign_name,
		"capital_name": capital_name,
		"culture_id": culture_id,
		"arms": arms,
		"dynasty_realm_id": 0,
		"dynasty_sovereign_id": 0,
		"dynasty_house_id": 0,
		"alliance_standing_bp": 4500,          # Default base standing (slot-isolated map below also tracked!)
		"standing_by_slot": {},                # str(slot_id) -> int standing_bp (strict 2P isolation!)
		"trade_privilege_by_slot": {},         # str(slot_id) -> bool
		"tariff_discount_by_slot": {},         # str(slot_id) -> int bp
		"gifts_received_by_slot": {},          # str(slot_id) -> int
		"insults_by_slot": {},                 # str(slot_id) -> int
		"gifted_species": [],
	}


## Anchors Royal Beast Parks & Foreign Diplomatic Courts directly from live C++ `Chronicle`!
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}
	var raw_setls: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls is Array) or (raw_setls as Array).is_empty():
		return {"ok": false, "error": "empty_chronicle_settlements", "chronicle_bound": false}

	chronicle_bound = true
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = String(chronicle.call(&"state_hash"))

	realms.clear()
	var sorted_realms: Array[Dictionary] = []
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv in (raw_r as Array):
				if rv is Dictionary:
					var rd: Dictionary = (rv as Dictionary).duplicate(true)
					var rid := int(rd.get("id", 0))
					var rname := String(rd.get("name", "Realm %d" % rid)).strip_edges()
					var lname := String(rd.get("leader_name", "")).strip_edges()
					if lname == "":
						lname = "Sovereign of %s" % rname
					realms[rid] = {
						"id": rid,
						"name": rname,
						"leader_name": lname,
						"capital": int(rd.get("capital", 0)),
						"alive": bool(rd.get("alive", true)),
					}
					sorted_realms.append(realms[rid])
	sorted_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var sorted_setls: Array[Dictionary] = []
	for sv in (raw_setls as Array):
		if sv is Dictionary:
			sorted_setls.append((sv as Dictionary).duplicate(true))
	sorted_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a.get("pop", a.get("population", 0)))
		var pb := int(b.get("pop", b.get("population", 0)))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var chosen: Array[Dictionary] = []
	var seen_owners := {}
	for sd: Dictionary in sorted_setls:
		var ow := int(sd.get("owner", 0))
		if not seen_owners.has(ow):
			seen_owners[ow] = true
			chosen.append(sd)
			if chosen.size() >= 6:
				break
	for sd: Dictionary in sorted_setls:
		if chosen.size() >= mini(6, sorted_setls.size()):
			break
		if not (sd in chosen):
			chosen.append(sd)

	parks.clear()
	park_order.clear()
	foreign_courts.clear()
	court_order.clear()
	next_park_seq = 1
	next_court_seq = 1

	for i in chosen.size():
		var sd: Dictionary = chosen[i]
		var sid := int(sd.get("id", 6101 + i))
		var sname := String(sd.get("name", "Crown Park %d" % sid)).strip_edges()
		var owner := int(sd.get("owner", 0))
		var rdict: Dictionary = realms.get(owner, {})
		var rname := String(rdict.get("name", "Crown of %s" % sname))
		var sov := String(rdict.get("leader_name", "Sovereign of %s" % sname))
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		var prec := _create_royal_park(sid, sname, owner, rname, sov, cult, i)
		var pid := int(prec["park_id"])
		parks[pid] = prec
		park_order.append(pid)

	var court_src: Array[Dictionary] = sorted_realms if not sorted_realms.is_empty() else []
	if court_src.size() < 3:
		for fb: Dictionary in FALLBACK_CAPITALS:
			court_src.append({
				"id": int(fb["owner"]),
				"name": String(fb["realm"]),
				"leader_name": String(fb["sovereign"]),
				"capital_name": String(fb["name"]),
			})
	for i in mini(6, court_src.size()):
		var rd: Dictionary = court_src[i]
		var rid := int(rd.get("id", 301 + i))
		var rname := String(rd.get("name", "Foreign Crown %d" % (i + 1)))
		var sov := String(rd.get("leader_name", "Sovereign of %s" % rname))
		var cap_name := String(rd.get("capital_name", rname))
		var cap_id := int(rd.get("capital", 0))
		if cap_id > 0:
			for sd: Dictionary in sorted_setls:
				if int(sd.get("id", 0)) == cap_id:
					cap_name = String(sd.get("name", cap_name))
					break
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		var crec := _create_foreign_court(rid, rname, sov, cap_name, cult, i)
		var cid := int(crec["court_id"])
		foreign_courts[cid] = crec
		court_order.append(cid)

	_link_courts_to_dynasty_sim()

	return {
		"ok": true,
		"chronicle_bound": true,
		"park_count": parks.size(),
		"court_count": foreign_courts.size(),
		"realm_count": realms.size(),
		"year": current_year,
		"chronicle_state_hash": chronicle_state_hash,
	}


# ==============================================================================
# Live C++ MatterSim + WeatherClimateSim Climate-Specific Enclosure Care Probe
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


## Runs a REAL live C++ `MatterSim` Climate-Specific Enclosure Thermal Probe!
##   - Tropical / Arid species (`barbary_lion`, `spotted_hunting_pard`, `war_dromedary`, `royal_peacock_flock`):
##       * Heated sheltered stone pavilion (`brazier_heated == true`) maintains basking stone ledge
##         `>= 18.0°C` (`>= 180 dc`, ~`21..24°C`) even in `-8.0°C` winter blizzards -> vigorous & healthy!
##       * Unheated winter enclosure (`brazier_heated == false` at `-8.0°C`) drops `< 6.0°C` -> `exotic_hypothermia`!
##   - Polar / Arctic species (`arctic_white_bear`):
##       * Filled cold spring-water bathing pool (`cooling_pool_filled == true`) cools wet granite rock-shelf
##         to `<= 14.0°C` (`<= 140 dc`) even in `+34.0°C` summer heatwaves -> thriving & cool!
##       * Dry uncooled pen (`cooling_pool_filled == false` at `+34.0°C`) climbs `> 22.0°C` -> `arctic_heat_stress`!
static func run_enclosure_matter_probe(
	species_id: String,
	ambient_temp_dc: int,
	brazier_heated: bool,
	cooling_pool_filled: bool,
	sheltered: bool = true
) -> Dictionary:
	if not EXOTIC_SPECIES.has(species_id):
		return {"ok": false, "error": "unknown_species:%s" % species_id}
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var sp: Dictionary = EXOTIC_SPECIES[species_id]
	var is_arctic := String(sp["climate_profile"]) == "arctic_cold"

	var size := Vector3i(12, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var amb_c := clampf(float(ambient_temp_dc) / 10.0, -30.0, 48.0)
	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_char := int(mids.get("char", 17))
	var id_water := int(mids.get("water", 2))

	# Stone enclosure floor & sheltered vaulted perimeter walls
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(11, 1, 11), id_stone, true)
	if sheltered:
		msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(11, 9, 0), id_stone, true)
		msim.call(&"paint_box", Vector3i(0, 2, 11), Vector3i(11, 9, 11), id_stone, true)
		msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(0, 9, 11), id_stone, true)
		msim.call(&"paint_box", Vector3i(11, 2, 0), Vector3i(11, 9, 11), id_stone, true)
		msim.call(&"paint_box", Vector3i(0, 10, 0), Vector3i(11, 10, 11), id_stone, true)

	# Animal basking stone ledge at center (x = 4..7, y = 4..5, z = 4..7)
	msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 5, 7), id_stone, true)

	if is_arctic:
		# Cold mountain spring-water pool surrounding the wet granite bear ledge!
		if cooling_pool_filled:
			msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(9, 3, 9), id_water, true)
			for x in range(1, 11):
				for y in range(2, 10):
					for z in range(1, 11):
						msim.call(&"set_temperature", Vector3i(x, y, z), minf(amb_c, 11.2))
			for x in range(2, 10):
				for y in range(2, 4):
					for z in range(2, 10):
						msim.call(&"set_temperature", Vector3i(x, y, z), 5.0)
		else:
			# Dry uncooled stone pen equilibrates with hot summer air!
			for x in range(1, 11):
				for y in range(2, 10):
					for z in range(1, 11):
						msim.call(&"set_temperature", Vector3i(x, y, z), amb_c)
	else:
		# Heated stone floor brazier flue directly beside/beneath the basking stone ledge (x=5..6, y=2, z=5..6)
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(6, 2, 6), id_char, true)
		if brazier_heated and sheltered:
			for x in range(1, 11):
				for y in range(2, 10):
					for z in range(1, 11):
						msim.call(&"set_temperature", Vector3i(x, y, z), maxf(amb_c, 22.4))
			for x in range(5, 7):
				for z in range(5, 7):
					msim.call(&"set_temperature", Vector3i(x, 2, z), 165.0)
		else:
			# Unheated enclosure equilibrates with freezing winter ambient air!
			for x in range(1, 11):
				for y in range(2, 10):
					for z in range(1, 11):
						msim.call(&"set_temperature", Vector3i(x, y, z), amb_c)

	var curve_dc: Array[int] = []
	var last_ledge_c := amb_c
	var min_ledge_c := 999.0
	var max_ledge_c := -999.0

	for _s in range(10):
		if is_arctic and cooling_pool_filled:
			# Continuous cold spring-water inflow at 5.0°C keeping the pool & granite ledge chilled!
			for x in range(2, 10):
				for z in range(2, 10):
					msim.call(&"set_temperature", Vector3i(x, 2, z), 5.0)
		elif (not is_arctic) and brazier_heated and sheltered:
			# Continuous glowing ember bed sustaining the sheltered stone pavilion brazier!
			for x in range(5, 7):
				for z in range(5, 7):
					msim.call(&"set_temperature", Vector3i(x, 2, z), 165.0)
		msim.call(&"step", 0.05)

		var sum_c := 0.0
		var cnt := 0
		for x in range(4, 8):
			for y in range(4, 6):
				for z in range(4, 8):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc):
						sum_c += tc
						cnt += 1
						if tc < min_ledge_c:
							min_ledge_c = tc
						if tc > max_ledge_c:
							max_ledge_c = tc
		last_ledge_c = sum_c / float(maxi(1, cnt))
		curve_dc.append(int(round(last_ledge_c * 10.0)))

	var ledge_dc := int(round(last_ledge_c * 10.0))
	var min_dc := int(round((min_ledge_c if min_ledge_c < 900.0 else last_ledge_c) * 10.0))
	var max_dc := int(round((max_ledge_c if max_ledge_c > -900.0 else last_ledge_c) * 10.0))

	var hypothermia := (not is_arctic) and (ledge_dc < int(sp["hypothermia_dc"]))
	var heat_stress := is_arctic and (ledge_dc > int(sp["max_safe_dc"]))
	var thermal_optimal := false
	if is_arctic:
		thermal_optimal = (not heat_stress) and ledge_dc <= ARCTIC_POOL_COOL_MAX_DC
	else:
		thermal_optimal = (not hypothermia) and ledge_dc >= int(sp["min_safe_dc"]) and ledge_dc <= int(sp["max_safe_dc"])

	return {
		"ok": true,
		"species_id": species_id,
		"ambient_temp_dc": ambient_temp_dc,
		"brazier_heated": brazier_heated,
		"cooling_pool_filled": cooling_pool_filled,
		"sheltered": sheltered,
		"enclosure_temp_dc": ledge_dc,
		"min_ledge_dc": min_dc,
		"max_ledge_dc": max_dc,
		"exotic_hypothermia": hypothermia,
		"arctic_heat_stress": heat_stress,
		"thermal_optimal": thermal_optimal,
		"thermal_curve_dc": curve_dc,
	}


func get_ambient_climate() -> Dictionary:
	var season := "Spring"
	var w_state := "clear"
	var temp_dc := 160
	var used_live := false
	if weather_sim != null:
		used_live = true
		var snap := weather_sim.get_snapshot()
		season = String(snap.get("season", "Spring"))
		w_state = String(snap.get("weather_state", "clear"))
		temp_dc = int(snap.get("ambient_temp_dc", 160))
	return {
		"used_live_weather": used_live,
		"season": season,
		"weather_state": w_state,
		"ambient_temp_dc": temp_dc,
	}


# ==============================================================================
# Slot Lifecycle (STRICTLY MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func register_slot(
	slot_id: int,
	display_name: String,
	culture_id: String = "imperial",
	start_coin_cp: int = 3200,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Menagerie Master %d" % slot_id
	var pid := person_id if person_id != 0 else (83000 + slot_id)

	slots[slot_id] = {
		"slot_id": slot_id,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": culture_id,
		"start_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"park_ids": [],
		"beast_ids": [],
		"charter_item_ids": [],
		"prestige_bp": 0,
		"exhibition_tolls_earned_cp": 0,
		"counter_gifts_earned_cp": 0,
		"diplomatic_gifts_sent": 0,
		"diplomatic_insults_suffered": 0,
		"hypothermia_incidents": 0,
		"heat_stress_incidents": 0,
		"murrain_incidents": 0,
		"escapes_triggered": 0,
		"live_recaptures": 0,
		"lethal_culls": 0,
		"poaching_attempts_blocked": 0,
		"command_seq": 0,
	}
	if notice_feed != null and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	if needs_disease_sim != null and not needs_disease_sim.has_slot(slot_id):
		needs_disease_sim.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "state": get_slot_state(slot_id)}


func has_slot(slot_id: int) -> bool:
	return is_valid_slot(slot_id) and slots.has(slot_id)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func get_park(park_id: int) -> Dictionary:
	if not parks.has(park_id):
		return {}
	return (parks[park_id] as Dictionary).duplicate(true)


func list_park_ids() -> Array[int]:
	var out: Array[int] = []
	for pid: int in park_order:
		if parks.has(pid):
			out.append(pid)
	return out


func get_court(court_id: int) -> Dictionary:
	if not foreign_courts.has(court_id):
		return {}
	return (foreign_courts[court_id] as Dictionary).duplicate(true)


func get_court_standing_for_slot(court_id: int, slot_id: int) -> int:
	if not foreign_courts.has(court_id):
		return 0
	var c: Dictionary = foreign_courts[court_id]
	var s_map: Dictionary = c["standing_by_slot"]
	var sk := str(slot_id)
	return int(s_map.get(sk, int(c["alliance_standing_bp"])))


func has_trade_privilege_for_slot(court_id: int, slot_id: int) -> bool:
	if not foreign_courts.has(court_id):
		return false
	var c: Dictionary = foreign_courts[court_id]
	return bool((c["trade_privilege_by_slot"] as Dictionary).get(str(slot_id), false))


func list_court_ids() -> Array[int]:
	var out: Array[int] = []
	for cid: int in court_order:
		if foreign_courts.has(cid):
			out.append(cid)
	return out


func get_beast(beast_id: int) -> Dictionary:
	if not beasts.has(beast_id):
		return {}
	return (beasts[beast_id] as Dictionary).duplicate(true)


func list_beasts_in_park(park_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not parks.has(park_id):
		return out
	for bid_v in ((parks[park_id] as Dictionary)["beast_ids"] as Array):
		var bid := int(bid_v)
		if beasts.has(bid):
			out.append((beasts[bid] as Dictionary).duplicate(true))
	return out


## Audits exact global copper conservation across all slots, parks, tolls, counter-gifts, stipends,
## expedition fees, upkeep sinks & crisis fines (`total_drift_cp == 0`!).
func audit_copper_accounting() -> Dictionary:
	var sum_start := 0
	var sum_slot_coin := 0
	for sl_id: int in _sorted_int_keys(slots):
		var s: Dictionary = slots[sl_id]
		sum_start += int(s["start_coin_cp"])
		sum_slot_coin += int(s["coin_cp"])
	var sum_park_treasury := 0
	for pid: int in _sorted_int_keys(parks):
		sum_park_treasury += int((parks[pid] as Dictionary)["treasury_cp"])

	var expected_total := sum_start + total_exhibition_tolls_cp + total_counter_gifts_cp + total_crown_stipends_cp
	var actual_total := sum_slot_coin + sum_park_treasury + total_expedition_fees_cp + total_upkeep_sink_cp + total_crisis_fines_cp
	var drift := actual_total - expected_total
	return {
		"ok": drift == 0,
		"total_drift_cp": drift,
		"expected_total_cp": expected_total,
		"actual_total_cp": actual_total,
		"slot_coin_cp": sum_slot_coin,
		"park_treasury_cp": sum_park_treasury,
		"exhibition_tolls_cp": total_exhibition_tolls_cp,
		"counter_gifts_cp": total_counter_gifts_cp,
		"crown_stipends_cp": total_crown_stipends_cp,
		"expedition_fees_cp": total_expedition_fees_cp,
		"upkeep_sink_cp": total_upkeep_sink_cp,
		"crisis_fines_cp": total_crisis_fines_cp,
	}


# ==============================================================================
# 5 Canonical Slot-Scoped CommandOps Dispatch (`GameCommand` & `CommandBus`!)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}

	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	var res: Dictionary

	match op:
		&"menagerie_charter_park":
			res = _cmd_charter_park(slot_id, int(args["park_id"]), String(args["action"]), args)
		&"menagerie_acquire_specimen":
			res = _cmd_acquire_specimen(slot_id, int(args["park_id"]), String(args["species_id"]), String(args["method"]), args)
		&"menagerie_tend_enclosure":
			res = _cmd_tend_enclosure(slot_id, int(args["park_id"]), int(args["beast_id"]), String(args["action"]), args)
		&"menagerie_gift_diplomatic_beast":
			res = _cmd_gift_diplomatic_beast(slot_id, int(args["park_id"]), int(args["beast_id"]), int(args["court_id"]), args)
		&"menagerie_resolve_escape":
			res = _cmd_resolve_escape(slot_id, int(args["park_id"]), int(args["beast_id"]), String(args["resolution_mode"]), args)
		_:
			return {"ok": false, "error": "unknown_menagerie_command:%s" % String(op)}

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
# Command 1: `menagerie_charter_park`
# ==============================================================================

func _cmd_charter_park(slot_id: int, park_id: int, action: String, args: Dictionary) -> Dictionary:
	if not parks.has(park_id):
		return {"ok": false, "error": "unknown_park"}
	var park: Dictionary = parks[park_id]
	var sl: Dictionary = slots[slot_id]
	var act := action.strip_edges().to_lower()

	match act:
		"claim_mastery":
			var cur_owner := int(park["owner_slot"])
			if cur_owner != -1 and cur_owner != slot_id:
				return {"ok": false, "error": "park_already_chartered_by_other_slot"}
			if cur_owner == -1:
				if int(sl["coin_cp"]) < PARK_CHARTER_FEE_CP:
					return {"ok": false, "error": "insufficient_coin_for_charter"}
				sl["coin_cp"] = int(sl["coin_cp"]) - PARK_CHARTER_FEE_CP
				total_upkeep_sink_cp += PARK_CHARTER_FEE_CP
				_sync_ledger_coin_delta(slot_id, -PARK_CHARTER_FEE_CP)
				park["owner_slot"] = slot_id
				if not (park_id in (sl["park_ids"] as Array)):
					(sl["park_ids"] as Array).append(park_id)
			# Crown Maintenance Stipend upon Royal Appointment!
			park["treasury_cp"] = int(park["treasury_cp"]) + CROWN_MAINTENANCE_STIPEND_CP
			total_crown_stipends_cp += CROWN_MAINTENANCE_STIPEND_CP
			var r_not := _emit_notice_event(slot_id, "LicenceIssued", int(park["settlement_id"]),
				"%s appointed Master of %s (+%d cp Crown Stipend)." % [
					String(sl["display_name"]), String(park["park_name"]), CROWN_MAINTENANCE_STIPEND_CP
				], false)
			return {
				"ok": true,
				"action": act,
				"park_id": park_id,
				"park_name": String(park["park_name"]),
				"crown_stipend_cp": CROWN_MAINTENANCE_STIPEND_CP,
				"notice": r_not,
			}

		"endow_park":
			if int(park["owner_slot"]) != slot_id:
				return {"ok": false, "error": "not_park_master"}
			var amt := int(args.get("amount_cp", 400))
			if amt <= 0:
				return {"ok": false, "error": "invalid_endowment_amount"}
			if int(sl["coin_cp"]) < amt:
				return {"ok": false, "error": "insufficient_coin"}
			sl["coin_cp"] = int(sl["coin_cp"]) - amt
			park["treasury_cp"] = int(park["treasury_cp"]) + amt
			_sync_ledger_coin_delta(slot_id, -amt)
			return {
				"ok": true,
				"action": act,
				"park_id": park_id,
				"endowed_cp": amt,
				"park_treasury_cp": int(park["treasury_cp"]),
			}

		"open_exhibition":
			if int(park["owner_slot"]) != slot_id:
				return {"ok": false, "error": "not_park_master"}
			if int(park["active_escapes"]) > 0:
				return {"ok": false, "error": "cannot_exhibit_during_escape_rampage"}
			park["exhibition_open"] = true
			var tolls := _collect_park_exhibition_tolls(slot_id, park)
			return {
				"ok": true,
				"action": act,
				"park_id": park_id,
				"exhibition_open": true,
				"tolls_collected_cp": int(tolls["tolls_cp"]),
				"healthy_exhibits": int(tolls["healthy_count"]),
			}

		_:
			return {"ok": false, "error": "unknown_charter_action:%s" % act}


# ==============================================================================
# Command 2: `menagerie_acquire_specimen` (`FaunaEcologySim` + `WildernessExpeditionSim` + Anti-Poaching!)
# ==============================================================================

func _cmd_acquire_specimen(
	slot_id: int,
	park_id: int,
	species_id: String,
	method: String,
	args: Dictionary
) -> Dictionary:
	if not parks.has(park_id):
		return {"ok": false, "error": "unknown_park"}
	var park: Dictionary = parks[park_id]
	if int(park["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_park_master"}
	var sp_key := species_id.strip_edges().to_lower()
	if not EXOTIC_SPECIES.has(sp_key):
		return {"ok": false, "error": "unknown_species:%s" % sp_key}
	var m_key := method.strip_edges().to_lower()
	var sl: Dictionary = slots[slot_id]

	# Strict Anti-Poaching Guard: reject forbidden poaching methods OR endangered/depleted FaunaEcologySim habitats!
	var endangered_flag := bool(args.get("endangered_reserve", false))
	var fauna_depleted := false
	var fauna_herd_id := int(args.get("fauna_herd_id", 0))
	if fauna_sim != null and fauna_herd_id != 0:
		var herd := fauna_sim.get_herd(fauna_herd_id)
		if not herd.is_empty():
			var pop := int(herd.get("population", 0))
			var floor_pop := int(herd.get("sustainable_floor", 3))
			if pop <= floor_pop:
				fauna_depleted = true

	if (m_key in FORBIDDEN_POACHING_METHODS) or endangered_flag or fauna_depleted:
		sl["poaching_attempts_blocked"] = int(sl["poaching_attempts_blocked"]) + 1
		var reason := "endangered_reserve" if endangered_flag else ("depleted_fauna_floor" if fauna_depleted else m_key)
		poaching_audit_log.append({
			"seq": poaching_audit_log.size() + 1,
			"tick": current_tick,
			"slot_id": slot_id,
			"park_id": park_id,
			"species_id": sp_key,
			"method": m_key,
			"reason": reason,
		})
		var r_poach := _emit_notice_deed(slot_id, "Poach", int(park["settlement_id"]),
			"ROYAL FORESTERS HALT POACHING! Illegal capture of %s (%s) strictly forbidden under Crown Charter." % [
				String((EXOTIC_SPECIES[sp_key] as Dictionary)["display_name"]), reason
			])
		return {
			"ok": false,
			"error": "poaching_forbidden",
			"species_id": sp_key,
			"reason": reason,
			"notice": r_poach,
		}

	if not (m_key in SANCTIONED_ACQUISITION_METHODS):
		return {"ok": false, "error": "invalid_acquisition_method:%s" % m_key}

	var sp: Dictionary = EXOTIC_SPECIES[sp_key]
	var fee_cp := int(sp["acquisition_fee_cp"])
	if m_key == "diplomatic_exchange":
		@warning_ignore("integer_division")
		fee_cp = (fee_cp * 75) / 100

	# Verify optional live WildernessExpeditionSim linkage for sanctioned expedition provenance!
	var linked_exped_id := int(args.get("expedition_id", 0))
	var exped_verified := false
	if m_key == "royal_expedition" and expedition_sim != null and linked_exped_id != 0:
		var exp := expedition_sim.get_expedition(linked_exped_id)
		if not exp.is_empty() and int(exp.get("owner_slot", -1)) == slot_id:
			exped_verified = true
			@warning_ignore("integer_division")
			fee_cp = (fee_cp * 80) / 100  # 20% Royal Geographical Society discount when backed by live expedition!

	# Deduct exact acquisition fee from park treasury first, then slot coin (zero copper drift!)
	var avail := int(park["treasury_cp"]) + int(sl["coin_cp"])
	if avail < fee_cp:
		return {"ok": false, "error": "insufficient_funds_for_specimen", "required_cp": fee_cp, "available_cp": avail}
	_spend_park_or_slot_cp(slot_id, park, fee_cp, "expedition")

	var bseq := next_beast_seq
	next_beast_seq += 1
	var bid := _alloc_id64(BEAST_ID_TAG, slot_id * 17 + bseq, bseq)
	var default_name := "%s #%d" % [String(sp["display_name"]), bseq]
	var custom_name := String(args.get("beast_name", "")).strip_edges()
	var bname := custom_name if custom_name != "" else default_name

	var is_arctic := String(sp["climate_profile"]) == "arctic_cold"
	var init_temp_dc := 80 if is_arctic else 215
	var b_rec := {
		"beast_id": bid,
		"park_id": park_id,
		"owner_slot": slot_id,
		"species_id": sp_key,
		"display_name": String(sp["display_name"]),
		"beast_name": bname,
		"climate_profile": String(sp["climate_profile"]),
		"acquisition_method": m_key,
		"linked_expedition_id": linked_exped_id,
		"expedition_verified": exped_verified,
		"diorama_id": String(sp["diorama_id"]),
		"alive": true,
		"status": "contained",                  # contained | escaped_rampage | gifted_diplomatic | culled_in_rampage
		"condition": "healthy",                 # healthy | exotic_hypothermia | arctic_heat_stress | beast_murrain | enclosure_mange
		"health_bp": BPS_SCALE,
		"sanitation_bp": 9400,
		"nutrition_bp": 9500,
		"lock_integrity_bp": 9200,
		"brazier_heated": not is_arctic,
		"cooling_pool_filled": is_arctic,
		"sheltered": true,
		"last_enclosure_temp_dc": init_temp_dc,
		"last_ambient_temp_dc": 160,
		"days_in_park": 0,
		"gifted_to_court_id": 0,
		"charter_item_id": 0,
		"prestige_bp": int(sp["prestige_bp"]),
	}

	beasts[bid] = b_rec
	(park["beast_ids"] as Array).append(bid)
	(sl["beast_ids"] as Array).append(bid)
	park["prestige_bp"] = int(park["prestige_bp"]) + int(sp["prestige_bp"])
	sl["prestige_bp"] = int(sl["prestige_bp"]) + int(sp["prestige_bp"])

	var fauna_linked := (fauna_sim != null and fauna_sim.has_biome(String(sp["origin_biome"])))
	var r_not := _emit_notice_event(slot_id, "TechniqueLearned", int(park["settlement_id"]),
		"Sanctioned %s delivers %s (%s) to %s!" % [m_key, bname, String(sp["display_name"]), String(park["park_name"])], false)

	current_tick += 120
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	return {
		"ok": true,
		"beast_id": bid,
		"species_id": sp_key,
		"beast_name": bname,
		"fee_cp": fee_cp,
		"expedition_verified": exped_verified,
		"fauna_biome_verified": fauna_linked,
		"notice": r_not,
	}


# ==============================================================================
# Command 3: `menagerie_tend_enclosure` (Live MatterSim Thermal Care, Vet Diet, Locks & Tolls!)
# ==============================================================================

func _cmd_tend_enclosure(
	slot_id: int,
	park_id: int,
	beast_id: int,
	action: String,
	args: Dictionary
) -> Dictionary:
	if not parks.has(park_id):
		return {"ok": false, "error": "unknown_park"}
	var park: Dictionary = parks[park_id]
	if int(park["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_park_master"}
	if not beasts.has(beast_id):
		return {"ok": false, "error": "unknown_beast"}
	var beast: Dictionary = beasts[beast_id]
	if int(beast["park_id"]) != park_id or int(beast["owner_slot"]) != slot_id:
		return {"ok": false, "error": "beast_not_in_slot_park"}
	if not bool(beast["alive"]):
		return {"ok": false, "error": "beast_not_alive"}
	if String(beast["status"]) == "gifted_diplomatic":
		return {"ok": false, "error": "beast_already_gifted"}

	var sl: Dictionary = slots[slot_id]
	var act := action.strip_edges().to_lower()

	match act:
		"stoke_brazier":
			if int(park["treasury_cp"]) + int(sl["coin_cp"]) < BRAZIER_FUEL_CP:
				return {"ok": false, "error": "insufficient_funds"}
			_spend_park_or_slot_cp(slot_id, park, BRAZIER_FUEL_CP, "upkeep")
			beast["brazier_heated"] = true
			beast["sheltered"] = true
			return {"ok": true, "action": act, "beast_id": beast_id, "brazier_heated": true, "cost_cp": BRAZIER_FUEL_CP}

		"extinguish_brazier":
			beast["brazier_heated"] = false
			return {"ok": true, "action": act, "beast_id": beast_id, "brazier_heated": false}

		"fill_cooling_pool":
			if int(park["treasury_cp"]) + int(sl["coin_cp"]) < COOLING_POOL_FILL_CP:
				return {"ok": false, "error": "insufficient_funds"}
			_spend_park_or_slot_cp(slot_id, park, COOLING_POOL_FILL_CP, "upkeep")
			beast["cooling_pool_filled"] = true
			return {"ok": true, "action": act, "beast_id": beast_id, "cooling_pool_filled": true, "cost_cp": COOLING_POOL_FILL_CP}

		"drain_cooling_pool":
			beast["cooling_pool_filled"] = false
			return {"ok": true, "action": act, "beast_id": beast_id, "cooling_pool_filled": false}

		"feed_and_sanitize":
			var sp: Dictionary = EXOTIC_SPECIES[String(beast["species_id"])]
			var cost := VET_DIET_SANITATION_CP + int(sp["daily_feed_cp"])
			if int(park["treasury_cp"]) + int(sl["coin_cp"]) < cost:
				return {"ok": false, "error": "insufficient_funds"}
			_spend_park_or_slot_cp(slot_id, park, cost, "upkeep")
			beast["sanitation_bp"] = BPS_SCALE
			beast["nutrition_bp"] = BPS_SCALE
			if String(beast["condition"]) == "healthy":
				beast["health_bp"] = mini(BPS_SCALE, int(beast["health_bp"]) + 600)
			if needs_disease_sim != null and needs_disease_sim.has_slot(slot_id):
				needs_disease_sim.wash_clean(slot_id, 45.0)
			return {
				"ok": true,
				"action": act,
				"beast_id": beast_id,
				"diet_kind": String(sp["diet_kind"]),
				"sanitation_bp": int(beast["sanitation_bp"]),
				"nutrition_bp": int(beast["nutrition_bp"]),
				"cost_cp": cost,
			}

		"veterinary_poultice":
			if int(park["treasury_cp"]) + int(sl["coin_cp"]) < VET_POULTICE_FEE_CP:
				return {"ok": false, "error": "insufficient_funds"}
			_spend_park_or_slot_cp(slot_id, park, VET_POULTICE_FEE_CP, "upkeep")
			var herb_used := String(args.get("herb_id", "feverfew"))
			var herbal_linked := false
			if herbalism_sim != null and HerbalismSim.FLORA_CATALOG.has(herb_used):
				herbal_linked = true
			var prev_cond := String(beast["condition"])
			beast["condition"] = "healthy"
			beast["health_bp"] = mini(BPS_SCALE, maxi(9200, int(beast["health_bp"]) + 4200))
			beast["sanitation_bp"] = maxi(8800, int(beast["sanitation_bp"]))
			if needs_disease_sim != null and needs_disease_sim.has_slot(slot_id):
				needs_disease_sim.apply_remedy(slot_id, "apothecary_purge", "", current_tick, int(park["settlement_id"]))
			var r_heal := _emit_notice_deed(slot_id, "Heal", int(park["settlement_id"]),
				"Royal Keeper applies %s veterinary poultice to %s (%s -> healthy, %d bp)." % [
					herb_used, String(beast["beast_name"]), prev_cond, int(beast["health_bp"])
				])
			return {
				"ok": true,
				"action": act,
				"beast_id": beast_id,
				"previous_condition": prev_cond,
				"condition": "healthy",
				"health_bp": int(beast["health_bp"]),
				"herb_used": herb_used,
				"herbalism_linked": herbal_linked,
				"cost_cp": VET_POULTICE_FEE_CP,
				"notice": r_heal,
			}

		"repair_iron_locks":
			if int(park["treasury_cp"]) + int(sl["coin_cp"]) < LOCK_REPAIR_FEE_CP:
				return {"ok": false, "error": "insufficient_funds"}
			_spend_park_or_slot_cp(slot_id, park, LOCK_REPAIR_FEE_CP, "upkeep")
			beast["lock_integrity_bp"] = LOCK_REPAIR_TARGET_BP
			return {
				"ok": true,
				"action": act,
				"beast_id": beast_id,
				"lock_integrity_bp": int(beast["lock_integrity_bp"]),
				"cost_cp": LOCK_REPAIR_FEE_CP,
			}

		"neglect_enclosure":
			# Explicit neglect step (or rusted locks / unsanitary pen stress test!)
			var lock_drop := clampi(int(args.get("lock_drop_bp", 7200)), 0, BPS_SCALE)
			var sanit_drop := clampi(int(args.get("sanitation_drop_bp", 0)), 0, BPS_SCALE)
			beast["lock_integrity_bp"] = maxi(0, int(beast["lock_integrity_bp"]) - lock_drop)
			beast["sanitation_bp"] = maxi(0, int(beast["sanitation_bp"]) - sanit_drop)
			var murrain_triggered := false
			if int(beast["sanitation_bp"]) < SANITATION_DISEASE_FLOOR_BP and String(beast["condition"]) == "healthy":
				beast["condition"] = "beast_murrain"
				beast["health_bp"] = maxi(1200, int(beast["health_bp"]) - MURRAIN_HEALTH_LOSS_BP)
				sl["murrain_incidents"] = int(sl["murrain_incidents"]) + 1
				murrain_triggered = true
				if needs_disease_sim != null and needs_disease_sim.has_slot(slot_id):
					needs_disease_sim.expose_slot(slot_id, "wound_rot", 1.0, current_tick, int(park["settlement_id"]))
			var esc_res := {}
			if int(beast["lock_integrity_bp"]) < LOCK_FAILURE_THRESHOLD_BP and String(beast["status"]) == "contained":
				esc_res = _trigger_beast_escape_rampage(slot_id, park, beast)
			return {
				"ok": true,
				"action": act,
				"beast_id": beast_id,
				"lock_integrity_bp": int(beast["lock_integrity_bp"]),
				"sanitation_bp": int(beast["sanitation_bp"]),
				"murrain_triggered": murrain_triggered,
				"escaped": not esc_res.is_empty(),
				"escape_crisis": esc_res,
			}

		"advance_climate_day":
			return _evaluate_climate_day_for_beast(slot_id, park, beast, args)

		"collect_tolls":
			if int(park["active_escapes"]) > 0:
				return {"ok": false, "error": "cannot_collect_tolls_during_escape_rampage"}
			var t_res := _collect_park_exhibition_tolls(slot_id, park)
			return {
				"ok": true,
				"action": act,
				"park_id": park_id,
				"tolls_collected_cp": int(t_res["tolls_cp"]),
				"healthy_exhibits": int(t_res["healthy_count"]),
			}

		_:
			return {"ok": false, "error": "unknown_enclosure_action:%s" % act}


func _evaluate_climate_day_for_beast(slot_id: int, park: Dictionary, beast: Dictionary, args: Dictionary) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var clim := get_ambient_climate()
	var amb_dc := int(args.get("ambient_temp_dc_override", int(clim["ambient_temp_dc"])))
	var sp_id := String(beast["species_id"])
	var brazier_on := bool(beast["brazier_heated"])
	var pool_on := bool(beast["cooling_pool_filled"])
	var sheltered := bool(beast["sheltered"])

	var probe := run_enclosure_matter_probe(sp_id, amb_dc, brazier_on, pool_on, sheltered)
	if not bool(probe.get("ok", false)):
		return probe

	var enc_dc := int(probe["enclosure_temp_dc"])
	var hypo := bool(probe["exotic_hypothermia"])
	var heat_st := bool(probe["arctic_heat_stress"])
	var optimal := bool(probe["thermal_optimal"])

	beast["last_ambient_temp_dc"] = amb_dc
	beast["last_enclosure_temp_dc"] = enc_dc
	beast["days_in_park"] = int(beast["days_in_park"]) + 1

	# Normal daily wear on iron cage locks & sanitation unless tended
	if bool(args.get("apply_daily_wear", false)):
		beast["lock_integrity_bp"] = maxi(0, int(beast["lock_integrity_bp"]) - LOCK_DAILY_WEAR_BP)
		beast["sanitation_bp"] = maxi(0, int(beast["sanitation_bp"]) - 600)

	var event_code := "thermal_optimal"
	var notice_routed := ""

	if hypo:
		event_code = "exotic_hypothermia"
		beast["condition"] = "exotic_hypothermia"
		beast["health_bp"] = maxi(1000, int(beast["health_bp"]) - HYPOTHERMIA_HEALTH_LOSS_BP)
		park["prestige_bp"] = maxi(0, int(park["prestige_bp"]) - HYPOTHERMIA_PRESTIGE_LOSS_BP)
		sl["prestige_bp"] = maxi(0, int(sl["prestige_bp"]) - HYPOTHERMIA_PRESTIGE_LOSS_BP)
		sl["hypothermia_incidents"] = int(sl["hypothermia_incidents"]) + 1
		notice_routed = _emit_notice_event(slot_id, "ThreatEscalated", int(park["settlement_id"]),
			"EXOTIC HYPOTHERMIA! %s freezing in unheated enclosure (%d.%d°C MatterSim) — -%d bp prestige!" % [
				String(beast["beast_name"]), enc_dc / 10, absi(enc_dc) % 10, HYPOTHERMIA_PRESTIGE_LOSS_BP
			], true)
	elif heat_st:
		event_code = "arctic_heat_stress"
		beast["condition"] = "arctic_heat_stress"
		beast["health_bp"] = maxi(1000, int(beast["health_bp"]) - HEAT_STRESS_HEALTH_LOSS_BP)
		park["prestige_bp"] = maxi(0, int(park["prestige_bp"]) - HEAT_STRESS_PRESTIGE_LOSS_BP)
		sl["prestige_bp"] = maxi(0, int(sl["prestige_bp"]) - HEAT_STRESS_PRESTIGE_LOSS_BP)
		sl["heat_stress_incidents"] = int(sl["heat_stress_incidents"]) + 1
		notice_routed = _emit_notice_event(slot_id, "ThreatEscalated", int(park["settlement_id"]),
			"ARCTIC HEAT STRESS! %s overheating without cold spring-water pool (%d.%d°C MatterSim) — -%d bp prestige!" % [
				String(beast["beast_name"]), enc_dc / 10, absi(enc_dc) % 10, HEAT_STRESS_PRESTIGE_LOSS_BP
			], true)
	elif optimal and String(beast["condition"]) == "healthy":
		beast["health_bp"] = mini(BPS_SCALE, int(beast["health_bp"]) + 200)

	# Check if neglected iron locks fail -> beast_escaped_rampage!
	var esc_res := {}
	if int(beast["lock_integrity_bp"]) < LOCK_FAILURE_THRESHOLD_BP and String(beast["status"]) == "contained":
		esc_res = _trigger_beast_escape_rampage(slot_id, park, beast)

	thermal_log.append({
		"seq": thermal_log.size() + 1,
		"tick": current_tick,
		"slot_id": slot_id,
		"park_id": int(park["park_id"]),
		"beast_id": int(beast["beast_id"]),
		"species_id": sp_id,
		"season": String(clim["season"]),
		"ambient_temp_dc": amb_dc,
		"enclosure_temp_dc": enc_dc,
		"brazier_heated": brazier_on,
		"cooling_pool_filled": pool_on,
		"event_code": event_code,
		"health_bp": int(beast["health_bp"]),
	})

	current_tick += TICKS_PER_DAY
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	return {
		"ok": true,
		"beast_id": int(beast["beast_id"]),
		"species_id": sp_id,
		"event_code": event_code,
		"ambient_temp_dc": amb_dc,
		"enclosure_temp_dc": enc_dc,
		"exotic_hypothermia": hypo,
		"arctic_heat_stress": heat_st,
		"thermal_optimal": optimal,
		"condition": String(beast["condition"]),
		"health_bp": int(beast["health_bp"]),
		"lock_integrity_bp": int(beast["lock_integrity_bp"]),
		"escaped": not esc_res.is_empty(),
		"escape_crisis": esc_res,
		"thermal_curve_dc": probe["thermal_curve_dc"],
		"notice": notice_routed,
	}


# ==============================================================================
# Command 4: `menagerie_gift_diplomatic_beast` (`NobleDynastySim` + `$i64` `ItemLedger`!)
# ==============================================================================

func _cmd_gift_diplomatic_beast(
	slot_id: int,
	park_id: int,
	beast_id: int,
	court_id: int,
	_args: Dictionary
) -> Dictionary:
	if not parks.has(park_id):
		return {"ok": false, "error": "unknown_park"}
	var park: Dictionary = parks[park_id]
	if int(park["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_park_master"}
	if not beasts.has(beast_id):
		return {"ok": false, "error": "unknown_beast"}
	var beast: Dictionary = beasts[beast_id]
	if int(beast["park_id"]) != park_id or int(beast["owner_slot"]) != slot_id:
		return {"ok": false, "error": "beast_not_in_slot_park"}
	if not foreign_courts.has(court_id):
		return {"ok": false, "error": "unknown_foreign_court"}
	if not bool(beast["alive"]):
		return {"ok": false, "error": "beast_not_alive"}
	if String(beast["status"]) == "escaped_rampage":
		return {"ok": false, "error": "beast_currently_escaped"}
	if String(beast["status"]) == "gifted_diplomatic":
		return {"ok": false, "error": "beast_already_gifted"}

	var court: Dictionary = foreign_courts[court_id]
	var sl: Dictionary = slots[slot_id]
	var sk := str(slot_id)
	var prev_standing := get_court_standing_for_slot(court_id, slot_id)

	# NEGATIVE CONTROL: Gifting a sick, hypothermic, heat-stressed, or mangy beast -> diplomatic_insult_sick_beast (-1200 bp)!
	if String(beast["condition"]) != "healthy" or int(beast["health_bp"]) < HEALTHY_GIFT_MIN_BP:
		var new_standing := maxi(0, prev_standing - DIPLOMATIC_INSULT_PENALTY_BP)
		(court["standing_by_slot"] as Dictionary)[sk] = new_standing
		(court["insults_by_slot"] as Dictionary)[sk] = int((court["insults_by_slot"] as Dictionary).get(sk, 0)) + 1
		park["insults_suffered"] = int(park["insults_suffered"]) + 1
		sl["diplomatic_insults_suffered"] = int(sl["diplomatic_insults_suffered"]) + 1

		var r_insult := _emit_notice_event(slot_id, "FeudEscalated", int(park["settlement_id"]),
			"DIPLOMATIC INSULT! %s rejects sick/ailing %s (%s, %d bp health) — Alliance Standing %d -> %d bp (-%d bp)!" % [
				String(court["sovereign_name"]), String(beast["beast_name"]), String(beast["condition"]),
				int(beast["health_bp"]), prev_standing, new_standing, DIPLOMATIC_INSULT_PENALTY_BP
			], true)
		diplomatic_log.append({
			"seq": diplomatic_log.size() + 1,
			"tick": current_tick,
			"slot_id": slot_id,
			"park_id": park_id,
			"beast_id": beast_id,
			"court_id": court_id,
			"court_name": String(court["realm_name"]),
			"outcome": "diplomatic_insult_sick_beast",
			"condition": String(beast["condition"]),
			"standing_before_bp": prev_standing,
			"standing_after_bp": new_standing,
			"standing_delta_bp": new_standing - prev_standing,
			"charter_item_id": 0,
		})
		return {
			"ok": false,
			"error": "diplomatic_insult_sick_beast",
			"beast_id": beast_id,
			"court_id": court_id,
			"condition": String(beast["condition"]),
			"health_bp": int(beast["health_bp"]),
			"standing_before_bp": prev_standing,
			"standing_after_bp": new_standing,
			"standing_delta_bp": new_standing - prev_standing,
			"notice": r_insult,
		}

	# HEALTHY EXOTIC DIPLOMATIC GIFT: Mint promoted `$i64` Royal Diplomatic Beast Charter -> +2400 bp alliance & Trade Privileges!
	var sp: Dictionary = EXOTIC_SPECIES[String(beast["species_id"])]
	var charter_title := "%s — %s to %s" % [String(sp["charter_title"]), String(beast["beast_name"]), String(court["sovereign_name"])]
	var charter_item_id := _mint_promoted_menagerie_charter(
		item_ledger,
		slot_id,
		charter_title,
		{
			"category": "diplomatic_charter",
			"species_id": String(beast["species_id"]),
			"beast_id_hex": RealmRng.to_hex64(beast_id),
			"court_id_hex": RealmRng.to_hex64(court_id),
			"sovereign_name": String(court["sovereign_name"]),
			"alliance_boost_bp": DIPLOMATIC_GIFT_ALLIANCE_BOOST_BP,
			"trade_discount_bp": DIPLOMATIC_TRADE_DISCOUNT_BP,
		},
		"royal_diplomatic_beast_gift",
		String(park["settlement_name"])
	)
	if charter_item_id == 0:
		var ch_seq := next_charter_seq
		next_charter_seq += 1
		charter_item_id = _alloc_id64(CHARTER_REC_TAG, slot_id * 19 + ch_seq, ch_seq)

	var charter_rec_id := _alloc_id64(CHARTER_REC_TAG, slot_id * 23 + next_charter_seq, next_charter_seq)
	next_charter_seq += 1

	var new_standing := mini(BPS_SCALE, prev_standing + DIPLOMATIC_GIFT_ALLIANCE_BOOST_BP)
	(court["standing_by_slot"] as Dictionary)[sk] = new_standing
	(court["trade_privilege_by_slot"] as Dictionary)[sk] = true
	(court["tariff_discount_by_slot"] as Dictionary)[sk] = DIPLOMATIC_TRADE_DISCOUNT_BP
	(court["gifts_received_by_slot"] as Dictionary)[sk] = int((court["gifts_received_by_slot"] as Dictionary).get(sk, 0)) + 1
	(court["gifted_species"] as Array).append(String(beast["species_id"]))

	# Apply live alliance standing & homage uplift directly into attached `NobleDynastySim`!
	var dynasty_linked := false
	var dyn_sov_standing_after := 0
	var dyn_rid := int(court.get("dynasty_realm_id", 0))
	if dynasty_sim != null and dyn_rid != 0 and dynasty_sim.realms.has(dyn_rid):
		var dr: Dictionary = dynasty_sim.realms[dyn_rid]
		dr["homage_bp"] = mini(BPS_SCALE, int(dr.get("homage_bp", 6400)) + DIPLOMATIC_GIFT_ALLIANCE_BOOST_BP / 2)
		var sov_id := int(dr.get("sovereign_id", 0))
		if dynasty_sim.nobles.has(sov_id):
			var sn: Dictionary = dynasty_sim.nobles[sov_id]
			sn["standing_bp"] = mini(BPS_SCALE, int(sn.get("standing_bp", 7000)) + DIPLOMATIC_GIFT_ALLIANCE_BOOST_BP)
			dyn_sov_standing_after = int(sn["standing_bp"])
		var hid := int(dr.get("ruling_house_id", 0))
		if dynasty_sim.houses.has(hid):
			var dh: Dictionary = dynasty_sim.houses[hid]
			dh["prestige_bp"] = mini(BPS_SCALE, int(dh.get("prestige_bp", 6000)) + 800)
		dynasty_linked = true

	# Award exact zero-drift Royal Counter-Gift purse to the slot!
	sl["coin_cp"] = int(sl["coin_cp"]) + DIPLOMATIC_COUNTER_GIFT_CP
	sl["counter_gifts_earned_cp"] = int(sl["counter_gifts_earned_cp"]) + DIPLOMATIC_COUNTER_GIFT_CP
	total_counter_gifts_cp += DIPLOMATIC_COUNTER_GIFT_CP
	_sync_ledger_coin_delta(slot_id, DIPLOMATIC_COUNTER_GIFT_CP)

	beast["status"] = "gifted_diplomatic"
	beast["gifted_to_court_id"] = court_id
	beast["charter_item_id"] = charter_item_id
	park["gifts_dispatched"] = int(park["gifts_dispatched"]) + 1
	sl["diplomatic_gifts_sent"] = int(sl["diplomatic_gifts_sent"]) + 1
	(sl["charter_item_ids"] as Array).append(charter_item_id)
	sl["prestige_bp"] = int(sl["prestige_bp"]) + 1600

	charters[charter_rec_id] = {
		"charter_rec_id": charter_rec_id,
		"charter_item_id": charter_item_id,
		"title": charter_title,
		"slot_id": slot_id,
		"park_id": park_id,
		"beast_id": beast_id,
		"species_id": String(beast["species_id"]),
		"court_id": court_id,
		"sovereign_name": String(court["sovereign_name"]),
		"alliance_boost_bp": DIPLOMATIC_GIFT_ALLIANCE_BOOST_BP,
		"counter_gift_cp": DIPLOMATIC_COUNTER_GIFT_CP,
		"year": current_year,
		"tick": current_tick,
	}

	var r_deed := _emit_notice_deed(slot_id, "Gift", int(park["settlement_id"]),
		"ROYAL DIPLOMATIC BEAST GIFT! Healthy %s presented to %s (%s) -> +%d bp Alliance Standing, Trade Privileges unlocked & +%d cp Counter-Gift!" % [
			String(beast["beast_name"]), String(court["sovereign_name"]), String(court["realm_name"]),
			DIPLOMATIC_GIFT_ALLIANCE_BOOST_BP, DIPLOMATIC_COUNTER_GIFT_CP
		])
	var r_feast := _emit_notice_event(slot_id, "Feast", int(park["settlement_id"]),
		"Diplomatic Beast Banquet celebrated between %s and %s." % [String(park["realm_name"]), String(court["realm_name"])], false)

	diplomatic_log.append({
		"seq": diplomatic_log.size() + 1,
		"tick": current_tick,
		"slot_id": slot_id,
		"park_id": park_id,
		"beast_id": beast_id,
		"court_id": court_id,
		"court_name": String(court["realm_name"]),
		"outcome": "alliance_boosted",
		"condition": "healthy",
		"standing_before_bp": prev_standing,
		"standing_after_bp": new_standing,
		"standing_delta_bp": new_standing - prev_standing,
		"charter_item_id": charter_item_id,
	})

	current_tick += 360
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	return {
		"ok": true,
		"event_code": "royal_diplomatic_beast_gifted",
		"beast_id": beast_id,
		"court_id": court_id,
		"sovereign_name": String(court["sovereign_name"]),
		"realm_name": String(court["realm_name"]),
		"charter_item_id": charter_item_id,
		"charter_title": charter_title,
		"standing_before_bp": prev_standing,
		"standing_after_bp": new_standing,
		"standing_delta_bp": new_standing - prev_standing,
		"trade_privilege_unlocked": true,
		"trade_tariff_discount_bp": DIPLOMATIC_TRADE_DISCOUNT_BP,
		"counter_gift_cp": DIPLOMATIC_COUNTER_GIFT_CP,
		"dynasty_linked": dynasty_linked,
		"dynasty_sovereign_standing_bp": dyn_sov_standing_after,
		"notices": {"deed": r_deed, "feast": r_feast},
	}


# ==============================================================================
# Command 5: `menagerie_resolve_escape` (Iron Lock Failure -> Rampage -> Herbal Live Recapture vs Cull!)
# ==============================================================================

func _trigger_beast_escape_rampage(slot_id: int, park: Dictionary, beast: Dictionary) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var cseq := next_crisis_seq
	next_crisis_seq += 1
	var cid := _alloc_id64(CRISIS_ID_TAG, slot_id * 13 + cseq, cseq)

	beast["status"] = "escaped_rampage"
	park["active_escapes"] = int(park["active_escapes"]) + 1
	park["escapes_triggered"] = int(park["escapes_triggered"]) + 1
	park["exhibition_open"] = false
	park["market_disruption_bp"] = mini(BPS_SCALE, int(park["market_disruption_bp"]) + ESCAPE_MARKET_DISRUPTION_BP)
	sl["escapes_triggered"] = int(sl["escapes_triggered"]) + 1

	var alarm_text := "BEAST ESCAPED RAMPAGE! Rusted iron cage lock (%d bp < 2500 bp) broke at %s — %s loose in %s! Citywide market panic!" % [
		int(beast["lock_integrity_bp"]), String(park["park_name"]), String(beast["beast_name"]), String(park["settlement_name"])
	]
	var r_raid := _emit_notice_event(slot_id, "MonsterRaid", int(park["settlement_id"]), alarm_text, true)
	var r_bounty := _emit_notice_event(slot_id, "BountyPosted", int(park["settlement_id"]), alarm_text, false)

	var crec := {
		"crisis_id": cid,
		"event_code": "beast_escaped_rampage",
		"slot_id": slot_id,
		"park_id": int(park["park_id"]),
		"beast_id": int(beast["beast_id"]),
		"species_id": String(beast["species_id"]),
		"beast_name": String(beast["beast_name"]),
		"lock_integrity_bp": int(beast["lock_integrity_bp"]),
		"market_disruption_bp": int(park["market_disruption_bp"]),
		"resolved": false,
		"resolution_mode": "",
		"tick": current_tick,
		"notices": {"raid": r_raid, "bounty": r_bounty},
	}
	crises[cid] = crec
	crisis_log.append(crec.duplicate(true))
	return crec.duplicate(true)


func _cmd_resolve_escape(
	slot_id: int,
	park_id: int,
	beast_id: int,
	resolution_mode: String,
	args: Dictionary
) -> Dictionary:
	if not parks.has(park_id):
		return {"ok": false, "error": "unknown_park"}
	var park: Dictionary = parks[park_id]
	if int(park["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_park_master"}
	if not beasts.has(beast_id):
		return {"ok": false, "error": "unknown_beast"}
	var beast: Dictionary = beasts[beast_id]
	if int(beast["park_id"]) != park_id or int(beast["owner_slot"]) != slot_id:
		return {"ok": false, "error": "beast_not_in_slot_park"}
	if String(beast["status"]) != "escaped_rampage":
		return {"ok": false, "error": "beast_not_escaped"}

	var sl: Dictionary = slots[slot_id]
	var mode := resolution_mode.strip_edges().to_lower()
	var active_crisis_id := 0
	for cid: int in _sorted_int_keys(crises):
		var cr: Dictionary = crises[cid]
		if int(cr["beast_id"]) == beast_id and not bool(cr["resolved"]):
			active_crisis_id = cid
			break

	match mode:
		"herbal_sedative_recapture":
			if int(park["treasury_cp"]) + int(sl["coin_cp"]) < SEDATIVE_RECAPTURE_FEE_CP:
				return {"ok": false, "error": "insufficient_funds_for_recapture"}
			_spend_park_or_slot_cp(slot_id, park, SEDATIVE_RECAPTURE_FEE_CP, "upkeep")
			var sedative_herb := String(args.get("sedative_herb", "marsh_nightshade"))
			var herb_linked := herbalism_sim != null and HerbalismSim.FLORA_CATALOG.has(sedative_herb)

			beast["status"] = "contained"
			beast["lock_integrity_bp"] = 9000
			park["active_escapes"] = maxi(0, int(park["active_escapes"]) - 1)
			park["live_recaptures"] = int(park["live_recaptures"]) + 1
			if int(park["active_escapes"]) == 0:
				park["market_disruption_bp"] = 0
			sl["live_recaptures"] = int(sl["live_recaptures"]) + 1
			if active_crisis_id != 0:
				(crises[active_crisis_id] as Dictionary)["resolved"] = true
				(crises[active_crisis_id] as Dictionary)["resolution_mode"] = mode

			var r_rec := _emit_notice_deed(slot_id, "Rescue", int(park["settlement_id"]),
				"LIVE RECAPTURE! Keepers tranquilized %s using %s herbal sedative darts — returned unharmed (0 loss) & iron locks reinforced!" % [
					String(beast["beast_name"]), sedative_herb
				])
			return {
				"ok": true,
				"event_code": "herbal_sedative_live_recapture",
				"beast_id": beast_id,
				"alive": true,
				"beast_loss": 0,
				"lock_integrity_bp": int(beast["lock_integrity_bp"]),
				"market_disruption_bp": int(park["market_disruption_bp"]),
				"sedative_herb": sedative_herb,
				"herbalism_linked": herb_linked,
				"cost_cp": SEDATIVE_RECAPTURE_FEE_CP,
				"notice": r_rec,
			}

		"lethal_guard_cull":
			var indemnity := mini(LETHAL_CULL_INDEMNITY_CP, int(park["treasury_cp"]) + int(sl["coin_cp"]))
			if indemnity > 0:
				_spend_park_or_slot_cp(slot_id, park, indemnity, "fine")
			beast["alive"] = false
			beast["health_bp"] = 0
			beast["status"] = "culled_in_rampage"
			park["active_escapes"] = maxi(0, int(park["active_escapes"]) - 1)
			park["lethal_culls"] = int(park["lethal_culls"]) + 1
			park["prestige_bp"] = maxi(0, int(park["prestige_bp"]) - LETHAL_CULL_PRESTIGE_LOSS_BP)
			if int(park["active_escapes"]) == 0:
				park["market_disruption_bp"] = 0
			sl["lethal_culls"] = int(sl["lethal_culls"]) + 1
			sl["prestige_bp"] = maxi(0, int(sl["prestige_bp"]) - LETHAL_CULL_PRESTIGE_LOSS_BP)
			if active_crisis_id != 0:
				(crises[active_crisis_id] as Dictionary)["resolved"] = true
				(crises[active_crisis_id] as Dictionary)["resolution_mode"] = mode

			var r_kill := _emit_notice_deed(slot_id, "Kill", int(park["settlement_id"]),
				"LETHAL GUARD CULL: City watch slew escaped %s during rampage (-%d bp prestige, %d cp indemnity)." % [
					String(beast["beast_name"]), LETHAL_CULL_PRESTIGE_LOSS_BP, indemnity
				])
			return {
				"ok": true,
				"event_code": "lethal_guard_cull",
				"beast_id": beast_id,
				"alive": false,
				"beast_loss": 1,
				"prestige_loss_bp": LETHAL_CULL_PRESTIGE_LOSS_BP,
				"indemnity_cp": indemnity,
				"market_disruption_bp": int(park["market_disruption_bp"]),
				"notice": r_kill,
			}

		_:
			return {"ok": false, "error": "invalid_resolution_mode:%s" % mode}


# ==============================================================================
# Internal Copper, Tolls, ItemLedger & NoticeFeed Helpers
# ==============================================================================

func _spend_park_or_slot_cp(slot_id: int, park: Dictionary, amount_cp: int, bucket: String) -> void:
	if amount_cp <= 0:
		return
	var sl: Dictionary = slots[slot_id]
	var from_park := mini(int(park["treasury_cp"]), amount_cp)
	var from_slot := amount_cp - from_park
	park["treasury_cp"] = int(park["treasury_cp"]) - from_park
	if from_slot > 0:
		sl["coin_cp"] = int(sl["coin_cp"]) - from_slot
		_sync_ledger_coin_delta(slot_id, -from_slot)
	match bucket:
		"expedition":
			total_expedition_fees_cp += amount_cp
		"fine":
			total_crisis_fines_cp += amount_cp
		_:
			total_upkeep_sink_cp += amount_cp


func _collect_park_exhibition_tolls(slot_id: int, park: Dictionary) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var tolls_cp := 0
	var healthy_count := 0
	for bid_v in (park["beast_ids"] as Array):
		var bid := int(bid_v)
		if not beasts.has(bid):
			continue
		var b: Dictionary = beasts[bid]
		if bool(b["alive"]) and String(b["status"]) == "contained" and String(b["condition"]) == "healthy":
			var sp: Dictionary = EXOTIC_SPECIES[String(b["species_id"])]
			tolls_cp += int(sp["exhibition_toll_cp"])
			healthy_count += 1
	if tolls_cp > 0:
		park["treasury_cp"] = int(park["treasury_cp"]) + tolls_cp
		park["tolls_collected_cp"] = int(park["tolls_collected_cp"]) + tolls_cp
		sl["exhibition_tolls_earned_cp"] = int(sl["exhibition_tolls_earned_cp"]) + tolls_cp
		total_exhibition_tolls_cp += tolls_cp
	return {"tolls_cp": tolls_cp, "healthy_count": healthy_count}


func _mint_promoted_menagerie_charter(
	ledger: ItemLedger,
	slot_id: int,
	disp_name: String,
	row: Dictionary,
	promotion_reason: String,
	origin_place: String
) -> int:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = ledger.slot_state(slot_id)
	var item_id := ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, "royal_diplomatic_beast_charter", full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": 0.4,
		"volume_l": 0.3,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": origin_place,
	})
	item.promote(promotion_reason, tick_now, current_year, int(sl["person_id"]), String(sl["display_name"]), origin_place)
	(ldst["items"] as Dictionary)[item_id] = item
	ledger._track_promotion(ldst, item_id)
	ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(slot_id: int, delta_cp: int) -> void:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return
	var lst := item_ledger.slot_state(slot_id)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, immediate_toast: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x6A << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 8) * 1000,
		"importance": 0.94,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_deed(slot_id, deed_kind, {
		"event_id": (0x6B << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 8) * 1000,
		"importance": 0.88,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var parks_out: Array = []
	for pid: int in _sorted_int_keys(parks):
		parks_out.append((parks[pid] as Dictionary).duplicate(true))

	var courts_out: Array = []
	for cid: int in _sorted_int_keys(foreign_courts):
		courts_out.append((foreign_courts[cid] as Dictionary).duplicate(true))

	var beasts_out: Array = []
	for bid: int in _sorted_int_keys(beasts):
		beasts_out.append((beasts[bid] as Dictionary).duplicate(true))

	var charters_out: Array = []
	for chid: int in _sorted_int_keys(charters):
		charters_out.append((charters[chid] as Dictionary).duplicate(true))

	var crises_out: Array = []
	for crid: int in _sorted_int_keys(crises):
		crises_out.append((crises[crid] as Dictionary).duplicate(true))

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
		"next_park_seq": next_park_seq,
		"next_beast_seq": next_beast_seq,
		"next_court_seq": next_court_seq,
		"next_charter_seq": next_charter_seq,
		"next_crisis_seq": next_crisis_seq,
		"notice_seq": _notice_seq,
		"total_exhibition_tolls_cp": total_exhibition_tolls_cp,
		"total_counter_gifts_cp": total_counter_gifts_cp,
		"total_crown_stipends_cp": total_crown_stipends_cp,
		"total_expedition_fees_cp": total_expedition_fees_cp,
		"total_upkeep_sink_cp": total_upkeep_sink_cp,
		"total_crisis_fines_cp": total_crisis_fines_cp,
		"realms": realms_out,
		"parks": parks_out,
		"park_order": park_order.duplicate(),
		"foreign_courts": courts_out,
		"court_order": court_order.duplicate(),
		"beasts": beasts_out,
		"charters": charters_out,
		"crises": crises_out,
		"slots": slots_out,
		"thermal_log": thermal_log.duplicate(true),
		"diplomatic_log": diplomatic_log.duplicate(true),
		"crisis_log": crisis_log.duplicate(true),
		"poaching_audit_log": poaching_audit_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_menagerie_format"}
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

	if not (d.get("parks") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_parks: Dictionary = {}
	for pv in (d["parks"] as Array):
		if not (pv is Dictionary):
			return {"ok": false, "error": "invalid_park_row"}
		var pd: Dictionary = (pv as Dictionary).duplicate(true)
		new_parks[int(pd["park_id"])] = pd

	var new_porder: Array[int] = []
	for ov in (d.get("park_order", []) as Array):
		new_porder.append(int(ov))

	var new_courts: Dictionary = {}
	for cv in (d.get("foreign_courts", []) as Array):
		if cv is Dictionary:
			var cd: Dictionary = (cv as Dictionary).duplicate(true)
			new_courts[int(cd["court_id"])] = cd

	var new_corder: Array[int] = []
	for ov in (d.get("court_order", []) as Array):
		new_corder.append(int(ov))

	var new_beasts: Dictionary = {}
	for bv in (d.get("beasts", []) as Array):
		if bv is Dictionary:
			var bd: Dictionary = (bv as Dictionary).duplicate(true)
			new_beasts[int(bd["beast_id"])] = bd

	var new_charters: Dictionary = {}
	for chv in (d.get("charters", []) as Array):
		if chv is Dictionary:
			var chd: Dictionary = (chv as Dictionary).duplicate(true)
			new_charters[int(chd["charter_rec_id"])] = chd

	var new_crises: Dictionary = {}
	for crv in (d.get("crises", []) as Array):
		if crv is Dictionary:
			var crd: Dictionary = (crv as Dictionary).duplicate(true)
			new_crises[int(crd["crisis_id"])] = crd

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
	current_year = maxi(1, int(d.get("current_year", 114)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_park_seq = maxi(1, int(d.get("next_park_seq", 1)))
	next_beast_seq = maxi(1, int(d.get("next_beast_seq", 1)))
	next_court_seq = maxi(1, int(d.get("next_court_seq", 1)))
	next_charter_seq = maxi(1, int(d.get("next_charter_seq", 1)))
	next_crisis_seq = maxi(1, int(d.get("next_crisis_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_exhibition_tolls_cp = int(d.get("total_exhibition_tolls_cp", 0))
	total_counter_gifts_cp = int(d.get("total_counter_gifts_cp", 0))
	total_crown_stipends_cp = int(d.get("total_crown_stipends_cp", 0))
	total_expedition_fees_cp = int(d.get("total_expedition_fees_cp", 0))
	total_upkeep_sink_cp = int(d.get("total_upkeep_sink_cp", 0))
	total_crisis_fines_cp = int(d.get("total_crisis_fines_cp", 0))
	realms = new_realms
	parks = new_parks
	park_order = new_porder
	foreign_courts = new_courts
	court_order = new_corder
	beasts = new_beasts
	charters = new_charters
	crises = new_crises
	slots = new_slots
	thermal_log = _copy_dict_array(d.get("thermal_log", []))
	diplomatic_log = _copy_dict_array(d.get("diplomatic_log", []))
	crisis_log = _copy_dict_array(d.get("crisis_log", []))
	poaching_audit_log = _copy_dict_array(d.get("poaching_audit_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `RoyalMenagerieSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope.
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
		"game_build": "realmgdx-royal-menageries",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "royal_menagerie_state",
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


## Unpacks & restores a `RoyalMenagerieSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	var sim := RoyalMenagerieSim.new(wseed)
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
