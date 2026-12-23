class_name GearCatalog
extends RefCounted
## Items lane: what an ItemLedger item IS to a player: what it is called for, where it goes on the body, what it is drawn
## with, what it is worth and how it fights. One place, so the inventory page, the quick bar, the shops, the loot and the
## hands never disagree. Nothing here is stored: everything is read from the item (base_id, craft profile, condition) and
## the data tables (data/combat weapons, shields, armour; items/data/items.json clothes, tools, food). All static, no RNG.

const DATA := "res://items/data/items.json"
const CUT_KEY := "cut"                      ## craft_spec key: a named cut of a garment (items.json `cuts`)
const FOCUS_KEY := "focus"                  ## craft_spec key: a staff that answers to spells
const BAND_MULT := {"crude": 0.92, "common": 1.0, "fine": 1.08, "masterwork": 1.15}
const STATE_MULT := {"sound": 1.0, "worn": 0.95, "damaged": 0.82, "broken": 0.5}
const BAND_PRICE := {"crude": 0.5, "common": 1.0, "fine": 1.8, "masterwork": 4.0}
## data/combat `value` (1.0 = a plain arming sword) in copper pennies.
const VALUE_CP := 110.0
const TWO_RING_SLOTS: Array[String] = ["ring_0", "ring_1"]

static var _doc := {}
static var _doc_lock := Mutex.new()      # workers may ask first


static func doc() -> Dictionary:
	_doc_lock.lock()
	var got := _doc_locked()
	_doc_lock.unlock()
	return got


static func _doc_locked() -> Dictionary:
	if _doc.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		var v: Variant = JSON.parse_string(f.get_as_text()) if is_instance_valid(f) else null
		if v is Dictionary:
			_doc = v
		else:
			push_error("GearCatalog: %s is missing or not JSON" % DATA)
	return _doc


## A word the pages say (items.json `words`): a reskin changes them there.
static func word(key: String) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, key))


static func wear_row(base_id: String) -> Dictionary:
	return (doc().get("wear", {}) as Dictionary).get(base_id, {})


## A tool, food or drink row by its id with or without the `kit.` prefix.
static func thing_row(base_id: String) -> Dictionary:
	return (doc().get("things", {}) as Dictionary).get(base_id.trim_prefix("kit."), {})


static func armour_row(base_id: String) -> Dictionary:
	for r_v: Variant in CombatData.combat("armour_pieces").get("pieces", []):
		if String((r_v as Dictionary).get("id", "")) == base_id:
			return r_v
	return {}


## &"weapon" | &"shield" | &"armour" | &"clothing" | &"food" | &"potion" | &"tool" | &"curio"
static func kind(it: ItemModel) -> StringName:
	if not is_instance_valid(it):
		return &""
	var b := it.base_id
	if b.begins_with("wpn."):
		return &"weapon"
	if b.begins_with("shd."):
		return &"shield"
	if b.begins_with("clo."):
		return &"clothing"
	if b.begins_with("arm.") or it.template_kind == "armour":
		return &"armour"
	match it.template_kind:
		"dish", "drink":
			return &"food"
		"potion":
			return &"potion"
		"loot_unique":
			return &"curio"
	return &"tool"


# ------------------------------------------------------------------------------------------ weapons

## The stance family that carries a weapon id. A plain staff is a polearm in the hands; only a focus is a caster's.
static func archetype_of(it: ItemModel) -> String:
	if it.base_id == "wpn.blunt.staff" and not bool(it.craft_spec.get(FOCUS_KEY, false)):
		return "ash_spear"
	if it.base_id.begins_with("wpn.unarmed."):
		return WeaponLoadoutController.UNARMED
	return WeaponMeshFactory.map_weapon_id_to_archetype(it.base_id, WeaponLoadoutController.get_weapon_entry(it.base_id))


static func is_focus(it: ItemModel) -> bool:
	return is_instance_valid(it) and it.base_id == "wpn.blunt.staff" and bool(it.craft_spec.get(FOCUS_KEY, false))


## The finish the forge gave it, as the gear's own material tiers.
static func tier_of(it: ItemModel) -> String:
	var named := String(it.craft_spec.get("tier", ""))
	if named in WeaponMeshFactory.MATERIAL_TIERS:
		return named
	if band(it) == "masterwork":
		return "masterwork_gilt"
	var m := String(it.craft_profile.get("dominant_material", it.parts.get("primary", "")))
	if m == "ferrous.steel" or m == "ferrous.meteoric" or m == "ferrous.deep":
		return "steel"
	if m.begins_with("cuprous."):
		return "bronze"
	if m.begins_with("noble."):
		return "silvered"
	return "iron"


static func band(it: ItemModel) -> String:
	var b := String((it.craft_profile.get("stats", {}) as Dictionary).get("band", "common"))
	return b if BAND_MULT.has(b) else "common"


static func quality_mult(it: ItemModel) -> float:
	return float(BAND_MULT[band(it)]) * float(STATE_MULT.get(String(it.condition.get("state", "sound")), 1.0))


static func hands_of(it: ItemModel) -> int:
	if kind(it) != &"weapon":
		return 1
	return int(WeaponMeshFactory.ARCHETYPE_HANDS.get(archetype_of(it), 1))


## What WeaponLoadoutController.set_slot_gear takes, for a weapon and the shield on the other arm (null for none).
static func weapon_view(it: ItemModel, shield: ItemModel = null) -> Dictionary:
	if not is_instance_valid(it) or kind(it) != &"weapon":
		return {}
	var arch := archetype_of(it)
	var out := {
		"archetype": arch, "weapon_id": it.base_id, "material_tier": tier_of(it), "quality_mult": quality_mult(it),
		"item_id": it.item_id, "title": title(it), "model": "",
	}
	if arch != WeaponLoadoutController.UNARMED:
		var m := WeaponMeshFactory.model_of(it.base_id, arch)
		if it.base_id == "wpn.blunt.staff" and not is_focus(it):
			m = "quarterstaff" if VoxelGear.has_item("quarterstaff") else "spell_staff"
		out["model"] = m
	if is_instance_valid(shield) and hands_of(it) == 1:
		out["shield_id"] = shield.base_id
		out["shield_kind"] = WeaponMeshFactory.map_shield_id_to_kind(shield.base_id)
	return out


static func moveset(it: ItemModel) -> Dictionary:
	var arch := archetype_of(it)
	var mv := WeaponLoadoutController.get_moveset_profile(arch, it.base_id, false, tier_of(it))
	mv["base_damage"] = snappedf(float(mv["base_damage"]) * quality_mult(it), 0.1)
	return mv


# ------------------------------------------------------------------------------------------ slots

## The equipment slots this item may take, best first ([] = it is carried, not worn or wielded).
static func slots_for(it: ItemModel) -> Array[String]:
	var out: Array[String] = []
	match kind(it):
		&"weapon":
			out.append("main_hand")
			if it.base_id == "wpn.short.parrying" or it.base_id == "wpn.short.dagger":
				out.append("off_hand")
		&"shield":
			out.append("off_hand")
		&"clothing":
			var w := String(wear_row(it.base_id).get("wear", ""))
			if w in TWO_RING_SLOTS:
				out.append_array(TWO_RING_SLOTS)
			elif w != "":
				out.append(w)
		&"armour":
			var r := armour_row(armour_base(it))
			if not r.is_empty():
				out.append("%s:%s" % [String(r["slot"]), String(r["layer"])])
		&"curio":
			out.append_array(["neck", "ring_0", "ring_1"])
	var ok: Array[String] = []
	for s: String in out:
		if s in ItemLedger.EQUIP_SLOTS:
			ok.append(s)
	return ok


static func armour_base(it: ItemModel) -> String:
	if it.base_id == "kit.gambeson":
		return "arm.gambeson"
	if it.base_id == "kit.leather_jack":
		return "arm.jerkin"
	return it.base_id


## Can it stand on the quick bar?
static func quickable(it: ItemModel) -> bool:
	return kind(it) in [&"weapon", &"shield", &"food", &"potion"] or use_of(it) != ""


## "eat" | "drink" | "bind" | "whet" | "read" | "" (nothing to do with it by itself)
static func use_of(it: ItemModel) -> String:
	if it == null:
		return ""
	var r := thing_row(it.base_id)
	if r.has("use"):
		return String(r["use"])
	match it.template_kind:
		"dish":
			return "eat"
		"drink", "potion":
			return "drink"
	return ""


# ------------------------------------------------------------------------------------------ words, worth, weight

static func title(it: ItemModel) -> String:
	if not is_instance_valid(it):
		return ""
	var n := it.display_name.strip_edges()
	if ArrowStock.is_stock(it) and ArrowStock.in_it(it) < ArrowStock.FULL:
		n += " (%d)" % ArrowStock.in_it(it) if ArrowStock.in_it(it) > 0 else " (empty)"
	return SpellBinding.titled(it, n.substr(0, 1).to_upper() + n.substr(1)) if n != "" else "Something"   # cloud SK magic: with the spell bound in it


## A fair price in copper pennies: what a shop asks before its own margin.
static func price_cp(it: ItemModel) -> int:
	return _price(it, false)


## The same piece's price were it as good as the day it was made (cloud W: MendRules).
static func price_whole_cp(it: ItemModel) -> int:
	return _price(it, true)


static func _price(it: ItemModel, whole: bool) -> int:
	if it == null:
		return 0
	var base := 0.0
	match kind(it):
		&"weapon":
			base = float(WeaponLoadoutController.get_weapon_entry(it.base_id).get("value", 0.3)) * VALUE_CP
			if is_focus(it):
				base = 90.0
		&"shield":
			base = float(WeaponLoadoutController.get_shield_entry(it.base_id).get("value", 0.4)) * VALUE_CP
		&"armour":
			base = float(armour_row(armour_base(it)).get("value", 0.3)) * VALUE_CP
		&"clothing":
			base = float(wear_row(it.base_id).get("price_cp", 10))
		&"curio":
			base = float(thing_row(it.base_id).get("price_cp", maxf(40.0, float(it.craft_profile.get("value", 0.0)) * VALUE_CP)))
		_:
			base = float(thing_row(it.base_id).get("price_cp", 4))
	var st := String(it.condition.get("state", "sound"))
	var worn: float = 1.0 if whole else {"sound": 1.0, "worn": 0.75, "damaged": 0.45, "broken": 0.15}.get(st, 1.0)
	if not whole and it.condition.has(MendRules.PATCHED):   # cloud W: an owner's own mend shows
		worn = minf(worn, 0.75)
	var tier := tier_of(it) if kind(it) in [&"weapon", &"shield"] else ""
	var fin: float = {"silvered": 1.6, "masterwork_gilt": 1.0, "steel": 1.15}.get(tier, 1.0)
	if ArrowStock.is_stock(it):
		worn *= 0.2 + 0.8 * float(ArrowStock.in_it(it)) / ArrowStock.FULL
	return maxi(1, roundi(base * float(BAND_PRICE[band(it)]) * worn * fin))


## Rows for the item card and its comparison with what is worn: [{key, label, value, text, better}] where `better` is
## +1 when more is better, -1 when less is.
static func stat_rows(it: ItemModel) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match kind(it):
		&"weapon":
			var mv := moveset(it)
			var ranged := String(mv["family"]) == "ranged"
			var hurled := WeaponMeshFactory.model_of(it.base_id, archetype_of(it)) if it.base_id.begins_with("wpn.thrown.") else ""
			match Throwing.work(hurled):
				&"net":
					out.append(_row("holds", "Thrown, holds a man", float((Throwing.data(hurled)["net"] as Dictionary)["hold_s"]), "%.0f seconds", 1))
				&"fire":
					out.append(_row("burns", "Thrown, burns", float((Throwing.data(hurled)["fire"] as Dictionary)["burn_s"]), "%.0f seconds", 1))
				_:
					if hurled != "":
						out.append(_row("thrown", "Thrown, damage", float(Throwing.force(hurled, true).damage) * float(mv["base_damage"]) / WeaponLoadoutController.NO_PROFILE_DMG, "%.0f", 1))
			if Throwing.work(hurled) != &"":
				out.append(_row("weight", "Weight", it.effective_weight_kg(), "%.1f kg", -1))
				return out
			out.append(_row("damage", "Damage", float(mv["base_damage"]), "%.0f", 1))
			if ranged:
				out.append(_row("range", "Carries", float(mv["reach_m"]), "%.0f m", 1))
			else:
				out.append(_row("reach", "Reach", float(WeaponLoadoutController.get_weapon_entry(it.base_id).get("reach_m", 1.0)), "%.1f m", 1))
			var secs := float(mv["windup_sec"]) + float(mv["active_sec"]) + float(mv["recovery_sec"])
			if ranged:               # a full draw, and the winding of a crossbow
				var w := WeaponLoadoutController.get_weapon_entry(it.base_id)
				secs += float(w.get("draw_time", 0.0)) + float(w.get("reload", 0.0))
			out.append(_row("speed", "Blows a minute" if not ranged else "Shots a minute", 60.0 / maxf(0.2, secs), "%.0f", 1))
			out.append(_row("pierce", "Bites armour", float(mv["armor_pierce"]) * 100.0, "%.0f%%", 1))
			if not ranged:
				out.append(_row("block", "Turns a blow", float(mv["block_eff"]) * 100.0, "%.0f%%", 1))
		&"shield":
			var r := WeaponLoadoutController.get_shield_entry(it.base_id)
			out.append(_row("block", "Turns a blow", float(r.get("block_eff", 0.8)) * 100.0, "%.0f%%", 1))
			out.append(_row("cover", "Covers", float(r.get("cover_deg", 60)), "%.0f degrees", 1))
			out.append(_row("parry", "Quick to parry", float(r.get("parry", 1.0)) * 100.0, "%.0f%%", 1))
		&"armour", &"clothing":
			var red := reduce_of(it)
			if not red.is_empty():
				out.append(_row("cut", "Turns cuts", float(red["cut"]) * 100.0, "%.0f%%", 1))
				out.append(_row("pierce", "Turns points", float(red["pierce"]) * 100.0, "%.0f%%", 1))
				out.append(_row("crush", "Softens blows", float(red["crush"]) * 100.0, "%.0f%%", 1))
			var warm := int(wear_row(it.base_id).get("warmth", 0))
			if warm > 0:
				out.append(_row("warmth", "Warmth", float(warm), "%.0f", 1))
		&"food", &"potion", &"tool":
			var t := thing_row(it.base_id)
			var food := food_of(it)
			if food > 0.0:
				out.append(_row("food", "Fills you", food, "%.0f", 1))
			if t.has("heal"):
				out.append(_row("heal", "Mends", float(t["heal"]), "%.0f health", 1))
	out.append(_row("weight", "Weight", it.effective_weight_kg(), "%.1f kg", -1))
	return out


static func _row(key: String, label: String, value: float, fmt: String, better: int) -> Dictionary:
	return {"key": key, "label": label, "value": value, "text": fmt % value, "better": better}


static func food_of(it: ItemModel) -> float:
	var t := thing_row(it.base_id)
	if t.has("food"):
		return float(t["food"])
	if it.template_kind in ["dish", "drink"]:
		return clampf(float(it.craft_profile.get("nutrition", 0.5)) * 50.0, 8.0, 60.0)
	return 0.0


## Share of a blow this piece turns, by damage type ({} = none): its own forge numbers, else its construction's.
static func reduce_of(it: ItemModel) -> Dictionary:
	if kind(it) != &"armour":
		return {}
	var st: Dictionary = it.craft_profile.get("stats", {})
	var m: float = STATE_MULT.get(String(it.condition.get("state", "sound")), 1.0)
	if st.has("cut_reduce"):
		return {"cut": float(st["cut_reduce"]) * m, "pierce": float(st.get("pierce_reduce", 0.0)) * m, "crush": float(st.get("crush_reduce", 0.0)) * m}
	var row := armour_row(armour_base(it))
	if row.is_empty():
		return {}
	var con := String((row["constructions"] as Array)[0])
	for c_v: Variant in CombatData.combat("armour_pieces").get("constructions", []):
		if String((c_v as Dictionary)["id"]) == con:
			var r: Dictionary = (c_v as Dictionary)["reduce"]
			return {"cut": float(r["cut"]) * m, "pierce": float(r["pierce"]) * m, "crush": float(r["crush"]) * m}
	return {}


## The HUD and page picture for an item: a name GearIcon draws from the item's own model, or a drawn icon's name.
static func icon_key(it: ItemModel) -> String:
	match kind(it):
		&"weapon":
			return String(weapon_view(it)["model"])
		&"shield":
			var m := String(WeaponMeshFactory.SHIELD_MODEL_OF.get(it.base_id, ""))
			return m if m != "" and VoxelGear.has_item(m) else WeaponMeshFactory.map_shield_id_to_kind(it.base_id)
	return ""
