class_name TrialSim
extends RefCounted
## Court Trials System for M7 Track 2 (`M7_CRAFT_CRIME`, GAPS G-18 / G-19).
## Strictly MULTIPLAYER_READY: all charges, bounties, wanted states, reputation, active trials,
## and trial histories are keyed by `player_slot: int`.
##
## Features:
## - Accepts M2/M4/M5-compatible Crime Witness Records (`deed_kind`, `hops`, `confidence`, `traced`, `fine_cp`, `bounty_delta`).
## - Models Magistrate/Judge with SIM_CONTRACT trait axes (`honest`, `cruel`, `greedy`, `lawful` in -100..+100)
##   and real `data/cultures/*.json` crime severity tables.
## - Evaluates witness testimony weight (`hops == 0` direct eyewitness vs `hops >= 1` hearsay) & physical evidence items.
## - Supports all 6 defense verbs:
##     `plead_guilty`, `argue_alibi`, `challenge_witness`, `bribe_magistrate`, `invoke_faction_patron`, `demand_ordeal`.
## - Produces deterministic verdicts on `CcRng.STREAM_POL_VERDICT` (`0x060B`):
##     `acquitted`, `fined`, `stocks_pillory`, `gaol_sentence`, `exiled_outlaw`
##   and cleanly updates bounty, wanted flag, reputation, coin, gaol days, and outlaw status.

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


func ensure_slot(slot: int, initial_coin: int = 300, initial_rep: int = 10) -> bool:
	if slot < 0 or initial_coin < 0 or initial_coin > CcRng.MAX_SAFE_JSON_INT:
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


func get_slot_status(slot: int) -> Dictionary:
	return {
		slot = slot,
		bounty_cp = int(bounty_by_slot.get(slot, 0)),
		wanted = bool(wanted_by_slot.get(slot, false)),
		reputation = int(reputation_by_slot.get(slot, 0)),
		coin_cp = int(coin_by_slot.get(slot, 0)),
		gaol_days_served = int(gaol_days_by_slot.get(slot, 0)),
		exiled_factions = (exiled_factions_by_slot.get(slot, []) as Array).duplicate(),
		active_crime_count = _active_crimes(slot).size(),
		has_active_trial = active_trials_by_slot.has(slot),
		completed_trials = (trial_history_by_slot.get(slot, []) as Array).size(),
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
	if slot < 0 or not (crime_spec is Dictionary) or crime_spec.is_empty():
		return {ok = false, error = "invalid_crime_spec"}
	if CcRng.has_non_finite(crime_spec):
		return {ok = false, error = "non_finite_crime_spec"}

	var dk_p := CcRng.as_string(crime_spec.get("deed_kind", "Theft"))
	var sub_p := CcRng.as_string(crime_spec.get("subtype", ""))
	var fac_p := CcRng.as_string(crime_spec.get("faction_id", "crown_watch"))
	var hops_p := CcRng.as_int(crime_spec.get("hops", 0))
	var conf_p := CcRng.as_int(crime_spec.get("confidence", 220))
	var bd_p := CcRng.as_int(crime_spec.get("bounty_delta", crime_spec.get("fine_cp", 60)))
	var tick_p := CcRng.as_int(crime_spec.get("tick", 0))
	var tr_p := CcRng.as_bool(crime_spec.get("traced", true))
	if not (bool(dk_p.ok) and bool(sub_p.ok) and bool(fac_p.ok) and bool(hops_p.ok) and bool(conf_p.ok)
			and bool(bd_p.ok) and bool(tick_p.ok) and bool(tr_p.ok)):
		return {ok = false, error = "invalid_crime_field_types"}
	if String(dk_p.value).strip_edges() == "" or String(fac_p.value).strip_edges() == "":
		return {ok = false, error = "empty_deed_or_faction"}
	if int(hops_p.value) < 0 or int(conf_p.value) < 0 or int(conf_p.value) > 255 or int(bd_p.value) < 0 or int(tick_p.value) < 0 or int(tick_p.value) > CcRng.MAX_SAFE_JSON_INT:
		return {ok = false, error = "crime_values_out_of_range"}
	var wids_v: Variant = crime_spec.get("witness_ids", [])
	if not (wids_v is Array):
		return {ok = false, error = "invalid_witness_ids"}
	var clean_wids: Array[int] = []
	for wv: Variant in (wids_v as Array):
		var wp := CcRng.as_int(wv)
		if not bool(wp.ok) or int(wp.value) < 0:
			return {ok = false, error = "invalid_witness_id_entry"}
		clean_wids.append(int(wp.value))

	var bounty_delta := int(bd_p.value)
	var cur_bounty := int(bounty_by_slot.get(slot, 0))
	if bounty_delta > CcRng.MAX_SAFE_JSON_INT or (bool(tr_p.value) and bounty_delta > CcRng.MAX_SAFE_JSON_INT - cur_bounty):
		return {ok = false, error = "bounty_overflow"}

	ensure_slot(slot)
	_crime_seq += 1
	var rec := {
		crime_id = _crime_seq,
		deed_kind = String(dk_p.value),
		subtype = String(sub_p.value),
		offender_slot = slot,
		faction_id = String(fac_p.value),
		hops = int(hops_p.value),
		confidence = int(conf_p.value),
		traced = bool(tr_p.value),
		bounty_delta = bounty_delta,
		fine_cp = bounty_delta,
		witness_ids = clean_wids,
		tick = int(tick_p.value),
		resolved = false,
	}
	(crimes_by_slot[slot] as Array).append(rec)
	if bool(rec.traced) and bounty_delta > 0:
		bounty_by_slot[slot] = cur_bounty + bounty_delta
		wanted_by_slot[slot] = true
	return {ok = true, error = "", crime = rec.duplicate(true), bounty_cp = int(bounty_by_slot[slot])}


static func _validate_judge(judge: Variant, p_data: CcData = null) -> Dictionary:
	if not (judge is Dictionary):
		return {ok = false, error = "judge_not_dict"}
	var j: Dictionary = judge
	if CcRng.has_non_finite(j):
		return {ok = false, error = "non_finite_judge"}
	var jid_p := CcRng.as_int(j.get("judge_id", 1))
	var nm_p := CcRng.as_string(j.get("name", "Magistrate"))
	var cul_p := CcRng.as_string(j.get("culture_id", "hearthfolk"))
	if not (bool(jid_p.ok) and bool(nm_p.ok) and bool(cul_p.ok)) or int(jid_p.value) < 0 or String(nm_p.value).strip_edges() == "":
		return {ok = false, error = "invalid_judge_identity"}
	var cul_id := String(cul_p.value)
	if p_data != null and p_data.loaded and not p_data.culture_laws.has(cul_id):
		return {ok = false, error = "unknown_judge_culture:%s" % cul_id}
	var axes := {}
	for ax: String in ["honest", "cruel", "greedy", "lawful"]:
		var ap := CcRng.as_int(j.get(ax, 0))
		if not bool(ap.ok) or int(ap.value) < -100 or int(ap.value) > 100:
			return {ok = false, error = "invalid_judge_trait:%s" % ax}
		axes[ax] = int(ap.value)
	return {
		ok = true,
		judge = {
			judge_id = int(jid_p.value),
			name = String(nm_p.value),
			culture_id = cul_id,
			honest = int(axes["honest"]),
			cruel = int(axes["cruel"]),
			greedy = int(axes["greedy"]),
			lawful = int(axes["lawful"]),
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
## Negative control: rejects clean zero-bounty slots with no active crimes (`no_active_charges`).
func begin_trial(
	slot: int,
	jurisdiction: String,
	judge_spec: Dictionary,
	witnesses: Array,
	evidence_items: Array,
	arrest_mode: String = "arrested",
	tick: int = 0
) -> Dictionary:
	if slot < 0 or tick < 0 or tick > CcRng.MAX_SAFE_JSON_INT or jurisdiction.strip_edges() == "":
		return {ok = false, error = "invalid_trial_params"}
	if not (arrest_mode in ["surrender", "arrested"]):
		return {ok = false, error = "invalid_arrest_mode"}
	if active_trials_by_slot.has(slot):
		return {ok = false, error = "trial_already_active"}
	if CcRng.has_non_finite(witnesses) or CcRng.has_non_finite(evidence_items):
		return {ok = false, error = "non_finite_trial_inputs"}

	var jv := _validate_judge(judge_spec, data)
	if not bool(jv.ok):
		return {ok = false, error = String(jv.error)}
	var judge: Dictionary = jv.judge

	var active := _active_crimes(slot, jurisdiction)
	if active.is_empty():
		return {ok = false, error = "no_active_charges"}
	var juris_bounty := 0
	for c: Dictionary in active:
		if bool(c.get("traced", true)):
			juris_bounty = mini(CcRng.MAX_SAFE_JSON_INT, juris_bounty + int(c.get("bounty_delta", 0)))
	var bounty := mini(int(bounty_by_slot.get(slot, 0)), juris_bounty) if juris_bounty > 0 else int(bounty_by_slot.get(slot, 0))

	# Sanitize witnesses & evidence
	var clean_w: Array[Dictionary] = []
	var seen_wids: Dictionary = {}
	for w_v: Variant in witnesses:
		if not (w_v is Dictionary):
			return {ok = false, error = "invalid_witness_entry"}
		var wd: Dictionary = w_v
		var wid_p := CcRng.as_int(wd.get("witness_id", -1))
		var wn_p := CcRng.as_string(wd.get("name", "Witness #%d" % int(wid_p.value)))
		var hops_p := CcRng.as_int(wd.get("hops", 0))
		var conf_p := CcRng.as_int(wd.get("confidence", 200))
		var dist_p := CcRng.as_int(wd.get("distortion", 0))
		var cred_p := CcRng.as_float(wd.get("credibility", 1.0))
		if not (bool(wid_p.ok) and bool(wn_p.ok) and bool(hops_p.ok) and bool(conf_p.ok) and bool(dist_p.ok) and bool(cred_p.ok)):
			return {ok = false, error = "invalid_witness_fields"}
		var wid_i := int(wid_p.value)
		if wid_i < 0 or seen_wids.has(wid_i):
			return {ok = false, error = "invalid_or_duplicate_witness_id"}
		if int(hops_p.value) < 0 or int(conf_p.value) < 0 or int(conf_p.value) > 255 or int(dist_p.value) < 0 or int(dist_p.value) > 255:
			return {ok = false, error = "witness_values_out_of_range"}
		if float(cred_p.value) < 0.1 or float(cred_p.value) > 1.5:
			return {ok = false, error = "witness_credibility_out_of_range"}
		seen_wids[wid_i] = true
		var entry := {
			witness_id = wid_i,
			name = String(wn_p.value),
			hops = int(hops_p.value),
			confidence = int(conf_p.value),
			distortion = int(dist_p.value),
			credibility = SimpleCraftSim._round_n(float(cred_p.value), 4),
			discredited = false,
			challenged = false,
		}
		entry["weight"] = SimpleCraftSim._round_n(_witness_weight(entry), 2)
		clean_w.append(entry)

	var clean_e: Array[Dictionary] = []
	for e_v: Variant in evidence_items:
		if not (e_v is Dictionary):
			return {ok = false, error = "invalid_evidence_entry"}
		var ed: Dictionary = e_v
		var eid_p := CcRng.as_string(ed.get("item_id", ""))
		var elb_p := CcRng.as_string(ed.get("label", String(eid_p.value)))
		var ew_p := CcRng.as_float(ed.get("weight", 12.0))
		if not (bool(eid_p.ok) and bool(elb_p.ok) and bool(ew_p.ok)) or String(eid_p.value).strip_edges() == "" or float(ew_p.value) < 0.0 or float(ew_p.value) > 40.0:
			return {ok = false, error = "invalid_evidence_fields"}
		clean_e.append({
			item_id = String(eid_p.value),
			label = String(elb_p.value),
			weight = SimpleCraftSim._round_n(float(ew_p.value), 2),
		})

	# Compute base charge weight from real culture crime_severity + bounty
	var charge_score := 0.0
	var max_sev := 1
	for c: Dictionary in active:
		var sev := data.get_crime_severity(String(judge.culture_id), String(c.deed_kind)) if data != null else 2
		max_sev = maxi(max_sev, sev)
		charge_score += float(sev) * 7.5
	charge_score = minf(50.0, charge_score + minf(20.0, float(bounty) * 0.04))

	_trial_seq += 1
	var trial := {
		trial_id = _trial_seq,
		slot = slot,
		jurisdiction = jurisdiction,
		arrest_mode = arrest_mode,
		tick = tick,
		judge = judge,
		witnesses = clean_w,
		evidence = clean_e,
		base_charge_score = SimpleCraftSim._round_n(charge_score, 2),
		max_crime_severity = max_sev,
		bounty_at_start = bounty,
		defense_mitigation = 0.0,
		prosecution_bonus = 0.0,
		guilty_plea = false,
		bribery_charge = false,
		bribe_accepted = false,
		bribe_paid_cp = 0,
		ordeal_result = "",
		actions_taken = [],
		defense_log = [],
	}
	active_trials_by_slot[slot] = trial
	return {ok = true, error = "", trial = _trial_preview(trial)}


func _compute_case_scores(trial: Dictionary) -> Dictionary:
	var witness_total := 0.0
	var direct_eyewitnesses := 0
	var hearsay_witnesses := 0
	for w_v: Variant in (trial.witnesses as Array):
		var w: Dictionary = w_v
		var wt := _witness_weight(w)
		witness_total += wt
		if not bool(w.discredited):
			if int(w.hops) == 0:
				direct_eyewitnesses += 1
			else:
				hearsay_witnesses += 1

	var evidence_total := 0.0
	for e_v: Variant in (trial.evidence as Array):
		evidence_total += float((e_v as Dictionary).weight)

	var j: Dictionary = trial.judge
	var judge_bias := float(int(j.cruel)) * 0.14 + float(int(j.lawful)) * 0.08
	var mode_mod := -6.0 if String(trial.arrest_mode) == "surrender" else 4.0
	var raw_prosecution := float(trial.base_charge_score) + witness_total + evidence_total + float(trial.prosecution_bonus) + judge_bias + mode_mod
	var effective := clampf(raw_prosecution - float(trial.defense_mitigation), 0.0, 140.0)
	return {
		witness_total = SimpleCraftSim._round_n(witness_total, 2),
		evidence_total = SimpleCraftSim._round_n(evidence_total, 2),
		judge_bias = SimpleCraftSim._round_n(judge_bias, 2),
		direct_eyewitnesses = direct_eyewitnesses,
		hearsay_witnesses = hearsay_witnesses,
		raw_prosecution = SimpleCraftSim._round_n(raw_prosecution, 2),
		defense_mitigation = SimpleCraftSim._round_n(float(trial.defense_mitigation), 2),
		effective_score = SimpleCraftSim._round_n(effective, 2),
	}


func _trial_preview(trial: Dictionary) -> Dictionary:
	var out := trial.duplicate(true)
	out["scores"] = _compute_case_scores(trial)
	return out


## Executes one of the 6 player defense verbs during an active Court Trial.
func submit_defense(slot: int, verb: String, args: Dictionary = {}) -> Dictionary:
	if not active_trials_by_slot.has(slot):
		return {ok = false, error = "no_active_trial"}
	if not (verb in VALID_DEFENSE_VERBS):
		return {ok = false, error = "unknown_defense_verb:%s" % verb}
	if CcRng.has_non_finite(args):
		return {ok = false, error = "non_finite_defense_args"}

	var trial: Dictionary = active_trials_by_slot[slot]
	if verb != "challenge_witness" and (trial.actions_taken as Array).has(verb):
		return {ok = false, error = "defense_verb_already_used:%s" % verb}
	var j: Dictionary = trial.judge
	var outcome_note := ""
	var succeeded := true

	match verb:
		"plead_guilty":
			trial.guilty_plea = true
			trial.defense_mitigation = SimpleCraftSim._round_n(float(trial.defense_mitigation) + 22.0, 2)
			outcome_note = "Accused enters guilty plea; magistrate grants sentencing leniency (-22 severity)."

		"argue_alibi":
			var sp_p := CcRng.as_float(args.get("speech", 50.0))
			var wt_p := CcRng.as_float(args.get("wits", 50.0))
			var cr_p := CcRng.as_bool(args.get("corroborated", false))
			if not (bool(sp_p.ok) and bool(wt_p.ok) and bool(cr_p.ok)):
				return {ok = false, error = "invalid_alibi_args"}
			if float(sp_p.value) < 0.0 or float(sp_p.value) > 100.0 or float(wt_p.value) < 0.0 or float(wt_p.value) > 100.0:
				return {ok = false, error = "alibi_stats_out_of_range"}
			var scores := _compute_case_scores(trial)
			var base_red := clampf((float(sp_p.value) * 0.16 + float(wt_p.value) * 0.14), 4.0, 26.0)
			if bool(cr_p.value):
				base_red += 14.0
			if int(scores.direct_eyewitnesses) > 0:
				base_red *= 0.55 # Direct eyewitnesses blunt an alibi
			trial.defense_mitigation = SimpleCraftSim._round_n(float(trial.defense_mitigation) + base_red, 2)
			outcome_note = "Alibi argued (-%.1f prosecution weight)." % base_red

		"challenge_witness":
			var wid_p := CcRng.as_int(args.get("witness_id", -1))
			var sp_p := CcRng.as_float(args.get("speech", 55.0))
			var ce_p := CcRng.as_bool(args.get("has_counter_evidence", false))
			if not (bool(wid_p.ok) and bool(sp_p.ok) and bool(ce_p.ok)):
				return {ok = false, error = "invalid_challenge_args"}
			if int(wid_p.value) < 0 or float(sp_p.value) < 0.0 or float(sp_p.value) > 100.0:
				return {ok = false, error = "challenge_args_out_of_range"}
			var target_id := int(wid_p.value)
			var found_idx := -1
			var wlist: Array = trial.witnesses
			for i in wlist.size():
				if int((wlist[i] as Dictionary).witness_id) == target_id:
					found_idx = i
					break
			if found_idx < 0:
				return {ok = false, error = "unknown_witness_id:%d" % target_id}
			var w: Dictionary = wlist[found_idx]
			if bool(w.discredited):
				return {ok = false, error = "witness_already_discredited"}
			if bool(w.get("challenged", false)):
				return {ok = false, error = "witness_already_challenged"}
			w["challenged"] = true
			var old_w := _witness_weight(w)
			var is_hearsay := int(w.hops) > 0
			var weak_conf := int(w.confidence) < 160 or int(w.distortion) >= 40
			if is_hearsay or weak_conf or bool(ce_p.value):
				w.discredited = true
				w.weight = 0.0
				outcome_note = "Discredited %s witness #%d (stripped %.1f pts)." % [
					"hearsay" if is_hearsay else "shaky", target_id, old_w]
			else:
				# Challenging a solid direct eyewitness without counter-evidence fails to discredit
				var small_cut := clampf(float(sp_p.value) * 0.05, 0.0, 4.0)
				w.credibility = maxf(0.5, float(w.credibility) - 0.10)
				w.weight = SimpleCraftSim._round_n(_witness_weight(w), 2)
				trial.defense_mitigation = SimpleCraftSim._round_n(float(trial.defense_mitigation) + small_cut, 2)
				succeeded = false
				outcome_note = "Direct eyewitness #%d held firm (minor dent -%.1f)." % [target_id, small_cut]

		"bribe_magistrate":
			var cp_p := CcRng.as_int(args.get("coin_offered", 0))
			if not bool(cp_p.ok) or int(cp_p.value) <= 0:
				return {ok = false, error = "invalid_bribe_amount"}
			var offered := int(cp_p.value)
			var slot_coin := int(coin_by_slot.get(slot, 0))
			if offered > slot_coin:
				return {ok = false, error = "insufficient_coin_for_bribe"}

			var honest := int(j.honest)
			var greedy := int(j.greedy)
			var min_bribe := maxi(40, int(trial.bounty_at_start) / 2)
			# Honest judge ALWAYS rejects and adds a bribery_charge!
			if honest >= 35 or (honest - greedy) >= 25:
				succeeded = false
				trial.bribery_charge = true
				trial.prosecution_bonus = SimpleCraftSim._round_n(float(trial.prosecution_bonus) + 28.0, 2)
				reputation_by_slot[slot] = clampi(int(reputation_by_slot.get(slot, 0)) - 20, -100, 100)
				var b_add := mini(120, CcRng.MAX_SAFE_JSON_INT - int(bounty_by_slot.get(slot, 0)))
				record_crime(slot, {
					deed_kind = "Bribe",
					subtype = "bribe_magistrate",
					faction_id = String(trial.jurisdiction),
					hops = 0,
					confidence = 255,
					traced = true,
					bounty_delta = b_add,
					tick = int(trial.tick),
				})
				outcome_note = "Honest judge %s rejected bribe and added BRIBERY CHARGE (+120 cp, +28 prosecution)." % String(j.name)
			elif greedy >= 35 and greedy > honest and offered >= min_bribe:
				coin_by_slot[slot] = slot_coin - offered
				trial.bribe_accepted = true
				trial.bribe_paid_cp = int(trial.bribe_paid_cp) + offered
				var ratio := clampf(float(offered) / float(min_bribe), 1.0, 3.0)
				var shift := 46.0 + 14.0 * (ratio - 1.0) + float(greedy) * 0.20
				trial.defense_mitigation = SimpleCraftSim._round_n(float(trial.defense_mitigation) + shift, 2)
				outcome_note = "Greedy judge %s accepted %d cp bribe (-%.1f prosecution weight)." % [String(j.name), offered, shift]
			else:
				# Borderline judge: deterministic roll on STREAM_POL_VERDICT
				var score_b := float(greedy) * 0.6 - float(honest) * 0.5 + (float(offered) / float(min_bribe) - 1.0) * 20.0
				var prob := clampf(0.5 + score_b / 200.0, 0.05, 0.95)
				var roll := CcRng.draw_float01(world_seed, int(j.judge_id), CcRng.STREAM_POL_VERDICT, int(trial.tick), (trial.actions_taken as Array).size() + 1)
				if roll < prob and offered >= min_bribe:
					coin_by_slot[slot] = slot_coin - offered
					trial.bribe_accepted = true
					trial.bribe_paid_cp = int(trial.bribe_paid_cp) + offered
					trial.defense_mitigation = SimpleCraftSim._round_n(float(trial.defense_mitigation) + 42.0, 2)
					outcome_note = "Judge %s quietly pocketed %d cp (-42.0 prosecution)." % [String(j.name), offered]
				else:
					succeeded = false
					trial.bribery_charge = true
					trial.prosecution_bonus = SimpleCraftSim._round_n(float(trial.prosecution_bonus) + 22.0, 2)
					var b_add2 := mini(100, CcRng.MAX_SAFE_JSON_INT - int(bounty_by_slot.get(slot, 0)))
					record_crime(slot, {
						deed_kind = "Bribe",
						subtype = "bribe_magistrate",
						faction_id = String(trial.jurisdiction),
						hops = 0,
						confidence = 255,
						traced = true,
						bounty_delta = b_add2,
						tick = int(trial.tick),
					})
					outcome_note = "Judge %s refused bribe and logged bribery charge (+100 cp)." % String(j.name)

		"invoke_faction_patron":
			var st_p := CcRng.as_int(args.get("patron_standing", 0))
			var rk_p := CcRng.as_int(args.get("patron_rank", 0))
			var inf_p := CcRng.as_float(args.get("influence", 0.8))
			var pf_p := CcRng.as_string(args.get("patron_faction", "merchant_guild"))
			if not (bool(st_p.ok) and bool(rk_p.ok) and bool(inf_p.ok) and bool(pf_p.ok)):
				return {ok = false, error = "invalid_patron_args"}
			var standing := int(st_p.value)
			var rank := int(rk_p.value)
			var influence := float(inf_p.value)
			if standing < 0 or standing > 100 or rank < 0 or rank > 5 or influence < 0.0 or influence > 1.0 or String(pf_p.value).strip_edges() == "":
				return {ok = false, error = "patron_args_out_of_range"}
			if standing < 40 or rank < 1:
				succeeded = false
				outcome_note = "Patron %s declined to intervene (standing %d, rank %d too low)." % [String(pf_p.value), standing, rank]
			else:
				var lawful_resist := clampf(1.0 - maxf(0.0, float(int(j.lawful))) * 0.003, 0.70, 1.0)
				var pull := (18.0 + float(rank) * 8.0 + float(standing) * 0.25) * influence * lawful_resist
				trial.defense_mitigation = SimpleCraftSim._round_n(float(trial.defense_mitigation) + pull, 2)
				outcome_note = "Patron %s intervened (-%.1f prosecution weight)." % [String(pf_p.value), pull]

		"demand_ordeal":
			var mg_p := CcRng.as_int(args.get("might", 50))
			var vg_p := CcRng.as_int(args.get("vigor", 50))
			var pi_p := CcRng.as_int(args.get("pious", 20))
			if not (bool(mg_p.ok) and bool(vg_p.ok) and bool(pi_p.ok)):
				return {ok = false, error = "invalid_ordeal_args"}
			if int(mg_p.value) < 0 or int(mg_p.value) > 100 or int(vg_p.value) < 0 or int(vg_p.value) > 100 or int(pi_p.value) < 0 or int(pi_p.value) > 100:
				return {ok = false, error = "ordeal_args_out_of_range"}
			var strength := clampf((float(int(mg_p.value)) * 0.45 + float(int(vg_p.value)) * 0.40 + float(int(pi_p.value)) * 0.15) / 100.0, 0.10, 0.95)
			var roll := CcRng.draw_float01(world_seed, slot + 700, CcRng.STREAM_POL_VERDICT, int(trial.tick), int(trial.trial_id))
			if roll < strength:
				trial.ordeal_result = "won"
				trial.defense_mitigation = SimpleCraftSim._round_n(float(trial.defense_mitigation) + 120.0, 2)
				outcome_note = "Trial by ordeal WON (roll %.2f < %.2f); vindicated!" % [roll, strength]
			else:
				succeeded = false
				trial.ordeal_result = "lost"
				trial.prosecution_bonus = SimpleCraftSim._round_n(float(trial.prosecution_bonus) + 25.0, 2)
				outcome_note = "Trial by ordeal LOST (roll %.2f >= %.2f); conviction hardened." % [roll, strength]

	(trial.actions_taken as Array).append(verb)
	(trial.defense_log as Array).append({
		verb = verb,
		succeeded = succeeded,
		note = outcome_note,
	})
	return {
		ok = true,
		error = "",
		verb = verb,
		succeeded = succeeded,
		bribery_charge = bool(trial.bribery_charge),
		bribe_accepted = bool(trial.bribe_accepted),
		note = outcome_note,
		scores = _compute_case_scores(trial),
	}


## Resolves the active Court Trial into one of 5 deterministic verdicts and applies all state updates.
func resolve_trial(slot: int) -> Dictionary:
	if not active_trials_by_slot.has(slot):
		return {ok = false, error = "no_active_trial"}
	var trial: Dictionary = active_trials_by_slot[slot]
	var scores := _compute_case_scores(trial)
	var eff := float(scores.effective_score)
	var tie_nudge := CcRng.draw_bell(world_seed, slot + int((trial.judge as Dictionary).judge_id), CcRng.STREAM_POL_VERDICT, int(trial.tick), 1.5, int(trial.trial_id))
	var final_score := clampf(eff + tie_nudge, 0.0, 150.0)

	var verdict := "acquitted"
	if String(trial.ordeal_result) == "won":
		verdict = "acquitted"
	elif bool(trial.guilty_plea):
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

	# Apply verdict effects cleanly to bounty, wanted, reputation, coin, gaol, exile
	var fine_due := 0
	var fine_paid := 0
	var gaol_days := 0
	var rep_delta := 0
	var juris := String(trial.jurisdiction)

	# Mark jurisdiction crimes resolved unless exiled_outlaw, then compute remaining cross-jurisdiction bounty
	var juris_bounty_sum := 0
	var rem_bounty := 0
	for c_v: Variant in (crimes_by_slot.get(slot, []) as Array):
		var c: Dictionary = c_v
		if bool(c.get("resolved", false)):
			continue
		if String(c.get("faction_id", "")) == juris:
			if bool(c.get("traced", true)):
				juris_bounty_sum = mini(CcRng.MAX_SAFE_JSON_INT, juris_bounty_sum + int(c.get("bounty_delta", 0)))
			if verdict != "exiled_outlaw":
				c["resolved"] = true
		elif bool(c.get("traced", true)):
			rem_bounty = mini(CcRng.MAX_SAFE_JSON_INT, rem_bounty + int(c.get("bounty_delta", 0)))

	var juris_fine_base := juris_bounty_sum if juris_bounty_sum > 0 else int(bounty_by_slot.get(slot, 0))
	match verdict:
		"acquitted":
			bounty_by_slot[slot] = rem_bounty
			wanted_by_slot[slot] = rem_bounty > 0 or not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
			rep_delta = 5
		"fined":
			fine_due = maxi(25, juris_fine_base + (50 if bool(trial.bribery_charge) else 0))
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
			gaol_days_by_slot[slot] = mini(CcRng.MAX_SAFE_JSON_INT, int(gaol_days_by_slot.get(slot, 0)) + gaol_days)
			bounty_by_slot[slot] = rem_bounty
			wanted_by_slot[slot] = rem_bounty > 0 or not (exiled_factions_by_slot.get(slot, []) as Array).is_empty()
			rep_delta = -25
		"exiled_outlaw":
			bounty_by_slot[slot] = mini(CcRng.MAX_SAFE_JSON_INT, int(bounty_by_slot.get(slot, 0)) + 150)
			wanted_by_slot[slot] = true
			var ex_arr: Array = exiled_factions_by_slot.get(slot, [])
			if not ex_arr.has(juris):
				ex_arr.append(juris)
			exiled_factions_by_slot[slot] = ex_arr
			rep_delta = -45

	reputation_by_slot[slot] = clampi(int(reputation_by_slot.get(slot, 0)) + rep_delta, -100, 100)

	var docket := {
		trial_id = int(trial.trial_id),
		slot = slot,
		jurisdiction = juris,
		tick = int(trial.tick),
		judge_name = String((trial.judge as Dictionary).name),
		judge_traits = {
			honest = int((trial.judge as Dictionary).honest),
			cruel = int((trial.judge as Dictionary).cruel),
			greedy = int((trial.judge as Dictionary).greedy),
			lawful = int((trial.judge as Dictionary).lawful),
		},
		verdict = verdict,
		final_score = SimpleCraftSim._round_n(final_score, 2),
		scores = scores,
		actions_taken = (trial.actions_taken as Array).duplicate(),
		defense_log = (trial.defense_log as Array).duplicate(true),
		bribery_charge = bool(trial.bribery_charge),
		bribe_accepted = bool(trial.bribe_accepted),
		bribe_paid_cp = int(trial.bribe_paid_cp),
		fine_due_cp = fine_due,
		fine_paid_cp = fine_paid,
		gaol_days = gaol_days,
		reputation_delta = rep_delta,
		post_bounty_cp = int(bounty_by_slot[slot]),
		post_wanted = bool(wanted_by_slot[slot]),
		post_reputation = int(reputation_by_slot[slot]),
	}
	if not trial_history_by_slot.has(slot):
		trial_history_by_slot[slot] = []
	(trial_history_by_slot[slot] as Array).append(docket)
	active_trials_by_slot.erase(slot)
	return {ok = true, error = "", docket = docket.duplicate(true)}


# ==============================================================================
# SERIALISATION & HASHING
# ==============================================================================

func slot_hash(slot: int) -> int:
	return CcRng.hash_variant({
		crimes = crimes_by_slot.get(slot, []),
		bounty = int(bounty_by_slot.get(slot, 0)),
		wanted = bool(wanted_by_slot.get(slot, false)),
		reputation = int(reputation_by_slot.get(slot, 0)),
		coin = int(coin_by_slot.get(slot, 0)),
		gaol_days = int(gaol_days_by_slot.get(slot, 0)),
		exiled = exiled_factions_by_slot.get(slot, []),
		active_trial = active_trials_by_slot.get(slot, null),
		history = trial_history_by_slot.get(slot, []),
	})


func _dict_keys_str(m: Dictionary) -> Dictionary:
	var out := {}
	var ks := m.keys()
	ks.sort()
	for k: Variant in ks:
		var v: Variant = m[k]
		if v is Dictionary:
			out[str(k)] = (v as Dictionary).duplicate(true)
		elif v is Array:
			out[str(k)] = (v as Array).duplicate(true)
		else:
			out[str(k)] = v
	return out


func to_dict() -> Dictionary:
	return {
		world_seed_hex = CcRng.to_hex64(world_seed),
		crime_seq = _crime_seq,
		trial_seq = _trial_seq,
		crimes_by_slot = _dict_keys_str(crimes_by_slot),
		bounty_by_slot = _dict_keys_str(bounty_by_slot),
		wanted_by_slot = _dict_keys_str(wanted_by_slot),
		reputation_by_slot = _dict_keys_str(reputation_by_slot),
		coin_by_slot = _dict_keys_str(coin_by_slot),
		gaol_days_by_slot = _dict_keys_str(gaol_days_by_slot),
		exiled_factions_by_slot = _dict_keys_str(exiled_factions_by_slot),
		active_trials_by_slot = _dict_keys_str(active_trials_by_slot),
		trial_history_by_slot = _dict_keys_str(trial_history_by_slot),
	}


func state_hash() -> int:
	return CcRng.hash_variant(to_dict())


static func _validate_crime_dict(c: Dictionary) -> bool:
	var cid_p := CcRng.as_int(c.get("crime_id", 0))
	var dk_p := CcRng.as_string(c.get("deed_kind", ""))
	var fac_p := CcRng.as_string(c.get("faction_id", ""))
	var hops_p := CcRng.as_int(c.get("hops", -1))
	var conf_p := CcRng.as_int(c.get("confidence", -1))
	var bd_p := CcRng.as_int(c.get("bounty_delta", -1))
	var tr_p := CcRng.as_bool(c.get("traced", null))
	var res_p := CcRng.as_bool(c.get("resolved", null))
	var tk_p := CcRng.as_int(c.get("tick", -1))
	if not (bool(cid_p.ok) and bool(dk_p.ok) and bool(fac_p.ok) and bool(hops_p.ok) and bool(conf_p.ok)
			and bool(bd_p.ok) and bool(tr_p.ok) and bool(res_p.ok) and bool(tk_p.ok)):
		return false
	if int(cid_p.value) < 1 or String(dk_p.value).strip_edges() == "" or String(fac_p.value).strip_edges() == "":
		return false
	if int(hops_p.value) < 0 or int(conf_p.value) < 0 or int(conf_p.value) > 255 or int(bd_p.value) < 0 or int(tk_p.value) < 0:
		return false
	var wids_v: Variant = c.get("witness_ids", null)
	if not (wids_v is Array):
		return false
	for wv: Variant in (wids_v as Array):
		var wp := CcRng.as_int(wv)
		if not bool(wp.ok) or int(wp.value) < 0:
			return false
	return true


static func _validate_active_trial_dict(p_data: CcData, expected_slot: int, t: Dictionary) -> bool:
	var tid_p := CcRng.as_int(t.get("trial_id", 0))
	var sl_p := CcRng.as_int(t.get("slot", -1))
	var jur_p := CcRng.as_string(t.get("jurisdiction", ""))
	var am_p := CcRng.as_string(t.get("arrest_mode", ""))
	var tk_p := CcRng.as_int(t.get("tick", -1))
	var bc_p := CcRng.as_float(t.get("base_charge_score", -1.0))
	var bs_p := CcRng.as_int(t.get("bounty_at_start", -1))
	var dm_p := CcRng.as_float(t.get("defense_mitigation", -1.0))
	var pb_p := CcRng.as_float(t.get("prosecution_bonus", -1.0))
	var gp_p := CcRng.as_bool(t.get("guilty_plea", null))
	var br_p := CcRng.as_bool(t.get("bribery_charge", null))
	var ba_p := CcRng.as_bool(t.get("bribe_accepted", null))
	var bp_p := CcRng.as_int(t.get("bribe_paid_cp", -1))
	var or_p := CcRng.as_string(t.get("ordeal_result", null))
	if not (bool(tid_p.ok) and bool(sl_p.ok) and bool(jur_p.ok) and bool(am_p.ok) and bool(tk_p.ok)
			and bool(bc_p.ok) and bool(bs_p.ok) and bool(dm_p.ok) and bool(pb_p.ok) and bool(gp_p.ok)
			and bool(br_p.ok) and bool(ba_p.ok) and bool(bp_p.ok) and bool(or_p.ok)):
		return false
	if int(tid_p.value) < 1 or int(sl_p.value) != expected_slot or String(jur_p.value).strip_edges() == "":
		return false
	if not (String(am_p.value) in ["surrender", "arrested"]) or int(tk_p.value) < 0 or float(bc_p.value) < 0.0 or int(bs_p.value) < 0 or float(dm_p.value) < 0.0 or float(pb_p.value) < 0.0 or int(bp_p.value) < 0:
		return false
	if not bool(_validate_judge(t.get("judge", null), p_data).ok):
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
		var wid_p := CcRng.as_int(wd.get("witness_id", -1))
		var hp_p := CcRng.as_int(wd.get("hops", -1))
		var cf_p := CcRng.as_int(wd.get("confidence", -1))
		var ds_p := CcRng.as_int(wd.get("distortion", -1))
		var cr_p := CcRng.as_float(wd.get("credibility", -1.0))
		var dc_p := CcRng.as_bool(wd.get("discredited", null))
		if not (bool(wid_p.ok) and bool(hp_p.ok) and bool(cf_p.ok) and bool(ds_p.ok) and bool(cr_p.ok) and bool(dc_p.ok)):
			return false
		if int(wid_p.value) < 0 or int(hp_p.value) < 0 or int(cf_p.value) < 0 or int(cf_p.value) > 255 or int(ds_p.value) < 0 or int(ds_p.value) > 255 or float(cr_p.value) < 0.1 or float(cr_p.value) > 1.5:
			return false
	for ev: Variant in (e_v as Array):
		if not (ev is Dictionary):
			return false
		var ed: Dictionary = ev
		var ei_p := CcRng.as_string(ed.get("item_id", ""))
		var ew_p := CcRng.as_float(ed.get("weight", -1.0))
		if not (bool(ei_p.ok) and bool(ew_p.ok)) or String(ei_p.value).strip_edges() == "" or float(ew_p.value) < 0.0 or float(ew_p.value) > 40.0:
			return false
	for av: Variant in (a_v as Array):
		var ap := CcRng.as_string(av)
		if not bool(ap.ok) or not (String(ap.value) in VALID_DEFENSE_VERBS):
			return false
	for dv: Variant in (d_v as Array):
		if not (dv is Dictionary):
			return false
	return true


static func from_dict(p_data: CcData, d: Variant) -> Dictionary:
	if p_data == null or not p_data.loaded:
		return {ok = false, error = "data_not_loaded", sim = null}
	if not (d is Dictionary):
		return {ok = false, error = "trial_not_dict", sim = null}
	var src: Dictionary = d
	if CcRng.has_non_finite(src):
		return {ok = false, error = "non_finite_trial_state", sim = null}
	var seed_r := CcRng.from_hex64(src.get("world_seed_hex", ""))
	if not bool(seed_r.ok):
		return {ok = false, error = "invalid_trial_seed", sim = null}
	var cseq_p := CcRng.as_int(src.get("crime_seq", 0))
	var tseq_p := CcRng.as_int(src.get("trial_seq", 0))
	if not (bool(cseq_p.ok) and bool(tseq_p.ok)) or int(cseq_p.value) < 0 or int(tseq_p.value) < 0:
		return {ok = false, error = "invalid_trial_seqs", sim = null}

	var sim := TrialSim.new(p_data, int(seed_r.value))
	sim._crime_seq = int(cseq_p.value)
	sim._trial_seq = int(tseq_p.value)

	for int_map: Array in [
		["bounty_by_slot", sim.bounty_by_slot, true, false],
		["coin_by_slot", sim.coin_by_slot, true, false],
		["gaol_days_by_slot", sim.gaol_days_by_slot, true, false],
		["reputation_by_slot", sim.reputation_by_slot, false, true],
	]:
		var m_v: Variant = src.get(String(int_map[0]), {})
		if not (m_v is Dictionary):
			return {ok = false, error = "invalid_%s" % String(int_map[0]), sim = null}
		var dst: Dictionary = int_map[1]
		var non_neg := bool(int_map[2])
		var is_rep := bool(int_map[3])
		for k: Variant in (m_v as Dictionary).keys():
			if not CcRng.is_canonical_slot_key(k):
				return {ok = false, error = "negative_slot_%s" % String(int_map[0]), sim = null}
			var vp := CcRng.as_int((m_v as Dictionary)[k])
			if not bool(vp.ok) or (non_neg and int(vp.value) < 0):
				return {ok = false, error = "invalid_value_%s" % String(int_map[0]), sim = null}
			if is_rep and (int(vp.value) < -100 or int(vp.value) > 100):
				return {ok = false, error = "reputation_out_of_range", sim = null}
			dst[String(k).to_int()] = int(vp.value)

	var wm_v: Variant = src.get("wanted_by_slot", {})
	if not (wm_v is Dictionary):
		return {ok = false, error = "invalid_wanted_by_slot", sim = null}
	for k: Variant in (wm_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_wanted", sim = null}
		var bp := CcRng.as_bool((wm_v as Dictionary)[k])
		if not bool(bp.ok):
			return {ok = false, error = "invalid_wanted_bool", sim = null}
		sim.wanted_by_slot[String(k).to_int()] = bool(bp.value)

	var cr_v: Variant = src.get("crimes_by_slot", {})
	if not (cr_v is Dictionary):
		return {ok = false, error = "invalid_crimes_by_slot", sim = null}
	for k: Variant in (cr_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_crimes_by_slot", sim = null}
		var av: Variant = (cr_v as Dictionary)[k]
		if not (av is Array):
			return {ok = false, error = "invalid_array_crimes_by_slot", sim = null}
		for cv: Variant in (av as Array):
			if not (cv is Dictionary) or not _validate_crime_dict(cv as Dictionary):
				return {ok = false, error = "invalid_crime_entry", sim = null}
		sim.crimes_by_slot[String(k).to_int()] = (av as Array).duplicate(true)

	var ex_v: Variant = src.get("exiled_factions_by_slot", {})
	if not (ex_v is Dictionary):
		return {ok = false, error = "invalid_exiled_factions_by_slot", sim = null}
	for k: Variant in (ex_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_exiled_factions_by_slot", sim = null}
		var av: Variant = (ex_v as Dictionary)[k]
		if not (av is Array):
			return {ok = false, error = "invalid_array_exiled_factions_by_slot", sim = null}
		for ev: Variant in (av as Array):
			var sp := CcRng.as_string(ev)
			if not bool(sp.ok) or String(sp.value).strip_edges() == "":
				return {ok = false, error = "invalid_exiled_faction_entry", sim = null}
		sim.exiled_factions_by_slot[String(k).to_int()] = (av as Array).duplicate(true)

	var th_v: Variant = src.get("trial_history_by_slot", {})
	if not (th_v is Dictionary):
		return {ok = false, error = "invalid_trial_history_by_slot", sim = null}
	for k: Variant in (th_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_trial_history_by_slot", sim = null}
		var av: Variant = (th_v as Dictionary)[k]
		if not (av is Array):
			return {ok = false, error = "invalid_array_trial_history_by_slot", sim = null}
		for hv: Variant in (av as Array):
			if not (hv is Dictionary):
				return {ok = false, error = "invalid_trial_history_entry", sim = null}
			var vp := CcRng.as_string((hv as Dictionary).get("verdict", ""))
			if not bool(vp.ok) or not (String(vp.value) in VALID_VERDICTS):
				return {ok = false, error = "invalid_trial_history_verdict", sim = null}
		sim.trial_history_by_slot[String(k).to_int()] = (av as Array).duplicate(true)

	var at_v: Variant = src.get("active_trials_by_slot", {})
	if not (at_v is Dictionary):
		return {ok = false, error = "invalid_active_trials", sim = null}
	for k: Variant in (at_v as Dictionary).keys():
		if not CcRng.is_canonical_slot_key(k):
			return {ok = false, error = "negative_slot_active_trials", sim = null}
		var sl := String(k).to_int()
		var tv: Variant = (at_v as Dictionary)[k]
		if not (tv is Dictionary) or not _validate_active_trial_dict(p_data, sl, tv as Dictionary):
			return {ok = false, error = "invalid_active_trial_dict", sim = null}
		sim.active_trials_by_slot[sl] = (tv as Dictionary).duplicate(true)

	return {ok = true, error = "", sim = sim}
