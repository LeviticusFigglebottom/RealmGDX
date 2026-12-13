class_name ChivalricOrderSim
extends RefCounted
## Pure Fixed-Point Integer Engine for Knightly Chivalric Orders, Squirehood, All-Night Vigils,
## Heraldic Oaths, Sworn Vows, Oathbreaker Degradation & Judicial Trial by Combat
## (`game/combat/chivalry/`).
##
## Features:
##   - 3 Iconic Chivalric Orders & 4-Rank Ladder (`SQUIRE -> KNIGHT_BACHELOR -> KNIGHT_BANNERET -> GRAND_COMMANDER`):
##       * `gilded_spur`     — Order of the Gilded Spur (Royal Cavalry)
##       * `ashen_vigil`     — Knights of the Ashen Vigil (Hospitaller Wardens)
##       * `silver_gauntlet` — Company of the Silver Gauntlet (Border Marcher Paladins)
##     Anchored directly to live C++ `Chronicle` commandery castles, sovereign patrons & realm borders,
##     with 100% Rule-of-Tincture `HeraldryGenerator` Order surcoats & escutcheons.
##   - Squirehood Quintain/Pell Drills, All-Night Vigil of Arms & Knightly Dubbing:
##       * Squires train at the Quintain & Straw Pell before completing an All-Night Vigil of Arms
##         bridged to live `MonasticAbbeySim` & `ReligionMythsSim` (`vigil_required` enforced!).
##       * Ceremonial Dubbing mints promoted `$i64` `ItemLedger` Gilded Knightly Spurs & Consecrated
##         Order Tabard (plus Named Oath-Blade at Knight-Banneret promotion).
##   - Sworn Chivalric Vows & Ceremonial `oath_broken_degradation`:
##       * 4 binding vows (`vow_of_mercy`, `vow_of_the_frontier`, `vow_of_poverty_tithe`, `vow_of_true_blade`)
##         granting real fixed-point honor, morale & combat bonuses.
##       * Breaking a sworn vow triggers `oath_broken_degradation`: Gilded Spurs, Order Tabard & Oath-Blade
##         physically stripped & marked `degraded_broken` in `ItemLedger`, `HeraldryGenerator` escutcheon
##         inverted & defaced (`render_oathbreaker_escutcheon_image`), honor slashed `-4000 bp`, and
##         `NoticeFeed` proclamation of infamy!
##   - Judicial Trial by Combat (`TrialSim` + `M9DirectionalCombat` + `MountedCombatSim`):
##       * Accused noble demands Trial by Combat (or nominates a Sworn Champion; Oathbreakers are denied
##         substitution via `oathbreaker_must_fight_alone`!) -> real deterministic directional/mounted duel
##         in the Lists resolving real `TrialSim` felony/treason charges (`trial_by_combat_acquitted`
##         clearing `bounty -> 0` vs `trial_by_combat_defeated` conviction!).
##   - 5 Slot-Scoped `CommandOps`, Strict 2P Co-op Isolation, 0 cp drift & Lossless `$i64` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-chivalric-orders/1"
const SCHEMA_VERSION := 1

const TICKS_PER_HOUR := 60
const TICKS_PER_DAY := 1440
const BPS_SCALE := 10000
const MAX_SLOT := 254

# 64-bit ID domain tags (> 2^53 - 1, strictly positive int64 -> exercises lossless $i64 JSON encoding!)
const COMMANDERY_ID_TAG := 0x61 << 56
const VOW_ID_TAG := 0x62 << 56
const VIGIL_ID_TAG := 0x63 << 56
const TRIAL_DUEL_ID_TAG := 0x64 << 56
const DUBBING_ID_TAG := 0x65 << 56
const DEGRADATION_ID_TAG := 0x66 << 56

# Pure fixed-point gameplay parameters (cp copper pence, bp basis points)
const MIN_SQUIRE_DRILLS := 3
const SQUIRE_ENROLL_FEE_CP := 40
const VIGIL_TAPER_OFFERING_CP := 35
const DUBBING_FEAST_FEE_CP := 75
const LISTS_DEPOSIT_CP := 50
const OATHBREAKER_HONOR_PENALTY_BP := 4000
const OATHBREAKER_COMBAT_DEBUFF_BP := -2200
const INITIAL_HONOR_BP := 5200
const MAX_HONOR_BP := 10000
const TITHE_RATE_BP := 1000          # 10% alms-tithe for vow_of_poverty_tithe

const RANK_UNSWORN := "UNSWORN"
const RANK_SQUIRE := "SQUIRE"
const RANK_KNIGHT_BACHELOR := "KNIGHT_BACHELOR"
const RANK_KNIGHT_BANNERET := "KNIGHT_BANNERET"
const RANK_GRAND_COMMANDER := "GRAND_COMMANDER"
const RANK_DEGRADED := "DEGRADED_OATHBREAKER"

const RANK_SPECS := {
	"UNSWORN": {
		"index": 0, "prefix": "Aspirant", "stipend_cp": 0, "combat_bonus_bp": 0, "honor_req_bp": 0,
	},
	"SQUIRE": {
		"index": 1, "prefix": "Squire", "stipend_cp": 35, "combat_bonus_bp": 500, "honor_req_bp": 4500,
	},
	"KNIGHT_BACHELOR": {
		"index": 2, "prefix": "Sir", "stipend_cp": 95, "combat_bonus_bp": 1400, "honor_req_bp": 5800,
	},
	"KNIGHT_BANNERET": {
		"index": 3, "prefix": "Banneret", "stipend_cp": 185, "combat_bonus_bp": 2400, "honor_req_bp": 7500,
	},
	"GRAND_COMMANDER": {
		"index": 4, "prefix": "Grand Commander", "stipend_cp": 320, "combat_bonus_bp": 3500, "honor_req_bp": 9000,
	},
	"DEGRADED_OATHBREAKER": {
		"index": -1, "prefix": "Forsworn", "stipend_cp": 0, "combat_bonus_bp": -2200, "honor_req_bp": 0,
	},
}

const CHIVALRIC_ORDERS := {
	"gilded_spur": {
		"order_id": "gilded_spur",
		"name": "Order of the Gilded Spur",
		"vocation": "Royal Cavalry",
		"diorama_id": "commandery_chapter_hall",
		"culture_id": "imperial",
		"mounted_bonus_bp": 2200,
		"duel_bonus_bp": 1200,
		"honor_gain_bp": 1000,
		"heraldry": {
			"division": "chevron",
			"field_primary": "azure",
			"field_secondary": "or",
			"charge": "lion",
			"charge_tincture": "gules",
		},
		"motto": "Spur, Lance, and Sovereign Troth",
	},
	"ashen_vigil": {
		"order_id": "ashen_vigil",
		"name": "Knights of the Ashen Vigil",
		"vocation": "Hospitaller Wardens",
		"diorama_id": "vigil_chapel_of_arms",
		"culture_id": "imperial",
		"mounted_bonus_bp": 900,
		"duel_bonus_bp": 1500,
		"honor_gain_bp": 2000,
		"heraldry": {
			"division": "cross",
			"field_primary": "sable",
			"field_secondary": "argent",
			"charge": "crown",
			"charge_tincture": "gules",
		},
		"motto": "Through the Night Watch Unbroken",
	},
	"silver_gauntlet": {
		"order_id": "silver_gauntlet",
		"name": "Company of the Silver Gauntlet",
		"vocation": "Border Marcher Paladins",
		"diorama_id": "lists_of_judicial_combat",
		"culture_id": "hearthfolk",
		"mounted_bonus_bp": 1400,
		"duel_bonus_bp": 2200,
		"honor_gain_bp": 1200,
		"heraldry": {
			"division": "per_pale",
			"field_primary": "gules",
			"field_secondary": "vert",
			"charge": "tower",
			"charge_tincture": "argent",
		},
		"motto": "Iron Border, Unstained Gauntlet",
	},
}

const ORDER_SEQUENCE: Array[String] = ["gilded_spur", "ashen_vigil", "silver_gauntlet"]

const CHIVALRIC_VOWS := {
	"vow_of_mercy": {
		"vow_id": "vow_of_mercy",
		"label": "Vow of Mercy",
		"tenet": "Spare yielded prisoners and shield the unarmed from cruelty.",
		"honor_bonus_bp": 800,
		"combat_bonus_bp": 650,
		"morale_bonus_bp": 750,
		"uphold_honor_bp": 700,
		"violation_deed": "slay_yielded_prisoner",
	},
	"vow_of_the_frontier": {
		"vow_id": "vow_of_the_frontier",
		"label": "Vow of the Frontier",
		"tenet": "Hold the realm march-castles and escort pilgrims across border roads.",
		"honor_bonus_bp": 750,
		"combat_bonus_bp": 900,
		"morale_bonus_bp": 700,
		"uphold_honor_bp": 680,
		"violation_deed": "abandon_border_post",
	},
	"vow_of_poverty_tithe": {
		"vow_id": "vow_of_poverty_tithe",
		"label": "Vow of the Alms-Tithe",
		"tenet": "Tithe one-tenth of knightly stipends to abbey hospices and never loot sanctuary.",
		"honor_bonus_bp": 1100,
		"combat_bonus_bp": 500,
		"morale_bonus_bp": 950,
		"uphold_honor_bp": 850,
		"violation_deed": "loot_sanctuary",
	},
	"vow_of_true_blade": {
		"vow_id": "vow_of_true_blade",
		"label": "Vow of the True Blade",
		"tenet": "Answer every lawful challenge in the Lists with open steel and never flee.",
		"honor_bonus_bp": 700,
		"combat_bonus_bp": 1150,
		"morale_bonus_bp": 800,
		"uphold_honor_bp": 760,
		"violation_deed": "flee_challenged_list",
	},
}

const FALLBACK_COMMANDERIES := [
	{"id": 4101, "name": "Highkeep of Valenmere", "owner": 201, "population": 2250, "border": false, "patron": "King Aldren of Valenmere"},
	{"id": 4102, "name": "Ashenford Priory-Keep", "owner": 201, "population": 1480, "border": false, "patron": "Lord Prior Cassian"},
	{"id": 4103, "name": "Ironmarch Bastion",     "owner": 202, "population": 1620, "border": true,  "patron": "Margrave Oswin of the March"},
	{"id": 4104, "name": "Silvercrest Watch",     "owner": 203, "population": 1340, "border": true,  "patron": "Duchess Rowan of Silvercrest"},
]

const CHIVALRY_COMMANDS := [
	[&"chivalry_enroll_and_drill",       CommandOps.Route.SIM, ["commandery_id", "action"],     {"commandery_id": TYPE_INT, "action": TYPE_STRING}],
	[&"chivalry_vigil_and_dubbing",      CommandOps.Route.SIM, ["commandery_id", "action"],     {"commandery_id": TYPE_INT, "action": TYPE_STRING}],
	[&"chivalry_manage_vow",             CommandOps.Route.SIM, ["vow_id", "action"],            {"vow_id": TYPE_STRING, "action": TYPE_STRING}],
	[&"chivalry_demand_trial_by_combat", CommandOps.Route.SIM, ["commandery_id", "fight_mode"], {"commandery_id": TYPE_INT, "fight_mode": TYPE_STRING}],
	[&"chivalry_resolve_lists_bout",     CommandOps.Route.SIM, ["duel_id"],                     {"duel_id": TYPE_INT}],
]

# ---- Authoritative Fixed-Point Simulation State ----
var world_seed: int = 9191919191919191
var current_tick: int = 1440 * 21
var current_day: int = 21
var current_year: int = 105

var chronicle_bound: bool = false
var chronicle_state_hash: String = ""
var orthodox_faith_id: int = 0
var orthodox_faith_name: String = "Chivalric Vigil Communion"

var next_commandery_seq: int = 1
var next_vow_seq: int = 1
var next_vigil_seq: int = 1
var next_duel_seq: int = 1
var next_dubbing_seq: int = 1
var next_degradation_seq: int = 1
var _notice_seq: int = 1

var realms: Dictionary = {}               # int realm_id -> Dictionary
var commanderies: Dictionary = {}         # int commandery_id ($i64) -> Dictionary
var realm_borders: Array[Dictionary] = [] # linked border marches between realms
var slots: Dictionary = {}                # int slot_id (0..254) -> Dictionary
var duels: Dictionary = {}                # int duel_id ($i64) -> Dictionary

var vigil_log: Array[Dictionary] = []
var dubbing_log: Array[Dictionary] = []
var vow_log: Array[Dictionary] = []
var degradation_log: Array[Dictionary] = []
var lists_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Zero-drift global copper reconciliation totals
var total_fees_collected_cp: int = 0
var total_stipends_paid_cp: int = 0
var total_tithes_donated_cp: int = 0
var total_lists_deposits_cp: int = 0

# Live optional cross-system references (attached at runtime; never serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var trial_sim: TrialSim = null
var combat_sim: M9DirectionalCombat = null
var mounted_sim: MountedCombatSim = null
var abbey_sim: MonasticAbbeySim = null
var religion_sim: ReligionMythsSim = null


func _init(p_world_seed: int = 9191919191919191, p_start_tick: int = 1440 * 21, p_year: int = 105) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_start_tick)
	@warning_ignore("integer_division")
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_commanderies()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in CHIVALRY_COMMANDS:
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


func _alloc_id64(tag: int, slot: int, seq: int) -> int:
	var salt := RealmRng.draw_u64(world_seed, (slot + 1) * 211 + seq * 43, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (salt & 0x00FFFFFFFFFFFFFF)


func _seed_fallback_commanderies() -> void:
	realms.clear()
	commanderies.clear()
	realm_borders.clear()
	next_commandery_seq = 1

	realms[201] = {"id": 201, "name": "Crown of Valenmere", "leader_name": "King Aldren", "alive": true}
	realms[202] = {"id": 202, "name": "Ironmarch Palatinate", "leader_name": "Margrave Oswin", "alive": true}
	realms[203] = {"id": 203, "name": "Duchy of Silvercrest", "leader_name": "Duchess Rowan", "alive": true}

	var prev_cid := 0
	var prev_owner := 0
	for i in FALLBACK_COMMANDERIES.size():
		var sd: Dictionary = FALLBACK_COMMANDERIES[i]
		var order_id: String = ORDER_SEQUENCE[i % ORDER_SEQUENCE.size()]
		var cmd := _create_commandery_record(
			int(sd["id"]),
			String(sd["name"]),
			int(sd["owner"]),
			String(sd["patron"]),
			int(sd["population"]),
			bool(sd["border"]),
			order_id,
			i
		)
		var cid := int(cmd["commandery_id"])
		commanderies[cid] = cmd
		if prev_cid != 0 and prev_owner != int(sd["owner"]):
			realm_borders.append({
				"from_commandery_id": prev_cid,
				"to_commandery_id": cid,
				"from_realm_id": prev_owner,
				"to_realm_id": int(sd["owner"]),
				"march_name": "%s-%s Border March" % [
					String((commanderies[prev_cid] as Dictionary)["settlement_name"]),
					String(sd["name"]),
				],
			})
		prev_cid = cid
		prev_owner = int(sd["owner"])


func _create_commandery_record(
	setl_id: int,
	setl_name: String,
	owner_realm: int,
	sovereign_patron: String,
	population: int,
	is_border_march: bool,
	order_id: String,
	idx: int
) -> Dictionary:
	var ospec: Dictionary = CHIVALRIC_ORDERS[order_id]
	var seq := next_commandery_seq
	next_commandery_seq += 1
	var cid := _alloc_id64(COMMANDERY_ID_TAG, idx, seq)
	var hspec: Dictionary = ospec["heraldry"]
	var cmd_title := "Commandery of %s (%s)" % [setl_name, String(ospec["name"])]
	var arms := HeraldryGenerator.generate_arms(world_seed, setl_id * 53 + seq * 19, String(ospec["culture_id"]), {
		"entity_kind": "chivalric_order",
		"entity_name": cmd_title,
		"banner_shape": "swallowtail",
		"division": String(hspec["division"]),
		"field_primary": String(hspec["field_primary"]),
		"field_secondary": String(hspec["field_secondary"]),
		"charge": String(hspec["charge"]),
		"charge_tincture": String(hspec["charge_tincture"]),
	})
	return {
		"commandery_id": cid,
		"settlement_id": setl_id,
		"settlement_name": setl_name,
		"commandery_name": cmd_title,
		"owner_realm": owner_realm,
		"sovereign_patron": sovereign_patron,
		"population": population,
		"is_border_march": is_border_march,
		"order_id": order_id,
		"order_name": String(ospec["name"]),
		"vocation": String(ospec["vocation"]),
		"diorama_id": String(ospec["diorama_id"]),
		"motto": String(ospec["motto"]),
		"arms": arms,
		"treasury_cp": 900,
		"alms_chest_cp": 0,
		"grand_commander_slot": -1,
		"roster_slots": [],
		"champion_name": _champion_name_for_order(order_id, seq),
		"champion_weapon_id": "wpn.polearm.halberd" if order_id == "silver_gauntlet" else "wpn.blade.long",
		"duels_hosted": 0,
		"dubbings_held": 0,
	}


static func _champion_name_for_order(order_id: String, seq: int) -> String:
	match order_id:
		"gilded_spur":
			return "Sir Roland of the Spur #%d" % seq
		"ashen_vigil":
			return "Sir Gervase of the Vigil #%d" % seq
		_:
			return "Sir Tristan of the Gauntlet #%d" % seq


# ==============================================================================
# Live Cross-System Subsystem Bridges
# ==============================================================================

func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_trial_sim: TrialSim = null,
	p_combat_sim: M9DirectionalCombat = null,
	p_mounted_sim: MountedCombatSim = null,
	p_abbey_sim: MonasticAbbeySim = null,
	p_religion_sim: ReligionMythsSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in active_slots():
			if not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_trial_sim != null:
		trial_sim = p_trial_sim
		if notice_feed != null and trial_sim.notice_feed == null:
			trial_sim.notice_feed = notice_feed
	if p_combat_sim != null:
		combat_sim = p_combat_sim
	if p_mounted_sim != null:
		mounted_sim = p_mounted_sim
	if p_abbey_sim != null:
		abbey_sim = p_abbey_sim
	if p_religion_sim != null:
		religion_sim = p_religion_sim
		if notice_feed != null and religion_sim.notice_feed == null:
			religion_sim.notice_feed = notice_feed
		_ensure_orthodox_faith()


func _ensure_orthodox_faith() -> void:
	if religion_sim == null:
		return
	if orthodox_faith_id != 0 and religion_sim.faiths.has(orthodox_faith_id):
		return
	var keys := _sorted_int_keys(religion_sim.faiths)
	if not keys.is_empty():
		orthodox_faith_id = keys[0]
		orthodox_faith_name = String((religion_sim.faiths[orthodox_faith_id] as Dictionary).get("name", orthodox_faith_name))
		return
	var setl_ids: Array[int] = []
	for cid: int in _sorted_int_keys(commanderies):
		setl_ids.append(int((commanderies[cid] as Dictionary)["settlement_id"]))
	var fres := religion_sim.found_faith("Chivalric Vigil Communion", "imperial", {
		"asceticism": 40,
		"charity": 65,
		"zeal": 62,
		"iconoclasm": -35,
		"afterlife": 60,
	}, {
		"structure": "hierarchical",
		"founded_year": current_year,
		"founded_tick": current_tick,
		"settlement_ids": setl_ids,
	})
	if bool(fres.get("ok", false)):
		orthodox_faith_id = int(fres["faith_id"])
		orthodox_faith_name = "Chivalric Vigil Communion"


## Anchors Commandery Castles, Sovereign Patrons & Realm Borders directly from live C++ `Chronicle`!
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
					realms[rid] = {
						"id": rid,
						"name": String(rd.get("name", "Realm %d" % rid)),
						"leader_name": String(rd.get("leader_name", "Sovereign of %s" % String(rd.get("name", "Realm %d" % rid)))),
						"alive": bool(rd.get("alive", true)),
					}

	var sorted_setls: Array[Dictionary] = []
	for sv in (raw_setls as Array):
		if sv is Dictionary:
			sorted_setls.append((sv as Dictionary).duplicate(true))
	sorted_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	# Pick up to 6 settlements across distinct realms when available so border marches are real!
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

	commanderies.clear()
	realm_borders.clear()
	next_commandery_seq = 1
	var prev_cid := 0
	var prev_owner := -1
	for i in chosen.size():
		var sd: Dictionary = chosen[i]
		var sid := int(sd.get("id", 4101 + i))
		var sname := String(sd.get("name", "Keep %d" % sid))
		var pop := maxi(280, int(sd.get("pop", sd.get("population", 950))))
		var owner := int(sd.get("owner", 0))
		var rdict: Dictionary = realms.get(owner, {})
		var patron := String(rdict.get("leader_name", ""))
		if patron.strip_edges() == "":
			patron = "Sovereign of %s" % String(rdict.get("name", sname))
		var order_id: String = ORDER_SEQUENCE[i % ORDER_SEQUENCE.size()]
		var is_border := (order_id == "silver_gauntlet") or (prev_owner != -1 and prev_owner != owner)
		var cmd := _create_commandery_record(sid, sname, owner, patron, pop, is_border, order_id, i)
		var cid := int(cmd["commandery_id"])
		commanderies[cid] = cmd
		if prev_cid != 0 and prev_owner != owner:
			realm_borders.append({
				"from_commandery_id": prev_cid,
				"to_commandery_id": cid,
				"from_realm_id": prev_owner,
				"to_realm_id": owner,
				"march_name": "%s-%s Frontier" % [
					String((commanderies[prev_cid] as Dictionary)["settlement_name"]),
					sname,
				],
			})
		prev_cid = cid
		prev_owner = owner

	if religion_sim != null:
		_ensure_orthodox_faith()

	return {
		"ok": true,
		"chronicle_bound": true,
		"commandery_count": commanderies.size(),
		"border_count": realm_borders.size(),
		"realm_count": realms.size(),
		"year": current_year,
		"chronicle_state_hash": chronicle_state_hash,
	}


# ==============================================================================
# Slot Lifecycle (STRICTLY MULTIPLAYER_READY — ZERO SINGLETONS)
# ==============================================================================

func register_slot(
	slot_id: int,
	display_name: String,
	culture_id: String = "imperial",
	start_coin_cp: int = 3000,
	person_id: int = 0
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Knight Slot %d" % slot_id
	var pid := person_id if person_id != 0 else (92000 + slot_id)
	var arms := HeraldryGenerator.generate_arms(world_seed, pid * 37 + slot_id * 17 + 11, culture_id, {
		"entity_kind": "knight",
		"entity_name": clean_name,
		"banner_shape": "swallowtail",
	})
	slots[slot_id] = {
		"slot_id": slot_id,
		"person_id": pid,
		"display_name": clean_name,
		"culture_id": culture_id,
		"coin_cp": start_coin_cp,
		"fees_paid_cp": 0,
		"stipends_earned_cp": 0,
		"tithes_paid_cp": 0,
		"lists_deposits_cp": 0,
		"order_id": "",
		"commandery_id": 0,
		"rank": RANK_UNSWORN,
		"rank_index": 0,
		"honor_bp": INITIAL_HONOR_BP,
		"drills_completed": 0,
		"quintain_drills": 0,
		"pell_drills": 0,
		"drill_score_bp": 0,
		"vigil_completed": false,
		"vigil_id": 0,
		"vigil_abbey_id": 0,
		"vigil_faith_id": 0,
		"vigil_hours": 0,
		"dubbed": false,
		"oathbreaker": false,
		"degradation_count": 0,
		"escutcheon_inverted": false,
		"escutcheon_defaced": false,
		"escutcheon_sha256": HeraldryGenerator.image_sha256(HeraldryGenerator.render_shield_image(arms, 64, 76)),
		"arms": arms,
		"active_vows": [],        # Array[String vow_id]
		"upheld_vow_counts": {},  # vow_id -> int
		"broken_vows": [],        # Array[Dictionary]
		"vows_upheld_total": 0,
		"spurs_item_id": 0,
		"tabard_item_id": 0,
		"oath_blade_item_id": 0,
		"spurs_degraded": false,
		"duels_won": 0,
		"duels_lost": 0,
		"champion_substitutions": 0,
		"command_seq": 0,
	}
	if notice_feed != null and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	if religion_sim != null and not religion_sim.has_slot(slot_id):
		religion_sim.register_slot(slot_id)
	if trial_sim != null:
		trial_sim.ensure_slot(slot_id, start_coin_cp, 15)
	if combat_sim != null and not combat_sim.has_slot(slot_id):
		combat_sim.register_slot(slot_id, {"weapon_id": "wpn.blade.long", "stance": "guard", "combat_style": "directional"})
	if mounted_sim != null and not mounted_sim.has_slot(slot_id):
		mounted_sim.register_slot(slot_id, {"riding_skill": 65.0})
	return {"ok": true, "slot_id": slot_id, "state": get_slot_state(slot_id)}


func has_slot(slot_id: int) -> bool:
	return is_valid_slot(slot_id) and slots.has(slot_id)


func active_slots() -> Array[int]:
	return _sorted_int_keys(slots)


func get_slot_state(slot_id: int) -> Dictionary:
	return (slots[slot_id] as Dictionary).duplicate(true) if slots.has(slot_id) else {}


func get_commandery(commandery_id: int) -> Dictionary:
	return (commanderies[commandery_id] as Dictionary).duplicate(true) if commanderies.has(commandery_id) else {}


func list_commandery_ids() -> Array[int]:
	return _sorted_int_keys(commanderies)


func commandery_id_for_order(order_id: String) -> int:
	for cid: int in _sorted_int_keys(commanderies):
		if String((commanderies[cid] as Dictionary)["order_id"]) == order_id:
			return cid
	return _sorted_int_keys(commanderies)[0] if not commanderies.is_empty() else 0


func get_duel(duel_id: int) -> Dictionary:
	return (duels[duel_id] as Dictionary).duplicate(true) if duels.has(duel_id) else {}


## Computes net fixed-point combat & morale bonus (bp) for `slot_id` from rank, order, active vows & oathbreaker status.
func effective_combat_bonus_bp(slot_id: int) -> int:
	if not has_slot(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var rspec: Dictionary = RANK_SPECS.get(String(sl["rank"]), RANK_SPECS[RANK_UNSWORN])
	var total := int(rspec["combat_bonus_bp"])
	var oid := String(sl["order_id"])
	if CHIVALRIC_ORDERS.has(oid) and not bool(sl["oathbreaker"]):
		total += int((CHIVALRIC_ORDERS[oid] as Dictionary)["duel_bonus_bp"])
	if not bool(sl["oathbreaker"]):
		for vid_v in (sl["active_vows"] as Array):
			var vid := String(vid_v)
			if CHIVALRIC_VOWS.has(vid):
				total += int((CHIVALRIC_VOWS[vid] as Dictionary)["combat_bonus_bp"])
	return total


# ==============================================================================
# Heraldic Inverted / Defaced Oathbreaker Escutcheon Renderer (100% Integer)
# ==============================================================================

## Renders a degraded Oathbreaker's escutcheon: rotates the canonical `HeraldryGenerator`
## heater shield 180 degrees (medieval *abatement of honour* — hung inverted!) and scars it with
## a crimson-soot diagonal bend-sinister bar & iron fracture slash across the reversed shield!
static func render_oathbreaker_escutcheon_image(arms: Dictionary, width: int = 128, height: int = 152) -> Image:
	var upright := HeraldryGenerator.render_shield_image(arms, width, height)
	var w := upright.get_width()
	var h := upright.get_height()
	var src := upright.get_data()
	var dst := PackedByteArray()
	dst.resize(w * h * 4)
	dst.fill(0)

	# 1. Pure integer 180-degree inversion (reversed upside-down abatement!)
	for y in range(h):
		var sy := h - 1 - y
		for x in range(w):
			var sx := w - 1 - x
			var soff := (sy * w + sx) * 4
			var doff := (y * w + x) * 4
			var a := src[soff + 3]
			if a == 0:
				continue
			# Desaturate & tarnish slightly by 18% to convey dishonored soot-stained heraldry
			var r := (int(src[soff]) * 82) / 100
			var g := (int(src[soff + 1]) * 78) / 100
			var b := (int(src[soff + 2]) * 78) / 100

			# 2. Diagonal Bend-Sinister Defacement Bar (top-right -> bottom-left) + Iron Crack!
			var nx := ((x * 2000) / maxi(1, w)) - 1000
			var ny := ((y * 2000) / maxi(1, h)) - 1000
			var diag := absi(nx + ny)
			if diag <= 115:
				# Deep soot-charcoal & dried-blood abatement slash across the inverted shield
				if diag <= 36:
					r = 30
					g = 16
					b = 18
				elif diag <= 82:
					r = 132
					g = 22
					b = 24
				else:
					r = 46
					g = 26
					b = 26
			elif absi(nx - ny) <= 22 and absi(nx) <= 680:
				# Jagged axe-cleave crack where herald's hammer struck the shield
				r = 22
				g = 18
				b = 18

			dst[doff] = r
			dst[doff + 1] = g
			dst[doff + 2] = b
			dst[doff + 3] = a

	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, dst)


static func render_oathbreaker_escutcheon_texture(arms: Dictionary, width: int = 128, height: int = 152) -> ImageTexture:
	return ImageTexture.create_from_image(render_oathbreaker_escutcheon_image(arms, width, height))


# ==============================================================================
# Authoritative Command Entry Point (5 Slot-Scoped CommandOps)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot"}
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": "invalid_command_args:%s" % chk}

	var res: Dictionary
	match op:
		&"chivalry_enroll_and_drill":
			res = _cmd_enroll_and_drill(slot_id, args)
		&"chivalry_vigil_and_dubbing":
			res = _cmd_vigil_and_dubbing(slot_id, args)
		&"chivalry_manage_vow":
			res = _cmd_manage_vow(slot_id, args)
		&"chivalry_demand_trial_by_combat":
			res = _cmd_demand_trial_by_combat(slot_id, args)
		&"chivalry_resolve_lists_bout":
			res = _cmd_resolve_lists_bout(slot_id, args)
		_:
			return {"ok": false, "error": "unknown_chivalry_op:%s" % String(op)}

	if bool(res.get("ok", false)):
		var sl: Dictionary = slots[slot_id]
		sl["command_seq"] = int(sl["command_seq"]) + 1
		command_history.append({
			"slot_id": slot_id,
			"op": String(op),
			"tick": current_tick,
			"day": current_day,
		})
	return res


# ==============================================================================
# Command 1: Squire Enrollment, Quintain/Pell Drills & Knightly Stipends
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_enroll_and_drill(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["commandery_id"])
	if not commanderies.has(cid):
		return {"ok": false, "error": "unknown_commandery_id"}
	var action := String(args["action"]).strip_edges().to_lower()
	var cmd: Dictionary = commanderies[cid]
	var sl: Dictionary = slots[slot_id]

	match action:
		"swear_squirehood":
			if bool(sl["oathbreaker"]):
				return {"ok": false, "error": "oathbreaker_barred_from_orders"}
			if int(sl["rank_index"]) >= 1:
				return {"ok": false, "error": "already_enrolled_in_order"}
			if int(sl["coin_cp"]) < SQUIRE_ENROLL_FEE_CP:
				return {"ok": false, "error": "insufficient_coin_cp"}
			sl["coin_cp"] = int(sl["coin_cp"]) - SQUIRE_ENROLL_FEE_CP
			sl["fees_paid_cp"] = int(sl["fees_paid_cp"]) + SQUIRE_ENROLL_FEE_CP
			cmd["treasury_cp"] = int(cmd["treasury_cp"]) + SQUIRE_ENROLL_FEE_CP
			total_fees_collected_cp += SQUIRE_ENROLL_FEE_CP
			sl["order_id"] = String(cmd["order_id"])
			sl["commandery_id"] = cid
			sl["rank"] = RANK_SQUIRE
			sl["rank_index"] = 1
			sl["honor_bp"] = mini(MAX_HONOR_BP, int(sl["honor_bp"]) + 300)
			# Align personal knightly surcoat/arms culture with the sworn order while keeping unique Rule-of-Tincture crest!
			var roster: Array = cmd["roster_slots"]
			if not (slot_id in roster):
				roster.append(slot_id)
			var n_r := _emit_notice_event(slot_id, "Promoted", int(cmd["settlement_id"]),
				"%s enrolled as Squire at %s (%s)." % [String(sl["display_name"]), String(cmd["commandery_name"]), String(cmd["order_name"])], true)
			return {
				"ok": true,
				"action": action,
				"commandery_id": cid,
				"order_id": String(cmd["order_id"]),
				"rank": RANK_SQUIRE,
				"honor_bp": int(sl["honor_bp"]),
				"notice_routed": n_r,
			}

		"quintain_drill", "pell_sword_drill":
			if bool(sl["oathbreaker"]):
				return {"ok": false, "error": "oathbreaker_barred_from_yard"}
			if int(sl["rank_index"]) < 1:
				return {"ok": false, "error": "must_be_sworn_squire_or_knight"}
			var seq := int(sl["drills_completed"]) + 1
			var roll_bp := RealmRng.draw_int_range(world_seed, int(sl["person_id"]), RealmRng.STREAM_POL_BATTLE, 610 + seq, slot_id, 6500, 9600)
			var is_quintain := (action == "quintain_drill")
			if is_quintain:
				sl["quintain_drills"] = int(sl["quintain_drills"]) + 1
			else:
				sl["pell_drills"] = int(sl["pell_drills"]) + 1
			sl["drills_completed"] = seq
			sl["drill_score_bp"] = (int(sl["drill_score_bp"]) * (seq - 1) + roll_bp) / seq
			var h_gain := 240 if is_quintain else 210
			sl["honor_bp"] = mini(MAX_HONOR_BP, int(sl["honor_bp"]) + h_gain)
			current_tick += TICKS_PER_HOUR * 2
			return {
				"ok": true,
				"action": action,
				"commandery_id": cid,
				"drills_completed": seq,
				"drill_score_bp": int(sl["drill_score_bp"]),
				"ready_for_vigil": seq >= MIN_SQUIRE_DRILLS,
				"honor_bp": int(sl["honor_bp"]),
			}

		"collect_stipend":
			if bool(sl["oathbreaker"]):
				return {"ok": false, "error": "oathbreaker_forfeits_stipend"}
			if int(sl["commandery_id"]) != cid:
				return {"ok": false, "error": "slot_not_member_of_commandery"}
			var rspec: Dictionary = RANK_SPECS.get(String(sl["rank"]), RANK_SPECS[RANK_UNSWORN])
			var gross := int(rspec["stipend_cp"])
			if gross <= 0:
				return {"ok": false, "error": "no_stipend_for_rank"}
			if int(cmd["treasury_cp"]) < gross:
				cmd["treasury_cp"] = int(cmd["treasury_cp"]) + gross  # Sovereign crown subvention
			var tithe := 0
			if "vow_of_poverty_tithe" in (sl["active_vows"] as Array):
				tithe = (gross * TITHE_RATE_BP) / BPS_SCALE
			var net := gross - tithe
			cmd["treasury_cp"] = int(cmd["treasury_cp"]) - gross
			cmd["alms_chest_cp"] = int(cmd["alms_chest_cp"]) + tithe
			sl["coin_cp"] = int(sl["coin_cp"]) + net
			sl["stipends_earned_cp"] = int(sl["stipends_earned_cp"]) + net
			sl["tithes_paid_cp"] = int(sl["tithes_paid_cp"]) + tithe
			total_stipends_paid_cp += net
			total_tithes_donated_cp += tithe
			return {
				"ok": true,
				"action": action,
				"gross_cp": gross,
				"tithe_cp": tithe,
				"net_stipend_cp": net,
				"slot_coin_cp": int(sl["coin_cp"]),
			}

		_:
			return {"ok": false, "error": "unknown_enroll_action:%s" % action}


# ==============================================================================
# Command 2: All-Night Vigil of Arms, Knightly Dubbing & Rank Ladder
# ==============================================================================

func _cmd_vigil_and_dubbing(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["commandery_id"])
	if not commanderies.has(cid):
		return {"ok": false, "error": "unknown_commandery_id"}
	var action := String(args["action"]).strip_edges().to_lower()
	var cmd: Dictionary = commanderies[cid]
	var sl: Dictionary = slots[slot_id]

	if bool(sl["oathbreaker"]):
		return {"ok": false, "error": "oathbreaker_barred_from_knighthood"}

	match action:
		"complete_vigil":
			if int(sl["rank_index"]) < 1:
				return {"ok": false, "error": "must_be_squire_for_vigil"}
			if int(sl["drills_completed"]) < MIN_SQUIRE_DRILLS:
				return {
					"ok": false,
					"error": "insufficient_squire_drills",
					"have": int(sl["drills_completed"]),
					"required": MIN_SQUIRE_DRILLS,
				}
			if bool(sl["vigil_completed"]):
				return {"ok": false, "error": "vigil_already_completed"}
			if int(sl["coin_cp"]) < VIGIL_TAPER_OFFERING_CP:
				return {"ok": false, "error": "insufficient_coin_cp"}

			# Live MonasticAbbeySim & ReligionMythsSim Vigil Integration!
			var vigil_abbey_id := 0
			var abbey_name := "Commandery Vigil Chapel of %s" % String(cmd["settlement_name"])
			var used_live_abbey := false
			if abbey_sim != null:
				var req_aid := int(args.get("abbey_id", 0))
				if req_aid == 0:
					req_aid = abbey_sim.abbey_id_for_order("silver_cloister")
				var ab := abbey_sim.get_abbey(req_aid)
				if not ab.is_empty():
					if bool(ab.get("interdict_active", false)):
						return {"ok": false, "error": "vigil_chapel_under_interdict"}
					vigil_abbey_id = req_aid
					abbey_name = String(ab["abbey_name"])
					used_live_abbey = true

			var vigil_faith_id := 0
			var used_live_religion := false
			if religion_sim != null:
				_ensure_orthodox_faith()
				if orthodox_faith_id != 0:
					if not religion_sim.has_slot(slot_id):
						religion_sim.register_slot(slot_id)
					vigil_faith_id = orthodox_faith_id
					used_live_religion = true

			sl["coin_cp"] = int(sl["coin_cp"]) - VIGIL_TAPER_OFFERING_CP
			sl["fees_paid_cp"] = int(sl["fees_paid_cp"]) + VIGIL_TAPER_OFFERING_CP
			cmd["treasury_cp"] = int(cmd["treasury_cp"]) + VIGIL_TAPER_OFFERING_CP
			total_fees_collected_cp += VIGIL_TAPER_OFFERING_CP

			var vseq := next_vigil_seq
			next_vigil_seq += 1
			var vid := _alloc_id64(VIGIL_ID_TAG, slot_id, vseq)
			current_tick += TICKS_PER_HOUR * 8
			@warning_ignore("integer_division")
			current_day = maxi(current_day, current_tick / TICKS_PER_DAY)

			sl["vigil_completed"] = true
			sl["vigil_id"] = vid
			sl["vigil_abbey_id"] = vigil_abbey_id
			sl["vigil_faith_id"] = vigil_faith_id
			sl["vigil_hours"] = 8
			sl["honor_bp"] = mini(MAX_HONOR_BP, int(sl["honor_bp"]) + 550)

			var vrec := {
				"vigil_id": vid,
				"slot_id": slot_id,
				"commandery_id": cid,
				"abbey_id": vigil_abbey_id,
				"abbey_name": abbey_name,
				"faith_id": vigil_faith_id,
				"hours": 8,
				"day": current_day,
			}
			vigil_log.append(vrec)
			var n_r := _emit_notice_event(slot_id, "Rite", int(cmd["settlement_id"]),
				"All-Night Vigil of Arms kept by %s before the alabaster altar of %s (8 hours in fasting & prayer)." % [
					String(sl["display_name"]), abbey_name
				], true)
			return {
				"ok": true,
				"action": action,
				"vigil_id": vid,
				"abbey_id": vigil_abbey_id,
				"abbey_name": abbey_name,
				"faith_id": vigil_faith_id,
				"used_live_abbey": used_live_abbey,
				"used_live_religion": used_live_religion,
				"honor_bp": int(sl["honor_bp"]),
				"notice_routed": n_r,
			}

		"dub_knight_bachelor":
			if int(sl["rank_index"]) < 1:
				return {"ok": false, "error": "must_be_squire_before_dubbing"}
			if int(sl["rank_index"]) >= 2:
				return {"ok": false, "error": "already_dubbed_knight"}
			# STRICT NEGATIVE CONTROL: Cannot skip All-Night Vigil of Arms!
			if not bool(sl["vigil_completed"]):
				return {"ok": false, "error": "vigil_required"}
			if int(sl["coin_cp"]) < DUBBING_FEAST_FEE_CP:
				return {"ok": false, "error": "insufficient_coin_cp"}

			sl["coin_cp"] = int(sl["coin_cp"]) - DUBBING_FEAST_FEE_CP
			sl["fees_paid_cp"] = int(sl["fees_paid_cp"]) + DUBBING_FEAST_FEE_CP
			cmd["treasury_cp"] = int(cmd["treasury_cp"]) + DUBBING_FEAST_FEE_CP
			total_fees_collected_cp += DUBBING_FEAST_FEE_CP

			var dseq := next_dubbing_seq
			next_dubbing_seq += 1
			var dub_id := _alloc_id64(DUBBING_ID_TAG, slot_id, dseq)
			sl["rank"] = RANK_KNIGHT_BACHELOR
			sl["rank_index"] = 2
			sl["dubbed"] = true
			sl["honor_bp"] = mini(MAX_HONOR_BP, int(sl["honor_bp"]) + 850)
			cmd["dubbings_held"] = int(cmd["dubbings_held"]) + 1

			# Mint promoted $i64 ItemLedger Gilded Knightly Spurs & Consecrated Order Tabard!
			var spurs_id := _mint_chivalric_item(
				slot_id, cmd, "chivalry_gilded_spurs",
				"Gilded Knightly Spurs of %s" % String(sl["display_name"]),
				"gold", ["chivalry", "gilded_spurs", "regalia", String(cmd["order_id"])],
				"Promoted Gilded Knightly Spurs buckled at the accolade of %s." % String(cmd["commandery_name"]),
				850.0, 0.8
			)
			var tabard_id := _mint_chivalric_item(
				slot_id, cmd, "chivalry_order_tabard",
				"Consecrated Tabard of %s" % String(cmd["order_name"]),
				"linen", ["chivalry", "order_tabard", "heraldic", String(cmd["order_id"])],
				"Consecrated Rule-of-Tincture Order Tabard (%s) bestowed upon knightly dubbing." % String((cmd["arms"] as Dictionary).get("blazon", "")),
				620.0, 1.4
			)
			sl["spurs_item_id"] = spurs_id
			sl["tabard_item_id"] = tabard_id
			sl["spurs_degraded"] = false

			# Equip gilded_masterwork spurs on active mount in live MountedCombatSim when mounted!
			if mounted_sim != null and mounted_sim.has_slot(slot_id):
				var mst := mounted_sim.get_slot_state(slot_id)
				var active_mid := int(mst.get("active_mount_id", 0))
				if active_mid != 0:
					mounted_sim.equip_mount_gear(slot_id, active_mid, "spurs", "gilded_masterwork")

			dubbing_log.append({
				"dubbing_id": dub_id,
				"slot_id": slot_id,
				"commandery_id": cid,
				"order_id": String(cmd["order_id"]),
				"rank": RANK_KNIGHT_BACHELOR,
				"spurs_item_id": spurs_id,
				"tabard_item_id": tabard_id,
				"day": current_day,
			})
			var n_r := _emit_notice_event(slot_id, "Promoted", int(cmd["settlement_id"]),
				"ACCOLADE! %s dubbed Knight-Bachelor of %s — Gilded Spurs & Consecrated Order Tabard bestowed!" % [
					String(sl["display_name"]), String(cmd["order_name"])
				], true)
			return {
				"ok": true,
				"action": action,
				"dubbing_id": dub_id,
				"rank": RANK_KNIGHT_BACHELOR,
				"spurs_item_id": spurs_id,
				"tabard_item_id": tabard_id,
				"honor_bp": int(sl["honor_bp"]),
				"notice_routed": n_r,
			}

		"promote_banneret":
			if int(sl["rank_index"]) < 2:
				return {"ok": false, "error": "must_be_knight_bachelor"}
			if int(sl["rank_index"]) >= 3:
				return {"ok": false, "error": "already_banneret_or_higher"}
			if int(sl["honor_bp"]) < int((RANK_SPECS[RANK_KNIGHT_BANNERET] as Dictionary)["honor_req_bp"]):
				return {"ok": false, "error": "insufficient_honor_for_banneret", "honor_bp": int(sl["honor_bp"])}
			if int(sl["vows_upheld_total"]) < 1:
				return {"ok": false, "error": "must_uphold_vow_for_banneret"}

			sl["rank"] = RANK_KNIGHT_BANNERET
			sl["rank_index"] = 3
			sl["honor_bp"] = mini(MAX_HONOR_BP, int(sl["honor_bp"]) + 650)
			var blade_name := String(args.get("blade_name", "Oathkeeper of %s" % String(cmd["settlement_name"])))
			var blade_id := _mint_chivalric_item(
				slot_id, cmd, "chivalry_oath_blade",
				blade_name,
				"steel", ["chivalry", "oath_blade", "named_sword", String(cmd["order_id"])],
				"Consecrated Named Oath-Blade presented upon elevation to Knight-Banneret of %s." % String(cmd["order_name"]),
				1450.0, 1.8
			)
			sl["oath_blade_item_id"] = blade_id
			var n_r := _emit_notice_event(slot_id, "Promoted", int(cmd["settlement_id"]),
				"SQUARE BANNER RAISED! %s elevated to Knight-Banneret of %s with Named Oath-Blade '%s'!" % [
					String(sl["display_name"]), String(cmd["order_name"]), blade_name
				], true)
			return {
				"ok": true,
				"action": action,
				"rank": RANK_KNIGHT_BANNERET,
				"oath_blade_item_id": blade_id,
				"blade_name": blade_name,
				"honor_bp": int(sl["honor_bp"]),
				"notice_routed": n_r,
			}

		"elevate_grand_commander":
			if int(sl["rank_index"]) < 3:
				return {"ok": false, "error": "must_be_knight_banneret"}
			if int(sl["honor_bp"]) < int((RANK_SPECS[RANK_GRAND_COMMANDER] as Dictionary)["honor_req_bp"]):
				return {"ok": false, "error": "insufficient_honor_for_grand_commander", "honor_bp": int(sl["honor_bp"])}
			if int(sl["duels_won"]) < 1:
				return {"ok": false, "error": "must_win_lists_duel_for_grand_commander"}
			sl["rank"] = RANK_GRAND_COMMANDER
			sl["rank_index"] = 4
			cmd["grand_commander_slot"] = slot_id
			var n_r := _emit_notice_event(slot_id, "OfficeGranted", int(cmd["settlement_id"]),
				"CHAPTER SEAL GRANTED! %s seated at the head of the Round Table as Grand Commander of %s!" % [
					String(sl["display_name"]), String(cmd["commandery_name"])
				], true)
			return {
				"ok": true,
				"action": action,
				"rank": RANK_GRAND_COMMANDER,
				"commandery_id": cid,
				"honor_bp": int(sl["honor_bp"]),
				"notice_routed": n_r,
			}

		_:
			return {"ok": false, "error": "unknown_vigil_action:%s" % action}


# ==============================================================================
# Command 3: Sworn Chivalric Vows & Ceremonial `oath_broken_degradation`
# ==============================================================================

func _cmd_manage_vow(slot_id: int, args: Dictionary) -> Dictionary:
	var vow_id := String(args["vow_id"]).strip_edges().to_lower()
	if not CHIVALRIC_VOWS.has(vow_id):
		return {"ok": false, "error": "unknown_chivalric_vow:%s" % vow_id}
	var action := String(args["action"]).strip_edges().to_lower()
	var vspec: Dictionary = CHIVALRIC_VOWS[vow_id]
	var sl: Dictionary = slots[slot_id]
	var cid := int(sl["commandery_id"])
	var setl_id := int((commanderies[cid] as Dictionary)["settlement_id"]) if commanderies.has(cid) else 4101
	var place_name := String((commanderies[cid] as Dictionary)["commandery_name"]) if commanderies.has(cid) else "Chapter Hall"

	match action:
		"swear_vow":
			if bool(sl["oathbreaker"]):
				return {"ok": false, "error": "oathbreaker_cannot_swear_vows"}
			if int(sl["rank_index"]) < 2:
				return {"ok": false, "error": "must_be_dubbed_knight_to_swear_vow"}
			var active_v: Array = sl["active_vows"]
			if vow_id in active_v:
				return {"ok": false, "error": "vow_already_sworn"}
			active_v.append(vow_id)
			var vseq := next_vow_seq
			next_vow_seq += 1
			var rec_id := _alloc_id64(VOW_ID_TAG, slot_id, vseq)
			sl["honor_bp"] = mini(MAX_HONOR_BP, int(sl["honor_bp"]) + int(vspec["honor_bonus_bp"]) / 2)
			vow_log.append({
				"vow_record_id": rec_id, "slot_id": slot_id, "vow_id": vow_id,
				"action": "sworn", "day": current_day,
			})
			var n_r := _emit_notice_deed(slot_id, "Consecrate", setl_id,
				"%s swore the binding %s upon their Order banner: \"%s\"" % [
					String(sl["display_name"]), String(vspec["label"]), String(vspec["tenet"])
				])
			return {
				"ok": true,
				"action": action,
				"vow_record_id": rec_id,
				"vow_id": vow_id,
				"honor_bp": int(sl["honor_bp"]),
				"combat_bonus_bp": effective_combat_bonus_bp(slot_id),
				"notice_routed": n_r,
			}

		"uphold_vow":
			if bool(sl["oathbreaker"]):
				return {"ok": false, "error": "oathbreaker_cannot_uphold_vow"}
			var active_v: Array = sl["active_vows"]
			if not (vow_id in active_v):
				return {"ok": false, "error": "vow_not_sworn"}
			var up_map: Dictionary = sl["upheld_vow_counts"]
			up_map[vow_id] = int(up_map.get(vow_id, 0)) + 1
			sl["vows_upheld_total"] = int(sl["vows_upheld_total"]) + 1
			var h_gain := int(vspec["uphold_honor_bp"])
			sl["honor_bp"] = mini(MAX_HONOR_BP, int(sl["honor_bp"]) + h_gain)

			var tithe_cp := 0
			if vow_id == "vow_of_poverty_tithe" and int(sl["coin_cp"]) >= 30:
				tithe_cp = 30
				sl["coin_cp"] = int(sl["coin_cp"]) - tithe_cp
				sl["tithes_paid_cp"] = int(sl["tithes_paid_cp"]) + tithe_cp
				if commanderies.has(cid):
					(commanderies[cid] as Dictionary)["alms_chest_cp"] = int((commanderies[cid] as Dictionary)["alms_chest_cp"]) + tithe_cp
				total_tithes_donated_cp += tithe_cp

			var deed_str := String(args.get("deed_note", "upheld_%s" % vow_id))
			vow_log.append({
				"slot_id": slot_id, "vow_id": vow_id, "action": "upheld",
				"deed_note": deed_str, "honor_gain_bp": h_gain, "tithe_cp": tithe_cp, "day": current_day,
			})
			var n_r := _emit_notice_deed(slot_id, "Spared" if vow_id == "vow_of_mercy" else "Consecrate", setl_id,
				"%s upheld %s (%s) — Knightly Honor rises to %d bp!" % [
					String(sl["display_name"]), String(vspec["label"]), deed_str, int(sl["honor_bp"])
				])
			return {
				"ok": true,
				"action": action,
				"vow_id": vow_id,
				"honor_bp": int(sl["honor_bp"]),
				"vows_upheld_total": int(sl["vows_upheld_total"]),
				"tithe_cp": tithe_cp,
				"combat_bonus_bp": effective_combat_bonus_bp(slot_id),
				"notice_routed": n_r,
			}

		"break_vow":
			var active_v: Array = sl["active_vows"]
			if not (vow_id in active_v):
				return {"ok": false, "error": "vow_not_sworn"}
			var violation := String(args.get("violation_deed", String(vspec["violation_deed"])))
			return _execute_oath_broken_degradation(slot_id, vow_id, violation, setl_id, place_name)

		_:
			return {"ok": false, "error": "unknown_vow_action:%s" % action}


func _execute_oath_broken_degradation(
	slot_id: int,
	vow_id: String,
	violation_deed: String,
	setl_id: int,
	place_name: String
) -> Dictionary:
	var sl: Dictionary = slots[slot_id]
	var dseq := next_degradation_seq
	next_degradation_seq += 1
	var deg_id := _alloc_id64(DEGRADATION_ID_TAG, slot_id, dseq)

	var honor_before := int(sl["honor_bp"])
	var honor_after := maxi(0, honor_before - OATHBREAKER_HONOR_PENALTY_BP)
	sl["honor_bp"] = honor_after
	sl["oathbreaker"] = true
	sl["degradation_count"] = int(sl["degradation_count"]) + 1
	sl["rank"] = RANK_DEGRADED
	sl["rank_index"] = -1
	(sl["active_vows"] as Array).clear()
	(sl["broken_vows"] as Array).append({
		"degradation_id": deg_id,
		"vow_id": vow_id,
		"violation_deed": violation_deed,
		"honor_before_bp": honor_before,
		"honor_after_bp": honor_after,
		"day": current_day,
	})

	# 1. Physically strip & break ALL promoted $i64 Knightly Regalia in ItemLedger (Spurs, Tabard, Oath-Blade)!
	var degraded_item_ids: Array[int] = []
	for key_i: String in ["spurs_item_id", "tabard_item_id", "oath_blade_item_id"]:
		var iid := int(sl.get(key_i, 0))
		if iid != 0:
			_degrade_chivalric_item(slot_id, iid, place_name, violation_deed)
			degraded_item_ids.append(iid)
	sl["spurs_degraded"] = true

	# Strip gilded spurs from live MountedCombatSim mount if mounted!
	if mounted_sim != null and mounted_sim.has_slot(slot_id):
		var mst := mounted_sim.get_slot_state(slot_id)
		var mid := int(mst.get("active_mount_id", 0))
		if mid != 0:
			mounted_sim.equip_mount_gear(slot_id, mid, "spurs", "none")

	# 2. Invert & Deface the Knight's HeraldryGenerator Escutcheon (Medieval Abatement of Honour!)
	var arms: Dictionary = sl["arms"]
	arms["inverted"] = true
	arms["defaced"] = true
	arms["abatement"] = "escutcheon_reversed_oathbreaker"
	var orig_blazon := String(arms.get("blazon", ""))
	if not orig_blazon.contains("[REVERSED & DEFACED"):
		arms["blazon"] = "%s [REVERSED & DEFACED — OATHBREAKER]" % orig_blazon
	var inv_img := render_oathbreaker_escutcheon_image(arms, 64, 76)
	var inv_sha := HeraldryGenerator.image_sha256(inv_img)
	sl["escutcheon_inverted"] = true
	sl["escutcheon_defaced"] = true
	sl["escutcheon_sha256"] = inv_sha

	# 3. Record ecclesiastical perjury censure in live ReligionMythsSim strictly for `slot_id` when attached!
	var perjury_censured := false
	if religion_sim != null:
		_ensure_orthodox_faith()
		if orthodox_faith_id != 0 and religion_sim.has_slot(slot_id):
			var acc := religion_sim.accuse_heresy(
				slot_id,
				orthodox_faith_id,
				int(sl["person_id"]),
				setl_id,
				"oath_broken_degradation: violated %s (%s)" % [vow_id, violation_deed],
				String(sl["display_name"]),
				88
			)
			perjury_censured = bool(acc.get("ok", false))

	# 4. Emit NoticeFeed Proclamation of Infamy strictly for `slot_id` (0 bleed to other co-op slots!)
	var n_betray := _emit_notice_deed(slot_id, "Betray", setl_id,
		"INFAMY [oath_broken_degradation]! %s violated %s (%s) — Gilded Spurs hacked off, escutcheon hung inverted (-4000 bp honor)!" % [
			String(sl["display_name"]), vow_id, violation_deed
		])
	var n_expel := _emit_notice_event(slot_id, "Expulsion", setl_id,
		"DEGRADED FROM CHIVALRY! Heralds proclaim %s a Forsworn Oathbreaker throughout %s; arms reversed & broken!" % [
			String(sl["display_name"]), place_name
		], true)

	degradation_log.append({
		"degradation_id": deg_id,
		"slot_id": slot_id,
		"vow_id": vow_id,
		"violation_deed": violation_deed,
		"honor_delta_bp": honor_after - honor_before,
		"degraded_item_ids": degraded_item_ids,
		"escutcheon_sha256": inv_sha,
		"day": current_day,
	})

	return {
		"ok": true,
		"event_code": "oath_broken_degradation",
		"degradation_id": deg_id,
		"slot_id": slot_id,
		"vow_id": vow_id,
		"violation_deed": violation_deed,
		"honor_before_bp": honor_before,
		"honor_after_bp": honor_after,
		"honor_delta_bp": honor_after - honor_before,
		"rank": RANK_DEGRADED,
		"spurs_degraded": true,
		"degraded_item_ids": degraded_item_ids,
		"escutcheon_inverted": true,
		"escutcheon_defaced": true,
		"escutcheon_sha256": inv_sha,
		"perjury_censured": perjury_censured,
		"notice_betray": n_betray,
		"notice_expulsion": n_expel,
	}


# ==============================================================================
# Command 4 & 5: Judicial Trial by Combat (`TrialSim` + `M9DirectionalCombat` + `MountedCombatSim`)
# ==============================================================================

func _cmd_demand_trial_by_combat(slot_id: int, args: Dictionary) -> Dictionary:
	var cid := int(args["commandery_id"])
	if not commanderies.has(cid):
		return {"ok": false, "error": "unknown_commandery_id"}
	var fight_mode := String(args["fight_mode"]).strip_edges().to_lower()
	if fight_mode != "self" and fight_mode != "champion":
		return {"ok": false, "error": "invalid_fight_mode:%s" % fight_mode}

	var cmd: Dictionary = commanderies[cid]
	var sl: Dictionary = slots[slot_id]

	# STRICT NEGATIVE CONTROL: Dishonored Oathbreakers are DENIED Sworn Champion substitution!
	if fight_mode == "champion" and bool(sl["oathbreaker"]):
		return {"ok": false, "error": "oathbreaker_must_fight_alone"}

	var juris := String(args.get("jurisdiction", "crown_watch"))
	var bounty_cp := 0
	var has_charges := false
	if trial_sim != null:
		var ts := trial_sim.get_slot_status(slot_id)
		bounty_cp = int(ts.get("bounty_cp", 0))
		has_charges = bool(ts.get("wanted", false)) or bounty_cp > 0 or int(ts.get("active_crime_count", 0)) > 0
	else:
		bounty_cp = int(args.get("bounty_cp", 0))
		has_charges = bounty_cp > 0
	if not has_charges:
		return {"ok": false, "error": "no_criminal_charges_for_lists"}

	if int(sl["coin_cp"]) < LISTS_DEPOSIT_CP:
		return {"ok": false, "error": "insufficient_coin_cp"}
	sl["coin_cp"] = int(sl["coin_cp"]) - LISTS_DEPOSIT_CP
	sl["lists_deposits_cp"] = int(sl["lists_deposits_cp"]) + LISTS_DEPOSIT_CP
	cmd["treasury_cp"] = int(cmd["treasury_cp"]) + LISTS_DEPOSIT_CP
	total_lists_deposits_cp += LISTS_DEPOSIT_CP

	# Ensure live TrialSim docket is open for this accused slot so the Lists bout renders a real judicial verdict!
	var trial_id := 0
	if trial_sim != null:
		if not trial_sim.active_trials_by_slot.has(slot_id):
			var judge_spec := {
				"judge_id": 700 + (cid & 0xFF),
				"name": "High Marshal of %s" % String(cmd["settlement_name"]),
				"culture_id": "hearthfolk",
				"honest": 70,
				"cruel": 10,
				"greedy": -40,
				"lawful": 85,
			}
			var witnesses := [{
				"witness_id": 5000 + slot_id * 10 + 1,
				"name": "Crown Bailiff",
				"hops": 0,
				"confidence": 230,
				"distortion": 5,
				"credibility": 1.2,
			}]
			var ev_items := [{
				"item_id": "writ_felony_%d" % slot_id,
				"label": "Sealed Indictment Writ",
				"weight": 18.0,
			}]
			var bt := trial_sim.begin_trial(slot_id, juris, judge_spec, witnesses, ev_items, "surrender", current_tick)
			if bool(bt.get("ok", false)):
				trial_id = int((bt["trial"] as Dictionary)["trial_id"])
		else:
			trial_id = int((trial_sim.active_trials_by_slot[slot_id] as Dictionary)["trial_id"])

	# Resolve Champion identity if `fight_mode == "champion"`
	var champion_slot := -1
	var champion_name := String(sl["display_name"])
	if fight_mode == "champion":
		var req_champ_slot := int(args.get("champion_slot", -1))
		if req_champ_slot >= 0 and has_slot(req_champ_slot) and req_champ_slot != slot_id:
			var csl: Dictionary = slots[req_champ_slot]
			if bool(csl["oathbreaker"]):
				return {"ok": false, "error": "oathbreaker_cannot_serve_as_champion"}
			champion_slot = req_champ_slot
			champion_name = String(csl["display_name"])
		else:
			champion_name = String(args.get("champion_name", String(cmd["champion_name"])))
		sl["champion_substitutions"] = int(sl["champion_substitutions"]) + 1

	var dseq := next_duel_seq
	next_duel_seq += 1
	var duel_id := _alloc_id64(TRIAL_DUEL_ID_TAG, slot_id, dseq)
	var weapon_id := String(args.get("weapon_id", "wpn.blade.long"))
	if combat_sim != null and not combat_sim.weapons.has(weapon_id):
		weapon_id = "wpn.blade.long"
	var bout_mode := String(args.get("bout_mode", "mounted_joust" if (mounted_sim != null and not bool(sl["oathbreaker"])) else "foot_lists"))
	var opp_name := String(args.get("opponent_name", "Crown Champion Sir Vane" if bool(sl["oathbreaker"]) else "Prosecutor's Champion Sir Malric"))
	var opp_weapon := String(args.get("opponent_weapon_id", "wpn.polearm.halberd" if bool(sl["oathbreaker"]) else "wpn.blade.arming"))
	if combat_sim != null and not combat_sim.weapons.has(opp_weapon):
		opp_weapon = "wpn.blade.arming"

	var drec := {
		"duel_id": duel_id,
		"slot_id": slot_id,
		"commandery_id": cid,
		"settlement_id": int(cmd["settlement_id"]),
		"jurisdiction": juris,
		"trial_id": trial_id,
		"bounty_at_challenge_cp": bounty_cp,
		"fight_mode": fight_mode,
		"bout_mode": bout_mode,
		"champion_slot": champion_slot,
		"champion_name": champion_name,
		"weapon_id": weapon_id,
		"opponent_name": opp_name,
		"opponent_weapon_id": opp_weapon,
		"status": "scheduled",
		"event_code": "",
		"trial_verdict": "",
		"winner": "",
		"joust_pass": {},
		"exchanges": [],
		"used_live_m9_combat": false,
		"used_live_mounted_combat": false,
		"used_live_trial_sim": trial_sim != null,
		"day": current_day,
	}
	duels[duel_id] = drec
	cmd["duels_hosted"] = int(cmd["duels_hosted"]) + 1

	var n_r := _emit_notice_event(slot_id, "Duel", int(cmd["settlement_id"]),
		"TRUMPETS IN THE LISTS! %s demanded Judicial Trial by Combat (%s: %s vs %s) at %s!" % [
			String(sl["display_name"]), fight_mode, champion_name, opp_name, String(cmd["settlement_name"])
		], true)
	return {
		"ok": true,
		"duel_id": duel_id,
		"trial_id": trial_id,
		"fight_mode": fight_mode,
		"champion_name": champion_name,
		"opponent_name": opp_name,
		"bounty_cp": bounty_cp,
		"notice_routed": n_r,
	}


func _cmd_resolve_lists_bout(slot_id: int, args: Dictionary) -> Dictionary:
	var duel_id := int(args["duel_id"])
	if not duels.has(duel_id):
		return {"ok": false, "error": "unknown_duel_id"}
	var drec: Dictionary = duels[duel_id]
	if int(drec["slot_id"]) != slot_id:
		return {"ok": false, "error": "duel_owned_by_other_slot"}
	if String(drec["status"]) != "scheduled":
		return {"ok": false, "error": "duel_already_resolved"}

	var sl: Dictionary = slots[slot_id]
	var cid := int(drec["commandery_id"])
	var setl_id := int(drec["settlement_id"])
	var is_oathbreaker := bool(sl["oathbreaker"])
	var champ_slot := int(drec["champion_slot"])
	var fighter_bonus_bp := effective_combat_bonus_bp(champ_slot if champ_slot >= 0 else slot_id)
	if String(drec["fight_mode"]) == "champion" and champ_slot < 0:
		# Sworn Order Champion carries full Knight-Banneret + Order duel prowess!
		fighter_bonus_bp = maxi(fighter_bonus_bp, 3400)

	# 1. Optional Mounted Couched-Lance Opening Pass via live MountedCombatSim!
	var joust_bonus_dmg := 0.0
	var used_live_mounted := false
	if mounted_sim != null and String(drec["bout_mode"]) == "mounted_joust" and not is_oathbreaker:
		if not mounted_sim.has_slot(slot_id):
			mounted_sim.register_slot(slot_id, {"riding_skill": 78.0})
		var mst := mounted_sim.get_slot_state(slot_id)
		var mid := int(mst.get("active_mount_id", 0))
		if mid == 0:
			var rm := mounted_sim.register_mount(slot_id, "warhorse", "Destrier of %s" % String(sl["display_name"]))
			if bool(rm.get("ok", false)):
				mid = int(rm["mount_id"])
				mounted_sim.equip_mount_gear(slot_id, mid, "spurs", "gilded_masterwork")
				mounted_sim.equip_mount_gear(slot_id, mid, "stirrups", "high_cantle_war")
				mounted_sim.mount_up(slot_id, mid)
		if mid != 0:
			mounted_sim.accelerate_mount(slot_id, "gallop", 2.0)
			mounted_sim.accelerate_mount(slot_id, "gallop", 2.0)
			var cr := mounted_sim.couch_lance(slot_id, "lance")
			if bool(cr.get("ok", false)):
				var lr := mounted_sim.resolve_couched_lance(slot_id, "lists_opp_%d" % (duel_id & 0xFFFF))
				if bool(lr.get("ok", false)):
					used_live_mounted = true
					joust_bonus_dmg = clampf(float(lr.get("final_damage", 24.0)) * 0.45, 10.0, 38.0)
					drec["joust_pass"] = {
						"speed_mps": float(lr.get("impact_speed_mps", 0.0)),
						"velocity_mult": float(lr.get("velocity_mult", 1.0)),
						"lance_damage": snappedf(joust_bonus_dmg, 0.1),
						"shattered": bool(lr.get("lance_shattered", false)),
					}

	# 2. Live Multi-Exchange Directional Duel on canonical M9DirectionalCombat!
	var csim: M9DirectionalCombat = combat_sim if combat_sim != null else M9DirectionalCombat.new(world_seed & 0x7FFFFFFF)
	var opp_id := "lists_opp_%d" % (duel_id & 0xFFFF)
	var opp_key := "slot:%d:%s" % [slot_id, opp_id]
	var defender_hp := 72.0 if is_oathbreaker else (112.0 + float(maxi(0, fighter_bonus_bp)) * 0.008)
	var opp_hp := 135.0 if is_oathbreaker else 92.0
	var hero_stance := "guard" if is_oathbreaker else "press"
	var opp_stance := "press" if is_oathbreaker else "guard"

	if csim.has_slot(slot_id):
		csim.unregister_slot(slot_id)
	csim.register_slot(slot_id, {
		"weapon_id": String(drec["weapon_id"]),
		"stance": hero_stance,
		"combat_style": "directional",
		"hp": defender_hp,
		"stamina": 75.0 if is_oathbreaker else 115.0,
		"poise": 34.0 if is_oathbreaker else 62.0,
	})
	csim.register_opponent(slot_id, opp_id, {
		"weapon_id": String(drec["opponent_weapon_id"]),
		"stance": opp_stance,
		"combat_style": "directional",
		"hp": maxf(20.0, opp_hp - joust_bonus_dmg),
		"stamina": 120.0 if is_oathbreaker else 95.0,
		"poise": 68.0 if is_oathbreaker else 46.0,
	})

	var dirs := ["LEFT", "OVERHEAD", "RIGHT", "THRUST"]
	var exchanges: Array[Dictionary] = []
	var hero_won := false
	for r_idx in range(1, 13):
		var h_st := csim.get_combatant(slot_id)
		var o_st := csim.get_combatant(opp_key)
		if float(h_st["hp"]) <= 0.0 or float(o_st["hp"]) <= 0.0:
			break

		# Reset winded/recover between exchange beats cleanly with deterministic stepping
		csim.step_actor_ticks(slot_id, 45)
		csim.step_actor_ticks(opp_key, 45)
		csim.set_stamina(slot_id, 65.0 if is_oathbreaker else 100.0)
		csim.set_stamina(opp_key, 100.0 if is_oathbreaker else 80.0)

		var d_hero: String = dirs[RealmRng.draw_int_range(world_seed, duel_id & 0xFFFF, RealmRng.STREAM_POL_BATTLE, r_idx * 7, slot_id, 0, 3)]
		var d_opp: String = dirs[RealmRng.draw_int_range(world_seed, (duel_id & 0xFFFF) + 33, RealmRng.STREAM_POL_BATTLE, r_idx * 11, slot_id, 0, 3)]
		var opp_guards_match := is_oathbreaker and (r_idx % 2 == 1)
		var hero_guards_match := (not is_oathbreaker) and (r_idx % 2 == 1)

		# Hero/Champion exchange against Prosecutor's Champion
		if opp_guards_match:
			csim.set_guard(opp_key, d_hero, true)
		else:
			csim.clear_guard(opp_key)
		var h_atk := csim.start_attack(slot_id, d_hero, (not is_oathbreaker) and (r_idx % 3 == 0))
		if bool(h_atk.get("ok", false)) and (not is_oathbreaker) and r_idx == 2:
			var alt_d := "THRUST" if d_hero != "THRUST" else "OVERHEAD"
			csim.feint_into(slot_id, alt_d)
		var h_res := csim.resolve_strike(slot_id, opp_key, null, -1, true)
		exchanges.append({
			"round": r_idx,
			"attacker": String(drec["champion_name"]),
			"dir": d_hero,
			"outcome": String(h_res.get("outcome", "exchange")),
			"hp_damage": snappedf(float(h_res.get("hp_damage", 0.0)), 0.1),
		})
		if float(csim.get_combatant(opp_key)["hp"]) <= 0.0:
			break

		# Prosecutor's Champion counter-exchange!
		csim.step_actor_ticks(slot_id, 40)
		csim.step_actor_ticks(opp_key, 40)
		if hero_guards_match:
			csim.set_guard(slot_id, d_opp, true)
		else:
			csim.clear_guard(slot_id)
		var o_atk := csim.start_attack(opp_key, d_opp, is_oathbreaker)
		if bool(o_atk.get("ok", false)):
			var o_res := csim.resolve_strike(opp_key, slot_id, null, -1, true)
			exchanges.append({
				"round": r_idx,
				"attacker": String(drec["opponent_name"]),
				"dir": d_opp,
				"outcome": String(o_res.get("outcome", "exchange")),
				"hp_damage": snappedf(float(o_res.get("hp_damage", 0.0)), 0.1),
			})

	var final_hero_hp := float(csim.get_combatant(slot_id).get("hp", 0.0))
	var final_opp_hp := float(csim.get_combatant(opp_key).get("hp", 0.0))
	hero_won = (final_opp_hp <= 0.0) or (final_hero_hp > final_opp_hp)

	# 3. Deliver Legal TrialSim Verdict (`trial_by_combat_acquitted` vs `trial_by_combat_defeated`)!
	var event_code := "trial_by_combat_acquitted" if hero_won else "trial_by_combat_defeated"
	var trial_verdict := "acquitted" if hero_won else "gaol_sentence"
	var remaining_bounty := 0
	var wanted_after := false
	if trial_sim != null and trial_sim.active_trials_by_slot.has(slot_id):
		var tr_dict: Dictionary = trial_sim.active_trials_by_slot[slot_id]
		if hero_won:
			tr_dict["ordeal_result"] = "won"
			tr_dict["defense_mitigation"] = float(tr_dict["defense_mitigation"]) + 150.0
		else:
			tr_dict["ordeal_result"] = "lost"
			tr_dict["prosecution_bonus"] = float(tr_dict["prosecution_bonus"]) + 65.0
		var r_tr := trial_sim.resolve_trial(slot_id)
		if bool(r_tr.get("ok", false)):
			trial_verdict = String(r_tr.get("verdict", trial_verdict))
		var post_ts := trial_sim.get_slot_status(slot_id)
		remaining_bounty = int(post_ts.get("bounty_cp", 0))
		wanted_after = bool(post_ts.get("wanted", false))

	if hero_won:
		sl["duels_won"] = int(sl["duels_won"]) + 1
		sl["honor_bp"] = mini(MAX_HONOR_BP, int(sl["honor_bp"]) + 950)
		if champ_slot >= 0 and has_slot(champ_slot):
			var csl: Dictionary = slots[champ_slot]
			csl["duels_won"] = int(csl["duels_won"]) + 1
			csl["honor_bp"] = mini(MAX_HONOR_BP, int(csl["honor_bp"]) + 650)
	else:
		sl["duels_lost"] = int(sl["duels_lost"]) + 1
		sl["honor_bp"] = maxi(0, int(sl["honor_bp"]) - 1200)

	drec["status"] = "resolved"
	drec["event_code"] = event_code
	drec["trial_verdict"] = trial_verdict
	drec["winner"] = String(drec["champion_name"]) if hero_won else String(drec["opponent_name"])
	drec["hero_final_hp"] = snappedf(final_hero_hp, 0.1)
	drec["opponent_final_hp"] = snappedf(final_opp_hp, 0.1)
	drec["exchanges"] = exchanges
	drec["used_live_m9_combat"] = true
	drec["used_live_mounted_combat"] = used_live_mounted
	drec["remaining_bounty_cp"] = remaining_bounty
	drec["wanted_after"] = wanted_after

	lists_log.append({
		"duel_id": duel_id,
		"slot_id": slot_id,
		"commandery_id": cid,
		"fight_mode": String(drec["fight_mode"]),
		"event_code": event_code,
		"trial_verdict": trial_verdict,
		"winner": String(drec["winner"]),
		"exchanges": exchanges.size(),
		"used_mounted": used_live_mounted,
		"day": current_day,
	})

	var n_ev := "Pardon" if hero_won else "Verdict"
	var n_text := (
		"VINDICATED BY STEEL! %s won Judicial Trial by Combat (%s) — Acquitted, bounty cleared to 0 cp & honor restored!"
		% [String(drec["champion_name"]), event_code]
	) if hero_won else (
		"STRUCK DOWN IN THE LISTS! %s fell in Judicial Trial by Combat (%s) — Convicted (%s)!"
		% [String(drec["champion_name"]), event_code, trial_verdict]
	)
	var n_r := _emit_notice_event(slot_id, n_ev, setl_id, n_text, true)

	return {
		"ok": true,
		"duel_id": duel_id,
		"event_code": event_code,
		"hero_won": hero_won,
		"winner": String(drec["winner"]),
		"trial_verdict": trial_verdict,
		"remaining_bounty_cp": remaining_bounty,
		"wanted_after": wanted_after,
		"hero_final_hp": snappedf(final_hero_hp, 0.1),
		"opponent_final_hp": snappedf(final_opp_hp, 0.1),
		"exchange_count": exchanges.size(),
		"used_live_m9_combat": true,
		"used_live_mounted_combat": used_live_mounted,
		"honor_bp": int(sl["honor_bp"]),
		"notice_routed": n_r,
	}


# ==============================================================================
# Zero-Drift Fixed-Point Copper Accounting Audit
# ==============================================================================

func audit_copper_accounting() -> Dictionary:
	var sum_fees := 0
	var sum_stipends := 0
	var sum_tithes := 0
	var sum_deposits := 0
	for sl_id: int in _sorted_int_keys(slots):
		var s: Dictionary = slots[sl_id]
		sum_fees += int(s["fees_paid_cp"])
		sum_stipends += int(s["stipends_earned_cp"])
		sum_tithes += int(s["tithes_paid_cp"])
		sum_deposits += int(s["lists_deposits_cp"])
	var sum_alms_chests := 0
	for cid: int in _sorted_int_keys(commanderies):
		sum_alms_chests += int((commanderies[cid] as Dictionary)["alms_chest_cp"])
	var fee_drift := absi(sum_fees - total_fees_collected_cp)
	var stip_drift := absi(sum_stipends - total_stipends_paid_cp)
	var tithe_drift := absi(sum_tithes - total_tithes_donated_cp) + absi(sum_alms_chests - total_tithes_donated_cp)
	var dep_drift := absi(sum_deposits - total_lists_deposits_cp)
	var total_drift := fee_drift + stip_drift + tithe_drift + dep_drift
	return {
		"ok": total_drift == 0,
		"total_drift_cp": total_drift,
		"total_fees_cp": total_fees_collected_cp,
		"total_stipends_cp": total_stipends_paid_cp,
		"total_tithes_cp": total_tithes_donated_cp,
		"total_lists_deposits_cp": total_lists_deposits_cp,
	}


# ==============================================================================
# ItemLedger $i64 Minting, Physical Degradation & NoticeFeed Helpers
# ==============================================================================

func _mint_chivalric_item(
	slot_id: int,
	cmd: Dictionary,
	loot_id: String,
	display_name: String,
	material: String,
	tags: Array,
	doc: String,
	val_cp: float,
	weight_kg: float
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return _alloc_id64(DUBBING_ID_TAG, slot_id, next_dubbing_seq + tags.size() + 17)
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"commandery_id": int(cmd["commandery_id"]),
		"order_id": String(cmd["order_id"]),
		"material": material,
		"tags": tags,
		"uses": ["chivalry", "regalia"],
		"doc": doc,
		"value": val_cp,
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, loot_id, loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(cmd["sovereign_patron"]),
		"origin_settlement": String(cmd["settlement_name"]),
		"display_name": display_name,
		"weight_kg": weight_kg,
		"volume_l": 1.2,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": String(cmd["commandery_name"]),
	})
	item.promote(
		"chivalric_order_regalia",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		String(cmd["commandery_name"])
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _degrade_chivalric_item(slot_id: int, item_id: int, place_name: String, violation_deed: String) -> void:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return
	var item: ItemModel = item_ledger.get_item(slot_id, item_id)
	if item == null:
		return
	var sl: Dictionary = slots[slot_id]
	var max_hits := maxi(400, int(item.condition.get("max_durability_hits", 400)))
	item.apply_wear(
		max_hits + 100,
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		place_name,
		"Stripped & ceremonially shattered upon oath_broken_degradation (%s)" % violation_deed
	)
	item.condition["degraded_broken"] = true
	item.condition["state"] = "broken"
	if not ("degraded_broken" in item.quirks):
		item.quirks.append("degraded_broken")
	var tags: Array = item.craft_profile.get("tags", [])
	if not ("degraded_broken" in tags):
		tags.append("degraded_broken")
	item.craft_profile["tags"] = tags
	item.custom_name = "[DEGRADED & BROKEN] %s" % item.display_name
	item.display_name = item.custom_name


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x6A << 56) | _notice_seq,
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


func _emit_notice_deed(slot_id: int, deed_kind: String, settlement_id: int, text: String) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_deed(slot_id, deed_kind, {
		"event_id": (0x6B << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.84,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var realms_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		realms_out.append((realms[rid] as Dictionary).duplicate(true))

	var cmds_out: Array = []
	for cid: int in _sorted_int_keys(commanderies):
		cmds_out.append((commanderies[cid] as Dictionary).duplicate(true))

	var duels_out: Array = []
	for did: int in _sorted_int_keys(duels):
		duels_out.append((duels[did] as Dictionary).duplicate(true))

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
		"orthodox_faith_id": orthodox_faith_id,
		"orthodox_faith_name": orthodox_faith_name,
		"next_commandery_seq": next_commandery_seq,
		"next_vow_seq": next_vow_seq,
		"next_vigil_seq": next_vigil_seq,
		"next_duel_seq": next_duel_seq,
		"next_dubbing_seq": next_dubbing_seq,
		"next_degradation_seq": next_degradation_seq,
		"notice_seq": _notice_seq,
		"total_fees_collected_cp": total_fees_collected_cp,
		"total_stipends_paid_cp": total_stipends_paid_cp,
		"total_tithes_donated_cp": total_tithes_donated_cp,
		"total_lists_deposits_cp": total_lists_deposits_cp,
		"realms": realms_out,
		"commanderies": cmds_out,
		"realm_borders": realm_borders.duplicate(true),
		"slots": slots_out,
		"duels": duels_out,
		"vigil_log": vigil_log.duplicate(true),
		"dubbing_log": dubbing_log.duplicate(true),
		"vow_log": vow_log.duplicate(true),
		"degradation_log": degradation_log.duplicate(true),
		"lists_log": lists_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Atomically restores `ChivalricOrderSim` state from `export_state_dict()`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_chivalry_format"}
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

	if not (d.get("commanderies") is Array) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_required_tables"}

	var new_realms: Dictionary = {}
	for rv in (d.get("realms", []) as Array):
		if rv is Dictionary:
			var rd: Dictionary = (rv as Dictionary).duplicate(true)
			new_realms[int(rd["id"])] = rd

	var new_cmds: Dictionary = {}
	for cv in (d["commanderies"] as Array):
		if not (cv is Dictionary):
			return {"ok": false, "error": "invalid_commandery_row"}
		var cd: Dictionary = (cv as Dictionary).duplicate(true)
		new_cmds[int(cd["commandery_id"])] = cd

	var new_duels: Dictionary = {}
	for dv in (d.get("duels", []) as Array):
		if dv is Dictionary:
			var dd: Dictionary = (dv as Dictionary).duplicate(true)
			new_duels[int(dd["duel_id"])] = dd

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
	current_year = maxi(1, int(d.get("current_year", 105)))
	chronicle_bound = bool(d.get("chronicle_bound", false))
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	orthodox_faith_id = int(d.get("orthodox_faith_id", 0))
	orthodox_faith_name = String(d.get("orthodox_faith_name", "Chivalric Vigil Communion"))
	next_commandery_seq = maxi(1, int(d.get("next_commandery_seq", 1)))
	next_vow_seq = maxi(1, int(d.get("next_vow_seq", 1)))
	next_vigil_seq = maxi(1, int(d.get("next_vigil_seq", 1)))
	next_duel_seq = maxi(1, int(d.get("next_duel_seq", 1)))
	next_dubbing_seq = maxi(1, int(d.get("next_dubbing_seq", 1)))
	next_degradation_seq = maxi(1, int(d.get("next_degradation_seq", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	total_fees_collected_cp = int(d.get("total_fees_collected_cp", 0))
	total_stipends_paid_cp = int(d.get("total_stipends_paid_cp", 0))
	total_tithes_donated_cp = int(d.get("total_tithes_donated_cp", 0))
	total_lists_deposits_cp = int(d.get("total_lists_deposits_cp", 0))
	realms = new_realms
	commanderies = new_cmds
	realm_borders = _copy_dict_array(d.get("realm_borders", []))
	slots = new_slots
	duels = new_duels
	vigil_log = _copy_dict_array(d.get("vigil_log", []))
	dubbing_log = _copy_dict_array(d.get("dubbing_log", []))
	vow_log = _copy_dict_array(d.get("vow_log", []))
	degradation_log = _copy_dict_array(d.get("degradation_log", []))
	lists_log = _copy_dict_array(d.get("lists_log", []))
	command_history = _copy_dict_array(d.get("command_history", []))
	return {"ok": true, "state_hash": state_hash()}


static func _copy_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if raw is Array:
		for item in (raw as Array):
			if item is Dictionary:
				out.append((item as Dictionary).duplicate(true))
	return out


## Packs this `ChivalricOrderSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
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
		"game_build": "realmgdx-chivalric-orders",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "chivalric_orders_state",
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


## Unpacks & restores a `ChivalricOrderSim` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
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
	var sim := ChivalricOrderSim.new(wseed)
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
