class_name TrialSim
extends RefCounted
## Integrated Court Trials System (`game/crime/`, GAPS G-18 / G-19).
## Strictly MULTIPLAYER_READY: all charges, bounties, wanted states, reputation, active trials,
## and trial histories are strictly keyed by `player_slot: int` (0..254).
## Uses canonical `DataRoot` (via `CcData`), `RealmRng` (`STREAM_POL_VERDICT`), `NoticeFeed`,
## and lossless `$i64` JSON (ZERO forked RNG helpers; ZERO `*_hex` keys; ZERO `var_to_bytes`).

const SCHEMA_VERSION := 1

const VALID_DEFENSE_VERBS := [
	"plead_guilty",
	"argue_alibi",
	"challenge_witness",
	"bribe_magistrate",
	"invoke_faction_patron",
	"demand_ordeal",
]

const VALID_VERDICTS := [
	"acquitted",
	"fined",
	"stocks_pillory",
	"gaol_sentence",
	"exiled_outlaw",
]

var data: CcData
var world_seed: int = 20261212
var notice_feed: NoticeFeed = null
var jurisdiction_settlement_ids: Dictionary = {
	"crown_watch": 1001,
	"merchant_guild": 1002,
}

var _crime_seq: int = 0
var _trial_seq: int = 0

var crimes_by_slot: Dictionary = {}          # int -> Array[Dictionary]
var bounty_by_slot: Dictionary = {}          # int -> int
var wanted_by_slot: Dictionary = {}          # int -> bool
var reputation_by_slot: Dictionary = {}      # int -> int (-100..100)
var coin_by_slot: Dictionary = {}            # int -> int
var gaol_days_by_slot: Dictionary = {}       # int -> int
var exiled_factions_by_slot: Dictionary = {} # int -> Array[String]
var active_trials_by_slot: Dictionary = {}   # int -> Dictionary
var trial_history_by_slot: Dictionary = {}   # int -> Array[Dictionary]


func _init(p_data: CcData, p_seed: int = 20261212) -> void:
	data = p_data
	world_seed = p_seed


func settlement_for_jurisdiction(jurisdiction: String) -> int:
	if jurisdiction_settlement_ids.has(jurisdiction):
		return int(jurisdiction_settlement_ids[jurisdiction])
	return int(jurisdiction_settlement_ids.get("crown_watch", 1001))


func ensure_slot(slot: int, initial_coin: int = 300, initial_rep: int = 10) -> bool:
	if not CcData.is_valid_slot(slot) or initial_coin < 0:
		return false
	if not crimes_by_slot.has(slot):
		crimes_by_slot[slot] = []
	if not bounty_by_slot.has(slot):
		bounty_by_slot[slot] = 0
	if not wanted_by_slot.has(slot):
		wanted_by_slot[slot] = false
	if not reputation_by_slot.has(slot):
		reputation_by_slot[slot] = clampi(initial_rep, -100, 100)
	if not coin_by_slot.has(slot):
		coin_by_slot[slot] = initial_coin
	if not gaol_days_by_slot.has(slot):
		gaol_days_by_slot[slot] = 0
	if not exiled_factions_by_slot.has(slot):
		exiled_factions_by_slot[slot] = []
	if not trial_history_by_slot.has(slot):
		trial_history_by_slot[slot] = []
	return true


func unregister_slot(slot: int) -> void:
	crimes_by_slot.erase(slot)
	bounty_by_slot.erase(slot)
	wanted_by_slot.erase(slot)
	reputation_by_slot.erase(slot)
	coin_by_slot.erase(slot)
	gaol_days_by_slot.erase(slot)
	exiled_factions_by_slot.erase(slot)
	active_trials_by_slot.erase(slot)
	trial_history_by_slot.erase(slot)


func known_slots() -> Array[int]:
	var seen: Dictionary = {}
	for m: Dictionary in [
		crimes_by_slot, bounty_by_slot, wanted_by_slot, reputation_by_slot,
		coin_by_slot, gaol_days_by_slot, exiled_factions_by_slot, active_trials_by_slot, trial_history_by_slot,
	]:
		for k: Variant in m.keys():
			seen[int(k)] = true
	var out: Array[int] = []
	for k: Variant in seen.keys():
		out.append(int(k))
	out.sort()
	return out


func get_slot_status(slot: int) -> Dictionary:
	return {
		"slot": slot,
		"bounty_cp": int(bounty_by_slot.get(slot, 0)),
		"wanted": bool(wanted_by_slot.get(slot, false)),
		"reputation": int(reputation_by_slot.get(slot, 0)),
		"coin_cp": int(coin_by_slot.get(slot, 0)),
		"gaol_days_served": int(gaol_days_by_slot.get(slot, 0)),
		"exiled_factions": (exiled_factions_by_slot.get(slot, []) as Array).duplicate(),
		"active_crime_count": _active_crimes(slot).size(),
		"has_active_trial": active_trials_by_slot.has(slot),
		"completed_trials": (trial_history_by_slot.get(slot, []) as Array).size(),
	}


func _active_crimes(slot: int, jurisdiction: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c_v: Variant in (crimes_by_slot.get(slot, []) as Array):
		var c: Dictionary = c_v
		if bool(c.get("resolved", false)):
			continue
		if jurisdiction != "" and String(c.get("faction_id", "")) != jurisdiction:
			continue
		out.append(c)
	return out


## Records an M2/M4/M5-compatible Crime Witness Record for `slot`.
func record_crime(slot: int, crime_spec: Dictionary) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not (crime_spec is Dictionary) or crime_spec.is_empty():
		return {"ok": false, "error": "invalid_crime_spec"}
	if CcData.has_non_finite(crime_spec):
		return {"ok": false, "error": "non_finite_crime_spec"}

	var dk_p := CcData.as_string(crime_spec.get("deed_kind", "Theft"))
	var sub_p := CcData.as_string(crime_spec.get("subtype", ""))
	var fac_p := CcData.as_string(crime_spec.get("faction_id", "crown_watch"))
	var hops_p := CcData.as_int(crime_spec.get("hops", 0))
	var conf_p := CcData.as_int(crime_spec.get("confidence", 220))
	var bd_p := CcData.as_int(crime_spec.get("bounty_delta", crime_spec.get("fine_cp", 60)))
	var tick_p := CcData.as_int(crime_spec.get("tick", 0))
	var tr_p := CcData.as_bool(crime_spec.get("traced", true))
	if not (bool(dk_p["ok"]) and bool(sub_p["ok"]) and bool(fac_p["ok"]) and bool(hops_p["ok"]) and bool(conf_p["ok"])
			and bool(bd_p["ok"]) and bool(tick_p["ok"]) and bool(tr_p["ok"])):
		return {"ok": false, "error": "invalid_crime_field_types"}
	if String(dk_p["value"]).strip_edges() == "" or String(fac_p["value"]).strip_edges() == "":
		return {"ok": false, "error": "empty_deed_or_faction"}
	if int(hops_p["value"]) < 0 or int(conf_p["value"]) < 0 or int(conf_p["value"]) > 255 or int(bd_p["value"]) < 0 or int(tick_p["value"]) < 0:
		return {"ok": false, "error": "crime_values_out_of_range"}
	var wids_v: Variant = crime_spec.get("witness_ids", [])
	if not (wids_v is Array):
		return {"ok": false, "error": "invalid_witness_ids"}
	var clean_wids: Array[int] = []
	for wv: Variant in (wids_v as Array):
		var wp := CcData.as_int(wv)
		if not bool(wp["ok"]) or int(wp["value"]) < 0:
			return {"ok": false, "error": "invalid_witness_id_entry"}
		clean_wids.append(int(wp["value"]))

	var bounty_delta := int(bd_p["value"])
	var cur_bounty := int(bounty_by_slot.get(slot, 0))
	if bool(tr_p["value"]):
		var b_sum := CcData.add_int_safe(cur_bounty, bounty_delta)
		if not bool(b_sum["ok"]):
			return {"ok": false, "error": "bounty_overflow"}

	ensure_slot(slot)
	_crime_seq += 1
	var fac_id := String(fac_p["value"])
	var rec := {
		"crime_id": _crime_seq,
		"deed_kind": String(dk_p["value"]),
		"subtype": String(sub_p["value"]),
		"offender_slot": slot,
		"faction_id": fac_id,
		"hops": int(hops_p["value"]),
		"confidence": int(conf_p["value"]),
		"traced": bool(tr_p["value"]),
		"bounty_delta": bounty_delta,
		"fine_cp": bounty_delta,
		"witness_ids": clean_wids,
		"tick": int(tick_p["value"]),
		"resolved": false,
	}
	(crimes_by_slot[slot] as Array).append(rec)
	if bool(rec["traced"]) and bounty_delta > 0:
		bounty_by_slot[slot] = cur_bounty + bounty_delta
		wanted_by_slot[slot] = true
		if notice_feed != null and notice_feed.has_slot(slot):
			notice_feed.push_event(slot, "event.BountyPosted", {
				"settlement_id": settlement_for_jurisdiction(fac_id),
				"tick": int(rec["tick"]),
				"event_id": int(rec["crime_id"]),
				"importance": 0.72,
				"player_caused": true,
				"text": "Bounty posted in %s (+%d cp, total %d cp) for %s." % [
					fac_id, bounty_delta, int(bounty_by_slot[slot]), String(rec["deed_kind"]),
				],
			})
	return {"ok": true, "error": "", "crime": rec.duplicate(true), "bounty_cp": int(bounty_by_slot[slot])}


## Pays down an active bounty directly without a trial (used by built-in `pay` command op).
func pay_bounty(slot: int, amount_cp: int, jurisdiction: String = "", tick: int = 0) -> Dictionary:
	if not CcData.is_valid_slot(slot) or amount_cp <= 0 or tick < 0:
		return {"ok": false, "error": "invalid_bounty_payment"}
	if not bounty_by_slot.has(slot):
		return {"ok": false, "error": "unknown_slot"}
	var cur_bounty := int(bounty_by_slot[slot])
	if cur_bounty <= 0:
		return {"ok": false, "error": "no_bounty_owed"}
	var coin := int(coin_by_slot.get(slot, 0))
	var pay := mini(amount_cp, cur_bounty)
	if coin < pay:
		return {"ok": false, "error": "insufficient_coin"}
	coin_by_slot[slot] = coin - pay
	bounty_by_slot[slot] = cur_bounty - pay
	if int(bounty_by_slot[slot]) == 0:
		for c_v: Variant in (crimes_by_slot.get(slot, []) as Array):
			var c: Dictionary = c_v
			if jurisdiction == "" or String(c.get("faction_id", "")) == jurisdiction:
				c["resolved"] = true
		wanted_by_slot[slot] = not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
		if notice_feed != null and notice_feed.has_slot(slot):
			notice_feed.push_event(slot, "event.Pardon", {
				"settlement_id": settlement_for_jurisdiction(jurisdiction if jurisdiction != "" else "crown_watch"),
				"tick": tick,
				"event_id": pay,
				"importance": 0.70,
				"player_caused": true,
				"text": "Bounty paid in full (%d cp); charges cleared." % pay,
			})
	return {
		"ok": true,
		"error": "",
		"paid_cp": pay,
		"remaining_bounty_cp": int(bounty_by_slot[slot]),
		"coin_cp": int(coin_by_slot[slot]),
		"wanted": bool(wanted_by_slot[slot]),
	}


## Valley law (cloud X B2, docs/cloud/x/law.md): the crimes `crime_ids` are answered outside a trial (a fine paid to
## the watch, a sentence served): resolved, and their bounty taken off. Returns the bounty removed (cp).
func resolve_crimes(slot: int, crime_ids: Array) -> int:
	var removed := 0
	for c_v: Variant in (crimes_by_slot.get(slot, []) as Array):
		var c: Dictionary = c_v
		if bool(c.get("resolved", false)) or not crime_ids.has(int(c.get("crime_id", 0))):
			continue
		c["resolved"] = true
		if bool(c.get("traced", true)):
			removed += int(c.get("bounty_delta", 0))
	if removed > 0 or crime_ids.size() > 0:
		bounty_by_slot[slot] = maxi(0, int(bounty_by_slot.get(slot, 0)) - removed)
		wanted_by_slot[slot] = int(bounty_by_slot[slot]) > 0 or not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
	return removed


## Valley law: a bounty wears off with time (the mean is "nobody is wanted"): every open crime of `slot` loses
## `per_crime_cp` of its bounty; a crime whose bounty reaches 0 is resolved, the watch has let it go. Returns the
## resolved crime ids.
func decay_bounties(slot: int, per_crime_cp: int) -> Array[int]:
	var out: Array[int] = []
	if per_crime_cp <= 0:
		return out
	var removed := 0
	for c_v: Variant in (crimes_by_slot.get(slot, []) as Array):
		var c: Dictionary = c_v
		if bool(c.get("resolved", false)):
			continue
		var b := int(c.get("bounty_delta", 0))
		var cut := mini(b, per_crime_cp)
		c["bounty_delta"] = b - cut
		c["fine_cp"] = b - cut
		if bool(c.get("traced", true)):
			removed += cut
		if b - cut <= 0:
			c["resolved"] = true
			out.append(int(c.get("crime_id", 0)))
	if removed > 0:
		bounty_by_slot[slot] = maxi(0, int(bounty_by_slot.get(slot, 0)) - removed)
		wanted_by_slot[slot] = int(bounty_by_slot[slot]) > 0 or not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
	return out


static func _validate_judge(judge: Variant, p_data: CcData = null) -> Dictionary:
	if not (judge is Dictionary):
		return {"ok": false, "error": "judge_not_dict"}
	var j: Dictionary = judge
	if CcData.has_non_finite(j):
		return {"ok": false, "error": "non_finite_judge"}
	var jid_p := CcData.as_int(j.get("judge_id", 1))
	var nm_p := CcData.as_string(j.get("name", "Magistrate"))
	var cul_p := CcData.as_string(j.get("culture_id", "hearthfolk"))
	if not (bool(jid_p["ok"]) and bool(nm_p["ok"]) and bool(cul_p["ok"])) or int(jid_p["value"]) < 0 or String(nm_p["value"]).strip_edges() == "":
		return {"ok": false, "error": "invalid_judge_identity"}
	var cul_id := String(cul_p["value"])
	if p_data != null and p_data.loaded and not p_data.culture_laws.has(cul_id):
		return {"ok": false, "error": "unknown_judge_culture:%s" % cul_id}
	var axes := {}
	for ax: String in ["honest", "cruel", "greedy", "lawful"]:
		var ap := CcData.as_int(j.get(ax, 0))
		if not bool(ap["ok"]) or int(ap["value"]) < -100 or int(ap["value"]) > 100:
			return {"ok": false, "error": "invalid_judge_trait:%s" % ax}
		axes[ax] = int(ap["value"])
	return {
		"ok": true,
		"judge": {
			"judge_id": int(jid_p["value"]),
			"name": String(nm_p["value"]),
			"culture_id": cul_id,
			"honest": int(axes["honest"]),
			"cruel": int(axes["cruel"]),
			"greedy": int(axes["greedy"]),
			"lawful": int(axes["lawful"]),
		},
	}


static func _witness_weight(w: Dictionary) -> float:
	if bool(w.get("discredited", false)):
		return 0.0
	var hops := int(w.get("hops", 0))
	var conf := float(clampi(int(w.get("confidence", 200)), 0, 255)) / 255.0
	var dist := float(clampi(int(w.get("distortion", 0)), 0, 255)) / 255.0
	var cred := clampf(float(w.get("credibility", 1.0)), 0.1, 1.5)
	var base := 28.0
	if hops == 1:
		base = 11.0
	elif hops >= 2:
		base = 5.0
	return base * conf * (1.0 - 0.5 * dist) * cred


## Opens a Court Trial when an accused `player_slot` surrenders or is arrested.
func begin_trial(
	slot: int,
	jurisdiction: String,
	judge_spec: Dictionary,
	witnesses: Array,
	evidence_items: Array,
	arrest_mode: String = "arrested",
	tick: int = 0
) -> Dictionary:
	if not CcData.is_valid_slot(slot) or tick < 0 or jurisdiction.strip_edges() == "":
		return {"ok": false, "error": "invalid_trial_params"}
	if not (arrest_mode in ["surrender", "arrested"]):
		return {"ok": false, "error": "invalid_arrest_mode"}
	if active_trials_by_slot.has(slot):
		return {"ok": false, "error": "trial_already_active"}
	if CcData.has_non_finite(witnesses) or CcData.has_non_finite(evidence_items):
		return {"ok": false, "error": "non_finite_trial_inputs"}

	var jv := _validate_judge(judge_spec, data)
	if not bool(jv["ok"]):
		return {"ok": false, "error": String(jv["error"])}
	var judge: Dictionary = jv["judge"]

	var active := _active_crimes(slot, jurisdiction)
	if active.is_empty():
		return {"ok": false, "error": "no_active_charges"}
	var juris_bounty := 0
	for c: Dictionary in active:
		if bool(c.get("traced", true)):
			juris_bounty = CcData.add_int_clamped(juris_bounty, int(c.get("bounty_delta", 0)))
	var bounty := mini(int(bounty_by_slot.get(slot, 0)), juris_bounty) if juris_bounty > 0 else int(bounty_by_slot.get(slot, 0))

	var clean_w: Array[Dictionary] = []
	var seen_wids: Dictionary = {}
	for w_v: Variant in witnesses:
		if not (w_v is Dictionary):
			return {"ok": false, "error": "invalid_witness_entry"}
		var wd: Dictionary = w_v
		var wid_p := CcData.as_int(wd.get("witness_id", -1))
		var wn_p := CcData.as_string(wd.get("name", "Witness #%d" % int(wid_p["value"])))
		var hops_p := CcData.as_int(wd.get("hops", 0))
		var conf_p := CcData.as_int(wd.get("confidence", 200))
		var dist_p := CcData.as_int(wd.get("distortion", 0))
		var cred_p := CcData.as_float(wd.get("credibility", 1.0))
		if not (bool(wid_p["ok"]) and bool(wn_p["ok"]) and bool(hops_p["ok"]) and bool(conf_p["ok"]) and bool(dist_p["ok"]) and bool(cred_p["ok"])):
			return {"ok": false, "error": "invalid_witness_fields"}
		var wid_i := int(wid_p["value"])
		if wid_i < 0 or seen_wids.has(wid_i):
			return {"ok": false, "error": "invalid_or_duplicate_witness_id"}
		if int(hops_p["value"]) < 0 or int(conf_p["value"]) < 0 or int(conf_p["value"]) > 255 or int(dist_p["value"]) < 0 or int(dist_p["value"]) > 255:
			return {"ok": false, "error": "witness_values_out_of_range"}
		if float(cred_p["value"]) < 0.1 or float(cred_p["value"]) > 1.5:
			return {"ok": false, "error": "witness_credibility_out_of_range"}
		seen_wids[wid_i] = true
		var entry := {
			"witness_id": wid_i,
			"name": String(wn_p["value"]),
			"hops": int(hops_p["value"]),
			"confidence": int(conf_p["value"]),
			"distortion": int(dist_p["value"]),
			"credibility": CcData.round_n(float(cred_p["value"]), 4),
			"discredited": false,
			"challenged": false,
		}
		entry["weight"] = CcData.round_n(_witness_weight(entry), 2)
		clean_w.append(entry)

	var clean_e: Array[Dictionary] = []
	for e_v: Variant in evidence_items:
		if not (e_v is Dictionary):
			return {"ok": false, "error": "invalid_evidence_entry"}
		var ed: Dictionary = e_v
		var eid_p := CcData.as_string(ed.get("item_id", ""))
		var elb_p := CcData.as_string(ed.get("label", String(eid_p["value"])))
		var ew_p := CcData.as_float(ed.get("weight", 12.0))
		if not (bool(eid_p["ok"]) and bool(elb_p["ok"]) and bool(ew_p["ok"])) or String(eid_p["value"]).strip_edges() == "" or float(ew_p["value"]) < 0.0 or float(ew_p["value"]) > 40.0:
			return {"ok": false, "error": "invalid_evidence_fields"}
		clean_e.append({
			"item_id": String(eid_p["value"]),
			"label": String(elb_p["value"]),
			"weight": CcData.round_n(float(ew_p["value"]), 2),
		})

	var charge_score := 0.0
	var max_sev := 1
	for c: Dictionary in active:
		var sev := data.get_crime_severity(String(judge["culture_id"]), String(c["deed_kind"])) if data != null else 2
		max_sev = maxi(max_sev, sev)
		charge_score += float(sev) * 7.5
	charge_score = minf(50.0, charge_score + minf(20.0, float(bounty) * 0.04))

	_trial_seq += 1
	var trial := {
		"trial_id": _trial_seq,
		"slot": slot,
		"jurisdiction": jurisdiction,
		"arrest_mode": arrest_mode,
		"tick": tick,
		"judge": judge,
		"witnesses": clean_w,
		"evidence": clean_e,
		"base_charge_score": CcData.round_n(charge_score, 2),
		"max_crime_severity": max_sev,
		"bounty_at_start": bounty,
		"defense_mitigation": 0.0,
		"prosecution_bonus": 0.0,
		"guilty_plea": false,
		"bribery_charge": false,
		"bribe_accepted": false,
		"bribe_paid_cp": 0,
		"ordeal_result": "",
		"actions_taken": [],
		"defense_log": [],
	}
	active_trials_by_slot[slot] = trial

	if notice_feed != null and notice_feed.has_slot(slot):
		notice_feed.push_event(slot, "event.Trial", {
			"settlement_id": settlement_for_jurisdiction(jurisdiction),
			"tick": tick,
			"event_id": _trial_seq,
			"importance": 0.78,
			"player_caused": true,
			"text": "Trial #%d convened before %s (%s)." % [_trial_seq, String(judge["name"]), jurisdiction],
		})

	return {"ok": true, "error": "", "trial": _trial_preview(trial)}


func _compute_case_scores(trial: Dictionary) -> Dictionary:
	var witness_total := 0.0
	var direct_eyewitnesses := 0
	var hearsay_witnesses := 0
	for w_v: Variant in (trial["witnesses"] as Array):
		var w: Dictionary = w_v
		var wt := _witness_weight(w)
		witness_total += wt
		if not bool(w["discredited"]):
			if int(w["hops"]) == 0:
				direct_eyewitnesses += 1
			else:
				hearsay_witnesses += 1

	var evidence_total := 0.0
	for e_v: Variant in (trial["evidence"] as Array):
		evidence_total += float((e_v as Dictionary)["weight"])

	var j: Dictionary = trial["judge"]
	var judge_bias := float(int(j["cruel"])) * 0.14 + float(int(j["lawful"])) * 0.08
	var mode_mod := -6.0 if String(trial["arrest_mode"]) == "surrender" else 4.0
	var raw_prosecution := float(trial["base_charge_score"]) + witness_total + evidence_total + float(trial["prosecution_bonus"]) + judge_bias + mode_mod
	var effective := clampf(raw_prosecution - float(trial["defense_mitigation"]), 0.0, 140.0)
	return {
		"witness_total": CcData.round_n(witness_total, 2),
		"evidence_total": CcData.round_n(evidence_total, 2),
		"judge_bias": CcData.round_n(judge_bias, 2),
		"direct_eyewitnesses": direct_eyewitnesses,
		"hearsay_witnesses": hearsay_witnesses,
		"raw_prosecution": CcData.round_n(raw_prosecution, 2),
		"defense_mitigation": CcData.round_n(float(trial["defense_mitigation"]), 2),
		"effective_score": CcData.round_n(effective, 2),
	}


func _trial_preview(trial: Dictionary) -> Dictionary:
	var out := trial.duplicate(true)
	out["scores"] = _compute_case_scores(trial)
	return out


## Executes one of the 6 player defense verbs during an active Court Trial.
func submit_defense(slot: int, verb: String, args: Dictionary = {}) -> Dictionary:
	if not active_trials_by_slot.has(slot):
		return {"ok": false, "error": "no_active_trial"}
	if not (verb in VALID_DEFENSE_VERBS):
		return {"ok": false, "error": "unknown_defense_verb:%s" % verb}
	if CcData.has_non_finite(args):
		return {"ok": false, "error": "non_finite_defense_args"}

	var trial: Dictionary = active_trials_by_slot[slot]
	if verb != "challenge_witness" and (trial["actions_taken"] as Array).has(verb):
		return {"ok": false, "error": "defense_verb_already_used:%s" % verb}
	var j: Dictionary = trial["judge"]
	var outcome_note := ""
	var succeeded := true

	match verb:
		"plead_guilty":
			trial["guilty_plea"] = true
			trial["defense_mitigation"] = CcData.round_n(float(trial["defense_mitigation"]) + 22.0, 2)
			outcome_note = "Accused enters guilty plea; magistrate grants sentencing leniency (-22 severity)."

		"argue_alibi":
			var sp_p := CcData.as_float(args.get("speech", 50.0))
			var wt_p := CcData.as_float(args.get("wits", 50.0))
			var cr_p := CcData.as_bool(args.get("corroborated", false))
			if not (bool(sp_p["ok"]) and bool(wt_p["ok"]) and bool(cr_p["ok"])):
				return {"ok": false, "error": "invalid_alibi_args"}
			if float(sp_p["value"]) < 0.0 or float(sp_p["value"]) > 100.0 or float(wt_p["value"]) < 0.0 or float(wt_p["value"]) > 100.0:
				return {"ok": false, "error": "alibi_stats_out_of_range"}
			var scores := _compute_case_scores(trial)
			var base_red := clampf((float(sp_p["value"]) * 0.16 + float(wt_p["value"]) * 0.14), 4.0, 26.0)
			if bool(cr_p["value"]):
				base_red += 14.0
			if int(scores["direct_eyewitnesses"]) > 0:
				base_red *= 0.55
			trial["defense_mitigation"] = CcData.round_n(float(trial["defense_mitigation"]) + base_red, 2)
			outcome_note = "Alibi argued (-%.1f prosecution weight)." % base_red

		"challenge_witness":
			var wid_p := CcData.as_int(args.get("witness_id", -1))
			var sp_p := CcData.as_float(args.get("speech", 55.0))
			var ce_p := CcData.as_bool(args.get("has_counter_evidence", false))
			if not (bool(wid_p["ok"]) and bool(sp_p["ok"]) and bool(ce_p["ok"])):
				return {"ok": false, "error": "invalid_challenge_args"}
			if int(wid_p["value"]) < 0 or float(sp_p["value"]) < 0.0 or float(sp_p["value"]) > 100.0:
				return {"ok": false, "error": "challenge_args_out_of_range"}
			var target_id := int(wid_p["value"])
			var found_idx := -1
			var wlist: Array = trial["witnesses"]
			for i in wlist.size():
				if int((wlist[i] as Dictionary)["witness_id"]) == target_id:
					found_idx = i
					break
			if found_idx < 0:
				return {"ok": false, "error": "unknown_witness_id:%d" % target_id}
			var w: Dictionary = wlist[found_idx]
			if bool(w["discredited"]):
				return {"ok": false, "error": "witness_already_discredited"}
			if bool(w.get("challenged", false)):
				return {"ok": false, "error": "witness_already_challenged"}
			w["challenged"] = true
			var old_w := _witness_weight(w)
			var is_hearsay := int(w["hops"]) > 0
			var weak_conf := int(w["confidence"]) < 160 or int(w["distortion"]) >= 40
			if is_hearsay or weak_conf or bool(ce_p["value"]):
				w["discredited"] = true
				w["weight"] = 0.0
				outcome_note = "Discredited %s witness #%d (stripped %.1f pts)." % [
					"hearsay" if is_hearsay else "shaky", target_id, old_w,
				]
			else:
				var small_cut := clampf(float(sp_p["value"]) * 0.05, 0.0, 4.0)
				w["credibility"] = maxf(0.5, float(w["credibility"]) - 0.10)
				w["weight"] = CcData.round_n(_witness_weight(w), 2)
				trial["defense_mitigation"] = CcData.round_n(float(trial["defense_mitigation"]) + small_cut, 2)
				succeeded = false
				outcome_note = "Direct eyewitness #%d held firm (minor dent -%.1f)." % [target_id, small_cut]

		"bribe_magistrate":
			var cp_p := CcData.as_int(args.get("coin_offered", 0))
			if not bool(cp_p["ok"]) or int(cp_p["value"]) <= 0:
				return {"ok": false, "error": "invalid_bribe_amount"}
			var offered := int(cp_p["value"])
			var slot_coin := int(coin_by_slot.get(slot, 0))
			if offered > slot_coin:
				return {"ok": false, "error": "insufficient_coin_for_bribe"}

			var honest := int(j["honest"])
			var greedy := int(j["greedy"])
			var min_bribe := maxi(40, int(trial["bounty_at_start"]) / 2)
			if honest >= 35 or (honest - greedy) >= 25:
				succeeded = false
				trial["bribery_charge"] = true
				trial["prosecution_bonus"] = CcData.round_n(float(trial["prosecution_bonus"]) + 28.0, 2)
				reputation_by_slot[slot] = clampi(int(reputation_by_slot.get(slot, 0)) - 20, -100, 100)
				var b_add := mini(120, RealmRng.INT64_MAX - int(bounty_by_slot.get(slot, 0)))
				record_crime(slot, {
					"deed_kind": "Bribe",
					"subtype": "bribe_magistrate",
					"faction_id": String(trial["jurisdiction"]),
					"hops": 0,
					"confidence": 255,
					"traced": true,
					"bounty_delta": b_add,
					"tick": int(trial["tick"]),
				})
				outcome_note = "Honest judge %s rejected bribe and added BRIBERY CHARGE (+120 cp, +28 prosecution)." % String(j["name"])
			elif greedy >= 35 and greedy > honest and offered >= min_bribe:
				coin_by_slot[slot] = slot_coin - offered
				trial["bribe_accepted"] = true
				trial["bribe_paid_cp"] = CcData.add_int_clamped(int(trial["bribe_paid_cp"]), offered)
				var ratio := clampf(float(offered) / float(min_bribe), 1.0, 3.0)
				var shift := 46.0 + 14.0 * (ratio - 1.0) + float(greedy) * 0.20
				trial["defense_mitigation"] = CcData.round_n(float(trial["defense_mitigation"]) + shift, 2)
				outcome_note = "Greedy judge %s accepted %d cp bribe (-%.1f prosecution weight)." % [String(j["name"]), offered, shift]
			else:
				var score_b := float(greedy) * 0.6 - float(honest) * 0.5 + (float(offered) / float(min_bribe) - 1.0) * 20.0
				var prob := clampf(0.5 + score_b / 200.0, 0.05, 0.95)
				var roll := RealmRng.draw_f01(world_seed, int(j["judge_id"]), RealmRng.STREAM_POL_VERDICT, int(trial["tick"]), (trial["actions_taken"] as Array).size() + 1)
				if roll < prob and offered >= min_bribe:
					coin_by_slot[slot] = slot_coin - offered
					trial["bribe_accepted"] = true
					trial["bribe_paid_cp"] = CcData.add_int_clamped(int(trial["bribe_paid_cp"]), offered)
					trial["defense_mitigation"] = CcData.round_n(float(trial["defense_mitigation"]) + 42.0, 2)
					outcome_note = "Judge %s quietly pocketed %d cp (-42.0 prosecution)." % [String(j["name"]), offered]
				else:
					succeeded = false
					trial["bribery_charge"] = true
					trial["prosecution_bonus"] = CcData.round_n(float(trial["prosecution_bonus"]) + 22.0, 2)
					var b_add2 := mini(100, RealmRng.INT64_MAX - int(bounty_by_slot.get(slot, 0)))
					record_crime(slot, {
						"deed_kind": "Bribe",
						"subtype": "bribe_magistrate",
						"faction_id": String(trial["jurisdiction"]),
						"hops": 0,
						"confidence": 255,
						"traced": true,
						"bounty_delta": b_add2,
						"tick": int(trial["tick"]),
					})
					outcome_note = "Judge %s refused bribe and logged bribery charge (+100 cp)." % String(j["name"])

		"invoke_faction_patron":
			var st_p := CcData.as_int(args.get("patron_standing", 0))
			var rk_p := CcData.as_int(args.get("patron_rank", 0))
			var inf_p := CcData.as_float(args.get("influence", 0.8))
			var pf_p := CcData.as_string(args.get("patron_faction", "merchant_guild"))
			if not (bool(st_p["ok"]) and bool(rk_p["ok"]) and bool(inf_p["ok"]) and bool(pf_p["ok"])):
				return {"ok": false, "error": "invalid_patron_args"}
			var standing := int(st_p["value"])
			var rank := int(rk_p["value"])
			var influence := float(inf_p["value"])
			if standing < 0 or standing > 100 or rank < 0 or rank > 5 or influence < 0.0 or influence > 1.0 or String(pf_p["value"]).strip_edges() == "":
				return {"ok": false, "error": "patron_args_out_of_range"}
			if standing < 40 or rank < 1:
				succeeded = false
				outcome_note = "Patron %s declined to intervene (standing %d, rank %d too low)." % [String(pf_p["value"]), standing, rank]
			else:
				var lawful_resist := clampf(1.0 - maxf(0.0, float(int(j["lawful"]))) * 0.003, 0.70, 1.0)
				var pull := (18.0 + float(rank) * 8.0 + float(standing) * 0.25) * influence * lawful_resist
				trial["defense_mitigation"] = CcData.round_n(float(trial["defense_mitigation"]) + pull, 2)
				outcome_note = "Patron %s intervened (-%.1f prosecution weight)." % [String(pf_p["value"]), pull]

		"demand_ordeal":
			var mg_p := CcData.as_int(args.get("might", 50))
			var vg_p := CcData.as_int(args.get("vigor", 50))
			var pi_p := CcData.as_int(args.get("pious", 20))
			if not (bool(mg_p["ok"]) and bool(vg_p["ok"]) and bool(pi_p["ok"])):
				return {"ok": false, "error": "invalid_ordeal_args"}
			if int(mg_p["value"]) < 0 or int(mg_p["value"]) > 100 or int(vg_p["value"]) < 0 or int(vg_p["value"]) > 100 or int(pi_p["value"]) < 0 or int(pi_p["value"]) > 100:
				return {"ok": false, "error": "ordeal_args_out_of_range"}
			var strength := clampf((float(int(mg_p["value"])) * 0.45 + float(int(vg_p["value"])) * 0.40 + float(int(pi_p["value"])) * 0.15) / 100.0, 0.10, 0.95)
			var roll := RealmRng.draw_f01(world_seed, slot + 700, RealmRng.STREAM_POL_VERDICT, int(trial["tick"]), int(trial["trial_id"]))
			if roll < strength:
				trial["ordeal_result"] = "won"
				trial["defense_mitigation"] = CcData.round_n(float(trial["defense_mitigation"]) + 120.0, 2)
				outcome_note = "Trial by ordeal WON (roll %.2f < %.2f); vindicated!" % [roll, strength]
			else:
				succeeded = false
				trial["ordeal_result"] = "lost"
				trial["prosecution_bonus"] = CcData.round_n(float(trial["prosecution_bonus"]) + 25.0, 2)
				outcome_note = "Trial by ordeal LOST (roll %.2f >= %.2f); conviction hardened." % [roll, strength]

	(trial["actions_taken"] as Array).append(verb)
	(trial["defense_log"] as Array).append({
		"verb": verb,
		"succeeded": succeeded,
		"note": outcome_note,
	})
	return {
		"ok": true,
		"error": "",
		"verb": verb,
		"succeeded": succeeded,
		"bribery_charge": bool(trial["bribery_charge"]),
		"bribe_accepted": bool(trial["bribe_accepted"]),
		"note": outcome_note,
		"scores": _compute_case_scores(trial),
	}


## Resolves the active Court Trial into one of 5 deterministic verdicts and applies all state updates.
func resolve_trial(slot: int) -> Dictionary:
	if not active_trials_by_slot.has(slot):
		return {"ok": false, "error": "no_active_trial"}
	var trial: Dictionary = active_trials_by_slot[slot]
	var scores := _compute_case_scores(trial)
	var eff := float(scores["effective_score"])
	var judge_d: Dictionary = trial["judge"]
	var verdict_entity := int(judge_d["judge_id"]) ^ (slot * 31)
	var tie_nudge := RealmRng.draw_bell(world_seed, verdict_entity, RealmRng.STREAM_POL_VERDICT, int(trial["tick"]), 1.5, int(trial["trial_id"]))
	var final_score := clampf(eff + tie_nudge, 0.0, 150.0)

	var verdict := "acquitted"
	if String(trial["ordeal_result"]) == "won":
		verdict = "acquitted"
	elif bool(trial["guilty_plea"]):
		if final_score < 56.0:
			verdict = "fined"
		elif final_score < 78.0:
			verdict = "stocks_pillory"
		else:
			verdict = "gaol_sentence"
	else:
		if final_score < 28.0:
			verdict = "acquitted"
		elif final_score < 54.0:
			verdict = "fined"
		elif final_score < 74.0:
			verdict = "stocks_pillory"
		elif final_score < 98.0:
			verdict = "gaol_sentence"
		else:
			verdict = "exiled_outlaw"

	var fine_due := 0
	var fine_paid := 0
	var gaol_days := 0
	var rep_delta := 0
	var juris := String(trial["jurisdiction"])

	var juris_bounty_sum := 0
	var rem_bounty := 0
	for c_v: Variant in (crimes_by_slot.get(slot, []) as Array):
		var c: Dictionary = c_v
		if bool(c.get("resolved", false)):
			continue
		if String(c.get("faction_id", "")) == juris:
			if bool(c.get("traced", true)):
				juris_bounty_sum = CcData.add_int_clamped(juris_bounty_sum, int(c.get("bounty_delta", 0)))
			if verdict != "exiled_outlaw":
				c["resolved"] = true
		elif bool(c.get("traced", true)):
			rem_bounty = CcData.add_int_clamped(rem_bounty, int(c.get("bounty_delta", 0)))

	var juris_fine_base := juris_bounty_sum if juris_bounty_sum > 0 else int(bounty_by_slot.get(slot, 0))
	match verdict:
		"acquitted":
			bounty_by_slot[slot] = rem_bounty
			wanted_by_slot[slot] = rem_bounty > 0 or not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
			rep_delta = 5
		"fined":
			fine_due = maxi(25, CcData.add_int_clamped(juris_fine_base, 50 if bool(trial["bribery_charge"]) else 0))
			var have := int(coin_by_slot.get(slot, 0))
			fine_paid = mini(have, fine_due)
			coin_by_slot[slot] = have - fine_paid
			bounty_by_slot[slot] = rem_bounty
			wanted_by_slot[slot] = rem_bounty > 0 or not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
			rep_delta = -8
		"stocks_pillory":
			fine_due = maxi(15, juris_fine_base / 2)
			var have := int(coin_by_slot.get(slot, 0))
			fine_paid = mini(have, fine_due)
			coin_by_slot[slot] = have - fine_paid
			bounty_by_slot[slot] = rem_bounty
			wanted_by_slot[slot] = rem_bounty > 0 or not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
			rep_delta = -18
		"gaol_sentence":
			gaol_days = maxi(3, int(round((final_score - 60.0) * 0.4)))
			gaol_days_by_slot[slot] = CcData.add_int_clamped(int(gaol_days_by_slot.get(slot, 0)), gaol_days)
			bounty_by_slot[slot] = rem_bounty
			wanted_by_slot[slot] = rem_bounty > 0 or not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
			rep_delta = -25
		"exiled_outlaw":
			bounty_by_slot[slot] = CcData.add_int_clamped(int(bounty_by_slot.get(slot, 0)), 150)
			wanted_by_slot[slot] = true
			var ex_arr: Array = exiled_factions_by_slot.get(slot, [])
			if not ex_arr.has(juris):
				ex_arr.append(juris)
			exiled_factions_by_slot[slot] = ex_arr
			rep_delta = -45

	reputation_by_slot[slot] = clampi(int(reputation_by_slot.get(slot, 0)) + rep_delta, -100, 100)

	var docket := {
		"trial_id": int(trial["trial_id"]),
		"slot": slot,
		"jurisdiction": juris,
		"tick": int(trial["tick"]),
		"judge_id": int(judge_d["judge_id"]),
		"judge_name": String(judge_d["name"]),
		"judge_traits": {
			"honest": int(judge_d["honest"]),
			"cruel": int(judge_d["cruel"]),
			"greedy": int(judge_d["greedy"]),
			"lawful": int(judge_d["lawful"]),
		},
		"verdict": verdict,
		"final_score": CcData.round_n(final_score, 2),
		"scores": scores,
		"actions_taken": (trial["actions_taken"] as Array).duplicate(),
		"defense_log": (trial["defense_log"] as Array).duplicate(true),
		"bribery_charge": bool(trial["bribery_charge"]),
		"bribe_accepted": bool(trial["bribe_accepted"]),
		"bribe_paid_cp": int(trial["bribe_paid_cp"]),
		"fine_due_cp": fine_due,
		"fine_paid_cp": fine_paid,
		"gaol_days": gaol_days,
		"reputation_delta": rep_delta,
		"post_bounty_cp": int(bounty_by_slot[slot]),
		"post_wanted": bool(wanted_by_slot[slot]),
		"post_reputation": int(reputation_by_slot[slot]),
	}
	if not trial_history_by_slot.has(slot):
		trial_history_by_slot[slot] = []
	(trial_history_by_slot[slot] as Array).append(docket)
	active_trials_by_slot.erase(slot)

	if notice_feed != null and notice_feed.has_slot(slot):
		var sid := settlement_for_jurisdiction(juris)
		notice_feed.push_event(slot, "event.Verdict", {
			"settlement_id": sid,
			"tick": int(docket["tick"]),
			"event_id": int(docket["trial_id"]),
			"importance": 0.85,
			"player_caused": true,
			"text": "Verdict in %s before %s: %s." % [juris, String(judge_d["name"]), verdict],
		})
		if verdict == "exiled_outlaw":
			notice_feed.push_event(slot, "event.Exile", {
				"settlement_id": sid,
				"tick": int(docket["tick"]),
				"event_id": int(docket["trial_id"]),
				"importance": 0.92,
				"player_caused": true,
				"text": "Declared an exiled outlaw in %s (bounty %d cp)." % [juris, int(bounty_by_slot[slot])],
			})
		elif verdict == "acquitted" and int(bounty_by_slot[slot]) == 0:
			notice_feed.push_event(slot, "event.Pardon", {
				"settlement_id": sid,
				"tick": int(docket["tick"]),
				"event_id": int(docket["trial_id"]),
				"importance": 0.76,
				"player_caused": true,
				"text": "Acquitted in %s; charges and bounty cleared." % juris,
			})

	return {"ok": true, "error": "", "docket": docket.duplicate(true)}


# ==============================================================================
# SERIALISATION (SHARED SECTION 255 + PER-SLOT SECTIONS) & SHA-256 HASHING
# ==============================================================================

func to_shared_save_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"crime_seq": _crime_seq,
		"trial_seq": _trial_seq,
		"jurisdiction_settlement_ids": jurisdiction_settlement_ids.duplicate(true),
	}


func from_shared_save_dict(d: Variant, reset_slots: bool = true) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "trial_shared_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_trial_shared"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_trial_schema_version"}
	var seed_p := CcData.as_int(src.get("world_seed", null))
	var cseq_p := CcData.as_int(src.get("crime_seq", 0))
	var tseq_p := CcData.as_int(src.get("trial_seq", 0))
	if not (bool(seed_p["ok"]) and bool(cseq_p["ok"]) and bool(tseq_p["ok"])) or int(cseq_p["value"]) < 0 or int(tseq_p["value"]) < 0:
		return {"ok": false, "error": "invalid_trial_shared_fields"}

	var jmap_v: Variant = src.get("jurisdiction_settlement_ids", {})
	if not (jmap_v is Dictionary):
		return {"ok": false, "error": "invalid_jurisdiction_settlement_ids"}
	var clean_jmap: Dictionary = {}
	for jk: Variant in (jmap_v as Dictionary).keys():
		var jks := String(jk)
		var jp := CcData.as_int((jmap_v as Dictionary)[jk])
		if jks.strip_edges() == "" or not bool(jp["ok"]) or int(jp["value"]) < 0:
			return {"ok": false, "error": "invalid_jurisdiction_settlement_entry"}
		clean_jmap[jks] = int(jp["value"])

	world_seed = int(seed_p["value"])
	_crime_seq = int(cseq_p["value"])
	_trial_seq = int(tseq_p["value"])
	jurisdiction_settlement_ids = clean_jmap
	if reset_slots:
		crimes_by_slot.clear()
		bounty_by_slot.clear()
		wanted_by_slot.clear()
		reputation_by_slot.clear()
		coin_by_slot.clear()
		gaol_days_by_slot.clear()
		exiled_factions_by_slot.clear()
		active_trials_by_slot.clear()
		trial_history_by_slot.clear()
	return {"ok": true, "error": ""}


func to_slot_save_dict(slot: int) -> Dictionary:
	if not CcData.is_valid_slot(slot):
		return {}
	var act_t: Variant = (active_trials_by_slot[slot] as Dictionary).duplicate(true) if active_trials_by_slot.has(slot) else null
	return {
		"schema_version": SCHEMA_VERSION,
		"crimes": (crimes_by_slot.get(slot, []) as Array).duplicate(true),
		"bounty_cp": int(bounty_by_slot.get(slot, 0)),
		"wanted": bool(wanted_by_slot.get(slot, false)),
		"reputation": int(reputation_by_slot.get(slot, 0)),
		"coin_cp": int(coin_by_slot.get(slot, 0)),
		"gaol_days": int(gaol_days_by_slot.get(slot, 0)),
		"exiled_factions": (exiled_factions_by_slot.get(slot, []) as Array).duplicate(true),
		"active_trial": act_t,
		"trial_history": (trial_history_by_slot.get(slot, []) as Array).duplicate(true),
	}


static func _validate_crime_dict(c: Dictionary) -> bool:
	var cid_p := CcData.as_int(c.get("crime_id", 0))
	var dk_p := CcData.as_string(c.get("deed_kind", ""))
	var fac_p := CcData.as_string(c.get("faction_id", ""))
	var hops_p := CcData.as_int(c.get("hops", -1))
	var conf_p := CcData.as_int(c.get("confidence", -1))
	var bd_p := CcData.as_int(c.get("bounty_delta", -1))
	var tr_p := CcData.as_bool(c.get("traced", null))
	var res_p := CcData.as_bool(c.get("resolved", null))
	var tk_p := CcData.as_int(c.get("tick", -1))
	if not (bool(cid_p["ok"]) and bool(dk_p["ok"]) and bool(fac_p["ok"]) and bool(hops_p["ok"]) and bool(conf_p["ok"])
			and bool(bd_p["ok"]) and bool(tr_p["ok"]) and bool(res_p["ok"]) and bool(tk_p["ok"])):
		return false
	if int(cid_p["value"]) < 1 or String(dk_p["value"]).strip_edges() == "" or String(fac_p["value"]).strip_edges() == "":
		return false
	if int(hops_p["value"]) < 0 or int(conf_p["value"]) < 0 or int(conf_p["value"]) > 255 or int(bd_p["value"]) < 0 or int(tk_p["value"]) < 0:
		return false
	var wids_v: Variant = c.get("witness_ids", null)
	if not (wids_v is Array):
		return false
	for wv: Variant in (wids_v as Array):
		var wp := CcData.as_int(wv)
		if not bool(wp["ok"]) or int(wp["value"]) < 0:
			return false
	return true


static func _validate_active_trial_dict(p_data: CcData, expected_slot: int, t: Dictionary) -> bool:
	var tid_p := CcData.as_int(t.get("trial_id", 0))
	var sl_p := CcData.as_int(t.get("slot", -1))
	var jur_p := CcData.as_string(t.get("jurisdiction", ""))
	var am_p := CcData.as_string(t.get("arrest_mode", ""))
	var tk_p := CcData.as_int(t.get("tick", -1))
	var bc_p := CcData.as_float(t.get("base_charge_score", -1.0))
	var bs_p := CcData.as_int(t.get("bounty_at_start", -1))
	var dm_p := CcData.as_float(t.get("defense_mitigation", -1.0))
	var pb_p := CcData.as_float(t.get("prosecution_bonus", -1.0))
	var gp_p := CcData.as_bool(t.get("guilty_plea", null))
	var br_p := CcData.as_bool(t.get("bribery_charge", null))
	var ba_p := CcData.as_bool(t.get("bribe_accepted", null))
	var bp_p := CcData.as_int(t.get("bribe_paid_cp", -1))
	var or_p := CcData.as_string(t.get("ordeal_result", null))
	if not (bool(tid_p["ok"]) and bool(sl_p["ok"]) and bool(jur_p["ok"]) and bool(am_p["ok"]) and bool(tk_p["ok"])
			and bool(bc_p["ok"]) and bool(bs_p["ok"]) and bool(dm_p["ok"]) and bool(pb_p["ok"]) and bool(gp_p["ok"])
			and bool(br_p["ok"]) and bool(ba_p["ok"]) and bool(bp_p["ok"]) and bool(or_p["ok"])):
		return false
	if int(tid_p["value"]) < 1 or int(sl_p["value"]) != expected_slot or String(jur_p["value"]).strip_edges() == "":
		return false
	if not (String(am_p["value"]) in ["surrender", "arrested"]) or int(tk_p["value"]) < 0 or float(bc_p["value"]) < 0.0 or int(bs_p["value"]) < 0 or float(dm_p["value"]) < 0.0 or float(pb_p["value"]) < 0.0 or int(bp_p["value"]) < 0:
		return false
	if not bool(_validate_judge(t.get("judge", null), p_data)["ok"]):
		return false
	var w_v: Variant = t.get("witnesses", null)
	var e_v: Variant = t.get("evidence", null)
	var a_v: Variant = t.get("actions_taken", null)
	var d_v: Variant = t.get("defense_log", null)
	if not (w_v is Array and e_v is Array and a_v is Array and d_v is Array):
		return false
	for wv: Variant in (w_v as Array):
		if not (wv is Dictionary):
			return false
		var wd: Dictionary = wv
		var wid_p := CcData.as_int(wd.get("witness_id", -1))
		var hp_p := CcData.as_int(wd.get("hops", -1))
		var cf_p := CcData.as_int(wd.get("confidence", -1))
		var ds_p := CcData.as_int(wd.get("distortion", -1))
		var cr_p := CcData.as_float(wd.get("credibility", -1.0))
		var dc_p := CcData.as_bool(wd.get("discredited", null))
		if not (bool(wid_p["ok"]) and bool(hp_p["ok"]) and bool(cf_p["ok"]) and bool(ds_p["ok"]) and bool(cr_p["ok"]) and bool(dc_p["ok"])):
			return false
		if int(wid_p["value"]) < 0 or int(hp_p["value"]) < 0 or int(cf_p["value"]) < 0 or int(cf_p["value"]) > 255 or int(ds_p["value"]) < 0 or int(ds_p["value"]) > 255 or float(cr_p["value"]) < 0.1 or float(cr_p["value"]) > 1.5:
			return false
	for ev: Variant in (e_v as Array):
		if not (ev is Dictionary):
			return false
		var ed: Dictionary = ev
		var ei_p := CcData.as_string(ed.get("item_id", ""))
		var ew_p := CcData.as_float(ed.get("weight", -1.0))
		if not (bool(ei_p["ok"]) and bool(ew_p["ok"])) or String(ei_p["value"]).strip_edges() == "" or float(ew_p["value"]) < 0.0 or float(ew_p["value"]) > 40.0:
			return false
	for av: Variant in (a_v as Array):
		var ap := CcData.as_string(av)
		if not bool(ap["ok"]) or not (String(ap["value"]) in VALID_DEFENSE_VERBS):
			return false
	for dv: Variant in (d_v as Array):
		if not (dv is Dictionary):
			return false
	return true


func from_slot_save_dict(slot: int, d: Variant) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not CcData.is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot:%d" % slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "trial_slot_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_trial_slot"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_trial_slot_schema_version"}

	var b_p := CcData.as_int(src.get("bounty_cp", -1))
	var w_p := CcData.as_bool(src.get("wanted", null))
	var r_p := CcData.as_int(src.get("reputation", 999))
	var c_p := CcData.as_int(src.get("coin_cp", -1))
	var g_p := CcData.as_int(src.get("gaol_days", -1))
	if not (bool(b_p["ok"]) and bool(w_p["ok"]) and bool(r_p["ok"]) and bool(c_p["ok"]) and bool(g_p["ok"])):
		return {"ok": false, "error": "invalid_trial_slot_scalars"}
	if int(b_p["value"]) < 0 or int(c_p["value"]) < 0 or int(g_p["value"]) < 0 or int(r_p["value"]) < -100 or int(r_p["value"]) > 100:
		return {"ok": false, "error": "trial_slot_scalars_out_of_range"}

	var cr_v: Variant = src.get("crimes", null)
	var ex_v: Variant = src.get("exiled_factions", null)
	var th_v: Variant = src.get("trial_history", null)
	var at_v: Variant = src.get("active_trial", null)
	if not (cr_v is Array and ex_v is Array and th_v is Array):
		return {"ok": false, "error": "invalid_trial_slot_arrays"}
	for cv: Variant in (cr_v as Array):
		if not (cv is Dictionary) or not _validate_crime_dict(cv as Dictionary):
			return {"ok": false, "error": "invalid_crime_entry"}
	for ev: Variant in (ex_v as Array):
		var sp := CcData.as_string(ev)
		if not bool(sp["ok"]) or String(sp["value"]).strip_edges() == "":
			return {"ok": false, "error": "invalid_exiled_faction_entry"}
	for hv: Variant in (th_v as Array):
		if not (hv is Dictionary):
			return {"ok": false, "error": "invalid_trial_history_entry"}
		var vp := CcData.as_string((hv as Dictionary).get("verdict", ""))
		if not bool(vp["ok"]) or not (String(vp["value"]) in VALID_VERDICTS):
			return {"ok": false, "error": "invalid_trial_history_verdict"}
	if at_v != null:
		if not (at_v is Dictionary) or not _validate_active_trial_dict(data, slot, at_v as Dictionary):
			return {"ok": false, "error": "invalid_active_trial_dict"}

	crimes_by_slot[slot] = (cr_v as Array).duplicate(true)
	bounty_by_slot[slot] = int(b_p["value"])
	wanted_by_slot[slot] = bool(w_p["value"])
	reputation_by_slot[slot] = int(r_p["value"])
	coin_by_slot[slot] = int(c_p["value"])
	gaol_days_by_slot[slot] = int(g_p["value"])
	exiled_factions_by_slot[slot] = (ex_v as Array).duplicate(true)
	trial_history_by_slot[slot] = (th_v as Array).duplicate(true)
	if at_v != null:
		active_trials_by_slot[slot] = (at_v as Dictionary).duplicate(true)
	else:
		active_trials_by_slot.erase(slot)
	return {"ok": true, "error": ""}


func slot_hash(slot: int) -> String:
	if not CcData.is_valid_slot(slot):
		return ""
	return RealmRng.hash_variant(to_slot_save_dict(slot))


func to_save_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for s: int in known_slots():
		slots_out[str(s)] = to_slot_save_dict(s)
	return {
		"schema_version": SCHEMA_VERSION,
		"shared": to_shared_save_dict(),
		"slots": slots_out,
	}


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


func from_save_dict(d: Variant) -> Dictionary:
	if data == null or not data.loaded:
		return {"ok": false, "error": "data_not_loaded"}
	if not (d is Dictionary):
		return {"ok": false, "error": "trial_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_trial_state"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_trial_schema_version"}
	var slots_v: Variant = src.get("slots", null)
	if not (slots_v is Dictionary):
		return {"ok": false, "error": "invalid_trial_slots"}

	var staged := TrialSim.new(data, world_seed)
	var sr := staged.from_shared_save_dict(src.get("shared", null), true)
	if not bool(sr["ok"]):
		return sr
	var skeys: Array[int] = []
	for k: Variant in (slots_v as Dictionary).keys():
		if not CcData.is_canonical_slot_key(k):
			return {"ok": false, "error": "invalid_trial_slot_key"}
		skeys.append(String(k).to_int())
	skeys.sort()
	for s: int in skeys:
		var lr := staged.from_slot_save_dict(s, (slots_v as Dictionary)[str(s)])
		if not bool(lr["ok"]):
			return lr

	world_seed = staged.world_seed
	_crime_seq = staged._crime_seq
	_trial_seq = staged._trial_seq
	jurisdiction_settlement_ids = staged.jurisdiction_settlement_ids
	crimes_by_slot = staged.crimes_by_slot
	bounty_by_slot = staged.bounty_by_slot
	wanted_by_slot = staged.wanted_by_slot
	reputation_by_slot = staged.reputation_by_slot
	coin_by_slot = staged.coin_by_slot
	gaol_days_by_slot = staged.gaol_days_by_slot
	exiled_factions_by_slot = staged.exiled_factions_by_slot
	active_trials_by_slot = staged.active_trials_by_slot
	trial_history_by_slot = staged.trial_history_by_slot
	return {"ok": true, "error": ""}


static func load_save_dict(p_data: CcData, d: Variant) -> Dictionary:
	var sim := TrialSim.new(p_data, 0)
	var res := sim.from_save_dict(d)
	if not bool(res["ok"]):
		return {"ok": false, "error": String(res["error"]), "sim": null}
	return {"ok": true, "error": "", "sim": sim}
