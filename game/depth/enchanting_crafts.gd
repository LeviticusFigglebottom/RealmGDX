class_name EnchantingReservedCrafts
extends RefCounted
## M13 Depth & Breadth — Enchanting, 6 Reserved Crafts & NPC Commissions (native in `game/depth/`).
## Features:
##   - Enchanting: binds M9 spell-school runes/wards (`M9SpellComposer`) onto canonical `ItemModel`s
##     in `ItemLedger` with charge pools, reagent costs, material affinity, and deterministic backlash
##     on mismatched material/school bindings.
##   - 6 Reserved Crafts: `weaving`, `dyeing` (authentic `CultureDress` + `VillagerPalette` dyes!),
##     `pottery`, `glass`, `carpentry`, `tanning` — ALL minting real deterministic `ItemModel`s into
##     canonical `ItemLedger` (`LDGR` SaveGame Format-3 compatible!).
##   - NPC Commissions: players place custom orders with NPC guild masters and collect finished
##     Maker's-Tag `ItemModel`s after Chronicle ticks elapse.
## Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`) with lossless `$i64` persistence via `RealmRng`.

const SCHEMA_FORMAT := "m13_enchanting_crafts/1"
const MAX_SLOT := 254

const RESERVED_CRAFTS: Array[String] = ["weaving", "dyeing", "pottery", "glass", "carpentry", "tanning"]
const ENCHANT_FORMS: Array[String] = ["rune", "ward"]

const SCHOOL_DEFAULT_REAGENTS := {
	"heat": "reagent.ember",
	"cold": "reagent.frost",
	"charge": "reagent.storm",
	"water": "reagent.salt",
	"earth": "reagent.stone",
	"rot": "reagent.rot",
	"sanctity": "reagent.incense",
}

const DYE_CATALOG := {
	"madder": {"label": "Madder Crimson", "hexes": ["#a8402e", "#8a3224", "#6c261c", "#4e1c14"], "fastness": 0.86, "prestige": 14},
	"woad": {"label": "Woad Blue", "hexes": ["#4a6a9a", "#3a5680", "#2c4466", "#1e324c"], "fastness": 0.88, "prestige": 15},
	"saffron": {"label": "Saffron Gold", "hexes": ["#e8b440", "#cc9830", "#a87a24", "#7e5a1a"], "fastness": 0.78, "prestige": 26},
	"indigo": {"label": "Deep Indigo", "hexes": ["#34407a", "#283262", "#1e264c", "#141a36"], "fastness": 0.92, "prestige": 22},
	"moss_dye": {"label": "Lichen Moss Green", "hexes": ["#6a7a3e", "#566432", "#424e26", "#30381c"], "fastness": 0.76, "prestige": 8},
	"hibiscus": {"label": "Hibiscus Rose", "hexes": ["#e0606a", "#c44a56", "#a03844", "#7a2a34"], "fastness": 0.74, "prestige": 18},
	"plum": {"label": "Tyrian Plum", "hexes": ["#7a4a6e", "#62385a", "#4a2a44", "#341c30"], "fastness": 0.90, "prestige": 28},
	"mustard": {"label": "Weld Ochre", "hexes": ["#b08a3a", "#94722c", "#765a20", "#584216"], "fastness": 0.80, "prestige": 10},
	"undyed": {"label": "Bleached Undyed", "hexes": ["#cfc2a4", "#b5a78a", "#978a70", "#766b56"], "fastness": 0.95, "prestige": 4},
	"tar": {"label": "Pitch Black", "hexes": ["#34302a", "#2a2622", "#221e1a", "#1a1714"], "fastness": 0.96, "prestige": 6},
}

const WEAVE_CATALOG := {
	"fibers": {"flax_linen": {"mass": 0.45, "dur": 160, "q_bonus": 10}, "sheep_wool": {"mass": 0.65, "dur": 200, "q_bonus": 12}, "hemp_canvas": {"mass": 0.85, "dur": 260, "q_bonus": 6}, "silk_thread": {"mass": 0.30, "dur": 150, "q_bonus": 26}},
	"patterns": {"plain": {"q_bonus": 0, "label": "Plain-Woven"}, "twill": {"q_bonus": 10, "label": "Twill"}, "herringbone": {"q_bonus": 16, "label": "Herringbone"}, "damask": {"q_bonus": 24, "label": "Damask"}},
	"products": {"cloth_bolt": {"kg": 1.6, "vol": 2.4, "label": "Cloth Bolt"}, "travel_cloak": {"kg": 1.4, "vol": 2.2, "label": "Travel Cloak"}, "ship_sail": {"kg": 9.5, "vol": 8.0, "bulky": true, "label": "Square Sail"}, "guild_banner": {"kg": 1.2, "vol": 1.8, "label": "Guild Banner"}, "tapestry": {"kg": 3.2, "vol": 3.5, "label": "Wall Tapestry"}},
}

const POTTERY_CATALOG := {
	"clays": {"red_clay": {"dur": 120, "heat_r": 0.72, "q_bonus": 8}, "river_silt": {"dur": 95, "heat_r": 0.62, "q_bonus": 2}, "kaolin": {"dur": 180, "heat_r": 0.94, "q_bonus": 24}, "fireclay": {"dur": 210, "heat_r": 0.98, "q_bonus": 18}},
	"glazes": {"unglazed": {"waterproof": false, "q_bonus": 0, "hex": "#8a4e2e"}, "tin_white": {"waterproof": true, "q_bonus": 14, "hex": "#ece4d2"}, "cobalt_blue": {"waterproof": true, "q_bonus": 22, "hex": "#3a5680"}, "ochre_slip": {"waterproof": true, "q_bonus": 10, "hex": "#c8843a"}, "salt_glaze": {"waterproof": true, "q_bonus": 16, "hex": "#7a7268"}, "verdigris_ash": {"waterproof": true, "q_bonus": 18, "hex": "#3e6a5a"}},
	"kilns": {"pit_kiln": {"temp_c": 820, "q_bonus": 4}, "updraft_kiln": {"temp_c": 1080, "q_bonus": 14}, "stoneware_kiln": {"temp_c": 1280, "q_bonus": 24}},
	"products": {"amphora": {"kg": 2.4, "vol": 4.2, "label": "Amphora"}, "pitcher": {"kg": 1.1, "vol": 1.6, "label": "Glazed Pitcher"}, "glazed_bowl": {"kg": 0.7, "vol": 0.9, "label": "Table Bowl"}, "oil_lamp": {"kg": 0.5, "vol": 0.6, "label": "Clay Oil Lamp"}, "crucible": {"kg": 1.5, "vol": 1.4, "label": "Smelter Crucible"}, "storage_jar": {"kg": 3.4, "vol": 5.5, "label": "Larder Jar"}},
}

const GLASS_CATALOG := {
	"batches": {"clear_silica": {"clarity": 0.94, "q_bonus": 22}, "forest_waldglas": {"clarity": 0.76, "q_bonus": 10}, "cobalt_tint": {"clarity": 0.84, "q_bonus": 18}, "amber_tint": {"clarity": 0.80, "q_bonus": 14}},
	"fluxes": {"potash": {"dur": 90, "q_bonus": 8}, "soda_ash": {"dur": 120, "q_bonus": 16}, "lead_oxide": {"dur": 145, "q_bonus": 24}},
	"products": {"crown_window": {"kg": 2.1, "vol": 2.6, "label": "Crown Window Pane"}, "alchemical_vial": {"kg": 0.25, "vol": 0.35, "label": "Blown Alchemical Vial"}, "spyglass_lens": {"kg": 0.35, "vol": 0.4, "label": "Ground Spyglass Lens"}, "lantern_globe": {"kg": 0.8, "vol": 1.2, "label": "Lantern Glass Globe"}, "stained_pane": {"kg": 2.4, "vol": 2.8, "label": "Stained Lattice Pane"}},
}

const CARPENTRY_CATALOG := {
	"timbers": {"oak": {"dur": 340, "density": 1.15, "q_bonus": 18}, "ash": {"dur": 310, "density": 1.0, "q_bonus": 16}, "pine": {"dur": 210, "density": 0.78, "q_bonus": 6}, "birch": {"dur": 250, "density": 0.90, "q_bonus": 10}, "yew": {"dur": 320, "density": 1.05, "q_bonus": 24}},
	"joineries": {"butt_pegged": {"q_bonus": 4, "dur_mult": 0.92}, "mortise_tenon": {"q_bonus": 16, "dur_mult": 1.18}, "dovetail": {"q_bonus": 22, "dur_mult": 1.24}, "steam_bent": {"q_bonus": 18, "dur_mult": 1.12}, "lathe_turned": {"q_bonus": 14, "dur_mult": 1.06}},
	"products": {"oak_chest": {"kg": 7.5, "vol": 9.0, "bulky": true, "label": "Banded Chest"}, "wagon_wheel": {"kg": 6.2, "vol": 7.0, "bulky": true, "label": "Spoked Wheel"}, "trestle_table": {"kg": 9.0, "vol": 11.0, "bulky": true, "label": "Trestle Table"}, "carved_staff": {"kg": 1.3, "vol": 1.8, "bulky": true, "label": "Carved Staff"}, "ship_oar": {"kg": 3.8, "vol": 4.8, "bulky": true, "label": "Longship Oar"}, "loom_frame": {"kg": 6.8, "vol": 8.5, "bulky": true, "label": "Heddle Loom Frame"}},
}

const TANNING_CATALOG := {
	"hides": {"calfskin": {"dur": 220, "supple": 0.92, "q_bonus": 18}, "oxhide": {"dur": 360, "supple": 0.72, "q_bonus": 16}, "deerskin": {"dur": 240, "supple": 0.96, "q_bonus": 20}, "sheepskin": {"dur": 170, "supple": 0.88, "q_bonus": 10}},
	"liquors": {"oak_bark": {"water_r": 0.78, "q_bonus": 16}, "alum_taw": {"water_r": 0.65, "q_bonus": 14}, "brain_oil": {"water_r": 0.88, "q_bonus": 20}, "smoke_cure": {"water_r": 0.82, "q_bonus": 12}},
	"products": {"bridle_leather": {"kg": 1.2, "vol": 1.4, "label": "Bridle & Reins"}, "parchment_folio": {"kg": 0.45, "vol": 0.6, "label": "Vellum Folio"}, "mount_harness": {"kg": 3.8, "vol": 4.0, "label": "Mount Harness"}, "saddle_leather": {"kg": 4.4, "vol": 4.8, "label": "War Saddle"}, "waterskin": {"kg": 0.55, "vol": 1.1, "label": "Oiled Waterskin"}, "buff_coat": {"kg": 3.2, "vol": 3.8, "label": "Cured Buff Coat"}},
}

const GUILD_MASTERS := {
	"weaver_master": {"maker_id": 71001, "name": "Master Astrid Loomwright", "guild": "Weavers' Guild", "craft": "weaving", "settlement": "Harrow Ford", "culture": "fjordfolk", "skill": 86.0, "lead_ticks": 1440, "fee_coin": 24},
	"dyer_master": {"maker_id": 71002, "name": "Mistress Maeve Woadvat", "guild": "Dyers' Guild", "craft": "dyeing", "settlement": "Harrow Ford", "culture": "hearthfolk", "skill": 88.0, "lead_ticks": 1080, "fee_coin": 20},
	"potter_master": {"maker_id": 71003, "name": "Master Corvin Kilnfire", "guild": "Potters' Guild", "craft": "pottery", "settlement": "Valenford", "culture": "imperial", "skill": 84.0, "lead_ticks": 1440, "fee_coin": 18},
	"glassblower_master": {"maker_id": 71004, "name": "Master Lucian Crownpane", "guild": "Glassmakers' Guild", "craft": "glass", "settlement": "Valenford", "culture": "imperial", "skill": 90.0, "lead_ticks": 2160, "fee_coin": 38},
	"carpenter_master": {"maker_id": 71005, "name": "Master Halvard Joiner", "guild": "Carpenters' Guild", "craft": "carpentry", "settlement": "Harrow Ford", "culture": "fjordfolk", "skill": 85.0, "lead_ticks": 1440, "fee_coin": 26},
	"tanner_master": {"maker_id": 71006, "name": "Mistress Bera Barkpit", "guild": "Tanners' Guild", "craft": "tanning", "settlement": "Harrow Ford", "culture": "clanfolk", "skill": 83.0, "lead_ticks": 1800, "fee_coin": 22},
	"enchanter_master": {"maker_id": 71007, "name": "Arch-Runesmith Aldric", "guild": "Arcane Enchanters", "craft": "enchanting", "settlement": "Valenford", "culture": "imperial", "skill": 92.0, "lead_ticks": 2880, "fee_coin": 55},
}

var world_seed: int = 1313
var current_tick: int = 1440
var current_year: int = 100

var craft_data: CraftingData
var item_ledger: ItemLedger
var spell_composer: M9SpellComposer

var _next_commission_id: int = 61001
var _next_seq: int = 1
var _slots: Dictionary = {}  # int slot -> slot enchanting/crafts/commissions dict


func _init(
	p_seed: int = 1313,
	p_craft_data: CraftingData = null,
	p_ledger: ItemLedger = null,
	p_composer: M9SpellComposer = null
) -> void:
	world_seed = p_seed
	craft_data = p_craft_data if p_craft_data != null else CraftingData.new()
	item_ledger = p_ledger if p_ledger != null else ItemLedger.new(craft_data, p_seed, current_year, current_tick)
	spell_composer = p_composer if p_composer != null else M9SpellComposer.new(p_seed)
	register_command_ops()


static func register_command_ops() -> void:
	CommandOps.register(&"m13_enchant_item", CommandOps.Route.SIM, ["item_id", "school", "form"])
	CommandOps.register(&"m13_discharge_enchant", CommandOps.Route.BUBBLE, ["item_id"])
	CommandOps.register(&"m13_craft_reserved", CommandOps.Route.SIM, ["craft", "spec"])
	CommandOps.register(&"m13_place_commission", CommandOps.Route.SIM, ["master_id", "craft", "spec"])
	CommandOps.register(&"m13_collect_commission", CommandOps.Route.SIM, ["commission_id"])


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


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


# ==============================================================================
# SLOT LIFECYCLE
# ==============================================================================

func register_slot(slot: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	var person_id := int(opts.get("person_id", 2000 + slot))
	var display_name := String(opts.get("name", "Artisan_%d" % slot))
	var settlement := String(opts.get("settlement", "Harrow Ford"))
	var culture := String(opts.get("culture", "fjordfolk"))
	var start_coin := int(opts.get("coin", 300))
	if not item_ledger.is_slot_active(slot):
		item_ledger.join_player(slot, person_id, display_name, settlement, culture, start_coin)
	if not spell_composer.has_slot(slot):
		spell_composer.register_slot(slot, opts)

	var reagents := {
		"reagent.ember": 4,
		"reagent.frost": 4,
		"reagent.storm": 4,
		"reagent.salt": 4,
		"reagent.stone": 4,
		"reagent.rot": 4,
		"reagent.incense": 4,
	}
	var skills := {"enchanting": float(opts.get("enchanting_skill", 62.0))}
	for c: String in RESERVED_CRAFTS:
		skills[c] = float(opts.get("%s_skill" % c, 58.0))

	_slots[slot] = {
		"slot": slot,
		"skills": skills,
		"reagents": reagents,
		"enchanted_item_ids": [],
		"crafted_item_ids": [],
		"backlash_count": 0,
		"backlash_log": [],
		"commissions": {},  # int commission_id -> commission dict
	}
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


func get_slot_state(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


func grant_reagent(slot: int, reagent_tag: String, count: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if count <= 0:
		return {"ok": false, "error": "invalid_reagent_count"}
	var rmap: Dictionary = _slots[slot]["reagents"]
	rmap[reagent_tag] = int(rmap.get(reagent_tag, 0)) + count
	return {"ok": true, "reagent": reagent_tag, "count": int(rmap[reagent_tag])}


func advance_chronicle_ticks(delta_ticks: int, chronicle_obj: Object = null) -> Dictionary:
	if delta_ticks < 0:
		return {"ok": false, "error": "negative_delta_ticks"}
	if chronicle_obj != null and chronicle_obj.has_method("get_tick") and chronicle_obj.has_method("run_to_tick"):
		var pre := int(chronicle_obj.call("get_tick"))
		chronicle_obj.call("run_to_tick", pre + delta_ticks)
		current_tick = maxi(current_tick + delta_ticks, int(chronicle_obj.call("get_tick")))
	else:
		current_tick += delta_ticks
	item_ledger.current_tick = maxi(item_ledger.current_tick, current_tick)
	spell_composer.current_tick = maxi(spell_composer.current_tick, current_tick)
	return {"ok": true, "current_tick": current_tick}


# ==============================================================================
# 1. ENCHANTING (M9 SPELL SCHOOLS ON ItemModel IN ItemLedger + BACKLASH)
# ==============================================================================

func _item_material_profile(item: ItemModel) -> Dictionary:
	var dom := String(item.craft_profile.get("dominant_material", "")).to_lower()
	if dom == "":
		dom = String(item.parts.get("primary", item.parts.get("fiber", item.parts.get("clay", item.parts.get("timber", item.parts.get("hide", item.parts.get("batch", ""))))))).to_lower()
	var mp: Dictionary = (item.craft_profile.get("matter_props", {}) as Dictionary)
	var is_metal := dom.contains("ferrous") or dom.contains("steel") or dom.contains("iron") or dom.contains("bronze") or dom.contains("copper") or dom.contains("silver") or dom.contains("gold") or float(mp.get("electric", 0.0)) >= 0.5
	var is_noble := dom.contains("silver") or dom.contains("gold") or dom.contains("noble") or float(mp.get("sanctity", 0.0)) >= 0.25
	var is_flammable := dom.contains("linen") or dom.contains("wool") or dom.contains("canvas") or dom.contains("silk") or dom.contains("wood") or dom.contains("oak") or dom.contains("pine") or dom.contains("ash") or dom.contains("birch") or dom.contains("leather") or dom.contains("hide") or dom.contains("calf") or dom.contains("oxhide") or dom.contains("parchment") or float(mp.get("fuel", 0.0)) > 0.0
	var is_mineral := dom.contains("clay") or dom.contains("kaolin") or dom.contains("silt") or dom.contains("stone") or dom.contains("silica") or dom.contains("glass") or item.template_kind in ["pottery", "glass"]
	var is_profane := ("cursed" in item.quirks) or ("profane" in item.quirks) or float(mp.get("sanctity", 0.0)) < -0.15
	return {
		"material": dom,
		"is_metal": is_metal,
		"is_noble": is_noble,
		"is_flammable": is_flammable,
		"is_mineral": is_mineral,
		"is_profane": is_profane,
		"template_kind": item.template_kind,
	}


func evaluate_material_affinity(item: ItemModel, school: String) -> Dictionary:
	var p := _item_material_profile(item)
	var affinity := 1.0
	var mismatch := false
	var reason := "balanced_vessel"

	match school:
		"heat":
			if bool(p["is_flammable"]):
				affinity = -0.85
				mismatch = true
				reason = "flammable_organic_ignition_mismatch"
			elif bool(p["is_metal"]) or bool(p["is_mineral"]):
				affinity = 1.30
				reason = "thermal_resilient_vessel"
		"charge":
			if bool(p["is_metal"]):
				affinity = 1.38
				reason = "conductive_metal_channel"
			elif bool(p["is_mineral"]) and not bool(p["is_metal"]):
				affinity = -0.70
				mismatch = true
				reason = "dielectric_ceramic_fracture_mismatch"
			elif bool(p["is_flammable"]):
				affinity = 0.72
				reason = "weak_insulator_channel"
		"sanctity":
			if bool(p["is_profane"]):
				affinity = -0.95
				mismatch = true
				reason = "profane_vessel_rejects_sanctity"
			elif bool(p["is_noble"]) or String(p["material"]).contains("oak") or String(p["template_kind"]) == "glass":
				affinity = 1.35
				reason = "consecrated_affinity"
		"rot":
			if bool(p["is_noble"]):
				affinity = -0.80
				mismatch = true
				reason = "noble_sanctity_repels_rot"
			else:
				affinity = 1.15
				reason = "blight_receptive"
		"cold":
			if bool(p["is_metal"]) or String(p["template_kind"]) == "glass" or String(p["material"]).contains("wool"):
				affinity = 1.22
				reason = "frost_retentive"
		"water":
			if String(p["template_kind"]) in ["pottery", "glass"] or bool(p["is_noble"]):
				affinity = 1.28
				reason = "tide_vessel_harmony"
			elif String(p["material"]).contains("bog_iron") or String(p["material"]).contains("iron"):
				affinity = 0.80
				reason = "oxidizing_iron_drag"
		"earth":
			if bool(p["is_mineral"]) or bool(p["is_metal"]) or String(p["template_kind"]) == "carpentry":
				affinity = 1.25
				reason = "stone_and_heartwood_anchor"

	return {
		"affinity": snappedf(affinity, 0.01),
		"mismatch": mismatch,
		"reason": reason,
		"material": String(p["material"]),
	}


func enchant_item(
	slot: int,
	item_id: int,
	raw_school: String,
	form: String = "rune",
	opts: Dictionary = {}
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var school := M9SpellComposer.normalize_school(raw_school)
	if school == "":
		return {"ok": false, "error": "unknown_spell_school", "school": raw_school}
	var f_id := form.strip_edges().to_lower()
	if not (f_id in ENCHANT_FORMS):
		return {"ok": false, "error": "invalid_enchant_form", "form": form}

	var item := item_ledger.get_item(slot, item_id)
	if item == null:
		return {"ok": false, "error": "item_not_in_slot_ledger", "item_id": item_id}
	if String(item.condition.get("state", "sound")) == "broken":
		return {"ok": false, "error": "cannot_enchant_broken_item"}

	var reagent_tag := String(opts.get("reagent", SCHOOL_DEFAULT_REAGENTS.get(school, "reagent.ember")))
	var st: Dictionary = _slots[slot]
	var rmap: Dictionary = st["reagents"]
	var reagent_cost := maxi(1, int(opts.get("reagent_cost", 1)))
	if int(rmap.get(reagent_tag, 0)) < reagent_cost:
		return {"ok": false, "error": "insufficient_reagent", "reagent": reagent_tag, "have": int(rmap.get(reagent_tag, 0)), "need": reagent_cost}

	# Compose canonical M9 rune/ward recipe so school/form/will cost agree with M9SpellComposer!
	var recipe := spell_composer.compose_spell(school, f_id, [], {"rank": clampi(int(opts.get("rank", 3)), 1, 5)})
	if not bool(recipe["ok"]):
		return recipe
	var will_cost := float(recipe["will_cost"])
	var caster_st := spell_composer.get_slot_state(slot)
	if float(caster_st.get("will", 0.0)) < will_cost:
		return {"ok": false, "error": "insufficient_will_for_enchant", "will": float(caster_st.get("will", 0.0)), "will_cost": will_cost}

	# Consume reagent & caster will before binding outcome
	rmap[reagent_tag] = int(rmap[reagent_tag]) - reagent_cost
	spell_composer.set_slot_will(slot, maxf(0.0, float(caster_st["will"]) - will_cost))

	var aff := evaluate_material_affinity(item, school)
	if bool(aff["mismatch"]):
		# Deterministic arcane backlash on mismatched material/school!
		_next_seq += 1
		var wear_hits := RealmRng.draw_int_range(world_seed, item_id, RealmRng.STREAM_MAG_BACKLASH, current_tick + slot * 13, _next_seq, 28, 56)
		var slot_ld := item_ledger.slot_state(slot)
		item.apply_wear(wear_hits, current_tick, current_year, int(slot_ld.get("person_id", 0)), String(slot_ld.get("name", "Enchanter")), String(slot_ld.get("settlement", "Harrow Ford")),
			"Arcane backlash binding %s %s (%s)" % [school, f_id, String(aff["reason"])])
		if school == "heat":
			item.condition["burned"] = true
		if not ("backlash_scarred" in item.quirks):
			item.quirks.append("backlash_scarred")
		st["backlash_count"] = int(st["backlash_count"]) + 1
		var bl_rec := {
			"tick": current_tick,
			"item_id": item_id,
			"school": school,
			"form": f_id,
			"reason": String(aff["reason"]),
			"wear_hits": wear_hits,
		}
		(st["backlash_log"] as Array).append(bl_rec)
		return {
			"ok": false,
			"backlash": true,
			"error": "material_school_backlash",
			"reason": String(aff["reason"]),
			"affinity": float(aff["affinity"]),
			"wear_hits": wear_hits,
			"item_state": String(item.condition["state"]),
		}

	var ench_skill := float((st["skills"] as Dictionary).get("enchanting", 60.0))
	var affinity_f := float(aff["affinity"])
	var max_charges := clampi(int(round((8.0 + ench_skill * 0.14) * affinity_f)), 4, 36)
	var power_mult := snappedf(clampf((0.85 + ench_skill / 160.0) * affinity_f, 0.7, 2.2), 0.001)
	var ench_data := {
		"school": school,
		"school_name": String(recipe["school_name"]),
		"form": f_id,
		"reagent": reagent_tag,
		"charges": max_charges,
		"max_charges": max_charges,
		"affinity": affinity_f,
		"affinity_reason": String(aff["reason"]),
		"power_mult": power_mult,
		"recipe_hash": String(recipe["recipe_hash"]),
		"bound_tick": current_tick,
		"enchanter_slot": slot,
	}
	item.craft_profile["enchantment"] = ench_data
	item.parts["enchant_school"] = school
	item.parts["enchant_form"] = f_id
	var q_tag := "enchant_%s_%s" % [school, f_id]
	if not (q_tag in item.quirks):
		item.quirks.append(q_tag)
	var slot_ld2 := item_ledger.slot_state(slot)
	item.record_event("enchanted", current_tick, current_year, int(slot_ld2.get("person_id", 0)), String(slot_ld2.get("name", "Enchanter")),
		String(slot_ld2.get("settlement", "Harrow Ford")),
		"Bound %s %s (%d charges, affinity=%.2f, power=%.2fx)" % [String(recipe["school_name"]), f_id, max_charges, affinity_f, power_mult])
	if item.custom_name == "":
		item.display_name = "%s of %s %s" % [item.display_name, String(recipe["school_name"]), f_id.capitalize()]

	var eids: Array = st["enchanted_item_ids"]
	if not (item_id in eids):
		eids.append(item_id)
	return {
		"ok": true,
		"backlash": false,
		"item_id": item_id,
		"display_name": item.display_name,
		"enchantment": ench_data.duplicate(true),
	}


func discharge_enchantment(slot: int, item_id: int, charges_used: int = 1) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if charges_used <= 0:
		return {"ok": false, "error": "invalid_charges_used"}
	var item := item_ledger.get_item(slot, item_id)
	if item == null:
		return {"ok": false, "error": "item_not_in_slot_ledger"}
	var ench_v: Variant = item.craft_profile.get("enchantment", null)
	if not (ench_v is Dictionary):
		return {"ok": false, "error": "item_not_enchanted"}
	var ench: Dictionary = ench_v
	var cur := int(ench.get("charges", 0))
	if cur < charges_used:
		return {"ok": false, "error": "enchantment_charges_depleted", "charges": cur}
	ench["charges"] = cur - charges_used
	return {
		"ok": true,
		"item_id": item_id,
		"school": String(ench["school"]),
		"form": String(ench["form"]),
		"power_mult": float(ench["power_mult"]),
		"charges_remaining": int(ench["charges"]),
		"max_charges": int(ench["max_charges"]),
	}


# ==============================================================================
# 2. ALL 6 RESERVED CRAFTS (WEAVING, DYEING, POTTERY, GLASS, CARPENTRY, TANNING)
# ==============================================================================

func craft_reserved_item(
	slot: int,
	craft_kind: String,
	spec: Dictionary,
	maker_override: Dictionary = {}
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var ck := craft_kind.strip_edges().to_lower()
	if not (ck in RESERVED_CRAFTS):
		return {"ok": false, "error": "unknown_reserved_craft", "craft": craft_kind}

	var st: Dictionary = _slots[slot]
	var ld_st := item_ledger.slot_state(slot)
	var skill := float(maker_override.get("skill", (st["skills"] as Dictionary).get(ck, 58.0)))
	var maker_id := int(maker_override.get("maker_id", ld_st.get("person_id", 2000 + slot)))
	var maker_name := String(maker_override.get("maker_name", ld_st.get("name", "Artisan_%d" % slot)))
	var settlement := String(maker_override.get("settlement", ld_st.get("settlement", "Harrow Ford")))
	var culture := String(spec.get("culture", maker_override.get("culture", ld_st.get("culture", "fjordfolk"))))

	_next_seq += 1
	var iid: int = item_ledger._alloc_item_id(slot)
	var var_bell := RealmRng.draw_bell(world_seed, iid, RealmRng.STREAM_CRF_VARIANCE, current_tick + slot * 7, 9.0, _next_seq)
	var craft_key := CraftProfile.hash64_variant({"craft": ck, "spec": spec, "culture": culture, "maker_id": maker_id, "seq": _next_seq})

	var it := ItemModel.new()
	it.item_id = iid
	it.craft_key = craft_key
	it.look_seed = CraftProfile.draw_u32(world_seed, craft_key, RealmRng.STREAM_CNT_ITEM_LOOK, 13)
	it.template_kind = ck
	it.craft_spec = spec.duplicate(true)
	it.maker_id = maker_id
	it.maker_name = maker_name
	it.origin_settlement = settlement
	it.origin_biome = String(spec.get("biome", "temperate_meadow"))
	it.crafted_year = current_year
	it.crafted_tick = current_tick
	it.owner_of_record = int(ld_st.get("person_id", maker_id))
	it.holder_id = int(ld_st.get("person_id", maker_id))
	it.last_referenced_tick = current_tick

	var q_raw := 95.0 + skill * 1.15 + var_bell
	var dur := 180
	var quirks: Array[String] = []
	var profile: Dictionary = {"ok": true, "domain": ck, "craft_key": craft_key}
	var matter_props: Dictionary = {}

	match ck:
		"weaving":
			var fiber := String(spec.get("fiber", "flax_linen"))
			var pattern := String(spec.get("pattern", "twill"))
			var prod := String(spec.get("product", "travel_cloak"))
			if not (WEAVE_CATALOG["fibers"] as Dictionary).has(fiber) or not (WEAVE_CATALOG["patterns"] as Dictionary).has(pattern) or not (WEAVE_CATALOG["products"] as Dictionary).has(prod):
				return {"ok": false, "error": "invalid_weaving_spec"}
			var frow: Dictionary = (WEAVE_CATALOG["fibers"] as Dictionary)[fiber]
			var prow: Dictionary = (WEAVE_CATALOG["patterns"] as Dictionary)[pattern]
			var pr: Dictionary = (WEAVE_CATALOG["products"] as Dictionary)[prod]
			q_raw += float(frow["q_bonus"]) + float(prow["q_bonus"])
			dur = int(frow["dur"])
			it.base_id = "weave.%s" % prod
			it.parts = {"fiber": fiber, "pattern": pattern, "primary": fiber}
			it.weight_kg = float(pr["kg"])
			it.volume_l = float(pr["vol"])
			it.bulky = bool(pr.get("bulky", false))
			it.display_name = "%s %s %s" % [String(prow["label"]), fiber.replace("_", " ").capitalize(), String(pr["label"])]
			it.process_summary = "Loom-woven %s in %s weave" % [fiber, pattern]
			matter_props = {"fuel": 1.0, "ignite": 240.0, "porosity": 0.65, "electric": 0.0}
			profile["dominant_material"] = fiber
			profile["fiber"] = fiber
			profile["pattern"] = pattern
			if pattern == "damask":
				quirks.append("figured_damask")

		"dyeing":
			var dye_id := String(spec.get("dye", "woad"))
			var mordant := String(spec.get("mordant", "alum"))
			var textile_base := String(spec.get("product", "travel_cloak"))
			if not DYE_CATALOG.has(dye_id):
				return {"ok": false, "error": "unknown_culture_dye", "dye": dye_id}
			var drow: Dictionary = DYE_CATALOG[dye_id]
			# Check authentic CultureDress dye match for culture prestige bonus!
			var c_dress := CultureDress.dress(StringName(culture))
			var culture_matched := _culture_uses_dye(c_dress, dye_id)
			var mordant_bonus := 14.0 if mordant in ["alum", "oak_gall"] else (10.0 if mordant in ["iron_vitriol", "ash_lye"] else 0.0)
			q_raw += float(drow["prestige"]) * 0.6 + mordant_bonus + (16.0 if culture_matched else 0.0)
			dur = 190
			var hexes: Array = (drow["hexes"] as Array).duplicate()
			# Pull live VillagerPalette hexes if present for exact rendering harmony
			if VillagerPalette.EXTRA.has(StringName(dye_id)):
				hexes = ((VillagerPalette.EXTRA[StringName(dye_id)] as Array)[0] as Array).duplicate()
			it.base_id = "dyed.%s.%s" % [dye_id, textile_base]
			it.parts = {"dye": dye_id, "mordant": mordant, "culture": culture, "primary": "linen"}
			it.weight_kg = 1.35
			it.volume_l = 2.0
			it.bulky = false
			it.display_name = "%s %s (%s)" % [String(drow["label"]), textile_base.replace("_", " ").capitalize(), culture.capitalize()]
			it.process_summary = "Vat-dyed in %s with %s mordant" % [dye_id, mordant]
			matter_props = {"fuel": 1.0, "ignite": 240.0, "porosity": 0.55, "electric": 0.0}
			profile["dominant_material"] = "linen"
			profile["dye_id"] = dye_id
			profile["palette_hexes"] = hexes
			profile["colorfastness"] = snappedf(minf(1.0, float(drow["fastness"]) + (0.06 if mordant == "alum" else 0.0)), 0.01)
			profile["culture_palette_match"] = culture_matched
			if culture_matched:
				quirks.append("culture_true_dye")

		"pottery":
			var clay := String(spec.get("clay", "red_clay"))
			var glaze := String(spec.get("glaze", "cobalt_blue"))
			var kiln := String(spec.get("kiln", "updraft_kiln"))
			var prod := String(spec.get("product", "amphora"))
			if not (POTTERY_CATALOG["clays"] as Dictionary).has(clay) or not (POTTERY_CATALOG["glazes"] as Dictionary).has(glaze) or not (POTTERY_CATALOG["kilns"] as Dictionary).has(kiln) or not (POTTERY_CATALOG["products"] as Dictionary).has(prod):
				return {"ok": false, "error": "invalid_pottery_spec"}
			var crow: Dictionary = (POTTERY_CATALOG["clays"] as Dictionary)[clay]
			var grow: Dictionary = (POTTERY_CATALOG["glazes"] as Dictionary)[glaze]
			var krow: Dictionary = (POTTERY_CATALOG["kilns"] as Dictionary)[kiln]
			var pr: Dictionary = (POTTERY_CATALOG["products"] as Dictionary)[prod]
			q_raw += float(crow["q_bonus"]) + float(grow["q_bonus"]) + float(krow["q_bonus"])
			dur = int(crow["dur"])
			it.base_id = "pottery.%s" % prod
			it.parts = {"clay": clay, "glaze": glaze, "kiln": kiln, "primary": clay}
			it.weight_kg = float(pr["kg"])
			it.volume_l = float(pr["vol"])
			it.display_name = "%s %s" % [glaze.replace("_", " ").capitalize(), String(pr["label"])]
			it.process_summary = "Wheel-thrown %s fired at %d C (%s)" % [clay, int(krow["temp_c"]), glaze]
			matter_props = {"fuel": 0.0, "ignite": 9999.0, "resist": 0.88, "electric": 0.0, "hardness": 0.72}
			profile["dominant_material"] = clay
			profile["glaze"] = glaze
			profile["glaze_hex"] = String(grow["hex"])
			profile["waterproof"] = bool(grow["waterproof"])
			profile["firing_temp_c"] = int(krow["temp_c"])
			if bool(grow["waterproof"]):
				quirks.append("vitrified_glaze")

		"glass":
			var batch := String(spec.get("batch", "clear_silica"))
			var flux := String(spec.get("flux", "soda_ash"))
			var prod := String(spec.get("product", "spyglass_lens"))
			var annealed := bool(spec.get("annealed", true))
			if not (GLASS_CATALOG["batches"] as Dictionary).has(batch) or not (GLASS_CATALOG["fluxes"] as Dictionary).has(flux) or not (GLASS_CATALOG["products"] as Dictionary).has(prod):
				return {"ok": false, "error": "invalid_glass_spec"}
			var brow: Dictionary = (GLASS_CATALOG["batches"] as Dictionary)[batch]
			var flrow: Dictionary = (GLASS_CATALOG["fluxes"] as Dictionary)[flux]
			var pr: Dictionary = (GLASS_CATALOG["products"] as Dictionary)[prod]
			q_raw += float(brow["q_bonus"]) + float(flrow["q_bonus"]) + (12.0 if annealed else -18.0)
			dur = int(flrow["dur"]) if annealed else maxi(30, int(flrow["dur"]) / 2)
			it.base_id = "glass.%s" % prod
			it.parts = {"batch": batch, "flux": flux, "primary": "glass"}
			it.weight_kg = float(pr["kg"])
			it.volume_l = float(pr["vol"])
			it.display_name = "%s %s" % [batch.replace("_", " ").capitalize(), String(pr["label"])]
			it.process_summary = "Furnace-blown %s with %s flux (%s)" % [batch, flux, "slow-annealed" if annealed else "unannealed"]
			matter_props = {"fuel": 0.0, "ignite": 9999.0, "resist": 0.94, "electric": 0.0, "hardness": 0.65}
			profile["dominant_material"] = "glass"
			profile["optical_clarity"] = float(brow["clarity"])
			profile["annealed"] = annealed
			if annealed and float(brow["clarity"]) >= 0.9:
				quirks.append("crystal_clarity")

		"carpentry":
			var timber := String(spec.get("timber", "oak"))
			var joinery := String(spec.get("joinery", "mortise_tenon"))
			var prod := String(spec.get("product", "oak_chest"))
			if not (CARPENTRY_CATALOG["timbers"] as Dictionary).has(timber) or not (CARPENTRY_CATALOG["joineries"] as Dictionary).has(joinery) or not (CARPENTRY_CATALOG["products"] as Dictionary).has(prod):
				return {"ok": false, "error": "invalid_carpentry_spec"}
			var trow: Dictionary = (CARPENTRY_CATALOG["timbers"] as Dictionary)[timber]
			var jrow: Dictionary = (CARPENTRY_CATALOG["joineries"] as Dictionary)[joinery]
			var pr: Dictionary = (CARPENTRY_CATALOG["products"] as Dictionary)[prod]
			q_raw += float(trow["q_bonus"]) + float(jrow["q_bonus"])
			dur = int(round(float(trow["dur"]) * float(jrow["dur_mult"])))
			it.base_id = "carpentry.%s" % prod
			it.parts = {"timber": timber, "joinery": joinery, "primary": timber}
			it.weight_kg = snappedf(float(pr["kg"]) * float(trow["density"]), 0.05)
			it.volume_l = float(pr["vol"])
			it.bulky = bool(pr.get("bulky", false))
			it.display_name = "%s %s (%s)" % [timber.capitalize(), String(pr["label"]), joinery.replace("_", "-")]
			it.process_summary = "Hand-joined %s via %s" % [timber, joinery]
			matter_props = {"fuel": 1.4, "ignite": 280.0, "resist": 0.55, "electric": 0.0, "hardness": 0.58}
			profile["dominant_material"] = timber
			profile["joinery"] = joinery
			if joinery in ["dovetail", "mortise_tenon"]:
				quirks.append("tight_joinery")

		"tanning":
			var hide := String(spec.get("hide", "oxhide"))
			var liquor := String(spec.get("liquor", "oak_bark"))
			var prod := String(spec.get("product", "mount_harness"))
			if not (TANNING_CATALOG["hides"] as Dictionary).has(hide) or not (TANNING_CATALOG["liquors"] as Dictionary).has(liquor) or not (TANNING_CATALOG["products"] as Dictionary).has(prod):
				return {"ok": false, "error": "invalid_tanning_spec"}
			var hrow: Dictionary = (TANNING_CATALOG["hides"] as Dictionary)[hide]
			var lrow: Dictionary = (TANNING_CATALOG["liquors"] as Dictionary)[liquor]
			var pr: Dictionary = (TANNING_CATALOG["products"] as Dictionary)[prod]
			q_raw += float(hrow["q_bonus"]) + float(lrow["q_bonus"])
			dur = int(hrow["dur"])
			it.base_id = "tanning.%s" % prod
			it.parts = {"hide": hide, "liquor": liquor, "primary": "leather"}
			it.weight_kg = float(pr["kg"])
			it.volume_l = float(pr["vol"])
			it.display_name = "%s-Cured %s %s" % [liquor.replace("_", " ").capitalize(), hide.capitalize(), String(pr["label"])]
			it.process_summary = "Pit-tanned %s in %s liquor" % [hide, liquor]
			matter_props = {"fuel": 0.9, "ignite": 290.0, "resist": 0.62, "porosity": 0.25, "electric": 0.0}
			profile["dominant_material"] = "leather"
			profile["water_resistance"] = float(lrow["water_r"])
			profile["suppleness"] = float(hrow["supple"])
			if float(lrow["water_r"]) >= 0.82:
				quirks.append("weatherproof_cure")

	var quality := clampi(int(round(q_raw)), 20, 255)
	var band := "masterwork" if quality >= 210 else ("fine" if quality >= 165 else ("common" if quality >= 110 else "rough"))
	profile["stats"] = {"quality": quality, "band": band, "durability_hits": dur, "mass_kg": it.weight_kg}
	profile["matter_props"] = matter_props
	if maker_override.has("makers_tag"):
		profile["makers_tag"] = String(maker_override["makers_tag"])
		quirks.append("guild_commissioned")
	if maker_override.has("inscription") and not String(maker_override["inscription"]).strip_edges().is_empty():
		profile["inscription"] = String(maker_override["inscription"]).strip_edges()

	it.craft_profile = profile
	it.quirks = quirks
	it.condition = {
		"durability_hits": dur,
		"max_durability_hits": dur,
		"state": "sound",
		"corrosion_steps": 0,
		"corrosion_material": "",
		"dents": 0,
		"soak": 0,
		"burned": false,
		"freshness": 255,
	}
	var ev_detail := "%s (q=%d %s)" % [it.process_summary, quality, band]
	if profile.has("makers_tag"):
		ev_detail += " | Maker's Tag: %s" % String(profile["makers_tag"])
	it.record_event("forged", current_tick, current_year, maker_id, maker_name, settlement, ev_detail)
	if quality >= 210:
		it.promote("masterwork_%s" % ck, current_tick, current_year, maker_id, maker_name, settlement)

	# Mint directly into canonical ItemLedger slot inventory & update encumbrance!
	(ld_st["items"] as Dictionary)[iid] = it
	item_ledger._recompute_encumbrance(ld_st)
	(st["crafted_item_ids"] as Array).append(iid)
	(st["skills"] as Dictionary)[ck] = snappedf(minf(100.0, float((st["skills"] as Dictionary).get(ck, 58.0)) + 0.8), 0.1)

	return {
		"ok": true,
		"craft": ck,
		"item_id": iid,
		"display_name": it.display_name,
		"quality": quality,
		"band": band,
		"makers_tag": String(profile.get("makers_tag", "")),
		"item": it,
	}


static func _culture_uses_dye(dress_dict: Dictionary, dye_id: String) -> bool:
	var tiers: Variant = dress_dict.get("tiers", {})
	if not (tiers is Dictionary):
		return false
	for tk in (tiers as Dictionary):
		var tval: Variant = (tiers as Dictionary)[tk]
		if not (tval is Dictionary):
			continue
		for part_k in (tval as Dictionary):
			var pmap: Variant = (tval as Dictionary)[part_k]
			if pmap is Dictionary and (pmap as Dictionary).has(dye_id):
				return true
	return false


# ==============================================================================
# 3. NPC COMMISSIONS (ESCROW + CHRONICLE TICK COMPLETION + MAKER'S-TAG ITEMS)
# ==============================================================================

func place_commission(
	slot: int,
	master_id: String,
	craft_kind: String,
	spec: Dictionary,
	custom_inscription: String = ""
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not GUILD_MASTERS.has(master_id):
		return {"ok": false, "error": "unknown_guild_master", "master_id": master_id}
	var gm: Dictionary = GUILD_MASTERS[master_id]
	var ck := craft_kind.strip_edges().to_lower()
	if String(gm["craft"]) != ck:
		return {"ok": false, "error": "master_craft_mismatch", "master_craft": String(gm["craft"]), "requested": ck}

	var ld_st := item_ledger.slot_state(slot)
	var fee := int(gm["fee_coin"])
	if int(ld_st.get("coin", 0)) < fee:
		return {"ok": false, "error": "insufficient_coin_for_commission", "coin": int(ld_st.get("coin", 0)), "fee": fee}

	ld_st["coin"] = int(ld_st["coin"]) - fee
	var ready_tick := current_tick + int(gm["lead_ticks"])
	var cid := open_commission(slot, {
		"master_id": master_id,
		"master_name": String(gm["name"]),
		"guild": String(gm["guild"]),
		"settlement": String(gm["settlement"]),
		"culture": String(gm["culture"]),
		"craft": ck,
		"spec": spec.duplicate(true),
		"inscription": custom_inscription.strip_edges(),
		"fee_paid": fee,
		"placed_tick": current_tick,
		"ready_tick": ready_tick,
	})
	return {
		"ok": true,
		"commission_id": cid,
		"master_name": String(gm["name"]),
		"fee_paid": fee,
		"placed_tick": current_tick,
		"ready_tick": ready_tick,
	}


## Books an order in the slot's commissions under a new id: {master_name, settlement, craft, spec, fee_paid, placed_tick,
## ready_tick, ...}. A maker who keeps his own place (the town's forge: StationCraft) books his here too, with `due_cp`
## still to pay; he charges, makes and hands over himself (close_commission). Returns the id.
func open_commission(slot: int, row: Dictionary) -> int:
	if not _slots.has(slot):
		return 0
	var cid := _next_commission_id
	_next_commission_id += 1
	var comm := row.duplicate(true)
	comm.merge({"commission_id": cid, "slot": slot, "status": "in_progress", "collected_item_id": 0}, true)  # in_progress | collected
	(_slots[slot]["commissions"] as Dictionary)[cid] = comm
	return cid


## The slot's commissions with the maker `master_id` not yet fetched, by id.
func open_commissions(slot: int, master_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _slots.has(slot):
		return out
	var ids := (_slots[slot]["commissions"] as Dictionary).keys()
	ids.sort()
	for cid: Variant in ids:
		var c: Dictionary = _slots[slot]["commissions"][cid]
		if String(c.get("master_id", "")) == master_id and String(c["status"]) != "collected":
			out.append(c.duplicate(true))
	return out


func close_commission(slot: int, commission_id: int, item_id: int) -> void:
	var comm: Dictionary = _slots[slot]["commissions"][commission_id]
	comm["fee_paid"] = int(comm.get("fee_paid", 0)) + int(comm.get("due_cp", 0))
	comm["due_cp"] = 0
	comm["status"] = "collected"
	comm["collected_item_id"] = item_id


func collect_commission(slot: int, commission_id: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var comms: Dictionary = _slots[slot]["commissions"]
	if not comms.has(commission_id):
		return {"ok": false, "error": "unknown_commission_id", "commission_id": commission_id}
	var comm: Dictionary = comms[commission_id]
	if String(comm["status"]) == "collected":
		return {"ok": false, "error": "commission_already_collected", "item_id": int(comm["collected_item_id"])}
	if not GUILD_MASTERS.has(String(comm["master_id"])):
		return {"ok": false, "error": "fetch_it_from_the_maker", "commission_id": commission_id}
	if current_tick < int(comm["ready_tick"]):
		return {
			"ok": false,
			"error": "commission_not_ready",
			"current_tick": current_tick,
			"ready_tick": int(comm["ready_tick"]),
			"ticks_remaining": int(comm["ready_tick"]) - current_tick,
		}

	var gm: Dictionary = GUILD_MASTERS[String(comm["master_id"])]
	var makers_tag := "%s · %s · %s · Yr %d" % [
		String(gm["name"]), String(gm["guild"]), String(gm["settlement"]), current_year
	]
	var craft_res := craft_reserved_item(slot, String(comm["craft"]), comm["spec"] as Dictionary, {
		"maker_id": int(gm["maker_id"]),
		"maker_name": String(gm["name"]),
		"settlement": String(gm["settlement"]),
		"culture": String(gm["culture"]),
		"skill": float(gm["skill"]),
		"makers_tag": makers_tag,
		"inscription": String(comm["inscription"]),
	})
	if not bool(craft_res["ok"]):
		return craft_res

	var iid := int(craft_res["item_id"])
	comm["status"] = "collected"
	comm["collected_item_id"] = iid
	return {
		"ok": true,
		"commission_id": commission_id,
		"item_id": iid,
		"display_name": String(craft_res["display_name"]),
		"makers_tag": makers_tag,
		"quality": int(craft_res["quality"]),
		"band": String(craft_res["band"]),
	}


func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_command"}
	var err := CommandOps.check_args(cmd.op, cmd.args)
	if err != "":
		return {"ok": false, "error": err}
	var a: Dictionary = cmd.args
	match cmd.op:
		&"m13_enchant_item":
			return enchant_item(cmd.slot, int(a["item_id"]), String(a["school"]), String(a["form"]), a)
		&"m13_discharge_enchant":
			return discharge_enchantment(cmd.slot, int(a["item_id"]), int(a.get("charges", 1)))
		&"m13_craft_reserved":
			return craft_reserved_item(cmd.slot, String(a["craft"]), a["spec"] as Dictionary)
		&"m13_place_commission":
			return place_commission(cmd.slot, String(a["master_id"]), String(a["craft"]), a["spec"] as Dictionary, String(a.get("inscription", "")))
		&"m13_collect_commission":
			return collect_commission(cmd.slot, int(a["commission_id"]))
		_:
			return {"ok": false, "error": "unsupported_crafts_op:%s" % String(cmd.op)}


# ==============================================================================
# DETERMINISTIC HASHING & LOSSLESS $i64 PERSISTENCE
# ==============================================================================

func _serialize_slot(slot: int) -> Dictionary:
	var st: Dictionary = _slots[slot]
	var eids_hex: Array[String] = []
	for id_v in (st["enchanted_item_ids"] as Array):
		eids_hex.append(RealmRng.to_hex64(int(id_v)))
	var cids_hex: Array[String] = []
	for id_v in (st["crafted_item_ids"] as Array):
		cids_hex.append(RealmRng.to_hex64(int(id_v)))
	var comms_out := {}
	var cm_ids: Array[int] = []
	for k in (st["commissions"] as Dictionary):
		cm_ids.append(int(k))
	cm_ids.sort()
	for cid: int in cm_ids:
		var cd: Dictionary = ((st["commissions"] as Dictionary)[cid] as Dictionary).duplicate(true)
		cd["commission_id_i64"] = RealmRng.to_hex64(cid)
		cd["placed_tick_i64"] = RealmRng.to_hex64(int(cd["placed_tick"]))
		cd["ready_tick_i64"] = RealmRng.to_hex64(int(cd["ready_tick"]))
		cd["collected_item_id_i64"] = RealmRng.to_hex64(int(cd["collected_item_id"]))
		cd.erase("collected_item_id")
		comms_out[str(cid)] = cd

	var bl_out: Array = []
	for b_v in (st["backlash_log"] as Array):
		var bd: Dictionary = (b_v as Dictionary).duplicate(true)
		bd["item_id_i64"] = RealmRng.to_hex64(int(bd["item_id"]))
		bd.erase("item_id")
		bl_out.append(bd)

	return {
		"slot_i64": RealmRng.to_hex64(slot),
		"skills": (st["skills"] as Dictionary).duplicate(true),
		"reagents": (st["reagents"] as Dictionary).duplicate(true),
		"enchanted_item_ids_i64": eids_hex,
		"crafted_item_ids_i64": cids_hex,
		"backlash_count": int(st["backlash_count"]),
		"backlash_log": bl_out,
		"commissions": comms_out,
	}


func slot_hash(slot: int) -> String:
	if not _slots.has(slot):
		return ""
	return RealmRng.hash_variant(_serialize_slot(slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_dict())


func to_dict() -> Dictionary:
	var slots_out := {}
	for s: int in active_slots():
		slots_out[str(s)] = _serialize_slot(s)
	return {
		"format": SCHEMA_FORMAT,
		"world_seed_i64": RealmRng.to_hex64(world_seed),
		"current_tick_i64": RealmRng.to_hex64(current_tick),
		"current_year": current_year,
		"next_commission_id_i64": RealmRng.to_hex64(_next_commission_id),
		"next_seq_i64": RealmRng.to_hex64(_next_seq),
		"slots": slots_out,
	}


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_crafts_format"}
	var p_seed := RealmRng.from_hex64(d.get("world_seed_i64", null))
	var p_tick := RealmRng.from_hex64(d.get("current_tick_i64", null))
	var p_ncid := RealmRng.from_hex64(d.get("next_commission_id_i64", null))
	var p_nseq := RealmRng.from_hex64(d.get("next_seq_i64", null))
	if not (bool(p_seed["ok"]) and bool(p_tick["ok"]) and bool(p_ncid["ok"]) and bool(p_nseq["ok"])):
		return {"ok": false, "error": "invalid_crafts_hex64"}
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
		var sd: Dictionary = sv
		var slot_i := int(pk["slot"])
		var p_shex := RealmRng.from_hex64(sd.get("slot_i64", null))
		if not bool(p_shex["ok"]) or int(p_shex["value"]) != slot_i:
			return {"ok": false, "error": "slot_hex_mismatch"}
		var eids: Array = []
		for eh in (sd.get("enchanted_item_ids_i64", []) as Array):
			var pe := RealmRng.from_hex64(eh)
			if not bool(pe["ok"]):
				return {"ok": false, "error": "enchanted_item_hex_invalid"}
			eids.append(int(pe["value"]))
		var cids: Array = []
		for ch in (sd.get("crafted_item_ids_i64", []) as Array):
			var pc := RealmRng.from_hex64(ch)
			if not bool(pc["ok"]):
				return {"ok": false, "error": "crafted_item_hex_invalid"}
			cids.append(int(pc["value"]))
		var comms_in: Dictionary = sd.get("commissions", {})
		var new_comms := {}
		for ck in comms_in:
			var cd: Dictionary = (comms_in[ck] as Dictionary).duplicate(true)
			var p_cid := RealmRng.from_hex64(cd.get("commission_id_i64", null))
			var p_pt := RealmRng.from_hex64(cd.get("placed_tick_i64", null))
			var p_rt := RealmRng.from_hex64(cd.get("ready_tick_i64", null))
			var p_ci := RealmRng.from_hex64(cd.get("collected_item_id_i64", null))
			if not (bool(p_cid["ok"]) and bool(p_pt["ok"]) and bool(p_rt["ok"]) and bool(p_ci["ok"])):
				return {"ok": false, "error": "commission_hex_invalid"}
			var cid := int(p_cid["value"])
			cd.erase("commission_id_i64")
			cd.erase("placed_tick_i64")
			cd.erase("ready_tick_i64")
			cd.erase("collected_item_id_i64")
			cd["commission_id"] = cid
			cd["placed_tick"] = int(p_pt["value"])
			cd["ready_tick"] = int(p_rt["value"])
			cd["collected_item_id"] = int(p_ci["value"])
			for ik: String in ["fee_paid", "due_cp", "cost_cp", "fair_cp", "settlement_id", "slot"]:
				if cd.has(ik):
					cd[ik] = int(cd[ik])
			new_comms[cid] = cd

		var bl_in: Array = sd.get("backlash_log", [])
		var new_bl: Array = []
		for bv in bl_in:
			var bd: Dictionary = (bv as Dictionary).duplicate(true)
			var p_bi := RealmRng.from_hex64(bd.get("item_id_i64", null))
			if not bool(p_bi["ok"]):
				return {"ok": false, "error": "backlash_hex_invalid"}
			bd.erase("item_id_i64")
			bd["item_id"] = int(p_bi["value"])
			bd["tick"] = int(bd.get("tick", 0))
			bd["wear_hits"] = int(bd.get("wear_hits", 0))
			new_bl.append(bd)

		var reag_out := {}
		for rk in (sd.get("reagents", {}) as Dictionary):
			reag_out[String(rk)] = int((sd["reagents"] as Dictionary)[rk])
		new_slots[slot_i] = {
			"slot": slot_i,
			"skills": (sd.get("skills", {}) as Dictionary).duplicate(true),
			"reagents": reag_out,
			"enchanted_item_ids": eids,
			"crafted_item_ids": cids,
			"backlash_count": int(sd.get("backlash_count", 0)),
			"backlash_log": new_bl,
			"commissions": new_comms,
		}

	world_seed = int(p_seed["value"])
	current_tick = int(p_tick["value"])
	current_year = int(d.get("current_year", 100))
	_next_commission_id = int(p_ncid["value"])
	_next_seq = int(p_nseq["value"])
	_slots = new_slots
	return {"ok": true}
