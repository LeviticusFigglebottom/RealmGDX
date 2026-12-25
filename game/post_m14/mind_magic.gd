class_name MindMagicSim
extends RefCounted
## Post-M14 Pillar 2: Mind Magic Discipline (`game/post_m14/mind_magic.gd`).
##
## Built strictly on canonical `M9CasterLawMorph`, `NotablesV2Sim` trait axes, `RealmRng`,
## `NoticeFeed`, `CommandOps`, and `data/magic/{legality,substances}.json`:
##   - 5 mental spell forms: `calm`, `dread`, `illusion_decoy`, `memory_veil`, `truth_compel`.
##   - Regional legality obeys `M9CasterLawMorph` (`legal`/`free`, `licensed`, `feared`, `banned`)
##     plus culture-level `law.magic_law.substances.mind` resolution.
##   - Deterministic integer willpower save computed from target NPC's `Notables` traits
##     (`bold`, `pious`, `honest`, `hot`) + `rank` + `ward_strength` (zero float drift).
##   - Witness detection (`STREAM_PPL_WITNESS`), mental strain & psychic backlash on failed resist
##     break (`STREAM_MAG_BACKLASH`), deed emission (`deed.IllegalCasting` / `deed.Bewitch`) on
##     unlawful coercion bridged to `NoticeFeed`, and strict 2-player (`slot 0` vs `slot 1`) isolation.
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` with SHA-256 checksum &
##     atomic rollback. ZERO raw RNG, ZERO `var_to_bytes`, ZERO player singletons.

const SCHEMA_FORMAT := "post_m14_mind_magic/1"
const MAX_SLOT := 254
const CAST_ID_TAG := 0x61 << 56  # > 2^53 for $i64 verification

const SPELL_ORDER: Array[String] = [
	"calm",
	"dread",
	"illusion_decoy",
	"memory_veil",
	"truth_compel",
]

const SPELL_SPECS := {
	"calm": {
		"id": "calm",
		"label": "Calm",
		"base_dc": 42,
		"strain_cost": 8,
		"legality_class": "utility",
		"coercive": false,
		"subtlety": 75,
		"duration_ticks": 180,
		"effect_tag": "pacified",
		"summary": "Soothes hostility and cools hot tempers for a scene.",
	},
	"dread": {
		"id": "dread",
		"label": "Dread",
		"base_dc": 54,
		"strain_cost": 12,
		"legality_class": "feared",
		"coercive": true,
		"subtlety": 30,
		"duration_ticks": 120,
		"effect_tag": "terrified",
		"summary": "Instills cold terror that breaks morale and scatters resolve.",
	},
	"illusion_decoy": {
		"id": "illusion_decoy",
		"label": "Illusion Decoy",
		"base_dc": 48,
		"strain_cost": 10,
		"legality_class": "feared",
		"coercive": false,
		"subtlety": 55,
		"duration_ticks": 90,
		"effect_tag": "misdirected",
		"summary": "Projects a sensory decoy that draws eyes and guards astray.",
	},
	"memory_veil": {
		"id": "memory_veil",
		"label": "Memory Veil",
		"base_dc": 64,
		"strain_cost": 18,
		"legality_class": "forbidden",
		"coercive": true,
		"subtlety": 65,
		"duration_ticks": 360,
		"effect_tag": "veiled_memory",
		"summary": "Shrouds short-term witness recall; leaves a suspicious gap once lifted.",
	},
	"truth_compel": {
		"id": "truth_compel",
		"label": "Truth Compel",
		"base_dc": 70,
		"strain_cost": 22,
		"legality_class": "forbidden",
		"coercive": true,
		"subtlety": 40,
		"duration_ticks": 120,
		"effect_tag": "compelled_truth",
		"summary": "Strips evasion in interrogation; violently resisted by steadfast minds.",
	},
}

const REGIME_MAP := {
	"legal": "free",
	"free": "free",
	"permitted": "free",
	"licensed": "licensed",
	"feared": "feared",
	"restricted": "feared",
	"banned": "banned",
	"outlawed": "banned",
}

const COMMAND_OPS := {
	&"pm14_mind_cast": {
		"req": ["spell_form", "target", "region_id"],
		"types": {"spell_form": TYPE_STRING, "target": TYPE_DICTIONARY, "region_id": TYPE_INT},
	},
	&"pm14_mind_recover": {
		"req": ["ticks"],
		"types": {"ticks": TYPE_INT},
	},
	&"pm14_mind_set_law": {
		"req": ["region_id", "law_regime"],
		"types": {"region_id": TYPE_INT, "law_regime": TYPE_STRING},
	},
	&"pm14_mind_grant_licence": {
		"req": ["region_id"],
		"types": {"region_id": TYPE_INT},
	},
}

var world_seed: int = 1402
var current_tick: int = 0
var mind_spells_enabled: bool = true
var law_morph: M9CasterLawMorph
var notice_feed: NoticeFeed = null

# Region law overrides: int region_id -> canonical regime ("free" | "licensed" | "feared" | "banned")
var region_laws: Dictionary = {}
# Active mental effects keyed by target_id (int) -> Dictionary
var active_effects: Dictionary = {}
# Cast audit history (for chronicle & showcase)
var cast_log: Array[Dictionary] = []

# Strictly per-slot caster state (slot 0 vs slot 1 isolated)
var _slots: Dictionary = {}
var _next_cast_serial: int = 1
var _notice_seq: int = 1


func _init(p_world_seed: int = 1402, p_law_morph: M9CasterLawMorph = null, p_notice_feed: NoticeFeed = null) -> void:
	world_seed = p_world_seed
	law_morph = p_law_morph if p_law_morph != null else M9CasterLawMorph.new()
	notice_feed = p_notice_feed
	register_command_ops()


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("magic.mind_spells"):
		mind_spells_enabled = bool(overrides["magic.mind_spells"])


static func register_command_ops() -> bool:
	var all_ok := true
	for op_name: StringName in COMMAND_OPS.keys():
		var spec: Dictionary = COMMAND_OPS[op_name]
		if not CommandOps.register(op_name, CommandOps.Route.SIM, spec["req"], spec["types"]):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func normalize_law_regime(raw: String) -> String:
	var key := raw.strip_edges().to_lower()
	return String(REGIME_MAP.get(key, ""))


## Reads canonical culture mind-magic legality from data/cultures/<culture>.json.
static func culture_mind_law(culture_id: String) -> String:
	var doc: Variant = DataRoot.load_json("cultures/%s.json" % culture_id.strip_edges().to_lower())
	if doc is Dictionary:
		var law_d: Dictionary = (doc as Dictionary).get("law", {})
		var mlaw: Dictionary = law_d.get("magic_law", {})
		var subs: Dictionary = mlaw.get("substances", {})
		var raw := String(subs.get("mind", mlaw.get("default", "licensed")))
		var norm := normalize_law_regime(raw)
		if norm != "":
			return norm
	return "licensed"


# ==============================================================================
# SLOT LIFECYCLE & REGIONAL LAW REGISTRY
# ==============================================================================

func register_slot(slot: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": true, "slot": slot, "already_registered": true}
	_slots[slot] = {
		"slot": slot,
		"mind_skill": clampi(int(opts.get("mind_skill", 24)), 0, 100),
		"caster_rank": clampi(int(opts.get("caster_rank", 2)), 0, 10),
		"mental_strain": clampi(int(opts.get("mental_strain", 0)), 0, 100),
		"backlash_stun_ticks": 0,
		"backlash_count": 0,
		"licenced_regions": [],   # Array[int region_id]
		"cast_count": 0,
		"succeeded_count": 0,
		"resisted_count": 0,
		"unlawful_deeds": [],     # Array[Dictionary]
		"bounty_accrued": 0,
	}
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> void:
	_slots.erase(slot)


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(_slots)


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	return RealmRng.hash_variant(_slots[slot])


func set_region_law(region_id: int, raw_regime: String) -> Dictionary:
	var norm := normalize_law_regime(raw_regime)
	if norm == "":
		return {"ok": false, "error": "unknown_law_regime"}
	region_laws[region_id] = norm
	return {"ok": true, "region_id": region_id, "law_regime": norm}


func get_region_law(region_id: int, fallback_culture: String = "") -> String:
	if region_laws.has(region_id):
		return String(region_laws[region_id])
	if fallback_culture != "":
		return culture_mind_law(fallback_culture)
	return "licensed"


func grant_licence(slot: int, region_id: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var lic: Array = (_slots[slot] as Dictionary)["licenced_regions"]
	if not (region_id in lic):
		lic.append(region_id)
		lic.sort()
	return {"ok": true, "slot": slot, "region_id": region_id}


func has_licence(slot: int, region_id: int) -> bool:
	if not _slots.has(slot):
		return false
	return region_id in ((_slots[slot] as Dictionary)["licenced_regions"] as Array)


# ==============================================================================
# LEGALITY EVALUATION (OBEYS M9CasterLawMorph REGIMES!)
# ==============================================================================

func evaluate_legality(spell_form: String, region_id: int, caster_has_licence: bool, fallback_culture: String = "") -> Dictionary:
	if not SPELL_SPECS.has(spell_form):
		return {"ok": false, "error": "unknown_spell_form"}
	var spec: Dictionary = SPELL_SPECS[spell_form]
	var regime_id := get_region_law(region_id, fallback_culture)
	# Cross-verify via canonical M9CasterLawMorph regimes loaded from data/magic/legality.json!
	var morph_regime := law_morph.canonical_regime(regime_id)
	if morph_regime == "":
		morph_regime = "licensed"
	var regime_row: Dictionary = law_morph.regimes.get(morph_regime, {})
	var crime_classes: Array = regime_row.get("crime_classes", [])
	var fine_map: Dictionary = regime_row.get("fine", {})
	var legality_class := String(spec["legality_class"])

	var is_unlawful := false
	var reason := "lawful"
	if morph_regime == "banned" or ("*" in crime_classes):
		is_unlawful = true
		reason = "banned_regime"
	elif morph_regime == "free":
		# In a "legal"/"free" regime, non-coercive or licensed casts are lawful;
		# unlicensed coercive forbidden compulsion still triggers unlawful coercion if caught!
		if legality_class == "forbidden" and not caster_has_licence:
			is_unlawful = true
			reason = "forbidden_coercion_unlicensed"
		else:
			is_unlawful = false
			reason = "legal_regime_permitted"
	elif morph_regime == "licensed":
		if not caster_has_licence:
			is_unlawful = true
			reason = "unlicensed_casting"
		elif legality_class in ["forbidden", "feared"] and bool(spec["coercive"]):
			is_unlawful = true
			reason = "coercive_exceeds_licence"
		else:
			is_unlawful = false
			reason = "licensed_permitted"
	else:
		# feared / restricted regime
		if legality_class in crime_classes or bool(spec["coercive"]):
			is_unlawful = true
			reason = "feared_regime_violation"
		else:
			is_unlawful = false
			reason = "feared_benign_tolerated"

	var base_fine := 0
	if is_unlawful:
		if fine_map.has(legality_class):
			base_fine = int(fine_map[legality_class])
		elif reason == "unlicensed_casting" and fine_map.has("unlicensed"):
			base_fine = int(fine_map["unlicensed"])
		elif fine_map.has("*"):
			base_fine = int(fine_map["*"])
		else:
			base_fine = 150

	return {
		"ok": true,
		"spell_form": spell_form,
		"region_id": region_id,
		"law_regime": morph_regime,
		"legality_class": legality_class,
		"coercive": bool(spec["coercive"]),
		"is_unlawful": is_unlawful,
		"reason": reason,
		"base_fine": base_fine,
	}


# ==============================================================================
# DETERMINISTIC WILLPOWER SAVE (FROM Notables TRAITS + RANK + WARD STRENGTH)
# ==============================================================================

## Extracts exact Notables traits (`bold`, `pious`, `honest`, `hot`) from either a
## NotablesV2Sim dict, a Chronicle.get_notables() dict (PackedInt32Array[8]), or flat fields.
static func extract_target_traits(target: Dictionary) -> Dictionary:
	var bold := 0
	var pious := 0
	var honest := 0
	var hot := 0
	var raw_t: Variant = target.get("traits", null)
	if raw_t is Dictionary:
		var td: Dictionary = raw_t
		bold = int(td.get("bold", td.get("Bold", 0)))
		pious = int(td.get("pious", td.get("Pious", 0)))
		honest = int(td.get("honest", td.get("Honest", 0)))
		hot = int(td.get("hot", td.get("Hot", 0)))
	elif raw_t is PackedInt32Array or raw_t is Array:
		var arr: Array = Array(raw_t)
		# SIM_CONTRACT §7.1 / NotablesV2Sim.TRAIT_NAMES order:
		# [0:bold, 1:kind, 2:honest, 3:greedy, 4:pious, 5:ambitious, 6:loyal, 7:hot]
		if arr.size() >= 8:
			bold = int(arr[NotablesV2Sim.T_BOLD])
			honest = int(arr[NotablesV2Sim.T_HONEST])
			pious = int(arr[NotablesV2Sim.T_PIOUS])
			hot = int(arr[NotablesV2Sim.T_HOT])
	else:
		bold = int(target.get("bold", target.get("Bold", 0)))
		pious = int(target.get("pious", target.get("Pious", 0)))
		honest = int(target.get("honest", target.get("Honest", 0)))
		hot = int(target.get("hot", target.get("Hot", 0)))
	return {
		"bold": clampi(bold, -100, 100),
		"pious": clampi(pious, -100, 100),
		"honest": clampi(honest, -100, 100),
		"hot": clampi(hot, -100, 100),
	}


## Pure integer willpower calculation: deterministic, auditable, zero float drift.
static func compute_willpower_breakdown(target: Dictionary, spell_form: String) -> Dictionary:
	var tr := extract_target_traits(target)
	var rank := clampi(int(target.get("rank", target.get("office_rank", 1))), 0, 10)
	var ward := clampi(int(target.get("ward_strength", 0)), 0, 100)

	var bold_mod := int((int(tr["bold"]) * 25) / 100)
	var pious_mod := int((int(tr["pious"]) * 30) / 100)
	var honest_w := 24 if spell_form in ["memory_veil", "illusion_decoy"] else 18
	var honest_mod := int((int(tr["honest"]) * honest_w) / 100)
	# Hot tempers make targets MORE vulnerable to mind sway (negative save mod!)
	var hot_mod := -int((int(tr["hot"]) * 22) / 100)
	var rank_bonus := rank * 6
	var base_will := 40
	var total := maxi(5, base_will + bold_mod + pious_mod + honest_mod + hot_mod + rank_bonus + ward)

	return {
		"traits": tr,
		"rank": rank,
		"ward_strength": ward,
		"base_will": base_will,
		"bold_mod": bold_mod,
		"pious_mod": pious_mod,
		"honest_mod": honest_mod,
		"hot_mod": hot_mod,
		"rank_bonus": rank_bonus,
		"willpower_score": total,
	}


# ==============================================================================
# CAST EXECUTION: SAVE, WITNESSES, STRAIN/BACKLASH, DEEDS, ISOLATION
# ==============================================================================

func cast_mind_spell(
	slot: int,
	spell_form: String,
	target: Dictionary,
	region_id: int,
	context: Dictionary = {}
) -> Dictionary:
	if not mind_spells_enabled:
		return {"ok": false, "error": "mind_spells_disabled"}
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not SPELL_SPECS.has(spell_form):
		return {"ok": false, "error": "unknown_spell_form"}

	var st: Dictionary = _slots[slot]
	if int(st["backlash_stun_ticks"]) > 0:
		return {"ok": false, "error": "caster_recovering_from_backlash", "stun_remaining": int(st["backlash_stun_ticks"])}

	var spec: Dictionary = SPELL_SPECS[spell_form]
	var target_id := int(target.get("id", 0))
	var target_name := String(target.get("name", "Target #%d" % (absi(target_id) % 10000)))
	var settlement_id := int(context.get("settlement_id", region_id))
	var fallback_culture := String(context.get("culture_id", ""))
	var licenced := has_licence(slot, region_id) or bool(context.get("has_licence", false))

	var leg := evaluate_legality(spell_form, region_id, licenced, fallback_culture)
	var will := compute_willpower_breakdown(target, spell_form)

	var cast_id := CAST_ID_TAG | _next_cast_serial
	var seq := _next_cast_serial
	_next_cast_serial += 1

	# Caster potency vs Target deterministic willpower save
	var strain_before := int(st["mental_strain"])
	var skill := int(context.get("caster_skill_override", st["mind_skill"]))
	var c_rank := int(st["caster_rank"])
	var potency_bonus := clampi(int(context.get("potency_bonus", 0)), -30, 40)
	var strain_pen := int(strain_before / 3)
	var caster_power := int(spec["base_dc"]) + skill + c_rank * 4 + potency_bonus - strain_pen

	var save_roll := RealmRng.draw_int_range(world_seed, target_id, RealmRng.STREAM_MAG_NPC_CASTER, seq, 0, 1, 20)
	var save_total := int(will["willpower_score"]) + save_roll
	var target_resisted := save_total >= caster_power

	# Mental strain + psychic backlash when target resists (failed resist break!)
	var strain_added := int(spec["strain_cost"])
	var backlash_triggered := false
	var backlash_severity := "none"
	var backlash_extra_strain := 0
	var stun_ticks := 0
	if target_resisted:
		backlash_triggered = true
		var margin := save_total - caster_power
		var b_roll := RealmRng.draw_int_range(world_seed, slot, RealmRng.STREAM_MAG_BACKLASH, seq, 0, 0, 8)
		backlash_extra_strain = clampi(14 + int(margin / 3) + b_roll, 12, 35)
		if margin >= 25 or (strain_before + strain_added + backlash_extra_strain) >= 85:
			backlash_severity = "severe"
			stun_ticks = 90
		elif margin >= 10:
			backlash_severity = "moderate"
			stun_ticks = 45
		else:
			backlash_severity = "minor"
			stun_ticks = 20
		st["backlash_count"] = int(st["backlash_count"]) + 1
		st["backlash_stun_ticks"] = stun_ticks

	st["mental_strain"] = clampi(strain_before + strain_added + backlash_extra_strain, 0, 100)
	st["cast_count"] = int(st["cast_count"]) + 1
	if target_resisted:
		st["resisted_count"] = int(st["resisted_count"]) + 1
	else:
		st["succeeded_count"] = int(st["succeeded_count"]) + 1
		active_effects[target_id] = {
			"cast_id": cast_id,
			"slot": slot,
			"spell_form": spell_form,
			"effect_tag": String(spec["effect_tag"]),
			"target_id": target_id,
			"target_name": target_name,
			"applied_tick": current_tick,
			"expires_tick": current_tick + int(spec["duration_ticks"]),
		}

	# Witness detection (deterministic via STREAM_PPL_WITNESS)
	var witnesses := maxi(0, int(context.get("witness_count", 0)))
	var guards := bool(context.get("guards_in_sight", false))
	var subtlety := int(spec["subtlety"])
	var detect_prob_bp := 0
	if guards:
		detect_prob_bp += 5500
	detect_prob_bp += mini(witnesses * 1800, 6500)
	detect_prob_bp -= subtlety * 35
	if target_resisted:
		# A resisting target immediately feels the mental intrusion!
		detect_prob_bp = maxi(detect_prob_bp, 8500 if (witnesses > 0 or guards) else 0)
	detect_prob_bp = clampi(detect_prob_bp, 0, 10000)

	var wit_roll := RealmRng.draw_int_range(world_seed, target_id ^ settlement_id, RealmRng.STREAM_PPL_WITNESS, seq, 0, 0, 9999)
	var witnessed_by_others := (witnesses > 0 or guards) and (wit_roll < detect_prob_bp or guards)
	var target_aware := target_resisted or (bool(spec["coercive"]) and String(leg["law_regime"]) == "banned")

	# Unlawful deed emission & NoticeFeed bridge
	var deeds_emitted: Array[String] = []
	var bounty_incurred := 0
	var is_unlawful := bool(leg["is_unlawful"])
	var is_coercive := bool(spec["coercive"])

	if is_unlawful and (witnessed_by_others or target_aware or String(leg["law_regime"]) == "banned"):
		deeds_emitted.append("IllegalCasting")
		bounty_incurred = int(leg["base_fine"])
		st["bounty_accrued"] = int(st["bounty_accrued"]) + bounty_incurred
		_push_slot_deed(
			slot,
			"IllegalCasting",
			settlement_id,
			"Unlawful Mind Magic (%s) in %s jurisdiction against %s." % [String(spec["label"]), String(leg["law_regime"]), target_name],
			{"witnessed": true, "traced_to_player": true}
		)

	if is_coercive and (is_unlawful or witnessed_by_others or target_resisted):
		deeds_emitted.append("Bewitch")
		_push_slot_deed(
			slot,
			"Bewitch",
			settlement_id,
			"Coercive %s cast upon %s (%s)." % [String(spec["label"]), target_name, "resisted" if target_resisted else "swayed"],
			{"is_actor": true, "witnessed": witnessed_by_others or target_aware}
		)

	if not deeds_emitted.is_empty():
		(st["unlawful_deeds"] as Array).append({
			"cast_id": cast_id,
			"spell_form": spell_form,
			"target_id": target_id,
			"region_id": region_id,
			"deeds": deeds_emitted.duplicate(),
			"bounty": bounty_incurred,
			"tick": current_tick,
		})

	var record := {
		"cast_id": cast_id,
		"slot": slot,
		"spell_form": spell_form,
		"target_id": target_id,
		"target_name": target_name,
		"region_id": region_id,
		"settlement_id": settlement_id,
		"law_regime": String(leg["law_regime"]),
		"is_unlawful": is_unlawful,
		"legality_reason": String(leg["reason"]),
		"willpower_score": int(will["willpower_score"]),
		"save_roll": save_roll,
		"save_total": save_total,
		"caster_power": caster_power,
		"target_resisted": target_resisted,
		"succeeded": not target_resisted,
		"backlash_triggered": backlash_triggered,
		"backlash_severity": backlash_severity,
		"strain_after": int(st["mental_strain"]),
		"backlash_stun_ticks": stun_ticks,
		"witnessed": witnessed_by_others,
		"target_aware": target_aware,
		"deeds_emitted": deeds_emitted,
		"bounty_incurred": bounty_incurred,
		"tick": current_tick,
	}
	cast_log.append(record)
	if cast_log.size() > 256:
		cast_log.pop_front()

	return {
		"ok": true,
		"cast_id": cast_id,
		"succeeded": not target_resisted,
		"target_resisted": target_resisted,
		"willpower": will,
		"save_roll": save_roll,
		"save_total": save_total,
		"caster_power": caster_power,
		"law_regime": String(leg["law_regime"]),
		"is_unlawful": is_unlawful,
		"legality_reason": String(leg["reason"]),
		"witnessed": witnessed_by_others,
		"target_aware": target_aware,
		"backlash_triggered": backlash_triggered,
		"backlash_severity": backlash_severity,
		"mental_strain": int(st["mental_strain"]),
		"backlash_stun_ticks": stun_ticks,
		"deeds_emitted": deeds_emitted,
		"bounty_incurred": bounty_incurred,
		"record": record.duplicate(true),
	}


func recover_strain(slot: int, ticks: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if ticks < 0:
		return {"ok": false, "error": "negative_ticks"}
	var st: Dictionary = _slots[slot]
	var cur_stun := int(st["backlash_stun_ticks"])
	st["backlash_stun_ticks"] = maxi(0, cur_stun - ticks)
	var strain_drop := int(ticks / 15)
	st["mental_strain"] = maxi(0, int(st["mental_strain"]) - strain_drop)
	return {
		"ok": true,
		"slot": slot,
		"mental_strain": int(st["mental_strain"]),
		"backlash_stun_ticks": int(st["backlash_stun_ticks"]),
	}


func _push_slot_deed(slot: int, deed_kind: String, settlement_id: int, text: String, extra: Dictionary = {}) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot):
		return "no_feed"
	_notice_seq += 1
	var ctx := {
		"event_id": (0x62 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 5) * 1000,
		"importance": 0.80,
		"player_caused": true,
		"is_actor": true,
		"witnessed": true,
		"text": text,
	}
	for k in extra.keys():
		ctx[k] = extra[k]
	var res := notice_feed.push_deed(slot, deed_kind, ctx)
	return String(res.get("routed", "failed"))


# ==============================================================================
# CommandOps DISPATCH
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var args: Dictionary = cmd.args
	match cmd.op:
		&"pm14_mind_cast":
			return cast_mind_spell(
				cmd.slot,
				String(args["spell_form"]),
				args["target"] as Dictionary,
				int(args["region_id"]),
				args.get("context", {}) as Dictionary
			)
		&"pm14_mind_recover":
			return recover_strain(cmd.slot, int(args["ticks"]))
		&"pm14_mind_set_law":
			return set_region_law(int(args["region_id"]), String(args["law_regime"]))
		&"pm14_mind_grant_licence":
			return grant_licence(cmd.slot, int(args["region_id"]))
		_:
			return {"ok": false, "error": "unsupported_mind_op:%s" % String(cmd.op)}


# ==============================================================================
# DETERMINISTIC HASH & LOSSLESS $i64 PERSISTENCE (export_state_dict / import_state_dict)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


func export_state_dict(include_checksum: bool = true) -> Dictionary:
	var laws_out := {}
	for rid: int in _sorted_int_keys(region_laws):
		laws_out[RealmRng.to_hex64(rid)] = String(region_laws[rid])

	var eff_out: Array = []
	for tid: int in _sorted_int_keys(active_effects):
		var e: Dictionary = active_effects[tid]
		eff_out.append({
			"cast_id_i64": RealmRng.to_hex64(int(e["cast_id"])),
			"slot": int(e["slot"]),
			"spell_form": String(e["spell_form"]),
			"effect_tag": String(e["effect_tag"]),
			"target_id_i64": RealmRng.to_hex64(tid),
			"target_name": String(e["target_name"]),
			"applied_tick_i64": RealmRng.to_hex64(int(e["applied_tick"])),
			"expires_tick_i64": RealmRng.to_hex64(int(e["expires_tick"])),
		})

	var log_out: Array = []
	for c: Dictionary in cast_log:
		log_out.append({
			"cast_id_i64": RealmRng.to_hex64(int(c["cast_id"])),
			"slot": int(c["slot"]),
			"spell_form": String(c["spell_form"]),
			"target_id_i64": RealmRng.to_hex64(int(c["target_id"])),
			"target_name": String(c["target_name"]),
			"region_id_i64": RealmRng.to_hex64(int(c["region_id"])),
			"settlement_id_i64": RealmRng.to_hex64(int(c["settlement_id"])),
			"law_regime": String(c["law_regime"]),
			"is_unlawful": bool(c["is_unlawful"]),
			"legality_reason": String(c["legality_reason"]),
			"willpower_score": int(c["willpower_score"]),
			"save_roll": int(c["save_roll"]),
			"save_total": int(c["save_total"]),
			"caster_power": int(c["caster_power"]),
			"target_resisted": bool(c["target_resisted"]),
			"succeeded": bool(c["succeeded"]),
			"backlash_triggered": bool(c["backlash_triggered"]),
			"backlash_severity": String(c["backlash_severity"]),
			"strain_after": int(c["strain_after"]),
			"backlash_stun_ticks": int(c["backlash_stun_ticks"]),
			"witnessed": bool(c["witnessed"]),
			"target_aware": bool(c["target_aware"]),
			"deeds_emitted": (c["deeds_emitted"] as Array).duplicate(),
			"bounty_incurred": int(c["bounty_incurred"]),
			"tick_i64": RealmRng.to_hex64(int(c["tick"])),
		})

	var slots_out := {}
	for s: int in active_slots():
		var st: Dictionary = _slots[s]
		var lic_hex: Array = []
		for r in (st["licenced_regions"] as Array):
			lic_hex.append(RealmRng.to_hex64(int(r)))
		var ud_out: Array = []
		for ud_v in (st["unlawful_deeds"] as Array):
			var ud: Dictionary = ud_v
			ud_out.append({
				"cast_id_i64": RealmRng.to_hex64(int(ud["cast_id"])),
				"spell_form": String(ud["spell_form"]),
				"target_id_i64": RealmRng.to_hex64(int(ud["target_id"])),
				"region_id_i64": RealmRng.to_hex64(int(ud["region_id"])),
				"deeds": (ud["deeds"] as Array).duplicate(),
				"bounty": int(ud["bounty"]),
				"tick_i64": RealmRng.to_hex64(int(ud["tick"])),
			})
		slots_out[str(s)] = {
			"slot": s,
			"mind_skill": int(st["mind_skill"]),
			"caster_rank": int(st["caster_rank"]),
			"mental_strain": int(st["mental_strain"]),
			"backlash_stun_ticks": int(st["backlash_stun_ticks"]),
			"backlash_count": int(st["backlash_count"]),
			"licenced_regions_i64": lic_hex,
			"cast_count": int(st["cast_count"]),
			"succeeded_count": int(st["succeeded_count"]),
			"resisted_count": int(st["resisted_count"]),
			"unlawful_deeds": ud_out,
			"bounty_accrued": int(st["bounty_accrued"]),
		}

	var body := {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"next_cast_serial": _next_cast_serial,
		"notice_seq": _notice_seq,
		"region_laws": laws_out,
		"active_effects": eff_out,
		"cast_log": log_out,
		"slots": slots_out,
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


func import_state_dict(snap: Variant, require_checksum: bool = true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_mind_format"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	if not bool(p_seed["ok"]) or not bool(p_tick["ok"]) or int(p_tick["value"]) < 0:
		return {"ok": false, "error": "invalid_header_hex64"}

	var new_laws: Dictionary = {}
	if not (d.get("region_laws") is Dictionary):
		return {"ok": false, "error": "missing_region_laws"}
	for rk in (d["region_laws"] as Dictionary).keys():
		var pr := RealmRng.from_hex64(String(rk))
		if not bool(pr["ok"]):
			return {"ok": false, "error": "invalid_region_law_hex64"}
		var norm := normalize_law_regime(String((d["region_laws"] as Dictionary)[rk]))
		if norm == "":
			return {"ok": false, "error": "invalid_law_regime_value"}
		new_laws[int(pr["value"])] = norm

	var new_eff: Dictionary = {}
	for ev_v in (d.get("active_effects", []) as Array):
		var ed: Dictionary = ev_v
		var pcid := RealmRng.from_hex64(ed.get("cast_id_i64", null))
		var ptid := RealmRng.from_hex64(ed.get("target_id_i64", null))
		var pat := RealmRng.from_hex64(ed.get("applied_tick_i64", null))
		var pet := RealmRng.from_hex64(ed.get("expires_tick_i64", null))
		if not (bool(pcid["ok"]) and bool(ptid["ok"]) and bool(pat["ok"]) and bool(pet["ok"])):
			return {"ok": false, "error": "invalid_effect_hex64"}
		var tid := int(ptid["value"])
		new_eff[tid] = {
			"cast_id": int(pcid["value"]),
			"slot": int(ed.get("slot", 0)),
			"spell_form": String(ed.get("spell_form", "")),
			"effect_tag": String(ed.get("effect_tag", "")),
			"target_id": tid,
			"target_name": String(ed.get("target_name", "")),
			"applied_tick": int(pat["value"]),
			"expires_tick": int(pet["value"]),
		}

	var new_log: Array[Dictionary] = []
	for cv in (d.get("cast_log", []) as Array):
		var cd: Dictionary = cv
		var pcid := RealmRng.from_hex64(cd.get("cast_id_i64", null))
		var ptid := RealmRng.from_hex64(cd.get("target_id_i64", null))
		var prid := RealmRng.from_hex64(cd.get("region_id_i64", null))
		var psid := RealmRng.from_hex64(cd.get("settlement_id_i64", null))
		var pt := RealmRng.from_hex64(cd.get("tick_i64", null))
		if not (bool(pcid["ok"]) and bool(ptid["ok"]) and bool(prid["ok"]) and bool(psid["ok"]) and bool(pt["ok"])):
			return {"ok": false, "error": "invalid_cast_log_hex64"}
		var dm: Array[String] = []
		for dv in (cd.get("deeds_emitted", []) as Array):
			dm.append(String(dv))
		new_log.append({
			"cast_id": int(pcid["value"]),
			"slot": int(cd.get("slot", 0)),
			"spell_form": String(cd.get("spell_form", "")),
			"target_id": int(ptid["value"]),
			"target_name": String(cd.get("target_name", "")),
			"region_id": int(prid["value"]),
			"settlement_id": int(psid["value"]),
			"law_regime": String(cd.get("law_regime", "")),
			"is_unlawful": bool(cd.get("is_unlawful", false)),
			"legality_reason": String(cd.get("legality_reason", "")),
			"willpower_score": int(cd.get("willpower_score", 0)),
			"save_roll": int(cd.get("save_roll", 0)),
			"save_total": int(cd.get("save_total", 0)),
			"caster_power": int(cd.get("caster_power", 0)),
			"target_resisted": bool(cd.get("target_resisted", false)),
			"succeeded": bool(cd.get("succeeded", false)),
			"backlash_triggered": bool(cd.get("backlash_triggered", false)),
			"backlash_severity": String(cd.get("backlash_severity", "none")),
			"strain_after": int(cd.get("strain_after", 0)),
			"backlash_stun_ticks": int(cd.get("backlash_stun_ticks", 0)),
			"witnessed": bool(cd.get("witnessed", false)),
			"target_aware": bool(cd.get("target_aware", false)),
			"deeds_emitted": dm,
			"bounty_incurred": int(cd.get("bounty_incurred", 0)),
			"tick": int(pt["value"]),
		})

	var new_slots: Dictionary = {}
	if not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing_slots"}
	for sk in (d["slots"] as Dictionary).keys():
		var sks := String(sk)
		if not sks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key"}
		var s := sks.to_int()
		if not is_valid_slot(s):
			return {"ok": false, "error": "slot_out_of_range"}
		var sd: Dictionary = (d["slots"] as Dictionary)[sk]
		var lic: Array[int] = []
		for r in (sd.get("licenced_regions_i64", []) as Array):
			var pr := RealmRng.from_hex64(r)
			if not bool(pr["ok"]):
				return {"ok": false, "error": "invalid_licence_hex64"}
			lic.append(int(pr["value"]))
		var uds: Array[Dictionary] = []
		for uv in (sd.get("unlawful_deeds", []) as Array):
			var ud: Dictionary = uv
			var pc := RealmRng.from_hex64(ud.get("cast_id_i64", null))
			var ptgt := RealmRng.from_hex64(ud.get("target_id_i64", null))
			var preg := RealmRng.from_hex64(ud.get("region_id_i64", null))
			var pt := RealmRng.from_hex64(ud.get("tick_i64", null))
			if not (bool(pc["ok"]) and bool(ptgt["ok"]) and bool(preg["ok"]) and bool(pt["ok"])):
				return {"ok": false, "error": "invalid_unlawful_deed_hex64"}
			uds.append({
				"cast_id": int(pc["value"]),
				"spell_form": String(ud.get("spell_form", "")),
				"target_id": int(ptgt["value"]),
				"region_id": int(preg["value"]),
				"deeds": (ud.get("deeds", []) as Array).duplicate(),
				"bounty": int(ud.get("bounty", 0)),
				"tick": int(pt["value"]),
			})
		new_slots[s] = {
			"slot": s,
			"mind_skill": int(sd.get("mind_skill", 24)),
			"caster_rank": int(sd.get("caster_rank", 2)),
			"mental_strain": int(sd.get("mental_strain", 0)),
			"backlash_stun_ticks": int(sd.get("backlash_stun_ticks", 0)),
			"backlash_count": int(sd.get("backlash_count", 0)),
			"licenced_regions": lic,
			"cast_count": int(sd.get("cast_count", 0)),
			"succeeded_count": int(sd.get("succeeded_count", 0)),
			"resisted_count": int(sd.get("resisted_count", 0)),
			"unlawful_deeds": uds,
			"bounty_accrued": int(sd.get("bounty_accrued", 0)),
		}

	# Atomic commit
	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	_next_cast_serial = maxi(1, int(d.get("next_cast_serial", 1)))
	_notice_seq = maxi(1, int(d.get("notice_seq", 1)))
	region_laws = new_laws
	active_effects = new_eff
	cast_log = new_log
	_slots = new_slots
	return {"ok": true, "error": ""}
