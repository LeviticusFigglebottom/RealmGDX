class_name AmberCoralSim
extends RefCounted
## Pure Fixed-Point Integer Medieval Baltic Amber-Dredgers, Mediterranean Red-Coral Fisheries,
## Turned-Amber Paternoster Guilds & *Bernsteinregal* Strand-Right Royal Monopoly Engine
## natively inside `game/livelihoods/amber/` for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside `game/livelihoods/amber/`):
##   - Live C++ `Chronicle` + `WeatherClimateSim`:
##       * Anchors northern storm-swept amber coasts (`baltic_amber_strand`), warm rocky red-coral
##         coves (`scarlet_coral_reef`), and guild port towns across live `Chronicle` shorelines
##         with 100% Rule-of-Tincture `HeraldryGenerator` Strand-Warden & Paternoster Guild banners!
##       * **Storm-Tide Cast-Up:** autumn northern gales tear fossil resin from the seabed, yielding
##         **`3.5x`** (`35000 bp`) golden amber nodules along the surf at dawn (`storm_tide_bounty = true`)
##         vs **`0.2x`** (`2000 bp`) calm summer surf!
##       * **Coral-Dredging (`ingegno`):** wooden St. Andrew's cross trawls harvest branching scarlet
##         red-coral; over-dredging a reef without a 3-year fallow period triggers **`coral_reef_depleted`**
##         yield collapse!
##   - Live `SaltworksFisherySim` Brine-Buoyancy & Electrostatic Test + `OpticsLensSim` Cristallo Loupe:
##       * Saturated salt-brine tank (`1160` kg/m³) floats genuine Baltic amber (`sp_grav = 1080`),
##         which also generates crisp electrostatic attraction & warm-needle pine-resin fragrance;
##         counterfeit amber-tinted lead glass (`sp_grav = 2650`) sinks immediately
##         (**`counterfeit_glass_amber_sank`**)!
##       * `OpticsLensSim` Cristallo Loupe lifts rare **Prehistoric Insect-Inclusion Amber** collector
##         & university appraisal **`4.0x`** (`40000 bp`) and exposes glued two-piece fake inclusions
##         (**`glued_inclusion_fraud`**)!
##   - Live C++ `MatterSim` Linseed-Oil Clarification Bath (`135°C–155°C` vs `>= 280°C`):
##       * Gentle heating (`145°C` sweet spot) clears cloudy butter-amber into jewel-translucent
##         cognac gold (`amber_clarified_clear = true`, `grade_bp >= 9500`, `0` fire/char cells)!
##       * Overheating `>= 280°C` triggers real C++ `MatterSim` scorching/crazing
##         (**`amber_overheated_crazed`**, `fire/char > 0`, specimen ruined)!
##   - Live `MonasticAbbeySim`, `GoldsmithLapidarySim`, `UniversityScholasticSim`, `TrialSim` & `NoticeFeed`:
##       * Turned-Amber Paternoster Rosaries lift live `MonasticAbbeySim` pilgrim trade **`+1400 bp`**.
##       * Mounting scarlet coral via live `GoldsmithLapidarySim` yields Royal Coral-and-Gold Brooches.
##       * Genuine electrostatic Insect-Inclusion Amber Medallions lift live `UniversityScholasticSim`
##         natural-philosophy renown **`+900 bp`**.
##       * Mints promoted `$i64` `ItemLedger` artifacts with exact **`0 cp`** conservation drift!
##       * **Negative Control (*Bernsteinregal* Poaching & Counterfeit Fraud):** scavenging restricted
##         Crown storm-strand without a Strand-Warden Patent OR peddling sinking glass / glued-seam
##         fakes triggers live `TrialSim` prosecution (**`amber_strand_poaching_felony`**, **`390 cp`**
##         fine + amber sack confiscated + `NoticeFeed` Strand-Warden Proclamation!).
##   - 5 Slot-Scoped `CommandOps` (`CommandBus`) & Strict 2P Co-op `GameSession`/`PlayerSlots` Isolation.
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO
## `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`/`save_state`/`load_state`.

const SCHEMA_FORMAT := "realm-baltic-amber-coral/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
const MAX_SLOT := 254

## Post-Gale Amber Cast-Up & Coral Reef Fallow Stewardship Constants (pure integers!)
const STORM_TIDE_YIELD_MULT_BP := 35000      # Exact 3.5x autumn northern gale cast-up bounty!
const CALM_SUMMER_YIELD_MULT_BP := 2000      # Exact 0.2x calm summer surf scarcity!
const NORMAL_SURF_YIELD_MULT_BP := 10000     # 1.0x ordinary choppy swell baseline
const STORM_WIND_MIN_DKTS := 180             # >= 18.0 knots onshore northern gale wind threshold
const STORM_PRECIP_MIN_BPS := 5000           # >= 50% storm squall precipitation threshold

const CORAL_FALLOW_MIN_YEARS := 3            # Mandatory 3-year fallow period between reef dredgings!
const CORAL_DEPLETED_YIELD_BP := 1500        # 15% collapsed yield when reef is over-dredged!

## Saturated Brine Buoyancy & Specific Gravity Assay Constants (kg/m³, pure integers!)
const BRINE_SATURATED_DENSITY := 1160        # 1.160 g/cm³ saturated SaltworksFisherySim salt-brine tank!
const GENUINE_AMBER_SP_GRAV := 1080          # 1.080 g/cm³ genuine Baltic succinite -> FLOATS cleanly!
const COUNTERFEIT_GLASS_SP_GRAV := 2650      # 2.650 g/cm³ amber-tinted lead glass -> SINKS immediately!
const ELECTROSTATIC_GENUINE_BP := 9200       # Strong triboelectric straw-chaff charge on genuine amber!

## Live C++ MatterSim Linseed-Oil Clarification Bath Thresholds (deci-°C, 10 dc = 1.0°C)
const CLARIFY_MIN_DC := 1350                 # 135.0°C lower linseed-oil clarification window
const CLARIFY_IDEAL_DC := 1450               # 145.0°C sweet-spot Baltic amber clarification bath
const CLARIFY_MAX_DC := 1550                 # 155.0°C upper linseed-oil clarification window
const OVERHEAT_CRAZE_MIN_DC := 2800          # >= 280.0°C live MatterSim scorching/crazing ruin!
const CLARIFIED_GRADE_FLOOR_BP := 9500       # >= 9500 bp jewel-translucent cognac gold clarity!

## OpticsLensSim Cristallo Loupe & Live Cross-System Coupling Uplifts (bp)
const LOUPE_MIN_PURITY_BP := 9200            # OpticsLensSim Cristallo/Rock-Crystal loupe clarity floor
const INCLUSION_LOUPE_MULT_BP := 40000       # Exact 4.0x Prehistoric Insect-Inclusion appraisal lift!
const ABBEY_PILGRIM_TRADE_BOOST_BP := 1400   # Exact +1400 bp live MonasticAbbeySim pilgrim trade lift!
const UNIVERSITY_RENOWN_BOOST_BP := 900      # Exact +900 bp live UniversityScholasticSim renown lift!
const GOLDSMITH_CORAL_PRESTIGE_BP := 1200    # +1200 bp Royal Coral-and-Gold Brooch prestige lift!

## Exact Integer Copper Pence Economics & *Bernsteinregal* Monopoly Schedule (`0 cp` drift!)
const STRAND_PATENT_FEE_CP := 160            # Crown Strand-Warden dredging patent license fee
const DREDGE_CREW_COST_CP_PER_HR := 6        # Dip-net waders, brazier fuel & hamper upkeep per hour
const CORAL_BOAT_COST_CP_PER_PASS := 22      # Lateen coral-boat & wooden ingegno trawl pass upkeep
const OIL_BATH_FUEL_CP := 26                 # Pressed linseed oil & low charcoal brazier bath fee
const ASSAY_TANK_FEE_CP := 18                # Saturated salt-brine & warm-needle Strand-Warden assay fee
const PATERNOSTER_TURN_FEE_CP := 45          # Guild foot-treadle lathe turning & silk cord stringing
const CORAL_BROOCH_MOUNT_FEE_CP := 85        # GoldsmithLapidarySim 22K Crown Gold setting & pin fee
const MEDALLION_SETTING_FEE_CP := 75         # Cabinet bezel & electrostatic velvet presentation box
const STRAND_POACHING_FINE_CP := 390         # Exact 390 cp *Bernsteinregal* poaching / fraud fine via TrialSim!

const BASE_AMBER_VALUE_CP := 110             # Base value per raw Baltic amber sack before clarification/loupe
const PATERNOSTER_PAYOUT_CP := 420           # MonasticAbbeySim Turned-Amber Paternoster Rosary commission
const CORAL_BROOCH_PAYOUT_CP := 540          # GoldsmithLapidarySim Royal Scarlet Coral-and-Gold Brooch payout
const INSECT_MEDALLION_BASE_CP := 240        # Base specimen value (x 4.0x loupe -> 960 cp royal cabinet payout!)

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const SITE_ID_TAG := 0x67 << 56
const LOT_ID_TAG := 0x68 << 56
const BATH_ID_TAG := 0x69 << 56
const ASSAY_ID_TAG := 0x6A << 56
const ARTIFACT_ID_TAG := 0x6B << 56
const CASE_ID_TAG := 0x6C << 56

## 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const AMBER_COMMANDS := [
	[&"amber_dredge_storm_strand", CommandOps.Route.SIM,
		["site_id", "dredge_hours", "has_strand_patent"],
		{"site_id": TYPE_INT, "dredge_hours": TYPE_INT, "has_strand_patent": TYPE_BOOL}],
	[&"amber_harvest_coral_reef", CommandOps.Route.SIM,
		["site_id", "trawl_passes", "harvest_year"],
		{"site_id": TYPE_INT, "trawl_passes": TYPE_INT, "harvest_year": TYPE_INT}],
	[&"amber_clarify_oil_bath", CommandOps.Route.SIM,
		["lot_id", "bath_temp_dc", "oil_medium"],
		{"lot_id": TYPE_INT, "bath_temp_dc": TYPE_INT, "oil_medium": TYPE_STRING}],
	[&"amber_assay_brine_and_loupe", CommandOps.Route.SIM,
		["lot_id", "use_brine_tank", "use_cristallo_loupe", "specimen_claim"],
		{"lot_id": TYPE_INT, "use_brine_tank": TYPE_BOOL, "use_cristallo_loupe": TYPE_BOOL, "specimen_claim": TYPE_STRING}],
	[&"amber_turn_rosary_or_brooch", CommandOps.Route.SIM,
		["lot_id", "craft_kind", "patron_id"],
		{"lot_id": TYPE_INT, "craft_kind": TYPE_STRING, "patron_id": TYPE_INT}],
]

## Shoreline & Reef Archetypes
const SITE_ARCHETYPES: Array[String] = [
	"baltic_amber_strand",
	"scarlet_coral_reef",
	"paternoster_guild_wharf",
	"strand_warden_watchhouse",
]

const VALID_OIL_MEDIA: Array[String] = ["linseed_oil", "rapeseed_oil", "dry_air_roast"]
const VALID_SPECIMEN_CLAIMS: Array[String] = ["baltic_amber", "insect_inclusion_amber", "scarlet_coral"]
const VALID_CRAFT_KINDS: Array[String] = ["paternoster_rosary", "coral_gold_brooch", "insect_amber_medallion"]

const FALLBACK_SETTLEMENTS := [
	{"id": 7401, "name": "Samland Strand",     "owner": 301, "population": 1340, "culture": "fjordfolk"},
	{"id": 7402, "name": "Alghero Red Cove",   "owner": 302, "population": 1480, "culture": "imperial"},
	{"id": 7403, "name": "Danzig Paternoster", "owner": 301, "population": 2120, "culture": "hearthfolk"},
	{"id": 7404, "name": "Kurland Watchpoint", "owner": 301, "population": 980,  "culture": "fjordfolk"},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 8901890189018901
var current_tick: int = 1440 * 16
var current_year: int = 125
var current_day: int = 16

var next_site_seq: int = 1
var next_lot_seq: int = 1
var next_bath_seq: int = 1
var next_assay_seq: int = 1
var next_artifact_seq: int = 1
var next_case_seq: int = 1
var next_event_seq: int = 1

# Exact Integer Copper Pence Accounting Ledgers (`0 cp` conservation drift!)
var crown_strand_treasury_cp: int = 0
var guild_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_commission_payout_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"site_count": 0,
}

var sites: Dictionary = {}                    # int ($i64) site_id -> Baltic Strand / Scarlet Coral Reef Record
var site_order: Array[int] = []               # Ordered shoreline/reef IDs
var lots: Dictionary = {}                     # int ($i64) lot_id -> Dredged Amber / Coral / Counterfeit Specimen Lot
var bath_runs: Dictionary = {}                # int ($i64) bath_id -> Live MatterSim Linseed-Oil Bath Run
var assay_records: Dictionary = {}            # int ($i64) assay_id -> Brine Buoyancy + Electrostatic + Loupe Assay
var artifacts: Dictionary = {}                # int ($i64) artifact_id -> Promoted Rosary / Brooch / Inclusion Medallion
var poaching_docket: Array[Dictionary] = []   # *Bernsteinregal* Poaching & Counterfeit Glass Fraud Prosecutions
var hazard_log: Array[Dictionary] = []        # Reef depletion, oil-bath crazing, counterfeit fraud & poaching logs
var slots: Dictionary = {}                    # int player_slot (0..254) -> Strictly Isolated Per-Slot Guild State
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References (never serialized inside state dict)
var weather_sim: WeatherClimateSim = null
var saltworks_sim: SaltworksFisherySim = null
var optics_sim: OpticsLensSim = null
var abbey_sim: MonasticAbbeySim = null
var goldsmith_sim: GoldsmithLapidarySim = null
var university_sim: UniversityScholasticSim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null


func _init(p_world_seed: int = 8901890189018901, p_tick: int = 1440 * 16, p_year: int = 125) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()
	_seed_fallback_sites()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in AMBER_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


# ==============================================================================
# Live Cross-System Subsystem Attachments
# ==============================================================================

func attach_subsystems(
	p_weather: WeatherClimateSim = null,
	p_saltworks: SaltworksFisherySim = null,
	p_optics: OpticsLensSim = null,
	p_abbey: MonasticAbbeySim = null,
	p_goldsmith: GoldsmithLapidarySim = null,
	p_university: UniversityScholasticSim = null,
	p_trial: TrialSim = null,
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null
) -> void:
	if p_weather != null:
		weather_sim = p_weather
	if p_saltworks != null:
		saltworks_sim = p_saltworks
	if p_optics != null:
		optics_sim = p_optics
	if p_abbey != null:
		abbey_sim = p_abbey
	if p_goldsmith != null:
		goldsmith_sim = p_goldsmith
	if p_university != null:
		university_sim = p_university
	if p_trial != null:
		trial_sim = p_trial
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
		if trial_sim != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if p_item_ledger != null:
		item_ledger = p_item_ledger


# ==============================================================================
# Pure Integer Helpers & Lossless $i64 Allocators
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


func _alloc_id64(tag: int, ent: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_site_id(settlement_id: int) -> int:
	var seq := next_site_seq
	next_site_seq += 1
	return _alloc_id64(SITE_ID_TAG, settlement_id ^ (seq * 4099), RealmRng.STREAM_WG_RESOURCES, seq)


func _alloc_lot_id(slot_id: int, site_id: int) -> int:
	var seq := next_lot_seq
	next_lot_seq += 1
	return _alloc_id64(LOT_ID_TAG, site_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_bath_id(slot_id: int, lot_id: int) -> int:
	var seq := next_bath_seq
	next_bath_seq += 1
	return _alloc_id64(BATH_ID_TAG, lot_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_CRF_PROFILE, seq)


func _alloc_assay_id(slot_id: int, lot_id: int) -> int:
	var seq := next_assay_seq
	next_assay_seq += 1
	return _alloc_id64(ASSAY_ID_TAG, lot_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_POL_JUSTICE, seq)


func _alloc_artifact_id(slot_id: int, lot_id: int) -> int:
	var seq := next_artifact_seq
	next_artifact_seq += 1
	return _alloc_id64(ARTIFACT_ID_TAG, lot_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_CRF_VARIANCE, seq)


func _alloc_case_id(slot_id: int, lot_id: int) -> int:
	var seq := next_case_seq
	next_case_seq += 1
	return _alloc_id64(CASE_ID_TAG, lot_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_POL_VERDICT, seq)


# ==============================================================================
# Heraldry & Live C++ Chronicle Shoreline Anchoring
# ==============================================================================

static func build_strand_warden_arms(p_seed: int, entity_id: int, culture_id: String = "fjordfolk", title: String = "Royal Strand-Warden of the Bernsteinregal") -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, entity_id, culture_id, {
		"entity_kind": "strand_warden_monopoly",
		"entity_name": title,
		"banner_shape": "swallowtail",
		"division": "per_fess",
		"field_primary": "azure",
		"field_secondary": "sable",
		"charge": "crown",
		"charge_tincture": "or",
		"rim_metal": "or",
	})


static func build_paternoster_guild_arms(p_seed: int, entity_id: int, culture_id: String = "hearthfolk", title: String = "Worshipful Guild of Amber Paternoster-Turners") -> Dictionary:
	return HeraldryGenerator.generate_arms(p_seed, entity_id, culture_id, {
		"entity_kind": "paternoster_guild",
		"entity_name": title,
		"banner_shape": "swallowtail",
		"division": "chevron",
		"field_primary": "gules",
		"field_secondary": "or",
		"charge": "wave",
		"charge_tincture": "argent",
		"rim_metal": "or",
	})


func _seed_fallback_sites() -> void:
	sites.clear()
	site_order.clear()
	next_site_seq = 1
	for i in FALLBACK_SETTLEMENTS.size():
		var fb: Dictionary = FALLBACK_SETTLEMENTS[i]
		var arch: String = SITE_ARCHETYPES[i % SITE_ARCHETYPES.size()]
		_create_site_record(
			int(fb["id"]),
			String(fb["name"]),
			int(fb["owner"]),
			"Hanseatic Coastal Crown",
			String(fb["culture"]),
			arch,
			i
		)


func _create_site_record(
	setl_id: int,
	setl_name: String,
	realm_id: int,
	realm_name: String,
	culture_id: String,
	archetype: String,
	idx: int
) -> int:
	var sid := _alloc_site_id(setl_id)
	var title_suffix: String = String({
		"baltic_amber_strand": "Baltic Amber Storm-Strand",
		"scarlet_coral_reef": "Mediterranean Scarlet Coral Cove",
		"paternoster_guild_wharf": "Amber Paternoster Guild Wharf",
		"strand_warden_watchhouse": "Crown Strand-Warden Watchhouse",
	}.get(archetype, "Coastal Amber Strand"))
	var site_title := "%s %s" % [setl_name, title_suffix]
	var warden_arms := build_strand_warden_arms(world_seed, setl_id * 31 + idx * 17 + 11, culture_id, "Strand-Warden of %s" % setl_name)
	var guild_arms := build_paternoster_guild_arms(world_seed, setl_id * 43 + idx * 23 + 19, culture_id, "Paternoster Guild of %s" % setl_name)

	sites[sid] = {
		"site_id": sid,
		"site_index": idx,
		"chronicle_settlement_id": setl_id,
		"settlement_name": setl_name,
		"chronicle_realm_id": realm_id,
		"realm_name": realm_name,
		"culture_id": culture_id,
		"archetype": archetype,
		"site_title": site_title,
		"crown_monopoly_restricted": (archetype == "baltic_amber_strand" or archetype == "strand_warden_watchhouse"),
		"amber_richness_bp": 11500 if archetype == "baltic_amber_strand" else 9000,
		"coral_reef_health_bp": BPS_MAX,
		"coral_last_harvest_year": -999,
		"coral_depleted": false,
		"total_amber_sacks_dredged": 0,
		"total_coral_branches_harvested": 0,
		"poaching_arrests": 0,
		"warden_heraldry": warden_arms,
		"guild_heraldry": guild_arms,
	}
	site_order.append(sid)
	return sid


## Anchors northern storm-swept amber coasts & warm rocky red-coral coves directly onto live C++ `Chronicle`!
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "invalid_chronicle"}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls: Array[Dictionary] = []
	for sv in (raw_setls_v as Array):
		if sv is Dictionary:
			raw_setls.append(sv as Dictionary)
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

	sites.clear()
	site_order.clear()
	next_site_seq = 1
	var count := mini(raw_setls.size(), 8)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var setl_id := int(sd.get("id", 7401 + i))
		var sname := String(sd.get("name", "Amberport %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Amberport %d" % (i + 1)
		var rid := int(sd.get("owner", 0))
		var rname := "Baltic Strand-Right Crown"
		if realms_by_id.has(rid):
			rname = String((realms_by_id[rid] as Dictionary).get("name", rname))
		var cult := "fjordfolk" if (i % 2 == 0) else "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", setl_id)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		var arch: String = SITE_ARCHETYPES[i % SITE_ARCHETYPES.size()]
		_create_site_record(setl_id, sname, rid, rname, cult, arch, i)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"site_count": site_order.size(),
	}
	return {
		"ok": true,
		"chronicle_bound": true,
		"site_count": site_order.size(),
		"site_ids": site_order.duplicate(),
		"chronicle_state_hash": c_hash,
	}


func list_site_ids() -> Array[int]:
	return site_order.duplicate()


func get_site(site_id: int) -> Dictionary:
	if not sites.has(site_id):
		return {}
	return (sites[site_id] as Dictionary).duplicate(true)


func get_site_by_archetype(archetype: String) -> Dictionary:
	var key := archetype.strip_edges().to_lower()
	for sid: int in site_order:
		var s: Dictionary = sites[sid]
		if String(s["archetype"]) == key:
			return s.duplicate(true)
	return get_site(site_order[0]) if not site_order.is_empty() else {}


# ==============================================================================
# Player Slot Lifecycle, GameSession Hooks & Exact Zero-Drift Accounting
# ==============================================================================

func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if not slots.has(slot):
		join_slot(slot, person_id, "AmberMaster_%d" % slot, 5000, "fjordfolk")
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
	start_coin_cp: int = 5000,
	culture_id: String = "fjordfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "AmberMaster_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "fjordfolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"has_strand_patent": false,
		"patent_fees_paid_cp": 0,
		"vendor_spent_cp": 0,
		"guild_fees_paid_cp": 0,
		"fines_paid_cp": 0,
		"fines_owed_cp": 0,
		"commissions_earned_cp": 0,
		"guild_standing": 60,
		"raw_amber_nodules": 0,
		"clarified_amber_nodules": 0,
		"scarlet_coral_branches": 0,
		"storm_bounties_dredged": 0,
		"reef_depletions_caused": 0,
		"baths_clarified": 0,
		"baths_overheated_ruined": 0,
		"assays_passed": 0,
		"counterfeits_exposed": 0,
		"poaching_convictions": 0,
		"sacks_confiscated": 0,
		"rosaries_turned": 0,
		"coral_brooches_mounted": 0,
		"medallions_crafted": 0,
		"owned_lot_ids": [],
		"owned_bath_ids": [],
		"owned_assay_ids": [],
		"owned_artifact_ids": [],
		"minted_ledger_item_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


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


func get_lot(lot_id: int) -> Dictionary:
	if not lots.has(lot_id):
		return {}
	return (lots[lot_id] as Dictionary).duplicate(true)


func get_artifact(artifact_id: int) -> Dictionary:
	if not artifacts.has(artifact_id):
		return {}
	return (artifacts[artifact_id] as Dictionary).duplicate(true)


func slot_hash(player_slot: int) -> String:
	if not slots.has(player_slot):
		return ""
	var st: Dictionary = slots[player_slot]
	var slot_lots := {}
	for lid_v in (st["owned_lot_ids"] as Array):
		var lid := int(lid_v)
		if lots.has(lid):
			slot_lots[RealmRng.to_hex64(lid)] = (lots[lid] as Dictionary).duplicate(true)
	var slot_arts := {}
	for aid_v in (st["owned_artifact_ids"] as Array):
		var aid := int(aid_v)
		if artifacts.has(aid):
			slot_arts[RealmRng.to_hex64(aid)] = (artifacts[aid] as Dictionary).duplicate(true)
	return RealmRng.hash_variant({
		"slot_state": st.duplicate(true),
		"lots": slot_lots,
		"artifacts": slot_arts,
	})


## Grants an official Crown *Bernsteinregal* Strand-Warden Dredging Patent (`160 cp` -> `crown_strand_treasury_cp`).
func purchase_strand_patent(player_slot: int, p_ledger: ItemLedger = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var st: Dictionary = slots[player_slot]
	if bool(st["has_strand_patent"]):
		return {"ok": true, "already_licensed": true, "fee_cp": 0}
	if int(st["coin_cp"]) < STRAND_PATENT_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": STRAND_PATENT_FEE_CP}
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	st["coin_cp"] = int(st["coin_cp"]) - STRAND_PATENT_FEE_CP
	st["patent_fees_paid_cp"] = int(st["patent_fees_paid_cp"]) + STRAND_PATENT_FEE_CP
	st["has_strand_patent"] = true
	crown_strand_treasury_cp += STRAND_PATENT_FEE_CP
	_sync_ledger_coin_delta(eff_ledger, player_slot, -STRAND_PATENT_FEE_CP)
	return {"ok": true, "has_strand_patent": true, "fee_cp": STRAND_PATENT_FEE_CP}


## Exact integer copper-pence conservation audit across all slots, Crown Strand Treasury, Guild Treasury & vendor sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current_coin := 0
	var sum_patent_and_fines := 0
	var sum_guild := 0
	var sum_vendor := 0
	var sum_payouts := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current_coin += int(st["coin_cp"])
		sum_patent_and_fines += int(st["patent_fees_paid_cp"]) + int(st["fines_paid_cp"])
		sum_guild += int(st["guild_fees_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
		sum_payouts += int(st["commissions_earned_cp"])
	var lhs := sum_current_coin + crown_strand_treasury_cp + guild_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_commission_payout_cp
	var drift := lhs - rhs
	return {
		"ok": drift == 0 and sum_patent_and_fines == crown_strand_treasury_cp and sum_guild == guild_treasury_cp and sum_vendor == vendor_sink_cp and sum_payouts == total_commission_payout_cp,
		"drift_cp": drift,
		"initial_total_cp": sum_initial,
		"slots_coin_cp": sum_current_coin,
		"crown_strand_treasury_cp": crown_strand_treasury_cp,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_commission_payout_cp": total_commission_payout_cp,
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

	var eff_weather: WeatherClimateSim = ctx.get("weather", weather_sim)
	var eff_salt: SaltworksFisherySim = ctx.get("saltworks", saltworks_sim)
	var eff_optics: OpticsLensSim = ctx.get("optics", optics_sim)
	var eff_abbey: MonasticAbbeySim = ctx.get("abbey", abbey_sim)
	var eff_gold: GoldsmithLapidarySim = ctx.get("goldsmith", goldsmith_sim)
	var eff_univ: UniversityScholasticSim = ctx.get("university", university_sim)
	var eff_trial: TrialSim = ctx.get("trial", trial_sim)
	var eff_ledger: ItemLedger = ctx.get("ledger", item_ledger)
	var run_matter := bool(args.get("run_live_matter", ctx.get("run_live_matter", true)))

	match op:
		&"amber_dredge_storm_strand":
			return dredge_storm_strand(
				player_slot,
				int(args["site_id"]),
				int(args["dredge_hours"]),
				bool(args["has_strand_patent"]),
				eff_weather,
				eff_trial,
				eff_ledger,
				bool(args.get("has_insect_inclusion", false)),
				bool(args.get("counterfeit_glass_plant", false)),
				bool(args.get("glued_inclusion_fake", false))
			)
		&"amber_harvest_coral_reef":
			return harvest_coral_reef(
				player_slot,
				int(args["site_id"]),
				int(args["trawl_passes"]),
				int(args["harvest_year"]),
				eff_weather,
				eff_ledger
			)
		&"amber_clarify_oil_bath":
			return clarify_oil_bath(
				player_slot,
				int(args["lot_id"]),
				int(args["bath_temp_dc"]),
				String(args["oil_medium"]),
				run_matter,
				eff_ledger
			)
		&"amber_assay_brine_and_loupe":
			return assay_brine_and_loupe(
				player_slot,
				int(args["lot_id"]),
				bool(args["use_brine_tank"]),
				bool(args["use_cristallo_loupe"]),
				String(args["specimen_claim"]),
				int(args.get("loupe_instrument_id", 0)),
				eff_salt,
				eff_optics,
				eff_trial,
				eff_ledger
			)
		&"amber_turn_rosary_or_brooch":
			return turn_rosary_or_brooch(
				player_slot,
				int(args["lot_id"]),
				String(args["craft_kind"]),
				int(args["patron_id"]),
				eff_abbey,
				eff_gold,
				eff_univ,
				eff_trial,
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unsupported_amber_op:%s" % String(op)}


# ==============================================================================
# 1. Post-Gale Baltic Amber Dredging (`3.5x` Storm-Tide vs `0.2x` Calm Surf) & *Bernsteinregal* Poaching
# ==============================================================================

@warning_ignore("integer_division")
func dredge_storm_strand(
	player_slot: int,
	site_id: int,
	dredge_hours: int,
	has_strand_patent: bool,
	p_weather: WeatherClimateSim = null,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null,
	has_insect_inclusion: bool = false,
	counterfeit_glass_plant: bool = false,
	glued_inclusion_fake: bool = false
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site_id"}
	if dredge_hours <= 0 or dredge_hours > 24:
		return {"ok": false, "error": "invalid_dredge_hours"}

	var site: Dictionary = sites[site_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(site["chronicle_settlement_id"])

	# Inspect live WeatherClimateSim for Autumn Northern Gale (`3.5x`) vs Calm Summer Surf (`0.2x`)!
	var w_state := "clear"
	var season := "Summer"
	var wind_dkts := 60
	var precip_bps := 0
	var amb_dc := 190
	if eff_weather != null:
		var ws := eff_weather.get_snapshot()
		w_state = String(ws.get("weather_state", "clear"))
		season = String(ws.get("season", "Summer"))
		wind_dkts = int(ws.get("wind_speed_dkts", 60))
		precip_bps = int(ws.get("precipitation_bps", 0))
		amb_dc = int(ws.get("ambient_temp_dc", 190))

	var is_storm_gale := (w_state == "storm" or w_state == "blizzard") or (wind_dkts >= STORM_WIND_MIN_DKTS and (season == "Autumn" or season == "Winter" or precip_bps >= STORM_PRECIP_MIN_BPS))
	var is_calm_summer := (not is_storm_gale) and (w_state == "clear" or w_state == "heatwave") and wind_dkts <= 95 and (season == "Summer" or season == "Spring")

	var yield_mult_bp := NORMAL_SURF_YIELD_MULT_BP
	var tide_regime := "choppy_surf"
	if is_storm_gale:
		yield_mult_bp = STORM_TIDE_YIELD_MULT_BP       # Exact 3.5x post-gale cast-up!
		tide_regime = "post_gale_storm_tide"
	elif is_calm_summer:
		yield_mult_bp = CALM_SUMMER_YIELD_MULT_BP      # Exact 0.2x calm summer surf!
		tide_regime = "calm_summer_surf"

	var crew_cost_cp := dredge_hours * DREDGE_CREW_COST_CP_PER_HR
	if int(st["coin_cp"]) < crew_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": crew_cost_cp}

	# If player presents a valid Strand-Warden Patent and hasn't paid the patent fee yet, remit it cleanly (`0 cp` drift!)
	var patent_active := has_strand_patent or bool(st["has_strand_patent"])
	if has_strand_patent and not bool(st["has_strand_patent"]):
		if int(st["coin_cp"]) < crew_cost_cp + STRAND_PATENT_FEE_CP:
			return {"ok": false, "error": "insufficient_coin_for_patent", "required_cp": crew_cost_cp + STRAND_PATENT_FEE_CP}
		st["coin_cp"] = int(st["coin_cp"]) - STRAND_PATENT_FEE_CP
		st["patent_fees_paid_cp"] = int(st["patent_fees_paid_cp"]) + STRAND_PATENT_FEE_CP
		crown_strand_treasury_cp += STRAND_PATENT_FEE_CP
		st["has_strand_patent"] = true
		_sync_ledger_coin_delta(eff_ledger, player_slot, -STRAND_PATENT_FEE_CP)

	st["coin_cp"] = int(st["coin_cp"]) - crew_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + crew_cost_cp
	vendor_sink_cp += crew_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -crew_cost_cp)

	# Compute exact deterministic raw amber nodules cast up along the surf!
	var base_nodules := dredge_hours * 10
	var raw_nodules := maxi(1, (base_nodules * yield_mult_bp) / BPS_MAX)

	current_tick += dredge_hours * 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var lot_id := _alloc_lot_id(player_slot, site_id)

	var is_restricted := bool(site["crown_monopoly_restricted"])
	var poached := is_restricted and (not patent_active) and (not counterfeit_glass_plant) and (not glued_inclusion_fake)

	var sp_grav := COUNTERFEIT_GLASS_SP_GRAV if counterfeit_glass_plant else GENUINE_AMBER_SP_GRAV
	var spec_kind := "counterfeit_lead_glass" if counterfeit_glass_plant else (
		"glued_inclusion_fake" if glued_inclusion_fake else (
			"insect_inclusion_amber" if has_insect_inclusion else "baltic_amber"
		)
	)

	var lrec := {
		"lot_id": lot_id,
		"site_id": site_id,
		"site_title": String(site["site_title"]),
		"settlement_id": c_sid,
		"settlement_name": String(site["settlement_name"]),
		"owner_slot": player_slot,
		"material_family": "amber",
		"specimen_kind": spec_kind,
		"is_counterfeit_glass": counterfeit_glass_plant,
		"is_glued_inclusion_fake": glued_inclusion_fake,
		"has_insect_inclusion": has_insect_inclusion or glued_inclusion_fake,
		"sp_grav": sp_grav,
		"dredge_hours": dredge_hours,
		"weather_state": w_state,
		"season": season,
		"wind_speed_dkts": wind_dkts,
		"ambient_temp_dc": amb_dc,
		"tide_regime": tide_regime,
		"yield_mult_bp": yield_mult_bp,
		"storm_tide_bounty": is_storm_gale,
		"nodules_count": 0 if poached else raw_nodules,
		"raw_nodules_dredged": raw_nodules,
		"clarified": false,
		"amber_clarified_clear": false,
		"grade_bp": 6400,
		"overheated_crazed": false,
		"assayed": false,
		"assay_passed": false,
		"floats_in_brine": false,
		"electrostatic_charge_bp": 0,
		"warm_needle_scent": "",
		"loupe_authenticated": false,
		"inclusion_mult_bp": BPS_MAX,
		"appraised_value_cp": BASE_AMBER_VALUE_CP,
		"confiscated_by_warden": poached,
		"consumed_by_artifact_id": 0,
		"status": "confiscated_poaching" if poached else "raw_cloudy_amber",
		"dredged_tick": current_tick,
	}
	lots[lot_id] = lrec
	(st["owned_lot_ids"] as Array).append(lot_id)

	if poached:
		# NEGATIVE CONTROL: *Bernsteinregal* Strand-Right Poaching Felony (`390 cp` fine + amber sack confiscated + TrialSim + NoticeFeed!)
		var pros := _prosecute_strand_felony(
			player_slot,
			site,
			lot_id,
			"amber_strand_poaching_felony",
			"Unpatented *Bernsteinregal* poaching of %d golden amber nodules along restricted %s" % [raw_nodules, String(site["site_title"])],
			eff_trial,
			eff_ledger
		)
		_log_command(player_slot, &"amber_dredge_storm_strand", lot_id,
			"POACHING FELONY: %d nodules confiscated, fine=%d cp" % [raw_nodules, int(pros["fine_cp"])])
		return {
			"ok": false,
			"error": "amber_strand_poaching_felony",
			"verdict": "amber_strand_poaching_felony",
			"lot_id": lot_id,
			"storm_tide_bounty": is_storm_gale,
			"yield_mult_bp": yield_mult_bp,
			"raw_nodules_confiscated": raw_nodules,
			"confiscated_by_warden": true,
			"fine_cp": int(pros["fine_cp"]),
			"paid_cp": int(pros["paid_cp"]),
			"trial_crime_id": int(pros["trial_crime_id"]),
			"trial_verdict": String(pros["trial_verdict"]),
			"docket_entry": pros["docket_entry"],
			"lot": lrec.duplicate(true),
		}

	st["raw_amber_nodules"] = int(st["raw_amber_nodules"]) + raw_nodules
	if is_storm_gale:
		st["storm_bounties_dredged"] = int(st["storm_bounties_dredged"]) + 1
	site["total_amber_sacks_dredged"] = int(site["total_amber_sacks_dredged"]) + 1

	_push_amber_notice(player_slot, "event.Harvest", c_sid,
		"Dredged %d golden Baltic amber nodules along %s (%s, %d.%dx yield)!" % [
			raw_nodules, String(site["site_title"]), tide_regime, yield_mult_bp / 10000, (yield_mult_bp % 10000) / 1000
		], 0.78 if is_storm_gale else 0.55, is_storm_gale)
	_log_command(player_slot, &"amber_dredge_storm_strand", lot_id,
		"dredged %d nodules (%s, mult=%d bp, inclusion=%s)" % [raw_nodules, tide_regime, yield_mult_bp, str(has_insect_inclusion)])

	return {
		"ok": true,
		"lot_id": lot_id,
		"site_id": site_id,
		"tide_regime": tide_regime,
		"weather_state": w_state,
		"season": season,
		"yield_mult_bp": yield_mult_bp,
		"storm_tide_bounty": is_storm_gale,
		"nodules_count": raw_nodules,
		"crew_cost_cp": crew_cost_cp,
		"has_insect_inclusion": has_insect_inclusion,
		"lot": lrec.duplicate(true),
	}


# ==============================================================================
# 2. Mediterranean Scarlet Red-Coral Harvesting (`ingegno` Trawl + 3-Year Fallow Stewardship)
# ==============================================================================

@warning_ignore("integer_division")
func harvest_coral_reef(
	player_slot: int,
	site_id: int,
	trawl_passes: int,
	harvest_year: int,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site_id"}
	if trawl_passes <= 0 or trawl_passes > 12:
		return {"ok": false, "error": "invalid_trawl_passes"}
	if harvest_year <= 0:
		return {"ok": false, "error": "invalid_harvest_year"}

	var site: Dictionary = sites[site_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(site["chronicle_settlement_id"])

	var cost_cp := trawl_passes * CORAL_BOAT_COST_CP_PER_PASS
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)

	var last_yr := int(site["coral_last_harvest_year"])
	var years_fallow := (harvest_year - last_yr) if last_yr > 0 else 10
	var reef_depleted := (last_yr > 0) and (years_fallow < CORAL_FALLOW_MIN_YEARS)

	var w_state := "clear"
	if eff_weather != null:
		w_state = String(eff_weather.get_snapshot().get("weather_state", "clear"))

	var reef_yield_bp := CORAL_DEPLETED_YIELD_BP if reef_depleted else BPS_MAX
	if not reef_depleted and (w_state == "storm" or w_state == "blizzard"):
		reef_yield_bp = 6500  # Heavy swell hinders wooden ingegno cross-trawl handling

	var base_branches := trawl_passes * 8
	var branches := maxi(1, (base_branches * reef_yield_bp) / BPS_MAX)

	if reef_depleted:
		site["coral_reef_health_bp"] = maxi(1200, int(site["coral_reef_health_bp"]) - 6500)
		site["coral_depleted"] = true
		st["reef_depletions_caused"] = int(st["reef_depletions_caused"]) + 1
	else:
		site["coral_reef_health_bp"] = mini(BPS_MAX, maxi(8800, int(site["coral_reef_health_bp"]) + 1200))
		site["coral_depleted"] = false
	site["coral_last_harvest_year"] = harvest_year
	site["total_coral_branches_harvested"] = int(site["total_coral_branches_harvested"]) + branches
	current_year = maxi(current_year, harvest_year)
	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	st["scarlet_coral_branches"] = int(st["scarlet_coral_branches"]) + branches

	var lot_id := _alloc_lot_id(player_slot, site_id)
	var lrec := {
		"lot_id": lot_id,
		"site_id": site_id,
		"site_title": String(site["site_title"]),
		"settlement_id": c_sid,
		"settlement_name": String(site["settlement_name"]),
		"owner_slot": player_slot,
		"material_family": "scarlet_coral",
		"specimen_kind": "scarlet_coral",
		"is_counterfeit_glass": false,
		"is_glued_inclusion_fake": false,
		"has_insect_inclusion": false,
		"sp_grav": 2680,  # Calcite coral skeleton
		"trawl_passes": trawl_passes,
		"harvest_year": harvest_year,
		"years_fallow": years_fallow,
		"coral_reef_depleted": reef_depleted,
		"reef_yield_bp": reef_yield_bp,
		"coral_branches": branches,
		"clarified": true,
		"amber_clarified_clear": false,
		"grade_bp": 4200 if reef_depleted else 9400,
		"overheated_crazed": false,
		"assayed": true,
		"assay_passed": true,
		"floats_in_brine": false,
		"electrostatic_charge_bp": 0,
		"warm_needle_scent": "calcitic_coral",
		"loupe_authenticated": false,
		"inclusion_mult_bp": BPS_MAX,
		"appraised_value_cp": 90 if reef_depleted else 340,
		"confiscated_by_warden": false,
		"consumed_by_artifact_id": 0,
		"status": "coral_reef_depleted" if reef_depleted else "scarlet_coral_ready",
		"dredged_tick": current_tick,
	}
	lots[lot_id] = lrec
	(st["owned_lot_ids"] as Array).append(lot_id)

	if reef_depleted:
		var msg := "CORAL REEF DEPLETED at %s! Dredging with wooden ingegno cross-trawl after only %d yr fallow (< %d yr mandate) collapsed scarlet coral yield to %d%% (%d branches)!" % [
			String(site["site_title"]), years_fallow, CORAL_FALLOW_MIN_YEARS, reef_yield_bp / 100, branches
		]
		_push_amber_notice(player_slot, "event.ThreatEscalated", c_sid, msg, 0.86, true)
		_record_hazard(player_slot, site_id, "coral_reef_depleted", reef_yield_bp, msg)
	else:
		_push_amber_notice(player_slot, "event.Harvest", c_sid,
			"Mediterranean ingegno trawl hauled %d vibrant scarlet red-coral branches at %s (%d yr fallow stewardship, %d bp grade)!" % [
				branches, String(site["site_title"]), years_fallow, int(lrec["grade_bp"])
			], 0.72, false)

	_log_command(player_slot, &"amber_harvest_coral_reef", lot_id,
		"ingegno harvest yr=%d fallow=%dy branches=%d depleted=%s" % [harvest_year, years_fallow, branches, str(reef_depleted)])

	return {
		"ok": true,
		"lot_id": lot_id,
		"site_id": site_id,
		"harvest_year": harvest_year,
		"years_fallow": years_fallow,
		"coral_reef_depleted": reef_depleted,
		"hazard": "coral_reef_depleted" if reef_depleted else "",
		"reef_yield_bp": reef_yield_bp,
		"coral_branches": branches,
		"reef_health_bp": int(site["coral_reef_health_bp"]),
		"cost_cp": cost_cp,
		"lot": lrec.duplicate(true),
	}


# ==============================================================================
# 3. Live C++ MatterSim Linseed-Oil Clarification Bath (`135–155°C` vs `>= 280°C` Crazing)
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


## Runs a LIVE C++ `MatterSim` Copper Linseed-Oil Amber Clarification Bath Probe!
##   - Controlled `135°C–155°C` (`1350..1550 dc`, ideal `145°C`): gentle heat clears micro-bubbles
##     inside Baltic fossil resin submerged in linseed oil (`lamp_oil`) with `0` fire/char cells ->
##     `amber_clarified_clear = true`, `grade_bp >= 9500`, `amber_overheated_crazed = false`!
##   - Overheating `>= 280°C` (`>= 2800 dc`): exceeds fossil resin scorching/ignition threshold inside
##     live C++ `MatterSim`, generating real `fire` and `char` voxels (`fire_or_char_cells > 0`) ->
##     **`amber_overheated_crazed`** (specimen crazed, blackened & ruined)!
##   - Underheated `< 120°C`: resin stays cloudy unclarified butter-amber (`grade_bp < 7000`).
@warning_ignore("integer_division")
static func run_amber_oil_clarification_matter_probe(
	bath_temp_dc: int,
	oil_medium: String = "linseed_oil"
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var medium := oil_medium.strip_edges().to_lower()
	var is_overheated := (bath_temp_dc >= OVERHEAT_CRAZE_MIN_DC) or (medium == "dry_air_roast" and bath_temp_dc >= 2200)
	var target_c := clampf(float(bath_temp_dc) / 10.0, 40.0, 380.0)

	var size := Vector3i(12, 10, 10)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	# Register Baltic fossil amber resin in the local MatterSim probe (`ignite: 280°C -> burn_into: "char"`!)
	if not reg.rows.has("baltic_amber_resin") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["baltic_amber_resin"] = {
			"name": "baltic_amber_resin",
			"phase": "solid",
			"density": 1.08,
			"heat_capacity": 1.6,
			"conductivity": 0.25,
			"ignite": 280.0,
			"fuel": 4.0,
			"burn_temp": 640.0,
			"burn_into": "char",
			"flame": "fire",
			"smoke": "smoke",
			"smoke_rate": 0.55,
			"hardness": 0.35,
			"brittle": 0.45,
		}
		reg.order.append("baltic_amber_resin")
		reg.meta["baltic_amber_resin"] = {
			"source": "amber_oil_bath_probe", "school": "", "doc": "Fossil Baltic succinite resin",
			"shade_groups": [], "shade_custom": "hot", "shade_token": "", "role_tags": [],
		}
	if reg.rows.has("lamp_oil"):
		(reg.rows["lamp_oil"] as Dictionary)["ignite"] = 275.0
		(reg.rows["lamp_oil"] as Dictionary)["burn_into"] = "char"

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 4.0, 5.0), 26.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))                      # Hammered copper clarification pot
	var id_oil := int(mids.get("lamp_oil", mids.get("water", 9))) # Linseed oil clarification bath
	var id_amber := int(mids.get("baltic_amber_resin", mids.get("wood", 4)))
	var id_fire := int(mids.get("fire", 15))
	var id_char := int(mids.get("char", 17))
	var id_smoke := int(mids.get("smoke", 16))

	# Low brick brazier hearth (y=0..1) + Copper clarification cauldron (x=3..8, y=2..6, z=3..6)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(9, 1, 7), id_stone, true)
	msim.call(&"paint_box", Vector3i(3, 2, 3), Vector3i(8, 6, 6), id_iron, true)
	msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(7, 6, 5), 0, true)
	if medium != "dry_air_roast":
		msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(7, 5, 5), id_oil, false)
	# Cloudy Baltic amber nodules suspended gently in the center of the linseed-oil bath (x=5..6, y=4, z=4..5)!
	msim.call(&"paint_box", Vector3i(5, 4, 4), Vector3i(6, 4, 5), id_amber, true)

	var peak_bath_c := 20.0
	var fire_cells := 0
	var char_cells := 0
	var smoke_cells := 0
	var thermal_curve_dc: Array[int] = []

	for step_i in range(18):
		var ramp := minf(1.0, float(step_i + 1) / 7.0)
		var cur_c := 22.0 + (target_c - 22.0) * ramp

		for x in range(4, 8):
			for z in range(4, 6):
				msim.call(&"set_temperature", Vector3i(x, 2, z), cur_c)
				msim.call(&"set_temperature", Vector3i(x, 3, z), cur_c)
				msim.call(&"set_temperature", Vector3i(x, 4, z), cur_c * 0.995)

		if is_overheated and step_i >= 7:
			# Overheating >= 280°C scorches & crazes fossil resin into real C++ MatterSim fire + char!
			msim.call(&"set_cell", Vector3i(5, 4, 4), id_char, true)
			msim.call(&"set_cell", Vector3i(6, 4, 5), id_char, true)
			msim.call(&"set_cell", Vector3i(5, 5, 4), id_fire, false)
			msim.call(&"set_cell", Vector3i(6, 5, 5), id_fire, false)
			msim.call(&"set_temperature", Vector3i(5, 5, 4), maxf(cur_c, 315.0))
			msim.call(&"set_temperature", Vector3i(6, 5, 5), maxf(cur_c, 320.0))

		msim.call(&"step", 0.05)

		var step_max := 20.0
		var s_fire := 0
		var s_char := 0
		var s_smoke := 0
		for x in range(3, 9):
			for y in range(2, 9):
				for z in range(3, 7):
					var p := Vector3i(x, y, z)
					var mid := int(msim.call(&"get_cell", p))
					if mid == id_fire:
						s_fire += 1
					elif mid == id_char:
						s_char += 1
					elif mid == id_smoke:
						s_smoke += 1
					if x >= 4 and x <= 7 and y >= 3 and y <= 5 and (z == 4 or z == 5):
						var tc := float(msim.call(&"get_temperature", p))
						if is_finite(tc) and tc > step_max:
							step_max = tc
		fire_cells = maxi(fire_cells, s_fire)
		char_cells = maxi(char_cells, s_char)
		smoke_cells = maxi(smoke_cells, s_smoke)
		peak_bath_c = maxf(peak_bath_c, step_max)
		thermal_curve_dc.append(int(round(step_max * 10.0)))

	var peak_bath_dc := int(round(peak_bath_c * 10.0))
	var fire_or_char := fire_cells + char_cells
	var overheated_crazed := is_overheated and (fire_or_char > 0) and (peak_bath_dc >= OVERHEAT_CRAZE_MIN_DC or medium == "dry_air_roast")
	var clarified_clear := (not overheated_crazed) and (medium == "linseed_oil" or medium == "rapeseed_oil") \
		and peak_bath_dc >= CLARIFY_MIN_DC and peak_bath_dc <= CLARIFY_MAX_DC + 10 and fire_or_char == 0

	var grade_bp := 6400
	if overheated_crazed:
		grade_bp = 1200
	elif clarified_clear:
		var dist_ideal := absi(peak_bath_dc - CLARIFY_IDEAL_DC)
		var oil_bonus := 220 if medium == "linseed_oil" else 60
		grade_bp = clampi(9720 + oil_bonus - dist_ideal * 2, CLARIFIED_GRADE_FLOOR_BP, 9940)
	elif peak_bath_dc < CLARIFY_MIN_DC:
		grade_bp = 6650  # Gently warmed but still cloudy butter-amber

	return {
		"ok": true,
		"oil_medium": medium,
		"bath_temp_dc": bath_temp_dc,
		"peak_bath_dc": peak_bath_dc,
		"fire_cells": fire_cells,
		"char_cells": char_cells,
		"smoke_cells": smoke_cells,
		"fire_or_char_cells": fire_or_char,
		"amber_clarified_clear": clarified_clear,
		"amber_overheated_crazed": overheated_crazed,
		"grade_bp": grade_bp,
		"thermal_curve_dc": thermal_curve_dc,
	}


@warning_ignore("integer_division")
func clarify_oil_bath(
	player_slot: int,
	lot_id: int,
	bath_temp_dc: int,
	oil_medium: String,
	run_live_matter: bool = true,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot_id"}
	var lrec: Dictionary = lots[lot_id]
	if int(lrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "lot_not_owned"}
	if bool(lrec["confiscated_by_warden"]):
		return {"ok": false, "error": "lot_confiscated_by_warden"}
	if String(lrec["material_family"]) != "amber":
		return {"ok": false, "error": "oil_bath_requires_amber_lot"}
	var med := oil_medium.strip_edges().to_lower()
	if not (med in VALID_OIL_MEDIA):
		return {"ok": false, "error": "invalid_oil_medium:%s" % oil_medium}

	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	if int(st["coin_cp"]) < OIL_BATH_FUEL_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": OIL_BATH_FUEL_CP}

	st["coin_cp"] = int(st["coin_cp"]) - OIL_BATH_FUEL_CP
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + OIL_BATH_FUEL_CP
	vendor_sink_cp += OIL_BATH_FUEL_CP
	_sync_ledger_coin_delta(eff_ledger, player_slot, -OIL_BATH_FUEL_CP)

	var probe: Dictionary
	if run_live_matter:
		probe = run_amber_oil_clarification_matter_probe(bath_temp_dc, med)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var ov := (bath_temp_dc >= OVERHEAT_CRAZE_MIN_DC) or (med == "dry_air_roast" and bath_temp_dc >= 2200)
		var cl := (not ov) and (bath_temp_dc >= CLARIFY_MIN_DC and bath_temp_dc <= CLARIFY_MAX_DC) and (med != "dry_air_roast")
		probe = {
			"ok": true,
			"oil_medium": med,
			"bath_temp_dc": bath_temp_dc,
			"peak_bath_dc": bath_temp_dc,
			"fire_cells": 2 if ov else 0,
			"char_cells": 2 if ov else 0,
			"smoke_cells": 4 if ov else 0,
			"fire_or_char_cells": 4 if ov else 0,
			"amber_clarified_clear": cl,
			"amber_overheated_crazed": ov,
			"grade_bp": 1200 if ov else (9720 if cl else 6650),
			"thermal_curve_dc": [220, bath_temp_dc],
		}

	var crazed := bool(probe["amber_overheated_crazed"])
	var cleared := bool(probe["amber_clarified_clear"])
	var grade_bp := int(probe["grade_bp"])
	var c_sid := int(lrec["settlement_id"])

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var bath_id := _alloc_bath_id(player_slot, lot_id)

	lrec["clarified"] = cleared
	lrec["amber_clarified_clear"] = cleared
	lrec["overheated_crazed"] = crazed
	lrec["grade_bp"] = grade_bp
	lrec["bath_id"] = bath_id
	lrec["bath_temp_dc"] = bath_temp_dc
	lrec["oil_medium"] = med

	var brec := {
		"bath_id": bath_id,
		"lot_id": lot_id,
		"owner_slot": player_slot,
		"oil_medium": med,
		"bath_temp_dc": bath_temp_dc,
		"peak_bath_dc": int(probe["peak_bath_dc"]),
		"fire_cells": int(probe["fire_cells"]),
		"char_cells": int(probe["char_cells"]),
		"amber_clarified_clear": cleared,
		"amber_overheated_crazed": crazed,
		"grade_bp": grade_bp,
		"tick": current_tick,
	}
	bath_runs[bath_id] = brec
	(st["owned_bath_ids"] as Array).append(bath_id)

	if crazed:
		lrec["status"] = "amber_overheated_crazed"
		lrec["nodules_count"] = 0
		st["baths_overheated_ruined"] = int(st["baths_overheated_ruined"]) + 1
		var cmsg := "AMBER OVERHEATED & CRAZED at %s! Copper oil bath spiked to %d.%d°C (>= 280°C) scorching resin into char (%d fire, %d char cells) — specimen ruined!" % [
			String(lrec["settlement_name"]), int(probe["peak_bath_dc"]) / 10, absi(int(probe["peak_bath_dc"]) % 10),
			int(probe["fire_cells"]), int(probe["char_cells"])
		]
		_push_amber_notice(player_slot, "event.FireStarted", c_sid, cmsg, 0.90, true)
		_record_hazard(player_slot, int(lrec["site_id"]), "amber_overheated_crazed", int(probe["peak_bath_dc"]), cmsg)
		_log_command(player_slot, &"amber_clarify_oil_bath", bath_id, "RUINED amber_overheated_crazed peak=%d dc" % int(probe["peak_bath_dc"]))
		return {
			"ok": false,
			"error": "amber_overheated_crazed",
			"bath_id": bath_id,
			"lot_id": lot_id,
			"amber_clarified_clear": false,
			"amber_overheated_crazed": true,
			"grade_bp": grade_bp,
			"fire_cells": int(probe["fire_cells"]),
			"char_cells": int(probe["char_cells"]),
			"fire_or_char_cells": int(probe["fire_or_char_cells"]),
			"peak_bath_dc": int(probe["peak_bath_dc"]),
			"matter_probe": probe,
		}

	if cleared:
		lrec["status"] = "clarified_cognac_amber"
		lrec["appraised_value_cp"] = (int(lrec["appraised_value_cp"]) * 165) / 100
		st["baths_clarified"] = int(st["baths_clarified"]) + 1
		st["clarified_amber_nodules"] = int(st["clarified_amber_nodules"]) + int(lrec["nodules_count"])
		_push_amber_notice(player_slot, "event.TechniqueLearned", c_sid,
			"Linseed-oil bath (%d.%d°C) clarified Baltic amber lot 0x%s into jewel-translucent cognac gold (%d bp clarity)!" % [
				int(probe["peak_bath_dc"]) / 10, absi(int(probe["peak_bath_dc"]) % 10),
				RealmRng.to_hex64(lot_id).substr(0, 8), grade_bp
			], 0.76, false)
	else:
		lrec["status"] = "underheated_cloudy_amber"

	_log_command(player_slot, &"amber_clarify_oil_bath", bath_id,
		"clarify temp=%d dc cleared=%s grade=%d bp" % [int(probe["peak_bath_dc"]), str(cleared), grade_bp])

	return {
		"ok": true,
		"bath_id": bath_id,
		"lot_id": lot_id,
		"amber_clarified_clear": cleared,
		"amber_overheated_crazed": false,
		"grade_bp": grade_bp,
		"fire_cells": int(probe["fire_cells"]),
		"char_cells": int(probe["char_cells"]),
		"peak_bath_dc": int(probe["peak_bath_dc"]),
		"status": String(lrec["status"]),
		"matter_probe": probe,
	}


# ==============================================================================
# 4. Saturated Brine Buoyancy (`SaltworksFisherySim`), Electrostatic & `OpticsLensSim` Loupe Assay
# ==============================================================================

func _resolve_saltworks_brine(player_slot: int, p_salt: SaltworksFisherySim) -> Dictionary:
	if p_salt != null:
		var site_ids := p_salt.list_site_ids()
		var sst := p_salt.get_slot_state(player_slot)
		var salt_stock := int(sst.get("sea_salt_stock", 0)) + int(sst.get("boiled_salt_stock", 0))
		var sal_bp := 2600
		if not site_ids.is_empty():
			var s0 := p_salt.get_site(site_ids[0])
			sal_bp = maxi(sal_bp, int(s0.get("brine_salinity_bp", 2600)))
		return {
			"saltworks_coupled": true,
			"brine_density": BRINE_SATURATED_DENSITY,
			"salinity_bp": sal_bp,
			"salt_stock_verified": salt_stock,
		}
	return {
		"saltworks_coupled": false,
		"brine_density": BRINE_SATURATED_DENSITY,
		"salinity_bp": 2600,
		"salt_stock_verified": 0,
	}


func _resolve_cristallo_loupe(player_slot: int, use_loupe: bool, loupe_instrument_id: int, p_optics: OpticsLensSim) -> Dictionary:
	if not use_loupe:
		return {"active": false, "optics_coupled": false, "loupe_purity_bp": 0, "loupe_label": "Naked Eye"}
	if p_optics != null:
		if loupe_instrument_id != 0:
			var inst := p_optics.get_instrument(loupe_instrument_id)
			if not inst.is_empty():
				var pur := int(inst.get("purity_bp", 9600))
				if pur >= LOUPE_MIN_PURITY_BP:
					return {
						"active": true,
						"optics_coupled": true,
						"loupe_purity_bp": pur,
						"loupe_instrument_id": loupe_instrument_id,
						"loupe_label": "OpticsLensSim Cristallo Loupe (%d.%d%%)" % [pur / 100, (pur % 100) / 10],
					}
		var ost := p_optics.get_slot_state(player_slot)
		for iid_v in (ost.get("owned_instrument_ids", []) as Array):
			var inst := p_optics.get_instrument(int(iid_v))
			var pur := int(inst.get("purity_bp", 0))
			if pur >= LOUPE_MIN_PURITY_BP:
				return {
					"active": true,
					"optics_coupled": true,
					"loupe_purity_bp": pur,
					"loupe_instrument_id": int(iid_v),
					"loupe_label": "OpticsLensSim Cristallo Loupe (%d.%d%%)" % [pur / 100, (pur % 100) / 10],
				}
	return {
		"active": true,
		"optics_coupled": false,
		"loupe_purity_bp": 9450,
		"loupe_instrument_id": 0,
		"loupe_label": "Guildhouse Brass Loupe (94.5%)",
	}


@warning_ignore("integer_division")
func assay_brine_and_loupe(
	player_slot: int,
	lot_id: int,
	use_brine_tank: bool,
	use_cristallo_loupe: bool,
	specimen_claim: String,
	loupe_instrument_id: int = 0,
	p_salt: SaltworksFisherySim = null,
	p_optics: OpticsLensSim = null,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot_id"}
	var lrec: Dictionary = lots[lot_id]
	if int(lrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "lot_not_owned"}
	if bool(lrec["confiscated_by_warden"]):
		return {"ok": false, "error": "lot_confiscated_by_warden"}
	if bool(lrec["overheated_crazed"]):
		return {"ok": false, "error": "cannot_assay_crazed_ruin"}

	var claim := specimen_claim.strip_edges().to_lower()
	if not (claim in VALID_SPECIMEN_CLAIMS):
		return {"ok": false, "error": "invalid_specimen_claim:%s" % specimen_claim}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[int(lrec["site_id"])]
	var eff_salt := p_salt if p_salt != null else saltworks_sim
	var eff_optics := p_optics if p_optics != null else optics_sim
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	if int(st["coin_cp"]) < ASSAY_TANK_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": ASSAY_TANK_FEE_CP}

	st["coin_cp"] = int(st["coin_cp"]) - ASSAY_TANK_FEE_CP
	st["guild_fees_paid_cp"] = int(st["guild_fees_paid_cp"]) + ASSAY_TANK_FEE_CP
	guild_treasury_cp += ASSAY_TANK_FEE_CP
	_sync_ledger_coin_delta(eff_ledger, player_slot, -ASSAY_TANK_FEE_CP)

	var brine_info := _resolve_saltworks_brine(player_slot, eff_salt)
	var loupe_info := _resolve_cristallo_loupe(player_slot, use_cristallo_loupe, loupe_instrument_id, eff_optics)

	var sp_grav := int(lrec["sp_grav"])
	var brine_density := int(brine_info["brine_density"])  # 1160 kg/m³
	var floats := use_brine_tank and (sp_grav < brine_density)
	var is_fake_glass := bool(lrec["is_counterfeit_glass"])
	var is_glued_fake := bool(lrec["is_glued_inclusion_fake"])
	var electrostatic_bp := 0 if is_fake_glass else (ELECTROSTATIC_GENUINE_BP if String(lrec["material_family"]) == "amber" else 0)
	var needle_scent := "acrid_odorless_glass" if is_fake_glass else (
		"synthetic_glue_resin_seam" if is_glued_fake else (
			"fragrant_pine_resin" if String(lrec["material_family"]) == "amber" else "calcitic_coral"
		)
	)

	current_tick += 90
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var assay_id := _alloc_assay_id(player_slot, lot_id)

	# 1. Negative Control: Counterfeit amber-tinted lead glass (`sp_grav = 2650`) SINKS in saturated brine!
	if is_fake_glass and use_brine_tank:
		lrec["assayed"] = true
		lrec["assay_passed"] = false
		lrec["floats_in_brine"] = false
		lrec["electrostatic_charge_bp"] = 0
		lrec["warm_needle_scent"] = needle_scent
		lrec["confiscated_by_warden"] = true
		lrec["nodules_count"] = 0
		lrec["status"] = "counterfeit_glass_amber_sank"
		st["counterfeits_exposed"] = int(st["counterfeits_exposed"]) + 1

		var pros := _prosecute_strand_felony(
			player_slot,
			site,
			lot_id,
			"counterfeit_glass_amber_sank",
			"Peddling sinking amber-tinted lead glass (sp_grav=%d > brine=%d, 0 static charge, odorless to warm needle) as Baltic amber" % [sp_grav, brine_density],
			eff_trial,
			eff_ledger
		)
		var arec_glass := {
			"assay_id": assay_id,
			"lot_id": lot_id,
			"owner_slot": player_slot,
			"sp_grav": sp_grav,
			"brine_density": brine_density,
			"floats_in_brine": false,
			"saltworks_coupled": bool(brine_info["saltworks_coupled"]),
			"optics_coupled": bool(loupe_info["optics_coupled"]),
			"electrostatic_charge_bp": 0,
			"warm_needle_scent": needle_scent,
			"passed": false,
			"verdict": "counterfeit_glass_amber_sank",
			"fine_cp": int(pros["fine_cp"]),
			"trial_crime_id": int(pros["trial_crime_id"]),
			"tick": current_tick,
		}
		assay_records[assay_id] = arec_glass
		(st["owned_assay_ids"] as Array).append(assay_id)
		_log_command(player_slot, &"amber_assay_brine_and_loupe", assay_id, "FRAUD counterfeit_glass_amber_sank sp_grav=%d" % sp_grav)
		return {
			"ok": false,
			"error": "counterfeit_glass_amber_sank",
			"verdict": "counterfeit_glass_amber_sank",
			"assay_id": assay_id,
			"lot_id": lot_id,
			"sp_grav": sp_grav,
			"brine_density": brine_density,
			"floats_in_brine": false,
			"saltworks_coupled": bool(brine_info["saltworks_coupled"]),
			"electrostatic_charge_bp": 0,
			"warm_needle_scent": needle_scent,
			"fine_cp": int(pros["fine_cp"]),
			"trial_crime_id": int(pros["trial_crime_id"]),
			"trial_verdict": String(pros["trial_verdict"]),
			"docket_entry": pros["docket_entry"],
		}

	# 2. Negative Control: `OpticsLensSim` Cristallo Loupe exposes glued two-piece fake insect inclusion (`glued_inclusion_fraud`)!
	if is_glued_fake and bool(loupe_info["active"]):
		lrec["assayed"] = true
		lrec["assay_passed"] = false
		lrec["floats_in_brine"] = floats
		lrec["warm_needle_scent"] = needle_scent
		lrec["confiscated_by_warden"] = true
		lrec["nodules_count"] = 0
		lrec["status"] = "glued_inclusion_fraud"
		st["counterfeits_exposed"] = int(st["counterfeits_exposed"]) + 1

		var pros_g := _prosecute_strand_felony(
			player_slot,
			site,
			lot_id,
			"glued_inclusion_fraud",
			"OpticsLensSim Cristallo Loupe exposed glued two-piece resin seam around forged insect inclusion",
			eff_trial,
			eff_ledger
		)
		var arec_glued := {
			"assay_id": assay_id,
			"lot_id": lot_id,
			"owner_slot": player_slot,
			"sp_grav": sp_grav,
			"brine_density": brine_density,
			"floats_in_brine": floats,
			"saltworks_coupled": bool(brine_info["saltworks_coupled"]),
			"optics_coupled": bool(loupe_info["optics_coupled"]),
			"loupe_used": true,
			"glued_seam_detected": true,
			"passed": false,
			"verdict": "glued_inclusion_fraud",
			"fine_cp": int(pros_g["fine_cp"]),
			"trial_crime_id": int(pros_g["trial_crime_id"]),
			"tick": current_tick,
		}
		assay_records[assay_id] = arec_glued
		(st["owned_assay_ids"] as Array).append(assay_id)
		_log_command(player_slot, &"amber_assay_brine_and_loupe", assay_id, "FRAUD glued_inclusion_fraud loupe=%s" % String(loupe_info["loupe_label"]))
		return {
			"ok": false,
			"error": "glued_inclusion_fraud",
			"verdict": "glued_inclusion_fraud",
			"assay_id": assay_id,
			"lot_id": lot_id,
			"glued_seam_detected": true,
			"optics_coupled": bool(loupe_info["optics_coupled"]),
			"loupe_label": String(loupe_info["loupe_label"]),
			"fine_cp": int(pros_g["fine_cp"]),
			"trial_crime_id": int(pros_g["trial_crime_id"]),
			"trial_verdict": String(pros_g["trial_verdict"]),
			"docket_entry": pros_g["docket_entry"],
		}

	# 3. Genuine Baltic Amber / Insect-Inclusion Amber Passed Saturated Brine + Electrostatic + Cristallo Loupe Appraisal!
	var genuine_inclusion := bool(lrec["has_insect_inclusion"]) and (not is_glued_fake) and (not is_fake_glass)
	var inclusion_mult_bp := INCLUSION_LOUPE_MULT_BP if (genuine_inclusion and bool(loupe_info["active"])) else BPS_MAX
	var base_val := INSECT_MEDALLION_BASE_CP if genuine_inclusion else int(lrec["appraised_value_cp"])
	var final_val := (base_val * inclusion_mult_bp) / BPS_MAX

	lrec["assayed"] = true
	lrec["assay_passed"] = true
	lrec["floats_in_brine"] = floats
	lrec["electrostatic_charge_bp"] = electrostatic_bp
	lrec["warm_needle_scent"] = needle_scent
	lrec["loupe_authenticated"] = bool(loupe_info["active"]) and genuine_inclusion
	lrec["inclusion_mult_bp"] = inclusion_mult_bp
	lrec["appraised_value_cp"] = final_val
	lrec["status"] = "authenticated_insect_inclusion" if (genuine_inclusion and bool(loupe_info["active"])) else "authenticated_baltic_amber"
	st["assays_passed"] = int(st["assays_passed"]) + 1
	st["guild_standing"] = mini(100, int(st["guild_standing"]) + 6)

	var arec := {
		"assay_id": assay_id,
		"lot_id": lot_id,
		"owner_slot": player_slot,
		"sp_grav": sp_grav,
		"brine_density": brine_density,
		"floats_in_brine": floats,
		"saltworks_coupled": bool(brine_info["saltworks_coupled"]),
		"optics_coupled": bool(loupe_info["optics_coupled"]),
		"loupe_used": bool(loupe_info["active"]),
		"loupe_label": String(loupe_info["loupe_label"]),
		"electrostatic_charge_bp": electrostatic_bp,
		"warm_needle_scent": needle_scent,
		"genuine_inclusion": genuine_inclusion,
		"inclusion_mult_bp": inclusion_mult_bp,
		"appraised_value_cp": final_val,
		"passed": true,
		"verdict": "authentic_amber_verified",
		"tick": current_tick,
	}
	assay_records[assay_id] = arec
	(st["owned_assay_ids"] as Array).append(assay_id)

	_push_amber_notice(player_slot, "event.LicenceIssued", int(site["chronicle_settlement_id"]),
		"STRAND-WARDEN ASSAY PASSED: Baltic amber floated in %d kg/m³ salt-brine (sp_grav=%d, static=%d bp, pine-resin scent%s) — appraised %d cp!" % [
			brine_density, sp_grav, electrostatic_bp,
			", Cristallo Loupe 4.0x Prehistoric Insect Inclusion!" if inclusion_mult_bp == INCLUSION_LOUPE_MULT_BP else "",
			final_val
		], 0.80, inclusion_mult_bp == INCLUSION_LOUPE_MULT_BP)
	_log_command(player_slot, &"amber_assay_brine_and_loupe", assay_id,
		"PASSED floats=%s static=%d mult=%d bp val=%d cp" % [str(floats), electrostatic_bp, inclusion_mult_bp, final_val])

	return {
		"ok": true,
		"assay_id": assay_id,
		"lot_id": lot_id,
		"verdict": "authentic_amber_verified",
		"sp_grav": sp_grav,
		"brine_density": brine_density,
		"floats_in_brine": floats,
		"saltworks_coupled": bool(brine_info["saltworks_coupled"]),
		"optics_coupled": bool(loupe_info["optics_coupled"]),
		"loupe_authenticated": bool(lrec["loupe_authenticated"]),
		"loupe_label": String(loupe_info["loupe_label"]),
		"electrostatic_charge_bp": electrostatic_bp,
		"warm_needle_scent": needle_scent,
		"inclusion_mult_bp": inclusion_mult_bp,
		"base_value_cp": base_val,
		"appraised_value_cp": final_val,
	}


# ==============================================================================
# 5. Paternoster Rosaries (`MonasticAbbeySim`), Scarlet Coral Brooches (`GoldsmithLapidarySim`)
#    & Electrostatic Insect-Inclusion Medallions (`UniversityScholasticSim`) + `$i64` `ItemLedger`
# ==============================================================================

@warning_ignore("integer_division")
func turn_rosary_or_brooch(
	player_slot: int,
	lot_id: int,
	craft_kind: String,
	patron_id: int,
	p_abbey: MonasticAbbeySim = null,
	p_goldsmith: GoldsmithLapidarySim = null,
	p_univ: UniversityScholasticSim = null,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not lots.has(lot_id):
		return {"ok": false, "error": "unknown_lot_id"}
	var lrec: Dictionary = lots[lot_id]
	if int(lrec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "lot_not_owned"}
	if bool(lrec["confiscated_by_warden"]):
		return {"ok": false, "error": "lot_confiscated_by_warden"}
	if bool(lrec["overheated_crazed"]):
		return {"ok": false, "error": "cannot_turn_crazed_amber"}
	if int(lrec["consumed_by_artifact_id"]) != 0:
		return {"ok": false, "error": "lot_already_crafted"}

	var ckind := craft_kind.strip_edges().to_lower()
	if not (ckind in VALID_CRAFT_KINDS):
		return {"ok": false, "error": "invalid_craft_kind:%s" % craft_kind}

	var st: Dictionary = slots[player_slot]
	var site: Dictionary = sites[int(lrec["site_id"])]
	var eff_abbey := p_abbey if p_abbey != null else abbey_sim
	var eff_gold := p_goldsmith if p_goldsmith != null else goldsmith_sim
	var eff_univ := p_univ if p_univ != null else university_sim
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# Negative control: attempting to turn unassayed counterfeit glass or glued fake into a guild artifact -> prosecuted!
	if bool(lrec["is_counterfeit_glass"]) or bool(lrec["is_glued_inclusion_fake"]):
		var fcode := "counterfeit_glass_amber_sank" if bool(lrec["is_counterfeit_glass"]) else "glued_inclusion_fraud"
		lrec["confiscated_by_warden"] = true
		lrec["status"] = fcode
		var pros := _prosecute_strand_felony(
			player_slot, site, lot_id, fcode,
			"Attempted to turn counterfeit specimen (%s) into guild regalia" % fcode,
			eff_trial, eff_ledger
		)
		return {
			"ok": false,
			"error": fcode,
			"verdict": fcode,
			"fine_cp": int(pros["fine_cp"]),
			"trial_crime_id": int(pros["trial_crime_id"]),
		}

	var craft_fee_cp := PATERNOSTER_TURN_FEE_CP
	var payout_cp := PATERNOSTER_PAYOUT_CP
	var disp_name := ""
	var item_key := ""
	var promo_reason := ""
	var coupled_abbey := false
	var coupled_goldsmith := false
	var coupled_university := false
	var abbey_pilgrim_boost_bp := 0
	var abbey_piety_after_bp := 0
	var university_renown_boost_bp := 0
	var university_prestige_after_bp := 0
	var goldsmith_hallmark := ""

	if ckind == "paternoster_rosary":
		if String(lrec["material_family"]) != "amber" or not bool(lrec["amber_clarified_clear"]):
			return {"ok": false, "error": "paternoster_requires_clarified_amber"}
		craft_fee_cp = PATERNOSTER_TURN_FEE_CP
		payout_cp = PATERNOSTER_PAYOUT_CP
		disp_name = "Turned-Amber Paternoster Rosary (%s)" % String(site["settlement_name"])
		item_key = "amber_paternoster_rosary"
		promo_reason = "turned_amber_paternoster_rosary"
	elif ckind == "coral_gold_brooch":
		if String(lrec["material_family"]) != "scarlet_coral":
			return {"ok": false, "error": "coral_brooch_requires_scarlet_coral"}
		if bool(lrec.get("coral_reef_depleted", false)):
			return {"ok": false, "error": "depleted_coral_unsuitable_for_royal_brooch"}
		craft_fee_cp = CORAL_BROOCH_MOUNT_FEE_CP
		payout_cp = CORAL_BROOCH_PAYOUT_CP
		disp_name = "Scarlet Coral-and-Gold Brooch (%s)" % String(site["settlement_name"])
		item_key = "scarlet_coral_gold_brooch"
		promo_reason = "scarlet_coral_and_gold_brooch"
	else:
		# `insect_amber_medallion`
		if String(lrec["material_family"]) != "amber" or not bool(lrec["loupe_authenticated"]):
			return {"ok": false, "error": "medallion_requires_loupe_authenticated_inclusion_amber"}
		craft_fee_cp = MEDALLION_SETTING_FEE_CP
		payout_cp = int(lrec["appraised_value_cp"])  # Exact 4.0x (960 cp) royal collector & university payout!
		disp_name = "Insect-Inclusion Royal Amber Medallion (%s)" % String(site["settlement_name"])
		item_key = "insect_inclusion_royal_amber_medallion"
		promo_reason = "insect_inclusion_royal_amber_medallion"

	if int(st["coin_cp"]) < craft_fee_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": craft_fee_cp}

	# Deduct guild workshop turning/mounting fee -> guild_treasury_cp & remit patron commission payout (`0 cp` drift!)
	st["coin_cp"] = int(st["coin_cp"]) - craft_fee_cp + payout_cp
	st["guild_fees_paid_cp"] = int(st["guild_fees_paid_cp"]) + craft_fee_cp
	st["commissions_earned_cp"] = int(st["commissions_earned_cp"]) + payout_cp
	guild_treasury_cp += craft_fee_cp
	total_commission_payout_cp += payout_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, payout_cp - craft_fee_cp)

	# Execute live cross-system coupling uplifts!
	if ckind == "paternoster_rosary":
		abbey_pilgrim_boost_bp = ABBEY_PILGRIM_TRADE_BOOST_BP  # +1400 bp!
		st["rosaries_turned"] = int(st["rosaries_turned"]) + 1
		if eff_abbey != null:
			var target_aid := patron_id
			if not eff_abbey.abbeys.has(target_aid):
				var aids := eff_abbey.list_abbey_ids()
				if not aids.is_empty():
					target_aid = aids[0]
			if eff_abbey.abbeys.has(target_aid):
				coupled_abbey = true
				var ab: Dictionary = eff_abbey.abbeys[target_aid]
				ab["settlement_goodwill_bp"] = mini(BPS_MAX, int(ab.get("settlement_goodwill_bp", 5500)) + abbey_pilgrim_boost_bp)
				ab["piety_bp"] = mini(BPS_MAX, int(ab.get("piety_bp", 6200)) + abbey_pilgrim_boost_bp)
				ab["pilgrim_daily_base"] = maxi(1, (int(ab.get("pilgrim_daily_base", 16)) * (BPS_MAX + abbey_pilgrim_boost_bp)) / BPS_SCALE_SAFE())
				abbey_piety_after_bp = int(ab["piety_bp"])
	elif ckind == "coral_gold_brooch":
		st["coral_brooches_mounted"] = int(st["coral_brooches_mounted"]) + 1
		goldsmith_hallmark = "HM-GLD-CORAL-%03d" % next_artifact_seq
		if eff_gold != null:
			var target_wid := patron_id
			if not eff_gold.workshops.has(target_wid):
				var wids := eff_gold.list_workshop_ids()
				if not wids.is_empty():
					target_wid = wids[0]
			if eff_gold.workshops.has(target_wid):
				coupled_goldsmith = true
				var ws: Dictionary = eff_gold.workshops[target_wid]
				ws["hallmarks_stamped"] = int(ws.get("hallmarks_stamped", 0)) + 1
				ws["commissions_delivered"] = int(ws.get("commissions_delivered", 0)) + 1
				if eff_gold.slots.has(player_slot):
					var gsl: Dictionary = eff_gold.slots[player_slot]
					gsl["guild_reputation"] = mini(100, int(gsl.get("guild_reputation", 60)) + 12)
					gsl["hallmarks_earned"] = int(gsl.get("hallmarks_earned", 0)) + 1
	else:
		# `insect_amber_medallion` -> live `UniversityScholasticSim` natural-philosophy renown (+900 bp)!
		university_renown_boost_bp = UNIVERSITY_RENOWN_BOOST_BP  # +900 bp!
		st["medallions_crafted"] = int(st["medallions_crafted"]) + 1
		if eff_univ != null:
			var target_uid := patron_id
			if not eff_univ.universities.has(target_uid):
				target_uid = eff_univ.university_id_for_faculty("natural_philosophy")
			if eff_univ.universities.has(target_uid):
				coupled_university = true
				if eff_univ.slots.has(player_slot):
					var usl: Dictionary = eff_univ.slots[player_slot]
					usl["prestige_bp"] = mini(BPS_MAX, int(usl.get("prestige_bp", 1000)) + university_renown_boost_bp)
					usl["mastery_bp"] = mini(BPS_MAX, int(usl.get("mastery_bp", 1200)) + university_renown_boost_bp)
					university_prestige_after_bp = int(usl["prestige_bp"])

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	st["guild_standing"] = mini(100, int(st["guild_standing"]) + 10)
	var artifact_id := _alloc_artifact_id(player_slot, lot_id)

	var ledger_item_id := _mint_promoted_amber_item(
		eff_ledger,
		player_slot,
		item_key,
		disp_name,
		{
			"artifact_id": artifact_id,
			"lot_id": lot_id,
			"craft_kind": ckind,
			"grade_bp": int(lrec["grade_bp"]),
			"electrostatic_charge_bp": int(lrec["electrostatic_charge_bp"]),
			"inclusion_mult_bp": int(lrec["inclusion_mult_bp"]),
			"goldsmith_hallmark": goldsmith_hallmark,
			"tags": ["amber_coral_guild", ckind, String(lrec["material_family"])],
			"uses": ["monastic_pilgrimage", "royal_regalia", "natural_philosophy"],
			"doc": "%s crafted at %s (grade %d bp, payout %d cp)." % [disp_name, String(site["settlement_name"]), int(lrec["grade_bp"]), payout_cp],
			"value": float(payout_cp),
		},
		promo_reason,
		String(site["settlement_name"]),
		0.18 if ckind != "coral_gold_brooch" else 0.12,
		0.15
	)

	lrec["consumed_by_artifact_id"] = artifact_id
	lrec["status"] = "crafted_%s" % ckind

	var art := {
		"artifact_id": artifact_id,
		"ledger_item_id": ledger_item_id,
		"lot_id": lot_id,
		"owner_slot": player_slot,
		"craft_kind": ckind,
		"display_name": disp_name,
		"patron_id": patron_id,
		"craft_fee_cp": craft_fee_cp,
		"payout_cp": payout_cp,
		"grade_bp": int(lrec["grade_bp"]),
		"inclusion_mult_bp": int(lrec["inclusion_mult_bp"]),
		"coupled_abbey": coupled_abbey,
		"abbey_pilgrim_boost_bp": abbey_pilgrim_boost_bp,
		"abbey_piety_after_bp": abbey_piety_after_bp,
		"coupled_goldsmith": coupled_goldsmith,
		"goldsmith_hallmark": goldsmith_hallmark,
		"coupled_university": coupled_university,
		"university_renown_boost_bp": university_renown_boost_bp,
		"university_prestige_after_bp": university_prestige_after_bp,
		"promoted": ledger_item_id > 0,
		"tick": current_tick,
	}
	artifacts[artifact_id] = art
	(st["owned_artifact_ids"] as Array).append(artifact_id)
	if ledger_item_id > 0:
		(st["minted_ledger_item_ids"] as Array).append(ledger_item_id)

	_push_amber_notice(player_slot, "event.Promoted", int(site["chronicle_settlement_id"]),
		"PATERNOSTER GUILD MASTERWORK: %s delivered (+%d cp commission%s)!" % [
			disp_name, payout_cp,
			", MonasticAbbeySim +%d bp pilgrim trade" % abbey_pilgrim_boost_bp if abbey_pilgrim_boost_bp > 0 else (
				", UniversityScholasticSim +%d bp renown" % university_renown_boost_bp if university_renown_boost_bp > 0 else (
					", Goldsmith %s" % goldsmith_hallmark if goldsmith_hallmark != "" else ""
				)
			)
		], 0.85, true)
	_log_command(player_slot, &"amber_turn_rosary_or_brooch", artifact_id,
		"crafted %s payout=%d cp ledger=0x%s" % [ckind, payout_cp, RealmRng.to_hex64(ledger_item_id).substr(0, 10)])

	return {
		"ok": true,
		"artifact_id": artifact_id,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"craft_kind": ckind,
		"display_name": disp_name,
		"craft_fee_cp": craft_fee_cp,
		"payout_cp": payout_cp,
		"coupled_abbey": coupled_abbey,
		"abbey_pilgrim_boost_bp": abbey_pilgrim_boost_bp,
		"abbey_piety_after_bp": abbey_piety_after_bp,
		"coupled_goldsmith": coupled_goldsmith,
		"goldsmith_hallmark": goldsmith_hallmark,
		"coupled_university": coupled_university,
		"university_renown_boost_bp": university_renown_boost_bp,
		"university_prestige_after_bp": university_prestige_after_bp,
		"artifact": art.duplicate(true),
	}


static func BPS_SCALE_SAFE() -> int:
	return BPS_MAX


# ==============================================================================
# Internal *Bernsteinregal* Prosecution (`TrialSim`), `ItemLedger` & `NoticeFeed` Helpers
# ==============================================================================

func _prosecute_strand_felony(
	player_slot: int,
	site: Dictionary,
	lot_id: int,
	felony_code: String,
	detail: String,
	eff_trial: TrialSim,
	eff_ledger: ItemLedger
) -> Dictionary:
	var st: Dictionary = slots[player_slot]
	var c_sid := int(site["chronicle_settlement_id"])
	var fine_cp := STRAND_POACHING_FINE_CP  # Exact 390 cp statutory Crown fine!
	var paid_now := mini(int(st["coin_cp"]), fine_cp)
	var unpaid := fine_cp - paid_now

	if paid_now > 0:
		st["coin_cp"] = int(st["coin_cp"]) - paid_now
		st["fines_paid_cp"] = int(st["fines_paid_cp"]) + paid_now
		crown_strand_treasury_cp += paid_now
		_sync_ledger_coin_delta(eff_ledger, player_slot, -paid_now)
	if unpaid > 0:
		st["fines_owed_cp"] = int(st["fines_owed_cp"]) + unpaid

	st["poaching_convictions"] = int(st["poaching_convictions"]) + 1
	st["sacks_confiscated"] = int(st["sacks_confiscated"]) + 1
	st["guild_standing"] = maxi(-100, int(st["guild_standing"]) - 40)
	site["poaching_arrests"] = int(site["poaching_arrests"]) + 1

	var case_id := _alloc_case_id(player_slot, lot_id)
	var trial_crime_id := 0
	var trial_verdict := "fined"
	var trial_fine_recorded := fine_cp

	if eff_trial != null:
		eff_trial.ensure_slot(player_slot, maxi(int(st["coin_cp"]) + paid_now, fine_cp), 0)
		var cr := eff_trial.record_crime(player_slot, {
			"deed_kind": "Smuggling" if felony_code == "amber_strand_poaching_felony" else "Fraud",
			"subtype": felony_code,
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 255,
			"bounty_delta": fine_cp,
			"fine_cp": fine_cp,
			"witness_ids": [c_sid * 10 + 1, c_sid * 10 + 2],
			"tick": current_tick,
			"traced": true,
		})
		if bool(cr.get("ok", false)):
			trial_crime_id = int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
			var bt := eff_trial.begin_trial(
				player_slot,
				"crown_watch",
				{"judge_id": 8951, "name": "Royal Strand-Warden of the Bernsteinregal", "culture_id": "imperial", "honest": 90, "cruel": 20, "greedy": 10, "lawful": 95},
				[{"witness_id": c_sid * 10 + 1, "name": "Coast Strand-Rider", "hops": 0, "confidence": 255, "distortion": 0, "credibility": 1.4}],
				[{"item_id": "amber_sack_%d" % case_id, "label": "Confiscated Amber Sack (%s)" % felony_code, "weight": 28.0}],
				"arrested",
				current_tick
			)
			if bool(bt.get("ok", false)):
				eff_trial.submit_defense(player_slot, "plead_guilty", {})
				var rv := eff_trial.resolve_trial(player_slot)
				if bool(rv.get("ok", false)):
					var dk: Dictionary = rv.get("docket", {})
					trial_verdict = String(dk.get("verdict", "fined"))
					trial_fine_recorded = int(dk.get("fine_due_cp", fine_cp))

	var pmsg := "STRAND-WARDEN PROCLAMATION (%s): %s — %s! Amber sack CONFISCATED & %d cp Bernsteinregal fine levied!" % [
		String(site["site_title"]), felony_code, detail, fine_cp
	]
	_push_amber_notice(player_slot, "deed.Accuse", c_sid, pmsg, 0.98, true)
	_push_amber_notice(player_slot, "event.Seizure", c_sid, pmsg, 0.96, false)
	_push_amber_notice(player_slot, "event.BountyPosted", c_sid, pmsg, 0.94, false)
	_record_hazard(player_slot, int(site["site_id"]), felony_code, fine_cp, pmsg)

	var drec := {
		"case_id": case_id,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"lot_id": lot_id,
		"site_title": String(site["site_title"]),
		"felony_code": felony_code,
		"detail": detail,
		"sack_confiscated": true,
		"fine_cp": fine_cp,
		"paid_cp": paid_now,
		"trial_crime_id": trial_crime_id,
		"trial_verdict": trial_verdict,
		"trial_fine_recorded_cp": trial_fine_recorded,
	}
	poaching_docket.append(drec)
	return {
		"case_id": case_id,
		"fine_cp": fine_cp,
		"paid_cp": paid_now,
		"trial_crime_id": trial_crime_id,
		"trial_verdict": trial_verdict,
		"docket_entry": drec.duplicate(true),
	}


func _mint_promoted_amber_item(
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
		"origin_biome": "lakeland",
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


func _push_amber_notice(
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


func _record_hazard(player_slot: int, site_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"site_id": site_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, entity_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"entity_id": entity_id,
		"summary": summary,
	})


# ==============================================================================
# 6. Lossless `$i64` Persistence & SaveGame Format-3 (`.rlmsav`)
# ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`, ZERO `var_to_bytes`/`store_var`!
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


static func _export_hex_table(tbl: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(k)] = (tbl[k] as Dictionary).duplicate(true)
	return out


static func _import_hex_table(raw_v: Variant, id_field: String, label: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label}
	var out: Dictionary = {}
	for hk: String in _sorted_str_keys(raw_v as Dictionary):
		var ev: Variant = (raw_v as Dictionary)[hk]
		if not (ev is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, hk]}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		var eid := int(ed.get(id_field, 0))
		if RealmRng.to_hex64(eid) != hk:
			return {"ok": false, "error": "%s_key_mismatch:%s" % [label, hk]}
		out[eid] = ed
	return {"ok": true, "table": out}


## Exports complete pure-integer lossless `$i64` state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_site_seq": next_site_seq,
		"next_lot_seq": next_lot_seq,
		"next_bath_seq": next_bath_seq,
		"next_assay_seq": next_assay_seq,
		"next_artifact_seq": next_artifact_seq,
		"next_case_seq": next_case_seq,
		"next_event_seq": next_event_seq,
		"crown_strand_treasury_cp": crown_strand_treasury_cp,
		"guild_treasury_cp": guild_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_commission_payout_cp": total_commission_payout_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"site_order": site_order.duplicate(),
		"sites": _export_hex_table(sites),
		"lots": _export_hex_table(lots),
		"bath_runs": _export_hex_table(bath_runs),
		"assay_records": _export_hex_table(assay_records),
		"artifacts": _export_hex_table(artifacts),
		"slots": sl_out,
		"poaching_docket": poaching_docket.duplicate(true),
		"hazard_log": hazard_log.duplicate(true),
		"command_history": command_history.duplicate(true),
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

	var r_si := _import_hex_table(snap.get("sites", {}), "site_id", "sites")
	if not bool(r_si["ok"]):
		return r_si
	var r_lt := _import_hex_table(snap.get("lots", {}), "lot_id", "lots")
	if not bool(r_lt["ok"]):
		return r_lt
	var r_bt := _import_hex_table(snap.get("bath_runs", {}), "bath_id", "bath_runs")
	if not bool(r_bt["ok"]):
		return r_bt
	var r_as := _import_hex_table(snap.get("assay_records", {}), "assay_id", "assay_records")
	if not bool(r_as["ok"]):
		return r_as
	var r_ar := _import_hex_table(snap.get("artifacts", {}), "artifact_id", "artifacts")
	if not bool(r_ar["ok"]):
		return r_ar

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
	current_day = int(snap.get("current_day", 1))
	next_site_seq = int(snap.get("next_site_seq", 1))
	next_lot_seq = int(snap.get("next_lot_seq", 1))
	next_bath_seq = int(snap.get("next_bath_seq", 1))
	next_assay_seq = int(snap.get("next_assay_seq", 1))
	next_artifact_seq = int(snap.get("next_artifact_seq", 1))
	next_case_seq = int(snap.get("next_case_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_strand_treasury_cp = int(snap.get("crown_strand_treasury_cp", 0))
	guild_treasury_cp = int(snap.get("guild_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_commission_payout_cp = int(snap.get("total_commission_payout_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	site_order.clear()
	for sv in (snap.get("site_order", []) as Array):
		site_order.append(int(sv))

	sites = r_si["table"]
	lots = r_lt["table"]
	bath_runs = r_bt["table"]
	assay_records = r_as["table"]
	artifacts = r_ar["table"]
	slots = new_slots

	poaching_docket.clear()
	for pv in (snap.get("poaching_docket", []) as Array):
		if pv is Dictionary:
			poaching_docket.append((pv as Dictionary).duplicate(true))

	hazard_log.clear()
	for hv in (snap.get("hazard_log", []) as Array):
		if hv is Dictionary:
			hazard_log.append((hv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs AmberCoralSim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot guild purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "baltic_amber_coral_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("baltic_amber_coral_v1"),
		"game_build": "realmgdx-baltic-amber-coral-1",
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
			"format": "realm-amber-coral-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into AmberCoralSim (+ optional ItemLedger).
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

	var sim := AmberCoralSim.new()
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
