class_name GrandTournamentSim
extends RefCounted
## Pure Fixed-Point Integer Engine for the Royal Heraldic Grand Tournament Circuit,
## Pas d'Armes Bridge Challenges, Grand Mounted Melee Bohurt & Ransom-of-Arms Economics
## natively inside `game/combat/tournaments/` for REALM: Living World (`RealmGDX`).
##
## Live Cross-System Couplings (100% real public APIs, ZERO edits outside tournaments/**):
##   - Live C++ `Chronicle` GDExtension — Seasonal multi-kingdom tourney circuit anchored to
##     real settlements, capitals, realms & notables (`spring_pas_darmes`,
##     `midsummer_royal_lists`, `autumn_grand_melee`).
##   - `HeraldryGenerator` — 100% Rule-of-Tincture King-of-Arms Helm & Shield Inspection &
##     illuminated Tournament Roll-of-Arms; counterfeit/RoT-invalid arms or degraded oathbreakers
##     are barred (`arms_barred_by_herald`).
##   - `ChivalricOrderSim` — Checks knightly standing & oathbreaker status on entry; awards
##     `+2200 bp` chivalric renown to clean Tournament Champions and penalizes cheaters.
##   - `StablesFalconrySim` — Destrier / barded charger `speed_bp`, `stamina_bp`, `courage_bp`,
##     `shod_quality_bp`, `barding_tier` & `hoof_rot` lameness drive couched tilt power.
##   - `RoyalArmourySim` & `M9ArmourMaterials` — Proof-marked fluted Gothic tournament plate &
##     live physical mitigation comparing blunted coronel (`peace_blunted`) vs sharp war-lance
##     (`war_sharp` / illegal concealed point).
##   - `WeatherClimateSim` — Rain/storm muddy lists turf slip penalty (`mud_slip_penalty_bp`)
##     vs firm summer turf footing.
##   - `NobleDynastySim` — House prestige & Queen-of-Love-and-Beauty courtly marriage-alliance
##     favour boost for clean Champions vs house disgrace for disqualified cheaters.
##   - `TrialSim` & `NoticeFeed` — Court of Chivalry & Marshal's Court prosecution of concealed
##     sharpened war-points (`sharp_point_felony_disqualified`), harness confiscation, silver
##     fine, real judicial verdict, and Royal/Infamy proclamations!
##   - `ItemLedger` / `ItemModel` (`$i64`) — Promoted 64-bit `Golden Coronet & Tourney Banner`
##     and `Captured Tourney Harness Deed`, exact integer copper accounting (`0 cp` drift!).
##   - 5 Slot-Scoped `CommandOps` (`CommandBus`/`GameSession`), strict 2P Co-op `PlayerSlots`
##     isolation, and lossless `$i64` `export_state_dict()` / `import_state_dict()` +
##     `SaveGame` Format-3 `.rlmsav` round-trip.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`, ZERO floats in authoritative state.

const SCHEMA_FORMAT := "realm-grand-tournaments/1"
const SCHEMA_VERSION := 1

const BPS_SCALE := 10000
const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Non-player M9ArmourMaterials test dummy slots (strictly outside player slots 0..230)
const DUMMY_M9_DEFENDER_SLOT := 244
const DUMMY_M9_OPPONENT_SLOT := 245

## High-bit positive 64-bit ID domain tags (> 2^53) exercising lossless `$i64` JSON encoding!
const VENUE_ID_TAG     := 0x71 << 56
const ENTRY_ID_TAG     := 0x72 << 56
const JOUST_ID_TAG     := 0x73 << 56
const PAS_ID_TAG       := 0x74 << 56
const MELEE_ID_TAG     := 0x75 << 56
const DOCKET_ID_TAG    := 0x76 << 56
const TROPHY_ID_TAG    := 0x77 << 56

## Pure Fixed-Point Tournament Economy, Cheque-of-Arms & Court Constants (cp & bp)
const ENTRY_FEE_CP := 50
const CHAMPION_PURSE_AWARD_CP := 260
const MARSHAL_CHEATING_FINE_CP := 320
const FOUL_STRIKE_FINE_CP := 60
const BASE_RANSOM_CP := 440
const INITIAL_VENUE_PURSE_CP := 1800
const INITIAL_RANSOM_ESCROW_CP := 2400
const INITIAL_MARSHAL_TREASURY_CP := 800

const CHAMPION_CHIVALRY_RENOWN_BP := 2200   # +2200 bp ChivalricOrderSim renown!
const CHAMPION_DYNASTY_PRESTIGE_BP := 1400  # +1400 bp NobleDynastySim house prestige!
const CHEATER_CHIVALRY_PENALTY_BP := 2400
const CHEATER_DYNASTY_PENALTY_BP := 1800

## Historic Cheque-of-Arms Joust Points
const PTS_HELM_SPLINTER := 3
const PTS_BREASTPLATE_SHIVER := 2
const PTS_CLEAN_ATTAINT := 1
const PTS_GLANCING_MISS := 0
const PTS_FOUL_HORSE_OR_BARRIER := -3

const SEASON_CIRCUIT_ORDER: Array[String] = [
	"spring_pas_darmes",
	"midsummer_royal_lists",
	"autumn_grand_melee",
]

const SEASON_SPECS := {
	"spring_pas_darmes": {
		"season_kind": "spring_pas_darmes",
		"label": "Spring Pas d'Armes Bridge Challenge",
		"season_name": "Spring",
		"diorama_id": "pas_darmes_fortified_bridge_pavilion",
		"culture_id": "imperial",
		"default_purse_cp": 1800,
		"heraldry": {
			"division": "chevron",
			"field_primary": "azure",
			"field_secondary": "or",
			"charge": "tower",
			"charge_tincture": "gules",
		},
	},
	"midsummer_royal_lists": {
		"season_kind": "midsummer_royal_lists",
		"label": "Midsummer Royal Lists a Plaisance",
		"season_name": "Summer",
		"diorama_id": "royal_tiltyard_joust_lists",
		"culture_id": "imperial",
		"default_purse_cp": 2200,
		"heraldry": {
			"division": "quarterly",
			"field_primary": "gules",
			"field_secondary": "azure",
			"charge": "crown",
			"charge_tincture": "or",
		},
	},
	"autumn_grand_melee": {
		"season_kind": "autumn_grand_melee",
		"label": "Autumn Grand Mounted Melee Bohurt",
		"season_name": "Autumn",
		"diorama_id": "grand_melee_bohurt_arena_enclosure",
		"culture_id": "hearthfolk",
		"default_purse_cp": 2000,
		"heraldry": {
			"division": "cross",
			"field_primary": "sable",
			"field_secondary": "argent",
			"charge": "lion",
			"charge_tincture": "gules",
		},
	},
}

const VALID_LANCE_MODES: Array[String] = [
	"peace_blunted",
	"war_sharp",
	"illegal_sharp_point",
]

const VALID_AIM_ZONES: Array[String] = [
	"helm_crest",
	"breastplate",
	"shield_boss",
	"low_saddle_foul",
]

const VALID_SHIELD_CHOICES: Array[String] = [
	"peace_blunted",
	"war_sharp",
]

const VALID_TEAM_SIDES: Array[String] = [
	"azure_gold",
	"crimson_argent",
]

const VALID_RANSOM_MODES: Array[String] = [
	"redeem_coin",
	"forfeit_harness_deed",
]

const VALID_MARSHAL_ACTIONS: Array[String] = [
	"inspect_weapons",
	"prosecute_cheater",
	"crown_champion",
]

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const TOURNAMENT_COMMANDS := [
	[&"tourney_enter_roll_of_arms", CommandOps.Route.SIM, ["venue_id", "season_kind", "lance_mode"],
		{"venue_id": TYPE_INT, "season_kind": TYPE_STRING, "lance_mode": TYPE_STRING}],
	[&"tourney_run_joust_pass", CommandOps.Route.SIM, ["venue_id", "aim_zone", "lance_mode"],
		{"venue_id": TYPE_INT, "aim_zone": TYPE_STRING, "lance_mode": TYPE_STRING}],
	[&"tourney_hold_pas_darmes", CommandOps.Route.SIM, ["venue_id", "shield_choice", "challenger_count"],
		{"venue_id": TYPE_INT, "shield_choice": TYPE_STRING, "challenger_count": TYPE_INT}],
	[&"tourney_settle_melee_ransom", CommandOps.Route.SIM, ["venue_id", "team_side", "ransom_resolution"],
		{"venue_id": TYPE_INT, "team_side": TYPE_STRING, "ransom_resolution": TYPE_STRING}],
	[&"tourney_inspect_marshal_court", CommandOps.Route.SIM, ["venue_id", "target_slot", "inspection_action"],
		{"venue_id": TYPE_INT, "target_slot": TYPE_INT, "inspection_action": TYPE_STRING}],
]

const FALLBACK_CASTLES := [
	{"id": 5101, "name": "Highbridge Keep",  "owner": 401, "population": 2400, "patron": "King Aldren of Valenmere"},
	{"id": 5102, "name": "Valenmere Crown",  "owner": 401, "population": 3600, "patron": "Queen Isolde of Valenmere"},
	{"id": 5103, "name": "Ironmarch Lists",  "owner": 402, "population": 1950, "patron": "Margrave Oswin of Ironmarch"},
	{"id": 5104, "name": "Silvercrest Ford", "owner": 403, "population": 1720, "patron": "Duchess Rowan of Silvercrest"},
]

const FALLBACK_VENANTS := [
	{"id": 7401, "name": "Sir Baldwin of Redford",  "skill_bp": 5850, "mount_bp": 6400, "armour_bp": 6100, "culture": "imperial"},
	{"id": 7402, "name": "Sir Geoffrey of Oakhill", "skill_bp": 6150, "mount_bp": 6700, "armour_bp": 6400, "culture": "hearthfolk"},
	{"id": 7403, "name": "Sir Hugh of Brinewatch",  "skill_bp": 6450, "mount_bp": 6950, "armour_bp": 6650, "culture": "imperial"},
	{"id": 7404, "name": "Sir Aldous of Cinderkeep","skill_bp": 6700, "mount_bp": 7100, "armour_bp": 6850, "culture": "hearthfolk"},
	{"id": 7405, "name": "Sir Percival of Valen",   "skill_bp": 6900, "mount_bp": 7250, "armour_bp": 7000, "culture": "imperial"},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted)
# ==============================================================================

var world_seed: int = 9494949494949494
var current_tick: int = 1440 * 32
var current_day: int = 32
var current_year: int = 118
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var realms: Dictionary = {}               # int realm_id -> Dictionary
var venues: Dictionary = {}               # int ($i64) venue_id -> Dictionary
var venue_order: Array[int] = []          # Deterministic ordered venue IDs
var circuit_notables: Array[Dictionary] = []
var slots: Dictionary = {}                # int slot_id (0..254) -> Strictly Isolated Knight State

var roll_of_arms_log: Array[Dictionary] = []
var barred_arms_log: Array[Dictionary] = []
var joust_log: Array[Dictionary] = []
var pas_darmes_log: Array[Dictionary] = []
var melee_ransom_log: Array[Dictionary] = []
var marshal_docket_log: Array[Dictionary] = []
var crown_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

var next_venue_seq: int = 1
var next_entry_seq: int = 1
var next_joust_seq: int = 1
var next_pas_seq: int = 1
var next_melee_seq: int = 1
var next_docket_seq: int = 1
var next_trophy_seq: int = 1
var _notice_seq: int = 1

## Exact 0-cp-drift Global Copper Conservation Ledgers
var total_initial_coin_cp: int = 0
var marshal_treasury_cp: int = INITIAL_MARSHAL_TREASURY_CP
var ransom_escrow_cp: int = INITIAL_RANSOM_ESCROW_CP

## Live Optional Cross-Subsystem References (re-attached at runtime; never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var chivalry_sim: ChivalricOrderSim = null
var stables_sim: StablesFalconrySim = null
var armoury_sim: RoyalArmourySim = null
var armour_sim: M9ArmourMaterials = null
var dynasty_sim: NobleDynastySim = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null


func _init(p_world_seed: int = 9494949494949494, p_start_tick: int = 1440 * 32, p_year: int = 118) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_circuit()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in TOURNAMENT_COMMANDS:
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
	var mix := RealmRng.draw_u64(world_seed, (salt_id + 47) * 223 + seq * 59, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


# ==============================================================================
# 1. Live Cross-System Bridges & Chronicle Multi-Kingdom Circuit Anchoring
# ==============================================================================

func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_chivalry_sim: ChivalricOrderSim = null,
	p_stables_sim: StablesFalconrySim = null,
	p_armoury_sim: RoyalArmourySim = null,
	p_armour_sim: M9ArmourMaterials = null,
	p_dynasty_sim: NobleDynastySim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_trial_sim: TrialSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in active_slots():
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_chivalry_sim != null:
		chivalry_sim = p_chivalry_sim
	if p_stables_sim != null:
		stables_sim = p_stables_sim
	if p_armoury_sim != null:
		armoury_sim = p_armoury_sim
	if p_armour_sim != null:
		armour_sim = p_armour_sim
		_ensure_m9_tourney_dummies()
	if p_dynasty_sim != null:
		dynasty_sim = p_dynasty_sim
	if p_weather_sim != null:
		weather_sim = p_weather_sim
	if p_trial_sim != null:
		trial_sim = p_trial_sim
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
		for sl: int in active_slots():
			trial_sim.ensure_slot(sl, int((slots[sl] as Dictionary)["coin_cp"]), 15)


func _ensure_m9_tourney_dummies() -> void:
	if armour_sim == null:
		return
	if not armour_sim.has_slot(DUMMY_M9_DEFENDER_SLOT):
		armour_sim.register_slot(DUMMY_M9_DEFENDER_SLOT)
		armour_sim.equip_piece(DUMMY_M9_DEFENDER_SLOT, "torso", "con.plate", "steel", {"coverage": 0.96, "condition": 1.0})
		armour_sim.equip_piece(DUMMY_M9_DEFENDER_SLOT, "head", "con.plate", "steel", {"coverage": 0.94, "condition": 1.0})
	if not armour_sim.has_slot(DUMMY_M9_OPPONENT_SLOT):
		armour_sim.register_slot(DUMMY_M9_OPPONENT_SLOT)
		armour_sim.equip_piece(DUMMY_M9_OPPONENT_SLOT, "torso", "con.plate", "iron", {"coverage": 0.92, "condition": 0.95})


func _seed_fallback_circuit() -> void:
	realms.clear()
	venues.clear()
	venue_order.clear()
	circuit_notables.clear()
	next_venue_seq = 1
	marshal_treasury_cp = INITIAL_MARSHAL_TREASURY_CP
	ransom_escrow_cp = INITIAL_RANSOM_ESCROW_CP
	total_initial_coin_cp = marshal_treasury_cp + ransom_escrow_cp
	for sl_id: int in _sorted_int_keys(slots):
		total_initial_coin_cp += int((slots[sl_id] as Dictionary)["initial_coin_cp"])

	realms[401] = {"id": 401, "name": "Crown of Valenmere", "leader_name": "King Aldren", "alive": true}
	realms[402] = {"id": 402, "name": "Ironmarch Palatinate", "leader_name": "Margrave Oswin", "alive": true}
	realms[403] = {"id": 403, "name": "Duchy of Silvercrest", "leader_name": "Duchess Rowan", "alive": true}

	for i in FALLBACK_CASTLES.size():
		var sd: Dictionary = FALLBACK_CASTLES[i]
		var sk: String = SEASON_CIRCUIT_ORDER[i % SEASON_CIRCUIT_ORDER.size()]
		_create_venue_record(i, sd, realms.get(int(sd["owner"]), {}), sk, "imperial" if i != 2 else "hearthfolk")

	for vd: Dictionary in FALLBACK_VENANTS:
		var nid := int(vd["id"])
		var arms := HeraldryGenerator.generate_arms(world_seed, nid * 43 + 17, String(vd["culture"]), {
			"entity_kind": "tourney_venant",
			"entity_name": String(vd["name"]),
			"banner_shape": "swallowtail",
		})
		var row: Dictionary = vd.duplicate(true)
		row["arms"] = arms
		circuit_notables.append(row)


@warning_ignore("integer_division")
func sync_from_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "invalid_chronicle", "chronicle_bound": false}
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "empty_chronicle_settlements", "chronicle_bound": false}

	if chronicle.has_method(&"get_year"):
		current_year = maxi(current_year, int(chronicle.call(&"get_year")))
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))
		current_day = maxi(1, current_tick / TICKS_PER_DAY)
	if chronicle.has_method(&"state_hash"):
		chronicle_state_hash = String(chronicle.call(&"state_hash"))

	var new_realms: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv in (raw_r as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv
					var rid := int(rd.get("id", 0))
					var rname := String(rd.get("name", "Realm %d" % rid))
					new_realms[rid] = {
						"id": rid,
						"name": rname,
						"leader_name": String(rd.get("leader_name", "Sovereign of %s" % rname)),
						"alive": bool(rd.get("alive", true)),
					}

	var sorted_setls: Array[Dictionary] = []
	for sv in (raw_setls_v as Array):
		if sv is Dictionary:
			sorted_setls.append((sv as Dictionary).duplicate(true))
	sorted_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := 0 if int(a.get("ruined", 0)) > 0 else 1
		var rb := 0 if int(b.get("ruined", 0)) > 0 else 1
		if ra != rb:
			return ra > rb
		var pa := int(a.get("population", a.get("pop", 0)))
		var pb := int(b.get("population", b.get("pop", 0)))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	# Pick up to 6 royal tourney seats across distinct kingdoms when available!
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

	# Re-anchor copper conservation cleanly while preserving any already-registered player slots
	var slot_init_sum := 0
	for sl_id: int in _sorted_int_keys(slots):
		slot_init_sum += int((slots[sl_id] as Dictionary)["initial_coin_cp"])

	realms = new_realms
	venues.clear()
	venue_order.clear()
	next_venue_seq = 1
	marshal_treasury_cp = INITIAL_MARSHAL_TREASURY_CP
	ransom_escrow_cp = INITIAL_RANSOM_ESCROW_CP
	total_initial_coin_cp = slot_init_sum + marshal_treasury_cp + ransom_escrow_cp

	for i in chosen.size():
		var sd: Dictionary = chosen[i]
		var sid := int(sd.get("id", 5101 + i))
		var ow := int(sd.get("owner", 0))
		var sk: String = SEASON_CIRCUIT_ORDER[i % SEASON_CIRCUIT_ORDER.size()]
		var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				cult = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)
		_create_venue_record(i, sd, realms.get(ow, {}), sk, cult)

	# Populate live Chronicle knightly challengers (`venants`) with 100% RoT coats of arms
	circuit_notables.clear()
	if chronicle.has_method(&"get_notables"):
		var raw_n: Variant = chronicle.call(&"get_notables", 24)
		if raw_n is Array:
			var nlist: Array[Dictionary] = []
			for nv in (raw_n as Array):
				if nv is Dictionary:
					nlist.append((nv as Dictionary).duplicate(true))
			nlist.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(a.get("id", 0)) < int(b.get("id", 0))
			)
			for i in mini(8, nlist.size()):
				var nd: Dictionary = nlist[i]
				var nid := int(nd.get("id", 7500 + i))
				var nname := String(nd.get("name", "Sir Challenger %d" % (i + 1))).strip_edges()
				if not nname.begins_with("Sir ") and not nname.begins_with("Lord ") and not nname.begins_with("Dame "):
					nname = "Sir " + nname
				var cult := "imperial" if (i % 2 == 0) else "hearthfolk"
				var arms := HeraldryGenerator.generate_arms(world_seed, nid * 47 + 13, cult, {
					"entity_kind": "tourney_venant",
					"entity_name": nname,
					"banner_shape": "swallowtail",
				})
				var jitter := RealmRng.draw_int_range(world_seed, nid, RealmRng.STREAM_POL_BATTLE, 71, i, -220, 320)
				circuit_notables.append({
					"id": nid,
					"name": nname,
					"realm": int(nd.get("realm", 0)),
					"skill_bp": 5900 + i * 160 + jitter,
					"mount_bp": 6400 + i * 120,
					"armour_bp": 6150 + i * 110,
					"culture": cult,
					"arms": arms,
				})
	if circuit_notables.is_empty():
		for vd: Dictionary in FALLBACK_VENANTS:
			var nid := int(vd["id"])
			var arms := HeraldryGenerator.generate_arms(world_seed, nid * 43 + 17, String(vd["culture"]), {
				"entity_kind": "tourney_venant",
				"entity_name": String(vd["name"]),
				"banner_shape": "swallowtail",
			})
			var row: Dictionary = vd.duplicate(true)
			row["arms"] = arms
			circuit_notables.append(row)

	chronicle_bound = true
	return {
		"ok": true,
		"chronicle_bound": true,
		"chronicle_state_hash": chronicle_state_hash,
		"venue_count": venue_order.size(),
		"realm_count": realms.size(),
		"notable_count": circuit_notables.size(),
		"year": current_year,
		"venue_ids": venue_order.duplicate(),
	}


func _create_venue_record(idx: int, sd: Dictionary, rd: Dictionary, season_kind: String, culture_id: String) -> int:
	var sspec: Dictionary = SEASON_SPECS[season_kind]
	var setl_id := int(sd.get("id", 5101 + idx))
	var setl_name := String(sd.get("name", "Royal Keep %d" % (idx + 1))).strip_edges()
	if setl_name == "":
		setl_name = "Royal Keep %d" % (idx + 1)
	var realm_id := int(sd.get("owner", 0))
	var realm_name := String(rd.get("name", "Crown Realm of Valenmere"))
	var patron := String(sd.get("patron", rd.get("leader_name", "Sovereign of %s" % realm_name))).strip_edges()
	if patron == "":
		patron = "Sovereign of %s" % realm_name

	var seq := next_venue_seq
	next_venue_seq += 1
	var vid := _alloc_id64(VENUE_ID_TAG, setl_id ^ (realm_id * 31 + idx * 17), seq)
	var hspec: Dictionary = sspec["heraldry"]
	var vtitle := "%s of %s" % [String(sspec["label"]), setl_name]
	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 61 + seq * 23, culture_id, {
		"entity_kind": "grand_tournament",
		"entity_name": vtitle,
		"banner_shape": "swallowtail",
		"division": String(hspec["division"]),
		"field_primary": String(hspec["field_primary"]),
		"field_secondary": String(hspec["field_secondary"]),
		"charge": String(hspec["charge"]),
		"charge_tincture": String(hspec["charge_tincture"]),
	})

	var purse := int(sspec["default_purse_cp"])
	total_initial_coin_cp += purse

	venues[vid] = {
		"venue_id": vid,
		"venue_index": idx,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"realm_id": realm_id,
		"realm_name": realm_name,
		"patron_name": patron,
		"culture_id": culture_id,
		"season_kind": season_kind,
		"season_name": String(sspec["season_name"]),
		"title": vtitle,
		"diorama_id": String(sspec["diorama_id"]),
		"arms": arms,
		"purse_cp": purse,
		"roll_of_arms": [],          # Array[Dictionary] of verified entrants
		"barred_slots": [],          # Array[int]
		"disqualified_slots": [],    # Array[int]
		"champion_slot": -1,
		"champion_name": "",
		"champion_score_pts": 0,
		"queen_of_beauty": "Lady Guinevere of %s" % setl_name,
		"joust_passes_run": 0,
		"pas_challenges_held": 0,
		"melee_ransoms_settled": 0,
	}
	venue_order.append(vid)
	return vid


func list_venue_ids() -> Array[int]:
	return venue_order.duplicate()


func get_venue(venue_id: int) -> Dictionary:
	return (venues[venue_id] as Dictionary).duplicate(true) if venues.has(venue_id) else {}


func venue_id_for_season(season_kind: String) -> int:
	var sk := season_kind.strip_edges().to_lower()
	for vid: int in venue_order:
		if String((venues[vid] as Dictionary)["season_kind"]) == sk:
			return vid
	return venue_order[0] if not venue_order.is_empty() else 0


# ==============================================================================
# 2. Per-Slot Knight Lifecycle (Strict 2P Co-op Isolation — ZERO Singletons)
# ==============================================================================

func on_join_slot(slot_id: int, person_id: int, tick: int) -> void:
	current_tick = maxi(current_tick, tick)
	if not slots.has(slot_id):
		register_slot(slot_id, "Sir Slot_%d" % slot_id, "imperial", 3500, person_id)


func on_leave_slot(slot_id: int) -> void:
	if slots.has(slot_id):
		(slots[slot_id] as Dictionary)["active"] = false


func register_slot(
	slot_id: int,
	display_name: String,
	culture_id: String = "imperial",
	start_coin_cp: int = 3500,
	person_id: int = 0,
	arms_override: Dictionary = {}
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	if slots.has(slot_id):
		return {"ok": false, "error": "slot_already_registered"}

	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Sir Knight_%d" % slot_id
	var pid := person_id if person_id > 0 else (94000 + slot_id)
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	var arms: Dictionary
	if not arms_override.is_empty():
		arms = arms_override.duplicate(true)
	else:
		arms = HeraldryGenerator.generate_arms(world_seed, pid * 41 + slot_id * 19 + 7, clean_cult, {
			"entity_kind": "tourney_knight",
			"entity_name": clean_name,
			"banner_shape": "swallowtail",
		})

	var shield_sha := ""
	if bool(HeraldryGenerator.validate_arms(arms).get("rule_of_tincture_ok", false)):
		shield_sha = HeraldryGenerator.image_sha256(HeraldryGenerator.render_shield_image(arms, 64, 76))

	total_initial_coin_cp += start_coin_cp
	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"arms": arms,
		"shield_sha256": shield_sha,
		"enrolled_venues": [],           # Array[int] venue_ids where verified in Roll-of-Arms
		"barred_attempts": 0,
		"disqualified_cheater": false,
		"concealed_sharp_point": false,
		"harness_confiscated": false,
		"destrier_id": 0,
		"armour_piece_id": 0,
		"house_id": 0,
		"cheque_points_total": 0,
		"joust_passes": 0,
		"helm_splinters": 0,
		"breastplate_shivers": 0,
		"clean_attaints": 0,
		"foul_strikes": 0,
		"lances_broken": 0,
		"pas_streak_best": 0,
		"pas_challengers_defeated": 0,
		"melee_captures": 0,
		"ransoms_earned_cp": 0,
		"ransoms_paid_cp": 0,
		"captured_deed_item_ids": [],
		"coronet_item_id": 0,
		"champion_crowns": 0,
		"courtly_favour_bp": 0,
		"entry_fees_paid_cp": 0,
		"fines_paid_cp": 0,
		"prize_winnings_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, start_coin_cp, 15)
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
	return (slots[slot_id] as Dictionary).duplicate(true) if slots.has(slot_id) else {}


func slot_hash(slot_id: int) -> String:
	return RealmRng.hash_variant(get_slot_state(slot_id))


# ==============================================================================
# 3. Authoritative Command Dispatch (`CommandBus` / `GameCommand` / `CommandOps`)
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

	var res: Dictionary
	match op:
		&"tourney_enter_roll_of_arms":
			res = _cmd_enter_roll_of_arms(slot_id, args)
		&"tourney_run_joust_pass":
			res = _cmd_run_joust_pass(slot_id, args)
		&"tourney_hold_pas_darmes":
			res = _cmd_hold_pas_darmes(slot_id, args)
		&"tourney_settle_melee_ransom":
			res = _cmd_settle_melee_ransom(slot_id, args)
		&"tourney_inspect_marshal_court":
			res = _cmd_inspect_marshal_court(slot_id, args)
		_:
			return {"ok": false, "error": "unknown_tournament_op:%s" % String(op)}

	if bool(res.get("ok", false)):
		var sl: Dictionary = slots[slot_id]
		sl["command_seq"] = int(sl["command_seq"]) + 1
	return res


# ==============================================================================
# 4. Command 1: King-of-Arms Helm & Shield Inspection (`tourney_enter_roll_of_arms`)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_enter_roll_of_arms(slot_id: int, args: Dictionary) -> Dictionary:
	var vid := int(args["venue_id"])
	if not venues.has(vid):
		return {"ok": false, "error": "unknown_venue_id"}
	var sk := String(args["season_kind"]).strip_edges().to_lower()
	if not SEASON_SPECS.has(sk):
		return {"ok": false, "error": "unknown_season_kind:%s" % sk}
	var lance_mode := String(args["lance_mode"]).strip_edges().to_lower()
	if not (lance_mode in VALID_LANCE_MODES):
		return {"ok": false, "error": "unknown_lance_mode:%s" % lance_mode}

	var ven: Dictionary = venues[vid]
	var sl: Dictionary = slots[slot_id]

	if bool(sl["disqualified_cheater"]):
		return {"ok": false, "error": "knight_disqualified_by_marshal"}

	var candidate_arms: Dictionary = (args["arms_override"] as Dictionary).duplicate(true) if (args.get("arms_override") is Dictionary and not (args["arms_override"] as Dictionary).is_empty()) else (sl["arms"] as Dictionary).duplicate(true)

	# 1. King-of-Arms Verification: 100% Rule-of-Tincture via HeraldryGenerator!
	var val := HeraldryGenerator.validate_arms(candidate_arms)
	var arms_valid := bool(val.get("rule_of_tincture_ok", false)) and not bool(candidate_arms.get("inverted", false)) and not bool(candidate_arms.get("defaced", false)) and not bool(candidate_arms.get("counterfeit", false))

	# 2. Live ChivalricOrderSim Oathbreaker / Excommunication Check!
	var is_oathbreaker := false
	var chiv_rank := "KNIGHT_ERRANT"
	var chiv_honor_bp := 5500
	if chivalry_sim != null and chivalry_sim.has_slot(slot_id):
		var cs := chivalry_sim.get_slot_state(slot_id)
		is_oathbreaker = bool(cs.get("oathbreaker", false)) or bool(cs.get("escutcheon_inverted", false)) or String(cs.get("rank", "")) == ChivalricOrderSim.RANK_DEGRADED
		chiv_rank = String(cs.get("rank", chiv_rank))
		chiv_honor_bp = int(cs.get("honor_bp", chiv_honor_bp))

	if not arms_valid or is_oathbreaker:
		var reason := "excommunicated_oathbreaker" if is_oathbreaker else "counterfeit_or_rot_invalid_arms"
		sl["barred_attempts"] = int(sl["barred_attempts"]) + 1
		var barred_arr: Array = ven["barred_slots"]
		if not (slot_id in barred_arr):
			barred_arr.append(slot_id)
		var bar_rec := {
			"seq": barred_arms_log.size() + 1,
			"slot_id": slot_id,
			"venue_id": vid,
			"knight_name": String(sl["display_name"]),
			"reason": reason,
			"rot_violations": (val.get("violations", []) as Array).duplicate(),
			"chivalry_oathbreaker": is_oathbreaker,
			"tick": current_tick,
		}
		barred_arms_log.append(bar_rec)
		_emit_notice_event(slot_id, "Expulsion", int(ven["settlement_id"]),
			"ARMS BARRED BY KING-OF-ARMS! %s refused entry to %s (%s)." % [
				String(sl["display_name"]), String(ven["title"]), reason
			], true)
		_log_cmd(slot_id, &"tourney_enter_roll_of_arms", vid, "BARRED:%s" % reason)
		return {
			"ok": false,
			"error": "arms_barred_by_herald",
			"event_code": "arms_barred_by_herald",
			"reason": reason,
			"rot_violations": val.get("violations", []),
			"chivalry_oathbreaker": is_oathbreaker,
		}

	if int(sl["coin_cp"]) < ENTRY_FEE_CP:
		return {"ok": false, "error": "insufficient_entry_fee_cp", "required_cp": ENTRY_FEE_CP}

	# Bind optional live Stables destrier, RoyalArmoury plate & NobleDynasty house!
	var destrier_id := int(args.get("destrier_id", int(sl["destrier_id"])))
	if destrier_id == 0 and stables_sim != null and stables_sim.has_slot(slot_id):
		for comp: Dictionary in stables_sim.list_companions_for_slot(slot_id):
			if String(comp.get("category", "")) == "equine":
				destrier_id = int(comp["companion_id"])
				if String(comp.get("species", "")) == "destrier":
					break
	var piece_id := int(args.get("armour_piece_id", int(sl["armour_piece_id"])))
	if piece_id == 0 and armoury_sim != null and armoury_sim.is_slot_active(slot_id):
		for pid_k: int in _sorted_int_keys(armoury_sim.pieces):
			var p: Dictionary = armoury_sim.pieces[pid_k]
			if int(p.get("owner_slot", -1)) == slot_id and not bool(p.get("cracked", false)):
				piece_id = pid_k
				if String(p.get("proof_status", "")) == "proof_mark_stamped":
					break
	var house_id := int(args.get("house_id", int(sl["house_id"])))
	if house_id == 0 and dynasty_sim != null and dynasty_sim.is_slot_active(slot_id):
		var dst := dynasty_sim.get_slot_state(slot_id)
		var oh: Array = dst.get("owned_house_ids", [])
		if not oh.is_empty():
			house_id = int(oh[0])

	# Transfer exact entry fee into venue purse (0 cp drift!)
	sl["coin_cp"] = int(sl["coin_cp"]) - ENTRY_FEE_CP
	sl["entry_fees_paid_cp"] = int(sl["entry_fees_paid_cp"]) + ENTRY_FEE_CP
	ven["purse_cp"] = int(ven["purse_cp"]) + ENTRY_FEE_CP
	sl["arms"] = candidate_arms
	sl["destrier_id"] = destrier_id
	sl["armour_piece_id"] = piece_id
	sl["house_id"] = house_id

	var shield_sha := HeraldryGenerator.image_sha256(HeraldryGenerator.render_shield_image(candidate_arms, 64, 76))
	sl["shield_sha256"] = shield_sha

	# Flag concealed illegal sharpened war-point if knight attempts to smuggle one into a Plaisance!
	var smuggled_sharp := (lance_mode == "illegal_sharp_point") or bool(args.get("cheat_sharp_point", false))
	if smuggled_sharp:
		sl["concealed_sharp_point"] = true

	var enr: Array = sl["enrolled_venues"]
	if not (vid in enr):
		enr.append(vid)

	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var entry_id := _alloc_id64(ENTRY_ID_TAG, vid ^ (slot_id * 37 + next_entry_seq), next_entry_seq)
	next_entry_seq += 1
	var entry_rec := {
		"entry_id": entry_id,
		"slot_id": slot_id,
		"venue_id": vid,
		"season_kind": sk,
		"knight_name": String(sl["display_name"]),
		"blazon": String(candidate_arms.get("blazon", HeraldryGenerator.format_blazon(candidate_arms))),
		"shield_sha256": shield_sha,
		"rule_of_tincture_ok": true,
		"chivalry_rank": chiv_rank,
		"chivalry_honor_bp": chiv_honor_bp,
		"destrier_id": destrier_id,
		"armour_piece_id": piece_id,
		"house_id": house_id,
		"declared_lance_mode": "peace_blunted" if smuggled_sharp else lance_mode,
		"concealed_sharp_point": smuggled_sharp,
		"entry_fee_cp": ENTRY_FEE_CP,
		"day": current_day,
	}
	(ven["roll_of_arms"] as Array).append(entry_rec)
	roll_of_arms_log.append(entry_rec.duplicate(true))

	_emit_notice_event(slot_id, "event.Duel", int(ven["settlement_id"]),
		"KING-OF-ARMS ROLL INSCRIBED! %s (%s) verified 100%% Rule-of-Tincture for %s." % [
			String(sl["display_name"]), String(entry_rec["blazon"]), String(ven["title"])
		], true)

	_log_cmd(slot_id, &"tourney_enter_roll_of_arms", vid, "INSCRIBED entry=0x%s sharp=%s" % [RealmRng.to_hex64(entry_id).left(8), str(smuggled_sharp)])
	return {
		"ok": true,
		"event_code": "roll_of_arms_inscribed",
		"entry_id": entry_id,
		"venue_id": vid,
		"rule_of_tincture_ok": true,
		"shield_sha256": shield_sha,
		"blazon": String(entry_rec["blazon"]),
		"destrier_id": destrier_id,
		"armour_piece_id": piece_id,
		"house_id": house_id,
		"concealed_sharp_point": smuggled_sharp,
		"entry_fee_cp": ENTRY_FEE_CP,
	}


# ==============================================================================
# 5. Command 2: Joust a Plaisance — Cheque-of-Arms Tilt (`tourney_run_joust_pass`)
# ==============================================================================

## Reads live StablesFalconrySim destrier telemetry (pure integer bp!).
func _inspect_destrier_coupling(slot_id: int, requested_id: int) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var cid := requested_id if requested_id != 0 else int(sl["destrier_id"])
	if stables_sim != null and cid != 0 and stables_sim.companions.has(cid):
		var c: Dictionary = stables_sim.get_companion(cid)
		if int(c.get("owner_slot", -1)) == slot_id and String(c.get("category", "")) == "equine":
			var tr: Dictionary = c.get("traits", {})
			var spd := int(tr.get("speed_bp", 6800))
			var sta := int(tr.get("stamina_bp", 7200))
			var crg := int(tr.get("courage_bp", 7400))
			var shod := int(c.get("shod_quality_bp", 6500))
			var bond := int(c.get("bond_bp", 2500))
			var barded := String(c.get("barding_tier", "none")) == "masterwork_steel_caparison"
			var lame := bool(c.get("lame", false)) or String(c.get("ailment", "")) != ""
			var charge_bp := (spd * 35 + sta * 30 + crg * 35) / 100 + (bond / 10) + (650 if barded else 0) + (250 if shod >= 9000 else 0)
			if lame:
				charge_bp = maxi(1800, charge_bp - 3400)
			return {
				"live_stables": true,
				"companion_id": cid,
				"steed_name": String(c.get("name", "Destrier")),
				"species": String(c.get("species", "destrier")),
				"charge_power_bp": clampi(charge_bp, 1800, 11500),
				"stamina_bp": sta,
				"barded": barded,
				"lame": lame,
			}
	return {
		"live_stables": false,
		"companion_id": cid,
		"steed_name": "House Destrier",
		"species": "destrier",
		"charge_power_bp": 6600,
		"stamina_bp": 6800,
		"barded": false,
		"lame": false,
	}


## Reads live RoyalArmourySim proofed plate + runs live M9ArmourMaterials coronel vs sharp lance test!
@warning_ignore("integer_division")
func _inspect_armour_and_lance_coupling(slot_id: int, requested_piece_id: int, lance_mode: String, target_zone: String) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var pid := requested_piece_id if requested_piece_id != 0 else int(sl["armour_piece_id"])
	var live_armoury := false
	var proof_stamped := false
	var armour_tier := "munitions_iron"
	var hrc_bp := 3200
	var flute_j_bp := 0
	var con_id := "con.plate"
	var mat_id := "iron"
	var m9_cond := 0.90

	if armoury_sim != null and pid != 0 and armoury_sim.pieces.has(pid):
		var p: Dictionary = armoury_sim.get_piece(pid)
		if int(p.get("owner_slot", -1)) == slot_id:
			live_armoury = true
			proof_stamped = String(p.get("proof_status", "")) == "proof_mark_stamped"
			armour_tier = String(p.get("armour_tier", "fluted_gothic_steel"))
			hrc_bp = int(p.get("hrc_bp", 5000))
			flute_j_bp = int(p.get("flute_deflect_j_bp", 2000))
			con_id = String(p.get("m9_construction", "con.plate"))
			var bgrade := String(p.get("billet_grade", "crucible_steel"))
			mat_id = "steel" if bgrade == "crucible_steel" else ("iron" if bgrade == "bloom_iron" else "bog_iron")
			m9_cond = 0.30 if bool(p.get("cracked", false)) else (1.0 if proof_stamped else 0.85)

	var am: M9ArmourMaterials = armour_sim if armour_sim != null else M9ArmourMaterials.new()
	if not am.has_slot(DUMMY_M9_DEFENDER_SLOT):
		am.register_slot(DUMMY_M9_DEFENDER_SLOT)
	var m9_zone := "head" if target_zone == "helm_crest" else "torso"
	am.equip_piece(DUMMY_M9_DEFENDER_SLOT, m9_zone, con_id, mat_id, {"coverage": 0.96, "condition": m9_cond})

	var is_sharp := (lance_mode == "war_sharp" or lance_mode == "illegal_sharp_point")
	# Blunted 3-pronged coronel disperses force into blunt shock (low AP 0.10); sharp steel point pierces plate (AP 0.58)!
	var raw_dmg := {"pierce": 46.0, "crush": 14.0} if is_sharp else {"pierce": 10.0, "crush": 34.0}
	var ap_val := 0.58 if is_sharp else 0.10
	var m9_res := am.mitigate_physical(DUMMY_M9_DEFENDER_SLOT, m9_zone, raw_dmg, ap_val, true)
	var final_dmg_bp := int(round(float(m9_res.get("final_damage", 16.0)) * 100.0))
	var mitigated_bp := int(round(float(m9_res.get("mitigated", 24.0)) * 100.0))
	var dents := int(m9_res.get("dents_added", 0))

	var protection_bp := 5800 + (1800 if proof_stamped else 0) + (flute_j_bp / 3) + (hrc_bp / 4)
	if is_sharp:
		protection_bp = maxi(2600, protection_bp - 1600)

	return {
		"live_armoury": live_armoury,
		"live_m9_armour": armour_sim != null,
		"piece_id": pid,
		"armour_tier": armour_tier,
		"proof_mark_stamped": proof_stamped,
		"hrc_bp": hrc_bp,
		"protection_bp": clampi(protection_bp, 2400, 11200),
		"m9_final_damage_bp": final_dmg_bp,
		"m9_mitigated_bp": mitigated_bp,
		"m9_dents_added": dents,
		"lance_is_sharp": is_sharp,
		"lance_ap_bp": int(round(ap_val * 10000.0)),
	}


## Reads live WeatherClimateSim rain/storm footing conditions (firm turf vs muddy rain lists!).
@warning_ignore("integer_division")
func _inspect_weather_footing() -> Dictionary:
	if weather_sim == null:
		return {
			"live_weather": false,
			"weather_state": "clear",
			"precipitation_bps": 0,
			"wind_speed_dkts": 60,
			"turf_state": "firm_summer_turf",
			"mud_slip_penalty_bp": 0,
		}
	var snap := weather_sim.get_snapshot()
	var wst := String(snap.get("weather_state", "clear"))
	var precip := int(snap.get("precipitation_bps", 0))
	var wind := int(snap.get("wind_speed_dkts", 60))
	var mud_pen := 0
	var turf := "firm_summer_turf"
	if wst == "storm" or wst == "blizzard":
		mud_pen = 2600 + mini(600, precip / 20)
		turf = "waterlogged_storm_mud"
	elif wst == "rain" or wst == "snow" or precip >= 4000:
		mud_pen = 1950 + mini(500, precip / 25)
		turf = "muddy_rain_lists"
	elif wst == "fog" or precip >= 1000:
		mud_pen = 450
		turf = "damp_turf"
	return {
		"live_weather": true,
		"weather_state": wst,
		"precipitation_bps": precip,
		"wind_speed_dkts": wind,
		"turf_state": turf,
		"mud_slip_penalty_bp": mud_pen,
	}


@warning_ignore("integer_division")
func _cmd_run_joust_pass(slot_id: int, args: Dictionary) -> Dictionary:
	var vid := int(args["venue_id"])
	if not venues.has(vid):
		return {"ok": false, "error": "unknown_venue_id"}
	var aim_zone := String(args["aim_zone"]).strip_edges().to_lower()
	if not (aim_zone in VALID_AIM_ZONES):
		return {"ok": false, "error": "unknown_aim_zone:%s" % aim_zone}
	var lance_mode := String(args["lance_mode"]).strip_edges().to_lower()
	if not (lance_mode in VALID_LANCE_MODES):
		return {"ok": false, "error": "unknown_lance_mode:%s" % lance_mode}

	var ven: Dictionary = venues[vid]
	var sl: Dictionary = slots[slot_id]
	if bool(sl["disqualified_cheater"]):
		return {"ok": false, "error": "knight_disqualified_by_marshal"}
	if not (vid in (sl["enrolled_venues"] as Array)):
		return {"ok": false, "error": "not_enrolled_in_roll_of_arms"}

	var is_illegal_sharp := (lance_mode == "illegal_sharp_point") or bool(args.get("cheat_sharp_point", false))
	if is_illegal_sharp:
		sl["concealed_sharp_point"] = true

	var steed := _inspect_destrier_coupling(slot_id, int(args.get("destrier_id", 0)))
	var armour := _inspect_armour_and_lance_coupling(slot_id, int(args.get("armour_piece_id", 0)), lance_mode, aim_zone)
	var footing := _inspect_weather_footing()

	var chiv_bonus_bp := 0
	if chivalry_sim != null and chivalry_sim.has_slot(slot_id):
		chiv_bonus_bp = clampi(chivalry_sim.effective_combat_bonus_bp(slot_id) / 3, -800, 1200)

	var pass_seq := next_joust_seq
	next_joust_seq += 1
	var joust_id := _alloc_id64(JOUST_ID_TAG, vid ^ (slot_id * 53 + pass_seq), pass_seq)
	var roll_jitter := RealmRng.draw_int_range(world_seed, joust_id, RealmRng.STREAM_POL_BATTLE, pass_seq, slot_id, -320, 360)

	var charge_score_bp := int(steed["charge_power_bp"]) + (int(armour["protection_bp"]) / 4) + chiv_bonus_bp - int(footing["mud_slip_penalty_bp"]) + roll_jitter
	var points_delta := 0
	var cheque_outcome := "glancing_miss"
	var lance_shattered := false
	var foul_fine_cp := 0

	if aim_zone == "low_saddle_foul":
		# Deliberate / reckless foul strike on opponent's horse or tilt barrier -> -3 Cheques of Arms!
		points_delta = PTS_FOUL_HORSE_OR_BARRIER
		cheque_outcome = "foul_horse_or_barrier"
		sl["foul_strikes"] = int(sl["foul_strikes"]) + 1
		foul_fine_cp = mini(FOUL_STRIKE_FINE_CP, int(sl["coin_cp"]))
		sl["coin_cp"] = int(sl["coin_cp"]) - foul_fine_cp
		sl["fines_paid_cp"] = int(sl["fines_paid_cp"]) + foul_fine_cp
		marshal_treasury_cp += foul_fine_cp
	elif aim_zone == "helm_crest":
		if charge_score_bp >= 8400:
			points_delta = PTS_HELM_SPLINTER
			cheque_outcome = "helm_splinter"
			lance_shattered = true
			sl["helm_splinters"] = int(sl["helm_splinters"]) + 1
		elif charge_score_bp >= 6800:
			points_delta = PTS_CLEAN_ATTAINT
			cheque_outcome = "clean_attaint"
			sl["clean_attaints"] = int(sl["clean_attaints"]) + 1
		else:
			points_delta = PTS_GLANCING_MISS
			cheque_outcome = "mud_slip_miss" if int(footing["mud_slip_penalty_bp"]) > 0 else "glancing_miss"
	elif aim_zone == "breastplate":
		if charge_score_bp >= 7700:
			points_delta = PTS_BREASTPLATE_SHIVER
			cheque_outcome = "breastplate_shiver"
			lance_shattered = true
			sl["breastplate_shivers"] = int(sl["breastplate_shivers"]) + 1
		elif charge_score_bp >= 6300:
			points_delta = PTS_CLEAN_ATTAINT
			cheque_outcome = "clean_attaint"
			sl["clean_attaints"] = int(sl["clean_attaints"]) + 1
		else:
			points_delta = PTS_GLANCING_MISS
			cheque_outcome = "mud_slip_miss" if int(footing["mud_slip_penalty_bp"]) > 0 else "glancing_miss"
	else:
		if charge_score_bp >= 6100:
			points_delta = PTS_CLEAN_ATTAINT
			cheque_outcome = "clean_attaint"
			sl["clean_attaints"] = int(sl["clean_attaints"]) + 1
		else:
			points_delta = PTS_GLANCING_MISS
			cheque_outcome = "mud_slip_miss" if int(footing["mud_slip_penalty_bp"]) > 0 else "glancing_miss"

	sl["joust_passes"] = int(sl["joust_passes"]) + 1
	sl["cheque_points_total"] = int(sl["cheque_points_total"]) + points_delta
	if lance_shattered:
		sl["lances_broken"] = int(sl["lances_broken"]) + 1
	ven["joust_passes_run"] = int(ven["joust_passes_run"]) + 1

	current_tick += 30
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var jrec := {
		"joust_id": joust_id,
		"slot_id": slot_id,
		"venue_id": vid,
		"aim_zone": aim_zone,
		"lance_mode": lance_mode,
		"cheque_outcome": cheque_outcome,
		"points_delta": points_delta,
		"cheque_points_total": int(sl["cheque_points_total"]),
		"lance_shattered": lance_shattered,
		"charge_score_bp": charge_score_bp,
		"steed_name": String(steed["steed_name"]),
		"live_stables": bool(steed["live_stables"]),
		"live_armoury": bool(armour["live_armoury"]),
		"proof_mark_stamped": bool(armour["proof_mark_stamped"]),
		"m9_final_damage_bp": int(armour["m9_final_damage_bp"]),
		"m9_mitigated_bp": int(armour["m9_mitigated_bp"]),
		"m9_dents_added": int(armour["m9_dents_added"]),
		"weather_state": String(footing["weather_state"]),
		"turf_state": String(footing["turf_state"]),
		"mud_slip_penalty_bp": int(footing["mud_slip_penalty_bp"]),
		"foul_fine_cp": foul_fine_cp,
		"concealed_sharp_point": is_illegal_sharp,
		"day": current_day,
	}
	joust_log.append(jrec)

	_log_cmd(slot_id, &"tourney_run_joust_pass", vid, "outcome=%s pts=%+d mud=%d" % [cheque_outcome, points_delta, int(footing["mud_slip_penalty_bp"])])
	return {
		"ok": true,
		"joust_id": joust_id,
		"cheque_outcome": cheque_outcome,
		"points_delta": points_delta,
		"cheque_points_total": int(sl["cheque_points_total"]),
		"lance_shattered": lance_shattered,
		"charge_score_bp": charge_score_bp,
		"steed": steed,
		"armour": armour,
		"footing": footing,
		"foul_fine_cp": foul_fine_cp,
		"concealed_sharp_point": is_illegal_sharp,
	}


# ==============================================================================
# 6. Command 3: Pas d'Armes Bridge Challenge (`tourney_hold_pas_darmes`)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_hold_pas_darmes(slot_id: int, args: Dictionary) -> Dictionary:
	var vid := int(args["venue_id"])
	if not venues.has(vid):
		return {"ok": false, "error": "unknown_venue_id"}
	var shield_choice := String(args["shield_choice"]).strip_edges().to_lower()
	if not (shield_choice in VALID_SHIELD_CHOICES):
		return {"ok": false, "error": "unknown_shield_choice:%s" % shield_choice}
	var challenger_count := clampi(int(args["challenger_count"]), 1, 5)

	var ven: Dictionary = venues[vid]
	var sl: Dictionary = slots[slot_id]
	if bool(sl["disqualified_cheater"]):
		return {"ok": false, "error": "knight_disqualified_by_marshal"}
	if not (vid in (sl["enrolled_venues"] as Array)):
		return {"ok": false, "error": "not_enrolled_in_roll_of_arms"}

	var steed := _inspect_destrier_coupling(slot_id, int(args.get("destrier_id", 0)))
	var armour := _inspect_armour_and_lance_coupling(slot_id, int(args.get("armour_piece_id", 0)), shield_choice, "breastplate")
	var footing := _inspect_weather_footing()

	var chiv_bp := 0
	if chivalry_sim != null and chivalry_sim.has_slot(slot_id):
		chiv_bp = clampi(chivalry_sim.effective_combat_bonus_bp(slot_id) / 2, -900, 1400)

	var pas_seq := next_pas_seq
	next_pas_seq += 1
	var pas_id := _alloc_id64(PAS_ID_TAG, vid ^ (slot_id * 71 + pas_seq), pas_seq)

	var bouts: Array[Dictionary] = []
	var streak := 0
	var unbroken := true
	var tenant_base_bp := (int(steed["charge_power_bp"]) * 45 + int(armour["protection_bp"]) * 45) / 100 + chiv_bp + (350 if shield_choice == "war_sharp" else 200) - (int(footing["mud_slip_penalty_bp"]) / 2)

	for bi in range(challenger_count):
		var venant: Dictionary = circuit_notables[bi % circuit_notables.size()]
		var fatigue_bp := bi * 210
		var bout_roll := RealmRng.draw_int_range(world_seed, pas_id, RealmRng.STREAM_POL_BATTLE, bi + 1, slot_id, -240, 320)
		var tenant_score := tenant_base_bp - fatigue_bp + bout_roll
		var venant_score := (int(venant["skill_bp"]) * 40 + int(venant["mount_bp"]) * 30 + int(venant["armour_bp"]) * 30) / 100
		var won := tenant_score >= venant_score
		bouts.append({
			"bout_index": bi + 1,
			"venant_id": int(venant["id"]),
			"venant_name": String(venant["name"]),
			"shield_touched": shield_choice,
			"tenant_score_bp": tenant_score,
			"venant_score_bp": venant_score,
			"tenant_won": won,
		})
		if won:
			streak += 1
		else:
			unbroken = false
			break

	sl["pas_challengers_defeated"] = int(sl["pas_challengers_defeated"]) + streak
	sl["pas_streak_best"] = maxi(int(sl["pas_streak_best"]), streak)
	sl["cheque_points_total"] = int(sl["cheque_points_total"]) + streak * 2
	ven["pas_challenges_held"] = int(ven["pas_challenges_held"]) + 1

	current_tick += 45 * maxi(1, bouts.size())
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var bridge_held := unbroken and streak == challenger_count
	var pas_rec := {
		"pas_id": pas_id,
		"slot_id": slot_id,
		"venue_id": vid,
		"shield_choice": shield_choice,
		"challenger_count": challenger_count,
		"challengers_defeated": streak,
		"bridge_held": bridge_held,
		"m9_final_damage_bp": int(armour["m9_final_damage_bp"]),
		"bouts": bouts,
		"day": current_day,
	}
	pas_darmes_log.append(pas_rec)

	if bridge_held:
		_emit_notice_event(slot_id, "event.Duel", int(ven["settlement_id"]),
			"PAS D'ARMES BRIDGE HELD! %s defended the Tree of Shields (%s) against %d/%d venants at %s!" % [
				String(sl["display_name"]), shield_choice, streak, challenger_count, String(ven["settlement_name"])
			], true)
		_emit_notice_event(slot_id, "event.ContestWon", int(ven["settlement_id"]),
			"PAS D'ARMES BRIDGE HELD! %s held the Tree of Shields at %s." % [String(sl["display_name"]), String(ven["settlement_name"])], true)

	_log_cmd(slot_id, &"tourney_hold_pas_darmes", vid, "shield=%s defeated=%d/%d held=%s" % [shield_choice, streak, challenger_count, str(bridge_held)])
	return {
		"ok": true,
		"event_code": "pas_darmes_bridge_held" if bridge_held else "pas_darmes_unhorsed",
		"pas_id": pas_id,
		"shield_choice": shield_choice,
		"challengers_defeated": streak,
		"challenger_count": challenger_count,
		"bridge_held": bridge_held,
		"bouts": bouts,
		"armour": armour,
		"steed": steed,
	}


# ==============================================================================
# 7. Command 4: Grand Mounted Melee Bohurt & Ransom-of-Arms (`tourney_settle_melee_ransom`)
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_settle_melee_ransom(slot_id: int, args: Dictionary) -> Dictionary:
	var vid := int(args["venue_id"])
	if not venues.has(vid):
		return {"ok": false, "error": "unknown_venue_id"}
	var team_side := String(args["team_side"]).strip_edges().to_lower()
	if not (team_side in VALID_TEAM_SIDES):
		return {"ok": false, "error": "unknown_team_side:%s" % team_side}
	var ransom_mode := String(args["ransom_resolution"]).strip_edges().to_lower()
	if not (ransom_mode in VALID_RANSOM_MODES):
		return {"ok": false, "error": "unknown_ransom_resolution:%s" % ransom_mode}

	var ven: Dictionary = venues[vid]
	var sl: Dictionary = slots[slot_id]
	if bool(sl["disqualified_cheater"]):
		return {"ok": false, "error": "knight_disqualified_by_marshal"}
	if not (vid in (sl["enrolled_venues"] as Array)):
		return {"ok": false, "error": "not_enrolled_in_roll_of_arms"}

	var melee_seq := next_melee_seq
	next_melee_seq += 1
	var melee_id := _alloc_id64(MELEE_ID_TAG, vid ^ (slot_id * 89 + melee_seq), melee_seq)

	var captive_slot := int(args.get("target_slot", -1))
	var captive_name := ""
	var captive_arms: Dictionary = {}
	var is_pvp_slot_captive := (captive_slot >= 0 and captive_slot != slot_id and is_slot_active(captive_slot))

	if is_pvp_slot_captive:
		var csl: Dictionary = slots[captive_slot]
		captive_name = String(csl["display_name"])
		captive_arms = (csl["arms"] as Dictionary).duplicate(true)
	else:
		var rival: Dictionary = circuit_notables[(melee_seq - 1) % circuit_notables.size()]
		captive_name = String(rival["name"])
		captive_arms = (rival["arms"] as Dictionary).duplicate(true)

	var ransom_cp := clampi(int(args.get("ransom_cp", BASE_RANSOM_CP)), 150, 1200)
	var coin_transferred_cp := 0
	var deed_item_id := 0
	var resolution_code := ""

	if ransom_mode == "redeem_coin":
		# Exact $i64 copper redemption (0 cp drift!)
		if is_pvp_slot_captive:
			var csl: Dictionary = slots[captive_slot]
			coin_transferred_cp = mini(ransom_cp, int(csl["coin_cp"]))
			csl["coin_cp"] = int(csl["coin_cp"]) - coin_transferred_cp
			csl["ransoms_paid_cp"] = int(csl["ransoms_paid_cp"]) + coin_transferred_cp
		else:
			coin_transferred_cp = mini(ransom_cp, ransom_escrow_cp)
			ransom_escrow_cp -= coin_transferred_cp
		sl["coin_cp"] = int(sl["coin_cp"]) + coin_transferred_cp
		sl["ransoms_earned_cp"] = int(sl["ransoms_earned_cp"]) + coin_transferred_cp
		resolution_code = "ransom_redeemed_in_coin"
	else:
		# Forfeit warhorse & plate harness -> mint promoted $i64 ItemLedger Captured Tourney Harness Deed!
		var blz := String(captive_arms.get("blazon", "Unknown Arms"))
		deed_item_id = _mint_tourney_item(
			slot_id,
			ven,
			"tourney.captured_harness_deed",
			"Captured Tourney Harness Deed of %s" % captive_name,
			"ferrous.steel",
			["tournament", "ransom_of_arms", "captured_harness_deed", team_side],
			"Forfeited warhorse & fluted plate harness of %s (%s), valued at %d cp under the Law of Arms at %s." % [
				captive_name, blz, ransom_cp, String(ven["title"])
			],
			float(ransom_cp),
			18.5
		)
		(sl["captured_deed_item_ids"] as Array).append(deed_item_id)
		resolution_code = "ransom_forfeited_harness_deed"

	sl["melee_captures"] = int(sl["melee_captures"]) + 1
	sl["cheque_points_total"] = int(sl["cheque_points_total"]) + 3
	ven["melee_ransoms_settled"] = int(ven["melee_ransoms_settled"]) + 1

	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var mrec := {
		"melee_id": melee_id,
		"slot_id": slot_id,
		"venue_id": vid,
		"team_side": team_side,
		"captive_name": captive_name,
		"captive_slot": captive_slot if is_pvp_slot_captive else -1,
		"ransom_resolution": ransom_mode,
		"resolution_code": resolution_code,
		"assessed_ransom_cp": ransom_cp,
		"coin_transferred_cp": coin_transferred_cp,
		"deed_item_id": deed_item_id,
		"day": current_day,
	}
	melee_ransom_log.append(mrec)

	_emit_notice_event(slot_id, "event.DebtCollected", int(ven["settlement_id"]),
		"MELEE BOHURT RANSOM-OF-ARMS! %s captured %s (%s -> %s)." % [
			String(sl["display_name"]),
			captive_name,
			"%d cp redeemed" % coin_transferred_cp if ransom_mode == "redeem_coin" else "Harness Deed 0x%s forfeited" % RealmRng.to_hex64(deed_item_id).left(8),
			team_side
		], true)

	_log_cmd(slot_id, &"tourney_settle_melee_ransom", vid, "mode=%s cp=%d deed=0x%s" % [ransom_mode, coin_transferred_cp, RealmRng.to_hex64(deed_item_id).left(8)])
	return {
		"ok": true,
		"event_code": resolution_code,
		"melee_id": melee_id,
		"team_side": team_side,
		"captive_name": captive_name,
		"assessed_ransom_cp": ransom_cp,
		"coin_transferred_cp": coin_transferred_cp,
		"deed_item_id": deed_item_id,
	}


# ==============================================================================
# 8. Command 5: Marshal's Court Inspection, Felony Prosecution & Champion Crowning
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_inspect_marshal_court(slot_id: int, args: Dictionary) -> Dictionary:
	var vid := int(args["venue_id"])
	if not venues.has(vid):
		return {"ok": false, "error": "unknown_venue_id"}
	var target_slot := int(args["target_slot"])
	if not is_slot_active(target_slot):
		return {"ok": false, "error": "invalid_target_slot"}
	var action := String(args["inspection_action"]).strip_edges().to_lower()
	if not (action in VALID_MARSHAL_ACTIONS):
		return {"ok": false, "error": "unknown_marshal_action:%s" % action}

	var ven: Dictionary = venues[vid]
	var tgt: Dictionary = slots[target_slot]

	# Action A: Crown Tournament Champion + Queen-of-Love-and-Beauty Favour!
	if action == "crown_champion":
		if bool(tgt["disqualified_cheater"]) or bool(tgt["concealed_sharp_point"]):
			return {"ok": false, "error": "cannot_crown_disqualified_or_armed_cheater"}
		if not (vid in (tgt["enrolled_venues"] as Array)):
			return {"ok": false, "error": "target_not_enrolled_in_venue"}

		var award_cp := mini(CHAMPION_PURSE_AWARD_CP, int(ven["purse_cp"]))
		ven["purse_cp"] = int(ven["purse_cp"]) - award_cp
		tgt["coin_cp"] = int(tgt["coin_cp"]) + award_cp
		tgt["prize_winnings_cp"] = int(tgt["prize_winnings_cp"]) + award_cp
		tgt["champion_crowns"] = int(tgt["champion_crowns"]) + 1
		tgt["courtly_favour_bp"] = mini(BPS_SCALE, int(tgt["courtly_favour_bp"]) + 2800)

		ven["champion_slot"] = target_slot
		ven["champion_name"] = String(tgt["display_name"])
		ven["champion_score_pts"] = int(tgt["cheque_points_total"])

		# Mint promoted $i64 ItemLedger Golden Coronet & Tourney Banner Trophy!
		var coronet_id := _mint_tourney_item(
			target_slot,
			ven,
			"tourney.golden_coronet_banner",
			"Golden Coronet & Tourney Banner of %s" % String(ven["settlement_name"]),
			"precious.gold",
			["tournament", "champion_trophy", "queen_of_beauty_favour", String(ven["season_kind"])],
			"Awarded by %s (%s) to Tournament Champion %s with %d Cheque-of-Arms points." % [
				String(ven["queen_of_beauty"]), String(ven["patron_name"]), String(tgt["display_name"]), int(tgt["cheque_points_total"])
			],
			850.0,
			1.4
		)
		tgt["coronet_item_id"] = coronet_id

		# Boost live ChivalricOrderSim renown (+2200 bp)!
		var chiv_before := 0
		var chiv_after := 0
		var chiv_coupled := false
		if chivalry_sim != null and chivalry_sim.has_slot(target_slot):
			var cs: Dictionary = chivalry_sim.slots[target_slot]
			chiv_before = int(cs["honor_bp"])
			chiv_after = mini(ChivalricOrderSim.MAX_HONOR_BP, chiv_before + CHAMPION_CHIVALRY_RENOWN_BP)
			cs["honor_bp"] = chiv_after
			chiv_coupled = true

		# Boost live NobleDynastySim House Prestige & Courtly Patronage Favour!
		var dyn_before := 0
		var dyn_after := 0
		var dyn_coupled := false
		var house_id := int(args.get("house_id", int(tgt["house_id"])))
		if dynasty_sim != null:
			if house_id == 0 and dynasty_sim.is_slot_active(target_slot):
				var oh: Array = dynasty_sim.get_slot_state(target_slot).get("owned_house_ids", [])
				if not oh.is_empty():
					house_id = int(oh[0])
			if house_id != 0 and dynasty_sim.houses.has(house_id):
				var hd: Dictionary = dynasty_sim.houses[house_id]
				dyn_before = int(hd["prestige_bp"])
				dyn_after = mini(NobleDynastySim.BPS_SCALE, dyn_before + CHAMPION_DYNASTY_PRESTIGE_BP)
				hd["prestige_bp"] = dyn_after
				hd["tourney_courtly_favour_bp"] = mini(NobleDynastySim.BPS_SCALE, int(hd.get("tourney_courtly_favour_bp", 0)) + 2500)
				dyn_coupled = true
				tgt["house_id"] = house_id

		current_tick += 60
		current_day = maxi(1, current_tick / TICKS_PER_DAY)

		var crown_rec := {
			"seq": crown_log.size() + 1,
			"venue_id": vid,
			"champion_slot": target_slot,
			"champion_name": String(tgt["display_name"]),
			"queen_of_beauty": String(ven["queen_of_beauty"]),
			"coronet_item_id": coronet_id,
			"purse_award_cp": award_cp,
			"cheque_points_total": int(tgt["cheque_points_total"]),
			"chivalry_delta_bp": chiv_after - chiv_before,
			"dynasty_delta_bp": dyn_after - dyn_before,
			"day": current_day,
		}
		crown_log.append(crown_rec)

		_emit_notice_event(target_slot, "event.Duel", int(ven["settlement_id"]),
			"ROYAL PROCLAMATION! %s crowned Grand Tournament Champion at %s by %s (+%d bp Chivalry, +%d bp House Prestige, %d cp purse)!" % [
				String(tgt["display_name"]), String(ven["title"]), String(ven["queen_of_beauty"]),
				chiv_after - chiv_before, dyn_after - dyn_before, award_cp
			], true)
		_emit_notice_event(target_slot, "event.ContestWon", int(ven["settlement_id"]),
			"ROYAL PROCLAMATION! %s crowned Champion of %s." % [String(tgt["display_name"]), String(ven["title"])], true)

		_log_cmd(slot_id, &"tourney_inspect_marshal_court", vid, "CROWNED slot=%d coronet=0x%s" % [target_slot, RealmRng.to_hex64(coronet_id).left(8)])
		return {
			"ok": true,
			"event_code": "tournament_champion_crowned",
			"champion_slot": target_slot,
			"coronet_item_id": coronet_id,
			"purse_award_cp": award_cp,
			"chivalry_coupled": chiv_coupled,
			"chivalry_before_bp": chiv_before,
			"chivalry_after_bp": chiv_after,
			"chivalry_delta_bp": chiv_after - chiv_before,
			"dynasty_coupled": dyn_coupled,
			"dynasty_before_bp": dyn_before,
			"dynasty_after_bp": dyn_after,
			"dynasty_delta_bp": dyn_after - dyn_before,
			"queen_of_beauty": String(ven["queen_of_beauty"]),
		}

	# Action B: Brass Weapon-Bluntness Gauge Inspection & Marshal's Court Felony Prosecution!
	var has_sharp_cheat := bool(tgt["concealed_sharp_point"]) or bool(args.get("found_hidden_wedge", false))
	if not has_sharp_cheat:
		_log_cmd(slot_id, &"tourney_inspect_marshal_court", vid, "GAUGE_CLEAR slot=%d" % target_slot)
		return {
			"ok": true,
			"event_code": "weapons_passed_coronel_gauge",
			"target_slot": target_slot,
			"coronel_blunt_verified": true,
			"disqualified": false,
		}

	# NEGATIVE CONTROL TRIGGERED: Illegal Sharpened War-Point / Iron Wedge Detected in a Plaisance Lists!
	var dseq := next_docket_seq
	next_docket_seq += 1
	var docket_id := _alloc_id64(DOCKET_ID_TAG, vid ^ (target_slot * 97 + dseq), dseq)

	tgt["disqualified_cheater"] = true
	tgt["harness_confiscated"] = true
	tgt["concealed_sharp_point"] = true
	var disq_arr: Array = ven["disqualified_slots"]
	if not (target_slot in disq_arr):
		disq_arr.append(target_slot)

	# Heavy silver fine -> Marshal's Court treasury (exact 0 cp drift!)
	var fine_cp := mini(MARSHAL_CHEATING_FINE_CP, int(tgt["coin_cp"]))
	tgt["coin_cp"] = int(tgt["coin_cp"]) - fine_cp
	tgt["fines_paid_cp"] = int(tgt["fines_paid_cp"]) + fine_cp
	marshal_treasury_cp += fine_cp

	# Prosecute live in TrialSim Court of Chivalry!
	var trial_coupled := false
	var trial_verdict := "fined"
	var trial_id := 0
	if trial_sim != null:
		trial_sim.ensure_slot(target_slot, int(tgt["coin_cp"]) + fine_cp, -25)
		var cr := trial_sim.record_crime(target_slot, {
			"deed_kind": "Assault",
			"subtype": "illegal_sharp_tourney_point",
			"faction_id": "crown_watch",
			"bounty_delta": MARSHAL_CHEATING_FINE_CP,
			"witness_ids": [98001 + target_slot, 98002 + target_slot],
			"tick": current_tick,
			"traced": true,
		})
		if bool(cr.get("ok", false)):
			var judge_spec := {
				"judge_id": 8800 + (vid & 0xFF),
				"name": "High Marshal of the Lists of %s" % String(ven["settlement_name"]),
				"culture_id": "hearthfolk",
				"honest": 90,
				"cruel": 45,
				"greedy": -60,
				"lawful": 95,
			}
			var witnesses := [
				{"witness_id": 98001 + target_slot, "name": "King-of-Arms Herald", "hops": 0, "confidence": 250, "distortion": 0, "credibility": 1.45},
				{"witness_id": 98002 + target_slot, "name": "Lists Weapon-Gauge Inspector", "hops": 0, "confidence": 248, "distortion": 0, "credibility": 1.4},
			]
			var evidence := [
				{"item_id": "ev_concealed_war_point", "label": "Concealed Sharpened Steel War-Point & Iron Wedge", "weight": 34.0},
			]
			var bt := trial_sim.begin_trial(target_slot, "crown_watch", judge_spec, witnesses, evidence, "arrested", current_tick)
			if bool(bt.get("ok", false)):
				trial_id = int(bt.get("trial_id", 0))
				var rt := trial_sim.resolve_trial(target_slot)
				if bool(rt.get("ok", false)):
					trial_verdict = String(rt.get("verdict", "fined"))
					trial_coupled = true

	# Infamy penalty on live ChivalricOrderSim & NobleDynastySim (strictly isolated to target_slot!)
	var chiv_penalty_bp := 0
	if chivalry_sim != null and chivalry_sim.has_slot(target_slot):
		var cs: Dictionary = chivalry_sim.slots[target_slot]
		var old_h := int(cs["honor_bp"])
		var new_h := maxi(0, old_h - CHEATER_CHIVALRY_PENALTY_BP)
		cs["honor_bp"] = new_h
		chiv_penalty_bp = new_h - old_h

	var dyn_penalty_bp := 0
	var house_id := int(args.get("house_id", int(tgt["house_id"])))
	if dynasty_sim != null:
		if house_id == 0 and dynasty_sim.is_slot_active(target_slot):
			var oh: Array = dynasty_sim.get_slot_state(target_slot).get("owned_house_ids", [])
			if not oh.is_empty():
				house_id = int(oh[0])
		if house_id != 0 and dynasty_sim.houses.has(house_id):
			var hd: Dictionary = dynasty_sim.houses[house_id]
			var old_p := int(hd["prestige_bp"])
			var new_p := maxi(0, old_p - CHEATER_DYNASTY_PENALTY_BP)
			hd["prestige_bp"] = new_p
			dyn_penalty_bp = new_p - old_p

	current_tick += 45
	current_day = maxi(1, current_tick / TICKS_PER_DAY)

	var drec := {
		"docket_id": docket_id,
		"event_code": "sharp_point_felony_disqualified",
		"venue_id": vid,
		"target_slot": target_slot,
		"offender_name": String(tgt["display_name"]),
		"harness_confiscated": true,
		"fine_cp": fine_cp,
		"trial_coupled": trial_coupled,
		"trial_id": trial_id,
		"trial_verdict": trial_verdict,
		"chivalry_delta_bp": chiv_penalty_bp,
		"dynasty_delta_bp": dyn_penalty_bp,
		"day": current_day,
	}
	marshal_docket_log.append(drec)

	_emit_notice_deed(target_slot, "Betray", int(ven["settlement_id"]),
		"MARSHAL'S COURT FELONY [sharp_point_felony_disqualified]! %s caught concealing a sharpened war-point in %s — harness confiscated, fined %d cp, TrialSim verdict: %s!" % [
			String(tgt["display_name"]), String(ven["title"]), fine_cp, trial_verdict
		])

	_log_cmd(slot_id, &"tourney_inspect_marshal_court", vid, "FELONY slot=%d verdict=%s fine=%d" % [target_slot, trial_verdict, fine_cp])
	return {
		"ok": true,
		"event_code": "sharp_point_felony_disqualified",
		"docket_id": docket_id,
		"target_slot": target_slot,
		"disqualified": true,
		"harness_confiscated": true,
		"fine_cp": fine_cp,
		"trial_coupled": trial_coupled,
		"trial_id": trial_id,
		"trial_verdict": trial_verdict,
		"chivalry_delta_bp": chiv_penalty_bp,
		"dynasty_delta_bp": dyn_penalty_bp,
	}


# ==============================================================================
# 9. Zero-Drift Copper Conservation Audit, $i64 ItemLedger Minting & Notices
# ==============================================================================

func audit_copper_accounting() -> Dictionary:
	var sum_slots_cp := 0
	for sl_id: int in _sorted_int_keys(slots):
		sum_slots_cp += int((slots[sl_id] as Dictionary)["coin_cp"])
	var sum_venues_cp := 0
	for vid: int in venue_order:
		sum_venues_cp += int((venues[vid] as Dictionary)["purse_cp"])
	var current_total_cp := sum_slots_cp + sum_venues_cp + marshal_treasury_cp + ransom_escrow_cp
	var drift_cp := absi(current_total_cp - total_initial_coin_cp)
	return {
		"ok": drift_cp == 0,
		"total_drift_cp": drift_cp,
		"initial_total_cp": total_initial_coin_cp,
		"current_total_cp": current_total_cp,
		"slots_coin_cp": sum_slots_cp,
		"venues_purse_cp": sum_venues_cp,
		"marshal_treasury_cp": marshal_treasury_cp,
		"ransom_escrow_cp": ransom_escrow_cp,
	}


func _mint_tourney_item(
	slot_id: int,
	ven: Dictionary,
	loot_id: String,
	display_name: String,
	material: String,
	tags: Array,
	doc: String,
	val_cp: float,
	weight_kg: float
) -> int:
	var tseq := next_trophy_seq
	next_trophy_seq += 1
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(TROPHY_ID_TAG, slot_id ^ int(ven["venue_id"]), tseq)
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"venue_id": int(ven["venue_id"]),
		"season_kind": String(ven["season_kind"]),
		"material": material,
		"tags": tags,
		"uses": ["tournament", "heraldic_regalia"],
		"doc": doc,
		"value": val_cp,
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(ven["patron_name"]),
		"origin_settlement": String(ven["settlement_name"]),
		"display_name": display_name,
		"weight_kg": weight_kg,
		"volume_l": 2.4,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(ven["title"]),
	})
	item.promote(
		"grand_tournament_award",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(ven["title"])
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
		"event_id": (0x7A << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 7) * 1000,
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
	_notice_seq += 1
	var res := notice_feed.push_deed(slot_id, deed_kind, {
		"event_id": (0x7B << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 7) * 1000,
		"importance": 0.90,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


func _log_cmd(slot_id: int, op: StringName, venue_id: int, note: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"slot_id": slot_id,
		"op": String(op),
		"venue_id": venue_id,
		"note": note,
		"tick": current_tick,
	})


# ==============================================================================
# 10. Deterministic Hashing & Lossless `$i64` Format-3 `.rlmsav` Persistence
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var venues_out: Array = []
	for vid: int in venue_order:
		if venues.has(vid):
			venues_out.append((venues[vid] as Dictionary).duplicate(true))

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
		"next_venue_seq": next_venue_seq,
		"next_entry_seq": next_entry_seq,
		"next_joust_seq": next_joust_seq,
		"next_pas_seq": next_pas_seq,
		"next_melee_seq": next_melee_seq,
		"next_docket_seq": next_docket_seq,
		"next_trophy_seq": next_trophy_seq,
		"notice_seq": _notice_seq,
		"total_initial_coin_cp": total_initial_coin_cp,
		"marshal_treasury_cp": marshal_treasury_cp,
		"ransom_escrow_cp": ransom_escrow_cp,
		"realms": realms_out,
		"venues": venues_out,
		"venue_order": venue_order.duplicate(),
		"circuit_notables": circuit_notables.duplicate(true),
		"slots": slots_out,
		"roll_of_arms_log": roll_of_arms_log.duplicate(true),
		"barred_arms_log": barred_arms_log.duplicate(true),
		"joust_log": joust_log.duplicate(true),
		"pas_darmes_log": pas_darmes_log.duplicate(true),
		"melee_ransom_log": melee_ransom_log.duplicate(true),
		"marshal_docket_log": marshal_docket_log.duplicate(true),
		"crown_log": crown_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `GrandTournamentSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_tournament_format"}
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

	if not (d.get("venues") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_venues: Dictionary = {}
	var new_order: Array[int] = []
	for vv in (d["venues"] as Array):
		if not (vv is Dictionary):
			return {"ok": false, "error": "invalid_venue_row"}
		var vd: Dictionary = (vv as Dictionary).duplicate(true)
		var vid := int(vd["venue_id"])
		new_venues[vid] = vd
		new_order.append(vid)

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
	current_year = maxi(1, int(d.get("current_year", 118)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	next_venue_seq = maxi(1, int(d.get("next_venue_seq", 1)))
	next_entry_seq = maxi(1, int(d.get("next_entry_seq", 1)))
	next_joust_seq = maxi(1, int(d.get("next_joust_seq", 1)))
	next_pas_seq = maxi(1, int(d.get("next_pas_seq", 1)))
	next_melee_seq = maxi(1, int(d.get("next_melee_seq", 1)))
	next_docket_seq = maxi(1, int(d.get("next_docket_seq", 1)))
	next_trophy_seq = maxi(1, int(d.get("next_trophy_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_initial_coin_cp = int(d.get("total_initial_coin_cp", 0))
	marshal_treasury_cp = int(d.get("marshal_treasury_cp", 0))
	ransom_escrow_cp = int(d.get("ransom_escrow_cp", 0))
	realms = new_realms
	venues = new_venues
	venue_order = new_order
	circuit_notables = _copy_dict_array(d.get("circuit_notables", []))
	slots = new_slots
	roll_of_arms_log = _copy_dict_array(d.get("roll_of_arms_log", []))
	barred_arms_log = _copy_dict_array(d.get("barred_arms_log", []))
	joust_log = _copy_dict_array(d.get("joust_log", []))
	pas_darmes_log = _copy_dict_array(d.get("pas_darmes_log", []))
	melee_ransom_log = _copy_dict_array(d.get("melee_ransom_log", []))
	marshal_docket_log = _copy_dict_array(d.get("marshal_docket_log", []))
	crown_log = _copy_dict_array(d.get("crown_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `GrandTournamentSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope.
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
		"game_build": "realmgdx-grand-tournaments",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "grand_tournaments_state",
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


## Unpacks & restores a `GrandTournamentSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	var sim := GrandTournamentSim.new(wseed)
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
