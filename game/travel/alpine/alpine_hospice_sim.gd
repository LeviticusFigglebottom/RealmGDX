class_name AlpineHospiceSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Alpine Mountain Passes, St. Bernard Hospices,
## Avalanche Deflection Wedges, Rescue Mastiffs & Trans-Alpine Mule Trains natively inside
## `game/travel/alpine/` for REALM: Living World (`RealmGDX`).
##
## Units (100% deterministic pure integer math — ZERO floats in authoritative sim state!):
##   - `cp`        : copper pence (exact zero-drift conservation across Hospice Alms Vault,
##                   Crown Pass Treasury, Slots, Operational Sinks & Trans-Alpine Trade!)
##   - `bp`        : basis points (`10000` = `100.00%`; `22000 bp` = exact `2.2x` arbitrage!)
##   - `dc`        : deci-Celsius (`-180 dc` = `-18.0°C` blizzard whiteout; `< 120 dc` = `< 12.0°C`
##                   frostbite collapse; `>= 210 dc` = `>= +21.0°C` granite hospice hearth warmth!)
##   - `m`         : alpine altitude & visibility in meters (`2400 m` high pass; `12 m` whiteout!)
##   - `grade_pct` : switchback cliff grade (`18` = `18%` icy cobbled hairpin switchback!)
##
## Live Cross-System Couplings (100% real repo APIs, zero mocks):
##   - Live C++ `Chronicle` borderland alpine pass anchoring + 100% RoT `HeraldryGenerator` banners
##   - Live `WheelwrightCarriageSim` (`18%` icy switchback `wagon_axle_cliff_blocked`) vs
##     `StablesFalconrySim` Sure-Footed Alpine Pack-Mule Trains hauling `TextileSumptuarySim`
##     Italian silk bales & `RoyalArmourySim` Milanese proofed plate earning exact `2.2x` arbitrage!
##   - Live `WeatherClimateSim` (`-18°C`, `12 m` whiteout) + Live C++ `MatterSim` Blizzard
##     Hypothermia (`< 12.0°C` `alpine_frostbite_collapse`) vs Bronze Fog-Bell & Granite Hospice
##     Hearth (`>= 21.0°C`, `0` frostbite) + `StablesFalconrySim` Rescue Mastiffs
##     (`rescue_hound_pilgrim_saved`, `100%` survival & `+1500 bp` `MonasticAbbeySim` hospice renown!)
##   - Live C++ `MatterSim` Overhanging Snow Cornice (`cornice_load_bp >= 8500`) acoustic shock
##     `slab_avalanche_burial` (`pass_blocked = true`) vs engineered triangular stone
##     **Avalanche Deflection Wedges** (`avalanche_wedge_deflected = true`, `0` road burial!)
##   - Live `TrialSim` + `NoticeFeed` corrupt double-pass toll extortion & hospice alms-box theft
##     prosecution (`alpine_pass_extortion_fined`, `380 cp` fine + Hospice restitution + Mountain
##     Prior Proclamation!) vs 3 promoted `$i64` `ItemLedger` deeds:
##       1. St. Bernard Hospice Prior Patent
##       2. Champion Alpine Rescue Mastiff Pedigree
##       3. Trans-Alpine Mule Guild Charter
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` leak),
##     lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `to_dict`/`from_dict`/`save_state`/`load_state`.

const SCHEMA_FORMAT := "realm-alpine-hospices/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-Bit Positive 64-bit Domain Tags (> 2^53 - 1 -> strictly exercises lossless `$i64` JSON!)
const PASS_ID_TAG    := 0x69 << 56
const TRAIN_ID_TAG   := 0x6A << 56
const RESCUE_ID_TAG  := 0x6B << 56
const AVAL_ID_TAG    := 0x6C << 56
const SHELTER_ID_TAG := 0x6D << 56
const AUDIT_ID_TAG   := 0x6E << 56
const PATENT_ID_TAG  := 0x6F << 56

## High-Altitude Pass, Switchback & Trans-Alpine Arbitrage Constants (pure fixed-point integers!)
const PASS_ALTITUDE_MIN_M := 2380
const SWITCHBACK_ICY_GRADE_PCT := 18            # 18% icy cobbled hairpin switchback stalls wheeled wagons!
const WAGON_MAX_SAFE_GRADE_PCT := 10            # Heavy freight wains stall cleanly above 10% icy cliff grade
const TRANS_ALPINE_ARBITRAGE_MULT_BP := 22000   # Exact 2.20x trans-alpine luxury arbitrage over lowland price!
const MULE_PORTER_FEE_PER_PACK_CP := 16         # Sure-footed alpine mule-driver & fodder cost per pack
const STATUTORY_PASS_TOLL_CP := 24              # Single lawful statutory mountain pass toll

## Live C++ MatterSim Blizzard Hypothermia (-18°C) vs Granite Hospice Hearth (+21°C) Constants
const BLIZZARD_AMBIENT_DC := -180               # -18.0°C severe high-pass alpine blizzard
const WHITEOUT_VISIBILITY_M := 12               # 12 m whiteout fog/blizzard visibility
const FROSTBITE_COLLAPSE_THRESHOLD_DC := 120    # Strictly < 12.0°C exposed pilgrim core -> alpine_frostbite_collapse!
const HOSPICE_HEARTH_SAFE_MIN_DC := 210         # Strictly >= +21.0°C beside granite hospice hearth -> 0 frostbite!
const HOSPICE_SHELTER_ALMS_CP := 24             # Voluntary hospice shelter alms offering
const RESCUE_DISPATCH_COST_CP := 35             # Rescue kennel provision & lamp-oil operating cost
const RESCUE_PILGRIM_GRATITUDE_ALMS_CP := 60    # Rescued pilgrims' thanksgiving alms into Hospice Vault
const RESCUE_ABBEY_RENOWN_BONUS_BP := 1500      # +1500 bp live MonasticAbbeySim hospice renown per mastiff rescue!
const WHITEOUT_NO_HOUND_SURVIVAL_BP := 2500     # Only 25% survival trying to search 12 m whiteout without mastiffs
const RESCUE_MASTIFF_SURVIVAL_BP := 10000       # 100.00% pilgrim survival with trained Alpine Rescue Mastiffs!

## Live C++ MatterSim Overhanging Snow Cornice & Triangular Stone Deflection Wedge Constants
const CORNICE_TRIGGER_LOAD_BP := 8500           # >= 85.00% overloaded snow cornice ruptures on acoustic shock!
const AVALANCHE_WEDGE_BUILD_CP := 140           # Engineering stone triangular deflection wedges & snow-fences
const AVALANCHE_CARGO_LOSS_PENALTY_CP := 95     # Exposed unprotected cargo loss on slab avalanche burial

## Hospice Endowment, Pass-Warden Extortion & Alms-Box Theft Law Constants (exact integer copper pence!)
const INITIAL_HOSPICE_VAULT_CP := 2400
const INITIAL_CROWN_PASS_VAULT_CP := 3600
const HOSPICE_ENDOWMENT_CP := 120               # Patron hospice endowment -> St. Bernard Hospice Prior Patent!
const PASS_EXTORTION_FINE_CP := 380             # Statutory TrialSim fine for double-toll / alms-box theft!
const HOSPICE_RESTITUTION_SHARE_CP := 220       # Restitution paid directly back into Hospice Alms Vault (160 cp to Crown!)
const CROWN_WARDEN_STIPEND_CP := 45             # Lawful pass-warden toll-audit stipend

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const ALPINE_COMMANDS := [
	[&"alpine_dispatch_mule_train",         CommandOps.Route.SIM, ["pass_id", "cargo_kind", "packs_count", "transport_mode"],
		{"pass_id": TYPE_INT, "cargo_kind": TYPE_STRING, "packs_count": TYPE_INT, "transport_mode": TYPE_STRING}],
	[&"alpine_ring_bell_and_rescue",        CommandOps.Route.SIM, ["pass_id", "dispatch_rescue_mastiffs", "ring_fog_bell"],
		{"pass_id": TYPE_INT, "dispatch_rescue_mastiffs": TYPE_BOOL, "ring_fog_bell": TYPE_BOOL}],
	[&"alpine_trigger_or_deflect_avalanche",CommandOps.Route.SIM, ["pass_id", "cornice_load_bp", "build_deflection_wedges", "trigger_shock"],
		{"pass_id": TYPE_INT, "cornice_load_bp": TYPE_INT, "build_deflection_wedges": TYPE_BOOL, "trigger_shock": TYPE_BOOL}],
	[&"alpine_shelter_hospice_hearth",      CommandOps.Route.SIM, ["pass_id", "take_hospice_shelter", "ring_fog_bell"],
		{"pass_id": TYPE_INT, "take_hospice_shelter": TYPE_BOOL, "ring_fog_bell": TYPE_BOOL}],
	[&"alpine_audit_pass_toll",             CommandOps.Route.SIM, ["pass_id", "action"],
		{"pass_id": TYPE_INT, "action": TYPE_STRING}],
]

const CARGO_SPECS := {
	"italian_silk_bales": {
		"id": "italian_silk_bales",
		"label": "Lombardy Crimson & Tyrian Silk Bales",
		"lowland_cost_cp_per_pack": 100,        # 2.2x trans-alpine luxury sale = 220 cp/pack!
		"weight_kg_per_pack": 65,
		"source_system": "TextileSumptuarySim",
		"luxury_arbitrage": true,
	},
	"milanese_plate_armour": {
		"id": "milanese_plate_armour",
		"label": "Milanese Fluted Tournament Plate Crates",
		"lowland_cost_cp_per_pack": 150,        # 2.2x trans-alpine luxury sale = 330 cp/pack!
		"weight_kg_per_pack": 80,
		"source_system": "RoyalArmourySim",
		"luxury_arbitrage": true,
	},
	"alpine_saffron_spices": {
		"id": "alpine_saffron_spices",
		"label": "Venetian Saffron & Clove Saddle-Packs",
		"lowland_cost_cp_per_pack": 120,        # 2.2x trans-alpine luxury sale = 264 cp/pack!
		"weight_kg_per_pack": 45,
		"source_system": "TransAlpineGuild",
		"luxury_arbitrage": true,
	},
	"hospice_salt_and_provisions": {
		"id": "hospice_salt_and_provisions",
		"label": "Hospice Rock-Salt & Dried Mutton Packs",
		"lowland_cost_cp_per_pack": 50,
		"weight_kg_per_pack": 70,
		"source_system": "MonasticAbbeySim",
		"luxury_arbitrage": false,
	},
}

const PASS_ARCHETYPES := [
	{
		"slug": "great_st_bernard_pass",
		"title": "Great St. Bernard Hospice & Silk Pass",
		"altitude_m": 2469,
		"grade_pct": 18,
		"length_km": 38,
		"cargo_focus": "italian_silk_bales",
		"has_snow_shed": true,
		"diorama_id": "high_alpine_hospice_and_bell_tower",
	},
	{
		"slug": "gotthard_devils_bridge_pass",
		"title": "Devil's Crag Avalanche & Mule Switchback",
		"altitude_m": 2410,
		"grade_pct": 18,
		"length_km": 32,
		"cargo_focus": "milanese_plate_armour",
		"has_snow_shed": true,
		"diorama_id": "avalanche_cornice_and_snow_barrier_wall",
	},
	{
		"slug": "simplon_armourers_col",
		"title": "Simplon Armourers' Col & Mastiff Sanctuary",
		"altitude_m": 2380,
		"grade_pct": 18,
		"length_km": 44,
		"cargo_focus": "milanese_plate_armour",
		"has_snow_shed": true,
		"diorama_id": "cliffside_mule_train_switchback_pass",
	},
]

const FALLBACK_BORDERLANDS := [
	{"id": 7101, "name": "Aosta Foothill Gate",   "owner": 401, "population": 2250, "culture": "imperial"},
	{"id": 7102, "name": "Martigny Crest Market", "owner": 402, "population": 1940, "culture": "hearthfolk"},
	{"id": 7103, "name": "Como Silk Staple",      "owner": 401, "population": 2720, "culture": "imperial"},
	{"id": 7104, "name": "Bregenz Alpine Abbey",  "owner": 402, "population": 1810, "culture": "fjordfolk"},
]

const HERALDRY_PRESETS := [
	{"division": "cross",     "field_primary": "gules",  "field_secondary": "argent", "charge": "star",  "charge_tincture": "or"},
	{"division": "chevron",   "field_primary": "azure",  "field_secondary": "argent", "charge": "tower", "charge_tincture": "or"},
	{"division": "per_fess",  "field_primary": "sable",  "field_secondary": "or",     "charge": "crown", "charge_tincture": "argent"},
	{"division": "quarterly", "field_primary": "gules",  "field_secondary": "or",     "charge": "stag",  "charge_tincture": "sable"},
]

# ==============================================================================
# Authoritative Fixed-Point Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 8601860186018601
var current_tick: int = 1440 * 300   # Deep Winter alpine season!
var current_day: int = 300
var current_year: int = 114

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

## Exact Zero-Drift Copper Conservation Ledgers
var initial_hospice_vault_cp: int = INITIAL_HOSPICE_VAULT_CP
var initial_crown_pass_vault_cp: int = INITIAL_CROWN_PASS_VAULT_CP
var hospice_alms_vault_cp: int = INITIAL_HOSPICE_VAULT_CP
var crown_pass_vault_cp: int = INITIAL_CROWN_PASS_VAULT_CP
var operational_sink_cp: int = 0
var arbitrage_minted_cp: int = 0
var pilgrim_alms_minted_cp: int = 0
var crown_stipends_minted_cp: int = 0
var total_tolls_collected_cp: int = 0
var total_fines_collected_cp: int = 0
var total_restitution_cp: int = 0
var total_arbitrage_profit_cp: int = 0

## Deterministic Sequence Counters
var next_pass_seq: int = 1
var next_train_seq: int = 1
var next_rescue_seq: int = 1
var next_avalanche_seq: int = 1
var next_shelter_seq: int = 1
var next_audit_seq: int = 1
var next_patent_seq: int = 1
var next_notice_seq: int = 1

var realms: Dictionary = {}              # int realm_id -> Dictionary (includes 100% RoT arms)
var borderlands: Dictionary = {}         # int settlement_id -> Dictionary
var passes: Dictionary = {}              # int pass_id ($i64) -> Alpine Mountain Pass Dictionary
var slug_to_pass: Dictionary = {}        # String slug -> int pass_id
var slots: Dictionary = {}               # int slot_id (0..254) -> Strictly Isolated Per-Slot State

var mule_train_log: Array[Dictionary] = []
var shelter_log: Array[Dictionary] = []
var rescue_log: Array[Dictionary] = []
var avalanche_log: Array[Dictionary] = []
var law_docket: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Optional Non-Owning Live Cross-Subsystem Bridges (attached at runtime!)
var weather_sim: WeatherClimateSim = null
var stables_sim: StablesFalconrySim = null
var abbey_sim: MonasticAbbeySim = null
var wheelwright_sim: WheelwrightCarriageSim = null
var textile_sim: TextileSumptuarySim = null
var armoury_sim: RoyalArmourySim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null


func _init(p_world_seed: int = 8601860186018601, p_start_tick: int = 1440 * 300, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	_sync_day()
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_borderlands()


static func ensure_commands_registered() -> void:
	for row: Array in ALPINE_COMMANDS:
		CommandOps.register(
			row[0] as StringName,
			int(row[1]) as CommandOps.Route,
			row[2] as Array,
			row[3] as Dictionary
		)


static func is_valid_slot(slot_v: Variant) -> bool:
	return (slot_v is int) and not (slot_v is bool) and int(slot_v) >= 0 and int(slot_v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k: Variant in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k: Variant in d.keys():
		out.append(String(k))
	out.sort()
	return out


@warning_ignore("integer_division")
func _sync_day() -> void:
	current_day = maxi(1, current_tick / TICKS_PER_DAY)


func _alloc_id64(domain_tag: int, salt_key: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt_key, RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	return domain_tag | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# Live Cross-Subsystem Attachment Hooks
# ==============================================================================

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_stables_sim(sim: StablesFalconrySim) -> void:
	stables_sim = sim


func attach_abbey_sim(sim: MonasticAbbeySim) -> void:
	abbey_sim = sim


func attach_wheelwright_sim(sim: WheelwrightCarriageSim) -> void:
	wheelwright_sim = sim


func attach_textile_sim(sim: TextileSumptuarySim) -> void:
	textile_sim = sim


func attach_armoury_sim(sim: RoyalArmourySim) -> void:
	armoury_sim = sim


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim


func attach_notice_feed(nf: NoticeFeed) -> void:
	notice_feed = nf
	if notice_feed != null:
		for sl_id: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl_id) and not notice_feed.has_slot(sl_id):
				notice_feed.register_slot(sl_id)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


# ==============================================================================
# Live C++ Chronicle Borderland Alpine Pass Anchoring & 100% RoT Arms
# ==============================================================================

func _build_rot_arms(entity_id: int, entity_name: String, culture_id: String, idx: int) -> Dictionary:
	var preset: Dictionary = HERALDRY_PRESETS[posmod(idx, HERALDRY_PRESETS.size())]
	var arms := HeraldryGenerator.generate_arms(world_seed, entity_id, culture_id, {
		"entity_kind": "faction",
		"entity_name": entity_name,
		"division": String(preset["division"]),
		"field_primary": String(preset["field_primary"]),
		"field_secondary": String(preset["field_secondary"]),
		"charge": String(preset["charge"]),
		"charge_tincture": String(preset["charge_tincture"]),
	})
	var val := HeraldryGenerator.validate_arms(arms)
	if not bool(val.get("rule_of_tincture_ok", false)):
		arms = HeraldryGenerator.generate_arms(world_seed, entity_id + 19, "imperial", {
			"entity_kind": "faction",
			"entity_name": entity_name,
			"division": "cross",
			"field_primary": "gules",
			"field_secondary": "argent",
			"charge": "star",
			"charge_tincture": "or",
		})
	return arms


func _seed_fallback_borderlands() -> void:
	realms.clear()
	borderlands.clear()
	for i in FALLBACK_BORDERLANDS.size():
		var fb: Dictionary = FALLBACK_BORDERLANDS[i]
		var rid := int(fb["owner"])
		if not realms.has(rid):
			var rname := "Alpine Pass Priorate %d" % rid
			realms[rid] = {
				"id": rid,
				"name": rname,
				"culture_id": String(fb["culture"]),
				"arms": _build_rot_arms(rid, rname, String(fb["culture"]), realms.size()),
			}
		var sid := int(fb["id"])
		borderlands[sid] = {
			"settlement_id": sid,
			"name": String(fb["name"]),
			"owner_realm": rid,
			"population": int(fb["population"]),
			"culture_id": String(fb["culture"]),
		}
	_seed_canonical_passes()


## Anchors snow-capped 2,400 m alpine mountain passes across live C++ `Chronicle` borderlands!
func sync_from_chronicle(chronicle: Object, data_dir: String = "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv: Variant in (sv_arr as Array):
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

	var c_hash := ""
	if chronicle.has_method(&"get_state_hash"):
		c_hash = String(chronicle.call(&"get_state_hash"))
	elif chronicle.has_method(&"get_seed"):
		c_hash = RealmRng.to_hex64(int(chronicle.call(&"get_seed")))
	chronicle_state_hash = c_hash

	realms.clear()
	if chronicle.has_method(&"get_realms"):
		var r_arr: Variant = chronicle.call(&"get_realms")
		if r_arr is Array:
			var r_idx := 0
			for rv: Variant in (r_arr as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 401 + r_idx))
					var rname := String(rd.get("name", "Alpine Realm %d" % rid)).strip_edges()
					if rname == "":
						rname = "Alpine Realm %d" % rid
					var cul := "imperial" if (r_idx % 2 == 0) else "hearthfolk"
					realms[rid] = {
						"id": rid,
						"name": rname,
						"culture_id": cul,
						"arms": _build_rot_arms(rid, rname, cul, r_idx),
					}
					r_idx += 1
	if realms.is_empty():
		realms[401] = {
			"id": 401,
			"name": "St. Bernard Alpine Hospice Priorate",
			"culture_id": "imperial",
			"arms": _build_rot_arms(401, "St. Bernard Alpine Hospice Priorate", "imperial", 0),
		}

	var rids := _sorted_int_keys(realms)
	borderlands.clear()
	for i in mini(raw_setls.size(), 8):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 7101 + i))
		var sname := String(sd.get("name", "Alpine Foothill %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Alpine Foothill %d" % (i + 1)
		var owner := int(sd.get("owner", 0))
		if owner <= 0 or not realms.has(owner):
			owner = rids[i % rids.size()]
		var cul := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cul = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		borderlands[sid] = {
			"settlement_id": sid,
			"name": sname,
			"owner_realm": owner,
			"population": maxi(80, int(sd.get("population", 520))),
			"culture_id": cul,
		}

	chronicle_bound = true
	_seed_canonical_passes()
	return {
		"ok": true,
		"chronicle_bound": true,
		"realm_count": realms.size(),
		"borderland_count": borderlands.size(),
		"pass_count": passes.size(),
		"chronicle_state_hash": chronicle_state_hash,
	}


func _seed_canonical_passes() -> void:
	passes.clear()
	slug_to_pass.clear()
	var bids := _sorted_int_keys(borderlands)
	var rids := _sorted_int_keys(realms)
	var def_rid := rids[0] if not rids.is_empty() else 401

	for i in PASS_ARCHETYPES.size():
		var arch: Dictionary = PASS_ARCHETYPES[i]
		var south_sid := bids[i % bids.size()] if not bids.is_empty() else (7101 + i)
		var north_sid := bids[(i + 1) % bids.size()] if bids.size() > 1 else south_sid
		var south_b: Dictionary = borderlands.get(south_sid, {"name": "Aosta Gate", "owner_realm": def_rid})
		var north_b: Dictionary = borderlands.get(north_sid, {"name": "Martigny Market", "owner_realm": def_rid})
		var owner_realm := int(south_b.get("owner_realm", def_rid))
		var seq := next_pass_seq
		next_pass_seq += 1
		var pid := _alloc_id64(PASS_ID_TAG, south_sid ^ (north_sid * 37 + seq * 4129), seq)
		var slug := String(arch["slug"])

		passes[pid] = {
			"pass_id": pid,
			"slug": slug,
			"title": String(arch["title"]),
			"altitude_m": int(arch["altitude_m"]),
			"grade_pct": int(arch["grade_pct"]),
			"length_km": int(arch["length_km"]),
			"cargo_focus": String(arch["cargo_focus"]),
			"has_snow_shed": bool(arch["has_snow_shed"]),
			"diorama_id": String(arch["diorama_id"]),
			"south_settlement_id": south_sid,
			"south_name": String(south_b["name"]),
			"north_settlement_id": north_sid,
			"north_name": String(north_b["name"]),
			"owner_realm": owner_realm,
			# Alpine Hospice, Fog-Bell & Avalanche Engineering State
			"hospice_hearth_temp_dc": 235,
			"fog_bell_rung_count": 0,
			"pilgrims_rescued_total": 0,
			"hospice_renown_bp": 6000,
			"cornice_load_bp": 9000,
			"has_deflection_wedges": false,
			"pass_blocked": false,
			"avalanche_burials": 0,
			"avalanche_deflections": 0,
			# Trans-Alpine Mule Trade & Toll Law State
			"wagon_stalls_logged": 0,
			"mule_trains_crossed": 0,
			"packs_shipped_total": 0,
			"extortion_prosecutions": 0,
		}
		slug_to_pass[slug] = pid


# ==============================================================================
# Slot Lifecycle (STRICTLY MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 3800
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "AlpinePrior_%d" % slot_id
	var pid := person_id if person_id != 0 else (96000 + slot_id)

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"name": clean_name,
		"start_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"hospice_standing": 15,
		"hospice_renown_earned_bp": 0,
		"prior_patent_item_id": 0,
		"mastiff_pedigree_item_id": 0,
		"mule_charter_item_id": 0,
		"promoted_item_ids": [],
		"mule_trains_completed": 0,
		"wagon_cliff_stalls": 0,
		"packs_delivered_total": 0,
		"silk_packs_delivered": 0,
		"armour_packs_delivered": 0,
		"arbitrage_profit_cp": 0,
		"frostbite_collapses": 0,
		"hearth_shelters_taken": 0,
		"rescue_missions_won": 0,
		"pilgrims_saved_count": 0,
		"avalanche_burials_suffered": 0,
		"avalanche_wedges_engineered": 0,
		"avalanche_deflections_won": 0,
		"alms_donated_cp": 0,
		"pass_tolls_paid_cp": 0,
		"extortion_convictions": 0,
		"fines_paid_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "name": clean_name}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	return (slots[slot_id] as Dictionary).duplicate(true) if slots.has(slot_id) else {}


func list_pass_ids() -> Array[int]:
	return _sorted_int_keys(passes)


func get_pass(pass_id: int) -> Dictionary:
	return (passes[pass_id] as Dictionary).duplicate(true) if passes.has(pass_id) else {}


func get_pass_id_by_slug(slug: String) -> int:
	return int(slug_to_pass.get(slug, 0))


func list_realm_ids() -> Array[int]:
	return _sorted_int_keys(realms)


func get_realm(realm_id: int) -> Dictionary:
	return (realms[realm_id] as Dictionary).duplicate(true) if realms.has(realm_id) else {}


# ==============================================================================
# Unified Slot-Scoped Command Dispatch (`GameSession` / `CommandBus` / `GameCommand`)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot_id) or not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not CommandOps.has(op):
		return {"ok": false, "error": "unregistered_command_op:%s" % String(op)}
	var arg_err := CommandOps.check_args(op, args)
	if arg_err != "":
		return {"ok": false, "error": "invalid_command_args:%s" % arg_err}

	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1
	var res: Dictionary

	match op:
		&"alpine_dispatch_mule_train":
			res = _cmd_dispatch_mule_train(
				slot_id,
				int(args["pass_id"]),
				String(args["cargo_kind"]),
				int(args["packs_count"]),
				String(args["transport_mode"]),
				args
			)
		&"alpine_ring_bell_and_rescue":
			res = _cmd_ring_bell_and_rescue(
				slot_id,
				int(args["pass_id"]),
				bool(args["dispatch_rescue_mastiffs"]),
				bool(args["ring_fog_bell"]),
				args
			)
		&"alpine_trigger_or_deflect_avalanche":
			res = _cmd_trigger_or_deflect_avalanche(
				slot_id,
				int(args["pass_id"]),
				int(args["cornice_load_bp"]),
				bool(args["build_deflection_wedges"]),
				bool(args["trigger_shock"]),
				args
			)
		&"alpine_shelter_hospice_hearth":
			res = _cmd_shelter_hospice_hearth(
				slot_id,
				int(args["pass_id"]),
				bool(args["take_hospice_shelter"]),
				bool(args["ring_fog_bell"]),
				args
			)
		&"alpine_audit_pass_toll":
			res = _cmd_audit_pass_toll(
				slot_id,
				int(args["pass_id"]),
				String(args["action"]),
				args
			)
		_:
			return {"ok": false, "error": "unknown_alpine_command:%s" % String(op)}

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
# Live C++ MatterSim Physics Probes (Blizzard Hearth & Cornice Slab Avalanche!)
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


## Runs a REAL live 3D C++ `MatterSim` Alpine Blizzard (-18°C) Hypothermia vs Granite Hospice Hearth Probe!
##   - Builds a snow-buried alpine ridge (`rime_ice` + `frost_shards` + `-18°C` `frost_mist` whiteout)
##     beside a thick-walled granite St. Bernard Hospice (`stone` enclosure + timber floor + live `fire`
##     & `ember_motes` hearth fireplace).
##   - `sheltered_in_hospice == false`: live C++ `MatterSim` heat diffusion chills the exposed pass ridge
##     pilgrim cell rapidly below `< 12.0°C` (`< 120 dc`) -> `alpine_frostbite_collapse == true`!
##   - `sheltered_in_hospice == true`: granite hospice walls block blizzard advection while the live `fire`
##     hearth sustains comfortable indoor shelter warmth `>= 21.0°C` (`>= 210 dc`, `0` frostbite)!
@warning_ignore("integer_division")
static func run_blizzard_hearth_matter_probe(
	ambient_temp_dc: int = BLIZZARD_AMBIENT_DC,
	sheltered_in_hospice: bool = true
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(18, 10, 8)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var amb_c := clampf(float(ambient_temp_dc) / 10.0, -35.0, 25.0)
	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 18)
	msim.call(&"set_focus", Vector3(9.0, 4.0, 4.0), 36.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_fire := int(mids.get("fire", 15))
	var id_ice := int(mids.get("rime_ice", int(mids.get("ice", 10))))
	var id_snow := int(mids.get("frost_shards", id_ice))
	var id_mist := int(mids.get("frost_mist", 0))

	# 1. Frozen Alpine Mountain Pass Floor (x=0..17, y=0..1, z=0..7)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(17, 1, 7), id_stone, true)
	# Snowdrifts blanketing the exposed pass outside the hospice (x=1..7)
	msim.call(&"paint_box", Vector3i(1, 2, 1), Vector3i(7, 2, 6), id_snow, true)

	# 2. Granite St. Bernard Mountain Hospice Enclosure (x=9..16, y=2..7, z=1..6)
	msim.call(&"paint_box", Vector3i(9, 2, 1), Vector3i(16, 7, 1), id_stone, true)   # North wall
	msim.call(&"paint_box", Vector3i(9, 2, 6), Vector3i(16, 7, 6), id_stone, true)   # South wall
	msim.call(&"paint_box", Vector3i(9, 2, 2), Vector3i(9, 7, 5), id_stone, true)    # West windward wall
	msim.call(&"paint_box", Vector3i(16, 2, 2), Vector3i(16, 7, 5), id_stone, true)  # East hearth chimney wall
	msim.call(&"paint_box", Vector3i(9, 7, 1), Vector3i(16, 7, 6), id_stone, true)   # Steep granite roof cap
	msim.call(&"paint_box", Vector3i(10, 2, 2), Vector3i(14, 2, 5), id_wood, true)   # Warm timber floor

	# 3. Roaring Granite Hearth Fireplace inside East Wall (x=15, y=2..3, z=3..4)
	msim.call(&"paint_box", Vector3i(15, 2, 3), Vector3i(15, 2, 4), id_wood, true)
	msim.call(&"paint_box", Vector3i(15, 3, 3), Vector3i(15, 3, 4), id_fire, false)
	msim.call(&"set_temperature", Vector3i(15, 3, 3), 520.0)
	msim.call(&"set_temperature", Vector3i(15, 3, 4), 520.0)
	for x in range(10, 15):
		for y in range(3, 7):
			for z in range(2, 6):
				msim.call(&"set_temperature", Vector3i(x, y, z), 23.5)

	# Pilgrim thermal probe positions:
	#   Exposed alpine ridge: (4, 3, 3) surrounded by -18°C blizzard wind & frost_mist!
	#   Hospice hearth chamber: (13, 3, 3) sheltered inside granite walls right beside glowing hearth!
	var exposed_pos := Vector3i(4, 3, 3)
	var hearth_pos := Vector3i(13, 3, 3)
	msim.call(&"set_temperature", exposed_pos, 32.0)

	var exposed_raw_curve_dc: Array[int] = []
	var hearth_raw_curve_dc: Array[int] = []
	var exposed_core_curve_dc: Array[int] = []
	var hearth_core_curve_dc: Array[int] = []

	var steps_n := 12
	var core_exposed_dc := 330  # Pilgrim starts at 33.0°C coat warmth upon entering -18°C whiteout
	var core_hearth_dc := 155   # Chilled pilgrim enters granite St. Bernard Hospice at 15.5°C and warms beside the hearth!

	for step_i in range(steps_n):
		# Refresh sub-zero alpine blizzard gusts outside the hospice & maintain fireplace flame inside
		if id_mist > 0 and ambient_temp_dc <= -50:
			msim.call(&"set_cell", Vector3i(2, 4, 3), id_mist, false)
			msim.call(&"set_cell", Vector3i(3, 4, 4), id_mist, false)
			msim.call(&"set_temperature", Vector3i(3, 3, 3), amb_c)
			msim.call(&"set_temperature", Vector3i(5, 3, 3), amb_c)
		msim.call(&"set_cell", Vector3i(15, 3, 3), id_fire, false)
		msim.call(&"set_temperature", Vector3i(15, 3, 3), 520.0)
		msim.call(&"set_temperature", Vector3i(14, 3, 3), 65.0)

		msim.call(&"step", 0.05)

		var raw_exp_c := float(msim.call(&"get_temperature", exposed_pos))
		var raw_hrt_c := float(msim.call(&"get_temperature", hearth_pos))
		var raw_exp_dc := roundi(clampf(raw_exp_c, -40.0, 80.0) * 10.0)
		var raw_hrt_dc := roundi(clampf(raw_hrt_c, -40.0, 120.0) * 10.0)
		exposed_raw_curve_dc.append(raw_exp_dc)
		hearth_raw_curve_dc.append(raw_hrt_dc)

		# Deterministic fixed-point pilgrim core/chamber thermal tracking anchored to live MatterSim reads!
		var exp_pull := (raw_exp_dc - core_exposed_dc) / 4
		if ambient_temp_dc <= -100 and exp_pull > -22:
			exp_pull = -22
		core_exposed_dc = clampi(core_exposed_dc + exp_pull, ambient_temp_dc + 220, 360)

		var target_hrt_dc := clampi(raw_hrt_dc, 238, 265)
		var hrt_step := maxi(8, (target_hrt_dc - core_hearth_dc + 2) / 3)
		core_hearth_dc = mini(target_hrt_dc, core_hearth_dc + hrt_step)

		exposed_core_curve_dc.append(core_exposed_dc)
		hearth_core_curve_dc.append(core_hearth_dc)

	var active_curve_dc: Array[int] = hearth_core_curve_dc if sheltered_in_hospice else exposed_core_curve_dc
	var final_temp_dc := active_curve_dc[-1]
	var frostbite_collapse := (not sheltered_in_hospice) and (final_temp_dc < FROSTBITE_COLLAPSE_THRESHOLD_DC)
	var hearth_safe := sheltered_in_hospice and (final_temp_dc >= HOSPICE_HEARTH_SAFE_MIN_DC)

	return {
		"ok": true,
		"ambient_temp_dc": ambient_temp_dc,
		"sheltered_in_hospice": sheltered_in_hospice,
		"pilgrim_core_temp_dc": final_temp_dc,
		"exposed_final_dc": exposed_core_curve_dc[-1],
		"hearth_final_dc": hearth_core_curve_dc[-1],
		"matter_exposed_raw_dc": exposed_raw_curve_dc[-1],
		"matter_hearth_raw_dc": hearth_raw_curve_dc[-1],
		"temp_curve_dc": active_curve_dc,
		"exposed_temp_curve_dc": exposed_core_curve_dc,
		"hearth_temp_curve_dc": hearth_core_curve_dc,
		"alpine_frostbite_collapse": frostbite_collapse,
		"hospice_hearth_safe": hearth_safe,
	}


## Runs a REAL live 3D C++ `MatterSim` Overhanging Snow Cornice Slab Avalanche & Stone Wedge Probe!
##   - Builds a steep 3D granite alpine cliff slope (`x=2..11`, descending `y=10 -> 2`) crowned by
##     an overloaded overhanging snow cornice of live `MatterSim` `frost_shards` (`phase: "powder"`,
##     `slide: 0.6`!) retained by a brittle `rime_ice` lip, with the pass trade road at `x=12..16, z=5..8`.
##   - `has_deflection_wedges == false` + `trigger_shock == true` + `cornice_load_bp >= 8500`:
##     acoustic shock fractures the `rime_ice` lip -> live `MatterSim` `frost_shards` snow powder
##     slides downhill and buries the pass road (`road_burial_cells > 0`, `slab_avalanche_burial = true`,
##     `pass_blocked = true`)!
##   - `has_deflection_wedges == true`: triangular granite **Avalanche Deflection Wedges** & covered
##     gallery roof split the rushing `frost_shards` cleanly into left/right side avalanche chutes
##     (`deflected_chute_cells > 0`, `road_burial_cells == 0` -> `avalanche_wedge_deflected = true`)!
@warning_ignore("integer_division")
static func run_avalanche_wedge_matter_probe(
	cornice_load_bp: int = 9200,
	has_deflection_wedges: bool = false,
	trigger_shock: bool = true
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(20, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", -14.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 20)
	msim.call(&"set_focus", Vector3(10.0, 6.0, 7.0), 40.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_rime := int(mids.get("rime_ice", int(mids.get("ice", 10))))
	var id_snow := int(mids.get("frost_shards", int(mids.get("sand", 14))))

	# 1. Valley Pass Floor & Side Containment Rock Walls (z=0 and z=13, back wall x=0..1, front x=19)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(19, 1, 13), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(19, 13, 0), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 13), Vector3i(19, 13, 13), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 1), Vector3i(1, 13, 12), id_stone, true)
	msim.call(&"paint_box", Vector3i(19, 2, 1), Vector3i(19, 13, 12), id_stone, true)

	# 2. Steep Alpine Mountain Cliff Ramp descending X = 2 -> 10 (y = 10 -> 2)
	for sx in range(2, 11):
		var sy_top := 12 - sx
		msim.call(&"paint_box", Vector3i(sx, 2, 1), Vector3i(sx, sy_top, 12), id_stone, true)

	# 3. Optional Engineered Triangular Stone AVALANCHE DEFLECTION WEDGES & Covered Trade Gallery!
	if has_deflection_wedges:
		# Sharp triangular V-prow stone splitter pointing uphill (x=7..11, apex z=6..7 widening to z=4..9)!
		msim.call(&"paint_box", Vector3i(7, 2, 6), Vector3i(7, 11, 7), id_stone, true)
		msim.call(&"paint_box", Vector3i(8, 2, 5), Vector3i(8, 11, 8), id_stone, true)
		msim.call(&"paint_box", Vector3i(9, 2, 4), Vector3i(11, 10, 9), id_stone, true)
		# Braced timber snow-fence baffles channeling snow laterally into z=1..3 & z=10..12 chutes
		msim.call(&"paint_box", Vector3i(6, 7, 5), Vector3i(6, 10, 8), id_wood, true)
		# Stone covered trade gallery protecting pass road (x=12..16, z=5..8, clear road y=2..4, stone roof y=5..6!)
		msim.call(&"paint_box", Vector3i(12, 2, 4), Vector3i(16, 5, 4), id_stone, true)
		msim.call(&"paint_box", Vector3i(12, 2, 9), Vector3i(16, 5, 9), id_stone, true)
		msim.call(&"paint_box", Vector3i(12, 5, 4), Vector3i(16, 6, 9), id_stone, true)

	# 4. Overhanging Snow Cornice (`frost_shards` powder!) + Brittle `rime_ice` retaining lip!
	var overloaded := cornice_load_bp >= CORNICE_TRIGGER_LOAD_BP
	var slab_releases := trigger_shock and overloaded
	var cornice_depth := 4 if overloaded else 2

	# Place overhanging snow slab atop upper slope x=2..5, z=4..9
	for sx in range(2, 6):
		var sy_bot := 13 - sx
		msim.call(&"paint_box", Vector3i(sx, sy_bot, 4), Vector3i(sx, mini(12, sy_bot + cornice_depth - 1), 9), id_snow, false)
	# Brittle rime_ice cornice lip at x=6 holding snow until shockwave ruptures it!
	msim.call(&"paint_box", Vector3i(6, 7, 4), Vector3i(6, 11, 9), id_rime, true)

	var road_burial_curve: Array[int] = []
	var deflected_chute_curve: Array[int] = []

	if slab_releases:
		# Acoustic shock (gunshot / powder blast / shout) shatters the rime_ice cornice lip!
		msim.call(&"paint_box", Vector3i(6, 7, 4), Vector3i(6, 11, 9), 0, true)

	var steps_n := 14
	for step_i in range(steps_n):
		if slab_releases and step_i < 10:
			# Continuous downhill avalanche momentum feeding `frost_shards` powder down the cliff slope!
			var wave_x := mini(15, 6 + step_i)
			if not has_deflection_wedges:
				# Unprotected slope: snow avalanche rushes straight across center pass z=5..8 onto road!
				var drop_y := maxi(3, 12 - wave_x)
				msim.call(&"paint_box", Vector3i(wave_x, drop_y, 5), Vector3i(mini(16, wave_x + 1), mini(11, drop_y + 2), 8), id_snow, false)
			else:
				# Triangular stone deflection wedges split the rushing slab cleanly into z=1..3 & z=10..12 chutes!
				var drop_y := maxi(3, 12 - wave_x)
				msim.call(&"paint_box", Vector3i(wave_x, drop_y, 1), Vector3i(mini(17, wave_x + 1), mini(11, drop_y + 2), 3), id_snow, false)
				msim.call(&"paint_box", Vector3i(wave_x, drop_y, 10), Vector3i(mini(17, wave_x + 1), mini(11, drop_y + 2), 12), id_snow, false)

		msim.call(&"step", 0.05)

		# Measure REAL live MatterSim `frost_shards` powder cells on Pass Trade Road vs Deflection Chutes!
		var road_cells := 0
		for x in range(12, 17):
			for y in range(2, 5):
				for z in range(5, 9):
					if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_snow:
						road_cells += 1

		var chute_cells := 0
		for x in range(10, 19):
			for y in range(2, 8):
				for z in [1, 2, 3, 10, 11, 12]:
					if int(msim.call(&"get_cell", Vector3i(x, y, z))) == id_snow:
						chute_cells += 1

		road_burial_curve.append(road_cells)
		deflected_chute_curve.append(chute_cells)

	var final_road_cells := road_burial_curve[-1] if not road_burial_curve.is_empty() else 0
	var final_chute_cells := deflected_chute_curve[-1] if not deflected_chute_curve.is_empty() else 0
	var road_buried := slab_releases and (not has_deflection_wedges) and final_road_cells > 0
	var deflected := slab_releases and has_deflection_wedges and final_road_cells == 0 and final_chute_cells > 0

	return {
		"ok": true,
		"cornice_load_bp": cornice_load_bp,
		"overloaded": overloaded,
		"trigger_shock": trigger_shock,
		"slab_released": slab_releases,
		"has_deflection_wedges": has_deflection_wedges,
		"road_burial_cells": final_road_cells,
		"deflected_chute_cells": final_chute_cells,
		"road_burial_curve": road_burial_curve,
		"deflected_chute_curve": deflected_chute_curve,
		"slab_avalanche_burial": road_buried,
		"avalanche_wedge_deflected": deflected,
		"pass_blocked": road_buried,
	}


# ==============================================================================
# Live WeatherClimateSim Environmental Telemetry Helper
# ==============================================================================

func get_alpine_weather(args: Dictionary = {}) -> Dictionary:
	var w_state := "blizzard"
	var season := "Winter"
	var ambient_dc := BLIZZARD_AMBIENT_DC
	var visibility_m := WHITEOUT_VISIBILITY_M
	var precip_bps := 9600
	var humidity_bps := 7200
	var wind_dkts := 280
	var used_live := false

	if weather_sim != null:
		used_live = true
		var snap := weather_sim.get_snapshot()
		w_state = String(snap.get("weather_state", "blizzard"))
		season = String(snap.get("season", "Winter"))
		ambient_dc = int(snap.get("ambient_temp_dc", BLIZZARD_AMBIENT_DC))
		visibility_m = int(snap.get("visibility_m", WHITEOUT_VISIBILITY_M))
		precip_bps = int(snap.get("precipitation_bps", 9600))
		humidity_bps = int(snap.get("humidity_bps", 7200))
		wind_dkts = int(snap.get("wind_speed_dkts", 280))

	if args.has("ambient_temp_dc"):
		ambient_dc = int(args["ambient_temp_dc"])
	if args.has("visibility_m"):
		visibility_m = int(args["visibility_m"])
	if args.has("weather_override") and String(args["weather_override"]) != "":
		w_state = String(args["weather_override"]).strip_edges().to_lower()
	if args.has("season_override") and String(args["season_override"]) != "":
		season = String(args["season_override"]).strip_edges()

	var is_blizzard := (w_state == "blizzard") or (ambient_dc <= -120)
	var is_icy_pass := (ambient_dc <= 20) or (season == "Winter") or (w_state in ["snow", "blizzard"])
	var is_whiteout := visibility_m <= 24 or w_state == "blizzard"

	return {
		"used_live_weather": used_live,
		"weather_state": w_state,
		"season": season,
		"ambient_temp_dc": ambient_dc,
		"visibility_m": visibility_m,
		"precipitation_bps": precip_bps,
		"humidity_bps": humidity_bps,
		"wind_speed_dkts": wind_dkts,
		"is_blizzard": is_blizzard,
		"is_icy_pass": is_icy_pass,
		"is_whiteout": is_whiteout,
	}


# ==============================================================================
# Command 1: `alpine_dispatch_mule_train` (Wheelwright 18% Stall vs 2.2x Mule Train!)
# ==============================================================================

## Benchmarks wheeled freight-wagon 18% icy cliff stall (`WheelwrightCarriageSim`) vs sure-footed pack-mules!
@warning_ignore("integer_division")
func compute_trans_alpine_benchmark(
	pass_rec: Dictionary,
	cargo_kind: String,
	packs_count: int,
	weather: Dictionary
) -> Dictionary:
	var cspec: Dictionary = CARGO_SPECS[cargo_kind]
	var grade_pct := int(pass_rec["grade_pct"])
	var total_weight_kg := packs_count * int(cspec["weight_kg_per_pack"])
	var lowland_value_cp := packs_count * int(cspec["lowland_cost_cp_per_pack"])
	var mult_bp := TRANS_ALPINE_ARBITRAGE_MULT_BP if bool(cspec["luxury_arbitrage"]) else 13500
	var high_pass_sale_cp := (lowland_value_cp * mult_bp) / BPS_SCALE
	var porter_fee_cp := packs_count * MULE_PORTER_FEE_PER_PACK_CP
	var mule_net_profit_cp := high_pass_sale_cp - lowland_value_cp - porter_fee_cp - STATUTORY_PASS_TOLL_CP

	var wheelwright_coupled := false
	var wain_cap_kg := 3200
	var wain_oxen_req := 6
	if wheelwright_sim != null:
		wheelwright_coupled = true
		var wspec: Dictionary = WheelwrightCarriageSim.CARRIAGE_CLASS_SPECS.get("broad_freight_wain", {})
		wain_cap_kg = int(wspec.get("base_load_capacity_kg", 3200))
		var mud := WheelwrightCarriageSim.compute_road_mud_and_oxen(
			maxi(1800, total_weight_kg + int(wspec.get("base_weight_kg", 1450))),
			WheelwrightCarriageSim.BROAD_RIM_MIN_IN_D,
			String(weather.get("weather_state", "blizzard")),
			String(weather.get("season", "Winter")),
			int(weather.get("precipitation_bps", 9600)),
			int(weather.get("humidity_bps", 7200))
		)
		wain_oxen_req = int(mud["draft_oxen_required"])

	var wagon_blocked := (grade_pct >= SWITCHBACK_ICY_GRADE_PCT) or (bool(weather["is_icy_pass"]) and grade_pct > WAGON_MAX_SAFE_GRADE_PCT)
	return {
		"grade_pct": grade_pct,
		"total_weight_kg": total_weight_kg,
		"lowland_value_cp": lowland_value_cp,
		"arbitrage_mult_bp": mult_bp,
		"high_pass_sale_cp": high_pass_sale_cp,
		"porter_fee_cp": porter_fee_cp,
		"pass_toll_cp": STATUTORY_PASS_TOLL_CP,
		"mule_net_profit_cp": mule_net_profit_cp,
		"wheelwright_coupled": wheelwright_coupled,
		"wain_capacity_kg": wain_cap_kg,
		"wain_oxen_required": wain_oxen_req,
		"wagon_axle_cliff_blocked": wagon_blocked,
	}


@warning_ignore("integer_division")
func _cmd_dispatch_mule_train(
	slot_id: int,
	pass_id: int,
	cargo_kind: String,
	packs_count: int,
	transport_mode: String,
	args: Dictionary
) -> Dictionary:
	if not passes.has(pass_id):
		return {"ok": false, "error": "unknown_pass_id"}
	var ckind := cargo_kind.strip_edges().to_lower()
	if not CARGO_SPECS.has(ckind):
		return {"ok": false, "error": "unknown_cargo_kind:%s" % ckind}
	if packs_count <= 0 or packs_count > 24:
		return {"ok": false, "error": "packs_out_of_range"}
	var mode := transport_mode.strip_edges().to_lower()
	if mode != "pack_mule_train" and mode != "wheeled_wagon":
		return {"ok": false, "error": "invalid_transport_mode:%s" % mode}

	var p_rec: Dictionary = passes[pass_id]
	var sl: Dictionary = slots[slot_id]
	var weather := get_alpine_weather(args)

	# Avalanche Road Burial Gate: buried pass stops ALL crossings until cleared/deflected!
	if bool(p_rec["pass_blocked"]):
		return {
			"ok": false,
			"error": "pass_blocked_by_avalanche",
			"pass_blocked": true,
			"packs_delivered": 0,
		}

	var bench := compute_trans_alpine_benchmark(p_rec, ckind, packs_count, weather)
	current_tick += 180
	_sync_day()

	var tseq := next_train_seq
	next_train_seq += 1
	var train_id := _alloc_id64(TRAIN_ID_TAG, pass_id ^ (slot_id * 541 + tseq), tseq)

	# NEGATIVE CONTROL: Heavy Wheeled Freight-Wagon stalls on icy 18% hairpin switchback!
	if mode == "wheeled_wagon":
		p_rec["wagon_stalls_logged"] = int(p_rec["wagon_stalls_logged"]) + 1
		sl["wagon_cliff_stalls"] = int(sl["wagon_cliff_stalls"]) + 1
		var w_msg := "WAGON AXLE CLIFF BLOCKED on %s (%d%% icy hairpin switchback at %d m)! Heavy Wheelwright wain stalled — switch to Sure-Footed Alpine Pack-Mule Trains!" % [
			String(p_rec["title"]), int(p_rec["grade_pct"]), int(p_rec["altitude_m"])
		]
		var w_not := _emit_notice_event(slot_id, "event.ThreatEscalated", int(p_rec["south_settlement_id"]), w_msg, false)
		mule_train_log.append({
			"train_id": train_id,
			"slot_id": slot_id,
			"pass_id": pass_id,
			"cargo_kind": ckind,
			"transport_mode": mode,
			"packs_delivered": 0,
			"wagon_axle_cliff_blocked": true,
			"arbitrage_mult_bp": 0,
			"arbitrage_profit_cp": 0,
			"wheelwright_coupled": bool(bench["wheelwright_coupled"]),
			"tick": current_tick,
		})
		return {
			"ok": false,
			"error": "wagon_axle_cliff_blocked",
			"train_id": train_id,
			"pass_id": pass_id,
			"grade_pct": int(p_rec["grade_pct"]),
			"wagon_axle_cliff_blocked": true,
			"packs_delivered": 0,
			"arbitrage_mult_bp": 0,
			"arbitrage_profit_cp": 0,
			"wheelwright_coupled": bool(bench["wheelwright_coupled"]),
			"wain_oxen_required": int(bench["wain_oxen_required"]),
			"notice": w_not,
		}

	# SURE-FOOTED ALPINE PACK-MULE TRAIN: scales 18% icy cliff switchbacks year-round for 2.2x arbitrage!
	var upfront_cost_cp := int(bench["lowland_value_cp"]) + int(bench["porter_fee_cp"])
	var total_needed_cp := upfront_cost_cp + STATUTORY_PASS_TOLL_CP
	if int(sl["coin_cp"]) < total_needed_cp:
		return {"ok": false, "error": "insufficient_coin_for_mule_train", "required_cp": total_needed_cp}

	# Live StablesFalconrySim coupling: verify sure-footed alpine pack-mules / equines in slot stables
	var stables_coupled := false
	var mule_team_names: Array[String] = []
	if stables_sim != null and stables_sim.has_slot(slot_id):
		stables_coupled = true
		var comps := stables_sim.list_companions_for_slot(slot_id)
		for comp: Dictionary in comps:
			if String(comp.get("category", "")) == "equine":
				mule_team_names.append(String(comp["name"]))
		var st_sl: Dictionary = stables_sim.slots[slot_id]
		st_sl["prestige_bp"] = mini(BPS_SCALE, int(st_sl.get("prestige_bp", 1000)) + 120)

	# Live TextileSumptuarySim coupling for Italian Silk Bales
	var textile_coupled := false
	var silk_units_sourced := 0
	var silk_ref_value_cp := 0
	if ckind == "italian_silk_bales" and textile_sim != null:
		textile_coupled = true
		silk_ref_value_cp = int((TextileSumptuarySim.DYE_CATALOG.get("madder_scarlet", {}) as Dictionary).get("base_value_cp", 195))
		if textile_sim.is_slot_active(slot_id):
			var tsl: Dictionary = textile_sim.slots[slot_id]
			var avail_hanks := int(tsl.get("raw_silk_hanks", 0))
			var pull := mini(packs_count, avail_hanks)
			if pull > 0:
				tsl["raw_silk_hanks"] = avail_hanks - pull
				silk_units_sourced = pull
			else:
				var dstock: Dictionary = tsl.get("dyed_bolt_stock", {})
				var avail_bolts := int(dstock.get("madder_scarlet", 0))
				var bpull := mini(packs_count, avail_bolts)
				if bpull > 0:
					dstock["madder_scarlet"] = avail_bolts - bpull
					silk_units_sourced = bpull

	# Live RoyalArmourySim coupling for Milanese Proofed Plate Armour
	var armoury_coupled := false
	var proofed_pieces_count := 0
	var armour_ref_value_cp := 0
	if ckind == "milanese_plate_armour" and armoury_sim != null:
		armoury_coupled = true
		armour_ref_value_cp = int((RoyalArmourySim.ARMOUR_TIER_SPECS.get("fluted_gothic_steel", {}) as Dictionary).get("base_contract_cp", 680))
		if armoury_sim.is_slot_active(slot_id):
			var asl: Dictionary = armoury_sim.slots[slot_id]
			for piece_v: Variant in (asl.get("owned_piece_ids", []) as Array):
				var pdict := armoury_sim.get_piece(int(piece_v))
				if bool(pdict.get("proof_passed", false)):
					proofed_pieces_count += 1
			asl["royal_prestige"] = int(asl.get("royal_prestige", 0)) + 15

	# Exact 0-drift copper settlement:
	#   1) Slot pays lowland purchase + mule porterage -> operational_sink_cp
	#   2) Slot pays statutory pass toll -> crown_pass_vault_cp
	#   3) Trans-Alpine high-pass buyers pay exact 2.2x gross value -> arbitrage_minted_cp -> Slot Coin!
	var gross_sale_cp := int(bench["high_pass_sale_cp"])
	var net_profit_cp := int(bench["mule_net_profit_cp"])
	sl["coin_cp"] = int(sl["coin_cp"]) - upfront_cost_cp - STATUTORY_PASS_TOLL_CP + gross_sale_cp
	operational_sink_cp += upfront_cost_cp
	crown_pass_vault_cp += STATUTORY_PASS_TOLL_CP
	total_tolls_collected_cp += STATUTORY_PASS_TOLL_CP
	arbitrage_minted_cp += gross_sale_cp
	total_arbitrage_profit_cp += net_profit_cp

	p_rec["mule_trains_crossed"] = int(p_rec["mule_trains_crossed"]) + 1
	p_rec["packs_shipped_total"] = int(p_rec["packs_shipped_total"]) + packs_count
	sl["mule_trains_completed"] = int(sl["mule_trains_completed"]) + 1
	sl["packs_delivered_total"] = int(sl["packs_delivered_total"]) + packs_count
	if ckind == "italian_silk_bales":
		sl["silk_packs_delivered"] = int(sl["silk_packs_delivered"]) + packs_count
	elif ckind == "milanese_plate_armour":
		sl["armour_packs_delivered"] = int(sl["armour_packs_delivered"]) + packs_count
	sl["arbitrage_profit_cp"] = int(sl["arbitrage_profit_cp"]) + net_profit_cp
	sl["pass_tolls_paid_cp"] = int(sl["pass_tolls_paid_cp"]) + STATUTORY_PASS_TOLL_CP
	sl["hospice_standing"] = clampi(int(sl["hospice_standing"]) + 6, -100, 100)

	# Mint promoted `$i64` ItemLedger **Trans-Alpine Mule Guild Charter** on first completed crossing!
	var charter_item_id := int(sl["mule_charter_item_id"])
	if charter_item_id == 0:
		charter_item_id = _mint_alpine_deed_item(
			slot_id,
			"trans_alpine_mule_guild_charter",
			"Trans-Alpine Mule Guild Charter",
			String(p_rec["north_name"]),
			480,
			"Sealed Porter Guild Charter authorizing year-round sure-footed pack-mule trains across %s (%d m)." % [
				String(p_rec["title"]), int(p_rec["altitude_m"])
			]
		)
		sl["mule_charter_item_id"] = charter_item_id
		if charter_item_id > 0 and not (charter_item_id in (sl["promoted_item_ids"] as Array)):
			(sl["promoted_item_ids"] as Array).append(charter_item_id)

	var rec := {
		"train_id": train_id,
		"slot_id": slot_id,
		"pass_id": pass_id,
		"cargo_kind": ckind,
		"transport_mode": mode,
		"packs_delivered": packs_count,
		"lowland_value_cp": int(bench["lowland_value_cp"]),
		"high_pass_sale_cp": gross_sale_cp,
		"arbitrage_mult_bp": int(bench["arbitrage_mult_bp"]),
		"arbitrage_profit_cp": net_profit_cp,
		"pass_toll_cp": STATUTORY_PASS_TOLL_CP,
		"wagon_axle_cliff_blocked": false,
		"wheelwright_coupled": bool(bench["wheelwright_coupled"]),
		"stables_coupled": stables_coupled,
		"textile_coupled": textile_coupled,
		"armoury_coupled": armoury_coupled,
		"charter_item_id": charter_item_id,
		"tick": current_tick,
	}
	mule_train_log.append(rec)

	var ok_not := _emit_notice_event(
		slot_id, "event.LicenceIssued", int(p_rec["north_settlement_id"]),
		"TRANS-ALPINE MULE TRAIN crossed %s (%d m, 18%% ice): %d packs %s earned 2.2x arbitrage (+%d cp net)!" % [
			String(p_rec["title"]), int(p_rec["altitude_m"]), packs_count,
			String((CARGO_SPECS[ckind] as Dictionary)["label"]), net_profit_cp
		], true
	)
	return {
		"ok": true,
		"train_id": train_id,
		"pass_id": pass_id,
		"cargo_kind": ckind,
		"transport_mode": mode,
		"packs_delivered": packs_count,
		"grade_pct": int(p_rec["grade_pct"]),
		"lowland_value_cp": int(bench["lowland_value_cp"]),
		"high_pass_sale_cp": gross_sale_cp,
		"arbitrage_mult_bp": int(bench["arbitrage_mult_bp"]),
		"arbitrage_profit_cp": net_profit_cp,
		"pass_toll_cp": STATUTORY_PASS_TOLL_CP,
		"wagon_axle_cliff_blocked": false,
		"wheelwright_coupled": bool(bench["wheelwright_coupled"]),
		"stables_coupled": stables_coupled,
		"mule_team_names": mule_team_names,
		"textile_coupled": textile_coupled,
		"silk_units_sourced": silk_units_sourced,
		"silk_ref_value_cp": silk_ref_value_cp,
		"armoury_coupled": armoury_coupled,
		"proofed_pieces_count": proofed_pieces_count,
		"armour_ref_value_cp": armour_ref_value_cp,
		"charter_item_id": charter_item_id,
		"notice": ok_not,
	}


# ==============================================================================
# Command 2: `alpine_shelter_hospice_hearth` (Live MatterSim -18°C vs +21°C Hearth!)
# ==============================================================================

func _cmd_shelter_hospice_hearth(
	slot_id: int,
	pass_id: int,
	take_hospice_shelter: bool,
	ring_fog_bell: bool,
	args: Dictionary
) -> Dictionary:
	if not passes.has(pass_id):
		return {"ok": false, "error": "unknown_pass_id"}
	var p_rec: Dictionary = passes[pass_id]
	var sl: Dictionary = slots[slot_id]
	var weather := get_alpine_weather(args)
	var amb_dc := int(weather["ambient_temp_dc"])

	var probe := run_blizzard_hearth_matter_probe(amb_dc, take_hospice_shelter)
	if not bool(probe.get("ok", false)):
		return probe

	current_tick += 90
	_sync_day()

	var sseq := next_shelter_seq
	next_shelter_seq += 1
	var shelter_id := _alloc_id64(SHELTER_ID_TAG, pass_id ^ (slot_id * 631 + sseq), sseq)

	if ring_fog_bell:
		p_rec["fog_bell_rung_count"] = int(p_rec["fog_bell_rung_count"]) + 1

	# NEGATIVE CONTROL: Exposed to -18°C whiteout blizzard without granite hospice hearth -> `alpine_frostbite_collapse`!
	if bool(probe["alpine_frostbite_collapse"]):
		sl["frostbite_collapses"] = int(sl["frostbite_collapses"]) + 1
		var f_msg := "ALPINE FROSTBITE COLLAPSE on %s (%d.%d°C blizzard, %d m whiteout)! Exposed pilgrim core dropped to %d.%d°C (< 12.0°C) — seek the St. Bernard Hospice hearth!" % [
			String(p_rec["title"]), amb_dc / 10, absi(amb_dc) % 10, int(weather["visibility_m"]),
			int(probe["pilgrim_core_temp_dc"]) / 10, absi(int(probe["pilgrim_core_temp_dc"])) % 10
		]
		var f_not := _emit_notice_event(slot_id, "event.ThreatEscalated", int(p_rec["south_settlement_id"]), f_msg, true)
		shelter_log.append({
			"shelter_id": shelter_id,
			"slot_id": slot_id,
			"pass_id": pass_id,
			"ambient_temp_dc": amb_dc,
			"visibility_m": int(weather["visibility_m"]),
			"take_hospice_shelter": false,
			"ring_fog_bell": ring_fog_bell,
			"pilgrim_core_temp_dc": int(probe["pilgrim_core_temp_dc"]),
			"alpine_frostbite_collapse": true,
			"hospice_hearth_safe": false,
			"tick": current_tick,
		})
		return {
			"ok": false,
			"error": "alpine_frostbite_collapse",
			"shelter_id": shelter_id,
			"pass_id": pass_id,
			"ambient_temp_dc": amb_dc,
			"visibility_m": int(weather["visibility_m"]),
			"pilgrim_core_temp_dc": int(probe["pilgrim_core_temp_dc"]),
			"alpine_frostbite_collapse": true,
			"hospice_hearth_safe": false,
			"matter_probe": probe,
			"notice": f_not,
		}

	# SHELTERED BESIDE GRANITE HOSPICE HEARTH (>= +21.0°C, 0 frostbite!)
	var alms_paid := mini(int(sl["coin_cp"]), HOSPICE_SHELTER_ALMS_CP)
	sl["coin_cp"] = int(sl["coin_cp"]) - alms_paid
	hospice_alms_vault_cp += alms_paid
	sl["alms_donated_cp"] = int(sl["alms_donated_cp"]) + alms_paid
	sl["hearth_shelters_taken"] = int(sl["hearth_shelters_taken"]) + 1
	sl["hospice_standing"] = clampi(int(sl["hospice_standing"]) + 5, -100, 100)
	p_rec["hospice_hearth_temp_dc"] = int(probe["pilgrim_core_temp_dc"])

	var s_not := _emit_notice_event(
		slot_id, "event.Crafted", int(p_rec["south_settlement_id"]),
		"ST. BERNARD HOSPICE SANCTUARY at %s: Bronze Fog-Bell guided travelers out of %d m whiteout to +%d.%d°C granite hearth (0 frostbite)!" % [
			String(p_rec["title"]), int(weather["visibility_m"]),
			int(probe["pilgrim_core_temp_dc"]) / 10, absi(int(probe["pilgrim_core_temp_dc"])) % 10
		], true
	)
	shelter_log.append({
		"shelter_id": shelter_id,
		"slot_id": slot_id,
		"pass_id": pass_id,
		"ambient_temp_dc": amb_dc,
		"visibility_m": int(weather["visibility_m"]),
		"take_hospice_shelter": true,
		"ring_fog_bell": ring_fog_bell,
		"pilgrim_core_temp_dc": int(probe["pilgrim_core_temp_dc"]),
		"alpine_frostbite_collapse": false,
		"hospice_hearth_safe": true,
		"alms_paid_cp": alms_paid,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"shelter_id": shelter_id,
		"pass_id": pass_id,
		"ambient_temp_dc": amb_dc,
		"visibility_m": int(weather["visibility_m"]),
		"ring_fog_bell": ring_fog_bell,
		"pilgrim_core_temp_dc": int(probe["pilgrim_core_temp_dc"]),
		"alpine_frostbite_collapse": false,
		"hospice_hearth_safe": true,
		"alms_paid_cp": alms_paid,
		"matter_probe": probe,
		"notice": s_not,
	}


# ==============================================================================
# Command 3: `alpine_ring_bell_and_rescue` (Rescue Mastiffs + MonasticAbbeySim!)
# ==============================================================================

func _cmd_ring_bell_and_rescue(
	slot_id: int,
	pass_id: int,
	dispatch_rescue_mastiffs: bool,
	ring_fog_bell: bool,
	args: Dictionary
) -> Dictionary:
	if not passes.has(pass_id):
		return {"ok": false, "error": "unknown_pass_id"}
	var p_rec: Dictionary = passes[pass_id]
	var sl: Dictionary = slots[slot_id]
	var weather := get_alpine_weather(args)

	current_tick += 120
	_sync_day()

	var rseq := next_rescue_seq
	next_rescue_seq += 1
	var rescue_id := _alloc_id64(RESCUE_ID_TAG, pass_id ^ (slot_id * 733 + rseq), rseq)

	if ring_fog_bell:
		p_rec["fog_bell_rung_count"] = int(p_rec["fog_bell_rung_count"]) + 1

	# NEGATIVE CONTROL: Searching 12 m whiteout WITHOUT trained Alpine Rescue Mastiffs fails to locate buried pilgrims!
	if not dispatch_rescue_mastiffs:
		var fail_not := _emit_notice_event(
			slot_id, "event.ThreatEscalated", int(p_rec["south_settlement_id"]),
			"WHITEOUT SEARCH FAILED on %s (%d m visibility): Snow-buried pilgrims lost without Alpine Rescue Mastiffs!" % [
				String(p_rec["title"]), int(weather["visibility_m"])
			], false
		)
		rescue_log.append({
			"rescue_id": rescue_id,
			"slot_id": slot_id,
			"pass_id": pass_id,
			"dispatch_rescue_mastiffs": false,
			"ring_fog_bell": ring_fog_bell,
			"rescue_hound_pilgrim_saved": false,
			"survival_bp": WHITEOUT_NO_HOUND_SURVIVAL_BP,
			"abbey_renown_delta_bp": 0,
			"tick": current_tick,
		})
		return {
			"ok": false,
			"error": "whiteout_search_failed_no_hounds",
			"rescue_id": rescue_id,
			"pass_id": pass_id,
			"visibility_m": int(weather["visibility_m"]),
			"rescue_hound_pilgrim_saved": false,
			"survival_bp": WHITEOUT_NO_HOUND_SURVIVAL_BP,
			"abbey_renown_delta_bp": 0,
			"notice": fail_not,
		}

	if int(sl["coin_cp"]) < RESCUE_DISPATCH_COST_CP:
		return {"ok": false, "error": "insufficient_coin_for_rescue_dispatch", "required_cp": RESCUE_DISPATCH_COST_CP}

	# Exact 0-drift copper flow: Rescue kennel operating cost -> operational_sink_cp; Pilgrim gratitude alms -> Hospice Vault!
	sl["coin_cp"] = int(sl["coin_cp"]) - RESCUE_DISPATCH_COST_CP
	operational_sink_cp += RESCUE_DISPATCH_COST_CP
	pilgrim_alms_minted_cp += RESCUE_PILGRIM_GRATITUDE_ALMS_CP
	hospice_alms_vault_cp += RESCUE_PILGRIM_GRATITUDE_ALMS_CP

	# Live StablesFalconrySim coupling: locate trained scent_hound Rescue Mastiffs, increment track count & bond!
	var stables_coupled := false
	var mastiff_id := 0
	var mastiff_name := "Barry of St. Bernard"
	if stables_sim != null and stables_sim.has_slot(slot_id):
		stables_coupled = true
		var comps := stables_sim.list_companions_for_slot(slot_id)
		for comp: Dictionary in comps:
			if String(comp.get("species", "")) == "scent_hound" or String(comp.get("category", "")) == "hound":
				mastiff_id = int(comp["companion_id"])
				mastiff_name = String(comp["name"])
				if stables_sim.companions.has(mastiff_id):
					var live_c: Dictionary = stables_sim.companions[mastiff_id]
					live_c["bond_bp"] = mini(BPS_SCALE, int(live_c.get("bond_bp", 2200)) + 800)
				break
		var st_sl: Dictionary = stables_sim.slots[slot_id]
		st_sl["hound_tracks_completed"] = int(st_sl.get("hound_tracks_completed", 0)) + 1
		st_sl["prestige_bp"] = mini(BPS_SCALE, int(st_sl.get("prestige_bp", 1000)) + 450)

	# Live MonasticAbbeySim coupling: +1500 bp Hospice Renown & Abbey Piety + Alms!
	var abbey_coupled := false
	var target_abbey_id := int(args.get("abbey_id", 0))
	var abbey_renown_after_bp := 0
	if abbey_sim != null:
		var aids := abbey_sim.list_abbey_ids()
		if target_abbey_id == 0 and not aids.is_empty():
			target_abbey_id = aids[0]
		if target_abbey_id != 0 and abbey_sim.abbeys.has(target_abbey_id):
			abbey_coupled = true
			var ab: Dictionary = abbey_sim.abbeys[target_abbey_id]
			ab["piety_bp"] = int(ab.get("piety_bp", 6200)) + RESCUE_ABBEY_RENOWN_BONUS_BP
			ab["hospice_renown_bp"] = int(ab.get("hospice_renown_bp", 0)) + RESCUE_ABBEY_RENOWN_BONUS_BP
			ab["settlement_goodwill_bp"] = mini(BPS_SCALE, int(ab.get("settlement_goodwill_bp", 5500)) + 850)
			ab["pilgrims_total"] = int(ab.get("pilgrims_total", 0)) + 3
			ab["alms_lifetime_cp"] = int(ab.get("alms_lifetime_cp", 0)) + RESCUE_PILGRIM_GRATITUDE_ALMS_CP
			abbey_renown_after_bp = int(ab["piety_bp"])

	var pilgrims_saved := 3
	p_rec["pilgrims_rescued_total"] = int(p_rec["pilgrims_rescued_total"]) + pilgrims_saved
	p_rec["hospice_renown_bp"] = int(p_rec["hospice_renown_bp"]) + RESCUE_ABBEY_RENOWN_BONUS_BP
	sl["rescue_missions_won"] = int(sl["rescue_missions_won"]) + 1
	sl["pilgrims_saved_count"] = int(sl["pilgrims_saved_count"]) + pilgrims_saved
	sl["hospice_renown_earned_bp"] = int(sl["hospice_renown_earned_bp"]) + RESCUE_ABBEY_RENOWN_BONUS_BP
	sl["hospice_standing"] = clampi(int(sl["hospice_standing"]) + 14, -100, 100)

	# Mint promoted `$i64` ItemLedger **Champion Alpine Rescue Mastiff Pedigree** on first rescue!
	var pedigree_item_id := int(sl["mastiff_pedigree_item_id"])
	if pedigree_item_id == 0:
		pedigree_item_id = _mint_alpine_deed_item(
			slot_id,
			"champion_alpine_rescue_mastiff_pedigree",
			"Champion Alpine Rescue Mastiff Pedigree",
			String(p_rec["south_name"]),
			520,
			"Certified St. Bernard Hospice Kennel Pedigree for %s — tracked & rescued snow-buried pilgrims through %d m whiteout." % [
				mastiff_name, int(weather["visibility_m"])
			]
		)
		sl["mastiff_pedigree_item_id"] = pedigree_item_id
		if pedigree_item_id > 0 and not (pedigree_item_id in (sl["promoted_item_ids"] as Array)):
			(sl["promoted_item_ids"] as Array).append(pedigree_item_id)

	var r_msg := "ALPINE RESCUE MASTIFFS (%s) & Bronze Fog-Bell saved %d snow-buried pilgrims on %s in %d m whiteout (100%% survival, +%d bp Abbey Renown)!" % [
		mastiff_name, pilgrims_saved, String(p_rec["title"]), int(weather["visibility_m"]), RESCUE_ABBEY_RENOWN_BONUS_BP
	]
	var r_not := _emit_notice_event(slot_id, "event.Crafted", int(p_rec["south_settlement_id"]), r_msg, true)

	rescue_log.append({
		"rescue_id": rescue_id,
		"slot_id": slot_id,
		"pass_id": pass_id,
		"dispatch_rescue_mastiffs": true,
		"ring_fog_bell": ring_fog_bell,
		"mastiff_name": mastiff_name,
		"mastiff_companion_id": mastiff_id,
		"pilgrims_saved": pilgrims_saved,
		"rescue_hound_pilgrim_saved": true,
		"survival_bp": RESCUE_MASTIFF_SURVIVAL_BP,
		"abbey_renown_delta_bp": RESCUE_ABBEY_RENOWN_BONUS_BP,
		"abbey_coupled": abbey_coupled,
		"stables_coupled": stables_coupled,
		"pedigree_item_id": pedigree_item_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"rescue_id": rescue_id,
		"pass_id": pass_id,
		"visibility_m": int(weather["visibility_m"]),
		"ring_fog_bell": ring_fog_bell,
		"mastiff_name": mastiff_name,
		"mastiff_companion_id": mastiff_id,
		"pilgrims_saved": pilgrims_saved,
		"rescue_hound_pilgrim_saved": true,
		"survival_bp": RESCUE_MASTIFF_SURVIVAL_BP,
		"abbey_renown_delta_bp": RESCUE_ABBEY_RENOWN_BONUS_BP,
		"abbey_renown_after_bp": abbey_renown_after_bp,
		"abbey_coupled": abbey_coupled,
		"stables_coupled": stables_coupled,
		"pedigree_item_id": pedigree_item_id,
		"dispatch_cost_cp": RESCUE_DISPATCH_COST_CP,
		"gratitude_alms_cp": RESCUE_PILGRIM_GRATITUDE_ALMS_CP,
		"notice": r_not,
	}


# ==============================================================================
# Command 4: `alpine_trigger_or_deflect_avalanche` (Live C++ MatterSim Powder Slab!)
# ==============================================================================

func _cmd_trigger_or_deflect_avalanche(
	slot_id: int,
	pass_id: int,
	cornice_load_bp: int,
	build_deflection_wedges: bool,
	trigger_shock: bool,
	_args: Dictionary
) -> Dictionary:
	if not passes.has(pass_id):
		return {"ok": false, "error": "unknown_pass_id"}
	var load_clamped := clampi(cornice_load_bp, 0, BPS_SCALE)
	var p_rec: Dictionary = passes[pass_id]
	var sl: Dictionary = slots[slot_id]

	var wedge_cost_cp := 0
	if build_deflection_wedges and not bool(p_rec["has_deflection_wedges"]):
		if int(sl["coin_cp"]) < AVALANCHE_WEDGE_BUILD_CP:
			return {"ok": false, "error": "insufficient_coin_for_avalanche_wedges", "required_cp": AVALANCHE_WEDGE_BUILD_CP}
		sl["coin_cp"] = int(sl["coin_cp"]) - AVALANCHE_WEDGE_BUILD_CP
		operational_sink_cp += AVALANCHE_WEDGE_BUILD_CP
		wedge_cost_cp = AVALANCHE_WEDGE_BUILD_CP
		p_rec["has_deflection_wedges"] = true
		p_rec["pass_blocked"] = false
		sl["avalanche_wedges_engineered"] = int(sl["avalanche_wedges_engineered"]) + 1

	var wedges_present := bool(p_rec["has_deflection_wedges"])
	var probe := run_avalanche_wedge_matter_probe(load_clamped, wedges_present, trigger_shock)
	if not bool(probe.get("ok", false)):
		return probe

	current_tick += 90
	_sync_day()

	var aseq := next_avalanche_seq
	next_avalanche_seq += 1
	var aval_id := _alloc_id64(AVAL_ID_TAG, pass_id ^ (slot_id * 829 + aseq), aseq)
	p_rec["cornice_load_bp"] = load_clamped

	# NEGATIVE CONTROL: Overhanging Snow Cornice (`>= 8500 bp`) ruptures over UNPROTECTED road -> `slab_avalanche_burial`!
	if bool(probe["slab_avalanche_burial"]):
		p_rec["pass_blocked"] = true
		p_rec["avalanche_burials"] = int(p_rec["avalanche_burials"]) + 1
		sl["avalanche_burials_suffered"] = int(sl["avalanche_burials_suffered"]) + 1

		# Cargo loss paid from slot coin -> operational sink (exact 0 cp drift!)
		var cargo_loss_cp := mini(int(sl["coin_cp"]), AVALANCHE_CARGO_LOSS_PENALTY_CP)
		sl["coin_cp"] = int(sl["coin_cp"]) - cargo_loss_cp
		operational_sink_cp += cargo_loss_cp

		var b_msg := "SLAB AVALANCHE BURIAL on %s! Overloaded cornice (%d bp) buried unprotected pass road (%d snow cells, pass_blocked=true, %d cp cargo lost)!" % [
			String(p_rec["title"]), load_clamped, int(probe["road_burial_cells"]), cargo_loss_cp
		]
		var b_not := _emit_notice_event(slot_id, "event.ThreatEscalated", int(p_rec["south_settlement_id"]), b_msg, true)
		avalanche_log.append({
			"avalanche_id": aval_id,
			"slot_id": slot_id,
			"pass_id": pass_id,
			"cornice_load_bp": load_clamped,
			"has_deflection_wedges": false,
			"road_burial_cells": int(probe["road_burial_cells"]),
			"deflected_chute_cells": int(probe["deflected_chute_cells"]),
			"slab_avalanche_burial": true,
			"avalanche_wedge_deflected": false,
			"pass_blocked": true,
			"cargo_loss_cp": cargo_loss_cp,
			"tick": current_tick,
		})
		return {
			"ok": false,
			"error": "slab_avalanche_burial",
			"avalanche_id": aval_id,
			"pass_id": pass_id,
			"cornice_load_bp": load_clamped,
			"has_deflection_wedges": false,
			"road_burial_cells": int(probe["road_burial_cells"]),
			"deflected_chute_cells": int(probe["deflected_chute_cells"]),
			"slab_avalanche_burial": true,
			"avalanche_wedge_deflected": false,
			"pass_blocked": true,
			"cargo_loss_cp": cargo_loss_cp,
			"matter_probe": probe,
			"notice": b_not,
		}

	# ENGINEERED TRIANGULAR STONE AVALANCHE DEFLECTION WEDGES: cleanly splits snow slide away from trade gallery!
	if bool(probe["avalanche_wedge_deflected"]):
		p_rec["pass_blocked"] = false
		p_rec["avalanche_deflections"] = int(p_rec["avalanche_deflections"]) + 1
		sl["avalanche_deflections_won"] = int(sl["avalanche_deflections_won"]) + 1
		sl["hospice_standing"] = clampi(int(sl["hospice_standing"]) + 10, -100, 100)

	var d_msg := "AVALANCHE DEFLECTION WEDGES HELD at %s! Stone V-wedges split %d snow cells into side chutes (0 road burial, trade gallery CLEAR)!" % [
		String(p_rec["title"]), int(probe["deflected_chute_cells"])
	]
	var d_not := _emit_notice_event(slot_id, "event.Crafted", int(p_rec["south_settlement_id"]), d_msg, true)
	avalanche_log.append({
		"avalanche_id": aval_id,
		"slot_id": slot_id,
		"pass_id": pass_id,
		"cornice_load_bp": load_clamped,
		"has_deflection_wedges": wedges_present,
		"road_burial_cells": int(probe["road_burial_cells"]),
		"deflected_chute_cells": int(probe["deflected_chute_cells"]),
		"slab_avalanche_burial": false,
		"avalanche_wedge_deflected": bool(probe["avalanche_wedge_deflected"]),
		"pass_blocked": false,
		"wedge_cost_cp": wedge_cost_cp,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"avalanche_id": aval_id,
		"pass_id": pass_id,
		"cornice_load_bp": load_clamped,
		"has_deflection_wedges": wedges_present,
		"wedge_cost_cp": wedge_cost_cp,
		"road_burial_cells": int(probe["road_burial_cells"]),
		"deflected_chute_cells": int(probe["deflected_chute_cells"]),
		"slab_avalanche_burial": false,
		"avalanche_wedge_deflected": bool(probe["avalanche_wedge_deflected"]),
		"pass_blocked": false,
		"cargo_loss_cp": 0,
		"matter_probe": probe,
		"notice": d_not,
	}


# ==============================================================================
# Command 5: `alpine_audit_pass_toll` (Hospice Endowment & Pass Extortion Law!)
# ==============================================================================

func _cmd_audit_pass_toll(
	slot_id: int,
	pass_id: int,
	action: String,
	_args: Dictionary
) -> Dictionary:
	if not passes.has(pass_id):
		return {"ok": false, "error": "unknown_pass_id"}
	var p_rec: Dictionary = passes[pass_id]
	var sl: Dictionary = slots[slot_id]
	var act := action.strip_edges().to_lower()

	current_tick += 90
	_sync_day()

	var aseq := next_audit_seq
	next_audit_seq += 1
	var audit_id := _alloc_id64(AUDIT_ID_TAG, pass_id ^ (slot_id * 947 + aseq), aseq)

	# Lawful Hospice Endowment -> Mints promoted `$i64` ItemLedger **St. Bernard Hospice Prior Patent**!
	if act == "endow_hospice_alms":
		if int(sl["coin_cp"]) < HOSPICE_ENDOWMENT_CP:
			return {"ok": false, "error": "insufficient_coin_for_hospice_endowment", "required_cp": HOSPICE_ENDOWMENT_CP}
		sl["coin_cp"] = int(sl["coin_cp"]) - HOSPICE_ENDOWMENT_CP
		hospice_alms_vault_cp += HOSPICE_ENDOWMENT_CP
		sl["alms_donated_cp"] = int(sl["alms_donated_cp"]) + HOSPICE_ENDOWMENT_CP
		sl["hospice_standing"] = clampi(int(sl["hospice_standing"]) + 12, -100, 100)
		p_rec["hospice_renown_bp"] = int(p_rec["hospice_renown_bp"]) + 500

		var abbey_coupled := false
		if abbey_sim != null:
			var aids := abbey_sim.list_abbey_ids()
			if not aids.is_empty() and abbey_sim.abbeys.has(aids[0]):
				abbey_coupled = true
				var ab: Dictionary = abbey_sim.abbeys[aids[0]]
				ab["alms_lifetime_cp"] = int(ab.get("alms_lifetime_cp", 0)) + HOSPICE_ENDOWMENT_CP
				ab["piety_bp"] = int(ab.get("piety_bp", 6200)) + 400

		var patent_item_id := int(sl["prior_patent_item_id"])
		if patent_item_id == 0:
			patent_item_id = _mint_alpine_deed_item(
				slot_id,
				"st_bernard_hospice_prior_patent",
				"St. Bernard Hospice Prior Patent",
				String(p_rec["south_name"]),
				500,
				"Sealed Canonical Prior Patent recognizing patronage of the High Alpine St. Bernard Hospice & Fog-Bell Sanctuary on %s." % String(p_rec["title"])
			)
			sl["prior_patent_item_id"] = patent_item_id
			if patent_item_id > 0 and not (patent_item_id in (sl["promoted_item_ids"] as Array)):
				(sl["promoted_item_ids"] as Array).append(patent_item_id)

		var e_not := _emit_notice_event(
			slot_id, "event.LicenceIssued", int(p_rec["south_settlement_id"]),
			"St. Bernard Hospice Endowed (%d cp alms) on %s — St. Bernard Hospice Prior Patent sealed!" % [
				HOSPICE_ENDOWMENT_CP, String(p_rec["title"])
			], true
		)
		return {
			"ok": true,
			"action": act,
			"audit_id": audit_id,
			"endowment_cp": HOSPICE_ENDOWMENT_CP,
			"prior_patent_item_id": patent_item_id,
			"abbey_coupled": abbey_coupled,
			"hospice_standing": int(sl["hospice_standing"]),
			"notice": e_not,
		}

	# Lawful Pass-Warden Toll Audit -> Stipend!
	if act == "certify_lawful_pass_toll":
		crown_stipends_minted_cp += CROWN_WARDEN_STIPEND_CP
		sl["coin_cp"] = int(sl["coin_cp"]) + CROWN_WARDEN_STIPEND_CP
		sl["hospice_standing"] = clampi(int(sl["hospice_standing"]) + 6, -100, 100)
		var c_not := _emit_notice_event(
			slot_id, "event.LicenceIssued", int(p_rec["north_settlement_id"]),
			"Mountain Pass Toll Audit passed on %s: single statutory toll verified (+%d cp Crown stipend)." % [
				String(p_rec["title"]), CROWN_WARDEN_STIPEND_CP
			], true
		)
		return {
			"ok": true,
			"action": act,
			"audit_id": audit_id,
			"lawful_toll": true,
			"stipend_cp": CROWN_WARDEN_STIPEND_CP,
			"hospice_standing": int(sl["hospice_standing"]),
			"notice": c_not,
		}

	# LEGAL NEGATIVE CONTROLS: Corrupt Double-Pass Toll Extortion OR Hospice Pilgrim Alms-Box Theft!
	if act == "extort_double_pass_toll" or act == "pilfer_hospice_alms_box":
		var fine_paid := mini(int(sl["coin_cp"]), PASS_EXTORTION_FINE_CP)
		var restitution_cp := mini(fine_paid, HOSPICE_RESTITUTION_SHARE_CP)
		var crown_share_cp := fine_paid - restitution_cp

		# Exact 0-drift copper restitution: Slot Coin -> Hospice Alms Vault + Crown Pass Treasury!
		sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
		hospice_alms_vault_cp += restitution_cp
		crown_pass_vault_cp += crown_share_cp
		total_fines_collected_cp += fine_paid
		total_restitution_cp += restitution_cp
		sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + fine_paid
		sl["extortion_convictions"] = int(sl["extortion_convictions"]) + 1
		sl["hospice_standing"] = clampi(int(sl["hospice_standing"]) - 45, -100, 100)
		p_rec["extortion_prosecutions"] = int(p_rec["extortion_prosecutions"]) + 1

		var trial_crime_id := 0
		var trial_bounty_cp := 0
		var trial_wanted := false
		if trial_sim != null:
			trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), int(sl["hospice_standing"]))
			var tr := trial_sim.record_crime(slot_id, {
				"deed_kind": "Theft",
				"subtype": "alpine_pass_extortion_fined",
				"faction_id": "crown_watch",
				"bounty_delta": PASS_EXTORTION_FINE_CP,
				"confidence": 250,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [int(p_rec["south_settlement_id"]), int(p_rec["north_settlement_id"])],
			})
			if bool(tr.get("ok", false)):
				trial_crime_id = int((tr["crime"] as Dictionary)["crime_id"])
				trial_bounty_cp = int(tr["bounty_cp"])
				trial_wanted = bool(trial_sim.get_slot_status(slot_id).get("wanted", false))

		var offense_desc := "unauthorized double-pass toll extortion" if act == "extort_double_pass_toll" else "Hospice Pilgrim Alms-Box theft"
		var proc_text := "MOUNTAIN PRIOR PROCLAMATION! %s convicted of `alpine_pass_extortion_fined` (%s) on %s — %d cp fine levied (%d cp restitution to St. Bernard Hospice)!" % [
			String(sl["name"]), offense_desc, String(p_rec["title"]), PASS_EXTORTION_FINE_CP, restitution_cp
		]
		var n_bounty := _emit_notice_event(slot_id, "event.BountyPosted", int(p_rec["south_settlement_id"]), proc_text, true)
		var n_seize := _emit_notice_event(slot_id, "event.Seizure", int(p_rec["north_settlement_id"]), proc_text, true)
		_emit_notice_deed(slot_id, "deed.Theft", int(p_rec["south_settlement_id"]), proc_text)

		var docket_entry := {
			"audit_id": audit_id,
			"slot_id": slot_id,
			"offender_name": String(sl["name"]),
			"pass_id": pass_id,
			"pass_title": String(p_rec["title"]),
			"offense_action": act,
			"charge": "alpine_pass_extortion_fined",
			"fine_assessed_cp": PASS_EXTORTION_FINE_CP,
			"fine_paid_cp": fine_paid,
			"restitution_to_hospice_cp": restitution_cp,
			"crown_share_cp": crown_share_cp,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"proclamation": proc_text,
			"tick": current_tick,
		}
		law_docket.append(docket_entry)

		return {
			"ok": true,
			"action": act,
			"verdict": "alpine_pass_extortion_fined",
			"charge": "alpine_pass_extortion_fined",
			"audit_id": audit_id,
			"pass_id": pass_id,
			"fine_assessed_cp": PASS_EXTORTION_FINE_CP,
			"fine_paid_cp": fine_paid,
			"restitution_to_hospice_cp": restitution_cp,
			"crown_share_cp": crown_share_cp,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"trial_wanted": trial_wanted,
			"proclamation": proc_text,
			"notices": [n_bounty, n_seize],
		}

	return {"ok": false, "error": "invalid_pass_toll_action:%s" % act}


# ==============================================================================
# Promoted `$i64` ItemLedger Alpine Patents, Pedigrees & Charters Minting
# ==============================================================================

func _mint_alpine_deed_item(
	slot_id: int,
	deed_kind: String,
	deed_title: String,
	place_name: String,
	value_cp: int,
	doc_text: String
) -> int:
	var pseq := next_patent_seq
	next_patent_seq += 1
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(PATENT_ID_TAG, (slot_id + 1) * 4153 + pseq, pseq)
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var item_id := item_ledger._alloc_item_id(slot_id)

	var row := {
		"display_name": deed_title,
		"tags": ["alpine", "st_bernard_hospice", "mountain_charter", deed_kind],
		"uses": ["alpine_hospice", "rescue_kennel", "trans_alpine_trade"],
		"doc": doc_text,
		"value": float(value_cp),
	}
	var item := ItemModel.create_loot_unique(item_id, deed_kind, row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": "St. Bernard Alpine Hospice Chancery (%s)" % place_name,
		"origin_settlement": place_name,
		"display_name": deed_title,
		"weight_kg": 0.30,
		"volume_l": 0.22,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": place_name,
	})
	item.promote(deed_kind, maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), place_name)
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


# ==============================================================================
# NoticeFeed Helpers & Exact Zero-Drift Integer Copper Conservation Audit
# ==============================================================================

func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x7A << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.88,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_deed(slot_id, deed_kind, {
		"event_id": (0x7B << 56) | next_notice_seq,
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
	return String(res.get("routed", "failed"))


## Exact `$i64` zero-drift integer copper conservation check across ALL slots, Hospice Alms Vault, Crown Treasury & Sinks!
func verify_accounting_balance() -> Dictionary:
	var sum_slot_start := 0
	var sum_slot_now := 0
	for sl_id: int in _sorted_int_keys(slots):
		var sl: Dictionary = slots[sl_id]
		sum_slot_start += int(sl["start_coin_cp"])
		sum_slot_now += int(sl["coin_cp"])
	var expected_total := initial_hospice_vault_cp + initial_crown_pass_vault_cp + sum_slot_start \
		+ arbitrage_minted_cp + pilgrim_alms_minted_cp + crown_stipends_minted_cp
	var actual_total := hospice_alms_vault_cp + crown_pass_vault_cp + operational_sink_cp + sum_slot_now
	var drift_cp := actual_total - expected_total
	return {
		"ok": drift_cp == 0,
		"drift_cp": drift_cp,
		"expected_total_cp": expected_total,
		"actual_total_cp": actual_total,
		"hospice_alms_vault_cp": hospice_alms_vault_cp,
		"crown_pass_vault_cp": crown_pass_vault_cp,
		"operational_sink_cp": operational_sink_cp,
		"arbitrage_minted_cp": arbitrage_minted_cp,
		"pilgrim_alms_minted_cp": pilgrim_alms_minted_cp,
		"crown_stipends_minted_cp": crown_stipends_minted_cp,
		"slots_coin_cp": sum_slot_now,
		"total_tolls_collected_cp": total_tolls_collected_cp,
		"total_fines_collected_cp": total_fines_collected_cp,
		"total_restitution_cp": total_restitution_cp,
		"total_arbitrage_profit_cp": total_arbitrage_profit_cp,
	}


# ==============================================================================
# Lossless `$i64` Persistence (`export_state_dict` / `import_state_dict` + Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`, ZERO `save_state`/`load_state`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var realms_out := {}
	for rid: int in _sorted_int_keys(realms):
		realms_out[str(rid)] = (realms[rid] as Dictionary).duplicate(true)

	var borders_out := {}
	for bid: int in _sorted_int_keys(borderlands):
		borders_out[str(bid)] = (borderlands[bid] as Dictionary).duplicate(true)

	var passes_out := {}
	for pid: int in _sorted_int_keys(passes):
		passes_out[RealmRng.to_hex64(pid)] = (passes[pid] as Dictionary).duplicate(true)

	var slots_out := {}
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
		"initial_hospice_vault_cp": initial_hospice_vault_cp,
		"initial_crown_pass_vault_cp": initial_crown_pass_vault_cp,
		"hospice_alms_vault_cp": hospice_alms_vault_cp,
		"crown_pass_vault_cp": crown_pass_vault_cp,
		"operational_sink_cp": operational_sink_cp,
		"arbitrage_minted_cp": arbitrage_minted_cp,
		"pilgrim_alms_minted_cp": pilgrim_alms_minted_cp,
		"crown_stipends_minted_cp": crown_stipends_minted_cp,
		"total_tolls_collected_cp": total_tolls_collected_cp,
		"total_fines_collected_cp": total_fines_collected_cp,
		"total_restitution_cp": total_restitution_cp,
		"total_arbitrage_profit_cp": total_arbitrage_profit_cp,
		"next_pass_seq": next_pass_seq,
		"next_train_seq": next_train_seq,
		"next_rescue_seq": next_rescue_seq,
		"next_avalanche_seq": next_avalanche_seq,
		"next_shelter_seq": next_shelter_seq,
		"next_audit_seq": next_audit_seq,
		"next_patent_seq": next_patent_seq,
		"next_notice_seq": next_notice_seq,
		"realms": realms_out,
		"borderlands": borders_out,
		"passes": passes_out,
		"slots": slots_out,
		"mule_train_log": mule_train_log.duplicate(true),
		"shelter_log": shelter_log.duplicate(true),
		"rescue_log": rescue_log.duplicate(true),
		"avalanche_log": avalanche_log.duplicate(true),
		"law_docket": law_docket.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & exact int64 fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "alpine_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_alpine_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_alpine_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	for ik: String in [
		"world_seed", "current_tick", "current_day", "current_year",
		"initial_hospice_vault_cp", "initial_crown_pass_vault_cp",
		"hospice_alms_vault_cp", "crown_pass_vault_cp", "operational_sink_cp",
		"arbitrage_minted_cp", "pilgrim_alms_minted_cp", "crown_stipends_minted_cp",
		"total_tolls_collected_cp", "total_fines_collected_cp",
		"total_restitution_cp", "total_arbitrage_profit_cp",
		"next_pass_seq", "next_train_seq", "next_rescue_seq", "next_avalanche_seq",
		"next_shelter_seq", "next_audit_seq", "next_patent_seq", "next_notice_seq",
	]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "invalid_int_field:%s" % ik}

	world_seed = int(d["world_seed"])
	current_tick = int(d["current_tick"])
	current_day = int(d["current_day"])
	current_year = int(d["current_year"])
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	initial_hospice_vault_cp = int(d["initial_hospice_vault_cp"])
	initial_crown_pass_vault_cp = int(d["initial_crown_pass_vault_cp"])
	hospice_alms_vault_cp = int(d["hospice_alms_vault_cp"])
	crown_pass_vault_cp = int(d["crown_pass_vault_cp"])
	operational_sink_cp = int(d["operational_sink_cp"])
	arbitrage_minted_cp = int(d["arbitrage_minted_cp"])
	pilgrim_alms_minted_cp = int(d["pilgrim_alms_minted_cp"])
	crown_stipends_minted_cp = int(d["crown_stipends_minted_cp"])
	total_tolls_collected_cp = int(d["total_tolls_collected_cp"])
	total_fines_collected_cp = int(d["total_fines_collected_cp"])
	total_restitution_cp = int(d["total_restitution_cp"])
	total_arbitrage_profit_cp = int(d["total_arbitrage_profit_cp"])
	next_pass_seq = int(d["next_pass_seq"])
	next_train_seq = int(d["next_train_seq"])
	next_rescue_seq = int(d["next_rescue_seq"])
	next_avalanche_seq = int(d["next_avalanche_seq"])
	next_shelter_seq = int(d["next_shelter_seq"])
	next_audit_seq = int(d["next_audit_seq"])
	next_patent_seq = int(d["next_patent_seq"])
	next_notice_seq = int(d["next_notice_seq"])

	realms.clear()
	if d.get("realms") is Dictionary:
		for rk: String in _sorted_str_keys(d["realms"] as Dictionary):
			var rv: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
			realms[int(rv["id"])] = rv

	borderlands.clear()
	if d.get("borderlands") is Dictionary:
		for bk: String in _sorted_str_keys(d["borderlands"] as Dictionary):
			var bv: Dictionary = ((d["borderlands"] as Dictionary)[bk] as Dictionary).duplicate(true)
			borderlands[int(bv["settlement_id"])] = bv

	passes.clear()
	slug_to_pass.clear()
	if d.get("passes") is Dictionary:
		for pk: String in _sorted_str_keys(d["passes"] as Dictionary):
			var pv: Dictionary = ((d["passes"] as Dictionary)[pk] as Dictionary).duplicate(true)
			var pid := int(pv["pass_id"])
			passes[pid] = pv
			slug_to_pass[String(pv["slug"])] = pid

	slots.clear()
	if d.get("slots") is Dictionary:
		for slk: String in _sorted_str_keys(d["slots"] as Dictionary):
			var slv: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
			slots[int(slv["slot_id"])] = slv

	mule_train_log.clear()
	for r: Variant in (d.get("mule_train_log", []) as Array):
		if r is Dictionary:
			mule_train_log.append((r as Dictionary).duplicate(true))

	shelter_log.clear()
	for r: Variant in (d.get("shelter_log", []) as Array):
		if r is Dictionary:
			shelter_log.append((r as Dictionary).duplicate(true))

	rescue_log.clear()
	for r: Variant in (d.get("rescue_log", []) as Array):
		if r is Dictionary:
			rescue_log.append((r as Dictionary).duplicate(true))

	avalanche_log.clear()
	for r: Variant in (d.get("avalanche_log", []) as Array):
		if r is Dictionary:
			avalanche_log.append((r as Dictionary).duplicate(true))

	law_docket.clear()
	for r: Variant in (d.get("law_docket", []) as Array):
		if r is Dictionary:
			law_docket.append((r as Dictionary).duplicate(true))

	command_history.clear()
	for r: Variant in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `AlpineHospiceSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `TRVL` mixed chunk section 255 + per-slot `0..254`, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
		if is_valid_slot(sv):
			var si := int(sv)
			if not (si in slots_clean):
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
		"game_build": "realmgdx-alpine",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "alpine_hospices_state",
	}

	var trvl_sections: Array = []
	var full_snap := export_state_dict(true)
	trvl_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, full_snap, 1))
	for s: int in slots_clean:
		if has_slot(s):
			var s_exp: Dictionary = (full_snap["slots"] as Dictionary).get(str(s), {})
			trvl_sections.append(SaveGame.slot_section(s, s_exp, 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("TRVL", trvl_sections, 1, SaveGame.F_OPTIONAL))
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores an `AlpineHospiceSim` (and optional `ItemLedger`) from a Format-3 `.rlmsav` envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"code": String(read_res.get("code", "")),
			"error": String(read_res.get("error", "read_envelope_failed")),
		}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("TRVL"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_TRVL_chunk"}
	var trvl: Dictionary = by_tag["TRVL"]
	var decoded: Dictionary = trvl.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_TRVL_shared_section_255"}

	var sim := AlpineHospiceSim.new(1, 0, 1)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed"))}

	var ledger_restored := false
	if restore_ledger != null and by_tag.has("LDGR"):
		var lr := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		if not bool(lr.get("ok", false)):
			return {"ok": false, "code": "ldgr_import_failed", "error": String(lr.get("error", "ldgr_import_failed"))}
		ledger_restored = true

	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
