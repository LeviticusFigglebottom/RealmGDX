class_name RumourContractEngine
extends RefCounted
## Emergent Rumour Mill, Bounty Notice-Board & Dynamic Investigation Contracts Engine
## (`docs/GAME_PLAN.md` §7.1 Risk #1, Pillar P2/P3/P8).
##
## Pure-integer deterministic generator turning REAL live C++ `Chronicle` world events,
## deeds, caravan losses, faction rivalries & heresies into playable Notice-Board contracts:
##   - 6 Distinct Emergent Contract Archetypes:
##       `bounty_hunt`, `caravan_relief`, `stolen_relic_inquest`,
##       `smuggling_intercept`, `heresy_inquiry`, `predator_cull`
##     EVERY contract anchored to real 64-bit (`$i64`) Chronicle settlement, person, faction
##     and event/situation IDs.
##   - Multi-Clue Investigation & Deduction Graph (`InvestigationCase`):
##       3..5 deterministic clues across `witness_testimony`, `physical_evidence`,
##       `ledger_audit`, and `rumour_corroboration` (including deliberate red-herring /
##       alibi clues) uniquely identifying the true culprit among 3..4 real suspects.
##   - Real World Consequences:
##       * True conviction (`emergent_deduce_culprit` -> `emergent_claim_bounty`): clears crisis,
##         pays escrow coin + faction standing + mints a promoted provenance reward in `ItemLedger`.
##       * False accusation (`emergent_deduce_culprit` on innocent): harms innocent notable,
##         sparks reputation loss & `NoticeFeed` scandal, leaves true culprit active.
##       * Bribe cover-up (`emergent_cover_up`): enriches player with hush money while leaving
##         the true culprit active to strike again on subsequent ticks!
##   - 2-Player (`slot 0` vs `slot 1`) Contract Race & Claim Isolation via slot-scoped `CommandOps`:
##       `emergent_accept_contract`, `emergent_investigate_clue`, `emergent_deduce_culprit`,
##       `emergent_cover_up`, `emergent_claim_bounty`.
##   - Lossless `$i64` persistence (`export_state_dict` / `import_state_dict`) round-tripped
##     through `SaveGame` Format-3 `.rlmsav` (`QDIR` mixed chunk + optional `LDGR`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`,
## ZERO `to_dict`/`from_dict` (keeps `save_audit` exit 0).

const SCHEMA_FORMAT := "realm-emergent-rumour-contracts/1"
const SCHEMA_VERSION := 1
const BPS_BASE := 10000
const TICKS_PER_DAY := ChronicleFormat.TICKS_PER_DAY
const TICKS_PER_YEAR := ChronicleFormat.TICKS_PER_YEAR

const CONTRACT_ID_TAG := 1 << 60   # > 2^53: guarantees lossless $i64 JSON round-trip
const CASE_ID_TAG := 1 << 59       # > 2^53
const RECORD_ID_TAG := 1 << 58     # > 2^53

const ARCHETYPE_ORDER: Array[String] = [
	"bounty_hunt",
	"caravan_relief",
	"stolen_relic_inquest",
	"smuggling_intercept",
	"heresy_inquiry",
	"predator_cull",
]

const CLUE_KINDS: Array[String] = [
	"witness_testimony",
	"physical_evidence",
	"ledger_audit",
	"rumour_corroboration",
]

const _ThemeData = preload("res://themes/theme_data.gd")

const EMERGENT_COMMANDS := [
	[&"emergent_accept_contract",  CommandOps.Route.SIM, ["contract_id"], {"contract_id": TYPE_INT}],
	[&"emergent_investigate_clue", CommandOps.Route.SIM, ["contract_id", "clue_id"], {"contract_id": TYPE_INT, "clue_id": TYPE_STRING}],
	[&"emergent_deduce_culprit",   CommandOps.Route.SIM, ["contract_id", "accused_suspect_id"], {"contract_id": TYPE_INT, "accused_suspect_id": TYPE_INT}],
	[&"emergent_cover_up",         CommandOps.Route.SIM, ["contract_id"], {"contract_id": TYPE_INT}],
	[&"emergent_claim_bounty",     CommandOps.Route.SIM, ["contract_id"], {"contract_id": TYPE_INT}],
]

## Contract archetypes (badge, seal colour, escrow, gains, reward, headline/brief templates, motive and alibi
## pools) and their clue templates are theme data: data/themes/<theme>/quests/emergent_contracts.json ("specs",
## "clues"), read through ThemeData.int_table (integers stay ints, order kept, so seeded picks are unchanged).
const CONTRACTS_REL := "quests/emergent_contracts.json"


## The active theme's contract archetypes by id (shared; do not change them).
static func archetype_specs() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = _ThemeData.int_table(CONTRACTS_REL).get("specs", {})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd archetype_specs:78")
	return v if v is Dictionary else {}


## A section of the active theme's contract text beyond specs/clues: "anchors" (per archetype: the chronicle
## situation kinds and event words that seed it), "issuer_roles" (notable roles preferred as issuer), "prose"
## (rumour line and issuer fallback, `%s` formats). Shared; do not change it.
static func archetype_text(section: String) -> Variant:
	var zzt := Time.get_ticks_usec()
	var v: Variant = _ThemeData.table(CONTRACTS_REL).get(section, {})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd archetype_text:86")
	if section == "issuer_roles":
		return v if v is Array else []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd archetype_text:88")
	return v if v is Dictionary else {}


## The active theme's clue templates per archetype (shared; do not change them).
static func archetype_clue_templates() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var v: Variant = _ThemeData.int_table(CONTRACTS_REL).get("clues", {})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd archetype_clue_templates:94")
	return v if v is Dictionary else {}


# ==============================================================================
# INNER CLASS: Multi-Clue Investigation & Deduction Graph
# ==============================================================================

class InvestigationCase extends RefCounted:
	var case_id: int = 0
	var contract_id: int = 0
	var archetype: String = ""
	var settlement_id: int = 0
	var settlement_name: String = ""
	var faction_id: int = 0
	var faction_name: String = ""
	var true_culprit_id: int = 0
	var red_herring_suspect_id: int = 0
	var suspects: Array[Dictionary] = []   # 3..4 real Chronicle notables
	var clues: Array[Dictionary] = []      # 3..5 deterministic clues across 4 kinds

	func suspect_by_id(sid: int) -> Dictionary:
		for s: Dictionary in suspects:
			if int(s.get("suspect_id", 0)) == sid:
				return s
		return {}

	func clue_by_id(cid: String) -> Dictionary:
		for c: Dictionary in clues:
			if String(c.get("clue_id", "")) == cid:
				return c
		return {}

	func all_clue_ids() -> Array[String]:
		var out: Array[String] = []
		for c: Dictionary in clues:
			out.append(String(c.get("clue_id", "")))
		return out

	func has_red_herring() -> bool:
		for c: Dictionary in clues:
			if bool(c.get("is_red_herring", false)):
				return true
		return false

	## Pure-integer deductive graph solver over a slot's personally gathered clue IDs.
	## Guarantees that gathering all clues in the case uniquely identifies `true_culprit_id`
	## with all innocent suspects exonerated and all red herrings refuted!
	func solve_for_clues(gathered_clue_ids: Array) -> Dictionary:
		var gathered_set := {}
		var clean_gathered: Array[String] = []
		for cid_v in gathered_clue_ids:
			var cid := String(cid_v)
			if not gathered_set.has(cid) and not clue_by_id(cid).is_empty():
				gathered_set[cid] = true
				clean_gathered.append(cid)
		clean_gathered.sort()

		# Step 1: Collect verified (non-red-herring) exonerations first so refuted red herrings drop cleanly.
		var exonerated_map := {}   # int suspect_id -> Array[String clue_id]
		var implicated_map := {}   # int suspect_id -> Array[String clue_id]
		var red_herring_map := {}  # int suspect_id -> Array[String clue_id]
		var raw_scores := {}       # int suspect_id -> int
		var weighted_scores := {}  # int suspect_id -> int

		for s: Dictionary in suspects:
			var sid := int(s["suspect_id"])
			exonerated_map[sid] = []
			implicated_map[sid] = []
			red_herring_map[sid] = []
			raw_scores[sid] = 0
			weighted_scores[sid] = 0

		for c: Dictionary in clues:
			var cid := String(c["clue_id"])
			if not gathered_set.has(cid):
				continue
			if not bool(c.get("is_red_herring", false)):
				for ex_v in c.get("exonerates_suspect_ids", []):
					var ex_id := int(ex_v)
					if exonerated_map.has(ex_id):
						(exonerated_map[ex_id] as Array).append(cid)

		# Step 2: Tally integer suspicion weights, refuting red herrings whose target has a verified alibi.
		var refuted_red_herrings: Array[String] = []
		var active_red_herrings: Array[String] = []
		for c: Dictionary in clues:
			var cid := String(c["clue_id"])
			if not gathered_set.has(cid):
				continue
			var is_rh := bool(c.get("is_red_herring", false))
			var rel_bps := int(c.get("reliability_bps", 7500))
			var wmap: Dictionary = c.get("weight_by_suspect", {})
			var any_refuted := false
			for imp_v in c.get("implicates_suspect_ids", []):
				var imp_id := int(imp_v)
				if implicated_map.has(imp_id):
					(implicated_map[imp_id] as Array).append(cid)
				if is_rh and red_herring_map.has(imp_id):
					(red_herring_map[imp_id] as Array).append(cid)
					if not (exonerated_map[imp_id] as Array).is_empty():
						any_refuted = true
			if is_rh:
				if any_refuted:
					refuted_red_herrings.append(cid)
				else:
					active_red_herrings.append(cid)

			for sk_v in wmap.keys():
				var sid := int(String(sk_v).to_int())
				if not weighted_scores.has(sid):
					continue
				var delta := int(wmap[sk_v])
				raw_scores[sid] = int(raw_scores[sid]) + delta
				# Refuted red-herring suspicion weight is zeroed once verified alibi clears the target!
				if is_rh and delta > 0 and not (exonerated_map[sid] as Array).is_empty():
					continue
				var w_delta := (delta * rel_bps) / BPS_BASE
				weighted_scores[sid] = int(weighted_scores[sid]) + w_delta

		# Step 3: Build per-suspect evaluations & candidate shortlist
		var suspect_evals: Array[Dictionary] = []
		var candidates: Array[Dictionary] = []
		var eliminated_ids: Array[int] = []
		for s: Dictionary in suspects:
			var sid := int(s["suspect_id"])
			var ex_arr: Array = exonerated_map[sid]
			var imp_arr: Array = implicated_map[sid]
			var rh_arr: Array = red_herring_map[sid]
			var is_ex := not ex_arr.is_empty()
			var sc := int(weighted_scores[sid])
			if is_ex:
				eliminated_ids.append(sid)
			var row := {
				"suspect_id": sid,
				"name": String(s["name"]),
				"role": String(s["role"]),
				"exonerated": is_ex,
				"suspicion_score": sc,
				"raw_score": int(raw_scores[sid]),
				"implicated_by": imp_arr.duplicate(),
				"exonerated_by": ex_arr.duplicate(),
				"red_herring_by": rh_arr.duplicate(),
			}
			suspect_evals.append(row)
			if not is_ex:
				candidates.append(row)

		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var sa := int(a["suspicion_score"])
			var sb := int(b["suspicion_score"])
			if sa != sb:
				return sa > sb
			return int(a["suspect_id"]) < int(b["suspect_id"])
		)

		var deduced_id := 0
		var lead_margin := 0
		if not candidates.is_empty():
			deduced_id = int(candidates[0]["suspect_id"])
			if candidates.size() == 1:
				lead_margin = int(candidates[0]["suspicion_score"])
			else:
				lead_margin = int(candidates[0]["suspicion_score"]) - int(candidates[1]["suspicion_score"])

		var is_unique := (candidates.size() == 1) and (int(candidates[0]["suspicion_score"]) > 0)
		var total_clues := maxi(1, clues.size())
		var coverage_bps := (clean_gathered.size() * 6000) / total_clues
		var uniqueness_bps := 4000 if is_unique else (2000 if lead_margin >= 25 else (800 if lead_margin > 0 else 0))
		var confidence_bps := clampi(coverage_bps + uniqueness_bps, 0, BPS_BASE)

		var cand_ids: Array[int] = []
		for c_row: Dictionary in candidates:
			cand_ids.append(int(c_row["suspect_id"]))

		return {
			"case_id": case_id,
			"contract_id": contract_id,
			"gathered_clue_ids": clean_gathered,
			"gathered_count": clean_gathered.size(),
			"total_clues": clues.size(),
			"remaining_clue_count": maxi(0, clues.size() - clean_gathered.size()),
			"candidate_suspect_ids": cand_ids,
			"eliminated_suspect_ids": eliminated_ids,
			"deduced_culprit_id": deduced_id,
			"is_unique_solution": is_unique,
			"lead_margin": lead_margin,
			"confidence_bps": confidence_bps,
			"refuted_red_herrings": refuted_red_herrings,
			"active_red_herrings": active_red_herrings,
			"suspect_evaluations": suspect_evals,
		}

	func export_case_dict() -> Dictionary:
		return {
			"case_id": case_id,
			"contract_id": contract_id,
			"archetype": archetype,
			"settlement_id": settlement_id,
			"settlement_name": settlement_name,
			"faction_id": faction_id,
			"faction_name": faction_name,
			"true_culprit_id": true_culprit_id,
			"red_herring_suspect_id": red_herring_suspect_id,
			"suspects": suspects.duplicate(true),
			"clues": clues.duplicate(true),
		}

	static func import_case_dict(raw: Variant) -> InvestigationCase:
		if not (raw is Dictionary):
			return null
		var d: Dictionary = raw
		var ic := InvestigationCase.new()
		ic.case_id = int(d.get("case_id", 0))
		ic.contract_id = int(d.get("contract_id", 0))
		ic.archetype = String(d.get("archetype", ""))
		ic.settlement_id = int(d.get("settlement_id", 0))
		ic.settlement_name = String(d.get("settlement_name", ""))
		ic.faction_id = int(d.get("faction_id", 0))
		ic.faction_name = String(d.get("faction_name", ""))
		ic.true_culprit_id = int(d.get("true_culprit_id", 0))
		ic.red_herring_suspect_id = int(d.get("red_herring_suspect_id", 0))
		ic.suspects.clear()
		for sv in d.get("suspects", []):
			if sv is Dictionary:
				var sd: Dictionary = (sv as Dictionary).duplicate(true)
				sd["suspect_id"] = int(sd.get("suspect_id", 0))
				sd["faction_id"] = int(sd.get("faction_id", 0))
				ic.suspects.append(sd)
		ic.clues.clear()
		for cv in d.get("clues", []):
			if cv is Dictionary:
				var cd: Dictionary = (cv as Dictionary).duplicate(true)
				cd["reliability_bps"] = int(cd.get("reliability_bps", 7500))
				cd["is_red_herring"] = bool(cd.get("is_red_herring", false))
				var imps: Array[int] = []
				for iv in cd.get("implicates_suspect_ids", []):
					imps.append(int(iv))
				cd["implicates_suspect_ids"] = imps
				var exs: Array[int] = []
				for ev in cd.get("exonerates_suspect_ids", []):
					exs.append(int(ev))
				cd["exonerates_suspect_ids"] = exs
				var wm_clean := {}
				if cd.get("weight_by_suspect") is Dictionary:
					for wk in (cd["weight_by_suspect"] as Dictionary).keys():
						wm_clean[String(wk)] = int((cd["weight_by_suspect"] as Dictionary)[wk])
				cd["weight_by_suspect"] = wm_clean
				ic.clues.append(cd)
		return ic


# ==============================================================================
# ENGINE STATE (PURE INTEGER, SLOT-KEYED, ZERO SINGLETONS)
# ==============================================================================

var world_seed: int = 1
var current_tick: int = TICKS_PER_DAY * 30
var systems_rumor_delay_enabled: bool = true  # schema: systems.rumor_delay (bool, default true)
var chronicle_bound: bool = false
var chronicle_events_scanned: int = 0
var chronicle_situations_scanned: int = 0

var next_contract_seq: int = 1
var next_record_seq: int = 1
var next_notice_seq: int = 1

var settlements: Dictionary = {}             # int settlement_id -> Dictionary
var factions: Dictionary = {}                # int faction_id -> Dictionary
var notables: Dictionary = {}                # int notable_id -> Dictionary
var settlement_pressures: Dictionary = {}    # int settlement_id -> Dictionary
var notable_reputations: Dictionary = {}     # int notable_id -> Dictionary

var contracts: Dictionary = {}               # int contract_id -> Dictionary
var cases: Dictionary = {}                   # int contract_id -> InvestigationCase
var active_threats: Dictionary = {}          # int contract_id -> Dictionary
var slots: Dictionary = {}                   # int player_slot -> Dictionary

var rumour_feed: Array[Dictionary] = []
var world_consequences: Array[Dictionary] = []
var innocent_harm_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []
var _last_command_results: Dictionary = {}   # int player_slot -> Dictionary

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1, p_tick: int = TICKS_PER_DAY * 30) -> void:
	var zzt := Time.get_ticks_usec()
	world_seed = p_world_seed
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _init:382")
	current_tick = p_tick
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _init:383")
	ensure_commands_registered()


func apply_knobs(overrides: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if overrides.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd apply_knobs:389")
	if overrides.has("systems.rumor_delay"):
		systems_rumor_delay_enabled = bool(overrides["systems.rumor_delay"])


## Computes deterministic rumour propagation travel delay in game days between settlements.
## Returns 0 (instant arrival) when `systems.rumor_delay` is false, and `maxi(1, ...)` when true.
func effective_rumour_travel_days(distance_km: float, base_days: int = 3) -> int:
	var zzt := Time.get_ticks_usec()
	if not systems_rumor_delay_enabled:
		return 0
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd effective_rumour_travel_days:398")
	var safe_dist := maxf(0.0, distance_km) if is_finite(distance_km) else 0.0
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd effective_rumour_travel_days:399")
	var safe_base := maxi(0, base_days)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd effective_rumour_travel_days:400")
	var travel_extra := int(round(safe_dist / 15.0))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd effective_rumour_travel_days:401")
	return maxi(1, safe_base + travel_extra)


func compute_rumour_arrival_tick(origin_tick: int, distance_km: float, base_days: int = 3) -> int:
	var zzt := Time.get_ticks_usec()
	return origin_tick + effective_rumour_travel_days(distance_km, base_days) * TICKS_PER_DAY


static func ensure_commands_registered() -> bool:
	var zzt := Time.get_ticks_usec()
	var ok := true
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd ensure_commands_registered:410")
	for row: Array in EMERGENT_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			ok = false
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd ensure_commands_registered:413")
	return ok


func attach_notice_feed(feed: NoticeFeed) -> void:
	var zzt := Time.get_ticks_usec()
	notice_feed = feed
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd attach_notice_feed:418")
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ==============================================================================
# DETERMINISTIC INTEGER HELPERS
# ==============================================================================

static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _sorted_int_keys:430")
	for k in d.keys():
		out.append(int(k))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _sorted_int_keys:432")
	out.sort()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _sorted_int_keys:433")
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _sorted_str_keys:438")
	for k in d.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _sorted_str_keys:440")
	out.sort()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _sorted_str_keys:441")
	return out


func _alloc_contract_id(settlement_id: int, archetype: String) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_contract_seq
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _alloc_contract_id:446")
	next_contract_seq += 1
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _alloc_contract_id:447")
	var ah := RealmRng.hash_string(archetype)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _alloc_contract_id:448")
	var mix := RealmRng.draw_u64(world_seed, settlement_id ^ ah, RealmRng.STREAM_QST_DETECT, seq, current_tick)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _alloc_contract_id:449")
	return CONTRACT_ID_TAG | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_case_id(contract_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var mix := RealmRng.draw_u64(world_seed, contract_id, RealmRng.STREAM_QST_BEAT, next_contract_seq, current_tick)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _alloc_case_id:454")
	return CASE_ID_TAG | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_record_id(tag_salt: int) -> int:
	var zzt := Time.get_ticks_usec()
	var seq := next_record_seq
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _alloc_record_id:459")
	next_record_seq += 1
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _alloc_record_id:460")
	var mix := RealmRng.draw_u64(world_seed, tag_salt, RealmRng.STREAM_POL_VERDICT, seq, current_tick)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _alloc_record_id:461")
	return RECORD_ID_TAG | (mix & 0x03FFFFFFFFFFFFFF)


static func _render_tpl(tpl: String, bindings: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var out := tpl
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _render_tpl:466")
	var keys := _sorted_str_keys(bindings)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _render_tpl:467")
	for k: String in keys:
		out = out.replace("#" + k + "#", String(bindings[k]))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _render_tpl:469")
	return ChronicleFormat.capitalize_sentences(out)


# ==============================================================================
# PLAYER SLOT LIFECYCLE (2+ PLAYERS STRICTLY ISOLATED)
# ==============================================================================

func join_slot(player_slot: int, person_id: int, display_name: String, start_coin_cp: int = 250) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "invalid_player_slot"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd join_slot:479")
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd join_slot:481")
	var clean := display_name.strip_edges()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd join_slot:482")
	if clean.is_empty():
		clean = "Investigator_%d" % player_slot
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd join_slot:484")
	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean,
		"coin_cp": start_coin_cp,
		"reputation": 10,
		"infamy": 0,
		"faction_standing": {},         # str(faction_id) -> int (-100..100)
		"accepted_contract_ids": [],    # Array[int]
		"investigation_notes": {},      # str(contract_id) -> {gathered_clue_ids: Array[String], last_deduction: Dictionary}
		"resolved_contract_ids": [],    # Array[int]
		"claimed_bounty_ids": [],       # Array[int]
		"bounty_coin_earned_cp": 0,
		"hush_money_received_cp": 0,
		"provenance_item_ids": [],      # Array[int] ($i64 ItemLedger IDs)
		"true_convictions": 0,
		"false_accusations": 0,
		"cover_ups": 0,
		"command_seq": 0,
	}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd join_slot:505")
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd join_slot:507")
	return {"ok": true, "player_slot": player_slot}


func is_slot_active(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(player_slot):
		return {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_slot_state:517")
	return (slots[player_slot] as Dictionary).duplicate(true)


func slot_hash(player_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(get_slot_state(player_slot))


func get_slot_standing(player_slot: int, faction_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	if not slots.has(player_slot):
		return 0
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_slot_standing:527")
	var smap: Dictionary = (slots[player_slot] as Dictionary)["faction_standing"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_slot_standing:528")
	return int(smap.get(str(faction_id), 0))


func get_slot_notes(player_slot: int, contract_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(player_slot):
		return {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_slot_notes:534")
	var notes_map: Dictionary = (slots[player_slot] as Dictionary)["investigation_notes"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_slot_notes:535")
	var k := str(contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_slot_notes:536")
	if not notes_map.has(k):
		return {"gathered_clue_ids": [], "last_deduction": {}}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_slot_notes:538")
	return (notes_map[k] as Dictionary).duplicate(true)


func get_last_command_result(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_last_command_results.get(int(player_slot), {}) as Dictionary).duplicate(true)


# ==============================================================================
# LIVE C++ CHRONICLE SYNTHESIS (ALL 6 EMERGENT CONTRACT ARCHETYPES)
# ==============================================================================

## Scans a live C++ `Chronicle` GDExtension instance (real settlements, factions, notables,
## events, situations, caravans, prices) and synthesizes emergent Notice-Board contracts
## anchored to real 64-bit (`$i64`) Chronicle IDs across all 6 archetypes!
func synthesize_from_chronicle(chronicle: Object, options: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if chronicle == null or not chronicle.has_method(&"get_settlements"):
		return {"ok": false, "error": "chronicle_unavailable"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:556")
	if chronicle.has_method(&"get_seed"):
		world_seed = int(chronicle.call(&"get_seed"))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:558")
	if chronicle.has_method(&"get_tick"):
		current_tick = maxi(current_tick, int(chronicle.call(&"get_tick")))

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:561")
	var raw_setls_v: Variant = chronicle.call(&"get_settlements")
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:562")
	if not (raw_setls_v is Array) or (raw_setls_v as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:565")
	chronicle_bound = true
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:566")
	settlements.clear()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:567")
	factions.clear()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:568")
	notables.clear()

	# 1. Ingest real Chronicle realms (factions)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:571")
	if chronicle.has_method(&"get_realms"):
		var raw_realms: Array = chronicle.call(&"get_realms")
		for rv in raw_realms:
			if rv is Dictionary and (rv as Dictionary).has("id"):
				var rd: Dictionary = rv
				var fid := int(rd["id"])
				factions[fid] = {
					"id": fid,
					"name": String(rd.get("name", "Realm_%d" % fid)),
					"alive": bool(rd.get("alive", true)),
					"leader": int(rd.get("leader", 0)),
					"leader_name": String(rd.get("leader_name", "")),
					"capital": int(rd.get("capital", 0)),
					"wars": int(rd.get("wars", 0)),
					"settlements": int(rd.get("settlements", 0)),
				}

	# 2. Ingest real Chronicle settlements
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:589")
	for sv in (raw_setls_v as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			var sd: Dictionary = sv
			var sid := int(sd["id"])
			var owner_fid := int(sd.get("owner", 0))
			if owner_fid == 0 and not factions.is_empty():
				owner_fid = _sorted_int_keys(factions)[0]
			var unrest_bps := clampi(int(round(float(sd.get("unrest", 0.15)) * float(BPS_BASE))), 0, BPS_BASE)
			var prosp_bps := clampi(int(round(float(sd.get("prosperity", 0.50)) * float(BPS_BASE))), 0, BPS_BASE)
			settlements[sid] = {
				"id": sid,
				"name": String(sd.get("name", "Settlement_%d" % sid)),
				"owner_faction": owner_fid,
				"tier": int(sd.get("tier", 1)),
				"population": int(sd.get("population", 120)),
				"famine": bool(sd.get("famine", false)),
				"ruined": int(sd.get("ruined", 0)),
				"fire": bool(sd.get("fire", false)),
				"besieged": bool(sd.get("besieged", false)),
				"caravans": int(sd.get("caravans", 0)),
				"unrest_bps": unrest_bps,
				"prosperity_bps": prosp_bps,
			}
			if not settlement_pressures.has(sid):
				settlement_pressures[sid] = {
					"settlement_id": sid,
					"order_bps": clampi(BPS_BASE - unrest_bps, 1000, BPS_BASE),
					"unrest_bps": unrest_bps,
					"crisis_count": 0,
					"cleared_count": 0,
					"scandals_count": 0,
					"covered_up_count": 0,
					"restrike_count": 0,
				}

	# 3. Ingest real Chronicle notables (with exact 8-axis integer traits!)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:625")
	if chronicle.has_method(&"get_notables"):
		var raw_nots: Array = chronicle.call(&"get_notables", 0)
		for nv in raw_nots:
			if nv is Dictionary and (nv as Dictionary).has("id"):
				var nd: Dictionary = nv
				var nid := int(nd["id"])
				var traits_arr: Array[int] = []
				var raw_t: Variant = nd.get("traits", [])
				if raw_t is PackedInt32Array or raw_t is Array:
					for tv in raw_t:
						traits_arr.append(int(tv))
				while traits_arr.size() < 8:
					traits_arr.append(0)
				notables[nid] = {
					"id": nid,
					"name": String(nd.get("name", "Notable_%d" % nid)),
					"role": String(nd.get("role", "commoner")),
					"residence": int(nd.get("residence", 0)),
					"liege": int(nd.get("liege", 0)),
					"age": int(nd.get("age", 30)),
					"traits": traits_arr,
				}
				if not notable_reputations.has(nid):
					notable_reputations[nid] = {
						"notable_id": nid,
						"status": "free",
						"convicted_count": 0,
						"wrongfully_accused_count": 0,
						"covered_up_count": 0,
					}

	# 4. Scan live Chronicle events, situations & active caravans for real world pressures
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:657")
	var ch_events: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:658")
	if chronicle.has_method(&"events_since"):
		var raw_evs: Variant = chronicle.call(&"events_since", 0, 0.0, false)
		if raw_evs is Array:
			for ev in (raw_evs as Array):
				if ev is Dictionary:
					ch_events.append(ev as Dictionary)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:664")
	chronicle_events_scanned = ch_events.size()

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:666")
	var ch_sits: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:667")
	var ch_caravans: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:668")
	if chronicle.has_method(&"view"):
		var view: Object = chronicle.call(&"view")
		if view != null:
			if view.has_method(&"get_all_situations"):
				var raw_sits: Variant = view.call(&"get_all_situations", 0)
				if raw_sits is Array:
					for sv in (raw_sits as Array):
						if sv is Dictionary:
							ch_sits.append(sv as Dictionary)
			if view.has_method(&"get_active_caravans"):
				var raw_cars: Variant = view.call(&"get_active_caravans")
				if raw_cars is Array:
					for cv in (raw_cars as Array):
						if cv is Dictionary:
							ch_caravans.append(cv as Dictionary)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:683")
	chronicle_situations_scanned = ch_sits.size()

	# Index events & situations by settlement for pressure scoring
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:686")
	var events_by_setl: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:687")
	for ev: Dictionary in ch_events:
		var pl := int(ev.get("place", 0))
		if pl != 0 and settlements.has(pl):
			if not events_by_setl.has(pl):
				events_by_setl[pl] = []
			(events_by_setl[pl] as Array).append(ev)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:694")
	var sits_by_kind: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:695")
	for sit: Dictionary in ch_sits:
		var kt := String(sit.get("kind_token", ""))
		if not sits_by_kind.has(kt):
			sits_by_kind[kt] = []
		(sits_by_kind[kt] as Array).append(sit)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:701")
	var sids := _sorted_int_keys(settlements)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:702")
	var ensure_all_six := bool(options.get("ensure_all_archetypes", true))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:703")
	var target_archetypes: Array[String] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:704")
	if options.has("archetypes") and options["archetypes"] is Array:
		for av in (options["archetypes"] as Array):
			var ak := String(av)
			if archetype_specs().has(ak) and not (ak in target_archetypes):
				target_archetypes.append(ak)
	else:
		target_archetypes = ARCHETYPE_ORDER.duplicate()

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:712")
	var spawned_ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:713")
	var used_setl_idx := 0
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:714")
	for ai in target_archetypes.size():
		var arch: String = target_archetypes[ai]
		var anchor := _pick_chronicle_anchor(arch, sids, events_by_setl, sits_by_kind, ch_events, ch_caravans, used_setl_idx)
		used_setl_idx += 1
		if not ensure_all_six and int(anchor.get("pressure_score", 0)) <= 0:
			continue
		var created := _generate_emergent_contract(arch, anchor, false, 0)
		if bool(created.get("ok", false)):
			spawned_ids.append(int(created["contract_id"]))

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd synthesize_from_chronicle:724")
	return {
		"ok": true,
		"settlement_count": settlements.size(),
		"faction_count": factions.size(),
		"notable_count": notables.size(),
		"events_scanned": chronicle_events_scanned,
		"situations_scanned": chronicle_situations_scanned,
		"contracts_generated": spawned_ids.size(),
		"contract_ids": spawned_ids,
	}


func _pick_chronicle_anchor(
	archetype: String,
	sids: Array[int],
	events_by_setl: Dictionary,
	sits_by_kind: Dictionary,
	ch_events: Array[Dictionary],
	ch_caravans: Array[Dictionary],
	rot_idx: int
) -> Dictionary:
	var preferred_sit_kinds: Array[String] = []
	var keywords: Array[String] = []
	# Which chronicle situations and event words feed each archetype: theme data ("anchors"), since the words
	# follow the chronicle text the theme writes.
	var anchor_def: Variant = (archetype_text("anchors") as Dictionary).get(archetype, {})
	if anchor_def is Dictionary:
		preferred_sit_kinds.assign((anchor_def as Dictionary).get("situation_kinds", []))
		keywords.assign((anchor_def as Dictionary).get("keywords", []))

	# 1. Try matching a real live Chronicle Situation first
	for sk: String in preferred_sit_kinds:
		if sits_by_kind.has(sk):
			var slist: Array = sits_by_kind[sk]
			if not slist.is_empty():
				var sit: Dictionary = slist[rot_idx % slist.size()]
				var pl := int(sit.get("place", 0))
				if settlements.has(pl):
					var why_arr: Array = sit.get("why", [])
					var trigger_txt := String(why_arr[0]) if not why_arr.is_empty() else ("Chronicle situation '%s' in %s" % [sk, String((settlements[pl] as Dictionary)["name"])])
					return {
						"settlement_id": pl,
						"source_event_id": int(sit.get("event", 0)),
						"source_situation_id": int(sit.get("id", 0)),
						"source_kind": "chronicle_situation:" + sk,
						"source_summary": ChronicleFormat.format_why_line(trigger_txt),
						"pressure_score": 850 + int(round(float(sit.get("urgency", 0.5)) * 400.0)),
					}

	# 2. Match a real Chronicle event by keyword / settlement unrest
	var best_sid := sids[rot_idx % sids.size()]
	var best_ev: Dictionary = {}
	var best_score := -1
	for i in sids.size():
		var sid := sids[(rot_idx + i) % sids.size()]
		var sd: Dictionary = settlements[sid]
		var score := int(sd["unrest_bps"]) / 20
		if bool(sd["famine"]):
			score += 220
		if int(sd["ruined"]) > 0:
			score += 180
		if archetype == "caravan_relief" and int(sd["caravans"]) > 0:
			score += 150
		var ev_list: Array = events_by_setl.get(sid, [])
		var matched_ev: Dictionary = {}
		for ei in range(ev_list.size() - 1, -1, -1):
			var ev: Dictionary = ev_list[ei]
			var txt_lo := String(ev.get("text", "")).to_lower()
			var kw_hit := false
			for kw: String in keywords:
				if txt_lo.find(kw) != -1:
					kw_hit = true
					break
			if kw_hit:
				matched_ev = ev
				score += 400
				break
			if matched_ev.is_empty():
				matched_ev = ev
		# Spread archetypes cleanly across distinct settlements when scores are close
		if i == 0:
			score += 90
		if score > best_score:
			best_score = score
			best_sid = sid
			best_ev = matched_ev

	if best_ev.is_empty() and not ch_events.is_empty():
		best_ev = ch_events[(ch_events.size() - 1 - (rot_idx % ch_events.size()))]

	var src_ev_id := int(best_ev.get("id", 0))
	if src_ev_id == 0:
		src_ev_id = _alloc_record_id(best_sid ^ RealmRng.hash_string(archetype))
	var src_txt := String(best_ev.get("text", ""))
	if src_txt.is_empty():
		var car_hint := " (%d active convoys on regional roads)" % ch_caravans.size() if archetype == "caravan_relief" and not ch_caravans.is_empty() else ""
		src_txt = "Rising local unrest in %s%s" % [String((settlements[best_sid] as Dictionary)["name"]), car_hint]
	else:
		src_txt = ChronicleFormat.format_why_line(src_txt)

	return {
		"settlement_id": best_sid,
		"source_event_id": src_ev_id,
		"source_situation_id": 0,
		"source_kind": "chronicle_event",
		"source_summary": src_txt,
		"pressure_score": maxi(350, best_score),
	}


func _select_issuer_and_suspects(settlement_id: int, faction_id: int, archetype: String, contract_id: int, forced_culprit_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var all_nids := _sorted_int_keys(notables)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:836")
	var local_nids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:837")
	var other_nids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:838")
	for nid: int in all_nids:
		var nd: Dictionary = notables[nid]
		var st_rec: Dictionary = notable_reputations.get(nid, {})
		if String(st_rec.get("status", "free")) == "convicted":
			continue
		if int(nd["residence"]) == settlement_id:
			local_nids.append(nid)
		else:
			other_nids.append(nid)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:848")
	var pool: Array[int] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:849")
	pool.append_array(local_nids)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:850")
	pool.append_array(other_nids)

	# Pick issuer (prefer local official / faction leader / first local notable)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:853")
	var issuer_id := 0
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:854")
	var fac: Dictionary = factions.get(faction_id, {})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:855")
	var issuer_roles: Array = archetype_text("issuer_roles")
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:856")
	for nid: int in local_nids:
		var role := String((notables[nid] as Dictionary).get("role", "")).to_lower()
		if role in issuer_roles:
			issuer_id = nid
			break
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:861")
	if issuer_id == 0 and not local_nids.is_empty():
		var idx := RealmRng.draw_int_range(world_seed, contract_id, RealmRng.STREAM_QST_BEAT, 1, 0, 0, local_nids.size() - 1)
		issuer_id = local_nids[idx]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:864")
	if issuer_id == 0 and int(fac.get("leader", 0)) != 0 and notables.has(int(fac["leader"])):
		issuer_id = int(fac["leader"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:866")
	if issuer_id == 0 and not pool.is_empty():
		issuer_id = pool[0]

	# Build suspect candidate pool (distinct from issuer; 3..4 real Chronicle notables!)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:870")
	var spec: Dictionary = archetype_specs()[archetype]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:871")
	var trait_idx := int(spec["culprit_trait_idx"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:872")
	var trait_sign := int(spec["culprit_trait_sign"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:873")
	var suspect_count := 3 + RealmRng.draw_int_range(world_seed, contract_id, RealmRng.STREAM_QST_DETECT, 2, 0, 0, 1)  # 3 or 4

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:875")
	var scored: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:876")
	for nid: int in pool:
		if nid == issuer_id:
			continue
		var nd: Dictionary = notables[nid]
		var traits: Array = nd["traits"]
		var t_val := int(traits[trait_idx]) * trait_sign
		var local_bonus := 60 if int(nd["residence"]) == settlement_id else 0
		var tie := RealmRng.draw_int_range(world_seed, contract_id ^ nid, RealmRng.STREAM_QST_DETECT, 3, 0, 0, 35)
		scored.append({"nid": nid, "score": t_val + local_bonus + tie})

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:886")
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return int(a["nid"]) < int(b["nid"])
	)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:892")
	var chosen_ids: Array[int] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:893")
	if forced_culprit_id != 0 and notables.has(forced_culprit_id) and forced_culprit_id != issuer_id:
		chosen_ids.append(forced_culprit_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:895")
	for row: Dictionary in scored:
		if chosen_ids.size() >= suspect_count:
			break
		var nid := int(row["nid"])
		if not (nid in chosen_ids):
			chosen_ids.append(nid)

	# Deterministically pick true culprit (trait-weighted highest scorer or forced recidivist!)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:903")
	var culprit_id := forced_culprit_id if (forced_culprit_id != 0 and forced_culprit_id in chosen_ids) else (chosen_ids[0] if not chosen_ids.is_empty() else 0)
	# Deterministically shuffle display order of suspects so the culprit isn't always index 0!
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:905")
	var display_ids: Array[int] = chosen_ids.duplicate()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:906")
	for i in range(display_ids.size() - 1, 0, -1):
		var j := RealmRng.draw_int_range(world_seed, contract_id, RealmRng.STREAM_QST_BEAT, 10 + i, 0, 0, i)
		var tmp := display_ids[i]
		display_ids[i] = display_ids[j]
		display_ids[j] = tmp

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _select_issuer_and_suspects:912")
	return {
		"issuer_id": issuer_id,
		"suspect_ids": display_ids,
		"true_culprit_id": culprit_id,
	}


func _generate_emergent_contract(archetype: String, anchor: Dictionary, is_escalation: bool, prior_contract_id: int, forced_culprit_id: int = 0) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not archetype_specs().has(archetype):
		return {"ok": false, "error": "unknown_archetype"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:922")
	var sid := int(anchor.get("settlement_id", 0))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:923")
	if not settlements.has(sid):
		return {"ok": false, "error": "unknown_settlement"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:926")
	var setl: Dictionary = settlements[sid]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:927")
	var fid := int(setl["owner_faction"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:928")
	var fac_name := String((factions.get(fid, {}) as Dictionary).get("name", "Local Realm"))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:929")
	var place_name := String(setl["name"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:930")
	var cid := _alloc_contract_id(sid, archetype)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:931")
	var spec: Dictionary = archetype_specs()[archetype]

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:933")
	var cast := _select_issuer_and_suspects(sid, fid, archetype, cid, forced_culprit_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:934")
	var issuer_id := int(cast["issuer_id"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:935")
	var suspect_ids: Array[int] = cast["suspect_ids"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:936")
	var culprit_id := int(cast["true_culprit_id"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:937")
	if suspect_ids.size() < 3 or culprit_id == 0:
		return {"ok": false, "error": "insufficient_chronicle_notables"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:940")
	var issuer_nd: Dictionary = notables.get(issuer_id, {"name": String(archetype_text("prose").get("issuer_fallback", "%s")) % place_name, "role": "official"})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:941")
	var issuer_name := String(issuer_nd["name"])

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:943")
	var pressure_score := int(anchor.get("pressure_score", 500))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:944")
	var base_escrow := int(spec["base_escrow_cp"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:945")
	var pressure_bonus := clampi((pressure_score - 300) / 10, 0, 120)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:946")
	var escalation_bonus := 95 if is_escalation else 0
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:947")
	var escrow_coin_cp := base_escrow + pressure_bonus + escalation_bonus
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:948")
	var hush_money_cp := (escrow_coin_cp * int(spec["hush_mult_bps"])) / BPS_BASE

	# Build InvestigationCase with 3..5 deterministic clues across all 4 clue kinds + red herring!
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:951")
	var ic := _build_investigation_case(cid, archetype, sid, place_name, fid, fac_name, suspect_ids, culprit_id)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:953")
	var bindings := {
		"place": place_name,
		"faction": fac_name,
		"issuer": issuer_name,
	}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:958")
	var title := _render_tpl(String(spec["headline_tpl"]), bindings)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:959")
	if is_escalation:
		title = "[ESCALATED] " + title
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:961")
	var brief := _render_tpl(String(spec["brief_tpl"]), bindings)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:962")
	var rumour_line := String(archetype_text("prose").get("rumour_line", "%s: %s")) % [
		place_name, String(anchor.get("source_summary", "local unrest"))
	]

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:966")
	var deadline_days := 7 + RealmRng.draw_int_range(world_seed, cid, RealmRng.STREAM_QST_MOOT, 1, 0, 0, 7)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:967")
	var contract := {
		"contract_id": cid,
		"case_id": ic.case_id,
		"archetype": archetype,
		"badge": String(spec["badge"]),
		"seal_color": String(spec["seal_color"]),
		"title": title,
		"brief": brief,
		"rumour_line": rumour_line,
		"status": "open",                      # open | resolved | covered_up | expired
		"resolution_kind": "",                 # "" | true_conviction | false_accusation | bribe_cover_up
		"resolved_by_slot": -1,
		"accused_suspect_id": 0,
		"bounty_claimed": false,
		"claimed_by_slot": -1,
		"provenance_item_id": 0,
		"settlement_id": sid,
		"settlement_name": place_name,
		"faction_id": fid,
		"faction_name": fac_name,
		"issuer_id": issuer_id,
		"issuer_name": issuer_name,
		"source_event_id": int(anchor.get("source_event_id", 0)),
		"source_situation_id": int(anchor.get("source_situation_id", 0)),
		"source_kind": String(anchor.get("source_kind", "chronicle_event")),
		"source_summary": String(anchor.get("source_summary", "")),
		"pressure_score": pressure_score,
		"escrow_coin_cp": escrow_coin_cp,
		"full_evidence_bonus_cp": 45,
		"hush_money_cp": hush_money_cp,
		"standing_gain": int(spec["standing_gain"]),
		"reputation_gain": int(spec["reputation_gain"]),
		"suspect_ids": suspect_ids.duplicate(),
		"clue_count": ic.clues.size(),
		"posted_tick": current_tick,
		"deadline_tick": current_tick + deadline_days * TICKS_PER_DAY,
		"resolved_tick": -1,
		"escalated": is_escalation,
		"prior_contract_id": prior_contract_id,
	}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1008")
	contracts[cid] = contract
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1009")
	cases[cid] = ic
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1010")
	active_threats[cid] = {
		"contract_id": cid,
		"archetype": archetype,
		"settlement_id": sid,
		"culprit_id": culprit_id,
		"culprit_name": String((ic.suspect_by_id(culprit_id) as Dictionary).get("name", "")),
		"state": "active_crisis",
		"strike_countdown_days": 999,
		"cover_up_slot": -1,
		"restrikes": 0,
	}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1021")
	var sp: Dictionary = settlement_pressures[sid]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1022")
	sp["crisis_count"] = int(sp["crisis_count"]) + 1

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1024")
	rumour_feed.append({
		"rumour_id": _alloc_record_id(cid),
		"contract_id": cid,
		"archetype": archetype,
		"settlement_id": sid,
		"settlement_name": place_name,
		"tick": current_tick,
		"text": rumour_line,
	})

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1034")
	_surface_notice_all_slots(
		String(spec["notice_event"]),
		sid,
		0.76,
		"[Notice Board · %s] %s — Escrow %dcp (%s)." % [String(spec["badge"]), title, escrow_coin_cp, place_name],
		false
	)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1041")
	if String(spec["notice_event"]) != "event.BountyPosted":
		_surface_notice_all_slots(
			"event.BountyPosted",
			sid,
			0.70,
			"Posted in %s: %s (Escrow %dcp)." % [place_name, title, escrow_coin_cp],
			false
		)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _generate_emergent_contract:1050")
	return {"ok": true, "contract_id": cid, "case_id": ic.case_id}


func _build_investigation_case(
	contract_id: int,
	archetype: String,
	settlement_id: int,
	place_name: String,
	faction_id: int,
	faction_name: String,
	suspect_ids: Array[int],
	true_culprit_id: int
) -> InvestigationCase:
	var ic := InvestigationCase.new()
	ic.case_id = _alloc_case_id(contract_id)
	ic.contract_id = contract_id
	ic.archetype = archetype
	ic.settlement_id = settlement_id
	ic.settlement_name = place_name
	ic.faction_id = faction_id
	ic.faction_name = faction_name
	ic.true_culprit_id = true_culprit_id

	var spec: Dictionary = archetype_specs()[archetype]
	var motive_pool: Array = spec["motive_pool"]
	var alibi_pool: Array = spec["alibi_pool"]

	var innocents: Array[int] = []
	for sid: int in suspect_ids:
		if sid != true_culprit_id:
			innocents.append(sid)

	var herring_id := innocents[0]
	var inn2_id := innocents[1]
	var inn3_id := innocents[2] if innocents.size() >= 3 else 0
	ic.red_herring_suspect_id = herring_id

	for idx in suspect_ids.size():
		var sid: int = suspect_ids[idx]
		var nd: Dictionary = notables[sid]
		var m_raw := String(motive_pool[RealmRng.draw_int_range(world_seed, contract_id ^ sid, RealmRng.STREAM_CNT_TEXT, 1 + idx, 0, 0, motive_pool.size() - 1)])
		var a_raw := String(alibi_pool[idx % alibi_pool.size()])
		var b_map := {"place": place_name, "faction": faction_name, "issuer": place_name}
		ic.suspects.append({
			"suspect_id": sid,
			"name": String(nd["name"]),
			"role": String(nd["role"]).capitalize(),
			"faction_id": faction_id,
			"traits": (nd["traits"] as Array).duplicate(),
			"motive": _render_tpl(m_raw, b_map),
			"alibi_claim": _render_tpl(a_raw, b_map),
			"status": "suspect",
		})

	var culprit_name := String((notables[true_culprit_id] as Dictionary)["name"])
	var herring_name := String((notables[herring_id] as Dictionary)["name"])
	var inn2_name := String((notables[inn2_id] as Dictionary)["name"])
	var inn3_name := String((notables[inn3_id] as Dictionary)["name"]) if inn3_id != 0 else inn2_name

	var cb := {
		"place": place_name,
		"faction": faction_name,
		"culprit": culprit_name,
		"herring": herring_name,
		"inn2": inn2_name,  # theme-lint: ok (clue template binding keys, not shown)
		"inn3": inn3_name,  # theme-lint: ok (clue template binding keys, not shown)
	}
	var c_tpls: Dictionary = archetype_clue_templates()[archetype]

	# Decide deterministic clue count in 3..5:
	# - 3 suspects -> 3 or 4 clues
	# - 4 suspects -> 4 or 5 clues (guaranteeing every innocent suspect gets an explicit verified alibi/audit!)
	var extra_roll := RealmRng.draw_int_range(world_seed, contract_id, RealmRng.STREAM_QST_BEAT, 33, 0, 0, 1)
	var target_clues := (4 + extra_roll) if inn3_id != 0 else (3 + extra_roll)

	# Clue 1: Red Herring (`rumour_corroboration`, is_red_herring = true) -> points falsely to `herring_id`!
	var rh_tpl: Dictionary = c_tpls["red_herring"]
	ic.clues.append({
		"clue_id": "clue_1_rumour",
		"kind": "rumour_corroboration",
		"title": String(rh_tpl["title"]),
		"location_hint": String(rh_tpl["loc"]),
		"summary": _render_tpl(String(rh_tpl["tpl"]), cb),
		"reliability_bps": 4600,
		"is_red_herring": true,
		"implicates_suspect_ids": [herring_id],
		"exonerates_suspect_ids": [],
		"weight_by_suspect": {str(herring_id): 52, str(true_culprit_id): 6},
	})

	# Clue 2: Witness Testimony (`witness_testimony`) -> verified alibi exonerating `herring_id`!
	var wt_tpl: Dictionary = c_tpls["witness"]
	ic.clues.append({
		"clue_id": "clue_2_witness",
		"kind": "witness_testimony",
		"title": String(wt_tpl["title"]),
		"location_hint": String(wt_tpl["loc"]),
		"summary": _render_tpl(String(wt_tpl["tpl"]), cb),
		"reliability_bps": 8200,
		"is_red_herring": false,
		"implicates_suspect_ids": [true_culprit_id, inn2_id],
		"exonerates_suspect_ids": [herring_id],
		"weight_by_suspect": {str(herring_id): -50, str(true_culprit_id): 30, str(inn2_id): 24},
	})

	# Clue 3: Ledger Audit (`ledger_audit`) -> exonerates `inn2_id`, implicates `true_culprit_id`!
	var lg_tpl: Dictionary = c_tpls["ledger"]
	var lg_w := {str(inn2_id): -48, str(true_culprit_id): 46}
	var lg_imps: Array[int] = [true_culprit_id]
	if inn3_id != 0:
		lg_w[str(inn3_id)] = 16
		lg_imps.append(inn3_id)
	ic.clues.append({
		"clue_id": "clue_3_ledger",
		"kind": "ledger_audit",
		"title": String(lg_tpl["title"]),
		"location_hint": String(lg_tpl["loc"]),
		"summary": _render_tpl(String(lg_tpl["tpl"]), cb),
		"reliability_bps": 9100,
		"is_red_herring": false,
		"implicates_suspect_ids": lg_imps,
		"exonerates_suspect_ids": [inn2_id],
		"weight_by_suspect": lg_w,
	})

	# Clue 4: Physical Evidence (`physical_evidence`) -> nails `true_culprit_id` (& exonerates `inn3_id` if 4 suspects!)
	if target_clues >= 4:
		var ph_tpl: Dictionary = c_tpls["physical"]
		var ph_ex: Array[int] = []
		if inn3_id != 0:
			ph_ex.append(inn3_id)
		var ph_w := {str(true_culprit_id): 64}
		if inn3_id != 0:
			ph_w[str(inn3_id)] = -54
		ic.clues.append({
			"clue_id": "clue_4_physical",
			"kind": "physical_evidence",
			"title": String(ph_tpl["title"]),
			"location_hint": String(ph_tpl["loc"]),
			"summary": _render_tpl(String(ph_tpl["tpl"]), cb),
			"reliability_bps": 9600,
			"is_red_herring": false,
			"implicates_suspect_ids": [true_culprit_id],
			"exonerates_suspect_ids": ph_ex,
			"weight_by_suspect": ph_w,
		})

	# Clue 5: Final Corroboration (`rumour_corroboration`, verified) -> shatters culprit's alibi!
	if target_clues >= 5:
		var cr_tpl: Dictionary = c_tpls["corroborate"]
		ic.clues.append({
			"clue_id": "clue_5_corroboration",
			"kind": "rumour_corroboration",
			"title": String(cr_tpl["title"]),
			"location_hint": String(cr_tpl["loc"]),
			"summary": _render_tpl(String(cr_tpl["tpl"]), cb),
			"reliability_bps": 8800,
			"is_red_herring": false,
			"implicates_suspect_ids": [true_culprit_id],
			"exonerates_suspect_ids": [],
			"weight_by_suspect": {str(true_culprit_id): 42},
		})

	return ic


# ==============================================================================
# COMMAND BUS & SLOT-SCOPED COMMANDS (2-PLAYER RACE + CLAIM ISOLATION)
# ==============================================================================

func bind_command_bus(bus: CommandBus, ledger: ItemLedger = null, chronicle: Object = null) -> Callable:
	var zzt := Time.get_ticks_usec()
	var prev_sink: Callable = bus.sim_sink
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd bind_command_bus:1222")
	var handler := func(cmd: GameCommand) -> void:
		if _is_emergent_op(cmd.op):
			execute_command(cmd, ledger, chronicle)
		elif prev_sink.is_valid():
			prev_sink.call(cmd)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd bind_command_bus:1227")
	bus.sim_sink = handler
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd bind_command_bus:1228")
	return handler


static func _is_emergent_op(op_name: StringName) -> bool:
	var zzt := Time.get_ticks_usec()
	for row: Array in EMERGENT_COMMANDS:
		if (row[0] as StringName) == op_name:
			return true
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _is_emergent_op:1235")
	return false


func execute_command(cmd: GameCommand, ledger: ItemLedger = null, chronicle: Object = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd execute_command:1241")
	var chk := CommandOps.check_args(cmd.op, cmd.args)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd execute_command:1242")
	if chk != "":
		var err := {"ok": false, "error": chk, "slot": cmd.slot}
		if cmd.slot >= 0:
			_last_command_results[cmd.slot] = err
		return err
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd execute_command:1247")
	var res: Dictionary
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd execute_command:1248")
	match cmd.op:
		&"emergent_accept_contract":
			res = accept_contract(cmd.slot, int(cmd.args["contract_id"]))
		&"emergent_investigate_clue":
			res = investigate_clue(cmd.slot, int(cmd.args["contract_id"]), String(cmd.args["clue_id"]))
		&"emergent_deduce_culprit":
			res = deduce_culprit(cmd.slot, int(cmd.args["contract_id"]), int(cmd.args["accused_suspect_id"]), chronicle)
		&"emergent_cover_up":
			res = cover_up(cmd.slot, int(cmd.args["contract_id"]), chronicle)
		&"emergent_claim_bounty":
			res = claim_bounty(cmd.slot, int(cmd.args["contract_id"]), ledger)
		_:
			res = {"ok": false, "error": "unsupported_emergent_op"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd execute_command:1261")
	if cmd.slot >= 0:
		_last_command_results[cmd.slot] = res
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd execute_command:1263")
	return res


## Slot-scoped contract acceptance: multiple players may race on an open contract,
## while resolved/covered-up contracts reject latecomers with `already_resolved`.
func accept_contract(player_slot: int, contract_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := CommandOps.check_args(&"emergent_accept_contract", {"contract_id": contract_id})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1270")
	if chk != "":
		return {"ok": false, "error": chk}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1272")
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1274")
	if not contracts.has(contract_id):
		return {"ok": false, "error": "unknown_contract_id"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1277")
	var c: Dictionary = contracts[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1278")
	if String(c["status"]) != "open":
		return {
			"ok": false,
			"error": "already_resolved",
			"contract_id": contract_id,
			"status": String(c["status"]),
			"resolved_by_slot": int(c["resolved_by_slot"]),
		}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1287")
	var sl: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1288")
	var acc: Array = sl["accepted_contract_ids"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1289")
	if contract_id in acc:
		return {"ok": false, "error": "already_accepted", "contract_id": contract_id}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1291")
	acc.append(contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1292")
	var notes_map: Dictionary = sl["investigation_notes"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1293")
	var ck := str(contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1294")
	if not notes_map.has(ck):
		notes_map[ck] = {"gathered_clue_ids": [], "last_deduction": {}}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1296")
	sl["command_seq"] = int(sl["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1298")
	command_history.append({
		"op": "emergent_accept_contract",
		"player_slot": player_slot,
		"contract_id": contract_id,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd accept_contract:1304")
	return {
		"ok": true,
		"player_slot": player_slot,
		"contract_id": contract_id,
		"title": String(c["title"]),
		"clue_count": int(c["clue_count"]),
	}


## Slot-isolated clue gathering: updates ONLY `player_slot`'s private investigation notebook!
func investigate_clue(player_slot: int, contract_id: int, clue_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := CommandOps.check_args(&"emergent_investigate_clue", {"contract_id": contract_id, "clue_id": clue_id})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1316")
	if chk != "":
		return {"ok": false, "error": chk}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1318")
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1320")
	if not contracts.has(contract_id) or not cases.has(contract_id):
		return {"ok": false, "error": "unknown_contract_id"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1323")
	var c: Dictionary = contracts[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1324")
	if String(c["status"]) != "open":
		return {
			"ok": false,
			"error": "already_resolved",
			"contract_id": contract_id,
			"resolved_by_slot": int(c["resolved_by_slot"]),
		}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1332")
	var sl: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1333")
	if not (contract_id in (sl["accepted_contract_ids"] as Array)):
		return {"ok": false, "error": "contract_not_accepted"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1336")
	var ic: InvestigationCase = cases[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1337")
	var clue := ic.clue_by_id(clue_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1338")
	if clue.is_empty():
		return {"ok": false, "error": "unknown_clue_id"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1341")
	var notes_map: Dictionary = sl["investigation_notes"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1342")
	var ck := str(contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1343")
	if not notes_map.has(ck):
		notes_map[ck] = {"gathered_clue_ids": [], "last_deduction": {}}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1345")
	var note: Dictionary = notes_map[ck]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1346")
	var gathered: Array = note["gathered_clue_ids"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1347")
	if clue_id in gathered:
		return {"ok": false, "error": "clue_already_gathered", "clue_id": clue_id}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1349")
	gathered.append(clue_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1350")
	gathered.sort()

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1352")
	var deduction := ic.solve_for_clues(gathered)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1353")
	note["last_deduction"] = deduction
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1354")
	sl["command_seq"] = int(sl["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1356")
	command_history.append({
		"op": "emergent_investigate_clue",
		"player_slot": player_slot,
		"contract_id": contract_id,
		"clue_id": clue_id,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd investigate_clue:1363")
	return {
		"ok": true,
		"player_slot": player_slot,
		"contract_id": contract_id,
		"clue": clue.duplicate(true),
		"deduction": deduction,
	}


func evaluate_deduction_for_slot(player_slot: int, contract_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not is_slot_active(player_slot) or not cases.has(contract_id):
		return {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd evaluate_deduction_for_slot:1375")
	var ic: InvestigationCase = cases[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd evaluate_deduction_for_slot:1376")
	var note := get_slot_notes(player_slot, contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd evaluate_deduction_for_slot:1377")
	return ic.solve_for_clues(note.get("gathered_clue_ids", []))


## Resolves an investigation by formally accusing `accused_suspect_id`:
##   - True culprit -> `true_conviction`: crisis cleared, standing/reputation awarded,
##     escrow unlocked for `emergent_claim_bounty` strictly by `player_slot`.
##   - Innocent suspect -> `false_accusation`: innocent notable harmed, player suffers
##     reputation & standing loss + `NoticeFeed` scandal, true culprit remains active!
func deduce_culprit(player_slot: int, contract_id: int, accused_suspect_id: int, chronicle: Object = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := CommandOps.check_args(&"emergent_deduce_culprit", {
		"contract_id": contract_id,
		"accused_suspect_id": accused_suspect_id,
	})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1390")
	if chk != "":
		return {"ok": false, "error": chk}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1392")
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1394")
	if not contracts.has(contract_id) or not cases.has(contract_id):
		return {"ok": false, "error": "unknown_contract_id"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1397")
	var c: Dictionary = contracts[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1398")
	if String(c["status"]) != "open":
		return {
			"ok": false,
			"error": "already_resolved",
			"contract_id": contract_id,
			"resolved_by_slot": int(c["resolved_by_slot"]),
		}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1406")
	var sl: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1407")
	if not (contract_id in (sl["accepted_contract_ids"] as Array)):
		return {"ok": false, "error": "contract_not_accepted"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1410")
	var ic: InvestigationCase = cases[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1411")
	var accused_rec := ic.suspect_by_id(accused_suspect_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1412")
	if accused_rec.is_empty():
		return {"ok": false, "error": "unknown_suspect_id"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1415")
	var note := get_slot_notes(player_slot, contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1416")
	var gathered: Array = note.get("gathered_clue_ids", [])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1417")
	var deduction := ic.solve_for_clues(gathered)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1419")
	var sid := int(c["settlement_id"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1420")
	var fid := int(c["faction_id"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1421")
	var place_name := String(c["settlement_name"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1422")
	var accused_name := String(accused_rec["name"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1423")
	var sp: Dictionary = settlement_pressures[sid]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1424")
	var smap: Dictionary = sl["faction_standing"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1425")
	var fk := str(fid)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1427")
	c["status"] = "resolved"
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1428")
	c["resolved_by_slot"] = player_slot
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1429")
	c["accused_suspect_id"] = accused_suspect_id
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1430")
	c["resolved_tick"] = current_tick
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1431")
	(sl["resolved_contract_ids"] as Array).append(contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1432")
	sl["command_seq"] = int(sl["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1434")
	var is_true := (accused_suspect_id == ic.true_culprit_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1435")
	if is_true:
		c["resolution_kind"] = "true_conviction"
		accused_rec["status"] = "convicted"
		for other_s: Dictionary in ic.suspects:
			if int(other_s["suspect_id"]) != accused_suspect_id:
				other_s["status"] = "cleared"
		var nrep: Dictionary = notable_reputations[accused_suspect_id]
		nrep["status"] = "convicted"
		nrep["convicted_count"] = int(nrep["convicted_count"]) + 1

		# Clear world crisis & restore settlement order!
		active_threats.erase(contract_id)
		sp["cleared_count"] = int(sp["cleared_count"]) + 1
		sp["order_bps"] = clampi(int(sp["order_bps"]) + 850, 0, BPS_BASE)
		sp["unrest_bps"] = clampi(int(sp["unrest_bps"]) - 650, 0, BPS_BASE)

		var st_gain := int(c["standing_gain"])
		var rep_gain := int(c["reputation_gain"])
		smap[fk] = clampi(int(smap.get(fk, 0)) + st_gain, -100, 100)
		sl["reputation"] = clampi(int(sl["reputation"]) + rep_gain, -100, 100)
		sl["true_convictions"] = int(sl["true_convictions"]) + 1

		var conseq := {
			"record_id": _alloc_record_id(contract_id),
			"outcome": "true_conviction",
			"contract_id": contract_id,
			"archetype": String(c["archetype"]),
			"player_slot": player_slot,
			"settlement_id": sid,
			"settlement_name": place_name,
			"accused_id": accused_suspect_id,
			"accused_name": accused_name,
			"true_culprit_id": ic.true_culprit_id,
			"clues_gathered": gathered.size(),
			"total_clues": ic.clues.size(),
			"crisis_cleared": true,
			"standing_delta": st_gain,
			"reputation_delta": rep_gain,
			"tick": current_tick,
			"summary": "Convicted %s in %s (%d/%d clues); crisis cleared and bounty escrow unlocked." % [
				accused_name, place_name, gathered.size(), ic.clues.size()
			],
		}
		world_consequences.append(conseq)
		_emit_conviction_notices(player_slot, sid, place_name, accused_name, String(c["title"]), chronicle)
		command_history.append({
			"op": "emergent_deduce_culprit",
			"player_slot": player_slot,
			"contract_id": contract_id,
			"accused_suspect_id": accused_suspect_id,
			"outcome": "true_conviction",
			"tick": current_tick,
		})
		return {
			"ok": true,
			"outcome": "true_conviction",
			"contract_id": contract_id,
			"player_slot": player_slot,
			"accused_suspect_id": accused_suspect_id,
			"accused_name": accused_name,
			"crisis_cleared": true,
			"standing_delta": st_gain,
			"reputation_delta": rep_gain,
			"bounty_ready_to_claim": true,
			"deduction": deduction,
			"consequence": conseq,
		}

	# NEGATIVE OUTCOME: FALSE ACCUSATION AGAINST INNOCENT NOTABLE!
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1504")
	c["resolution_kind"] = "false_accusation"
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1505")
	accused_rec["status"] = "wrongfully_accused"
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1506")
	var culprit_rec := ic.suspect_by_id(ic.true_culprit_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1507")
	if not culprit_rec.is_empty():
		culprit_rec["status"] = "escaped_active"

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1510")
	var inn_rep: Dictionary = notable_reputations[accused_suspect_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1511")
	inn_rep["status"] = "wrongfully_accused"
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1512")
	inn_rep["wrongfully_accused_count"] = int(inn_rep["wrongfully_accused_count"]) + 1

	# True culprit remains ACTIVE and unrest spikes!
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1515")
	if active_threats.has(contract_id):
		var thr: Dictionary = active_threats[contract_id]
		thr["state"] = "escaped_after_false_accusation"
		thr["strike_countdown_days"] = 3
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1519")
	sp["scandals_count"] = int(sp["scandals_count"]) + 1
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1520")
	sp["unrest_bps"] = clampi(int(sp["unrest_bps"]) + 750, 0, BPS_BASE)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1521")
	sp["order_bps"] = clampi(int(sp["order_bps"]) - 600, 0, BPS_BASE)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1523")
	var st_loss := -22
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1524")
	var rep_loss := -25
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1525")
	var infamy_gain := 35
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1526")
	smap[fk] = clampi(int(smap.get(fk, 0)) + st_loss, -100, 100)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1527")
	sl["reputation"] = clampi(int(sl["reputation"]) + rep_loss, -100, 100)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1528")
	sl["infamy"] = clampi(int(sl["infamy"]) + infamy_gain, 0, 1000)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1529")
	sl["false_accusations"] = int(sl["false_accusations"]) + 1

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1531")
	var harm_rec := {
		"record_id": _alloc_record_id(accused_suspect_id),
		"contract_id": contract_id,
		"innocent_id": accused_suspect_id,
		"innocent_name": accused_name,
		"accuser_slot": player_slot,
		"settlement_id": sid,
		"settlement_name": place_name,
		"harm_kind": "wrongful_imprisonment_and_disgrace",
		"tick": current_tick,
	}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1542")
	innocent_harm_log.append(harm_rec)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1544")
	var scandal_msg := "SCANDAL in %s: %s was wrongfully accused on thin evidence while the true culprit slipped free!" % [
		place_name, accused_name
	]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1547")
	var conseq_bad := {
		"record_id": _alloc_record_id(contract_id ^ 0x5CA1),
		"outcome": "false_accusation",
		"contract_id": contract_id,
		"archetype": String(c["archetype"]),
		"player_slot": player_slot,
		"settlement_id": sid,
		"settlement_name": place_name,
		"accused_id": accused_suspect_id,
		"accused_name": accused_name,
		"true_culprit_id": ic.true_culprit_id,
		"clues_gathered": gathered.size(),
		"total_clues": ic.clues.size(),
		"crisis_cleared": false,
		"culprit_still_active": true,
		"standing_delta": st_loss,
		"reputation_delta": rep_loss,
		"infamy_delta": infamy_gain,
		"tick": current_tick,
		"summary": scandal_msg,
	}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1568")
	world_consequences.append(conseq_bad)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1569")
	_emit_scandal_notices(player_slot, sid, scandal_msg)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1570")
	command_history.append({
		"op": "emergent_deduce_culprit",
		"player_slot": player_slot,
		"contract_id": contract_id,
		"accused_suspect_id": accused_suspect_id,
		"outcome": "false_accusation",
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd deduce_culprit:1578")
	return {
		"ok": true,
		"outcome": "false_accusation",
		"contract_id": contract_id,
		"player_slot": player_slot,
		"accused_suspect_id": accused_suspect_id,
		"accused_name": accused_name,
		"innocent_harmed": true,
		"crisis_cleared": false,
		"culprit_still_active": true,
		"standing_delta": st_loss,
		"reputation_delta": rep_loss,
		"infamy_delta": infamy_gain,
		"bounty_ready_to_claim": false,
		"scandal_text": scandal_msg,
		"deduction": deduction,
		"consequence": conseq_bad,
	}


## Corrupt resolution: player accepts hush money from the true culprit to bury the inquest,
## enriching their purse while leaving the culprit active to strike again!
func cover_up(player_slot: int, contract_id: int, _chronicle: Object = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := CommandOps.check_args(&"emergent_cover_up", {"contract_id": contract_id})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1602")
	if chk != "":
		return {"ok": false, "error": chk}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1604")
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1606")
	if not contracts.has(contract_id) or not cases.has(contract_id):
		return {"ok": false, "error": "unknown_contract_id"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1609")
	var c: Dictionary = contracts[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1610")
	if String(c["status"]) != "open":
		return {
			"ok": false,
			"error": "already_resolved",
			"contract_id": contract_id,
			"resolved_by_slot": int(c["resolved_by_slot"]),
		}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1618")
	var sl: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1619")
	if not (contract_id in (sl["accepted_contract_ids"] as Array)):
		return {"ok": false, "error": "contract_not_accepted"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1622")
	var ic: InvestigationCase = cases[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1623")
	var culprit_rec := ic.suspect_by_id(ic.true_culprit_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1624")
	var culprit_name := String(culprit_rec.get("name", "the culprit"))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1625")
	if not culprit_rec.is_empty():
		culprit_rec["status"] = "shielded_active"

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1628")
	var sid := int(c["settlement_id"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1629")
	var place_name := String(c["settlement_name"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1630")
	var hush_cp := int(c["hush_money_cp"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1631")
	var sp: Dictionary = settlement_pressures[sid]

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1633")
	c["status"] = "covered_up"
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1634")
	c["resolution_kind"] = "bribe_cover_up"
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1635")
	c["resolved_by_slot"] = player_slot
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1636")
	c["resolved_tick"] = current_tick

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1638")
	sl["coin_cp"] = int(sl["coin_cp"]) + hush_cp
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1639")
	sl["hush_money_received_cp"] = int(sl["hush_money_received_cp"]) + hush_cp
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1640")
	sl["infamy"] = clampi(int(sl["infamy"]) + 28, 0, 1000)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1641")
	sl["reputation"] = clampi(int(sl["reputation"]) - 6, -100, 100)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1642")
	sl["cover_ups"] = int(sl["cover_ups"]) + 1
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1643")
	(sl["resolved_contract_ids"] as Array).append(contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1644")
	sl["command_seq"] = int(sl["command_seq"]) + 1

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1646")
	var crep: Dictionary = notable_reputations[ic.true_culprit_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1647")
	crep["covered_up_count"] = int(crep["covered_up_count"]) + 1

	# Leave true culprit ACTIVE & primed to strike again in 2 days!
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1650")
	if active_threats.has(contract_id):
		var thr: Dictionary = active_threats[contract_id]
		thr["state"] = "shielded_active"
		thr["strike_countdown_days"] = 2
		thr["cover_up_slot"] = player_slot

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1656")
	sp["covered_up_count"] = int(sp["covered_up_count"]) + 1
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1657")
	sp["unrest_bps"] = clampi(int(sp["unrest_bps"]) + 400, 0, BPS_BASE)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1659")
	var cover_msg := "Buried inquest in %s for %dcp hush money; %s walks free and remains poised to strike again." % [
		place_name, hush_cp, culprit_name
	]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1662")
	var conseq := {
		"record_id": _alloc_record_id(contract_id ^ 0xB81B),
		"outcome": "bribe_cover_up",
		"contract_id": contract_id,
		"archetype": String(c["archetype"]),
		"player_slot": player_slot,
		"settlement_id": sid,
		"settlement_name": place_name,
		"true_culprit_id": ic.true_culprit_id,
		"culprit_name": culprit_name,
		"hush_money_cp": hush_cp,
		"crisis_cleared": false,
		"culprit_still_active": true,
		"tick": current_tick,
		"summary": cover_msg,
	}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1678")
	world_consequences.append(conseq)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1680")
	if notice_feed != null and notice_feed.has_slot(player_slot):
		notice_feed.push_deed(player_slot, "Bribe", _make_notice_ctx(
			player_slot, sid, 0.68, cover_msg, true
		))

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1685")
	command_history.append({
		"op": "emergent_cover_up",
		"player_slot": player_slot,
		"contract_id": contract_id,
		"hush_money_cp": hush_cp,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd cover_up:1692")
	return {
		"ok": true,
		"outcome": "bribe_cover_up",
		"contract_id": contract_id,
		"player_slot": player_slot,
		"hush_money_cp": hush_cp,
		"coin_cp": int(sl["coin_cp"]),
		"culprit_still_active": true,
		"culprit_id": ic.true_culprit_id,
		"consequence": conseq,
	}


## Exclusive bounty escrow settlement & provenance `ItemLedger` reward minting.
## Strictly guards against double-claims (`already_claimed`) and cross-slot claims (`already_resolved`)!
func claim_bounty(player_slot: int, contract_id: int, ledger: ItemLedger = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var chk := CommandOps.check_args(&"emergent_claim_bounty", {"contract_id": contract_id})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1709")
	if chk != "":
		return {"ok": false, "error": chk}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1711")
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1713")
	if not contracts.has(contract_id) or not cases.has(contract_id):
		return {"ok": false, "error": "unknown_contract_id"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1716")
	var c: Dictionary = contracts[contract_id]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1717")
	var st := String(c["status"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1718")
	if st == "open":
		return {"ok": false, "error": "contract_not_resolved", "contract_id": contract_id}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1721")
	var resolver := int(c["resolved_by_slot"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1722")
	if resolver != player_slot:
		return {
			"ok": false,
			"error": "already_resolved",
			"contract_id": contract_id,
			"resolved_by_slot": resolver,
		}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1730")
	if String(c["resolution_kind"]) != "true_conviction":
		return {
			"ok": false,
			"error": "not_eligible_for_bounty",
			"resolution_kind": String(c["resolution_kind"]),
		}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1737")
	if bool(c["bounty_claimed"]):
		return {
			"ok": false,
			"error": "already_claimed",
			"contract_id": contract_id,
			"claimed_by_slot": int(c["claimed_by_slot"]),
		}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1745")
	var sl: Dictionary = slots[player_slot]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1746")
	var note := get_slot_notes(player_slot, contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1747")
	var gathered_n := (note.get("gathered_clue_ids", []) as Array).size()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1748")
	var full_evidence := gathered_n >= int(c["clue_count"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1749")
	var total_payout_cp := int(c["escrow_coin_cp"]) + (int(c["full_evidence_bonus_cp"]) if full_evidence else 0)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1751")
	c["bounty_claimed"] = true
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1752")
	c["claimed_by_slot"] = player_slot
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1753")
	sl["coin_cp"] = int(sl["coin_cp"]) + total_payout_cp
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1754")
	sl["bounty_coin_earned_cp"] = int(sl["bounty_coin_earned_cp"]) + total_payout_cp
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1755")
	(sl["claimed_bounty_ids"] as Array).append(contract_id)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1756")
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Mint a promoted provenance reward in `ItemLedger` when attached!
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1759")
	var minted_item_id := 0
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1760")
	var minted_display_name := ""
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1761")
	if ledger != null and ledger.is_slot_active(player_slot):
		var minted := _mint_provenance_reward(player_slot, c, ledger, total_payout_cp)
		minted_item_id = int(minted.get("item_id", 0))
		minted_display_name = String(minted.get("display_name", ""))
		c["provenance_item_id"] = minted_item_id
		if minted_item_id != 0:
			(sl["provenance_item_ids"] as Array).append(minted_item_id)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1769")
	command_history.append({
		"op": "emergent_claim_bounty",
		"player_slot": player_slot,
		"contract_id": contract_id,
		"payout_cp": total_payout_cp,
		"provenance_item_id": minted_item_id,
		"tick": current_tick,
	})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd claim_bounty:1777")
	return {
		"ok": true,
		"player_slot": player_slot,
		"contract_id": contract_id,
		"payout_cp": total_payout_cp,
		"full_evidence_bonus_applied": full_evidence,
		"coin_cp": int(sl["coin_cp"]),
		"provenance_item_id": minted_item_id,
		"provenance_item_name": minted_display_name,
	}


func _mint_provenance_reward(player_slot: int, contract: Dictionary, ledger: ItemLedger, payout_cp: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var arch := String(contract["archetype"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1791")
	var spec: Dictionary = archetype_specs()[arch]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1792")
	var ldst: Dictionary = ledger.slot_state(player_slot)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1793")
	var iid := ledger._alloc_item_id(player_slot)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1794")
	var place_name := String(contract["settlement_name"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1795")
	var fac_name := String(contract["faction_name"])
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1796")
	var yr := maxi(1, current_tick / TICKS_PER_YEAR)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1797")
	var disp := "%s of %s" % [String(spec["reward_title"]), place_name]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1798")
	var loot_row := {
		"doc": "Awarded by %s in %s for solving '%s'" % [fac_name, place_name, String(contract["title"])],
		"tags": spec["reward_tags"],
		"uses": ["provenance", "faction_token"],
		"value": float(payout_cp) / 10.0,
	}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1804")
	var it := ItemModel.create_loot_unique(iid, String(spec["reward_loot_id"]), loot_row, {
		"world_seed": world_seed,
		"maker_id": int(contract["issuer_id"]),
		"maker_name": String(contract["issuer_name"]),
		"origin_settlement": place_name,
		"origin_biome": "temperate_meadow",
		"year": yr,
		"tick": current_tick,
		"owner_of_record": int(ldst["person_id"]),
		"holder_id": int(ldst["person_id"]),
		"looter_name": String(ldst["name"]),
		"found_place": place_name,
		"display_name": disp,
		"weight_kg": 0.45,
		"volume_l": 0.4,
	})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1820")
	it.craft_profile["craft_key"] = it.craft_key
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1821")
	it.promote(
		"emergent_contract_conviction:%s" % arch,
		current_tick,
		yr,
		int(ldst["person_id"]),
		String(ldst["name"]),
		place_name
	)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1829")
	(ldst["items"] as Dictionary)[iid] = it
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1830")
	ledger._track_promotion(ldst, iid)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1831")
	ldst["coin"] = int(ldst["coin"]) + payout_cp
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1832")
	ledger._recompute_encumbrance(ldst)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _mint_provenance_reward:1833")
	return {"item_id": iid, "display_name": it.display_name}


# ==============================================================================
# WORLD PRESSURE TICK (COVERED-UP & ESCAPED CULPRITS STRIKE AGAIN!)
# ==============================================================================

## Advances the living rumour mill by `delta_days`. Shielded or escaped culprits whose
## countdown matures strike again, spiking unrest and spawning an escalated follow-up contract!
func advance_world_days(delta_days: int = 1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if delta_days <= 0:
		return {"ok": false, "error": "delta_days_must_be_positive"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd advance_world_days:1845")
	current_tick += delta_days * TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd advance_world_days:1846")
	var restrikes: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd advance_world_days:1847")
	var new_contract_ids: Array[int] = []

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd advance_world_days:1849")
	for cid: int in _sorted_int_keys(active_threats):
		var thr: Dictionary = active_threats[cid]
		var st := String(thr["state"])
		if st != "shielded_active" and st != "escaped_after_false_accusation":
			continue
		var rem := int(thr["strike_countdown_days"]) - delta_days
		thr["strike_countdown_days"] = rem
		if rem <= 0:
			thr["restrikes"] = int(thr["restrikes"]) + 1
			thr["strike_countdown_days"] = 5
			var sid := int(thr["settlement_id"])
			var sp: Dictionary = settlement_pressures[sid]
			sp["restrike_count"] = int(sp["restrike_count"]) + 1
			sp["unrest_bps"] = clampi(int(sp["unrest_bps"]) + 900, 0, BPS_BASE)
			sp["order_bps"] = clampi(int(sp["order_bps"]) - 750, 0, BPS_BASE)

			var culprit_id := int(thr["culprit_id"])
			var culprit_name := String(thr["culprit_name"])
			var place_name := String((settlements[sid] as Dictionary)["name"])
			var arch := String(thr["archetype"])

			var strike_msg := "RE-STRIKE in %s: %s (left free after %s) struck again, forcing an escalated warrant!" % [
				place_name,
				culprit_name,
				"bribe cover-up" if st == "shielded_active" else "false accusation",
			]
			var strike_rec := {
				"record_id": _alloc_record_id(cid ^ 0x5781),
				"outcome": "culprit_restrike",
				"prior_contract_id": cid,
				"archetype": arch,
				"settlement_id": sid,
				"settlement_name": place_name,
				"culprit_id": culprit_id,
				"culprit_name": culprit_name,
				"cause_state": st,
				"cover_up_slot": int(thr["cover_up_slot"]),
				"tick": current_tick,
				"summary": strike_msg,
			}
			world_consequences.append(strike_rec)
			restrikes.append(strike_rec)

			_surface_notice_all_slots("event.ThreatEscalated", sid, 0.90, strike_msg, false)

			var esc_anchor := {
				"settlement_id": sid,
				"source_event_id": int(strike_rec["record_id"]),
				"source_situation_id": 0,
				"source_kind": "culprit_restrike",
				"source_summary": strike_msg,
				"pressure_score": 1100,
			}
			var spawned := _generate_emergent_contract(arch, esc_anchor, true, cid, culprit_id)
			if bool(spawned.get("ok", false)):
				new_contract_ids.append(int(spawned["contract_id"]))

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd advance_world_days:1906")
	return {
		"ok": true,
		"current_tick": current_tick,
		"restrike_count": restrikes.size(),
		"restrikes": restrikes,
		"escalated_contract_ids": new_contract_ids,
	}


# ==============================================================================
# QUERIES & READ-ONLY VIEWS (FOR UI & TESTS)
# ==============================================================================

func get_contract(contract_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not contracts.has(contract_id):
		return {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_contract:1922")
	return (contracts[contract_id] as Dictionary).duplicate(true)


func get_case(contract_id: int) -> InvestigationCase:
	var zzt := Time.get_ticks_usec()
	return cases.get(contract_id, null)


func list_contracts(status_filter: String = "") -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd list_contracts:1931")
	for cid: int in _sorted_int_keys(contracts):
		var c: Dictionary = contracts[cid]
		if status_filter == "" or String(c["status"]) == status_filter:
			out.append(c.duplicate(true))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd list_contracts:1935")
	return out


func list_archetypes_present() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var seen := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd list_archetypes_present:1940")
	for cid: int in _sorted_int_keys(contracts):
		seen[String((contracts[cid] as Dictionary)["archetype"])] = true
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd list_archetypes_present:1942")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd list_archetypes_present:1943")
	for k in seen.keys():
		out.append(String(k))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd list_archetypes_present:1945")
	out.sort()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd list_archetypes_present:1946")
	return out


func get_settlement_pressure(settlement_id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not settlement_pressures.has(settlement_id):
		return {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd get_settlement_pressure:1952")
	return (settlement_pressures[settlement_id] as Dictionary).duplicate(true)


# ==============================================================================
# NOTICE FEED HELPERS (REAL CANONICAL channels.json KEYS)
# ==============================================================================

func _make_notice_ctx(
	_player_slot: int,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> Dictionary:
	var eid := (19 << 56) | next_notice_seq
	next_notice_seq += 1
	return {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"is_actor": player_caused,
		"witnessed": true,
		"acted_on": true,
		"succeeded": true,
		"discovered": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


func _surface_notice_all_slots(
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	if notice_feed == null:
		return
	for sl: int in notice_feed.slot_ids():
		notice_feed.push_event(sl, event_kind, _make_notice_ctx(sl, settlement_id, importance, text, player_caused))


func _emit_conviction_notices(player_slot: int, settlement_id: int, place_name: String, culprit_name: String, title: String, chronicle: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var msg := "Verdict in %s: %s convicted for '%s'; the streets breathe easier." % [place_name, culprit_name, title]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _emit_conviction_notices:2001")
	if notice_feed != null and notice_feed.has_slot(player_slot):
		notice_feed.push_deed(player_slot, "Accuse", _make_notice_ctx(player_slot, settlement_id, 0.84, msg, true))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _emit_conviction_notices:2003")
	_surface_notice_all_slots("event.Verdict", settlement_id, 0.82, msg, true)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _emit_conviction_notices:2004")
	if chronicle != null and chronicle.has_method(&"submit_deed") and chronicle.has_method(&"players"):
		for row in chronicle.call(&"players"):
			if row is Dictionary and int(row.get("slot", -1)) == player_slot and bool(row.get("active", false)):
				var sl: Dictionary = slots[player_slot]
				var seq := int(row.get("last_client_seq", 0)) + int(sl["command_seq"]) + 1
				chronicle.call(&"submit_deed", {
					"slot": player_slot,
					"bubble_seq": seq,
					"agent": int(row.get("person", int(sl["person_id"]))),
					"action": "DEED_MEDIATE_FEUD",
					"place": settlement_id,
					"witnesses": [int(row.get("person", 1))],
				})
				break


func _emit_scandal_notices(player_slot: int, settlement_id: int, scandal_msg: String) -> void:
	var zzt := Time.get_ticks_usec()
	if notice_feed != null and notice_feed.has_slot(player_slot):
		notice_feed.push_deed(player_slot, "Accuse", _make_notice_ctx(player_slot, settlement_id, 0.92, scandal_msg, true))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _emit_scandal_notices:2023")
	_surface_notice_all_slots("event.Judgement", settlement_id, 0.90, scandal_msg, true)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd _emit_scandal_notices:2024")
	_surface_notice_all_slots("event.BountyPosted", settlement_id, 0.85, scandal_msg, true)


# ==============================================================================
# DETERMINISTIC DIGEST & LOSSLESS $i64 PERSISTENCE (SaveGame Format-3 .rlmsav)
# ==============================================================================

func state_hash() -> String:
	var zzt := Time.get_ticks_usec()
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var setl_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2038")
	for sid: int in _sorted_int_keys(settlements):
		setl_out[str(sid)] = (settlements[sid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2041")
	var fac_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2042")
	for fid: int in _sorted_int_keys(factions):
		fac_out[str(fid)] = (factions[fid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2045")
	var not_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2046")
	for nid: int in _sorted_int_keys(notables):
		not_out[str(nid)] = (notables[nid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2049")
	var press_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2050")
	for sid: int in _sorted_int_keys(settlement_pressures):
		press_out[str(sid)] = (settlement_pressures[sid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2053")
	var nrep_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2054")
	for nid: int in _sorted_int_keys(notable_reputations):
		nrep_out[str(nid)] = (notable_reputations[nid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2057")
	var con_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2058")
	for cid: int in _sorted_int_keys(contracts):
		con_out[str(cid)] = (contracts[cid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2061")
	var case_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2062")
	for cid: int in _sorted_int_keys(cases):
		case_out[str(cid)] = (cases[cid] as InvestigationCase).export_case_dict()

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2065")
	var thr_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2066")
	for cid: int in _sorted_int_keys(active_threats):
		thr_out[str(cid)] = (active_threats[cid] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2069")
	var slot_out := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2070")
	for sl: int in _sorted_int_keys(slots):
		slot_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2073")
	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"chronicle_bound": chronicle_bound,
		"chronicle_events_scanned": chronicle_events_scanned,
		"chronicle_situations_scanned": chronicle_situations_scanned,
		"next_contract_seq": next_contract_seq,
		"next_record_seq": next_record_seq,
		"next_notice_seq": next_notice_seq,
		"settlements": setl_out,
		"factions": fac_out,
		"notables": not_out,
		"settlement_pressures": press_out,
		"notable_reputations": nrep_out,
		"contracts": con_out,
		"cases": case_out,
		"active_threats": thr_out,
		"slots": slot_out,
		"rumour_feed": rumour_feed.duplicate(true),
		"world_consequences": world_consequences.duplicate(true),
		"innocent_harm_log": innocent_harm_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2098")
	if not systems_rumor_delay_enabled:
		body["systems_rumor_delay_enabled"] = false
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd export_state_dict:2100")
	return RealmRng.sealed(body, "checksum_sha256", true) if include_checksum else body


## Atomic lossless `$i64` restore, rejecting tampered or malformed payloads cleanly!
func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2107")
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2108")
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_emergent_contracts_format"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2110")
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2113")
	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	# Stage into fresh locals before swapping (atomic rollback on error)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2123")
	var new_settlements := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2124")
	for sk: String in (d.get("settlements", {}) as Dictionary).keys():
		var sd: Dictionary = ((d["settlements"] as Dictionary)[sk] as Dictionary).duplicate(true)
		new_settlements[int(sd["id"])] = sd

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2128")
	var new_factions := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2129")
	for fk: String in (d.get("factions", {}) as Dictionary).keys():
		var fd: Dictionary = ((d["factions"] as Dictionary)[fk] as Dictionary).duplicate(true)
		new_factions[int(fd["id"])] = fd

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2133")
	var new_notables := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2134")
	for nk: String in (d.get("notables", {}) as Dictionary).keys():
		var nd: Dictionary = ((d["notables"] as Dictionary)[nk] as Dictionary).duplicate(true)
		new_notables[int(nd["id"])] = nd

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2138")
	var new_pressures := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2139")
	for pk: String in (d.get("settlement_pressures", {}) as Dictionary).keys():
		var pd: Dictionary = ((d["settlement_pressures"] as Dictionary)[pk] as Dictionary).duplicate(true)
		new_pressures[int(pd["settlement_id"])] = pd

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2143")
	var new_nreps := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2144")
	for rk: String in (d.get("notable_reputations", {}) as Dictionary).keys():
		var rd: Dictionary = ((d["notable_reputations"] as Dictionary)[rk] as Dictionary).duplicate(true)
		new_nreps[int(rd["notable_id"])] = rd

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2148")
	var new_contracts := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2149")
	for ck: String in (d.get("contracts", {}) as Dictionary).keys():
		var cd: Dictionary = ((d["contracts"] as Dictionary)[ck] as Dictionary).duplicate(true)
		var cid := int(cd["contract_id"])
		var sids_clean: Array[int] = []
		for sv in cd.get("suspect_ids", []):
			sids_clean.append(int(sv))
		cd["suspect_ids"] = sids_clean
		new_contracts[cid] = cd

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2158")
	var new_cases := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2159")
	for ck: String in (d.get("cases", {}) as Dictionary).keys():
		var ic := InvestigationCase.import_case_dict((d["cases"] as Dictionary)[ck])
		if ic == null:
			return {"ok": false, "error": "corrupted_investigation_case"}
		new_cases[ic.contract_id] = ic

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2165")
	var new_threats := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2166")
	for tk: String in (d.get("active_threats", {}) as Dictionary).keys():
		var td: Dictionary = ((d["active_threats"] as Dictionary)[tk] as Dictionary).duplicate(true)
		new_threats[int(td["contract_id"])] = td

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2170")
	var new_slots := {}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2171")
	for sk: String in (d.get("slots", {}) as Dictionary).keys():
		var sld: Dictionary = ((d["slots"] as Dictionary)[sk] as Dictionary).duplicate(true)
		new_slots[int(sld["player_slot"])] = sld

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2175")
	world_seed = int(d.get("world_seed", 1))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2176")
	current_tick = int(d.get("current_tick", TICKS_PER_DAY * 30))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2177")
	systems_rumor_delay_enabled = bool(d.get("systems_rumor_delay_enabled", true))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2178")
	chronicle_bound = bool(d.get("chronicle_bound", false))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2179")
	chronicle_events_scanned = int(d.get("chronicle_events_scanned", 0))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2180")
	chronicle_situations_scanned = int(d.get("chronicle_situations_scanned", 0))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2181")
	next_contract_seq = int(d.get("next_contract_seq", 1))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2182")
	next_record_seq = int(d.get("next_record_seq", 1))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2183")
	next_notice_seq = int(d.get("next_notice_seq", 1))

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2185")
	settlements = new_settlements
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2186")
	factions = new_factions
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2187")
	notables = new_notables
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2188")
	settlement_pressures = new_pressures
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2189")
	notable_reputations = new_nreps
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2190")
	contracts = new_contracts
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2191")
	cases = new_cases
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2192")
	active_threats = new_threats
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2193")
	slots = new_slots

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2195")
	rumour_feed.clear()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2196")
	for r in (d.get("rumour_feed", []) as Array):
		if r is Dictionary:
			rumour_feed.append((r as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2199")
	world_consequences.clear()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2200")
	for r in (d.get("world_consequences", []) as Array):
		if r is Dictionary:
			world_consequences.append((r as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2203")
	innocent_harm_log.clear()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2204")
	for r in (d.get("innocent_harm_log", []) as Array):
		if r is Dictionary:
			innocent_harm_log.append((r as Dictionary).duplicate(true))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2207")
	command_history.clear()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2208")
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd import_state_dict:2212")
	return {"ok": true, "state_hash": state_hash()}


## Packs this `RumourContractEngine` (and optional `ItemLedger`) into a canonical `SaveGame`
## Format-3 `.rlmsav` binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `QDIR` section 255 +
## per-slot slices, `END_`, lossless `$i64`, CRC-32).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var slots_clean: Array[int] = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2220")
	for sv in active_slots:
		var si := int(sv)
		if si >= 0 and not (si in slots_clean):
			slots_clean.append(si)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2224")
	slots_clean.sort()
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2225")
	if slots_clean.is_empty():
		slots_clean.append(0)

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2228")
	var max_slot := slots_clean[-1]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2229")
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": _ThemeData.active_id(),
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-emergent-contracts",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "emergent_rumour_contracts_state",
	}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2244")
	var qdir_sections: Array = []
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2245")
	qdir_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2246")
	for s: int in slots_clean:
		qdir_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2249")
	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2253")
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2257")
	chunks.append(SaveGame.make_sectioned_chunk("QDIR", qdir_sections, 1, SaveGame.F_OPTIONAL))

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd pack_format3_envelope:2259")
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `RumourContractEngine` (and optional `ItemLedger`) from a `SaveGame`
## Format-3 `.rlmsav` binary envelope, verifying CRC-32 & SHA-256 integrity!
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var read_res := SaveGame.read_envelope(bytes)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2266")
	if not bool(read_res.get("ok", false)):
		return {
			"ok": false,
			"error": String(read_res.get("error", "read_envelope_failed")),
			"code": String(read_res.get("code", "")),
		}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2272")
	var env: Dictionary = read_res["envelope"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2273")
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2274")
	if not by_tag.has("QDIR"):
		return {"ok": false, "error": "missing_QDIR_chunk"}
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2276")
	var qdir: Dictionary = by_tag["QDIR"]
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2277")
	var decoded: Dictionary = qdir.get("decoded_sections", {})
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2278")
	var shared_key := str(SaveGame.SHARED_SECTION)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2279")
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_QDIR_shared_section_255"}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2282")
	var eng := RumourContractEngine.new(1, TICKS_PER_DAY * 30)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2283")
	var imp := eng.import_state_dict(decoded[shared_key], true)
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2284")
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2287")
	var ledger_ok := true
	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2288")
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "error": String(lres.get("error", "ldgr_restore_failed"))}

	zzt = LoadTrace.zz(zzt, "rumour_contract_engine.gd unpack_format3_envelope:2294")
	return {
		"ok": true,
		"engine": eng,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": eng.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
