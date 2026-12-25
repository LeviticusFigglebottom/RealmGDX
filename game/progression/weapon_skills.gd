class_name WeaponSkills
extends RefCounted
## Integrated Use-Based Skills & Perks Engine for All 6 Canonical Weapon Families (Step 5 / M7).
## Reads canonical combat definitions directly from DataRoot:
##   - data/combat/families.json
##   - data/combat/weapons.json
##   - data/combat/perks.json
##   - data/themes/fantasy/combat/styles.json
##   - data/config/schema.json (player.skill_rate, player.perk_pace)
## Strictly player_slot-keyed (0..254, MULTIPLAYER_READY.md): zero player singletons, zero raw RNG.
## Persists cleanly into SaveGame PROG chunk via lossless $i64 JSON (no legacy *_hex keys).

const SCHEMA_VERSION := 1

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
var notice_feed: NoticeFeed = null
## Cloud SK: when set, Callable(player_slot: int, perk_id: String) -> bool. A perk of this model counts only when the
## gate allows it: the skill tree (SkillBook) owns which perks a person chose; this model keeps the felt numbers.
var perk_gate: Callable = Callable()

## Cloud SK: every successful use, after it is recorded (the skill tree learns from the same hits).
signal use_recorded(player_slot: int, family: String, result: Dictionary)

var families_data: Dictionary = {}       # family_id -> Dictionary from families.json
var weapons_by_id: Dictionary = {}       # weapon_id -> Dictionary from weapons.json (+ skill_family)
var weapons_by_family: Dictionary = {}   # canonical skill_family -> Array[String] weapon IDs
var perks_by_id: Dictionary = {}         # perk_id -> Dictionary from perks.json (+ display_name)
var perks_by_family: Dictionary = {}     # canonical skill_family -> Array[Dictionary] ordered by milestone
var _data_loaded: bool = false

## Strictly per-slot skill state: int player_slot (0..254) -> Dictionary
var _slots: Dictionary = {}

## Play review 24 (lane N fights): one fight is not three levels. A live blow's XP falls with each blow already
## landed on the same foe (1 / (1 + LIVE_TARGET_DIM * n), opts.target_id), and a family's live XP in one game day
## (opts.day) is full up to LIVE_DAY_FULL_STEPS of its current level's step, at LIVE_DAY_TAIL beyond, and stops at
## LIVE_DAY_MAX_STEPS. Callers that pass neither key (tools, unit tests) are not bounded. Not saved: a day's tally.
const LIVE_TARGET_DIM := 1.0
const LIVE_DAY_FULL_STEPS := 1.0
const LIVE_DAY_TAIL := 0.25
const LIVE_DAY_MAX_STEPS := 2.0
var _live_bound: Dictionary = {}         # slot -> {family -> {"day": int, "xp": int, "targets": {id: blows}}}


func _init() -> void:
	load_data()


static func _is_valid_finite_number(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		return is_finite(float(v))
	return false


static func _is_valid_int(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		var f := float(v)
		return is_finite(f) and absf(f - round(f)) < 1e-9 and absf(f) <= float(RealmRng.MAX_JSON_SAFE_INT)
	return false


static func is_valid_slot(v: Variant) -> bool:
	if not _is_valid_int(v):
		return false
	var s := int(v)
	return s >= 0 and s < SaveGame.SHARED_SECTION


static func _parse_slot_key(k: Variant) -> Dictionary:
	if not (k is String or k is StringName or k is int):
		return {"ok": false, "slot": -1, "error": "slot key must be String or int"}
	if k is bool:
		return {"ok": false, "slot": -1, "error": "slot key cannot be bool"}
	var s := str(k)
	if s.is_empty() or s != s.strip_edges():
		return {"ok": false, "slot": -1, "error": "empty or padded slot key"}
	if s.length() > 1 and s.unicode_at(0) == 48:
		return {"ok": false, "slot": -1, "error": "leading zero in slot key: %s" % s}
	if s.length() > 3:
		return {"ok": false, "slot": -1, "error": "slot key out of range: %s" % s}
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return {"ok": false, "slot": -1, "error": "non-digit slot key: %s" % s}
	var val := s.to_int()
	if val < 0 or val >= SaveGame.SHARED_SECTION or str(val) != s:
		return {"ok": false, "slot": -1, "error": "slot key out of range 0..254: %s" % s}
	return {"ok": true, "slot": val, "error": ""}


func load_data() -> Dictionary:
	families_data.clear()
	weapons_by_id.clear()
	weapons_by_family.clear()
	perks_by_id.clear()
	perks_by_family.clear()
	for fam: String in CANONICAL_FAMILIES:
		weapons_by_family[fam] = []
		perks_by_family[fam] = []

	var fam_raw: Variant = DataRoot.load_json("combat/families.json")
	var wpn_raw: Variant = DataRoot.load_json("combat/weapons.json")
	var prk_raw: Variant = DataRoot.load_json("combat/perks.json")
	var sty_raw: Variant = DataRoot.load_json(DataPacks.theme_rel("combat/styles.json"))
	var sch_raw: Variant = DataRoot.load_json("config/schema.json")

	if not (fam_raw is Dictionary) or not (wpn_raw is Dictionary) or not (prk_raw is Dictionary):
		_data_loaded = false
		return {"ok": false, "error": "failed to load combat JSON files from data/combat/"}

	if sch_raw is Dictionary and (sch_raw as Dictionary).get("knobs") is Array:
		for kb_v: Variant in (sch_raw as Dictionary)["knobs"]:
			if kb_v is Dictionary:
				var kb: Dictionary = kb_v
				var kkey := String(kb.get("key", ""))
				if kkey == "player.skill_rate" and _is_valid_finite_number(kb.get("default")):
					skill_rate = clampf(float(kb["default"]), 0.25, 4.0)
				elif kkey == "player.perk_pace" and _is_valid_finite_number(kb.get("default")):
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
		if not _is_valid_finite_number(v):
			return {"ok": false, "error": "skill_rate must be a finite number"}
		var fv := float(v)
		if fv < 0.25 or fv > 4.0:
			return {"ok": false, "error": "skill_rate out of range [0.25, 4.0]"}
		new_sr = fv
	if opts.has("perk_pace"):
		var v: Variant = opts["perk_pace"]
		if not _is_valid_finite_number(v):
			return {"ok": false, "error": "perk_pace must be a finite number"}
		var fv := float(v)
		if fv < 0.5 or fv > 2.0:
			return {"ok": false, "error": "perk_pace out of range [0.5, 2.0]"}
		new_pp = fv
	skill_rate = new_sr
	perk_pace = new_pp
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
	if not is_valid_slot(player_slot):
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
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	_slots.erase(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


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


## What a post teaches a family whose last state is `fstate`: {xp, reason}; reason "" when nothing held it back.
func _dummy_gain(fstate: Dictionary, base_xp_f: float) -> Dictionary:
	var dummy_xp_so_far := int(fstate["dummy_xp_gained"])
	if int(fstate["level"]) >= DUMMY_MAX_LEVEL:
		return {"xp": 0, "reason": "dummy_level_cap_reached"}
	if dummy_xp_so_far >= DUMMY_XP_CAP:
		return {"xp": 0, "reason": "dummy_xp_cap_reached"}
	var dim := 1.0 / (1.0 + 0.55 * float(int(fstate["dummy_uses"])))
	var raw_dummy := maxi(0, int(floor(base_xp_f * 0.65 * skill_rate * dim)))
	var max_xp_for_cap_lvl := maxi(0, total_xp_for_level(DUMMY_MAX_LEVEL) - int(fstate["xp"]))
	var gain := mini(raw_dummy, mini(DUMMY_XP_CAP - dummy_xp_so_far, max_xp_for_cap_lvl))
	return {"xp": gain, "reason": "dummy_diminished_or_capped" if gain <= 0 or gain < raw_dummy else ""}


## Whether a post would still teach `player_slot` something of `family` by `action`: asked before the work, so that a
## button can say so (ValleyActivityStations, the pell).
func post_teaches(player_slot: int, family: String, action: String) -> bool:
	if not _slots.has(player_slot) or not CANONICAL_FAMILIES.has(family) or not ACTION_BASE_XP.has(action):
		return false
	return int(_dummy_gain((_slots[player_slot]["skills"] as Dictionary)[family], float(ACTION_BASE_XP[action]))["xp"]) > 0


## Record live combat use and accrue XP monotonically with anti-cheese dummy diminishing returns.
func record_combat_use(player_slot: int, weapon_or_family: String, action: String, opts: Dictionary = {}) -> Dictionary:
	if not _data_loaded:
		return {"ok": false, "error": "combat data not loaded"}
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	var fam := resolve_skill_family(weapon_or_family)
	if fam.is_empty():
		return {"ok": false, "error": "unknown weapon or family: %s" % weapon_or_family}
	if not ACTION_BASE_XP.has(action):
		return {"ok": false, "error": "unknown combat action: %s" % action}

	var base_xp_f := float(ACTION_BASE_XP[action])
	if opts.has("xp_override"):
		var ov: Variant = opts["xp_override"]
		if not _is_valid_finite_number(ov) or float(ov) <= 0.0 or float(ov) > 100000.0:
			return {"ok": false, "error": "xp_override must be a finite number in (0, 100000]"}
		base_xp_f = float(ov)

	var threat_mult := 1.0
	if opts.has("threat_mult"):
		var tm: Variant = opts["threat_mult"]
		if not _is_valid_finite_number(tm) or float(tm) <= 0.0 or float(tm) > 5.0:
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
		if not _is_valid_finite_number(rf) or float(rf) < 0.0:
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
		var dg := _dummy_gain(fstate, base_xp_f)
		xp_gain = int(dg["xp"])
		cap_reason = String(dg["reason"])
		anti_cheese_capped = cap_reason != ""
		fstate["dummy_uses"] = int(fstate["dummy_uses"]) + 1
		fstate["dummy_xp_gained"] = int(fstate["dummy_xp_gained"]) + xp_gain
	else:
		var risk_m := float(TARGET_RISK_MULT[target_kind])
		xp_gain = maxi(1, int(round(base_xp_f * risk_m * threat_mult * skill_rate)))
		var bounded := _bound_live_gain(player_slot, fam, prev_level, xp_gain, opts)
		if bounded < xp_gain:
			anti_cheese_capped = true
			cap_reason = "live_diminished"
		xp_gain = bounded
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

	var synced := _sync_family_perks(fstate, fam)
	# With a tree gate the tree tells of a perk when it is chosen; this model's own level unlocks nothing to tell.
	var newly_unlocked: Array[String] = []
	if not perk_gate.is_valid():
		newly_unlocked = synced
	var new_perks_only: Array[String] = []
	for pid: String in newly_unlocked:
		if not prev_perks.has(pid):
			new_perks_only.append(pid)
			if notice_feed != null and notice_feed.has_slot(player_slot):
				var pdisp := String((perks_by_id[pid] as Dictionary).get("display_name", pid))
				notice_feed.push_event(player_slot, "event.TechniqueLearned", {
					"is_actor": true,
					"player_caused": true,
					"importance": 0.72,
					"tick": int(opts.get("tick", 0)),
					"text": "Learned technique: %s (%s lvl %d)." % [pdisp, fam, lvl],
				})

	var result := {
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
		"unlocked_perks": _active_perks(player_slot, fam, fstate),
		"anti_cheese_capped": anti_cheese_capped,
		"cap_reason": cap_reason,
	}
	use_recorded.emit(player_slot, fam, result)
	return result


## Cloud SK: the perks in force. With a gate, the family's perks the tree chose (at the tree's level, whatever this
## model's own level); without one, the ones this model's level unlocked.
func _active_perks(player_slot: int, fam: String, fstate: Dictionary) -> Array[String]:
	if not perk_gate.is_valid():
		return _gated(player_slot, fstate["unlocked_perks"])
	var all: Array = []
	for pd_v: Variant in perks_by_family.get(fam, []):
		all.append(String((pd_v as Dictionary)["id"]))
	return _gated(player_slot, all)


## Cloud SK: `ids` as the perk gate allows them (all of them with no gate).
func _gated(player_slot: int, ids: Array) -> Array[String]:
	var out: Array[String] = []
	for pid_v: Variant in ids:
		if not perk_gate.is_valid() or bool(perk_gate.call(player_slot, String(pid_v))):
			out.append(String(pid_v))
	return out


## Play review 24: the live gain after the per-foe and per-day bounds (see LIVE_TARGET_DIM). May be 0 at the day's cap.
func _bound_live_gain(player_slot: int, fam: String, level: int, raw: int, opts: Dictionary) -> int:
	var has_t := opts.get("target_id") is String and String(opts["target_id"]) != ""
	var has_d := opts.has("day") and _is_valid_int(opts["day"])
	if not has_t and not has_d:
		return raw
	var per_slot: Dictionary = _live_bound.get(player_slot, {})
	_live_bound[player_slot] = per_slot
	var b: Dictionary = per_slot.get(fam, {"day": -1, "xp": 0, "targets": {}})
	per_slot[fam] = b
	var day := int(opts["day"]) if has_d else int(b["day"])
	if day != int(b["day"]):
		b["day"] = day
		b["xp"] = 0
		b["targets"] = {}
	var f := float(raw)
	if has_t:
		var tid := String(opts["target_id"])
		var n := int((b["targets"] as Dictionary).get(tid, 0))
		(b["targets"] as Dictionary)[tid] = n + 1
		f /= 1.0 + LIVE_TARGET_DIM * float(n)
	if has_d:
		var step := float(maxi(1, xp_for_level_step(level)))
		var full := step * LIVE_DAY_FULL_STEPS
		var cap := step * LIVE_DAY_MAX_STEPS
		var had := float(b["xp"])
		var at_full := clampf(full - had, 0.0, f)
		var rest := (f - at_full) * LIVE_DAY_TAIL
		f = minf(at_full + rest, maxf(0.0, cap - had))
	var gain := maxi(0, int(round(f)))
	b["xp"] = int(b["xp"]) + gain
	return gain


## Character creator start (b-classes): raises `weapon_or_family` to at least `level` by setting its XP to that
## level's total. Never lowers an earned level; no notices (nothing was learned in play).
func seed_level(player_slot: int, weapon_or_family: String, level: int) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	var fam := resolve_skill_family(weapon_or_family)
	if fam.is_empty():
		return {"ok": false, "error": "unknown weapon skill '%s'" % weapon_or_family}
	var fstate: Dictionary = ((_slots[player_slot] as Dictionary)["skills"] as Dictionary)[fam]
	var lvl := clampi(level, 0, MAX_SKILL_LEVEL)
	if lvl > int(fstate["level"]):
		fstate["xp"] = total_xp_for_level(lvl)
		fstate["level"] = lvl
		fstate["xp_in_level"] = 0
		fstate["xp_to_next"] = xp_for_level_step(lvl)
		fstate["rank_tier"] = rank_tier_for_level(lvl)
		_sync_family_perks(fstate, fam)
	return {"ok": true, "family": fam, "level": int(fstate["level"])}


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
	return _active_perks(player_slot, fam, fstate).has(perk_id)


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


func get_combat_modifiers(player_slot: int, weapon_or_family: String) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	var fam := resolve_skill_family(weapon_or_family)
	if fam.is_empty():
		return {}
	var fstate: Dictionary = (_slots[player_slot]["skills"] as Dictionary)[fam]
	var lvl := int(fstate["level"])
	var unlocked: Array = _active_perks(player_slot, fam, fstate)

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


## B2 (cloud X skills): the live player's numbers for the weapon in hand, as level and perks change them against an
## untrained hand of the same weapon. Bounded by FELT_CAPS so no build runs away; the live hooks (RigActor stamina,
## ActionFSM draw, DungeonFight reach / poise / pierce) multiply or add these onto their own tuned numbers.
## {family, level, stamina_mult, poise_mult, pierce_add, reach_add_m, draw_mult, perks} ({} for an unknown slot or weapon).
const FELT_CAPS := {
	"stamina_mult_min": 0.6,
	"poise_mult_max": 1.8,
	"pierce_add_max": 0.4,
	"reach_add_max_m": 0.5,
	"draw_mult_max": 1.6,
}


func felt_combat_mods(player_slot: int, weapon_or_family: String) -> Dictionary:
	var m := get_combat_modifiers(player_slot, weapon_or_family)
	if m.is_empty():
		return {}
	var wpn: Dictionary = weapons_by_id.get(String(m.get("weapon_id", "")), {})
	var base_stam := maxf(0.55, float(wpn.get("stamina", 1.0)))
	var base_poise := maxf(0.01, float(wpn.get("poise", 1.0)))
	var base_ap := minf(0.95, float(wpn.get("ap", 0.10)))
	var base_reach := float(wpn.get("reach_m", 0.95))
	return {
		"family": String(m["family"]),
		"level": int(m["level"]),
		"stamina_mult": snappedf(clampf(float(m["stamina_cost_mult"]) / base_stam, float(FELT_CAPS["stamina_mult_min"]), 1.0), 0.0001),
		"poise_mult": snappedf(clampf(float(m["poise_break_mult"]) / base_poise, 1.0, float(FELT_CAPS["poise_mult_max"])), 0.0001),
		"pierce_add": snappedf(clampf(float(m["armour_pierce"]) - base_ap, 0.0, float(FELT_CAPS["pierce_add_max"])), 0.0001),
		"reach_add_m": snappedf(clampf(float(m["reach_m"]) - base_reach, 0.0, float(FELT_CAPS["reach_add_max_m"])), 0.0001),
		"draw_mult": snappedf(clampf(float(m["draw_speed_mult"]), 1.0, float(FELT_CAPS["draw_mult_max"])), 0.0001),
		"perks": (m["unlocked_perks"] as Array).duplicate(),
	}


# ---- Deterministic Hashing via Canonical RealmRng ----

func slot_hash(player_slot: int) -> String:
	if not has_slot(player_slot):
		return ""
	return RealmRng.hash_variant(to_slot_save_dict(player_slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


# ---- Lossless $i64 Serialization (SaveGame PROG Chunk; ZERO legacy *_hex keys) ----

func to_shared_save_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"skill_rate": skill_rate,
		"perk_pace": perk_pace,
	}


func from_shared_save_dict(d: Variant, clear_slots: bool = true) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "weapon_skills shared snapshot must be a Dictionary"}
	var snap: Dictionary = d
	if not _is_valid_int(snap.get("schema_version")) or int(snap["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported weapon_skills schema_version"}
	if not _is_valid_finite_number(snap.get("skill_rate")) or float(snap["skill_rate"]) < 0.25 or float(snap["skill_rate"]) > 4.0:
		return {"ok": false, "error": "invalid skill_rate in snapshot"}
	if not _is_valid_finite_number(snap.get("perk_pace")) or float(snap["perk_pace"]) < 0.5 or float(snap["perk_pace"]) > 2.0:
		return {"ok": false, "error": "invalid perk_pace in snapshot"}
	skill_rate = float(snap["skill_rate"])
	perk_pace = float(snap["perk_pace"])
	if clear_slots:
		_slots.clear()
	return {"ok": true, "error": ""}


func to_slot_save_dict(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	var sd: Dictionary = (_slots[player_slot] as Dictionary).duplicate(true)
	sd["schema_version"] = SCHEMA_VERSION
	sd["player_slot"] = player_slot
	return sd


func _validate_and_parse_slot(slot_id: int, sd: Dictionary, next_pp: float) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid slot_id %d" % slot_id}
	if sd.has("schema_version") and (not _is_valid_int(sd["schema_version"]) or int(sd["schema_version"]) != SCHEMA_VERSION):
		return {"ok": false, "error": "unsupported weapon_skills slot schema_version"}
	if sd.has("player_slot") and (not _is_valid_int(sd["player_slot"]) or int(sd["player_slot"]) != slot_id):
		return {"ok": false, "error": "mismatched player_slot in weapon_skills"}
	if not (sd.get("skills") is Dictionary):
		return {"ok": false, "error": "slot skills missing"}

	var max_total_xp := total_xp_for_level(MAX_SKILL_LEVEL)
	var raw_sk: Dictionary = sd["skills"]
	var clean_sk: Dictionary = {}
	for fam: String in CANONICAL_FAMILIES:
		if not (raw_sk.get(fam) is Dictionary):
			return {"ok": false, "error": "missing family %s in slot %d" % [fam, slot_id]}
		var fs: Dictionary = raw_sk[fam]
		if not _is_valid_int(fs.get("level")) or not _is_valid_int(fs.get("xp")):
			return {"ok": false, "error": "invalid level/xp in %s" % fam}
		var lvl := int(fs["level"])
		var xp := int(fs["xp"])
		if lvl < 0 or lvl > MAX_SKILL_LEVEL or xp < 0 or xp > max_total_xp:
			return {"ok": false, "error": "out-of-range level/xp in %s" % fam}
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
			if not _is_valid_int(fs["xp_in_level"]) or int(fs["xp_in_level"]) != exp_rem:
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
			if not _is_valid_int(av) or int(av) < 0:
				return {"ok": false, "error": "invalid action use count"}
			clean_uba[String(ak)] = int(av)
		if not _is_valid_int(fs.get("live_uses", 0)) or int(fs.get("live_uses", 0)) < 0 \
			or not _is_valid_int(fs.get("dummy_uses", 0)) or int(fs.get("dummy_uses", 0)) < 0 \
			or not _is_valid_int(fs.get("dummy_xp_gained", 0)) or int(fs.get("dummy_xp_gained", 0)) < 0:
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
	for ek: Variant in raw_sk.keys():
		if not (ek is String) or not CANONICAL_FAMILIES.has(String(ek)):
			return {"ok": false, "error": "unknown weapon family in snapshot: %s" % str(ek)}
	if not _is_valid_int(sd.get("total_combat_uses", 0)) or int(sd.get("total_combat_uses", 0)) < 0:
		return {"ok": false, "error": "invalid total_combat_uses"}
	return {
		"ok": true,
		"slot_state": {
			"player_slot": slot_id,
			"skills": clean_sk,
			"total_combat_uses": int(sd.get("total_combat_uses", 0)),
		},
	}


func from_slot_save_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "weapon_skills slot snapshot must be a Dictionary"}
	var parsed := _validate_and_parse_slot(player_slot, d as Dictionary, perk_pace)
	if not bool(parsed["ok"]):
		return parsed
	_slots[player_slot] = parsed["slot_state"]
	return {"ok": true, "error": ""}


func to_save_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for slot_id: int in active_slots():
		slots_out[str(slot_id)] = to_slot_save_dict(slot_id)
	return {
		"schema_version": SCHEMA_VERSION,
		"skill_rate": skill_rate,
		"perk_pace": perk_pace,
		"slots": slots_out,
	}


func from_save_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "weapon_skills snapshot must be a Dictionary"}
	var d: Dictionary = snap
	if not _is_valid_int(d.get("schema_version")) or int(d["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported weapon_skills schema_version"}
	if not _is_valid_finite_number(d.get("skill_rate")) or float(d["skill_rate"]) < 0.25 or float(d["skill_rate"]) > 4.0:
		return {"ok": false, "error": "invalid skill_rate in snapshot"}
	if not _is_valid_finite_number(d.get("perk_pace")) or float(d["perk_pace"]) < 0.5 or float(d["perk_pace"]) > 2.0:
		return {"ok": false, "error": "invalid perk_pace in snapshot"}
	if not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "slots must be a Dictionary"}

	var next_pp := float(d["perk_pace"])
	var parsed_slots: Dictionary = {}
	var raw_slots: Dictionary = d["slots"]
	for k: Variant in raw_slots.keys():
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": String(pk["error"])}
		var slot_id := int(pk["slot"])
		if parsed_slots.has(slot_id):
			return {"ok": false, "error": "duplicate slot_id %d in weapon_skills" % slot_id}
		var sv: Variant = raw_slots[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot entry must be a Dictionary"}
		var res := _validate_and_parse_slot(slot_id, sv as Dictionary, next_pp)
		if not bool(res["ok"]):
			return res
		parsed_slots[slot_id] = res["slot_state"]

	skill_rate = float(d["skill_rate"])
	perk_pace = next_pp
	_slots = parsed_slots
	return {"ok": true, "error": ""}
