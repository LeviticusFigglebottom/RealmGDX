class_name DisguiseSim
extends RefCounted
## Integrated Disguise & Identity Recognition System (`game/crime/`, GAPS G-17).
## Strictly MULTIPLAYER_READY: every disguise profile, wanted notoriety profile,
## recognition check counter, and event log is strictly keyed by `player_slot: int` (0..254).
## Uses canonical `RealmRng` (`STREAM_PPL_WITNESS`), `NoticeFeed`, and lossless `$i64` JSON
## (ZERO forked RNG helpers; ZERO `*_hex` keys; ZERO `var_to_bytes`).

const SCHEMA_VERSION := 1
const RECOGNITION_THRESHOLD := 0.55
const VALID_BADGE_KINDS := ["none", "stolen", "forged", "legit"]

var world_seed: int = 20261212
var default_settlement_id: int = 1001
var notice_feed: NoticeFeed = null

var disguise_by_slot: Dictionary = {}        # int -> Dictionary
var wanted_by_slot: Dictionary = {}          # int -> Dictionary
var check_seq_by_slot: Dictionary = {}       # int -> int
var recognition_log_by_slot: Dictionary = {} # int -> Array[Dictionary]


func _init(p_seed: int = 20261212) -> void:
	world_seed = p_seed


func ensure_slot(slot: int) -> bool:
	if not CcData.is_valid_slot(slot):
		return false
	if not disguise_by_slot.has(slot):
		disguise_by_slot[slot] = _empty_disguise()
	if not wanted_by_slot.has(slot):
		wanted_by_slot[slot] = _empty_wanted()
	if not check_seq_by_slot.has(slot):
		check_seq_by_slot[slot] = 0
	if not recognition_log_by_slot.has(slot):
		recognition_log_by_slot[slot] = []
	return true


func unregister_slot(slot: int) -> void:
	disguise_by_slot.erase(slot)
	wanted_by_slot.erase(slot)
	check_seq_by_slot.erase(slot)
	recognition_log_by_slot.erase(slot)


func known_slots() -> Array[int]:
	var seen: Dictionary = {}
	for m: Dictionary in [disguise_by_slot, wanted_by_slot, check_seq_by_slot, recognition_log_by_slot]:
		for k: Variant in m.keys():
			seen[int(k)] = true
	var out: Array[int] = []
	for k: Variant in seen.keys():
		out.append(int(k))
	out.sort()
	return out


static func _empty_disguise() -> Dictionary:
	return {
		"active": false,
		"garb_faction": "none",
		"garb_culture": "hearthfolk",
		"garb_role": "none",
		"hood_mask_cover": 0.0,
		"badge_kind": "none",
		"badge_quality": 0.0,
		"integrity": 0.0,
		"voice_accent_match": 1.0,
		"soot_or_marks": 0.0,
		"blown": false,
	}


static func _empty_wanted() -> Dictionary:
	return {
		"wanted": false,
		"bounty_cp": 0,
		"notoriety": 0.0,
		"contraband_count": 0,
		"eyewitness_ids": [],
	}


func get_disguise(slot: int) -> Dictionary:
	if not disguise_by_slot.has(slot):
		return _empty_disguise()
	return (disguise_by_slot[slot] as Dictionary).duplicate(true)


func get_wanted_profile(slot: int) -> Dictionary:
	if not wanted_by_slot.has(slot):
		return _empty_wanted()
	return (wanted_by_slot[slot] as Dictionary).duplicate(true)


func set_wanted_profile(
	slot: int,
	is_wanted: bool,
	bounty_cp: int,
	notoriety: float = -1.0,
	contraband_count: int = 0,
	eyewitness_ids: Array = [],
	settlement_id: int = -1,
	tick: int = 0
) -> Dictionary:
	if not CcData.is_valid_slot(slot) or bounty_cp < 0 or contraband_count < 0 or tick < 0:
		return {"ok": false, "error": "invalid_wanted_params"}
	if not is_finite(notoriety):
		return {"ok": false, "error": "non_finite_notoriety"}
	if notoriety != -1.0 and (notoriety < 0.0 or notoriety > 1.0):
		return {"ok": false, "error": "invalid_notoriety"}
	var clean_ew: Array[int] = []
	for wid_v: Variant in eyewitness_ids:
		var wp := CcData.as_int(wid_v)
		if not bool(wp["ok"]) or int(wp["value"]) < 0:
			return {"ok": false, "error": "invalid_eyewitness_id"}
		if not clean_ew.has(int(wp["value"])):
			clean_ew.append(int(wp["value"]))
	clean_ew.sort()
	ensure_slot(slot)
	var prev: Dictionary = wanted_by_slot[slot]
	var was_wanted := bool(prev.get("wanted", false))
	var prev_bounty := int(prev.get("bounty_cp", 0))
	var eff_notoriety := clampf(float(bounty_cp) / 300.0, 0.0, 1.0) if notoriety == -1.0 else notoriety
	wanted_by_slot[slot] = {
		"wanted": is_wanted,
		"bounty_cp": bounty_cp,
		"notoriety": CcData.round_n(eff_notoriety, 4),
		"contraband_count": contraband_count,
		"eyewitness_ids": clean_ew,
	}
	if notice_feed != null and notice_feed.has_slot(slot) and is_wanted and bounty_cp > 0 and (not was_wanted or bounty_cp > prev_bounty):
		var sid := default_settlement_id if settlement_id < 0 else settlement_id
		notice_feed.push_event(slot, "event.BountyPosted", {
			"settlement_id": sid,
			"tick": tick,
			"event_id": bounty_cp,
			"importance": 0.72,
			"player_caused": true,
			"text": "Wanted poster posted: %d cp bounty on your head." % bounty_cp,
		})
	return {"ok": true, "error": "", "profile": get_wanted_profile(slot)}


func equip_disguise(slot: int, spec: Dictionary) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not (spec is Dictionary) or spec.is_empty():
		return {"ok": false, "error": "invalid_disguise_spec"}
	if CcData.has_non_finite(spec):
		return {"ok": false, "error": "non_finite_disguise_spec"}

	var gf_p := CcData.as_string(spec.get("garb_faction", "town_watch"))
	var gc_p := CcData.as_string(spec.get("garb_culture", "hearthfolk"))
	var gr_p := CcData.as_string(spec.get("garb_role", "guard"))
	var hm_p := CcData.as_float(spec.get("hood_mask_cover", 0.5))
	var bk_p := CcData.as_string(spec.get("badge_kind", "none"))
	var bq_p := CcData.as_float(spec.get("badge_quality", 0.0))
	var in_p := CcData.as_float(spec.get("integrity", 1.0))
	var va_p := CcData.as_float(spec.get("voice_accent_match", 0.9))
	var sm_p := CcData.as_float(spec.get("soot_or_marks", 0.0))

	if not (bool(gf_p["ok"]) and bool(gc_p["ok"]) and bool(gr_p["ok"]) and bool(hm_p["ok"])
			and bool(bk_p["ok"]) and bool(bq_p["ok"]) and bool(in_p["ok"]) and bool(va_p["ok"]) and bool(sm_p["ok"])):
		return {"ok": false, "error": "invalid_disguise_field_types"}
	if String(gf_p["value"]).strip_edges() == "" or String(gc_p["value"]).strip_edges() == "" or String(gr_p["value"]).strip_edges() == "":
		return {"ok": false, "error": "empty_disguise_garb_field"}
	if not (String(bk_p["value"]) in VALID_BADGE_KINDS):
		return {"ok": false, "error": "invalid_badge_kind:%s" % String(bk_p["value"])}
	if float(in_p["value"]) < 0.0 or float(in_p["value"]) > 1.0 or float(hm_p["value"]) < 0.0 or float(hm_p["value"]) > 1.0:
		return {"ok": false, "error": "disguise_ratio_out_of_range"}
	if float(bq_p["value"]) < 0.0 or float(bq_p["value"]) > 1.0 or float(va_p["value"]) < 0.0 or float(va_p["value"]) > 1.0 or float(sm_p["value"]) < 0.0 or float(sm_p["value"]) > 1.0:
		return {"ok": false, "error": "disguise_param_out_of_range"}

	ensure_slot(slot)
	disguise_by_slot[slot] = {
		"active": true,
		"garb_faction": String(gf_p["value"]),
		"garb_culture": String(gc_p["value"]),
		"garb_role": String(gr_p["value"]),
		"hood_mask_cover": CcData.round_n(float(hm_p["value"]), 4),
		"badge_kind": String(bk_p["value"]),
		"badge_quality": CcData.round_n(float(bq_p["value"]), 4),
		"integrity": CcData.round_n(float(in_p["value"]), 4),
		"voice_accent_match": CcData.round_n(float(va_p["value"]), 4),
		"soot_or_marks": CcData.round_n(float(sm_p["value"]), 4),
		"blown": false,
	}
	return {"ok": true, "error": "", "disguise": get_disguise(slot)}


func clear_disguise(slot: int) -> Dictionary:
	if not CcData.is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if not disguise_by_slot.has(slot):
		return {"ok": false, "error": "unknown_slot"}
	disguise_by_slot[slot] = _empty_disguise()
	return {"ok": true, "error": ""}


## Valley law (cloud X B2): someone close enough to know the face behind it saw the deed; the disguise is blown
## (seen through) and no longer hides the wearer until it is put on again.
func mark_blown(slot: int) -> bool:
	if not disguise_by_slot.has(slot) or not bool((disguise_by_slot[slot] as Dictionary).get("active", false)):
		return false
	(disguise_by_slot[slot] as Dictionary)["blown"] = true
	return true


func damage_disguise(slot: int, amount: float) -> Dictionary:
	if not CcData.is_valid_slot(slot) or not is_finite(amount) or amount <= 0.0 or amount > 1.0:
		return {"ok": false, "error": "invalid_damage_amount"}
	if not disguise_by_slot.has(slot):
		return {"ok": false, "error": "no_active_disguise"}
	var d: Dictionary = disguise_by_slot[slot]
	if not bool(d["active"]):
		return {"ok": false, "error": "no_active_disguise"}
	d["integrity"] = CcData.round_n(clampf(float(d["integrity"]) - amount, 0.0, 1.0), 4)
	return {"ok": true, "error": "", "integrity": float(d["integrity"]), "disguise": d.duplicate(true)}


## Performs a deterministic NPC recognition check on `slot`.
## Updates `disguise.blown = true` and restores `wanted = true` whenever the disguise is pierced.
func evaluate_recognition(slot: int, observer: Dictionary, tick: int = 0) -> Dictionary:
	if not CcData.is_valid_slot(slot) or tick < 0 or not (observer is Dictionary) or observer.is_empty():
		return {"ok": false, "error": "invalid_recognition_params"}
	if CcData.has_non_finite(observer):
		return {"ok": false, "error": "non_finite_observer"}

	var nid_p := CcData.as_int(observer.get("npc_id", 1))
	var role_p := CcData.as_string(observer.get("role", "guard"))
	var fac_p := CcData.as_string(observer.get("faction", "town_watch"))
	var rk_p := CcData.as_int(observer.get("rank", 1))
	var dist_p := CcData.as_float(observer.get("distance_m", 6.0))
	var fam_p := CcData.as_float(observer.get("familiarity", 0.0))
	var ew_p := CcData.as_bool(observer.get("is_eyewitness", false))
	var spk_p := CcData.as_bool(observer.get("spoke_to_npc", false))
	var lit_p := CcData.as_float(observer.get("light_level", 0.8))
	var sid_p := CcData.as_int(observer.get("settlement_id", default_settlement_id))

	if not (bool(nid_p["ok"]) and bool(role_p["ok"]) and bool(fac_p["ok"]) and bool(rk_p["ok"])
			and bool(dist_p["ok"]) and bool(fam_p["ok"]) and bool(ew_p["ok"]) and bool(spk_p["ok"])
			and bool(lit_p["ok"]) and bool(sid_p["ok"])):
		return {"ok": false, "error": "invalid_observer_field_types"}
	if String(role_p["value"]).strip_edges() == "" or String(fac_p["value"]).strip_edges() == "":
		return {"ok": false, "error": "empty_observer_role_or_faction"}
	if int(nid_p["value"]) < 0 or int(rk_p["value"]) < 0 or int(rk_p["value"]) > 5 or float(dist_p["value"]) < 0.0 or float(dist_p["value"]) > 10000.0 or float(fam_p["value"]) < 0.0 or float(fam_p["value"]) > 1.0 or float(lit_p["value"]) < 0.0 or float(lit_p["value"]) > 1.0 or int(sid_p["value"]) < 0:
		return {"ok": false, "error": "observer_values_out_of_range"}

	ensure_slot(slot)

	var npc_id := int(nid_p["value"])
	var obs_role := String(role_p["value"])
	var obs_faction := String(fac_p["value"])
	var obs_rank := clampi(int(rk_p["value"]), 0, 5)
	var dist_m := float(dist_p["value"])
	var familiarity := float(fam_p["value"])
	var spoke := bool(spk_p["value"])
	var light := float(lit_p["value"])
	var setl_id := int(sid_p["value"])

	var d: Dictionary = disguise_by_slot[slot]
	var wp: Dictionary = wanted_by_slot[slot]
	var is_eyewitness := bool(ew_p["value"]) or (wp["eyewitness_ids"] as Array).has(npc_id)
	var notoriety := float(wp["notoriety"])
	var contraband := int(wp["contraband_count"])
	var has_cover := bool(d["active"]) and not bool(d["blown"])

	var seq := int(check_seq_by_slot.get(slot, 0)) + 1
	check_seq_by_slot[slot] = seq
	var entity_mix := npc_id ^ (slot * 31)
	var jitter := RealmRng.draw_bell(world_seed, entity_mix, RealmRng.STREAM_PPL_WITNESS, tick, 0.015, seq)

	var score := 0.0
	var concealment := 0.0
	var reason := "passed_unnoticed"
	var blown_now := false

	if not has_cover:
		var dist_falloff := maxf(0.0, dist_m - 6.0) * 0.022
		var base := 0.56 if (bool(wp["wanted"]) or int(wp["bounty_cp"]) > 0) else 0.15
		score = base + notoriety * 0.32 + (0.24 if is_eyewitness else 0.0) + familiarity * 0.22 + float(obs_rank) * 0.06 - dist_falloff
		score = clampf(score * (0.55 + 0.45 * light) + jitter, 0.0, 1.0)
		reason = "no_disguise" if not bool(d["active"]) else "disguise_already_blown"
	else:
		var integrity := float(d["integrity"])
		var hood := float(d["hood_mask_cover"])
		var garb_role := String(d["garb_role"])
		var garb_faction := String(d["garb_faction"])
		var badge_kind := String(d["badge_kind"])
		var badge_q := float(d["badge_quality"])
		var voice_match := float(d["voice_accent_match"])
		var marks := float(d["soot_or_marks"])

		var garb_fit := 0.24 if garb_role != "none" else 0.0
		if garb_faction == obs_faction and garb_faction != "none":
			garb_fit += 0.10
		var badge_bonus := 0.0
		var badge_suspicion := 0.0
		if badge_kind == "legit" or badge_kind == "stolen":
			badge_bonus = 0.14 * badge_q
		elif badge_kind == "forged":
			if obs_faction == garb_faction and obs_rank >= 2 and badge_q < 0.65:
				badge_suspicion = (0.75 - badge_q) * 0.45
			else:
				badge_bonus = 0.10 * badge_q
		concealment = clampf(integrity * (0.34 + hood * 0.30 + garb_fit + badge_bonus), 0.0, 1.0)

		var prox := clampf(1.0 - (dist_m / 18.0), 0.12, 1.0)
		var acuity := 0.12 + float(obs_rank) * 0.08
		var ew_pierce := (0.52 if is_eyewitness else 0.0) + familiarity * 0.38
		var tear_pen := (1.0 - integrity) * 0.72
		var contra_pen := minf(float(contraband) * 0.15, 0.38) + notoriety * 0.14 + marks * 0.18
		var voice_pen := ((1.0 - voice_match) * 0.28) if spoke else 0.0
		var close_inspect := 0.16 if (dist_m <= 3.0 and (is_eyewitness or familiarity >= 0.55 or integrity < 0.45 or badge_suspicion > 0.0)) else 0.0

		var raw_pierce := (acuity + ew_pierce + tear_pen + contra_pen + voice_pen + badge_suspicion) * (0.45 + 0.55 * prox)
		score = clampf(raw_pierce - concealment * 0.42 + 0.18 + close_inspect + jitter, 0.04, 1.0)

		if score >= RECOGNITION_THRESHOLD:
			blown_now = true
			d["blown"] = true
			if int(wp["bounty_cp"]) > 0:
				wp["wanted"] = true
			if is_eyewitness or familiarity >= 0.55:
				reason = "eyewitness_pierced"
			elif integrity < 0.45:
				reason = "torn_disguise"
			elif badge_suspicion > 0.0:
				reason = "forged_badge_caught"
			elif voice_pen >= 0.14:
				reason = "voice_tell"
			elif contraband > 0:
				reason = "contraband_exposed"
			else:
				reason = "guard_scrutiny_pierced"
		else:
			reason = "disguise_held"

	var recognized := score >= RECOGNITION_THRESHOLD
	if recognized and int(wp["bounty_cp"]) > 0:
		wp["wanted"] = true

	var entry := {
		"seq": seq,
		"tick": tick,
		"npc_id": npc_id,
		"observer_role": obs_role,
		"observer_rank": obs_rank,
		"distance_m": CcData.round_n(dist_m, 2),
		"is_eyewitness": is_eyewitness,
		"familiarity": CcData.round_n(familiarity, 2),
		"disguise_active": bool(d["active"]),
		"disguise_integrity": float(d["integrity"]),
		"concealment": CcData.round_n(concealment, 4),
		"recognition_score": CcData.round_n(score, 4),
		"threshold": RECOGNITION_THRESHOLD,
		"recognized": recognized,
		"disguise_blown": bool(d["blown"]),
		"blown_on_this_check": blown_now,
		"wanted_active": bool(wp["wanted"]),
		"reason": reason,
	}
	(recognition_log_by_slot[slot] as Array).append(entry)

	if blown_now and notice_feed != null and notice_feed.has_slot(slot):
		notice_feed.push_deed(slot, "deed.Accuse", {
			"acted_on": true,
			"witnessed": true,
			"is_actor": false,
			"settlement_id": setl_id,
			"tick": tick,
			"event_id": seq,
			"importance": 0.88,
			"player_caused": true,
			"text": "Your disguise was blown by a %s (%s)!" % [obs_role, reason],
		})

	return {"ok": true, "error": "", "check": entry.duplicate(true)}


# ==============================================================================
# SERIALISATION (SHARED SECTION 255 + PER-SLOT SECTIONS) & SHA-256 HASHING
# ==============================================================================

func to_shared_save_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"default_settlement_id": default_settlement_id,
	}


func from_shared_save_dict(d: Variant, reset_slots: bool = true) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "disguise_shared_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_disguise_shared"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_disguise_schema_version"}
	var seed_p := CcData.as_int(src.get("world_seed", null))
	var sid_p := CcData.as_int(src.get("default_settlement_id", 1001))
	if not (bool(seed_p["ok"]) and bool(sid_p["ok"])) or int(sid_p["value"]) < 0:
		return {"ok": false, "error": "invalid_disguise_shared_fields"}
	world_seed = int(seed_p["value"])
	default_settlement_id = int(sid_p["value"])
	if reset_slots:
		disguise_by_slot.clear()
		wanted_by_slot.clear()
		check_seq_by_slot.clear()
		recognition_log_by_slot.clear()
	return {"ok": true, "error": ""}


func to_slot_save_dict(slot: int) -> Dictionary:
	if not CcData.is_valid_slot(slot):
		return {}
	return {
		"schema_version": SCHEMA_VERSION,
		"disguise": get_disguise(slot),
		"wanted": get_wanted_profile(slot),
		"check_seq": int(check_seq_by_slot.get(slot, 0)),
		"recognition_log": (recognition_log_by_slot.get(slot, []) as Array).duplicate(true),
	}


static func _validate_disguise_dict(vd: Dictionary) -> bool:
	var act_p := CcData.as_bool(vd.get("active", null))
	var blw_p := CcData.as_bool(vd.get("blown", null))
	var gf_p := CcData.as_string(vd.get("garb_faction", ""))
	var gc_p := CcData.as_string(vd.get("garb_culture", ""))
	var gr_p := CcData.as_string(vd.get("garb_role", ""))
	var bk_p := CcData.as_string(vd.get("badge_kind", ""))
	var hm_p := CcData.as_float(vd.get("hood_mask_cover", -1.0))
	var bq_p := CcData.as_float(vd.get("badge_quality", -1.0))
	var in_p := CcData.as_float(vd.get("integrity", -1.0))
	var va_p := CcData.as_float(vd.get("voice_accent_match", -1.0))
	var sm_p := CcData.as_float(vd.get("soot_or_marks", -1.0))
	if not (bool(act_p["ok"]) and bool(blw_p["ok"]) and bool(gf_p["ok"]) and bool(gc_p["ok"]) and bool(gr_p["ok"])
			and bool(bk_p["ok"]) and bool(hm_p["ok"]) and bool(bq_p["ok"]) and bool(in_p["ok"]) and bool(va_p["ok"]) and bool(sm_p["ok"])):
		return false
	if String(gf_p["value"]).strip_edges() == "" or String(gc_p["value"]).strip_edges() == "" or String(gr_p["value"]).strip_edges() == "":
		return false
	if not (String(bk_p["value"]) in VALID_BADGE_KINDS):
		return false
	for fv: float in [float(hm_p["value"]), float(bq_p["value"]), float(in_p["value"]), float(va_p["value"]), float(sm_p["value"])]:
		if fv < 0.0 or fv > 1.0:
			return false
	return true


static func _validate_wanted_dict(vd: Dictionary) -> bool:
	var wt_p := CcData.as_bool(vd.get("wanted", null))
	var bp_p := CcData.as_int(vd.get("bounty_cp", -1))
	var nt_p := CcData.as_float(vd.get("notoriety", -1.0))
	var cb_p := CcData.as_int(vd.get("contraband_count", -1))
	if not (bool(wt_p["ok"]) and bool(bp_p["ok"]) and bool(nt_p["ok"]) and bool(cb_p["ok"])):
		return false
	if int(bp_p["value"]) < 0 or float(nt_p["value"]) < 0.0 or float(nt_p["value"]) > 1.0 or int(cb_p["value"]) < 0:
		return false
	var ew_v: Variant = vd.get("eyewitness_ids", null)
	if not (ew_v is Array):
		return false
	for wv: Variant in (ew_v as Array):
		var wp := CcData.as_int(wv)
		if not bool(wp["ok"]) or int(wp["value"]) < 0:
			return false
	return true


func from_slot_save_dict(slot: int, d: Variant) -> Dictionary:
	if not CcData.is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot:%d" % slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "disguise_slot_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_disguise_slot"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_disguise_slot_schema_version"}

	var dg_v: Variant = src.get("disguise", null)
	var wt_v: Variant = src.get("wanted", null)
	var sq_p := CcData.as_int(src.get("check_seq", -1))
	var lg_v: Variant = src.get("recognition_log", null)
	if not (dg_v is Dictionary) or not _validate_disguise_dict(dg_v as Dictionary):
		return {"ok": false, "error": "invalid_disguise_entry"}
	if not (wt_v is Dictionary) or not _validate_wanted_dict(wt_v as Dictionary):
		return {"ok": false, "error": "invalid_wanted_entry"}
	if not bool(sq_p["ok"]) or int(sq_p["value"]) < 0:
		return {"ok": false, "error": "invalid_check_seq_val"}
	if not (lg_v is Array):
		return {"ok": false, "error": "invalid_recog_log_array"}
	for lv: Variant in (lg_v as Array):
		if not (lv is Dictionary):
			return {"ok": false, "error": "invalid_recog_log_entry"}

	disguise_by_slot[slot] = (dg_v as Dictionary).duplicate(true)
	wanted_by_slot[slot] = (wt_v as Dictionary).duplicate(true)
	check_seq_by_slot[slot] = int(sq_p["value"])
	recognition_log_by_slot[slot] = (lg_v as Array).duplicate(true)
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
	if not (d is Dictionary):
		return {"ok": false, "error": "disguise_not_dict"}
	var src: Dictionary = d
	if CcData.has_non_finite(src):
		return {"ok": false, "error": "non_finite_disguise_state"}
	var sv_p := CcData.as_int(src.get("schema_version", -1))
	if not bool(sv_p["ok"]) or int(sv_p["value"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_disguise_schema_version"}
	var slots_v: Variant = src.get("slots", null)
	if not (slots_v is Dictionary):
		return {"ok": false, "error": "invalid_disguise_slots"}

	var staged := DisguiseSim.new(world_seed)
	var sr := staged.from_shared_save_dict(src.get("shared", null), true)
	if not bool(sr["ok"]):
		return sr
	var skeys: Array[int] = []
	for k: Variant in (slots_v as Dictionary).keys():
		if not CcData.is_canonical_slot_key(k):
			return {"ok": false, "error": "invalid_disguise_slot_key"}
		skeys.append(String(k).to_int())
	skeys.sort()
	for s: int in skeys:
		var lr := staged.from_slot_save_dict(s, (slots_v as Dictionary)[str(s)])
		if not bool(lr["ok"]):
			return lr

	world_seed = staged.world_seed
	default_settlement_id = staged.default_settlement_id
	disguise_by_slot = staged.disguise_by_slot
	wanted_by_slot = staged.wanted_by_slot
	check_seq_by_slot = staged.check_seq_by_slot
	recognition_log_by_slot = staged.recognition_log_by_slot
	return {"ok": true, "error": ""}


static func load_save_dict(d: Variant) -> Dictionary:
	var sim := DisguiseSim.new(0)
	var res := sim.from_save_dict(d)
	if not bool(res["ok"]):
		return {"ok": false, "error": String(res["error"]), "sim": null}
	return {"ok": true, "error": "", "sim": sim}
