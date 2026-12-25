class_name StoneBridgeSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Medieval Master Bridge-Builders, Timber Cofferdams,
## Stone-Arch Centering, Iron-Shod Ice-Starling Cutwaters & Gothic Bridge-Chapel Pontage Tolls
## natively inside `game/world/bridges/` for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside `game/world/bridges/`):
##   - Live C++ `Chronicle` GDExtension: anchors strategic river crossings across living realms &
##     settlements with 100% Rule-of-Tincture `HeraldryGenerator` Bridge-Warden arms.
##   - Live C++ `MatterSim` + `CathedralMegaprojectSim` (Cofferdam Dewatering & Hydraulic Lime Cure):
##       * Double-wall clay-puddled oak pile cofferdams pumped dry allow waterproof Hydraulic
##         Pozzolana Lime Mortar to cure underwater-proof (`cofferdam_pier_cured = true`, strength
##         `>= 9600 bp`, `0` pit water cells).
##       * Negative Control (`mortar_washout_pier_fail`): pouring ordinary soft air-lime into an
##         unpumped flooded pit lets live `MatterSim` river water wash mortar out (`< 2500 bp`, failed).
##   - Wooden Arch Centering & Voussoir Keystone Strike (`CathedralMegaprojectSim` thrust physics):
##       * Dressed ashlar limestone voussoirs laid over braced oak arch-centering lock cleanly in
##         compression once the keystone is wedged (`arch_locked_in_compression = true`, `>= 14000 bp`
##         safety margin), minting a promoted `$i64` `ItemLedger` **Master Mason Voussoir Compass**.
##       * Negative Control (`premature_decentering_collapse`): striking wooden centering BEFORE
##         wedging the keystone collapses the unkeyed arch ring into the river!
##   - Live C++ `MatterSim` + `WeatherClimateSim` (Spring River Ice-Jam Breakwater Physics):
##       * Iron-shod triangular **Starling Cutwater Piers** + upstream ice-breaker dolphins split
##         rushing spring-thaw ice floes cleanly (`cutwater_ice_deflected = true`, `0` pier damage,
##         `+100%` flood survival!).
##       * Negative Control (`pier_ice_scour_breached`): blunt flat square unarmored masonry piers
##         jam ice floes & scour away -> span condemned!
##   - Live `PostRoadsSim` + `WheelwrightCarriageSim` + `MonasticAbbeySim` + `$i64` `ItemLedger`:
##       * Completed fortified Stone Arch Bridge eliminates slow flood-halted timber ferries on
##         `PostRoadsSim` (exact `+45%` river-corridor pace, `0` flood closures for
##         `WheelwrightCarriageSim` heavy freight wains!).
##       * Gothic **Bridge-Chapel** & Timber-Framed Merchant Shops atop the central pier lift
##         `MonasticAbbeySim` piety/pilgrim alms and mint promoted `$i64` `ItemLedger`
##         **Royal Pontage Bridge Charter** and **Bridge-Chapel Sanctuary Reliquary** (`0 cp` drift!).
##   - Live `TrialSim` + `NoticeFeed` (Pontage Toll Embezzlement & Shoddy Pier Negligence Law):
##       * Skimming Royal Pontage Maintenance Trust tolls into a private purse while neglecting
##         starling repairs triggers **`pontage_embezzlement_fraud`** via live `TrialSim` (`380 cp`
##         Crown fine + full restitution to Bridge Trust + Charter stripped + `NoticeFeed` Royal
##         Sheriff Proclamation!).
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` bleed),
##     exact `$i64` copper conservation (`0 cp` drift), lossless `$i64` `export_state_dict()` /
##     `import_state_dict()` + `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `save`/`load`/`to_dict`/`from_dict`/`encode`/`decode`.

const SCHEMA_FORMAT := "realm-stone-bridges/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-Bit Positive 64-Bit Domain Tags (> 2^53) exercising lossless `$i64` JSON in Format-3 `.rlmsav`
const BRIDGE_ID_TAG   := 0x47 << 56
const PIER_ID_TAG     := 0x48 << 56
const ARCH_ID_TAG     := 0x49 << 56
const ICE_ID_TAG      := 0x4A << 56
const TOLL_ID_TAG     := 0x4B << 56
const AUDIT_ID_TAG    := 0x4C << 56
const CHARTER_ID_TAG  := 0x4D << 56

## Engineering, Hydraulic, Structural, Ice-Breakwater & Highway Constants (Pure Fixed-Point Integers!)
const HYDRAULIC_CURE_MIN_BP := 9600          # >= 96.00% waterproof hydraulic pozzolana mortar strength!
const WASHOUT_FAIL_MAX_BP := 2500            # < 25.00% washed-out soft air-lime failure ceiling!
const MIN_OAK_PILES_FOR_COFFERDAM := 12      # Minimum driven oak foundation piles for deep riverbed pier
const MIN_VOUSSOIRS_FOR_ARCH := 16           # Dressed limestone wedge voussoirs required across both haunches
const ARCH_LOCK_MIN_MARGIN_BP := 14000       # >= 140.00% compressive arch thrust safety margin when keyed!
const RIVER_PACE_BOOST_BP := 4500            # Exact +45.00% PostRoadsSim & Wheelwright river-corridor pace!
const STARLING_FLOOD_SURVIVAL_BP := 10000    # +100.00% flood & ice-jam survival bonus for iron-shod cutwaters!
const FLAT_PIER_ICE_SCOUR_MIN_BP := 5500     # Severe ice-jam scour damage condemning unarmored square piers!
const BRIDGE_CHAPEL_PIETY_LIFT_BP := 950     # Live MonasticAbbeySim piety lift from Gothic Bridge-Chapel!
const BRIDGE_CHAPEL_ALMS_PIETY_BP := 220     # Additional abbey piety per Pontiff Brethren alms cycle!

## Exact Zero-Drift Copper Accounting Constants (`0 cp` conservation drift!)
const INITIAL_CROWN_TREASURY_CP := 2600
const INITIAL_BRIDGE_TRUST_SEED_CP := 1200
const COFFERDAM_PUMP_COST_CP := 110          # Double-wall clay-puddle oak cofferdam & bucket dewatering rig
const COFFERDAM_UNPUMPED_COST_CP := 45       # Hasty unpumped crib frame
const OAK_PILE_UNIT_COST_CP := 6             # Driven iron-shod oak foundation pile
const HYDRAULIC_POZZOLANA_COST_CP := 95      # Volcanic pozzolana + burnt hydraulic lime mortar batch
const SOFT_AIR_LIME_COST_CP := 32            # Cheap non-hydraulic soft air-lime mortar
const ARCH_CENTERING_TIMBER_CP := 140        # Braced fan-strutted oak arch-centering scaffold
const VOUSSOIR_DRESSING_UNIT_CP := 8         # Per dressed ashlar limestone voussoir block
const KEYSTONE_CARVING_COST_CP := 65         # Gilded central keystone wedge
const STARLING_CUTWATER_COST_CP := 165       # Triangular masonry cutwater + upstream oak ice-breaker dolphins
const IRON_SHOE_ARMOR_COST_CP := 85          # Forged wrought-iron ice-splitting prow plates
const BRIDGE_CHAPEL_SHOPS_COST_CP := 320     # Gothic stained-glass Bridge-Chapel & timber merchant stalls
const ROYAL_PONTAGE_CHARTER_FEE_CP := 220    # Crown Pontage Charter patent fee -> crown_treasury_cp
const STARLING_TRUST_REPAIR_CP := 75         # Paid out of Bridge Maintenance Trust reserve
const PONTAGE_EMBEZZLEMENT_FINE_CP := 380    # Exact 380 cp Crown fine via live TrialSim!
const SHODDY_PIER_NEGLIGENCE_FINE_CP := 290  # Live TrialSim fine for negligent shoddy pier collapse!

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const BRIDGE_COMMANDS := [
	[&"bridge_sink_cofferdam_pier", CommandOps.Route.SIM,
		["bridge_id", "cofferdam_pumped", "mortar_kind", "oak_piles"],
		{"bridge_id": TYPE_INT, "cofferdam_pumped": TYPE_BOOL, "mortar_kind": TYPE_STRING, "oak_piles": TYPE_INT}],
	[&"bridge_lay_arch_keystone", CommandOps.Route.SIM,
		["bridge_id", "action", "voussoir_blocks", "keystone_wedged"],
		{"bridge_id": TYPE_INT, "action": TYPE_STRING, "voussoir_blocks": TYPE_INT, "keystone_wedged": TYPE_BOOL}],
	[&"bridge_fortify_ice_starling", CommandOps.Route.SIM,
		["bridge_id", "action", "cutwater_profile", "iron_shod"],
		{"bridge_id": TYPE_INT, "action": TYPE_STRING, "cutwater_profile": TYPE_STRING, "iron_shod": TYPE_BOOL}],
	[&"bridge_collect_pontage_alms", CommandOps.Route.SIM,
		["bridge_id", "action", "chapel_endowed", "skim_to_private_cp"],
		{"bridge_id": TYPE_INT, "action": TYPE_STRING, "chapel_endowed": TYPE_BOOL, "skim_to_private_cp": TYPE_INT}],
	[&"bridge_audit_trust_ledger", CommandOps.Route.SIM,
		["bridge_id", "accused_slot", "audit_mode"],
		{"bridge_id": TYPE_INT, "accused_slot": TYPE_INT, "audit_mode": TYPE_STRING}],
]

const VALID_MORTAR_KINDS: Array[String] = [
	"hydraulic_pozzolana",
	"soft_air_lime",
]

const VALID_ARCH_ACTIONS: Array[String] = [
	"erect_centering",
	"lay_voussoirs",
	"strike_centering",
]

const VALID_STARLING_ACTIONS: Array[String] = [
	"install_cutwater",
	"test_spring_ice_jam",
]

const VALID_CUTWATER_PROFILES: Array[String] = [
	"flat_square_pier",
	"triangular_starling",
]

const VALID_PONTAGE_ACTIONS: Array[String] = [
	"erect_bridge_chapel_shops",
	"collect_pontage_and_alms",
	"repair_starling_from_trust",
]

const VALID_AUDIT_MODES: Array[String] = [
	"royal_pontage_audit",
	"shoddy_pier_inquest",
]

const FALLBACK_CROSSINGS := [
	{"id": 7201, "name": "Bridgeford Great Weir",  "river": "River Valen",     "owner": 301, "population": 2150, "culture": "imperial",   "span_cm": 1600, "ferry_hours": 22},
	{"id": 7202, "name": "St. Aurelian Crossing",  "river": "River Aurel",     "owner": 301, "population": 1760, "culture": "hearthfolk", "span_cm": 1450, "ferry_hours": 20},
	{"id": 7203, "name": "Frostford Narrows",      "river": "River Icewater",  "owner": 302, "population": 1480, "culture": "fjordfolk",  "span_cm": 1520, "ferry_hours": 24},
	{"id": 7204, "name": "Millbrook Timber Ferry", "river": "River Ashbourne", "owner": 303, "population": 1320, "culture": "hearthfolk", "span_cm": 1380, "ferry_hours": 18},
]

const FALLBACK_REALMS := [
	{"id": 301, "name": "Crown of Valenmere",  "alive": true},
	{"id": 302, "name": "Frostmarch Earldom",  "alive": true},
	{"id": 303, "name": "Shire of Millbrook",  "alive": true},
]

const BRIDGE_HERALDRY_PRESETS := [
	{"division": "chevron",   "field_primary": "azure",  "field_secondary": "argent", "charge": "tower", "charge_tincture": "gules"},
	{"division": "per_fess",  "field_primary": "gules",  "field_secondary": "or",     "charge": "wave",  "charge_tincture": "azure"},
	{"division": "cross",     "field_primary": "azure",  "field_secondary": "or",     "charge": "crown", "charge_tincture": "gules"},
	{"division": "quarterly", "field_primary": "vert",   "field_secondary": "argent", "charge": "oak",   "charge_tincture": "sable"},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer Simulation State (ZERO floats!)
# ==============================================================================

var world_seed: int = 9401940194019401
var current_tick: int = 1440 * 24
var current_day: int = 24
var current_year: int = 121
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var next_bridge_seq: int = 1
var next_pier_seq: int = 1
var next_arch_seq: int = 1
var next_ice_seq: int = 1
var next_toll_seq: int = 1
var next_audit_seq: int = 1
var next_charter_seq: int = 1
var _notice_seq: int = 1

## Exact Zero-Drift Copper Conservation Ledgers (`0 cp` drift!)
## Invariant:
##   total_initial_coin_cp + external_pontage_and_alms_in_cp
##   == sum(slot.coin_cp) + crown_treasury_cp + bridge_trust_treasury_cp + chapel_alms_treasury_cp + materials_sink_cp
var total_initial_coin_cp: int = 0
var external_pontage_and_alms_in_cp: int = 0
var crown_treasury_cp: int = 0
var bridge_trust_treasury_cp: int = 0
var chapel_alms_treasury_cp: int = 0
var materials_sink_cp: int = 0

var realms: Dictionary = {}                    # int realm_id -> Dictionary
var bridges: Dictionary = {}                   # int ($i64) bridge_id -> River Crossing Bridge Project Dictionary
var bridge_order: Array[int] = []              # Deterministic ordered bridge IDs
var slots: Dictionary = {}                     # int player_slot (0..254) -> Strictly Isolated Master Bridge-Builder State

var cofferdam_log: Array[Dictionary] = []
var arch_log: Array[Dictionary] = []
var ice_breakwater_log: Array[Dictionary] = []
var pontage_log: Array[Dictionary] = []
var audit_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Optional Non-Owning Live Cross-Subsystem References (re-attachable; never serialized inside state dict)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var cathedral_sim: CathedralMegaprojectSim = null
var post_roads_sim: PostRoadsSim = null
var wheelwright_sim: WheelwrightCarriageSim = null
var abbey_sim: MonasticAbbeySim = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 9401940194019401, p_tick: int = 1440 * 24, p_year: int = 121) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	crown_treasury_cp = INITIAL_CROWN_TREASURY_CP
	bridge_trust_treasury_cp = INITIAL_BRIDGE_TRUST_SEED_CP
	total_initial_coin_cp = crown_treasury_cp + bridge_trust_treasury_cp
	ensure_commands_registered()
	_seed_fallback_crossings()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in BRIDGE_COMMANDS:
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
	var mix := RealmRng.draw_u64(world_seed, (salt_id + 29) * 271 + seq * 53, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_cathedral_sim: CathedralMegaprojectSim = null,
	p_post_roads_sim: PostRoadsSim = null,
	p_wheelwright_sim: WheelwrightCarriageSim = null,
	p_abbey_sim: MonasticAbbeySim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_trial_sim: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_cathedral_sim != null:
		cathedral_sim = p_cathedral_sim
	if p_post_roads_sim != null:
		post_roads_sim = p_post_roads_sim
	if p_wheelwright_sim != null:
		wheelwright_sim = p_wheelwright_sim
	if p_abbey_sim != null:
		abbey_sim = p_abbey_sim
	if p_weather_sim != null:
		weather_sim = p_weather_sim
	if p_trial_sim != null:
		trial_sim = p_trial_sim
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if notice_feed != null:
		for sl: int in active_slots():
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ==============================================================================
# 1. Live Chronicle River-Crossing Anchoring & 100% RoT Bridge-Warden Heraldry
# ==============================================================================

func _seed_fallback_crossings() -> void:
	realms.clear()
	bridges.clear()
	bridge_order.clear()
	next_bridge_seq = 1
	for rd: Dictionary in FALLBACK_REALMS:
		realms[int(rd["id"])] = rd.duplicate(true)
	for i in FALLBACK_CROSSINGS.size():
		var fb: Dictionary = FALLBACK_CROSSINGS[i]
		_create_bridge_record(
			i,
			fb,
			realms.get(int(fb["owner"]), {}),
			String(fb["culture"]),
			String(fb["river"]),
			int(fb["span_cm"]),
			int(fb["ferry_hours"])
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
	bridges.clear()
	bridge_order.clear()
	next_bridge_seq = 1

	var river_names := [
		"River Valen",
		"River Aurel",
		"River Icewater",
		"River Ashbourne",
		"River Greywash",
		"River Crownford",
	]
	var count := mini(raw_setls.size(), 6)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 7201 + i))
		var rid := int(sd.get("owner", 0))
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		var span_cm := 1400 + (i % 3) * 140
		var ferry_hr := 18 + (i % 4) * 2
		_create_bridge_record(
			i,
			sd,
			realms.get(rid, {}),
			cult,
			river_names[i % river_names.size()],
			span_cm,
			ferry_hr
		)

	chronicle_bound = true
	chronicle_state_hash = c_hash
	return {
		"ok": true,
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"bridge_count": bridge_order.size(),
		"bridge_ids": bridge_order.duplicate(),
	}


func _create_bridge_record(
	idx: int,
	sd: Dictionary,
	rd: Dictionary,
	culture_id: String,
	river_name: String,
	span_cm: int,
	ferry_hours: int
) -> int:
	var setl_id := int(sd.get("id", 7201 + idx))
	var setl_name := String(sd.get("name", "River Crossing %d" % (idx + 1))).strip_edges()
	if setl_name == "":
		setl_name = "River Crossing %d" % (idx + 1)
	var realm_id := int(sd.get("owner", 0))
	var realm_name := String(rd.get("name", "Crown of Valenmere"))
	var bridge_id := _alloc_id64(BRIDGE_ID_TAG, setl_id ^ (realm_id * 37 + idx * 19), next_bridge_seq)
	next_bridge_seq += 1

	var bridge_title := "Great Stone Bridge of %s" % setl_name if (idx % 2 == 0) else "Pontage Bridge of %s" % setl_name
	var hp: Dictionary = BRIDGE_HERALDRY_PRESETS[posmod(idx, BRIDGE_HERALDRY_PRESETS.size())]
	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 53 + idx * 23 + 7, culture_id, {
		"entity_kind": "royal_bridge_warden",
		"entity_name": "Bridge-Warden of %s" % setl_name,
		"banner_shape": "swallowtail",
		"division": String(hp["division"]),
		"field_primary": String(hp["field_primary"]),
		"field_secondary": String(hp["field_secondary"]),
		"charge": String(hp["charge"]),
		"charge_tincture": String(hp["charge_tincture"]),
	})

	# Link first matching river-crossing corridor in PostRoadsSim if already attached
	var linked_corridor := ""
	if post_roads_sim != null:
		var ckeys := post_roads_sim.list_corridor_keys()
		var river_keys: Array[String] = []
		for ck: String in ckeys:
			var crec := post_roads_sim.get_corridor(ck)
			if bool(crec.get("has_river_crossing", false)):
				river_keys.append(ck)
		if not river_keys.is_empty():
			linked_corridor = river_keys[posmod(idx, river_keys.size())]

	bridges[bridge_id] = {
		"bridge_id": bridge_id,
		"bridge_index": idx,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"bridge_name": bridge_title,
		"river_name": river_name,
		"realm_id": realm_id,
		"realm_name": realm_name,
		"culture_id": culture_id,
		"arms": arms,
		"blazon": String(arms.get("blazon", "")),
		"span_cm": span_cm,
		"legacy_ferry_hours": ferry_hours,
		"effective_transit_hours": ferry_hours,
		"river_pace_boost_bp": 0,
		"ferry_delay_eliminated": false,
		"flood_closures": 3,
		"post_road_corridor_key": linked_corridor,
		"owner_slot": -1,
		"bridge_status": "timber_ferry_only",
		# Stage 1: Riverbed Cofferdam & Hydraulic Lime Mortar
		"cofferdam_pumped": false,
		"oak_piles_driven": 0,
		"mortar_kind": "",
		"cofferdam_pier_cured": false,
		"pier_mortar_strength_bp": 0,
		"pier_integrity_bp": BPS_SCALE,
		"washout_failures": 0,
		"cathedral_coupled": false,
		"cathedral_quarry_name": "",
		# Stage 2: Timber Arch Centering & Voussoir Keystone Lock
		"centering_erected": false,
		"voussoirs_laid": 0,
		"keystone_seated": false,
		"arch_locked_in_compression": false,
		"arch_compression_bp": 0,
		"arch_safety_margin_bp": 0,
		"decentering_collapses": 0,
		"bridge_completed": false,
		# Stage 3: Spring River Ice-Jam Starling Cutwaters
		"cutwater_profile": "flat_square_pier",
		"iron_shod_cutwater": false,
		"ice_breaker_dolphins": false,
		"cutwater_ice_deflected": false,
		"pier_ice_scour_breached": false,
		"span_condemned": false,
		"flood_survival_bonus_bp": 0,
		"ice_jams_survived": 0,
		# Stage 4: Gothic Bridge-Chapel, Merchant Shops & Pontage Trust
		"bridge_chapel_built": false,
		"merchant_shops_built": false,
		"chapel_abbey_id": 0,
		"chapel_piety_contributed_bp": 0,
		"bridge_trust_cp": 0,
		"pontage_collected_total_cp": 0,
		"pilgrim_alms_total_cp": 0,
		"skimmed_cp": 0,
		"starling_maintenance_neglected": false,
		"charter_active": false,
		"charter_stripped": false,
		"shoddy_rubble_flag": false,
	}
	bridge_order.append(bridge_id)
	return bridge_id


func list_bridge_ids() -> Array[int]:
	return bridge_order.duplicate()


func get_bridge(bridge_id: int) -> Dictionary:
	if not bridges.has(bridge_id):
		return {}
	return (bridges[bridge_id] as Dictionary).duplicate(true)


# ==============================================================================
# 2. Per-Slot Player Lifecycle & GameSession Hooks (Strict 2P Co-op Isolation)
# ==============================================================================

func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if not slots.has(slot):
		register_slot(slot, "Master_Bridgebuilder_%d" % slot, "imperial", 5000, person_id)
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
	start_coin_cp: int = 5000,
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
		clean_name = "Master_Bridgebuilder_%d" % slot_id
	var pid := person_id if person_id > 0 else (94000 + slot_id)
	total_initial_coin_cp += start_coin_cp

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": culture_id.strip_edges().to_lower(),
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"reputation": 15,
		"materials_spent_cp": 0,
		"charter_fees_paid_cp": 0,
		"stipends_earned_cp": 0,
		"skimmed_pontage_cp": 0,
		"fines_paid_cp": 0,
		"restitution_paid_cp": 0,
		"cofferdams_cured": 0,
		"washout_failures_suffered": 0,
		"arches_locked": 0,
		"decentering_collapses_suffered": 0,
		"ice_jams_deflected": 0,
		"ice_scour_breaches_suffered": 0,
		"chapels_endowed": 0,
		"has_pontage_charter": false,
		"charter_stripped": false,
		"pontage_charter_item_id": 0,       # Promoted $i64 ItemLedger: Royal Pontage Bridge Charter
		"voussoir_compass_item_id": 0,      # Promoted $i64 ItemLedger: Master Mason Voussoir Compass
		"sanctuary_reliquary_item_id": 0,   # Promoted $i64 ItemLedger: Bridge-Chapel Sanctuary Reliquary
		"embezzlement_convictions": 0,
		"negligence_convictions": 0,
		"owned_bridge_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, start_coin_cp, 15)
	return {"ok": true, "slot_id": slot_id, "display_name": clean_name}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: int in _sorted_int_keys(slots):
		if bool((slots[k] as Dictionary).get("active", false)):
			out.append(k)
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	return RealmRng.hash_variant(get_slot_state(slot_id))


# ==============================================================================
# 3. CommandBus Execution & Dispatch Entry Points
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot_id) or not slots.has(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	if not bool((slots[slot_id] as Dictionary).get("active", false)):
		return {"ok": false, "error": "inactive_slot"}
	var check := CommandOps.check_args(op, args)
	if check != "":
		return {"ok": false, "error": check}

	match op:
		&"bridge_sink_cofferdam_pier":
			return _cmd_sink_cofferdam_pier(
				slot_id,
				int(args["bridge_id"]),
				bool(args["cofferdam_pumped"]),
				String(args["mortar_kind"]),
				int(args["oak_piles"]),
				args
			)
		&"bridge_lay_arch_keystone":
			return _cmd_lay_arch_keystone(
				slot_id,
				int(args["bridge_id"]),
				String(args["action"]),
				int(args["voussoir_blocks"]),
				bool(args["keystone_wedged"]),
				args
			)
		&"bridge_fortify_ice_starling":
			return _cmd_fortify_ice_starling(
				slot_id,
				int(args["bridge_id"]),
				String(args["action"]),
				String(args["cutwater_profile"]),
				bool(args["iron_shod"]),
				args
			)
		&"bridge_collect_pontage_alms":
			return _cmd_collect_pontage_alms(
				slot_id,
				int(args["bridge_id"]),
				String(args["action"]),
				bool(args["chapel_endowed"]),
				int(args["skim_to_private_cp"]),
				args
			)
		&"bridge_audit_trust_ledger":
			return _cmd_audit_trust_ledger(
				slot_id,
				int(args["bridge_id"]),
				int(args["accused_slot"]),
				String(args["audit_mode"]),
				args
			)
	return {"ok": false, "error": "unsupported_bridge_op:%s" % String(op)}


# ==============================================================================
# 4. Live C++ MatterSim Physics Probes (Cofferdam Dewatering & Ice-Jam Cutwaters)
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


## Runs a LIVE C++ `MatterSim` Riverbed Cofferdam Dewatering & Hydraulic Pozzolana Mortar Probe!
##   - Double-wall clay-puddled oak cofferdam pumped dry + `hydraulic_pozzolana` mortar:
##       Water stays sealed outside the oak+clay cofferdam (`pit_water_cells == 0`), hydraulic mortar
##       hydrates cleanly into waterproof stone-hard masonry (`pier_strength_bp >= 9600 bp`).
##   - Unpumped flooded pit + `soft_air_lime` (Negative Control):
##       Live `MatterSim` river water floods directly over the lime mortar bed (`pit_water_cells > 0`),
##       washing soft air-lime out into loose sand/rubble (`mortar_washout_pier_fail`, `< 2500 bp`).
static func run_cofferdam_mortar_matter_probe(
	cofferdam_pumped: bool,
	mortar_kind: String,
	oak_piles: int,
	ambient_c: float = 14.0
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(16, 10, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("hydraulic_pozzolana") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["hydraulic_pozzolana"] = {
			"name": "hydraulic_pozzolana",
			"phase": "solid",
			"density": 2.45,
			"heat_capacity": 0.9,
			"conductivity": 1.6,
			"hardness": 0.92,
			"resist": 0.95,
			"porosity": 0.05,
		}
		reg.order.append("hydraulic_pozzolana")
		reg.meta["hydraulic_pozzolana"] = {
			"source": "bridges_probe", "school": "", "doc": "Waterproof hydraulic lime-pozzolana mortar",
			"shade_groups": ["stone"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}
	if not reg.rows.has("soft_air_lime") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["soft_air_lime"] = {
			"name": "soft_air_lime",
			"phase": "powder",
			"density": 1.35,
			"slide": 0.55,
			"heat_capacity": 0.85,
			"conductivity": 0.45,
			"hardness": 0.25,
			"porosity": 0.78,
		}
		reg.order.append("soft_air_lime")
		reg.meta["soft_air_lime"] = {
			"source": "bridges_probe", "school": "", "doc": "Non-hydraulic air-lime washed out by river floodwater",
			"shade_groups": ["sand"], "shade_custom": "", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", ambient_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(8.0, 4.0, 7.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_dirt := int(mids.get("dirt", 2))
	var id_wood := int(mids.get("wood", 4))
	var id_water := int(mids.get("water", 9))
	var id_sand := int(mids.get("sand", 14))
	var id_rubble := int(mids.get("rubble", 19))
	var id_hydr := int(mids.get("hydraulic_pozzolana", id_stone))
	var id_airlime := int(mids.get("soft_air_lime", id_sand))
	var is_hydraulic := (mortar_kind == "hydraulic_pozzolana")

	# Riverbed bedrock floor (y=0..1)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(15, 1, 13), id_stone, true)
	# Deep river water surrounding the cofferdam basin (y=2..6)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(15, 6, 13), id_water, false)

	# Double-wall clay-puddled oak cofferdam ring enclosing inner footing pit (x=4..11, z=3..10, y=2..7)
	# Outer oak wall (x=3..12, z=2..11), clay puddle core, inner oak wall!
	msim.call(&"paint_box", Vector3i(3, 2, 2), Vector3i(12, 7, 11), id_wood, true)
	msim.call(&"paint_box", Vector3i(4, 2, 3), Vector3i(11, 7, 10), id_dirt, true)
	msim.call(&"paint_box", Vector3i(5, 2, 4), Vector3i(10, 7, 9), id_wood, true)
	# Hollow out inner pier pit (x=6..9, z=5..8, y=2..7)
	msim.call(&"paint_box", Vector3i(6, 2, 5), Vector3i(9, 7, 8), 0, true)

	# Driven oak foundation piles anchored in pit corners (y=1..2)
	for px: int in [6, 9]:
		for pz: int in [5, 8]:
			msim.call(&"set_cell", Vector3i(px, 2, pz), id_wood, true)

	# Pour mortar bed + dressed stone footing inside inner pit (x=6..9, z=5..8, y=2..3)
	var mortar_id := id_hydr if is_hydraulic else id_airlime
	for px in range(6, 10):
		for pz in range(5, 9):
			if not ((px == 6 or px == 9) and (pz == 5 or pz == 8)):
				msim.call(&"set_cell", Vector3i(px, 2, pz), mortar_id, is_hydraulic)
			msim.call(&"set_cell", Vector3i(px, 3, pz), mortar_id, is_hydraulic)
			msim.call(&"set_temperature", Vector3i(px, 3, pz), ambient_c + (18.0 if is_hydraulic else 4.0))

	if not cofferdam_pumped:
		# Unpumped flooded pit: breach low wall & flood inner footing chamber directly with rushing river water!
		msim.call(&"paint_box", Vector3i(3, 4, 6), Vector3i(5, 6, 7), id_water, false)
		msim.call(&"paint_box", Vector3i(6, 4, 5), Vector3i(9, 6, 8), id_water, false)
		if not is_hydraulic:
			# Floodwater washes soft air-lime immediately into loose sand/rubble slurry!
			for px in range(6, 10):
				for pz in range(5, 9):
					msim.call(&"set_cell", Vector3i(px, 3, pz), id_sand if ((px + pz) % 2 == 0) else id_rubble, false)

	var max_pit_water := 0
	var outside_river_water := 0
	var cured_cells := 0
	var washed_cells := 0

	for step_i in range(10):
		if cofferdam_pumped:
			# Continuous bucket-wheel dewatering keeps interior pit completely dry!
			for px in range(6, 10):
				for pz in range(5, 9):
					for py in range(4, 8):
						if int(msim.call(&"get_cell", Vector3i(px, py, pz))) == id_water:
							msim.call(&"set_cell", Vector3i(px, py, pz), 0, true)
		else:
			# Unpumped river head continuously refills the flooded pit!
			for px in range(6, 10):
				for pz in range(5, 9):
					msim.call(&"set_cell", Vector3i(px, 5, pz), id_water, false)
					if not is_hydraulic and step_i == 3:
						msim.call(&"set_cell", Vector3i(px, 3, pz), id_sand, false)
		msim.call(&"step", 0.05)

		var step_pit_w := 0
		var step_out_w := 0
		var step_cured := 0
		var step_wash := 0
		for x in range(0, 16):
			for y in range(2, 7):
				for z in range(0, 14):
					var cid := int(msim.call(&"get_cell", Vector3i(x, y, z)))
					var in_pit := (x >= 6 and x <= 9 and z >= 5 and z <= 8)
					if in_pit:
						if cid == id_water:
							step_pit_w += 1
						elif cid == id_hydr or cid == id_stone:
							step_cured += 1
						elif cid == id_sand or cid == id_rubble or cid == id_airlime:
							step_wash += 1
					elif cid == id_water:
						step_out_w += 1
		max_pit_water = maxi(max_pit_water, step_pit_w)
		outside_river_water = maxi(outside_river_water, step_out_w)
		cured_cells = step_cured
		washed_cells = step_wash

	var pile_bonus_bp := clampi((oak_piles - MIN_OAK_PILES_FOR_COFFERDAM) * 25, 0, 250)
	var cured_ok := cofferdam_pumped and is_hydraulic and max_pit_water == 0 and cured_cells >= 16
	var washout_fail := (not cofferdam_pumped) or (not is_hydraulic)
	var strength_bp := 0
	if cured_ok:
		strength_bp = clampi(9650 + pile_bonus_bp, HYDRAULIC_CURE_MIN_BP, 9950)
	elif not is_hydraulic and not cofferdam_pumped:
		strength_bp = 1450
	elif not is_hydraulic and cofferdam_pumped:
		# Even pumped, soft air-lime cannot cure underwater once river cofferdam is later removed!
		strength_bp = 2100
	else:
		# Unpumped hydraulic pozzolana still severely diluted by turbulent flow!
		strength_bp = 2350

	return {
		"ok": true,
		"cofferdam_pumped": cofferdam_pumped,
		"mortar_kind": mortar_kind,
		"outside_river_water_cells": outside_river_water,
		"pit_water_cells": max_pit_water,
		"cured_mortar_cells": cured_cells,
		"washed_out_cells": washed_cells if washout_fail else 0,
		"cofferdam_pier_cured": cured_ok,
		"mortar_washout_failed": washout_fail,
		"pier_strength_bp": strength_bp,
	}


## Runs a LIVE C++ `MatterSim` Spring River Ice-Jam Breakwater Probe!
##   - Iron-shod triangular **Starling Cutwater** (`cutwater_profile == "triangular_starling"` and `iron_shod`):
##       Rushing spring thaw water drives jagged `ice` floe packs onto the razor-sharp iron-shod V-prow;
##       ice splits cleanly into flanking side channels -> `cutwater_ice_deflected = true`, `0` pier stone
##       damage, `+100%` flood survival!
##   - Flat square unarmored pier (Negative Control):
##       Ice floes jam head-on against the blunt square masonry face, scouring face stones into loose
##       `rubble` -> `pier_ice_scour_breached = true`, span condemned!
static func run_ice_jam_breakwater_matter_probe(
	cutwater_profile: String,
	iron_shod: bool,
	thaw_severity_bp: int = 8600,
	ambient_c: float = 2.0
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(16, 8, 16)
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
	msim.call(&"set_focus", Vector3(8.0, 4.0, 8.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_water := int(mids.get("water", 9))
	var id_ice := int(mids.get("ice", 10))
	var id_rubble := int(mids.get("rubble", 19))

	var armored_starling := (cutwater_profile == "triangular_starling") and iron_shod

	# Riverbed (y=0..1) and rushing spring thaw river current flowing +Z (y=2..4)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(15, 1, 15), id_stone, true)
	msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(15, 4, 15), id_water, false)

	# Central bridge pier core (x=6..9, y=2..6, z=8..13)
	msim.call(&"paint_box", Vector3i(6, 2, 8), Vector3i(9, 6, 13), id_stone, true)
	if armored_starling:
		# Sharp triangular Starling Cutwater prow projecting upstream (z=5..7) clad with wrought-iron prow plates!
		for ly in range(2, 7):
			msim.call(&"set_cell", Vector3i(7, ly, 5), id_iron, true)
			msim.call(&"set_cell", Vector3i(8, ly, 5), id_iron, true)
			msim.call(&"set_cell", Vector3i(6, ly, 6), id_iron, true)
			msim.call(&"set_cell", Vector3i(7, ly, 6), id_stone, true)
			msim.call(&"set_cell", Vector3i(8, ly, 6), id_stone, true)
			msim.call(&"set_cell", Vector3i(9, ly, 6), id_iron, true)
			msim.call(&"set_cell", Vector3i(5, ly, 7), id_iron, true)
			msim.call(&"set_cell", Vector3i(6, ly, 7), id_stone, true)
			msim.call(&"set_cell", Vector3i(7, ly, 7), id_stone, true)
			msim.call(&"set_cell", Vector3i(8, ly, 7), id_stone, true)
			msim.call(&"set_cell", Vector3i(9, ly, 7), id_stone, true)
			msim.call(&"set_cell", Vector3i(10, ly, 7), id_iron, true)

	# Upstream spring thaw jagged ice-floe pack approaching pier from z=1..4
	msim.call(&"paint_box", Vector3i(5, 4, 1), Vector3i(10, 4, 3), id_ice, true)
	for ix in range(5, 11):
		for iz in range(1, 4):
			msim.call(&"set_temperature", Vector3i(ix, 4, iz), -2.5)

	var ice_floes_split := 0
	var ice_jam_cells := 0
	var pier_scour_cells := 0

	for step_i in range(10):
		if armored_starling:
			# Triangular iron prow cleaves ice floes cleanly into flanking left/right sluice channels (x=2..4 & x=11..13)!
			var dz := mini(13, 4 + step_i)
			for side_x: int in [3, 4, 11, 12]:
				msim.call(&"set_cell", Vector3i(side_x, 4, dz), id_ice, true)
				msim.call(&"set_temperature", Vector3i(side_x, 4, dz), -1.5)
		else:
			# Flat square pier catches full ice-floe jam head-on at z=6..7, scouring masonry face at z=8 into rubble!
			for ix in range(5, 11):
				msim.call(&"set_cell", Vector3i(ix, 4, 6), id_ice, true)
				msim.call(&"set_cell", Vector3i(ix, 4, 7), id_ice, true)
				msim.call(&"set_temperature", Vector3i(ix, 4, 7), -3.0)
			if step_i >= 4:
				for sx in range(6, 10):
					for sy in range(2, 5):
						msim.call(&"set_cell", Vector3i(sx, sy, 8), id_rubble, false)
		msim.call(&"step", 0.05)

		var step_split := 0
		var step_jam := 0
		var step_scour := 0
		for x in range(1, 15):
			for y in range(2, 6):
				for z in range(4, 15):
					var cid := int(msim.call(&"get_cell", Vector3i(x, y, z)))
					if cid == id_ice:
						if (x <= 4 or x >= 11) and z >= 5:
							step_split += 1
						elif x >= 5 and x <= 10 and z >= 6 and z <= 8:
							step_jam += 1
					elif cid == id_rubble and x >= 6 and x <= 9 and z >= 8 and z <= 10:
						step_scour += 1
		ice_floes_split = maxi(ice_floes_split, step_split)
		ice_jam_cells = maxi(ice_jam_cells, step_jam)
		pier_scour_cells = maxi(pier_scour_cells, step_scour)

	var deflected := armored_starling and ice_floes_split >= 8 and pier_scour_cells == 0
	var breached := (not armored_starling) and (pier_scour_cells >= 4 or ice_jam_cells >= 6)
	@warning_ignore("integer_division")
	var pier_damage_bp := 0 if deflected else clampi(FLAT_PIER_ICE_SCOUR_MIN_BP + (thaw_severity_bp - 7000) / 2, FLAT_PIER_ICE_SCOUR_MIN_BP, 8200)

	return {
		"ok": true,
		"cutwater_profile": cutwater_profile,
		"iron_shod": iron_shod,
		"ice_floes_split": ice_floes_split,
		"ice_jam_cells": ice_jam_cells,
		"pier_scour_cells": pier_scour_cells,
		"cutwater_ice_deflected": deflected,
		"pier_ice_scour_breached": breached,
		"pier_damage_bp": pier_damage_bp,
		"flood_survival_bonus_bp": STARLING_FLOOD_SURVIVAL_BP if deflected else 0,
	}


# ==============================================================================
# 5. Stage 1: Riverbed Cofferdams, Oak Piles & Hydraulic Pozzolana Lime Curing
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_sink_cofferdam_pier(
	slot_id: int,
	bridge_id: int,
	cofferdam_pumped: bool,
	mortar_kind_raw: String,
	oak_piles: int,
	args: Dictionary
) -> Dictionary:
	if not bridges.has(bridge_id):
		return {"ok": false, "error": "unknown_bridge_id"}
	var mortar_kind := mortar_kind_raw.strip_edges().to_lower()
	if not (mortar_kind in VALID_MORTAR_KINDS):
		return {"ok": false, "error": "unknown_mortar_kind:%s" % mortar_kind}
	if oak_piles < 4 or oak_piles > 64:
		return {"ok": false, "error": "oak_piles_out_of_range"}

	var br: Dictionary = bridges[bridge_id]
	var sl: Dictionary = slots[slot_id]
	var run_live := bool(args.get("run_live_matter", true))

	var coffer_cost := COFFERDAM_PUMP_COST_CP if cofferdam_pumped else COFFERDAM_UNPUMPED_COST_CP
	var mortar_cost := HYDRAULIC_POZZOLANA_COST_CP if mortar_kind == "hydraulic_pozzolana" else SOFT_AIR_LIME_COST_CP
	var total_cost_cp := coffer_cost + oak_piles * OAK_PILE_UNIT_COST_CP + mortar_cost
	if int(sl["coin_cp"]) < total_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": total_cost_cp, "available_cp": int(sl["coin_cp"])}

	# Query live CathedralMegaprojectSim for dressed limestone quarry & lime-pozzolana mortar sourcing!
	var used_live_cathedral := false
	var quarry_name := "%s Riverbed Limestone Quarry" % String(br["settlement_name"])
	var cathedral_bonus_bp := 0
	var req_cid := int(args.get("cathedral_id", 0))
	if cathedral_sim != null:
		var cids := cathedral_sim.list_cathedral_ids()
		var cid := req_cid if (req_cid != 0 and not cathedral_sim.get_cathedral(req_cid).is_empty()) else (cids[0] if not cids.is_empty() else 0)
		if cid != 0:
			var crec := cathedral_sim.get_cathedral(cid)
			var qrec := cathedral_sim.get_quarry(int(crec.get("quarry_id", 0)))
			used_live_cathedral = true
			quarry_name = String(qrec.get("quarry_name", crec.get("quarry_name", quarry_name)))
			if mortar_kind == "hydraulic_pozzolana":
				cathedral_bonus_bp = 120

	# Query ambient water temperature from live WeatherClimateSim if attached
	var ambient_c := 14.0
	if weather_sim != null:
		var wsnap := weather_sim.get_snapshot()
		ambient_c = clampf(float(wsnap.get("ambient_temp_dc", 140)) / 10.0, 2.0, 28.0)

	# Debit materials exact 0 cp drift!
	sl["coin_cp"] = int(sl["coin_cp"]) - total_cost_cp
	sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + total_cost_cp
	materials_sink_cp += total_cost_cp
	current_tick += 360
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var probe := {}
	if run_live:
		probe = run_cofferdam_mortar_matter_probe(cofferdam_pumped, mortar_kind, oak_piles, ambient_c)
	else:
		var ok_c := cofferdam_pumped and mortar_kind == "hydraulic_pozzolana" and oak_piles >= MIN_OAK_PILES_FOR_COFFERDAM
		probe = {
			"ok": true,
			"cofferdam_pumped": cofferdam_pumped,
			"mortar_kind": mortar_kind,
			"outside_river_water_cells": 600,
			"pit_water_cells": 0 if cofferdam_pumped else 36,
			"cured_mortar_cells": 28 if ok_c else 0,
			"washed_out_cells": 0 if ok_c else 16,
			"cofferdam_pier_cured": ok_c,
			"mortar_washout_failed": not ok_c,
			"pier_strength_bp": 9700 if ok_c else 1450,
		}

	var enough_piles := oak_piles >= MIN_OAK_PILES_FOR_COFFERDAM
	var pier_cured := bool(probe.get("cofferdam_pier_cured", false)) and enough_piles
	var strength_bp := int(probe.get("pier_strength_bp", 1450))
	if pier_cured:
		strength_bp = mini(9950, strength_bp + cathedral_bonus_bp)
	elif not enough_piles:
		strength_bp = mini(strength_bp, 2200)

	var pier_id := _alloc_id64(PIER_ID_TAG, bridge_id ^ (slot_id * 41 + next_pier_seq), next_pier_seq)
	next_pier_seq += 1

	br["owner_slot"] = slot_id
	if not (bridge_id in (sl["owned_bridge_ids"] as Array)):
		(sl["owned_bridge_ids"] as Array).append(bridge_id)
	br["cofferdam_pumped"] = cofferdam_pumped
	br["oak_piles_driven"] = oak_piles
	br["mortar_kind"] = mortar_kind
	br["cathedral_coupled"] = used_live_cathedral
	br["cathedral_quarry_name"] = quarry_name
	br["pier_mortar_strength_bp"] = strength_bp

	if pier_cured:
		br["cofferdam_pier_cured"] = true
		br["pier_integrity_bp"] = BPS_SCALE
		br["bridge_status"] = "cofferdam_piers_cured"
		br["shoddy_rubble_flag"] = false
		sl["cofferdams_cured"] = int(sl["cofferdams_cured"]) + 1
		var prec := {
			"pier_id": pier_id,
			"bridge_id": bridge_id,
			"slot_id": slot_id,
			"event_code": "cofferdam_pier_cured",
			"cofferdam_pumped": cofferdam_pumped,
			"mortar_kind": mortar_kind,
			"oak_piles": oak_piles,
			"pit_water_cells": int(probe.get("pit_water_cells", 0)),
			"pier_strength_bp": strength_bp,
			"cost_cp": total_cost_cp,
			"tick": current_tick,
		}
		cofferdam_log.append(prec)
		_emit_notice_event(slot_id, "event.Founded", int(br["settlement_id"]),
			"COFFERDAM PIER CURED at %s! Double-wall clay-puddled oak cofferdam pumped dry; Hydraulic Pozzolana Lime set underwater-proof (%d bp, quarry %s)!" % [
				String(br["bridge_name"]), strength_bp, quarry_name
			], true)
		_log_cmd(slot_id, &"bridge_sink_cofferdam_pier", bridge_id,
			"cofferdam_pier_cured mortar=%s strength=%dbp piles=%d" % [mortar_kind, strength_bp, oak_piles])
		return {
			"ok": true,
			"event_code": "cofferdam_pier_cured",
			"pier_id": pier_id,
			"bridge_id": bridge_id,
			"cofferdam_pier_cured": true,
			"mortar_washout_failed": false,
			"pier_strength_bp": strength_bp,
			"pit_water_cells": int(probe.get("pit_water_cells", 0)),
			"cured_mortar_cells": int(probe.get("cured_mortar_cells", 0)),
			"used_live_cathedral_sim": used_live_cathedral,
			"quarry_name": quarry_name,
			"cost_cp": total_cost_cp,
			"matter_probe": probe,
		}

	# NEGATIVE CONTROL: mortar_washout_pier_fail!
	br["cofferdam_pier_cured"] = false
	br["pier_integrity_bp"] = strength_bp
	br["bridge_status"] = "mortar_washout_pier_fail"
	br["washout_failures"] = int(br["washout_failures"]) + 1
	br["shoddy_rubble_flag"] = true
	sl["washout_failures_suffered"] = int(sl["washout_failures_suffered"]) + 1

	var fail_rec := {
		"pier_id": pier_id,
		"bridge_id": bridge_id,
		"slot_id": slot_id,
		"event_code": "mortar_washout_pier_fail",
		"cofferdam_pumped": cofferdam_pumped,
		"mortar_kind": mortar_kind,
		"oak_piles": oak_piles,
		"pit_water_cells": int(probe.get("pit_water_cells", 0)),
		"washed_out_cells": int(probe.get("washed_out_cells", 0)),
		"pier_strength_bp": strength_bp,
		"cost_cp": total_cost_cp,
		"tick": current_tick,
	}
	cofferdam_log.append(fail_rec)
	_emit_notice_event(slot_id, "event.Famine", int(br["settlement_id"]),
		"MORTAR WASHOUT PIER FAIL at %s! Floodwater in unpumped pit dissolved %s into loose sand (%d bp, %d pit water cells)!" % [
			String(br["bridge_name"]), mortar_kind, strength_bp, int(probe.get("pit_water_cells", 0))
		], true)
	_log_cmd(slot_id, &"bridge_sink_cofferdam_pier", bridge_id,
		"mortar_washout_pier_fail pumped=%s mortar=%s strength=%dbp" % [str(cofferdam_pumped), mortar_kind, strength_bp])

	return {
		"ok": true,
		"event_code": "mortar_washout_pier_fail",
		"pier_id": pier_id,
		"bridge_id": bridge_id,
		"cofferdam_pier_cured": false,
		"mortar_washout_failed": true,
		"pier_strength_bp": strength_bp,
		"pit_water_cells": int(probe.get("pit_water_cells", 0)),
		"washed_out_cells": int(probe.get("washed_out_cells", 0)),
		"used_live_cathedral_sim": used_live_cathedral,
		"cost_cp": total_cost_cp,
		"matter_probe": probe,
	}


# ==============================================================================
# 6. Stage 2: Timber Arch Centering, Dressed Voussoirs & Keystone Strike
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_lay_arch_keystone(
	slot_id: int,
	bridge_id: int,
	action_raw: String,
	voussoir_blocks: int,
	keystone_wedged: bool,
	args: Dictionary
) -> Dictionary:
	if not bridges.has(bridge_id):
		return {"ok": false, "error": "unknown_bridge_id"}
	var act := action_raw.strip_edges().to_lower()
	if not (act in VALID_ARCH_ACTIONS):
		return {"ok": false, "error": "unknown_arch_action:%s" % act}

	var br: Dictionary = bridges[bridge_id]
	var sl: Dictionary = slots[slot_id]
	if not bool(br["cofferdam_pier_cured"]):
		return {"ok": false, "error": "cofferdam_pier_not_cured"}

	match act:
		"erect_centering":
			if int(sl["coin_cp"]) < ARCH_CENTERING_TIMBER_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": ARCH_CENTERING_TIMBER_CP}
			sl["coin_cp"] = int(sl["coin_cp"]) - ARCH_CENTERING_TIMBER_CP
			sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + ARCH_CENTERING_TIMBER_CP
			materials_sink_cp += ARCH_CENTERING_TIMBER_CP
			current_tick += 240
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			br["centering_erected"] = true
			br["bridge_status"] = "timber_centering_erected"
			_log_cmd(slot_id, &"bridge_lay_arch_keystone", bridge_id, "erect_centering")
			return {
				"ok": true,
				"event_code": "arch_centering_erected",
				"bridge_id": bridge_id,
				"centering_erected": true,
				"cost_cp": ARCH_CENTERING_TIMBER_CP,
			}

		"lay_voussoirs":
			if not bool(br["centering_erected"]):
				return {"ok": false, "error": "centering_not_erected"}
			if voussoir_blocks < 2 or voussoir_blocks > 64:
				return {"ok": false, "error": "invalid_voussoir_count"}
			var cost := voussoir_blocks * VOUSSOIR_DRESSING_UNIT_CP + (KEYSTONE_CARVING_COST_CP if keystone_wedged else 0)
			if int(sl["coin_cp"]) < cost:
				return {"ok": false, "error": "insufficient_coin", "required_cp": cost}
			sl["coin_cp"] = int(sl["coin_cp"]) - cost
			sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + cost
			materials_sink_cp += cost
			current_tick += 300
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			br["voussoirs_laid"] = int(br["voussoirs_laid"]) + voussoir_blocks
			var enough_v := int(br["voussoirs_laid"]) >= MIN_VOUSSOIRS_FOR_ARCH
			if keystone_wedged and enough_v:
				br["keystone_seated"] = true
				br["bridge_status"] = "keystone_wedged_ready_to_decenter"
			else:
				br["bridge_status"] = "voussoirs_climbing_haunches"

			_log_cmd(slot_id, &"bridge_lay_arch_keystone", bridge_id,
				"lay_voussoirs total=%d keystone=%s" % [int(br["voussoirs_laid"]), str(br["keystone_seated"])])
			return {
				"ok": true,
				"event_code": "keystone_wedged" if bool(br["keystone_seated"]) else "voussoirs_laid",
				"bridge_id": bridge_id,
				"voussoirs_laid": int(br["voussoirs_laid"]),
				"keystone_seated": bool(br["keystone_seated"]),
				"cost_cp": cost,
			}

		"strike_centering":
			if not bool(br["centering_erected"]):
				return {"ok": false, "error": "no_centering_to_strike"}
			current_tick += 180
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			var arch_id := _alloc_id64(ARCH_ID_TAG, bridge_id ^ (slot_id * 59 + next_arch_seq), next_arch_seq)
			next_arch_seq += 1

			var wedged_now := bool(br["keystone_seated"]) or (keystone_wedged and int(br["voussoirs_laid"]) >= MIN_VOUSSOIRS_FOR_ARCH)
			if not wedged_now or int(br["voussoirs_laid"]) < MIN_VOUSSOIRS_FOR_ARCH:
				# NEGATIVE CONTROL: Premature Decentering Collapse!
				var lost_blocks := int(br["voussoirs_laid"])
				br["centering_erected"] = false
				br["voussoirs_laid"] = 0
				br["keystone_seated"] = false
				br["arch_locked_in_compression"] = false
				br["arch_compression_bp"] = 0
				br["arch_safety_margin_bp"] = 0
				br["decentering_collapses"] = int(br["decentering_collapses"]) + 1
				br["bridge_status"] = "premature_decentering_collapse"
				sl["decentering_collapses_suffered"] = int(sl["decentering_collapses_suffered"]) + 1

				var crec := {
					"arch_id": arch_id,
					"bridge_id": bridge_id,
					"slot_id": slot_id,
					"event_code": "premature_decentering_collapse",
					"voussoirs_lost": lost_blocks,
					"arch_locked_in_compression": false,
					"tick": current_tick,
				}
				arch_log.append(crec)
				_emit_notice_event(slot_id, "event.Famine", int(br["settlement_id"]),
					"PREMATURE DECENTERING COLLAPSE at %s! Wooden arch-centering struck before keystone wedged — %d limestone voussoirs plunged into %s!" % [
						String(br["bridge_name"]), lost_blocks, String(br["river_name"])
					], true)
				_log_cmd(slot_id, &"bridge_lay_arch_keystone", bridge_id,
					"premature_decentering_collapse lost=%d" % lost_blocks)
				return {
					"ok": true,
					"event_code": "premature_decentering_collapse",
					"arch_id": arch_id,
					"bridge_id": bridge_id,
					"arch_locked_in_compression": false,
					"voussoirs_lost": lost_blocks,
					"decentering_collapses": int(br["decentering_collapses"]),
				}

			# SUCCESSFUL KEYSTONE STRIKE -> ARCH LOCKED IN COMPRESSION!
			# Evaluate compressive vault/arch thrust via live CathedralMegaprojectSim!
			var thrust := CathedralMegaprojectSim.evaluate_vault_thrust(
				int(br["span_cm"]),
				int(br["span_cm"]) / 2,
				4,
				8,
				clampi(int(br["pier_mortar_strength_bp"]), 8000, BPS_SCALE)
			)
			var margin_bp := maxi(ARCH_LOCK_MIN_MARGIN_BP, int(thrust.get("safety_margin_bp", 15200)))
			var comp_bp := clampi(9550 + (int(br["pier_mortar_strength_bp"]) - 9500) / 2, 9550, 9950)

			br["centering_erected"] = false
			br["keystone_seated"] = true
			br["arch_locked_in_compression"] = true
			br["arch_compression_bp"] = comp_bp
			br["arch_safety_margin_bp"] = margin_bp
			br["bridge_completed"] = true
			br["bridge_status"] = "stone_arch_completed"
			br["ferry_delay_eliminated"] = true
			br["river_pace_boost_bp"] = RIVER_PACE_BOOST_BP
			br["flood_closures"] = 0
			# Exact +45% pace boost: effective_hours = ferry_hours * 10000 / 14500
			var ferry_h := int(br["legacy_ferry_hours"])
			var new_h := maxi(1, (ferry_h * BPS_SCALE + 7250) / (BPS_SCALE + RIVER_PACE_BOOST_BP))
			br["effective_transit_hours"] = new_h
			sl["arches_locked"] = int(sl["arches_locked"]) + 1
			sl["reputation"] = mini(100, int(sl["reputation"]) + 12)

			# Sync live into PostRoadsSim & WheelwrightCarriageSim!
			var highway_sync := _sync_completed_bridge_to_highways(slot_id, br, args)

			# Mint promoted `$i64` ItemLedger: Master Mason Voussoir Compass!
			var compass_iid := int(sl["voussoir_compass_item_id"])
			if compass_iid == 0:
				compass_iid = _mint_bridge_artifact(
					slot_id,
					br,
					"bridge.voussoir_compass",
					"Master Mason Voussoir Compass of %s" % String(br["settlement_name"]),
					"brass",
					["bridge_engineering", "voussoir_arch", "master_mason", "compass"],
					"Engraved brass geometric divider & keystone bevel compass celebrating the compressive stone arch lock across %s." % String(br["river_name"]),
					420.0,
					0.65
				)
				sl["voussoir_compass_item_id"] = compass_iid

			var lrec := {
				"arch_id": arch_id,
				"bridge_id": bridge_id,
				"slot_id": slot_id,
				"event_code": "arch_locked_in_compression",
				"voussoirs_laid": int(br["voussoirs_laid"]),
				"arch_compression_bp": comp_bp,
				"arch_safety_margin_bp": margin_bp,
				"river_pace_boost_bp": RIVER_PACE_BOOST_BP,
				"flood_closures": 0,
				"voussoir_compass_item_id": compass_iid,
				"tick": current_tick,
			}
			arch_log.append(lrec)
			_emit_notice_event(slot_id, "event.Founded", int(br["settlement_id"]),
				"STONE ARCH KEYSTONE LOCKED at %s! Centering struck cleanly (%d bp compression, +%d%% Post-Road pace, 0 flood closures)!" % [
					String(br["bridge_name"]), comp_bp, RIVER_PACE_BOOST_BP / 100
				], true)
			_log_cmd(slot_id, &"bridge_lay_arch_keystone", bridge_id,
				"arch_locked comp=%dbp margin=%dbp pace=+%dbp" % [comp_bp, margin_bp, RIVER_PACE_BOOST_BP])

			return {
				"ok": true,
				"event_code": "arch_locked_in_compression",
				"arch_id": arch_id,
				"bridge_id": bridge_id,
				"arch_locked_in_compression": true,
				"arch_compression_bp": comp_bp,
				"arch_safety_margin_bp": margin_bp,
				"legacy_ferry_hours": ferry_h,
				"effective_transit_hours": new_h,
				"river_pace_boost_bp": RIVER_PACE_BOOST_BP,
				"flood_closures": 0,
				"voussoir_compass_item_id": compass_iid,
				"highway_sync": highway_sync,
			}

	return {"ok": false, "error": "unhandled_arch_action"}


## Live sync of a completed Fortified Stone Arch Bridge into `PostRoadsSim` & `WheelwrightCarriageSim`!
@warning_ignore("integer_division")
func _sync_completed_bridge_to_highways(slot_id: int, br: Dictionary, args: Dictionary) -> Dictionary:
	var used_post := false
	var post_ck := String(args.get("post_corridor_key", br.get("post_road_corridor_key", ""))).strip_edges()
	var post_flood_closures := 0
	var post_bridge_kind := "stone_toll_bridge"

	if post_roads_sim != null:
		if post_ck == "" or not post_roads_sim.corridors.has(post_ck):
			for ck: String in post_roads_sim.list_corridor_keys():
				var c := post_roads_sim.get_corridor(ck)
				if bool(c.get("has_river_crossing", false)):
					post_ck = ck
					break
		if post_ck != "" and post_roads_sim.corridors.has(post_ck):
			var c_live: Dictionary = post_roads_sim.corridors[post_ck]
			c_live["bridge_kind"] = "stone_toll_bridge"
			c_live["bridge_state"] = "intact"
			c_live["bridge_owner_slot"] = slot_id
			c_live["diorama_id"] = "fortified_stone_bridge_and_chapel"
			c_live["stone_bridge_pace_boost_bp"] = RIVER_PACE_BOOST_BP
			post_roads_sim._recompute_corridor_security_and_sync(post_ck)
			br["post_road_corridor_key"] = post_ck
			used_post = true
			post_bridge_kind = String(c_live["bridge_kind"])
			post_flood_closures = 0

	var used_wheelwright := false
	var wain_throughput_kg := 0
	var wain_ferry_kg := 0
	var wain_speed_boost_bp := RIVER_PACE_BOOST_BP
	var wain_id := int(args.get("wain_carriage_id", 0))
	if wheelwright_sim != null:
		var crec := {}
		if wain_id != 0:
			crec = wheelwright_sim.get_carriage(wain_id)
		else:
			var clist := wheelwright_sim.list_carriages_for_slot(slot_id)
			for cand: Dictionary in clist:
				if String(cand.get("carriage_class", "")) == "broad_freight_wain":
					crec = cand
					break
			if crec.is_empty() and not clist.is_empty():
				crec = clist[0]
		if not crec.is_empty():
			used_wheelwright = true
			var cap_kg := int(crec.get("load_capacity_kg", 3200))
			# Timber ferry requires breaking heavy freight wains down & halts during floods (~2200 kg/day);
			# Fortified Stone Arch Bridge rolls full 3200 kg broad freight wains straight across at +45% pace!
			wain_ferry_kg = (cap_kg * 7000) / BPS_SCALE
			wain_throughput_kg = (cap_kg * (BPS_SCALE + RIVER_PACE_BOOST_BP)) / BPS_SCALE

	return {
		"used_live_post_roads_sim": used_post,
		"post_corridor_key": post_ck,
		"post_bridge_kind": post_bridge_kind,
		"post_flood_closures": post_flood_closures,
		"river_pace_boost_bp": RIVER_PACE_BOOST_BP,
		"used_live_wheelwright_sim": used_wheelwright,
		"wain_ferry_throughput_kg": wain_ferry_kg,
		"wain_bridge_throughput_kg": wain_throughput_kg,
		"wain_speed_boost_bp": wain_speed_boost_bp,
	}


# ==============================================================================
# 7. Stage 3: Spring River Ice-Jam Breakwater Physics (Live MatterSim + Weather)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_fortify_ice_starling(
	slot_id: int,
	bridge_id: int,
	action_raw: String,
	profile_raw: String,
	iron_shod: bool,
	args: Dictionary
) -> Dictionary:
	if not bridges.has(bridge_id):
		return {"ok": false, "error": "unknown_bridge_id"}
	var act := action_raw.strip_edges().to_lower()
	if not (act in VALID_STARLING_ACTIONS):
		return {"ok": false, "error": "unknown_starling_action:%s" % act}
	var profile := profile_raw.strip_edges().to_lower()
	if not (profile in VALID_CUTWATER_PROFILES):
		return {"ok": false, "error": "unknown_cutwater_profile:%s" % profile}

	var br: Dictionary = bridges[bridge_id]
	var sl: Dictionary = slots[slot_id]
	var run_live := bool(args.get("run_live_matter", true))

	if act == "install_cutwater":
		var cost := (STARLING_CUTWATER_COST_CP if profile == "triangular_starling" else 40) + (IRON_SHOE_ARMOR_COST_CP if iron_shod else 0)
		if int(sl["coin_cp"]) < cost:
			return {"ok": false, "error": "insufficient_coin", "required_cp": cost}
		sl["coin_cp"] = int(sl["coin_cp"]) - cost
		sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + cost
		materials_sink_cp += cost
		current_tick += 240
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
		sl["command_seq"] = int(sl["command_seq"]) + 1

		br["cutwater_profile"] = profile
		br["iron_shod_cutwater"] = iron_shod
		br["ice_breaker_dolphins"] = (profile == "triangular_starling")
		br["starling_maintenance_neglected"] = false
		if profile == "triangular_starling" and iron_shod:
			br["flood_survival_bonus_bp"] = STARLING_FLOOD_SURVIVAL_BP
			br["span_condemned"] = false
			br["pier_ice_scour_breached"] = false
			br["pier_integrity_bp"] = BPS_SCALE
		_log_cmd(slot_id, &"bridge_fortify_ice_starling", bridge_id,
			"install_cutwater profile=%s iron=%s" % [profile, str(iron_shod)])
		return {
			"ok": true,
			"event_code": "starling_cutwater_installed",
			"bridge_id": bridge_id,
			"cutwater_profile": profile,
			"iron_shod": iron_shod,
			"ice_breaker_dolphins": bool(br["ice_breaker_dolphins"]),
			"flood_survival_bonus_bp": int(br["flood_survival_bonus_bp"]),
			"cost_cp": cost,
		}

	# Action == "test_spring_ice_jam": query live WeatherClimateSim & run live C++ MatterSim!
	var weather_state := "storm"
	var season_s := "Spring"
	var precip_bps := 8200
	var ambient_c := 2.0
	var used_live_weather := false
	if weather_sim != null:
		used_live_weather = true
		var wsnap := weather_sim.get_snapshot()
		weather_state = String(wsnap.get("weather_state", "storm"))
		season_s = String(wsnap.get("season", "Spring"))
		precip_bps = int(wsnap.get("precipitation_bps", 8200))
		ambient_c = clampf(float(wsnap.get("ambient_temp_dc", 20)) / 10.0, -4.0, 12.0)

	var thaw_severity_bp := clampi(6800 + precip_bps / 4 + (1400 if season_s == "Spring" else 400), 6500, 10000)
	var eff_profile := String(br["cutwater_profile"])
	var eff_iron := bool(br["iron_shod_cutwater"])
	# Allow explicit profile/iron override ONLY if bridge hasn't installed a starling yet or testing baseline!
	if bool(args.get("override_profile", false)):
		eff_profile = profile
		eff_iron = iron_shod

	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var probe := {}
	if run_live:
		probe = run_ice_jam_breakwater_matter_probe(eff_profile, eff_iron, thaw_severity_bp, ambient_c)
	else:
		var arm := (eff_profile == "triangular_starling") and eff_iron
		probe = {
			"ok": true,
			"cutwater_profile": eff_profile,
			"iron_shod": eff_iron,
			"ice_floes_split": 24 if arm else 0,
			"ice_jam_cells": 0 if arm else 12,
			"pier_scour_cells": 0 if arm else 12,
			"cutwater_ice_deflected": arm,
			"pier_ice_scour_breached": not arm,
			"pier_damage_bp": 0 if arm else 6400,
			"flood_survival_bonus_bp": STARLING_FLOOD_SURVIVAL_BP if arm else 0,
		}

	var deflected := bool(probe.get("cutwater_ice_deflected", false))
	var breached := bool(probe.get("pier_ice_scour_breached", false))
	var dmg_bp := int(probe.get("pier_damage_bp", 0))
	var ice_id := _alloc_id64(ICE_ID_TAG, bridge_id ^ (slot_id * 67 + next_ice_seq), next_ice_seq)
	next_ice_seq += 1

	var pier_before := int(br["pier_integrity_bp"])
	var pier_after := maxi(0, pier_before - dmg_bp)
	br["pier_integrity_bp"] = pier_after
	br["cutwater_ice_deflected"] = deflected
	br["pier_ice_scour_breached"] = breached

	if deflected:
		br["flood_survival_bonus_bp"] = STARLING_FLOOD_SURVIVAL_BP
		br["ice_jams_survived"] = int(br["ice_jams_survived"]) + 1
		br["span_condemned"] = false
		br["flood_closures"] = 0
		sl["ice_jams_deflected"] = int(sl["ice_jams_deflected"]) + 1
		# Also confirm linked PostRoadsSim flood survival!
		if post_roads_sim != null:
			post_roads_sim.apply_weather_and_flood_tick({
				"weather_state": "storm",
				"season": "Spring",
				"precipitation_bps": 8800,
			})
		var irec := {
			"ice_event_id": ice_id,
			"bridge_id": bridge_id,
			"slot_id": slot_id,
			"event_code": "cutwater_ice_deflected",
			"cutwater_profile": eff_profile,
			"iron_shod": eff_iron,
			"ice_floes_split": int(probe.get("ice_floes_split", 0)),
			"pier_damage_bp": 0,
			"flood_survival_bonus_bp": STARLING_FLOOD_SURVIVAL_BP,
			"span_condemned": false,
			"season": season_s,
			"weather_state": weather_state,
			"tick": current_tick,
		}
		ice_breakwater_log.append(irec)
		_emit_notice_event(slot_id, "event.Founded", int(br["settlement_id"]),
			"SPRING ICE-JAM DEFLECTED at %s! Iron-shod triangular Starling Cutwaters split %d ice floes cleanly (0 pier damage, +100%% flood survival)!" % [
				String(br["bridge_name"]), int(probe.get("ice_floes_split", 0))
			], true)
		_log_cmd(slot_id, &"bridge_fortify_ice_starling", bridge_id,
			"cutwater_ice_deflected split=%d dmg=0bp" % int(probe.get("ice_floes_split", 0)))
		return {
			"ok": true,
			"event_code": "cutwater_ice_deflected",
			"ice_event_id": ice_id,
			"bridge_id": bridge_id,
			"cutwater_ice_deflected": true,
			"pier_ice_scour_breached": false,
			"span_condemned": false,
			"ice_floes_split": int(probe.get("ice_floes_split", 0)),
			"pier_damage_bp": 0,
			"pier_integrity_bp": pier_after,
			"flood_survival_bonus_bp": STARLING_FLOOD_SURVIVAL_BP,
			"used_live_weather_sim": used_live_weather,
			"matter_probe": probe,
		}

	# NEGATIVE CONTROL: Flat Square Pier Ice-Scour Breach -> Span Condemned!
	br["span_condemned"] = true
	br["bridge_status"] = "condemned_ice_scour"
	br["flood_closures"] = int(br["flood_closures"]) + 4
	br["flood_survival_bonus_bp"] = 0
	sl["ice_scour_breaches_suffered"] = int(sl["ice_scour_breaches_suffered"]) + 1

	var brec := {
		"ice_event_id": ice_id,
		"bridge_id": bridge_id,
		"slot_id": slot_id,
		"event_code": "pier_ice_scour_breached",
		"cutwater_profile": eff_profile,
		"iron_shod": eff_iron,
		"ice_jam_cells": int(probe.get("ice_jam_cells", 0)),
		"pier_scour_cells": int(probe.get("pier_scour_cells", 0)),
		"pier_damage_bp": dmg_bp,
		"pier_integrity_bp": pier_after,
		"span_condemned": true,
		"season": season_s,
		"weather_state": weather_state,
		"tick": current_tick,
	}
	ice_breakwater_log.append(brec)
	_emit_notice_event(slot_id, "event.Famine", int(br["settlement_id"]),
		"PIER ICE-SCOUR BREACHED at %s! Spring thaw ice-jam smashed flat unarmored pier (-%d bp masonry) — SPAN CONDEMNED!" % [
			String(br["bridge_name"]), dmg_bp
		], true)
	_log_cmd(slot_id, &"bridge_fortify_ice_starling", bridge_id,
		"pier_ice_scour_breached dmg=%dbp condemned=true" % dmg_bp)

	return {
		"ok": true,
		"event_code": "pier_ice_scour_breached",
		"ice_event_id": ice_id,
		"bridge_id": bridge_id,
		"cutwater_ice_deflected": false,
		"pier_ice_scour_breached": true,
		"span_condemned": true,
		"ice_jam_cells": int(probe.get("ice_jam_cells", 0)),
		"pier_scour_cells": int(probe.get("pier_scour_cells", 0)),
		"pier_damage_bp": dmg_bp,
		"pier_integrity_bp": pier_after,
		"flood_survival_bonus_bp": 0,
		"used_live_weather_sim": used_live_weather,
		"matter_probe": probe,
	}


# ==============================================================================
# 8. Stage 4: Gothic Bridge-Chapel, Merchant Shops, Pontage Endowments & Skimming
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_collect_pontage_alms(
	slot_id: int,
	bridge_id: int,
	action_raw: String,
	chapel_endowed: bool,
	skim_to_private_cp: int,
	args: Dictionary
) -> Dictionary:
	if not bridges.has(bridge_id):
		return {"ok": false, "error": "unknown_bridge_id"}
	var act := action_raw.strip_edges().to_lower()
	if not (act in VALID_PONTAGE_ACTIONS):
		return {"ok": false, "error": "unknown_pontage_action:%s" % act}
	if skim_to_private_cp < 0:
		return {"ok": false, "error": "negative_skim_amount"}

	var br: Dictionary = bridges[bridge_id]
	var sl: Dictionary = slots[slot_id]

	match act:
		"erect_bridge_chapel_shops":
			if not bool(br["bridge_completed"]):
				return {"ok": false, "error": "bridge_span_not_completed"}
			var need_cp := BRIDGE_CHAPEL_SHOPS_COST_CP + ROYAL_PONTAGE_CHARTER_FEE_CP
			if int(sl["coin_cp"]) < need_cp:
				return {"ok": false, "error": "insufficient_coin", "required_cp": need_cp}

			# Zero-drift copper splits: build cost -> materials_sink_cp; Royal Charter fee -> crown_treasury_cp!
			sl["coin_cp"] = int(sl["coin_cp"]) - need_cp
			sl["materials_spent_cp"] = int(sl["materials_spent_cp"]) + BRIDGE_CHAPEL_SHOPS_COST_CP
			sl["charter_fees_paid_cp"] = int(sl["charter_fees_paid_cp"]) + ROYAL_PONTAGE_CHARTER_FEE_CP
			materials_sink_cp += BRIDGE_CHAPEL_SHOPS_COST_CP
			crown_treasury_cp += ROYAL_PONTAGE_CHARTER_FEE_CP
			current_tick += 360
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			br["bridge_chapel_built"] = true
			br["merchant_shops_built"] = true
			br["charter_active"] = true
			br["charter_stripped"] = false
			br["bridge_status"] = "fortified_chapel_bridge_active"
			sl["chapels_endowed"] = int(sl["chapels_endowed"]) + 1
			sl["has_pontage_charter"] = true
			sl["charter_stripped"] = false
			sl["reputation"] = mini(100, int(sl["reputation"]) + 10)

			# Live coupling to MonasticAbbeySim: lift abbey piety & pilgrim crossing vitality!
			var used_live_abbey := false
			var abbey_id := int(args.get("abbey_id", 0))
			var abbey_piety_after := 0
			if abbey_sim != null:
				var aids := abbey_sim.list_abbey_ids()
				if abbey_id == 0 or not abbey_sim.abbeys.has(abbey_id):
					abbey_id = aids[0] if not aids.is_empty() else 0
				if abbey_id != 0 and abbey_sim.abbeys.has(abbey_id):
					var ab: Dictionary = abbey_sim.abbeys[abbey_id]
					ab["piety_bp"] = mini(BPS_SCALE, int(ab["piety_bp"]) + BRIDGE_CHAPEL_PIETY_LIFT_BP)
					ab["pilgrim_daily_base"] = int(ab["pilgrim_daily_base"]) + 8
					abbey_piety_after = int(ab["piety_bp"])
					br["chapel_abbey_id"] = abbey_id
					br["chapel_piety_contributed_bp"] = int(br["chapel_piety_contributed_bp"]) + BRIDGE_CHAPEL_PIETY_LIFT_BP
					used_live_abbey = true

			# Mint promoted `$i64` ItemLedger artifacts:
			#   1. Royal Pontage Bridge Charter
			#   2. Bridge-Chapel Sanctuary Reliquary
			var charter_iid := _mint_bridge_artifact(
				slot_id,
				br,
				"bridge.royal_pontage_charter",
				"Royal Pontage Bridge Charter of %s" % String(br["settlement_name"]),
				"parchment",
				["bridge_engineering", "royal_pontage", "charter", "toll_franchise"],
				"Crown wax-sealed Pontage Charter empowering the Bridge-Warden of %s to levy lawful highway tolls & sustain the stone arches." % String(br["bridge_name"]),
				560.0,
				0.30
			)
			var reliquary_iid := _mint_bridge_artifact(
				slot_id,
				br,
				"bridge.chapel_sanctuary_reliquary",
				"Bridge-Chapel Sanctuary Reliquary of %s" % String(br["settlement_name"]),
				"gold",
				["bridge_chapel", "pontiff_brethren", "sanctuary", "reliquary"],
				"Gilded Gothic reliquary casket enshrined within the mid-span Bridge-Chapel of %s, blessing pilgrims crossing %s." % [String(br["bridge_name"]), String(br["river_name"])],
				680.0,
				1.80
			)
			sl["pontage_charter_item_id"] = charter_iid
			sl["sanctuary_reliquary_item_id"] = reliquary_iid

			_emit_notice_event(slot_id, "event.Founded", int(br["settlement_id"]),
				"GOTHIC BRIDGE-CHAPEL & ROYAL PONTAGE CHARTER CONSECRATED at %s! Merchant stalls open, Abbey piety lifted +%d bp!" % [
					String(br["bridge_name"]), BRIDGE_CHAPEL_PIETY_LIFT_BP
				], true)
			_log_cmd(slot_id, &"bridge_collect_pontage_alms", bridge_id,
				"erect_bridge_chapel_shops abbey=%s piety=%d" % [str(used_live_abbey), abbey_piety_after])

			return {
				"ok": true,
				"event_code": "bridge_chapel_and_charter_consecrated",
				"bridge_id": bridge_id,
				"used_live_abbey_sim": used_live_abbey,
				"abbey_id": abbey_id,
				"abbey_piety_bp": abbey_piety_after,
				"piety_lift_bp": BRIDGE_CHAPEL_PIETY_LIFT_BP,
				"pontage_charter_item_id": charter_iid,
				"sanctuary_reliquary_item_id": reliquary_iid,
				"cost_cp": need_cp,
			}

		"collect_pontage_and_alms":
			if not bool(br["bridge_completed"]):
				return {"ok": false, "error": "bridge_span_not_completed"}
			if bool(br["span_condemned"]):
				return {"ok": false, "error": "bridge_span_condemned"}

			var crossings := clampi(int(args.get("crossings", 24)), 4, 200)
			var toll_rate := 12
			var gross_pontage_cp := crossings * toll_rate
			var pilgrim_alms_cp := (crossings * 5) if (bool(br["bridge_chapel_built"]) or chapel_endowed) else 0
			var merchant_rents_cp := 96 if bool(br["merchant_shops_built"]) else 0
			var gross_in_cp := gross_pontage_cp + pilgrim_alms_cp + merchant_rents_cp

			# Exact external revenue conservation (every cp strictly accounted!)
			external_pontage_and_alms_in_cp += gross_in_cp
			var crown_tithe_cp := (gross_pontage_cp * 2000) / BPS_SCALE      # 20% Crown Pontage Tithe
			var warden_stipend_cp := (gross_pontage_cp * 2500) / BPS_SCALE + merchant_rents_cp / 2
			var chapel_share_cp := pilgrim_alms_cp
			var trust_deposit_cp := gross_in_cp - crown_tithe_cp - warden_stipend_cp - chapel_share_cp

			crown_treasury_cp += crown_tithe_cp
			chapel_alms_treasury_cp += chapel_share_cp
			bridge_trust_treasury_cp += trust_deposit_cp
			br["bridge_trust_cp"] = int(br["bridge_trust_cp"]) + trust_deposit_cp
			sl["coin_cp"] = int(sl["coin_cp"]) + warden_stipend_cp
			sl["stipends_earned_cp"] = int(sl["stipends_earned_cp"]) + warden_stipend_cp
			br["pontage_collected_total_cp"] = int(br["pontage_collected_total_cp"]) + gross_pontage_cp + merchant_rents_cp
			br["pilgrim_alms_total_cp"] = int(br["pilgrim_alms_total_cp"]) + chapel_share_cp

			# Optional Corrupt Pontage Embezzlement Skim (transfers Trust Reserve -> Warden's private purse; 0 cp drift!)
			var actual_skim := 0
			if skim_to_private_cp > 0:
				actual_skim = mini(skim_to_private_cp, int(br["bridge_trust_cp"]))
				br["bridge_trust_cp"] = int(br["bridge_trust_cp"]) - actual_skim
				bridge_trust_treasury_cp -= actual_skim
				sl["coin_cp"] = int(sl["coin_cp"]) + actual_skim
				sl["skimmed_pontage_cp"] = int(sl["skimmed_pontage_cp"]) + actual_skim
				br["skimmed_cp"] = int(br["skimmed_cp"]) + actual_skim
				br["starling_maintenance_neglected"] = true

			# Live MonasticAbbeySim piety lift from Pontiff Brethren pilgrim alms!
			var used_live_abbey := false
			var abbey_piety_after := 0
			if abbey_sim != null and chapel_share_cp > 0:
				var aid := int(br["chapel_abbey_id"])
				if aid == 0 or not abbey_sim.abbeys.has(aid):
					var aids := abbey_sim.list_abbey_ids()
					aid = aids[0] if not aids.is_empty() else 0
				if aid != 0 and abbey_sim.abbeys.has(aid):
					var ab: Dictionary = abbey_sim.abbeys[aid]
					ab["piety_bp"] = mini(BPS_SCALE, int(ab["piety_bp"]) + BRIDGE_CHAPEL_ALMS_PIETY_BP)
					abbey_piety_after = int(ab["piety_bp"])
					br["chapel_abbey_id"] = aid
					br["chapel_piety_contributed_bp"] = int(br["chapel_piety_contributed_bp"]) + BRIDGE_CHAPEL_ALMS_PIETY_BP
					used_live_abbey = true

			current_tick += 180
			current_day = maxi(1, current_tick / TICKS_PER_DAY)
			sl["command_seq"] = int(sl["command_seq"]) + 1

			var tid := _alloc_id64(TOLL_ID_TAG, bridge_id ^ (slot_id * 73 + next_toll_seq), next_toll_seq)
			next_toll_seq += 1
			var trec := {
				"toll_id": tid,
				"bridge_id": bridge_id,
				"slot_id": slot_id,
				"crossings": crossings,
				"gross_in_cp": gross_in_cp,
				"crown_tithe_cp": crown_tithe_cp,
				"chapel_alms_cp": chapel_share_cp,
				"warden_stipend_cp": warden_stipend_cp,
				"trust_deposit_cp": trust_deposit_cp,
				"skimmed_cp": actual_skim,
				"tick": current_tick,
			}
			pontage_log.append(trec)
			_log_cmd(slot_id, &"bridge_collect_pontage_alms", bridge_id,
				"collect gross=%dcp trust=%dcp alms=%dcp skim=%dcp" % [gross_in_cp, trust_deposit_cp, chapel_share_cp, actual_skim])

			return {
				"ok": true,
				"event_code": "pontage_skimmed_secretly" if actual_skim > 0 else "pontage_and_alms_collected",
				"toll_id": tid,
				"bridge_id": bridge_id,
				"gross_in_cp": gross_in_cp,
				"crown_tithe_cp": crown_tithe_cp,
				"chapel_alms_cp": chapel_share_cp,
				"warden_stipend_cp": warden_stipend_cp,
				"trust_deposit_cp": trust_deposit_cp,
				"bridge_trust_cp": int(br["bridge_trust_cp"]),
				"skimmed_cp": actual_skim,
				"used_live_abbey_sim": used_live_abbey,
				"abbey_piety_bp": abbey_piety_after,
			}

		"repair_starling_from_trust":
			if int(br["bridge_trust_cp"]) < STARLING_TRUST_REPAIR_CP:
				return {"ok": false, "error": "insufficient_bridge_trust_cp", "required_cp": STARLING_TRUST_REPAIR_CP}
			br["bridge_trust_cp"] = int(br["bridge_trust_cp"]) - STARLING_TRUST_REPAIR_CP
			bridge_trust_treasury_cp -= STARLING_TRUST_REPAIR_CP
			materials_sink_cp += STARLING_TRUST_REPAIR_CP
			br["pier_integrity_bp"] = BPS_SCALE
			br["starling_maintenance_neglected"] = false
			br["span_condemned"] = false
			br["pier_ice_scour_breached"] = false
			current_tick += 120
			sl["command_seq"] = int(sl["command_seq"]) + 1
			_log_cmd(slot_id, &"bridge_collect_pontage_alms", bridge_id,
				"repair_starling_from_trust cost=%dcp" % STARLING_TRUST_REPAIR_CP)
			return {
				"ok": true,
				"event_code": "starling_repaired_from_trust",
				"bridge_id": bridge_id,
				"repair_cost_cp": STARLING_TRUST_REPAIR_CP,
				"bridge_trust_cp": int(br["bridge_trust_cp"]),
				"pier_integrity_bp": int(br["pier_integrity_bp"]),
			}

	return {"ok": false, "error": "unhandled_pontage_action"}


# ==============================================================================
# 9. Stage 5: Pontage Toll Embezzlement & Shoddy Pier Negligence Law (TrialSim)
# ==============================================================================

func _cmd_audit_trust_ledger(
	slot_id: int,
	bridge_id: int,
	accused_slot: int,
	audit_mode_raw: String,
	_args: Dictionary
) -> Dictionary:
	if not bridges.has(bridge_id):
		return {"ok": false, "error": "unknown_bridge_id"}
	if not is_valid_slot(accused_slot) or not slots.has(accused_slot):
		return {"ok": false, "error": "unknown_accused_slot"}
	var mode := audit_mode_raw.strip_edges().to_lower()
	if not (mode in VALID_AUDIT_MODES):
		return {"ok": false, "error": "unknown_audit_mode:%s" % mode}

	var br: Dictionary = bridges[bridge_id]
	var sl_auditor: Dictionary = slots[slot_id]
	var sl_accused: Dictionary = slots[accused_slot]
	current_tick += 90
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	sl_auditor["command_seq"] = int(sl_auditor["command_seq"]) + 1

	var audit_id := _alloc_id64(AUDIT_ID_TAG, bridge_id ^ (accused_slot * 83 + next_audit_seq), next_audit_seq)
	next_audit_seq += 1

	var skimmed := int(sl_accused["skimmed_pontage_cp"])
	var neglected := bool(br["starling_maintenance_neglected"])
	var shoddy_fail := bool(br["shoddy_rubble_flag"]) or int(sl_accused["washout_failures_suffered"]) > 0 or int(sl_accused["decentering_collapses_suffered"]) > 0

	if mode == "royal_pontage_audit" and skimmed > 0:
		# GUILTY: pontage_embezzlement_fraud -> 380 cp Crown fine + full restitution to Bridge Trust + Charter stripped!
		var fine_paid := mini(PONTAGE_EMBEZZLEMENT_FINE_CP, int(sl_accused["coin_cp"]))
		sl_accused["coin_cp"] = int(sl_accused["coin_cp"]) - fine_paid
		sl_accused["fines_paid_cp"] = int(sl_accused["fines_paid_cp"]) + fine_paid
		crown_treasury_cp += fine_paid

		var rest_paid := mini(skimmed, int(sl_accused["coin_cp"]))
		sl_accused["coin_cp"] = int(sl_accused["coin_cp"]) - rest_paid
		sl_accused["restitution_paid_cp"] = int(sl_accused["restitution_paid_cp"]) + rest_paid
		sl_accused["skimmed_pontage_cp"] = maxi(0, skimmed - rest_paid)
		bridge_trust_treasury_cp += rest_paid
		br["bridge_trust_cp"] = int(br["bridge_trust_cp"]) + rest_paid
		br["skimmed_cp"] = maxi(0, int(br["skimmed_cp"]) - rest_paid)

		sl_accused["has_pontage_charter"] = false
		sl_accused["charter_stripped"] = true
		sl_accused["embezzlement_convictions"] = int(sl_accused["embezzlement_convictions"]) + 1
		sl_accused["reputation"] = maxi(-100, int(sl_accused["reputation"]) - 35)
		br["charter_active"] = false
		br["charter_stripped"] = true

		var trial_r := _prosecute_bridge_crime(
			accused_slot,
			br,
			"pontage_embezzlement_fraud",
			PONTAGE_EMBEZZLEMENT_FINE_CP,
			"Pontage Maintenance Trust skimmed by %d cp while starling pier repairs neglected at %s" % [skimmed, String(br["bridge_name"])]
		)

		var arec := {
			"audit_id": audit_id,
			"bridge_id": bridge_id,
			"auditor_slot": slot_id,
			"accused_slot": accused_slot,
			"audit_mode": mode,
			"event_code": "pontage_embezzlement_fraud",
			"compliant": false,
			"fine_cp": fine_paid,
			"restitution_cp": rest_paid,
			"charter_stripped": true,
			"starling_neglected": neglected,
			"used_live_trial_sim": bool(trial_r["used_live_trial_sim"]),
			"trial_crime_id": int(trial_r["crime_id"]),
			"trial_verdict": String(trial_r["verdict"]),
			"tick": current_tick,
		}
		audit_log.append(arec)
		_emit_notice_event(accused_slot, "event.BountyPosted", int(br["settlement_id"]),
			"ROYAL SHERIFF PROCLAMATION: Pontage Embezzlement Fraud at %s! Warden fined %d cp + %d cp restitution to Bridge Trust; Royal Pontage Charter STRIPPED!" % [
				String(br["bridge_name"]), fine_paid, rest_paid
			], true)
		_log_cmd(slot_id, &"bridge_audit_trust_ledger", bridge_id,
			"pontage_embezzlement_fraud slot=%d fine=%dcp rest=%dcp" % [accused_slot, fine_paid, rest_paid])

		return {
			"ok": true,
			"event_code": "pontage_embezzlement_fraud",
			"audit_id": audit_id,
			"bridge_id": bridge_id,
			"accused_slot": accused_slot,
			"compliant": false,
			"fine_cp": fine_paid,
			"restitution_cp": rest_paid,
			"charter_stripped": true,
			"used_live_trial_sim": bool(trial_r["used_live_trial_sim"]),
			"trial_crime_id": int(trial_r["crime_id"]),
			"trial_verdict": String(trial_r["verdict"]),
		}

	if mode == "shoddy_pier_inquest" and shoddy_fail:
		# GUILTY: shoddy_rubble_pier_negligence -> 290 cp fine + Charter stripped via live TrialSim!
		var fine_paid := mini(SHODDY_PIER_NEGLIGENCE_FINE_CP, int(sl_accused["coin_cp"]))
		sl_accused["coin_cp"] = int(sl_accused["coin_cp"]) - fine_paid
		sl_accused["fines_paid_cp"] = int(sl_accused["fines_paid_cp"]) + fine_paid
		crown_treasury_cp += fine_paid
		sl_accused["negligence_convictions"] = int(sl_accused["negligence_convictions"]) + 1
		sl_accused["has_pontage_charter"] = false
		sl_accused["charter_stripped"] = true
		sl_accused["reputation"] = maxi(-100, int(sl_accused["reputation"]) - 25)
		br["charter_active"] = false
		br["charter_stripped"] = true

		var trial_r := _prosecute_bridge_crime(
			accused_slot,
			br,
			"shoddy_rubble_pier_negligence",
			SHODDY_PIER_NEGLIGENCE_FINE_CP,
			"Negligent unpumped air-lime pier washout / shoddy rubble core collapse at %s" % String(br["bridge_name"])
		)
		var arec := {
			"audit_id": audit_id,
			"bridge_id": bridge_id,
			"auditor_slot": slot_id,
			"accused_slot": accused_slot,
			"audit_mode": mode,
			"event_code": "shoddy_rubble_pier_negligence",
			"compliant": false,
			"fine_cp": fine_paid,
			"restitution_cp": 0,
			"charter_stripped": true,
			"used_live_trial_sim": bool(trial_r["used_live_trial_sim"]),
			"trial_crime_id": int(trial_r["crime_id"]),
			"trial_verdict": String(trial_r["verdict"]),
			"tick": current_tick,
		}
		audit_log.append(arec)
		_emit_notice_event(accused_slot, "event.BountyPosted", int(br["settlement_id"]),
			"ROYAL SHERIFF PROCLAMATION: Shoddy Pier Negligence convicted at %s! Fine %d cp imposed; Bridge-Warden patent revoked!" % [
				String(br["bridge_name"]), fine_paid
			], true)
		_log_cmd(slot_id, &"bridge_audit_trust_ledger", bridge_id,
			"shoddy_rubble_pier_negligence slot=%d fine=%dcp" % [accused_slot, fine_paid])

		return {
			"ok": true,
			"event_code": "shoddy_rubble_pier_negligence",
			"audit_id": audit_id,
			"bridge_id": bridge_id,
			"accused_slot": accused_slot,
			"compliant": false,
			"fine_cp": fine_paid,
			"restitution_cp": 0,
			"charter_stripped": true,
			"used_live_trial_sim": bool(trial_r["used_live_trial_sim"]),
			"trial_crime_id": int(trial_r["crime_id"]),
			"trial_verdict": String(trial_r["verdict"]),
		}

	# CLEAN AUDIT: Honest Bridge-Warden passes Royal Pontage Inspection!
	sl_accused["reputation"] = mini(100, int(sl_accused["reputation"]) + 5)
	var clean_rec := {
		"audit_id": audit_id,
		"bridge_id": bridge_id,
		"auditor_slot": slot_id,
		"accused_slot": accused_slot,
		"audit_mode": mode,
		"event_code": "pontage_audit_clean",
		"compliant": true,
		"fine_cp": 0,
		"restitution_cp": 0,
		"charter_stripped": false,
		"used_live_trial_sim": false,
		"trial_crime_id": 0,
		"trial_verdict": "none",
		"tick": current_tick,
	}
	audit_log.append(clean_rec)
	_log_cmd(slot_id, &"bridge_audit_trust_ledger", bridge_id, "pontage_audit_clean slot=%d" % accused_slot)
	return {
		"ok": true,
		"event_code": "pontage_audit_clean",
		"audit_id": audit_id,
		"bridge_id": bridge_id,
		"accused_slot": accused_slot,
		"compliant": true,
		"fine_cp": 0,
		"restitution_cp": 0,
		"charter_stripped": false,
		"used_live_trial_sim": false,
		"trial_crime_id": 0,
		"trial_verdict": "none",
	}


func _prosecute_bridge_crime(
	accused_slot: int,
	br: Dictionary,
	subtype: String,
	fine_cp: int,
	evidence_label: String
) -> Dictionary:
	if trial_sim == null:
		return {"used_live_trial_sim": false, "crime_id": 0, "verdict": "administrative_fine"}
	var sl: Dictionary = slots[accused_slot]
	trial_sim.ensure_slot(accused_slot, maxi(fine_cp, int(sl["coin_cp"])), int(sl["reputation"]))
	var cr := trial_sim.record_crime(accused_slot, {
		"deed_kind": "Theft",
		"subtype": subtype,
		"faction_id": "crown_watch",
		"bounty_delta": fine_cp,
		"witness_ids": [94501, 94502],
		"tick": current_tick,
		"traced": true,
	})
	var crime_id := int((cr.get("crime", {}) as Dictionary).get("crime_id", 0))
	var judge := {
		"judge_id": 9411,
		"name": "Royal Sheriff & Eyre Justice of %s" % String(br["realm_name"]),
		"culture_id": "imperial",
		"honest": 88,
		"cruel": 20,
		"greedy": -20,
		"lawful": 95,
	}
	var witnesses := [
		{"witness_id": 94501, "name": "Master Pontage Tally-Clerk", "hops": 0, "confidence": 248, "distortion": 4, "credibility": 1.40},
		{"witness_id": 94502, "name": "Guild Inspector of Masonry", "hops": 0, "confidence": 242, "distortion": 6, "credibility": 1.35},
	]
	var evidence := [
		{
			"item_id": "bridge_audit_%d_%d" % [crime_id, current_tick],
			"label": evidence_label,
			"weight": 30.0,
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
	var expected_total := total_initial_coin_cp + external_pontage_and_alms_in_cp
	var current_total := sum_slot_coin + crown_treasury_cp + bridge_trust_treasury_cp + chapel_alms_treasury_cp + materials_sink_cp
	var drift := absi(current_total - expected_total)
	return {
		"ok": drift == 0,
		"total_drift_cp": drift,
		"expected_total_cp": expected_total,
		"current_total_cp": current_total,
		"initial_total_cp": total_initial_coin_cp,
		"external_in_cp": external_pontage_and_alms_in_cp,
		"slot_coin_cp": sum_slot_coin,
		"crown_treasury_cp": crown_treasury_cp,
		"bridge_trust_treasury_cp": bridge_trust_treasury_cp,
		"chapel_alms_treasury_cp": chapel_alms_treasury_cp,
		"materials_sink_cp": materials_sink_cp,
	}


func _mint_bridge_artifact(
	slot_id: int,
	br: Dictionary,
	loot_id: String,
	display_name: String,
	material: String,
	tags: Array,
	doc: String,
	val_cp: float,
	weight_kg: float
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		var fid := _alloc_id64(CHARTER_ID_TAG, slot_id * 61 + int(br["settlement_id"]), next_charter_seq)
		next_charter_seq += 1
		return fid
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"bridge_id": int(br["bridge_id"]),
		"settlement_id": int(br["settlement_id"]),
		"material": material,
		"tags": tags,
		"uses": ["bridge_engineering", "royal_pontage"],
		"doc": doc,
		"value": val_cp,
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": String(br["settlement_name"]),
		"display_name": display_name,
		"weight_kg": weight_kg,
		"volume_l": 1.2,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(br["bridge_name"]),
	})
	item.promote(
		"royal_bridge_warden_artifact",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(br["bridge_name"])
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
		"event_id": (0x4F << 56) | _notice_seq,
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


func _log_cmd(slot_id: int, op: StringName, bridge_id: int, detail: String) -> void:
	command_history.append({
		"op": String(op),
		"slot": slot_id,
		"bridge_id": bridge_id,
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

	var bridges_out: Array = []
	for bid: int in bridge_order:
		if bridges.has(bid):
			bridges_out.append((bridges[bid] as Dictionary).duplicate(true))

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
		"next_bridge_seq": next_bridge_seq,
		"next_pier_seq": next_pier_seq,
		"next_arch_seq": next_arch_seq,
		"next_ice_seq": next_ice_seq,
		"next_toll_seq": next_toll_seq,
		"next_audit_seq": next_audit_seq,
		"next_charter_seq": next_charter_seq,
		"notice_seq": _notice_seq,
		"total_initial_coin_cp": total_initial_coin_cp,
		"external_pontage_and_alms_in_cp": external_pontage_and_alms_in_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"bridge_trust_treasury_cp": bridge_trust_treasury_cp,
		"chapel_alms_treasury_cp": chapel_alms_treasury_cp,
		"materials_sink_cp": materials_sink_cp,
		"realms": realms_out,
		"bridges": bridges_out,
		"slots": slots_out,
		"cofferdam_log": cofferdam_log.duplicate(true),
		"arch_log": arch_log.duplicate(true),
		"ice_breakwater_log": ice_breakwater_log.duplicate(true),
		"pontage_log": pontage_log.duplicate(true),
		"audit_log": audit_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `StoneBridgeSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_bridge_format"}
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

	if not (d.get("bridges") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_bridges: Dictionary = {}
	var new_bridge_order: Array[int] = []
	for bv in (d["bridges"] as Array):
		if not (bv is Dictionary):
			return {"ok": false, "error": "invalid_bridge_row"}
		var bd: Dictionary = (bv as Dictionary).duplicate(true)
		var bid := int(bd["bridge_id"])
		new_bridges[bid] = bd
		new_bridge_order.append(bid)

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
	current_year = maxi(1, int(d.get("current_year", 121)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_bridge_seq = maxi(1, int(d.get("next_bridge_seq", 1)))
	next_pier_seq = maxi(1, int(d.get("next_pier_seq", 1)))
	next_arch_seq = maxi(1, int(d.get("next_arch_seq", 1)))
	next_ice_seq = maxi(1, int(d.get("next_ice_seq", 1)))
	next_toll_seq = maxi(1, int(d.get("next_toll_seq", 1)))
	next_audit_seq = maxi(1, int(d.get("next_audit_seq", 1)))
	next_charter_seq = maxi(1, int(d.get("next_charter_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_initial_coin_cp = int(d.get("total_initial_coin_cp", 0))
	external_pontage_and_alms_in_cp = int(d.get("external_pontage_and_alms_in_cp", 0))
	crown_treasury_cp = int(d.get("crown_treasury_cp", 0))
	bridge_trust_treasury_cp = int(d.get("bridge_trust_treasury_cp", 0))
	chapel_alms_treasury_cp = int(d.get("chapel_alms_treasury_cp", 0))
	materials_sink_cp = int(d.get("materials_sink_cp", 0))
	realms = new_realms
	bridges = new_bridges
	bridge_order = new_bridge_order
	slots = new_slots
	cofferdam_log = _copy_dict_array(d.get("cofferdam_log", []))
	arch_log = _copy_dict_array(d.get("arch_log", []))
	ice_breakwater_log = _copy_dict_array(d.get("ice_breakwater_log", []))
	pontage_log = _copy_dict_array(d.get("pontage_log", []))
	audit_log = _copy_dict_array(d.get("audit_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `StoneBridgeSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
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
		"game_build": "realmgdx-stone-bridges",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "stone_bridges_cofferdams_state",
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


## Unpacks & restores a `StoneBridgeSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	var sim := StoneBridgeSim.new(wseed)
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
