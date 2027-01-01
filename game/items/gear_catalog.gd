class_name GearCatalog
extends RefCounted
## Items lane: what an ItemLedger item IS to a player: what it is called for, where it goes on the body, what it is drawn
## with, what it is worth and how it fights. One place, so the inventory page, the quick bar, the shops, the loot and the
## hands never disagree. Nothing here is stored: everything is read from the item (base_id, craft profile, condition) and
## the data tables (data/combat weapons, shields, armour; items/data/items.json clothes, tools, food). All static, no RNG.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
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
		"good":                     # a measure of raw goods on a stall's counter (stall_trade.gd); never in the pack's ledger
			return &"good"
		"paper":                    # a map or a book on a stall, read at once and never carried
			return &"paper"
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
	var n := plain(it)
	return SpellBinding.titled(it, n.substr(0, 1).to_upper() + n.substr(1)) if n != "" else "Something"   # cloud SK magic: with the spell bound in it


## What it is called in a row, a notice or a talk: never with "(Slew ..., yr 1)" behind it. The deed is told on its card in the
## pack (ItemCard.story).
static func plain(it: ItemModel) -> String:
	var n := it.display_name.strip_edges()
	var deed := n.find(" (Slew ") if it.custom_name == "" else -1
	if deed > 0:
		n = n.left(deed).to_lower()          # (the naming that added the deed set every word in capitals)
		n = n.substr(0, 1).to_upper() + n.substr(1)
	return n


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
	return maxi(1, roundi(base * float(BAND_PRICE[band(it)]) * worn * fin))


## Rows for the item card and its comparison with what is worn: [{key, label, value, text, better}] where `better` is
## +1 when more is better, -1 when less is.
static func stat_rows(it: ItemModel) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match kind(it):
		&"weapon":
			var mv := moveset(it)
			var ranged := String(mv["family"]) == "ranged"
			out.append(_row("damage", "harm", float(mv["base_damage"]), "%.0f", 1))
			if ranged:
				out.append(_row("range", "carries", float(mv["reach_m"]), "%.0f m", 1))
			else:
				out.append(_row("reach", "reach", float(WeaponLoadoutController.get_weapon_entry(it.base_id).get("reach_m", 1.0)), "%.1f m", 1))
			var secs := float(mv["windup_sec"]) + float(mv["active_sec"]) + float(mv["recovery_sec"])
			if ranged:               # a full draw, and the winding of a crossbow
				var w := WeaponLoadoutController.get_weapon_entry(it.base_id)
				secs += float(w.get("draw_time", 0.0)) + float(w.get("reload", 0.0))
			out.append(_row("speed", "blows" if not ranged else "shots", 60.0 / maxf(0.2, secs), "%.0f", 1))
			out.append(_row("pierce", "through", float(mv["armor_pierce"]) * 100.0, "%.0f%%", 1))
			if not ranged:
				out.append(_row("block", "block", float(mv["block_eff"]) * 100.0, "%.0f%%", 1))
		&"shield":
			var r := WeaponLoadoutController.get_shield_entry(it.base_id)
			out.append(_row("block", "block", float(r.get("block_eff", 0.8)) * 100.0, "%.0f%%", 1))
			out.append(_row("cover", "cover", float(r.get("cover_deg", 60)), COVER_WORDS, 1))
			out.append(_row("parry", "parry", float(r.get("parry", 1.0)) * 100.0, PARRY_WORDS, 1))
		&"armour", &"clothing":
			var red := reduce_of(it)
			if not red.is_empty():
				out.append(_row("cut", "cut", float(red["cut"]) * 100.0, "%.0f%%", 1))
				out.append(_row("pierce", "stab", float(red["pierce"]) * 100.0, "%.0f%%", 1))
				out.append(_row("crush", "crush", float(red["crush"]) * 100.0, "%.0f%%", 1))
			var warm := int(wear_row(it.base_id).get("warmth", 0))
			if warm > 0:
				out.append(_row("warmth", "warmth", float(warm), WARMTH_WORDS, 1))
		&"food", &"potion", &"tool":
			var t := thing_row(it.base_id)
			var food := food_of(it)
			if food > 0.0:
				out.append(_row("food", "food", food, "%.0f", 1))
			if t.has("heal"):
				out.append(_row("heal", "heal", float(t["heal"]), "%.0f", 1))
	if not kind(it) in [&"good", &"paper"]:               # goods by the measure are no part of what the pack weighs
		out.append(_row("weight", "weight", it.effective_weight_kg(), "%.1f kg", -1))
	return out


## What a number comes to in words: [from, word], the highest that fits.
const COVER_WORDS := [[150, "all"], [100, "most"], [70, "body"], [0, "arm"]]
const PARRY_WORDS := [[105, "quick"], [80, "fair"], [0, "slow"]]
const WARMTH_WORDS := [[5, "winter"], [3, "warm"], [1, "light"]]


## `fmt`: how the number is written, or the steps that put it in words. `side`: what it does better or worse, for the tag's own line.
static func _row(key: String, label: String, value: float, fmt: Variant, better: int) -> Dictionary:
	var said := ""
	if fmt is Array:
		for st: Array in fmt:
			if value >= float(st[0]):
				said = ScreenWords.w("items.stat.%s.%s" % [label, st[1]])
				break
	else:
		said = ScreenWords.w("items.stat.%s.value" % label, {"n": String(fmt) % value})
	return {"key": key, "label": ScreenWords.w("items.stat." + label), "value": value, "text": said, "better": better, "side": label}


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
