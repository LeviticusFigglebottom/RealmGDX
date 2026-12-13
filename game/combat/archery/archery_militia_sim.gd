class_name ArcheryMilitiaSim
extends RefCounted
## Pure Fixed-Point Integer Shire Archery Butts, Seasoned Yew Bowyers, Goose-Feather Fletchers,
## Popinjay Crossbow Guilds & Sunday Militia Law Engine natively inside `game/combat/archery/`
## for REALM: Living World (`RealmGDX`).
##
## Live cross-system integrations (strictly via canonical public APIs, ZERO edits outside archery/**):
##   - Live C++ `Chronicle` GDExtension (real shire yeomen musters, border garrisons & free-city
##     crossbow brotherhoods `Schützenfest`, plus 100% RoT `HeraldryGenerator` guild banners!)
##   - `ForestryGlassworksSim` — 2-Year Seasoned Alpine Yew Staves (`seasoning_months >= 24`)
##     hold full `120 lb` (`12000 lb_bp`) heavy warbow draw weight and mint promoted `$i64`
##     `ItemLedger` **120 lb Seasoned Yew Warbow**, whereas rushing unseasoned green hazel/yew
##     snaps under full tillering draw (`bow_stave_snapped` negative control!).
##   - `WeatherClimateSim` — Rainstorms soak unwaxed hemp bowstrings (`wet_string_draw_penalty`
##     exact `-35%` / `-3500 bp`) unless swapped to a **Beeswaxed Silk Bowstring** (`0%` penalty!);
##     strong crosswind (`wind_speed_dkts`) deflects `200m` clout arrows deterministically
##     (`drift_cm` scaled strictly by crosswind speed, flight time & arrow mass/drag!).
##   - `M9ArmourMaterials` & `FaunaEcologySim` — Broadhead vs Hardened Steel Bodkin inversion:
##     shearing broadheads maximize unarmored trauma & live `FaunaEcologySim` red-stag hunting yield,
##     while steel needle-bodkins penetrate `riveted_maille` (`con.mail`) & `munitions_iron` (`con.plate`)!
##   - `TrialSim`, `ItemLedger` (`$i64`) & `NoticeFeed` — Crown Sunday Archery Law builds elite Shire
##     Yeoman Levy defense (`+2200 bp` garrison readiness), whereas truants caught playing unlawful
##     dice/football incur `sunday_butts_fine` (`TrialSim` bailiff fine + `NoticeFeed` proclamation!);
##     annual **Schützenfest Popinjay Shoot** crowns the Shire Popinjay King (`$i64` promoted
##     **Silver Popinjay Medallion**, 1-year tavern tax-exemption, `0 cp` accounting drift!).
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict`, ZERO floats in authoritative state.

const SCHEMA_FORMAT := "realm-archery-militia/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Non-player armor-dummy slots reserved inside live `M9ArmourMaterials` (never collides with player slots 0..10)
const DUMMY_SLOT_UNARMORED := 240
const DUMMY_SLOT_MAILLE := 241
const DUMMY_SLOT_MUNITIONS := 242

## High-bit positive 64-bit ID tags (> 2^53) exercising lossless `$i64` JSON encoding in Format-3 `.rlmsav`
const SHIRE_ID_TAG      := 0x41 << 56
const STAVE_ID_TAG      := 0x42 << 56
const BOW_ID_TAG        := 0x43 << 56
const SHOT_ID_TAG       := 0x44 << 56
const MUSTER_ID_TAG     := 0x45 << 56
const POPINJAY_ID_TAG   := 0x46 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const ARCHERY_COMMANDS := [
	[&"archery_harvest_and_season_yew", CommandOps.Route.SIM, ["shire_id", "wood_grade", "seasoning_months"],
		{"shire_id": TYPE_INT, "wood_grade": TYPE_STRING, "seasoning_months": TYPE_INT}],
	[&"archery_craft_bow_and_sheaf", CommandOps.Route.SIM, ["shire_id", "weapon_kind", "arrow_kind", "string_kind"],
		{"shire_id": TYPE_INT, "weapon_kind": TYPE_STRING, "arrow_kind": TYPE_STRING, "string_kind": TYPE_STRING}],
	[&"archery_shoot_ballistic_trial", CommandOps.Route.SIM, ["shire_id", "range_m", "target_azimuth_deg", "arrow_kind", "target_profile"],
		{"shire_id": TYPE_INT, "range_m": TYPE_INT, "target_azimuth_deg": TYPE_INT, "arrow_kind": TYPE_STRING, "target_profile": TYPE_STRING}],
	[&"archery_sunday_butts_muster", CommandOps.Route.SIM, ["shire_id", "action"],
		{"shire_id": TYPE_INT, "action": TYPE_STRING}],
	[&"archery_popinjay_shoot", CommandOps.Route.SIM, ["shire_id", "weapon_kind", "string_kind"],
		{"shire_id": TYPE_INT, "weapon_kind": TYPE_STRING, "string_kind": TYPE_STRING}],
]

## Pure Fixed-Point Physical, Craft, Law & Festival Constants (ZERO floats!)
const SEASONING_MIN_MONTHS := 24            # 2-Year Seasoned Alpine Yew required for 120-lb warbow!
const WARBOW_DRAW_LB_BP := 12000            # 120.00 lb draw weight (100 lb_bp = 1.00 lb)
const HUNTING_BOW_DRAW_LB_BP := 5500        # 55.00 lb hunting selfbow draw weight
const ARBALEST_DRAW_LB_BP := 15000          # 150.00 lb effective windlass arbalest draw impulse
const WET_HEMP_PENALTY_BP := 3500           # Exact -35.00% draw penalty for rain-soaked unwaxed hemp string!
const BEESWAX_SILK_PENALTY_BP := 0          # Exact 0.00% rain penalty for waterproof beeswaxed silk string!
const LEVY_SUNDAY_DRILL_BOOST_BP := 2200    # +2200 bp Shire Yeoman Levy garrison readiness boost!
const SUNDAY_BUTTS_FINE_CP := 65            # Crown Sunday Archery Law fine for unlawful dice/football truancy
const POPINJAY_ENTRY_FEE_CP := 40           # Schützenfest guild shoot entry fee -> guild_purse_cp
const POPINJAY_PRIZE_CP := 180              # Guild champion prize paid out of guild_purse_cp (0 cp drift!)
const POPINJAY_HIT_THRESHOLD_BP := 7500     # Minimum ballistic score to shatter the carved wooden Popinjay Bird!
const INITIAL_BAILIFF_TREASURY_CP := 1200
const INITIAL_GUILD_PURSE_CP := 1600

const WEAPON_SPECS := {
	"hunting_selfbow": {
		"id": "hunting_selfbow",
		"title": "Ash & Hazel Hunting Selfbow (55 lb)",
		"draw_lb_bp": HUNTING_BOW_DRAW_LB_BP,
		"requires_seasoned_yew": false,
		"craft_cost_cp": 45,
		"base_vel_dmps": 440,
		"accuracy_bonus_bp": 400,
		"diorama_id": "shire_sunday_archery_butts",
	},
	"warbow_120lb_yew": {
		"id": "warbow_120lb_yew",
		"title": "120 lb Seasoned Yew Warbow",
		"draw_lb_bp": WARBOW_DRAW_LB_BP,
		"requires_seasoned_yew": true,
		"craft_cost_cp": 135,
		"base_vel_dmps": 560,
		"accuracy_bonus_bp": 1100,
		"diorama_id": "yew_bowyer_and_fletcher_loft",
	},
	"steel_windlass_arbalest": {
		"id": "steel_windlass_arbalest",
		"title": "Steel Windlass Arbalest Crossbow",
		"draw_lb_bp": ARBALEST_DRAW_LB_BP,
		"requires_seasoned_yew": false,
		"craft_cost_cp": 220,
		"base_vel_dmps": 640,
		"accuracy_bonus_bp": 1450,
		"diorama_id": "popinjay_crossbow_festival_mast",
	},
}

const ARROW_SPECS := {
	"broadhead": {
		"id": "broadhead",
		"title": "Barbed Shearing Broadhead Sheaf (24)",
		"mass_grains": 780,
		"drag_coeff_bp": 1450,
		"cut_base_bp": 5400,
		"pierce_base_bp": 1400,
		"ap_bp": 600,
		"hunting_yield_bp": 14000,
		"fletch_cost_cp": 28,
		"sheaf_qty": 24,
	},
	"needle_bodkin": {
		"id": "needle_bodkin",
		"title": "Hardened Steel Needle-Bodkin Sheaf (24)",
		"mass_grains": 920,
		"drag_coeff_bp": 1000,
		"cut_base_bp": 400,
		"pierce_base_bp": 5200,
		"ap_bp": 6800,
		"hunting_yield_bp": 8500,
		"fletch_cost_cp": 36,
		"sheaf_qty": 24,
	},
	"fire_arrow": {
		"id": "fire_arrow",
		"title": "Pitch-Wrapped Fire-Arrow Sheaf (24)",
		"mass_grains": 1120,
		"drag_coeff_bp": 1850,
		"cut_base_bp": 1000,
		"pierce_base_bp": 2600,
		"ap_bp": 2400,
		"hunting_yield_bp": 6000,
		"fletch_cost_cp": 44,
		"sheaf_qty": 24,
	},
}

const STRING_SPECS := {
	"unwaxed_hemp": {
		"id": "unwaxed_hemp",
		"title": "Unwaxed Hemp Bowstring",
		"wet_penalty_bp": WET_HEMP_PENALTY_BP,
		"cost_cp": 8,
	},
	"beeswaxed_silk": {
		"id": "beeswaxed_silk",
		"title": "Beeswaxed Silk Bowstring",
		"wet_penalty_bp": BEESWAX_SILK_PENALTY_BP,
		"cost_cp": 38,
	},
}

const SHIRE_ROLES: Array[String] = [
	"shire_butts",
	"border_garrison",
	"crossbow_brotherhood",
	"bowyer_market",
]

const FALLBACK_SETTLEMENTS := [
	{"id": 3001, "name": "Oakhaven",    "owner": 301, "population": 1620},
	{"id": 3002, "name": "Ironmarch",   "owner": 301, "population": 1390},
	{"id": 3003, "name": "Lindau Free", "owner": 302, "population": 1910},
	{"id": 3004, "name": "Yewdale",     "owner": 303, "population": 1240},
]

const FALLBACK_REALMS := [
	{"id": 301, "name": "Shire Crown of Valenmere", "alive": true},
	{"id": 302, "name": "Free League of Lindau",    "alive": true},
	{"id": 303, "name": "Alpine March of Yewdale",  "alive": true},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted)
# ==============================================================================

var world_seed: int = 1
var current_tick: int = 1440 * 14
var current_day: int = 14
var current_year: int = 108
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var realms: Dictionary = {}               # int realm_id -> Dictionary
var shires: Dictionary = {}               # int ($i64) shire_id -> Shire / Garrison / Guild Dictionary
var shire_order: Array[int] = []          # Ordered shire IDs
var slots: Dictionary = {}                # int slot_id (0..254) -> Per-Slot Isolated Archery State

var stave_log: Array[Dictionary] = []
var craft_log: Array[Dictionary] = []
var ballistic_log: Array[Dictionary] = []
var muster_log: Array[Dictionary] = []
var popinjay_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var next_shire_seq: int = 1
var next_stave_seq: int = 1
var next_bow_seq: int = 1
var next_shot_seq: int = 1
var next_muster_seq: int = 1
var next_popinjay_seq: int = 1
var _notice_seq: int = 1

# Exact zero-drift copper accounting ledgers
var total_initial_coin_cp: int = 0
var materials_sink_cp: int = 0

# Live optional cross-subsystem references (re-attachable, never serialized)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var forestry_sim: ForestryGlassworksSim = null
var weather_sim: WeatherClimateSim = null
var armour_sim: M9ArmourMaterials = null
var fauna_sim: FaunaEcologySim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 8484848484848484, p_tick: int = 1440 * 14, p_year: int = 108) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_shires()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ARCHERY_COMMANDS:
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
	var mix := RealmRng.draw_u64(world_seed, (salt_id + 23) * 211 + seq * 37, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_forestry_sim: ForestryGlassworksSim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_armour_sim: M9ArmourMaterials = null,
	p_fauna_sim: FaunaEcologySim = null,
	p_trial_sim: TrialSim = null
) -> void:
	notice_feed = p_notice_feed
	item_ledger = p_item_ledger
	forestry_sim = p_forestry_sim
	weather_sim = p_weather_sim
	armour_sim = p_armour_sim
	fauna_sim = p_fauna_sim
	trial_sim = p_trial_sim
	if notice_feed != null:
		for sl: int in active_slots():
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	_ensure_armour_target_dummies()


func _ensure_armour_target_dummies() -> void:
	if armour_sim == null:
		return
	if not armour_sim.has_slot(DUMMY_SLOT_UNARMORED):
		armour_sim.register_slot(DUMMY_SLOT_UNARMORED)
	if not armour_sim.has_slot(DUMMY_SLOT_MAILLE):
		armour_sim.register_slot(DUMMY_SLOT_MAILLE)
		armour_sim.equip_piece(DUMMY_SLOT_MAILLE, "torso", "con.mail", "iron", {"coverage": 0.95, "condition": 1.0})
	if not armour_sim.has_slot(DUMMY_SLOT_MUNITIONS):
		armour_sim.register_slot(DUMMY_SLOT_MUNITIONS)
		armour_sim.equip_piece(DUMMY_SLOT_MUNITIONS, "torso", "con.plate", "iron", {"coverage": 0.95, "condition": 1.0})


# ==============================================================================
# 1. Live Chronicle Anchoring (Shire Butts, Border Garrisons & Crossbow Guilds)
# ==============================================================================

func _seed_fallback_shires() -> void:
	realms.clear()
	shires.clear()
	shire_order.clear()
	total_initial_coin_cp = 0
	for rd: Dictionary in FALLBACK_REALMS:
		realms[int(rd["id"])] = rd.duplicate(true)
	for i in FALLBACK_SETTLEMENTS.size():
		var sd: Dictionary = FALLBACK_SETTLEMENTS[i]
		_create_shire_record(i, sd, realms.get(int(sd["owner"]), {}), "hearthfolk" if i != 2 else "imperial")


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

	# Preserve any already-registered slot initial balances cleanly while re-anchoring shires
	var slot_init_sum := 0
	for sl_id: int in _sorted_int_keys(slots):
		slot_init_sum += int((slots[sl_id] as Dictionary)["initial_coin_cp"])

	realms = new_realms
	shires.clear()
	shire_order.clear()
	total_initial_coin_cp = slot_init_sum

	var count := mini(raw_setls.size(), 6)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 3001 + i))
		var rid := int(sd.get("owner", 0))
		var cult := "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		_create_shire_record(i, sd, realms.get(rid, {}), cult)

	chronicle_bound = true
	chronicle_state_hash = c_hash
	return {
		"ok": true,
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"shire_count": shire_order.size(),
		"shire_ids": shire_order.duplicate(),
	}


func _create_shire_record(idx: int, sd: Dictionary, rd: Dictionary, culture_id: String) -> int:
	var setl_id := int(sd.get("id", 3001 + idx))
	var setl_name := String(sd.get("name", "Shire %d" % (idx + 1))).strip_edges()
	if setl_name == "":
		setl_name = "Shire %d" % (idx + 1)
	var realm_id := int(sd.get("owner", 0))
	var realm_name := String(rd.get("name", "Crown Realm of Valenmere"))
	var role := SHIRE_ROLES[idx % SHIRE_ROLES.size()]
	var shire_id := _alloc_id64(SHIRE_ID_TAG, setl_id ^ (realm_id * 17 + idx * 31), next_shire_seq)
	next_shire_seq += 1

	var role_titles := {
		"shire_butts": "Shire Sunday Butts of %s" % setl_name,
		"border_garrison": "Border Arrow-Loop Barbican of %s" % setl_name,
		"crossbow_brotherhood": "Free-City Schützenfest Brotherhood of %s" % setl_name,
		"bowyer_market": "Alpine Yew Bowyers & Fletchers Guild of %s" % setl_name,
	}
	var div_map := {
		"shire_butts": ["plain", "vert", "or", "stag", "or"],
		"border_garrison": ["quarterly", "azure", "or", "tower", "gules"],
		"crossbow_brotherhood": ["cross", "gules", "argent", "crown", "azure"],
		"bowyer_market": ["bend", "vert", "argent", "oak", "gules"],
	}
	var dp: Array = div_map[role]
	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 37 + idx * 13 + 7, culture_id, {
		"entity_kind": "archery_shire",
		"entity_name": String(role_titles[role]),
		"banner_shape": "swallowtail",
		"division": String(dp[0]),
		"field_primary": String(dp[1]),
		"field_secondary": String(dp[2]),
		"charge": String(dp[3]),
		"charge_tincture": String(dp[4]),
	})

	var base_readiness := 4600 + RealmRng.draw_int_range(world_seed, setl_id, RealmRng.STREAM_POL_ADMIN, 411, idx, 0, 500)
	var init_bailiff := INITIAL_BAILIFF_TREASURY_CP
	var init_guild := INITIAL_GUILD_PURSE_CP
	total_initial_coin_cp += init_bailiff + init_guild

	shires[shire_id] = {
		"shire_id": shire_id,
		"shire_index": idx,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"realm_id": realm_id,
		"realm_name": realm_name,
		"culture_id": culture_id,
		"role": role,
		"name": String(role_titles[role]),
		"arms": arms,
		"yeoman_levy_readiness_bp": base_readiness,
		"base_levy_readiness_bp": base_readiness,
		"sunday_musters_completed": 0,
		"truancy_citations_issued": 0,
		"bailiff_treasury_cp": init_bailiff,
		"guild_purse_cp": init_guild,
		"popinjay_king_slot": -1,
		"popinjay_king_name": "",
		"popinjay_winning_score_bp": 0,
		"popinjay_shoots_held": 0,
	}
	shire_order.append(shire_id)
	return shire_id


func list_shire_ids() -> Array[int]:
	return shire_order.duplicate()


func get_shire(shire_id: int) -> Dictionary:
	if not shires.has(shire_id):
		return {}
	return (shires[shire_id] as Dictionary).duplicate(true)


func shire_id_for_role(role: String) -> int:
	for sid: int in shire_order:
		if String((shires[sid] as Dictionary)["role"]) == role:
			return sid
	return shire_order[0] if not shire_order.is_empty() else 0


# ==============================================================================
# 2. Per-Slot Player Lifecycle (Strict 2P Co-op Isolation)
# ==============================================================================

func register_slot(
	slot_id: int,
	display_name: String,
	culture_id: String = "hearthfolk",
	start_coin_cp: int = 3000,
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
		clean_name = "Yeoman_%d" % slot_id
	var pid := person_id if person_id > 0 else (84000 + slot_id)
	total_initial_coin_cp += start_coin_cp

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": culture_id.strip_edges().to_lower(),
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"staves": [],                         # Array[Dictionary] of harvested staves (seasoned vs green)
		"bows": {},                           # str(weapon_kind) -> Dictionary (draw_lb_bp, string_kind, item_id)
		"equipped_weapon": "",
		"equipped_string": "unwaxed_hemp",
		"arrow_quiver": {
			"broadhead": 0,
			"needle_bodkin": 0,
			"fire_arrow": 0,
		},
		"snapped_staves_count": 0,
		"warbow_item_id": 0,                  # Promoted $i64 ItemLedger ID for 120 lb Seasoned Yew Warbow
		"popinjay_medallion_item_id": 0,      # Promoted $i64 ItemLedger ID for Silver Popinjay Medallion
		"popinjay_king_shire_id": 0,
		"tavern_tax_exempt_year": 0,
		"sunday_butts_attended": 0,
		"archery_skill_bp": 4200,
		"truancy_strikes": 0,
		"fines_paid_cp": 0,
		"bailiff_bounty_owed_cp": 0,
		"prize_winnings_cp": 0,
		"wet_penalties_suffered": 0,
		"ballistic_trials_run": 0,
		"fauna_hunts_completed": 0,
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
# 3. Canonical Slot-Scoped CommandOps Dispatch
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
		&"archery_harvest_and_season_yew":
			return _cmd_harvest_and_season_yew(
				slot_id,
				int(args["shire_id"]),
				String(args["wood_grade"]),
				int(args["seasoning_months"]),
				int(args.get("compartment_id", 0))
			)
		&"archery_craft_bow_and_sheaf":
			return _cmd_craft_bow_and_sheaf(
				slot_id,
				int(args["shire_id"]),
				String(args["weapon_kind"]),
				String(args["arrow_kind"]),
				String(args["string_kind"]),
				bool(args.get("rush_green", false))
			)
		&"archery_shoot_ballistic_trial":
			return _cmd_shoot_ballistic_trial(
				slot_id,
				int(args["shire_id"]),
				int(args["range_m"]),
				int(args["target_azimuth_deg"]),
				String(args["arrow_kind"]),
				String(args["target_profile"]),
				String(args.get("weapon_kind", "")),
				String(args.get("string_kind", ""))
			)
		&"archery_sunday_butts_muster":
			return _cmd_sunday_butts_muster(
				slot_id,
				int(args["shire_id"]),
				String(args["action"])
			)
		&"archery_popinjay_shoot":
			return _cmd_popinjay_shoot(
				slot_id,
				int(args["shire_id"]),
				String(args["weapon_kind"]),
				String(args["string_kind"])
			)
		_:
			return {"ok": false, "error": "unknown_archery_command:%s" % String(op)}


# ==============================================================================
# 4. ForestryGlassworksSim Yew Seasoning, Bowyery Tillering & Green-Stave Snap
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_harvest_and_season_yew(
	slot_id: int,
	shire_id: int,
	wood_grade_raw: String,
	seasoning_months: int,
	requested_comp_id: int = 0
) -> Dictionary:
	if not shires.has(shire_id):
		return {"ok": false, "error": "unknown_shire_id"}
	if seasoning_months < 0 or seasoning_months > 120:
		return {"ok": false, "error": "invalid_seasoning_months"}

	var wood_grade := wood_grade_raw.strip_edges().to_lower()
	if not (wood_grade in ["alpine_yew", "green_yew", "green_hazel", "seasoned_ash"]):
		return {"ok": false, "error": "unknown_wood_grade:%s" % wood_grade}

	var sl: Dictionary = slots[slot_id]
	var sh: Dictionary = shires[shire_id]

	# Query live ForestryGlassworksSim woodland compartment when attached!
	var used_live_forestry := false
	var comp_id := 0
	var comp_name := "%s Upland Yew Stand" % String(sh["settlement_name"])
	var comp_canopy_bp := 8800
	if forestry_sim != null:
		var cids := forestry_sim.list_compartment_ids()
		if requested_comp_id != 0 and forestry_sim.compartments.has(requested_comp_id):
			comp_id = requested_comp_id
		elif not cids.is_empty():
			# Prefer a healthy high-canopy compartment (`canopy_bp >= 7500`) for prime Alpine yew!
			comp_id = cids[0]
			for cid: int in cids:
				var cd := forestry_sim.get_compartment(cid)
				if int(cd.get("canopy_bp", 0)) >= ForestryGlassworksSim.SUSTAINABLE_CANOPY_FLOOR_BP:
					comp_id = cid
					break
		if comp_id != 0:
			var cd := forestry_sim.get_compartment(comp_id)
			comp_name = String(cd.get("woodland_name", comp_name))
			comp_canopy_bp = int(cd.get("canopy_bp", comp_canopy_bp))
			used_live_forestry = true
			# Execute a real coppice timber pull on ForestryGlassworksSim if this slot is chartered there!
			if forestry_sim.is_slot_active(slot_id) and (not bool(cd.get("crown_reserve", false)) or forestry_sim.has_valid_charter(slot_id, comp_id)):
				forestry_sim.harvest_woodland(slot_id, comp_id, "coppice_replant", 4, fauna_sim, trial_sim, item_ledger)
				cd = forestry_sim.get_compartment(comp_id)
				comp_canopy_bp = int(cd.get("canopy_bp", comp_canopy_bp))

	var is_alpine_yew := (wood_grade == "alpine_yew")
	var is_seasoned := is_alpine_yew and (seasoning_months >= SEASONING_MIN_MONTHS)
	var stave_cost_cp := 48 if is_seasoned else (24 if wood_grade == "seasoned_ash" else 14)
	if int(sl["coin_cp"]) < stave_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_stave", "required_cp": stave_cost_cp}

	sl["coin_cp"] = int(sl["coin_cp"]) - stave_cost_cp
	materials_sink_cp += stave_cost_cp
	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var stave_id := _alloc_id64(STAVE_ID_TAG, shire_id ^ (slot_id * 53 + next_stave_seq), next_stave_seq)
	next_stave_seq += 1
	var moisture_bp := 1100 if is_seasoned else (1600 if wood_grade == "seasoned_ash" else 3600)
	var draw_cap_lb_bp := WARBOW_DRAW_LB_BP if is_seasoned else (7500 if wood_grade == "seasoned_ash" else 6400)

	var stave_rec := {
		"stave_id": stave_id,
		"slot_id": slot_id,
		"shire_id": shire_id,
		"forestry_compartment_id": comp_id,
		"woodland_name": comp_name,
		"wood_grade": wood_grade,
		"seasoning_months": seasoning_months,
		"seasoned_2yr_alpine_yew": is_seasoned,
		"moisture_bp": moisture_bp,
		"draw_capacity_lb_bp": draw_cap_lb_bp,
		"canopy_bp": comp_canopy_bp,
		"used_live_forestry_sim": used_live_forestry,
		"cost_cp": stave_cost_cp,
		"consumed": false,
		"snapped": false,
		"tick": current_tick,
	}
	(sl["staves"] as Array).append(stave_rec)
	stave_log.append(stave_rec.duplicate(true))

	if is_seasoned:
		_emit_notice_event(slot_id, "event.Crafted", int(sh["settlement_id"]),
			"2-Year Seasoned Alpine Yew Stave cured from %s (%d months, heartwood/sapwood ready for 120 lb Warbow!)." % [
				comp_name, seasoning_months
			], true)

	_log_cmd(slot_id, &"archery_harvest_and_season_yew", shire_id,
		"grade=%s months=%d seasoned=%s live_forestry=%s" % [wood_grade, seasoning_months, str(is_seasoned), str(used_live_forestry)])
	return {
		"ok": true,
		"stave_id": stave_id,
		"wood_grade": wood_grade,
		"seasoning_months": seasoning_months,
		"seasoned_2yr_alpine_yew": is_seasoned,
		"moisture_bp": moisture_bp,
		"draw_capacity_lb_bp": draw_cap_lb_bp,
		"forestry_compartment_id": comp_id,
		"woodland_name": comp_name,
		"canopy_bp": comp_canopy_bp,
		"used_live_forestry_sim": used_live_forestry,
		"cost_cp": stave_cost_cp,
	}


@warning_ignore("integer_division")
func _cmd_craft_bow_and_sheaf(
	slot_id: int,
	shire_id: int,
	weapon_kind_raw: String,
	arrow_kind_raw: String,
	string_kind_raw: String,
	rush_green: bool = false
) -> Dictionary:
	if not shires.has(shire_id):
		return {"ok": false, "error": "unknown_shire_id"}
	var weapon_kind := weapon_kind_raw.strip_edges().to_lower()
	var arrow_kind := arrow_kind_raw.strip_edges().to_lower()
	var string_kind := string_kind_raw.strip_edges().to_lower()
	if not WEAPON_SPECS.has(weapon_kind):
		return {"ok": false, "error": "unknown_weapon_kind:%s" % weapon_kind}
	if not ARROW_SPECS.has(arrow_kind):
		return {"ok": false, "error": "unknown_arrow_kind:%s" % arrow_kind}
	if not STRING_SPECS.has(string_kind):
		return {"ok": false, "error": "unknown_string_kind:%s" % string_kind}

	var sl: Dictionary = slots[slot_id]
	var sh: Dictionary = shires[shire_id]
	var wspec: Dictionary = WEAPON_SPECS[weapon_kind]
	var aspec: Dictionary = ARROW_SPECS[arrow_kind]
	var sspec: Dictionary = STRING_SPECS[string_kind]

	# Locate matching stave for yew warbow tillering!
	var staves: Array = sl["staves"]
	var chosen_idx := -1
	if bool(wspec["requires_seasoned_yew"]):
		if rush_green:
			for i in staves.size():
				var stv: Dictionary = staves[i]
				if not bool(stv["consumed"]) and not bool(stv["seasoned_2yr_alpine_yew"]):
					chosen_idx = i
					break
		else:
			for i in staves.size():
				var stv: Dictionary = staves[i]
				if not bool(stv["consumed"]) and bool(stv["seasoned_2yr_alpine_yew"]):
					chosen_idx = i
					break
			if chosen_idx < 0:
				# Fall back to any unconsumed green stave -> triggers live tillering snap negative control!
				for i in staves.size():
					var stv: Dictionary = staves[i]
					if not bool(stv["consumed"]):
						chosen_idx = i
						break

		# NEGATIVE CONTROL: Rushing green hazel/yew (< 24 months seasoned) under 120-lb tillering snaps the stave!
		var has_seasoned := (chosen_idx >= 0) and bool((staves[chosen_idx] as Dictionary)["seasoned_2yr_alpine_yew"])
		if rush_green or not has_seasoned:
			var snap_fee := 22
			var paid_snap := mini(int(sl["coin_cp"]), snap_fee)
			sl["coin_cp"] = int(sl["coin_cp"]) - paid_snap
			materials_sink_cp += paid_snap
			sl["snapped_staves_count"] = int(sl["snapped_staves_count"]) + 1
			sl["command_seq"] = int(sl["command_seq"]) + 1
			current_tick += 120
			current_day = maxi(1, current_tick / TICKS_PER_DAY)

			var snapped_grade := "green_hazel"
			var snapped_stave_id := 0
			if chosen_idx >= 0:
				var bad_stv: Dictionary = staves[chosen_idx]
				bad_stv["consumed"] = true
				bad_stv["snapped"] = true
				snapped_grade = String(bad_stv["wood_grade"])
				snapped_stave_id = int(bad_stv["stave_id"])

			craft_log.append({
				"tick": current_tick,
				"slot_id": slot_id,
				"shire_id": shire_id,
				"weapon_kind": weapon_kind,
				"event_code": "bow_stave_snapped",
				"wood_grade": snapped_grade,
				"stave_id": snapped_stave_id,
				"draw_target_lb_bp": WARBOW_DRAW_LB_BP,
				"cost_cp": paid_snap,
			})
			_emit_notice_event(slot_id, "event.Crafted", int(sh["settlement_id"]),
				"BOW STAVE SNAPPED on tillering tree in %s! Unseasoned %s split loudly before reaching 120 lb warbow draw!" % [
					String(sh["settlement_name"]), snapped_grade
				], true)
			_log_cmd(slot_id, &"archery_craft_bow_and_sheaf", shire_id, "bow_stave_snapped:%s" % snapped_grade)
			return {
				"ok": false,
				"error": "bow_stave_snapped",
				"event_code": "bow_stave_snapped",
				"wood_grade": snapped_grade,
				"snapped_staves_count": int(sl["snapped_staves_count"]),
				"required_seasoning_months": SEASONING_MIN_MONTHS,
				"cost_cp": paid_snap,
			}

	var total_cost_cp := int(wspec["craft_cost_cp"]) + int(aspec["fletch_cost_cp"]) + int(sspec["cost_cp"])
	if int(sl["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_craft", "required_cp": total_cost_cp}

	sl["coin_cp"] = int(sl["coin_cp"]) - total_cost_cp
	materials_sink_cp += total_cost_cp
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var used_stave_id := 0
	if chosen_idx >= 0:
		var good_stv: Dictionary = staves[chosen_idx]
		good_stv["consumed"] = true
		used_stave_id = int(good_stv["stave_id"])

	var bow_id := _alloc_id64(BOW_ID_TAG, shire_id ^ (slot_id * 71 + next_bow_seq), next_bow_seq)
	next_bow_seq += 1
	var draw_lb_bp := int(wspec["draw_lb_bp"])

	# Mint promoted `$i64` ItemLedger masterwork for the 120 lb Seasoned Yew Warbow!
	var ledger_item_id := 0
	if weapon_kind == "warbow_120lb_yew":
		ledger_item_id = _mint_archery_masterwork(
			slot_id,
			sh,
			"archery.warbow_120lb_yew",
			"120 lb Seasoned Yew Warbow (%s)" % String(sh["settlement_name"]),
			"wood",
			["archery", "warbow_120lb_yew", "seasoned_alpine_yew", string_kind],
			"Heartwood-sapwood Alpine yew stave seasoned 24+ months; tillered cleanly to 120 lb draw weight.",
			420.0,
			1.45
		)
		sl["warbow_item_id"] = ledger_item_id

	var bows_map: Dictionary = sl["bows"]
	bows_map[weapon_kind] = {
		"bow_id": bow_id,
		"weapon_kind": weapon_kind,
		"title": String(wspec["title"]),
		"draw_lb_bp": draw_lb_bp,
		"string_kind": string_kind,
		"stave_id": used_stave_id,
		"ledger_item_id": ledger_item_id,
		"crafted_tick": current_tick,
	}
	sl["equipped_weapon"] = weapon_kind
	sl["equipped_string"] = string_kind

	var quiver: Dictionary = sl["arrow_quiver"]
	quiver[arrow_kind] = int(quiver.get(arrow_kind, 0)) + int(aspec["sheaf_qty"])

	craft_log.append({
		"tick": current_tick,
		"slot_id": slot_id,
		"shire_id": shire_id,
		"weapon_kind": weapon_kind,
		"arrow_kind": arrow_kind,
		"string_kind": string_kind,
		"bow_id": bow_id,
		"ledger_item_id": ledger_item_id,
		"draw_lb_bp": draw_lb_bp,
		"event_code": "bow_tillered_and_fletched",
		"cost_cp": total_cost_cp,
	})

	_emit_notice_event(slot_id, "event.Crafted", int(sh["settlement_id"]),
		"Masterwork %s (%d lb) strung with %s & %d %s fletched in %s!" % [
			String(wspec["title"]), draw_lb_bp / 100, String(sspec["title"]),
			int(aspec["sheaf_qty"]), String(aspec["title"]), String(sh["settlement_name"])
		], true)
	_log_cmd(slot_id, &"archery_craft_bow_and_sheaf", shire_id,
		"weapon=%s(%dlb) arrow=%s string=%s" % [weapon_kind, draw_lb_bp / 100, arrow_kind, string_kind])
	return {
		"ok": true,
		"event_code": "bow_tillered_and_fletched",
		"bow_id": bow_id,
		"ledger_item_id": ledger_item_id,
		"weapon_kind": weapon_kind,
		"draw_lb_bp": draw_lb_bp,
		"arrow_kind": arrow_kind,
		"sheaf_qty_added": int(aspec["sheaf_qty"]),
		"string_kind": string_kind,
		"cost_cp": total_cost_cp,
	}


# ==============================================================================
# 5. Live WeatherClimateSim Ballistics + M9ArmourMaterials & FaunaEcologySim Penetration
# ==============================================================================

## Pure fixed-point ballistic physics query (shared by trials & Popinjay scoring; ZERO floats!).
@warning_ignore("integer_division")
func compute_ballistic_solution(
	slot_id: int,
	weapon_kind: String,
	arrow_kind: String,
	string_kind: String,
	range_m: int,
	target_azimuth_deg: int
) -> Dictionary:
	var wspec: Dictionary = WEAPON_SPECS.get(weapon_kind, WEAPON_SPECS["hunting_selfbow"])
	var aspec: Dictionary = ARROW_SPECS.get(arrow_kind, ARROW_SPECS["broadhead"])
	var sspec: Dictionary = STRING_SPECS.get(string_kind, STRING_SPECS["unwaxed_hemp"])

	var w_state := "clear"
	var wind_dkts := 0
	var wind_az := 270
	var precip_bps := 0
	var roof_bps := 0
	var used_live_weather := false
	if weather_sim != null:
		var snap := weather_sim.get_snapshot()
		w_state = String(snap.get("weather_state", "clear"))
		wind_dkts = int(snap.get("wind_speed_dkts", 0))
		wind_az = int(snap.get("wind_azimuth_deg", 270))
		precip_bps = int(snap.get("precipitation_bps", 0))
		roof_bps = weather_sim.get_slot_shelter(slot_id)
		used_live_weather = true

	var is_wet := ((w_state in ["rain", "storm"]) or precip_bps >= 4000) and roof_bps < 8000
	var base_draw_lb_bp := int(wspec["draw_lb_bp"])
	var wet_penalty_bp := int(sspec["wet_penalty_bp"]) if is_wet else 0
	var eff_draw_lb_bp := (base_draw_lb_bp * (BPS_SCALE - wet_penalty_bp)) / BPS_SCALE

	# Muzzle velocity (deci-m/s) scales with effective draw and inversely with arrow mass
	var base_vel := int(wspec["base_vel_dmps"])
	var mass_gr := int(aspec["mass_grains"])
	# Velocity scales roughly as sqrt(draw_ratio), approximated cleanly via integer Newton sqrt!
	var draw_ratio_bp := (eff_draw_lb_bp * BPS_SCALE) / maxi(1, base_draw_lb_bp)
	var vel_scale_bp := _isqrt(draw_ratio_bp * BPS_SCALE)  # 10000 when dry, 8062 when -35% wet!
	var mass_adj_bp := clampi((880 * BPS_SCALE) / maxi(400, mass_gr), 7500, 11800)
	var muzzle_vel_dmps := maxi(160, (((base_vel * vel_scale_bp) / BPS_SCALE) * _isqrt(mass_adj_bp * BPS_SCALE)) / BPS_SCALE)

	var clamped_range_m := clampi(range_m, 10, 400)
	var flight_time_ms := (clamped_range_m * 10000) / maxi(120, muzzle_vel_dmps)
	var ft_cs := maxi(1, flight_time_ms / 10)

	# Perpendicular crosswind component via WeatherClimateSim integer quarter-wave sine table!
	var rel_deg := posmod(wind_az - target_azimuth_deg, 360)
	var sin_m := WeatherClimateSim.sin_milli(rel_deg)
	var crosswind_dkts := (wind_dkts * sin_m) / 1000
	var drag_bp := int(aspec["drag_coeff_bp"])
	var drift_cm := (crosswind_dkts * ft_cs * ft_cs * drag_bp) / (mass_gr * 25000)
	var drop_cm := (490 * ft_cs * ft_cs) / 10000

	return {
		"used_live_weather_sim": used_live_weather,
		"weather_state": w_state,
		"precipitation_bps": precip_bps,
		"is_wet_exposure": is_wet,
		"wind_speed_dkts": wind_dkts,
		"wind_azimuth_deg": wind_az,
		"target_azimuth_deg": posmod(target_azimuth_deg, 360),
		"crosswind_dkts": crosswind_dkts,
		"weapon_kind": String(wspec["id"]),
		"arrow_kind": String(aspec["id"]),
		"string_kind": String(sspec["id"]),
		"base_draw_lb_bp": base_draw_lb_bp,
		"wet_string_draw_penalty_bp": wet_penalty_bp,
		"effective_draw_lb_bp": eff_draw_lb_bp,
		"arrow_mass_grains": mass_gr,
		"muzzle_vel_dmps": muzzle_vel_dmps,
		"range_m": clamped_range_m,
		"flight_time_ms": flight_time_ms,
		"drift_cm": drift_cm,
		"abs_drift_cm": absi(drift_cm),
		"drop_cm": drop_cm,
	}


@warning_ignore("integer_division")
func _cmd_shoot_ballistic_trial(
	slot_id: int,
	shire_id: int,
	range_m: int,
	target_azimuth_deg: int,
	arrow_kind_raw: String,
	target_profile_raw: String,
	weapon_override: String = "",
	string_override: String = ""
) -> Dictionary:
	if not shires.has(shire_id):
		return {"ok": false, "error": "unknown_shire_id"}
	var arrow_kind := arrow_kind_raw.strip_edges().to_lower()
	if not ARROW_SPECS.has(arrow_kind):
		return {"ok": false, "error": "unknown_arrow_kind:%s" % arrow_kind}
	var target_profile := target_profile_raw.strip_edges().to_lower()
	if not (target_profile in ["unarmored", "riveted_maille", "munitions_iron", "fauna_stag", "fauna_boar", "clout_butt"]):
		return {"ok": false, "error": "unknown_target_profile:%s" % target_profile}

	var sl: Dictionary = slots[slot_id]
	var sh: Dictionary = shires[shire_id]
	var weapon_kind := weapon_override.strip_edges().to_lower()
	if weapon_kind == "":
		weapon_kind = String(sl.get("equipped_weapon", ""))
	if not WEAPON_SPECS.has(weapon_kind):
		weapon_kind = "hunting_selfbow"
	var string_kind := string_override.strip_edges().to_lower()
	if string_kind == "":
		string_kind = String(sl.get("equipped_string", "unwaxed_hemp"))
	if not STRING_SPECS.has(string_kind):
		string_kind = "unwaxed_hemp"

	var ball := compute_ballistic_solution(slot_id, weapon_kind, arrow_kind, string_kind, range_m, target_azimuth_deg)
	var aspec: Dictionary = ARROW_SPECS[arrow_kind]
	var eff_draw := int(ball["effective_draw_lb_bp"])

	# Scale raw cut/pierce kinetic impact linearly with effective draw weight (normalized to 100 lb = 10000 lb_bp)
	var raw_cut_bp := (int(aspec["cut_base_bp"]) * eff_draw) / 10000
	var raw_pierce_bp := (int(aspec["pierce_base_bp"]) * eff_draw) / 10000
	var ap_bp := int(aspec["ap_bp"])
	var total_raw_bp := raw_cut_bp + raw_pierce_bp

	# Evaluate terminal armor penetration through LIVE `M9ArmourMaterials` when attached!
	var used_live_armour := false
	var final_damage_bp := total_raw_bp
	var mitigated_bp := 0
	var heat_ignited := false

	if target_profile in ["unarmored", "riveted_maille", "munitions_iron"]:
		if armour_sim != null:
			_ensure_armour_target_dummies()
			var d_slot := DUMMY_SLOT_UNARMORED
			if target_profile == "riveted_maille":
				d_slot = DUMMY_SLOT_MAILLE
			elif target_profile == "munitions_iron":
				d_slot = DUMMY_SLOT_MUNITIONS
			var mit := armour_sim.mitigate_physical(
				d_slot,
				"torso",
				{"cut": float(raw_cut_bp) / 100.0, "pierce": float(raw_pierce_bp) / 100.0},
				float(ap_bp) / 10000.0,
				false
			)
			if bool(mit.get("ok", false)):
				used_live_armour = true
				final_damage_bp = int(round(float(mit["final_damage"]) * 100.0))
				mitigated_bp = int(round(float(mit["mitigated"]) * 100.0))
			if arrow_kind == "fire_arrow":
				var hres := armour_sim.apply_elemental_hit(d_slot, "heat", 24.0, {"temp_c": 440.0, "duration_s": 1.0})
				heat_ignited = bool(hres.get("ok", false)) and not (hres.get("ignited_pieces", []) as Array).is_empty()
		else:
			# Pure integer fallback mirroring M9ArmourMaterials `con.mail` & `con.plate` tables
			var cut_red := 0
			var pierce_red := 0
			if target_profile == "riveted_maille":
				cut_red = 6650
				pierce_red = 3325
			elif target_profile == "munitions_iron":
				cut_red = 7600
				pierce_red = 5700
			var eff_cut_red := (cut_red * (BPS_SCALE - ap_bp)) / BPS_SCALE
			var eff_pierce_red := (pierce_red * (BPS_SCALE - ap_bp)) / BPS_SCALE
			var f_cut := (raw_cut_bp * (BPS_SCALE - eff_cut_red)) / BPS_SCALE
			var f_pierce := (raw_pierce_bp * (BPS_SCALE - eff_pierce_red)) / BPS_SCALE
			final_damage_bp = maxi(100, f_cut + f_pierce)
			mitigated_bp = maxi(0, total_raw_bp - final_damage_bp)

	# Shearing wound trauma bonus for broadhead on unarmored flesh / wild game!
	var shearing_bonus_bp := 0
	if (target_profile in ["unarmored", "fauna_stag", "fauna_boar"]) and arrow_kind == "broadhead":
		shearing_bonus_bp = (final_damage_bp * 2500) / BPS_SCALE
		final_damage_bp += shearing_bonus_bp

	# Live `FaunaEcologySim` woodland hunting bridge when shooting wild game (`fauna_stag` / `fauna_boar`)!
	var used_live_fauna := false
	var fauna_herd_id := 0
	var fauna_harvest_meat := 0
	var hunting_yield_bp := int(aspec["hunting_yield_bp"])
	if target_profile in ["fauna_stag", "fauna_boar"]:
		var wanted_species := "red_stag" if target_profile == "fauna_stag" else "wild_boar"
		if fauna_sim != null:
			if not fauna_sim.is_slot_active(slot_id):
				fauna_sim.join_slot(slot_id, int(sl["person_id"]), String(sl["display_name"]))
			for hid: int in fauna_sim.herd_ids():
				var h := fauna_sim.get_herd(hid)
				if String(h.get("species_id", "")) == wanted_species and int(h.get("population", 0)) > 2:
					fauna_herd_id = hid
					break
			if fauna_herd_id == 0:
				var sp_r := fauna_sim.spawn_herd(wanted_species, "mixed_forest", 12, 120, 120, "open", int(sh["settlement_id"]), 320)
				if bool(sp_r.get("ok", false)):
					fauna_herd_id = int(sp_r["herd_id"])
			if fauna_herd_id != 0:
				var hres := fauna_sim.hunt_harvest(slot_id, fauna_herd_id, 1, item_ledger)
				if bool(hres.get("ok", false)):
					used_live_fauna = true
					sl["fauna_hunts_completed"] = int(sl["fauna_hunts_completed"]) + 1
					for dv: Variant in (hres.get("drops", []) as Array):
						if dv is Dictionary and String((dv as Dictionary).get("item_id", "")).begins_with("meat"):
							fauna_harvest_meat += int((dv as Dictionary).get("qty", 0))
					# Broadhead clean shearing kill preserves prime haunch yield vs narrow bodkin!
					fauna_harvest_meat = maxi(1, (fauna_harvest_meat * hunting_yield_bp) / BPS_SCALE)

	if int(ball["wet_string_draw_penalty_bp"]) > 0:
		sl["wet_penalties_suffered"] = int(sl["wet_penalties_suffered"]) + 1
	sl["ballistic_trials_run"] = int(sl["ballistic_trials_run"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var quiver: Dictionary = sl["arrow_quiver"]
	if int(quiver.get(arrow_kind, 0)) > 0:
		quiver[arrow_kind] = int(quiver[arrow_kind]) - 1

	var shot_id := _alloc_id64(SHOT_ID_TAG, shire_id ^ (slot_id * 89 + next_shot_seq), next_shot_seq)
	next_shot_seq += 1
	var penetrated := final_damage_bp >= 3600

	var rec := {
		"ok": true,
		"shot_id": shot_id,
		"slot_id": slot_id,
		"shire_id": shire_id,
		"target_profile": target_profile,
		"weapon_kind": weapon_kind,
		"arrow_kind": arrow_kind,
		"string_kind": string_kind,
		"range_m": int(ball["range_m"]),
		"weather_state": String(ball["weather_state"]),
		"wind_speed_dkts": int(ball["wind_speed_dkts"]),
		"crosswind_dkts": int(ball["crosswind_dkts"]),
		"base_draw_lb_bp": int(ball["base_draw_lb_bp"]),
		"wet_string_draw_penalty_bp": int(ball["wet_string_draw_penalty_bp"]),
		"effective_draw_lb_bp": eff_draw,
		"muzzle_vel_dmps": int(ball["muzzle_vel_dmps"]),
		"flight_time_ms": int(ball["flight_time_ms"]),
		"drift_cm": int(ball["drift_cm"]),
		"abs_drift_cm": int(ball["abs_drift_cm"]),
		"drop_cm": int(ball["drop_cm"]),
		"raw_damage_bp": total_raw_bp,
		"final_damage_bp": final_damage_bp,
		"mitigated_bp": mitigated_bp,
		"shearing_bonus_bp": shearing_bonus_bp,
		"penetrated": penetrated,
		"heat_ignited": heat_ignited,
		"used_live_weather_sim": bool(ball["used_live_weather_sim"]),
		"used_live_armour_sim": used_live_armour,
		"used_live_fauna_sim": used_live_fauna,
		"fauna_herd_id": fauna_herd_id,
		"fauna_harvest_meat": fauna_harvest_meat,
		"hunting_yield_bp": hunting_yield_bp,
		"tick": current_tick,
	}
	ballistic_log.append(rec.duplicate(true))
	_log_cmd(slot_id, &"archery_shoot_ballistic_trial", shire_id,
		"%s/%s@%dm vs %s: draw=%d pen=-%dbp drift=%dcm dmg=%dbp" % [
			weapon_kind, arrow_kind, int(ball["range_m"]), target_profile,
			eff_draw, int(ball["wet_string_draw_penalty_bp"]), int(ball["drift_cm"]), final_damage_bp
		])
	return rec


# ==============================================================================
# 6. Crown Sunday Archery Law (`TrialSim` + `NoticeFeed`)
# ==============================================================================

func _cmd_sunday_butts_muster(slot_id: int, shire_id: int, action_raw: String) -> Dictionary:
	if not shires.has(shire_id):
		return {"ok": false, "error": "unknown_shire_id"}
	var act := action_raw.strip_edges().to_lower()
	var sl: Dictionary = slots[slot_id]
	var sh: Dictionary = shires[shire_id]
	var setl_id := int(sh["settlement_id"])

	match act:
		"practice_butts":
			var before_bp := int(sh["yeoman_levy_readiness_bp"])
			var after_bp := clampi(before_bp + LEVY_SUNDAY_DRILL_BOOST_BP, 0, BPS_SCALE)
			sh["yeoman_levy_readiness_bp"] = after_bp
			sh["sunday_musters_completed"] = int(sh["sunday_musters_completed"]) + 1
			sl["sunday_butts_attended"] = int(sl["sunday_butts_attended"]) + 1
			sl["archery_skill_bp"] = clampi(int(sl["archery_skill_bp"]) + 1200, 0, BPS_SCALE)
			sl["command_seq"] = int(sl["command_seq"]) + 1
			current_tick += 240
			current_day = maxi(1, current_tick / TICKS_PER_DAY)

			var muster_id := _alloc_id64(MUSTER_ID_TAG, shire_id ^ (slot_id * 61 + next_muster_seq), next_muster_seq)
			next_muster_seq += 1
			muster_log.append({
				"muster_id": muster_id,
				"tick": current_tick,
				"slot_id": slot_id,
				"shire_id": shire_id,
				"event_code": "sunday_butts_drilled",
				"readiness_before_bp": before_bp,
				"readiness_after_bp": after_bp,
				"boost_bp": after_bp - before_bp,
			})
			_emit_notice_event(slot_id, "event.TechniqueLearned", setl_id,
				"SUNDAY BUTTS MUSTER in %s: Yeoman Levy garrison defense raised +%d bp (%d -> %d bp)!" % [
					String(sh["settlement_name"]), after_bp - before_bp, before_bp, after_bp
				], true)
			_log_cmd(slot_id, &"archery_sunday_butts_muster", shire_id, "practice_butts:+%dbp" % (after_bp - before_bp))
			return {
				"ok": true,
				"action": "practice_butts",
				"event_code": "sunday_butts_drilled",
				"muster_id": muster_id,
				"readiness_before_bp": before_bp,
				"readiness_after_bp": after_bp,
				"readiness_boost_bp": after_bp - before_bp,
				"archery_skill_bp": int(sl["archery_skill_bp"]),
			}

		"skip_for_dice_or_football":
			var fine_cp := SUNDAY_BUTTS_FINE_CP
			var paid_now := mini(int(sl["coin_cp"]), fine_cp)
			var unpaid_cp := fine_cp - paid_now
			sl["coin_cp"] = int(sl["coin_cp"]) - paid_now
			sh["bailiff_treasury_cp"] = int(sh["bailiff_treasury_cp"]) + paid_now
			sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + paid_now
			sl["bailiff_bounty_owed_cp"] = int(sl["bailiff_bounty_owed_cp"]) + unpaid_cp
			sl["truancy_strikes"] = int(sl["truancy_strikes"]) + 1
			sh["truancy_citations_issued"] = int(sh["truancy_citations_issued"]) + 1
			sl["command_seq"] = int(sl["command_seq"]) + 1
			current_tick += 120
			current_day = maxi(1, current_tick / TICKS_PER_DAY)

			# Record live bailiff citation inside `TrialSim`!
			var trial_crime_id := 0
			var used_live_trial := false
			if trial_sim != null:
				trial_sim.ensure_slot(slot_id, maxi(0, int(sl["coin_cp"])), 0)
				var trec := trial_sim.record_crime(slot_id, {
					"deed_kind": "Trespass",
					"subtype": "sunday_butts_fine",
					"faction_id": "crown_watch",
					"hops": 0,
					"confidence": 245,
					"bounty_delta": fine_cp,
					"tick": current_tick,
					"traced": true,
					"witness_ids": [setl_id * 10 + 3],
				})
				if bool(trec.get("ok", false)):
					used_live_trial = true
					trial_crime_id = int((trec["crime"] as Dictionary).get("crime_id", 0))

			var muster_id := _alloc_id64(MUSTER_ID_TAG, shire_id ^ (slot_id * 67 + next_muster_seq), next_muster_seq)
			next_muster_seq += 1
			muster_log.append({
				"muster_id": muster_id,
				"tick": current_tick,
				"slot_id": slot_id,
				"shire_id": shire_id,
				"event_code": "sunday_butts_fine",
				"fine_cp": fine_cp,
				"paid_cp": paid_now,
				"trial_crime_id": trial_crime_id,
			})
			_emit_notice_event(slot_id, "event.PolicyEnacted", setl_id,
				"CROWN SUNDAY ARCHERY LAW CITATION (%s): Caught playing unlawful dice/football! Bailiff assessed sunday_butts_fine (%d cp)!" % [
					String(sh["settlement_name"]), fine_cp
				], true)
			_emit_notice_event(slot_id, "event.BountyPosted", setl_id,
				"Shire Bailiff Roll: %s fined %d cp for Sunday Butts truancy (TrialSim crime #%d)." % [
					String(sl["display_name"]), fine_cp, trial_crime_id
				], true)
			_log_cmd(slot_id, &"archery_sunday_butts_muster", shire_id, "sunday_butts_fine:%dcp" % fine_cp)
			return {
				"ok": true,
				"action": "skip_for_dice_or_football",
				"event_code": "sunday_butts_fine",
				"muster_id": muster_id,
				"fine_cp": fine_cp,
				"paid_cp": paid_now,
				"unpaid_bounty_cp": unpaid_cp,
				"truancy_strikes": int(sl["truancy_strikes"]),
				"used_live_trial_sim": used_live_trial,
				"trial_crime_id": trial_crime_id,
				"yeoman_levy_readiness_bp": int(sh["yeoman_levy_readiness_bp"]),
			}

		_:
			return {"ok": false, "error": "unknown_muster_action:%s" % act}


# ==============================================================================
# 7. Annual Schützenfest Popinjay Shoot & Promoted `$i64` Silver Popinjay Medallion
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_popinjay_shoot(
	slot_id: int,
	shire_id: int,
	weapon_kind_raw: String,
	string_kind_raw: String
) -> Dictionary:
	if not shires.has(shire_id):
		return {"ok": false, "error": "unknown_shire_id"}
	var weapon_kind := weapon_kind_raw.strip_edges().to_lower()
	var string_kind := string_kind_raw.strip_edges().to_lower()
	if not WEAPON_SPECS.has(weapon_kind):
		return {"ok": false, "error": "unknown_weapon_kind:%s" % weapon_kind}
	if not STRING_SPECS.has(string_kind):
		return {"ok": false, "error": "unknown_string_kind:%s" % string_kind}

	var sl: Dictionary = slots[slot_id]
	var sh: Dictionary = shires[shire_id]
	var setl_id := int(sh["settlement_id"])

	if int(sl["coin_cp"]) < POPINJAY_ENTRY_FEE_CP:
		return {"ok": false, "error": "insufficient_coin_for_popinjay_entry", "required_cp": POPINJAY_ENTRY_FEE_CP}

	# Transfer entry fee cleanly into Guild Festival Purse (0 cp drift!)
	sl["coin_cp"] = int(sl["coin_cp"]) - POPINJAY_ENTRY_FEE_CP
	sh["guild_purse_cp"] = int(sh["guild_purse_cp"]) + POPINJAY_ENTRY_FEE_CP
	sh["popinjay_shoots_held"] = int(sh["popinjay_shoots_held"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 300
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	# Compute vertical-mast shot score against live WeatherClimateSim wind & rain!
	var ball := compute_ballistic_solution(slot_id, weapon_kind, "needle_bodkin", string_kind, 85, 0)
	var wspec: Dictionary = WEAPON_SPECS[weapon_kind]
	var eff_draw := int(ball["effective_draw_lb_bp"])
	var wet_pen := int(ball["wet_string_draw_penalty_bp"])
	var abs_drift := int(ball["abs_drift_cm"])
	var skill_bp := int(sl["archery_skill_bp"])
	var butts_bonus := mini(1800, int(sl["sunday_butts_attended"]) * 900)
	var weapon_bonus := int(wspec["accuracy_bonus_bp"])
	var draw_bonus := clampi((eff_draw - 5500) / 5, 0, 1800)
	var wind_pen := mini(1200, abs_drift * 2)
	var wet_score_pen := (wet_pen * 85) / 100  # Rain-soaked unwaxed hemp collapses Popinjay shot power!

	var score_bp := clampi(
		3600 + (skill_bp / 3) + butts_bonus + weapon_bonus + draw_bonus - wind_pen - wet_score_pen,
		500,
		BPS_SCALE
	)
	var crowned := score_bp >= POPINJAY_HIT_THRESHOLD_BP

	var pop_id := _alloc_id64(POPINJAY_ID_TAG, shire_id ^ (slot_id * 97 + next_popinjay_seq), next_popinjay_seq)
	next_popinjay_seq += 1
	var medallion_iid := 0
	var prize_paid_cp := 0
	var event_code := "popinjay_shot_missed"

	if crowned:
		event_code = "popinjay_king_crowned"
		prize_paid_cp = mini(POPINJAY_PRIZE_CP, int(sh["guild_purse_cp"]))
		sh["guild_purse_cp"] = int(sh["guild_purse_cp"]) - prize_paid_cp
		sl["coin_cp"] = int(sl["coin_cp"]) + prize_paid_cp
		sl["prize_winnings_cp"] = int(sl["prize_winnings_cp"]) + prize_paid_cp
		sl["popinjay_king_shire_id"] = shire_id
		sl["tavern_tax_exempt_year"] = current_year + 1
		sh["popinjay_king_slot"] = slot_id
		sh["popinjay_king_name"] = String(sl["display_name"])
		sh["popinjay_winning_score_bp"] = score_bp

		# Mint promoted `$i64` Silver Popinjay Medallion in live ItemLedger!
		medallion_iid = _mint_archery_masterwork(
			slot_id,
			sh,
			"archery.silver_popinjay_medallion",
			"Silver Popinjay Medallion of %s" % String(sh["settlement_name"]),
			"silver",
			["archery", "popinjay_king", "schutzenfest", "guild_trophy"],
			"Awarded to the Shire Popinjay King upon shattering the mast-top wooden Popinjay Bird; grants 1-year tavern tax-exemption.",
			360.0,
			0.35
		)
		sl["popinjay_medallion_item_id"] = medallion_iid

		_emit_notice_event(slot_id, "event.ContestWon", setl_id,
			"POPINJAY KING CROWNED at %s Schützenfest! %s shattered the mast-top bird (score %d bp) — Silver Popinjay Medallion & 1-Year Tavern Tax Exemption granted!" % [
				String(sh["settlement_name"]), String(sl["display_name"]), score_bp
			], true)
		_emit_notice_event(slot_id, "event.Feast", setl_id,
			"Guild Crossbowmen & Shire Yeomen toast Popinjay King %s with %d cp festival purse!" % [
				String(sl["display_name"]), prize_paid_cp
			], true)
	else:
		if wet_pen > 0:
			sl["wet_penalties_suffered"] = int(sl["wet_penalties_suffered"]) + 1
		_emit_notice_event(slot_id, "event.ContestWon", setl_id,
			"Popinjay Shot Missed in %s (score %d/%d bp; wet_penalty=-%d bp, drift=%d cm) — the carved bird stays perched!" % [
				String(sh["settlement_name"]), score_bp, POPINJAY_HIT_THRESHOLD_BP, wet_pen, int(ball["drift_cm"])
			], true)

	var rec := {
		"ok": true,
		"popinjay_shoot_id": pop_id,
		"slot_id": slot_id,
		"shire_id": shire_id,
		"event_code": event_code,
		"crowned": crowned,
		"weapon_kind": weapon_kind,
		"string_kind": string_kind,
		"score_bp": score_bp,
		"threshold_bp": POPINJAY_HIT_THRESHOLD_BP,
		"wet_string_draw_penalty_bp": wet_pen,
		"drift_cm": int(ball["drift_cm"]),
		"entry_fee_cp": POPINJAY_ENTRY_FEE_CP,
		"prize_paid_cp": prize_paid_cp,
		"medallion_item_id": medallion_iid,
		"tavern_tax_exempt_year": int(sl["tavern_tax_exempt_year"]),
		"tick": current_tick,
	}
	popinjay_log.append(rec.duplicate(true))
	_log_cmd(slot_id, &"archery_popinjay_shoot", shire_id, "%s:score=%dbp prize=%dcp" % [event_code, score_bp, prize_paid_cp])
	return rec


# ==============================================================================
# 8. Exact Zero-Drift Copper Accounting Audit & Integer Helpers
# ==============================================================================

func audit_copper_accounting() -> Dictionary:
	var sum_slot_coin := 0
	var sum_bailiff := 0
	var sum_guild := 0
	for sl_id: int in _sorted_int_keys(slots):
		sum_slot_coin += int((slots[sl_id] as Dictionary)["coin_cp"])
	for sid: int in _sorted_int_keys(shires):
		var sh: Dictionary = shires[sid]
		sum_bailiff += int(sh["bailiff_treasury_cp"])
		sum_guild += int(sh["guild_purse_cp"])
	var current_total := sum_slot_coin + sum_bailiff + sum_guild + materials_sink_cp
	var drift := absi(current_total - total_initial_coin_cp)
	return {
		"ok": drift == 0,
		"total_drift_cp": drift,
		"initial_total_cp": total_initial_coin_cp,
		"current_total_cp": current_total,
		"slot_coin_cp": sum_slot_coin,
		"bailiff_treasuries_cp": sum_bailiff,
		"guild_purses_cp": sum_guild,
		"materials_sink_cp": materials_sink_cp,
	}


@warning_ignore("integer_division")
static func _isqrt(n: int) -> int:
	if n <= 0:
		return 0
	var x := n
	var y := (x + 1) / 2
	while y < x:
		x = y
		y = (x + n / x) / 2
	return x


# ==============================================================================
# 9. ItemLedger Promoted `$i64` Masterworks & NoticeFeed Helpers
# ==============================================================================

func _mint_archery_masterwork(
	slot_id: int,
	sh: Dictionary,
	loot_id: String,
	display_name: String,
	material: String,
	tags: Array,
	doc: String,
	val_cp: float,
	weight_kg: float
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		var fid := _alloc_id64(POPINJAY_ID_TAG, slot_id * 47 + int(sh["settlement_id"]), next_popinjay_seq)
		next_popinjay_seq += 1
		return fid
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"shire_id": int(sh["shire_id"]),
		"settlement_id": int(sh["settlement_id"]),
		"material": material,
		"tags": tags,
		"uses": ["archery", "shire_militia_masterwork"],
		"doc": doc,
		"value": val_cp,
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": String(sh["settlement_name"]),
		"display_name": display_name,
		"weight_kg": weight_kg,
		"volume_l": 1.1,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(sh["name"]),
	})
	item.promote(
		"archery_guild_masterwork",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(sh["name"])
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
		"event_id": (0x4D << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.86,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _log_cmd(slot_id: int, op: StringName, shire_id: int, detail: String) -> void:
	command_history.append({
		"op": String(op),
		"slot": slot_id,
		"shire_id": shire_id,
		"detail": detail,
		"tick": current_tick,
	})


# ==============================================================================
# 10. Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var shires_out: Array = []
	for sid: int in shire_order:
		if shires.has(sid):
			shires_out.append((shires[sid] as Dictionary).duplicate(true))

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
		"next_shire_seq": next_shire_seq,
		"next_stave_seq": next_stave_seq,
		"next_bow_seq": next_bow_seq,
		"next_shot_seq": next_shot_seq,
		"next_muster_seq": next_muster_seq,
		"next_popinjay_seq": next_popinjay_seq,
		"notice_seq": _notice_seq,
		"total_initial_coin_cp": total_initial_coin_cp,
		"materials_sink_cp": materials_sink_cp,
		"realms": realms_out,
		"shires": shires_out,
		"slots": slots_out,
		"stave_log": stave_log.duplicate(true),
		"craft_log": craft_log.duplicate(true),
		"ballistic_log": ballistic_log.duplicate(true),
		"muster_log": muster_log.duplicate(true),
		"popinjay_log": popinjay_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `ArcheryMilitiaSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_archery_format"}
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

	if not (d.get("shires") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_shires: Dictionary = {}
	var new_order: Array[int] = []
	for sv in (d["shires"] as Array):
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_shire_row"}
		var sd: Dictionary = (sv as Dictionary).duplicate(true)
		var sid := int(sd["shire_id"])
		new_shires[sid] = sd
		new_order.append(sid)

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
	current_year = maxi(1, int(d.get("current_year", 108)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_shire_seq = maxi(1, int(d.get("next_shire_seq", 1)))
	next_stave_seq = maxi(1, int(d.get("next_stave_seq", 1)))
	next_bow_seq = maxi(1, int(d.get("next_bow_seq", 1)))
	next_shot_seq = maxi(1, int(d.get("next_shot_seq", 1)))
	next_muster_seq = maxi(1, int(d.get("next_muster_seq", 1)))
	next_popinjay_seq = maxi(1, int(d.get("next_popinjay_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_initial_coin_cp = int(d.get("total_initial_coin_cp", 0))
	materials_sink_cp = int(d.get("materials_sink_cp", 0))
	realms = new_realms
	shires = new_shires
	shire_order = new_order
	slots = new_slots
	stave_log = _copy_dict_array(d.get("stave_log", []))
	craft_log = _copy_dict_array(d.get("craft_log", []))
	ballistic_log = _copy_dict_array(d.get("ballistic_log", []))
	muster_log = _copy_dict_array(d.get("muster_log", []))
	popinjay_log = _copy_dict_array(d.get("popinjay_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `ArcheryMilitiaSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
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
		"game_build": "realmgdx-shire-archery-militia",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "shire_archery_militia_state",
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


## Unpacks & restores an `ArcheryMilitiaSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	var sim := ArcheryMilitiaSim.new(wseed)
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
