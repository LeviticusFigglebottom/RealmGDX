class_name UnderworldHeistSim
extends RefCounted
## Pure Fixed-Point Integer Underworld Thieves' Guilds, Smuggling Coves, Fences,
## Lockpicking & Watchman Heists Engine natively inside `game/people/underworld/`.
##
## Features:
##   - 3 Rival Underworld Syndicates anchored live to C++ `Chronicle` cities/ports:
##       1. `gutter_crowns`      — The Gutter Crowns (Sewer Cistern Thieves' Guild)
##       2. `salt_fog_smugglers` — Salt-Fog Smugglers (Coastal Sea-Cave Contraband Ring)
##       3. `velvet_hand_ring`   — Velvet Hand Ring (Aristocratic Fence & Provenance Forgers)
##     Each carries live `HeraldryGenerator` stolen/syndicate emblems, chalk thieves'-cant
##     shadow caches, `fence_cut_bp`, turf tension & Watch Heat (`0..10000 bp`).
##   - Casing, Lockpicking Tumblers & Multi-Stage Heist Planner:
##       * `underworld_case_vault` maps guard patrol intervals, lock grade (1..5), pressure-plate
##         trap thresholds & chalk entry marks.
##       * `underworld_execute_heist` couples LIVE to `AstronomyOmensSim` (`new_moon` dark cover
##         bonus vs `full_moon` glare penalty), `WeatherClimateSim` (`fog`/`storm` stealth cover
##         vs `clear` exposure) & `StealthSim` light/alert physics!
##       * Spring-tension tumbler mechanics: `rusty_pick` snaps on high-grade locks (clink alarm!)
##         vs promoted `$i64` `Masterwork Skeleton Pick` (`ItemLedger`) clean extraction.
##   - Real `$i64` `ItemLedger` Hot Goods, Laundering & Watch Confiscation:
##       * Extracted vault heirlooms are minted as promoted `$i64` `ItemLedger` items marked
##         `hot_goods = true` (`stolen_heat_bp > 0`).
##       * Attempting to sell unlaundered `hot_goods` to a `lawful_merchant` triggers IMMEDIATE
##         rejection (`hot_goods_seized`), item confiscation, `TrialSim` bounty & `NoticeFeed`
##         Hue-and-Cry alert!
##       * Laundering at a `syndicate_fence` cools `stolen_heat_bp -> 0` for `fence_cut_bp` and
##         mints a real `$i64` `Laundered Fence Certificate` unlocking clean lawful sale!
##   - Fog-Smuggling Sea-Cave Runs & Syndicate Tribute:
##       * `underworld_smuggle_run` couples to `MaritimeShippingSim`, `WeatherClimateSim` &
##         `AstronomyOmensSim` (`fog` + `new_moon` customs-cutter evasion vs `clear` seizure!).
##       * `underworld_pay_tribute` manages guild tithes, Masterwork Pick requisition, Watch
##         bribery & Syndicate Enforcer Retaliation on defaulted tribute!
##   - Strict 2P Co-op Isolation (`slot 0` vs `slot 1`) & Lossless `$i64` persistence via
##     `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` (`CRIM` chunk).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-underworld-heist-sim/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const MAX_SLOT := 254

## High-bit 64-bit ID domain tags (> 2^53) exercising lossless `$i64` JSON in SaveGame Format-3.
const VAULT_ID_TAG := 0x51 << 56
const HEIST_ID_TAG := 0x52 << 56
const HOT_ITEM_ID_TAG := 0x53 << 56
const CERT_ID_TAG := 0x54 << 56
const SMUGGLE_ID_TAG := 0x55 << 56
const WARRANT_ID_TAG := 0x56 << 56
const COVE_ID_TAG := 0x57 << 56

const UNDERWORLD_COMMANDS := [
	[&"underworld_case_vault",    CommandOps.Route.SIM, ["vault_id"],                       {"vault_id": TYPE_INT}],
	[&"underworld_execute_heist", CommandOps.Route.SIM, ["vault_id", "pick_tier"],          {"vault_id": TYPE_INT, "pick_tier": TYPE_STRING}],
	[&"underworld_fence_goods",   CommandOps.Route.SIM, ["item_id", "channel"],             {"item_id": TYPE_INT, "channel": TYPE_STRING}],
	[&"underworld_smuggle_run",   CommandOps.Route.SIM, ["cove_id", "commodity_id", "qty"], {"cove_id": TYPE_INT, "commodity_id": TYPE_STRING, "qty": TYPE_INT}],
	[&"underworld_pay_tribute",   CommandOps.Route.SIM, ["syndicate_id", "action"],         {"syndicate_id": TYPE_STRING, "action": TYPE_STRING}],
]

const SYNDICATE_ORDER: Array[String] = [
	"gutter_crowns",
	"salt_fog_smugglers",
	"velvet_hand_ring",
]

const SYNDICATE_SPECS := {
	"gutter_crowns": {
		"id": "gutter_crowns",
		"name": "The Gutter Crowns",
		"den_diorama": "sewer_thieves_den",
		"specialty": "lockpicking_and_vaults",
		"base_fence_cut_bp": 2000,
		"tithe_rate_bp": 800,
		"cant_mark": "Three-Point Chalk Crown",
		"banner_charge": "crown",
		"banner_field": "sable",
		"masterwork_pick_cost_cp": 220,
	},
	"salt_fog_smugglers": {
		"id": "salt_fog_smugglers",
		"name": "Salt-Fog Smugglers",
		"den_diorama": "smugglers_sea_cave",
		"specialty": "sea_cave_contraband",
		"base_fence_cut_bp": 2200,
		"tithe_rate_bp": 750,
		"cant_mark": "Chalk Anchor & Mist Wave",
		"banner_charge": "wave",
		"banner_field": "azure",
		"masterwork_pick_cost_cp": 260,
	},
	"velvet_hand_ring": {
		"id": "velvet_hand_ring",
		"name": "Velvet Hand Ring",
		"den_diorama": "fences_backroom_cellar",
		"specialty": "royal_fencing_and_forgery",
		"base_fence_cut_bp": 1600,
		"tithe_rate_bp": 900,
		"cant_mark": "Diamond Ring & Wax Sigil",
		"banner_charge": "stag",
		"banner_field": "purpure",
		"masterwork_pick_cost_cp": 240,
	},
}

const PICK_TIERS := {
	"rusty_pick": {
		"id": "rusty_pick",
		"label": "Bent Rusty Wire Pick",
		"max_clean_grade": 1,
		"quiet_bonus_bp": -3200,
		"snap_risk_over_grade_bp": 10000,
		"requires_ledger_tool": false,
	},
	"iron_pick": {
		"id": "iron_pick",
		"label": "Tempered Iron Lockpick",
		"max_clean_grade": 3,
		"quiet_bonus_bp": 200,
		"snap_risk_over_grade_bp": 6500,
		"requires_ledger_tool": false,
	},
	"masterwork_skeleton_pick": {
		"id": "masterwork_skeleton_pick",
		"label": "Masterwork Skeleton Pick",
		"max_clean_grade": 5,
		"quiet_bonus_bp": 1100,
		"snap_risk_over_grade_bp": 0,
		"requires_ledger_tool": true,
	},
}

const CONTRABAND_SPECS := {
	"silk":   {"id": "silk",   "label": "Banded Eastern Silk Bolts", "buy_cp": 42, "sell_mult_bps": 19500, "maritime_good": "cloth"},
	"brandy": {"id": "brandy", "label": "Hooped Abbey Brandy Casks", "buy_cp": 38, "sell_mult_bps": 18500, "maritime_good": "wine"},
	"amber":  {"id": "amber",  "label": "Unstamped Sea-Amber Coffer", "buy_cp": 58, "sell_mult_bps": 21500, "maritime_good": "amber"},
	"spices": {"id": "spices", "label": "Black-Wax Saffron Crates",  "buy_cp": 50, "sell_mult_bps": 20000, "maritime_good": "spices"},
}

const VAULT_ARCHETYPES := [
	{
		"code": "royal_signet_vault",
		"title": "Royal Signet & Reliquary Vault",
		"diorama": "noble_vault_heist_chamber",
		"lock_grade": 4,
		"patrol_interval_ticks": 18,
		"trap_threshold_bp": 3400,
		"heirloom_id": "royal_signet_crown",
		"heirloom_name": "Royal Signet Crown of the High Keep",
		"heirloom_value_cp": 1400,
		"initial_heat_bp": 8800,
		"syndicate_id": "velvet_hand_ring",
	},
	{
		"code": "guild_counting_vault",
		"title": "Merchant Guild Counting-House Strongroom",
		"diorama": "noble_vault_heist_chamber",
		"lock_grade": 3,
		"patrol_interval_ticks": 22,
		"trap_threshold_bp": 4200,
		"heirloom_id": "gilded_guild_chalice",
		"heirloom_name": "Gilded Merchant Guild Master-Chalice",
		"heirloom_value_cp": 920,
		"initial_heat_bp": 7800,
		"syndicate_id": "gutter_crowns",
	},
	{
		"code": "admiralty_customs_chest",
		"title": "Admiralty Harbor Customs Treasury",
		"diorama": "noble_vault_heist_chamber",
		"lock_grade": 5,
		"patrol_interval_ticks": 14,
		"trap_threshold_bp": 2800,
		"heirloom_id": "admiralty_sapphire_seal",
		"heirloom_name": "Admiralty Great Sapphire Tariff Seal",
		"heirloom_value_cp": 1850,
		"initial_heat_bp": 9400,
		"syndicate_id": "salt_fog_smugglers",
	},
	{
		"code": "barons_silver_cellar",
		"title": "Baron's Silver & Tapestry Muniment Room",
		"diorama": "fences_backroom_cellar",
		"lock_grade": 2,
		"patrol_interval_ticks": 26,
		"trap_threshold_bp": 5000,
		"heirloom_id": "baronial_silver_ewer",
		"heirloom_name": "Baronial Engraved Silver Ewer",
		"heirloom_value_cp": 580,
		"initial_heat_bp": 7200,
		"syndicate_id": "gutter_crowns",
	},
]

const THIEVES_CANT_SIGNS: Array[Dictionary] = [
	{"code": "crown_cache",  "glyph": "Three-Point Crown", "meaning": "Guild safe-house & lockpick cache"},
	{"code": "watch_eye",    "glyph": "Open Chalk Eye",    "meaning": "Heavy Nightwatch lantern patrol ahead"},
	{"code": "fence_diamond","glyph": "Nested Diamond",    "meaning": "Trusted Syndicate Fence cellar"},
	{"code": "fog_beacon",   "glyph": "Wavy Arrow",        "meaning": "Sea-cave landing lit under fog"},
	{"code": "easy_mark",    "glyph": "Split Coin",        "meaning": "Cased vault with mapped patrol gap"},
]

# ---- Authoritative Pure-Integer / String Simulation State (100% $i64 JSON serializable) ----
var world_seed: int = 1
var current_tick: int = 22 * 60   # 22:00 night on Day 0 (New Moon by default!)
var current_day: int = 0
var current_year: int = 104
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_vault_seq: int = 1
var next_heist_seq: int = 1
var next_hot_item_seq: int = 1
var next_cert_seq: int = 1
var next_smuggle_seq: int = 1
var next_warrant_seq: int = 1
var next_cove_seq: int = 1
var next_notice_seq: int = 1

var settlements: Dictionary = {}        # int settlement_id -> Dictionary
var realms: Dictionary = {}             # int realm_id -> Dictionary
var syndicates: Dictionary = {}         # String syndicate_id -> Dictionary
var vaults: Dictionary = {}             # int vault_id ($i64) -> Dictionary
var coves: Dictionary = {}              # int cove_id ($i64) -> Dictionary
var hot_items: Dictionary = {}          # int item_id ($i64) -> Dictionary
var fence_certs: Dictionary = {}        # int cert_id ($i64) -> Dictionary
var slots: Dictionary = {}              # int player_slot -> Dictionary

var heist_log: Array[Dictionary] = []
var smuggle_log: Array[Dictionary] = []
var fence_log: Array[Dictionary] = []
var warrant_log: Array[Dictionary] = []
var tribute_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# ---- Non-Owning Live Cross-Subsystem References (never serialized into JSON) ----
var astronomy_sim: AstronomyOmensSim = null
var weather_sim: WeatherClimateSim = null
var stealth_sim: StealthSim = null
var stealth_volume: VoxelVolume = null
var item_ledger: ItemLedger = null
var maritime_sim: MaritimeShippingSim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 8484848484848484, p_tick: int = 1320, p_year: int = 104) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_world_seed
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _init:250")
	current_tick = maxi(0, p_tick)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _init:251")
	current_year = maxi(1, p_year)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _init:252")
	_sync_day()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _init:253")
	ensure_commands_registered()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _init:254")
	_seed_fallback_world()


static func ensure_commands_registered() -> bool:
	var zzt := Time.get_ticks_usec()
	var all_ok := true
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd ensure_commands_registered:259")
	for row: Array in UNDERWORLD_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd ensure_commands_registered:262")
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _sorted_int_keys:271")
	for k in d.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _sorted_int_keys:273")
	out.sort()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _sorted_int_keys:274")
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _sorted_str_keys:279")
	for k in d.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _sorted_str_keys:281")
	out.sort()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _sorted_str_keys:282")
	return out


@warning_ignore("integer_division")
func _sync_day() -> void:
	var zzt := Time.get_ticks_usec()
	current_day = current_tick / 1440


func _alloc_id64(tag_bits: int, salt_ent: int, seq: int) -> int:
	var zzt := Time.get_ticks_usec()
	var mix := RealmRng.draw_u64(world_seed, salt_ent, RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _alloc_id64:292")
	return tag_bits | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# Live Cross-System Attachments
# ==============================================================================

func attach_astronomy_sim(sim: AstronomyOmensSim) -> void:
	var zzt := Time.get_ticks_usec()
	astronomy_sim = sim


func attach_weather_sim(sim: WeatherClimateSim) -> void:
	var zzt := Time.get_ticks_usec()
	weather_sim = sim


func attach_stealth_sim(sim: StealthSim, vol: VoxelVolume = null) -> void:
	var zzt := Time.get_ticks_usec()
	stealth_sim = sim
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd attach_stealth_sim:309")
	stealth_volume = vol


func attach_item_ledger(ledger: ItemLedger) -> void:
	var zzt := Time.get_ticks_usec()
	item_ledger = ledger


func attach_maritime_sim(sim: MaritimeShippingSim) -> void:
	var zzt := Time.get_ticks_usec()
	maritime_sim = sim


func attach_trial_sim(sim: TrialSim) -> void:
	var zzt := Time.get_ticks_usec()
	trial_sim = sim


func attach_notice_feed(feed: NoticeFeed) -> void:
	var zzt := Time.get_ticks_usec()
	notice_feed = feed
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd attach_notice_feed:326")
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func set_tick(new_tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	current_tick = maxi(0, new_tick)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd set_tick:334")
	_sync_day()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd set_tick:335")
	if astronomy_sim != null:
		var w_st := weather_sim.weather_state if weather_sim != null else "clear"
		astronomy_sim.set_time(current_tick, w_st)


# ==============================================================================
# Live C++ Chronicle Anchoring: Cities, Ports, 3 Rival Syndicates, Vaults & Coves
# ==============================================================================

func _seed_fallback_world() -> void:
	var zzt := Time.get_ticks_usec()
	settlements.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _seed_fallback_world:346")
	realms.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _seed_fallback_world:347")
	realms[1] = {"id": 1, "name": "Crown of Aldermark"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _seed_fallback_world:348")
	realms[2] = {"id": 2, "name": "Free League of Saltreach"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _seed_fallback_world:349")
	settlements[1001] = {"id": 1001, "name": "Aldermark Citadel", "owner": 1, "population": 2600, "tier": 3, "garrison": 95, "is_coastal": false}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _seed_fallback_world:350")
	settlements[1002] = {"id": 1002, "name": "Saltreach Cove",    "owner": 2, "population": 1950, "tier": 2, "garrison": 68, "is_coastal": true}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _seed_fallback_world:351")
	settlements[1003] = {"id": 1003, "name": "Velvetmere Ward",   "owner": 1, "population": 2200, "tier": 3, "garrison": 82, "is_coastal": true}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _seed_fallback_world:352")
	_rebuild_syndicates_vaults_and_coves()


## Anchors all 3 rival Underworld Syndicates, Noble Vaults, and Coastal Smuggling Coves
## directly to real settlements, realms, and garrisons from a live C++ `Chronicle` instance!
@warning_ignore("integer_division")
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:361")
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:362")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:365")
	if chronicle.has_method(&"get_tick"):
		var ct := int(chronicle.call(&"get_tick"))
		if ct > 0:
			current_tick = ct
			_sync_day()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:370")
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:372")
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = str(chronicle.call(&"state_hash"))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:375")
	realms.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:376")
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv: Variant in (raw_r as Array):
				if rv is Dictionary and (rv as Dictionary).has("id"):
					var rd: Dictionary = rv
					var rid := int(rd["id"])
					realms[rid] = {
						"id": rid,
						"name": String(rd.get("name", "Realm #%d" % rid)),
					}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:388")
	settlements.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:389")
	var parsed_setls: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:390")
	for sv: Variant in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			parsed_setls.append(sv as Dictionary)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:393")
	parsed_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:395")
	for idx in parsed_setls.size():
		var sd: Dictionary = parsed_setls[idx]
		var sid := int(sd["id"])
		var pop := maxi(120, int(sd.get("population", sd.get("pop", 600))))
		var tier := clampi(int(sd.get("tier", 1 + (pop / 800))), 1, 4)
		var owner := int(sd.get("owner", 1))
		if owner == 0:
			owner = 1
		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "City #%d" % sid)),
			"owner": owner,
			"population": pop,
			"tier": tier,
			"garrison": maxi(24, (pop / 28) + tier * 14),
			"is_coastal": (idx % 2 == 1) or (parsed_setls.size() <= 2),
		}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:413")
	chronicle_bound = true
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:414")
	_rebuild_syndicates_vaults_and_coves()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd sync_from_chronicle:415")
	return {
		"ok": true,
		"chronicle_bound": true,
		"realms_loaded": realms.size(),
		"settlements_loaded": settlements.size(),
		"syndicates_anchored": syndicates.size(),
		"vaults_anchored": vaults.size(),
		"coves_anchored": coves.size(),
	}


func _rebuild_syndicates_vaults_and_coves() -> void:
	var zzt := Time.get_ticks_usec()
	syndicates.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:428")
	vaults.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:429")
	coves.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:430")
	next_vault_seq = 1
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:431")
	next_cove_seq = 1

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:433")
	var sids := _sorted_int_keys(settlements)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:434")
	if sids.is_empty():
		return

	# Sort settlements by population descending (tie-break by id asc) to anchor Syndicates to richest cities!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:438")
	var rich_sids: Array[int] = sids.duplicate()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:439")
	rich_sids.sort_custom(func(a: int, b: int) -> bool:
		var pa := int((settlements[a] as Dictionary)["population"])
		var pb := int((settlements[b] as Dictionary)["population"])
		if pa != pb:
			return pa > pb
		return a < b
	)

	# 1. Anchor all 3 Rival Underworld Syndicates with HeraldryGenerator emblems & thieves'-cant shadow caches
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:448")
	for i in SYNDICATE_ORDER.size():
		var syn_id := SYNDICATE_ORDER[i]
		var spec: Dictionary = SYNDICATE_SPECS[syn_id]
		var anchor_sid := int(rich_sids[i % rich_sids.size()])
		var sett: Dictionary = settlements[anchor_sid]
		var arms_ent := RealmRng.hash_string("syndicate:%s:%d" % [syn_id, anchor_sid]) & 0x7FFFFFFF
		var arms := HeraldryGenerator.generate_arms(world_seed, arms_ent, "imperial", {
			"entity_kind": "faction",
			"entity_name": String(spec["name"]),
			"charge": String(spec["banner_charge"]),
			"field_primary": String(spec["banner_field"]),
		})
		var caches: Array[Dictionary] = []
		for ci in 3:
			var sign: Dictionary = THIEVES_CANT_SIGNS[(i + ci) % THIEVES_CANT_SIGNS.size()]
			caches.append({
				"cache_code": "%s_drop_%d" % [syn_id, ci + 1],
				"settlement_id": anchor_sid,
				"cant_sign": String(sign["glyph"]),
				"meaning": String(sign["meaning"]),
			})
		syndicates[syn_id] = {
			"id": syn_id,
			"name": String(spec["name"]),
			"den_diorama": String(spec["den_diorama"]),
			"specialty": String(spec["specialty"]),
			"settlement_id": anchor_sid,
			"settlement_name": String(sett["name"]),
			"realm_id": int(sett["owner"]),
			"fence_cut_bp": int(spec["base_fence_cut_bp"]),
			"tithe_rate_bp": int(spec["tithe_rate_bp"]),
			"watch_heat_bps": 1200 + i * 250,
			"turf_tension_bps": 2400 + i * 350,
			"cant_mark": String(spec["cant_mark"]),
			"masterwork_pick_cost_cp": int(spec["masterwork_pick_cost_cp"]),
			"shadow_caches": caches,
			"arms": arms,
			"arms_hash": String(arms["arms_hash"]),
			"blazon": String(arms["blazon"]),
			"total_laundered_cp": 0,
			"total_tribute_collected_cp": 0,
		}

	# 2. Anchor 4 Chronicle Noble/Guild Target Vaults (grades 2..5) with HeraldryGenerator house crests!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:492")
	for vi in VAULT_ARCHETYPES.size():
		var arch: Dictionary = VAULT_ARCHETYPES[vi]
		var target_sid := int(rich_sids[vi % rich_sids.size()])
		var sett: Dictionary = settlements[target_sid]
		var vid := _alloc_id64(VAULT_ID_TAG, target_sid ^ (vi + 17), next_vault_seq)
		next_vault_seq += 1
		var h_ent := RealmRng.hash_string("vault_house:%s:%d" % [String(arch["code"]), target_sid]) & 0x7FFFFFFF
		var house_arms := HeraldryGenerator.generate_arms(world_seed, h_ent, "imperial", {
			"entity_kind": "dynasty",
			"entity_name": "%s Treasury" % String(sett["name"]),
			"charge": "crown" if vi == 0 else ("tower" if vi == 1 else ("wave" if vi == 2 else "lion")),
		})
		vaults[vid] = {
			"vault_id": vid,
			"code": String(arch["code"]),
			"title": "%s (%s)" % [String(arch["title"]), String(sett["name"])],
			"diorama": String(arch["diorama"]),
			"settlement_id": target_sid,
			"settlement_name": String(sett["name"]),
			"realm_id": int(sett["owner"]),
			"garrison_strength": int(sett["garrison"]),
			"syndicate_id": String(arch["syndicate_id"]),
			"lock_grade": int(arch["lock_grade"]),
			"patrol_interval_ticks": int(arch["patrol_interval_ticks"]),
			"trap_threshold_bp": int(arch["trap_threshold_bp"]),
			"heirloom_id": String(arch["heirloom_id"]),
			"heirloom_name": String(arch["heirloom_name"]),
			"heirloom_value_cp": int(arch["heirloom_value_cp"]),
			"initial_heat_bp": int(arch["initial_heat_bp"]),
			"house_arms": house_arms,
			"house_blazon": String(house_arms["blazon"]),
			"times_hit": 0,
			"lockdown_active": false,
			"lockdown_slot_culprits": [],
		}

	# 3. Anchor Coastal Smuggling Coves (`smugglers_sea_cave`) to Chronicle coastal ports!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:529")
	var cove_count := mini(3, rich_sids.size())
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _rebuild_syndicates_vaults_and_coves:530")
	for ci in cove_count:
		var c_sid := int(rich_sids[(ci + 1) % rich_sids.size()])
		var sett: Dictionary = settlements[c_sid]
		var cid := _alloc_id64(COVE_ID_TAG, c_sid ^ (ci + 53), next_cove_seq)
		next_cove_seq += 1
		coves[cid] = {
			"cove_id": cid,
			"name": "%s Smugglers' Sea-Cave" % String(sett["name"]),
			"settlement_id": c_sid,
			"settlement_name": String(sett["name"]),
			"realm_id": int(sett["owner"]),
			"syndicate_id": "salt_fog_smugglers",
			"diorama": "smugglers_sea_cave",
			"signal_beacon_lit": true,
			"customs_cutter_patrol_bp": 6500,
			"successful_landings": 0,
			"seizures": 0,
		}


# ==============================================================================
# Player Slot Lifecycle (Strict 2+ Player Isolation: ZERO Singletons!)
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 1200,
	stealth_skill: int = 55,
	lockpick_skill: int = 55
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean := display_name.strip_edges()
	if clean == "":
		clean = "Rogue_%d" % slot_id

	var stand_map := {}
	for sid_k: String in SYNDICATE_ORDER:
		stand_map[sid_k] = 1500  # 15% starting initiate standing

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id if person_id != 0 else ((0x50 << 56) | (slot_id + 1)),
		"name": clean,
		"coin_cp": start_coin_cp,
		"stealth_skill": clampi(stealth_skill, 0, 100),
		"lockpick_skill": clampi(lockpick_skill, 0, 100),
		"watch_heat_bps": 0,
		"bounty_cp": 0,
		"wanted": false,
		"hue_and_cry_active": false,
		"confiscations_count": 0,
		"customs_seizures_count": 0,
		"heists_completed": 0,
		"heists_silent": 0,
		"heists_botched": 0,
		"picks_snapped": 0,
		"masterwork_pick_ids": [],       # Array[int] ($i64 ItemLedger IDs)
		"cased_vaults": {},              # str(vault_id) -> casing dossier Dictionary
		"hot_item_ids": [],              # Array[int] ($i64)
		"laundered_cert_ids": [],        # Array[int] ($i64)
		"syndicate_standing_bp": stand_map,
		"tribute_owed_cp": {},           # syndicate_id -> int cp
		"tribute_paid_cp": 0,
		"enforcer_lockout": {},          # syndicate_id -> bool
		"enforcer_retaliations": 0,
		"fence_fees_paid_cp": 0,
		"clean_sales_cp": 0,
		"smuggle_runs_clean": 0,
		"smuggle_profit_cp": 0,
		"warrant_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, start_coin_cp, 10)
	return {"ok": true, "slot_id": slot_id}


func has_slot(slot_id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(slot_id):
		return {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd get_slot_state:622")
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not slots.has(slot_id):
		return ""
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd slot_hash:628")
	return RealmRng.hash_variant(slots[slot_id])


# ==============================================================================
# Live Environment Telemetry: AstronomyOmensSim + WeatherClimateSim + StealthSim
# ==============================================================================

## Queries live `AstronomyOmensSim`, `WeatherClimateSim`, and `StealthSim` (when attached)
## returning pure fixed-point integer nocturnal light, lunar phase, fog cover & tide telemetry!
@warning_ignore("integer_division")
func evaluate_heist_environment(slot_id: int, vault_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var weather_st := "clear"
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:640")
	var vis_m := 800
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:641")
	var wind_dkts := 80
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:642")
	if weather_sim != null:
		weather_st = String(weather_sim.weather_state)
		vis_m = int(weather_sim.visibility_m)
		wind_dkts = int(weather_sim.wind_speed_dkts)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:647")
	var lunar_phase := "new_moon"
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:648")
	var lunar_illum_bp := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:649")
	var nocturnal_light_bp := 700
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:650")
	var astro_shadow_bonus_bp := 2500
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:651")
	var is_night := true
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:652")
	var tide_mm := 400
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:653")
	var sea_cave_open := true
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:654")
	if astronomy_sim != null:
		var eph := astronomy_sim.get_ephemeris_at_tick(current_tick, weather_st)
		lunar_phase = String(eph["lunar_phase"])
		lunar_illum_bp = int(eph["lunar_illumination_bps"])
		nocturnal_light_bp = int(eph["nocturnal_light_bps"])
		astro_shadow_bonus_bp = int(eph["stealth_shadow_bonus_bps"])
		var h := int(eph["hour"])
		is_night = (h <= 4 or h >= 21)
		var tide_d: Dictionary = eph["tide"]
		tide_mm = int(tide_d["tide_level_mm"])
		sea_cave_open = bool(tide_d["sea_cave_accessible"]) or bool(tide_d["daily_sea_cave_window"])
	else:
		var lday := posmod(current_day, 28)
		lunar_phase = AstronomyOmensSim.phase_name_for_lunar_day(lday)
		lunar_illum_bp = AstronomyOmensSim.illumination_bps_for_day(current_day)
		var h := posmod(current_tick, 1440) / 60
		is_night = (h <= 4 or h >= 21)
		nocturnal_light_bp = (700 + (lunar_illum_bp * 3500) / BPS_SCALE) if is_night else 9200
		astro_shadow_bonus_bp = maxi(0, 3200 - nocturnal_light_bp) if is_night else 0

	# Weather stealth cover bonus (bp): dense fog & storm mask sight & footsteps; clear sky exposes!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:675")
	var weather_cover_bp := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:676")
	match weather_st:
		"fog":
			weather_cover_bp = 2200
		"storm", "blizzard":
			weather_cover_bp = 2000
		"rain", "snow":
			weather_cover_bp = 1100
		"overcast":
			weather_cover_bp = 600
		"clear", "heatwave":
			weather_cover_bp = -1400
		_:
			weather_cover_bp = 0

	# Moonlight glare penalty peaks at Full Moon (+2200 bp) and vanishes at New Moon (0 bp)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:691")
	var moon_glare_penalty_bp := (lunar_illum_bp * 2200) / BPS_SCALE
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:692")
	var daylight_penalty_bp := 0 if is_night else 2600

	# Live StealthSim exposure check when attached!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:695")
	var stealth_exposure_bp := clampi((nocturnal_light_bp * (BPS_SCALE - maxi(0, weather_cover_bp))) / BPS_SCALE, 300, BPS_SCALE)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:696")
	if stealth_sim != null:
		var amb_01 := clampf(float(nocturnal_light_bp) / float(BPS_SCALE), 0.04, 1.0)
		if weather_st == "fog":
			amb_01 = clampf(amb_01 * 0.55, 0.03, 1.0)
		stealth_sim.set_ambient_light(amb_01)
		var skill_v := int((slots.get(slot_id, {}) as Dictionary).get("stealth_skill", 55))
		var posture := "crouch" if (has_slot(slot_id) and (slots[slot_id]["cased_vaults"] as Dictionary).has(str(vault_id))) else "stand"
		stealth_sim.set_actor_slot(slot_id, Vector3(3.6, 0.0, 3.4), posture, true, "stone", 0.0, 0.85, 0.75, skill_v)
		var exp_d := stealth_sim.compute_light_exposure(slot_id, stealth_volume)
		if bool(exp_d.get("ok", false)):
			stealth_exposure_bp = clampi(int(round(float(exp_d["exposure"]) * float(BPS_SCALE))), 300, BPS_SCALE)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd evaluate_heist_environment:708")
	return {
		"tick": current_tick,
		"is_night": is_night,
		"weather_state": weather_st,
		"visibility_m": vis_m,
		"wind_speed_dkts": wind_dkts,
		"lunar_phase": lunar_phase,
		"lunar_illumination_bps": lunar_illum_bp,
		"nocturnal_light_bps": nocturnal_light_bp,
		"astro_shadow_bonus_bp": astro_shadow_bonus_bp,
		"moon_glare_penalty_bp": moon_glare_penalty_bp,
		"weather_cover_bp": weather_cover_bp,
		"daylight_penalty_bp": daylight_penalty_bp,
		"stealth_exposure_bp": stealth_exposure_bp,
		"tide_level_mm": tide_mm,
		"sea_cave_accessible": sea_cave_open,
	}


# ==============================================================================
# CommandOps / CommandBus Dispatch (All 5 Slot-Scoped Underworld Commands)
# ==============================================================================

func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd submit_command:734")
	var chk := CommandOps.check_args(op, args)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd submit_command:735")
	if chk != "":
		return {"ok": false, "error": chk}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd submit_command:737")
	match op:
		&"underworld_case_vault":
			return _cmd_case_vault(slot_id, args)
		&"underworld_execute_heist":
			return _cmd_execute_heist(slot_id, args)
		&"underworld_fence_goods":
			return _cmd_fence_goods(slot_id, args)
		&"underworld_smuggle_run":
			return _cmd_smuggle_run(slot_id, args)
		&"underworld_pay_tribute":
			return _cmd_pay_tribute(slot_id, args)
		_:
			return {"ok": false, "error": "unsupported_underworld_op:%s" % String(op)}


func execute_command(cmd: GameCommand) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd execute_command:755")
	return submit_command(cmd.slot, cmd.op, cmd.args)


# ==============================================================================
# COMMAND 1: underworld_case_vault (Patrol Mapping, Lock Grade & Trap Blueprint)
# ==============================================================================

func _cmd_case_vault(slot_id: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vault_id := int(args["vault_id"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:764")
	if not vaults.has(vault_id):
		return {"ok": false, "error": "unknown_vault_id"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:767")
	var v: Dictionary = vaults[vault_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:768")
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:769")
	var env := evaluate_heist_environment(slot_id, vault_id)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:771")
	var casing_dossier := {
		"vault_id": vault_id,
		"vault_title": String(v["title"]),
		"cased_tick": current_tick,
		"lock_grade": int(v["lock_grade"]),
		"patrol_interval_ticks": int(v["patrol_interval_ticks"]),
		"trap_threshold_bp": int(v["trap_threshold_bp"]),
		"recommended_pick": "masterwork_skeleton_pick" if int(v["lock_grade"]) >= 4 else "iron_pick",
		"optimal_window": "new_moon + fog (night)",
		"cant_mark_left": "Split Coin (Cased Entry Mapped)",
		"casing_stealth_bonus_bp": 2200,
		"trap_disarm_bonus_bp": 1500,
		"observed_lunar_phase": String(env["lunar_phase"]),
		"observed_weather": String(env["weather_state"]),
	}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:786")
	(sl["cased_vaults"] as Dictionary)[str(vault_id)] = casing_dossier
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:787")
	sl["command_seq"] = int(sl["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:789")
	command_history.append({
		"op": "underworld_case_vault",
		"slot_id": slot_id,
		"vault_id": vault_id,
		"lock_grade": int(v["lock_grade"]),
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_case_vault:796")
	return {
		"ok": true,
		"slot_id": slot_id,
		"vault_id": vault_id,
		"dossier": casing_dossier.duplicate(true),
		"environment": env,
	}


# ==============================================================================
# COMMAND 2: underworld_execute_heist (Lockpicking Tumblers + Astro/Weather Stealth + $i64 Hot Goods!)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_execute_heist(slot_id: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vault_id := int(args["vault_id"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:812")
	var pick_tier := String(args["pick_tier"]).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:813")
	if not vaults.has(vault_id):
		return {"ok": false, "error": "unknown_vault_id"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:815")
	if not PICK_TIERS.has(pick_tier):
		return {"ok": false, "error": "unknown_pick_tier:%s" % pick_tier}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:818")
	var v: Dictionary = vaults[vault_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:819")
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:820")
	var pspec: Dictionary = PICK_TIERS[pick_tier]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:821")
	var lock_grade := int(v["lock_grade"])

	# Verify Masterwork Skeleton Pick ownership in slot's toolkit / ItemLedger!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:824")
	var used_pick_item_id := int(args.get("pick_item_id", 0))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:825")
	if bool(pspec["requires_ledger_tool"]):
		var owned_picks: Array = sl["masterwork_pick_ids"]
		if used_pick_item_id == 0 and not owned_picks.is_empty():
			used_pick_item_id = int(owned_picks[0])
		if used_pick_item_id == 0 or not (used_pick_item_id in owned_picks):
			return {"ok": false, "error": "missing_masterwork_skeleton_pick"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:832")
	var env := evaluate_heist_environment(slot_id, vault_id)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:833")
	var is_cased := (sl["cased_vaults"] as Dictionary).has(str(vault_id))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:834")
	var heist_id := _alloc_id64(HEIST_ID_TAG, vault_id ^ (slot_id * 131071), next_heist_seq)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:835")
	next_heist_seq += 1

	# 1. Stage 1 — Lockpicking Tumbler Resolution (spring-tension & pick-snap check!)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:838")
	var max_clean := int(pspec["max_clean_grade"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:839")
	var pick_snapped := false
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:840")
	var tumblers_picked := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:841")
	var lock_opened := false

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:843")
	if lock_grade <= max_clean:
		tumblers_picked = lock_grade
		lock_opened = true
		# Apply genuine tool durability wear to Masterwork Skeleton Pick in ItemLedger!
		if used_pick_item_id != 0 and item_ledger != null and item_ledger.is_slot_active(slot_id):
			var pick_model := item_ledger.get_item(slot_id, used_pick_item_id)
			if pick_model != null:
				pick_model.apply_wear(8, current_tick, current_year, int(sl["person_id"]), String(sl["name"]), String(v["settlement_name"]), "Picked Grade-%d vault tumblers" % lock_grade)
	else:
		var snap_chance_bp := int(pspec["snap_risk_over_grade_bp"])
		if is_cased:
			snap_chance_bp = maxi(0, snap_chance_bp - 1000)
		var snap_roll := RealmRng.draw_int_range(world_seed, heist_id, RealmRng.STREAM_PLR_GAMBLE, current_tick, 1, 0, BPS_SCALE - 1)
		if snap_chance_bp >= BPS_SCALE or snap_roll < snap_chance_bp:
			pick_snapped = true
			tumblers_picked = maxi(0, max_clean)
			lock_opened = false
			sl["picks_snapped"] = int(sl["picks_snapped"]) + 1
		else:
			tumblers_picked = lock_grade
			lock_opened = true

	# 2. Stage 2 — Live Astronomy + Weather + Casing + Pressure-Plate Detection Risk (fixed-point bp)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:866")
	var base_risk_bp := 2600 + lock_grade * 850
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:867")
	var casing_bonus_bp := 2200 if is_cased else 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:868")
	var astro_cover_bp := int(env["astro_shadow_bonus_bp"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:869")
	var moon_glare_bp := int(env["moon_glare_penalty_bp"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:870")
	var weather_cover_bp := int(env["weather_cover_bp"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:871")
	var daylight_bp := int(env["daylight_penalty_bp"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:872")
	var pick_quiet_bp := int(pspec["quiet_bonus_bp"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:873")
	var snap_clink_bp := 3200 if pick_snapped else 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:874")
	var skill_cover_bp := int(sl["stealth_skill"]) * 20
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:875")
	var prior_heat_bp := int(sl["watch_heat_bps"]) / 3

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:877")
	var detection_risk_bp := clampi(
		base_risk_bp
		- casing_bonus_bp
		- astro_cover_bp
		+ moon_glare_bp
		- weather_cover_bp
		+ daylight_bp
		- pick_quiet_bp
		+ snap_clink_bp
		- skill_cover_bp
		+ prior_heat_bp,
		0,
		BPS_SCALE
	)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:892")
	var det_roll := RealmRng.draw_int_range(world_seed, heist_id, RealmRng.STREAM_PPL_WITNESS, current_tick, 2, 0, BPS_SCALE - 1)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:893")
	var alarm_triggered := (detection_risk_bp >= BPS_SCALE) or (detection_risk_bp > 0 and det_roll < detection_risk_bp)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:894")
	var pressure_plate_tripped := alarm_triggered and (not is_cased)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:896")
	var sid := int(v["settlement_id"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:897")
	var syn_id := String(v["syndicate_id"])

	# 3. Stage 3 — Outcome Resolution (Silent Ghost Extraction vs Loud Watch Alarm & Pursuit!)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:900")
	var extracted_item_id := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:901")
	var bounty_added_cp := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:902")
	var heat_added_bp := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:903")
	var trial_crime_id := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:904")
	var outcome := "silent_extraction"

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:906")
	if lock_opened and not alarm_triggered:
		# SILENT GHOST EXTRACTION! Mint promoted `$i64` hot_goods heirloom into ItemLedger!
		outcome = "silent_extraction"
		extracted_item_id = _mint_stolen_heirloom(slot_id, v, heist_id)
		sl["heists_completed"] = int(sl["heists_completed"]) + 1
		sl["heists_silent"] = int(sl["heists_silent"]) + 1
		v["times_hit"] = int(v["times_hit"]) + 1
		# Accrue modest guild tithe owed to the local Syndicate
		var tithe_rate := int((syndicates.get(syn_id, {"tithe_rate_bp": 800}) as Dictionary)["tithe_rate_bp"])
		var tithe_cp := maxi(30, (int(v["heirloom_value_cp"]) * tithe_rate) / BPS_SCALE)
		var tow: Dictionary = sl["tribute_owed_cp"]
		tow[syn_id] = int(tow.get(syn_id, 0)) + tithe_cp
		_emit_notice_deed(slot_id, "LockPicked", sid,
			"Ghost extraction at %s (%s, %s): lifted '%s' with zero Watch alarm." % [
				String(v["title"]), String(env["lunar_phase"]), String(env["weather_state"]), String(v["heirloom_name"])
			], {"witnessed": false, "traced_to_player": false})
	elif lock_opened and alarm_triggered:
		# NOISY SMASH-AND-GRAB EXTRACTION: got away with the hot heirloom, BUT Watch Hue-and-Cry is triggered!
		outcome = "noisy_escape_alarm"
		extracted_item_id = _mint_stolen_heirloom(slot_id, v, heist_id)
		sl["heists_completed"] = int(sl["heists_completed"]) + 1
		sl["heists_botched"] = int(sl["heists_botched"]) + 1
		v["times_hit"] = int(v["times_hit"]) + 1
		v["lockdown_active"] = true
		if not (slot_id in (v["lockdown_slot_culprits"] as Array)):
			(v["lockdown_slot_culprits"] as Array).append(slot_id)
		heat_added_bp = 4200
		bounty_added_cp = maxi(260, int(v["heirloom_value_cp"]) / 3)
		trial_crime_id = _trigger_watch_hue_and_cry(slot_id, sid, heist_id, "vault_break_in_alarm", bounty_added_cp, heat_added_bp,
			"HUE AND CRY! %s triggered the Nightwatch alarm at %s (%s / %s)! Bounty +%d cp!" % [
				String(sl["name"]), String(v["title"]), String(env["lunar_phase"]), String(env["weather_state"]), bounty_added_cp
			])
	else:
		# BOTCHED LOCKPICK SNAP / ABORTED BREAK-IN: Watch lockdown + Hue-and-Cry + NO vault loot!
		outcome = "pick_snapped_alarm" if (pick_snapped and alarm_triggered) else ("pick_snapped_retreat" if pick_snapped else "aborted_alarm")
		sl["heists_botched"] = int(sl["heists_botched"]) + 1
		if alarm_triggered:
			v["lockdown_active"] = true
			if not (slot_id in (v["lockdown_slot_culprits"] as Array)):
				(v["lockdown_slot_culprits"] as Array).append(slot_id)
			heat_added_bp = 4600
			bounty_added_cp = maxi(320, int(v["heirloom_value_cp"]) / 4)
			trial_crime_id = _trigger_watch_hue_and_cry(slot_id, sid, heist_id, "botched_vault_break_in", bounty_added_cp, heat_added_bp,
				"WATCH LOCKDOWN! %s snapped a %s in %s under %s/%s — Watch pursuit & +%d cp bounty!" % [
					String(sl["name"]), pick_tier, String(v["title"]), String(env["lunar_phase"]), String(env["weather_state"]), bounty_added_cp
				])
		else:
			heat_added_bp = 800
			sl["watch_heat_bps"] = mini(BPS_SCALE, int(sl["watch_heat_bps"]) + heat_added_bp)

	# Force live StealthSim alert for THIS slot only if alarm triggered!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:957")
	if alarm_triggered and stealth_sim != null:
		if not stealth_sim.observers_by_id.has(901):
			stealth_sim.add_observer(901, "Vault Nightwatch Captain", "guard", Vector3(2.2, 0.0, 4.4), Vector3(0.4, 0.0, -0.9))
		stealth_sim.force_alert(901, slot_id, Vector3(3.6, 0.0, 3.4), outcome)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:962")
	sl["command_seq"] = int(sl["command_seq"]) + 1
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:963")
	var rec := {
		"heist_id": heist_id,
		"slot_id": slot_id,
		"vault_id": vault_id,
		"vault_title": String(v["title"]),
		"pick_tier": pick_tier,
		"cased": is_cased,
		"lock_grade": lock_grade,
		"tumblers_picked": tumblers_picked,
		"pick_snapped": pick_snapped,
		"lock_opened": lock_opened,
		"detection_risk_bp": detection_risk_bp,
		"alarm_triggered": alarm_triggered,
		"pressure_plate_tripped": pressure_plate_tripped,
		"lunar_phase": String(env["lunar_phase"]),
		"weather_state": String(env["weather_state"]),
		"stealth_exposure_bp": int(env["stealth_exposure_bp"]),
		"outcome": outcome,
		"extracted_item_id": extracted_item_id,
		"heat_added_bp": heat_added_bp,
		"bounty_added_cp": bounty_added_cp,
		"trial_crime_id": trial_crime_id,
		"tick": current_tick,
	}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:987")
	heist_log.append(rec)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:988")
	command_history.append({
		"op": "underworld_execute_heist",
		"slot_id": slot_id,
		"heist_id": heist_id,
		"outcome": outcome,
		"extracted_item_id": extracted_item_id,
		"alarm_triggered": alarm_triggered,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_execute_heist:997")
	return {
		"ok": lock_opened,
		"error": "" if lock_opened else outcome,
		"slot_id": slot_id,
		"heist_id": heist_id,
		"outcome": outcome,
		"lock_opened": lock_opened,
		"pick_snapped": pick_snapped,
		"tumblers_picked": tumblers_picked,
		"detection_risk_bp": detection_risk_bp,
		"alarm_triggered": alarm_triggered,
		"pressure_plate_tripped": pressure_plate_tripped,
		"extracted_item_id": extracted_item_id,
		"heat_added_bp": heat_added_bp,
		"bounty_added_cp": bounty_added_cp,
		"trial_crime_id": trial_crime_id,
		"environment": env,
	}


# ==============================================================================
# COMMAND 3: underworld_fence_goods (Hot Goods Laundering vs Lawful Confiscation!)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_fence_goods(slot_id: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var item_id := int(args["item_id"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1024")
	var channel := String(args["channel"]).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1025")
	if not hot_items.has(item_id):
		return {"ok": false, "error": "unknown_item_id"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1028")
	var hi: Dictionary = hot_items[item_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1029")
	if int(hi["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_owner_slot"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1031")
	if bool(hi["confiscated"]):
		return {"ok": false, "error": "item_already_confiscated"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1033")
	if bool(hi["sold"]):
		return {"ok": false, "error": "item_already_sold"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1036")
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1037")
	var sid := int(hi["origin_settlement_id"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1038")
	var val_cp := int(hi["appraised_value_cp"])

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1040")
	if channel == "lawful_merchant":
		# CASE A: Unlaundered Hot Goods -> IMMEDIATE Watch Alert, Rejection & Physical Confiscation!
		if bool(hi["hot_goods"]) or int(hi["stolen_heat_bp"]) > 0:
			hi["confiscated"] = true
			hi["confiscated_tick"] = current_tick
			sl["confiscations_count"] = int(sl["confiscations_count"]) + 1
			(sl["hot_item_ids"] as Array).erase(item_id)

			# Physically confiscate item from canonical ItemLedger!
			if item_ledger != null and item_ledger.is_slot_active(slot_id):
				var ldst: Dictionary = item_ledger.slot_state(slot_id)
				(ldst["items"] as Dictionary).erase(item_id)
				(ldst["promoted_item_ids"] as Array).erase(item_id)
				item_ledger._recompute_encumbrance(ldst)

			var heat_add := 3400
			var bounty_add := maxi(220, (val_cp * 35) / 100)
			var wid := _alloc_id64(WARRANT_ID_TAG, item_id ^ slot_id, next_warrant_seq)
			next_warrant_seq += 1
			var crime_id := _trigger_watch_hue_and_cry(slot_id, sid, wid, "fencing_hot_goods", bounty_add, heat_add,
				"HOT GOODS SEIZED! Lawful merchant spotted stolen hallmark on '%s' — confiscated by Watch! Bounty +%d cp!" % [
					String(hi["display_name"]), bounty_add
				], true)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			var log_rec := {
				"action": "lawful_merchant_seizure",
				"slot_id": slot_id,
				"item_id": item_id,
				"display_name": String(hi["display_name"]),
				"stolen_heat_bp": int(hi["stolen_heat_bp"]),
				"confiscated": true,
				"bounty_added_cp": bounty_add,
				"trial_crime_id": crime_id,
				"tick": current_tick,
			}
			fence_log.append(log_rec)
			command_history.append({
				"op": "underworld_fence_goods",
				"slot_id": slot_id,
				"item_id": item_id,
				"channel": channel,
				"outcome": "hot_goods_seized",
				"tick": current_tick,
			})
			return {
				"ok": false,
				"error": "hot_goods_seized",
				"slot_id": slot_id,
				"item_id": item_id,
				"confiscated": true,
				"bounty_added_cp": bounty_add,
				"heat_added_bp": heat_add,
				"trial_crime_id": crime_id,
			}

		# CASE B: Laundered Clean Goods (`stolen_heat_bp == 0`) -> Full Market Price Sale, ZERO Heat!
		hi["sold"] = true
		hi["sold_tick"] = current_tick
		hi["sold_price_cp"] = val_cp
		sl["coin_cp"] = int(sl["coin_cp"]) + val_cp
		sl["clean_sales_cp"] = int(sl["clean_sales_cp"]) + val_cp
		(sl["hot_item_ids"] as Array).erase(item_id)
		sl["command_seq"] = int(sl["command_seq"]) + 1

		if item_ledger != null and item_ledger.is_slot_active(slot_id):
			var ldst: Dictionary = item_ledger.slot_state(slot_id)
			(ldst["items"] as Dictionary).erase(item_id)
			(ldst["promoted_item_ids"] as Array).erase(item_id)
			item_ledger._recompute_encumbrance(ldst)

		fence_log.append({
			"action": "lawful_clean_sale",
			"slot_id": slot_id,
			"item_id": item_id,
			"display_name": String(hi["display_name"]),
			"payout_cp": val_cp,
			"forged_cert_id": int(hi["forged_cert_id"]),
			"tick": current_tick,
		})
		command_history.append({
			"op": "underworld_fence_goods",
			"slot_id": slot_id,
			"item_id": item_id,
			"channel": channel,
			"outcome": "clean_sale",
			"payout_cp": val_cp,
			"tick": current_tick,
		})
		return {
			"ok": true,
			"slot_id": slot_id,
			"item_id": item_id,
			"channel": channel,
			"payout_cp": val_cp,
			"forged_cert_id": int(hi["forged_cert_id"]),
			"watch_heat_bps": int(sl["watch_heat_bps"]),
		}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1139")
	if channel == "syndicate_fence":
		var syn_id := String(args.get("syndicate_id", String(hi["syndicate_id"]))).strip_edges().to_lower()
		if not syndicates.has(syn_id):
			syn_id = "velvet_hand_ring"
		if bool((sl["enforcer_lockout"] as Dictionary).get(syn_id, false)):
			return {"ok": false, "error": "syndicate_fence_locked_enforcer_retaliation", "syndicate_id": syn_id}

		var syn: Dictionary = syndicates[syn_id]
		var standing_bp := int((sl["syndicate_standing_bp"] as Dictionary).get(syn_id, 1500))
		var stand_discount_bp := mini(400, standing_bp / 15)
		var eff_cut_bp := clampi(int(syn["fence_cut_bp"]) - stand_discount_bp, 1000, 3500)
		var fence_fee_cp := maxi(25, (val_cp * eff_cut_bp) / BPS_SCALE)
		var mode := String(args.get("mode", "launder")).strip_edges().to_lower()

		if mode == "sell_fenced":
			var net_payout := maxi(10, val_cp - fence_fee_cp)
			hi["stolen_heat_bp"] = 0
			hi["hot_goods"] = false
			hi["laundered"] = true
			hi["sold"] = true
			hi["sold_price_cp"] = net_payout
			sl["coin_cp"] = int(sl["coin_cp"]) + net_payout
			sl["fence_fees_paid_cp"] = int(sl["fence_fees_paid_cp"]) + fence_fee_cp
			(sl["hot_item_ids"] as Array).erase(item_id)
			syn["total_laundered_cp"] = int(syn["total_laundered_cp"]) + val_cp
			sl["command_seq"] = int(sl["command_seq"]) + 1
			if item_ledger != null and item_ledger.is_slot_active(slot_id):
				var ldst: Dictionary = item_ledger.slot_state(slot_id)
				(ldst["items"] as Dictionary).erase(item_id)
				(ldst["promoted_item_ids"] as Array).erase(item_id)
				item_ledger._recompute_encumbrance(ldst)
			return {
				"ok": true,
				"slot_id": slot_id,
				"item_id": item_id,
				"mode": "sell_fenced",
				"syndicate_id": syn_id,
				"fence_cut_bp": eff_cut_bp,
				"fence_fee_cp": fence_fee_cp,
				"payout_cp": net_payout,
				"stolen_heat_bp": 0,
			}

		# Default mode == "launder": cool `stolen_heat_bp -> 0` + mint `$i64` Laundered Fence Certificate!
		if int(sl["coin_cp"]) < fence_fee_cp:
			return {"ok": false, "error": "insufficient_coin_for_fence_cut", "required_cp": fence_fee_cp, "have_cp": int(sl["coin_cp"])}
		sl["coin_cp"] = int(sl["coin_cp"]) - fence_fee_cp
		sl["fence_fees_paid_cp"] = int(sl["fence_fees_paid_cp"]) + fence_fee_cp

		var prev_heat := int(hi["stolen_heat_bp"])
		hi["stolen_heat_bp"] = 0
		hi["hot_goods"] = false
		hi["laundered"] = true
		hi["laundered_by_syndicate"] = syn_id
		hi["laundered_tick"] = current_tick

		var cert_id := _mint_laundered_certificate(slot_id, hi, syn, fence_fee_cp)
		hi["forged_cert_id"] = cert_id
		(sl["laundered_cert_ids"] as Array).append(cert_id)

		# Update live ItemModel inside canonical ItemLedger!
		if item_ledger != null and item_ledger.is_slot_active(slot_id):
			var it := item_ledger.get_item(slot_id, item_id)
			if it != null:
				it.craft_profile["hot_goods"] = false
				it.craft_profile["stolen_heat_bp"] = 0
				it.craft_profile["forged_provenance_cert_id"] = cert_id
				it.craft_profile["laundered_by"] = String(syn["name"])
				it.record_event("traded", current_tick, current_year, int(sl["person_id"]), String(sl["name"]),
					String(syn["settlement_name"]),
					"Hallmarks reforged & provenance laundered by %s (cert 0x%s, heat %d -> 0 bp)" % [
						String(syn["name"]), RealmRng.to_hex64(cert_id).substr(0, 10), prev_heat
					])

		var smap: Dictionary = sl["syndicate_standing_bp"]
		smap[syn_id] = mini(BPS_SCALE, int(smap.get(syn_id, 1500)) + 450)
		syn["total_laundered_cp"] = int(syn["total_laundered_cp"]) + val_cp
		sl["command_seq"] = int(sl["command_seq"]) + 1

		fence_log.append({
			"action": "syndicate_launder",
			"slot_id": slot_id,
			"item_id": item_id,
			"syndicate_id": syn_id,
			"prev_heat_bp": prev_heat,
			"new_heat_bp": 0,
			"fence_cut_bp": eff_cut_bp,
			"fence_fee_cp": fence_fee_cp,
			"forged_cert_id": cert_id,
			"tick": current_tick,
		})
		command_history.append({
			"op": "underworld_fence_goods",
			"slot_id": slot_id,
			"item_id": item_id,
			"channel": channel,
			"outcome": "laundered",
			"forged_cert_id": cert_id,
			"tick": current_tick,
		})
		return {
			"ok": true,
			"slot_id": slot_id,
			"item_id": item_id,
			"channel": channel,
			"mode": "launder",
			"syndicate_id": syn_id,
			"prev_heat_bp": prev_heat,
			"stolen_heat_bp": 0,
			"hot_goods": false,
			"fence_cut_bp": eff_cut_bp,
			"fence_fee_cp": fence_fee_cp,
			"forged_cert_id": cert_id,
		}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_fence_goods:1254")
	return {"ok": false, "error": "invalid_fence_channel:%s" % channel}


# ==============================================================================
# COMMAND 4: underworld_smuggle_run (Coastal Sea-Cave Fog Landing vs Customs Seizure!)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_smuggle_run(slot_id: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cove_id := int(args["cove_id"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1264")
	var comm_id := String(args["commodity_id"]).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1265")
	var qty := int(args["qty"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1266")
	if not coves.has(cove_id):
		return {"ok": false, "error": "unknown_cove_id"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1268")
	if not CONTRABAND_SPECS.has(comm_id) or qty <= 0 or qty > 24:
		return {"ok": false, "error": "invalid_contraband_or_qty"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1271")
	var cove: Dictionary = coves[cove_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1272")
	var cspec: Dictionary = CONTRABAND_SPECS[comm_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1273")
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1274")
	var buy_cost := int(cspec["buy_cp"]) * qty
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1275")
	if int(sl["coin_cp"]) < buy_cost:
		return {"ok": false, "error": "insufficient_coin", "required_cp": buy_cost, "have_cp": int(sl["coin_cp"])}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1278")
	var env := evaluate_heist_environment(slot_id, cove_id)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1279")
	var smuggle_id := _alloc_id64(SMUGGLE_ID_TAG, cove_id ^ (slot_id * 65537), next_smuggle_seq)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1280")
	next_smuggle_seq += 1

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1282")
	sl["coin_cp"] = int(sl["coin_cp"]) - buy_cost
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1283")
	var weather_st := String(env["weather_state"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1284")
	var vis_m := int(env["visibility_m"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1285")
	var lunar_phase := String(env["lunar_phase"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1286")
	var is_fog := (weather_st == "fog") or (vis_m <= 120)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1287")
	var is_clear_day := (weather_st == "clear") and (vis_m >= 500) and (not bool(env["is_night"]))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1288")
	var is_storm := (weather_st == "storm" or weather_st == "blizzard")

	# Customs Cutter Detection & Storm-Wreck Risk (pure fixed-point integer bp)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1291")
	var customs_risk_bp := 4200
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1292")
	if is_fog:
		customs_risk_bp = 0
	elif is_clear_day:
		customs_risk_bp = BPS_SCALE
	elif bool(env["is_night"]) and lunar_phase == "new_moon":
		customs_risk_bp = 800
	elif weather_st in ["rain", "overcast"]:
		customs_risk_bp = 2600

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1301")
	var storm_wreck_bp := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1302")
	if is_storm:
		storm_wreck_bp = 2200 if bool(cove["signal_beacon_lit"]) else 6800

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1305")
	var roll_c := RealmRng.draw_int_range(world_seed, smuggle_id, RealmRng.STREAM_TRV_ENCOUNTER, current_tick, 1, 0, BPS_SCALE - 1)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1306")
	var customs_caught := (customs_risk_bp >= BPS_SCALE) or (customs_risk_bp > 0 and roll_c < customs_risk_bp)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1307")
	var roll_w := RealmRng.draw_int_range(world_seed, smuggle_id, RealmRng.STREAM_TRV_WEATHER, current_tick, 2, 0, BPS_SCALE - 1)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1308")
	var storm_wrecked := (not customs_caught) and (storm_wreck_bp > 0 and roll_w < storm_wreck_bp)

	# Optional live bridge into MaritimeShippingSim when attached & synced with 2+ ports!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1311")
	var maritime_bridge_ok := false
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1312")
	var maritime_smuggle_id := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1313")
	if maritime_sim != null and maritime_sim.is_slot_active(slot_id) and maritime_sim.ports.size() >= 2:
		if weather_sim != null:
			maritime_sim.sync_weather_from_climate(weather_sim)
		maritime_sim.current_tick = current_tick
		maritime_sim._sync_clock_from_tick()
		var p_keys := _sorted_int_keys(maritime_sim.ports)
		var orig_p := p_keys[0]
		var dest_p := p_keys[1]
		for pk: int in p_keys:
			if pk != orig_p and bool((maritime_sim.ports[pk] as Dictionary).get("has_smuggler_cove", false)):
				dest_p = pk
				break
		if bool((maritime_sim.ports[dest_p] as Dictionary).get("has_smuggler_cove", false)):
			var m_res := maritime_sim.smuggle_cove(slot_id, orig_p, dest_p, String(cspec["maritime_good"]), mini(qty, 8), null, null)
			maritime_bridge_ok = bool(m_res.get("ok", false)) or m_res.has("smuggle_id")
			maritime_smuggle_id = int(m_res.get("smuggle_id", 0))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1330")
	var sid := int(cove["settlement_id"])

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1332")
	if (not customs_caught) and (not storm_wrecked):
		# Clean Sea-Cave Contraband Landing under Fog/New-Moon!
		var mult_bps := int(cspec["sell_mult_bps"])
		if lunar_phase == "new_moon" and is_fog:
			mult_bps += 1500  # Prime dark-fog smuggler premium!
		var gross := maxi(buy_cost + 120, (buy_cost * mult_bps) / BPS_SCALE)
		var net_profit := gross - buy_cost
		sl["coin_cp"] = int(sl["coin_cp"]) + gross
		sl["smuggle_runs_clean"] = int(sl["smuggle_runs_clean"]) + 1
		sl["smuggle_profit_cp"] = int(sl["smuggle_profit_cp"]) + net_profit
		cove["successful_landings"] = int(cove["successful_landings"]) + 1

		var minted_item_id := _mint_smuggled_cargo_item(slot_id, cove, cspec, qty, net_profit, weather_st)
		var smap: Dictionary = sl["syndicate_standing_bp"]
		smap["salt_fog_smugglers"] = mini(BPS_SCALE, int(smap.get("salt_fog_smugglers", 1500)) + 400)
		var tow: Dictionary = sl["tribute_owed_cp"]
		tow["salt_fog_smugglers"] = int(tow.get("salt_fog_smugglers", 0)) + maxi(20, (net_profit * 8) / 100)
		sl["command_seq"] = int(sl["command_seq"]) + 1

		var rec_ok := {
			"smuggle_id": smuggle_id,
			"slot_id": slot_id,
			"cove_id": cove_id,
			"cove_name": String(cove["name"]),
			"commodity_id": comm_id,
			"qty": qty,
			"weather_state": weather_st,
			"lunar_phase": lunar_phase,
			"customs_evaded": true,
			"seized": false,
			"storm_wrecked": false,
			"gross_payout_cp": gross,
			"net_profit_cp": net_profit,
			"minted_item_id": minted_item_id,
			"maritime_bridge_ok": maritime_bridge_ok,
			"maritime_smuggle_id": maritime_smuggle_id,
			"tick": current_tick,
		}
		smuggle_log.append(rec_ok)
		command_history.append({
			"op": "underworld_smuggle_run",
			"slot_id": slot_id,
			"smuggle_id": smuggle_id,
			"outcome": "clean_landing",
			"net_profit_cp": net_profit,
			"tick": current_tick,
		})
		return {
			"ok": true,
			"slot_id": slot_id,
			"smuggle_id": smuggle_id,
			"customs_evaded": true,
			"seized": false,
			"storm_wrecked": false,
			"gross_payout_cp": gross,
			"net_profit_cp": net_profit,
			"minted_item_id": minted_item_id,
			"maritime_bridge_ok": maritime_bridge_ok,
			"maritime_smuggle_id": maritime_smuggle_id,
			"environment": env,
		}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1394")
	if storm_wrecked:
		cove["seizures"] = int(cove["seizures"]) + 1
		sl["command_seq"] = int(sl["command_seq"]) + 1
		_emit_notice_event(slot_id, "event.Shipwreck", sid,
			"SMUGGLER WRECK! Skiff dashed on shoals outside %s in %s — %d %s lost!" % [
				String(cove["name"]), weather_st, qty, comm_id
			], true)
		return {
			"ok": false,
			"error": "storm_wrecked",
			"slot_id": slot_id,
			"smuggle_id": smuggle_id,
			"customs_evaded": true,
			"seized": false,
			"storm_wrecked": true,
			"cargo_lost_cp": buy_cost,
		}

	# Clear-Day Admiralty Customs Cutter Interception -> Cargo Seizure + Fine + Bounty + Warrant!
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1413")
	cove["seizures"] = int(cove["seizures"]) + 1
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1414")
	sl["customs_seizures_count"] = int(sl["customs_seizures_count"]) + 1
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1415")
	var fine_cp := maxi(120, (buy_cost * 70) / 100)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1416")
	var paid_fine := mini(int(sl["coin_cp"]), fine_cp)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1417")
	sl["coin_cp"] = int(sl["coin_cp"]) - paid_fine
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1418")
	var bounty_add := maxi(240, fine_cp)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1419")
	var heat_add := 3600
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1420")
	var crime_id := _trigger_watch_hue_and_cry(slot_id, sid, smuggle_id, "customs_smuggling_seizure", bounty_add, heat_add,
		"ADMIRALTY SEIZURE! Customs cutter intercepted %s at %s in %s visibility — %d %s seized, %d cp fine & +%d cp bounty!" % [
			String(sl["name"]), String(cove["name"]), weather_st, qty, comm_id, fine_cp, bounty_add
		], true)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1424")
	sl["command_seq"] = int(sl["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1426")
	smuggle_log.append({
		"smuggle_id": smuggle_id,
		"slot_id": slot_id,
		"cove_id": cove_id,
		"commodity_id": comm_id,
		"qty": qty,
		"weather_state": weather_st,
		"lunar_phase": lunar_phase,
		"customs_evaded": false,
		"seized": true,
		"fine_cp": fine_cp,
		"bounty_added_cp": bounty_add,
		"trial_crime_id": crime_id,
		"maritime_bridge_ok": maritime_bridge_ok,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1442")
	command_history.append({
		"op": "underworld_smuggle_run",
		"slot_id": slot_id,
		"smuggle_id": smuggle_id,
		"outcome": "customs_seizure",
		"bounty_added_cp": bounty_add,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_smuggle_run:1450")
	return {
		"ok": false,
		"error": "customs_cutter_seizure",
		"slot_id": slot_id,
		"smuggle_id": smuggle_id,
		"customs_evaded": false,
		"seized": true,
		"fine_cp": fine_cp,
		"bounty_added_cp": bounty_add,
		"heat_added_bp": heat_add,
		"trial_crime_id": crime_id,
		"maritime_bridge_ok": maritime_bridge_ok,
		"environment": env,
	}


# ==============================================================================
# COMMAND 5: underworld_pay_tribute (Guild Tithe, Enforcer Retaliation, Masterwork Pick, Watch Bribe)
# ==============================================================================

func _cmd_pay_tribute(slot_id: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var syn_id := String(args["syndicate_id"]).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_pay_tribute:1472")
	var action := String(args["action"]).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_pay_tribute:1473")
	if not syndicates.has(syn_id):
		return {"ok": false, "error": "unknown_syndicate_id:%s" % syn_id}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_pay_tribute:1476")
	var syn: Dictionary = syndicates[syn_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_pay_tribute:1477")
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_pay_tribute:1478")
	var sid := int(syn["settlement_id"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_pay_tribute:1479")
	var smap: Dictionary = sl["syndicate_standing_bp"]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_pay_tribute:1480")
	var tow: Dictionary = sl["tribute_owed_cp"]

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _cmd_pay_tribute:1482")
	match action:
		"pay_tithe":
			var owed := int(tow.get(syn_id, 0))
			var pay_cp := maxi(owed, int(args.get("amount_cp", 60)))
			if int(sl["coin_cp"]) < pay_cp:
				return {"ok": false, "error": "insufficient_coin", "required_cp": pay_cp, "have_cp": int(sl["coin_cp"])}
			sl["coin_cp"] = int(sl["coin_cp"]) - pay_cp
			sl["tribute_paid_cp"] = int(sl["tribute_paid_cp"]) + pay_cp
			tow[syn_id] = 0
			(sl["enforcer_lockout"] as Dictionary)[syn_id] = false
			smap[syn_id] = mini(BPS_SCALE, int(smap.get(syn_id, 1500)) + 900)
			syn["total_tribute_collected_cp"] = int(syn["total_tribute_collected_cp"]) + pay_cp
			sl["command_seq"] = int(sl["command_seq"]) + 1
			tribute_log.append({
				"slot_id": slot_id, "syndicate_id": syn_id, "action": "pay_tithe",
				"paid_cp": pay_cp, "new_standing_bp": int(smap[syn_id]), "tick": current_tick,
			})
			command_history.append({
				"op": "underworld_pay_tribute", "slot_id": slot_id, "syndicate_id": syn_id,
				"action": "pay_tithe", "paid_cp": pay_cp, "tick": current_tick,
			})
			return {
				"ok": true,
				"slot_id": slot_id,
				"syndicate_id": syn_id,
				"action": "pay_tithe",
				"paid_cp": pay_cp,
				"standing_bp": int(smap[syn_id]),
				"enforcer_lockout": false,
			}

		"default_tithe", "skimp_cut":
			# Refusing guild tribute -> Syndicate Enforcer Retaliation, Fence lockout & turf-war alert!
			var penalty_cp := maxi(90, int(tow.get(syn_id, 80)) * 2)
			var seized_cp := mini(int(sl["coin_cp"]), penalty_cp)
			sl["coin_cp"] = int(sl["coin_cp"]) - seized_cp
			smap[syn_id] = maxi(0, int(smap.get(syn_id, 1500)) - 2200)
			(sl["enforcer_lockout"] as Dictionary)[syn_id] = true
			sl["enforcer_retaliations"] = int(sl["enforcer_retaliations"]) + 1
			syn["turf_tension_bps"] = mini(BPS_SCALE, int(syn["turf_tension_bps"]) + 1800)
			sl["command_seq"] = int(sl["command_seq"]) + 1
			_emit_notice_event(slot_id, "event.ThreatEscalated", sid,
				"SYNDICATE RETALIATION! %s enforcers ambushed %s over unpaid guild tithe (-%d cp, Fence barred)!" % [
					String(syn["name"]), String(sl["name"]), seized_cp
				], true)
			tribute_log.append({
				"slot_id": slot_id, "syndicate_id": syn_id, "action": "enforcer_retaliation",
				"seized_cp": seized_cp, "new_standing_bp": int(smap[syn_id]), "tick": current_tick,
			})
			command_history.append({
				"op": "underworld_pay_tribute", "slot_id": slot_id, "syndicate_id": syn_id,
				"action": action, "enforcer_retaliation": true, "tick": current_tick,
			})
			return {
				"ok": true,
				"slot_id": slot_id,
				"syndicate_id": syn_id,
				"action": action,
				"enforcer_retaliation": true,
				"seized_cp": seized_cp,
				"standing_bp": int(smap[syn_id]),
				"enforcer_lockout": true,
				"turf_tension_bps": int(syn["turf_tension_bps"]),
			}

		"buy_masterwork_pick":
			var cost := int(syn["masterwork_pick_cost_cp"])
			if int(sl["coin_cp"]) < cost:
				return {"ok": false, "error": "insufficient_coin", "required_cp": cost, "have_cp": int(sl["coin_cp"])}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost
			var pick_id := _mint_masterwork_pick(slot_id, syn)
			(sl["masterwork_pick_ids"] as Array).append(pick_id)
			sl["command_seq"] = int(sl["command_seq"]) + 1
			command_history.append({
				"op": "underworld_pay_tribute", "slot_id": slot_id, "syndicate_id": syn_id,
				"action": "buy_masterwork_pick", "pick_item_id": pick_id, "tick": current_tick,
			})
			return {
				"ok": true,
				"slot_id": slot_id,
				"syndicate_id": syn_id,
				"action": "buy_masterwork_pick",
				"cost_cp": cost,
				"pick_item_id": pick_id,
			}

		"bribe_watch":
			var bribe_cp := maxi(80, int(args.get("amount_cp", 160)))
			if int(sl["coin_cp"]) < bribe_cp:
				return {"ok": false, "error": "insufficient_coin", "required_cp": bribe_cp, "have_cp": int(sl["coin_cp"])}
			sl["coin_cp"] = int(sl["coin_cp"]) - bribe_cp
			var cool_bp := mini(int(sl["watch_heat_bps"]), bribe_cp * 15)
			sl["watch_heat_bps"] = maxi(0, int(sl["watch_heat_bps"]) - cool_bp)
			sl["command_seq"] = int(sl["command_seq"]) + 1
			_emit_notice_deed(slot_id, "Bribe", sid,
				"Bribed Watch sergeant in %s (%d cp) — Watch Heat cooled by %d%%." % [
					String(syn["settlement_name"]), bribe_cp, cool_bp / 100
				], {})
			return {
				"ok": true,
				"slot_id": slot_id,
				"syndicate_id": syn_id,
				"action": "bribe_watch",
				"bribe_cp": bribe_cp,
				"heat_cooled_bp": cool_bp,
				"watch_heat_bps": int(sl["watch_heat_bps"]),
			}

		_:
			return {"ok": false, "error": "invalid_tribute_action:%s" % action}


# ==============================================================================
# Internal ItemLedger Minting, Watch Hue-and-Cry & NoticeFeed Helpers
# ==============================================================================

func _mint_stolen_heirloom(slot_id: int, vault: Dictionary, heist_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_stolen_heirloom:1600")
	var item_id := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_stolen_heirloom:1601")
	var disp_name := String(vault["heirloom_name"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_stolen_heirloom:1602")
	var val_cp := int(vault["heirloom_value_cp"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_stolen_heirloom:1603")
	var init_heat := int(vault["initial_heat_bp"])

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_stolen_heirloom:1605")
	if item_ledger != null and item_ledger.is_slot_active(slot_id):
		var ldst: Dictionary = item_ledger.slot_state(slot_id)
		item_id = item_ledger._alloc_item_id(slot_id)
		var loot_row := {
			"display_name": disp_name,
			"hot_goods": true,
			"stolen_heat_bp": init_heat,
			"vault_id": int(vault["vault_id"]),
			"heist_id": heist_id,
			"origin_house_blazon": String(vault["house_blazon"]),
			"tags": ["underworld", "hot_goods", "heirloom", "vault_loot"],
			"uses": ["fence_launder", "trade_after_launder"],
			"doc": "Stolen from %s (%s). Marked HOT GOODS (%d%% Watch Heat)." % [
				String(vault["title"]), String(vault["house_blazon"]), init_heat / 100
			],
			"value": float(val_cp),
		}
		var item := ItemModel.create_loot_unique(item_id, String(vault["heirloom_id"]), loot_row, {
			"world_seed": world_seed,
			"maker_id": int(vault["realm_id"]),
			"maker_name": "Royal Vaultsmith",
			"origin_settlement": String(vault["settlement_name"]),
			"display_name": disp_name,
			"weight_kg": 1.2,
			"volume_l": 0.9,
			"year": current_year,
			"tick": maxi(current_tick, item_ledger.current_tick),
			"owner_of_record": int(vault["realm_id"]),
			"holder_id": int(sl["person_id"]),
			"looter_name": String(sl["name"]),
			"found_place": String(vault["title"]),
		})
		item.craft_profile["hot_goods"] = true
		item.craft_profile["stolen_heat_bp"] = init_heat
		item.record_event("stolen", maxi(current_tick, item_ledger.current_tick), current_year,
			int(sl["person_id"]), String(sl["name"]), String(vault["settlement_name"]),
			"Lifted '%s' from %s (stolen_heat=%d bp)" % [disp_name, String(vault["title"]), init_heat])
		item.promote("underworld_vault_heirloom", maxi(current_tick, item_ledger.current_tick), current_year,
			int(sl["person_id"]), String(sl["name"]), String(vault["settlement_name"]))
		(ldst["items"] as Dictionary)[item_id] = item
		item_ledger._track_promotion(ldst, item_id)
		item_ledger._recompute_encumbrance(ldst)
	else:
		item_id = _alloc_id64(HOT_ITEM_ID_TAG, heist_id ^ slot_id, next_hot_item_seq)
		next_hot_item_seq += 1

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_stolen_heirloom:1651")
	hot_items[item_id] = {
		"item_id": item_id,
		"owner_slot": slot_id,
		"vault_id": int(vault["vault_id"]),
		"heist_id": heist_id,
		"syndicate_id": String(vault["syndicate_id"]),
		"origin_settlement_id": int(vault["settlement_id"]),
		"origin_settlement_name": String(vault["settlement_name"]),
		"origin_house_blazon": String(vault["house_blazon"]),
		"display_name": disp_name,
		"appraised_value_cp": val_cp,
		"stolen_heat_bp": init_heat,
		"hot_goods": true,
		"laundered": false,
		"laundered_by_syndicate": "",
		"forged_cert_id": 0,
		"confiscated": false,
		"sold": false,
		"sold_price_cp": 0,
		"stolen_tick": current_tick,
	}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_stolen_heirloom:1672")
	(sl["hot_item_ids"] as Array).append(item_id)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_stolen_heirloom:1673")
	return item_id


func _mint_laundered_certificate(slot_id: int, hi: Dictionary, syn: Dictionary, fee_cp: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_laundered_certificate:1678")
	var cert_id := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_laundered_certificate:1679")
	var disp_name := "Laundered Provenance Charter: %s" % String(hi["display_name"])

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_laundered_certificate:1681")
	if item_ledger != null and item_ledger.is_slot_active(slot_id):
		var ldst: Dictionary = item_ledger.slot_state(slot_id)
		cert_id = item_ledger._alloc_item_id(slot_id)
		var row := {
			"display_name": disp_name,
			"certified_item_id": int(hi["item_id"]),
			"forging_syndicate": String(syn["id"]),
			"tags": ["underworld", "fence_certificate", "forged_provenance"],
			"uses": ["lawful_sale_clearance"],
			"doc": "Wax-sealed provenance deed forged by %s clearing '%s' for lawful market sale." % [
				String(syn["name"]), String(hi["display_name"])
			],
			"value": float(fee_cp),
		}
		var item := ItemModel.create_loot_unique(cert_id, "laundered_fence_certificate", row, {
			"world_seed": world_seed,
			"maker_id": int(sl["person_id"]),
			"maker_name": "%s Master Fence" % String(syn["name"]),
			"origin_settlement": String(syn["settlement_name"]),
			"display_name": disp_name,
			"weight_kg": 0.12,
			"volume_l": 0.15,
			"year": current_year,
			"tick": maxi(current_tick, item_ledger.current_tick),
			"owner_of_record": int(sl["person_id"]),
			"holder_id": int(sl["person_id"]),
			"looter_name": String(sl["name"]),
			"found_place": String(syn["settlement_name"]),
		})
		item.promote("forged_fence_provenance", maxi(current_tick, item_ledger.current_tick), current_year,
			int(sl["person_id"]), String(sl["name"]), String(syn["settlement_name"]))
		(ldst["items"] as Dictionary)[cert_id] = item
		item_ledger._track_promotion(ldst, cert_id)
		item_ledger._recompute_encumbrance(ldst)
	else:
		cert_id = _alloc_id64(CERT_ID_TAG, int(hi["item_id"]) ^ slot_id, next_cert_seq)
		next_cert_seq += 1

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_laundered_certificate:1719")
	fence_certs[cert_id] = {
		"cert_id": cert_id,
		"owner_slot": slot_id,
		"item_id": int(hi["item_id"]),
		"item_name": String(hi["display_name"]),
		"syndicate_id": String(syn["id"]),
		"syndicate_name": String(syn["name"]),
		"fee_cp": fee_cp,
		"issued_tick": current_tick,
	}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_laundered_certificate:1729")
	return cert_id


func _mint_masterwork_pick(slot_id: int, syn: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_masterwork_pick:1734")
	var pick_id := 0
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_masterwork_pick:1735")
	var disp_name := "%s Masterwork Skeleton Pick" % String(syn["name"])

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_masterwork_pick:1737")
	if item_ledger != null and item_ledger.is_slot_active(slot_id):
		var ldst: Dictionary = item_ledger.slot_state(slot_id)
		pick_id = item_ledger._alloc_item_id(slot_id)
		var row := {
			"display_name": disp_name,
			"pick_tier": "masterwork_skeleton_pick",
			"max_clean_grade": 5,
			"tags": ["underworld", "tool", "lockpick", "masterwork"],
			"uses": ["pick_grade5_vault"],
			"doc": "Spring-steel skeleton pick & tension wrench forged by %s." % String(syn["name"]),
			"value": float(syn["masterwork_pick_cost_cp"]),
		}
		var item := ItemModel.create_loot_unique(pick_id, "masterwork_skeleton_pick", row, {
			"world_seed": world_seed,
			"maker_id": int(sl["person_id"]),
			"maker_name": "%s Locksmith" % String(syn["name"]),
			"origin_settlement": String(syn["settlement_name"]),
			"display_name": disp_name,
			"weight_kg": 0.18,
			"volume_l": 0.20,
			"year": current_year,
			"tick": maxi(current_tick, item_ledger.current_tick),
			"owner_of_record": int(sl["person_id"]),
			"holder_id": int(sl["person_id"]),
			"looter_name": String(sl["name"]),
			"found_place": String(syn["settlement_name"]),
		})
		item.condition["durability_hits"] = 80
		item.condition["max_durability_hits"] = 80
		item.promote("masterwork_thieves_tool", maxi(current_tick, item_ledger.current_tick), current_year,
			int(sl["person_id"]), String(sl["name"]), String(syn["settlement_name"]))
		(ldst["items"] as Dictionary)[pick_id] = item
		item_ledger._track_promotion(ldst, pick_id)
		item_ledger._recompute_encumbrance(ldst)
	else:
		pick_id = _alloc_id64(CERT_ID_TAG, slot_id * 997 + next_cert_seq, next_cert_seq)
		next_cert_seq += 1

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_masterwork_pick:1775")
	return pick_id


func _mint_smuggled_cargo_item(slot_id: int, cove: Dictionary, cspec: Dictionary, qty: int, net_profit: int, weather_st: String) -> int:
	var zzt := Time.get_ticks_usec()
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(SMUGGLE_ID_TAG, int(cove["cove_id"]) ^ slot_id, next_smuggle_seq)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1781")
	var sl: Dictionary = slots[slot_id]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1782")
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1783")
	var item_id := item_ledger._alloc_item_id(slot_id)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1784")
	var disp_name := "Smuggled %s Manifest (%dx, %s)" % [String(cspec["label"]), qty, String(cove["settlement_name"])]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1785")
	var row := {
		"display_name": disp_name,
		"commodity_id": String(cspec["id"]),
		"qty": qty,
		"weather_cover": weather_st,
		"tags": ["underworld", "contraband", "smuggled_cove"],
		"uses": ["black_market_trade"],
		"doc": "Slip-landed at %s under %s cover, evading Admiralty customs cutters." % [String(cove["name"]), weather_st],
		"value": float(net_profit),
	}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1795")
	var item := ItemModel.create_loot_unique(item_id, "smuggled_cove_contraband", row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": String(cove["settlement_name"]),
		"display_name": disp_name,
		"weight_kg": 0.45,
		"volume_l": 0.50,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": String(cove["name"]),
	})
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1810")
	item.promote("smugglers_sea_cave_landing", maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), String(cove["settlement_name"]))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1812")
	(ldst["items"] as Dictionary)[item_id] = item
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1813")
	item_ledger._track_promotion(ldst, item_id)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1814")
	item_ledger._recompute_encumbrance(ldst)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _mint_smuggled_cargo_item:1815")
	return item_id


## Triggers strictly slot-isolated Watch Hue-and-Cry, bounty, TrialSim charge & NoticeFeed alert!
func _trigger_watch_hue_and_cry(
	slot_id: int,
	settlement_id: int,
	ref_id: int,
	subtype: String,
	bounty_add_cp: int,
	heat_add_bp: int,
	text: String,
	include_seizure: bool = false
) -> int:
	var sl: Dictionary = slots[slot_id]
	sl["watch_heat_bps"] = mini(BPS_SCALE, int(sl["watch_heat_bps"]) + heat_add_bp)
	sl["bounty_cp"] = int(sl["bounty_cp"]) + bounty_add_cp
	sl["wanted"] = true
	sl["hue_and_cry_active"] = true

	var wid := _alloc_id64(WARRANT_ID_TAG, ref_id ^ slot_id, next_warrant_seq)
	next_warrant_seq += 1
	(sl["warrant_ids"] as Array).append(wid)

	var crime_id := 0
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, maxi(0, int(sl["coin_cp"])), 0)
		var rec := trial_sim.record_crime(slot_id, {
			"deed_kind": "Theft",
			"subtype": subtype,
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 240,
			"bounty_delta": bounty_add_cp,
			"traced": true,
			"witness_ids": [int(ref_id) & 0x7FFFFFFF],
			"tick": current_tick,
		})
		if bool(rec.get("ok", false)):
			crime_id = int((rec["crime"] as Dictionary)["crime_id"])

	# Strictly post NoticeFeed alerts for THIS culprit slot (zero bleed into innocent co-op slots!)
	_emit_notice_deed(slot_id, "Theft", settlement_id, text, {"witnessed": true, "traced_to_player": true, "caught": true})
	_emit_notice_event(slot_id, "event.BountyPosted", settlement_id, text, true)
	if include_seizure:
		_emit_notice_event(slot_id, "event.Seizure", settlement_id, text, true)
	else:
		_emit_notice_event(slot_id, "event.Purge", settlement_id, text, true)

	warrant_log.append({
		"warrant_id": wid,
		"slot_id": slot_id,
		"settlement_id": settlement_id,
		"subtype": subtype,
		"bounty_added_cp": bounty_add_cp,
		"total_bounty_cp": int(sl["bounty_cp"]),
		"heat_added_bp": heat_add_bp,
		"trial_crime_id": crime_id,
		"text": text,
		"tick": current_tick,
	})
	return crime_id


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	var zzt := Time.get_ticks_usec()
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _emit_notice_event:1882")
	next_notice_seq += 1
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _emit_notice_event:1883")
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x58 << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.85,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _emit_notice_event:1896")
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String, extra: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _emit_notice_deed:1902")
	next_notice_seq += 1
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _emit_notice_deed:1903")
	var ctx := {
		"event_id": (0x59 << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.82,
		"player_caused": true,
		"is_actor": true,
		"text": text,
	}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _emit_notice_deed:1915")
	for k in extra.keys():
		ctx[k] = extra[k]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _emit_notice_deed:1917")
	var res := notice_feed.push_deed(slot_id, deed_kind, ctx)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd _emit_notice_deed:1918")
	return String(res.get("routed", "failed"))


# ==============================================================================
# Read-Only Query Helpers
# ==============================================================================

func list_vault_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	return _sorted_int_keys(vaults)


func get_vault(vault_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (vaults[vault_id] as Dictionary).duplicate(true) if vaults.has(vault_id) else {}


func get_vault_by_code(code: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for vid: int in _sorted_int_keys(vaults):
		if String((vaults[vid] as Dictionary)["code"]) == code:
			return (vaults[vid] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd get_vault_by_code:1937")
	return {}


func list_cove_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	return _sorted_int_keys(coves)


func get_cove(cove_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (coves[cove_id] as Dictionary).duplicate(true) if coves.has(cove_id) else {}


func get_syndicate(syn_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (syndicates[syn_id] as Dictionary).duplicate(true) if syndicates.has(syn_id) else {}


func list_syndicates() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd list_syndicates:1954")
	for sid_k: String in SYNDICATE_ORDER:
		if syndicates.has(sid_k):
			out.append((syndicates[sid_k] as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd list_syndicates:1957")
	return out


func get_hot_item(item_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (hot_items[item_id] as Dictionary).duplicate(true) if hot_items.has(item_id) else {}


func get_fence_cert(cert_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (fence_certs[cert_id] as Dictionary).duplicate(true) if fence_certs.has(cert_id) else {}


# ==============================================================================
# Lossless `$i64` Persistence (`export_state_dict` / `import_state_dict` + Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var setts_out := {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1979")
	for sid: int in _sorted_int_keys(settlements):
		setts_out[str(sid)] = (settlements[sid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1982")
	var realms_out := {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1983")
	for rid: int in _sorted_int_keys(realms):
		realms_out[str(rid)] = (realms[rid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1986")
	var syns_out := {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1987")
	for sk: String in _sorted_str_keys(syndicates):
		syns_out[sk] = (syndicates[sk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1990")
	var vaults_out := {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1991")
	for vid: int in _sorted_int_keys(vaults):
		vaults_out[RealmRng.to_hex64(vid)] = (vaults[vid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1994")
	var coves_out := {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1995")
	for cid: int in _sorted_int_keys(coves):
		coves_out[RealmRng.to_hex64(cid)] = (coves[cid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1998")
	var hot_out := {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:1999")
	for hid: int in _sorted_int_keys(hot_items):
		hot_out[RealmRng.to_hex64(hid)] = (hot_items[hid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:2002")
	var certs_out := {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:2003")
	for ceid: int in _sorted_int_keys(fence_certs):
		certs_out[RealmRng.to_hex64(ceid)] = (fence_certs[ceid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:2006")
	var slots_out := {}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:2007")
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:2010")
	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_vault_seq": next_vault_seq,
		"next_heist_seq": next_heist_seq,
		"next_hot_item_seq": next_hot_item_seq,
		"next_cert_seq": next_cert_seq,
		"next_smuggle_seq": next_smuggle_seq,
		"next_warrant_seq": next_warrant_seq,
		"next_cove_seq": next_cove_seq,
		"next_notice_seq": next_notice_seq,
		"realms": realms_out,
		"settlements": setts_out,
		"syndicates": syns_out,
		"vaults": vaults_out,
		"coves": coves_out,
		"hot_items": hot_out,
		"fence_certs": certs_out,
		"slots": slots_out,
		"heist_log": heist_log.duplicate(true),
		"smuggle_log": smuggle_log.duplicate(true),
		"fence_log": fence_log.duplicate(true),
		"warrant_log": warrant_log.duplicate(true),
		"tribute_log": tribute_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:2042")
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd export_state_dict:2044")
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & exact int64 fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (snap is Dictionary):
		return {"ok": false, "error": "underworld_snapshot_not_dict"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2051")
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2052")
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_underworld_format"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2054")
	var sv: Variant = d.get("schema_version", -1)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2055")
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_underworld_schema_version"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2058")
	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2067")
	for ik: String in [
		"world_seed", "current_tick", "current_day", "current_year",
		"next_vault_seq", "next_heist_seq", "next_hot_item_seq", "next_cert_seq",
		"next_smuggle_seq", "next_warrant_seq", "next_cove_seq", "next_notice_seq",
	]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "invalid_int_field:%s" % ik}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2076")
	world_seed = int(d["world_seed"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2077")
	current_tick = int(d["current_tick"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2078")
	current_day = int(d["current_day"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2079")
	current_year = int(d["current_year"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2080")
	chronicle_bound = bool(d.get("chronicle_bound", false))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2081")
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2082")
	next_vault_seq = int(d["next_vault_seq"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2083")
	next_heist_seq = int(d["next_heist_seq"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2084")
	next_hot_item_seq = int(d["next_hot_item_seq"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2085")
	next_cert_seq = int(d["next_cert_seq"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2086")
	next_smuggle_seq = int(d["next_smuggle_seq"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2087")
	next_warrant_seq = int(d["next_warrant_seq"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2088")
	next_cove_seq = int(d["next_cove_seq"])
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2089")
	next_notice_seq = int(d["next_notice_seq"])

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2091")
	realms.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2092")
	if d.get("realms") is Dictionary:
		for rk: String in _sorted_str_keys(d["realms"] as Dictionary):
			var rv: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
			realms[int(rv["id"])] = rv

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2097")
	settlements.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2098")
	if d.get("settlements") is Dictionary:
		for sk: String in _sorted_str_keys(d["settlements"] as Dictionary):
			var sv_d: Dictionary = ((d["settlements"] as Dictionary)[sk] as Dictionary).duplicate(true)
			settlements[int(sv_d["id"])] = sv_d

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2103")
	syndicates.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2104")
	if d.get("syndicates") is Dictionary:
		for syk: String in _sorted_str_keys(d["syndicates"] as Dictionary):
			syndicates[syk] = ((d["syndicates"] as Dictionary)[syk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2108")
	vaults.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2109")
	if d.get("vaults") is Dictionary:
		for vk: String in _sorted_str_keys(d["vaults"] as Dictionary):
			var vv: Dictionary = ((d["vaults"] as Dictionary)[vk] as Dictionary).duplicate(true)
			vaults[int(vv["vault_id"])] = vv

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2114")
	coves.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2115")
	if d.get("coves") is Dictionary:
		for ck: String in _sorted_str_keys(d["coves"] as Dictionary):
			var cv: Dictionary = ((d["coves"] as Dictionary)[ck] as Dictionary).duplicate(true)
			coves[int(cv["cove_id"])] = cv

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2120")
	hot_items.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2121")
	if d.get("hot_items") is Dictionary:
		for hk: String in _sorted_str_keys(d["hot_items"] as Dictionary):
			var hv: Dictionary = ((d["hot_items"] as Dictionary)[hk] as Dictionary).duplicate(true)
			hot_items[int(hv["item_id"])] = hv

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2126")
	fence_certs.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2127")
	if d.get("fence_certs") is Dictionary:
		for cek: String in _sorted_str_keys(d["fence_certs"] as Dictionary):
			var cev: Dictionary = ((d["fence_certs"] as Dictionary)[cek] as Dictionary).duplicate(true)
			fence_certs[int(cev["cert_id"])] = cev

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2132")
	slots.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2133")
	if d.get("slots") is Dictionary:
		for slk: String in _sorted_str_keys(d["slots"] as Dictionary):
			var slv: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
			slots[int(slv["slot_id"])] = slv

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2138")
	heist_log.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2139")
	for r: Variant in (d.get("heist_log", []) as Array):
		if r is Dictionary:
			heist_log.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2143")
	smuggle_log.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2144")
	for r: Variant in (d.get("smuggle_log", []) as Array):
		if r is Dictionary:
			smuggle_log.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2148")
	fence_log.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2149")
	for r: Variant in (d.get("fence_log", []) as Array):
		if r is Dictionary:
			fence_log.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2153")
	warrant_log.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2154")
	for r: Variant in (d.get("warrant_log", []) as Array):
		if r is Dictionary:
			warrant_log.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2158")
	tribute_log.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2159")
	for r: Variant in (d.get("tribute_log", []) as Array):
		if r is Dictionary:
			tribute_log.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2163")
	command_history.clear()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2164")
	for r: Variant in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd import_state_dict:2168")
	return {"ok": true, "state_hash": state_hash()}


## Packs `UnderworldHeistSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `CRIM` mixed chunk with section 255 shared + per-slot `0..254`, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1]) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slots_clean: Array[int] = []
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2175")
	for sv: Variant in active_slots:
		if is_valid_slot(sv):
			var si := int(sv)
			if not (si in slots_clean):
				slots_clean.append(si)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2180")
	slots_clean.sort()
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2181")
	if slots_clean.is_empty():
		slots_clean.append(0)

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2184")
	var max_slot := slots_clean[-1]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2185")
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-underworld",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "underworld_heists_state",
	}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2200")
	var crim_sections: Array = []
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2201")
	var full_snap := export_state_dict(true)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2202")
	crim_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, full_snap, 1))
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2203")
	for s: int in slots_clean:
		if has_slot(s):
			var s_exp: Dictionary = (full_snap["slots"] as Dictionary).get(str(s), {})
			crim_sections.append(SaveGame.slot_section(s, s_exp, 1))

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2208")
	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("CRIM", crim_sections, 1, SaveGame.F_OPTIONAL),
	]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd pack_format3_envelope:2213")
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores an `UnderworldHeistSim` from a Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var read_res := SaveGame.read_envelope(bytes)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2219")
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"code": String(read_res.get("code", "")),
			"error": String(read_res.get("error", "read_envelope_failed")),
		}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2225")
	var env: Dictionary = read_res["envelope"]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2226")
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2227")
	if not by_tag.has("CRIM"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_CRIM_chunk"}
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2229")
	var crim: Dictionary = by_tag["CRIM"]
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2230")
	var decoded: Dictionary = crim.get("decoded_sections", {})
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2231")
	var shared_key := str(SaveGame.SHARED_SECTION)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2232")
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_CRIM_shared_section_255"}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2235")
	var sim := UnderworldHeistSim.new(1, 0, 1)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2236")
	var imp := sim.import_state_dict(decoded[shared_key], true)
	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2237")
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed"))}

	zzt = LoadTrace.zz(zzt, "underworld_heist_sim.gd unpack_format3_envelope:2240")
	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
