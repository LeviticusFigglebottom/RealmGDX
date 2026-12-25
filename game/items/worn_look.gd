class_name WornLook
extends RefCounted
## Items lane: what is worn, as the figure sculptor's kit (FigureSpec HERO_KITS' keys), so a coat put on in the inventory
## is a coat on the body in third person, on the sleeves in first person and on the paper doll. The looks are data
## (items.json `wear`.look, `gear_look`, `cuts`); this only lays them on in the order they are worn.

## Innermost first: a later piece covers or replaces what an earlier one drew.
const ORDER: Array[String] = ["legs:mid", "legs:over", "feet:mid", "feet:over", "torso:under", "arms:mid", "torso:mid", "arms:over",
	"torso:over", "hands:mid", "hands:over", "cloak:over", "cloak:cloak", "head:under", "head:mid", "head:over"]
const NAMES: Array[String] = ["tunic", "trous", "boot", "belt", "glove", "metal", "over_group", "hat_group"]


## The kit of everything `gear`'s slot wears. Always complete: nobody stands without linen.
static func kit_of(gear: PlayerGear) -> Dictionary:
	var kit := {"pieces": {}}
	_lay(kit, GearCatalog.doc().get("body", {}))
	for s: String in ORDER:
		var it := gear.worn(s) if gear != null else null
		if it != null:
			_lay(kit, look_of(it))
	return kit


static func look_of(it: ItemModel) -> Dictionary:
	var cut := String(it.craft_spec.get(GearCatalog.CUT_KEY, ""))
	var d := GearCatalog.doc()
	if cut != "" and (d.get("cuts", {}) as Dictionary).has(cut):
		return (d["cuts"][cut] as Dictionary).get("look", {})
	if it.base_id.begins_with("clo."):
		return GearCatalog.wear_row(it.base_id).get("look", {})
	return (d.get("gear_look", {}) as Dictionary).get(GearCatalog.armour_base(it), {})


static func _lay(kit: Dictionary, look: Dictionary) -> void:
	for k: Variant in look:
		var key := String(k)
		if key == "pieces":
			for p: Variant in (look[k] as Dictionary):
				var v: Variant = look[k][p]
				kit["pieces"][String(p)] = StringName(String(v)) if v is String and String(v).begins_with("gear_") else (int(v) if v is float and String(p) != "hem" else v)
		elif key in NAMES:
			if String(look[k]) == "":
				kit.erase(key)
			else:
				kit[key] = StringName(String(look[k]))
		else:
			kit[key] = look[k]


static func signature(gear: PlayerGear) -> String:
	return var_to_str(kit_of(gear))


## Dresses a built rig. The new body is sculpted in the background while the old one stays drawn, so nothing hitches and
## nobody is seen half dressed. False when the sculptor is busy: ask again next frame.
static func dress(rig: VoxelRig, kit: Dictionary) -> bool:
	if rig == null or not is_instance_valid(rig):
		return true
	if rig._job != null:
		return false
	var d := rig.desc.duplicate()
	d["worn_kit"] = kit
	d.erase("figure_model")
	d.erase("no_figure")
	rig.desc = d
	if rig.figure == null:
		return true                       # not sculpted yet: it is made in these clothes the first time
	var j := FigureModel.Job.new()
	j.rd = d
	j.groups = rig._layer_groups().values()
	j.want_full = true
	if not FigureModel.start(j):
		return false
	rig._job = j
	return true
