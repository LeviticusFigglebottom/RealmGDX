class_name M7WeaponSkills
extends RefCounted
## Use-Based Skills & Perks Engine for All 6 Canonical Weapon Families.
## Reads canonical combat definitions directly from:
##   - data/combat/families.json
##   - data/combat/weapons.json
##   - data/combat/perks.json
##   - data/themes/fantasy/combat/styles.json
##   - data/config/schema.json (player.skill_rate, player.perk_pace)
## Strictly player_slot-keyed (MULTIPLAYER_READY.md): zero player singletons, zero global RNG.

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/progression_rng.gd")

const FORMAT_TAG := "realm-m7-weapon-skills"
const FORMAT_VERSION := 1

## Exact 6 canonical weapon skill families (SIM_CONTRACT §14.2 indices 0..5).
const CANONICAL_FAMILIES: Array[String] = [
	"blade",
	"short",
	"heavy",
	"polearm",
	"ranged",
	"unarmed",
]

## Sub-family skill fallback mappings from SIM_CONTRACT §14.2 & COMBAT.md §2.
const SUBFAMILY_TO_SKILL: Dictionary = {
	"blunt": "heavy",
	"thrown": "ranged",
}

const MAX_SKILL_LEVEL := 100
const BASE_PERK_MILESTONES: Array[int] = [25, 50, 75, 100]

## Anti-cheese limits for training dummies / zero-risk targets.
const DUMMY_MAX_LEVEL := 15
const DUMMY_XP_CAP := 180
const SPARRING_MAX_LEVEL := 35

## Canonical live combat action base XP values.
const ACTION_BASE_XP: Dictionary = {
	"light_hit": 18,
	"heavy_hit": 30,
	"thrust_hit": 22,
	"parry": 34,
	"riposte": 44,
	"stagger": 36,
	"guard_break": 40,
	"backstab": 45,
	"brace_stop": 42,
	"range_shot": 26,
	"headshot": 46,
	"shove_hazard": 38,
	"grapple": 32,
	"kill": 60,
}

const TARGET_RISK_MULT: Dictionary = {
	"live_foe": 1.0,
	"elite_foe": 1.35,
	"boss_foe": 1.75,
	"sparring_partner": 0.45,
	"training_dummy": 0.0,
	"zero_risk": 0.0,
}

## Mechanical combat modifiers granted by each canonical perk (in addition to verb unlock).
const PERK_COMBAT_MODS: Dictionary = {
	"blade_25": {"stamina_discount": 0.05, "reach_add_m": 0.12, "riposte_window_add_s": 0.05},
	"blade_50": {"riposte_window_add_s": 0.25, "poise_break_add": 0.10},
	"blade_75": {"armour_pierce_add": 0.35, "stamina_discount": 0.04},
	"blade_100": {"riposte_window_add_s": 0.30, "armour_pierce_add": 0.15, "ignores_shield_riposte": true},
	"short_25": {"draw_speed_add": 0.20, "stamina_discount": 0.06},
	"short_50": {"poise_break_add": 0.15, "stamina_discount": 0.04},
	"short_75": {"armour_pierce_add": 0.20, "reach_add_m": 0.10},
	"short_100": {"armour_pierce_add": 0.25, "draw_speed_add": 0.15},
	"heavy_25": {"stamina_discount": 0.06, "poise_break_add": 0.15},
	"heavy_50": {"poise_break_add": 0.35, "armour_pierce_add": 0.10},
	"heavy_75": {"reach_add_m": 0.20, "poise_break_add": 0.20},
	"heavy_100": {"poise_break_add": 0.30, "armour_pierce_add": 0.15, "stamina_discount": 0.05},
	"polearm_25": {"reach_add_m": 0.25, "stamina_discount": 0.04},
	"polearm_50": {"poise_break_add": 0.25, "riposte_window_add_s": 0.10},
	"polearm_75": {"reach_add_m": 0.30, "draw_speed_add": 0.12},
	"polearm_100": {"armour_pierce_add": 0.25, "reach_add_m": 0.15, "poise_break_add": 0.20},
	"ranged_25": {"draw_speed_add": 0.18, "stamina_discount": 0.08},
	"ranged_50": {"poise_break_add": 0.20, "armour_pierce_add": 0.10},
	"ranged_75": {"armour_pierce_add": 0.15, "draw_speed_add": 0.15},
	"ranged_100": {"draw_speed_add": 0.25, "armour_pierce_add": 0.20},
	"unarmed_25": {"stamina_discount": 0.08, "poise_break_add": 0.15},
	"unarmed_50": {"riposte_window_add_s": 0.20, "poise_break_add": 0.20},
	"unarmed_75": {"riposte_window_add_s": 0.25, "armour_pierce_add": 0.10},
	"unarmed_100": {"poise_break_add": 0.45, "reach_add_m": 0.15, "stamina_discount": 0.06},
}

var skill_rate: float = 1.0
var perk_pace: float = 1.0

var families_data: Dictionary = {}       # family_id -> Dictionary from families.json
var weapons_by_id: Dictionary = {}       # weapon_id -> Dictionary from weapons.json (+ skill_family)
var weapons_by_family: Dictionary = {}   # canonical skill_family -> Array[String] weapon IDs
var perks_by_id: Dictionary = {}         # perk_id -> Dictionary from perks.json (+ display_name)
var perks_by_family: Dictionary = {}     # canonical skill_family -> Array[Dictionary] ordered by milestone
var _data_loaded: bool = false

## Strictly per-slot skill state: int player_slot -> Dictionary
var _slots: Dictionary = {}


func _init() -> void:
	load_data()


func load_data() -> Dictionary:
	families_data.clear()
	weapons_by_id.clear()
	weapons_by_family.clear()
	perks_by_id.clear()
	perks_by_family.clear()
	for fam: String in CANONICAL_FAMILIES:
		weapons_by_family[fam] = []
		perks_by_family[fam] = []

	var fam_raw: Variant = _DataRoot.load_json("combat/families.json")
	var wpn_raw: Variant = _DataRoot.load_json("combat/weapons.json")
	var prk_raw: Variant = _DataRoot.load_json("combat/perks.json")
	var sty_raw: Variant = _DataRoot.load_json("themes/fantasy/combat/styles.json")
	var sch_raw: Variant = _DataRoot.load_json("config/schema.json")

	if not (fam_raw is Dictionary) or not (wpn_raw is Dictionary) or not (prk_raw is Dictionary):
		_data_loaded = false
		return {"ok": false, "error": "failed to load combat JSON files from data/combat/"}

	# Read schema defaults for player.skill_rate and player.perk_pace
	if sch_raw is Dictionary and (sch_raw as Dictionary).get("knobs") is Array:
		for kb_v: Variant in (sch_raw as Dictionary)["knobs"]:
			if kb_v is Dictionary:
				var kb: Dictionary = kb_v
				var kkey := String(kb.get("key", ""))
				if kkey == "player.skill_rate" and _Rng.is_valid_finite_number(kb.get("default")):
					skill_rate = clampf(float(kb["default"]), 0.25, 4.0)
				elif kkey == "player.perk_pace" and _Rng.is_valid_finite_number(kb.get("default")):
					perk_pace = clampf(float(kb["default"]), 0.5, 2.0)

	var perk_names: Dictionary = {}
	if sty_raw is Dictionary and (sty_raw as Dictionary).get("perks") is Dictionary:
		perk_names = (sty_raw as Dictionary)["perks"]

	for f_v: Variant in (fam_raw as Dictionary).get("families", []):
		if not (f_v is Dictionary):
			continue
		var fd: Dictionary = f_v
		var fid := String(fd.get("id", ""))
		if fid.is_empty():
			continue
		families_data[fid] = fd.duplicate(true)

	# Index melee, ranged, and thrown weapons from data/combat/weapons.json
	var wpn_dict: Dictionary = wpn_raw
	for m_v: Variant in wpn_dict.get("melee", []):
		if not (m_v is Dictionary):
			continue
		var wd: Dictionary = (m_v as Dictionary).duplicate(true)
		var wid := String(wd.get("id", ""))
		var raw_fam := String(wd.get("family", ""))
		var skill_fam := resolve_skill_family(raw_fam)
		if wid.is_empty() or skill_fam.is_empty():
			continue
		wd["raw_family"] = raw_fam
		wd["skill_family"] = skill_fam
		wd["category"] = "melee"
		weapons_by_id[wid] = wd
		(weapons_by_family[skill_fam] as Array).append(wid)

	for r_v: Variant in wpn_dict.get("ranged", []):
		if not (r_v is Dictionary):
			continue
		var wd: Dictionary = (r_v as Dictionary).duplicate(true)
		var wid := String(wd.get("id", ""))
		if wid.is_empty():
			continue
		wd["raw_family"] = "ranged"
		wd["skill_family"] = "ranged"
		wd["category"] = "ranged"
		wd["reach_m"] = float(wd.get("range_eff_m", 40.0))
		wd["ap"] = float(wd.get("ap", 0.10))
		wd["poise"] = float(wd.get("poise", 0.9))
		wd["stamina"] = 1.0
		wd["parry"] = 0.0
		weapons_by_id[wid] = wd
		(weapons_by_family["ranged"] as Array).append(wid)

	for t_v: Variant in wpn_dict.get("thrown", []):
		if not (t_v is Dictionary):
			continue
		var wd: Dictionary = (t_v as Dictionary).duplicate(true)
		var wid := String(wd.get("id", ""))
		if wid.is_empty():
			continue
		wd["raw_family"] = "thrown"
		wd["skill_family"] = "ranged"
		wd["category"] = "thrown"
		wd["reach_m"] = 14.0
		wd["poise"] = 1.0
		wd["stamina"] = 0.9
		wd["parry"] = 0.0
		weapons_by_id[wid] = wd
		(weapons_by_family["ranged"] as Array).append(wid)

	for fam: String in CANONICAL_FAMILIES:
		(weapons_by_family[fam] as Array).sort()

	# Index canonical perks from data/combat/perks.json
	for p_v: Variant in (prk_raw as Dictionary).get("perks", []):
		if not (p_v is Dictionary):
			continue
		var pd: Dictionary = (p_v as Dictionary).duplicate(true)
		var pid := String(pd.get("id", ""))
		var pfam := String(pd.get("family", ""))
		if pid.is_empty() or not CANONICAL_FAMILIES.has(pfam):
			continue
		pd["display_name"] = String(perk_names.get(pid, pid))
		pd["base_threshold"] = int(pd.get("at", 25))
		pd["mods"] = (PERK_COMBAT_MODS.get(pid, {}) as Dictionary).duplicate(true)
		perks_by_id[pid] = pd
		(perks_by_family[pfam] as Array).append(pd)

	for fam: String in CANONICAL_FAMILIES:
		var arr: Array = perks_by_family[fam]
		arr.sort_custom(func(a: Variant, b: Variant) -> bool:
			return int((a as Dictionary)["base_threshold"]) < int((b as Dictionary)["base_threshold"])
		)

	_data_loaded = true
	return {
		"ok": true,
		"canonical_families": CANONICAL_FAMILIES.size(),
		"raw_families": families_data.size(),
		"weapons_loaded": weapons_by_id.size(),
		"perks_loaded": perks_by_id.size(),
	}


func configure(opts: Dictionary) -> Dictionary:
	var new_sr := skill_rate
	var new_pp := perk_pace
	if opts.has("skill_rate"):
		var v: Variant = opts["skill_rate"]
		if not _Rng.is_valid_finite_number(v):
			return {"ok": false, "error": "skill_rate must be a finite number"}
		var fv := float(v)
		if fv < 0.25 or fv > 4.0:
			return {"ok": false, "error": "skill_rate out of range [0.25, 4.0]"}
		new_sr = fv
	if opts.has("perk_pace"):
		var v: Variant = opts["perk_pace"]
		if not _Rng.is_valid_finite_number(v):
			return {"ok": false, "error": "perk_pace must be a finite number"}
		var fv := float(v)
		if fv < 0.5 or fv > 2.0:
			return {"ok": false, "error": "perk_pace out of range [0.5, 2.0]"}
		new_pp = fv
	skill_rate = new_sr
	perk_pace = new_pp
	# Re-evaluate perk unlocks for active slots without losing earned levels
	for slot_key: Variant in _slots.keys():
		var sdata: Dictionary = _slots[slot_key]
		for fam: String in CANONICAL_FAMILIES:
			_sync_family_perks(sdata["skills"][fam] as Dictionary, fam)
	return {"ok": true, "skill_rate": skill_rate, "perk_pace": perk_pace}


func resolve_skill_family(weapon_or_family: String) -> String:
	if CANONICAL_FAMILIES.has(weapon_or_family):
		return weapon_or_family
	if SUBFAMILY_TO_SKILL.has(weapon_or_family):
		return String(SUBFAMILY_TO_SKILL[weapon_or_family])
	if weapons_by_id.has(weapon_or_family):
		return String((weapons_by_id[weapon_or_family] as Dictionary).get("skill_family", ""))
	return ""


func milestone_threshold(base_at: int) -> int:
	return clampi(int(round(float(base_at) * perk_pace)), 10, MAX_SKILL_LEVEL)


static func xp_for_level_step(level: int) -> int:
	if level < 0:
		return 20
	if level >= MAX_SKILL_LEVEL:
		return 0
	return 20 + level * 2


static func total_xp_for_level(target_level: int) -> int:
	var lvl := clampi(target_level, 0, MAX_SKILL_LEVEL)
	var total := 0
	for i in lvl:
		total += xp_for_level_step(i)
	return total


static func rank_tier_for_level(level: int) -> String:
	if level >= 100:
		return "grandmaster"
	if level >= 75:
		return "master"
	if level >= 50:
		return "journeyman"
	if level >= 25:
		return "apprentice"
	return "novice"


func register_slot(player_slot: int) -> Dictionary:
	if not _Rng.is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot"}
	if _slots.has(player_slot):
		return {"ok": false, "error": "player_slot already registered"}
	var skills: Dictionary = {}
	for fam: String in CANONICAL_FAMILIES:
		skills[fam] = _make_blank_family_state(fam)
	_slots[player_slot] = {
		"player_slot": player_slot,
		"skills": skills,
		"total_combat_uses": 0,
	}
	return {"ok": true, "player_slot": player_slot}


func unregister_slot(player_slot: int) -> Dictionary:
	if not _Rng.is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	_slots.erase(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return _Rng.is_valid_slot(player_slot) and _slots.has(player_slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func _make_blank_family_state(fam: String) -> Dictionary:
	return {
		"family": fam,
		"level": 0,
		"xp": 0,
		"xp_in_level": 0,
		"xp_to_next": xp_for_level_step(0),
		"rank_tier": "novice",
		"unlocked_perks": [],
		"live_uses": 0,
		"dummy_uses": 0,
		"dummy_xp_gained": 0,
		"uses_by_action": {},
	}


## Record live combat use and accrue XP monotonically with anti-cheese dummy diminishing returns.
func record_combat_use(player_slot: int, weapon_or_family: String, action: String, opts: Dictionary = {}) -> Dictionary:
	if not _data_loaded:
		return {"ok": false, "error": "combat data not loaded"}
	if not _Rng.is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	var fam := resolve_skill_family(weapon_or_family)
	if fam.is_empty():
		return {"ok": false, "error": "unknown weapon or family: %s" % weapon_or_family}
	if not ACTION_BASE_XP.has(action):
		return {"ok": false, "error": "unknown combat action: %s" % action}

	var base_xp_f := float(ACTION_BASE_XP[action])
	if opts.has("xp_override"):
		var ov: Variant = opts["xp_override"]
		if not _Rng.is_valid_finite_number(ov) or float(ov) <= 0.0 or float(ov) > 100000.0:
			return {"ok": false, "error": "xp_override must be a finite number in (0, 100000]"}
		base_xp_f = float(ov)

	var threat_mult := 1.0
	if opts.has("threat_mult"):
		var tm: Variant = opts["threat_mult"]
		if not _Rng.is_valid_finite_number(tm) or float(tm) <= 0.0 or float(tm) > 5.0:
			return {"ok": false, "error": "threat_mult must be finite in (0, 5]"}
		threat_mult = float(tm)

	var target_kind := "live_foe"
	if opts.has("target_kind"):
		if not (opts["target_kind"] is String):
			return {"ok": false, "error": "target_kind must be a String"}
		target_kind = String(opts["target_kind"])
	if opts.has("is_training_dummy"):
		var itd: Variant = opts["is_training_dummy"]
		if not (itd is bool):
			return {"ok": false, "error": "is_training_dummy must be a bool"}
		if bool(itd):
			target_kind = "training_dummy"
	if opts.has("risk_factor"):
		var rf: Variant = opts["risk_factor"]
		if not _Rng.is_valid_finite_number(rf) or float(rf) < 0.0:
			return {"ok": false, "error": "risk_factor must be non-negative finite"}
		if float(rf) == 0.0:
			target_kind = "zero_risk"
	if not TARGET_RISK_MULT.has(target_kind):
		return {"ok": false, "error": "unknown target_kind: %s" % target_kind}

	var sdata: Dictionary = _slots[player_slot]
	var fstate: Dictionary = (sdata["skills"] as Dictionary)[fam]
	var prev_level := int(fstate["level"])
	var prev_xp := int(fstate["xp"])
	var prev_perks: Array = (fstate["unlocked_perks"] as Array).duplicate()

	var is_dummy := (target_kind == "training_dummy" or target_kind == "zero_risk")
	var is_sparring := (target_kind == "sparring_partner")
	var xp_gain := 0
	var anti_cheese_capped := false
	var cap_reason := ""

	if is_dummy:
		var hits_so_far := int(fstate["dummy_uses"])
		var dummy_xp_so_far := int(fstate["dummy_xp_gained"])
		if prev_level >= DUMMY_MAX_LEVEL:
			anti_cheese_capped = true
			cap_reason = "dummy_level_cap_reached"
			xp_gain = 0
		elif dummy_xp_so_far >= DUMMY_XP_CAP:
			anti_cheese_capped = true
			cap_reason = "dummy_xp_cap_reached"
			xp_gain = 0
		else:
			# Strict diminishing returns on every consecutive training dummy hit
			var dim := 1.0 / (1.0 + 0.55 * float(hits_so_far))
			var raw_dummy := int(floor(base_xp_f * 0.65 * skill_rate * dim))
			if raw_dummy < 0:
				raw_dummy = 0
			var room_xp := DUMMY_XP_CAP - dummy_xp_so_far
			var max_xp_for_cap_lvl := maxi(0, total_xp_for_level(DUMMY_MAX_LEVEL) - prev_xp)
			xp_gain = mini(raw_dummy, mini(room_xp, max_xp_for_cap_lvl))
			if xp_gain <= 0 or xp_gain < raw_dummy:
				anti_cheese_capped = true
				cap_reason = "dummy_diminished_or_capped"
		fstate["dummy_uses"] = hits_so_far + 1
		fstate["dummy_xp_gained"] = dummy_xp_so_far + xp_gain
	else:
		var risk_m := float(TARGET_RISK_MULT[target_kind])
		xp_gain = maxi(1, int(round(base_xp_f * risk_m * threat_mult * skill_rate)))
		if is_sparring:
			var max_spar_xp := maxi(0, total_xp_for_level(SPARRING_MAX_LEVEL) - prev_xp)
			if xp_gain > max_spar_xp:
				xp_gain = max_spar_xp
				anti_cheese_capped = true
				cap_reason = "sparring_level_cap_reached"
		fstate["live_uses"] = int(fstate["live_uses"]) + 1

	var max_total_xp := total_xp_for_level(MAX_SKILL_LEVEL)
	var new_xp := mini(max_total_xp, prev_xp + xp_gain)
	var actual_gain := new_xp - prev_xp
	fstate["xp"] = new_xp

	var uba: Dictionary = fstate["uses_by_action"]
	uba[action] = int(uba.get(action, 0)) + 1
	sdata["total_combat_uses"] = int(sdata["total_combat_uses"]) + 1

	# Recompute level monotonically from total XP
	var lvl := 0
	var rem := new_xp
	while lvl < MAX_SKILL_LEVEL:
		var step := xp_for_level_step(lvl)
		if rem >= step:
			rem -= step
			lvl += 1
		else:
			break
	fstate["level"] = lvl
	fstate["xp_in_level"] = rem
	fstate["xp_to_next"] = xp_for_level_step(lvl)
	fstate["rank_tier"] = rank_tier_for_level(lvl)

	var newly_unlocked := _sync_family_perks(fstate, fam)
	var new_perks_only: Array[String] = []
	for pid: String in newly_unlocked:
		if not prev_perks.has(pid):
			new_perks_only.append(pid)

	return {
		"ok": true,
		"player_slot": player_slot,
		"weapon_or_family": weapon_or_family,
		"family": fam,
		"action": action,
		"target_kind": target_kind,
		"xp_gained": actual_gain,
		"total_xp": new_xp,
		"prev_level": prev_level,
		"level": lvl,
		"rank_tier": String(fstate["rank_tier"]),
		"newly_unlocked_perks": new_perks_only,
		"unlocked_perks": (fstate["unlocked_perks"] as Array).duplicate(),
		"anti_cheese_capped": anti_cheese_capped,
		"cap_reason": cap_reason,
	}


func _sync_family_perks(fstate: Dictionary, fam: String) -> Array[String]:
	var lvl := int(fstate["level"])
	var unlocked: Array[String] = []
	for pd_v: Variant in perks_by_family.get(fam, []):
		var pd: Dictionary = pd_v
		var req := milestone_threshold(int(pd["base_threshold"]))
		if lvl >= req:
			unlocked.append(String(pd["id"]))
	fstate["unlocked_perks"] = unlocked
	return unlocked


func get_skill(player_slot: int, weapon_or_family: String) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	var fam := resolve_skill_family(weapon_or_family)
	if fam.is_empty():
		return {}
	var sdata: Dictionary = _slots[player_slot]
	var fstate: Dictionary = (sdata["skills"] as Dictionary)[fam]
	var out: Dictionary = fstate.duplicate(true)
	out["combat_modifiers"] = get_combat_modifiers(player_slot, weapon_or_family)
	return out


func get_all_skills(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	var out: Dictionary = {}
	for fam: String in CANONICAL_FAMILIES:
		out[fam] = get_skill(player_slot, fam)
	return out


func has_perk(player_slot: int, perk_id: String) -> bool:
	if not has_slot(player_slot) or not perks_by_id.has(perk_id):
		return false
	var fam := String((perks_by_id[perk_id] as Dictionary)["family"])
	var fstate: Dictionary = (_slots[player_slot]["skills"] as Dictionary)[fam]
	return (fstate["unlocked_perks"] as Array).has(perk_id)


## Explicit verb activation gate (negative control: rejects locked or unknown perks cleanly!).
func invoke_perk_verb(player_slot: int, perk_id: String) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered player_slot"}
	if not perks_by_id.has(perk_id):
		return {"ok": false, "error": "unknown perk_id: %s" % perk_id}
	var pd: Dictionary = perks_by_id[perk_id]
	var fam := String(pd["family"])
	var req := milestone_threshold(int(pd["base_threshold"]))
	var lvl := int(((_slots[player_slot]["skills"] as Dictionary)[fam] as Dictionary)["level"])
	if not has_perk(player_slot, perk_id):
		return {
			"ok": false,
			"error": "perk_locked",
			"perk_id": perk_id,
			"required_level": req,
			"current_level": lvl,
		}
	return {
		"ok": true,
		"player_slot": player_slot,
		"perk_id": perk_id,
		"family": fam,
		"verb": String(pd["verb"]),
		"display_name": String(pd["display_name"]),
		"mods": (pd["mods"] as Dictionary).duplicate(true),
	}


## Compute real mechanical combat modifiers driven by weapon base data, skill level, and unlocked perks.
func get_combat_modifiers(player_slot: int, weapon_or_family: String) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	var fam := resolve_skill_family(weapon_or_family)
	if fam.is_empty():
		return {}
	var fstate: Dictionary = (_slots[player_slot]["skills"] as Dictionary)[fam]
	var lvl := int(fstate["level"])
	var unlocked: Array = fstate["unlocked_perks"]

	# Resolve reference weapon from data/combat/weapons.json
	var wpn: Dictionary = {}
	if weapons_by_id.has(weapon_or_family):
		wpn = weapons_by_id[weapon_or_family]
	else:
		var ref_id := String((families_data.get(fam, {}) as Dictionary).get("reference_weapon", ""))
		if weapons_by_id.has(ref_id):
			wpn = weapons_by_id[ref_id]

	var base_reach := float(wpn.get("reach_m", 0.95))
	var base_ap := float(wpn.get("ap", 0.10))
	var base_poise := float(wpn.get("poise", 1.0))
	var base_stamina := float(wpn.get("stamina", 1.0))
	var base_parry := float(wpn.get("parry", 1.0))

	# Smooth skill mastery scaling (level 0..100)
	var frac := float(lvl) / 100.0
	var stamina_discount := frac * 0.15
	var poise_break_mult := base_poise * (1.0 + frac * 0.20)
	var riposte_window_s := 0.60 * maxf(0.5, base_parry) + frac * 0.12
	var armour_pierce := base_ap + frac * 0.08
	var draw_speed_mult := 1.0 + frac * 0.15
	var reach_m := base_reach
	var ignores_shield_riposte := false
	var verbs: Array[String] = []

	for pid_v: Variant in unlocked:
		var pid := String(pid_v)
		if not perks_by_id.has(pid):
			continue
		var pd: Dictionary = perks_by_id[pid]
		verbs.append(String(pd["verb"]))
		var m: Dictionary = pd.get("mods", {})
		stamina_discount += float(m.get("stamina_discount", 0.0))
		poise_break_mult += float(m.get("poise_break_add", 0.0))
		riposte_window_s += float(m.get("riposte_window_add_s", 0.0))
		armour_pierce += float(m.get("armour_pierce_add", 0.0))
		draw_speed_mult += float(m.get("draw_speed_add", 0.0))
		reach_m += float(m.get("reach_add_m", 0.0))
		if bool(m.get("ignores_shield_riposte", false)):
			ignores_shield_riposte = true

	var stamina_cost_mult := maxf(0.55, base_stamina * (1.0 - stamina_discount))
	return {
		"family": fam,
		"weapon_id": String(wpn.get("id", "")),
		"level": lvl,
		"rank_tier": String(fstate["rank_tier"]),
		"stamina_cost_mult": snappedf(stamina_cost_mult, 0.0001),
		"poise_break_mult": snappedf(poise_break_mult, 0.0001),
		"riposte_window_s": snappedf(riposte_window_s, 0.0001),
		"armour_pierce": snappedf(minf(0.95, armour_pierce), 0.0001),
		"draw_speed_mult": snappedf(draw_speed_mult, 0.0001),
		"reach_m": snappedf(reach_m, 0.0001),
		"ignores_shield_riposte": ignores_shield_riposte,
		"unlocked_perks": unlocked.duplicate(),
		"unlocked_verbs": verbs,
	}


func slot_hash(player_slot: int) -> String:
	if not has_slot(player_slot):
		return ""
	return _Rng.to_hex64(_Rng.hash_variant(_slots[player_slot]))


func state_hash() -> String:
	var payload := to_dict(false)
	return _Rng.to_hex64(_Rng.hash_variant(payload))


func to_dict(include_checksum: bool = true) -> Dictionary:
	var slots_out: Dictionary = {}
	for slot_id: int in active_slots():
		var sd: Dictionary = (_slots[slot_id] as Dictionary).duplicate(true)
		sd.erase("player_slot")
		sd["player_slot_hex"] = _Rng.to_hex64(slot_id)
		slots_out[str(slot_id)] = sd
	var snap := {
		"format": FORMAT_TAG,
		"version": FORMAT_VERSION,
		"skill_rate": skill_rate,
		"perk_pace": perk_pace,
		"slots": slots_out,
	}
	if include_checksum:
		snap["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(snap))
	return snap


func from_dict(snap: Variant, require_checksum: bool = false) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot must be a Dictionary"}
	var d: Dictionary = snap
	if not (d.get("format") is String) or String(d["format"]) != FORMAT_TAG or not _Rng.is_valid_int(d.get("version")) or int(d["version"]) != FORMAT_VERSION:
		return {"ok": false, "error": "incompatible weapon_skills snapshot format/version"}

	if require_checksum or d.has("state_hash_hex"):
		if not (d.get("state_hash_hex") is String):
			return {"ok": false, "error": "weapon_skills state_hash_hex must be String"}
		var claimed := String(d["state_hash_hex"])
		var check_copy := d.duplicate(true)
		check_copy.erase("state_hash_hex")
		var expected := _Rng.to_hex64(_Rng.hash_variant(check_copy))
		if claimed != expected:
			return {"ok": false, "error": "weapon_skills checksum mismatch"}

	if not _Rng.is_valid_finite_number(d.get("skill_rate")) or float(d["skill_rate"]) < 0.25 or float(d["skill_rate"]) > 4.0:
		return {"ok": false, "error": "invalid skill_rate in snapshot"}
	if not _Rng.is_valid_finite_number(d.get("perk_pace")) or float(d["perk_pace"]) < 0.5 or float(d["perk_pace"]) > 2.0:
		return {"ok": false, "error": "invalid perk_pace in snapshot"}
	if not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "slots must be a Dictionary"}

	var next_pp := float(d["perk_pace"])
	var max_total_xp := total_xp_for_level(MAX_SKILL_LEVEL)
	var parsed_slots: Dictionary = {}
	var raw_slots: Dictionary = d["slots"]
	for k: Variant in raw_slots.keys():
		var pk := _Rng.parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": String(pk["error"])}
		var slot_id := int(pk["slot"])
		var sv: Variant = raw_slots[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot entry must be a Dictionary"}
		var sd: Dictionary = sv
		if sd.has("player_slot_hex"):
			var hx := _Rng.from_hex64(sd["player_slot_hex"])
			if not bool(hx["ok"]) or int(hx["value"]) < 0 or int(hx["value"]) != slot_id:
				return {"ok": false, "error": "invalid or mismatched player_slot_hex"}
		if parsed_slots.has(slot_id):
			return {"ok": false, "error": "duplicate slot_id %d in weapon_skills" % slot_id}
		if not (sd.get("skills") is Dictionary):
			return {"ok": false, "error": "slot skills missing"}
		var raw_sk: Dictionary = sd["skills"]
		var clean_sk: Dictionary = {}
		for fam: String in CANONICAL_FAMILIES:
			if not (raw_sk.get(fam) is Dictionary):
				return {"ok": false, "error": "missing family %s in slot %d" % [fam, slot_id]}
			var fs: Dictionary = raw_sk[fam]
			if not _Rng.is_valid_int(fs.get("level")) or not _Rng.is_valid_int(fs.get("xp")):
				return {"ok": false, "error": "invalid level/xp in %s" % fam}
			var lvl := int(fs["level"])
			var xp := int(fs["xp"])
			if lvl < 0 or lvl > MAX_SKILL_LEVEL or xp < 0 or xp > max_total_xp:
				return {"ok": false, "error": "out-of-range level/xp in %s" % fam}
			# Verify exact XP <-> level & xp_in_level mathematical consistency
			var exp_lvl := 0
			var exp_rem := xp
			while exp_lvl < MAX_SKILL_LEVEL:
				var stp := xp_for_level_step(exp_lvl)
				if exp_rem >= stp:
					exp_rem -= stp
					exp_lvl += 1
				else:
					break
			if lvl != exp_lvl:
				return {"ok": false, "error": "inconsistent level/xp in %s (got lvl %d for xp %d, expected %d)" % [fam, lvl, xp, exp_lvl]}
			if fs.has("xp_in_level"):
				if not _Rng.is_valid_int(fs["xp_in_level"]) or int(fs["xp_in_level"]) != exp_rem:
					return {"ok": false, "error": "invalid or inconsistent xp_in_level in %s" % fam}
			if not (fs.get("unlocked_perks") is Array) or not (fs.get("uses_by_action") is Dictionary):
				return {"ok": false, "error": "malformed perks/uses in %s" % fam}
			var seen_perks: Dictionary = {}
			var clean_perks: Array[String] = []
			for pv: Variant in fs["unlocked_perks"]:
				if not (pv is String):
					return {"ok": false, "error": "perk entry must be String in %s" % fam}
				var pid := String(pv)
				if not perks_by_id.has(pid) or String((perks_by_id[pid] as Dictionary)["family"]) != fam:
					return {"ok": false, "error": "invalid perk %s for family %s" % [pid, fam]}
				if seen_perks.has(pid):
					return {"ok": false, "error": "duplicate perk %s in %s" % [pid, fam]}
				var base_at := int((perks_by_id[pid] as Dictionary)["base_threshold"])
				var req_lvl := clampi(int(round(float(base_at) * next_pp)), 10, MAX_SKILL_LEVEL)
				if lvl < req_lvl:
					return {"ok": false, "error": "unearned perk %s unlocked below level %d in %s" % [pid, req_lvl, fam]}
				seen_perks[pid] = true
				clean_perks.append(pid)
			var clean_uba: Dictionary = {}
			for ak: Variant in (fs["uses_by_action"] as Dictionary).keys():
				if not (ak is String) or not ACTION_BASE_XP.has(String(ak)):
					return {"ok": false, "error": "unknown action in uses_by_action: %s" % str(ak)}
				var av: Variant = (fs["uses_by_action"] as Dictionary)[ak]
				if not _Rng.is_valid_int(av) or int(av) < 0:
					return {"ok": false, "error": "invalid action use count"}
				clean_uba[String(ak)] = int(av)
			if not _Rng.is_valid_int(fs.get("live_uses", 0)) or int(fs.get("live_uses", 0)) < 0 \
				or not _Rng.is_valid_int(fs.get("dummy_uses", 0)) or int(fs.get("dummy_uses", 0)) < 0 \
				or not _Rng.is_valid_int(fs.get("dummy_xp_gained", 0)) or int(fs.get("dummy_xp_gained", 0)) < 0:
				return {"ok": false, "error": "invalid telemetry counters"}
			var dummy_xp := int(fs.get("dummy_xp_gained", 0))
			if dummy_xp > DUMMY_XP_CAP or dummy_xp > xp:
				return {"ok": false, "error": "invalid dummy_xp_gained exceeding cap or total xp"}
			clean_sk[fam] = {
				"family": fam,
				"level": lvl,
				"xp": xp,
				"xp_in_level": exp_rem,
				"xp_to_next": xp_for_level_step(lvl),
				"rank_tier": rank_tier_for_level(lvl),
				"unlocked_perks": clean_perks,
				"live_uses": int(fs.get("live_uses", 0)),
				"dummy_uses": int(fs.get("dummy_uses", 0)),
				"dummy_xp_gained": dummy_xp,
				"uses_by_action": clean_uba,
			}
		# Reject unknown extra families
		for ek: Variant in raw_sk.keys():
			if not (ek is String) or not CANONICAL_FAMILIES.has(String(ek)):
				return {"ok": false, "error": "unknown weapon family in snapshot: %s" % str(ek)}
		if not _Rng.is_valid_int(sd.get("total_combat_uses", 0)) or int(sd.get("total_combat_uses", 0)) < 0:
			return {"ok": false, "error": "invalid total_combat_uses"}
		parsed_slots[slot_id] = {
			"player_slot": slot_id,
			"skills": clean_sk,
			"total_combat_uses": int(sd.get("total_combat_uses", 0)),
		}

	# Atomic swap
	skill_rate = float(d["skill_rate"])
	perk_pace = next_pp
	_slots = parsed_slots
	return {"ok": true}
