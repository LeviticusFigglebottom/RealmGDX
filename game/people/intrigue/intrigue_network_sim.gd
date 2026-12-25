class_name IntrigueNetworkSim
extends RefCounted
## Courtly Intrigue, Spy Networks, Blackmail Dossiers & Secret Societies Engine
## natively inside `game/people/intrigue/` for REALM: Living World (`RealmGDX`).
##
## Built strictly on canonical Step 0 `RealmRng`, `CommandOps`, `GameCommand`, `NoticeFeed`,
## `SaveGame` Format-3 (`NOTB` mixed chunk), live C++ `Chronicle` GDExtension, `NotablesV2Sim`
## 8-axis traits (`Honest`/`Loyal`/`Ambitious`/`Greedy`), `HeraldryGenerator` noble house seals,
## `TrialSim` court indictments, plus optional `DisguiseSim`, `StealthSim`, and `MindMagicSim` hooks.
##
## Core Pillars (100% pure fixed-point integer arithmetic — ZERO float drift!):
##   1. Live Chronicle Spy Ring & 3 Secret Societies (`The Velvet Quill`, `The Iron Key`, `The Gilded Mask`):
##      - Anchors to real C++ `Chronicle` realms, settlements & `$i64` notables.
##      - Trait-modulated susceptibility (`low Honest/Loyal` + `high Greedy/Ambitious` = recruitable;
##        `high Honest` + `high Loyal` = refuses cleanly with `incorruptible_target` & reports approach!).
##   2. Secret Leverage Dossiers (4 Scandal Kinds: `embezzlement`, `treason_cipher`, `heresy_patronage`, `illicit_pact`):
##      - Bound to real `$i64` Chronicle notable IDs + Rule-of-Tincture `HeraldryGenerator` noble house wax seals!
##   3. 3 Strategic Resolutions + Counter-Espionage:
##      - Blackmail (`intrigue_blackmail`): hush-gold OR coerced Council Vote (escalating resentment & blowback!).
##      - Public Exposure (`intrigue_expose_dossier`): triggers live `TrialSim` indictment, strips target
##        reputation, broadcasts `NoticeFeed` court scandal & enforces `already_exposed` anti-double-use guard!
##      - Counter-Espionage (`intrigue_counter_sweep`): uncovers rival player's mole inside your court and either
##        arrests them OR turns them into a Double-Agent feeding poisoned disinformation back to the rival!
##   4. Strict 2-Player (`slot 0` vs `slot 1`) competing spymaster isolation across 5 `CommandOps`.
##   5. Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO `to_dict`/`from_dict`,
##      ZERO `var_to_bytes`, ZERO raw RNG, ZERO player singletons) packed into `SaveGame` Format-3 `.rlmsav`.

const SCHEMA_FORMAT := "realm-courtly-intrigue/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const MAX_SLOT := 254

## Trait index aliases matching `NotablesV2Sim` / SIM_CONTRACT §7.1 exact storage order:
## ["bold", "kind", "honest", "greedy", "pious", "ambitious", "loyal", "hot"]
const T_BOLD := 0
const T_KIND := 1
const T_HONEST := 2
const T_GREEDY := 3
const T_PIOUS := 4
const T_AMBITIOUS := 5
const T_LOYAL := 6
const T_HOT := 7

const RECRUIT_THRESHOLD_BPS := 4200
const INCORRUPTIBLE_HONEST_MIN := 45
const INCORRUPTIBLE_LOYAL_MIN := 45
const MAX_LODGES := 3
const DEFAULT_PLANT_BRIBE_CP := 45
const OVER_SQUEEZE_RESENTMENT_BPS := 7500

## 3 Covert Secret Society Lodges
const LODGE_CATALOG := {
	"velvet_quill": {
		"id": "velvet_quill",
		"name": "The Velvet Quill",
		"motto": "Ink Outlives Iron",
		"specialty": "forged_seals_and_blackmail",
		"gather_bonus_bps": 1200,
		"blackmail_gold_bonus_bps": 2000,
		"sweep_bonus_bps": 300,
		"resentment_relief_bps": 200,
		"banner_primary": "gules",
		"banner_metal": "or",
	},
	"iron_key": {
		"id": "iron_key",
		"name": "The Iron Key",
		"motto": "Every Gate Yields to Patience",
		"specialty": "counter_espionage_and_dead_drops",
		"gather_bonus_bps": 600,
		"blackmail_gold_bonus_bps": 500,
		"sweep_bonus_bps": 1800,
		"resentment_relief_bps": 150,
		"banner_primary": "sable",
		"banner_metal": "argent",
	},
	"gilded_mask": {
		"id": "gilded_mask",
		"name": "The Gilded Mask",
		"motto": "No Face, Every Seat",
		"specialty": "coerced_votes_and_conclaves",
		"gather_bonus_bps": 800,
		"blackmail_gold_bonus_bps": 1000,
		"sweep_bonus_bps": 700,
		"resentment_relief_bps": 900,
		"banner_primary": "purpure",
		"banner_metal": "or",
	},
}

const LODGE_ORDER: Array[String] = ["velvet_quill", "iron_key", "gilded_mask"]

## Exact 4 Scandal Kinds bound to Leverage Dossiers, TrialSim crimes & NoticeFeed events
const SCANDAL_CATALOG := {
	"embezzlement": {
		"id": "embezzlement",
		"label": "Crown Treasury Embezzlement",
		"short_label": "Embezzlement",
		"severity": 3,
		"crime_deed": "Theft",
		"base_hush_gold_cp": 180,
		"trial_fine_cp": 220,
		"rep_loss_bps": 3500,
		"vote_weight": 2,
		"base_resentment_bps": 2200,
		"cipher_tag": "LEDGER-SKIM",
		"summary": "Altered toll ledgers and siphoned granary tithes bound to private coffers.",
	},
	"treason_cipher": {
		"id": "treason_cipher",
		"label": "Treasonous Cipher Correspondence",
		"short_label": "Treason Cipher",
		"severity": 5,
		"crime_deed": "Betray",
		"base_hush_gold_cp": 320,
		"trial_fine_cp": 420,
		"rep_loss_bps": 6500,
		"vote_weight": 4,
		"base_resentment_bps": 3400,
		"cipher_tag": "SHADOW-DISPATCH",
		"summary": "Encrypted pigeon dispatches betraying garrison rotations to a rival court.",
	},
	"heresy_patronage": {
		"id": "heresy_patronage",
		"label": "Clandestine Heresy Patronage",
		"short_label": "Heresy Patronage",
		"severity": 4,
		"crime_deed": "Desecrate",
		"base_hush_gold_cp": 240,
		"trial_fine_cp": 300,
		"rep_loss_bps": 5000,
		"vote_weight": 3,
		"base_resentment_bps": 2800,
		"cipher_tag": "FORBIDDEN-RITE",
		"summary": "Secret stipends and cellar sanctuary granted to a proscribed splinter sect.",
	},
	"illicit_pact": {
		"id": "illicit_pact",
		"label": "Illicit Foreign Border Pact",
		"short_label": "Illicit Pact",
		"severity": 4,
		"crime_deed": "Accuse",
		"base_hush_gold_cp": 260,
		"trial_fine_cp": 340,
		"rep_loss_bps": 5500,
		"vote_weight": 3,
		"base_resentment_bps": 2900,
		"cipher_tag": "SECRET-TREATY",
		"summary": "Unratified shadow treaty trading frontier customs rights for dynastic backing.",
	},
}

const SCANDAL_ORDER: Array[String] = [
	"embezzlement",
	"treason_cipher",
	"heresy_patronage",
	"illicit_pact",
]

const VALID_BLACKMAIL_DEMANDS: Array[String] = ["hush_gold", "coerced_vote", "both"]
const VALID_SWEEP_RESOLUTIONS: Array[String] = ["arrest", "turn_double_agent"]

## Exact 5 Slot-Scoped CommandOps (Route.SIM)
const INTRIGUE_COMMANDS := [
	[&"intrigue_plant_agent", ["settlement_id", "target_notable_id"], {"settlement_id": TYPE_INT, "target_notable_id": TYPE_INT}],
	[&"intrigue_gather_intel", ["agent_id", "target_notable_id", "scandal_kind"], {"agent_id": TYPE_INT, "target_notable_id": TYPE_INT, "scandal_kind": TYPE_STRING}],
	[&"intrigue_blackmail", ["dossier_id", "demand_kind"], {"dossier_id": TYPE_INT, "demand_kind": TYPE_STRING}],
	[&"intrigue_expose_dossier", ["dossier_id"], {"dossier_id": TYPE_INT}],
	[&"intrigue_counter_sweep", ["settlement_id", "resolution"], {"settlement_id": TYPE_INT, "resolution": TYPE_STRING}],
]

# ==============================================================================
# SIMULATION STATE (PURE FIXED-POINT INTEGER — ZERO FLOAT DRIFT)
# ==============================================================================

var world_seed: int = 7474747474747474
var current_tick: int = 1440
var current_day: int = 1
var current_year: int = 310
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

var notice_feed: NoticeFeed = null
var trial_sim: TrialSim = null
var disguise_sim: DisguiseSim = null
var stealth_sim: StealthSim = null
var mind_magic_sim: MindMagicSim = null

# Shared world tables anchored to live C++ Chronicle
var realms: Dictionary = {}          # int realm_id -> Dictionary
var settlements: Dictionary = {}     # int settlement_id -> Dictionary
var notables: Dictionary = {}        # int notable_id -> Dictionary
var house_seals: Dictionary = {}     # int house_key_id -> HeraldryGenerator arms Dictionary

# Active secret society lodges (up to 3)
var lodges: Dictionary = {}          # String lodge_id -> Dictionary

# Global indexed espionage registries ($i64 int IDs -> Dictionary)
var agents: Dictionary = {}          # int agent_id -> Dictionary
var dossiers: Dictionary = {}        # int dossier_id -> Dictionary

# Strictly isolated per-slot spymaster ledgers (int slot 0..254 -> Dictionary)
var slots: Dictionary = {}

# Append-only audit & chronicle feeds
var scandal_log: Array[Dictionary] = []
var counter_intel_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Deterministic monotonic counters
var next_agent_seq: int = 1
var next_dossier_seq: int = 1
var next_lodge_seq: int = 1
var next_event_seq: int = 1
var next_vote_seq: int = 1


func _init(p_world_seed: int = 7474747474747474, p_start_tick: int = 1440, p_start_year: int = 310) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_world_seed
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _init:220")
	current_tick = maxi(0, p_start_tick)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _init:221")
	current_day = maxi(1, current_tick / 1440)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _init:222")
	current_year = maxi(1, p_start_year)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _init:223")
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var zzt := Time.get_ticks_usec()
	var all_ok := true
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd ensure_commands_registered:228")
	for row: Array in INTRIGUE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, CommandOps.Route.SIM, row[1] as Array, row[2] as Dictionary):
			all_ok = false
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd ensure_commands_registered:231")
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	var zzt := Time.get_ticks_usec()
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _sorted_int_keys:240")
	for k in d.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _sorted_int_keys:242")
	out.sort()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _sorted_int_keys:243")
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _sorted_str_keys:248")
	for k in d.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _sorted_str_keys:250")
	out.sort()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _sorted_str_keys:251")
	return out


## Allocates a guaranteed > 2^53 positive 64-bit integer ID so Format-3 JSON always exercises `$i64`!
func _alloc_i64_id(tag: String, seq: int, hi_bit: int = 60) -> int:
	var zzt := Time.get_ticks_usec()
	var eid := RealmRng.hash_string("%s:%d:%d" % [tag, seq, current_tick])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _alloc_i64_id:257")
	var mix := RealmRng.draw_u64(world_seed, eid, RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _alloc_i64_id:258")
	var mask := (1 << hi_bit) - 1
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _alloc_i64_id:259")
	return (1 << hi_bit) | (mix & mask)


# ==============================================================================
# CANONICAL SYSTEM ATTACHMENTS
# ==============================================================================

func attach_notice_feed(nf: NoticeFeed) -> void:
	var zzt := Time.get_ticks_usec()
	notice_feed = nf
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd attach_notice_feed:268")
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_trial_sim(ts: TrialSim) -> void:
	var zzt := Time.get_ticks_usec()
	trial_sim = ts


func attach_disguise_sim(ds: DisguiseSim) -> void:
	var zzt := Time.get_ticks_usec()
	disguise_sim = ds


func attach_stealth_sim(ss: StealthSim) -> void:
	var zzt := Time.get_ticks_usec()
	stealth_sim = ss


func attach_mind_magic_sim(mm: MindMagicSim) -> void:
	var zzt := Time.get_ticks_usec()
	mind_magic_sim = mm


# ==============================================================================
# SLOT LIFECYCLE (MULTIPLAYER_READY — STRICT 2-PLAYER ISOLATION)
# ==============================================================================

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	home_settlement_id: int = 0,
	start_coin_cp: int = 400,
	culture_id: String = "imperial"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Spymaster_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "imperial"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"home_settlement_id": home_settlement_id,
		"coin_cp": start_coin_cp,
		"influence_pts": 100,
		"spy_heat_bps": 0,
		"counter_intel_prestige": 0,
		"lodge_id": "",
		"agent_ids": [],              # Array[int] ($i64)
		"turned_asset_ids": [],       # Array[int] ($i64) rival moles turned into double-agents by this slot!
		"dossier_ids": [],            # Array[int] ($i64)
		"coerced_votes": [],          # Array[Dictionary]
		"blackmail_gold_earned_cp": 0,
		"scandals_exposed": 0,
		"moles_arrested": 0,
		"moles_turned": 0,
		"poisoned_intel_fed": 0,
		"poisoned_intel_suffered": 0,
		"rejected_approaches": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func has_slot(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return slots.has(player_slot)


func get_slot_state(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(player_slot):
		return {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_slot_state:354")
	return (slots[player_slot] as Dictionary).duplicate(true)


func slot_hash(player_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not slots.has(player_slot):
		return ""
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd slot_hash:360")
	return RealmRng.hash_variant(slots[player_slot])


func advance_days(days: int) -> void:
	var zzt := Time.get_ticks_usec()
	if days <= 0:
		return
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd advance_days:366")
	current_day += days
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd advance_days:367")
	current_tick += days * 1440
	# Gradually cool spy heat by 250 bps/day
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd advance_days:369")
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		st["spy_heat_bps"] = maxi(0, int(st["spy_heat_bps"]) - days * 250)


# ==============================================================================
# 1. LIVE C++ CHRONICLE & HERALDRY COURT ANCHORING
# ==============================================================================

## Computes deterministic fixed-point susceptibility in [0, 10000] bps from a notable's 8 traits.
## Low Honest + Low Loyal + High Greedy + High Ambitious => high susceptibility.
## High Honest + High Loyal => staunchly incorruptible!
static func compute_recruitment_susceptibility_bps(traits: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t_honest := clampi(int(traits[T_HONEST]) if traits.size() > T_HONEST else 0, -100, 100)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:383")
	var t_greedy := clampi(int(traits[T_GREEDY]) if traits.size() > T_GREEDY else 0, -100, 100)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:384")
	var t_ambitious := clampi(int(traits[T_AMBITIOUS]) if traits.size() > T_AMBITIOUS else 0, -100, 100)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:385")
	var t_loyal := clampi(int(traits[T_LOYAL]) if traits.size() > T_LOYAL else 0, -100, 100)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:386")
	var t_pious := clampi(int(traits[T_PIOUS]) if traits.size() > T_PIOUS else 0, -100, 100)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:387")
	var t_bold := clampi(int(traits[T_BOLD]) if traits.size() > T_BOLD else 0, -100, 100)

	# Hard incorruptibility principle: staunchly Honest & Loyal notables NEVER take bribes!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:390")
	var is_incorruptible := (t_honest >= INCORRUPTIBLE_HONEST_MIN and t_loyal >= INCORRUPTIBLE_LOYAL_MIN)

	# Fixed-point integer susceptibility (baseline 4500 bps):
	#   +Greedy (+32 bps/pt), +Ambitious (+26 bps/pt), -Honest (-34 bps/pt), -Loyal (-32 bps/pt), -Pious (-8 bps/pt), +Bold (+4 bps/pt)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:394")
	var raw := 4500 + t_greedy * 32 + t_ambitious * 26 - t_honest * 34 - t_loyal * 32 - t_pious * 8 + t_bold * 4
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:395")
	var score := clampi(raw, 0, BPS_SCALE)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:396")
	if is_incorruptible:
		score = mini(score, 1400)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd compute_recruitment_susceptibility_bps:399")
	return {
		"susceptibility_bps": score,
		"incorruptible": is_incorruptible,
		"recruitable": (not is_incorruptible) and score >= RECRUIT_THRESHOLD_BPS,
		"honest": t_honest,
		"loyal": t_loyal,
		"greedy": t_greedy,
		"ambitious": t_ambitious,
	}


## Anchors spy-network courts directly onto a live C++ `Chronicle` GDExtension world!
## Loads real realms, settlements, `$i64` notables (with 8-axis traits), and generates
## verifiable Rule-of-Tincture `HeraldryGenerator` noble house seals for every house/realm.
func sync_from_chronicle(chronicle: Object, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:416")
	for req_m: String in ["get_realms", "get_settlements", "get_notables"]:
		if not chronicle.has_method(req_m):
			return {"ok": false, "error": "invalid_chronicle_missing:%s" % req_m}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:420")
	var not_limit := clampi(int(opts.get("notable_limit", 48)), 6, 128)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:421")
	var data_dir := String(opts.get("data_dir", ""))

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:423")
	var ch_seed := int(chronicle.call(&"get_seed")) if chronicle.has_method(&"get_seed") else world_seed
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:424")
	var ch_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:425")
	var ch_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:426")
	var ch_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:427")
	if ch_tick > 0:
		current_tick = maxi(current_tick, ch_tick)
		current_day = maxi(1, current_tick / 1440)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:430")
	if ch_year > 0:
		current_year = maxi(current_year, ch_year)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:433")
	var raw_realms: Variant = chronicle.call(&"get_realms")
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:434")
	var raw_setts: Variant = chronicle.call(&"get_settlements")
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:435")
	var raw_nots: Variant = chronicle.call(&"get_notables", not_limit)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:436")
	if not (raw_realms is Array) or not (raw_setts is Array) or not (raw_nots is Array):
		return {"ok": false, "error": "chronicle_non_array_tables"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:438")
	if (raw_setts as Array).is_empty() or (raw_nots as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_world"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:441")
	realms.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:442")
	settlements.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:443")
	notables.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:444")
	house_seals.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:445")
	chronicle_bound = true
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:446")
	chronicle_state_hash = ch_hash

	# 1. Load living realms + generate faction heraldry
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:449")
	var sorted_realms: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:450")
	for rv in (raw_realms as Array):
		if rv is Dictionary and (rv as Dictionary).has("id"):
			sorted_realms.append(rv as Dictionary)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:453")
	sorted_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:455")
	for rd: Dictionary in sorted_realms:
		var rid := int(rd["id"])
		var rname := String(rd.get("name", "Realm %d" % rid))
		var cap_id := int(rd.get("capital", 0))
		var cid := "imperial"
		if cap_id != 0 and chronicle.has_method(&"get_site_descriptor"):
			var sd_v: Variant = chronicle.call(&"get_site_descriptor", cap_id)
			if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sd_v as Dictionary)["culture"]), data_dir)
		var r_arms := HeraldryGenerator.generate_for_faction(rd, ch_seed, cid, {"data_dir": data_dir})
		house_seals[rid] = r_arms
		realms[rid] = {
			"id": rid,
			"name": rname,
			"alive": bool(rd.get("alive", true)),
			"leader_id": int(rd.get("leader", 0)),
			"capital_id": cap_id,
			"culture_id": cid,
			"council_seats": 7,
			"arms_hash": String(r_arms.get("arms_hash", "")),
		}

	# 2. Load settlements (anchored courts)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:478")
	var sorted_setts: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:479")
	for sv in (raw_setts as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			sorted_setts.append(sv as Dictionary)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:482")
	sorted_setts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:484")
	for sd: Dictionary in sorted_setts:
		var sid := int(sd["id"])
		var owner_rid := int(sd.get("owner", 0))
		var cid := String((realms.get(owner_rid, {}) as Dictionary).get("culture_id", "imperial"))
		if chronicle.has_method(&"get_site_descriptor"):
			var sdesc: Variant = chronicle.call(&"get_site_descriptor", sid)
			if sdesc is Dictionary and (sdesc as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sdesc as Dictionary)["culture"]), data_dir)
		settlements[sid] = {
			"id": sid,
			"name": String(sd.get("name", "Court %d" % sid)),
			"owner_realm_id": owner_rid,
			"culture_id": cid,
			"population": maxi(60, int(sd.get("population", 220))),
			"security_bps": 4500,
			"sweep_count": 0,
			"scandal_count": 0,
			"chronicle_bound": true,
		}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:504")
	var fallback_sid := _sorted_int_keys(settlements)[0]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:505")
	var fallback_rid := _sorted_int_keys(realms)[0] if not realms.is_empty() else 1

	# 3. Load real Chronicle notables + bind authentic HeraldryGenerator house seals
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:508")
	var sorted_nots: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:509")
	for nv in (raw_nots as Array):
		if nv is Dictionary and (nv as Dictionary).has("id"):
			sorted_nots.append(nv as Dictionary)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:512")
	sorted_nots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:514")
	for nd: Dictionary in sorted_nots:
		var raw_nid := int(nd["id"])
		# Preserve live Chronicle ID (guaranteed unique); ensure high-bit `$i64` alias key too
		var nid := raw_nid
		var traits_arr: Array[int] = []
		var t_src: Variant = nd.get("traits", [])
		if t_src is PackedInt32Array or t_src is Array:
			for x in t_src:
				traits_arr.append(clampi(int(x), -100, 100))
		while traits_arr.size() < 8:
			traits_arr.append(0)

		var pname := String(nd.get("name", "Lord %d" % (nid & 0xFFFF))).strip_edges()
		var parts := pname.split(" ", false)
		var house_surname := parts[-1] if parts.size() >= 2 else pname
		var house_name := "House %s" % house_surname
		var res_sid := int(nd.get("residence", fallback_sid))
		if not settlements.has(res_sid):
			res_sid = fallback_sid
		var liege_rid := int(nd.get("liege", int((settlements[res_sid] as Dictionary)["owner_realm_id"])))
		if liege_rid == 0:
			liege_rid = fallback_rid
		var cid := String((settlements[res_sid] as Dictionary).get("culture_id", "imperial"))

		var arms := HeraldryGenerator.generate_arms(ch_seed, nid, cid, {
			"data_dir": data_dir,
			"entity_kind": "dynasty",
			"entity_name": house_name,
		})
		house_seals[nid] = arms
		var susc := compute_recruitment_susceptibility_bps(traits_arr)

		notables[nid] = {
			"id": nid,
			"chronicle_id": raw_nid,
			"chronicle_i64_tag": (1 << 58) | (RealmRng.draw_u64(ch_seed, nid, RealmRng.STREAM_SYS_ID_SALT, 1, 0) & 0x03FFFFFFFFFFFFFF),
			"name": pname,
			"house_name": house_name,
			"role": String(nd.get("role", "noble")),
			"settlement_id": res_sid,
			"realm_id": liege_rid,
			"culture_id": cid,
			"traits": traits_arr,
			"susceptibility_bps": int(susc["susceptibility_bps"]),
			"incorruptible": bool(susc["incorruptible"]),
			"reputation_bps": 7200,
			"resentment_bps": 0,
			"scandal_count": 0,
			"indicted": false,
			"coerced_by_slot": -1,
			"reports_filed": 0,
			"house_seal": arms,
			"origin_source": "chronicle_live",
		}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd sync_from_chronicle:569")
	return {
		"ok": true,
		"chronicle_hash": ch_hash,
		"realms_loaded": realms.size(),
		"settlements_loaded": settlements.size(),
		"notables_loaded": notables.size(),
		"house_seals_generated": house_seals.size(),
	}


## Registers or updates a specific court notable anchored to an existing settlement (with full 8-axis traits
## & authentic `HeraldryGenerator` noble house seal). Useful for deterministic trait-archetype scenarios.
func register_court_notable(spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := int(spec.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:583")
	if not settlements.has(sid):
		return {"ok": false, "error": "unknown_settlement_id"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:585")
	var sett: Dictionary = settlements[sid]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:586")
	var rid := int(spec.get("realm_id", int(sett["owner_realm_id"])))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:587")
	var cid := String(spec.get("culture_id", String(sett.get("culture_id", "imperial"))))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:588")
	var nid := int(spec.get("id", 0))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:589")
	if nid == 0:
		nid = _alloc_i64_id("notable:%d:%s" % [sid, String(spec.get("name", "CourtNoble"))], notables.size() + 1, 59)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:592")
	var traits_arr: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:593")
	var t_in: Variant = spec.get("traits", null)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:594")
	if t_in is Array:
		for ti in mini(8, (t_in as Array).size()):
			traits_arr[ti] = clampi(int((t_in as Array)[ti]), -100, 100)
	elif t_in is Dictionary:
		var td: Dictionary = t_in
		traits_arr[T_BOLD] = clampi(int(td.get("bold", 0)), -100, 100)
		traits_arr[T_KIND] = clampi(int(td.get("kind", 0)), -100, 100)
		traits_arr[T_HONEST] = clampi(int(td.get("honest", 0)), -100, 100)
		traits_arr[T_GREEDY] = clampi(int(td.get("greedy", 0)), -100, 100)
		traits_arr[T_PIOUS] = clampi(int(td.get("pious", 0)), -100, 100)
		traits_arr[T_AMBITIOUS] = clampi(int(td.get("ambitious", 0)), -100, 100)
		traits_arr[T_LOYAL] = clampi(int(td.get("loyal", 0)), -100, 100)
		traits_arr[T_HOT] = clampi(int(td.get("hot", 0)), -100, 100)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:608")
	var pname := String(spec.get("name", "Lord Vance")).strip_edges()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:609")
	var parts := pname.split(" ", false)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:610")
	var hname := String(spec.get("house_name", "House %s" % (parts[-1] if parts.size() >= 2 else pname)))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:611")
	var arms := HeraldryGenerator.generate_arms(world_seed, nid, cid, {
		"entity_kind": "dynasty",
		"entity_name": hname,
	})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:615")
	house_seals[nid] = arms
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:616")
	var susc := compute_recruitment_susceptibility_bps(traits_arr)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:618")
	notables[nid] = {
		"id": nid,
		"chronicle_id": nid,
		"chronicle_i64_tag": nid if nid > RealmRng.MAX_JSON_SAFE_INT else _alloc_i64_id("nc_tag:%d" % nid, notables.size() + 1, 58),
		"name": pname,
		"house_name": hname,
		"role": String(spec.get("role", "chancellor")),
		"settlement_id": sid,
		"realm_id": rid,
		"culture_id": cid,
		"traits": traits_arr,
		"susceptibility_bps": int(susc["susceptibility_bps"]),
		"incorruptible": bool(susc["incorruptible"]),
		"reputation_bps": clampi(int(spec.get("reputation_bps", 7500)), 0, BPS_SCALE),
		"resentment_bps": 0,
		"scandal_count": 0,
		"indicted": false,
		"coerced_by_slot": -1,
		"reports_filed": 0,
		"house_seal": arms,
		"origin_source": String(spec.get("origin_source", "chronicle_court")),
	}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd register_court_notable:640")
	return {"ok": true, "notable_id": nid, "notable": get_notable(nid)}


func get_notable(notable_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not notables.has(notable_id):
		return {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_notable:646")
	return (notables[notable_id] as Dictionary).duplicate(true)


func get_settlement(settlement_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not settlements.has(settlement_id):
		return {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_settlement:652")
	return (settlements[settlement_id] as Dictionary).duplicate(true)


func get_agent(agent_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not agents.has(agent_id):
		return {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_agent:658")
	return (agents[agent_id] as Dictionary).duplicate(true)


## Returns an agent view strictly sanitized for `viewer_slot` — hides whether a rival's mole
## was secretly turned into a double-agent by an opposing spymaster!
func get_agent_view_for_slot(viewer_slot: int, agent_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not agents.has(agent_id):
		return {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_agent_view_for_slot:666")
	var ag: Dictionary = (agents[agent_id] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_agent_view_for_slot:667")
	var owner := int(ag["owner_slot"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_agent_view_for_slot:668")
	var handler := int(ag["turned_by_slot"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_agent_view_for_slot:669")
	if viewer_slot == owner and bool(ag["double_agent"]) and handler != viewer_slot:
		# Unwitting owner sees the mole as still loyally active!
		ag["status"] = "active"
		ag["double_agent"] = false
		ag["turned_by_slot"] = -1
		ag["apparent_loyalty"] = "loyal"
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_agent_view_for_slot:675")
	return ag


func get_dossier(dossier_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not dossiers.has(dossier_id):
		return {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd get_dossier:681")
	return (dossiers[dossier_id] as Dictionary).duplicate(true)


func list_settlement_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	return _sorted_int_keys(settlements)


func list_notable_ids() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	return _sorted_int_keys(notables)


# ==============================================================================
# 2. SECRET SOCIETIES (UP TO 3 COVERT LODGES)
# ==============================================================================

func form_secret_lodge(player_slot: int, lodge_id: String, headquarters_settlement_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd form_secret_lodge:699")
	var lid := lodge_id.strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd form_secret_lodge:700")
	if not LODGE_CATALOG.has(lid):
		return {"ok": false, "error": "unknown_lodge_id:%s" % lid}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd form_secret_lodge:702")
	if not settlements.has(headquarters_settlement_id):
		return {"ok": false, "error": "unknown_settlement_id"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd form_secret_lodge:705")
	var st: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd form_secret_lodge:706")
	if not lodges.has(lid):
		if lodges.size() >= MAX_LODGES:
			return {"ok": false, "error": "max_secret_lodges_reached"}
		var spec: Dictionary = LODGE_CATALOG[lid]
		var lseq := next_lodge_seq
		next_lodge_seq += 1
		var lodge_i64 := _alloc_i64_id("lodge:%s" % lid, lseq, 60)
		var l_arms := HeraldryGenerator.generate_arms(world_seed, lodge_i64, String(st["culture_id"]), {
			"entity_kind": "society",
			"entity_name": String(spec["name"]),
		})
		lodges[lid] = {
			"lodge_id": lid,
			"lodge_i64_id": lodge_i64,
			"name": String(spec["name"]),
			"motto": String(spec["motto"]),
			"specialty": String(spec["specialty"]),
			"founder_slot": player_slot,
			"headquarters_settlement_id": headquarters_settlement_id,
			"member_slots": [player_slot],
			"founded_day": current_day,
			"seal": l_arms,
		}
	else:
		var lrec: Dictionary = lodges[lid]
		var members: Array = lrec["member_slots"]
		if not (player_slot in members):
			members.append(player_slot)
			members.sort()

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd form_secret_lodge:736")
	st["lodge_id"] = lid
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd form_secret_lodge:737")
	return {"ok": true, "lodge": (lodges[lid] as Dictionary).duplicate(true)}


func _slot_lodge_spec(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(player_slot):
		return {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _slot_lodge_spec:743")
	var lid := String((slots[player_slot] as Dictionary).get("lodge_id", ""))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _slot_lodge_spec:744")
	if lid != "" and LODGE_CATALOG.has(lid):
		return LODGE_CATALOG[lid]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _slot_lodge_spec:746")
	return {}


# ==============================================================================
# 3. COMMANDOPS DISPATCH (5 SLOT-SCOPED VERBS)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd execute_command:756")
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(player_slot: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := CommandOps.check_args(op, args)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd submit_command:761")
	if chk != "":
		return {"ok": false, "error": chk}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd submit_command:763")
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd submit_command:766")
	match op:
		&"intrigue_plant_agent":
			return _cmd_plant_agent(player_slot, args)
		&"intrigue_gather_intel":
			return _cmd_gather_intel(player_slot, args)
		&"intrigue_blackmail":
			return _cmd_blackmail(player_slot, args)
		&"intrigue_expose_dossier":
			return _cmd_expose_dossier(player_slot, args)
		&"intrigue_counter_sweep":
			return _cmd_counter_sweep(player_slot, args)
		_:
			return {"ok": false, "error": "unknown_intrigue_command:%s" % String(op)}


# ==============================================================================
# COMMAND 1: intrigue_plant_agent (Trait-Modulated Recruitment + Incorruptible Guard)
# ==============================================================================

func _cmd_plant_agent(player_slot: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := int(args["settlement_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:787")
	var nid := int(args["target_notable_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:788")
	if not settlements.has(sid):
		return {"ok": false, "error": "unknown_settlement_id"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:790")
	if not notables.has(nid):
		return {"ok": false, "error": "unknown_notable_id"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:793")
	var st: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:794")
	var notable: Dictionary = notables[nid]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:795")
	var bribe_cp := maxi(0, int(args.get("bribe_cp", DEFAULT_PLANT_BRIBE_CP)))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:796")
	if int(st["coin_cp"]) < bribe_cp:
		return {"ok": false, "error": "insufficient_coin"}

	# Prevent duplicate active agent on the exact same notable by the exact same spymaster
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:800")
	for aid: int in _sorted_int_keys(agents):
		var ex: Dictionary = agents[aid]
		if int(ex["owner_slot"]) == player_slot and int(ex["target_notable_id"]) == nid and bool(ex["active"]):
			return {"ok": false, "error": "agent_already_planted_on_notable"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:805")
	var traits: Array = notable["traits"]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:806")
	var eval := compute_recruitment_susceptibility_bps(traits)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:807")
	var susc_bps := int(eval["susceptibility_bps"])

	# Optional DisguiseSim / StealthSim cover bonus (pure integer bps!)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:810")
	var cover_bonus_bps := 0
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:811")
	if disguise_sim != null and bool(args.get("use_disguise", false)):
		var dprof := disguise_sim.get_disguise(player_slot)
		if bool(dprof.get("active", false)) and not bool(dprof.get("blown", false)):
			cover_bonus_bps += clampi(int(round(float(dprof.get("integrity", 0.0)) * 900.0)), 0, 900)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:815")
	if stealth_sim != null:
		var actor_st := stealth_sim.get_actor_slot(player_slot)
		if not actor_st.is_empty():
			cover_bonus_bps += clampi(int(actor_st.get("stealth_skill", 0)) * 6, 0, 600)

	# Optional Lodge affiliation bonus
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:821")
	var lodge_id := String(args.get("lodge_id", String(st.get("lodge_id", "")))).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:822")
	var lspec: Dictionary = LODGE_CATALOG.get(lodge_id, {})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:823")
	var lodge_bonus_bps := int(lspec.get("gather_bonus_bps", 0)) / 3
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:824")
	var bribe_bonus_bps := mini(1800, bribe_cp * 15)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:825")
	var effective_bps := clampi(susc_bps + bribe_bonus_bps + lodge_bonus_bps + (cover_bonus_bps / 2), 0, BPS_SCALE)

	# STRICT NEGATIVE CONTROL: High Honest + High Loyal (or below susceptibility threshold) refuses & reports!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:828")
	if bool(eval["incorruptible"]) or effective_bps < RECRUIT_THRESHOLD_BPS:
		notable["reports_filed"] = int(notable["reports_filed"]) + 1
		var heat_gain := maxi(400, 1600 - cover_bonus_bps)
		st["spy_heat_bps"] = mini(BPS_SCALE, int(st["spy_heat_bps"]) + heat_gain)
		st["rejected_approaches"] = int(st["rejected_approaches"]) + 1
		st["command_seq"] = int(st["command_seq"]) + 1
		_surface_deed(
			player_slot,
			"Bribe",
			sid,
			"%s staunchly refused bribery and reported your covert approach to the court watch!" % String(notable["name"])
		)
		command_history.append({
			"op": "intrigue_plant_agent",
			"player_slot": player_slot,
			"settlement_id": sid,
			"target_notable_id": nid,
			"outcome": "incorruptible_target",
			"reported": true,
			"tick": current_tick,
		})
		return {
			"ok": false,
			"error": "incorruptible_target",
			"reported": true,
			"target_name": String(notable["name"]),
			"susceptibility_bps": susc_bps,
			"effective_bps": effective_bps,
			"heat_delta_bps": heat_gain,
		}

	# Recruitment succeeds — deduct bribe coin and allocate `$i64` covert agent record!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:860")
	st["coin_cp"] = int(st["coin_cp"]) - bribe_cp
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:861")
	var aseq := next_agent_seq
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:862")
	next_agent_seq += 1
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:863")
	var agent_id := _alloc_i64_id("agent:%d:%d:%d" % [player_slot, sid, nid], aseq, 61)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:864")
	var codename := _generate_agent_codename(agent_id, lodge_id)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:865")
	var cover_role := String(args.get("cover_role", "chancery_clerk")).strip_edges()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:866")
	if cover_role == "":
		cover_role = "chancery_clerk"

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:869")
	var cover_strength_bps := clampi(5800 + cover_bonus_bps + int(lspec.get("sweep_bonus_bps", 0)) / 2, 4000, 9600)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:870")
	var agent := {
		"agent_id": agent_id,
		"codename": codename,
		"owner_slot": player_slot,
		"settlement_id": sid,
		"settlement_name": String((settlements[sid] as Dictionary)["name"]),
		"target_notable_id": nid,
		"target_name": String(notable["name"]),
		"target_house": String(notable["house_name"]),
		"cover_role": cover_role,
		"lodge_id": lodge_id,
		"planted_day": current_day,
		"planted_tick": current_tick,
		"bribe_paid_cp": bribe_cp,
		"susceptibility_bps": susc_bps,
		"cover_strength_bps": cover_strength_bps,
		"active": true,
		"status": "active",          # "active" | "arrested" | "double_agent"
		"double_agent": false,
		"turned_by_slot": -1,
		"turned_day": -1,
		"dossiers_gathered": 0,
		"poisoned_reports_sent": 0,
	}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:894")
	agents[agent_id] = agent
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:895")
	(st["agent_ids"] as Array).append(agent_id)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:896")
	st["command_seq"] = int(st["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:898")
	_surface_deed(
		player_slot,
		"Recruit",
		sid,
		"Agent '%s' embedded via %s inside %s (%d%% susceptibility)." % [
			codename, String(notable["name"]), String((settlements[sid] as Dictionary)["name"]), susc_bps / 100
		]
	)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:906")
	command_history.append({
		"op": "intrigue_plant_agent",
		"player_slot": player_slot,
		"settlement_id": sid,
		"target_notable_id": nid,
		"agent_id": agent_id,
		"outcome": "planted",
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_plant_agent:915")
	return {
		"ok": true,
		"player_slot": player_slot,
		"agent_id": agent_id,
		"agent": agent.duplicate(true),
		"susceptibility_bps": susc_bps,
	}


# ==============================================================================
# COMMAND 2: intrigue_gather_intel (Wax-Sealed Dossier OR Turned Double-Agent Poisoned Intel!)
# ==============================================================================

func _cmd_gather_intel(player_slot: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var agent_id := int(args["agent_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:930")
	var target_nid := int(args["target_notable_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:931")
	var scandal_kind := String(args["scandal_kind"]).strip_edges().to_lower()

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:933")
	if not SCANDAL_CATALOG.has(scandal_kind):
		return {"ok": false, "error": "invalid_scandal_kind:%s" % scandal_kind}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:935")
	if not agents.has(agent_id):
		return {"ok": false, "error": "unknown_agent_id"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:937")
	var agent: Dictionary = agents[agent_id]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:938")
	if int(agent["owner_slot"]) != player_slot:
		return {"ok": false, "error": "agent_not_owned_by_slot"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:940")
	if not bool(agent["active"]) or String(agent["status"]) == "arrested":
		return {"ok": false, "error": "agent_not_active"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:942")
	if not notables.has(target_nid):
		return {"ok": false, "error": "unknown_notable_id"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:945")
	var st: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:946")
	var target: Dictionary = notables[target_nid]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:947")
	var scandal: Dictionary = SCANDAL_CATALOG[scandal_kind]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:948")
	var sid := int(agent["settlement_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:949")
	var lspec := _slot_lodge_spec(player_slot)

	# Optional MindMagicSim mental extraction / memory-veil synergy!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:952")
	var mind_bonus_bps := 0
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:953")
	var mind_magic_used := false
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:954")
	if mind_magic_sim != null and bool(args.get("use_mind_magic", false)):
		if not mind_magic_sim.has_slot(player_slot):
			mind_magic_sim.register_slot(player_slot, {"mind_skill": 78, "caster_rank": 5})
		var target_spec := {
			"id": target_nid,
			"name": String(target["name"]),
			"traits": (target["traits"] as Array).duplicate(),
			"rank": 2,
			"ward_strength": 10,
		}
		var cast_r: Dictionary = mind_magic_sim.cast_mind_spell(player_slot, "memory_veil", target_spec, int(target["realm_id"]), {
			"settlement_id": sid,
			"witness_count": 0,
			"culture_id": String(target["culture_id"]),
		})
		if bool(cast_r.get("ok", false)) and bool(cast_r.get("succeeded", false)):
			mind_bonus_bps = 1100
			mind_magic_used = true

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:973")
	var dseq := next_dossier_seq
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:974")
	next_dossier_seq += 1
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:975")
	var dossier_id := _alloc_i64_id("dossier:%d:%d:%s" % [player_slot, target_nid, scandal_kind], dseq, 60)

	# Check whether this agent was secretly TURNED into a Double-Agent by a rival spymaster!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:978")
	var is_poisoned := bool(agent["double_agent"]) and int(agent["turned_by_slot"]) >= 0 and int(agent["turned_by_slot"]) != player_slot
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:979")
	var poison_handler_slot := int(agent["turned_by_slot"]) if is_poisoned else -1

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:981")
	var roll_var := RealmRng.draw_int_range(world_seed, dossier_id, RealmRng.STREAM_POL_PLOT, dseq, 1, -250, 450)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:982")
	var base_conf := 7400 + int(lspec.get("gather_bonus_bps", 0)) + mind_bonus_bps + roll_var
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:983")
	var authenticity_bps := 1200 if is_poisoned else clampi(base_conf, 6200, 9900)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:984")
	var apparent_conf_bps := clampi(base_conf, 6500, 9800)  # Poisoned intel is forged to LOOK convincing!

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:986")
	var house_seal: Dictionary = (target["house_seal"] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:987")
	var dossier := {
		"dossier_id": dossier_id,
		"owner_slot": player_slot,
		"agent_id": agent_id,
		"agent_codename": String(agent["codename"]),
		"settlement_id": sid,
		"settlement_name": String((settlements[sid] as Dictionary)["name"]),
		"realm_id": int(target["realm_id"]),
		"target_notable_id": target_nid,
		"target_chronicle_i64": int(target["chronicle_i64_tag"]),
		"target_name": String(target["name"]),
		"target_house": String(target["house_name"]),
		"scandal_kind": scandal_kind,
		"scandal_label": String(scandal["label"]),
		"cipher_tag": String(scandal["cipher_tag"]),
		"severity": int(scandal["severity"]),
		"crime_deed": String(scandal["crime_deed"]),
		"summary": ("FORGED BAIT — " + String(scandal["summary"])) if is_poisoned else String(scandal["summary"]),
		"apparent_summary": String(scandal["summary"]),
		"house_seal": house_seal,
		"arms_hash": String(house_seal.get("arms_hash", "")),
		"blazon": String(house_seal.get("blazon", "")),
		"authenticity_bps": authenticity_bps,
		"apparent_confidence_bps": apparent_conf_bps,
		"is_poisoned": is_poisoned,
		"poisoned_by_slot": poison_handler_slot,
		"mind_magic_extracted": mind_magic_used,
		"gathered_day": current_day,
		"gathered_tick": current_tick,
		"status": "sealed",       # "sealed" | "blackmailed" | "exposed" | "backfired"
		"exposed": false,
		"blackmail_count": 0,
		"gold_extracted_cp": 0,
		"coerced_vote_active": false,
	}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:1022")
	dossiers[dossier_id] = dossier
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:1023")
	(st["dossier_ids"] as Array).append(dossier_id)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:1024")
	agent["dossiers_gathered"] = int(agent["dossiers_gathered"]) + 1
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:1025")
	st["command_seq"] = int(st["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:1027")
	if is_poisoned:
		agent["poisoned_reports_sent"] = int(agent["poisoned_reports_sent"]) + 1
		st["poisoned_intel_suffered"] = int(st["poisoned_intel_suffered"]) + 1
		if slots.has(poison_handler_slot):
			var hst: Dictionary = slots[poison_handler_slot]
			hst["poisoned_intel_fed"] = int(hst["poisoned_intel_fed"]) + 1
		counter_intel_log.append({
			"kind": "poisoned_disinformation_fed",
			"handler_slot": poison_handler_slot,
			"victim_slot": player_slot,
			"agent_id": agent_id,
			"agent_codename": String(agent["codename"]),
			"dossier_id": dossier_id,
			"scandal_kind": scandal_kind,
			"day": current_day,
		})
		_surface_deed(
			poison_handler_slot,
			"Lie",
			sid,
			"Turned Double-Agent '%s' fed poisoned %s disinformation back to Spymaster Slot %d!" % [
				String(agent["codename"]), String(scandal["short_label"]), player_slot
			]
		)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:1052")
	command_history.append({
		"op": "intrigue_gather_intel",
		"player_slot": player_slot,
		"agent_id": agent_id,
		"target_notable_id": target_nid,
		"dossier_id": dossier_id,
		"scandal_kind": scandal_kind,
		"is_poisoned": is_poisoned,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_gather_intel:1062")
	return {
		"ok": true,
		"player_slot": player_slot,
		"dossier_id": dossier_id,
		"dossier": dossier.duplicate(true),
		"is_poisoned": is_poisoned,
		"poisoned_by_slot": poison_handler_slot,
		"mind_magic_extracted": mind_magic_used,
	}


# ==============================================================================
# COMMAND 3: intrigue_blackmail (Hush-Gold OR Coerced Council Vote + Resentment/Blowback)
# ==============================================================================

func _cmd_blackmail(player_slot: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dossier_id := int(args["dossier_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1079")
	var demand_kind := String(args["demand_kind"]).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1080")
	if not (demand_kind in VALID_BLACKMAIL_DEMANDS):
		return {"ok": false, "error": "invalid_blackmail_demand:%s" % demand_kind}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1082")
	if not dossiers.has(dossier_id):
		return {"ok": false, "error": "unknown_dossier_id"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1085")
	var dos: Dictionary = dossiers[dossier_id]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1086")
	if int(dos["owner_slot"]) != player_slot:
		return {"ok": false, "error": "dossier_not_owned_by_slot"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1088")
	if bool(dos["exposed"]) or String(dos["status"]) == "exposed":
		return {"ok": false, "error": "dossier_already_exposed"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1090")
	if String(dos["status"]) == "backfired":
		return {"ok": false, "error": "dossier_already_backfired"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1093")
	var st: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1094")
	var nid := int(dos["target_notable_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1095")
	var target: Dictionary = notables[nid]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1096")
	var sid := int(dos["settlement_id"])

	# If the dossier was secretly poisoned disinformation from a turned double-agent -> BACKFIRE!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1099")
	if bool(dos["is_poisoned"]):
		dos["status"] = "backfired"
		st["spy_heat_bps"] = mini(BPS_SCALE, int(st["spy_heat_bps"]) + 2800)
		st["influence_pts"] = maxi(0, int(st["influence_pts"]) - 25)
		st["command_seq"] = int(st["command_seq"]) + 1
		var handler := int(dos["poisoned_by_slot"])
		if slots.has(handler):
			(slots[handler] as Dictionary)["counter_intel_prestige"] = int((slots[handler] as Dictionary)["counter_intel_prestige"]) + 35
		_surface_deed(
			player_slot,
			"Betray",
			sid,
			"Blackmail against %s BACKFIRED — the dossier was poisoned disinformation planted by a rival!" % String(target["name"])
		)
		command_history.append({
			"op": "intrigue_blackmail",
			"player_slot": player_slot,
			"dossier_id": dossier_id,
			"demand_kind": demand_kind,
			"outcome": "poisoned_intel_backfire",
			"tick": current_tick,
		})
		return {
			"ok": false,
			"error": "poisoned_intel_backfire",
			"poisoned_by_slot": handler,
			"heat_delta_bps": 2800,
		}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1128")
	var scandal: Dictionary = SCANDAL_CATALOG[String(dos["scandal_kind"])]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1129")
	var lspec := _slot_lodge_spec(player_slot)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1130")
	var squeeze_idx := int(dos["blackmail_count"]) + 1

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1132")
	var gold_cp := 0
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1133")
	var vote_pledged := false
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1134")
	var vote_record := {}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1136")
	var gold_mult_bps := BPS_SCALE + int(lspec.get("blackmail_gold_bonus_bps", 0))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1137")
	var base_gold := (int(scandal["base_hush_gold_cp"]) * gold_mult_bps) / BPS_SCALE
	# Diminishing hush-gold on repeated squeezes (100%, 75%, 55%...)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1139")
	var squeeze_scale_bps := 10000 if squeeze_idx == 1 else (7500 if squeeze_idx == 2 else 5500)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1141")
	if demand_kind == "hush_gold":
		gold_cp = maxi(10, (base_gold * squeeze_scale_bps) / BPS_SCALE)
	elif demand_kind == "coerced_vote":
		vote_pledged = true
	else:  # "both"
		gold_cp = maxi(10, (base_gold * squeeze_scale_bps) / (BPS_SCALE * 2))
		vote_pledged = true

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1149")
	if gold_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) + gold_cp
		st["blackmail_gold_earned_cp"] = int(st["blackmail_gold_earned_cp"]) + gold_cp
		dos["gold_extracted_cp"] = int(dos["gold_extracted_cp"]) + gold_cp

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1154")
	if vote_pledged:
		var vseq := next_vote_seq
		next_vote_seq += 1
		var vote_id := _alloc_i64_id("vote:%d:%d" % [player_slot, nid], vseq, 58)
		vote_record = {
			"vote_id": vote_id,
			"dossier_id": dossier_id,
			"target_notable_id": nid,
			"target_name": String(target["name"]),
			"realm_id": int(target["realm_id"]),
			"vote_weight": int(scandal["vote_weight"]),
			"pledged_day": current_day,
		}
		(st["coerced_votes"] as Array).append(vote_record)
		dos["coerced_vote_active"] = true
		target["coerced_by_slot"] = player_slot
		st["influence_pts"] = int(st["influence_pts"]) + int(scandal["vote_weight"]) * 12

	# Escalate target resentment & blowback risk (mitigated slightly by The Gilded Mask lodge!)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1173")
	var demand_res_extra := 900 if demand_kind == "both" else (300 if demand_kind == "coerced_vote" else 0)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1174")
	var relief := int(lspec.get("resentment_relief_bps", 0))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1175")
	var res_delta := maxi(600, int(scandal["base_resentment_bps"]) + demand_res_extra + (squeeze_idx - 1) * 1400 - relief)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1176")
	target["resentment_bps"] = mini(BPS_SCALE, int(target["resentment_bps"]) + res_delta)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1178")
	var blowback_triggered := int(target["resentment_bps"]) >= OVER_SQUEEZE_RESENTMENT_BPS or squeeze_idx >= 3
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1179")
	var blowback_heat_bps := 0
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1180")
	if blowback_triggered:
		blowback_heat_bps = 1800
		st["spy_heat_bps"] = mini(BPS_SCALE, int(st["spy_heat_bps"]) + blowback_heat_bps)
	else:
		st["spy_heat_bps"] = mini(BPS_SCALE, int(st["spy_heat_bps"]) + 350)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1186")
	dos["blackmail_count"] = squeeze_idx
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1187")
	dos["status"] = "blackmailed"
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1188")
	st["command_seq"] = int(st["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1190")
	_surface_deed(
		player_slot,
		"Threaten",
		sid,
		"Blackmailed %s (%s): +%d cp hush-gold%s (resentment %d%%)." % [
			String(target["name"]),
			String(scandal["short_label"]),
			gold_cp,
			" + Coerced Council Vote" if vote_pledged else "",
			int(target["resentment_bps"]) / 100,
		]
	)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1202")
	command_history.append({
		"op": "intrigue_blackmail",
		"player_slot": player_slot,
		"dossier_id": dossier_id,
		"demand_kind": demand_kind,
		"gold_extracted_cp": gold_cp,
		"vote_pledged": vote_pledged,
		"blowback_triggered": blowback_triggered,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_blackmail:1212")
	return {
		"ok": true,
		"player_slot": player_slot,
		"dossier_id": dossier_id,
		"demand_kind": demand_kind,
		"gold_extracted_cp": gold_cp,
		"vote_pledged": vote_pledged,
		"vote_record": vote_record,
		"target_resentment_bps": int(target["resentment_bps"]),
		"blowback_triggered": blowback_triggered,
		"blowback_heat_bps": blowback_heat_bps,
	}


# ==============================================================================
# COMMAND 4: intrigue_expose_dossier (Live TrialSim Indictment + NoticeFeed Scandal + Anti-Double Guard!)
# ==============================================================================

func _cmd_expose_dossier(player_slot: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dossier_id := int(args["dossier_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1232")
	if not dossiers.has(dossier_id):
		return {"ok": false, "error": "unknown_dossier_id"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1235")
	var dos: Dictionary = dossiers[dossier_id]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1236")
	if int(dos["owner_slot"]) != player_slot:
		return {"ok": false, "error": "dossier_not_owned_by_slot"}
	# STRICT ANTI-DOUBLE-USE GUARD: never allow exposing the same dossier twice!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1239")
	if bool(dos["exposed"]) or String(dos["status"]) == "exposed":
		return {"ok": false, "error": "already_exposed"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1242")
	var st: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1243")
	var nid := int(dos["target_notable_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1244")
	var target: Dictionary = notables[nid]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1245")
	var sid := int(dos["settlement_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1246")
	var scandal: Dictionary = SCANDAL_CATALOG[String(dos["scandal_kind"])]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1247")
	var jurisdiction := String(args.get("jurisdiction", "crown_watch")).strip_edges()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1248")
	if jurisdiction == "":
		jurisdiction = "crown_watch"

	# Poisoned disinformation exposed publicly -> backfires on the exposing spymaster!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1252")
	if bool(dos["is_poisoned"]):
		dos["exposed"] = true
		dos["status"] = "exposed"
		st["spy_heat_bps"] = mini(BPS_SCALE, int(st["spy_heat_bps"]) + 3500)
		st["influence_pts"] = maxi(0, int(st["influence_pts"]) - 40)
		st["command_seq"] = int(st["command_seq"]) + 1
		var handler := int(dos["poisoned_by_slot"])
		if slots.has(handler):
			(slots[handler] as Dictionary)["counter_intel_prestige"] = int((slots[handler] as Dictionary)["counter_intel_prestige"]) + 50
		_surface_event(
			player_slot,
			"event.Judgement",
			sid,
			0.82,
			"Court dismissed forged %s dossier against %s — disinformation trap sprung by Slot %d!" % [
				String(scandal["short_label"]), String(target["name"]), handler
			],
			true
		)
		return {
			"ok": false,
			"error": "poisoned_dossier_exposed_backfire",
			"poisoned_by_slot": handler,
			"target_reputation_bps": int(target["reputation_bps"]),
		}

	# Authentic exposure: consume dossier permanently, strip target reputation, file live TrialSim indictment & broadcast NoticeFeed scandal!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1279")
	dos["exposed"] = true
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1280")
	dos["status"] = "exposed"
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1281")
	dos["exposed_day"] = current_day
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1282")
	dos["exposed_tick"] = current_tick

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1284")
	var rep_before := int(target["reputation_bps"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1285")
	var rep_loss := int(scandal["rep_loss_bps"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1286")
	target["reputation_bps"] = maxi(0, rep_before - rep_loss)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1287")
	target["scandal_count"] = int(target["scandal_count"]) + 1
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1288")
	target["indicted"] = true

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1290")
	var sett: Dictionary = settlements[sid]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1291")
	sett["scandal_count"] = int(sett["scandal_count"]) + 1

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1293")
	st["scandals_exposed"] = int(st["scandals_exposed"]) + 1
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1294")
	st["influence_pts"] = int(st["influence_pts"]) + int(scandal["severity"]) * 15
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1295")
	st["command_seq"] = int(st["command_seq"]) + 1

	# Trigger LIVE TrialSim indictment (+ court trial opening when TrialSim is attached!)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1298")
	var trial_docket_slot := int(args.get("trial_slot", 100 + (absi(nid) % 140)))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1299")
	trial_docket_slot = clampi(trial_docket_slot, 0, MAX_SLOT)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1300")
	var trial_crime_id := 0
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1301")
	var trial_id := 0
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1302")
	var trial_bounty_cp := 0
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1303")
	if trial_sim != null:
		trial_sim.ensure_slot(trial_docket_slot, 500, int(target["reputation_bps"]) / 100)
		var conf_u8 := clampi((int(dos["authenticity_bps"]) * 255) / BPS_SCALE, 120, 255)
		var rec_r := trial_sim.record_crime(trial_docket_slot, {
			"deed_kind": String(scandal["crime_deed"]),
			"subtype": String(dos["scandal_kind"]),
			"faction_id": jurisdiction,
			"hops": 0,
			"confidence": conf_u8,
			"bounty_delta": int(scandal["trial_fine_cp"]),
			"traced": true,
			"witness_ids": [int(dos["agent_id"]) & 0x7FFFFFFF],
			"tick": current_tick,
		})
		if bool(rec_r.get("ok", false)):
			trial_crime_id = int((rec_r["crime"] as Dictionary)["crime_id"])
			trial_bounty_cp = int(rec_r["bounty_cp"])
		# Also convene a live TrialSim docket if none is active for that defendant slot
		var judge_cult := String(target["culture_id"])
		if not (judge_cult in CcData.CULTURE_IDS):
			judge_cult = "imperial"
		var tr_open := trial_sim.begin_trial(
			trial_docket_slot,
			jurisdiction,
			{
				"judge_id": 9001,
				"name": "High Magistrate of %s" % String(sett["name"]),
				"culture_id": judge_cult,
				"honest": 70,
				"cruel": 10,
				"greedy": -20,
				"lawful": 80,
			},
			[
				{
					"witness_id": 500 + (dossiers.size() % 400),
					"name": "Sealed Informant (%s)" % String(dos["agent_codename"]),
					"hops": 0,
					"confidence": conf_u8,
					"distortion": 0,
					"credibility": 1.15,
				},
			],
			[
				{
					"item_id": "dossier_%s" % RealmRng.to_hex64(dossier_id),
					"label": "Wax-Sealed %s Dossier (%s)" % [String(scandal["short_label"]), String(dos["target_house"])],
					"weight": 26.0,
				},
			],
			"arrested",
			current_tick
		)
		if bool(tr_open.get("ok", false)):
			trial_id = int((tr_open["trial"] as Dictionary)["trial_id"])

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1359")
	var scandal_rec := {
		"dossier_id": dossier_id,
		"exposed_by_slot": player_slot,
		"target_notable_id": nid,
		"target_name": String(target["name"]),
		"target_house": String(target["house_name"]),
		"settlement_id": sid,
		"settlement_name": String(sett["name"]),
		"scandal_kind": String(dos["scandal_kind"]),
		"scandal_label": String(scandal["label"]),
		"reputation_before_bps": rep_before,
		"reputation_after_bps": int(target["reputation_bps"]),
		"trial_docket_slot": trial_docket_slot,
		"trial_crime_id": trial_crime_id,
		"trial_id": trial_id,
		"trial_bounty_cp": trial_bounty_cp,
		"arms_hash": String(dos["arms_hash"]),
		"blazon": String(dos["blazon"]),
		"day": current_day,
		"tick": current_tick,
	}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1380")
	scandal_log.append(scandal_rec)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1382")
	var headline := "COURT SCANDAL in %s: %s (%s) indicted for %s! Reputation %d%% -> %d%%." % [
		String(sett["name"]),
		String(target["name"]),
		String(target["house_name"]),
		String(scandal["label"]),
		rep_before / 100,
		int(target["reputation_bps"]) / 100,
	]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1390")
	_surface_deed(player_slot, "Accuse", sid, headline)
	# Broadcast public court scandal across all registered player slots on NoticeFeed!
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1392")
	for sl: int in _sorted_int_keys(slots):
		_surface_event(sl, "event.Trial", sid, 0.88, headline, sl == player_slot)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1395")
	command_history.append({
		"op": "intrigue_expose_dossier",
		"player_slot": player_slot,
		"dossier_id": dossier_id,
		"target_notable_id": nid,
		"trial_crime_id": trial_crime_id,
		"trial_id": trial_id,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_expose_dossier:1404")
	return {
		"ok": true,
		"player_slot": player_slot,
		"dossier_id": dossier_id,
		"scandal": scandal_rec,
		"trial_docket_slot": trial_docket_slot,
		"trial_crime_id": trial_crime_id,
		"trial_id": trial_id,
		"trial_bounty_cp": trial_bounty_cp,
		"reputation_before_bps": rep_before,
		"reputation_after_bps": int(target["reputation_bps"]),
	}


# ==============================================================================
# COMMAND 5: intrigue_counter_sweep (Uncover Rival Mole -> Arrest OR Turn Into Double-Agent!)
# ==============================================================================

func _cmd_counter_sweep(player_slot: int, args: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := int(args["settlement_id"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1424")
	var resolution := String(args["resolution"]).strip_edges().to_lower()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1425")
	if not settlements.has(sid):
		return {"ok": false, "error": "unknown_settlement_id"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1427")
	if not (resolution in VALID_SWEEP_RESOLUTIONS):
		return {"ok": false, "error": "invalid_counter_resolution:%s" % resolution}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1430")
	var st: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1431")
	var sett: Dictionary = settlements[sid]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1432")
	sett["sweep_count"] = int(sett["sweep_count"]) + 1
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1433")
	st["command_seq"] = int(st["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1435")
	var lspec := _slot_lodge_spec(player_slot)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1436")
	var sweep_power_bps := 7800 + int(lspec.get("sweep_bonus_bps", 0))

	# Deterministically scan for rival players' active moles inside `settlement_id` (NEVER own agents!)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1439")
	var uncovered: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1440")
	for aid: int in _sorted_int_keys(agents):
		var ag: Dictionary = agents[aid]
		if int(ag["settlement_id"]) != sid:
			continue
		if int(ag["owner_slot"]) == player_slot:
			continue
		if not bool(ag["active"]) or String(ag["status"]) == "arrested":
			continue
		if bool(ag["double_agent"]) and int(ag["turned_by_slot"]) == player_slot:
			continue

		var detect_roll := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_PPL_WITNESS, int(sett["sweep_count"]), player_slot, 0, 1200)
		var eff_sweep := sweep_power_bps + detect_roll
		# Rival mole detected whenever sweep overcomes cover (guaranteed when Iron Key or dedicated counter-sweep!)
		if eff_sweep >= int(ag["cover_strength_bps"]) - 1200:
			if resolution == "arrest":
				ag["active"] = false
				ag["status"] = "arrested"
				ag["double_agent"] = false
				st["moles_arrested"] = int(st["moles_arrested"]) + 1
				st["counter_intel_prestige"] = int(st["counter_intel_prestige"]) + 30
				_surface_deed(
					player_slot,
					"Imprison",
					sid,
					"Counter-sweep arrested rival mole '%s' (Slot %d) inside %s!" % [
						String(ag["codename"]), int(ag["owner_slot"]), String(sett["name"])
					]
				)
				_surface_event(
					player_slot,
					"event.Purge",
					sid,
					0.80,
					"Watch sweep arrested covert mole '%s' operating inside %s." % [String(ag["codename"]), String(sett["name"])],
					true
				)
			else:  # "turn_double_agent"
				ag["status"] = "double_agent"
				ag["double_agent"] = true
				ag["turned_by_slot"] = player_slot
				ag["turned_day"] = current_day
				# Agent remains `active = true` so the rival spymaster unknowingly continues querying them!
				if not (aid in (st["turned_asset_ids"] as Array)):
					(st["turned_asset_ids"] as Array).append(aid)
				st["moles_turned"] = int(st["moles_turned"]) + 1
				st["counter_intel_prestige"] = int(st["counter_intel_prestige"]) + 55
				_surface_deed(
					player_slot,
					"Inform",
					sid,
					"Turned rival Slot %d mole '%s' in %s into a DOUBLE-AGENT feeding poisoned intel!" % [
						int(ag["owner_slot"]), String(ag["codename"]), String(sett["name"])
					]
				)

			var rec := {
				"kind": "mole_" + resolution,
				"sweeping_slot": player_slot,
				"rival_slot": int(ag["owner_slot"]),
				"agent_id": aid,
				"agent_codename": String(ag["codename"]),
				"settlement_id": sid,
				"settlement_name": String(sett["name"]),
				"resolution": resolution,
				"day": current_day,
				"tick": current_tick,
			}
			counter_intel_log.append(rec)
			uncovered.append(rec)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1511")
	command_history.append({
		"op": "intrigue_counter_sweep",
		"player_slot": player_slot,
		"settlement_id": sid,
		"resolution": resolution,
		"moles_found": uncovered.size(),
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _cmd_counter_sweep:1519")
	return {
		"ok": true,
		"player_slot": player_slot,
		"settlement_id": sid,
		"resolution": resolution,
		"moles_found": uncovered.size(),
		"uncovered": uncovered,
	}


# ==============================================================================
# HELPERS & NOTICEFEED SURFACING
# ==============================================================================

func _generate_agent_codename(agent_id: int, lodge_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var adj := ["Velvet", "Ashen", "Silent", "Gilded", "Dusk", "Iron", "Cinder", "Night"]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _generate_agent_codename:1535")
	var noun := ["Rook", "Quill", "Moth", "Lantern", "Sparrow", "Cipher", "Vesper", "Key"]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _generate_agent_codename:1536")
	var i1 := RealmRng.draw_int_range(world_seed, agent_id, RealmRng.STREAM_GEN_NAME, 1, 0, 0, adj.size() - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _generate_agent_codename:1537")
	var i2 := RealmRng.draw_int_range(world_seed, agent_id, RealmRng.STREAM_GEN_NAME, 2, 0, 0, noun.size() - 1)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _generate_agent_codename:1538")
	var prefix := "Q-" if lodge_id == "velvet_quill" else ("K-" if lodge_id == "iron_key" else ("M-" if lodge_id == "gilded_mask" else ""))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _generate_agent_codename:1539")
	return "%s%s %s" % [prefix, adj[i1], noun[i2]]


func _surface_deed(player_slot: int, deed_kind: String, settlement_id: int, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	if notice_feed == null or not NoticeFeed.is_valid_slot(player_slot):
		return
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _surface_deed:1545")
	if not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _surface_deed:1547")
	var eid := _alloc_i64_id("intr_deed:%d:%s" % [player_slot, deed_kind], next_event_seq, 58)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _surface_deed:1548")
	next_event_seq += 1
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd _surface_deed:1549")
	notice_feed.push_deed(player_slot, deed_kind, {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"toast_when_override": true,
		"is_actor": true,
		"witnessed": true,
		"acted_on": true,
		"succeeded": true,
		"discovered": true,
		"player_caused": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_event_seq * 4) * 1000,
		"text": text,
	})


func _surface_event(
	player_slot: int,
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	if notice_feed == null or not NoticeFeed.is_valid_slot(player_slot):
		return
	if not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	var eid := _alloc_i64_id("intr_ev:%d:%s" % [player_slot, event_kind], next_event_seq, 58)
	next_event_seq += 1
	notice_feed.push_event(player_slot, event_kind, {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"toast_when_override": true,
		"is_actor": player_caused,
		"witnessed": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_event_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	})


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 FORMAT-3 .RLMSAV PERSISTENCE
# ==============================================================================

func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var realms_out := {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1608")
	for rid: int in _sorted_int_keys(realms):
		realms_out[str(rid)] = (realms[rid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1611")
	var setts_out := {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1612")
	for sid: int in _sorted_int_keys(settlements):
		setts_out[str(sid)] = (settlements[sid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1615")
	var nots_out := {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1616")
	for nid: int in _sorted_int_keys(notables):
		nots_out[str(nid)] = (notables[nid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1619")
	var seals_out := {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1620")
	for hid: int in _sorted_int_keys(house_seals):
		seals_out[str(hid)] = (house_seals[hid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1623")
	var lodges_out := {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1624")
	for lk: String in _sorted_str_keys(lodges):
		lodges_out[lk] = (lodges[lk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1627")
	var agents_out := {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1628")
	for aid: int in _sorted_int_keys(agents):
		agents_out[str(aid)] = (agents[aid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1631")
	var dossiers_out := {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1632")
	for did: int in _sorted_int_keys(dossiers):
		dossiers_out[str(did)] = (dossiers[did] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1635")
	var slots_out := {}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1636")
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1639")
	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"next_agent_seq": next_agent_seq,
		"next_dossier_seq": next_dossier_seq,
		"next_lodge_seq": next_lodge_seq,
		"next_event_seq": next_event_seq,
		"next_vote_seq": next_vote_seq,
		"realms": realms_out,
		"settlements": setts_out,
		"notables": nots_out,
		"house_seals": seals_out,
		"lodges": lodges_out,
		"agents": agents_out,
		"dossiers": dossiers_out,
		"slots": slots_out,
		"scandal_log": scandal_log.duplicate(true),
		"counter_intel_log": counter_intel_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1665")
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd export_state_dict:1667")
	return body


## Transactional state restore validating format, schema version, SHA-256 checksum & integer fields.
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (snap is Dictionary):
		return {"ok": false, "error": "intrigue_snapshot_not_dict"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1674")
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1675")
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_intrigue_format"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1677")
	var sv: Variant = d.get("schema_version", -1)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1678")
	if (sv is bool) or not (sv is int) or int(sv) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_intrigue_schema_version"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1681")
	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1690")
	for ik: String in [
		"world_seed", "current_tick", "current_day", "current_year",
		"next_agent_seq", "next_dossier_seq", "next_lodge_seq", "next_event_seq", "next_vote_seq",
	]:
		var iv: Variant = d.get(ik, null)
		if (iv is bool) or not (iv is int):
			return {"ok": false, "error": "invalid_int_field:%s" % ik}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1698")
	world_seed = int(d["world_seed"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1699")
	current_tick = int(d["current_tick"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1700")
	current_day = int(d["current_day"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1701")
	current_year = int(d["current_year"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1702")
	chronicle_bound = bool(d.get("chronicle_bound", false))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1703")
	chronicle_state_hash = String(d.get("chronicle_state_hash", ""))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1704")
	next_agent_seq = int(d["next_agent_seq"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1705")
	next_dossier_seq = int(d["next_dossier_seq"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1706")
	next_lodge_seq = int(d["next_lodge_seq"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1707")
	next_event_seq = int(d["next_event_seq"])
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1708")
	next_vote_seq = int(d["next_vote_seq"])

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1710")
	realms.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1711")
	if d.get("realms") is Dictionary:
		for rk: String in _sorted_str_keys(d["realms"] as Dictionary):
			var rv: Dictionary = ((d["realms"] as Dictionary)[rk] as Dictionary).duplicate(true)
			realms[int(rv["id"])] = rv

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1716")
	settlements.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1717")
	if d.get("settlements") is Dictionary:
		for sk: String in _sorted_str_keys(d["settlements"] as Dictionary):
			var sv_d: Dictionary = ((d["settlements"] as Dictionary)[sk] as Dictionary).duplicate(true)
			settlements[int(sv_d["id"])] = sv_d

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1722")
	notables.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1723")
	if d.get("notables") is Dictionary:
		for nk: String in _sorted_str_keys(d["notables"] as Dictionary):
			var nv_d: Dictionary = ((d["notables"] as Dictionary)[nk] as Dictionary).duplicate(true)
			notables[int(nv_d["id"])] = nv_d

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1728")
	house_seals.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1729")
	if d.get("house_seals") is Dictionary:
		for hk: String in _sorted_str_keys(d["house_seals"] as Dictionary):
			house_seals[hk.to_int()] = ((d["house_seals"] as Dictionary)[hk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1733")
	lodges.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1734")
	if d.get("lodges") is Dictionary:
		for lk: String in _sorted_str_keys(d["lodges"] as Dictionary):
			lodges[lk] = ((d["lodges"] as Dictionary)[lk] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1738")
	agents.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1739")
	if d.get("agents") is Dictionary:
		for ak: String in _sorted_str_keys(d["agents"] as Dictionary):
			var av: Dictionary = ((d["agents"] as Dictionary)[ak] as Dictionary).duplicate(true)
			agents[int(av["agent_id"])] = av

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1744")
	dossiers.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1745")
	if d.get("dossiers") is Dictionary:
		for dk: String in _sorted_str_keys(d["dossiers"] as Dictionary):
			var dv: Dictionary = ((d["dossiers"] as Dictionary)[dk] as Dictionary).duplicate(true)
			dossiers[int(dv["dossier_id"])] = dv

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1750")
	slots.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1751")
	if d.get("slots") is Dictionary:
		for slk: String in _sorted_str_keys(d["slots"] as Dictionary):
			var slv: Dictionary = ((d["slots"] as Dictionary)[slk] as Dictionary).duplicate(true)
			slots[int(slv["player_slot"])] = slv

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1756")
	scandal_log.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1757")
	if d.get("scandal_log") is Array:
		for r: Variant in (d["scandal_log"] as Array):
			if r is Dictionary:
				scandal_log.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1762")
	counter_intel_log.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1763")
	if d.get("counter_intel_log") is Array:
		for r: Variant in (d["counter_intel_log"] as Array):
			if r is Dictionary:
				counter_intel_log.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1768")
	command_history.clear()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1769")
	if d.get("command_history") is Array:
		for r: Variant in (d["command_history"] as Array):
			if r is Dictionary:
				command_history.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd import_state_dict:1774")
	return {"ok": true, "state_hash": state_hash()}


## Packs `IntrigueNetworkSim` into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## (`KNOB`, `PSLT`, `NOTB` mixed chunk with section 255 shared + per-slot `0..254`, `END_`).
func pack_format3_envelope(active_slots: Array = [0, 1]) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slots_clean: Array[int] = []
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1781")
	for sv: Variant in active_slots:
		if is_valid_slot(sv):
			var si := int(sv)
			if not (si in slots_clean):
				slots_clean.append(si)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1786")
	slots_clean.sort()
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1787")
	if slots_clean.is_empty():
		slots_clean.append(0)

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1790")
	var max_slot := slots_clean[-1]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1791")
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-intrigue",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "courtly_intrigue_state",
	}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1806")
	var notb_sections: Array = []
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1807")
	var full_snap := export_state_dict(true)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1808")
	notb_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, full_snap, 1))
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1809")
	for s: int in slots_clean:
		if has_slot(s):
			var s_exp: Dictionary = (full_snap["slots"] as Dictionary).get(str(s), {})
			notb_sections.append(SaveGame.slot_section(s, s_exp, 1))

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1814")
	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("NOTB", notb_sections, 1, SaveGame.F_OPTIONAL),
	]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd pack_format3_envelope:1819")
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores an `IntrigueNetworkSim` from a Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var read_res := SaveGame.read_envelope(bytes)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1825")
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"code": String(read_res.get("code", "")),
			"error": String(read_res.get("error", "read_envelope_failed")),
		}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1831")
	var env: Dictionary = read_res["envelope"]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1832")
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1833")
	if not by_tag.has("NOTB"):
		return {"ok": false, "code": "missing_chunk", "error": "missing_NOTB_chunk"}
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1835")
	var notb: Dictionary = by_tag["NOTB"]
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1836")
	var decoded: Dictionary = notb.get("decoded_sections", {})
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1837")
	var shared_key := str(SaveGame.SHARED_SECTION)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1838")
	if not decoded.has(shared_key):
		return {"ok": false, "code": "missing_section", "error": "missing_NOTB_shared_section_255"}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1841")
	var sim := IntrigueNetworkSim.new(1, 0, 1)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1842")
	var imp := sim.import_state_dict(decoded[shared_key], true)
	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1843")
	if not bool(imp.get("ok", false)):
		return {"ok": false, "code": "import_failed", "error": String(imp.get("error", "import_failed"))}

	zzt = LoadTrace.zz(zzt, "intrigue_network_sim.gd unpack_format3_envelope:1846")
	return {
		"ok": true,
		"sim": sim,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
