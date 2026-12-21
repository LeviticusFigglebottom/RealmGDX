class_name M9ArmourMaterials
extends RefCounted
## Armour-as-Materials Physics Engine for M9 (`GAME_PLAN.md §4.6`, native in `game/`).
## Derives armour resistances & systemic physical interactions directly from canonical
## `data/combat/gear_materials.json`, `data/combat/armour_pieces.json`,
## `data/magic/materials.json`, `data/crafting/materials.json`, and `MatterRegistry`:
##   - Cut / pierce / crush mitigation with coverage, condition/durability, denting & corrosion
##   - Electrical conductivity & soaked/metal lightning amplification vs dry insulating materials
##   - Fire / heat resistance, ignition of flammable hides/linens/oiled gear, conductive metal heating
##   - Frost / cold resistance (fur/cloth insulation vs metal chill & soaked freezing stiffness)
##   - Acid / rot corrosion (copper/bronze -> verdigris, silver -> tarnish, iron -> rust, organic -> mulch)
##   - Live `MatterRegion` / `MatterSim` sampling & synchronization
## Strictly `slot: int`-keyed (`MULTIPLAYER_READY.md`) with lossless `$i64` persistence via `RealmRng`.

const SCHEMA_FORMAT := "m9_armour_materials/2"
const MAX_SLOT := 254

const BODY_SLOTS: Array[String] = ["head", "torso", "arms", "hands", "legs", "feet", "cloak"]

const MATERIAL_ALIASES := {
	"steel": "gear.ferrous_fine",
	"iron": "gear.ferrous",
	"bog_iron": "gear.ferrous",
	"bronze": "gear.alloy_soft",
	"copper": "gear.alloy_soft",
	"boiled_leather": "gear.hardened_hide",
	"leather": "gear.hide",
	"hide": "gear.hide",
	"cloth": "gear.fiber",
	"linen": "gear.fiber",
	"wool": "gear.fiber",
	"fur": "gear.fur",
	"wood": "gear.timber",
	"timber": "gear.timber",
	"bone": "gear.bone",
	"chitin": "gear.chitin",
	"silver": "gear.noble",
	"gold": "gear.noble",
	"stone": "gear.stone",
	"obsidian": "gear.glassy",
}

const MATTER_NAME_FOR_ALIAS := {
	"steel": "steel",
	"iron": "iron",
	"bog_iron": "bog_iron",
	"bronze": "bronze",
	"copper": "copper",
	"boiled_leather": "leather",
	"leather": "leather",
	"hide": "mon_hide",
	"cloth": "wood",
	"linen": "wood",
	"wool": "wood",
	"fur": "mon_hide",
	"wood": "wood",
	"timber": "wood",
	"bone": "mon_bone",
	"chitin": "mon_chitin",
	"silver": "silver",
	"gold": "gold",
	"stone": "stone",
	"obsidian": "obsidian",
}

var gear_materials: Dictionary = {}   # gear.* id -> dict
var constructions: Dictionary = {}    # con.* id -> dict
var treatments: Dictionary = {}       # treat.* id -> dict
var magic_materials: Dictionary = {}  # material name -> dict
var craft_metals: Dictionary = {}     # material name -> matter.props dict
var base_links: Dictionary = {}       # requested_base_links from data/magic/materials.json
var matter_registry: MatterRegistry = null
var durability_scale: float = 1.0
var knob_combat_arms_level: float = 1.0

var _slots: Dictionary = {}           # int slot -> { "pieces": Dictionary, "event_log": Array }


func _init(p_registry: MatterRegistry = null) -> void:
	matter_registry = p_registry if p_registry != null else MatterRegistry.new().load_all()
	load_data()


static func is_valid_slot(v: Variant) -> bool:
	return v is int and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func is_valid_finite(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool) and is_finite(float(v))


static func resolve_durability_scale(raw: Variant) -> float:
	if raw is String or raw is StringName:
		var key := String(raw).strip_edges().to_lower()
		match key:
			"off", "none", "disabled":
				return 0.0
			"light", "low":
				return 0.4
			"full", "normal", "standard":
				return 1.0
			_:
				if key.is_valid_float():
					return clampf(key.to_float(), 0.0, 3.0)
				return 1.0
	if is_valid_finite(raw):
		return clampf(float(raw), 0.0, 3.0)
	return 1.0


func apply_knobs(overrides: Dictionary) -> void:
	if overrides.is_empty():
		return
	if overrides.has("combat.durability"):
		durability_scale = resolve_durability_scale(overrides["combat.durability"])
	if overrides.has("combat.arms_level"):
		var raw_al: Variant = overrides["combat.arms_level"]
		if is_valid_finite(raw_al):
			knob_combat_arms_level = clampf(float(raw_al), 0.0, 2.0)


## Deterministically generates a commoner / levy armament profile governed by `combat.arms_level` (`[0.0, 2.0]`).
##   0.0 = unarmed / cloth commoners
##   1.0 = canonical town levy (hardened leather / spear)
##   1.5 = armed frontier / Dark-Age levy (iron mail & iron arms)
##   2.0 = heavily armed retinue (steel brigandine / plate & steel arms)
func commoner_armament_profile(seed_tag: int = 1, world_seed: int = 1) -> Dictionary:
	var al := knob_combat_arms_level
	var roll := RealmRng.draw_int_range(world_seed, seed_tag, RealmRng.STREAM_GEN_SKILLS, 0xA9, 0, 0, 99)
	var tier := "town_levy"
	var armed := true
	var weapon_class := "spear_or_hatchet"
	var has_shield := false
	var pieces: Array[Dictionary] = []

	if al <= 0.15:
		tier = "unarmed"
		armed = false
		weapon_class = "none"
		has_shield = false
		pieces = [
			{"body_slot": "torso", "construction": "con.padded", "material": "cloth", "coverage": 0.35},
		]
	elif al < 0.75:
		tier = "peasant_militia"
		armed = roll < int(round(al * 100.0))
		weapon_class = "cudgel_or_knife" if armed else "none"
		has_shield = false
		var mat_l := "leather" if (roll % 2 == 0 and al >= 0.45) else "cloth"
		pieces = [
			{"body_slot": "torso", "construction": "con.padded", "material": mat_l, "coverage": snappedf(0.45 + 0.25 * al, 0.01)},
		]
	elif al < 1.35:
		tier = "town_levy"
		armed = true
		weapon_class = "spear_or_hatchet" if (roll < 70) else "short_bow"
		has_shield = roll < 55
		var cov_l := snappedf(clampf(0.70 + (al - 0.75) * 0.20, 0.70, 0.85), 0.01)
		pieces = [
			{"body_slot": "torso", "construction": "con.hardened", "material": "boiled_leather", "coverage": cov_l},
			{"body_slot": "head", "construction": "con.leather", "material": "leather", "coverage": 0.60},
		]
	elif al < 1.75:
		tier = "frontier_levy"
		armed = true
		weapon_class = "iron_spear_or_sword" if (roll < 65) else "iron_axe_and_buckler"
		has_shield = true
		pieces = [
			{"body_slot": "torso", "construction": "con.mail", "material": "iron", "coverage": 0.88},
			{"body_slot": "head", "construction": "con.hardened", "material": "iron", "coverage": 0.78},
			{"body_slot": "arms", "construction": "con.leather", "material": "boiled_leather", "coverage": 0.72},
		]
	else:
		tier = "heavy_retinue"
		armed = true
		weapon_class = "steel_polearm_or_longsword"
		has_shield = true
		var torso_con := "con.plate" if (al >= 1.9 or roll < 50) else "con.brigandine"
		pieces = [
			{"body_slot": "torso", "construction": torso_con, "material": "steel", "coverage": 0.96},
			{"body_slot": "head", "construction": "con.plate", "material": "steel", "coverage": 0.90},
			{"body_slot": "arms", "construction": "con.mail", "material": "steel", "coverage": 0.86},
			{"body_slot": "legs", "construction": "con.brigandine", "material": "iron", "coverage": 0.84},
		]

	var armor_rating := 0.0
	for p: Dictionary in pieces:
		var con: Dictionary = constructions.get(String(p["construction"]), {})
		var red_m: Dictionary = con.get("reduce", {})
		var avg_red := (float(red_m.get("cut", 0.0)) + float(red_m.get("pierce", 0.0)) + float(red_m.get("crush", 0.0))) / 3.0
		var mat_r := resolve_material(String(p["material"]))
		var mat_mult := float(mat_r.get("armour_mult", 1.0)) if bool(mat_r.get("ok", false)) else 1.0
		armor_rating += avg_red * mat_mult * float(p["coverage"]) * 25.0
	armor_rating *= clampf(0.15 + 0.85 * al, 0.15, 2.0)

	return {
		"arms_level": al,
		"tier": tier,
		"armed": armed,
		"weapon_class": weapon_class,
		"has_shield": has_shield,
		"primary_construction": String(pieces[0]["construction"]),
		"primary_material": String(pieces[0]["material"]),
		"piece_count": pieces.size(),
		"armor_rating": snappedf(armor_rating, 0.01),
		"pieces": pieces,
	}


## Equips a registered slot with its deterministic commoner / levy gear profile under `combat.arms_level`.
func equip_commoner_levy(slot: int, seed_tag: int = 1, world_seed: int = 1) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	var prof := commoner_armament_profile(seed_tag, world_seed)
	(_slots[slot]["pieces"] as Dictionary).clear()
	var equipped: Array[String] = []
	for p: Dictionary in (prof["pieces"] as Array):
		var er := equip_piece(slot, String(p["body_slot"]), String(p["construction"]), String(p["material"]), {
			"coverage": float(p["coverage"]),
		})
		if bool(er.get("ok", false)):
			equipped.append(String(p["body_slot"]))
	return {
		"ok": true,
		"slot": slot,
		"equipped_slots": equipped,
		"profile": prof,
	}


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
	gear_materials.clear()
	constructions.clear()
	treatments.clear()
	magic_materials.clear()
	craft_metals.clear()
	base_links.clear()

	if matter_registry == null or matter_registry.count() == 0:
		matter_registry = MatterRegistry.new().load_all()

	var gm_doc: Variant = DataRoot.load_json("combat/gear_materials.json")
	if gm_doc is Dictionary:
		for m_v in (gm_doc as Dictionary).get("materials", []):
			if m_v is Dictionary:
				var m: Dictionary = m_v
				var mid := String(m.get("id", ""))
				if mid != "":
					gear_materials[mid] = m
		for t_v in (gm_doc as Dictionary).get("treatments", []):
			if t_v is Dictionary:
				var t: Dictionary = t_v
				var tid := String(t.get("id", ""))
				if tid != "":
					treatments[tid] = t

	var ap_doc: Variant = DataRoot.load_json("combat/armour_pieces.json")
	if ap_doc is Dictionary:
		for c_v in (ap_doc as Dictionary).get("constructions", []):
			if c_v is Dictionary:
				var c: Dictionary = c_v
				var cid := String(c.get("id", ""))
				if cid != "":
					constructions[cid] = c

	var mm_doc: Variant = DataRoot.load_json("magic/materials.json")
	if mm_doc is Dictionary:
		var links_v: Variant = (mm_doc as Dictionary).get("requested_base_links", {})
		if links_v is Dictionary:
			base_links = (links_v as Dictionary).duplicate(true)
		for mr_v in (mm_doc as Dictionary).get("materials", []):
			if mr_v is Dictionary:
				var mr: Dictionary = mr_v
				var nm := String(mr.get("name", ""))
				if nm != "":
					magic_materials[nm] = mr

	var cm_doc: Variant = DataRoot.load_json("crafting/materials.json")
	if cm_doc is Dictionary:
		for cr_v in (cm_doc as Dictionary).get("materials", []):
			if cr_v is Dictionary:
				var cr: Dictionary = cr_v
				var mat_v: Variant = cr.get("matter", null)
				if mat_v is Dictionary:
					var mnm := String((mat_v as Dictionary).get("name", ""))
					if mnm != "":
						craft_metals[mnm] = (mat_v as Dictionary).get("props", {})

	return {
		"ok": gear_materials.size() >= 10 and constructions.size() >= 6 and magic_materials.has("verdigris") and matter_registry.has("steel"),
		"gear_materials": gear_materials.size(),
		"constructions": constructions.size(),
		"magic_materials": magic_materials.size(),
		"matter_registry_count": matter_registry.count(),
	}


func resolve_material(raw_id: String) -> Dictionary:
	var key := raw_id.strip_edges().to_lower()
	var gear_id := key if gear_materials.has(key) else String(MATERIAL_ALIASES.get(key, ""))
	if gear_id == "" or not gear_materials.has(gear_id):
		return {"ok": false, "error": "unknown_material", "raw_id": raw_id}
	var gm: Dictionary = gear_materials[gear_id]
	var props: Dictionary = (gm.get("matter_props", {}) as Dictionary).duplicate(true)

	# Enrich from canonical crafting material overrides (copper/bronze -> verdigris, silver -> tarnish, etc.)
	if craft_metals.has(key):
		var cp: Dictionary = craft_metals[key]
		for pk: String in ["resist", "electric", "conductivity", "corrode_into", "sanctity", "hardness", "density", "heat_capacity", "fuel", "ignite"]:
			if cp.has(pk):
				props[pk] = cp[pk]

	if gear_id == "gear.noble" and not props.has("corrode_into"):
		props["corrode_into"] = "tarnish"

	# Fall back cleanly to canonical MatterRegistry + requested_base_links so gear & world voxels agree!
	var reg_name := String(MATTER_NAME_FOR_ALIAS.get(key, key))
	var fallback: Dictionary = {}
	if matter_registry != null and matter_registry.has(reg_name):
		fallback = matter_registry.props(reg_name)
	if base_links.has(key) and base_links[key] is Dictionary:
		fallback.merge(base_links[key] as Dictionary, true)
	for fk: String in ["resist", "corrode_into", "sanctity", "electric", "conductivity", "heat_capacity", "hardness", "density", "porosity"]:
		if not props.has(fk) and fallback.has(fk):
			props[fk] = fallback[fk]

	# Derive canonical frost insulation from material conductivity & fiber/hide/fur class
	var frost_insul := 0.25
	if gear_id == "gear.fur":
		frost_insul = 0.72
	elif gear_id in ["gear.fiber", "gear.hide", "gear.hardened_hide"]:
		frost_insul = 0.50
	elif gear_id in ["gear.timber", "gear.bone", "gear.chitin"]:
		frost_insul = 0.35
	elif gear_id in ["gear.ferrous", "gear.ferrous_fine", "gear.alloy_soft", "gear.noble"]:
		frost_insul = -0.22  # conductive metal chills the wearer in frost!
	props["frost_insulation"] = frost_insul

	return {
		"ok": true,
		"gear_id": gear_id,
		"label": key,
		"matter_name": reg_name,
		"armour_mult": float(gm.get("armour_mult", 1.0)),
		"mass_mult": float(gm.get("mass_mult", 1.0)),
		"matter_props": props,
	}


# ------------------------------------------------------------------ Slot Lifecycle (MULTIPLAYER_READY)

func register_slot(slot: int) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	if _slots.has(slot):
		return {"ok": false, "error": "slot_already_registered"}
	_slots[slot] = {"pieces": {}, "event_log": []}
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


func equip_piece(
	slot: int,
	body_slot: String,
	construction_id: String,
	material_id: String,
	opts: Dictionary = {}
) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not (body_slot in BODY_SLOTS):
		return {"ok": false, "error": "invalid_body_slot"}
	if not constructions.has(construction_id):
		return {"ok": false, "error": "unknown_construction", "construction": construction_id}
	var mat_res := resolve_material(material_id)
	if not bool(mat_res["ok"]):
		return mat_res

	var cov := float(opts.get("coverage", 0.9))
	var soak := float(opts.get("soak", 0.0))
	var cond := float(opts.get("condition", 1.0))
	if not is_valid_finite(cov) or cov <= 0.0 or cov > 1.0:
		return {"ok": false, "error": "invalid_coverage"}
	if not is_valid_finite(soak) or soak < 0.0 or soak > 1.0:
		return {"ok": false, "error": "invalid_soak"}
	if not is_valid_finite(cond) or cond <= 0.0 or cond > 1.0:
		return {"ok": false, "error": "invalid_condition"}

	var treat_list: Array[String] = []
	for tv in (opts.get("treatments", []) as Array):
		var tid := String(tv)
		if not treatments.has(tid):
			return {"ok": false, "error": "unknown_treatment", "treatment": tid}
		if not (tid in treat_list):
			treat_list.append(tid)
	treat_list.sort()

	var piece := {
		"body_slot": body_slot,
		"construction": construction_id,
		"gear_id": String(mat_res["gear_id"]),
		"material_label": String(mat_res["label"]),
		"matter_name": String(mat_res["matter_name"]),
		"armour_mult": float(mat_res["armour_mult"]),
		"mass_mult": float(mat_res["mass_mult"]),
		"coverage": cov,
		"condition": cond,
		"temp_c": 18.0,
		"soak": soak,
		"soak_liquid": String(opts.get("soak_liquid", "water" if soak > 0.0 else "")),
		"burning": false,
		"frozen": false,
		"corrosion_steps": 0,
		"corrode_product": "",
		"dents": 0,
		"treatments": treat_list,
		"matter_props": (mat_res["matter_props"] as Dictionary).duplicate(true),
	}

	var mp: Dictionary = piece["matter_props"]
	for tid: String in treat_list:
		if tid == "treat.oiled":
			mp["fuel"] = float(mp.get("fuel", 0.0)) + 1.0
			mp["ignite"] = minf(float(mp.get("ignite", 9999.0)), 180.0)
			mp["resist"] = minf(1.0, float(mp.get("resist", 0.0)) + 0.3)
		elif tid == "treat.tarred":
			mp["fuel"] = float(mp.get("fuel", 0.0)) + 2.0
			mp["ignite"] = minf(float(mp.get("ignite", 9999.0)), 170.0)
			mp["porosity"] = float(mp.get("porosity", 0.0)) * 0.1
		elif tid == "treat.waxed":
			mp["porosity"] = float(mp.get("porosity", 0.0)) * 0.2
		elif tid == "treat.blessed":
			mp["sanctity"] = float(mp.get("sanctity", 0.0)) + 0.4
		elif tid == "treat.cursed":
			mp["sanctity"] = float(mp.get("sanctity", 0.0)) - 0.5

	(_slots[slot]["pieces"] as Dictionary)[body_slot] = piece
	return {"ok": true, "slot": slot, "body_slot": body_slot, "gear_id": piece["gear_id"]}


func repair_piece(slot: int, body_slot: String, amount: float = 1.0, clear_dents: bool = true) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not is_valid_finite(amount) or amount <= 0.0:
		return {"ok": false, "error": "invalid_repair_amount"}
	var pieces: Dictionary = _slots[slot]["pieces"]
	if not pieces.has(body_slot):
		return {"ok": false, "error": "piece_not_equipped", "body_slot": body_slot}
	var p: Dictionary = pieces[body_slot]
	p["condition"] = minf(1.0, float(p["condition"]) + amount)
	if clear_dents:
		p["dents"] = 0
		p["corrosion_steps"] = maxi(0, int(p["corrosion_steps"]) - 2)
	p["burning"] = false
	p["frozen"] = false
	return {
		"ok": true,
		"body_slot": body_slot,
		"condition": snappedf(float(p["condition"]), 0.001),
		"dents": int(p["dents"]),
		"corrosion_steps": int(p["corrosion_steps"]),
	}


func set_soak(slot: int, soak: float, liquid_name: String = "water") -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not is_valid_finite(soak) or soak < 0.0 or soak > 1.0:
		return {"ok": false, "error": "invalid_soak"}
	var pieces: Dictionary = _slots[slot]["pieces"]
	for bk: String in pieces:
		var p: Dictionary = pieces[bk]
		p["soak"] = soak
		p["soak_liquid"] = liquid_name if soak > 0.0 else ""
		if soak >= 0.2:
			p["burning"] = false
	return {"ok": true, "soak": soak, "liquid": liquid_name}


func get_slot_armour(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {}
	return (_slots[slot] as Dictionary).duplicate(true)


## Returns canonical WorldAudioBridge armour cue key (`gear.ferrous_fine`, `gear.hide`, etc., or `"flesh"`).
func audio_material_for_slot(slot: int, zone: String = "torso") -> String:
	if not _slots.has(slot):
		return "flesh"
	var pieces: Dictionary = _slots[slot]["pieces"]
	if pieces.has(zone):
		return String((pieces[zone] as Dictionary).get("gear_id", "flesh"))
	if pieces.has("torso"):
		return String((pieces["torso"] as Dictionary).get("gear_id", "flesh"))
	return "flesh"


# ------------------------------------------------------------------ Physical Mitigation, Wear & Denting

func mitigate_physical(slot: int, zone: String, damage_by_type: Dictionary, ap: float = 0.0, wear_durability: bool = true) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not is_valid_finite(ap) or ap < 0.0 or ap > 1.0:
		return {"ok": false, "error": "invalid_ap"}

	var pieces: Dictionary = _slots[slot]["pieces"]
	var piece_list: Array = []
	if pieces.has(zone):
		piece_list.append(pieces[zone])
	elif pieces.has("torso"):
		piece_list.append(pieces["torso"])

	var total_raw := 0.0
	var total_final := 0.0
	var dents_added := 0
	var by_type_out := {}

	for dtype: String in ["cut", "pierce", "crush"]:
		var raw := float(damage_by_type.get(dtype, 0.0))
		if raw <= 0.0:
			continue
		total_raw += raw
		var pass_prod := 1.0
		for pv in piece_list:
			var p: Dictionary = pv
			var con: Dictionary = constructions.get(String(p["construction"]), {})
			var red_map: Dictionary = con.get("reduce", {})
			var base_red := float(red_map.get(dtype, 0.0))
			var corr_mult := pow(0.9, float(int(p["corrosion_steps"])))
			var dent_mult := maxf(0.5, 1.0 - 0.04 * float(int(p["dents"])))
			var piece_red := clampf(
				base_red * float(p["armour_mult"]) * float(p["coverage"]) * float(p["condition"]) * corr_mult * dent_mult,
				0.0,
				0.92
			)
			pass_prod *= (1.0 - piece_red)
		var r := clampf(1.0 - pass_prod, 0.0, 0.92)
		var r_eff := r * (1.0 - ap)
		var dmg := maxf(1.0, raw * (1.0 - r_eff))
		total_final += dmg
		by_type_out[dtype] = {
			"raw": snappedf(raw, 0.01),
			"reduction": snappedf(r_eff, 0.001),
			"final": snappedf(dmg, 0.01),
		}

		for pv in piece_list:
			var p: Dictionary = pv
			var mp: Dictionary = p["matter_props"]
			var hardness := maxf(0.2, float(mp.get("hardness", 0.5)))
			if wear_durability and durability_scale > 0.0:
				var wear := clampf((raw / 300.0) / hardness, 0.002, 0.08) * durability_scale
				p["condition"] = maxf(0.15, float(p["condition"]) - wear)
			if dtype == "crush" and raw >= 12.0:
				var con_id := String(p["construction"])
				if con_id in ["con.plate", "con.lamellar", "con.scale", "con.brigandine"]:
					var old_d := int(p["dents"])
					p["dents"] = mini(5, old_d + 1)
					if int(p["dents"]) > old_d:
						dents_added += 1

	return {
		"ok": true,
		"zone": zone,
		"raw_damage": snappedf(total_raw, 0.01),
		"final_damage": snappedf(total_final, 0.01),
		"mitigated": snappedf(maxf(0.0, total_raw - total_final), 0.01),
		"dents_added": dents_added,
		"by_type": by_type_out,
	}


# ------------------------------------------------------------------ Elemental / Magical Physics on Gear

func apply_elemental_hit(slot: int, substance: String, raw_damage: float, opts: Dictionary = {}) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	if not is_valid_finite(raw_damage) or raw_damage < 0.0:
		return {"ok": false, "error": "invalid_raw_damage"}

	var sub := substance.strip_edges().to_lower()
	if sub == "storm" or sub == "lightning" or sub == "shock":
		sub = "charge"
	elif sub == "flame" or sub == "fire":
		sub = "heat"
	elif sub == "frost" or sub == "ice":
		sub = "cold"
	elif sub == "acid" or sub == "blight":
		sub = "rot"

	var pieces: Dictionary = _slots[slot]["pieces"]
	var keys := pieces.keys()
	keys.sort()

	match sub:
		"charge":
			var max_e := 0.0
			var max_soak := 0.0
			var has_metal := false
			var liq_elec := 0.3
			for k: String in keys:
				var p: Dictionary = pieces[k]
				var mp: Dictionary = p["matter_props"]
				var elec := float(mp.get("electric", 0.0))
				if elec >= 0.5:
					has_metal = true
				var soak := float(p["soak"])
				if soak > max_soak:
					max_soak = soak
					if String(p["soak_liquid"]) == "brine":
						liq_elec = 0.6
				var eff_e := elec
				if soak >= 0.15:
					eff_e = maxf(eff_e, maxf(0.3, soak * liq_elec))
				max_e = maxf(max_e, eff_e * float(p["coverage"]))

			var shock_mult := 1.0
			var insulated := false
			if max_e <= 0.01 and not keys.is_empty():
				shock_mult = 0.72
				insulated = true
			else:
				shock_mult = 1.0 + 0.8 * max_e
				if has_metal and max_soak >= 0.2:
					shock_mult *= (1.0 + 0.55 * max_soak * (liq_elec / 0.3))
				elif max_soak >= 0.2:
					shock_mult *= (1.0 + 0.35 * max_soak)

			var final_dmg := raw_damage * shock_mult
			return {
				"ok": true,
				"substance": "charge",
				"raw_damage": snappedf(raw_damage, 0.01),
				"final_damage": snappedf(final_dmg, 0.01),
				"shock_mult": snappedf(shock_mult, 0.001),
				"effective_conductance": snappedf(max_e, 0.001),
				"wet_metal_amplified": has_metal and max_soak >= 0.2,
				"insulated": insulated,
			}

		"heat":
			var exposed_temp := float(opts.get("temp_c", 420.0))
			var dt_s := float(opts.get("duration_s", 1.5))
			var ignited_pieces: Array[String] = []
			var heated_burn_dmg := 0.0
			var resist_pieces: Array[String] = []
			for k: String in keys:
				var p: Dictionary = pieces[k]
				var mp: Dictionary = p["matter_props"]
				var fuel := float(mp.get("fuel", 0.0))
				var ign := float(mp.get("ignite", 99999.0))
				var soak := float(p["soak"])
				p["frozen"] = false
				if fuel > 0.0 and exposed_temp >= ign and soak < 0.2:
					p["burning"] = true
					if durability_scale > 0.0:
						p["condition"] = maxf(0.15, float(p["condition"]) - 0.05 * dt_s * durability_scale)
					ignited_pieces.append(k)
					heated_burn_dmg += 6.0 * dt_s
				else:
					resist_pieces.append(k)
					var cond := float(mp.get("conductivity", 0.1))
					var hc := maxf(0.1, float(mp.get("heat_capacity", 1.0)))
					if soak > 0.0:
						p["soak"] = maxf(0.0, soak - 0.15 * dt_s)
					else:
						var rate := clampf((cond / hc) * 0.05 * dt_s, 0.0, 0.75)
						p["temp_c"] = float(p["temp_c"]) + (exposed_temp - float(p["temp_c"])) * rate
						if float(p["temp_c"]) > 60.0 and float(mp.get("electric", 0.0)) >= 0.5:
							heated_burn_dmg += ((float(p["temp_c"]) - 60.0) / 15.0) * dt_s * 0.35

			var base_mit := 0.35 if (ignited_pieces.is_empty() and not keys.is_empty()) else 0.0
			var final_dmg := raw_damage * (1.0 - base_mit) + heated_burn_dmg
			return {
				"ok": true,
				"substance": "heat",
				"raw_damage": snappedf(raw_damage, 0.01),
				"final_damage": snappedf(final_dmg, 0.01),
				"ignited": not ignited_pieces.is_empty(),
				"ignited_pieces": ignited_pieces,
				"resisted_ignition_pieces": resist_pieces,
				"burn_bonus_dmg": snappedf(heated_burn_dmg, 0.01),
			}

		"cold":
			var exposed_temp := float(opts.get("temp_c", -40.0))
			var insul_sum := 0.0
			var frozen_pieces: Array[String] = []
			for k: String in keys:
				var p: Dictionary = pieces[k]
				var mp: Dictionary = p["matter_props"]
				var fi := float(mp.get("frost_insulation", 0.2))
				insul_sum += fi * float(p["coverage"])
				p["burning"] = false
				p["temp_c"] = lerpf(float(p["temp_c"]), exposed_temp, 0.35)
				if float(p["soak"]) >= 0.25 and exposed_temp <= -5.0:
					p["frozen"] = true
					frozen_pieces.append(k)
			var avg_insul := insul_sum / maxf(1.0, float(keys.size())) if not keys.is_empty() else 0.0
			var frost_mult := clampf(1.0 - 0.55 * avg_insul, 0.45, 1.35)
			if not frozen_pieces.is_empty():
				frost_mult *= 1.18
			var final_dmg := raw_damage * frost_mult
			return {
				"ok": true,
				"substance": "cold",
				"raw_damage": snappedf(raw_damage, 0.01),
				"final_damage": snappedf(final_dmg, 0.01),
				"frost_mult": snappedf(frost_mult, 0.001),
				"frozen_pieces": frozen_pieces,
				"stiffness_penalty": 0.15 if not frozen_pieces.is_empty() else 0.0,
			}

		"rot":
			var corrosive := float(opts.get("corrosive", 0.85))
			var rot_sanctity := float(opts.get("sanctity", -0.2))
			var steps_gain := maxi(1, int(opts.get("corrosion_ticks", 2)))
			var corroded_pieces: Array[String] = []
			var products: Array[String] = []
			for k: String in keys:
				var p: Dictionary = pieces[k]
				var mp: Dictionary = p["matter_props"]
				var resist := float(mp.get("resist", 0.5))
				var mat_sanc := float(mp.get("sanctity", 0.0))
				var sanctity_clash := (rot_sanctity * mat_sanc) < 0.0
				if corrosive > resist or sanctity_clash:
					var old_steps := int(p["corrosion_steps"])
					var new_steps := mini(5, old_steps + steps_gain)
					p["corrosion_steps"] = new_steps
					if durability_scale > 0.0:
						p["condition"] = maxf(0.15, float(p["condition"]) - 0.04 * float(steps_gain) * durability_scale)
					var prod := String(mp.get("corrode_into", "mulch" if float(mp.get("fuel", 0.0)) > 0.0 else "rust"))
					p["corrode_product"] = prod
					corroded_pieces.append(k)
					if not (prod in products):
						products.append(prod)
			products.sort()
			return {
				"ok": true,
				"substance": "rot",
				"raw_damage": snappedf(raw_damage, 0.01),
				"final_damage": snappedf(raw_damage * 0.75, 0.01),
				"corroded": not corroded_pieces.is_empty(),
				"corroded_pieces": corroded_pieces,
				"corrosion_products": products,
			}

		_:
			return {
				"ok": true,
				"substance": sub,
				"raw_damage": snappedf(raw_damage, 0.01),
				"final_damage": snappedf(raw_damage, 0.01),
			}


## Probes live C++ MatterSim (`sim.sample(...)`) around `cell_pos` and synchronizes gear state.
func sync_from_mattersim(slot: int, sim: Object, cell_pos: Vector3, radius: float = 3.0) -> Dictionary:
	if not _slots.has(slot) or sim == null or not cell_pos.is_finite():
		return {"ok": false, "error": "invalid_sync_args"}
	var s: Dictionary = sim.call(&"sample", cell_pos, radius)
	var updates: Array[String] = []
	if float(s.get("liquid", 0.0)) > 0.05:
		var liq_id := int(s.get("liquid_material", -1))
		var liq_name := String(sim.call(&"get_material_name", liq_id)) if liq_id >= 0 else "water"
		if liq_name != "rot_ooze" and liq_name != "lamp_oil" and liq_name != "lava":
			set_soak(slot, clampf(float(s["liquid"]) * 2.5, 0.35, 1.0), liq_name)
			updates.append("soaked:" + liq_name)
	if float(s.get("corrosive", 0.0)) > 0.1:
		apply_elemental_hit(slot, "rot", 8.0, {"corrosive": float(s["corrosive"]), "corrosion_ticks": 1})
		updates.append("corroded")
	if float(s.get("hottest", 18.0)) >= 200.0:
		apply_elemental_hit(slot, "heat", 10.0, {"temp_c": float(s["hottest"]), "duration_s": 1.0})
		updates.append("heated")
	if float(s.get("coldest", 18.0)) <= -10.0:
		apply_elemental_hit(slot, "cold", 8.0, {"temp_c": float(s["coldest"])})
		updates.append("chilled")
	return {"ok": true, "sample": s, "updates": updates}


func sync_from_matter_region(slot: int, region: MatterRegion, world_pos: Vector3, radius_cells: float = 3.0) -> Dictionary:
	if region == null or region.sim == null:
		return {"ok": false, "error": "null_matter_region"}
	return sync_from_mattersim(slot, region.sim, region.world_to_cell(world_pos), radius_cells)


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
	var out := {
		"format": SCHEMA_FORMAT,
		"slots": slots_out,
	}
	if not is_equal_approx(knob_combat_arms_level, 1.0):
		out["arms_level"] = snappedf(knob_combat_arms_level, 0.001)
	return out


func from_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = snap
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_armour_format"}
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
		if not (sd.get("pieces", null) is Dictionary):
			return {"ok": false, "error": "invalid_pieces"}
		for bk in (sd["pieces"] as Dictionary):
			var pv: Variant = (sd["pieces"] as Dictionary)[bk]
			if not (pv is Dictionary):
				return {"ok": false, "error": "piece_not_dict"}
			var pd: Dictionary = pv
			pd["corrosion_steps"] = int(pd.get("corrosion_steps", 0))
			pd["dents"] = int(pd.get("dents", 0))
		new_slots[slot_i] = sd
	_slots = new_slots
	knob_combat_arms_level = clampf(float(d.get("arms_level", 1.0)), 0.0, 2.0) if is_valid_finite(d.get("arms_level", 1.0)) else 1.0
	return {"ok": true}
