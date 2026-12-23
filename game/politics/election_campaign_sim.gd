class_name ElectionCampaignSim
extends RefCounted
## GAPS G-45: Player-facing election campaigns & pure-function ballot-day vote counter (Pillar P8 NPC-cheap).
##
## Architecture:
##   - NPC side: `score_ballot()` & `tally_campaign()` are pure deterministic integer functions:
##     each elector votes for the candidate with the highest
##       `opinion_bp + trait_fit(elector_traits, platform) + bond_bonus(oath/debt/kin/rival/bribe)
##        + speech_momentum_bp - scandal_penalty_bp`,
##     ties broken deterministically via `RealmRng.STREAM_POL_SUCCESSION`.
##   - Player side: strictly MULTIPLAYER_READY per valid `player_slot: int` (0..254), ZERO singletons.
##     Campaign verbs: stand (rank-gated), lobby elector, buy vote (emits Bribe Deed + witness scandal risk),
##     smear rival (emits Lie Deed + backfire risk), deliver speech before the assembly, tally on ballot day.
##   - Persistence: `$i64`-safe `export_state_dict()` / `import_state_dict()` + `GameSession` `NOTB` chunk adapter.
##   - A walked town's election (TownElection, game/world/townlife/parts/town_election.gd) is a campaign of this sim too
##     (`open_town_campaign`): it is `held` until the town's own hour (neither `advance_day` nor a panel counts it before),
##     a slot may also act for another candidate (`for_candidate`), within the campaign's `limits`, and cast a ballot of its
##     own; `count(c, slot)` tells what the vote would have been without one slot's words and money.
##   - Theme-neutral: all platforms/tuning loaded from `data/politics/election_campaigns.json`.

const DATA_REL := "politics/election_campaigns.json"
const SCHEMA_VERSION := 1

const OP_SPECS := {
	&"election_stand": {"route": CommandOps.Route.SIM, "req": ["campaign_id", "platform_id", "rank"]},
	&"election_lobby": {"route": CommandOps.Route.SIM, "req": ["campaign_id", "elector_id"]},
	&"election_bribe": {"route": CommandOps.Route.SIM, "req": ["campaign_id", "elector_id", "offer_units"]},
	&"election_smear": {"route": CommandOps.Route.SIM, "req": ["campaign_id", "target_candidate_id", "claim_tag"]},
	&"election_speech": {"route": CommandOps.Route.SIM, "req": ["campaign_id", "platform_id"]},
	&"election_tally": {"route": CommandOps.Route.SIM, "req": ["campaign_id"]},
	&"election_vote": {"route": CommandOps.Route.SIM, "req": ["campaign_id", "candidate_id"]},
}

var world_seed: int = 1
var current_day: int = 1
var campaigns: Dictionary = {}       # int campaign_id -> Dictionary
var slot_ledgers: Dictionary = {}    # int slot -> Dictionary (per-slot actions, deeds emitted, history)
var next_campaign_id: int = 70001
var notice_feed: NoticeFeed = null
var _rules: Dictionary = {}


static func register_ops() -> Dictionary:
	var registered: Array[String] = []
	var failed: Array[String] = []
	var keys := OP_SPECS.keys()
	# by text: a bare sort() orders StringNames by where they lie in memory (docs/slice/determinism/README.md)
	keys.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for op_name: StringName in keys:
		var sp: Dictionary = OP_SPECS[op_name]
		if CommandOps.register(op_name, int(sp["route"]), sp["req"]):
			registered.append(String(op_name))
		else:
			failed.append(String(op_name))
	return {"ok": failed.is_empty(), "registered": registered, "failed": failed}


func _init(p_seed: int = 1, p_notice_feed: NoticeFeed = null, override_rules: Dictionary = {}) -> void:
	world_seed = p_seed
	notice_feed = p_notice_feed
	_rules = override_rules.duplicate(true) if not override_rules.is_empty() else _load_rules()
	register_ops()


static func _load_rules() -> Dictionary:
	var loaded: Variant = DataPacks.load_json(DATA_REL) if ClassDB.class_exists(&"Object") else null
	if loaded is Dictionary and not (loaded as Dictionary).is_empty():
		return (loaded as Dictionary).duplicate(true)
	var raw: Variant = DataRoot.load_json(DATA_REL)
	return (raw as Dictionary).duplicate(true) if raw is Dictionary else {}


func rules() -> Dictionary:
	return _rules


func _ensure_slot(slot: int) -> Dictionary:
	if not slot_ledgers.has(slot):
		slot_ledgers[slot] = {
			"slot": slot,
			"actions": 0,
			"bribes_paid": 0,
			"smears_made": 0,
			"speeches_given": 0,
			"elections_won": 0,
			"deeds": [],
		}
	return slot_ledgers[slot] as Dictionary


func join_slot(slot: int) -> void:
	_ensure_slot(slot)


func leave_slot(_slot: int) -> void:
	pass


func _platform_def(platform_id: String) -> Dictionary:
	for p_v: Variant in _rules.get("platforms", []):
		if p_v is Dictionary and String((p_v as Dictionary).get("id", "")) == platform_id:
			return p_v as Dictionary
	return {}


## Opens a new election campaign for a seat/settlement with deterministic ballot clock and NPC elector roster.
## `electors`: Array of `{id: int, name?: String, traits?: Dictionary, opinions?: Dictionary, bonds?: Dictionary}`
## `npc_candidates`: Array of `{id: int, name?: String, platform_id: String}`
func open_campaign(
	seat_id: String,
	settlement_id: int,
	electors: Array,
	npc_candidates: Array,
	days_until_ballot: int = -1
) -> Dictionary:
	var cid := next_campaign_id
	next_campaign_id += 1
	var days := days_until_ballot if days_until_ballot > 0 else int(_rules.get("default_campaign_days", 14))
	var cands := {}
	for nc_v: Variant in npc_candidates:
		if not (nc_v is Dictionary):
			continue
		var nc: Dictionary = nc_v
		var cand_id := String(nc.get("id", ""))
		if cand_id == "":
			continue
		cands[cand_id] = {
			"id": cand_id,
			"name": String(nc.get("name", cand_id)),
			"slot": -1,
			"platform_id": String(nc.get("platform_id", "custom_and_oath")),
			"momentum_bp": 0,
			"scandal_bp": 0,
			"lobby_bp_by_elector": {},
			"bribe_bp_by_elector": {},
		}
	var elec_map := {}
	for e_v: Variant in electors:
		if not (e_v is Dictionary):
			continue
		var e: Dictionary = e_v
		var eid := int(e.get("id", 0))
		if eid == 0:
			continue
		elec_map[eid] = {
			"id": eid,
			"name": String(e.get("name", "elector_%d" % eid)),
			"traits": (e.get("traits", {}) as Dictionary).duplicate(true),
			"opinions": (e.get("opinions", {}) as Dictionary).duplicate(true),
			"bonds": (e.get("bonds", {}) as Dictionary).duplicate(true),
		}
	campaigns[cid] = {
		"id": cid,
		"seat_id": seat_id,
		"settlement_id": settlement_id,
		"opened_day": current_day,
		"ballot_day": current_day + days,
		"state": "open",
		"candidates": cands,
		"electors": elec_map,
		"winner_id": "",
		"tally": {},
	}
	return {"ok": true, "campaign_id": cid, "ballot_day": current_day + days}


## The one open campaign of a walked town's seat, held until its hour: whatever was open for that seat gives way to it (its
## id is kept, and a slot already standing in it stands in this one). `limits`: what one slot may do in it, {speeches, bribes}, and
## `speech_bar_bp`, what a speech must be better than; `count_hour`, the hour a refused count names.
func open_town_campaign(seat_id: String, settlement_id: int, electors: Array, npc_candidates: Array, town_day: int, days_until: int, limits: Dictionary) -> Dictionary:
	var old_id := 0
	var standing := {}
	var ids := campaigns.keys()
	ids.sort()
	for id_v: Variant in ids:
		var o: Dictionary = campaigns[id_v]
		if String(o["seat_id"]) == seat_id and String(o["state"]) == "open":
			old_id = int(id_v)
			for k: Variant in (o["candidates"] as Dictionary).keys():
				if int(((o["candidates"] as Dictionary)[k] as Dictionary).get("slot", -1)) >= 0:
					standing[k] = (o["candidates"] as Dictionary)[k]
			campaigns.erase(id_v)
	var r := open_campaign(seat_id, settlement_id, electors, npc_candidates, maxi(1, days_until))
	var cid := int(r["campaign_id"])
	var c: Dictionary = campaigns[cid]
	if old_id != 0:
		campaigns.erase(cid)
		cid = old_id
		c["id"] = cid
		campaigns[cid] = c
	(c["candidates"] as Dictionary).merge(standing)
	c["ballot_day"] = current_day + maxi(0, days_until)
	c["town_day"] = town_day
	c["held"] = true
	c["limits"] = limits.duplicate(true)
	c["by_slot"] = {}
	_forget_old(seat_id)
	return {"ok": true, "campaign_id": cid}


## The campaign of `seat_id` for the town's day `town_day`, {} when none was opened.
func town_campaign(seat_id: String, town_day: int) -> Dictionary:
	for c_v: Variant in campaigns.values():
		var c: Dictionary = c_v
		if String(c["seat_id"]) == seat_id and int(c.get("town_day", -1)) == town_day:
			return c
	return {}


## Of a seat's counted elections the last KEEP_CLOSED stay in the book.
const KEEP_CLOSED := 4

func _forget_old(seat_id: String) -> void:
	var done: Array = []
	for id_v: Variant in campaigns.keys():
		var c: Dictionary = campaigns[id_v]
		if String(c["seat_id"]) == seat_id and String(c["state"]) == "closed" and c.has("town_day"):
			done.append([int(c["town_day"]), int(id_v)])
	done.sort()
	for i in maxi(0, done.size() - KEEP_CLOSED):
		campaigns.erase(int(done[i][1]))


## What `slot` has done in a town's campaign: {speech: {candidate_id, delta_bp, against}, bribes: [{elector_id, candidate_id,
## bp, scandal_bp, seen}], ballot: candidate id}.
func acts_of(c: Dictionary, slot: int) -> Dictionary:
	return (c.get("by_slot", {}) as Dictionary).get(str(slot), {}) as Dictionary


func _note(c: Dictionary, slot: int, key: String, v: Variant) -> void:
	if not c.has("by_slot"):
		return
	var by: Dictionary = c["by_slot"]
	if not by.has(str(slot)):
		by[str(slot)] = {"speech": {}, "bribes": [], "ballot": ""}
	if key == "bribes":
		((by[str(slot)] as Dictionary)["bribes"] as Array).append(v)
	else:
		(by[str(slot)] as Dictionary)[key] = v


## The candidate a slot's act is for: itself, or in a town's campaign whoever it names ("" when there is none).
func _acting_for(c: Dictionary, slot: int, for_candidate: String) -> String:
	var who := for_candidate if for_candidate != "" and c.has("by_slot") else _slot_cand_id(slot)
	return who if (c["candidates"] as Dictionary).has(who) else ""


## The slot's own ballot in a town's campaign, once. Whether it has one is the caller's to know (rank, house, business).
func cast_ballot(slot: int, campaign_id: int, candidate_id: String) -> Dictionary:
	if not campaigns.has(campaign_id):
		return {"ok": false, "reason": "unknown_campaign"}
	var c: Dictionary = campaigns[campaign_id]
	if String(c["state"]) != "open" or not c.has("by_slot"):
		return {"ok": false, "reason": "campaign_closed"}
	if not (c["candidates"] as Dictionary).has(candidate_id):
		return {"ok": false, "reason": "invalid_candidate"}
	if String(acts_of(c, slot).get("ballot", "")) != "":
		return {"ok": false, "reason": "already_voted"}
	_ensure_slot(slot)
	_note(c, slot, "ballot", candidate_id)
	return {"ok": true, "candidate_id": candidate_id}


func _slot_cand_id(slot: int) -> String:
	return "slot_%d" % slot


## Player stands as a candidate if their faction rank meets `min_stand_rank`.
func stand_candidate(slot: int, campaign_id: int, platform_id: String, rank: int, display_name: String = "") -> Dictionary:
	_ensure_slot(slot)
	if not campaigns.has(campaign_id):
		return {"ok": false, "reason": "unknown_campaign"}
	var c: Dictionary = campaigns[campaign_id]
	if String(c["state"]) != "open":
		return {"ok": false, "reason": "campaign_closed"}
	var min_rank := int(_rules.get("min_stand_rank", 2))
	if rank < min_rank:
		return {"ok": false, "reason": "rank_too_low", "min_rank": min_rank}
	if _platform_def(platform_id).is_empty():
		return {"ok": false, "reason": "unknown_platform"}
	var cid := _slot_cand_id(slot)
	var cands: Dictionary = c["candidates"]
	cands[cid] = {
		"id": cid,
		"name": display_name if display_name != "" else ("Candidate %d" % slot),
		"slot": slot,
		"platform_id": platform_id,
		"momentum_bp": 0,
		"scandal_bp": 0,
		"lobby_bp_by_elector": {},
		"bribe_bp_by_elector": {},
	}
	return {"ok": true, "candidate_id": cid, "platform_id": platform_id}


func lobby_elector(slot: int, campaign_id: int, elector_id: int) -> Dictionary:
	var sl := _ensure_slot(slot)
	if not campaigns.has(campaign_id):
		return {"ok": false, "reason": "unknown_campaign"}
	var c: Dictionary = campaigns[campaign_id]
	if String(c["state"]) != "open":
		return {"ok": false, "reason": "campaign_closed"}
	var cid := _slot_cand_id(slot)
	var cands: Dictionary = c["candidates"]
	if not cands.has(cid):
		return {"ok": false, "reason": "not_standing"}
	var electors: Dictionary = c["electors"]
	if not electors.has(elector_id):
		return {"ok": false, "reason": "unknown_elector"}
	var cand: Dictionary = cands[cid]
	var lobby_map: Dictionary = cand["lobby_bp_by_elector"]
	var bonus := int(_rules.get("lobby_bonus_bp", 140))
	var cur := int(lobby_map.get(elector_id, 0))
	# Diminishing returns per elector, bounded at 2x lobby_bonus_bp.
	var next_v := mini(bonus * 2, cur + bonus)
	lobby_map[elector_id] = next_v
	sl["actions"] = int(sl["actions"]) + 1
	return {"ok": true, "elector_id": elector_id, "lobby_bp": next_v}


## Buys an elector's vote: raises bribe bond, emits a Bribe Deed, and adds scandal penalty if witnessed.
func buy_vote(slot: int, campaign_id: int, elector_id: int, offer_units: int, witnesses: int = 0, for_candidate: String = "") -> Dictionary:
	var sl := _ensure_slot(slot)
	if not campaigns.has(campaign_id):
		return {"ok": false, "reason": "unknown_campaign"}
	var c: Dictionary = campaigns[campaign_id]
	if String(c["state"]) != "open":
		return {"ok": false, "reason": "campaign_closed"}
	var min_u := int(_rules.get("bribe_min_units", 25))
	if offer_units < min_u:
		return {"ok": false, "reason": "offer_too_low", "min_units": min_u}
	var cid := _acting_for(c, slot, for_candidate)
	var cands: Dictionary = c["candidates"]
	if cid == "":
		return {"ok": false, "reason": "not_standing"}
	var electors: Dictionary = c["electors"]
	if not electors.has(elector_id):
		return {"ok": false, "reason": "unknown_elector"}
	if c.has("limits"):
		var bought: Array = acts_of(c, slot).get("bribes", []) as Array
		if bought.size() >= int((c["limits"] as Dictionary).get("bribes", 1)) or bought.any(func(b: Dictionary) -> bool: return int(b["elector_id"]) == elector_id):
			return {"ok": false, "reason": "limit"}
	var cand: Dictionary = cands[cid]
	var cap_bp := int(_rules.get("bribe_max_bonus_bp", 450))
	var elec: Dictionary = electors[elector_id]
	var e_traits: Dictionary = elec["traits"]
	# Honest electors resist bribes; greedy electors respond strongly (pure integer scaling).
	var mult_pct := clampi(100 + int(e_traits.get("greedy", 0)) - int(e_traits.get("honest", 0)), 25, 200)
	var gain_bp := mini(cap_bp, (offer_units * 4 * mult_pct) / 100)
	var bmap: Dictionary = cand["bribe_bp_by_elector"]
	var had_bp := int(bmap.get(elector_id, 0))
	bmap[elector_id] = mini(cap_bp, had_bp + gain_bp)
	var scandal_added := 0
	if witnesses > 0:
		scandal_added = int(_rules.get("bribe_scandal_witness_bp", 320)) * mini(witnesses, 3)
		cand["scandal_bp"] = int(cand["scandal_bp"]) + scandal_added
	var deed := {
		"kind": "Bribe",
		"slot": slot,
		"campaign_id": campaign_id,
		"target_elector": elector_id,
		"units": offer_units,
		"witnessed": witnesses > 0,
		"day": current_day,
	}
	(sl["deeds"] as Array).append(deed)
	sl["bribes_paid"] = int(sl["bribes_paid"]) + 1
	_note(c, slot, "bribes", {"elector_id": elector_id, "candidate_id": cid, "bp": int(bmap[elector_id]) - had_bp, "scandal_bp": scandal_added, "seen": witnesses > 0})
	sl["actions"] = int(sl["actions"]) + 1
	if notice_feed != null and witnesses > 0:
		notice_feed.push_deed(slot, "Bribe", {
			"place": String(c["seat_id"]),
			"settlement_id": int(c["settlement_id"]),
			"witnessed": true,
			"day": current_day,
		})
	return {"ok": true, "bribe_bp": int(bmap[elector_id]), "scandal_added_bp": scandal_added, "deed": deed}


## Smears a rival candidate with a fabricated claim (Lie Deed; backfires if witnessed/exposed).
func smear_rival(slot: int, campaign_id: int, target_candidate_id: String, claim_tag: String, exposed: bool = false) -> Dictionary:
	var sl := _ensure_slot(slot)
	if not campaigns.has(campaign_id):
		return {"ok": false, "reason": "unknown_campaign"}
	var c: Dictionary = campaigns[campaign_id]
	if String(c["state"]) != "open":
		return {"ok": false, "reason": "campaign_closed"}
	var cid := _slot_cand_id(slot)
	var cands: Dictionary = c["candidates"]
	if not cands.has(cid) or not cands.has(target_candidate_id) or target_candidate_id == cid:
		return {"ok": false, "reason": "invalid_candidate"}
	var pen := int(_rules.get("smear_penalty_bp", 180))
	var backfire := 0
	if exposed:
		backfire = int(_rules.get("smear_backfire_bp", 240))
		(cands[cid] as Dictionary)["scandal_bp"] = int((cands[cid] as Dictionary)["scandal_bp"]) + backfire
	else:
		(cands[target_candidate_id] as Dictionary)["scandal_bp"] = int((cands[target_candidate_id] as Dictionary)["scandal_bp"]) + pen
	var deed := {
		"kind": "Lie",
		"slot": slot,
		"campaign_id": campaign_id,
		"target_candidate": target_candidate_id,
		"claim_tag": claim_tag,
		"exposed": exposed,
		"day": current_day,
	}
	(sl["deeds"] as Array).append(deed)
	sl["smears_made"] = int(sl["smears_made"]) + 1
	sl["actions"] = int(sl["actions"]) + 1
	return {"ok": true, "target_scandal_added": 0 if exposed else pen, "self_scandal_added": backfire, "deed": deed}


## Delivers a speech before the assembly: pure deterministic attitude check over attending electors' traits.
## In a town's campaign it may be spoken for another candidate, or `against` one: what the square makes of it (`platform_id` is
## what is spoken to) lifts that candidate, or weighs on them; ill chosen words do the opposite.
func deliver_speech(slot: int, campaign_id: int, platform_id: String, for_candidate: String = "", against: bool = false) -> Dictionary:
	var sl := _ensure_slot(slot)
	if not campaigns.has(campaign_id):
		return {"ok": false, "reason": "unknown_campaign"}
	var c: Dictionary = campaigns[campaign_id]
	if String(c["state"]) != "open":
		return {"ok": false, "reason": "campaign_closed"}
	var cid := _acting_for(c, slot, for_candidate)
	var cands: Dictionary = c["candidates"]
	if cid == "":
		return {"ok": false, "reason": "not_standing"}
	if c.has("limits") and not (acts_of(c, slot).get("speech", {}) as Dictionary).is_empty():
		return {"ok": false, "reason": "limit"}
	var pdef := _platform_def(platform_id)
	if pdef.is_empty():
		return {"ok": false, "reason": "unknown_platform"}
	var tw: Dictionary = pdef.get("trait_weights", {})
	var electors: Dictionary = c["electors"]
	var total_fit := 0
	var count := 0
	var eids := electors.keys()
	eids.sort()
	for eid: Variant in eids:
		var e: Dictionary = electors[eid]
		total_fit += _trait_fit(e["traits"] as Dictionary, tw)
		count += 1
	var avg_fit := (total_fit / count) if count > 0 else 0
	var cap_m := int(_rules.get("speech_max_momentum_bp", 260))
	var roll_bp := RealmRng.draw_int_range(world_seed, campaign_id * 31 + slot, RealmRng.STREAM_POL_POLICY, current_day, int(sl["speeches_given"]), -40, 60)
	# A town square is not won by any good word: what they expect to hear anyway counts for nothing (`speech_bar_bp`).
	var bar := int((c.get("limits", {}) as Dictionary).get("speech_bar_bp", 0))
	var delta_bp := clampi(avg_fit - bar + roll_bp, -cap_m / 2, cap_m)
	var cand: Dictionary = cands[cid]
	var had_m := int(cand["momentum_bp"])
	cand["momentum_bp"] = clampi(had_m + (-delta_bp if against else delta_bp), -cap_m, cap_m)
	_note(c, slot, "speech", {"candidate_id": cid, "delta_bp": int(cand["momentum_bp"]) - had_m, "against": against})
	sl["speeches_given"] = int(sl["speeches_given"]) + 1
	sl["actions"] = int(sl["actions"]) + 1
	return {"ok": true, "delta_bp": delta_bp, "momentum_bp": int(cand["momentum_bp"])}


static func _trait_fit(traits: Dictionary, weights: Dictionary) -> int:
	var acc := 0
	var keys := weights.keys()
	keys.sort()
	for k: Variant in keys:
		var tk := String(k)
		acc += int(traits.get(tk, 0)) * int(weights[k])
	return acc


## Pure NPC-side score of one candidate for one elector (Pillar P8 closed form).
func score_candidate_for_elector(campaign: Dictionary, elector: Dictionary, cand: Dictionary) -> int:
	var cid := String(cand["id"])
	var eid := int(elector["id"])
	var opinions: Dictionary = elector.get("opinions", {})
	var opinion_bp := int(opinions.get(cid, 0))
	var pdef := _platform_def(String(cand.get("platform_id", "")))
	var fit_bp := _trait_fit(elector.get("traits", {}) as Dictionary, pdef.get("trait_weights", {}) as Dictionary)
	var bond_weights: Dictionary = _rules.get("bond_weights_bp", {})
	var bond_bp := 0
	var bonds: Dictionary = elector.get("bonds", {})
	var cand_bonds: Variant = bonds.get(cid, [])
	if cand_bonds is Array:
		for b_v: Variant in cand_bonds:
			bond_bp += int(bond_weights.get(String(b_v), 0))
	var lobby_bp := int((cand.get("lobby_bp_by_elector", {}) as Dictionary).get(eid, 0))
	var bribe_bp := int((cand.get("bribe_bp_by_elector", {}) as Dictionary).get(eid, 0))
	var mom_bp := int(cand.get("momentum_bp", 0))
	var scandal_bp := int(cand.get("scandal_bp", 0))
	return opinion_bp + fit_bp + bond_bp + lobby_bp + bribe_bp + mom_bp - scandal_bp


## The vote as it would fall now (pure: nothing is written): every elector casts one deterministic ballot and each slot its own;
## ties break on STREAM_POL_SUCCESSION. `without_slot` leaves out what that slot said, paid and voted, and the slot itself where
## it stands. {votes {candidate: n}, ballots {elector: {candidate_id, score_bp}}, winner_id, winner_votes}.
func count(c: Dictionary, without_slot: int = -1) -> Dictionary:
	var campaign_id := int(c["id"])
	var cands: Dictionary = c["candidates"]
	if without_slot >= 0:
		cands = cands.duplicate(true)
		cands.erase(_slot_cand_id(without_slot))
		var acts := acts_of(c, without_slot)
		var sp: Dictionary = acts.get("speech", {}) as Dictionary
		if not sp.is_empty() and cands.has(String(sp["candidate_id"])):
			var sc_cand: Dictionary = cands[String(sp["candidate_id"])]
			sc_cand["momentum_bp"] = int(sc_cand["momentum_bp"]) - int(sp["delta_bp"])
		for b_v: Variant in (acts.get("bribes", []) as Array):
			var b: Dictionary = b_v
			if cands.has(String(b["candidate_id"])):
				var b_cand: Dictionary = cands[String(b["candidate_id"])]
				b_cand["scandal_bp"] = int(b_cand["scandal_bp"]) - int(b["scandal_bp"])
				var bm: Dictionary = b_cand["bribe_bp_by_elector"]
				bm[int(b["elector_id"])] = int(bm.get(int(b["elector_id"]), 0)) - int(b["bp"])
	var cand_ids: Array = cands.keys()
	cand_ids.sort()
	var counts := {}
	for cid: Variant in cand_ids:
		counts[String(cid)] = 0
	var ballots := {}
	var electors: Dictionary = c["electors"]
	var eids := electors.keys()
	eids.sort()
	for eid_v: Variant in eids:
		var eid := int(eid_v)
		var elector: Dictionary = electors[eid]
		var best_cid := ""
		var best_score := -2147483647
		var best_tie := 0
		for idx: int in cand_ids.size():
			var cid := String(cand_ids[idx])
			var sc := score_candidate_for_elector(c, elector, cands[cid] as Dictionary)
			var tie := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_POL_SUCCESSION, campaign_id, idx, 0, 1000000)
			if best_cid == "" or sc > best_score or (sc == best_score and tie > best_tie):
				best_cid = cid
				best_score = sc
				best_tie = tie
		ballots[eid] = {"candidate_id": best_cid, "score_bp": best_score}
		counts[best_cid] = int(counts[best_cid]) + 1
	for sk: Variant in (c.get("by_slot", {}) as Dictionary).keys():
		var own := String(acts_of(c, int(str(sk))).get("ballot", ""))
		if int(str(sk)) != without_slot and counts.has(own):
			counts[own] = int(counts[own]) + 1

	var winner_id := ""
	var winner_votes := -1
	var winner_tie := -1
	for idx: int in cand_ids.size():
		var cid := String(cand_ids[idx])
		var vc := int(counts[cid])
		var tie := RealmRng.draw_int_range(world_seed, campaign_id, RealmRng.STREAM_POL_SUCCESSION, int(c["ballot_day"]), idx, 0, 1000000)
		if winner_id == "" or vc > winner_votes or (vc == winner_votes and tie > winner_tie):
			winner_id = cid
			winner_votes = vc
			winner_tie = tie
	return {"votes": counts, "ballots": ballots, "winner_id": winner_id, "winner_votes": winner_votes}


## Runs ballot day for a campaign (`count`), closes it and names the winner. A town's campaign waits for the town's hour (`held`).
func tally_campaign(campaign_id: int) -> Dictionary:
	if not campaigns.has(campaign_id):
		return {"ok": false, "reason": "unknown_campaign"}
	var c: Dictionary = campaigns[campaign_id]
	var cands: Dictionary = c["candidates"]
	if cands.is_empty():
		return {"ok": false, "reason": "no_candidates"}
	if bool(c.get("held", false)):
		return {"ok": false, "reason": "not_yet", "count_hour": int((c.get("limits", {}) as Dictionary).get("count_hour", -1))}
	var res := count(c)
	var counts: Dictionary = res["votes"]
	var ballots: Dictionary = res["ballots"]
	var winner_id := String(res["winner_id"])
	var winner_votes := int(res["winner_votes"])

	c["state"] = "closed"
	c["winner_id"] = winner_id
	c["tally"] = {"votes": counts, "ballots": ballots, "winner_votes": winner_votes}

	var w_cand: Dictionary = cands[winner_id]
	var w_slot := int(w_cand.get("slot", -1))
	if w_slot >= 0:
		var sl := _ensure_slot(w_slot)
		sl["elections_won"] = int(sl["elections_won"]) + 1
	if notice_feed != null:
		for s_k: Variant in slot_ledgers.keys():
			notice_feed.push_event(int(s_k), "Election", {
				"seat": String(c["seat_id"]),
				"winner": String(w_cand.get("name", winner_id)),
				"votes": winner_votes,
				"day": current_day,
			})
	return {"ok": true, "campaign_id": campaign_id, "winner_id": winner_id, "winner_votes": winner_votes, "votes": counts}


func advance_day(days: int = 1) -> Array[Dictionary]:
	current_day += maxi(0, days)
	var closed: Array[Dictionary] = []
	var cids := campaigns.keys()
	cids.sort()
	for cid_v: Variant in cids:
		var cid := int(cid_v)
		var c: Dictionary = campaigns[cid]
		if String(c["state"]) == "open" and not bool(c.get("held", false)) and current_day >= int(c["ballot_day"]):
			closed.append(tally_campaign(cid))
	return closed


# ------------------------------------------------------------------ GameSession NOTB chunk persistence ($i64 safe)

func save_chunk_tag() -> String:
	return "NOTB"


static func _stringify_keys(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		var keys := (v as Dictionary).keys()
		for k: Variant in keys:
			out[str(k)] = _stringify_keys((v as Dictionary)[k])
		return out
	if v is Array:
		var arr: Array = []
		for item: Variant in v as Array:
			arr.append(_stringify_keys(item))
		return arr
	return v


func export_state_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_day": current_day,
		"next_campaign_id": next_campaign_id,
		"campaigns": RealmRng.encode_json_safe(_stringify_keys(campaigns), true),
		"slot_ledgers": RealmRng.encode_json_safe(_stringify_keys(slot_ledgers), true),
	}


func import_state_dict(d: Dictionary) -> bool:
	if d.is_empty():
		return false
	world_seed = int(d.get("world_seed", world_seed))
	current_day = int(d.get("current_day", 1))
	next_campaign_id = int(d.get("next_campaign_id", 70001))
	var raw_c: Variant = RealmRng.decode_json_safe(d.get("campaigns", {}))
	var raw_s: Variant = RealmRng.decode_json_safe(d.get("slot_ledgers", {}))
	campaigns.clear()
	if raw_c is Dictionary:
		for k: Variant in (raw_c as Dictionary).keys():
			var cid := int(str(k))
			var cd: Dictionary = (raw_c as Dictionary)[k]
			var elec_in: Dictionary = cd.get("electors", {})
			var elec_out := {}
			for ek: Variant in elec_in.keys():
				elec_out[int(str(ek))] = elec_in[ek]
			cd["electors"] = elec_out
			var cands_in: Dictionary = cd.get("candidates", {})
			for ck: Variant in cands_in.keys():
				var cand: Dictionary = cands_in[ck]
				for map_k: String in ["lobby_bp_by_elector", "bribe_bp_by_elector"]:
					var m_in: Dictionary = cand.get(map_k, {})
					var m_out := {}
					for mk: Variant in m_in.keys():
						m_out[int(str(mk))] = int(m_in[mk])
					cand[map_k] = m_out
			if cd.has("tally") and cd["tally"] is Dictionary and (cd["tally"] as Dictionary).has("ballots"):
				var b_in: Dictionary = (cd["tally"] as Dictionary)["ballots"]
				var b_out := {}
				for bk: Variant in b_in.keys():
					b_out[int(str(bk))] = b_in[bk]
				(cd["tally"] as Dictionary)["ballots"] = b_out
			campaigns[cid] = cd
	slot_ledgers.clear()
	if raw_s is Dictionary:
		for k: Variant in (raw_s as Dictionary).keys():
			slot_ledgers[int(str(k))] = (raw_s as Dictionary)[k]
	return true


func state_digest() -> String:
	return RealmRng.hash_variant(export_state_dict())
