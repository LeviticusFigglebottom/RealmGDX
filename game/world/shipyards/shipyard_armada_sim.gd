class_name ShipyardArmadaSim
extends RefCounted
## Authoritative Pure Fixed-Point Integer Royal Dockyards, Staged Warship Construction,
## Timber Seasoning, Spring-Tide Slipway Launch, Hull Fouling & Careening, Crown Letters of
## Marque, Admiralty Prize Courts, Black-Flag Piracy & Naval Port Blockades Engine
## natively inside `game/world/shipyards/`.
##
## Features:
##   - Pure fixed-point integer accounting (`cp` copper pence, `bp` basis points, `10000 = 100%`)
##     with strict zero-drift coin conservation on slipway fees, refits & 80/20 Prize Court splits.
##   - Live C++ `Chronicle` coastal dockyard ports, warring maritime crowns, and timber-rich
##     hinterlands, with Rule-of-Tincture `HeraldryGenerator` Admiralty ensigns & mainsails.
##   - 4 Vessel Classes (`knarr_longship`, `hanseatic_cog`, `royal_carrack`, `fast_caravel`)
##     built across 4 explicit slipway stages (`keel_laid -> ribbed -> planked_caulked ->
##     rigged_launched`) using Seasoned Oak (`+1500 bp` integrity, 0 dry-rot) vs rushed Green
##     Timber (`-2000 bp` dry-rot hull flaw & leak risk!), minting promoted `$i64` `ItemLedger`
##     Shipwright Keel Charters.
##   - Live `AstronomyOmensSim` Spring-Tide slipway launch window (clean Spring-Tide launch vs
##     neap/low-tide keel grounding risk) + negative control rejecting premature launch
##     (`hull_not_ready`) + live `SailingNavalSim` commissioning.
##   - Marine barnacle/teredo hull fouling (`0..10000 bp`, up to `-35%` sail speed drag) &
##     live `WeatherClimateSim` winter gale wear -> Careening Beach pitch/oakum refit restoring
##     `fouling -> 0` and `100%` hull integrity.
##   - Promoted `$i64` `ItemLedger` Crown Letters of Marque -> legal Admiralty Prize Court
##     (`8000 bp` captain / `2000 bp` Crown Fifth, `0 cp` drift) + `NoticeFeed` gazette vs
##     neutral/allied or expired/revoked Marque raid -> `piracy_condemned` Black-Flag Bounty
##     (`TrialSim` + `NoticeFeed` Hang-at-the-Yardarm writ + port ban + Hunter-Killer frigate).
##   - Live `MaritimeShippingSim` & `M8EconomySiege` Naval Port Blockades choking sea-lane
##     imports & spiking besieged port commodity prices.
##   - 5 Slot-Scoped `CommandOps` via `PlayerSlots` / `CommandBus` with strict 2-player isolation.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`!) & `SaveGame` Format-3 `.rlmsav` (`TRVL` + optional `LDGR`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-shipyard-armada-sim/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

const CAPTAIN_PRIZE_SHARE_BP := 8000
const CROWN_FIFTH_BP := 2000
const MAX_FOULING_DRAG_BP := 3500
const MARQUE_SEAL_FEE_CP := 120
const SPRING_TIDE_MORALE_BONUS_BP := 500

## High-bit 64-bit domain tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3.
const DOCKYARD_ID_TAG := 0x61 << 56
const VESSEL_ID_TAG := 0x62 << 56
const MARQUE_ID_TAG := 0x63 << 56
const PRIZE_ID_TAG := 0x64 << 56
const BLOCKADE_ID_TAG := 0x65 << 56
const FRIGATE_ID_TAG := 0x66 << 56

const SHIPYARD_COMMANDS := [
	[&"shipyard_lay_keel",         CommandOps.Route.SIM, ["dockyard_id", "vessel_class", "timber_grade"]],
	[&"shipyard_advance_or_launch", CommandOps.Route.SIM, ["vessel_id", "action"]],
	[&"shipyard_careen_refit",     CommandOps.Route.SIM, ["vessel_id"]],
	[&"shipyard_admiralty_action", CommandOps.Route.SIM, ["action"]],
	[&"shipyard_naval_blockade",   CommandOps.Route.SIM, ["vessel_id", "target_port_id", "action"]],
]

const STAGE_ORDER: Array[String] = [
	"keel_laid",
	"ribbed",
	"planked_caulked",
	"rigged_launched",
]

const VESSEL_CLASS_ORDER: Array[String] = [
	"knarr_longship",
	"hanseatic_cog",
	"royal_carrack",
	"fast_caravel",
]

const VESSEL_SPECS := {
	"knarr_longship": {
		"id": "knarr_longship",
		"label": "Fjordfolk Knarr Longship",
		"sailing_class": "longship",
		"base_hull_hp": 160,
		"base_speed_dkts": 118,       # 11.8 kts
		"throw_weight_bp": 6500,      # heavy boarding oarsmen & bow ballistae
		"cargo_cap": 28,
		"blockade_power_bp": 2600,
		"keel_cost_cp": 220,
		"stage_cost_cp": 95,
		"min_launch_tide_mm": 1500,
	},
	"hanseatic_cog": {
		"id": "hanseatic_cog",
		"label": "Hanseatic Armed Cog",
		"sailing_class": "cog",
		"base_hull_hp": 260,
		"base_speed_dkts": 94,        # 9.4 kts
		"throw_weight_bp": 8800,      # forecastle swivel-guns & heavy ballistae
		"cargo_cap": 54,
		"blockade_power_bp": 3800,
		"keel_cost_cp": 340,
		"stage_cost_cp": 140,
		"min_launch_tide_mm": 1850,
	},
	"royal_carrack": {
		"id": "royal_carrack",
		"label": "Royal Three-Deck Carrack",
		"sailing_class": "cog",
		"base_hull_hp": 420,
		"base_speed_dkts": 98,        # 9.8 kts
		"throw_weight_bp": 14500,     # broadside bronze culverins & high war-castles
		"cargo_cap": 76,
		"blockade_power_bp": 6400,
		"keel_cost_cp": 540,
		"stage_cost_cp": 220,
		"min_launch_tide_mm": 2450,   # deep draft -> demands Spring Tide!
	},
	"fast_caravel": {
		"id": "fast_caravel",
		"label": "Lateen Fast Caravel",
		"sailing_class": "longship",
		"base_hull_hp": 195,
		"base_speed_dkts": 136,       # 13.6 kts
		"throw_weight_bp": 9200,      # long chase-guns & windward agility
		"cargo_cap": 34,
		"blockade_power_bp": 3400,
		"keel_cost_cp": 290,
		"stage_cost_cp": 125,
		"min_launch_tide_mm": 1650,
	},
}

const TIMBER_GRADES := {
	"seasoned_oak": {
		"id": "seasoned_oak",
		"label": "Three-Year Seasoned Heart-Oak",
		"integrity_mod_bp": 1500,     # +1500 bp (+15% hull integrity, 0 dry-rot)
		"dry_rot_flaw": false,
		"leak_risk_bp": 0,
		"cost_mult_bp": 10000,
	},
	"green_timber": {
		"id": "green_timber",
		"label": "Rushed Unseasoned Green Timber",
		"integrity_mod_bp": -2000,    # -2000 bp (-20% dry-rot hull flaw & leak risk!)
		"dry_rot_flaw": true,
		"leak_risk_bp": 2800,
		"cost_mult_bp": 6500,
	},
}

# ---- Authoritative Fixed-Point Integer Simulation State ----
var world_seed: int = 1
var current_tick: int = 0
var current_day: int = 0
var current_year: int = 104
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""
var systems_naval_enabled: bool = true

var crown_admiralty_treasury_cp: int = 5000

var next_dockyard_seq: int = 1
var next_vessel_seq: int = 1
var next_marque_seq: int = 1
var next_prize_seq: int = 1
var next_blockade_seq: int = 1
var next_frigate_seq: int = 1
var next_notice_seq: int = 1

var realms: Dictionary = {}             # int realm_id -> Dictionary (name, arms, treasury)
var warring_pairs: Dictionary = {}      # String "lo:hi" -> true
var settlements: Dictionary = {}        # int settlement_id -> Dictionary
var dockyards: Dictionary = {}          # int ($i64) dockyard_id -> Dictionary
var port_to_dockyard: Dictionary = {}   # int settlement_id -> int dockyard_id
var vessels: Dictionary = {}            # int ($i64) vessel_id -> Dictionary
var marques: Dictionary = {}            # int ($i64) marque_id -> Dictionary
var blockades: Dictionary = {}          # int settlement_id -> Dictionary
var hunter_frigates: Dictionary = {}    # int ($i64) frigate_id -> Dictionary
var slots: Dictionary = {}              # int slot_id -> Dictionary

var construction_log: Array[Dictionary] = []
var careen_log: Array[Dictionary] = []
var prize_court_log: Array[Dictionary] = []
var piracy_log: Array[Dictionary] = []
var blockade_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# ---- Non-Owning Live Cross-Subsystem References ----
var astronomy_sim: AstronomyOmensSim = null
var weather_sim: WeatherClimateSim = null
var sailing_sim: SailingNavalSim = null
var maritime_sim: MaritimeShippingSim = null
var economy_sim: M8EconomySiege = null
var item_ledger: ItemLedger = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 9191, p_tick: int = 0, p_year: int = 104) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	_sync_day()
	ensure_commands_registered()
	_seed_fallback_world()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in SHIPYARD_COMMANDS:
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


static func _war_pair_key(a: int, b: int) -> String:
	return "%d:%d" % [mini(a, b), maxi(a, b)]


@warning_ignore("integer_division")
func _sync_day() -> void:
	current_day = current_tick / TICKS_PER_DAY


func _alloc_id64(tag: int, ent: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# Live Cross-System Attachments
# ==============================================================================

func attach_astronomy_sim(sim: AstronomyOmensSim) -> void:
	astronomy_sim = sim


func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_sailing_sim(sim: SailingNavalSim) -> void:
	sailing_sim = sim


func attach_maritime_sim(sim: MaritimeShippingSim) -> void:
	maritime_sim = sim


func attach_economy_sim(sim: M8EconomySiege) -> void:
	economy_sim = sim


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


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("systems.naval"):
		systems_naval_enabled = bool(overrides["systems.naval"])


func set_tick(new_tick: int) -> void:
	current_tick = maxi(0, new_tick)
	_sync_day()
	if astronomy_sim != null:
		var w_st := weather_sim.weather_state if weather_sim != null else "clear"
		astronomy_sim.set_time(current_tick, w_st)


# ==============================================================================
# Live C++ Chronicle Coastal Dockyards, Warring Crowns & Timber Hinterlands
# ==============================================================================

func _seed_fallback_world() -> void:
	realms.clear()
	warring_pairs.clear()
	settlements.clear()
	realms[1] = _make_realm_record(1, "Crown of Aldermark", "azure", "crown")
	realms[2] = _make_realm_record(2, "Corsair League of Ironhaven", "gules", "eagle")
	realms[3] = _make_realm_record(3, "Free Hanse of Amberbay", "vert", "wave")
	warring_pairs[_war_pair_key(1, 2)] = true

	settlements[1001] = {"id": 1001, "name": "Port Royalmere",   "owner": 1, "population": 2600, "tier": 3, "timber_rich": true}
	settlements[1002] = {"id": 1002, "name": "Ironhaven Roads",  "owner": 2, "population": 2250, "tier": 3, "timber_rich": true}
	settlements[1003] = {"id": 1003, "name": "Amberbay Free Quay","owner": 3, "population": 1900, "tier": 2, "timber_rich": false}
	_rebuild_dockyards()


func _make_realm_record(rid: int, rname: String, pref_field: String, pref_charge: String) -> Dictionary:
	var ent := (RealmRng.hash_string("maritime_crown:%d:%s" % [rid, rname]) & 0x7FFFFFFF) + 1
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


## Anchors Royal Dockyards, warring maritime crowns, and timber-rich coastal hinterlands
## directly to real settlements & realms from a live C++ `Chronicle` GDExtension instance!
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
	var fields := ["azure", "gules", "vert", "purpure", "sable"]
	var charges := ["crown", "eagle", "lion", "wave", "tower"]
	for i in raw_realms.size():
		var rd: Dictionary = raw_realms[i]
		var rid := int(rd["id"])
		var rname := String(rd.get("name", "Maritime Crown #%d" % rid))
		realms[rid] = _make_realm_record(rid, rname, fields[i % fields.size()], charges[i % charges.size()])

	settlements.clear()
	var parsed: Array[Dictionary] = []
	for sv: Variant in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			parsed.append(sv as Dictionary)
	parsed.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var seen_owners: Dictionary = {}
	for idx in parsed.size():
		var sd: Dictionary = parsed[idx]
		var sid := int(sd["id"])
		var pop := maxi(140, int(sd.get("population", sd.get("pop", 600))))
		var tier := clampi(int(sd.get("tier", 1 + (pop / 800))), 1, 4)
		var owner := int(sd.get("owner", 0))
		if owner <= 0:
			var rids_tmp := _sorted_int_keys(realms)
			owner = rids_tmp[idx % rids_tmp.size()] if not rids_tmp.is_empty() else (idx % 3) + 1
		if not realms.has(owner):
			realms[owner] = _make_realm_record(owner, "Realm #%d" % owner, fields[owner % fields.size()], charges[owner % charges.size()])
		seen_owners[owner] = true
		var timber_roll := RealmRng.draw_int_range(world_seed, sid, RealmRng.STREAM_WG_RESOURCES, 11, 0, 0, 99)
		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "Harbour #%d" % sid)),
			"owner": owner,
			"population": pop,
			"tier": tier,
			"timber_rich": (timber_roll >= 40) or (idx % 2 == 0),
		}

	# Guarantee at least 3 distinct maritime realms (Crown, Warring Rival, Neutral Free Port) for full Admiralty diplomacy!
	var rids := _sorted_int_keys(realms)
	if rids.size() < 2:
		var rid2 := (rids[0] + 1) if not rids.is_empty() else 2
		realms[rid2] = _make_realm_record(rid2, "Rival Admiralty of Blackrock", "gules", "eagle")
		rids = _sorted_int_keys(realms)
	if rids.size() < 3:
		var rid3 := rids[-1] + 1
		realms[rid3] = _make_realm_record(rid3, "Neutral Free League of Saltbay", "vert", "wave")
		rids = _sorted_int_keys(realms)

	# Ensure at least one settlement is owned by the warring rival & neutral realm if all Chronicle settlements belonged to 1 realm
	var sids := _sorted_int_keys(settlements)
	if seen_owners.size() < 3 and sids.size() >= 3:
		(settlements[sids[1]] as Dictionary)["owner"] = rids[1]
		(settlements[sids[2]] as Dictionary)["owner"] = rids[2]

	# Establish deterministic naval war between Crown rids[0] and Rival rids[1] (while rids[2] remains NEUTRAL!)
	warring_pairs.clear()
	warring_pairs[_war_pair_key(rids[0], rids[1])] = true
	if chronicle.has_method(&"get_wars"):
		var raw_w: Variant = chronicle.call(&"get_wars")
		if raw_w is Array:
			for wv: Variant in (raw_w as Array):
				if wv is Dictionary:
					var ra := int((wv as Dictionary).get("attacker", (wv as Dictionary).get("realm_a", 0)))
					var rb := int((wv as Dictionary).get("defender", (wv as Dictionary).get("realm_b", 0)))
					if ra > 0 and rb > 0 and ra != rb and ra != rids[2] and rb != rids[2]:
						warring_pairs[_war_pair_key(ra, rb)] = true

	chronicle_bound = true
	_rebuild_dockyards()
	return {
		"ok": true,
		"chronicle_bound": true,
		"realms_loaded": realms.size(),
		"settlements_loaded": settlements.size(),
		"dockyards_anchored": dockyards.size(),
		"warring_pairs_count": warring_pairs.size(),
		"crown_realm_id": rids[0],
		"rival_realm_id": rids[1],
		"neutral_realm_id": rids[2],
	}


@warning_ignore("integer_division")
func _rebuild_dockyards() -> void:
	dockyards.clear()
	port_to_dockyard.clear()
	next_dockyard_seq = 1

	var sids := _sorted_int_keys(settlements)
	for idx in sids.size():
		var sid := sids[idx]
		var sett: Dictionary = settlements[sid]
		var owner_id := int(sett["owner"])
		var tier := int(sett["tier"])
		var pop := int(sett["population"])
		var timber_rich := bool(sett.get("timber_rich", false))
		var did := _alloc_id64(DOCKYARD_ID_TAG, sid, next_dockyard_seq)
		next_dockyard_seq += 1
		var realm_d: Dictionary = realms.get(owner_id, {})
		var timber_disc_bp := 1200 if timber_rich else 0
		dockyards[did] = {
			"dockyard_id": did,
			"settlement_id": sid,
			"name": "%s Royal Dockyard" % String(sett["name"]),
			"port_name": String(sett["name"]),
			"realm_id": owner_id,
			"realm_name": String(realm_d.get("name", "Realm #%d" % owner_id)),
			"tier": tier,
			"population": pop,
			"timber_rich_hinterland": timber_rich,
			"timber_discount_bp": timber_disc_bp,
			"seasoned_oak_stock": 24 + tier * 10 + (18 if timber_rich else 0),
			"green_timber_stock": 40 + tier * 12,
			"slipway_count": maxi(2, tier + 1),
			"has_careening_beach": true,
			"has_ropewalk": true,
			"has_prize_court": (tier >= 2) or (idx == 0),
			"treasury_cp": 2500 + tier * 800 + pop * 2,
			"ships_launched": 0,
			"ships_careened": 0,
			"arms": (realm_d.get("arms", {}) as Dictionary).duplicate(true),
		}
		port_to_dockyard[sid] = did


func set_realm_war(realm_a: int, realm_b: int, at_war: bool) -> Dictionary:
	if realm_a <= 0 or realm_b <= 0 or realm_a == realm_b:
		return {"ok": false, "error": "invalid_realm_pair"}
	var k := _war_pair_key(realm_a, realm_b)
	if at_war:
		warring_pairs[k] = true
	else:
		warring_pairs.erase(k)
	return {"ok": true, "pair": k, "at_war": at_war}


func is_at_war(realm_a: int, realm_b: int) -> bool:
	if realm_a <= 0 or realm_b <= 0 or realm_a == realm_b:
		return false
	return bool(warring_pairs.get(_war_pair_key(realm_a, realm_b), false))


# ==============================================================================
# Player Slot Lifecycle (Strict 2+ Player Isolation)
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	crown_realm_id: int = 0,
	start_coin_cp: int = 2400
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot_id"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean := display_name.strip_edges()
	if clean.is_empty():
		clean = "Captain_%d" % slot_id
	var rids := _sorted_int_keys(realms)
	var use_realm := crown_realm_id if realms.has(crown_realm_id) else (rids[0] if not rids.is_empty() else 1)

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"crown_realm_id": use_realm,
		"coin_cp": start_coin_cp,
		"admiralty_glory": 0,
		"vessel_ids": [],
		"marque_ids": [],
		"keel_charter_item_ids": [],
		"marque_item_ids": [],
		"legal_prizes_won": 0,
		"legal_prize_earnings_cp": 0,
		"crown_fifths_paid_cp": 0,
		"blockades_imposed": 0,
		"careen_refits_done": 0,
		"black_flag_pirate": false,
		"port_entry_banned": false,
		"hang_at_yardarm_writ": false,
		"piracy_bounty_cp": 0,
		"piracy_offenses": 0,
		"hunter_frigate_ids": [],
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "crown_realm_id": use_realm}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func get_slot_state(slot_id: int) -> Dictionary:
	return (slots[slot_id] as Dictionary).duplicate(true) if slots.has(slot_id) else {}


# ==============================================================================
# Authoritative CommandBus / GameCommand Entry Point (5 Slot-Scoped CommandOps)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"shipyard_lay_keel":
			return lay_keel(
				slot_id,
				int(args["dockyard_id"]),
				String(args["vessel_class"]),
				String(args["timber_grade"]),
				String(args.get("ship_name", ""))
			)
		&"shipyard_advance_or_launch":
			return advance_or_launch(slot_id, int(args["vessel_id"]), String(args["action"]))
		&"shipyard_careen_refit":
			return careen_refit(slot_id, int(args["vessel_id"]), int(args.get("dockyard_id", 0)))
		&"shipyard_admiralty_action":
			return admiralty_action(slot_id, String(args["action"]), args)
		&"shipyard_naval_blockade":
			return naval_blockade(slot_id, int(args["vessel_id"]), int(args["target_port_id"]), String(args["action"]))
		_:
			return {"ok": false, "error": "unsupported_shipyard_op:%s" % String(op)}


# ==============================================================================
# 1. Staged Slipway Warship Construction, Timber Seasoning & Spring-Tide Launch
# ==============================================================================

@warning_ignore("integer_division")
func lay_keel(
	slot_id: int,
	dockyard_id: int,
	vessel_class: String,
	timber_grade: String,
	ship_name: String = ""
) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not dockyards.has(dockyard_id):
		return {"ok": false, "error": "unknown_dockyard_id"}
	var vc := vessel_class.strip_edges().to_lower()
	var tg := timber_grade.strip_edges().to_lower()
	if not VESSEL_SPECS.has(vc):
		return {"ok": false, "error": "unknown_vessel_class"}
	if not TIMBER_GRADES.has(tg):
		return {"ok": false, "error": "unknown_timber_grade"}

	var sl: Dictionary = slots[slot_id]
	var dy: Dictionary = dockyards[dockyard_id]
	# Black-Flag Pirates are banned from lawful Royal Dockyards!
	if bool(sl["port_entry_banned"]) and int(dy["realm_id"]) == int(sl["crown_realm_id"]):
		return {"ok": false, "error": "pirate_port_entry_banned"}

	var vspec: Dictionary = VESSEL_SPECS[vc]
	var tspec: Dictionary = TIMBER_GRADES[tg]
	var raw_cost := (int(vspec["keel_cost_cp"]) * int(tspec["cost_mult_bp"])) / BPS_SCALE
	var disc_bp := int(dy["timber_discount_bp"])
	var keel_cost_cp := maxi(40, (raw_cost * (BPS_SCALE - disc_bp)) / BPS_SCALE)

	if int(sl["coin_cp"]) < keel_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": keel_cost_cp, "available_cp": int(sl["coin_cp"])}

	# Exact fixed-point coin conservation (slot -> dockyard treasury, 0 cp drift!)
	sl["coin_cp"] = int(sl["coin_cp"]) - keel_cost_cp
	dy["treasury_cp"] = int(dy["treasury_cp"]) + keel_cost_cp
	if tg == "seasoned_oak":
		dy["seasoned_oak_stock"] = maxi(0, int(dy["seasoned_oak_stock"]) - 4)
	else:
		dy["green_timber_stock"] = maxi(0, int(dy["green_timber_stock"]) - 4)

	var vid := _alloc_id64(VESSEL_ID_TAG, dockyard_id ^ (slot_id * 131), next_vessel_seq)
	next_vessel_seq += 1

	var integrity_mult_bp := BPS_SCALE + int(tspec["integrity_mod_bp"])
	var max_hull_hp := maxi(40, (int(vspec["base_hull_hp"]) * integrity_mult_bp) / BPS_SCALE)
	var clean_name := ship_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "HMS %s #%d" % [String(vspec["label"]).split(" ")[-1], next_vessel_seq - 1]

	# Generate live Rule-of-Tincture HeraldryGenerator Mainsail & Masthead Naval Ensign!
	var ensign_ent := (RealmRng.hash_string("warship_ensign:%s:%d" % [clean_name, slot_id]) & 0x7FFFFFFF) + 1
	var crown_arms: Dictionary = (realms.get(int(dy["realm_id"]), {}) as Dictionary).get("arms", {})
	var ensign_arms := HeraldryGenerator.generate_arms(world_seed, ensign_ent, "imperial", {
		"entity_kind": "faction",
		"entity_name": clean_name,
		"field_primary": String(crown_arms.get("field_primary", "azure")),
		"charge": "crown" if vc == "royal_carrack" else ("wave" if vc == "fast_caravel" else ("lion" if vc == "hanseatic_cog" else "stag")),
	})

	# Mint promoted `$i64` ItemLedger Shipwright Keel Charter!
	var charter_item_id := _mint_keel_charter_item(slot_id, vid, clean_name, vc, tg, dy)

	var vessel := {
		"vessel_id": vid,
		"owner_slot": slot_id,
		"dockyard_id": dockyard_id,
		"home_port_id": int(dy["settlement_id"]),
		"home_port_name": String(dy["port_name"]),
		"crown_realm_id": int(sl["crown_realm_id"]),
		"name": clean_name,
		"vessel_class": vc,
		"vessel_label": String(vspec["label"]),
		"sailing_class": String(vspec["sailing_class"]),
		"timber_grade": tg,
		"timber_label": String(tspec["label"]),
		"integrity_mod_bp": int(tspec["integrity_mod_bp"]),
		"dry_rot_flaw": bool(tspec["dry_rot_flaw"]),
		"leak_risk_bp": int(tspec["leak_risk_bp"]),
		"stage": "keel_laid",
		"stage_index": 0,
		"hull_hp": max_hull_hp,
		"max_hull_hp": max_hull_hp,
		"hull_integrity_bp": BPS_SCALE,
		"base_speed_dkts": int(vspec["base_speed_dkts"]),
		"effective_speed_dkts": int(vspec["base_speed_dkts"]),
		"throw_weight_bp": int(vspec["throw_weight_bp"]),
		"cargo_cap": int(vspec["cargo_cap"]),
		"blockade_power_bp": int(vspec["blockade_power_bp"]),
		"min_launch_tide_mm": int(vspec["min_launch_tide_mm"]),
		"hull_fouling_bp": 0,
		"fouling_drag_bp": 0,
		"active_leaks": 0,
		"launch_tide_regime": "",
		"launch_tide_mm": 0,
		"launch_outcome": "",
		"grounded_on_launch": false,
		"grounding_damage_hp": 0,
		"launch_morale_bonus_bp": 0,
		"sailing_ship_id": 0,
		"blockading_port_id": 0,
		"keel_charter_item_id": charter_item_id,
		"total_build_cost_cp": keel_cost_cp,
		"ensign_arms": ensign_arms,
		"ensign_arms_hash": String(ensign_arms["arms_hash"]),
		"laid_tick": current_tick,
		"launched_tick": -1,
	}
	vessels[vid] = vessel
	(sl["vessel_ids"] as Array).append(vid)
	(sl["keel_charter_item_ids"] as Array).append(charter_item_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	construction_log.append({
		"vessel_id": vid,
		"slot_id": slot_id,
		"dockyard_id": dockyard_id,
		"stage": "keel_laid",
		"vessel_class": vc,
		"timber_grade": tg,
		"cost_cp": keel_cost_cp,
		"charter_item_id": charter_item_id,
		"tick": current_tick,
	})
	command_history.append({"op": "shipyard_lay_keel", "slot_id": slot_id, "vessel_id": vid, "cost_cp": keel_cost_cp, "tick": current_tick})
	_emit_notice_deed(slot_id, "Build", int(dy["settlement_id"]),
		"Keel laid for %s (%s, %s) at %s." % [clean_name, String(vspec["label"]), tg, String(dy["name"])])

	return {
		"ok": true,
		"vessel_id": vid,
		"stage": "keel_laid",
		"keel_cost_cp": keel_cost_cp,
		"keel_charter_item_id": charter_item_id,
		"max_hull_hp": max_hull_hp,
		"dry_rot_flaw": bool(tspec["dry_rot_flaw"]),
		"vessel": vessel.duplicate(true),
	}


@warning_ignore("integer_division")
func advance_or_launch(slot_id: int, vessel_id: int, action: String) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not vessels.has(vessel_id):
		return {"ok": false, "error": "unknown_vessel_id"}
	var v: Dictionary = vessels[vessel_id]
	if int(v["owner_slot"]) != slot_id:
		return {"ok": false, "error": "vessel_not_owned_by_slot"}

	var act := action.strip_edges().to_lower()
	var sl: Dictionary = slots[slot_id]
	var dy: Dictionary = dockyards[int(v["dockyard_id"])]
	var cur_stage := String(v["stage"])
	var vspec: Dictionary = VESSEL_SPECS[String(v["vessel_class"])]
	var tspec: Dictionary = TIMBER_GRADES[String(v["timber_grade"])]

	if act == "advance_stage":
		if cur_stage == "rigged_launched":
			return {"ok": false, "error": "vessel_already_launched"}
		if cur_stage == "planked_caulked":
			return {"ok": false, "error": "ready_for_launch_use_launch_action"}

		var next_stage := "ribbed" if cur_stage == "keel_laid" else "planked_caulked"
		var next_idx := 1 if cur_stage == "keel_laid" else 2
		var raw_fee := (int(vspec["stage_cost_cp"]) * int(tspec["cost_mult_bp"])) / BPS_SCALE
		var stage_fee_cp := maxi(25, (raw_fee * (BPS_SCALE - int(dy["timber_discount_bp"]))) / BPS_SCALE)
		if int(sl["coin_cp"]) < stage_fee_cp:
			return {"ok": false, "error": "insufficient_coin", "required_cp": stage_fee_cp, "available_cp": int(sl["coin_cp"])}

		sl["coin_cp"] = int(sl["coin_cp"]) - stage_fee_cp
		dy["treasury_cp"] = int(dy["treasury_cp"]) + stage_fee_cp
		sl["command_seq"] = int(sl["command_seq"]) + 1
		v["stage"] = next_stage
		v["stage_index"] = next_idx
		v["total_build_cost_cp"] = int(v["total_build_cost_cp"]) + stage_fee_cp

		construction_log.append({
			"vessel_id": vessel_id,
			"slot_id": slot_id,
			"dockyard_id": int(v["dockyard_id"]),
			"stage": next_stage,
			"cost_cp": stage_fee_cp,
			"tick": current_tick,
		})
		command_history.append({"op": "shipyard_advance_or_launch", "slot_id": slot_id, "vessel_id": vessel_id, "action": "advance_stage", "stage": next_stage, "tick": current_tick})
		return {
			"ok": true,
			"vessel_id": vessel_id,
			"stage": next_stage,
			"stage_cost_cp": stage_fee_cp,
			"vessel": v.duplicate(true),
		}

	if act == "launch":
		if cur_stage == "rigged_launched":
			return {"ok": false, "error": "vessel_already_launched"}
		# NEGATIVE CONTROL: strictly reject premature launch before `planked_caulked`!
		if cur_stage != "planked_caulked":
			return {
				"ok": false,
				"error": "hull_not_ready",
				"stage": cur_stage,
				"required_stage": "planked_caulked",
			}

		# Query live AstronomyOmensSim Spring-Tide slipway launch window!
		var tide_regime := "moderate_tide"
		var tide_mm := 1800
		var daily_high_mm := 2100
		if astronomy_sim != null:
			var tinfo := astronomy_sim.compute_tide_at_tick(current_tick)
			tide_regime = String(tinfo.get("tide_regime", "moderate_tide"))
			tide_mm = int(tinfo.get("tide_level_mm", 1800))
			daily_high_mm = int(tinfo.get("daily_high_mm", 2100))

		var min_tide := int(v["min_launch_tide_mm"])
		var is_spring_clean := (tide_regime == "spring_tide") and (daily_high_mm >= min_tide)
		var grounded := false
		var ground_dmg := 0
		var morale_bonus := 0
		var outcome := "spring_tide_clean"

		if is_spring_clean:
			grounded = false
			ground_dmg = 0
			morale_bonus = SPRING_TIDE_MORALE_BONUS_BP
			outcome = "spring_tide_clean"
		elif tide_regime == "neap_tide" or tide_mm < min_tide:
			grounded = true
			var deficit_mm := maxi(250, min_tide - mini(tide_mm, min_tide))
			var base_scrape := maxi(14, (int(v["max_hull_hp"]) * (800 + (deficit_mm / 3))) / BPS_SCALE)
			if bool(v["dry_rot_flaw"]):
				base_scrape = (base_scrape * 14000) / BPS_SCALE
				v["active_leaks"] = int(v["active_leaks"]) + 1
			ground_dmg = mini(int(v["hull_hp"]) - 20, base_scrape)
			v["hull_hp"] = maxi(20, int(v["hull_hp"]) - ground_dmg)
			outcome = "neap_tide_grounding" if tide_regime == "neap_tide" else "low_water_grounding"
		else:
			outcome = "moderate_tide_launch"

		v["stage"] = "rigged_launched"
		v["stage_index"] = 3
		v["launched_tick"] = current_tick
		v["launch_tide_regime"] = tide_regime
		v["launch_tide_mm"] = tide_mm
		v["launch_outcome"] = outcome
		v["grounded_on_launch"] = grounded
		v["grounding_damage_hp"] = ground_dmg
		v["launch_morale_bonus_bp"] = morale_bonus
		v["hull_integrity_bp"] = (int(v["hull_hp"]) * BPS_SCALE) / maxi(1, int(v["max_hull_hp"]))

		dy["ships_launched"] = int(dy["ships_launched"]) + 1
		sl["command_seq"] = int(sl["command_seq"]) + 1

		# Commission directly into live `SailingNavalSim` when attached!
		var sailing_sid := 0
		if sailing_sim != null:
			if not sailing_sim.has_slot(slot_id):
				sailing_sim.register_slot(slot_id)
			var lres := sailing_sim.launch_ship(
				slot_id,
				String(v["sailing_class"]),
				String(v["name"]),
				Vector2(float(slot_id * 40), float(next_vessel_seq * 15)),
				90.0
			)
			if bool(lres.get("ok", false)):
				sailing_sid = int(lres["ship_id"])
				v["sailing_ship_id"] = sailing_sid
				if sailing_sim._ships.has(sailing_sid):
					var ss: Dictionary = sailing_sim._ships[sailing_sid]
					ss["max_hull_hp"] = float(int(v["max_hull_hp"]))
					ss["hull_hp"] = float(int(v["hull_hp"]))
					ss["leaks"] = int(v["active_leaks"])

		construction_log.append({
			"vessel_id": vessel_id,
			"slot_id": slot_id,
			"dockyard_id": int(v["dockyard_id"]),
			"stage": "rigged_launched",
			"tide_regime": tide_regime,
			"tide_mm": tide_mm,
			"launch_outcome": outcome,
			"grounded_on_launch": grounded,
			"grounding_damage_hp": ground_dmg,
			"sailing_ship_id": sailing_sid,
			"tick": current_tick,
		})
		command_history.append({"op": "shipyard_advance_or_launch", "slot_id": slot_id, "vessel_id": vessel_id, "action": "launch", "outcome": outcome, "tick": current_tick})

		if grounded:
			_emit_notice_event(slot_id, "event.Shipwreck", int(dy["settlement_id"]),
				"%s scraped the bar on %s (%d HP grounding wear)!" % [String(v["name"]), tide_regime, ground_dmg], true)
		else:
			_emit_notice_event(slot_id, "event.Crafted", int(dy["settlement_id"]),
				"%s launched cleanly on %s at %s (%d HP, %s)." % [
					String(v["name"]), tide_regime, String(dy["name"]), int(v["hull_hp"]), String(v["timber_grade"])
				], true)

		return {
			"ok": true,
			"vessel_id": vessel_id,
			"stage": "rigged_launched",
			"tide_regime": tide_regime,
			"tide_level_mm": tide_mm,
			"daily_high_mm": daily_high_mm,
			"launch_outcome": outcome,
			"grounded_on_launch": grounded,
			"grounding_damage_hp": ground_dmg,
			"launch_morale_bonus_bp": morale_bonus,
			"sailing_ship_id": sailing_sid,
			"vessel": v.duplicate(true),
		}

	return {"ok": false, "error": "invalid_launch_action:%s" % action}


# ==============================================================================
# 2. Marine Hull Fouling, Weather Gale Wear & Careening Beach Refit
# ==============================================================================

## Simulates active blue-water cruising: accumulates marine barnacle & teredo worm hull fouling
## (`0..10000 bp`, reducing effective sail speed up to `-35%`) plus live `WeatherClimateSim`
## winter gale wear & Green-Timber dry-rot leaks!
@warning_ignore("integer_division")
func apply_voyage_wear(
	slot_id: int,
	vessel_id: int,
	days_at_sea: int = 12,
	weather_override: String = ""
) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not vessels.has(vessel_id):
		return {"ok": false, "error": "unknown_vessel_id"}
	var v: Dictionary = vessels[vessel_id]
	if int(v["owner_slot"]) != slot_id:
		return {"ok": false, "error": "vessel_not_owned_by_slot"}
	if String(v["stage"]) != "rigged_launched":
		return {"ok": false, "error": "vessel_not_launched"}
	if days_at_sea <= 0:
		return {"ok": false, "error": "days_at_sea_must_be_positive"}

	# Read live WeatherClimateSim state (and forward wind into SailingNavalSim when attached!)
	var w_state := "clear"
	var wind_dkts := 110
	var season_name := "Summer"
	if weather_sim != null:
		var snap := weather_sim.get_snapshot()
		w_state = String(snap.get("weather_state", "clear"))
		wind_dkts = int(snap.get("wind_speed_dkts", 110))
		season_name = String(snap.get("season", "Summer"))
		if sailing_sim != null:
			weather_sim.apply_to_sailing_sim(sailing_sim)
	if weather_override != "":
		w_state = weather_override.strip_edges().to_lower()
		if w_state in ["storm", "blizzard"]:
			wind_dkts = maxi(wind_dkts, 260)

	# 1. Marine Barnacle & Teredo Worm Fouling (0..10000 bp -> up to -35% speed drag!)
	var fouling_per_day := 680 if bool(v["dry_rot_flaw"]) else 540
	var prev_fouling := int(v["hull_fouling_bp"])
	var new_fouling := clampi(prev_fouling + days_at_sea * fouling_per_day, 0, BPS_SCALE)
	var drag_bp := (new_fouling * MAX_FOULING_DRAG_BP) / BPS_SCALE
	var eff_spd := maxi(20, (int(v["base_speed_dkts"]) * (BPS_SCALE - drag_bp)) / BPS_SCALE)

	# 2. Winter Gale & Storm Hull Wear (+ Green-Timber dry-rot leak risk!)
	var is_gale := (w_state in ["storm", "blizzard"]) or (wind_dkts >= 200)
	var gale_dmg := 0
	var leaks_opened := 0
	if is_gale:
		var base_gale := maxi(16, (int(v["max_hull_hp"]) * (1100 + days_at_sea * 95)) / BPS_SCALE)
		if season_name == "Winter":
			base_gale = (base_gale * 12500) / BPS_SCALE
		if bool(v["dry_rot_flaw"]):
			base_gale = (base_gale * 14500) / BPS_SCALE
			leaks_opened = maxi(1, days_at_sea / 6)
		gale_dmg = mini(int(v["hull_hp"]) - 15, base_gale)
		v["hull_hp"] = maxi(15, int(v["hull_hp"]) - gale_dmg)
	elif bool(v["dry_rot_flaw"]) and days_at_sea >= 6:
		# Even in calm seas, rushed green timber warps & springs a dry-rot seam leak!
		var rot_dmg := maxi(8, (int(v["max_hull_hp"]) * 650) / BPS_SCALE)
		gale_dmg = mini(int(v["hull_hp"]) - 15, rot_dmg)
		v["hull_hp"] = maxi(15, int(v["hull_hp"]) - gale_dmg)
		leaks_opened = 1

	v["hull_fouling_bp"] = new_fouling
	v["fouling_drag_bp"] = drag_bp
	v["effective_speed_dkts"] = eff_spd
	v["active_leaks"] = int(v["active_leaks"]) + leaks_opened
	v["hull_integrity_bp"] = (int(v["hull_hp"]) * BPS_SCALE) / maxi(1, int(v["max_hull_hp"]))

	# Sync wear to live SailingNavalSim ship when commissioned
	var ssid := int(v["sailing_ship_id"])
	if sailing_sim != null and ssid > 0 and sailing_sim._ships.has(ssid):
		var ss: Dictionary = sailing_sim._ships[ssid]
		ss["hull_hp"] = float(int(v["hull_hp"]))
		ss["leaks"] = int(v["active_leaks"])

	current_tick += days_at_sea * TICKS_PER_DAY
	_sync_day()

	return {
		"ok": true,
		"vessel_id": vessel_id,
		"days_at_sea": days_at_sea,
		"weather_state": w_state,
		"season": season_name,
		"wind_speed_dkts": wind_dkts,
		"is_gale": is_gale,
		"hull_fouling_bp": new_fouling,
		"fouling_drag_bp": drag_bp,
		"effective_speed_dkts": eff_spd,
		"base_speed_dkts": int(v["base_speed_dkts"]),
		"gale_damage_hp": gale_dmg,
		"leaks_opened": leaks_opened,
		"active_leaks": int(v["active_leaks"]),
		"hull_hp": int(v["hull_hp"]),
		"max_hull_hp": int(v["max_hull_hp"]),
		"hull_integrity_bp": int(v["hull_integrity_bp"]),
	}


## Careening Beach & Pitch-Cauldron Refit: scrapes barnacles/teredo worms, caulks leaks with
## oakum & hot pine pitch -> restores `hull_fouling_bp = 0`, `active_leaks = 0`, `hull_hp = 100%`,
## and full un-fouled sail speed!
@warning_ignore("integer_division")
func careen_refit(slot_id: int, vessel_id: int, dockyard_id: int = 0) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not vessels.has(vessel_id):
		return {"ok": false, "error": "unknown_vessel_id"}
	var v: Dictionary = vessels[vessel_id]
	if int(v["owner_slot"]) != slot_id:
		return {"ok": false, "error": "vessel_not_owned_by_slot"}
	if String(v["stage"]) != "rigged_launched":
		return {"ok": false, "error": "vessel_not_launched"}

	var use_dy_id := dockyard_id if dockyards.has(dockyard_id) else int(v["dockyard_id"])
	if not dockyards.has(use_dy_id):
		return {"ok": false, "error": "unknown_dockyard_id"}

	var sl: Dictionary = slots[slot_id]
	var dy: Dictionary = dockyards[use_dy_id]
	var prev_fouling := int(v["hull_fouling_bp"])
	var prev_hp := int(v["hull_hp"])
	var max_hp := int(v["max_hull_hp"])
	var missing_hp := maxi(0, max_hp - prev_hp)
	var prev_leaks := int(v["active_leaks"])
	var prev_spd := int(v["effective_speed_dkts"])

	var refit_cost_cp := 35 + (prev_fouling / 160) + (missing_hp / 2) + prev_leaks * 24
	if int(sl["coin_cp"]) < refit_cost_cp:
		return {"ok": false, "error": "insufficient_coin", "required_cp": refit_cost_cp, "available_cp": int(sl["coin_cp"])}

	# Exact fixed-point coin conservation (slot -> dockyard treasury, 0 cp drift!)
	sl["coin_cp"] = int(sl["coin_cp"]) - refit_cost_cp
	dy["treasury_cp"] = int(dy["treasury_cp"]) + refit_cost_cp
	sl["careen_refits_done"] = int(sl["careen_refits_done"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	dy["ships_careened"] = int(dy["ships_careened"]) + 1

	v["hull_fouling_bp"] = 0
	v["fouling_drag_bp"] = 0
	v["active_leaks"] = 0
	v["hull_hp"] = max_hp
	v["hull_integrity_bp"] = BPS_SCALE
	v["effective_speed_dkts"] = int(v["base_speed_dkts"])

	var ssid := int(v["sailing_ship_id"])
	if sailing_sim != null and ssid > 0 and sailing_sim._ships.has(ssid):
		var ss: Dictionary = sailing_sim._ships[ssid]
		ss["hull_hp"] = float(max_hp)
		ss["leaks"] = 0
		ss["flooding_pct"] = 0.0

	careen_log.append({
		"vessel_id": vessel_id,
		"slot_id": slot_id,
		"dockyard_id": use_dy_id,
		"prev_fouling_bp": prev_fouling,
		"hp_restored": missing_hp,
		"leaks_caulked": prev_leaks,
		"cost_cp": refit_cost_cp,
		"tick": current_tick,
	})
	command_history.append({"op": "shipyard_careen_refit", "slot_id": slot_id, "vessel_id": vessel_id, "cost_cp": refit_cost_cp, "tick": current_tick})
	_emit_notice_deed(slot_id, "Repair", int(dy["settlement_id"]),
		"%s careened, scraped & hot-pitched at %s: fouling 0%%, hull 100%% (%d HP)." % [
			String(v["name"]), String(dy["port_name"]), max_hp
		])

	return {
		"ok": true,
		"vessel_id": vessel_id,
		"refit_cost_cp": refit_cost_cp,
		"prev_fouling_bp": prev_fouling,
		"hull_fouling_bp": 0,
		"fouling_drag_bp": 0,
		"prev_speed_dkts": prev_spd,
		"effective_speed_dkts": int(v["effective_speed_dkts"]),
		"hp_restored": missing_hp,
		"leaks_caulked": prev_leaks,
		"hull_hp": max_hp,
		"max_hull_hp": max_hp,
		"hull_integrity_bp": BPS_SCALE,
	}


# ==============================================================================
# 3. Crown Letters of Marque, Admiralty Prize Court (80/20 Exact) vs Black-Flag Piracy
# ==============================================================================

func admiralty_action(slot_id: int, action: String, args: Dictionary) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	var act := action.strip_edges().to_lower()
	match act:
		"issue_marque":
			return _cmd_issue_marque(slot_id, args)
		"revoke_marque":
			return _cmd_revoke_marque(slot_id, args)
		"raid_merchant":
			return _cmd_raid_merchant(slot_id, args)
		_:
			return {"ok": false, "error": "unknown_admiralty_action:%s" % action}


func _cmd_issue_marque(slot_id: int, args: Dictionary) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var crown_id := int(args.get("crown_realm_id", int(sl["crown_realm_id"])))
	var target_realm_id := int(args.get("target_realm_id", 0))
	var duration_days := clampi(int(args.get("duration_days", 90)), 7, 360)

	if bool(sl["black_flag_pirate"]):
		return {"ok": false, "error": "pirate_barred_from_admiralty"}
	if not realms.has(crown_id) or not realms.has(target_realm_id):
		return {"ok": false, "error": "unknown_realm_id"}
	if not is_at_war(crown_id, target_realm_id):
		return {"ok": false, "error": "realms_not_at_war", "crown_realm_id": crown_id, "target_realm_id": target_realm_id}
	if int(sl["coin_cp"]) < MARQUE_SEAL_FEE_CP:
		return {"ok": false, "error": "insufficient_coin", "required_cp": MARQUE_SEAL_FEE_CP, "available_cp": int(sl["coin_cp"])}

	# Exact conservation: slot -> Crown Admiralty Treasury (`0 cp` drift!)
	sl["coin_cp"] = int(sl["coin_cp"]) - MARQUE_SEAL_FEE_CP
	crown_admiralty_treasury_cp += MARQUE_SEAL_FEE_CP
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var mid := _alloc_id64(MARQUE_ID_TAG, (crown_id * 37) ^ (target_realm_id * 131) ^ slot_id, next_marque_seq)
	next_marque_seq += 1
	var crown_name := String((realms[crown_id] as Dictionary)["name"])
	var target_name := String((realms[target_realm_id] as Dictionary)["name"])
	var expires_tick := current_tick + duration_days * TICKS_PER_DAY
	var home_sid := _first_settlement_for_realm(crown_id)

	var item_id := _mint_letter_of_marque_item(slot_id, mid, crown_name, target_name, home_sid)
	var marque := {
		"marque_id": mid,
		"item_id": item_id,
		"holder_slot": slot_id,
		"holder_name": String(sl["name"]),
		"crown_realm_id": crown_id,
		"crown_realm_name": crown_name,
		"target_realm_id": target_realm_id,
		"target_realm_name": target_name,
		"issued_tick": current_tick,
		"expires_tick": expires_tick,
		"revoked": false,
		"prizes_claimed": 0,
		"seal_fee_cp": MARQUE_SEAL_FEE_CP,
	}
	marques[mid] = marque
	(sl["marque_ids"] as Array).append(mid)
	(sl["marque_item_ids"] as Array).append(item_id)

	command_history.append({"op": "shipyard_admiralty_action", "action": "issue_marque", "slot_id": slot_id, "marque_id": mid, "tick": current_tick})
	_emit_notice_event(slot_id, "event.LicenceIssued", home_sid,
		"Crown Letter of Marque sealed by %s authorizing privateer reprisals against %s." % [crown_name, target_name], true)

	return {
		"ok": true,
		"marque_id": mid,
		"marque_item_id": item_id,
		"crown_realm_id": crown_id,
		"target_realm_id": target_realm_id,
		"expires_tick": expires_tick,
		"seal_fee_cp": MARQUE_SEAL_FEE_CP,
		"marque": marque.duplicate(true),
	}


func _cmd_revoke_marque(slot_id: int, args: Dictionary) -> Dictionary:
	var mid := int(args.get("marque_id", 0))
	if not marques.has(mid):
		return {"ok": false, "error": "unknown_marque_id"}
	var mq: Dictionary = marques[mid]
	if int(mq["holder_slot"]) != slot_id:
		return {"ok": false, "error": "marque_not_held_by_slot"}
	mq["revoked"] = true
	var home_sid := _first_settlement_for_realm(int(mq["crown_realm_id"]))
	_emit_notice_event(slot_id, "event.LicenceRevoked", home_sid,
		"Letter of Marque against %s REVOKED by Crown Admiralty!" % String(mq["target_realm_name"]), true)
	command_history.append({"op": "shipyard_admiralty_action", "action": "revoke_marque", "slot_id": slot_id, "marque_id": mid, "tick": current_tick})
	return {"ok": true, "marque_id": mid, "revoked": true}


func _find_valid_marque(slot_id: int, target_realm_id: int, requested_mid: int = 0) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var candidates: Array = [requested_mid] if requested_mid > 0 else (sl["marque_ids"] as Array)
	var fail_reason := "no_letter_of_marque"
	for mid_v: Variant in candidates:
		var mid := int(mid_v)
		if not marques.has(mid):
			continue
		var mq: Dictionary = marques[mid]
		if int(mq["holder_slot"]) != slot_id:
			fail_reason = "marque_wrong_holder"
			continue
		if bool(mq["revoked"]):
			fail_reason = "marque_revoked"
			continue
		if current_tick > int(mq["expires_tick"]):
			fail_reason = "marque_expired"
			continue
		if int(mq["target_realm_id"]) != target_realm_id:
			fail_reason = "neutral_or_wrong_flag_target"
			continue
		if not is_at_war(int(mq["crown_realm_id"]), target_realm_id):
			fail_reason = "target_realm_not_at_war"
			continue
		return {"valid": true, "marque": mq, "reason": "valid_crown_marque"}
	return {"valid": false, "marque": {}, "reason": fail_reason}


@warning_ignore("integer_division")
func _cmd_raid_merchant(slot_id: int, args: Dictionary) -> Dictionary:
	var vid := int(args.get("vessel_id", 0))
	var target_port_id := int(args.get("target_port_id", 0))
	var target_realm_id := int(args.get("target_realm_id", 0))
	var cargo_value_cp := int(args.get("cargo_value_cp", 1000))
	var req_mid := int(args.get("marque_id", 0))

	if not vessels.has(vid):
		return {"ok": false, "error": "unknown_vessel_id"}
	var v: Dictionary = vessels[vid]
	if int(v["owner_slot"]) != slot_id:
		return {"ok": false, "error": "vessel_not_owned_by_slot"}
	if String(v["stage"]) != "rigged_launched":
		return {"ok": false, "error": "vessel_not_launched"}
	if cargo_value_cp <= 0:
		return {"ok": false, "error": "invalid_cargo_value"}

	if target_realm_id <= 0 and settlements.has(target_port_id):
		target_realm_id = int((settlements[target_port_id] as Dictionary)["owner"])
	var port_name := String((settlements.get(target_port_id, {}) as Dictionary).get("name", "High Seas Lane"))
	var target_realm_name := String((realms.get(target_realm_id, {}) as Dictionary).get("name", "Realm #%d" % target_realm_id))

	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var mchk := _find_valid_marque(slot_id, target_realm_id, req_mid)
	if bool(mchk["valid"]):
		# ---- LEGAL ADMIRALTY PRIZE COURT ADJUDICATION (8000 bp Captain / 2000 bp Crown Fifth, EXACT 0 cp drift!) ----
		var mq: Dictionary = mchk["marque"]
		var captain_share_cp := (cargo_value_cp * CAPTAIN_PRIZE_SHARE_BP) / BPS_SCALE
		var crown_fifth_cp := cargo_value_cp - captain_share_cp  # Strict exact conservation!
		var glory_gain := maxi(15, cargo_value_cp / 25)

		sl["coin_cp"] = int(sl["coin_cp"]) + captain_share_cp
		sl["legal_prizes_won"] = int(sl["legal_prizes_won"]) + 1
		sl["legal_prize_earnings_cp"] = int(sl["legal_prize_earnings_cp"]) + captain_share_cp
		sl["crown_fifths_paid_cp"] = int(sl["crown_fifths_paid_cp"]) + crown_fifth_cp
		sl["admiralty_glory"] = int(sl["admiralty_glory"]) + glory_gain
		crown_admiralty_treasury_cp += crown_fifth_cp
		mq["prizes_claimed"] = int(mq["prizes_claimed"]) + 1

		var pid := _alloc_id64(PRIZE_ID_TAG, vid ^ target_realm_id ^ slot_id, next_prize_seq)
		next_prize_seq += 1
		var home_sid := int(v["home_port_id"])
		var rec := {
			"prize_id": pid,
			"verdict": "legal_prize_awarded",
			"slot_id": slot_id,
			"vessel_id": vid,
			"vessel_name": String(v["name"]),
			"marque_id": int(mq["marque_id"]),
			"target_port_id": target_port_id,
			"target_realm_id": target_realm_id,
			"target_realm_name": target_realm_name,
			"prize_gross_cp": cargo_value_cp,
			"captain_share_cp": captain_share_cp,
			"crown_fifth_cp": crown_fifth_cp,
			"conservation_drift_cp": (captain_share_cp + crown_fifth_cp) - cargo_value_cp,
			"glory_gain": glory_gain,
			"tick": current_tick,
		}
		prize_court_log.append(rec)
		command_history.append({"op": "shipyard_admiralty_action", "action": "raid_merchant", "verdict": "legal_prize_awarded", "slot_id": slot_id, "prize_id": pid, "tick": current_tick})

		var gazette := "ADMIRALTY PRIZE COURT: %s condemned lawful %s prize (%d cp gross -> %d cp Captain 80%%, %d cp Crown Fifth 20%%)!" % [
			String(v["name"]), target_realm_name, cargo_value_cp, captain_share_cp, crown_fifth_cp
		]
		_emit_notice_event(slot_id, "event.Verdict", home_sid, gazette, true)
		_emit_notice_event(slot_id, "event.ContestWon", home_sid, gazette, true)

		return {
			"ok": true,
			"verdict": "legal_prize_awarded",
			"piracy_condemned": false,
			"prize_id": pid,
			"marque_id": int(mq["marque_id"]),
			"prize_gross_cp": cargo_value_cp,
			"captain_share_cp": captain_share_cp,
			"crown_fifth_cp": crown_fifth_cp,
			"conservation_drift_cp": 0,
			"glory_gain": glory_gain,
			"gazette_text": gazette,
		}

	# ---- BLACK-FLAG PIRACY CONDEMNATION (Neutral/Allied Raid or Missing/Expired/Revoked Marque!) ----
	var fail_reason := String(mchk["reason"])
	var bounty_add_cp := maxi(450, (cargo_value_cp * 7500) / BPS_SCALE)
	sl["black_flag_pirate"] = true
	sl["port_entry_banned"] = true
	sl["hang_at_yardarm_writ"] = true
	sl["piracy_bounty_cp"] = int(sl["piracy_bounty_cp"]) + bounty_add_cp
	sl["piracy_offenses"] = int(sl["piracy_offenses"]) + 1
	sl["admiralty_glory"] = int(sl["admiralty_glory"]) - 40

	# Dispatch an Admiralty Hunter-Killer Royal Frigate strictly hunting THIS pirate slot!
	var fid := _alloc_id64(FRIGATE_ID_TAG, vid ^ (slot_id * 997), next_frigate_seq)
	next_frigate_seq += 1
	var frigate := {
		"frigate_id": fid,
		"name": "HMS Retribution #%d" % (next_frigate_seq - 1),
		"target_slot": slot_id,
		"target_vessel_id": vid,
		"dispatched_from_port_id": int(v["home_port_id"]),
		"bounty_writ_cp": int(sl["piracy_bounty_cp"]),
		"status": "hunting",
		"dispatched_tick": current_tick,
	}
	hunter_frigates[fid] = frigate
	(sl["hunter_frigate_ids"] as Array).append(fid)

	# Record traced high-seas piracy offense in live `TrialSim` strictly for `slot_id`!
	var trial_crime_id := 0
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, maxi(0, int(sl["coin_cp"])), -40)
		var trec := trial_sim.record_crime(slot_id, {
			"deed_kind": "Assault",
			"subtype": "black_flag_piracy",
			"faction_id": "crown_watch",
			"hops": 0,
			"confidence": 250,
			"bounty_delta": bounty_add_cp,
			"traced": true,
			"witness_ids": [int(vid) & 0x7FFFFFFF],
			"tick": current_tick,
		})
		if bool(trec.get("ok", false)):
			trial_crime_id = int((trec["crime"] as Dictionary)["crime_id"])

	var writ_text := "BLACK-FLAG PIRACY CONDEMNED (%s): %s seized neutral/unwarranted %s trader off %s! Bounty +%d cp (total %d cp), Port Ban & Hang-at-the-Yardarm Writ issued; Hunter-Killer %s dispatched!" % [
		fail_reason, String(sl["name"]), target_realm_name, port_name, bounty_add_cp, int(sl["piracy_bounty_cp"]), String(frigate["name"])
	]
	var home_sid := int(v["home_port_id"])
	_emit_notice_deed(slot_id, "Assault", home_sid, writ_text, {"witnessed": true, "traced_to_player": true, "caught": true})
	_emit_notice_event(slot_id, "event.BountyPosted", home_sid, writ_text, true)
	_emit_notice_event(slot_id, "event.ExecutionScheduled", home_sid, writ_text, true)

	var prec := {
		"verdict": "piracy_condemned",
		"reason": fail_reason,
		"slot_id": slot_id,
		"vessel_id": vid,
		"target_port_id": target_port_id,
		"target_realm_id": target_realm_id,
		"bounty_added_cp": bounty_add_cp,
		"total_bounty_cp": int(sl["piracy_bounty_cp"]),
		"port_entry_banned": true,
		"hang_at_yardarm_writ": true,
		"hunter_frigate_id": fid,
		"trial_crime_id": trial_crime_id,
		"text": writ_text,
		"tick": current_tick,
	}
	piracy_log.append(prec)
	command_history.append({"op": "shipyard_admiralty_action", "action": "raid_merchant", "verdict": "piracy_condemned", "slot_id": slot_id, "reason": fail_reason, "tick": current_tick})

	return {
		"ok": true,
		"verdict": "piracy_condemned",
		"piracy_condemned": true,
		"reason": fail_reason,
		"bounty_added_cp": bounty_add_cp,
		"total_bounty_cp": int(sl["piracy_bounty_cp"]),
		"black_flag_pirate": true,
		"port_entry_banned": true,
		"hang_at_yardarm_writ": true,
		"hunter_frigate_id": fid,
		"hunter_frigate_name": String(frigate["name"]),
		"trial_crime_id": trial_crime_id,
		"writ_text": writ_text,
	}


# ==============================================================================
# 4. Naval Port Blockades (Live MaritimeShippingSim & M8EconomySiege Coupling!)
# ==============================================================================

@warning_ignore("integer_division")
func naval_blockade(slot_id: int, vessel_id: int, target_port_id: int, action: String) -> Dictionary:
	if not systems_naval_enabled:
		return {"ok": false, "error": "naval_disabled"}
	if not has_slot(slot_id):
		return {"ok": false, "error": "inactive_player_slot"}
	if not vessels.has(vessel_id):
		return {"ok": false, "error": "unknown_vessel_id"}
	var v: Dictionary = vessels[vessel_id]
	if int(v["owner_slot"]) != slot_id:
		return {"ok": false, "error": "vessel_not_owned_by_slot"}
	if String(v["stage"]) != "rigged_launched":
		return {"ok": false, "error": "vessel_not_launched"}

	var act := action.strip_edges().to_lower()
	var sl: Dictionary = slots[slot_id]
	var target_name := String((settlements.get(target_port_id, {}) as Dictionary).get("name", "Port #%d" % target_port_id))

	if act == "lift":
		if not blockades.has(target_port_id):
			return {"ok": false, "error": "no_active_blockade"}
		var blk: Dictionary = blockades[target_port_id]
		if int(blk["commander_slot"]) != slot_id:
			return {"ok": false, "error": "blockade_owned_by_other_slot"}
		for bvid_v: Variant in (blk["vessel_ids"] as Array):
			var bvid := int(bvid_v)
			if vessels.has(bvid):
				(vessels[bvid] as Dictionary)["blockading_port_id"] = 0
		blockades.erase(target_port_id)
		if economy_sim != null and economy_sim.market_schedules.has(target_port_id):
			economy_sim.set_embargo(target_port_id, false, "naval_blockade_lifted", slot_id)
		_emit_notice_event(slot_id, "event.PolicyRepealed", target_port_id,
			"Naval blockade lifted off %s." % target_name, true)
		command_history.append({"op": "shipyard_naval_blockade", "action": "lift", "slot_id": slot_id, "target_port_id": target_port_id, "tick": current_tick})
		return {"ok": true, "action": "lift", "target_port_id": target_port_id, "blockade_active": false}

	if act == "impose" or act == "tick_pressure":
		if not settlements.has(target_port_id) and (maritime_sim == null or not maritime_sim.ports.has(target_port_id)):
			return {"ok": false, "error": "unknown_target_port_id"}

		var blk: Dictionary
		if blockades.has(target_port_id):
			blk = blockades[target_port_id]
			if int(blk["commander_slot"]) != slot_id:
				return {"ok": false, "error": "port_already_blockaded_by_other_slot"}
			var vlist: Array = blk["vessel_ids"]
			if not (vessel_id in vlist):
				vlist.append(vessel_id)
		else:
			var bid := _alloc_id64(BLOCKADE_ID_TAG, target_port_id ^ (slot_id * 197), next_blockade_seq)
			next_blockade_seq += 1
			blk = {
				"blockade_id": bid,
				"commander_slot": slot_id,
				"target_port_id": target_port_id,
				"target_port_name": target_name,
				"vessel_ids": [vessel_id],
				"blockade_efficiency_bp": 0,
				"import_choke_bp": 0,
				"scarcity_pressure_bp": 0,
				"maritime_price_spike_bp": 0,
				"m8_embargo_applied": false,
				"ticks_enforced": 0,
				"started_tick": current_tick,
			}
			blockades[target_port_id] = blk
			sl["blockades_imposed"] = int(sl["blockades_imposed"]) + 1

		v["blockading_port_id"] = target_port_id
		sl["command_seq"] = int(sl["command_seq"]) + 1

		# Compute exact fixed-point blockade efficiency (bp) from squadron power, hull integrity & fouling!
		var eff_sum := 0
		for bvid_v: Variant in (blk["vessel_ids"] as Array):
			var bv: Dictionary = vessels[int(bvid_v)]
			var base_p := int(bv["blockade_power_bp"])
			var hull_f := int(bv["hull_integrity_bp"])
			var foul_f := BPS_SCALE - int(bv["fouling_drag_bp"])
			var contrib := (((base_p * hull_f) / BPS_SCALE) * foul_f) / BPS_SCALE
			if bool(bv["dry_rot_flaw"]):
				contrib = (contrib * 8500) / BPS_SCALE
			eff_sum += contrib
		var efficiency_bp := clampi(eff_sum, 1500, 9500)
		var choke_bp := clampi((efficiency_bp * 9000) / BPS_SCALE, 1200, 9000)
		blk["blockade_efficiency_bp"] = efficiency_bp
		blk["import_choke_bp"] = choke_bp
		blk["ticks_enforced"] = int(blk["ticks_enforced"]) + 1
		var scarcity_bp := clampi(int(blk["scarcity_pressure_bp"]) + (efficiency_bp / 3), 0, 8500)
		blk["scarcity_pressure_bp"] = scarcity_bp

		# Live `MaritimeShippingSim` Coupling: starve target port stocks, raise sea-lane interdiction & spike port prices!
		var price_spike_bp := 0
		var lanes_choked := 0
		if maritime_sim != null and maritime_sim.ports.has(target_port_id):
			var mp: Dictionary = maritime_sim.ports[target_port_id]
			var bps_map: Dictionary = mp["price_bps"]
			var stk_map: Dictionary = mp["stock"]
			var delta_bp := maxi(650, (efficiency_bp * 2800) / BPS_SCALE)
			price_spike_bp = delta_bp
			for gid: String in ["grain", "salt", "timber", "spices"]:
				if bps_map.has(gid):
					bps_map[gid] = clampi(int(bps_map[gid]) + delta_bp, MaritimeShippingSim.MIN_PRICE_BPS, MaritimeShippingSim.MAX_PRICE_BPS)
				if stk_map.has(gid):
					var cur_s := int(stk_map[gid])
					var cut := maxi(2, (cur_s * choke_bp) / (BPS_SCALE * 3))
					stk_map[gid] = maxi(1, cur_s - cut)
			# Choke all incoming sea lanes touching `target_port_id`
			if maritime_sim.adjacency.has(target_port_id):
				for lk: String in (maritime_sim.adjacency[target_port_id] as Array):
					if maritime_sim.sea_lanes.has(lk):
						var l: Dictionary = maritime_sim.sea_lanes[lk]
						l["pirate_threat_bps"] = clampi(int(l["pirate_threat_bps"]) + (efficiency_bp / 2), 0, BPS_SCALE)
						lanes_choked += 1
		blk["maritime_price_spike_bp"] = int(blk["maritime_price_spike_bp"]) + price_spike_bp

		# Live `M8EconomySiege` Coupling: impose blockade embargo & spike grain/luxury famine prices!
		var m8_applied := false
		if economy_sim != null and economy_sim.market_schedules.has(target_port_id):
			economy_sim.set_embargo(target_port_id, true, "naval_blockade", slot_id)
			var ratio_num := 100 + clampi((efficiency_bp * 55) / BPS_SCALE, 15, 65)
			var ratio_f := float(ratio_num) / 100.0
			var is_fam := scarcity_bp >= 3500
			economy_sim.record_price_shift(target_port_id, "grain", ratio_f, is_fam, slot_id)
			economy_sim.record_price_shift(target_port_id, "luxury", ratio_f, false, slot_id)
			m8_applied = true
		blk["m8_embargo_applied"] = bool(blk["m8_embargo_applied"]) or m8_applied

		var msg := "NAVAL BLOCKADE off %s: %s enforces %d%% port choke (scarcity +%d%%, lanes choked=%d)." % [
			target_name, String(v["name"]), efficiency_bp / 100, scarcity_bp / 100, lanes_choked
		]
		_emit_notice_event(slot_id, "event.PolicyEnacted", target_port_id, msg, true)
		_emit_notice_event(slot_id, "event.PriceShock", target_port_id, msg, true)

		blockade_log.append({
			"blockade_id": int(blk["blockade_id"]),
			"slot_id": slot_id,
			"vessel_id": vessel_id,
			"target_port_id": target_port_id,
			"action": act,
			"efficiency_bp": efficiency_bp,
			"import_choke_bp": choke_bp,
			"scarcity_pressure_bp": scarcity_bp,
			"lanes_choked": lanes_choked,
			"m8_applied": m8_applied,
			"tick": current_tick,
		})
		command_history.append({"op": "shipyard_naval_blockade", "action": act, "slot_id": slot_id, "target_port_id": target_port_id, "efficiency_bp": efficiency_bp, "tick": current_tick})

		return {
			"ok": true,
			"action": act,
			"blockade_id": int(blk["blockade_id"]),
			"target_port_id": target_port_id,
			"blockade_efficiency_bp": efficiency_bp,
			"import_choke_bp": choke_bp,
			"scarcity_pressure_bp": scarcity_bp,
			"maritime_price_spike_bp": price_spike_bp,
			"lanes_choked": lanes_choked,
			"m8_embargo_applied": m8_applied,
			"blockade": blk.duplicate(true),
		}

	return {"ok": false, "error": "invalid_blockade_action:%s" % action}


# ==============================================================================
# Promoted `$i64` ItemLedger Minting (Keel Charters & Crown Letters of Marque)
# ==============================================================================

func _mint_keel_charter_item(
	slot_id: int,
	vessel_id: int,
	ship_name: String,
	vessel_class: String,
	timber_grade: String,
	dy: Dictionary
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(VESSEL_ID_TAG ^ 0x0800000000000000, vessel_id ^ slot_id, next_vessel_seq)
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var item_id := item_ledger._alloc_item_id(slot_id)
	var disp_name := "Shipwright Keel Charter: %s (%s)" % [ship_name, timber_grade]
	var row := {
		"display_name": disp_name,
		"vessel_id_hex": RealmRng.to_hex64(vessel_id),
		"vessel_class": vessel_class,
		"timber_grade": timber_grade,
		"dockyard": String(dy["name"]),
		"tags": ["shipyard", "keel_charter", vessel_class, timber_grade],
		"uses": ["dockyard_commission", "vessel_deed"],
		"doc": "Sealed Shipwright Keel Charter authorizing slipway construction of %s at %s." % [ship_name, String(dy["name"])],
		"value": float(int((VESSEL_SPECS[vessel_class] as Dictionary)["keel_cost_cp"])),
	}
	var item := ItemModel.create_loot_unique(item_id, "shipwright_keel_charter", row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": String(dy["port_name"]),
		"display_name": disp_name,
		"weight_kg": 0.12,
		"volume_l": 0.15,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": String(dy["name"]),
	})
	item.promote("royal_dockyard_keel_charter", maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), String(dy["port_name"]))
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


func _mint_letter_of_marque_item(
	slot_id: int,
	marque_id: int,
	crown_name: String,
	target_name: String,
	home_sid: int
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(MARQUE_ID_TAG ^ 0x0800000000000000, marque_id ^ slot_id, next_marque_seq)
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var item_id := item_ledger._alloc_item_id(slot_id)
	var sett_name := String((settlements.get(home_sid, {}) as Dictionary).get("name", crown_name))
	var disp_name := "Crown Letter of Marque vs %s (%s)" % [target_name, crown_name]
	var row := {
		"display_name": disp_name,
		"marque_id_hex": RealmRng.to_hex64(marque_id),
		"crown_realm": crown_name,
		"target_realm": target_name,
		"tags": ["admiralty", "letter_of_marque", "privateer_warrant"],
		"uses": ["prize_court_adjudication", "commerce_raiding"],
		"doc": "Wax-sealed Crown Letter of Marque granted by %s to seize enemy vessels of %s and bring prizes to Admiralty Court." % [crown_name, target_name],
		"value": float(MARQUE_SEAL_FEE_CP),
	}
	var item := ItemModel.create_loot_unique(item_id, "crown_letter_of_marque", row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": crown_name,
		"origin_settlement": sett_name,
		"display_name": disp_name,
		"weight_kg": 0.08,
		"volume_l": 0.10,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": sett_name,
	})
	item.promote("admiralty_crown_letter_of_marque", maxi(current_tick, item_ledger.current_tick), current_year,
		int(sl["person_id"]), String(sl["name"]), sett_name)
	(ldst["items"] as Dictionary)[item_id] = item
	item_ledger._track_promotion(ldst, item_id)
	item_ledger._recompute_encumbrance(ldst)
	return item_id


# ==============================================================================
# NoticeFeed Helpers & Read-Only Queries
# ==============================================================================

func _first_settlement_for_realm(realm_id: int) -> int:
	for sid: int in _sorted_int_keys(settlements):
		if int((settlements[sid] as Dictionary)["owner"]) == realm_id:
			return sid
	var sids := _sorted_int_keys(settlements)
	return sids[0] if not sids.is_empty() else 1001


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x67 << 56) | next_notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 6) * 1000,
		"importance": 0.86,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _emit_notice_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String, extra: Dictionary = {}) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	next_notice_seq += 1
	var ctx := {
		"event_id": (0x68 << 56) | next_notice_seq,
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
	for k in extra.keys():
		ctx[k] = extra[k]
	var res := notice_feed.push_deed(slot_id, deed_kind, ctx)
	return String(res.get("routed", "failed"))


func list_dockyard_ids() -> Array[int]:
	return _sorted_int_keys(dockyards)


func get_dockyard(dockyard_id: int) -> Dictionary:
	return (dockyards[dockyard_id] as Dictionary).duplicate(true) if dockyards.has(dockyard_id) else {}


func get_dockyard_for_port(settlement_id: int) -> Dictionary:
	if not port_to_dockyard.has(settlement_id):
		return {}
	return get_dockyard(int(port_to_dockyard[settlement_id]))


func list_vessel_ids() -> Array[int]:
	return _sorted_int_keys(vessels)


func get_vessel(vessel_id: int) -> Dictionary:
	return (vessels[vessel_id] as Dictionary).duplicate(true) if vessels.has(vessel_id) else {}


func get_marque(marque_id: int) -> Dictionary:
	return (marques[marque_id] as Dictionary).duplicate(true) if marques.has(marque_id) else {}


func get_blockade(port_id: int) -> Dictionary:
	return (blockades[port_id] as Dictionary).duplicate(true) if blockades.has(port_id) else {}


func list_realm_ids() -> Array[int]:
	return _sorted_int_keys(realms)


func get_realm(realm_id: int) -> Dictionary:
	return (realms[realm_id] as Dictionary).duplicate(true) if realms.has(realm_id) else {}


## Exact total coin across all slots, dockyard treasuries & Crown Admiralty Treasury (0 cp drift check!).
func total_economy_coin_cp() -> int:
	var tot := crown_admiralty_treasury_cp
	for sl_id: int in _sorted_int_keys(slots):
		tot += int((slots[sl_id] as Dictionary)["coin_cp"])
	for did: int in _sorted_int_keys(dockyards):
		tot += int((dockyards[did] as Dictionary)["treasury_cp"])
	return tot


# ==============================================================================
# Lossless `$i64` Persistence (`export_state_dict` / `import_state_dict` + Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var realms_out := {}
	for rid: int in _sorted_int_keys(realms):
		realms_out[str(rid)] = (realms[rid] as Dictionary).duplicate(true)

	var wars_out := {}
	for wk: String in _sorted_str_keys(warring_pairs):
		wars_out[wk] = bool(warring_pairs[wk])

	var setts_out := {}
	for sid: int in _sorted_int_keys(settlements):
		setts_out[str(sid)] = (settlements[sid] as Dictionary).duplicate(true)

	var dys_out := {}
	for did: int in _sorted_int_keys(dockyards):
		dys_out[RealmRng.to_hex64(did)] = (dockyards[did] as Dictionary).duplicate(true)

	var vs_out := {}
	for vid: int in _sorted_int_keys(vessels):
		vs_out[RealmRng.to_hex64(vid)] = (vessels[vid] as Dictionary).duplicate(true)

	var mq_out := {}
	for mid: int in _sorted_int_keys(marques):
		mq_out[RealmRng.to_hex64(mid)] = (marques[mid] as Dictionary).duplicate(true)

	var blk_out := {}
	for pid: int in _sorted_int_keys(blockades):
		blk_out[str(pid)] = (blockades[pid] as Dictionary).duplicate(true)

	var fr_out := {}
	for fid: int in _sorted_int_keys(hunter_frigates):
		fr_out[RealmRng.to_hex64(fid)] = (hunter_frigates[fid] as Dictionary).duplicate(true)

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
		"systems_naval_enabled": systems_naval_enabled,
		"crown_admiralty_treasury_cp": crown_admiralty_treasury_cp,
		"next_dockyard_seq": next_dockyard_seq,
		"next_vessel_seq": next_vessel_seq,
		"next_marque_seq": next_marque_seq,
		"next_prize_seq": next_prize_seq,
		"next_blockade_seq": next_blockade_seq,
		"next_frigate_seq": next_frigate_seq,
		"next_notice_seq": next_notice_seq,
		"realms": realms_out,
		"warring_pairs": wars_out,
		"settlements": setts_out,
		"dockyards": dys_out,
		"vessels": vs_out,
		"marques": mq_out,
		"blockades": blk_out,
		"hunter_frigates": fr_out,
		"slots": slots_out,
		"construction_log": construction_log.duplicate(true),
		"careen_log": careen_log.duplicate(true),
		"prize_court_log": prize_court_log.duplicate(true),
		"piracy_log": piracy_log.duplicate(true),
		"blockade_log": blockade_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & exact int64 fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "shipyard_snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_shipyard_format"}
	var sv: Variant = d.get("schema_version", -1)
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_shipyard_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	for ik: String in [
		"world_seed", "current_tick", "current_day", "current_year", "crown_admiralty_treasury_cp",
		"next_dockyard_seq", "next_vessel_seq", "next_marque_seq", "next_prize_seq",
		"next_blockade_seq", "next_frigate_seq", "next_notice_seq",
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
	systems_naval_enabled = bool(d.get("systems_naval_enabled", true))
	crown_admiralty_treasury_cp = int(d["crown_admiralty_treasury_cp"])
	next_dockyard_seq = int(d["next_dockyard_seq"])
	next_vessel_seq = int(d["next_vessel_seq"])
	next_marque_seq = int(d["next_marque_seq"])
	next_prize_seq = int(d["next_prize_seq"])
	next_blockade_seq = int(d["next_blockade_seq"])
	next_frigate_seq = int(d["next_frigate_seq"])
	next_notice_seq = int(d["next_notice_seq"])

	realms.clear()
	if d.get("realms") is Dictionary:
		for rk: String in _sorted_str_keys(d["realms"] as Dictionary):
			var rv: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
			realms[int(rv["id"])] = rv

	warring_pairs.clear()
	if d.get("warring_pairs") is Dictionary:
		for wk: String in _sorted_str_keys(d["warring_pairs"] as Dictionary):
			if bool((d["warring_pairs"] as Dictionary)[wk]):
				warring_pairs[wk] = true

	settlements.clear()
	if d.get("settlements") is Dictionary:
		for sk: String in _sorted_str_keys(d["settlements"] as Dictionary):
			var sv_d: Dictionary = ((d["settlements"] as Dictionary)[sk] as Dictionary).duplicate(true)
			settlements[int(sv_d["id"])] = sv_d

	dockyards.clear()
	port_to_dockyard.clear()
	if d.get("dockyards") is Dictionary:
		for dk: String in _sorted_str_keys(d["dockyards"] as Dictionary):
			var dv: Dictionary = ((d["dockyards"] as Dictionary)[dk] as Dictionary).duplicate(true)
			var did := int(dv["dockyard_id"])
			dockyards[did] = dv
			port_to_dockyard[int(dv["settlement_id"])] = did

	vessels.clear()
	if d.get("vessels") is Dictionary:
		for vk: String in _sorted_str_keys(d["vessels"] as Dictionary):
			var vv: Dictionary = ((d["vessels"] as Dictionary)[vk] as Dictionary).duplicate(true)
			vessels[int(vv["vessel_id"])] = vv

	marques.clear()
	if d.get("marques") is Dictionary:
		for mk: String in _sorted_str_keys(d["marques"] as Dictionary):
			var mv: Dictionary = ((d["marques"] as Dictionary)[mk] as Dictionary).duplicate(true)
			marques[int(mv["marque_id"])] = mv

	blockades.clear()
	if d.get("blockades") is Dictionary:
		for bk: String in _sorted_str_keys(d["blockades"] as Dictionary):
			var bv: Dictionary = ((d["blockades"] as Dictionary)[bk] as Dictionary).duplicate(true)
			blockades[int(bv["target_port_id"])] = bv

	hunter_frigates.clear()
	if d.get("hunter_frigates") is Dictionary:
		for fk: String in _sorted_str_keys(d["hunter_frigates"] as Dictionary):
			var fv: Dictionary = ((d["hunter_frigates"] as Dictionary)[fk] as Dictionary).duplicate(true)
			hunter_frigates[int(fv["frigate_id"])] = fv

	slots.clear()
	if d.get("slots") is Dictionary:
		for slk: String in _sorted_str_keys(d["slots"] as Dictionary):
			var slv: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
			slots[int(slv["slot_id"])] = slv

	construction_log.clear()
	for r: Variant in (d.get("construction_log", []) as Array):
		if r is Dictionary:
			construction_log.append((r as Dictionary).duplicate(true))

	careen_log.clear()
	for r: Variant in (d.get("careen_log", []) as Array):
		if r is Dictionary:
			careen_log.append((r as Dictionary).duplicate(true))

	prize_court_log.clear()
	for r: Variant in (d.get("prize_court_log", []) as Array):
		if r is Dictionary:
			prize_court_log.append((r as Dictionary).duplicate(true))

	piracy_log.clear()
	for r: Variant in (d.get("piracy_log", []) as Array):
		if r is Dictionary:
			piracy_log.append((r as Dictionary).duplicate(true))

	blockade_log.clear()
	for r: Variant in (d.get("blockade_log", []) as Array):
		if r is Dictionary:
			blockade_log.append((r as Dictionary).duplicate(true))

	command_history.clear()
	for r: Variant in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs `ShipyardArmadaSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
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
		"game_build": "realmgdx-shipyards",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "shipyards_armada_state",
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


## Unpacks & restores a `ShipyardArmadaSim` (and optional `ItemLedger`) from a Format-3 `.rlmsav` envelope.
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

	var sim := ShipyardArmadaSim.new(1, 0, 1)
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
