class_name ShipwreckSalvageSim
extends RefCounted
## Authoritative Pure Fixed-Point Integer High-Seas Shipwreck Salvage, Inverted Oak Diving Bells,
## Pearl-Diving, Sunken Treasure Galleons & Admiralty Wreckers' Law Engine
## natively inside `game/world/salvage/`.
##
## Features:
##   - Pure fixed-point integer accounting (`cp` copper pence, `bp` basis points `10000 = 100%`,
##     `dc` deci-°C `10 dc = 1.0°C`, `m` depth meters) with exact `$i64` zero-drift coin conservation.
##   - Live C++ `Chronicle` + `MaritimeShippingSim` + `ShipyardArmadaSim` + `CartographySim`:
##       * Seeds authentic submerged wrecks & lagoon pearl reefs across coastal headlands & shoals:
##         `sunken_bullion_carrack` (24m), `hanseatic_spice_cog` (12m),
##         `armada_bronze_cannon_wreck` (20m), `warm_lagoon_pearl_bed` (6m)
##       * Enforces `CartographySim` reef chart discovery gate (uncharted sites rejected with
##         `wreck_uncharted`; charting reveals fog cells & places reef chart pins!).
##   - Live C++ `MatterSim` Inverted Oak Diving-Bell Physics:
##       * Air-Pocket Replenishment: weighted lead-bound air-supply barrels (`air_barrel_hose_active`)
##         sustain breathable O2 down to `28m` for `20m-24m` bullion & bronze cannon recovery;
##         descending past `14m` without air-barrel replenishment triggers `diving_bell_air_exhausted`
##         emergency abort (`0` treasure recovered!).
##       * Abyssal Cold-Water Thermal Gate: freezing winter sea (`4.5°C` / `45 dc`) chills uninsulated
##         divers below `< 6.0°C` (`< 60 dc`) in live `MatterSim` -> `abyssal_hypothermia_abort`
##         unless protected by oilskin-greased woollens + heated deck warming charcoal braziers
##         (`deck_warming_brazier_on = true`, holding diver core `>= 14.0°C`!).
##       * Live `WeatherClimateSim` Sea-State Gate: launching the bell during `gale` / `storm` /
##         high swell triggers `capstan_hawser_snapped` abort, whereas `calm`/`light_breeze`/`chop` succeeds!
##   - Pearl-Diving & Royal Admiralty Receiver-of-Wreck Moiety (`RoyalMintSim` + `$i64` `ItemLedger`):
##       * Assays recovered bullion against live `RoyalMintSim` fineness standards (`9600 bp` Gold Florin /
##         `9250 bp` Sterling Silver) & mints promoted `$i64` `ItemLedger` trophies:
##         Salvaged Spanish-Style Gold Bullion Bar, Recovered Bronze Ship-Culverin, Royal Orient Pearl Strand.
##       * Exact historic 2/3 licensed salvor : 1/3 Crown Receiver-of-Wreck split (`0 cp` drift!).
##       * Unlicensed stealth pilfering (`declare_to_receiver = false`) triggers `concealed_wreck_contraband`
##         full seizure + Admiralty fine + `TrialSim` customs charge + `NoticeFeed` seizure alert!
##   - Admiralty False-Beacon Wreckers' Law (`TrialSim` + `MaritimeShippingSim` + `NoticeFeed`):
##       * Lighting a deceptive coastal headland lantern in fog lures a `MaritimeShippingSim` merchant cog
##         onto rocky shoals -> immediate Admiralty investigation, `TrialSim` prosecution
##         (`wreckers_false_beacon_felony` + `600 cp` fine/bounty + salvage derrick barge confiscation)
##         & Royal Admiralty Proclamation on `NoticeFeed`!
##   - 5 Slot-Scoped `CommandOps` via `GameSession`/`PlayerSlots`/`CommandBus` with strict 2P isolation.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO `to_dict`/`from_dict`!)
##     and `SaveGame` Format-3 `.rlmsav` (`KNOB -> PSLT -> LDGR? -> TRVL -> END_`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-shipwreck-salvage-sim/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Diving-Bell Depth, Oxygen & Live MatterSim Thermal Thresholds
const MAX_UNREPLENISHED_DEPTH_M := 14          # > 14m without air-supply barrel hose -> diving_bell_air_exhausted!
const MAX_REPLENISHED_DEPTH_M := 28            # Max diving bell depth with lead-weighted air-supply barrels
const MIN_SAFE_O2_BP := 2000                   # Below 20.0% breathable O2 -> emergency abort
const HYPOTHERMIA_THRESHOLD_DC := 60           # < 6.0°C (60 dc) live MatterSim diver core -> abyssal_hypothermia_abort!
const SAFE_WARM_RECOVERY_DC := 130             # >= 13.0°C (130 dc) with oilskin woollens + deck warming brazier
const DEFAULT_WINTER_SEA_TEMP_DC := 45         # 4.5°C deep winter sea
const DEFAULT_TEMPERATE_SEA_TEMP_DC := 155     # 15.5°C temperate coastal water
const DEFAULT_LAGOON_SEA_TEMP_DC := 225        # 22.5°C sun-warmed turquoise pearl lagoon
const GALE_WIND_DKTS_THRESHOLD := 220          # >= 22.0 kts or sea_state == "gale" / storm -> capstan_hawser_snapped!

## Admiralty Salvage Moiety & Wreckers' Law Accounting Constants (`cp` copper pence)
const INITIAL_CROWN_ADMIRALTY_VAULT_CP := 8000
const CHART_EXPEDITION_FEE_CP := 35            # Sounding-lead & portolan reef-charting fee
const AIR_BARREL_RIG_FEE_CP := 45              # Weighted lead-bound air-supply barrels & leather hose rig
const DECK_BRAZIER_FUEL_FEE_CP := 25           # Charcoal warming brazier & oilskin-greased woollens
const PEARL_BOAT_FEE_CP := 20                  # Lagoon pearl-diving sinker & basket tender fee
const CONCEALMENT_FINE_CP := 180               # Receiver-of-Wreck contraband concealment fine
const FALSE_BEACON_FINE_CP := 600              # Mandatory Admiralty Wreckers' Felony fine & TrialSim bounty!
const TRUE_BEACON_STIPEND_CP := 40             # Admiralty coastal beacon maintenance stipend

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const WRECK_ID_TAG := 0x69 << 56
const DIVE_ID_TAG := 0x6A << 56
const RECOVERY_ID_TAG := 0x6B << 56
const MOIETY_ID_TAG := 0x6C << 56
const BEACON_ID_TAG := 0x6D << 56
const BARGE_ID_TAG := 0x6E << 56
const HARVEST_ID_TAG := 0x6F << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const SALVAGE_COMMANDS := [
	[&"salvage_chart_wreck",            CommandOps.Route.SIM, ["wreck_id", "grid_x", "grid_z"]],
	[&"salvage_lower_diving_bell",      CommandOps.Route.SIM, ["wreck_id", "air_barrel_hose_active", "deck_warming_brazier_on"]],
	[&"salvage_harvest_pearl_reef",     CommandOps.Route.SIM, ["wreck_id", "basket_dives"]],
	[&"salvage_settle_admiralty_moiety",CommandOps.Route.SIM, ["recovery_id", "declare_to_receiver"]],
	[&"salvage_audit_coast_beacon",     CommandOps.Route.SIM, ["headland_port_id", "action"]],
]

const WRECK_ARCHETYPE_ORDER: Array[String] = [
	"sunken_bullion_carrack",
	"hanseatic_spice_cog",
	"armada_bronze_cannon_wreck",
	"warm_lagoon_pearl_bed",
]

const WRECK_ARCHETYPES := {
	"sunken_bullion_carrack": {
		"archetype_id": "sunken_bullion_carrack",
		"title": "Sunken Bullion Carrack 'Santa Aurelia'",
		"site_kind": "shipwreck",
		"depth_m": 24,
		"hull_decay_days": 120,
		"sea_zone": "deep_shoal",
		"base_sea_temp_dc": 115,
		"winter_sea_temp_dc": 45,
		"base_gross_cp": 1800,
		"assay_metal": "gold",
		"base_fineness_bp": 9600,
		"trophy_kind": "salvaged_gold_bullion_bar",
		"trophy_name": "Salvaged Spanish-Style Gold Bullion Bar",
		"trophy_weight_kg": 4.2,
		"manifest_cargo": ["gold_bullion_bars", "bronze_ship_culverins", "sealed_amphorae"],
		"default_gx": 18,
		"default_gz": 22,
	},
	"hanseatic_spice_cog": {
		"archetype_id": "hanseatic_spice_cog",
		"title": "Hanseatic Spice Cog 'Ostsee Star'",
		"site_kind": "shipwreck",
		"depth_m": 12,
		"hull_decay_days": 90,
		"sea_zone": "coastal_headland",
		"base_sea_temp_dc": 135,
		"winter_sea_temp_dc": 50,
		"base_gross_cp": 720,
		"assay_metal": "silver",
		"base_fineness_bp": 9250,
		"trophy_kind": "salvaged_sealed_amphora",
		"trophy_name": "Pitch-Sealed Hanseatic Spice & Wine Amphora",
		"trophy_weight_kg": 5.6,
		"manifest_cargo": ["sealed_amphorae", "clove_casks", "silver_trade_marks"],
		"default_gx": 28,
		"default_gz": 16,
	},
	"armada_bronze_cannon_wreck": {
		"archetype_id": "armada_bronze_cannon_wreck",
		"title": "Armada Flagship Wreck 'San Cristobal'",
		"site_kind": "shipwreck",
		"depth_m": 20,
		"hull_decay_days": 150,
		"sea_zone": "outer_reef",
		"base_sea_temp_dc": 120,
		"winter_sea_temp_dc": 45,
		"base_gross_cp": 1355,        # Non-multiple of 3 to continuously prove exact 0 cp $i64 split conservation!
		"assay_metal": "silver",
		"base_fineness_bp": 9250,
		"trophy_kind": "recovered_bronze_culverin",
		"trophy_name": "Recovered Bronze Ship-Culverin",
		"trophy_weight_kg": 18.5,
		"manifest_cargo": ["cast_bronze_culverins", "silver_doubloons", "iron_fluke_anchor"],
		"default_gx": 42,
		"default_gz": 26,
	},
	"warm_lagoon_pearl_bed": {
		"archetype_id": "warm_lagoon_pearl_bed",
		"title": "Turquoise Atoll Orient Pearl Reef",
		"site_kind": "pearl_reef",
		"depth_m": 6,
		"hull_decay_days": 360,
		"sea_zone": "warm_lagoon",
		"base_sea_temp_dc": 225,
		"winter_sea_temp_dc": 185,
		"base_gross_cp": 900,
		"assay_metal": "pearl",
		"base_fineness_bp": 9800,
		"trophy_kind": "royal_orient_pearl_strand",
		"trophy_name": "Royal Orient Pearl Strand",
		"trophy_weight_kg": 0.25,
		"manifest_cargo": ["orient_pearl_oysters", "iridescent_mother_of_pearl"],
		"default_gx": 34,
		"default_gz": 44,
	},
}

# ---- Authoritative Pure Fixed-Point Integer Simulation State ----
var world_seed: int = 9601
var current_tick: int = 1440
var current_day: int = 1
var current_year: int = 108
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

## Exact Zero-Drift Monetary Vaults & Accounting Counters (`cp` copper pence)
var initial_crown_vault_cp: int = INITIAL_CROWN_ADMIRALTY_VAULT_CP
var crown_admiralty_vault_cp: int = INITIAL_CROWN_ADMIRALTY_VAULT_CP
var operational_upkeep_sink_cp: int = 0
var seabed_salvage_minted_cp: int = 0
var total_admiralty_moiety_cp: int = 0
var total_salvor_payouts_cp: int = 0
var total_contraband_seized_cp: int = 0
var total_wrecker_fines_cp: int = 0

var next_wreck_seq: int = 1
var next_dive_seq: int = 1
var next_recovery_seq: int = 1
var next_moiety_seq: int = 1
var next_beacon_seq: int = 1
var next_barge_seq: int = 1
var next_harvest_seq: int = 1
var next_notice_seq: int = 1

var realms: Dictionary = {}             # int realm_id -> Dictionary (name, arms)
var headland_ports: Dictionary = {}     # int port_id -> Dictionary (name, owner, beacon_state, wrecks_lured)
var wrecks: Dictionary = {}             # int ($i64) wreck_id -> Dictionary
var archetype_to_wreck: Dictionary = {} # String archetype_id -> int ($i64) wreck_id
var recoveries: Dictionary = {}         # int ($i64) recovery_id -> Dictionary
var slots: Dictionary = {}              # int slot_id -> Per-Slot Isolated Salvor State

var dive_log: Array[Dictionary] = []
var pearl_log: Array[Dictionary] = []
var moiety_log: Array[Dictionary] = []
var contraband_log: Array[Dictionary] = []
var wrecker_docket: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# ---- Non-Owning Live Cross-Subsystem References ----
var maritime_sim: MaritimeShippingSim = null
var shipyard_sim: ShipyardArmadaSim = null
var cartography_sim: CartographySim = null
var royal_mint_sim: RoyalMintSim = null
var weather_sim: WeatherClimateSim = null
var item_ledger: ItemLedger = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 9601, p_tick: int = 1440, p_year: int = 108) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	_sync_day()
	ensure_commands_registered()
	_seed_fallback_world()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in SALVAGE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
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
	current_day = current_tick / TICKS_PER_DAY


func _alloc_id64(tag: int, ent: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# Live Cross-System Attachments (100% Real Repo Subsystems)
# ==============================================================================

func attach_maritime_sim(sim: MaritimeShippingSim) -> void:
	maritime_sim = sim


func attach_shipyard_sim(sim: ShipyardArmadaSim) -> void:
	shipyard_sim = sim


func link_shipyard_salvage_sloop(slot_id: int, vessel_id: int) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if shipyard_sim == null:
		return {"ok": false, "error": "shipyard_sim_not_attached"}
	var v := shipyard_sim.get_vessel(vessel_id)
	if v.is_empty():
		return {"ok": false, "error": "unknown_shipyard_vessel"}
	if int(v.get("owner_slot", -1)) != slot_id:
		return {"ok": false, "error": "vessel_not_owned_by_slot"}
	if String(v.get("stage", "")) != "rigged_launched":
		return {"ok": false, "error": "vessel_not_launched"}
	var sl: Dictionary = slots[slot_id]
	sl["shipyard_vessel_id"] = vessel_id
	sl["salvage_barge_name"] = "Admiralty Salvage Sloop '%s'" % String(v.get("name", "Sloop"))
	return {
		"ok": true,
		"slot_id": slot_id,
		"vessel_id": vessel_id,
		"vessel_class": String(v.get("vessel_class", "")),
		"barge_name": String(sl["salvage_barge_name"]),
	}


func attach_cartography_sim(sim: CartographySim) -> void:
	cartography_sim = sim


func attach_royal_mint_sim(sim: RoyalMintSim) -> void:
	royal_mint_sim = sim


func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func set_tick(new_tick: int) -> void:
	current_tick = maxi(0, new_tick)
	_sync_day()


## GameSession subsystem hooks (`on_join_slot` / `on_leave_slot`).
func on_join_slot(slot_id: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	_sync_day()
	if not has_slot(slot_id):
		join_slot(slot_id, person_id, "Salvor_%d" % slot_id, 2500)


func on_leave_slot(slot_id: int) -> void:
	if slots.has(slot_id):
		(slots[slot_id] as Dictionary)["active"] = false


# ==============================================================================
# Live C++ Chronicle + MaritimeShippingSim Coastal Headlands & Sunken Wrecks
# ==============================================================================

func _make_realm_record(rid: int, rname: String, pref_field: String, pref_charge: String) -> Dictionary:
	var ent := (RealmRng.hash_string("salvage_admiralty:%d:%s" % [rid, rname]) & 0x7FFFFFFF) + 1
	var arms := HeraldryGenerator.generate_arms(world_seed, ent, "imperial", {
		"entity_kind": "faction",
		"entity_name": rname,
		"field_primary": pref_field,
		"charge": pref_charge,
	})
	return {
		"id": rid,
		"name": rname,
		"arms": arms,
		"arms_hash": String(arms["arms_hash"]),
		"blazon": String(arms["blazon"]),
	}


func _seed_fallback_world() -> void:
	realms.clear()
	headland_ports.clear()
	realms[1] = _make_realm_record(1, "Royal Admiralty of Aldermark", "azure", "crown")
	realms[2] = _make_realm_record(2, "Hanseatic Guild of Saltbay", "gules", "wave")
	headland_ports[1001] = {
		"port_id": 1001,
		"name": "Cape Lantern Headland",
		"owner_realm": 1,
		"true_beacon_lit": true,
		"false_beacon_incidents": 0,
		"wrecks_lured": 0,
	}
	headland_ports[1002] = {
		"port_id": 1002,
		"name": "Shoalwatch Point",
		"owner_realm": 2,
		"true_beacon_lit": true,
		"false_beacon_incidents": 0,
		"wrecks_lured": 0,
	}
	_seed_canonical_wrecks()


## Anchors Admiralty coastal headlands, Receiver-of-Wreck jurisdictions & submerged wrecks directly
## to a live C++ `Chronicle` world (plus attached `MaritimeShippingSim` ports if present!).
@warning_ignore("integer_division")
func sync_from_chronicle(chronicle: Object) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	if chronicle.has_method(&"get_tick"):
		var ct := int(chronicle.call(&"get_tick"))
		if ct > 0:
			current_tick = ct
			_sync_day()
	if chronicle.has_method(&"get_year"):
		current_year = maxi(1, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = str(chronicle.call(&"state_hash"))

	var raw_realms: Array[Dictionary] = []
	if chronicle.has_method(&"get_realms"):
		var rr: Variant = chronicle.call(&"get_realms")
		if rr is Array:
			for rv: Variant in (rr as Array):
				if rv is Dictionary and (rv as Dictionary).has("id"):
					raw_realms.append(rv as Dictionary)
	raw_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	realms.clear()
	var fields := ["azure", "gules", "vert", "purpure"]
	var charges := ["crown", "wave", "eagle", "lion"]
	for i in raw_realms.size():
		var rd: Dictionary = raw_realms[i]
		var rid := int(rd["id"])
		var rname := String(rd.get("name", "Admiralty Crown #%d" % rid))
		realms[rid] = _make_realm_record(rid, rname, fields[i % fields.size()], charges[i % charges.size()])
	if realms.is_empty():
		realms[1] = _make_realm_record(1, "Royal Admiralty of Aldermark", "azure", "crown")

	var raw_setls: Array[Dictionary] = []
	for sv: Variant in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			raw_setls.append(sv as Dictionary)
	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	headland_ports.clear()
	var rids := _sorted_int_keys(realms)
	for idx in raw_setls.size():
		var sd: Dictionary = raw_setls[idx]
		var pid := int(sd["id"])
		var owner := int(sd.get("owner", 0))
		if owner <= 0 or not realms.has(owner):
			owner = rids[idx % rids.size()]
		var lh_lit := true
		if maritime_sim != null and maritime_sim.ports.has(pid):
			lh_lit = bool((maritime_sim.ports[pid] as Dictionary).get("lighthouse_lit", true))
		headland_ports[pid] = {
			"port_id": pid,
			"name": String(sd.get("name", "Headland #%d" % pid)),
			"owner_realm": owner,
			"true_beacon_lit": lh_lit,
			"false_beacon_incidents": 0,
			"wrecks_lured": 0,
		}

	chronicle_bound = true
	_seed_canonical_wrecks()
	return {
		"ok": true,
		"chronicle_bound": true,
		"realm_count": realms.size(),
		"headland_port_count": headland_ports.size(),
		"wreck_count": wrecks.size(),
		"chronicle_state_hash": chronicle_state_hash,
	}


func _seed_canonical_wrecks() -> void:
	wrecks.clear()
	archetype_to_wreck.clear()
	var pids := _sorted_int_keys(headland_ports)
	var first_pid := pids[0] if not pids.is_empty() else 1001

	for i in WRECK_ARCHETYPE_ORDER.size():
		var aid: String = WRECK_ARCHETYPE_ORDER[i]
		var spec: Dictionary = WRECK_ARCHETYPES[aid]
		var nearest_pid := pids[i % pids.size()] if not pids.is_empty() else first_pid
		var port_name := String((headland_ports.get(nearest_pid, {}) as Dictionary).get("name", "Cape Lantern"))
		var wseq := next_wreck_seq
		next_wreck_seq += 1
		var wid := _alloc_id64(WRECK_ID_TAG, nearest_pid ^ (wseq * 4099 + i * 97), wseq)

		var gx := int(spec["default_gx"])
		var gz := int(spec["default_gz"])
		var wreck_rec := {
			"wreck_id": wid,
			"archetype_id": aid,
			"title": String(spec["title"]),
			"site_kind": String(spec["site_kind"]),
			"nearest_port_id": nearest_pid,
			"nearest_port_name": port_name,
			"grid_x": gx,
			"grid_z": gz,
			"depth_m": int(spec["depth_m"]),
			"hull_decay_days_remaining": int(spec["hull_decay_days"]),
			"max_hull_decay_days": int(spec["hull_decay_days"]),
			"sea_zone": String(spec["sea_zone"]),
			"base_sea_temp_dc": int(spec["base_sea_temp_dc"]),
			"winter_sea_temp_dc": int(spec["winter_sea_temp_dc"]),
			"base_gross_cp": int(spec["base_gross_cp"]),
			"assay_metal": String(spec["assay_metal"]),
			"base_fineness_bp": int(spec["base_fineness_bp"]),
			"trophy_kind": String(spec["trophy_kind"]),
			"trophy_name": String(spec["trophy_name"]),
			"trophy_weight_kg": int(round(float(spec["trophy_weight_kg"]) * 100.0)), # centi-kg (pure int!)
			"manifest_cargo": (spec["manifest_cargo"] as Array).duplicate(),
			"salvaged": false,
			"salvaged_by_slot": -1,
			"harvest_count": 0,
			"max_harvests": 4 if String(spec["site_kind"]) == "pearl_reef" else 1,
			"charted_by_slots": {},     # str(slot_id) -> true (per-slot reef chart discovery!)
		}
		wrecks[wid] = wreck_rec
		archetype_to_wreck[aid] = wid


func advance_hull_decay_days(days: int) -> Dictionary:
	if days <= 0:
		return {"ok": false, "error": "days_must_be_positive"}
	current_tick += days * TICKS_PER_DAY
	_sync_day()
	var decayed := 0
	for wid: int in _sorted_int_keys(wrecks):
		var w: Dictionary = wrecks[wid]
		if String(w["site_kind"]) == "shipwreck" and not bool(w["salvaged"]):
			w["hull_decay_days_remaining"] = maxi(0, int(w["hull_decay_days_remaining"]) - days)
			if int(w["hull_decay_days_remaining"]) == 0:
				decayed += 1
	return {"ok": true, "days_advanced": days, "decayed_wrecks": decayed, "current_day": current_day}


# ==============================================================================
# Slot Lifecycle (STRICTLY MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 2500,
	shipyard_vessel_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Salvor_%d" % slot_id
	var pid := person_id if person_id != 0 else (88000 + slot_id)
	var bseq := next_barge_seq
	next_barge_seq += 1
	var barge_id := _alloc_id64(BARGE_ID_TAG, pid ^ (slot_id * 1031 + bseq), bseq)
	var first_port := _sorted_int_keys(headland_ports)[0] if not headland_ports.is_empty() else 1001

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"name": clean_name,
		"home_port_id": first_port,
		"start_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"salvage_barge_id": barge_id,
		"salvage_barge_name": "Derrick Barge '%s'" % clean_name.substr(0, 18),
		"shipyard_vessel_id": shipyard_vessel_id,
		"barge_active": true,
		"barge_confiscated": false,
		"admiralty_license_active": true,
		"admiralty_standing": 10,
		"wrecker_felon": false,
		"wrecker_fines_paid_cp": 0,
		"wrecker_bounty_cp": 0,
		"charted_wreck_ids": [],
		"recovery_ids": [],
		"trophy_item_ids": [],
		"successful_dives": 0,
		"aborted_dives": 0,
		"air_exhaustion_aborts": 0,
		"hypothermia_aborts": 0,
		"hawser_snap_aborts": 0,
		"pearl_baskets_harvested": 0,
		"declared_settlements": 0,
		"salvor_moiety_earned_cp": 0,
		"crown_moiety_paid_cp": 0,
		"contraband_seizures": 0,
		"true_beacons_tended": 0,
		"false_beacons_lit": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "salvage_barge_id": barge_id}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	return (slots[slot_id] as Dictionary).duplicate(true) if slots.has(slot_id) else {}


# ==============================================================================
# Unified Slot-Scoped Command Dispatch (`CommandBus` / `GameCommand`)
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
		&"salvage_chart_wreck":
			res = _cmd_chart_wreck(slot_id, int(args["wreck_id"]), int(args["grid_x"]), int(args["grid_z"]), args)
		&"salvage_lower_diving_bell":
			res = _cmd_lower_diving_bell(
				slot_id,
				int(args["wreck_id"]),
				bool(args["air_barrel_hose_active"]),
				bool(args["deck_warming_brazier_on"]),
				args
			)
		&"salvage_harvest_pearl_reef":
			res = _cmd_harvest_pearl_reef(slot_id, int(args["wreck_id"]), int(args["basket_dives"]), args)
		&"salvage_settle_admiralty_moiety":
			res = _cmd_settle_admiralty_moiety(slot_id, int(args["recovery_id"]), bool(args["declare_to_receiver"]), args)
		&"salvage_audit_coast_beacon":
			res = _cmd_audit_coast_beacon(slot_id, int(args["headland_port_id"]), String(args["action"]), args)
		_:
			return {"ok": false, "error": "unknown_salvage_command:%s" % String(op)}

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
# Live C++ MatterSim Inverted Oak Diving-Bell Thermal & Air-Pocket Physics Probe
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


## Computes deterministic fixed-point hydrostatic breathable O2 (`bp`, 0..10000) inside an
## inverted pitch-caulked oak diving bell at `depth_m` meters.
##   - Without air-supply barrels (`air_barrel_hose_active == false`):
##       trapped bell air compresses (`1 + depth/10` atm) & CO2 accumulates; at `<= 14m` O2 holds
##       safely above `2000 bp` (e.g. `12m -> 3100 bp`, `14m -> 2200 bp`), while past `14m`
##       (`20m -> 950 bp`, `24m -> 350 bp`) it drops strictly below `MIN_SAFE_O2_BP (2000 bp)` ->
##       `diving_bell_air_exhausted`!
##   - With weighted lead-bound air-supply barrels (`air_barrel_hose_active == true`):
##       fresh surface air vents continuously via leather hose down to `28m`, holding `>= 7200 bp`!
@warning_ignore("integer_division")
static func compute_diving_bell_o2_bp(depth_m: int, air_barrel_hose_active: bool) -> int:
	var d := clampi(depth_m, 1, 36)
	if air_barrel_hose_active:
		if d > MAX_REPLENISHED_DEPTH_M:
			return maxi(400, 1900 - (d - MAX_REPLENISHED_DEPTH_M) * 350)
		# Continuous lead-weighted barrel replenishment sustains 72%..96% breathable O2 down to 28m
		return clampi(9800 - d * 95, 7100, 9800)
	# Unreplenished trapped bell pocket: drops steeply past 14m!
	if d <= MAX_UNREPLENISHED_DEPTH_M:
		return clampi(9600 - d * 525, 2250, 9600)
	return clampi(1850 - (d - MAX_UNREPLENISHED_DEPTH_M) * 165, 200, 1850)


## Runs a REAL live 3D C++ `MatterSim` Inverted Oak Diving-Bell Thermal & Air-Pocket Probe!
##   - Surrounding deep ocean water cells held at `sea_temp_dc` (e.g. `45 dc` = `4.5°C` winter ocean)
##   - Pitch-caulked oak Diving Bell shell + lead ballast rim enclosing the diver air chamber
##   - When `deck_warming_brazier_on == true` (oilskin-greased woollens + pre-heated deck charcoal
##     brazier & hot iron recovery bricks), live `MatterSim` heat conduction sustains diver core
##     `>= 14.0°C` (`>= 140 dc`) even in `4.5°C` deep winter ocean!
##   - When `deck_warming_brazier_on == false` in freezing `4.5°C` water (`< 6.0°C`), live `MatterSim`
##     steps chill the uninsulated diver compartment below `6.0°C` (`< 60 dc`) -> `abyssal_hypothermia_abort`!
static func run_diving_bell_matter_probe(
	depth_m: int,
	sea_temp_dc: int,
	air_barrel_hose_active: bool,
	deck_warming_brazier_on: bool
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

	var sea_c := clampf(float(sea_temp_dc) / 10.0, 0.5, 32.0)
	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", sea_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 6.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_water := int(mids.get("water", 2))
	var id_wood := int(mids.get("wood", 3))
	var id_iron := int(mids.get("iron", 1))
	var id_char := int(mids.get("char", 17))
	var id_stone := int(mids.get("stone", 1))

	# 1. Fill surrounding deep-sea water bath at `sea_c`
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(11, 11, 11), id_water, true)

	# 2. Inverted pitch-caulked Oak Diving Bell shell (walls x=3..8, z=3..8, y=3..9, open bottom skirt)
	#    with riveted iron hoops & lead-weighted rim around bottom perimeter!
	msim.call(&"paint_box", Vector3i(3, 9, 3), Vector3i(8, 9, 8), id_wood, true)   # Oak crown cap
	msim.call(&"paint_box", Vector3i(3, 3, 3), Vector3i(8, 8, 3), id_wood, true)   # North stave wall
	msim.call(&"paint_box", Vector3i(3, 3, 8), Vector3i(8, 8, 8), id_wood, true)   # South stave wall
	msim.call(&"paint_box", Vector3i(3, 3, 3), Vector3i(3, 8, 8), id_wood, true)   # West stave wall
	msim.call(&"paint_box", Vector3i(8, 3, 3), Vector3i(8, 8, 8), id_wood, true)   # East stave wall
	# Weighted rim ring at y=3
	msim.call(&"paint_box", Vector3i(3, 3, 3), Vector3i(8, 3, 3), id_iron, true)
	msim.call(&"paint_box", Vector3i(3, 3, 8), Vector3i(8, 3, 8), id_iron, true)

	# 3. Clear interior trapped air pocket (x=4..7, y=4..8, z=4..7) & place diver thermal bench at (5..6, 5..6, 5..6)
	msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(7, 8, 7), 0, true)
	msim.call(&"paint_box", Vector3i(5, 5, 5), Vector3i(6, 6, 6), id_stone, true)

	# Initialize surrounding sea water strictly at `sea_c`
	for x in range(0, 12):
		for y in range(0, 12):
			for z in range(0, 12):
				msim.call(&"set_temperature", Vector3i(x, y, z), sea_c)

	if deck_warming_brazier_on:
		# Oilskin-greased woollens + hot charcoal deck recovery brazier & heated warming bricks inside bell grating!
		msim.call(&"paint_box", Vector3i(5, 4, 5), Vector3i(6, 4, 6), id_char, true)
		for x in range(4, 8):
			for y in range(4, 9):
				for z in range(4, 8):
					msim.call(&"set_temperature", Vector3i(x, y, z), maxf(sea_c, 18.6))
		for x in range(5, 7):
			for z in range(5, 7):
				msim.call(&"set_temperature", Vector3i(x, 4, z), 98.0)
	else:
		# Uninsulated diver in cold ocean: bell air & diver bench equilibrate directly with surrounding frigid water!
		for x in range(4, 8):
			for y in range(4, 9):
				for z in range(4, 8):
					msim.call(&"set_temperature", Vector3i(x, y, z), sea_c + 0.4)

	var temp_curve_dc: Array[int] = []
	var last_core_c := sea_c
	var min_core_c := 999.0

	for _step in range(10):
		# Maintain deep-sea infinite cold bath boundary + optional heated warming brazier core
		for x in range(0, 12):
			for z in range(0, 12):
				msim.call(&"set_temperature", Vector3i(x, 1, z), sea_c)
				msim.call(&"set_temperature", Vector3i(x, 11, z), sea_c)
		if deck_warming_brazier_on:
			for x in range(5, 7):
				for z in range(5, 7):
					msim.call(&"set_temperature", Vector3i(x, 4, z), 98.0)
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
						if tc < min_core_c:
							min_core_c = tc
		last_core_c = sum_c / float(maxi(1, cnt))
		temp_curve_dc.append(int(round(last_core_c * 10.0)))

	var diver_temp_dc := int(round(last_core_c * 10.0))
	var min_temp_dc := int(round((min_core_c if min_core_c < 900.0 else last_core_c) * 10.0))
	var bell_o2_bp := compute_diving_bell_o2_bp(depth_m, air_barrel_hose_active)
	var pressure_datm := 10 + maxi(0, depth_m)

	var air_exhausted := (depth_m > MAX_UNREPLENISHED_DEPTH_M and not air_barrel_hose_active) \
		or (bell_o2_bp < MIN_SAFE_O2_BP)
	var hypothermia_abort := (diver_temp_dc < HYPOTHERMIA_THRESHOLD_DC)

	return {
		"ok": true,
		"depth_m": depth_m,
		"pressure_datm": pressure_datm,
		"sea_temp_dc": sea_temp_dc,
		"air_barrel_hose_active": air_barrel_hose_active,
		"deck_warming_brazier_on": deck_warming_brazier_on,
		"bell_o2_bp": bell_o2_bp,
		"diver_temp_dc": diver_temp_dc,
		"min_diver_temp_dc": min_temp_dc,
		"air_exhausted": air_exhausted,
		"hypothermia_abort": hypothermia_abort,
		"safe_dive": (not air_exhausted) and (not hypothermia_abort),
		"temp_curve_dc": temp_curve_dc,
	}


## Evaluates live sea-state & sea-temperature from attached `WeatherClimateSim` (plus optional overrides).
func get_sea_conditions(wreck: Dictionary, args: Dictionary = {}) -> Dictionary:
	var weather_state := "clear"
	var season := "Summer"
	var wind_dkts := 75
	var sea_state := "calm"
	var ambient_dc := 160
	var used_live_weather := false

	if weather_sim != null:
		used_live_weather = true
		var snap := weather_sim.get_snapshot()
		var sw := weather_sim.to_sailing_wind()
		weather_state = String(snap.get("weather_state", "clear"))
		season = String(snap.get("season", "Summer"))
		wind_dkts = int(snap.get("wind_speed_dkts", 75))
		ambient_dc = int(snap.get("ambient_temp_dc", 160))
		sea_state = String(sw.get("sea_state", "calm"))

	if args.has("weather_override") and String(args["weather_override"]) != "":
		weather_state = String(args["weather_override"]).strip_edges().to_lower()
	if args.has("sea_state_override") and String(args["sea_state_override"]) != "":
		sea_state = String(args["sea_state_override"]).strip_edges().to_lower()
	if args.has("wind_speed_dkts"):
		wind_dkts = int(args["wind_speed_dkts"])

	var sea_temp_dc := int(wreck.get("base_sea_temp_dc", DEFAULT_TEMPERATE_SEA_TEMP_DC))
	if season == "Winter" or weather_state in ["blizzard", "snow"] or ambient_dc <= 30:
		sea_temp_dc = int(wreck.get("winter_sea_temp_dc", DEFAULT_WINTER_SEA_TEMP_DC))
	if args.has("sea_temp_dc"):
		sea_temp_dc = int(args["sea_temp_dc"])

	var is_gale := (sea_state == "gale") \
		or (weather_state in ["storm", "blizzard"]) \
		or (wind_dkts >= GALE_WIND_DKTS_THRESHOLD)
	return {
		"used_live_weather": used_live_weather,
		"weather_state": weather_state,
		"season": season,
		"wind_speed_dkts": wind_dkts,
		"sea_state": "gale" if is_gale else sea_state,
		"is_gale": is_gale,
		"ambient_temp_dc": ambient_dc,
		"sea_temp_dc": sea_temp_dc,
	}


# ==============================================================================
# Command 1: `salvage_chart_wreck` (`CartographySim` Reef Chart Discovery Gate!)
# ==============================================================================

func _cmd_chart_wreck(
	slot_id: int,
	wreck_id: int,
	grid_x: int,
	grid_z: int,
	args: Dictionary
) -> Dictionary:
	if not wrecks.has(wreck_id):
		return {"ok": false, "error": "unknown_wreck_id"}
	var sl: Dictionary = slots[slot_id]
	if bool(sl["barge_confiscated"]):
		return {"ok": false, "error": "barge_confiscated_wrecker_banned"}
	if grid_x < 0 or grid_x >= CartographySim.GRID_W or grid_z < 0 or grid_z >= CartographySim.GRID_H:
		return {"ok": false, "error": "chart_coordinates_out_of_bounds"}

	var w: Dictionary = wrecks[wreck_id]
	var charted_map: Dictionary = w["charted_by_slots"]
	var already_charted := bool(charted_map.get(str(slot_id), false))

	# Verify or chart reef coordinates via live CartographySim!
	var carto_pin_id := 0
	var carto_verified := false
	var carto_fog_before := CartographySim.FOG_UNEXPLORED
	var carto_fog_after := CartographySim.FOG_CHARTED
	var wx := int(w["grid_x"])
	var wz := int(w["grid_z"])

	# Require survey coordinates within 6 grid cells of the true reef coordinates!
	var dist_manhattan := absi(grid_x - wx) + absi(grid_z - wz)
	if dist_manhattan > 6:
		return {
			"ok": false,
			"error": "reef_coordinates_off_bearing",
			"expected_x": wx,
			"expected_z": wz,
			"distance_tiles": dist_manhattan,
		}

	if cartography_sim != null:
		if not cartography_sim.is_slot_active(slot_id):
			cartography_sim.join_slot(slot_id, int(sl["person_id"]), String(sl["name"]))
		carto_fog_before = cartography_sim.get_fog_cell(slot_id, wx, wz)
		var require_precharted := bool(args.get("require_precharted_fog", false))
		if require_precharted and carto_fog_before != CartographySim.FOG_CHARTED:
			return {
				"ok": false,
				"error": "cartography_cell_uncharted",
				"fog_state": carto_fog_before,
				"grid_x": wx,
				"grid_z": wz,
			}
		if carto_fog_before != CartographySim.FOG_CHARTED:
			cartography_sim.explore_step(slot_id, wx, wz)
		carto_fog_after = cartography_sim.get_fog_cell(slot_id, wx, wz)
		carto_verified = (carto_fog_after == CartographySim.FOG_CHARTED)
		if not already_charted:
			var pin_type := "treasure" if String(w["site_kind"]) == "shipwreck" else "resource"
			var pin_r := cartography_sim.place_pin(
				slot_id, wx, wz, pin_type,
				String(w["title"]).substr(0, 44),
				"Depth %dm · Admiralty Reef Chart" % int(w["depth_m"])
			)
			if bool(pin_r.get("ok", false)):
				carto_pin_id = int(pin_r["pin_id"])

	var fee_paid := 0
	if not already_charted:
		if int(sl["coin_cp"]) < CHART_EXPEDITION_FEE_CP:
			return {"ok": false, "error": "insufficient_coin_for_charting", "required_cp": CHART_EXPEDITION_FEE_CP}
		sl["coin_cp"] = int(sl["coin_cp"]) - CHART_EXPEDITION_FEE_CP
		operational_upkeep_sink_cp += CHART_EXPEDITION_FEE_CP
		fee_paid = CHART_EXPEDITION_FEE_CP
		charted_map[str(slot_id)] = true
		var clist: Array = sl["charted_wreck_ids"]
		if not (wreck_id in clist):
			clist.append(wreck_id)

	var notice_routed := _emit_notice_event(
		slot_id, "event.PolicyEnacted", int(w["nearest_port_id"]),
		"Reef Chart Entered: %s located at (%d, %d), depth %dm off %s." % [
			String(w["title"]), wx, wz, int(w["depth_m"]), String(w["nearest_port_name"])
		], false
	)
	return {
		"ok": true,
		"wreck_id": wreck_id,
		"archetype_id": String(w["archetype_id"]),
		"title": String(w["title"]),
		"depth_m": int(w["depth_m"]),
		"grid_x": wx,
		"grid_z": wz,
		"fee_paid_cp": fee_paid,
		"cartography_verified": carto_verified,
		"cartography_fog_before": carto_fog_before,
		"cartography_fog_after": carto_fog_after,
		"cartography_pin_id": carto_pin_id,
		"notice": notice_routed,
	}


# ==============================================================================
# Command 2: `salvage_lower_diving_bell` (Weather Gale + Live MatterSim O2 & Cold!)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_lower_diving_bell(
	slot_id: int,
	wreck_id: int,
	air_barrel_hose_active: bool,
	deck_warming_brazier_on: bool,
	args: Dictionary
) -> Dictionary:
	if not wrecks.has(wreck_id):
		return {"ok": false, "error": "unknown_wreck_id"}
	var sl: Dictionary = slots[slot_id]
	if bool(sl["barge_confiscated"]) or not bool(sl["barge_active"]):
		return {"ok": false, "error": "barge_confiscated_wrecker_banned"}

	var w: Dictionary = wrecks[wreck_id]
	if String(w["site_kind"]) != "shipwreck":
		return {"ok": false, "error": "site_is_pearl_reef_use_harvest"}
	if bool(w["salvaged"]):
		return {"ok": false, "error": "wreck_already_salvaged"}
	if int(w["hull_decay_days_remaining"]) <= 0:
		return {"ok": false, "error": "wreck_hull_collapsed"}

	# 1. Reef Chart Discovery Gate (CartographySim!)
	var charted_map: Dictionary = w["charted_by_slots"]
	if not bool(charted_map.get(str(slot_id), false)):
		return {"ok": false, "error": "wreck_uncharted", "wreck_id": wreck_id}

	# Deduct diving-bell rigging & deck brazier fuel upkeep upfront (exact zero-drift accounting!)
	var rig_fee_cp := (AIR_BARREL_RIG_FEE_CP if air_barrel_hose_active else 0) \
		+ (DECK_BRAZIER_FUEL_FEE_CP if deck_warming_brazier_on else 0)
	if int(sl["coin_cp"]) < rig_fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_dive_rig", "required_cp": rig_fee_cp}
	if rig_fee_cp > 0:
		sl["coin_cp"] = int(sl["coin_cp"]) - rig_fee_cp
		operational_upkeep_sink_cp += rig_fee_cp

	var dseq := next_dive_seq
	next_dive_seq += 1
	var dive_id := _alloc_id64(DIVE_ID_TAG, wreck_id ^ (slot_id * 131 + dseq), dseq)
	var depth_m := int(w["depth_m"])

	# 2. Live WeatherClimateSim Sea-State Gate -> `capstan_hawser_snapped` during gale/storm!
	var sea := get_sea_conditions(w, args)
	if bool(sea["is_gale"]):
		sl["aborted_dives"] = int(sl["aborted_dives"]) + 1
		sl["hawser_snap_aborts"] = int(sl["hawser_snap_aborts"]) + 1
		var gale_rec := {
			"dive_id": dive_id,
			"slot_id": slot_id,
			"wreck_id": wreck_id,
			"archetype_id": String(w["archetype_id"]),
			"depth_m": depth_m,
			"outcome": "capstan_hawser_snapped",
			"sea_state": String(sea["sea_state"]),
			"wind_speed_dkts": int(sea["wind_speed_dkts"]),
			"sea_temp_dc": int(sea["sea_temp_dc"]),
			"air_barrel_hose_active": air_barrel_hose_active,
			"deck_warming_brazier_on": deck_warming_brazier_on,
			"bell_o2_bp": compute_diving_bell_o2_bp(depth_m, air_barrel_hose_active),
			"diver_temp_dc": int(sea["sea_temp_dc"]),
			"treasure_recovered": 0,
			"recovery_id": 0,
			"tick": current_tick,
		}
		dive_log.append(gale_rec)
		var g_not := _emit_notice_event(
			slot_id, "event.ThreatEscalated", int(w["nearest_port_id"]),
			"CAPSTAN HAWSER SNAPPED! Gale swells (%d.%d kts) force emergency Diving Bell haul-up off %s (0 recovered)." % [
				int(sea["wind_speed_dkts"]) / 10, int(sea["wind_speed_dkts"]) % 10, String(w["title"])
			], true
		)
		return {
			"ok": false,
			"error": "capstan_hawser_snapped",
			"abort_reason": "capstan_hawser_snapped",
			"dive_id": dive_id,
			"wreck_id": wreck_id,
			"sea_state": String(sea["sea_state"]),
			"wind_speed_dkts": int(sea["wind_speed_dkts"]),
			"treasure_recovered": 0,
			"recovery_id": 0,
			"rig_fee_cp": rig_fee_cp,
			"notice": g_not,
		}

	# 3. Live C++ MatterSim Inverted Oak Diving-Bell Thermal & Air-Pocket Physics Probe!
	var sea_temp_dc := int(sea["sea_temp_dc"])
	var probe := run_diving_bell_matter_probe(depth_m, sea_temp_dc, air_barrel_hose_active, deck_warming_brazier_on)
	if not bool(probe.get("ok", false)):
		return {"ok": false, "error": String(probe.get("error", "matter_probe_failed"))}

	var bell_o2_bp := int(probe["bell_o2_bp"])
	var diver_temp_dc := int(probe["diver_temp_dc"])

	# Check Abyssal Cold Hypothermia Gate FIRST if freezing water without deck warming brazier,
	# and Air-Exhaustion Gate if descending past 14m without air-supply barrel hose!
	if bool(probe["air_exhausted"]):
		sl["aborted_dives"] = int(sl["aborted_dives"]) + 1
		sl["air_exhaustion_aborts"] = int(sl["air_exhaustion_aborts"]) + 1
		dive_log.append({
			"dive_id": dive_id,
			"slot_id": slot_id,
			"wreck_id": wreck_id,
			"archetype_id": String(w["archetype_id"]),
			"depth_m": depth_m,
			"outcome": "diving_bell_air_exhausted",
			"sea_state": String(sea["sea_state"]),
			"wind_speed_dkts": int(sea["wind_speed_dkts"]),
			"sea_temp_dc": sea_temp_dc,
			"air_barrel_hose_active": air_barrel_hose_active,
			"deck_warming_brazier_on": deck_warming_brazier_on,
			"bell_o2_bp": bell_o2_bp,
			"diver_temp_dc": diver_temp_dc,
			"treasure_recovered": 0,
			"recovery_id": 0,
			"tick": current_tick,
		})
		var a_not := _emit_notice_event(
			slot_id, "event.ThreatEscalated", int(w["nearest_port_id"]),
			"DIVING BELL AIR EXHAUSTED at %dm (O2 %d.%d%%)! Emergency abort — lower weighted air-supply barrels to dive below 14m!" % [
				depth_m, bell_o2_bp / 100, (bell_o2_bp % 100) / 10
			], true
		)
		return {
			"ok": false,
			"error": "diving_bell_air_exhausted",
			"abort_reason": "diving_bell_air_exhausted",
			"dive_id": dive_id,
			"wreck_id": wreck_id,
			"depth_m": depth_m,
			"bell_o2_bp": bell_o2_bp,
			"diver_temp_dc": diver_temp_dc,
			"treasure_recovered": 0,
			"recovery_id": 0,
			"matter_probe": probe,
			"notice": a_not,
		}

	if bool(probe["hypothermia_abort"]):
		sl["aborted_dives"] = int(sl["aborted_dives"]) + 1
		sl["hypothermia_aborts"] = int(sl["hypothermia_aborts"]) + 1
		dive_log.append({
			"dive_id": dive_id,
			"slot_id": slot_id,
			"wreck_id": wreck_id,
			"archetype_id": String(w["archetype_id"]),
			"depth_m": depth_m,
			"outcome": "abyssal_hypothermia_abort",
			"sea_state": String(sea["sea_state"]),
			"wind_speed_dkts": int(sea["wind_speed_dkts"]),
			"sea_temp_dc": sea_temp_dc,
			"air_barrel_hose_active": air_barrel_hose_active,
			"deck_warming_brazier_on": deck_warming_brazier_on,
			"bell_o2_bp": bell_o2_bp,
			"diver_temp_dc": diver_temp_dc,
			"treasure_recovered": 0,
			"recovery_id": 0,
			"tick": current_tick,
		})
		var h_not := _emit_notice_event(
			slot_id, "event.ThreatEscalated", int(w["nearest_port_id"]),
			"ABYSSAL HYPOTHERMIA ABORT! Winter sea (%d.%d°C) chilled diver to %d.%d°C (MatterSim) — light deck warming charcoal brazier & grease oilskin woollens!" % [
				sea_temp_dc / 10, absi(sea_temp_dc) % 10, diver_temp_dc / 10, absi(diver_temp_dc) % 10
			], true
		)
		return {
			"ok": false,
			"error": "abyssal_hypothermia_abort",
			"abort_reason": "abyssal_hypothermia_abort",
			"dive_id": dive_id,
			"wreck_id": wreck_id,
			"depth_m": depth_m,
			"sea_temp_dc": sea_temp_dc,
			"bell_o2_bp": bell_o2_bp,
			"diver_temp_dc": diver_temp_dc,
			"treasure_recovered": 0,
			"recovery_id": 0,
			"matter_probe": probe,
			"notice": h_not,
		}

	# 4. Successful Deep Diving-Bell Salvage Recovery!
	var rseq := next_recovery_seq
	next_recovery_seq += 1
	var rec_id := _alloc_id64(RECOVERY_ID_TAG, wreck_id ^ (slot_id * 509 + rseq), rseq)
	var custom_gross := int(args.get("gross_override_cp", 0))
	var gross_cp := custom_gross if custom_gross > 0 else int(w["base_gross_cp"])

	w["salvaged"] = true
	w["salvaged_by_slot"] = slot_id
	w["harvest_count"] = int(w["harvest_count"]) + 1
	sl["successful_dives"] = int(sl["successful_dives"]) + 1
	(sl["recovery_ids"] as Array).append(rec_id)

	var rec := {
		"recovery_id": rec_id,
		"dive_id": dive_id,
		"slot_id": slot_id,
		"wreck_id": wreck_id,
		"archetype_id": String(w["archetype_id"]),
		"wreck_title": String(w["title"]),
		"nearest_port_id": int(w["nearest_port_id"]),
		"nearest_port_name": String(w["nearest_port_name"]),
		"depth_m": depth_m,
		"assay_metal": String(w["assay_metal"]),
		"base_fineness_bp": int(w["base_fineness_bp"]),
		"assayed_fineness_bp": int(w["base_fineness_bp"]),
		"base_gross_cp": gross_cp,
		"assayed_gross_cp": gross_cp,
		"trophy_kind": String(w["trophy_kind"]),
		"trophy_name": String(w["trophy_name"]),
		"trophy_weight_ckg": int(w["trophy_weight_kg"]),
		"manifest_cargo": (w["manifest_cargo"] as Array).duplicate(),
		"status": "pending_receiver_declaration",
		"settled": false,
		"salvor_share_cp": 0,
		"crown_moiety_cp": 0,
		"minted_item_id": 0,
		"recovered_tick": current_tick,
	}
	recoveries[rec_id] = rec

	dive_log.append({
		"dive_id": dive_id,
		"slot_id": slot_id,
		"wreck_id": wreck_id,
		"archetype_id": String(w["archetype_id"]),
		"depth_m": depth_m,
		"outcome": "recovered_clean",
		"sea_state": String(sea["sea_state"]),
		"wind_speed_dkts": int(sea["wind_speed_dkts"]),
		"sea_temp_dc": sea_temp_dc,
		"air_barrel_hose_active": air_barrel_hose_active,
		"deck_warming_brazier_on": deck_warming_brazier_on,
		"bell_o2_bp": bell_o2_bp,
		"diver_temp_dc": diver_temp_dc,
		"treasure_recovered": 1,
		"recovery_id": rec_id,
		"tick": current_tick,
	})

	var ok_not := _emit_notice_event(
		slot_id, "event.Crafted", int(w["nearest_port_id"]),
		"DIVING BELL HAUL RAISED! Recovered %s from %dm off %s (O2 %d%%, Core %d.%d°C) — report to Receiver-of-Wreck!" % [
			String(w["trophy_name"]), depth_m, String(w["nearest_port_name"]),
			bell_o2_bp / 100, diver_temp_dc / 10, absi(diver_temp_dc) % 10
		], true
	)
	return {
		"ok": true,
		"outcome": "recovered_clean",
		"dive_id": dive_id,
		"recovery_id": rec_id,
		"wreck_id": wreck_id,
		"archetype_id": String(w["archetype_id"]),
		"depth_m": depth_m,
		"bell_o2_bp": bell_o2_bp,
		"diver_temp_dc": diver_temp_dc,
		"sea_temp_dc": sea_temp_dc,
		"sea_state": String(sea["sea_state"]),
		"gross_value_cp": gross_cp,
		"trophy_name": String(w["trophy_name"]),
		"rig_fee_cp": rig_fee_cp,
		"matter_probe": probe,
		"notice": ok_not,
	}


# ==============================================================================
# Command 3: `salvage_harvest_pearl_reef` (Shallow Sun-Warmed Lagoon Pearl-Diving!)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_harvest_pearl_reef(
	slot_id: int,
	wreck_id: int,
	basket_dives: int,
	args: Dictionary
) -> Dictionary:
	if not wrecks.has(wreck_id):
		return {"ok": false, "error": "unknown_wreck_id"}
	var sl: Dictionary = slots[slot_id]
	if bool(sl["barge_confiscated"]) or not bool(sl["barge_active"]):
		return {"ok": false, "error": "barge_confiscated_wrecker_banned"}
	if basket_dives <= 0 or basket_dives > 6:
		return {"ok": false, "error": "basket_dives_out_of_range"}

	var w: Dictionary = wrecks[wreck_id]
	if String(w["site_kind"]) != "pearl_reef":
		return {"ok": false, "error": "site_not_a_pearl_reef"}
	var charted_map: Dictionary = w["charted_by_slots"]
	if not bool(charted_map.get(str(slot_id), false)):
		return {"ok": false, "error": "wreck_uncharted", "wreck_id": wreck_id}
	if int(w["harvest_count"]) >= int(w["max_harvests"]):
		return {"ok": false, "error": "pearl_reef_temporarily_depleted"}

	var sea := get_sea_conditions(w, args)
	if bool(sea["is_gale"]):
		return {
			"ok": false,
			"error": "lagoon_surf_too_rough",
			"sea_state": String(sea["sea_state"]),
		}

	var fee_cp := PEARL_BOAT_FEE_CP * basket_dives
	if int(sl["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_pearl_tender", "required_cp": fee_cp}
	sl["coin_cp"] = int(sl["coin_cp"]) - fee_cp
	operational_upkeep_sink_cp += fee_cp

	var hseq := next_harvest_seq
	next_harvest_seq += 1
	var harvest_id := _alloc_id64(HARVEST_ID_TAG, wreck_id ^ (slot_id * 317 + hseq), hseq)

	var oysters_opened := 0
	var orient_pearls := 0
	for bi in basket_dives:
		var o_roll := RealmRng.draw_int_range(world_seed, harvest_id, RealmRng.STREAM_PLR_GATHER, bi + 1, current_tick, 14, 24)
		var p_roll := RealmRng.draw_int_range(world_seed, harvest_id, RealmRng.STREAM_CNT_LOOT, bi + 11, current_tick, 3, 6)
		oysters_opened += o_roll
		orient_pearls += p_roll

	var gross_cp := orient_pearls * 54 + oysters_opened * 3
	var rseq := next_recovery_seq
	next_recovery_seq += 1
	var rec_id := _alloc_id64(RECOVERY_ID_TAG, harvest_id ^ (slot_id * 409 + rseq), rseq)

	w["harvest_count"] = int(w["harvest_count"]) + 1
	sl["pearl_baskets_harvested"] = int(sl["pearl_baskets_harvested"]) + basket_dives
	(sl["recovery_ids"] as Array).append(rec_id)

	var rec := {
		"recovery_id": rec_id,
		"dive_id": harvest_id,
		"slot_id": slot_id,
		"wreck_id": wreck_id,
		"archetype_id": String(w["archetype_id"]),
		"wreck_title": String(w["title"]),
		"nearest_port_id": int(w["nearest_port_id"]),
		"nearest_port_name": String(w["nearest_port_name"]),
		"depth_m": int(w["depth_m"]),
		"assay_metal": "pearl",
		"base_fineness_bp": 9800,
		"assayed_fineness_bp": 9800,
		"base_gross_cp": gross_cp,
		"assayed_gross_cp": gross_cp,
		"trophy_kind": "royal_orient_pearl_strand",
		"trophy_name": "Royal Orient Pearl Strand",
		"trophy_weight_ckg": 25,
		"manifest_cargo": ["orient_pearls:%d" % orient_pearls, "mother_of_pearl_shells:%d" % oysters_opened],
		"status": "pending_receiver_declaration",
		"settled": false,
		"salvor_share_cp": 0,
		"crown_moiety_cp": 0,
		"minted_item_id": 0,
		"recovered_tick": current_tick,
	}
	recoveries[rec_id] = rec

	pearl_log.append({
		"harvest_id": harvest_id,
		"recovery_id": rec_id,
		"slot_id": slot_id,
		"wreck_id": wreck_id,
		"basket_dives": basket_dives,
		"oysters_opened": oysters_opened,
		"orient_pearls": orient_pearls,
		"gross_cp": gross_cp,
		"tick": current_tick,
	})

	var p_not := _emit_notice_event(
		slot_id, "event.Crafted", int(w["nearest_port_id"]),
		"Lagoon Pearl Harvest: %d baskets opened %d oysters yielding %d Orient Pearls (est. %d cp)!" % [
			basket_dives, oysters_opened, orient_pearls, gross_cp
		], true
	)
	return {
		"ok": true,
		"harvest_id": harvest_id,
		"recovery_id": rec_id,
		"wreck_id": wreck_id,
		"basket_dives": basket_dives,
		"oysters_opened": oysters_opened,
		"orient_pearls": orient_pearls,
		"gross_value_cp": gross_cp,
		"tender_fee_cp": fee_cp,
		"notice": p_not,
	}


# ==============================================================================
# Command 4: `salvage_settle_admiralty_moiety` (`RoyalMintSim` Assay + 2/3 : 1/3 $i64 Split!)
# ==============================================================================

## Assays recovered gold/silver bullion against live `RoyalMintSim` sovereign fineness standards!
@warning_ignore("integer_division")
func _assay_with_royal_mint(rec: Dictionary) -> Dictionary:
	var metal := String(rec["assay_metal"])
	var base_fineness := int(rec["base_fineness_bp"])
	var base_gross := int(rec["base_gross_cp"])
	var mint_coupled := false
	var mint_standard_name := "Admiralty Assay Standard"
	var mint_fineness_bp := base_fineness

	if royal_mint_sim != null and (metal == "gold" or metal == "silver"):
		var cids := royal_mint_sim.list_currency_ids()
		var picked: Dictionary = {}
		for cid: int in cids:
			var cur := royal_mint_sim.get_currency(cid)
			if String(cur.get("metal", "")) == metal:
				picked = cur
				break
		if picked.is_empty() and not cids.is_empty():
			picked = royal_mint_sim.get_currency(cids[0])
		if not picked.is_empty():
			mint_coupled = true
			mint_standard_name = String(picked.get("coin_name", "Royal Mint Standard"))
			mint_fineness_bp = int(picked.get("statutory_fineness_bp",
				RoyalMintSim.FLORIN_FINENESS_BP if metal == "gold" else RoyalMintSim.STERLING_FINENESS_BP))
	elif metal == "gold":
		mint_standard_name = "Sovereign Gold Florin Standard"
		mint_fineness_bp = RoyalMintSim.FLORIN_FINENESS_BP
	elif metal == "silver":
		mint_standard_name = "Royal Sterling Standard"
		mint_fineness_bp = RoyalMintSim.STERLING_FINENESS_BP
	else:
		mint_standard_name = "Lagoon Nacre Grading Gauge"
		mint_fineness_bp = 9800

	var assayed_gross := base_gross
	if mint_fineness_bp > 0 and base_fineness > 0:
		assayed_gross = maxi(30, (base_gross * mint_fineness_bp + (base_fineness / 2)) / base_fineness)

	return {
		"mint_coupled": mint_coupled,
		"standard_name": mint_standard_name,
		"assayed_fineness_bp": mint_fineness_bp,
		"assayed_gross_cp": assayed_gross,
	}


@warning_ignore("integer_division")
func _cmd_settle_admiralty_moiety(
	slot_id: int,
	recovery_id: int,
	declare_to_receiver: bool,
	_args: Dictionary
) -> Dictionary:
	if not recoveries.has(recovery_id):
		return {"ok": false, "error": "unknown_recovery_id"}
	var rec: Dictionary = recoveries[recovery_id]
	if int(rec["slot_id"]) != slot_id:
		return {"ok": false, "error": "recovery_not_owned_by_slot"}
	if bool(rec["settled"]):
		return {"ok": false, "error": "recovery_already_settled"}

	var sl: Dictionary = slots[slot_id]
	var assay := _assay_with_royal_mint(rec)
	var gross_cp := int(assay["assayed_gross_cp"])
	var fineness_bp := int(assay["assayed_fineness_bp"])
	rec["assayed_gross_cp"] = gross_cp
	rec["assayed_fineness_bp"] = fineness_bp

	# NEGATIVE CONTROL: Unlicensed Stealth Pilfering (failing to declare wreck to Receiver-of-Wreck!)
	if not declare_to_receiver:
		rec["settled"] = true
		rec["status"] = "concealed_wreck_contraband"
		rec["salvor_share_cp"] = 0
		rec["crown_moiety_cp"] = gross_cp

		# Confiscate entire undeclared haul to Crown Receiver-of-Wreck vault + levy concealment fine (0 cp drift!)
		seabed_salvage_minted_cp += gross_cp
		crown_admiralty_vault_cp += gross_cp
		total_contraband_seized_cp += gross_cp

		var fine_paid := mini(int(sl["coin_cp"]), CONCEALMENT_FINE_CP)
		sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
		crown_admiralty_vault_cp += fine_paid
		sl["contraband_seizures"] = int(sl["contraband_seizures"]) + 1
		sl["admiralty_standing"] = clampi(int(sl["admiralty_standing"]) - 25, -100, 100)

		var trial_bounty := 0
		if trial_sim != null:
			trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), int(sl["admiralty_standing"]))
			var tr := trial_sim.record_crime(slot_id, {
				"deed_kind": "Theft",
				"subtype": "concealed_wreck_contraband",
				"faction_id": "crown_watch",
				"bounty_delta": CONCEALMENT_FINE_CP,
				"confidence": 235,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [int(rec["nearest_port_id"])],
			})
			if bool(tr.get("ok", false)):
				trial_bounty = int(tr["bounty_cp"])

		contraband_log.append({
			"recovery_id": recovery_id,
			"slot_id": slot_id,
			"wreck_title": String(rec["wreck_title"]),
			"seized_value_cp": gross_cp,
			"fine_paid_cp": fine_paid,
			"verdict": "concealed_wreck_contraband",
			"tick": current_tick,
		})
		var c_msg := "CONCEALED WRECK CONTRABAND SEIZED! Unlicensed pilfering of %s (%d cp) confiscated by Receiver-of-Wreck + %d cp fine!" % [
			String(rec["trophy_name"]), gross_cp, CONCEALMENT_FINE_CP
		]
		var c_not := _emit_notice_event(slot_id, "event.Seizure", int(rec["nearest_port_id"]), c_msg, true)
		_emit_notice_deed(slot_id, "deed.Theft", int(rec["nearest_port_id"]), c_msg)

		return {
			"ok": false,
			"error": "concealed_wreck_contraband",
			"verdict": "concealed_wreck_contraband",
			"recovery_id": recovery_id,
			"seized_value_cp": gross_cp,
			"fine_paid_cp": fine_paid,
			"salvor_share_cp": 0,
			"crown_seized_cp": gross_cp,
			"minted_item_id": 0,
			"trial_bounty_cp": trial_bounty,
			"notice": c_not,
		}

	# LEGAL ADMIRALTY RECEIVER-OF-WRECK SETTLEMENT: Exact 2/3 Salvor : 1/3 Crown Moiety (`0 cp` drift!)
	var crown_moiety_cp := gross_cp / 3
	var salvor_share_cp := gross_cp - crown_moiety_cp

	seabed_salvage_minted_cp += gross_cp
	sl["coin_cp"] = int(sl["coin_cp"]) + salvor_share_cp
	crown_admiralty_vault_cp += crown_moiety_cp
	total_salvor_payouts_cp += salvor_share_cp
	total_admiralty_moiety_cp += crown_moiety_cp

	sl["declared_settlements"] = int(sl["declared_settlements"]) + 1
	sl["salvor_moiety_earned_cp"] = int(sl["salvor_moiety_earned_cp"]) + salvor_share_cp
	sl["crown_moiety_paid_cp"] = int(sl["crown_moiety_paid_cp"]) + crown_moiety_cp
	sl["admiralty_standing"] = clampi(int(sl["admiralty_standing"]) + 12, -100, 100)

	# Mint promoted `$i64` ItemLedger Salvage Trophy!
	var item_id := _mint_salvage_trophy_item(slot_id, rec, gross_cp, fineness_bp, String(assay["standard_name"]))
	if item_id > 0:
		(sl["trophy_item_ids"] as Array).append(item_id)

	var mseq := next_moiety_seq
	next_moiety_seq += 1
	var moiety_id := _alloc_id64(MOIETY_ID_TAG, recovery_id ^ (slot_id * 733 + mseq), mseq)

	rec["settled"] = true
	rec["status"] = "admiralty_moiety_settled"
	rec["moiety_id"] = moiety_id
	rec["salvor_share_cp"] = salvor_share_cp
	rec["crown_moiety_cp"] = crown_moiety_cp
	rec["minted_item_id"] = item_id

	moiety_log.append({
		"moiety_id": moiety_id,
		"recovery_id": recovery_id,
		"slot_id": slot_id,
		"wreck_title": String(rec["wreck_title"]),
		"trophy_name": String(rec["trophy_name"]),
		"assayed_fineness_bp": fineness_bp,
		"mint_standard": String(assay["standard_name"]),
		"mint_coupled": bool(assay["mint_coupled"]),
		"gross_cp": gross_cp,
		"salvor_share_cp": salvor_share_cp,
		"crown_moiety_cp": crown_moiety_cp,
		"split_drift_cp": (salvor_share_cp + crown_moiety_cp) - gross_cp,
		"minted_item_id": item_id,
		"tick": current_tick,
	})

	var m_not := _emit_notice_event(
		slot_id, "event.LicenceIssued", int(rec["nearest_port_id"]),
		"Receiver-of-Wreck Moiety Settled: %s assayed at %d.%d%% (%d cp) -> Salvor +%d cp (2/3), Crown +%d cp (1/3)!" % [
			String(rec["trophy_name"]), fineness_bp / 100, (fineness_bp % 100) / 10,
			gross_cp, salvor_share_cp, crown_moiety_cp
		], true
	)
	return {
		"ok": true,
		"verdict": "admiralty_moiety_settled",
		"moiety_id": moiety_id,
		"recovery_id": recovery_id,
		"gross_cp": gross_cp,
		"salvor_share_cp": salvor_share_cp,
		"crown_moiety_cp": crown_moiety_cp,
		"split_drift_cp": (salvor_share_cp + crown_moiety_cp) - gross_cp,
		"assayed_fineness_bp": fineness_bp,
		"mint_standard": String(assay["standard_name"]),
		"mint_coupled": bool(assay["mint_coupled"]),
		"trophy_kind": String(rec["trophy_kind"]),
		"trophy_name": String(rec["trophy_name"]),
		"minted_item_id": item_id,
		"notice": m_not,
	}


# ==============================================================================
# Command 5: `salvage_audit_coast_beacon` (Admiralty Wreckers' False-Beacon Law!)
# ==============================================================================

func _cmd_audit_coast_beacon(
	slot_id: int,
	headland_port_id: int,
	action: String,
	args: Dictionary
) -> Dictionary:
	if not headland_ports.has(headland_port_id):
		return {"ok": false, "error": "unknown_headland_port_id"}
	var sl: Dictionary = slots[slot_id]
	var hp: Dictionary = headland_ports[headland_port_id]
	var act := action.strip_edges().to_lower()
	var bseq := next_beacon_seq
	next_beacon_seq += 1
	var beacon_id := _alloc_id64(BEACON_ID_TAG, headland_port_id ^ (slot_id * 977 + bseq), bseq)

	if act == "maintain_true_beacon":
		if bool(sl["barge_confiscated"]):
			return {"ok": false, "error": "wrecker_barred_from_admiralty_beacon"}
		hp["true_beacon_lit"] = true
		if maritime_sim != null and maritime_sim.ports.has(headland_port_id):
			maritime_sim.set_port_lighthouse(headland_port_id, true, true)
		var stipend := mini(crown_admiralty_vault_cp, TRUE_BEACON_STIPEND_CP)
		crown_admiralty_vault_cp -= stipend
		sl["coin_cp"] = int(sl["coin_cp"]) + stipend
		sl["true_beacons_tended"] = int(sl["true_beacons_tended"]) + 1
		sl["admiralty_standing"] = clampi(int(sl["admiralty_standing"]) + 8, -100, 100)
		var ok_not := _emit_notice_event(
			slot_id, "event.LicenceIssued", headland_port_id,
			"Admiralty Headland Lighthouse verified lit at %s (+%d cp Trinity Beacon Stipend)." % [
				String(hp["name"]), stipend
			], true
		)
		return {
			"ok": true,
			"action": act,
			"beacon_id": beacon_id,
			"headland_port_id": headland_port_id,
			"true_beacon_lit": true,
			"stipend_cp": stipend,
			"admiralty_standing": int(sl["admiralty_standing"]),
			"notice": ok_not,
		}

	if act == "light_false_beacon":
		# Deceptive false lantern lit on coastal headland during fog/night -> lures MaritimeShippingSim merchant cog onto shoals!
		var weather_cond := String(args.get("weather_state", weather_sim.weather_state if weather_sim != null else "fog")).to_lower()
		hp["false_beacon_incidents"] = int(hp["false_beacon_incidents"]) + 1
		hp["wrecks_lured"] = int(hp["wrecks_lured"]) + 1

		# Live MaritimeShippingSim coupling: register wrecked merchant cog off this headland!
		var maritime_wreck_logged := false
		if maritime_sim != null and maritime_sim.ports.has(headland_port_id):
			var mp: Dictionary = maritime_sim.ports[headland_port_id]
			mp["shipwrecks_nearby"] = int(mp.get("shipwrecks_nearby", 0)) + 1
			maritime_sim.set_port_lighthouse(headland_port_id, true, false)
			maritime_wreck_logged = true

		# Immediate Admiralty Wreckers' Felony Prosecution (`wreckers_false_beacon_felony` + 600 cp fine + barge confiscation!)
		var fine_paid := mini(int(sl["coin_cp"]), FALSE_BEACON_FINE_CP)
		sl["coin_cp"] = int(sl["coin_cp"]) - fine_paid
		crown_admiralty_vault_cp += fine_paid
		total_wrecker_fines_cp += fine_paid

		sl["wrecker_felon"] = true
		sl["barge_confiscated"] = true
		sl["barge_active"] = false
		sl["admiralty_license_active"] = false
		sl["false_beacons_lit"] = int(sl["false_beacons_lit"]) + 1
		sl["wrecker_fines_paid_cp"] = int(sl["wrecker_fines_paid_cp"]) + fine_paid
		sl["wrecker_bounty_cp"] = int(sl["wrecker_bounty_cp"]) + FALSE_BEACON_FINE_CP
		sl["admiralty_standing"] = -100

		var trial_crime_id := 0
		var trial_bounty_cp := 0
		var trial_wanted := false
		if trial_sim != null:
			trial_sim.ensure_slot(slot_id, int(sl["coin_cp"]), -100)
			var tr := trial_sim.record_crime(slot_id, {
				"deed_kind": "Arson",
				"subtype": "wreckers_false_beacon_felony",
				"faction_id": "crown_watch",
				"bounty_delta": FALSE_BEACON_FINE_CP,
				"confidence": 250,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [headland_port_id, beacon_id & 0xFFFF],
			})
			if bool(tr.get("ok", false)):
				trial_crime_id = int((tr["crime"] as Dictionary)["crime_id"])
				trial_bounty_cp = int(tr["bounty_cp"])
				trial_wanted = bool(trial_sim.get_slot_status(slot_id)["wanted"])

		var proc_text := "ROYAL ADMIRALTY PROCLAMATION: %s indicted for WRECKERS' FALSE-BEACON FELONY off %s (%s)! Merchant cog lured onto shoals — %d cp fine, %s CONFISCATED!" % [
			String(sl["name"]), String(hp["name"]), weather_cond, FALSE_BEACON_FINE_CP, String(sl["salvage_barge_name"])
		]
		var n_ship := _emit_notice_event(slot_id, "event.Shipwreck", headland_port_id, proc_text, true)
		var n_bounty := _emit_notice_event(slot_id, "event.BountyPosted", headland_port_id, proc_text, true)
		var n_seize := _emit_notice_event(slot_id, "event.Seizure", headland_port_id, proc_text, true)
		_emit_notice_deed(slot_id, "deed.Arson", headland_port_id, proc_text)

		var docket_entry := {
			"beacon_id": beacon_id,
			"slot_id": slot_id,
			"offender_name": String(sl["name"]),
			"headland_port_id": headland_port_id,
			"headland_name": String(hp["name"]),
			"weather_state": weather_cond,
			"charge": "wreckers_false_beacon_felony",
			"fine_assessed_cp": FALSE_BEACON_FINE_CP,
			"fine_paid_cp": fine_paid,
			"barge_confiscated": true,
			"confiscated_barge_id": int(sl["salvage_barge_id"]),
			"maritime_wreck_logged": maritime_wreck_logged,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"proclamation": proc_text,
			"tick": current_tick,
		}
		wrecker_docket.append(docket_entry)

		return {
			"ok": true,
			"action": act,
			"verdict": "wreckers_false_beacon_felony",
			"charge": "wreckers_false_beacon_felony",
			"beacon_id": beacon_id,
			"headland_port_id": headland_port_id,
			"headland_name": String(hp["name"]),
			"fine_assessed_cp": FALSE_BEACON_FINE_CP,
			"fine_paid_cp": fine_paid,
			"barge_confiscated": true,
			"confiscated_barge_id": int(sl["salvage_barge_id"]),
			"maritime_wreck_logged": maritime_wreck_logged,
			"trial_crime_id": trial_crime_id,
			"trial_bounty_cp": trial_bounty_cp,
			"trial_wanted": trial_wanted,
			"proclamation": proc_text,
			"notices": [n_ship, n_bounty, n_seize],
		}

	return {"ok": false, "error": "invalid_beacon_action:%s" % act}


# ==============================================================================
# Promoted `$i64` ItemLedger Salvage Trophy Minting
# ==============================================================================

@warning_ignore("integer_division")
func _mint_salvage_trophy_item(
	slot_id: int,
	rec: Dictionary,
	gross_cp: int,
	fineness_bp: int,
	mint_standard: String
) -> int:
	var rec_id := int(rec["recovery_id"])
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(RECOVERY_ID_TAG ^ 0x0400000000000000, rec_id ^ slot_id, next_moiety_seq)
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var item_id := item_ledger._alloc_item_id(slot_id)
	var trophy_kind := String(rec["trophy_kind"])
	var trophy_name := String(rec["trophy_name"])
	var port_name := String(rec["nearest_port_name"])
	var weight_kg := float(int(rec.get("trophy_weight_ckg", 200))) / 100.0

	var row := {
		"display_name": trophy_name,
		"recovery_id_hex": RealmRng.to_hex64(rec_id),
		"wreck_title": String(rec["wreck_title"]),
		"depth_m": int(rec["depth_m"]),
		"assayed_fineness_bp": fineness_bp,
		"mint_standard": mint_standard,
		"tags": ["salvage", "admiralty_certified", trophy_kind, String(rec["assay_metal"])],
		"uses": ["crown_bullion", "admiralty_trophy", "trade_treasure"],
		"doc": "%s raised from %dm (%s), assayed at %d.%d%% (%s) and stamped by Receiver-of-Wreck at %s." % [
			trophy_name, int(rec["depth_m"]), String(rec["wreck_title"]),
			fineness_bp / 100, (fineness_bp % 100) / 10, mint_standard, port_name
		],
		"value": float(gross_cp),
	}
	var item := ItemModel.create_loot_unique(item_id, trophy_kind, row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": "Receiver-of-Wreck (%s)" % port_name,
		"origin_settlement": port_name,
		"display_name": trophy_name,
		"weight_kg": weight_kg,
		"volume_l": clampf(weight_kg * 0.25, 0.15, 6.0),
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": String(rec["wreck_title"]),
	})
	item.promote("admiralty_receiver_of_wreck_trophy", maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), port_name)
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


# ==============================================================================
# NoticeFeed Helpers, Queries & Exact Zero-Drift Accounting Verification
# ==============================================================================

func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x6D << 56) | next_notice_seq,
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
		"event_id": (0x6E << 56) | next_notice_seq,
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


func list_wreck_ids() -> Array[int]:
	return _sorted_int_keys(wrecks)


func get_wreck(wreck_id: int) -> Dictionary:
	return (wrecks[wreck_id] as Dictionary).duplicate(true) if wrecks.has(wreck_id) else {}


func get_wreck_id_by_archetype(archetype_id: String) -> int:
	return int(archetype_to_wreck.get(archetype_id, 0))


func get_recovery(recovery_id: int) -> Dictionary:
	return (recoveries[recovery_id] as Dictionary).duplicate(true) if recoveries.has(recovery_id) else {}


func list_headland_port_ids() -> Array[int]:
	return _sorted_int_keys(headland_ports)


func get_headland_port(port_id: int) -> Dictionary:
	return (headland_ports[port_id] as Dictionary).duplicate(true) if headland_ports.has(port_id) else {}


func list_realm_ids() -> Array[int]:
	return _sorted_int_keys(realms)


func get_realm(realm_id: int) -> Dictionary:
	return (realms[realm_id] as Dictionary).duplicate(true) if realms.has(realm_id) else {}


## Exact `$i64` zero-drift integer copper conservation invariant across all vaults, slots, sinks & seabed mints!
func verify_accounting_balance() -> Dictionary:
	var sum_slot_start := 0
	var sum_slot_now := 0
	for sl_id: int in _sorted_int_keys(slots):
		var sl: Dictionary = slots[sl_id]
		sum_slot_start += int(sl["start_coin_cp"])
		sum_slot_now += int(sl["coin_cp"])
	var expected_total := initial_crown_vault_cp + sum_slot_start + seabed_salvage_minted_cp
	var actual_total := crown_admiralty_vault_cp + operational_upkeep_sink_cp + sum_slot_now
	var drift_cp := actual_total - expected_total
	return {
		"ok": drift_cp == 0,
		"drift_cp": drift_cp,
		"expected_total_cp": expected_total,
		"actual_total_cp": actual_total,
		"crown_admiralty_vault_cp": crown_admiralty_vault_cp,
		"operational_upkeep_sink_cp": operational_upkeep_sink_cp,
		"seabed_salvage_minted_cp": seabed_salvage_minted_cp,
		"slots_coin_cp": sum_slot_now,
	}


# ==============================================================================
# Lossless `$i64` Persistence (`export_state_dict` / `import_state_dict` + Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`, ZERO `save`/`load`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var realms_out := {}
	for rid: int in _sorted_int_keys(realms):
		realms_out[str(rid)] = (realms[rid] as Dictionary).duplicate(true)

	var ports_out := {}
	for pid: int in _sorted_int_keys(headland_ports):
		ports_out[str(pid)] = (headland_ports[pid] as Dictionary).duplicate(true)

	var wrecks_out := {}
	for wid: int in _sorted_int_keys(wrecks):
		wrecks_out[RealmRng.to_hex64(wid)] = (wrecks[wid] as Dictionary).duplicate(true)

	var recs_out := {}
	for rid: int in _sorted_int_keys(recoveries):
		recs_out[RealmRng.to_hex64(rid)] = (recoveries[rid] as Dictionary).duplicate(true)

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
		"initial_crown_vault_cp": initial_crown_vault_cp,
		"crown_admiralty_vault_cp": crown_admiralty_vault_cp,
		"operational_upkeep_sink_cp": operational_upkeep_sink_cp,
		"seabed_salvage_minted_cp": seabed_salvage_minted_cp,
		"total_admiralty_moiety_cp": total_admiralty_moiety_cp,
		"total_salvor_payouts_cp": total_salvor_payouts_cp,
		"total_contraband_seized_cp": total_contraband_seized_cp,
		"total_wrecker_fines_cp": total_wrecker_fines_cp,
		"next_wreck_seq": next_wreck_seq,
		"next_dive_seq": next_dive_seq,
		"next_recovery_seq": next_recovery_seq,
		"next_moiety_seq": next_moiety_seq,
		"next_beacon_seq": next_beacon_seq,
		"next_barge_seq": next_barge_seq,
		"next_harvest_seq": next_harvest_seq,
		"next_notice_seq": next_notice_seq,
		"realms": realms_out,
		"headland_ports": ports_out,
		"wrecks": wrecks_out,
		"recoveries": recs_out,
		"slots": slots_out,
		"dive_log": dive_log.duplicate(true),
		"pearl_log": pearl_log.duplicate(true),
		"moiety_log": moiety_log.duplicate(true),
		"contraband_log": contraband_log.duplicate(true),
		"wrecker_docket": wrecker_docket.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & exact int64 fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "salvage_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_salvage_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_salvage_schema_version"}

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
		"initial_crown_vault_cp", "crown_admiralty_vault_cp", "operational_upkeep_sink_cp",
		"seabed_salvage_minted_cp", "total_admiralty_moiety_cp", "total_salvor_payouts_cp",
		"total_contraband_seized_cp", "total_wrecker_fines_cp",
		"next_wreck_seq", "next_dive_seq", "next_recovery_seq", "next_moiety_seq",
		"next_beacon_seq", "next_barge_seq", "next_harvest_seq", "next_notice_seq",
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
	initial_crown_vault_cp = int(d["initial_crown_vault_cp"])
	crown_admiralty_vault_cp = int(d["crown_admiralty_vault_cp"])
	operational_upkeep_sink_cp = int(d["operational_upkeep_sink_cp"])
	seabed_salvage_minted_cp = int(d["seabed_salvage_minted_cp"])
	total_admiralty_moiety_cp = int(d["total_admiralty_moiety_cp"])
	total_salvor_payouts_cp = int(d["total_salvor_payouts_cp"])
	total_contraband_seized_cp = int(d["total_contraband_seized_cp"])
	total_wrecker_fines_cp = int(d["total_wrecker_fines_cp"])
	next_wreck_seq = int(d["next_wreck_seq"])
	next_dive_seq = int(d["next_dive_seq"])
	next_recovery_seq = int(d["next_recovery_seq"])
	next_moiety_seq = int(d["next_moiety_seq"])
	next_beacon_seq = int(d["next_beacon_seq"])
	next_barge_seq = int(d["next_barge_seq"])
	next_harvest_seq = int(d["next_harvest_seq"])
	next_notice_seq = int(d["next_notice_seq"])

	realms.clear()
	if d.get("realms") is Dictionary:
		for rk: String in _sorted_str_keys(d["realms"] as Dictionary):
			var rv: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
			realms[int(rv["id"])] = rv

	headland_ports.clear()
	if d.get("headland_ports") is Dictionary:
		for pk: String in _sorted_str_keys(d["headland_ports"] as Dictionary):
			var pv: Dictionary = ((d["headland_ports"] as Dictionary)[pk] as Dictionary).duplicate(true)
			headland_ports[int(pv["port_id"])] = pv

	wrecks.clear()
	archetype_to_wreck.clear()
	if d.get("wrecks") is Dictionary:
		for wk: String in _sorted_str_keys(d["wrecks"] as Dictionary):
			var wv: Dictionary = ((d["wrecks"] as Dictionary)[wk] as Dictionary).duplicate(true)
			var wid := int(wv["wreck_id"])
			wrecks[wid] = wv
			archetype_to_wreck[String(wv["archetype_id"])] = wid

	recoveries.clear()
	if d.get("recoveries") is Dictionary:
		for rck: String in _sorted_str_keys(d["recoveries"] as Dictionary):
			var rcv: Dictionary = ((d["recoveries"] as Dictionary)[rck] as Dictionary).duplicate(true)
			recoveries[int(rcv["recovery_id"])] = rcv

	slots.clear()
	if d.get("slots") is Dictionary:
		for slk: String in _sorted_str_keys(d["slots"] as Dictionary):
			var slv: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
			slots[int(slv["slot_id"])] = slv

	dive_log.clear()
	for r: Variant in (d.get("dive_log", []) as Array):
		if r is Dictionary:
			dive_log.append((r as Dictionary).duplicate(true))

	pearl_log.clear()
	for r: Variant in (d.get("pearl_log", []) as Array):
		if r is Dictionary:
			pearl_log.append((r as Dictionary).duplicate(true))

	moiety_log.clear()
	for r: Variant in (d.get("moiety_log", []) as Array):
		if r is Dictionary:
			moiety_log.append((r as Dictionary).duplicate(true))

	contraband_log.clear()
	for r: Variant in (d.get("contraband_log", []) as Array):
		if r is Dictionary:
			contraband_log.append((r as Dictionary).duplicate(true))

	wrecker_docket.clear()
	for r: Variant in (d.get("wrecker_docket", []) as Array):
		if r is Dictionary:
			wrecker_docket.append((r as Dictionary).duplicate(true))

	command_history.clear()
	for r: Variant in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `ShipwreckSalvageSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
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
		"game_build": "realmgdx-salvage",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "shipwreck_salvage_state",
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


## Unpacks & restores a `ShipwreckSalvageSim` (and optional `ItemLedger`) from a Format-3 `.rlmsav` envelope.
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

	var sim := ShipwreckSalvageSim.new(1, 0, 1)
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
