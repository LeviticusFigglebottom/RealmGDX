class_name M9CasterLawMorph
extends RefCounted
## M9 NPC Caster Law & Personality Gating + Deed-Driven Physical Morphology Engine (native in `game/`).
## Reads canonical `data/magic/{legality,npc_casters,substances}.json` via `DataRoot`.
##
## Part 1 — NPC Caster AI:
##   - Evaluates regional `magic_law` (`free`/`permitted`, `licensed`, `restricted`/`feared`, `outlawed`/`banned`),
##   - Personality traits (`boldness`/`bold`, `piety`/`pious`, `caution`, plus full 8-axis SIM_CONTRACT §7.1),
##   - Witness / guard presence, licence status, threat level, and `magic.npc_casters` knob.
##
## Part 2 — Morphology From Deeds:
##   - Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`) deed counters -> deterministic visible
##     physical markers, palette/glow overlays, and social NPC opinion modifiers.
##   - Cleanly gated by `content.gore` (`off`/`low`/`full`) and `magic.morphology` (aliased to canonical
##     `player.morphology`: `off`/`tint`/`full`).
## Lossless `$i64` persistence via `RealmRng`.

const SCHEMA_FORMAT := "m9_caster_law_morph/2"
const MAX_SLOT := 254

const LAW_ALIASES := {
	"free": "free",
	"permitted": "free",
	"licensed": "licensed",
	"restricted": "feared",
	"restricted_dark": "feared",
	"feared": "feared",
	"outlawed": "banned",
	"banned": "banned",
}

const VALID_GORE_MODES: Array[String] = ["off", "low", "full"]
const VALID_MORPH_MODES: Array[String] = ["off", "tint", "full"]
const VALID_NPC_CASTER_KNOBS: Array[String] = ["none", "law_abiding", "personality", "anyone"]

const VALID_DEEDS: Array[String] = [
	"fire_spells_cast",
	"cold_spells_cast",
	"charge_spells_cast",
	"water_spells_cast",
	"earth_spells_cast",
	"rot_corruptions",
	"sanctity_blessings",
	"heavy_kills",
	"scars_taken",
	"crimes_committed",
]

const MARKER_SPECS := [
	{
		"id": "ember_veined_hands",
		"label": "Ember-Veined Hands",
		"deed": "fire_spells_cast",
		"thresholds": [5, 15, 30],
		"palette_group": "hands_tint",
		"tint_hex": "#ff7a28",
		"glow_at_tier": 2,
		"overlay_slot": "hands",
		"geometry_overlay": "ember_vein_mesh",
		"gore_gated": false,
		"reaction_tags": ["pyromancer_mark", "fire_wary_villagers"],
		"description": "Soot-darkened knuckles traced with glowing ember veins from repeated Pyre casting.",
	},
	{
		"id": "frost_pallor",
		"label": "Frost Pallor",
		"deed": "cold_spells_cast",
		"thresholds": [5, 15, 30],
		"palette_group": "skin_tint",
		"tint_hex": "#b6e2f5",
		"glow_at_tier": 3,
		"overlay_slot": "face",
		"geometry_overlay": "rime_brow_crystals",
		"gore_gated": false,
		"reaction_tags": ["rime_touched"],
		"description": "Rime-chilled complexion with pale winter sheen along brow and fingertips.",
	},
	{
		"id": "storm_static_hair",
		"label": "Storm-Static Hair",
		"deed": "charge_spells_cast",
		"thresholds": [5, 15, 30],
		"palette_group": "hair_tint",
		"tint_hex": "#9ec6ff",
		"glow_at_tier": 2,
		"overlay_slot": "head",
		"geometry_overlay": "ozone_crown_strands",
		"gore_gated": false,
		"reaction_tags": ["storm_touched"],
		"description": "Ozone-charged silver streaks crackling faintly after heavy Tempest discharges.",
	},
	{
		"id": "blight_taint",
		"label": "Blight Taint",
		"deed": "rot_corruptions",
		"thresholds": [3, 8, 18],
		"palette_group": "arm_tint",
		"tint_hex": "#7ca82e",
		"glow_at_tier": 3,
		"overlay_slot": "arms",
		"geometry_overlay": "rot_vein_lesions",
		"gore_gated": true,
		"soft_when_gore_off": true,
		"reaction_tags": ["blight_feared", "pious_hostile", "cult_kinship"],
		"description": "Sickly green-veined forearms left by Canker and rot corruption.",
	},
	{
		"id": "hallowed_aura",
		"label": "Hallowed Aura",
		"deed": "sanctity_blessings",
		"thresholds": [5, 12, 25],
		"blocked_by_deed": "rot_corruptions",
		"blocked_by_min": 3,
		"palette_group": "aura_halo",
		"tint_hex": "#ffe078",
		"glow_at_tier": 1,
		"overlay_slot": "halo",
		"geometry_overlay": "litany_halo_ring",
		"gore_gated": false,
		"reaction_tags": ["pious_revered", "undead_repelled"],
		"description": "Warm golden Litany sheen (palette glow flag) that comforts the pious and repels undead.",
	},
	{
		"id": "battle_scarred_brow",
		"label": "Battle-Scarred Brow",
		"deed": "scars_taken",
		"thresholds": [3, 8, 15],
		"palette_group": "scar_stripe",
		"tint_hex": "#b87a74",
		"glow_at_tier": 99,
		"overlay_slot": "face",
		"geometry_overlay": "brow_scar_ridge",
		"gore_gated": true,
		"soft_when_gore_off": false,
		"reaction_tags": ["veteran_respected", "intimidating"],
		"description": "Jagged scar line across the brow marking hard melee survival.",
	},
	{
		"id": "iron_callus",
		"label": "Iron Callus & Broad Frame",
		"deed": "heavy_kills",
		"thresholds": [4, 12, 24],
		"palette_group": "shoulder_bulk",
		"tint_hex": "#8c7a68",
		"glow_at_tier": 99,
		"overlay_slot": "shoulders",
		"geometry_overlay": "broad_shoulder_bulk",
		"gore_gated": false,
		"reaction_tags": ["formidable_warrior", "bandit_wary"],
		"description": "Weathered bulk and heavy-grip calluses forged through decisive melee kills.",
	},
	{
		"id": "outlaw_brand",
		"label": "Outlaw Brand",
		"deed": "crimes_committed",
		"thresholds": [3, 8, 15],
		"palette_group": "brand_mark",
		"tint_hex": "#7a2c24",
		"glow_at_tier": 99,
		"overlay_slot": "cheek",
		"geometry_overlay": "cheek_brand_scar",
		"gore_gated": true,
		"soft_when_gore_off": false,
		"reaction_tags": ["guard_suspicious", "underworld_known"],
		"description": "Recognizable mark of infamy noted immediately by town watch and fences alike.",
	},
]

# Loaded canonical data
var regimes: Dictionary = {}
var archetypes: Dictionary = {}
var willingness_cfg: Dictionary = {}
var substances: Dictionary = {}

# Knobs
var content_gore: String = "low"
var morphology_mode: String = "tint"
var npc_casters_knob: String = "personality"
var knob_witch_hunts: float = 1.0
var knob_npc_cast_budget: int = 4

# Per-second Bubble NPC cast budget tracking (deterministic integer bucket)
var _npc_cast_bucket_sec: int = -1
var _npc_cast_bucket_used: int = 0

# Per-slot deed & morphology state
var _slots: Dictionary = {}  # int slot -> { "slot", "deeds": Dictionary, "look_rev": int }


func _init() -> void:
	load_data()


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func is_valid_int(v: Variant) -> bool:
	return v is int and not (v is bool)


static func _parse_slot_key(k: Variant) -> Dictionary:
	if k is int and not (k is bool):
		var iv := int(k)
		return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	if k is String or k is StringName:
		var s := String(k).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return {"ok": iv >= 0 and iv <= MAX_SLOT, "slot": iv}
	return {"ok": false, "slot": -1}


func load_data() -> Dictionary:
	regimes.clear()
	archetypes.clear()
	willingness_cfg.clear()
	substances.clear()

	var leg_doc: Variant = DataRoot.load_json("magic/legality.json")
	if leg_doc is Dictionary:
		regimes = ((leg_doc as Dictionary).get("regimes", {}) as Dictionary).duplicate(true)

	var npc_doc: Variant = DataRoot.load_json("magic/npc_casters.json")
	if npc_doc is Dictionary:
		willingness_cfg = ((npc_doc as Dictionary).get("willingness", {}) as Dictionary).duplicate(true)
		for a_v in (npc_doc as Dictionary).get("archetypes", []):
			if a_v is Dictionary:
				var a: Dictionary = a_v
				var aid := String(a.get("id", ""))
				if aid != "":
					archetypes[aid] = a

	var sub_doc: Variant = DataRoot.load_json("magic/substances.json")
	if sub_doc is Dictionary:
		for s_v in (sub_doc as Dictionary).get("substances", []):
			if s_v is Dictionary:
				var s: Dictionary = s_v
				var sid := String(s.get("id", ""))
				if sid != "":
					substances[sid] = s

	return {
		"ok": regimes.size() == 4 and archetypes.size() >= 10,
		"regimes": regimes.keys(),
		"archetypes_count": archetypes.size(),
	}


func apply_knobs(cfg: Dictionary) -> Dictionary:
	if cfg.has("content.gore"):
		var g := String(cfg["content.gore"]).strip_edges().to_lower()
		if not (g in VALID_GORE_MODES):
			return {"ok": false, "error": "invalid_content_gore", "value": g}
		content_gore = g
	if cfg.has("magic.morphology") or cfg.has("player.morphology"):
		var raw_m := String(cfg.get("magic.morphology", cfg.get("player.morphology", morphology_mode))).strip_edges().to_lower()
		if not (raw_m in VALID_MORPH_MODES):
			return {"ok": false, "error": "invalid_morphology_mode", "value": raw_m}
		morphology_mode = raw_m
	if cfg.has("magic.npc_casters"):
		var nc := String(cfg["magic.npc_casters"]).strip_edges().to_lower()
		if not (nc in VALID_NPC_CASTER_KNOBS):
			return {"ok": false, "error": "invalid_npc_casters_knob", "value": nc}
		npc_casters_knob = nc
	if cfg.has("magic.witch_hunts"):
		var raw_wh: Variant = cfg["magic.witch_hunts"]
		if (raw_wh is bool) or not (raw_wh is float or raw_wh is int) or not is_finite(float(raw_wh)):
			return {"ok": false, "error": "invalid_witch_hunts_knob", "value": raw_wh}
		knob_witch_hunts = clampf(float(raw_wh), 0.0, 3.0)
	if cfg.has("magic.npc_cast_budget"):
		var raw_nb: Variant = cfg["magic.npc_cast_budget"]
		if (raw_nb is bool) or not (raw_nb is int or raw_nb is float) or not is_finite(float(raw_nb)):
			return {"ok": false, "error": "invalid_npc_cast_budget_knob", "value": raw_nb}
		knob_npc_cast_budget = clampi(int(round(float(raw_nb))), 0, 16)
	return {
		"ok": true,
		"content.gore": content_gore,
		"magic.morphology": morphology_mode,
		"magic.npc_casters": npc_casters_knob,
		"magic.witch_hunts": knob_witch_hunts,
		"magic.npc_cast_budget": knob_npc_cast_budget,
	}


func reset_npc_cast_budget() -> void:
	_npc_cast_bucket_sec = -1
	_npc_cast_bucket_used = 0


func npc_casts_used_in_second(sec_bucket: int) -> int:
	if _npc_cast_bucket_sec != sec_bucket:
		return 0
	return _npc_cast_bucket_used


func can_npc_cast_in_second(sec_bucket: int) -> bool:
	if knob_npc_cast_budget <= 0:
		return false
	if _npc_cast_bucket_sec != sec_bucket:
		return true
	return _npc_cast_bucket_used < knob_npc_cast_budget


func consume_npc_cast_budget(sec_bucket: int) -> bool:
	if knob_npc_cast_budget <= 0:
		return false
	if _npc_cast_bucket_sec != sec_bucket:
		_npc_cast_bucket_sec = sec_bucket
		_npc_cast_bucket_used = 0
	if _npc_cast_bucket_used >= knob_npc_cast_budget:
		return false
	_npc_cast_bucket_used += 1
	return true


func evaluate_witch_hunt_risk(
	raw_regime: String,
	witnesses: int,
	guards_in_sight: bool,
	is_profane: bool = false
) -> Dictionary:
	var regime_id := canonical_regime(raw_regime)
	var seen := witnesses > 0 or guards_in_sight
	var base_bps := 0
	if regime_id == "banned" and seen:
		base_bps = 3500
	elif regime_id == "feared" and seen:
		base_bps = 2400
	elif regime_id == "licensed" and is_profane and seen:
		base_bps = 1500
	if guards_in_sight and base_bps > 0:
		base_bps += 1000
	if is_profane and base_bps > 0:
		base_bps += 1200
	var risk_bps := 0 if knob_witch_hunts <= 0.0 else clampi(int(round(float(base_bps) * knob_witch_hunts)), 0, 10000)
	return {
		"law_regime": regime_id,
		"witch_hunts_scale": snappedf(knob_witch_hunts, 0.001),
		"base_risk_bps": base_bps,
		"risk_bps": risk_bps,
		"escalation_enabled": risk_bps > 0,
	}


# ==============================================================================
# PART 1: NPC Caster AI Gated by Regional Law & Personality
# ==============================================================================

func canonical_regime(raw_regime: String) -> String:
	return String(LAW_ALIASES.get(raw_regime.strip_edges().to_lower(), ""))


func normalize_caster(caster: Dictionary) -> Dictionary:
	var traits_in: Dictionary = caster.get("traits", {}) if caster.get("traits", null) is Dictionary else {}
	var bold := clampi(int(traits_in.get("bold", traits_in.get("boldness", caster.get("bold", caster.get("boldness", 0))))), -100, 100)
	var pious := clampi(int(traits_in.get("pious", traits_in.get("piety", caster.get("pious", caster.get("piety", 0))))), -100, 100)
	var caution := clampi(int(traits_in.get("caution", caster.get("caution", 0))), -100, 100)

	var kind := clampi(int(traits_in.get("kind", caster.get("kind", 0))), -100, 100)
	if traits_in.has("cruel") or caster.has("cruel"):
		var cruel_v := clampi(int(traits_in.get("cruel", caster.get("cruel", 0))), -100, 100)
		if not traits_in.has("kind") and not caster.has("kind"):
			kind = -cruel_v

	var lawful := clampi(int(traits_in.get("lawful", caster.get("lawful", 0))), -100, 100)
	var honest := clampi(int(traits_in.get("honest", caster.get("honest", lawful))), -100, 100)
	var loyal := clampi(int(traits_in.get("loyal", caster.get("loyal", lawful))), -100, 100)
	var ambitious := clampi(int(traits_in.get("ambitious", caster.get("ambitious", 0))), -100, 100)
	var hot := clampi(int(traits_in.get("hot", caster.get("hot", -int(caution / 2)))), -100, 100)
	var greedy := clampi(int(traits_in.get("greedy", caster.get("greedy", 0))), -100, 100)

	var law_abiding := bool(caster.get("law_abiding", lawful >= 45 or (honest >= 45 and loyal >= 35) or caution >= 70))
	return {
		"id": str(caster.get("id", "npc_caster")),
		"name": str(caster.get("name", "NPC Caster")),
		"archetype": str(caster.get("archetype", "village_caster")),
		"has_licence": bool(caster.get("has_licence", false)),
		"law_abiding": law_abiding,
		"accept_outlaw_bounty": bool(caster.get("accept_outlaw_bounty", false)),
		"lawful": lawful,
		"caution": caution,
		"traits": {
			"bold": bold,
			"kind": kind,
			"honest": honest,
			"greedy": greedy,
			"pious": pious,
			"ambitious": ambitious,
			"loyal": loyal,
			"hot": hot,
		},
	}


func evaluate_cast(caster_raw: Dictionary, spell: Dictionary, context: Dictionary) -> Dictionary:
	var raw_law := String(context.get("magic_law", context.get("law_regime", "")))
	var regime_id := canonical_regime(raw_law)
	if regime_id == "" or not regimes.has(regime_id):
		return {"ok": false, "allowed": false, "error": "unknown_law_regime", "law_regime": raw_law}

	var raw_sub := String(spell.get("substance", ""))
	var substance := M9SpellComposer.normalize_school(raw_sub)
	if substance == "":
		substance = raw_sub.strip_edges().to_lower()
	if substance == "" or not substances.has(substance):
		return {"ok": false, "allowed": false, "error": "unknown_spell_substance", "substance": raw_sub}

	var caster := normalize_caster(caster_raw)
	if npc_casters_knob == "none":
		return {
			"ok": true,
			"allowed": false,
			"reason": "gated_by_knob",
			"caster_id": caster["id"],
			"substance": substance,
			"law_regime": regime_id,
			"bounty_incurred": 0,
			"deed_emitted": "",
		}

	var has_sec_bucket := context.has("second_bucket")
	var sec_bucket := int(context.get("second_bucket", -1))
	if has_sec_bucket and not can_npc_cast_in_second(sec_bucket):
		return {
			"ok": true,
			"allowed": false,
			"reason": "gated_by_cast_budget",
			"caster_id": caster["id"],
			"substance": substance,
			"law_regime": regime_id,
			"bounty_incurred": 0,
			"deed_emitted": "",
			"second_bucket": sec_bucket,
			"budget_cap": knob_npc_cast_budget,
			"budget_used": npc_casts_used_in_second(sec_bucket),
		}

	var traits: Dictionary = caster["traits"]
	var sub_row: Dictionary = substances[substance]
	var legality_class := String(spell.get("legality_class", sub_row.get("legality_base", "utility")))
	if bool(spell.get("profane", false)):
		legality_class = "forbidden"

	var regime: Dictionary = regimes[regime_id]
	var crime_classes: Array = regime.get("crime_classes", [])
	var is_illegal := false
	if "*" in crime_classes or legality_class in crime_classes:
		is_illegal = true
	elif "unlicensed:*" in crime_classes and not bool(caster["has_licence"]):
		is_illegal = true

	var witnesses := maxi(0, int(context.get("witness_count", context.get("witnesses", 0))))
	var guards_in_sight := bool(context.get("guards_in_sight", false))
	var seen := witnesses > 0 or guards_in_sight
	var threat := String(context.get("threat_level", "none"))
	var bystanders := maxi(witnesses, int(context.get("bystanders", 0)))

	var class_base_map: Dictionary = willingness_cfg.get("class_base", {})
	var base_w := float(class_base_map.get(legality_class, 0.0))

	var weights_map: Dictionary = willingness_cfg.get("default_weights", {})
	var class_weights: Dictionary = weights_map.get(legality_class, {})
	var trait_term := 0.0
	for tk: String in class_weights:
		trait_term += float(class_weights[tk]) * (float(traits.get(tk, 0)) / 100.0)

	var caution_v := int(caster["caution"])
	var caution_term := 0.0
	if caution_v > 0 and (is_illegal or legality_class in ["harmful", "destructive", "feared", "forbidden"]):
		caution_term = -0.35 * (float(caution_v) / 100.0) * (1.5 if seen else 0.75)

	var npc_pen_map: Dictionary = regime.get("npc_penalty", {})
	var raw_law_pen := float(npc_pen_map.get(legality_class, 0.0))
	if is_illegal and raw_law_pen == 0.0 and regime_id == "licensed":
		raw_law_pen = -0.5
	var guard_mult := 1.5 if guards_in_sight else 1.0
	var is_witch_hunt_regime := (regime_id == "feared" or regime_id == "banned")
	var witch_hunt_scale := knob_witch_hunts if (is_illegal and seen and is_witch_hunt_regime) else 1.0
	var law_term := raw_law_pen * guard_mult * witch_hunt_scale if seen else (raw_law_pen * 0.25 if bool(caster["law_abiding"]) else 0.0)

	var threat_term := 0.0
	if threat == "attacked":
		threat_term = 0.6
	elif threat == "cornered":
		threat_term = 1.0
	elif threat == "home_fire" and legality_class in ["benign", "utility"] and substance in ["water", "earth", "cold"]:
		threat_term = 0.4

	var crowd_term := 0.0
	if legality_class in ["harmful", "destructive"] and int(traits["kind"]) > -40:
		crowd_term = -0.3 * minf(float(bystanders), 5.0) / 5.0

	var w := base_w + trait_term + caution_term + law_term + threat_term + crowd_term

	# Hard moral gate for pious / lawful-kind casters against dark/rot magic
	var is_dark := substance == "rot" or legality_class in ["feared", "forbidden"] or bool(spell.get("profane", false))
	var pious_v := int(traits["pious"])
	var kind_v := int(traits["kind"])
	var bold_v := int(traits["bold"])
	var is_lawful_moral := bool(caster["law_abiding"]) or int(caster["lawful"]) >= 40

	if npc_casters_knob != "anyone" and is_dark and (pious_v >= 30 or (is_lawful_moral and kind_v >= 20)):
		return _cast_decision(false, "gated_by_personality", caster, substance, legality_class, regime_id, is_illegal, seen, witnesses, w, 0, "", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)

	var fine_map: Dictionary = regime.get("fine", {})
	var base_fine := int(fine_map.get(legality_class, fine_map.get("*", fine_map.get("unlicensed", 100))))

	if is_illegal:
		if npc_casters_knob == "law_abiding" or bool(caster["law_abiding"]):
			return _cast_decision(false, "gated_by_law", caster, substance, legality_class, regime_id, true, seen, witnesses, w, 0, "", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)
		if caution_v >= 55 and seen:
			return _cast_decision(false, "gated_by_caution", caster, substance, legality_class, regime_id, true, seen, witnesses, w, 0, "", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)
		var is_reckless_cruel := (kind_v <= -35 and bold_v >= 25) or npc_casters_knob == "anyone"
		if seen:
			var defies_witness := bool(caster["accept_outlaw_bounty"]) or (is_reckless_cruel and bold_v >= 65 and threat == "cornered") or npc_casters_knob == "anyone"
			if not defies_witness:
				return _cast_decision(false, "gated_by_law", caster, substance, legality_class, regime_id, true, true, witnesses, w, 0, "", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)
			if has_sec_bucket and not consume_npc_cast_budget(sec_bucket):
				return _cast_decision(false, "gated_by_cast_budget", caster, substance, legality_class, regime_id, true, true, witnesses, w, 0, "", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)
			var eff_bounty := base_fine
			var witch_trial_esc := false
			var witch_severity := 0.0
			if is_witch_hunt_regime:
				witch_severity = snappedf(knob_witch_hunts, 0.001)
				if is_equal_approx(knob_witch_hunts, 1.0):
					eff_bounty = base_fine
					witch_trial_esc = true
				elif knob_witch_hunts <= 0.0:
					eff_bounty = 0
					witch_trial_esc = false
				else:
					eff_bounty = maxi(0, int(round(float(base_fine) * knob_witch_hunts)))
					witch_trial_esc = true
			var dec := _cast_decision(true, "cast_defiant_outlaw", caster, substance, legality_class, regime_id, true, true, witnesses, w, eff_bounty, "IllegalCasting", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)
			dec["witch_trial_escalation"] = witch_trial_esc
			dec["witch_hunt_severity"] = witch_severity
			if has_sec_bucket:
				dec["second_bucket"] = sec_bucket
				dec["budget_cap"] = knob_npc_cast_budget
				dec["budget_used"] = npc_casts_used_in_second(sec_bucket)
			return dec
		var unwit_w := w + (0.65 if is_reckless_cruel else 0.0)
		if is_reckless_cruel and unwit_w > 0.0 and caution_v < 65:
			if has_sec_bucket and not consume_npc_cast_budget(sec_bucket):
				return _cast_decision(false, "gated_by_cast_budget", caster, substance, legality_class, regime_id, true, false, 0, unwit_w, 0, "", base_w, trait_term, caution_term, 0.0, threat_term, 0.0)
			var udec := _cast_decision(true, "cast_unwitnessed_defiance", caster, substance, legality_class, regime_id, true, false, 0, unwit_w, 0, "", base_w, trait_term, caution_term, 0.0, threat_term, 0.0)
			if has_sec_bucket:
				udec["second_bucket"] = sec_bucket
				udec["budget_cap"] = knob_npc_cast_budget
				udec["budget_used"] = npc_casts_used_in_second(sec_bucket)
			return udec
		return _cast_decision(false, "gated_by_law", caster, substance, legality_class, regime_id, true, false, 0, unwit_w, 0, "", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)

	var allowed := (w > 0.0) or npc_casters_knob == "anyone"
	if allowed and has_sec_bucket:
		if not consume_npc_cast_budget(sec_bucket):
			var bdec := _cast_decision(false, "gated_by_cast_budget", caster, substance, legality_class, regime_id, false, seen, witnesses, w, 0, "", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)
			bdec["second_bucket"] = sec_bucket
			bdec["budget_cap"] = knob_npc_cast_budget
			bdec["budget_used"] = npc_casts_used_in_second(sec_bucket)
			return bdec
	var pdec := _cast_decision(allowed, "cast_permitted" if allowed else "gated_by_personality", caster, substance, legality_class, regime_id, false, seen, witnesses, w, 0, "", base_w, trait_term, caution_term, law_term, threat_term, crowd_term)
	if has_sec_bucket:
		pdec["second_bucket"] = sec_bucket
		pdec["budget_cap"] = knob_npc_cast_budget
		pdec["budget_used"] = npc_casts_used_in_second(sec_bucket)
	return pdec


func _cast_decision(
	allowed: bool, reason: String, caster: Dictionary, substance: String, legality_class: String,
	regime_id: String, is_illegal: bool, seen: bool, witnesses: int, w: float,
	bounty: int, deed: String, base_w: float, trait_t: float, caution_t: float,
	law_t: float, threat_t: float, crowd_t: float
) -> Dictionary:
	return {
		"ok": true,
		"allowed": allowed,
		"reason": reason,
		"caster_id": caster["id"],
		"substance": substance,
		"legality_class": legality_class,
		"law_regime": regime_id,
		"is_illegal": is_illegal,
		"seen": seen,
		"witnesses": witnesses,
		"willingness": snappedf(w, 0.001),
		"bounty_incurred": bounty,
		"deed_emitted": deed,
		"breakdown": {
			"base": base_w, "trait": trait_t, "caution": caution_t,
			"law": law_t, "threat": threat_t, "crowd": crowd_t,
		},
	}


# ==============================================================================
# PART 2: Deed-Driven Physical Morphology (Gated by content.gore & magic.morphology)
# ==============================================================================

func register_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	var deeds := {}
	for d: String in VALID_DEEDS:
		deeds[d] = 0
	_slots[slot] = {"slot": slot, "deeds": deeds, "look_rev": 0, "marks": {}}
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	_slots.erase(slot)
	return {"ok": true}


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k in _slots:
		out.append(int(k))
	out.sort()
	return out


func record_spell_deed(slot: int, raw_substance: String, is_profane: bool = false, count: int = 1) -> Dictionary:
	var deed_kind := deed_of_spell(raw_substance, is_profane)
	return record_deed(slot, deed_kind, count) if deed_kind != "" else {"ok": false, "error": "unknown_spell_substance"}


## The deed a spell of this school is ("" for a school that is none).
static func deed_of_spell(raw_substance: String, is_profane: bool = false) -> String:
	var sub := M9SpellComposer.normalize_school(raw_substance)
	if sub == "":
		sub = raw_substance.strip_edges().to_lower()
	match sub:
		"heat": return "fire_spells_cast"
		"cold": return "cold_spells_cast"
		"charge": return "charge_spells_cast"
		"water": return "water_spells_cast"
		"earth": return "earth_spells_cast"
		"rot": return "rot_corruptions"
		"sanctity": return "rot_corruptions" if is_profane else "sanctity_blessings"
	return ""


## BodyMarks' own book for this slot, saved with it: mark -> {off, t, day, n} (ints). Empty for a slot that is not here.
func marks_of(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	var st: Dictionary = _slots[slot]
	if not st.has("marks"):
		st["marks"] = {}
	return st["marks"]


func record_deed(slot: int, deed_kind: String, count: Variant = 1) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not (deed_kind in VALID_DEEDS):
		return {"ok": false, "error": "unknown_deed_kind", "deed_kind": deed_kind}
	if not is_valid_int(count):
		return {"ok": false, "error": "invalid_deed_count"}
	var delta := int(count)
	if delta <= 0 or delta > 1000000:
		return {"ok": false, "error": "deed_count_out_of_range"}

	var st: Dictionary = _slots[slot]
	var deeds: Dictionary = st["deeds"]
	var old_markers: Array = evaluate_morphology(slot).get("marker_ids", [])
	var cur := int(deeds[deed_kind])
	if cur > RealmRng.INT64_MAX - delta:
		return {"ok": false, "error": "deed_counter_overflow"}
	deeds[deed_kind] = cur + delta

	var profile := evaluate_morphology(slot)
	if profile["marker_ids"] != old_markers:
		st["look_rev"] = int(st["look_rev"]) + 1
		profile["look_rev"] = int(st["look_rev"])
	return {"ok": true, "deed_kind": deed_kind, "new_total": int(deeds[deed_kind]), "morphology": profile}


func get_deeds(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot]["deeds"] as Dictionary).duplicate(true)


## Evaluates deterministic physical morphology markers gated cleanly by `content.gore` & `magic.morphology`.
func evaluate_morphology(slot: int, knob_overrides: Dictionary = {}) -> Dictionary:
	if not _slots.has(slot):
		return {}
	var st: Dictionary = _slots[slot]
	var deeds: Dictionary = st["deeds"]

	var eff_morph := String(knob_overrides.get("magic.morphology", knob_overrides.get("player.morphology", morphology_mode))).strip_edges().to_lower()
	var eff_gore := String(knob_overrides.get("content.gore", content_gore)).strip_edges().to_lower()
	if not (eff_morph in VALID_MORPH_MODES):
		eff_morph = morphology_mode
	if not (eff_gore in VALID_GORE_MODES):
		eff_gore = content_gore

	if eff_morph == "off":
		return {
			"slot": slot,
			"look_rev": int(st["look_rev"]),
			"morphology_mode": "off",
			"content_gore": eff_gore,
			"archetype_title": "Unmarked",
			"markers": [],
			"marker_ids": [],
			"suppressed_by_gore": [],
			"reaction_tags": [],
			"palette_overrides": {},
			"geometry_overlays": [],
			"aura_glow": false,
			"deeds": deeds.duplicate(true),
		}

	var markers: Array[Dictionary] = []
	var marker_ids: Array[String] = []
	var suppressed_by_gore: Array[String] = []
	var reaction_tags: Array[String] = []
	var palette_overrides := {}
	var geometry_overlays: Array[String] = []
	var aura_glow := false

	for spec: Dictionary in MARKER_SPECS:
		var deed_name := String(spec["deed"])
		var cnt := int(deeds.get(deed_name, 0))
		if spec.has("blocked_by_deed"):
			var blocker_cnt := int(deeds.get(String(spec["blocked_by_deed"]), 0))
			if blocker_cnt >= int(spec["blocked_by_min"]):
				continue
		var thrs: Array = spec["thresholds"]
		var tier := 0
		for i in thrs.size():
			if cnt >= int(thrs[i]):
				tier = i + 1
		if tier <= 0:
			continue

		var mid := String(spec["id"])
		var gore_gated := bool(spec.get("gore_gated", false))
		var soft_ok := bool(spec.get("soft_when_gore_off", false))
		if gore_gated and eff_gore == "off" and not soft_ok:
			suppressed_by_gore.append(mid)
			continue

		var gore_intensity := 0.0 if (gore_gated and eff_gore == "off") else (0.5 if (gore_gated and eff_gore == "low") else 1.0)
		var glow := tier >= int(spec["glow_at_tier"])
		if glow:
			aura_glow = true

		var geom := ""
		if eff_morph == "full" and not (gore_gated and eff_gore == "off"):
			geom = String(spec.get("geometry_overlay", ""))
			if geom != "":
				geometry_overlays.append(geom)

		markers.append({
			"id": mid,
			"label": String(spec["label"]),
			"tier": tier,
			"source_deed": deed_name,
			"source_count": cnt,
			"palette_group": String(spec["palette_group"]),
			"tint_hex": String(spec["tint_hex"]),
			"glow": glow,
			"overlay_slot": String(spec["overlay_slot"]),
			"geometry_overlay": geom,
			"gore_intensity": gore_intensity,
			"description": String(spec["description"]),
		})
		marker_ids.append(mid)
		palette_overrides[String(spec["overlay_slot"])] = {
			"group": String(spec["palette_group"]),
			"tint_hex": String(spec["tint_hex"]),
			"tier": tier,
			"glow": glow,
			"gore_intensity": gore_intensity,
		}
		for tag: String in (spec["reaction_tags"] as Array):
			if not (tag in reaction_tags):
				reaction_tags.append(tag)

	marker_ids.sort()
	suppressed_by_gore.sort()
	reaction_tags.sort()
	geometry_overlays.sort()

	var title := "Unmarked"
	if "hallowed_aura" in marker_ids and ("iron_callus" in marker_ids or "battle_scarred_brow" in marker_ids):
		title = "Hallowed Knight"
	elif "hallowed_aura" in marker_ids:
		title = "Consecrated Cantor"
	elif "blight_taint" in marker_ids and "ember_veined_hands" in marker_ids:
		title = "Ashen Rot-Raider"
	elif "blight_taint" in marker_ids:
		title = "Canker-Touched"
	elif "ember_veined_hands" in marker_ids:
		title = "Ember-Marked Pyromancer"
	elif "frost_pallor" in marker_ids:
		title = "Rime-Touched"
	elif "battle_scarred_brow" in marker_ids or "iron_callus" in marker_ids:
		title = "Scarred Veteran"
	elif "outlaw_brand" in marker_ids:
		title = "Branded Outlaw"
	elif not marker_ids.is_empty():
		title = String(markers[0]["label"])

	return {
		"slot": slot,
		"look_rev": int(st["look_rev"]),
		"morphology_mode": eff_morph,
		"content_gore": eff_gore,
		"archetype_title": title,
		"markers": markers,
		"marker_ids": marker_ids,
		"suppressed_by_gore": suppressed_by_gore,
		"reaction_tags": reaction_tags,
		"palette_overrides": palette_overrides,
		"geometry_overlays": geometry_overlays,
		"aura_glow": aura_glow,
		"deeds": deeds.duplicate(true),
	}


func compute_npc_reaction(slot: int, npc_traits: Dictionary, knob_overrides: Dictionary = {}) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var prof := evaluate_morphology(slot, knob_overrides)
	var tags: Array = prof["reaction_tags"]
	var pious := clampi(int(npc_traits.get("pious", npc_traits.get("piety", 0))), -100, 100)
	var kind := clampi(int(npc_traits.get("kind", 0)), -100, 100)
	var lawful := clampi(int(npc_traits.get("lawful", npc_traits.get("honest", 0))), -100, 100)
	var delta := 0

	if "pious_revered" in tags:
		delta += int(round(float(pious) * 0.45)) + (12 if pious >= 20 else 0)
	if "pious_hostile" in tags:
		delta -= int(round(maxf(0.0, float(pious)) * 0.55)) + (15 if pious >= 20 else 0)
		if pious <= -40:
			delta += 18
	if "fire_wary_villagers" in tags and kind >= 20:
		delta -= 10
	if "guard_suspicious" in tags:
		delta -= int(round(maxf(0.0, float(lawful)) * 0.40))
		if lawful <= -30:
			delta += 10
	if "veteran_respected" in tags:
		delta += 8

	var attitude := "neutral"
	if delta >= 20:
		attitude = "reverent"
	elif delta <= -25:
		attitude = "hostile"
	elif delta < -8:
		attitude = "wary"
	elif delta > 8:
		attitude = "respectful"

	return {
		"ok": true,
		"opinion_delta": delta,
		"attitude": attitude,
		"archetype_title": String(prof["archetype_title"]),
		"tags_seen": tags,
	}


# ------------------------------------------------------------------ Hashing & Lossless $i64 Persistence

func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	return RealmRng.hash_variant(_serialize_slot(slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func _serialize_slot(slot: int) -> Dictionary:
	var sd: Dictionary = (_slots[slot] as Dictionary).duplicate(true)
	sd["slot_i64"] = RealmRng.to_hex64(slot)
	return sd


func to_dict() -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		slots_out[str(s)] = _serialize_slot(s)
	return {
		"format": SCHEMA_FORMAT,
		"content_gore": content_gore,
		"morphology_mode": morphology_mode,
		"npc_casters_knob": npc_casters_knob,
		"witch_hunts_milli": clampi(int(round(knob_witch_hunts * 1000.0)), 0, 3000),
		"npc_cast_budget": knob_npc_cast_budget,
		"slots": slots_out,
	}


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_caster_law_morph_format"}
	var g := String(d.get("content_gore", "low"))
	var m := String(d.get("morphology_mode", "tint"))
	var nc := String(d.get("npc_casters_knob", "personality"))
	if not (g in VALID_GORE_MODES) or not (m in VALID_MORPH_MODES) or not (nc in VALID_NPC_CASTER_KNOBS):
		return {"ok": false, "error": "invalid_knob_values"}
	if not (d.get("slots", null) is Dictionary):
		return {"ok": false, "error": "missing_slots"}

	var new_slots := {}
	for k in (d["slots"] as Dictionary):
		var pk := _parse_slot_key(k)
		if not bool(pk["ok"]):
			return {"ok": false, "error": "invalid_slot_key"}
		var sv: Variant = (d["slots"] as Dictionary)[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "slot_not_dict"}
		var sd: Dictionary = (sv as Dictionary).duplicate(true)
		var slot_i := int(pk["slot"])
		var p_hex := RealmRng.from_hex64(sd.get("slot_i64", null))
		if not bool(p_hex["ok"]) or int(p_hex["value"]) != slot_i:
			return {"ok": false, "error": "slot_hex_mismatch"}
		sd.erase("slot_i64")
		if not (sd.get("deeds", null) is Dictionary):
			return {"ok": false, "error": "missing_deeds"}
		var deeds_clean := {}
		for dk: String in VALID_DEEDS:
			var dv: Variant = (sd["deeds"] as Dictionary).get(dk, 0)
			if not is_valid_int(dv) or int(dv) < 0:
				return {"ok": false, "error": "invalid_deed_val"}
			deeds_clean[dk] = int(dv)
		sd["slot"] = slot_i
		sd["deeds"] = deeds_clean
		sd["look_rev"] = int(sd.get("look_rev", 0))
		var marks := {}                       # (absent in an older save: nothing has worn off)
		if sd.get("marks", {}) is Dictionary:
			for mk: Variant in sd.get("marks", {}):
				if sd["marks"][mk] is Dictionary:
					var row := {}
					for f: String in ["off", "t", "day", "n"]:
						row[f] = maxi(-1 if f == "day" else 0, int(sd["marks"][mk].get(f, 0)))
					marks[String(mk)] = row
		sd["marks"] = marks
		new_slots[slot_i] = sd

	content_gore = g
	morphology_mode = m
	npc_casters_knob = nc
	knob_witch_hunts = clampf(float(int(d.get("witch_hunts_milli", 1000))) / 1000.0, 0.0, 3.0)
	knob_npc_cast_budget = clampi(int(d.get("npc_cast_budget", 4)), 0, 16)
	reset_npc_cast_budget()
	_slots = new_slots
	return {"ok": true}
