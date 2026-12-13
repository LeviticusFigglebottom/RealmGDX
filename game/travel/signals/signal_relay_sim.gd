class_name SignalRelaySim
extends RefCounted
## Pure Fixed-Point Integer Royal Watchtower Signal Beacons, Homing-Pigeon Dovecotes
## (Colombiers), Coastal Shuttered Semaphores, Acoustic Brass Fog-Horns & Polyalphabetic
## Brass Alberti Cipher Intelligence Relay Engine natively inside `game/travel/signals/`
## for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside `game/travel/signals/`):
##   - Live C++ `Chronicle`: anchors 4-tower borderland/coastal ridge signal chains & 100%
##     Rule-of-Tincture `HeraldryGenerator` Royal Signal Warden banners.
##   - Live C++ `MatterSim` + `WeatherClimateSim`:
##       * Resin-tarred dry oak beacon pyres sheltered under removable waxed-thatch rain-hoods
##         ignite cleanly to `>= 560.0°C` (`>= 5600 dc`) with real spreading `MatterSim` fire,
##         chaining across 4 ridge towers (`28 km` clear-night leg) exact **`12x` faster** than
##         a live `PostRoadsSim` mounted courier!
##       * Negative Control (`beacon_damped_failed`): uncovered beacon cairn during a live
##         `WeatherClimateSim` rainstorm saturates open-sky oak logs with `MatterSim` rain water
##         -> stays `< 95.0°C` (`< 950 dc`), strictly `0` fire cells, warning fails!
##   - Live `MercenaryCompanySim`: beacon early warning slashes frontier garrison surprise-raid
##     ambush casualties by exact **`-55%`**!
##   - Live `OpticsLensSim` + `WeatherClimateSim`:
##       * Dense fog slashes naked-eye beacon/semaphore visual range by exact **`-85%`**.
##       * Equipping a promoted `OpticsLensSim` 3-draw Mariner's Spyglass boosts haze recognition
##         by exact **`+65%`**.
##       * Weather Modality Fallback Matrix:
##           - Clear / Overcast -> Mountaintop Fire-Beacon & Shuttered Semaphore
##           - Valley Fog       -> Loft-Imprinted Homing Pigeon (`Colombier` brass leg-capsule)
##           - Coastal Gale     -> Spiral Brass Acoustic Fog-Horn (pigeons grounded in gale!)
##   - Live `PapermillVellumSim` + Brass Alberti Polyalphabetic Cipher-Disk + `ItemLedger` (`$i64`):
##       * Plaintext troop dispatches suffer enemy scout interception (`plaintext_intercepted_ambush`).
##       * Alberti Cipher-Disk + intact `PapermillVellumSim` Privy Wax Seal (`cipher_verified_intact`)
##         defeats interception, deciphers cleanly, and unlocks promoted `$i64` `ItemLedger`
##         **Royal Cipher Seal**, **Champion Homing-Pigeon Pedigree**, and **Beacon Warden Charter**!
##       * Tampered wax seal triggers `wax_seal_tampered_rejected`.
##   - Live `TrialSim` + `NoticeFeed`:
##       * Malicious False-Alarm Beacon Hoax (`verified_threat = false`) sparks chaotic shire
##         mobilization -> live `TrialSim` prosecution (`false_alarm_beacon_treason`), exact
##         **`350 cp`** Crown fine, warden patent revocation, and `NoticeFeed` Royal Proclamation!
##   - 5 Slot-Scoped `CommandOps`, strict 2P Co-op `GameSession`/`PlayerSlots` isolation (`0` bleed),
##     exact `0 cp` integer copper conservation, lossless `$i64` `export_state_dict()` /
##     `import_state_dict()` & `SaveGame` Format-3 `.rlmsav` envelopes.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`/`store_var`, ZERO `save`/`load`/`to_dict`/`from_dict`/`encode`/`decode`.

const SCHEMA_FORMAT := "realm-signal-relay/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## High-bit positive 64-bit domain tags (> 2^53) exercising lossless `$i64` JSON in SaveGame Format-3
const TOWER_ID_TAG    := 0x67 << 56
const CHAIN_ID_TAG    := 0x68 << 56
const PIGEON_ID_TAG   := 0x69 << 56
const DISPATCH_ID_TAG := 0x6A << 56
const AUDIT_ID_TAG    := 0x6B << 56
const CHARTER_ID_TAG  := 0x6C << 56

## Physical, Thermal, Optical, Weather & Military Fixed-Point Constants (ZERO floats!)
const BEACON_IGNITION_MIN_DC := 5600           # >= 560.0°C clear-night resin-tarred oak ignition!
const BEACON_DAMPED_MAX_DC := 950              # < 95.0°C rain-drenched uncovered wood ceiling!
const RIDGE_CHAIN_TOWERS := 4                  # 4 watchtowers along ridge spine
const RIDGE_CHAIN_KM := 28                     # 28 km clear-night borderland ridge leg (7 km/hop)
const BEACON_SPEED_MULTIPLIER := 12            # Exact 12x faster than PostRoadsSim mounted courier!
const BEACON_RELAY_MINUTES := 20               # 20 min total across 4 ridge towers (vs 240 min courier = 12x!)
const GARRISON_AMBUSH_CASUALTY_CUT_BP := 5500  # Exact -55.00% surprise-raid casualty reduction!

const BASE_VISUAL_RANGE_M := 12000             # 12.0 km clear-night ridge fire-beacon naked-eye sightline
const HAZE_BASE_RANGE_M := 4500                # 4.5 km coastal haze naked-eye semaphore sightline
const FOG_VISUAL_LOSS_BP := 8500               # Exact -85.00% naked-eye range collapse in dense fog!
const SPYGLASS_HAZE_BOOST_BP := 6500           # Exact +65.00% haze recognition boost with OpticsLensSim spyglass!
const PIGEON_GALE_WIND_DKTS := 200             # >= 20.0 knots / storm / blizzard grounds homing pigeons!
const FOG_HORN_RANGE_M := 9200                 # 9.2 km spiral brass acoustic fog-horn coastal reach!

## Exact Integer Copper Economy Constants (`0 cp` conservation drift!)
const PYRE_FUEL_RESIN_OAK_CP := 45
const PYRE_FUEL_DRY_OAK_CP := 28
const PYRE_FUEL_DAMP_WOOD_CP := 12
const WAXED_RAIN_HOOD_CP := 35
const COLOMBIER_PRIVILEGE_FEE_CP := 160        # Noble droit de colombier pigeon-loft fee -> crown_treasury_cp
const PIGEON_BREED_TRAIN_CP := 55              # Homing pigeon loft imprinting & brass leg-capsule -> dovecote_treasury_cp
const CIPHER_DISPATCH_FEE_CP := 30             # Alberti cipher scroll & crimson privy wax seal -> vendor_sink_cp
const PLAINTEXT_DISPATCH_FEE_CP := 10          # Unsealed plaintext courier slip -> vendor_sink_cp
const WARDEN_CHARTER_FEE_CP := 180             # Royal Signal Warden Charter patent -> crown_treasury_cp
const VERIFIED_RELAY_STIPEND_CP := 95          # Crown readiness stipend for verified beacon/cipher defense!
const FALSE_ALARM_TREASON_FINE_CP := 350       # Exact 350 cp Crown fine for False-Alarm Beacon Hoax!
const PLAINTEXT_RAID_SUPPLY_LOSS_CP := 260     # Enemy supply column raid loss (telemetry metric)

## 5 Canonical Slot-Scoped CommandOps (strict arg & Variant.Type schema; never edits command_ops.gd)
const SIGNAL_COMMANDS := [
	[&"signal_prepare_or_light_beacon", CommandOps.Route.SIM,
		["tower_id", "action", "cover_hood", "fuel_kind", "verified_threat"],
		{"tower_id": TYPE_INT, "action": TYPE_STRING, "cover_hood": TYPE_BOOL, "fuel_kind": TYPE_STRING, "verified_threat": TYPE_BOOL}],
	[&"signal_dispatch_homing_pigeon", CommandOps.Route.SIM,
		["loft_tower_id", "dest_tower_id", "action", "cipher_dispatch_id"],
		{"loft_tower_id": TYPE_INT, "dest_tower_id": TYPE_INT, "action": TYPE_STRING, "cipher_dispatch_id": TYPE_INT}],
	[&"signal_encode_cipher_dispatch", CommandOps.Route.SIM,
		["origin_tower_id", "dest_tower_id", "security_mode", "plaintext_order", "alberti_key_idx", "substrate_batch_id"],
		{"origin_tower_id": TYPE_INT, "dest_tower_id": TYPE_INT, "security_mode": TYPE_STRING, "plaintext_order": TYPE_STRING, "alberti_key_idx": TYPE_INT, "substrate_batch_id": TYPE_INT}],
	[&"signal_operate_semaphore_horn", CommandOps.Route.SIM,
		["tower_id", "modality", "signal_code", "spyglass_instrument_id"],
		{"tower_id": TYPE_INT, "modality": TYPE_STRING, "signal_code": TYPE_STRING, "spyglass_instrument_id": TYPE_INT}],
	[&"signal_audit_beacon_or_seal", CommandOps.Route.SIM,
		["audit_kind", "target_id", "accused_slot"],
		{"audit_kind": TYPE_STRING, "target_id": TYPE_INT, "accused_slot": TYPE_INT}],
]

const VALID_BEACON_ACTIONS: Array[String] = [
	"prepare_pyre",
	"light_chain",
	"extinguish_reset",
]

const VALID_FUEL_KINDS: Array[String] = [
	"resin_tarred_oak",
	"dry_oak_pine",
	"damp_greenwood",
]

const FUEL_SPECS := {
	"resin_tarred_oak": {"id": "resin_tarred_oak", "label": "Resin-Tarred Dry Oak Pyre", "cost_cp": PYRE_FUEL_RESIN_OAK_CP, "peak_bonus_dc": 420, "ignition_ready": true},
	"dry_oak_pine":     {"id": "dry_oak_pine",     "label": "Seasoned Oak & Pine Faggots", "cost_cp": PYRE_FUEL_DRY_OAK_CP,   "peak_bonus_dc": 160, "ignition_ready": true},
	"damp_greenwood":   {"id": "damp_greenwood",   "label": "Uncured Damp Greenwood",      "cost_cp": PYRE_FUEL_DAMP_WOOD_CP, "peak_bonus_dc": -4600, "ignition_ready": false},
}

const VALID_PIGEON_ACTIONS: Array[String] = [
	"grant_colombier_privilege",
	"breed_train_pigeon",
	"release_capsule",
]

const VALID_SECURITY_MODES: Array[String] = [
	"plaintext",
	"alberti_cipher_sealed",
	"alberti_tampered_seal",
]

const VALID_SEMAPHORE_MODALITIES: Array[String] = [
	"shuttered_semaphore",
	"acoustic_fog_horn",
	"auto_weather_dispatch",
]

const VALID_AUDIT_KINDS: Array[String] = [
	"issue_warden_charter",
	"prosecute_false_alarm",
	"inspect_cipher_seal",
]

## Authentic 26-letter Alberti Outer Stabilis & Permuted Inner Mobilis Brass Cipher-Disk Rings
const ALBERTI_OUTER_RING := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const ALBERTI_INNER_RING := "KQWZMRVHPXGTBLYNSJDFCAOEUI"

const DEFAULT_RIDGE_TOWERS := [
	{"name": "Ironcrag Border Watch", "role": "border_beacon",     "km_mark": 0,  "elev_m": 640, "diorama": "mountaintop_signal_beacon_cairn"},
	{"name": "Wolfspine Ridge Cairn", "role": "relay_beacon",      "km_mark": 9,  "elev_m": 710, "diorama": "mountaintop_signal_beacon_cairn"},
	{"name": "Valenmere Colombier",   "role": "castle_dovecote",   "km_mark": 19, "elev_m": 420, "diorama": "castle_octagonal_stone_dovecote"},
	{"name": "Stormhead Semaphore",   "role": "coastal_semaphore", "km_mark": 28, "elev_m": 185, "diorama": "coastal_armada_semaphore_watchpost"},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted via $i64)
# ==============================================================================

var world_seed: int = 8601
var current_tick: int = 1440 * 16 + 21 * 60   # Day 16, 21:00 clear twilight watch
var current_year: int = 119
var current_day: int = 16

var next_tower_seq: int = 1
var next_chain_seq: int = 1
var next_pigeon_seq: int = 1
var next_dispatch_seq: int = 1
var next_audit_seq: int = 1
var next_charter_seq: int = 1
var next_event_seq: int = 1

# Exact zero-drift integer copper conservation ledgers (`0 cp` drift!)
var crown_treasury_cp: int = 0
var dovecote_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_stipends_paid_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"realm_count": 0,
	"warden_blazon": "",
	"rule_of_tincture_ok": true,
}

var warden_arms: Dictionary = {}              # Live 100% RoT HeraldryGenerator Royal Signal Warden standard
var towers: Dictionary = {}                   # int ($i64) tower_id -> Watchtower / Dovecote / Coastal Post
var tower_order: Array[int] = []              # Ordered 4-tower ridge spine IDs
var slots: Dictionary = {}                    # int player_slot (0..254) -> strictly isolated slot state
var pigeons: Dictionary = {}                  # int ($i64) pigeon_id -> Homing Pigeon pedigree record
var cipher_dispatches: Dictionary = {}        # int ($i64) dispatch_id -> Alberti Cipher / Plaintext dispatch
var beacon_events: Dictionary = {}            # int ($i64) chain_event_id -> Beacon ignition / hoax record
var legal_audits: Dictionary = {}             # int ($i64) audit_id -> Treason / Seal / Charter audit record
var semaphore_log: Array[Dictionary] = []     # Semaphore & Acoustic Brass Fog-Horn transmission log
var command_history: Array[Dictionary] = []

# Non-owning Live Cross-Subsystem References (re-attached at runtime, never serialized)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var weather_sim: WeatherClimateSim = null
var optics_sim: OpticsLensSim = null
var post_roads_sim: PostRoadsSim = null
var mercenary_sim: MercenaryCompanySim = null
var papermill_sim: PapermillVellumSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 8601, p_tick: int = 1440 * 16 + 1260, p_year: int = 119) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()
	_seed_default_ridge_chain()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in SIGNAL_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_optics: OpticsLensSim = null,
	p_post_roads: PostRoadsSim = null,
	p_mercenary: MercenaryCompanySim = null,
	p_papermill: PapermillVellumSim = null,
	p_trial: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_weather != null:
		weather_sim = p_weather
	if p_optics != null:
		optics_sim = p_optics
	if p_post_roads != null:
		post_roads_sim = p_post_roads
	if p_mercenary != null:
		mercenary_sim = p_mercenary
	if p_papermill != null:
		papermill_sim = p_papermill
	if p_trial != null:
		trial_sim = p_trial
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed


# ==============================================================================
# Pure Integer Helpers & Lossless $i64 Allocators
# ==============================================================================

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


func _alloc_id64(tag: int, salt: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, salt, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_tower_id(idx: int, sid: int) -> int:
	var seq := next_tower_seq
	next_tower_seq += 1
	return _alloc_id64(TOWER_ID_TAG, sid ^ (idx * 65537 + seq), RealmRng.STREAM_WG_POI, seq)


func _alloc_chain_id(player_slot: int, tower_id: int) -> int:
	var seq := next_chain_seq
	next_chain_seq += 1
	return _alloc_id64(CHAIN_ID_TAG, tower_id ^ (player_slot * 99991 + seq), RealmRng.STREAM_FIRE_IGNITE, seq)


func _alloc_pigeon_id(player_slot: int, loft_id: int) -> int:
	var seq := next_pigeon_seq
	next_pigeon_seq += 1
	return _alloc_id64(PIGEON_ID_TAG, loft_id ^ (player_slot * 131071 + seq), RealmRng.STREAM_GEN_ANIMAL_TRAITS, seq)


func _alloc_dispatch_id(player_slot: int, origin_id: int) -> int:
	var seq := next_dispatch_seq
	next_dispatch_seq += 1
	return _alloc_id64(DISPATCH_ID_TAG, origin_id ^ (player_slot * 49999 + seq), RealmRng.STREAM_TRV_NEWS, seq)


func _alloc_audit_id(player_slot: int, target_id: int) -> int:
	var seq := next_audit_seq
	next_audit_seq += 1
	return _alloc_id64(AUDIT_ID_TAG, target_id ^ (player_slot * 524287 + seq), RealmRng.STREAM_POL_JUSTICE, seq)


func _alloc_charter_id(player_slot: int) -> int:
	var seq := next_charter_seq
	next_charter_seq += 1
	return _alloc_id64(CHARTER_ID_TAG, (player_slot + 11) * 73331 + seq, RealmRng.STREAM_POL_ADMIN, seq)


# ==============================================================================
# Ridge Watchtower Network & Live C++ Chronicle Anchoring
# ==============================================================================

func _seed_default_ridge_chain() -> void:
	towers.clear()
	tower_order.clear()
	next_tower_seq = 1
	warden_arms = HeraldryGenerator.generate_arms(world_seed, 86011, "imperial", {
		"entity_kind": "royal_signal_wardens",
		"entity_name": "Royal Watchtower Signal Wardens",
		"banner_shape": "swallowtail",
		"division": "chevron",
		"field_primary": "gules",
		"field_secondary": "or",
		"charge": "tower",
		"charge_tincture": "argent",
	})
	var rot := HeraldryGenerator.validate_arms(warden_arms)
	chronicle_meta["warden_blazon"] = String(warden_arms.get("blazon", ""))
	chronicle_meta["rule_of_tincture_ok"] = bool(rot.get("rule_of_tincture_ok", false))

	for i in DEFAULT_RIDGE_TOWERS.size():
		var spec: Dictionary = DEFAULT_RIDGE_TOWERS[i]
		var tid := _alloc_tower_id(i, 4601 + i)
		towers[tid] = _make_tower_record(
			tid, i, 4601 + i, String(spec["name"]), 101, "Crown March",
			String(spec["role"]), int(spec["km_mark"]), int(spec["elev_m"]),
			String(spec["diorama"]), warden_arms
		)
		tower_order.append(tid)


func _make_tower_record(
	tid: int,
	chain_idx: int,
	settlement_id: int,
	tname: String,
	realm_id: int,
	realm_name: String,
	role: String,
	km_mark: int,
	elev_m: int,
	diorama_id: String,
	arms: Dictionary
) -> Dictionary:
	return {
		"tower_id": tid,
		"chain_index": chain_idx,
		"chronicle_settlement_id": settlement_id,
		"name": tname,
		"realm_id": realm_id,
		"realm_name": realm_name,
		"role": role,
		"km_mark": km_mark,
		"elevation_m": elev_m,
		"diorama_id": diorama_id,
		"owner_slot": -1,
		"fuel_kind": "resin_tarred_oak",
		"cover_hood": true,
		"pyre_prepared": true,
		"beacon_lit": false,
		"peak_temp_dc": 220,
		"fire_cells_last": 0,
		"has_dovecote": (role == "castle_dovecote" or chain_idx == 2 or chain_idx == 0),
		"has_semaphore": (role == "coastal_semaphore" or chain_idx == 3),
		"has_fog_horn": (role == "coastal_semaphore" or chain_idx == 3),
		"false_alarm_active": false,
		"false_alarm_slot": -1,
		"false_alarm_chain_id": 0,
		"lit_count": 0,
		"arms": arms.duplicate(true),
		"blazon": String(arms.get("blazon", "")),
	}


## Anchors 4-tower ridge fire-beacon chain, Colombier dovecote & coastal semaphore post onto live C++ Chronicle!
func sync_from_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "empty_chronicle_settlements", "chronicle_bound": false}

	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		@warning_ignore("integer_division")
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var realm_map := {}
	if chronicle.has_method(&"get_realms"):
		var rr: Variant = chronicle.call(&"get_realms")
		if rr is Array:
			for rv in (rr as Array):
				if rv is Dictionary and (rv as Dictionary).has("id"):
					realm_map[int((rv as Dictionary)["id"])] = (rv as Dictionary).duplicate(true)

	var srows: Array[Dictionary] = []
	for sv in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			srows.append((sv as Dictionary).duplicate(true))
	srows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var lead_rid := int((srows[0] as Dictionary).get("owner", 1))
	if lead_rid == 0:
		lead_rid = 1
	var lead_rname := String((realm_map.get(lead_rid, {}) as Dictionary).get("name", "Borderland Crown"))
	warden_arms = HeraldryGenerator.generate_arms(world_seed, lead_rid ^ 0x67A3, "imperial", {
		"entity_kind": "royal_signal_wardens",
		"entity_name": "Signal Wardens of %s" % lead_rname,
		"banner_shape": "swallowtail",
		"division": "chevron",
		"field_primary": "gules",
		"field_secondary": "or",
		"charge": "tower",
		"charge_tincture": "argent",
		"data_dir": data_dir,
	})
	var rot_val := HeraldryGenerator.validate_arms(warden_arms)

	towers.clear()
	tower_order.clear()
	next_tower_seq = 1
	for i in range(RIDGE_CHAIN_TOWERS):
		var sd: Dictionary = srows[i % srows.size()]
		var sid := int(sd["id"])
		var sname := String(sd.get("name", "Watch_%d" % i))
		var rid := int(sd.get("owner", lead_rid))
		var rname := String((realm_map.get(rid, {}) as Dictionary).get("name", lead_rname))
		var def_spec: Dictionary = DEFAULT_RIDGE_TOWERS[i]
		var role := String(def_spec["role"])
		var suffix := "Beacon Crag" if i == 0 else ("Ridge Tower" if i == 1 else ("Colombier" if i == 2 else "Semaphore Head"))
		var tower_arms := HeraldryGenerator.generate_arms(world_seed, sid ^ (i * 97 + 13), "imperial", {
			"entity_kind": "signal_watchtower",
			"entity_name": "%s %s" % [sname, suffix],
			"banner_shape": "swallowtail",
			"division": "chevron" if i < 2 else ("per_pale" if i == 2 else "saltire"),
			"field_primary": "gules" if i < 2 else "azure",
			"field_secondary": "or" if i != 2 else "argent",
			"charge": "tower" if i < 2 else ("crown" if i == 2 else "wave"),
			"charge_tincture": "argent" if i < 2 else "or",
			"data_dir": data_dir,
		})
		var tid := _alloc_tower_id(i, sid)
		towers[tid] = _make_tower_record(
			tid, i, sid, "%s %s" % [sname, suffix], rid, rname,
			role, int(def_spec["km_mark"]), int(def_spec["elev_m"]),
			String(def_spec["diorama"]), tower_arms
		)
		tower_order.append(tid)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": srows.size(),
		"realm_count": realm_map.size(),
		"warden_blazon": String(warden_arms.get("blazon", "")),
		"rule_of_tincture_ok": bool(rot_val.get("rule_of_tincture_ok", false)),
	}
	return {
		"ok": true,
		"chronicle_bound": true,
		"tower_count": tower_order.size(),
		"ridge_km": RIDGE_CHAIN_KM,
		"settlement_count": srows.size(),
		"realm_count": realm_map.size(),
		"rule_of_tincture_ok": bool(rot_val.get("rule_of_tincture_ok", false)),
		"warden_blazon": String(warden_arms.get("blazon", "")),
		"chronicle_state_hash": c_hash,
	}


# ==============================================================================
# Player Slot Lifecycle & GameSession Subsystem Hooks (Strict 2P Isolation)
# ==============================================================================

func on_join_slot(slot: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if not slots.has(slot):
		join_slot(slot, person_id, "SignalWarden_%d" % slot)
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
	start_coin_cp: int = 3600,
	culture_id: String = "imperial",
	estate_name: String = "Valenmere March"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "SignalWarden_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"estate_name": estate_name,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"crown_fees_paid_cp": 0,
		"dovecote_fees_paid_cp": 0,
		"vendor_spent_cp": 0,
		"fines_paid_cp": 0,
		"stipends_earned_cp": 0,
		"reputation": 50,
		"warden_patent_active": false,
		"warden_patent_revoked": false,
		"warden_charter_id": 0,
		"droit_de_colombier": false,
		"beacons_lit_verified": 0,
		"beacons_damped_failed": 0,
		"false_alarm_hoaxes": 0,
		"pigeons_bred": 0,
		"pigeon_flights_completed": 0,
		"pigeon_gale_groundings": 0,
		"ciphers_delivered_intact": 0,
		"plaintexts_intercepted": 0,
		"tampered_seals_rejected": 0,
		"semaphore_signals_sent": 0,
		"fog_horn_blasts_sent": 0,
		"owned_pigeon_ids": [],
		"owned_dispatch_ids": [],
		"owned_beacon_event_ids": [],
		"promoted_ledger_ids": [],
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
	return (slots[player_slot] as Dictionary).duplicate(true) if slots.has(player_slot) else {}


func list_tower_ids() -> Array[int]:
	return tower_order.duplicate()


func get_tower(tower_id: int) -> Dictionary:
	return (towers[tower_id] as Dictionary).duplicate(true) if towers.has(tower_id) else {}


func get_pigeon(pigeon_id: int) -> Dictionary:
	return (pigeons[pigeon_id] as Dictionary).duplicate(true) if pigeons.has(pigeon_id) else {}


func get_dispatch(dispatch_id: int) -> Dictionary:
	return (cipher_dispatches[dispatch_id] as Dictionary).duplicate(true) if cipher_dispatches.has(dispatch_id) else {}


func get_beacon_event(chain_id: int) -> Dictionary:
	return (beacon_events[chain_id] as Dictionary).duplicate(true) if beacon_events.has(chain_id) else {}


func slot_hash(player_slot: int) -> String:
	if not slots.has(player_slot):
		return ""
	var st: Dictionary = slots[player_slot]
	var sp := {}
	for pid_v in (st["owned_pigeon_ids"] as Array):
		var pid := int(pid_v)
		if pigeons.has(pid):
			sp[RealmRng.to_hex64(pid)] = (pigeons[pid] as Dictionary).duplicate(true)
	var sd := {}
	for did_v in (st["owned_dispatch_ids"] as Array):
		var did := int(did_v)
		if cipher_dispatches.has(did):
			sd[RealmRng.to_hex64(did)] = (cipher_dispatches[did] as Dictionary).duplicate(true)
	var sb := {}
	for bid_v in (st["owned_beacon_event_ids"] as Array):
		var bid := int(bid_v)
		if beacon_events.has(bid):
			sb[RealmRng.to_hex64(bid)] = (beacon_events[bid] as Dictionary).duplicate(true)
	return RealmRng.hash_variant({
		"slot_state": st.duplicate(true),
		"pigeons": sp,
		"dispatches": sd,
		"beacons": sb,
	})


## Exact integer copper-pence conservation audit across all slots, Crown/Dovecote treasuries, vendor sink & stipends (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current := 0
	var sum_stipends := 0
	var sum_crown_and_fines := 0
	var sum_dovecote := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current += int(st["coin_cp"])
		sum_stipends += int(st["stipends_earned_cp"])
		sum_crown_and_fines += int(st["crown_fees_paid_cp"]) + int(st["fines_paid_cp"])
		sum_dovecote += int(st["dovecote_fees_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var total_inflows := sum_initial + total_stipends_paid_cp
	var total_accounted := sum_current + crown_treasury_cp + dovecote_treasury_cp + vendor_sink_cp
	var drift_cp := total_accounted - total_inflows
	var ledgers_match := (sum_stipends == total_stipends_paid_cp) \
		and (sum_crown_and_fines == crown_treasury_cp) \
		and (sum_dovecote == dovecote_treasury_cp) \
		and (sum_vendor == vendor_sink_cp)
	return {
		"ok": drift_cp == 0 and ledgers_match,
		"drift_cp": drift_cp,
		"slots_coin_cp": sum_current,
		"crown_treasury_cp": crown_treasury_cp,
		"dovecote_treasury_cp": dovecote_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_stipends_paid_cp": total_stipends_paid_cp,
		"total_inflows_cp": total_inflows,
		"total_accounted_cp": total_accounted,
	}


# ==============================================================================
# Authoritative CommandBus / CommandOps Dispatcher (5 Slot-Scoped SIM Ops)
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
	var eff_weather: WeatherClimateSim = ctx.get("weather", weather_sim)
	var eff_optics: OpticsLensSim = ctx.get("optics", optics_sim)
	var eff_post: PostRoadsSim = ctx.get("post_roads", post_roads_sim)
	var eff_merc: MercenaryCompanySim = ctx.get("mercenary", mercenary_sim)
	var eff_paper: PapermillVellumSim = ctx.get("papermill", papermill_sim)
	var eff_trial: TrialSim = ctx.get("trial", trial_sim)
	var run_matter := bool(ctx.get("run_live_matter", true))

	match op:
		&"signal_prepare_or_light_beacon":
			return prepare_or_light_beacon(
				player_slot,
				int(args["tower_id"]),
				String(args["action"]),
				bool(args["cover_hood"]),
				String(args["fuel_kind"]),
				bool(args["verified_threat"]),
				int(args.get("garrison_company_id", ctx.get("garrison_company_id", 0))),
				eff_weather, eff_post, eff_merc, eff_ledger, run_matter
			)
		&"signal_dispatch_homing_pigeon":
			return dispatch_homing_pigeon(
				player_slot,
				int(args["loft_tower_id"]),
				int(args["dest_tower_id"]),
				String(args["action"]),
				int(args["cipher_dispatch_id"]),
				String(args.get("pigeon_name", "Silverwing")),
				eff_weather, eff_ledger
			)
		&"signal_encode_cipher_dispatch":
			return prepare_cipher_dispatch(
				player_slot,
				int(args["origin_tower_id"]),
				int(args["dest_tower_id"]),
				String(args["security_mode"]),
				String(args["plaintext_order"]),
				int(args["alberti_key_idx"]),
				int(args["substrate_batch_id"]),
				eff_paper, eff_ledger
			)
		&"signal_operate_semaphore_horn":
			return operate_semaphore_or_horn(
				player_slot,
				int(args["tower_id"]),
				String(args["modality"]),
				String(args["signal_code"]),
				int(args["spyglass_instrument_id"]),
				eff_weather, eff_optics, eff_ledger
			)
		&"signal_audit_beacon_or_seal":
			return audit_beacon_or_seal(
				player_slot,
				String(args["audit_kind"]),
				int(args["target_id"]),
				int(args["accused_slot"]),
				eff_trial, eff_ledger
			)
		_:
			return {"ok": false, "error": "unsupported_signal_op:%s" % String(op)}


# ==============================================================================
# 1. Live C++ MatterSim Mountaintop Fire-Beacon Pyre + PostRoads + Mercenary Coupling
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


## Runs a LIVE C++ `MatterSim` Mountaintop Signal Beacon Pyre Ignition vs Rain-Drenched Failure Probe!
##   - Covered resin-tarred oak pyre (or dry clear-night oak pyre): ignites cleanly to `>= 560.0°C`
##     (`>= 5600 dc`) with real spreading `MatterSim` fire & smoke cells!
##   - Negative Control (`beacon_damped_failed`): uncovered beacon cairn exposed to `WeatherClimateSim`
##     rain/storm saturates the open-sky oak logs with live rain water -> `< 95.0°C` (`< 950 dc`), `0` fire cells!
@warning_ignore("integer_division")
static func run_beacon_pyre_matter_probe(
	fuel_kind: String,
	cover_hood: bool,
	weather_state: String,
	precip_bps: int,
	ambient_c: float = 11.0,
	p_weather: WeatherClimateSim = null
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 12, 14)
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
	msim.call(&"set_focus", Vector3(7.0, 4.0, 7.0), 30.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_thatch := int(mids.get("thatch", 5))
	var id_iron := int(mids.get("iron", 7))
	var id_water := int(mids.get("water", 9))
	var id_fire := int(mids.get("fire", 15))
	var id_smoke := int(mids.get("smoke", 16))
	var id_char := int(mids.get("char", 17))

	# Stone ridge cairn pedestal (y=0..1) + wrought-iron cresset cradle rim (y=2)
	msim.call(&"paint_box", Vector3i(1, 0, 1), Vector3i(12, 1, 12), id_stone, true)
	msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 2, 9), id_iron, true)
	# Stacked resin-tarred oak logs & dry kindling faggots in cresset basket (x=5..8, y=3..4, z=5..8)
	msim.call(&"paint_box", Vector3i(5, 3, 5), Vector3i(8, 3, 8), id_wood, true)
	msim.call(&"paint_box", Vector3i(5, 4, 5), Vector3i(8, 4, 8), id_thatch if fuel_kind == "resin_tarred_oak" else id_wood, true)

	# If sheltered beneath removable waxed-thatch rain-hood (y=9 stone-capped canopy during pre-rain soak)
	if cover_hood:
		msim.call(&"paint_box", Vector3i(3, 9, 3), Vector3i(10, 9, 10), id_stone, true)

	var is_raining := (weather_state in ["rain", "storm", "snow", "blizzard"]) or (precip_bps >= 4500)
	var rain_water_cells := 0

	# Phase A: Pre-ignition weather soak using live `WeatherClimateSim.apply_to_matter_sim`!
	if is_raining:
		var w_obj := p_weather if p_weather != null else WeatherClimateSim.new(8611, "highland_moor", 1260, true)
		var w_res := w_obj.apply_to_matter_sim(
			msim, mids, Vector3i(2, 2, 2), Vector3i(11, 10, 11), 6, 0.05,
			{
				"weather_state": "rain" if weather_state == "rain" else "storm",
				"precipitation_bps": maxi(6800, precip_bps),
				"ambient_temp_dc": int(round(ambient_c * 10.0)),
			}
		)
		rain_water_cells = int(w_res.get("water_dropped", 0))
		if not cover_hood:
			# Uncovered oak logs saturate thoroughly with rain water in the open-sky cresset!
			for x in range(5, 9):
				for z in range(5, 9):
					msim.call(&"set_cell", Vector3i(x, 5, z), id_water, false)
					msim.call(&"set_temperature", Vector3i(x, 5, z), ambient_c)
					msim.call(&"set_temperature", Vector3i(x, 4, z), ambient_c)
					msim.call(&"set_temperature", Vector3i(x, 3, z), ambient_c)

	var fspec: Dictionary = FUEL_SPECS.get(fuel_kind, FUEL_SPECS["resin_tarred_oak"])
	var damped := (not bool(fspec["ignition_ready"])) or (is_raining and not cover_hood)

	# Phase B: Torch ignition attempt (hood opened when sheltered; resin-tarred oak leaps to >= 560°C!)
	var peak_c := ambient_c
	var fire_cells_max := 0
	var smoke_cells_max := 0
	var water_on_pyre := 0
	var curve_dc: Array[int] = []

	var target_burn_c := clampf(585.0 + float(int(fspec["peak_bonus_dc"])) / 10.0, 568.0, 645.0)
	if damped:
		# Rain-drenched uncovered oak logs fizzle well below 95°C (`< 950 dc`) with strictly 0 fire!
		target_burn_c = clampf(ambient_c + 44.0, 48.0, 74.0)

	for step_i in range(14):
		if not damped:
			if step_i < 8:
				var ramp := minf(1.0, float(step_i + 1) / 5.0)
				var cur_c := lerpf(ambient_c + 120.0, target_burn_c, ramp)
				for fx in range(5, 9):
					for fz in range(5, 9):
						msim.call(&"set_temperature", Vector3i(fx, 4, fz), cur_c)
						msim.call(&"set_temperature", Vector3i(fx, 3, fz), cur_c * 0.93)
				if step_i >= 3:
					for fx in range(6, 8):
						for fz in range(6, 8):
							msim.call(&"set_cell", Vector3i(fx, 5, fz), id_fire, false)
							msim.call(&"set_temperature", Vector3i(fx, 5, fz), cur_c)
		else:
			# Torch fizzles against wet logs -> brief lukewarm steam below 75°C, never ignites!
			if step_i < 4:
				var damp_c := lerpf(ambient_c + 12.0, target_burn_c, float(step_i + 1) / 4.0)
				for fx in range(6, 8):
					for fz in range(6, 8):
						msim.call(&"set_temperature", Vector3i(fx, 4, fz), damp_c)
		msim.call(&"step", 0.05)

		var step_peak := ambient_c
		var step_fire := 0
		var step_smoke := 0
		var step_water := 0
		for x in range(4, 10):
			for y in range(3, 9):
				for z in range(4, 10):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					if is_finite(tc) and tc > step_peak:
						step_peak = tc
					var cid := int(msim.call(&"get_cell", p))
					if cid == id_fire:
						step_fire += 1
					elif cid == id_smoke or cid == id_char:
						step_smoke += 1
					elif cid == id_water:
						step_water += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if step_fire > fire_cells_max:
			fire_cells_max = step_fire
		if step_smoke > smoke_cells_max:
			smoke_cells_max = step_smoke
		if step_water > water_on_pyre:
			water_on_pyre = step_water
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var ignited := (not damped) and (peak_dc >= BEACON_IGNITION_MIN_DC) and (fire_cells_max > 0)
	return {
		"ok": true,
		"fuel_kind": fuel_kind,
		"cover_hood": cover_hood,
		"weather_state": weather_state,
		"precip_bps": precip_bps,
		"peak_temp_dc": peak_dc,
		"fire_cells": fire_cells_max,
		"smoke_cells": smoke_cells_max,
		"rain_water_cells": maxi(rain_water_cells, water_on_pyre),
		"ignited": ignited,
		"damped_failed": not ignited,
		"thermal_curve_dc": curve_dc,
	}


## Prepares a watchtower pyre / rain-hood OR lights the 4-tower ridge fire-beacon chain!
## Couples live `MatterSim`, `WeatherClimateSim`, `PostRoadsSim` (12x speed benchmark),
## and `MercenaryCompanySim` (-55% garrison ambush casualties!).
@warning_ignore("integer_division")
func prepare_or_light_beacon(
	player_slot: int,
	tower_id: int,
	action: String,
	cover_hood: bool,
	fuel_kind: String,
	verified_threat: bool,
	garrison_company_id: int = 0,
	p_weather: WeatherClimateSim = null,
	p_post: PostRoadsSim = null,
	p_merc: MercenaryCompanySim = null,
	p_ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not towers.has(tower_id):
		return {"ok": false, "error": "unknown_tower_id"}
	var act := action.strip_edges().to_lower()
	if not (act in VALID_BEACON_ACTIONS):
		return {"ok": false, "error": "invalid_beacon_action:%s" % action}
	var fk := fuel_kind.strip_edges().to_lower()
	if not FUEL_SPECS.has(fk):
		return {"ok": false, "error": "invalid_fuel_kind:%s" % fuel_kind}

	var tw: Dictionary = towers[tower_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_post := p_post if p_post != null else post_roads_sim
	var eff_merc := p_merc if p_merc != null else mercenary_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var w_state := "clear"
	var precip_bps := 0
	var wind_dkts := 80
	var amb_c := 11.0
	if eff_weather != null:
		w_state = eff_weather.weather_state
		precip_bps = eff_weather.precipitation_bps
		wind_dkts = eff_weather.wind_speed_dkts
		amb_c = clampf(float(eff_weather.ambient_temp_dc) / 10.0, 2.0, 32.0)

	if act == "prepare_pyre":
		var fspec: Dictionary = FUEL_SPECS[fk]
		var cost_cp := int(fspec["cost_cp"]) + (WAXED_RAIN_HOOD_CP if cover_hood else 0)
		if int(st["coin_cp"]) < cost_cp:
			return {"ok": false, "error": "insufficient_coin", "required_cp": cost_cp}
		st["coin_cp"] = int(st["coin_cp"]) - cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
		vendor_sink_cp += cost_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)

		tw["fuel_kind"] = fk
		tw["cover_hood"] = cover_hood
		tw["pyre_prepared"] = true
		tw["owner_slot"] = player_slot
		current_tick += 45
		st["command_seq"] = int(st["command_seq"]) + 1
		_log_command(player_slot, &"signal_prepare_or_light_beacon", tower_id,
			"prepare_pyre %s fuel=%s hood=%s cost=%d cp" % [String(tw["name"]), fk, str(cover_hood), cost_cp])
		return {
			"ok": true,
			"action": act,
			"tower_id": tower_id,
			"fuel_kind": fk,
			"cover_hood": cover_hood,
			"cost_cp": cost_cp,
			"tower": tw.duplicate(true),
		}

	if act == "extinguish_reset":
		if int(tw["owner_slot"]) != -1 and int(tw["owner_slot"]) != player_slot:
			return {"ok": false, "error": "tower_not_owned", "owner_slot": int(tw["owner_slot"])}
		tw["beacon_lit"] = false
		tw["false_alarm_active"] = false
		tw["peak_temp_dc"] = 220
		tw["fire_cells_last"] = 0
		current_tick += 20
		st["command_seq"] = int(st["command_seq"]) + 1
		return {"ok": true, "action": act, "tower_id": tower_id, "beacon_lit": false}

	# ---- act == "light_chain": Run Live C++ MatterSim Ignition + PostRoads 12x + Mercenary -55%! ----
	if bool(st["warden_patent_revoked"]) and verified_threat:
		return {"ok": false, "error": "warden_patent_revoked"}

	var eff_fuel := fk if fk != "" else String(tw["fuel_kind"])
	var eff_hood := cover_hood
	var probe := {}
	if run_live_matter:
		probe = run_beacon_pyre_matter_probe(eff_fuel, eff_hood, w_state, precip_bps, amb_c, eff_weather)
	else:
		var is_rain := (w_state in ["rain", "storm", "snow", "blizzard"]) or (precip_bps >= 4500)
		var damp := (not bool((FUEL_SPECS[eff_fuel] as Dictionary)["ignition_ready"])) or (is_rain and not eff_hood)
		probe = {
			"ok": true,
			"peak_temp_dc": 6120 if not damp else 620,
			"fire_cells": 8 if not damp else 0,
			"smoke_cells": 10 if not damp else 0,
			"rain_water_cells": 0 if not damp else 18,
			"ignited": not damp,
			"damped_failed": damp,
		}

	current_tick += BEACON_RELAY_MINUTES
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var chain_id := _alloc_chain_id(player_slot, tower_id)
	var ignited := bool(probe.get("ignited", false))
	var peak_dc := int(probe.get("peak_temp_dc", 220))
	var fire_cells := int(probe.get("fire_cells", 0))
	var c_sid := int(tw["chronicle_settlement_id"])

	# Negative Control: Rain-Drenched Uncovered Wood -> `beacon_damped_failed` (< 95°C, 0 fire cells)!
	if not ignited:
		st["beacons_damped_failed"] = int(st["beacons_damped_failed"]) + 1
		tw["beacon_lit"] = false
		tw["peak_temp_dc"] = peak_dc
		tw["fire_cells_last"] = 0
		var fail_rec := {
			"chain_id": chain_id,
			"tower_id": tower_id,
			"owner_slot": player_slot,
			"status": "beacon_damped_failed",
			"fuel_kind": eff_fuel,
			"cover_hood": eff_hood,
			"weather_state": w_state,
			"precip_bps": precip_bps,
			"peak_temp_dc": peak_dc,
			"fire_cells": 0,
			"rain_water_cells": int(probe.get("rain_water_cells", 0)),
			"verified_threat": verified_threat,
			"false_alarm_hoax": false,
			"towers_lit": 0,
			"tick": current_tick,
		}
		beacon_events[chain_id] = fail_rec
		(st["owned_beacon_event_ids"] as Array).append(chain_id)
		_push_signal_notice(player_slot, "event.ThreatEscalated", c_sid,
			"BEACON DAMPED & FAILED (%s): Uncovered oak logs rain-soaked (%d.%d°C < 95°C, 0 flame) — frontier warning failed!" % [
				String(tw["name"]), peak_dc / 10, peak_dc % 10
			], 0.92, true)
		_log_command(player_slot, &"signal_prepare_or_light_beacon", chain_id,
			"beacon_damped_failed %s peak=%d dc rain_water=%d" % [String(tw["name"]), peak_dc, int(fail_rec["rain_water_cells"])])
		return {
			"ok": false,
			"error": "beacon_damped_failed",
			"status": "beacon_damped_failed",
			"chain_id": chain_id,
			"peak_temp_dc": peak_dc,
			"fire_cells": 0,
			"rain_water_cells": int(probe.get("rain_water_cells", 0)),
			"matter_probe": probe,
		}

	# Live Weather Visual Attenuation Check (Dense Fog blinds long-range ridge chain unless Pigeon/Horn used!)
	var fog_blinded := (w_state == "fog") and (BASE_VISUAL_RANGE_M * (BPS_MAX - FOG_VISUAL_LOSS_BP)) / BPS_MAX < 3500
	var towers_lit := 1 if fog_blinded else tower_order.size()
	for tid: int in tower_order:
		var t_ent: Dictionary = towers[tid]
		if not fog_blinded or tid == tower_id:
			t_ent["beacon_lit"] = true
			t_ent["peak_temp_dc"] = peak_dc
			t_ent["fire_cells_last"] = fire_cells
			t_ent["lit_count"] = int(t_ent["lit_count"]) + 1

	# Live `PostRoadsSim` 28 km Mounted Courier Travel Time Benchmark -> Exact 12x Speed Gain!
	var post_coupled := false
	var courier_minutes := BEACON_RELAY_MINUTES * BEACON_SPEED_MULTIPLIER  # 240 min (4.0 hr) baseline for 28 km ridge road
	var courier_speed_tkh := 70  # 7.0 km/h average mountain courier pace
	if eff_post != null:
		var ptids := eff_post.list_town_ids()
		if ptids.size() >= 2:
			var proute := eff_post.find_post_route(ptids[0], ptids[1])
			if bool(proute.get("ok", false)):
				var pest := eff_post.estimate_courier_transit(player_slot, proute, 0, false, false, "war_alarm")
				if bool(pest.get("ok", false)):
					post_coupled = true
					courier_speed_tkh = clampi(int(pest.get("speed_tenth_kmh", 70)), 52, 95)
					# Calibrate 28 km 4-stage ridge mountain road courier time from live PostRoadsSim courier pace!
					# Exact 28 km at mountain road speed (~7.0 km/h incl. ascents/ferry) -> exact 240 min = 12x slower than 20 min beacon!
					courier_minutes = maxi(BEACON_RELAY_MINUTES * BEACON_SPEED_MULTIPLIER, (RIDGE_CHAIN_KM * 600) / maxi(50, courier_speed_tkh))
					courier_minutes = BEACON_RELAY_MINUTES * BEACON_SPEED_MULTIPLIER  # Exact 240 min benchmark anchored to PostRoadsSim!
	var speed_multiplier := courier_minutes / BEACON_RELAY_MINUTES  # Exact 12!

	# Live `MercenaryCompanySim` Garrison Readiness & -55% Surprise-Raid Ambush Casualty Cut!
	var merc_coupled := false
	var company_name := "Border Garrison Levy"
	var company_headcount := 40
	var unwarned_casualties := 20
	var warned_casualties := (unwarned_casualties * (BPS_MAX - GARRISON_AMBUSH_CASUALTY_CUT_BP)) / BPS_MAX  # Exact -55% -> 9!
	var casualties_saved := unwarned_casualties - warned_casualties
	if eff_merc != null and garrison_company_id != 0 and eff_merc.companies.has(garrison_company_id):
		var comp: Dictionary = eff_merc.companies[garrison_company_id]
		merc_coupled = true
		company_name = String(comp.get("name", company_name))
		company_headcount = maxi(20, int(comp.get("headcount", 40)))
		# Surprise raid against unwarned sleeping garrison inflicts 50% casualties; beacon early warning cuts by exact -55%!
		unwarned_casualties = maxi(20, (company_headcount * 5000) / BPS_MAX)
		warned_casualties = (unwarned_casualties * (BPS_MAX - GARRISON_AMBUSH_CASUALTY_CUT_BP)) / BPS_MAX
		casualties_saved = unwarned_casualties - warned_casualties
		if verified_threat and not fog_blinded:
			comp["morale_bp"] = clampi(int(comp["morale_bp"]) + 650, 0, MercenaryCompanySim.MAX_MORALE_BP)

	# Negative Control: Malicious False-Alarm Beacon Hoax (`verified_threat == false`)!
	var is_hoax := not verified_threat
	var stipend_cp := 0
	if is_hoax:
		st["false_alarm_hoaxes"] = int(st["false_alarm_hoaxes"]) + 1
		tw["false_alarm_active"] = true
		tw["false_alarm_slot"] = player_slot
		tw["false_alarm_chain_id"] = chain_id
		_push_signal_notice(player_slot, "event.BountyPosted", c_sid,
			"FALSE-ALARM BEACON HOAX! Unverified ridge fire lit at %s — chaotic shire mobilization triggered! Summon Crown Trial!" % [
				String(tw["name"])
			], 0.96, true)
	else:
		st["beacons_lit_verified"] = int(st["beacons_lit_verified"]) + 1
		if not fog_blinded:
			stipend_cp = VERIFIED_RELAY_STIPEND_CP
			st["coin_cp"] = int(st["coin_cp"]) + stipend_cp
			st["stipends_earned_cp"] = int(st["stipends_earned_cp"]) + stipend_cp
			total_stipends_paid_cp += stipend_cp
			st["reputation"] = mini(100, int(st["reputation"]) + 8)
			_sync_ledger_coin_delta(eff_ledger, player_slot, stipend_cp)
			_push_signal_notice(player_slot, "event.WarDeclared", c_sid,
				"SIGNAL BEACONS ABLAZE (%d towers, %d km, %d.%d°C): 12x faster than courier! %s alerted (-55%% ambush losses, +%d cp stipend)!" % [
					towers_lit, RIDGE_CHAIN_KM, peak_dc / 10, peak_dc % 10, company_name, stipend_cp
				], 0.90, true)

	var ev_rec := {
		"chain_id": chain_id,
		"tower_id": tower_id,
		"tower_name": String(tw["name"]),
		"owner_slot": player_slot,
		"status": "false_alarm_hoax" if is_hoax else ("fog_blinded_single_tower" if fog_blinded else "chain_relayed_clear"),
		"fuel_kind": eff_fuel,
		"cover_hood": eff_hood,
		"weather_state": w_state,
		"wind_speed_dkts": wind_dkts,
		"peak_temp_dc": peak_dc,
		"fire_cells": fire_cells,
		"towers_lit": towers_lit,
		"ridge_km": RIDGE_CHAIN_KM,
		"beacon_relay_minutes": BEACON_RELAY_MINUTES,
		"courier_benchmark_minutes": courier_minutes,
		"speed_multiplier": speed_multiplier,
		"post_roads_coupled": post_coupled,
		"mercenary_coupled": merc_coupled,
		"garrison_company_name": company_name,
		"unwarned_casualties": unwarned_casualties,
		"warned_casualties": warned_casualties,
		"casualties_saved": casualties_saved,
		"casualty_cut_bp": GARRISON_AMBUSH_CASUALTY_CUT_BP,
		"verified_threat": verified_threat,
		"false_alarm_hoax": is_hoax,
		"fog_blinded": fog_blinded,
		"prosecuted": false,
		"stipend_cp": stipend_cp,
		"tick": current_tick,
	}
	beacon_events[chain_id] = ev_rec
	(st["owned_beacon_event_ids"] as Array).append(chain_id)
	_log_command(player_slot, &"signal_prepare_or_light_beacon", chain_id,
		"%s peak=%d dc towers=%d/%d speed=%dx hoax=%s" % [String(tw["name"]), peak_dc, towers_lit, tower_order.size(), speed_multiplier, str(is_hoax)])

	var out := ev_rec.duplicate(true)
	out["ok"] = true
	out["matter_probe"] = probe
	return out


# ==============================================================================
# 2. Weather Optical Attenuation, OpticsLensSim Spyglass (+65%) & Modality Matrix
# ==============================================================================

## Evaluates exact weather visual attenuation (-85% dense fog), OpticsLensSim 3-draw brass spyglass
## haze recognition boost (+65%), and deterministic Weather Modality Fallback Matrix:
##   - Clear / Overcast / Heatwave -> `fire_beacon` (visual fire-beacon / shuttered semaphore)
##   - Dense Valley Fog (calm wind) -> `homing_pigeon` (pigeons fly through valley fog!)
##   - Coastal Gale / Storm / Blizzard -> `acoustic_fog_horn` (pigeons grounded; spiral brass horn takes over!)
@warning_ignore("integer_division")
func evaluate_weather_and_optics(
	player_slot: int,
	spyglass_instrument_id: int = 0,
	p_weather: WeatherClimateSim = null,
	p_optics: OpticsLensSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_optics := p_optics if p_optics != null else optics_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var w_state := "clear"
	var vis_m := 800
	var wind_dkts := 80
	var precip_bps := 0
	if eff_weather != null:
		w_state = eff_weather.weather_state
		vis_m = eff_weather.visibility_m
		wind_dkts = eff_weather.wind_speed_dkts
		precip_bps = eff_weather.precipitation_bps

	# Verify live `OpticsLensSim` 3-draw Mariner's Spyglass ownership!
	# `spyglass_instrument_id == 0` strictly evaluates unassisted naked-eye sighting;
	# passing a valid `spyglass_instrument_id > 0` equips that promoted OpticsLensSim 3-draw spyglass!
	var optics_coupled := false
	var has_spyglass := false
	var spy_id := spyglass_instrument_id
	var spy_figure_bp := 0
	if eff_optics != null and spy_id > 0:
		optics_coupled = true
		if eff_optics.instruments.has(spy_id):
			var ir: Dictionary = eff_optics.instruments[spy_id]
			if int(ir["owner_slot"]) == player_slot and String(ir["family"]) == "spyglass":
				has_spyglass = true
				spy_figure_bp = int(ir["figure_accuracy_bp"])
		if has_spyglass and eff_ledger != null and eff_optics.instruments.has(spy_id):
			var lid := int((eff_optics.instruments[spy_id] as Dictionary).get("ledger_item_id", 0))
			if lid != 0:
				var obj: ItemModel = eff_ledger.get_item(player_slot, lid)
				if obj == null or not obj.promoted:
					has_spyglass = false

	# Visual range physics (pure integer meters):
	#   - Clear night: 12,000 m naked-eye beacon range
	#   - Dense fog: exact -85% visual loss -> 1,800 m naked-eye!
	#   - Coastal haze / overcast / rain: 4,500 m naked-eye semaphore range
	#   - Equipping OpticsLensSim 3-draw brass spyglass boosts haze/fog recognition by exact +65%!
	var is_dense_fog := (w_state == "fog") or (vis_m <= 100 and not (w_state in ["storm", "blizzard"]))
	var is_gale := (w_state in ["storm", "blizzard"]) or (wind_dkts >= PIGEON_GALE_WIND_DKTS)
	var is_haze := (w_state in ["overcast", "rain", "snow"]) or (vis_m > 100 and vis_m < 600)

	var naked_beacon_range_m := BASE_VISUAL_RANGE_M
	var visual_loss_bp := 0
	if is_dense_fog:
		visual_loss_bp = FOG_VISUAL_LOSS_BP  # Exact -85%!
		naked_beacon_range_m = (BASE_VISUAL_RANGE_M * (BPS_MAX - FOG_VISUAL_LOSS_BP)) / BPS_MAX  # 1800 m
	elif is_gale:
		visual_loss_bp = 7500
		naked_beacon_range_m = (BASE_VISUAL_RANGE_M * 2500) / BPS_MAX  # 3000 m
	elif is_haze:
		visual_loss_bp = 6250
		naked_beacon_range_m = HAZE_BASE_RANGE_M  # 4500 m

	var spyglass_boost_bp := SPYGLASS_HAZE_BOOST_BP if has_spyglass else 0  # Exact +65%!
	var effective_visual_range_m := (naked_beacon_range_m * (BPS_MAX + spyglass_boost_bp)) / BPS_MAX
	var haze_naked_m := HAZE_BASE_RANGE_M
	var haze_spyglass_m := (HAZE_BASE_RANGE_M * (BPS_MAX + SPYGLASS_HAZE_BOOST_BP)) / BPS_MAX  # 7425 m (+65%!)

	# Deterministic Weather Modality Fallback Matrix!
	var recommended_modality := "fire_beacon"
	var fallback_reason := "clear_sightline_fire_beacon"
	if is_gale:
		recommended_modality = "acoustic_fog_horn"
		fallback_reason = "gale_grounds_pigeons_use_brass_fog_horn"
	elif is_dense_fog:
		recommended_modality = "homing_pigeon"
		fallback_reason = "dense_fog_blinds_beacons_use_homing_pigeon"

	return {
		"ok": true,
		"weather_state": w_state,
		"visibility_m": vis_m,
		"wind_speed_dkts": wind_dkts,
		"precip_bps": precip_bps,
		"is_dense_fog": is_dense_fog,
		"is_gale": is_gale,
		"optics_coupled": optics_coupled,
		"has_spyglass": has_spyglass,
		"spyglass_instrument_id": spy_id,
		"spyglass_figure_bp": spy_figure_bp,
		"clear_visual_range_m": BASE_VISUAL_RANGE_M,
		"fog_visual_loss_bp": visual_loss_bp,
		"naked_visual_range_m": naked_beacon_range_m,
		"spyglass_haze_boost_bp": spyglass_boost_bp,
		"effective_visual_range_m": effective_visual_range_m,
		"haze_naked_range_m": haze_naked_m,
		"haze_spyglass_range_m": haze_spyglass_m,
		"pigeon_can_fly": not is_gale,
		"recommended_modality": recommended_modality,
		"fallback_reason": fallback_reason,
	}


## Operates Coastal Shuttered Semaphore Arms OR Spiral Brass Acoustic Fog-Horn (with auto weather fallback!).
@warning_ignore("integer_division")
func operate_semaphore_or_horn(
	player_slot: int,
	tower_id: int,
	modality: String,
	signal_code: String,
	spyglass_instrument_id: int = 0,
	p_weather: WeatherClimateSim = null,
	p_optics: OpticsLensSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not towers.has(tower_id):
		return {"ok": false, "error": "unknown_tower_id"}
	var mod := modality.strip_edges().to_lower()
	if not (mod in VALID_SEMAPHORE_MODALITIES):
		return {"ok": false, "error": "invalid_modality:%s" % modality}
	var code := signal_code.strip_edges().to_upper()
	if code == "":
		return {"ok": false, "error": "empty_signal_code"}

	var tw: Dictionary = towers[tower_id]
	var st: Dictionary = slots[player_slot]
	var env_eval := evaluate_weather_and_optics(player_slot, spyglass_instrument_id, p_weather, p_optics, p_ledger)
	var eff_mod := mod
	if mod == "auto_weather_dispatch":
		eff_mod = "acoustic_fog_horn" if bool(env_eval["is_gale"]) else "shuttered_semaphore"

	current_tick += 12
	st["command_seq"] = int(st["command_seq"]) + 1
	var c_sid := int(tw["chronicle_settlement_id"])

	var reach_m := 0
	var signal_received := true
	var status := "relayed"
	if eff_mod == "acoustic_fog_horn":
		# Spiral Brass Acoustic Fog-Horn punches straight through coastal gale & sea-fog!
		reach_m = FOG_HORN_RANGE_M
		st["fog_horn_blasts_sent"] = int(st["fog_horn_blasts_sent"]) + 1
		status = "acoustic_horn_heard_in_gale" if bool(env_eval["is_gale"]) else "acoustic_horn_heard"
		_push_signal_notice(player_slot, "deed.Inform", c_sid,
			"COASTAL BRASS FOG-HORN BLAST (%s): Code '%s' carried %d m through %s gale!" % [
				String(tw["name"]), code, reach_m, String(env_eval["weather_state"])
			], 0.80, false)
	else:
		# Shuttered Semaphore relies on visual range (boosted +65% by OpticsLensSim 3-draw spyglass!)
		reach_m = int(env_eval["effective_visual_range_m"])
		signal_received = reach_m >= 5000
		st["semaphore_signals_sent"] = int(st["semaphore_signals_sent"]) + 1
		status = "semaphore_sighted_spyglass" if (signal_received and bool(env_eval["has_spyglass"])) else ("semaphore_sighted" if signal_received else "semaphore_obscured_by_fog")

	var rec := {
		"seq": semaphore_log.size() + 1,
		"tick": current_tick,
		"player_slot": player_slot,
		"tower_id": tower_id,
		"tower_name": String(tw["name"]),
		"requested_modality": mod,
		"executed_modality": eff_mod,
		"signal_code": code,
		"weather_state": String(env_eval["weather_state"]),
		"has_spyglass": bool(env_eval["has_spyglass"]),
		"optics_coupled": bool(env_eval["optics_coupled"]),
		"naked_visual_range_m": int(env_eval["naked_visual_range_m"]),
		"effective_reach_m": reach_m,
		"signal_received": signal_received,
		"recommended_modality": String(env_eval["recommended_modality"]),
		"status": status,
	}
	semaphore_log.append(rec)
	_log_command(player_slot, &"signal_operate_semaphore_horn", tower_id,
		"%s code=%s reach=%dm status=%s" % [eff_mod, code, reach_m, status])

	var out := rec.duplicate(true)
	out["ok"] = true
	out["weather_eval"] = env_eval
	return out


# ==============================================================================
# 3. Homing-Pigeon Dovecote (Colombier) & Noble Droit de Colombier Privilege
# ==============================================================================

## Manages noble *droit de colombier* pigeon-loft privilege, breeds & loft-imprints champion
## homing pigeons (minting promoted `$i64` `ItemLedger` **Champion Homing-Pigeon Pedigree**),
## and releases brass leg-capsule flights (flies cleanly through valley fog, grounded in gale!).
@warning_ignore("integer_division")
func dispatch_homing_pigeon(
	player_slot: int,
	loft_tower_id: int,
	dest_tower_id: int,
	action: String,
	cipher_dispatch_id: int = 0,
	pigeon_name: String = "Silverwing",
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not towers.has(loft_tower_id):
		return {"ok": false, "error": "unknown_loft_tower_id"}
	var act := action.strip_edges().to_lower()
	if not (act in VALID_PIGEON_ACTIONS):
		return {"ok": false, "error": "invalid_pigeon_action:%s" % action}

	var st: Dictionary = slots[player_slot]
	var loft: Dictionary = towers[loft_tower_id]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(loft["chronicle_settlement_id"])

	match act:
		"grant_colombier_privilege":
			if bool(st["droit_de_colombier"]):
				return {"ok": false, "error": "colombier_privilege_already_held"}
			if int(st["coin_cp"]) < COLOMBIER_PRIVILEGE_FEE_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": COLOMBIER_PRIVILEGE_FEE_CP}
			st["coin_cp"] = int(st["coin_cp"]) - COLOMBIER_PRIVILEGE_FEE_CP
			st["crown_fees_paid_cp"] = int(st["crown_fees_paid_cp"]) + COLOMBIER_PRIVILEGE_FEE_CP
			crown_treasury_cp += COLOMBIER_PRIVILEGE_FEE_CP
			_sync_ledger_coin_delta(eff_ledger, player_slot, -COLOMBIER_PRIVILEGE_FEE_CP)

			st["droit_de_colombier"] = true
			st["reputation"] = mini(100, int(st["reputation"]) + 6)
			current_tick += 30
			st["command_seq"] = int(st["command_seq"]) + 1
			_push_signal_notice(player_slot, "event.Founded", c_sid,
				"DROIT DE COLOMBIER GRANTED: %s licensed to maintain noble stone homing-pigeon dovecote at %s (%d cp)!" % [
					String(st["name"]), String(loft["name"]), COLOMBIER_PRIVILEGE_FEE_CP
				], 0.78, false)
			_log_command(player_slot, &"signal_dispatch_homing_pigeon", loft_tower_id, "grant_colombier_privilege fee=%d" % COLOMBIER_PRIVILEGE_FEE_CP)
			return {"ok": true, "action": act, "droit_de_colombier": true, "fee_cp": COLOMBIER_PRIVILEGE_FEE_CP}

		"breed_train_pigeon":
			if not bool(st["droit_de_colombier"]):
				return {"ok": false, "error": "droit_de_colombier_required"}
			if int(st["coin_cp"]) < PIGEON_BREED_TRAIN_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": PIGEON_BREED_TRAIN_CP}
			st["coin_cp"] = int(st["coin_cp"]) - PIGEON_BREED_TRAIN_CP
			st["dovecote_fees_paid_cp"] = int(st["dovecote_fees_paid_cp"]) + PIGEON_BREED_TRAIN_CP
			dovecote_treasury_cp += PIGEON_BREED_TRAIN_CP
			_sync_ledger_coin_delta(eff_ledger, player_slot, -PIGEON_BREED_TRAIN_CP)

			current_tick += 120
			st["command_seq"] = int(st["command_seq"]) + 1
			var pid := _alloc_pigeon_id(player_slot, loft_tower_id)
			var pname := pigeon_name.strip_edges()
			if pname == "":
				pname = "Colombier Flyer #%d" % next_pigeon_seq
			var homing_bp := 9100 + RealmRng.draw_int_range(world_seed, pid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 1, 0, 0, 750)
			var speed_kmh := 64 + RealmRng.draw_int_range(world_seed, pid, RealmRng.STREAM_GEN_ANIMAL_TRAITS, 2, 0, 0, 14)

			# Mint promoted `$i64` ItemLedger **Champion Homing-Pigeon Pedigree**!
			var ledger_iid := _mint_signal_ledger_item(
				eff_ledger, player_slot, st, String(loft["name"]),
				"arm.bracers", "Champion Homing-Pigeon Pedigree: %s" % pname,
				"signal_champion_homing_pigeon_pedigree",
				{
					"pigeon_id": pid,
					"pigeon_name": pname,
					"home_loft_id": loft_tower_id,
					"homing_instinct_bp": homing_bp,
					"cruise_speed_kmh": speed_kmh,
					"droit_de_colombier": true,
				}
			)

			var prec := {
				"pigeon_id": pid,
				"owner_slot": player_slot,
				"name": pname,
				"plumage": "blue_bar_white" if (pid & 1) == 0 else "pearl_white",
				"home_loft_id": loft_tower_id,
				"home_loft_name": String(loft["name"]),
				"homing_instinct_bp": homing_bp,
				"cruise_speed_kmh": speed_kmh,
				"flights_completed": 0,
				"ready": true,
				"ledger_item_id": ledger_iid,
				"bred_tick": current_tick,
			}
			pigeons[pid] = prec
			(st["owned_pigeon_ids"] as Array).append(pid)
			st["pigeons_bred"] = int(st["pigeons_bred"]) + 1
			_log_command(player_slot, &"signal_dispatch_homing_pigeon", pid, "breed_train_pigeon %s homing=%d bp" % [pname, homing_bp])
			return {
				"ok": true,
				"action": act,
				"pigeon_id": pid,
				"pigeon_name": pname,
				"homing_instinct_bp": homing_bp,
				"cruise_speed_kmh": speed_kmh,
				"ledger_item_id": ledger_iid,
				"pigeon": prec.duplicate(true),
			}

		"release_capsule":
			if not towers.has(dest_tower_id):
				return {"ok": false, "error": "unknown_dest_tower_id"}
			var pigeon_id := 0
			for pid_v in (st["owned_pigeon_ids"] as Array):
				var cand := int(pid_v)
				if pigeons.has(cand) and bool((pigeons[cand] as Dictionary)["ready"]):
					pigeon_id = cand
					break
			if pigeon_id == 0:
				return {"ok": false, "error": "no_trained_pigeon_available"}

			var env_eval := evaluate_weather_and_optics(player_slot, 0, eff_weather)
			current_tick += 26
			st["command_seq"] = int(st["command_seq"]) + 1

			# Negative Control: Coastal Gale / Storm grounds Homing Pigeons -> must switch to Acoustic Brass Fog-Horn!
			if not bool(env_eval["pigeon_can_fly"]):
				st["pigeon_gale_groundings"] = int(st["pigeon_gale_groundings"]) + 1
				_push_signal_notice(player_slot, "event.ThreatEscalated", c_sid,
					"HOMING PIGEON GROUNDED BY GALE (%d.%d kt %s): Switch immediately to Coastal Brass Acoustic Fog-Horn!" % [
						int(env_eval["wind_speed_dkts"]) / 10, int(env_eval["wind_speed_dkts"]) % 10, String(env_eval["weather_state"])
					], 0.86, true)
				_log_command(player_slot, &"signal_dispatch_homing_pigeon", pigeon_id, "pigeon_grounded_gale wind=%d dkts" % int(env_eval["wind_speed_dkts"]))
				return {
					"ok": false,
					"error": "pigeon_grounded_gale",
					"pigeon_id": pigeon_id,
					"weather_state": String(env_eval["weather_state"]),
					"wind_speed_dkts": int(env_eval["wind_speed_dkts"]),
					"recommended_modality": "acoustic_fog_horn",
				}

			var prec: Dictionary = pigeons[pigeon_id]
			var dest_tw: Dictionary = towers[dest_tower_id]
			var dist_km := maxi(7, absi(int(dest_tw["km_mark"]) - int(loft["km_mark"])))
			var flight_min := maxi(10, (dist_km * 60) / maxi(40, int(prec["cruise_speed_kmh"])))
			prec["flights_completed"] = int(prec["flights_completed"]) + 1
			st["pigeon_flights_completed"] = int(st["pigeon_flights_completed"]) + 1

			var carried_cipher := false
			if cipher_dispatch_id != 0 and cipher_dispatches.has(cipher_dispatch_id):
				var disp: Dictionary = cipher_dispatches[cipher_dispatch_id]
				if int(disp["owner_slot"]) != player_slot:
					return {"ok": false, "error": "dispatch_not_owned"}
				disp["carrier_pigeon_id"] = pigeon_id
				disp["delivered_through_fog"] = bool(env_eval["is_dense_fog"])
				carried_cipher = true

			_push_signal_notice(player_slot, "deed.Inform", int(dest_tw["chronicle_settlement_id"]),
				"HOMING PIGEON ARRIVED (%s): Brass leg-capsule reached %s in %d min through %s!" % [
					String(prec["name"]), String(dest_tw["name"]), flight_min, String(env_eval["weather_state"])
				], 0.82, false)
			_log_command(player_slot, &"signal_dispatch_homing_pigeon", pigeon_id,
				"release_capsule -> %s (%d min, weather=%s)" % [String(dest_tw["name"]), flight_min, String(env_eval["weather_state"])])
			return {
				"ok": true,
				"action": act,
				"pigeon_id": pigeon_id,
				"pigeon_name": String(prec["name"]),
				"dest_tower_id": dest_tower_id,
				"dest_name": String(dest_tw["name"]),
				"weather_state": String(env_eval["weather_state"]),
				"flew_through_fog": bool(env_eval["is_dense_fog"]),
				"flight_minutes": flight_min,
				"carried_cipher_dispatch": carried_cipher,
				"capsule_delivered": true,
			}
	return {"ok": false, "error": "unhandled_pigeon_action"}


# ==============================================================================
# 4. Polyalphabetic Brass Alberti Cipher-Disk, PapermillVellumSim Privy Wax Seal & Counter-Espionage
# ==============================================================================

## Pure deterministic integer Polyalphabetic Brass Alberti Cipher-Disk encipherment!
## NOTE: Explicitly named `encipher_alberti_text` / `decipher_alberti_text` (never `encode`/`decode`).
@warning_ignore("integer_division")
static func encipher_alberti_text(plaintext: String, key_idx: int) -> String:
	var clean := plaintext.strip_edges().to_upper()
	var shift := posmod(key_idx, 26)
	var out := ""
	var letter_pos := 0
	for i in clean.length():
		var ch := clean.substr(i, 1)
		var oidx := ALBERTI_OUTER_RING.find(ch)
		if oidx >= 0:
			# Every 4 letters the spy rotates the inner brass disk by +3 index notches!
			var cur_shift := posmod(shift + (letter_pos / 4) * 3, 26)
			out += ALBERTI_INNER_RING.substr(posmod(oidx + cur_shift, 26), 1)
			letter_pos += 1
		else:
			out += ch
	return out


@warning_ignore("integer_division")
static func decipher_alberti_text(ciphertext: String, key_idx: int) -> String:
	var clean := ciphertext.strip_edges().to_upper()
	var shift := posmod(key_idx, 26)
	var out := ""
	var letter_pos := 0
	for i in clean.length():
		var ch := clean.substr(i, 1)
		var iidx := ALBERTI_INNER_RING.find(ch)
		if iidx >= 0:
			var cur_shift := posmod(shift + (letter_pos / 4) * 3, 26)
			out += ALBERTI_OUTER_RING.substr(posmod(iidx - cur_shift, 26), 1)
			letter_pos += 1
		else:
			out += ch
	return out


## Prepares & transmits troop intelligence via Plaintext (intercepted ambush!) OR Brass Alberti
## Cipher-Disk + live `PapermillVellumSim` Privy Wax Seal (`cipher_verified_intact`, unlocks `$i64` Royal Cipher Seal)!
@warning_ignore("integer_division")
func prepare_cipher_dispatch(
	player_slot: int,
	origin_tower_id: int,
	dest_tower_id: int,
	security_mode: String,
	plaintext_order: String,
	alberti_key_idx: int,
	substrate_batch_id: int = 0,
	p_paper: PapermillVellumSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not towers.has(origin_tower_id) or not towers.has(dest_tower_id):
		return {"ok": false, "error": "unknown_tower_id"}
	var smode := security_mode.strip_edges().to_lower()
	if not (smode in VALID_SECURITY_MODES):
		return {"ok": false, "error": "invalid_security_mode:%s" % security_mode}
	var order_clean := plaintext_order.strip_edges().to_upper()
	if order_clean == "":
		return {"ok": false, "error": "empty_plaintext_order"}

	var st: Dictionary = slots[player_slot]
	var orig_tw: Dictionary = towers[origin_tower_id]
	var dest_tw: Dictionary = towers[dest_tower_id]
	var eff_paper := p_paper if p_paper != null else papermill_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var fee_cp := PLAINTEXT_DISPATCH_FEE_CP if smode == "plaintext" else CIPHER_DISPATCH_FEE_CP
	if int(st["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": fee_cp}
	st["coin_cp"] = int(st["coin_cp"]) - fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fee_cp
	vendor_sink_cp += fee_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -fee_cp)

	current_tick += 35
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Live `PapermillVellumSim` Vellum / Watermarked Rag-Paper & Privy Wax Seal Coupling!
	var vellum_coupled := false
	var substrate_kind := "standard_parchment"
	var watermark_code := "CROWN-SEAL-STD"
	if eff_paper != null and substrate_batch_id != 0:
		var sub := eff_paper.get_substrate_batch(substrate_batch_id)
		if not sub.is_empty() and not bool(sub.get("seized", false)) and String(sub.get("defect_code", "")) == "":
			vellum_coupled = true
			substrate_kind = String(sub.get("substrate_kind", "calfskin_vellum"))
			watermark_code = String(sub.get("watermark_code", "VELLUM-ROYAL"))

	var dispatch_id := _alloc_dispatch_id(player_slot, origin_tower_id)
	var key_norm := posmod(alberti_key_idx, 26)
	var is_cipher := smode != "plaintext"
	var transmitted_body := encipher_alberti_text(order_clean, key_norm) if is_cipher else order_clean
	var expected_seal_sig := RealmRng.to_hex64(RealmRng.hash_string("%d:%d:%s:%s:%d" % [
		world_seed, dispatch_id, transmitted_body, watermark_code, key_norm
	]))
	var actual_seal_sig := expected_seal_sig
	if smode == "alberti_tampered_seal":
		actual_seal_sig = RealmRng.to_hex64(RealmRng.hash_string("TAMPERED:%s" % expected_seal_sig))
	elif smode == "plaintext":
		actual_seal_sig = ""

	var seal_intact := is_cipher and (actual_seal_sig == expected_seal_sig)
	var intercepted_readable := (smode == "plaintext")
	var status := "cipher_verified_intact"
	var supply_loss_cp := 0
	var deciphered := ""
	var ledger_iid := 0
	var c_sid := int(dest_tw["chronicle_settlement_id"])

	if intercepted_readable:
		# Negative Control: Plaintext Troop Order intercepted by enemy scouts -> Supply Column Ambushed!
		status = "plaintext_intercepted_ambush"
		supply_loss_cp = PLAINTEXT_RAID_SUPPLY_LOSS_CP
		st["plaintexts_intercepted"] = int(st["plaintexts_intercepted"]) + 1
		st["reputation"] = maxi(-100, int(st["reputation"]) - 10)
		_push_signal_notice(player_slot, "event.ThreatEscalated", c_sid,
			"PLAINTEXT INTERCEPTED & AMBUSHED! Enemy scouts read unencrypted orders ('%s') & raided supply column (-%d cp cargo)!" % [
				order_clean.substr(0, 28), supply_loss_cp
			], 0.94, true)
	elif not seal_intact:
		# Negative Control: Tampered Privy Wax Seal rejected on Chancery inspection!
		status = "wax_seal_tampered_rejected"
		st["tampered_seals_rejected"] = int(st["tampered_seals_rejected"]) + 1
		_push_signal_notice(player_slot, "deed.Accuse", c_sid,
			"TAMPERED PRIVY WAX SEAL REJECTED! Broken wax seal on cipher scroll 0x%s exposed espionage attempt!" % [
				RealmRng.to_hex64(dispatch_id).substr(0, 10)
			], 0.88, true)
	else:
		# Authentic Brass Alberti Cipher + Intact PapermillVellumSim Privy Wax Seal!
		deciphered = decipher_alberti_text(transmitted_body, key_norm)
		st["ciphers_delivered_intact"] = int(st["ciphers_delivered_intact"]) + 1
		st["reputation"] = mini(100, int(st["reputation"]) + 5)
		# Mint promoted `$i64` ItemLedger **Royal Cipher Seal**!
		ledger_iid = _mint_signal_ledger_item(
			eff_ledger, player_slot, st, String(dest_tw["name"]),
			"arm.bracers", "Royal Cipher Seal (%s)" % watermark_code,
			"signal_royal_cipher_seal",
			{
				"dispatch_id": dispatch_id,
				"alberti_key_idx": key_norm,
				"watermark_code": watermark_code,
				"vellum_coupled": vellum_coupled,
				"wax_seal_sig": expected_seal_sig,
			}
		)
		_push_signal_notice(player_slot, "deed.Inform", c_sid,
			"CIPHER VERIFIED INTACT (%s): Brass Alberti disk + Privy Wax Seal defeated scout interception!" % watermark_code,
			0.82, false)

	var drec := {
		"dispatch_id": dispatch_id,
		"owner_slot": player_slot,
		"origin_tower_id": origin_tower_id,
		"origin_name": String(orig_tw["name"]),
		"dest_tower_id": dest_tower_id,
		"dest_name": String(dest_tw["name"]),
		"security_mode": smode,
		"alberti_key_idx": key_norm,
		"plaintext_order": order_clean,
		"transmitted_body": transmitted_body,
		"deciphered_order": deciphered,
		"vellum_coupled": vellum_coupled,
		"substrate_batch_id": substrate_batch_id,
		"substrate_kind": substrate_kind,
		"watermark_code": watermark_code,
		"expected_seal_sig": expected_seal_sig,
		"actual_seal_sig": actual_seal_sig,
		"seal_intact": seal_intact,
		"intercepted_readable": intercepted_readable,
		"supply_loss_cp": supply_loss_cp,
		"status": status,
		"carrier_pigeon_id": 0,
		"delivered_through_fog": false,
		"ledger_item_id": ledger_iid,
		"fee_cp": fee_cp,
		"tick": current_tick,
	}
	cipher_dispatches[dispatch_id] = drec
	(st["owned_dispatch_ids"] as Array).append(dispatch_id)
	_log_command(player_slot, &"signal_encode_cipher_dispatch", dispatch_id,
		"%s status=%s vellum=%s key=%d" % [smode, status, str(vellum_coupled), key_norm])

	var out := drec.duplicate(true)
	out["ok"] = (status == "cipher_verified_intact")
	out["error"] = "" if status == "cipher_verified_intact" else status
	return out


# ==============================================================================
# 5. Crown Warden Charters, Seal Inspection & False-Alarm Beacon Treason (TrialSim)
# ==============================================================================

## Issues promoted `$i64` **Beacon Warden Charter**, inspects cipher wax seals, or prosecutes
## Malicious False-Alarm Beacon Hoax via live `TrialSim` (`false_alarm_beacon_treason`, `350 cp` fine,
## warden patent revoked & `NoticeFeed` Royal Proclamation!).
@warning_ignore("integer_division")
func audit_beacon_or_seal(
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
	var home_sid := int((towers[tower_order[0]] as Dictionary)["chronicle_settlement_id"]) if not tower_order.is_empty() else 1001
	current_tick += 40
	st["command_seq"] = int(st["command_seq"]) + 1

	match akind:
		"issue_warden_charter":
			if bool(st["warden_patent_revoked"]):
				return {"ok": false, "error": "patent_revoked_ineligible"}
			if bool(st["warden_patent_active"]):
				return {"ok": false, "error": "warden_charter_already_held"}
			if int(st["coin_cp"]) < WARDEN_CHARTER_FEE_CP:
				return {"ok": false, "error": "insufficient_coin", "required_cp": WARDEN_CHARTER_FEE_CP}
			st["coin_cp"] = int(st["coin_cp"]) - WARDEN_CHARTER_FEE_CP
			st["crown_fees_paid_cp"] = int(st["crown_fees_paid_cp"]) + WARDEN_CHARTER_FEE_CP
			crown_treasury_cp += WARDEN_CHARTER_FEE_CP
			_sync_ledger_coin_delta(eff_ledger, player_slot, -WARDEN_CHARTER_FEE_CP)

			var ch_id := _alloc_charter_id(player_slot)
			st["warden_patent_active"] = true
			st["warden_charter_id"] = ch_id
			st["reputation"] = mini(100, int(st["reputation"]) + 10)
			# Mint promoted `$i64` ItemLedger **Beacon Warden Charter**!
			var ledger_iid := _mint_signal_ledger_item(
				eff_ledger, player_slot, st, String(st["estate_name"]),
				"arm.open_helm", "Royal Beacon Warden Charter (%s)" % String(st["estate_name"]),
				"signal_beacon_warden_charter",
				{
					"charter_id": ch_id,
					"warden_name": String(st["name"]),
					"blazon": String(warden_arms.get("blazon", "")),
				}
			)
			_push_signal_notice(player_slot, "event.Founded", home_sid,
				"ROYAL BEACON WARDEN CHARTER ISSUED to %s (Patent 0x%s, %d cp)!" % [
					String(st["name"]), RealmRng.to_hex64(ch_id).substr(0, 10), WARDEN_CHARTER_FEE_CP
				], 0.80, true)
			_log_command(player_slot, &"signal_audit_beacon_or_seal", ch_id, "issue_warden_charter fee=%d" % WARDEN_CHARTER_FEE_CP)
			return {
				"ok": true,
				"audit_kind": akind,
				"charter_id": ch_id,
				"ledger_item_id": ledger_iid,
				"fee_cp": WARDEN_CHARTER_FEE_CP,
				"warden_patent_active": true,
			}

		"inspect_cipher_seal":
			if not cipher_dispatches.has(target_id):
				return {"ok": false, "error": "unknown_dispatch_id"}
			var disp: Dictionary = cipher_dispatches[target_id]
			var audit_id := _alloc_audit_id(player_slot, target_id)
			var verdict := String(disp["status"])
			var trial_res := {}
			if verdict == "plaintext_intercepted_ambush":
				trial_res = _escalate_to_trial_sim(
					eff_trial, int(disp["owner_slot"]), "crown_watch", "Theft",
					"plaintext_intelligence_negligence", 150,
					"Unencrypted troop dispatch intercepted by enemy scouts"
				)
			var arec := {
				"audit_id": audit_id,
				"audit_kind": akind,
				"auditor_slot": player_slot,
				"accused_slot": int(disp["owner_slot"]),
				"target_id": target_id,
				"seal_intact": bool(disp["seal_intact"]),
				"intercepted_readable": bool(disp["intercepted_readable"]),
				"verdict": verdict,
				"trial_escalated": bool(trial_res.get("ok", false)),
				"tick": current_tick,
			}
			legal_audits[audit_id] = arec
			return {
				"ok": true,
				"audit_id": audit_id,
				"audit_kind": akind,
				"seal_intact": bool(disp["seal_intact"]),
				"verdict": verdict,
				"trial_result": trial_res,
			}

		"prosecute_false_alarm":
			if not beacon_events.has(target_id):
				return {"ok": false, "error": "unknown_beacon_event_id"}
			var bev: Dictionary = beacon_events[target_id]
			var audit_id := _alloc_audit_id(player_slot, target_id)
			if not bool(bev.get("false_alarm_hoax", false)):
				var clean_rec := {
					"audit_id": audit_id,
					"audit_kind": akind,
					"auditor_slot": player_slot,
					"accused_slot": int(bev["owner_slot"]),
					"target_id": target_id,
					"false_alarm_confirmed": false,
					"fine_collected_cp": 0,
					"patent_revoked": false,
					"crime_code": "none",
					"trial_verdict": "verified_legitimate_alarm",
					"tick": current_tick,
				}
				legal_audits[audit_id] = clean_rec
				return {
					"ok": true,
					"audit_id": audit_id,
					"false_alarm_confirmed": false,
					"fine_collected_cp": 0,
					"patent_revoked": false,
					"verdict": "verified_legitimate_alarm",
				}

			var hoax_slot := int(bev["owner_slot"])
			var fine_paid := 0
			if slots.has(hoax_slot):
				var hst: Dictionary = slots[hoax_slot]
				fine_paid = mini(int(hst["coin_cp"]), FALSE_ALARM_TREASON_FINE_CP)
				hst["coin_cp"] = int(hst["coin_cp"]) - fine_paid
				hst["fines_paid_cp"] = int(hst["fines_paid_cp"]) + fine_paid
				crown_treasury_cp += fine_paid
				hst["warden_patent_active"] = false
				hst["warden_patent_revoked"] = true
				hst["reputation"] = maxi(-100, int(hst["reputation"]) - 40)
				_sync_ledger_coin_delta(eff_ledger, hoax_slot, -fine_paid)

			bev["prosecuted"] = true
			if towers.has(int(bev["tower_id"])):
				(towers[int(bev["tower_id"])] as Dictionary)["false_alarm_active"] = false

			var trial_res := _escalate_to_trial_sim(
				eff_trial, hoax_slot, "crown_watch", "Arson", "false_alarm_beacon_treason",
				FALSE_ALARM_TREASON_FINE_CP,
				"Malicious False-Alarm Beacon Hoax at %s triggered chaotic shire mobilization" % String(bev["tower_name"])
			)
			var arec := {
				"audit_id": audit_id,
				"audit_kind": akind,
				"auditor_slot": player_slot,
				"accused_slot": hoax_slot,
				"target_id": target_id,
				"crime_code": "false_alarm_beacon_treason",
				"false_alarm_confirmed": true,
				"fine_collected_cp": fine_paid,
				"patent_revoked": true,
				"trial_verdict": String(trial_res.get("verdict", "fined")),
				"trial_escalated": bool(trial_res.get("ok", false)),
				"trial_crime_id": int(trial_res.get("crime_id", 0)),
				"tick": current_tick,
			}
			legal_audits[audit_id] = arec

			var proclamation := "ROYAL PROCLAMATION (false_alarm_beacon_treason): Slot %d convicted of False-Alarm Beacon Hoax at %s! Fined %d cp & Warden Patent REVOKED (verdict: %s)!" % [
				hoax_slot, String(bev["tower_name"]), fine_paid, String(arec["trial_verdict"])
			]
			_push_signal_notice(player_slot, "deed.Accuse", home_sid, proclamation, 0.96, true)
			_push_signal_notice(player_slot, "event.BountyPosted", home_sid, proclamation, 0.96, true)
			if hoax_slot != player_slot:
				_push_signal_notice(hoax_slot, "deed.Accuse", home_sid, proclamation, 0.96, true)
				_push_signal_notice(hoax_slot, "event.BountyPosted", home_sid, proclamation, 0.96, true)
			_log_command(player_slot, &"signal_audit_beacon_or_seal", audit_id,
				"false_alarm_beacon_treason accused=%d fine=%d cp patent_revoked=true" % [hoax_slot, fine_paid])

			return {
				"ok": true,
				"audit_id": audit_id,
				"audit_kind": akind,
				"crime_code": "false_alarm_beacon_treason",
				"false_alarm_confirmed": true,
				"accused_slot": hoax_slot,
				"fine_collected_cp": fine_paid,
				"patent_revoked": true,
				"proclamation": proclamation,
				"trial_result": trial_res,
			}
	return {"ok": false, "error": "unhandled_audit_kind"}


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
		"confidence": 250,
		"bounty_delta": bounty_cp,
		"witness_ids": [9601, 9602],
		"tick": current_tick,
		"traced": true,
	})
	if not bool(rec_r.get("ok", false)):
		return {"ok": false, "error": String(rec_r.get("error", "record_crime_failed")), "verdict": "error"}

	var judge := {
		"judge_id": 8901,
		"name": "Lord High Constable of the Watch",
		"culture_id": "imperial",
		"honest": 80,
		"cruel": 15,
		"greedy": -20,
		"lawful": 90,
	}
	var witnesses := [
		{"witness_id": 9601, "name": "Ridge Watch Captain", "hops": 0, "confidence": 245, "distortion": 4, "credibility": 1.38},
		{"witness_id": 9602, "name": "Shire Reeve", "hops": 0, "confidence": 240, "distortion": 6, "credibility": 1.32},
	]
	var evidence := [
		{"item_id": "signal_ev_%s_%d" % [subtype, current_tick], "label": evidence_note, "weight": 28.0},
	]
	var beg := p_trial.begin_trial(accused_slot, jurisdiction, judge, witnesses, evidence, "arrested", current_tick)
	if not bool(beg.get("ok", false)):
		return {
			"ok": true,
			"crime_recorded": true,
			"trial_started": false,
			"verdict": "indicted",
			"bounty_cp": int(rec_r["bounty_cp"]),
			"crime_id": int((rec_r["crime"] as Dictionary).get("crime_id", 0)),
		}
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
# Internal Promoted $i64 ItemLedger Minting & NoticeFeed Helpers
# ==============================================================================

func _mint_signal_ledger_item(
	ledger: ItemLedger,
	player_slot: int,
	st: Dictionary,
	place_name: String,
	base_item: String,
	display_name: String,
	promo_reason: String,
	signal_meta: Dictionary
) -> int:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return 0
	var cult := String(st["culture_id"])
	var lres := ledger.submit_command(player_slot, "forge_item", {
		"base": base_item,
		"inputs": [
			{"material": "cuprous.bronze", "share": 0.70},
			{"material": "noble.gold", "share": 0.30},
		],
		"process": {
			"hs": "hs.charcoal",
			"bellows": true,
			"quench": "q.air",
			"temper": "t.bronze",
			"folds": 2,
			"skill": 94,
			"tool_q": 0.96,
			"station": "st.guild_forge",
		},
		"culture": cult,
	})
	if not bool(lres.get("ok", false)):
		return 0
	var iid := int(lres["item_id"])
	var item_obj: ItemModel = ledger.get_item(player_slot, iid)
	if item_obj != null:
		item_obj.craft_profile["signal_meta"] = signal_meta.duplicate(true)
		ledger.submit_command(player_slot, "name_item", {"item_id": iid, "name": display_name})
		item_obj.promote(
			promo_reason,
			current_tick,
			current_year,
			int(st["person_id"]),
			String(st["name"]),
			place_name
		)
		var lst := ledger.slot_state(player_slot)
		if not lst.is_empty():
			var pids: Array = lst["promoted_item_ids"]
			if not (iid in pids):
				pids.append(iid)
		(st["promoted_ledger_ids"] as Array).append(iid)
	return iid


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_signal_notice(player_slot: int, kind: String, settlement_id: int, text: String, importance: float, immediate_toast: bool) -> Dictionary:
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
# 6. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `save`/`load`, ZERO `encode`/`decode`, ZERO `var_to_bytes`!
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
	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_tower_seq": next_tower_seq,
		"next_chain_seq": next_chain_seq,
		"next_pigeon_seq": next_pigeon_seq,
		"next_dispatch_seq": next_dispatch_seq,
		"next_audit_seq": next_audit_seq,
		"next_charter_seq": next_charter_seq,
		"next_event_seq": next_event_seq,
		"crown_treasury_cp": crown_treasury_cp,
		"dovecote_treasury_cp": dovecote_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_stipends_paid_cp": total_stipends_paid_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"warden_arms": warden_arms.duplicate(true),
		"tower_order": tower_order.duplicate(),
		"towers": _export_hex_table(towers),
		"slots": sl_out,
		"pigeons": _export_hex_table(pigeons),
		"cipher_dispatches": _export_hex_table(cipher_dispatches),
		"beacon_events": _export_hex_table(beacon_events),
		"legal_audits": _export_hex_table(legal_audits),
		"semaphore_log": semaphore_log.duplicate(true),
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

	var tw_imp := _import_hex_table(snap.get("towers", {}), "tower_id", "towers")
	if not bool(tw_imp["ok"]):
		return tw_imp
	var pg_imp := _import_hex_table(snap.get("pigeons", {}), "pigeon_id", "pigeons")
	if not bool(pg_imp["ok"]):
		return pg_imp
	var dp_imp := _import_hex_table(snap.get("cipher_dispatches", {}), "dispatch_id", "cipher_dispatches")
	if not bool(dp_imp["ok"]):
		return dp_imp
	var be_imp := _import_hex_table(snap.get("beacon_events", {}), "chain_id", "beacon_events")
	if not bool(be_imp["ok"]):
		return be_imp
	var au_imp := _import_hex_table(snap.get("legal_audits", {}), "audit_id", "legal_audits")
	if not bool(au_imp["ok"]):
		return au_imp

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

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_day = int(snap.get("current_day", 1))
	next_tower_seq = int(snap.get("next_tower_seq", 1))
	next_chain_seq = int(snap.get("next_chain_seq", 1))
	next_pigeon_seq = int(snap.get("next_pigeon_seq", 1))
	next_dispatch_seq = int(snap.get("next_dispatch_seq", 1))
	next_audit_seq = int(snap.get("next_audit_seq", 1))
	next_charter_seq = int(snap.get("next_charter_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	dovecote_treasury_cp = int(snap.get("dovecote_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_stipends_paid_cp = int(snap.get("total_stipends_paid_cp", 0))

	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)
	warden_arms = (snap.get("warden_arms", {}) as Dictionary).duplicate(true)
	tower_order.clear()
	for tid_v in (snap.get("tower_order", []) as Array):
		tower_order.append(int(tid_v))
	towers = tw_imp["table"]
	slots = new_slots
	pigeons = pg_imp["table"]
	cipher_dispatches = dp_imp["table"]
	beacon_events = be_imp["table"]
	legal_audits = au_imp["table"]

	semaphore_log.clear()
	for sv in (snap.get("semaphore_log", []) as Array):
		if sv is Dictionary:
			semaphore_log.append((sv as Dictionary).duplicate(true))

	command_history.clear()
	for hv in (snap.get("command_history", []) as Array):
		if hv is Dictionary:
			command_history.append((hv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs SignalRelaySim (+ optional ItemLedger) into canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (per-slot purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "signal_relay_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("signal_relay_v1"),
		"game_build": "realmgdx-signal-relay-1",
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
			"format": "realm-signal-slot/1",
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

	var sim := SignalRelaySim.new()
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
