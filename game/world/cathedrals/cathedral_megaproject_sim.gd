class_name CathedralMegaprojectSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Grand Cathedral Mason Lodges, Limestone Quarries,
## Flying-Buttress Lateral-Thrust Vault Physics, Winter Lime-Mortar Frost Protection,
## Treadwheel Cranes & Multi-Decade Civic Megaprojects (`game/world/cathedrals/`).
##
## Units (100% deterministic pure integer math — ZERO floats in core sim state!):
##   - `cp`    : copper pence (exact zero-drift conservation across Patronage, Fabric & Lodge Wages)
##   - `bp`    : basis points (`10000` = `100.00%`)
##   - `cm`    : architectural height / span in centimeters (`2800 cm` = `28m`, `5200 cm` = `52m`)
##   - `kN_bp` : structural vault lateral thrust & counter-thrust in hundredths of a kN (`100 kN_bp = 1.00 kN`)
##
## Features:
##   - 5-Stage Monumental Cathedral Construction Ladder (strict prerequisite ordering!):
##       `FOUNDATIONS -> CHOIR_APSE -> NAVE_FLYING_BUTTRESSES -> CROSSING_SPIRE -> CONSECRATED_WONDER`
##   - Live C++ `Chronicle` Great Bishopric Anchoring & Rival Cathedral City Spire Race!
##   - Real Structural Lateral-Thrust Vault Physics:
##       * High Gothic ribbed vaults (`> 2800 cm` / `> 28m`) exert severe outward lateral thrust (`thrust_kn_bp`).
##       * Striking wooden centering WITHOUT exterior **Flying Buttresses** & heavy **Pinnacles**
##         (`thrust_kn_bp > capacity_kn_bp`) triggers catastrophic **`vault_centering_collapse`**
##         (`-3500 bp` progress, mason casualties, `NoticeFeed` disaster!).
##       * Properly counter-buttressed High Gothic spires stand rock-solid at `4800..5200 cm` (`48..52m`)
##         with `>= 14000 bp` (`>= 140%`) safety margin!
##   - Live `WeatherClimateSim` Winter Lime-Mortar Frost Guard:
##       * Laying wet lime mortar in sub-zero winter (`< 0°C`) without straw-thatch covers triggers
##         **`mortar_frost_spalling`** (`-2200 bp` wall stability!).
##       * Proper winter straw-thatch capping pauses mortar cleanly with `0` damage!
##   - Live `CraftGuildSim` Freemason Lodge Banker-Marks & Wage Efficiency.
##   - True Cross-Craft `$i64` Megaproject Installation (`ForestryGlassworksSim` Stained-Glass Rose Panel +
##     `HorologyBellSim`-compatible Cathedral Bourdon Bell -> `+3000 bp` Wonder Prestige!).
##   - Live `MonasticAbbeySim` & `NoticeFeed` Bishopric Grand Consecration Te Deum:
##       * Mints promoted `$i64` `ItemLedger` **Master Mason's Lodge Charter**, triggers Realm Wonder
##         Proclamation & doubles regional pilgrims (`2x`)!
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-cathedral-megaproject/1"
const SCHEMA_VERSION := 1

const TICKS_PER_DAY := 1440
const DAYS_PER_YEAR := 360
const BPS_SCALE := 10000
const MAX_SLOT := 254

# 64-bit ID Domain Tags (> 2^53 - 1, strictly positive int64 -> exercises lossless `$i64` JSON!)
const CATHEDRAL_ID_TAG := 0x71 << 56
const QUARRY_ID_TAG := 0x72 << 56
const CHARTER_REC_TAG := 0x73 << 56
const INSTALL_REC_TAG := 0x74 << 56
const COLLAPSE_REC_TAG := 0x75 << 56

# Canonical 5-Stage Cathedral Construction Progression
const STAGE_UNFOUNDED := "UNFOUNDED"
const STAGE_FOUNDATIONS := "FOUNDATIONS"
const STAGE_CHOIR_APSE := "CHOIR_APSE"
const STAGE_NAVE_FLYING_BUTTRESSES := "NAVE_FLYING_BUTTRESSES"
const STAGE_CROSSING_SPIRE := "CROSSING_SPIRE"
const STAGE_CONSECRATED_WONDER := "CONSECRATED_WONDER"

const STAGE_ORDER: Array[String] = [
	STAGE_UNFOUNDED,
	STAGE_FOUNDATIONS,
	STAGE_CHOIR_APSE,
	STAGE_NAVE_FLYING_BUTTRESSES,
	STAGE_CROSSING_SPIRE,
	STAGE_CONSECRATED_WONDER,
]

const STAGE_SPECS := {
	STAGE_FOUNDATIONS: {
		"index": 1,
		"prereq_index": 0,
		"label": "Foundations & Plinth",
		"target_height_cm": 600,
		"ashlar_required": 30,
		"wage_cp": 240,
		"timber_cp": 80,
		"requires_centering": false,
		"prestige_bp": 800,
		"diorama_id": "ashlar_limestone_quarry_face",
	},
	STAGE_CHOIR_APSE: {
		"index": 2,
		"prereq_index": 1,
		"label": "Choir Apse & Sanctuary",
		"target_height_cm": 2200,
		"ashlar_required": 50,
		"wage_cp": 420,
		"timber_cp": 140,
		"requires_centering": true,
		"prestige_bp": 1400,
		"diorama_id": "treadwheel_crane_and_scaffolding",
	},
	STAGE_NAVE_FLYING_BUTTRESSES: {
		"index": 3,
		"prereq_index": 2,
		"label": "High Gothic Nave & Flying Buttresses",
		"target_height_cm": 3800,
		"ashlar_required": 70,
		"wage_cp": 640,
		"timber_cp": 220,
		"requires_centering": true,
		"prestige_bp": 2400,
		"diorama_id": "flying_buttress_vault_centering",
	},
	STAGE_CROSSING_SPIRE: {
		"index": 4,
		"prereq_index": 3,
		"label": "Crossing Lantern & Grand Spire",
		"target_height_cm": 5200,
		"ashlar_required": 80,
		"wage_cp": 780,
		"timber_cp": 260,
		"requires_centering": true,
		"prestige_bp": 2800,
		"diorama_id": "treadwheel_crane_and_scaffolding",
	},
	STAGE_CONSECRATED_WONDER: {
		"index": 5,
		"prereq_index": 4,
		"label": "Consecrated Realm Wonder",
		"target_height_cm": 5200,
		"ashlar_required": 0,
		"wage_cp": 0,
		"timber_cp": 0,
		"requires_centering": false,
		"prestige_bp": 2000,
		"diorama_id": "flying_buttress_vault_centering",
	},
}

# Structural Lateral-Thrust Vault Engineering Constants (pure fixed-point integers!)
const HIGH_GOTHIC_THRESHOLD_CM := 2800        # > 28m ribbed vaults require exterior flying buttresses!
const TARGET_WONDER_MIN_HEIGHT_CM := 4800     # >= 48m High Gothic cathedral spire
const BASE_WALL_CAPACITY_KN_BP := 36000       # 360.00 kN bare masonry wall capacity at 100% mortar stability
const FLYING_BUTTRESS_PAIR_KN_BP := 4800      # +48.00 kN counter-thrust per exterior Flying Buttress pair
const STONE_PINNACLE_KN_BP := 2600            # +26.00 kN vertical load redirection per heavy carved Pinnacle
const SAFE_SPIRE_MARGIN_BP := 14000           # >= 140.00% structural safety margin for High Gothic spires
const MAX_BUTTRESS_PAIRS := 10
const MAX_PINNACLES := 20

# Frost & Collapse Engineering Penalties
const FROST_SPALL_STABILITY_LOSS_BP := 2200   # -2200 bp wall stability when laying uncapped mortar in < 0C frost!
const COLLAPSE_PROGRESS_LOSS_BP := 3500       # -3500 bp progress destroyed on vault_centering_collapse!
const COLLAPSE_STABILITY_LOSS_BP := 1600      # -1600 bp wall stability shock from collapse

# Cross-Craft Megaproject Wonder Prestige Bonuses
const ROSE_WINDOW_PRESTIGE_BP := 1500         # +1500 bp for real promoted $i64 Crown Stained-Glass Rose Panel
const BOURDON_BELL_PRESTIGE_BP := 1500        # +1500 bp for real promoted $i64 Cathedral Bourdon Bell
const COMBINED_CRAFT_PRESTIGE_BP := 3000      # +3000 bp total when both Rose Window & Bourdon Bell installed!

# Economy Constants (exact zero-drift copper accounting)
const CHARTER_LODGE_FEE_CP := 200
const BASE_INDULGENCE_GRANT_CP := 900
const ASHLAR_WAGE_CP_PER_BLOCK := 12
const GUILD_ASHLAR_WAGE_CP_PER_BLOCK := 10
const WINTER_STRAW_CAP_COST_CP := 45
const BUTTRESS_PAIR_ASHLAR := 6
const BUTTRESS_PAIR_WAGE_CP := 55
const PINNACLE_ASHLAR := 2
const PINNACLE_WAGE_CP := 22
const CONSECRATION_ALMS_CP := 180
const CONSECRATION_PILGRIM_MULT_BP := 20000   # 2.00x regional pilgrim boom on Grand Consecration!

# 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const CATHEDRAL_COMMANDS := [
	[&"cathedral_charter_project",   CommandOps.Route.SIM, ["cathedral_id", "action"],                 {"cathedral_id": TYPE_INT, "action": TYPE_STRING}],
	[&"cathedral_quarry_ashlar",     CommandOps.Route.SIM, ["cathedral_id", "blocks_requested"],       {"cathedral_id": TYPE_INT, "blocks_requested": TYPE_INT}],
	[&"cathedral_advance_masonry",   CommandOps.Route.SIM, ["cathedral_id", "target_stage", "action"], {"cathedral_id": TYPE_INT, "target_stage": TYPE_STRING, "action": TYPE_STRING}],
	[&"cathedral_install_craftwork", CommandOps.Route.SIM, ["cathedral_id", "install_kind", "item_id"],{"cathedral_id": TYPE_INT, "install_kind": TYPE_STRING, "item_id": TYPE_INT}],
	[&"cathedral_consecrate_wonder", CommandOps.Route.SIM, ["cathedral_id"],                           {"cathedral_id": TYPE_INT}],
]

const BANKER_MARK_GLYPHS: Array[String] = [
	"SALTIRE-CROWN",
	"COMPASS-ARCH",
	"DOUBLE-DELTA",
	"PLUMB-STAR",
	"TRACERY-ROSE",
	"KEYSTONE-V",
]

const FALLBACK_BISHOPRICS := [
	{"id": 5101, "name": "Highminster See",    "owner": 201, "population": 2650, "quarry": "Whitecrag Limestone Escarpment", "culture": "imperial"},
	{"id": 5102, "name": "Aurelia Archsee",    "owner": 202, "population": 2380, "quarry": "Chalkridge Quarry Terrace",      "culture": "imperial"},
	{"id": 5103, "name": "Valenford Minster",  "owner": 203, "population": 1920, "quarry": "Palecliff Ashlar Shelf",         "culture": "hearthfolk"},
	{"id": 5104, "name": "Oakhaven Bishopric", "owner": 204, "population": 1740, "quarry": "Freestone Gorge Quarry",         "culture": "hearthfolk"},
]

const HERALDRY_PRESETS := [
	{"division": "chevron",   "field_primary": "azure",   "field_secondary": "or",     "charge": "tower", "charge_tincture": "argent"},
	{"division": "cross",     "field_primary": "gules",   "field_secondary": "argent", "charge": "crown", "charge_tincture": "or"},
	{"division": "quarterly", "field_primary": "sable",   "field_secondary": "or",     "charge": "tower", "charge_tincture": "gules"},
	{"division": "per_pale",  "field_primary": "purpure", "field_secondary": "argent", "charge": "star",  "charge_tincture": "or"},
]

# ---- Authoritative Fixed-Point Simulation State (ZERO floats!) ----
var world_seed: int = 7474747474747474
var current_tick: int = 1440 * 30
var current_day: int = 30
var current_year: int = 112

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_cathedral_seq: int = 1
var next_quarry_seq: int = 1
var next_charter_seq: int = 1
var next_install_seq: int = 1
var next_collapse_seq: int = 1
var _notice_seq: int = 1

var realms: Dictionary = {}              # int realm_id -> Dictionary
var cathedrals: Dictionary = {}          # int cathedral_id ($i64) -> Cathedral Project Dictionary
var cathedral_order: Array[int] = []     # Ordered cathedral IDs
var quarries: Dictionary = {}            # int quarry_id ($i64) -> Limestone Quarry Dictionary
var slots: Dictionary = {}               # int player_slot (0..254) -> Per-Slot Isolated Mason Lodge State
var installations: Dictionary = {}       # int install_id ($i64) -> Rose/Bell Installation Record
var charters: Dictionary = {}            # int charter_id ($i64) -> Master Mason Lodge Charter Record

var hazard_log: Array[Dictionary] = []
var consecration_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Exact Zero-Drift Copper Conservation Counters
var total_patron_grants_cp: int = 0
var total_wages_paid_cp: int = 0
var total_materials_sink_cp: int = 0
var total_consecration_alms_cp: int = 0

# Optional Live Cross-Subsystem References (non-owning; attached at runtime)
var weather_sim: WeatherClimateSim = null
var guild_sim: CraftGuildSim = null
var abbey_sim: MonasticAbbeySim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var forestry_sim: ForestryGlassworksSim = null


func _init(p_world_seed: int = 7474747474747474, p_start_tick: int = 1440 * 30, p_year: int = 112) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_bishoprics()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in CATHEDRAL_COMMANDS:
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
	var mix := RealmRng.draw_u64(world_seed, (slot_salt + 3) * 257 + seq * 41, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# Live Cross-System Subsystem Bridges
# ==============================================================================

func attach_subsystems(
	p_weather: WeatherClimateSim = null,
	p_guild: CraftGuildSim = null,
	p_abbey: MonasticAbbeySim = null,
	p_notice: NoticeFeed = null,
	p_ledger: ItemLedger = null,
	p_forestry: ForestryGlassworksSim = null
) -> void:
	if p_weather != null:
		weather_sim = p_weather
	if p_guild != null:
		guild_sim = p_guild
	if p_abbey != null:
		abbey_sim = p_abbey
	if p_notice != null:
		notice_feed = p_notice
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_ledger != null:
		item_ledger = p_ledger
	if p_forestry != null:
		forestry_sim = p_forestry


## Seeds fallback Great Bishopric Cathedral projects (overwritten cleanly by `sync_from_chronicle`).
func _seed_fallback_bishoprics() -> void:
	realms.clear()
	cathedrals.clear()
	cathedral_order.clear()
	quarries.clear()
	next_cathedral_seq = 1
	next_quarry_seq = 1

	realms[201] = {"id": 201, "name": "Archbishopric of Highminster", "leader_name": "Archbishop Aldhelm", "alive": true}
	realms[202] = {"id": 202, "name": "Diocese of Aurelia",           "leader_name": "Bishop Severin",     "alive": true}
	realms[203] = {"id": 203, "name": "See of Valenford",             "leader_name": "Bishop Wulfric",     "alive": true}
	realms[204] = {"id": 204, "name": "See of Oakhaven",              "leader_name": "Bishop Cedric",      "alive": true}

	for i in FALLBACK_BISHOPRICS.size():
		var fb: Dictionary = FALLBACK_BISHOPRICS[i]
		var rid := int(fb["owner"])
		var rdict: Dictionary = realms.get(rid, {})
		var rec := _create_cathedral_and_quarry(
			int(fb["id"]),
			String(fb["name"]),
			rid,
			String(rdict.get("leader_name", "Bishop of %s" % String(fb["name"]))),
			int(fb["population"]),
			String(fb["quarry"]),
			String(fb["culture"]),
			i
		)
		var cid := int(rec["cathedral_id"])
		cathedrals[cid] = rec
		cathedral_order.append(cid)


func _create_cathedral_and_quarry(
	setl_id: int,
	setl_name: String,
	owner_realm: int,
	bishop_patron: String,
	population: int,
	quarry_name: String,
	culture_id: String,
	idx: int
) -> Dictionary:
	var cseq := next_cathedral_seq
	next_cathedral_seq += 1
	var qseq := next_quarry_seq
	next_quarry_seq += 1

	var cid := _alloc_id64(CATHEDRAL_ID_TAG, idx, cseq)
	var qid := _alloc_id64(QUARRY_ID_TAG, idx, qseq)
	var hp: Dictionary = HERALDRY_PRESETS[posmod(idx, HERALDRY_PRESETS.size())]
	var cath_name := "Grand Cathedral of %s" % setl_name

	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 53 + cseq * 19, culture_id, {
		"entity_kind": "cathedral_see",
		"entity_name": cath_name,
		"banner_shape": "swallowtail",
		"division": String(hp["division"]),
		"field_primary": String(hp["field_primary"]),
		"field_secondary": String(hp["field_secondary"]),
		"charge": String(hp["charge"]),
		"charge_tincture": String(hp["charge_tincture"]),
	})

	quarries[qid] = {
		"quarry_id": qid,
		"cathedral_id": cid,
		"settlement_id": setl_id,
		"quarry_name": quarry_name,
		"stone_grade": "oolitic_cream_limestone",
		"reserves_blocks": 2400 + idx * 300,
		"extracted_blocks": 0,
		"shear_legs_active": true,
		"ox_wains_ready": 4,
	}

	# Rival NPC bishopric projects (idx >= 2) start mid-race so the Spire Race leaderboard is immediately alive!
	var npc_rival := idx >= 2
	var init_stage := STAGE_CHOIR_APSE if npc_rival else STAGE_UNFOUNDED
	var init_stage_idx := 2 if npc_rival else 0
	var init_height := (2400 + (idx - 2) * 550) if npc_rival else 0
	var init_buttresses := 2 if npc_rival else 0
	var init_pinnacles := 4 if npc_rival else 0
	var init_physics := evaluate_vault_thrust(init_height, 1400, init_buttresses, init_pinnacles, BPS_SCALE)

	return {
		"cathedral_id": cid,
		"quarry_id": qid,
		"quarry_name": quarry_name,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"cathedral_name": cath_name,
		"owner_realm": owner_realm,
		"bishop_patron": bishop_patron,
		"population": population,
		"culture_id": culture_id,
		"arms": arms,
		"owner_slot": -1,
		"npc_rival": npc_rival,
		"banker_mark_code": "MAQ-%s-%02d" % [BANKER_MARK_GLYPHS[posmod(idx, BANKER_MARK_GLYPHS.size())], cseq],
		"guild_mason_linked": false,
		"stage": init_stage,
		"stage_index": init_stage_idx,
		"stage_progress_bp": BPS_SCALE if npc_rival else 0,
		"height_cm": init_height,
		"nave_span_cm": 1400,
		"wall_stability_bp": BPS_SCALE,
		"buttress_pairs": init_buttresses,
		"pinnacle_count": init_pinnacles,
		"centering_erected": false,
		"centering_struck": npc_rival,
		"winter_straw_capped": false,
		"frost_spall_count": 0,
		"collapse_count": 0,
		"casualties_total": 0,
		"thrust_kn_bp": int(init_physics["thrust_kn_bp"]),
		"capacity_kn_bp": int(init_physics["capacity_kn_bp"]),
		"safety_margin_bp": int(init_physics["safety_margin_bp"]),
		"ashlar_stock": 0,
		"ashlar_laid_total": 80 if npc_rival else 0,
		"fabric_treasury_cp": 0,
		"patron_grants_cp": 0,
		"wages_paid_cp": 0,
		"materials_spent_cp": 0,
		"rose_window_installed": false,
		"rose_window_item_id": 0,
		"rose_window_label": "",
		"bourdon_bell_installed": false,
		"bourdon_bell_item_id": 0,
		"bourdon_bell_label": "",
		"craftwork_prestige_bp": 0,
		"wonder_prestige_bp": 1800 if npc_rival else 0,
		"consecrated": false,
		"consecration_year": 0,
		"charter_item_id": 0,
		"pilgrimage_boost_bp": BPS_SCALE,
		"linked_abbey_id": 0,
	}


## Anchors Great Bishoprics & Rival Cathedral Cities directly from live C++ `Chronicle`!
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
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv in (raw_r as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 0))
					var rname := String(rd.get("name", "Realm %d" % rid))
					var lname := String(rd.get("leader_name", ""))
					if lname.strip_edges() == "":
						lname = "Archbishop of %s" % rname
					realms[rid] = {
						"id": rid,
						"name": rname,
						"leader_name": lname,
						"alive": bool(rd.get("alive", true)),
					}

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

	# Choose up to 6 prosperous Chronicle cities across rival realms to race for the tallest cathedral spire!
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

	cathedrals.clear()
	cathedral_order.clear()
	quarries.clear()
	next_cathedral_seq = 1
	next_quarry_seq = 1

	var quarry_suffixes := [
		"Whitecrag Limestone Escarpment",
		"Chalkridge Quarry Terrace",
		"Palecliff Ashlar Shelf",
		"Freestone Gorge Quarry",
		"Oolite Ridge Bench",
		"Sunnystone Bluff Quarry",
	]
	for i in chosen.size():
		var sd: Dictionary = chosen[i]
		var sid := int(sd.get("id", 5101 + i))
		var sname := String(sd.get("name", "Bishopric %d" % sid))
		var pop := maxi(450, int(sd.get("pop", sd.get("population", 1400))))
		var owner := int(sd.get("owner", 0))
		var rdict: Dictionary = realms.get(owner, {})
		var patron := String(rdict.get("leader_name", "Bishop of %s" % sname))
		if patron.strip_edges() == "":
			patron = "Bishop of %s" % sname
		var qname := "%s — %s" % [sname, quarry_suffixes[i % quarry_suffixes.size()]]
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		var rec := _create_cathedral_and_quarry(sid, sname, owner, patron, pop, qname, cult, i)
		var cid := int(rec["cathedral_id"])
		cathedrals[cid] = rec
		cathedral_order.append(cid)

	return {
		"ok": true,
		"chronicle_bound": true,
		"cathedral_count": cathedrals.size(),
		"quarry_count": quarries.size(),
		"realm_count": realms.size(),
		"year": current_year,
		"chronicle_state_hash": chronicle_state_hash,
	}


# ==============================================================================
# Pure Fixed-Point Structural Lateral-Thrust Vault Physics Engine
# ==============================================================================

## Computes exact integer vault outward lateral thrust (`thrust_kn_bp`, 100 = 1.00 kN) vs
## combined masonry wall + exterior Flying Buttress + heavy Pinnacle counter-thrust capacity (`capacity_kn_bp`).
##
## Physics Model (all pure integer arithmetic):
##   - Vault lateral thrust scales super-linearly with height (`cm`) and clear nave span (`cm`):
##       * <= 600 cm  (Foundations): 0 kN
##       * 2200 cm    (Choir Apse):  ~20500 kN_bp (205 kN) -> safely held by bare walls (360 kN)
##       * 3800 cm    (High Nave):   ~48600 kN_bp (486 kN) -> EXCEEDS bare wall (360 kN) -> COLLAPSE without buttresses!
##       * 4800 cm    (High Gothic): ~63200 kN_bp (632 kN) -> >= 140% safety margin with Flying Buttresses + Pinnacles!
##       * 5200 cm    (Grand Spire): ~68900 kN_bp (689 kN) -> >= 140% safety margin with 8 Buttress Pairs + 16 Pinnacles (1080 kN -> 156%!)
@warning_ignore("integer_division")
static func evaluate_vault_thrust(
	height_cm: int,
	span_cm: int,
	buttress_pairs: int,
	pinnacle_count: int,
	wall_stability_bp: int
) -> Dictionary:
	var h := maxi(0, height_cm)
	var sp := clampi(span_cm, 600, 2600)
	var stab := clampi(wall_stability_bp, 1000, BPS_SCALE)
	var bpairs := clampi(buttress_pairs, 0, MAX_BUTTRESS_PAIRS)
	var pinns := clampi(pinnacle_count, 0, MAX_PINNACLES)

	var thrust_kn_bp := 0
	if h > 600:
		# Linear arch dead-load + quadratic height/slenderness lateral thrust component
		var linear_part := (h * sp) / 160
		var high_excess := maxi(0, h - HIGH_GOTHIC_THRESHOLD_CM)
		var slender_part := (high_excess * high_excess) / 380 + (high_excess * 7)
		thrust_kn_bp = maxi(1000, linear_part + slender_part)

	# Counter-thrust capacity: masonry wall (degraded by mortar frost spalling!) + exterior Flying Buttresses + Pinnacle vertical redirection!
	var wall_cap_kn_bp := (BASE_WALL_CAPACITY_KN_BP * stab) / BPS_SCALE
	var buttress_cap_kn_bp := (bpairs * FLYING_BUTTRESS_PAIR_KN_BP * maxi(6000, stab)) / BPS_SCALE
	var pinnacle_cap_kn_bp := pinns * STONE_PINNACLE_KN_BP
	var capacity_kn_bp := wall_cap_kn_bp + buttress_cap_kn_bp + pinnacle_cap_kn_bp

	var safety_margin_bp := 30000
	if thrust_kn_bp > 0:
		safety_margin_bp = (capacity_kn_bp * BPS_SCALE) / thrust_kn_bp

	var stable := (thrust_kn_bp <= capacity_kn_bp)
	var high_gothic_certified := (h >= TARGET_WONDER_MIN_HEIGHT_CM and safety_margin_bp >= SAFE_SPIRE_MARGIN_BP)

	return {
		"height_cm": h,
		"span_cm": sp,
		"wall_stability_bp": stab,
		"buttress_pairs": bpairs,
		"pinnacle_count": pinns,
		"thrust_kn_bp": thrust_kn_bp,
		"wall_cap_kn_bp": wall_cap_kn_bp,
		"buttress_cap_kn_bp": buttress_cap_kn_bp,
		"pinnacle_cap_kn_bp": pinnacle_cap_kn_bp,
		"capacity_kn_bp": capacity_kn_bp,
		"safety_margin_bp": safety_margin_bp,
		"stable": stable,
		"collapse_risk": not stable,
		"high_gothic_certified": high_gothic_certified,
	}


func _refresh_cathedral_physics(cath: Dictionary) -> Dictionary:
	var ph := evaluate_vault_thrust(
		int(cath["height_cm"]),
		int(cath["nave_span_cm"]),
		int(cath["buttress_pairs"]),
		int(cath["pinnacle_count"]),
		int(cath["wall_stability_bp"])
	)
	cath["thrust_kn_bp"] = int(ph["thrust_kn_bp"])
	cath["capacity_kn_bp"] = int(ph["capacity_kn_bp"])
	cath["safety_margin_bp"] = int(ph["safety_margin_bp"])
	return ph


## Evaluates live `WeatherClimateSim` for freezing lime-mortar frost conditions (`< 0.0°C`).
func evaluate_mortar_weather() -> Dictionary:
	var season := "Spring"
	var w_state := "clear"
	var temp_dc := 140
	var used_live := false
	if weather_sim != null:
		used_live = true
		var snap := weather_sim.get_snapshot()
		season = String(snap.get("season", "Spring"))
		w_state = String(snap.get("weather_state", "clear"))
		temp_dc = int(snap.get("ambient_temp_dc", 140))
	var is_freezing := (temp_dc < 0) or (season == "Winter" and (w_state in ["snow", "blizzard"]))
	return {
		"used_live_weather": used_live,
		"season": season,
		"weather_state": w_state,
		"ambient_temp_dc": temp_dc,
		"freezing_mortar_hazard": is_freezing,
	}


# ==============================================================================
# Slot Lifecycle (STRICTLY MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func register_slot(
	slot_id: int,
	display_name: String,
	culture_id: String = "imperial",
	start_coin_cp: int = 2500,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Master Mason %d" % slot_id
	var pid := person_id if person_id != 0 else (74000 + slot_id)
	var bmark := "MAQ-%s-%02d" % [BANKER_MARK_GLYPHS[posmod(slot_id + 1, BANKER_MARK_GLYPHS.size())], slot_id + 1]

	slots[slot_id] = {
		"slot_id": slot_id,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": culture_id,
		"start_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"endowed_cp": 0,
		"cathedral_ids": [],
		"banker_mark_code": bmark,
		"guild_mason_rank": 0,
		"blocks_quarried": 0,
		"blocks_laid": 0,
		"frost_spalls_suffered": 0,
		"winter_caps_applied": 0,
		"vault_collapses": 0,
		"casualties_total": 0,
		"rose_windows_installed": 0,
		"bourdon_bells_installed": 0,
		"wonders_consecrated": 0,
		"charter_item_ids": [],
		"wonder_prestige_bp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "state": get_slot_state(slot_id)}


func has_slot(slot_id: int) -> bool:
	return is_valid_slot(slot_id) and slots.has(slot_id)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func get_cathedral(cathedral_id: int) -> Dictionary:
	if not cathedrals.has(cathedral_id):
		return {}
	return (cathedrals[cathedral_id] as Dictionary).duplicate(true)


func list_cathedral_ids() -> Array[int]:
	var out: Array[int] = []
	for cid: int in cathedral_order:
		if cathedrals.has(cid):
			out.append(cid)
	return out


func get_quarry(quarry_id: int) -> Dictionary:
	if not quarries.has(quarry_id):
		return {}
	return (quarries[quarry_id] as Dictionary).duplicate(true)


func get_spire_race_leaderboard() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for cid: int in cathedral_order:
		if not cathedrals.has(cid):
			continue
		var c: Dictionary = cathedrals[cid]
		rows.append({
			"cathedral_id": cid,
			"cathedral_name": String(c["cathedral_name"]),
			"settlement_name": String(c["settlement_name"]),
			"owner_slot": int(c["owner_slot"]),
			"stage": String(c["stage"]),
			"height_cm": int(c["height_cm"]),
			"safety_margin_bp": int(c["safety_margin_bp"]),
			"wonder_prestige_bp": int(c["wonder_prestige_bp"]),
			"consecrated": bool(c["consecrated"]),
			"collapse_count": int(c["collapse_count"]),
			"frost_spall_count": int(c["frost_spall_count"]),
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["consecrated"]) != bool(b["consecrated"]):
			return bool(a["consecrated"])
		if int(a["height_cm"]) != int(b["height_cm"]):
			return int(a["height_cm"]) > int(b["height_cm"])
		if int(a["wonder_prestige_bp"]) != int(b["wonder_prestige_bp"]):
			return int(a["wonder_prestige_bp"]) > int(b["wonder_prestige_bp"])
		return int(a["cathedral_id"]) < int(b["cathedral_id"])
	)
	return rows


## Audits exact global copper conservation across all player slots, cathedral fabric treasuries,
## patron grants, mason lodge wages, vendor material sinks & consecration alms (`total_drift_cp == 0`!).
func audit_copper_accounting() -> Dictionary:
	var sum_start := 0
	var sum_slot_coin := 0
	for sl_id: int in _sorted_int_keys(slots):
		var s: Dictionary = slots[sl_id]
		sum_start += int(s["start_coin_cp"])
		sum_slot_coin += int(s["coin_cp"])
	var sum_fabric := 0
	for cid: int in _sorted_int_keys(cathedrals):
		sum_fabric += int((cathedrals[cid] as Dictionary)["fabric_treasury_cp"])

	var expected_total := sum_start + total_patron_grants_cp
	var actual_total := sum_slot_coin + sum_fabric + total_wages_paid_cp + total_materials_sink_cp + total_consecration_alms_cp
	var drift := actual_total - expected_total
	return {
		"ok": drift == 0,
		"total_drift_cp": drift,
		"expected_total_cp": expected_total,
		"actual_total_cp": actual_total,
		"slot_coin_cp": sum_slot_coin,
		"fabric_treasury_cp": sum_fabric,
		"patron_grants_cp": total_patron_grants_cp,
		"wages_paid_cp": total_wages_paid_cp,
		"materials_sink_cp": total_materials_sink_cp,
		"consecration_alms_cp": total_consecration_alms_cp,
	}


# ==============================================================================
# CommandOps Dispatch (Slot-Scoped Authoritative Entry)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot"}

	var res: Dictionary
	match op:
		&"cathedral_charter_project":
			res = _cmd_charter_project(slot_id, args)
		&"cathedral_quarry_ashlar":
			res = _cmd_quarry_ashlar(slot_id, args)
		&"cathedral_advance_masonry":
			res = _cmd_advance_masonry(slot_id, args)
		&"cathedral_install_craftwork":
			res = _cmd_install_craftwork(slot_id, args)
		&"cathedral_consecrate_wonder":
			res = _cmd_consecrate_wonder(slot_id, args)
		_:
			return {"ok": false, "error": "unknown_cathedral_command:%s" % String(op)}

	if slots.has(slot_id):
		var st: Dictionary = slots[slot_id]
		st["command_seq"] = int(st["command_seq"]) + 1
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"slot_id": slot_id,
		"op": String(op),
		"cathedral_id": int(args.get("cathedral_id", 0)),
		"ok": bool(res.get("ok", false)),
		"error": String(res.get("error", "")),
	})
	return res


# ==============================================================================
# Command 1: Charter Mason Lodge & Bishopric Indulgence / Patron Funding
# ==============================================================================

func _cmd_charter_project(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["cathedral_id"])
	var action := String(args["action"]).strip_edges().to_lower()
	if not cathedrals.has(cid):
		return {"ok": false, "error": "unknown_cathedral_id"}

	var cath: Dictionary = cathedrals[cid]
	var sl: Dictionary = slots[slot_id]

	match action:
		"charter_lodge":
			var cur_owner := int(cath["owner_slot"])
			if cur_owner >= 0 and cur_owner != slot_id:
				return {"ok": false, "error": "cathedral_owned_by_rival_slot"}
			if int(sl["coin_cp"]) < CHARTER_LODGE_FEE_CP:
				return {"ok": false, "error": "insufficient_coin_cp"}

			# Exact 0-drift copper transfer: Slot -> Cathedral Fabric Treasury
			sl["coin_cp"] = int(sl["coin_cp"]) - CHARTER_LODGE_FEE_CP
			sl["endowed_cp"] = int(sl["endowed_cp"]) + CHARTER_LODGE_FEE_CP
			cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) + CHARTER_LODGE_FEE_CP
			_sync_ledger_coin_delta(slot_id, -CHARTER_LODGE_FEE_CP)

			cath["owner_slot"] = slot_id
			cath["npc_rival"] = false
			if not (cid in (sl["cathedral_ids"] as Array)):
				(sl["cathedral_ids"] as Array).append(cid)

			# Sync Freemason Lodge Banker-Mark from live CraftGuildSim ("masons" guild)!
			var guild_linked := false
			var mason_rank := 0
			if guild_sim != null:
				var mgid := guild_sim.get_guild_id_by_slug("masons")
				if mgid != 0:
					guild_linked = true
					mason_rank = guild_sim.get_rank(slot_id, mgid)
					var gdict := guild_sim.get_guild(mgid)
					var pref := String(gdict.get("hallmark_prefix", "MAQ"))
					var glyph: String = BANKER_MARK_GLYPHS[posmod(slot_id + int(cath["settlement_id"]), BANKER_MARK_GLYPHS.size())]
					sl["banker_mark_code"] = "%s-%s-S%d" % [pref, glyph, slot_id]
					sl["guild_mason_rank"] = mason_rank
			cath["banker_mark_code"] = String(sl["banker_mark_code"])
			cath["guild_mason_linked"] = guild_linked

			current_tick += 120
			@warning_ignore("integer_division")
			current_day = maxi(1, current_tick / TICKS_PER_DAY)

			return {
				"ok": true,
				"action": "charter_lodge",
				"cathedral_id": cid,
				"cathedral_name": String(cath["cathedral_name"]),
				"banker_mark_code": String(cath["banker_mark_code"]),
				"guild_mason_linked": guild_linked,
				"guild_mason_rank": mason_rank,
				"fabric_treasury_cp": int(cath["fabric_treasury_cp"]),
			}

		"raise_indulgences":
			if int(cath["owner_slot"]) != slot_id:
				return {"ok": false, "error": "not_cathedral_master_mason"}
			@warning_ignore("integer_division")
			var pop_bonus := clampi(int(cath["population"]) / 4, 150, 950)
			var grant_cp := BASE_INDULGENCE_GRANT_CP + pop_bonus
			cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) + grant_cp
			cath["patron_grants_cp"] = int(cath["patron_grants_cp"]) + grant_cp
			total_patron_grants_cp += grant_cp
			current_tick += 360
			@warning_ignore("integer_division")
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			return {
				"ok": true,
				"action": "raise_indulgences",
				"cathedral_id": cid,
				"grant_cp": grant_cp,
				"bishop_patron": String(cath["bishop_patron"]),
				"fabric_treasury_cp": int(cath["fabric_treasury_cp"]),
			}

		"endow_fabric":
			if int(cath["owner_slot"]) != slot_id:
				return {"ok": false, "error": "not_cathedral_master_mason"}
			var amt := int(args.get("amount_cp", 300))
			if amt <= 0:
				return {"ok": false, "error": "invalid_endow_amount"}
			if int(sl["coin_cp"]) < amt:
				return {"ok": false, "error": "insufficient_coin_cp"}
			sl["coin_cp"] = int(sl["coin_cp"]) - amt
			sl["endowed_cp"] = int(sl["endowed_cp"]) + amt
			cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) + amt
			_sync_ledger_coin_delta(slot_id, -amt)
			return {
				"ok": true,
				"action": "endow_fabric",
				"cathedral_id": cid,
				"amount_cp": amt,
				"fabric_treasury_cp": int(cath["fabric_treasury_cp"]),
			}

		_:
			return {"ok": false, "error": "unknown_charter_action:%s" % action}


# ==============================================================================
# Command 2: Quarry & Dress Ashlar Limestone Blocks (Banker-Marked!)
# ==============================================================================

func _cmd_quarry_ashlar(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["cathedral_id"])
	var blocks := int(args["blocks_requested"])
	if not cathedrals.has(cid):
		return {"ok": false, "error": "unknown_cathedral_id"}
	if blocks <= 0 or blocks > 400:
		return {"ok": false, "error": "invalid_blocks_requested"}

	var cath: Dictionary = cathedrals[cid]
	if int(cath["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_cathedral_master_mason"}
	var qid := int(cath["quarry_id"])
	var q: Dictionary = quarries[qid]
	if int(q["reserves_blocks"]) < blocks:
		return {"ok": false, "error": "quarry_reserves_exhausted"}

	var sl: Dictionary = slots[slot_id]
	var unit_wage := GUILD_ASHLAR_WAGE_CP_PER_BLOCK if bool(cath["guild_mason_linked"]) else ASHLAR_WAGE_CP_PER_BLOCK
	var wage_cp := blocks * unit_wage
	if int(cath["fabric_treasury_cp"]) < wage_cp:
		return {"ok": false, "error": "insufficient_fabric_treasury", "required_cp": wage_cp, "have_cp": int(cath["fabric_treasury_cp"])}

	# Exact 0-drift copper wage payment: Fabric Treasury -> Lodge Wages Paid
	cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) - wage_cp
	cath["wages_paid_cp"] = int(cath["wages_paid_cp"]) + wage_cp
	total_wages_paid_cp += wage_cp

	q["reserves_blocks"] = int(q["reserves_blocks"]) - blocks
	q["extracted_blocks"] = int(q["extracted_blocks"]) + blocks
	cath["ashlar_stock"] = int(cath["ashlar_stock"]) + blocks
	sl["blocks_quarried"] = int(sl["blocks_quarried"]) + blocks

	current_tick += 240
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	return {
		"ok": true,
		"cathedral_id": cid,
		"quarry_id": qid,
		"quarry_name": String(q["quarry_name"]),
		"blocks_quarried": blocks,
		"banker_mark_code": String(cath["banker_mark_code"]),
		"wage_cp": wage_cp,
		"unit_wage_cp": unit_wage,
		"ashlar_stock": int(cath["ashlar_stock"]),
		"quarry_reserves_remaining": int(q["reserves_blocks"]),
		"fabric_treasury_cp": int(cath["fabric_treasury_cp"]),
	}


# ==============================================================================
# Command 3: 5-Stage Masonry, Winter Frost Guard & Flying-Buttress Vault Centering
# ==============================================================================

func _cmd_advance_masonry(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["cathedral_id"])
	var target_stage := String(args["target_stage"]).strip_edges().to_upper()
	var action := String(args["action"]).strip_edges().to_lower()

	if not cathedrals.has(cid):
		return {"ok": false, "error": "unknown_cathedral_id"}
	if not STAGE_SPECS.has(target_stage) or target_stage == STAGE_CONSECRATED_WONDER:
		return {"ok": false, "error": "invalid_masonry_stage:%s" % target_stage}

	var cath: Dictionary = cathedrals[cid]
	if int(cath["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_cathedral_master_mason"}
	var sl: Dictionary = slots[slot_id]
	var spec: Dictionary = STAGE_SPECS[target_stage]
	var req_prereq := int(spec["prereq_index"])
	var cur_idx := int(cath["stage_index"])

	# STRICT 5-Stage Prerequisite Enforcement (`stage_prereq_missing`)!
	if cur_idx < req_prereq:
		return {
			"ok": false,
			"error": "stage_prereq_missing",
			"current_stage": String(cath["stage"]),
			"current_stage_index": cur_idx,
			"target_stage": target_stage,
			"required_prereq_stage": STAGE_ORDER[req_prereq],
		}

	# Action A: Winter Straw-Thatch Frost Capping (protects wet lime mortar with 0 damage!)
	if action == "cap_winter_straw":
		if not bool(cath["winter_straw_capped"]):
			if int(cath["fabric_treasury_cp"]) < WINTER_STRAW_CAP_COST_CP:
				return {"ok": false, "error": "insufficient_fabric_treasury"}
			cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) - WINTER_STRAW_CAP_COST_CP
			cath["materials_spent_cp"] = int(cath["materials_spent_cp"]) + WINTER_STRAW_CAP_COST_CP
			total_materials_sink_cp += WINTER_STRAW_CAP_COST_CP
			cath["winter_straw_capped"] = true
			sl["winter_caps_applied"] = int(sl["winter_caps_applied"]) + 1
		current_tick += 120
		return {
			"ok": true,
			"action": "cap_winter_straw",
			"cathedral_id": cid,
			"winter_straw_capped": true,
			"wall_stability_bp": int(cath["wall_stability_bp"]),
			"frost_spalling": false,
			"cost_cp": WINTER_STRAW_CAP_COST_CP,
		}

	if action == "uncap_winter_straw":
		cath["winter_straw_capped"] = false
		return {
			"ok": true,
			"action": "uncap_winter_straw",
			"cathedral_id": cid,
			"winter_straw_capped": false,
		}

	# Action B: Construct Exterior Limestone Flying Buttresses & Heavy Carved Pinnacles!
	if action == "build_buttresses":
		var add_pairs := maxi(0, int(args.get("buttress_pairs", 4)))
		var add_pinns := maxi(0, int(args.get("pinnacle_count", 8)))
		var new_pairs := mini(MAX_BUTTRESS_PAIRS, int(cath["buttress_pairs"]) + add_pairs)
		var new_pinns := mini(MAX_PINNACLES, int(cath["pinnacle_count"]) + add_pinns)
		var actual_pairs := new_pairs - int(cath["buttress_pairs"])
		var actual_pinns := new_pinns - int(cath["pinnacle_count"])
		var ashlar_need := actual_pairs * BUTTRESS_PAIR_ASHLAR + actual_pinns * PINNACLE_ASHLAR
		var wage_need := actual_pairs * BUTTRESS_PAIR_WAGE_CP + actual_pinns * PINNACLE_WAGE_CP
		if int(cath["ashlar_stock"]) < ashlar_need:
			return {"ok": false, "error": "insufficient_ashlar_stock", "required": ashlar_need, "have": int(cath["ashlar_stock"])}
		if int(cath["fabric_treasury_cp"]) < wage_need:
			return {"ok": false, "error": "insufficient_fabric_treasury", "required_cp": wage_need}

		cath["ashlar_stock"] = int(cath["ashlar_stock"]) - ashlar_need
		cath["ashlar_laid_total"] = int(cath["ashlar_laid_total"]) + ashlar_need
		sl["blocks_laid"] = int(sl["blocks_laid"]) + ashlar_need
		cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) - wage_need
		cath["wages_paid_cp"] = int(cath["wages_paid_cp"]) + wage_need
		total_wages_paid_cp += wage_need

		cath["buttress_pairs"] = new_pairs
		cath["pinnacle_count"] = new_pinns
		var ph := _refresh_cathedral_physics(cath)
		current_tick += 480
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)

		return {
			"ok": true,
			"action": "build_buttresses",
			"cathedral_id": cid,
			"buttress_pairs": new_pairs,
			"pinnacle_count": new_pinns,
			"ashlar_used": ashlar_need,
			"wage_cp": wage_need,
			"thrust_kn_bp": int(ph["thrust_kn_bp"]),
			"capacity_kn_bp": int(ph["capacity_kn_bp"]),
			"safety_margin_bp": int(ph["safety_margin_bp"]),
			"physics": ph,
		}

	# Action C: Lay Ashlar Courses & Erect Wooden Vault Centering (with Live Winter Lime-Mortar Frost Guard!)
	if action == "lay_courses":
		var winfo := evaluate_mortar_weather()
		var capped := bool(cath["winter_straw_capped"]) or bool(args.get("winter_straw_cap", false))
		if bool(winfo["freezing_mortar_hazard"]):
			if capped:
				# Proper Winter Straw-Thatch Capping: wet mortar pauses cleanly with ZERO frost damage!
				if not bool(cath["winter_straw_capped"]):
					if int(cath["fabric_treasury_cp"]) >= WINTER_STRAW_CAP_COST_CP:
						cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) - WINTER_STRAW_CAP_COST_CP
						cath["materials_spent_cp"] = int(cath["materials_spent_cp"]) + WINTER_STRAW_CAP_COST_CP
						total_materials_sink_cp += WINTER_STRAW_CAP_COST_CP
					cath["winter_straw_capped"] = true
					sl["winter_caps_applied"] = int(sl["winter_caps_applied"]) + 1
				current_tick += 240
				return {
					"ok": true,
					"action": "lay_courses",
					"cathedral_id": cid,
					"paused_for_frost": true,
					"winter_straw_capped": true,
					"frost_spalling": false,
					"wall_stability_delta_bp": 0,
					"wall_stability_bp": int(cath["wall_stability_bp"]),
					"weather": winfo,
				}
			else:
				# Uncapped Wet Lime Mortar laid in sub-zero winter frost -> MORTAR FROST SPALLING (-2200 bp)!
				var prev_stab := int(cath["wall_stability_bp"])
				var new_stab := maxi(1000, prev_stab - FROST_SPALL_STABILITY_LOSS_BP)
				var actual_loss := prev_stab - new_stab
				cath["wall_stability_bp"] = new_stab
				cath["frost_spall_count"] = int(cath["frost_spall_count"]) + 1
				sl["frost_spalls_suffered"] = int(sl["frost_spalls_suffered"]) + 1
				var ph_f := _refresh_cathedral_physics(cath)

				var msg := "MORTAR FROST SPALLING at %s! Wet lime mortar laid at %d.%dC without winter straw-thatch caps -> wall stability -%d bp (now %d bp)." % [
					String(cath["cathedral_name"]),
					int(winfo["ambient_temp_dc"]) / 10,
					absi(int(winfo["ambient_temp_dc"]) % 10),
					actual_loss,
					new_stab,
				]
				_record_hazard(slot_id, cid, "mortar_frost_spalling", -actual_loss, msg)
				_emit_notice_event(slot_id, "ThreatEscalated", int(cath["settlement_id"]), msg, true)
				_emit_notice_deed(slot_id, "BuildingDamaged", int(cath["settlement_id"]), msg)
				current_tick += 240
				return {
					"ok": false,
					"error": "mortar_frost_spalling",
					"hazard": "mortar_frost_spalling",
					"cathedral_id": cid,
					"frost_spalling": true,
					"wall_stability_delta_bp": -actual_loss,
					"wall_stability_bp": new_stab,
					"weather": winfo,
					"physics": ph_f,
				}

		# Non-freezing season: lay dressed ashlar courses & erect curved timber vault centering!
		var ashlar_need := int(spec["ashlar_required"])
		var wage_cp := int(spec["wage_cp"])
		var timber_cp := int(spec["timber_cp"])
		var total_cost := wage_cp + timber_cp
		if int(cath["ashlar_stock"]) < ashlar_need:
			return {"ok": false, "error": "insufficient_ashlar_stock", "required": ashlar_need, "have": int(cath["ashlar_stock"])}
		if int(cath["fabric_treasury_cp"]) < total_cost:
			return {"ok": false, "error": "insufficient_fabric_treasury", "required_cp": total_cost, "have_cp": int(cath["fabric_treasury_cp"])}

		cath["ashlar_stock"] = int(cath["ashlar_stock"]) - ashlar_need
		cath["ashlar_laid_total"] = int(cath["ashlar_laid_total"]) + ashlar_need
		sl["blocks_laid"] = int(sl["blocks_laid"]) + ashlar_need
		cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) - total_cost
		cath["wages_paid_cp"] = int(cath["wages_paid_cp"]) + wage_cp
		cath["materials_spent_cp"] = int(cath["materials_spent_cp"]) + timber_cp
		total_wages_paid_cp += wage_cp
		total_materials_sink_cp += timber_cp

		var tgt_h := int(args.get("target_height_cm", int(spec["target_height_cm"])))
		tgt_h = clampi(tgt_h, int(spec["target_height_cm"]), 5800)
		cath["height_cm"] = maxi(int(cath["height_cm"]), tgt_h)
		cath["stage_progress_bp"] = BPS_SCALE
		var req_center := bool(spec["requires_centering"])
		cath["centering_erected"] = req_center
		cath["centering_struck"] = not req_center

		if not req_center:
			# Foundations need no vault centering — complete immediately!
			cath["stage"] = target_stage
			cath["stage_index"] = maxi(cur_idx, int(spec["index"]))
			cath["wonder_prestige_bp"] = int(cath["wonder_prestige_bp"]) + int(spec["prestige_bp"])
			sl["wonder_prestige_bp"] = int(sl["wonder_prestige_bp"]) + int(spec["prestige_bp"])

		var ph_l := _refresh_cathedral_physics(cath)
		current_tick += 720
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)

		return {
			"ok": true,
			"action": "lay_courses",
			"cathedral_id": cid,
			"target_stage": target_stage,
			"stage": String(cath["stage"]),
			"stage_index": int(cath["stage_index"]),
			"height_cm": int(cath["height_cm"]),
			"centering_erected": bool(cath["centering_erected"]),
			"ashlar_used": ashlar_need,
			"wage_cp": wage_cp,
			"timber_cp": timber_cp,
			"frost_spalling": false,
			"physics": ph_l,
		}

	# Action D: Strike Wooden Vault Centering Rib Scaffolds -> Live Lateral-Thrust Physics Check!
	if action == "strike_centering":
		if not bool(cath["centering_erected"]):
			return {"ok": false, "error": "centering_not_erected"}

		var ph := _refresh_cathedral_physics(cath)
		var h_cm := int(cath["height_cm"])
		var thrust := int(ph["thrust_kn_bp"])
		var cap := int(ph["capacity_kn_bp"])
		var margin := int(ph["safety_margin_bp"])

		# CATASTROPHIC VAULT CENTERING COLLAPSE if High Gothic ribbed vault (> 28m) exceeds counter-thrust capacity!
		if (h_cm > HIGH_GOTHIC_THRESHOLD_CM and thrust > cap) or (thrust > cap):
			var cseq := next_collapse_seq
			next_collapse_seq += 1
			var collapse_id := _alloc_id64(COLLAPSE_REC_TAG, slot_id, cseq)
			var injured := 6 + maxi(0, (thrust - cap) / 4000)
			cath["stage_progress_bp"] = maxi(0, int(cath["stage_progress_bp"]) - COLLAPSE_PROGRESS_LOSS_BP)
			cath["wall_stability_bp"] = maxi(1000, int(cath["wall_stability_bp"]) - COLLAPSE_STABILITY_LOSS_BP)
			cath["height_cm"] = mini(h_cm, 2200)
			cath["centering_erected"] = false
			cath["centering_struck"] = false
			cath["collapse_count"] = int(cath["collapse_count"]) + 1
			cath["casualties_total"] = int(cath["casualties_total"]) + injured
			sl["vault_collapses"] = int(sl["vault_collapses"]) + 1
			sl["casualties_total"] = int(sl["casualties_total"]) + injured
			var ph_after := _refresh_cathedral_physics(cath)

			var c_msg := "VAULT CENTERING COLLAPSE at %s! Unbuttressed %dm vault lateral thrust (%d.%02d kN) overwhelmed wall capacity (%d.%02d kN, margin %d bp) — -%d bp progress, %d masons injured!" % [
				String(cath["cathedral_name"]),
				h_cm / 100,
				thrust / 100, thrust % 100,
				cap / 100, cap % 100,
				margin,
				COLLAPSE_PROGRESS_LOSS_BP,
				injured,
			]
			_record_hazard(slot_id, cid, "vault_centering_collapse", thrust - cap, c_msg)
			_emit_notice_event(slot_id, "ThreatEscalated", int(cath["settlement_id"]), c_msg, true)
			_emit_notice_deed(slot_id, "BuildingDamaged", int(cath["settlement_id"]), c_msg)

			current_tick += 360
			return {
				"ok": false,
				"error": "vault_centering_collapse",
				"hazard": "vault_centering_collapse",
				"collapse_id": collapse_id,
				"cathedral_id": cid,
				"collapsed": true,
				"progress_loss_bp": COLLAPSE_PROGRESS_LOSS_BP,
				"injured_masons": injured,
				"height_before_cm": h_cm,
				"height_after_cm": int(cath["height_cm"]),
				"thrust_kn_bp": thrust,
				"capacity_kn_bp": cap,
				"safety_margin_bp": margin,
				"physics_after": ph_after,
			}

		# Vault stands rock-solid! Complete stage and award architectural prestige!
		cath["centering_erected"] = false
		cath["centering_struck"] = true
		var new_idx := int(spec["index"])
		if new_idx > cur_idx:
			cath["stage"] = target_stage
			cath["stage_index"] = new_idx
			cath["wonder_prestige_bp"] = int(cath["wonder_prestige_bp"]) + int(spec["prestige_bp"])
			sl["wonder_prestige_bp"] = int(sl["wonder_prestige_bp"]) + int(spec["prestige_bp"])

		_emit_notice_deed(slot_id, "Build", int(cath["settlement_id"]),
			"Centering struck cleanly on %s (%s at %dm, safety margin %d bp)!" % [
				String(cath["cathedral_name"]), String(spec["label"]), h_cm / 100, margin
			])
		current_tick += 360
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)

		return {
			"ok": true,
			"action": "strike_centering",
			"cathedral_id": cid,
			"collapsed": false,
			"stage": String(cath["stage"]),
			"stage_index": int(cath["stage_index"]),
			"height_cm": h_cm,
			"thrust_kn_bp": thrust,
			"capacity_kn_bp": cap,
			"safety_margin_bp": margin,
			"physics": ph,
		}

	return {"ok": false, "error": "unknown_masonry_action:%s" % action}


# ==============================================================================
# Command 4: Cross-System Promoted $i64 Rose Window & Bourdon Bell Installation
# ==============================================================================

## Mints a `HorologyBellSim`-compatible promoted `$i64` Cathedral Bourdon Bell into `ItemLedger`
## (so cathedral belfry hoisting works cleanly with live promoted `$i64` ItemModel provenance).
func mint_compatible_bourdon_bell(
	slot_id: int,
	bell_name: String = "Great Bourdon 'Emmanuel' (4200 kg, F#2)",
	origin_settlement: String = "Highminster Foundry",
	weight_kg: float = 4200.0,
	strike_note: String = "F#2",
	p_ledger: ItemLedger = null
) -> Dictionary:
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	if eff_ledger == null or not eff_ledger.is_slot_active(slot_id):
		return {"ok": false, "error": "item_ledger_slot_inactive"}
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot"}

	var iid := _mint_promoted_cathedral_item(
		eff_ledger,
		slot_id,
		"cathedral_bourdon_bell",
		bell_name,
		{
			"craft_system": "horology_bell_sim",
			"alloy": "bell_bronze_78cu_22sn",
			"strike_note": strike_note,
			"mass_kg": int(round(weight_kg)),
			"quality": 236,
			"tags": ["horology", "bell", "bourdon", "cathedral", "bronze"],
			"uses": ["cathedral_belfry", "consecration_peal"],
			"doc": "Cast 78/22 bell-bronze Cathedral Bourdon Bell tuned to %s for crossing belfry hoisting." % strike_note,
			"value": 920.0,
		},
		"cathedral_bourdon_bell",
		origin_settlement,
		weight_kg,
		180.0
	)
	return {
		"ok": iid > RealmRng.MAX_JSON_SAFE_INT,
		"item_id": iid,
		"display_name": bell_name,
		"strike_note": strike_note,
		"promoted": true,
	}


static func _item_matches_craftwork(item: ItemModel, install_kind: String) -> bool:
	if item == null or not item.promoted:
		return false
	var bid := item.base_id.to_lower()
	var dname := item.display_name.to_lower()
	var tags: Array = []
	var uses: Array = []
	if item.craft_profile is Dictionary:
		if item.craft_profile.get("tags") is Array:
			tags = item.craft_profile["tags"]
		if item.craft_profile.get("uses") is Array:
			uses = item.craft_profile["uses"]
	var tag_str := ",".join(PackedStringArray(tags)).to_lower() + "," + ",".join(PackedStringArray(uses)).to_lower()

	if install_kind == "rose_window":
		return bid.contains("stained_glass") or bid.contains("rose") \
			or tag_str.contains("stained_glass") or tag_str.contains("cathedral_rose_window") \
			or dname.contains("stained-glass") or dname.contains("rose panel")
	if install_kind == "bourdon_bell":
		return bid.contains("bourdon") or bid.contains("bell") \
			or tag_str.contains("bourdon") or tag_str.contains("cathedral_belfry") \
			or dname.contains("bourdon") or dname.contains("bell")
	return false


func _cmd_install_craftwork(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["cathedral_id"])
	var kind := String(args["install_kind"]).strip_edges().to_lower()
	var iid := int(args["item_id"])

	if not cathedrals.has(cid):
		return {"ok": false, "error": "unknown_cathedral_id"}
	if not (kind in ["rose_window", "bourdon_bell"]):
		return {"ok": false, "error": "unknown_install_kind:%s" % kind}
	var cath: Dictionary = cathedrals[cid]
	if int(cath["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_cathedral_master_mason"}
	if int(cath["stage_index"]) < 3:
		return {"ok": false, "error": "stage_prereq_missing", "required_min_stage": STAGE_NAVE_FLYING_BUTTRESSES}
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return {"ok": false, "error": "item_ledger_unavailable"}
	if iid <= RealmRng.MAX_JSON_SAFE_INT:
		return {"ok": false, "error": "item_id_must_be_promoted_i64"}

	var item := item_ledger.get_item(slot_id, iid)
	if item == null:
		return {"ok": false, "error": "item_not_found_in_slot_ledger"}
	if not item.promoted:
		return {"ok": false, "error": "item_not_promoted"}
	if not _item_matches_craftwork(item, kind):
		return {"ok": false, "error": "item_kind_mismatch_for_%s" % kind}

	var sl: Dictionary = slots[slot_id]
	var prestige_add := 0
	if kind == "rose_window":
		if bool(cath["rose_window_installed"]):
			return {"ok": false, "error": "rose_window_already_installed"}
		cath["rose_window_installed"] = true
		cath["rose_window_item_id"] = iid
		cath["rose_window_label"] = item.display_name
		sl["rose_windows_installed"] = int(sl["rose_windows_installed"]) + 1
		prestige_add = ROSE_WINDOW_PRESTIGE_BP
	else:
		if bool(cath["bourdon_bell_installed"]):
			return {"ok": false, "error": "bourdon_bell_already_installed"}
		cath["bourdon_bell_installed"] = true
		cath["bourdon_bell_item_id"] = iid
		cath["bourdon_bell_label"] = item.display_name
		sl["bourdon_bells_installed"] = int(sl["bourdon_bells_installed"]) + 1
		prestige_add = BOURDON_BELL_PRESTIGE_BP

	cath["craftwork_prestige_bp"] = int(cath["craftwork_prestige_bp"]) + prestige_add
	cath["wonder_prestige_bp"] = int(cath["wonder_prestige_bp"]) + prestige_add
	sl["wonder_prestige_bp"] = int(sl["wonder_prestige_bp"]) + prestige_add

	item.record_event("promoted", current_tick, current_year, int(sl["person_id"]), String(sl["display_name"]),
		String(cath["settlement_name"]), "Installed into %s (%s, +%d bp Wonder Prestige)" % [
			String(cath["cathedral_name"]), kind, prestige_add
		])

	var iseq := next_install_seq
	next_install_seq += 1
	var install_id := _alloc_id64(INSTALL_REC_TAG, slot_id, iseq)
	var irec := {
		"install_id": install_id,
		"cathedral_id": cid,
		"slot_id": slot_id,
		"install_kind": kind,
		"item_id": iid,
		"item_name": item.display_name,
		"prestige_bp": prestige_add,
		"tick": current_tick,
		"year": current_year,
	}
	installations[install_id] = irec

	_emit_notice_event(slot_id, "Crafted", int(cath["settlement_id"]),
		"Installed %s into %s (+%d bp Wonder Prestige; Craftwork total +%d bp)!" % [
			item.display_name, String(cath["cathedral_name"]), prestige_add, int(cath["craftwork_prestige_bp"])
		], false)
	current_tick += 240

	return {
		"ok": true,
		"install_id": install_id,
		"cathedral_id": cid,
		"install_kind": kind,
		"item_id": iid,
		"item_name": item.display_name,
		"prestige_added_bp": prestige_add,
		"craftwork_prestige_bp": int(cath["craftwork_prestige_bp"]),
		"wonder_prestige_bp": int(cath["wonder_prestige_bp"]),
		"both_installed": bool(cath["rose_window_installed"]) and bool(cath["bourdon_bell_installed"]),
	}


# ==============================================================================
# Command 5: Grand Bishopric Consecration Te Deum & Master Mason Charter ($i64)
# ==============================================================================

func _cmd_consecrate_wonder(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["cathedral_id"])
	if not cathedrals.has(cid):
		return {"ok": false, "error": "unknown_cathedral_id"}
	var cath: Dictionary = cathedrals[cid]
	if int(cath["owner_slot"]) != slot_id:
		return {"ok": false, "error": "not_cathedral_master_mason"}
	if bool(cath["consecrated"]):
		return {"ok": false, "error": "already_consecrated"}
	if int(cath["stage_index"]) < 4:
		return {
			"ok": false,
			"error": "stage_prereq_missing",
			"current_stage": String(cath["stage"]),
			"required_prereq_stage": STAGE_CROSSING_SPIRE,
		}

	var ph := _refresh_cathedral_physics(cath)
	if int(cath["height_cm"]) < TARGET_WONDER_MIN_HEIGHT_CM or int(ph["safety_margin_bp"]) < SAFE_SPIRE_MARGIN_BP:
		return {
			"ok": false,
			"error": "spire_not_structurally_certified",
			"height_cm": int(cath["height_cm"]),
			"safety_margin_bp": int(ph["safety_margin_bp"]),
			"required_margin_bp": SAFE_SPIRE_MARGIN_BP,
		}

	var sl: Dictionary = slots[slot_id]
	var alms_cp := mini(CONSECRATION_ALMS_CP, int(cath["fabric_treasury_cp"]))
	cath["fabric_treasury_cp"] = int(cath["fabric_treasury_cp"]) - alms_cp
	total_consecration_alms_cp += alms_cp

	cath["stage"] = STAGE_CONSECRATED_WONDER
	cath["stage_index"] = 5
	cath["consecrated"] = true
	cath["consecration_year"] = current_year
	cath["pilgrimage_boost_bp"] = CONSECRATION_PILGRIM_MULT_BP
	var consec_prestige := int((STAGE_SPECS[STAGE_CONSECRATED_WONDER] as Dictionary)["prestige_bp"])
	cath["wonder_prestige_bp"] = int(cath["wonder_prestige_bp"]) + consec_prestige
	sl["wonder_prestige_bp"] = int(sl["wonder_prestige_bp"]) + consec_prestige
	sl["wonders_consecrated"] = int(sl["wonders_consecrated"]) + 1

	# Mint promoted `$i64` Master Mason's Lodge Charter into `ItemLedger`!
	var charter_name := "Master Mason's Lodge Charter — %s (%dm Spire)" % [
		String(cath["cathedral_name"]), int(cath["height_cm"]) / 100
	]
	var charter_item_id := 0
	if item_ledger != null and item_ledger.is_slot_active(slot_id):
		charter_item_id = _mint_promoted_cathedral_item(
			item_ledger,
			slot_id,
			"master_masons_lodge_charter",
			charter_name,
			{
				"cathedral_id_hex": RealmRng.to_hex64(cid),
				"cathedral_name": String(cath["cathedral_name"]),
				"spire_height_cm": int(cath["height_cm"]),
				"safety_margin_bp": int(ph["safety_margin_bp"]),
				"banker_mark_code": String(cath["banker_mark_code"]),
				"rose_window_item_hex": RealmRng.to_hex64(int(cath["rose_window_item_id"])),
				"bourdon_bell_item_hex": RealmRng.to_hex64(int(cath["bourdon_bell_item_id"])),
				"wonder_prestige_bp": int(cath["wonder_prestige_bp"]),
				"quality": 248,
				"tags": ["cathedral", "mason_lodge", "charter", "wonder", "consecrated"],
				"uses": ["guild_master_seal", "civic_wonder_deed"],
				"doc": "Bishopric Wax-Sealed Master Mason's Lodge Charter commemorating the Consecrated %dm Cathedral Wonder of %s." % [
					int(cath["height_cm"]) / 100, String(cath["settlement_name"])
				],
				"value": 2400.0,
			},
			"master_masons_lodge_charter",
			String(cath["settlement_name"]),
			0.8,
			1.2
		)
	else:
		var ch_seq := next_charter_seq
		next_charter_seq += 1
		charter_item_id = _alloc_id64(CHARTER_REC_TAG, slot_id, ch_seq)

	cath["charter_item_id"] = charter_item_id
	(sl["charter_item_ids"] as Array).append(charter_item_id)
	var crec_seq := next_charter_seq
	next_charter_seq += 1
	var charter_rec_id := _alloc_id64(CHARTER_REC_TAG, slot_id, crec_seq + 50)
	charters[charter_rec_id] = {
		"charter_rec_id": charter_rec_id,
		"charter_item_id": charter_item_id,
		"cathedral_id": cid,
		"slot_id": slot_id,
		"display_name": charter_name,
		"spire_height_cm": int(cath["height_cm"]),
		"wonder_prestige_bp": int(cath["wonder_prestige_bp"]),
		"consecration_year": current_year,
	}

	# Live MonasticAbbeySim Bridge: Double (2x) Regional Pilgrims & Raise Bishopric Piety!
	var abbey_linked := false
	var linked_abbey_id := 0
	var pilgrims_before := 0
	var pilgrims_after := 0
	if abbey_sim != null:
		var akeys := _sorted_int_keys(abbey_sim.abbeys)
		var chosen_aid := 0
		for aid: int in akeys:
			var ab: Dictionary = abbey_sim.abbeys[aid]
			if int(ab.get("settlement_id", 0)) == int(cath["settlement_id"]):
				chosen_aid = aid
				break
		if chosen_aid == 0 and not akeys.is_empty():
			chosen_aid = akeys[0]
		if chosen_aid != 0:
			var ab: Dictionary = abbey_sim.abbeys[chosen_aid]
			pilgrims_before = int(ab.get("pilgrim_daily_base", 16))
			pilgrims_after = pilgrims_before * 2
			ab["pilgrim_daily_base"] = pilgrims_after
			ab["piety_bp"] = mini(BPS_SCALE, int(ab.get("piety_bp", 6000)) + 1500)
			linked_abbey_id = chosen_aid
			abbey_linked = true
			cath["linked_abbey_id"] = linked_abbey_id

	# NoticeFeed Grand Consecration Te Deum & Realm Wonder Proclamation!
	var proc_text := "GRAND CONSECRATION TE DEUM! %s (%dm High Gothic Spire, %d bp Wonder Prestige) consecrated by %s — Realm Wonder Proclaimed & regional pilgrims DOUBLED (2x)!" % [
		String(cath["cathedral_name"]),
		int(cath["height_cm"]) / 100,
		int(cath["wonder_prestige_bp"]),
		String(cath["bishop_patron"]),
	]
	var r_deed := _emit_notice_deed(slot_id, "Consecrate", int(cath["settlement_id"]), proc_text)
	var r_feast := _emit_notice_event(slot_id, "Feast", int(cath["settlement_id"]), proc_text, false)
	var r_era := _emit_notice_event(slot_id, "EraBegan", int(cath["settlement_id"]), proc_text, false)
	var r_toast := _emit_notice_event(slot_id, "TechniqueLearned", int(cath["settlement_id"]), proc_text, true)

	consecration_log.append({
		"seq": consecration_log.size() + 1,
		"cathedral_id": cid,
		"cathedral_name": String(cath["cathedral_name"]),
		"slot_id": slot_id,
		"spire_height_cm": int(cath["height_cm"]),
		"wonder_prestige_bp": int(cath["wonder_prestige_bp"]),
		"charter_item_id": charter_item_id,
		"abbey_linked": abbey_linked,
		"pilgrims_before": pilgrims_before,
		"pilgrims_after": pilgrims_after,
		"year": current_year,
		"tick": current_tick,
	})

	current_tick += 720
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	return {
		"ok": true,
		"event_code": "grand_consecration_te_deum",
		"cathedral_id": cid,
		"cathedral_name": String(cath["cathedral_name"]),
		"stage": STAGE_CONSECRATED_WONDER,
		"spire_height_cm": int(cath["height_cm"]),
		"safety_margin_bp": int(ph["safety_margin_bp"]),
		"wonder_prestige_bp": int(cath["wonder_prestige_bp"]),
		"charter_item_id": charter_item_id,
		"charter_name": charter_name,
		"abbey_linked": abbey_linked,
		"linked_abbey_id": linked_abbey_id,
		"pilgrims_before": pilgrims_before,
		"pilgrims_after": pilgrims_after,
		"pilgrimage_boost_bp": CONSECRATION_PILGRIM_MULT_BP,
		"alms_cp": alms_cp,
		"notices": {"deed": r_deed, "feast": r_feast, "era": r_era, "toast": r_toast},
	}


# ==============================================================================
# Internal ItemLedger, NoticeFeed & Hazard Helpers
# ==============================================================================

func _mint_promoted_cathedral_item(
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
		"maker_name": String(sl["display_name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": weight_kg,
		"volume_l": volume_l,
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
		"event_id": (0x7A << 56) | _notice_seq,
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
		"event_id": (0x7B << 56) | _notice_seq,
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


func _record_hazard(slot_id: int, cathedral_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"slot_id": slot_id,
		"cathedral_id": cathedral_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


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

	var caths_out: Array = []
	for cid: int in _sorted_int_keys(cathedrals):
		caths_out.append((cathedrals[cid] as Dictionary).duplicate(true))

	var quarries_out: Array = []
	for qid: int in _sorted_int_keys(quarries):
		quarries_out.append((quarries[qid] as Dictionary).duplicate(true))

	var installs_out: Array = []
	for iid: int in _sorted_int_keys(installations):
		installs_out.append((installations[iid] as Dictionary).duplicate(true))

	var charters_out: Array = []
	for chid: int in _sorted_int_keys(charters):
		charters_out.append((charters[chid] as Dictionary).duplicate(true))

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
		"next_cathedral_seq": next_cathedral_seq,
		"next_quarry_seq": next_quarry_seq,
		"next_charter_seq": next_charter_seq,
		"next_install_seq": next_install_seq,
		"next_collapse_seq": next_collapse_seq,
		"notice_seq": _notice_seq,
		"total_patron_grants_cp": total_patron_grants_cp,
		"total_wages_paid_cp": total_wages_paid_cp,
		"total_materials_sink_cp": total_materials_sink_cp,
		"total_consecration_alms_cp": total_consecration_alms_cp,
		"realms": realms_out,
		"cathedrals": caths_out,
		"cathedral_order": cathedral_order.duplicate(),
		"quarries": quarries_out,
		"slots": slots_out,
		"installations": installs_out,
		"charters": charters_out,
		"hazard_log": hazard_log.duplicate(true),
		"consecration_log": consecration_log.duplicate(true),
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
		return {"ok": false, "error": "invalid_cathedral_format"}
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

	if not (d.get("cathedrals") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_caths: Dictionary = {}
	for cv in (d["cathedrals"] as Array):
		if not (cv is Dictionary):
			return {"ok": false, "error": "invalid_cathedral_row"}
		var cd: Dictionary = (cv as Dictionary).duplicate(true)
		new_caths[int(cd["cathedral_id"])] = cd

	var new_order: Array[int] = []
	for ov in (d.get("cathedral_order", []) as Array):
		new_order.append(int(ov))

	var new_quarries: Dictionary = {}
	for qv in (d.get("quarries", []) as Array):
		if qv is Dictionary:
			var qd: Dictionary = (qv as Dictionary).duplicate(true)
			new_quarries[int(qd["quarry_id"])] = qd

	var new_installs: Dictionary = {}
	for iv in (d.get("installations", []) as Array):
		if iv is Dictionary:
			var idd: Dictionary = (iv as Dictionary).duplicate(true)
			new_installs[int(idd["install_id"])] = idd

	var new_charters: Dictionary = {}
	for chv in (d.get("charters", []) as Array):
		if chv is Dictionary:
			var chd: Dictionary = (chv as Dictionary).duplicate(true)
			new_charters[int(chd["charter_rec_id"])] = chd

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
	current_year = maxi(1, int(d.get("current_year", 112)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_cathedral_seq = maxi(1, int(d.get("next_cathedral_seq", 1)))
	next_quarry_seq = maxi(1, int(d.get("next_quarry_seq", 1)))
	next_charter_seq = maxi(1, int(d.get("next_charter_seq", 1)))
	next_install_seq = maxi(1, int(d.get("next_install_seq", 1)))
	next_collapse_seq = maxi(1, int(d.get("next_collapse_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_patron_grants_cp = int(d.get("total_patron_grants_cp", 0))
	total_wages_paid_cp = int(d.get("total_wages_paid_cp", 0))
	total_materials_sink_cp = int(d.get("total_materials_sink_cp", 0))
	total_consecration_alms_cp = int(d.get("total_consecration_alms_cp", 0))
	realms = new_realms
	cathedrals = new_caths
	cathedral_order = new_order
	quarries = new_quarries
	slots = new_slots
	installations = new_installs
	charters = new_charters
	hazard_log = _copy_dict_array(d.get("hazard_log", []))
	consecration_log = _copy_dict_array(d.get("consecration_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `CathedralMegaprojectSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope.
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
		"game_build": "realmgdx-cathedral-megaprojects",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "cathedral_megaprojects_state",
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


## Unpacks & restores a `CathedralMegaprojectSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	var sim := CathedralMegaprojectSim.new(wseed)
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
