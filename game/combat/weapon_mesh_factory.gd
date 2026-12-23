class_name WeaponMeshFactory
extends RefCounted
## The weapon and shield catalogue: which archetypes exist, which family and hand count each has, and how
## the 41 weapon ids in data/combat/weapons.json map onto them. The meshes themselves are voxels, built by
## VoxelGear from data/combat/voxel_gear_volumes.json (VOXEL_GEAR_SPEC 4); the smooth, bevelled smithy that
## used to live here was deleted with the overhaul (docs/visual-audit/gear/README.md).
##
## Coordinate convention of a built weapon (WeaponKit, RigActor and ViewModel rely on it):
##   - origin: the centre of the gripping fist; +Z: along the blade or haft; -Y: the striking edge;
##   - Marker3D children "Base" / "Tip" ("BaseSocket" / "TipSocket" are aliases): the hitting segment;
##     "GripL": where the forward hand holds a two-handed weapon; "Mesh": the MeshInstance3D.
##
## Nothing smooth is left here: the loft and bevel helpers and the triplanar weapon material went when the
## arrow's ember and the spell bolt's tracer became voxel cubes (ranged_arrow_projectile.gd).

const ARCHETYPES: Array[String] = [
	"arming_sword",
	"bastard_longsword",
	"falchion",
	"battle_axe",
	"great_dane_axe",
	"flanged_mace",
	"lucerne_warhammer",
	"ash_spear",
	"halberd",
	"rondel_dagger",
	"recurve_bow",
	"spell_staff",
]

const SHIELD_KINDS: Array[String] = [
	"buckler",
	"kite_shield",
	"heater_shield",
]

## The model each weapon id is drawn with (VoxelGear item), when it is not its archetype's own. The archetype still picks the
## stance, moveset and grip; the model is only the thing in the hand. A model the gear data does not have yet falls back to
## the archetype's (model_of), so data and code can ship apart.
const MODEL_OF := {
	"wpn.blade.great": "great_sword", "wpn.blade.thin": "rapier", "wpn.blade.chopper": "chopper",
	"wpn.short.knife": "belt_knife", "wpn.short.stiletto": "stiletto", "wpn.short.sickle": "sickle", "wpn.short.parrying": "parrying_dagger",
	"wpn.heavy.hatchet": "hatchet", "wpn.heavy.war_pick": "war_pick", "wpn.heavy.woodaxe": "woodaxe",
	"wpn.blunt.club": "club", "wpn.blunt.flail": "flail", "wpn.blunt.warhammer": "warhammer", "wpn.blunt.maul": "maul",
	"wpn.polearm.boar_spear": "boar_spear", "wpn.polearm.glaive": "glaive", "wpn.polearm.pitchfork": "pitchfork", "wpn.polearm.billhook": "billhook",
	"wpn.unarmed.knuckles": "knuckles",
	"wpn.ranged.shortbow": "shortbow", "wpn.ranged.longbow": "longbow", "wpn.ranged.crossbow": "crossbow", "wpn.ranged.sling": "sling",
	"wpn.thrown.knife": "throwing_knife", "wpn.thrown.javelin": "javelin", "wpn.thrown.axe": "throwing_axe", "wpn.thrown.rock": "sling_stone",
	"wpn.thrown.flask": "oil_flask", "wpn.thrown.net": "casting_net",
}
const SHIELD_MODEL_OF := {
	"shd.round": "round_shield", "shd.tower": "tower_shield", "shd.barrel_lid": "barrel_lid", "shd.door": "plank_door",
}

const MATERIAL_TIERS: Array[String] = [
	"iron",
	"steel",
	"bronze",
	"silvered",
	"masterwork_gilt",
]

const ARCHETYPE_FAMILY := {
	"arming_sword": &"blade",
	"bastard_longsword": &"blade",
	"falchion": &"blade",
	"battle_axe": &"heavy",
	"great_dane_axe": &"heavy",
	"flanged_mace": &"blunt",
	"lucerne_warhammer": &"blunt",
	"ash_spear": &"polearm",
	"halberd": &"polearm",
	"rondel_dagger": &"short",
	"recurve_bow": &"ranged",
	"spell_staff": &"magic",
}

const ARCHETYPE_HANDS := {
	"arming_sword": 1,
	"bastard_longsword": 2,
	"falchion": 1,
	"battle_axe": 1,
	"great_dane_axe": 2,
	"flanged_mace": 1,
	"lucerne_warhammer": 2,
	"ash_spear": 2,
	"halberd": 2,
	"rondel_dagger": 1,
	"recurve_bow": 2,
	"spell_staff": 2,
}




# ==============================================================================
# Interactive Sub-Rig Node3D Classes (Bow Draw Flex & Arcane Staff Charge)
# ==============================================================================

static func list_archetypes() -> Array[String]:
	return ARCHETYPES.duplicate()


static func list_shields() -> Array[String]:
	return SHIELD_KINDS.duplicate()


static func list_material_tiers() -> Array[String]:
	return MATERIAL_TIERS.duplicate()


static func is_valid_archetype(archetype: String) -> bool:
	return archetype in ARCHETYPES


static func is_valid_shield(shield_kind: String) -> bool:
	return shield_kind in SHIELD_KINDS


static func normalize_material_tier(tier: String) -> String:
	var t := tier.strip_edges().to_lower()
	if t in MATERIAL_TIERS:
		return t
	match t:
		"gear.ferrous", "crude", "ferrous":
			return "iron"
		"gear.ferrous_fine", "fine", "tempered", "common":
			return "steel"
		"gear.alloy_soft", "copper", "brass":
			return "bronze"
		"gear.noble", "silver", "noble":
			return "silvered"
		"masterwork", "gilt", "gold", "relic", "legendary":
			return "masterwork_gilt"
		_:
			return "steel"


static func clear_cache() -> void:
	VoxelGear.clear_cache()


## Maps ANY of the 41 weapon IDs in `data/combat/weapons.json` (plus arbitrary future weapon rows)
## cleanly onto one of the 12 handcrafted PBR weapon archetypes.
static func map_weapon_id_to_archetype(weapon_id: String, weapon_row: Dictionary = {}) -> String:
	var id := weapon_id.strip_edges().to_lower()
	if id in ARCHETYPES:
		return id
	match id:
		"wpn.blade.arming", "wpn.blade.thin":
			return "arming_sword"
		"wpn.blade.long", "wpn.blade.great":
			return "bastard_longsword"
		"wpn.blade.curved", "wpn.blade.chopper":
			return "falchion"
		"wpn.short.knife", "wpn.short.dagger", "wpn.short.stiletto", "wpn.short.sickle", "wpn.short.parrying":
			return "rondel_dagger"
		"wpn.heavy.hatchet", "wpn.heavy.axe", "wpn.heavy.war_pick":
			return "battle_axe"
		"wpn.heavy.great_axe", "wpn.heavy.woodaxe":
			return "great_dane_axe"
		"wpn.blunt.club", "wpn.blunt.mace", "wpn.blunt.flail":
			return "flanged_mace"
		"wpn.blunt.warhammer", "wpn.blunt.maul", "wpn.polearm.lucerne":
			return "lucerne_warhammer"
		"wpn.blunt.staff":
			return "spell_staff"
		"wpn.polearm.spear", "wpn.polearm.boar_spear", "wpn.polearm.pitchfork":
			return "ash_spear"
		"wpn.polearm.glaive", "wpn.polearm.halberd", "wpn.polearm.billhook":
			return "halberd"
		"wpn.unarmed.fists", "wpn.unarmed.knuckles", "wpn.unarmed.gauntlet":
			return "rondel_dagger"
		"wpn.ranged.shortbow", "wpn.ranged.longbow", "wpn.ranged.crossbow", "wpn.ranged.sling":
			return "recurve_bow"
		"wpn.thrown.knife":
			return "rondel_dagger"
		# What is thrown is held in one hand: a javelin as a two-handed spear, or a flask of oil as a caster's staff (which it
		# then was, spells and all), are the wrong holds (weapons lane, stage four).
		"wpn.thrown.javelin":
			return "arming_sword"
		"wpn.thrown.net", "wpn.thrown.flask":
			return "flanged_mace"
		"wpn.thrown.axe":
			return "battle_axe"
		"wpn.thrown.rock":
			return "flanged_mace"

	# Fallback using weapon_row metadata (family, hands, tags)
	var fam := String(weapon_row.get("family", "")).to_lower()
	var tags_v: Variant = weapon_row.get("tags", [])
	var tags: Array = tags_v if tags_v is Array else []
	if "focus" in tags or fam == "magic":
		return "spell_staff"
	var hands_v: Variant = weapon_row.get("hands", 1)
	var is_two_hand := false
	if hands_v is int or hands_v is float:
		is_two_hand = int(hands_v) >= 2
	elif hands_v is Array and (2 in (hands_v as Array)) and not (1 in (hands_v as Array)):
		is_two_hand = true
	match fam:
		"blade":
			return "bastard_longsword" if is_two_hand else "arming_sword"
		"heavy":
			return "great_dane_axe" if is_two_hand else "battle_axe"
		"blunt":
			return "lucerne_warhammer" if is_two_hand else "flanged_mace"
		"polearm":
			return "halberd" if ("hooked" in tags) else "ash_spear"
		"short":
			return "rondel_dagger"
		"ranged":
			return "recurve_bow"
		"thrown":
			return "rondel_dagger"
		_:
			if id.begins_with("wpn.ranged."):
				return "recurve_bow"
			return "arming_sword"


## Selects an appropriate default material tier for a weapons.json row.
static func map_weapon_id_to_material_tier(weapon_id: String, weapon_row: Dictionary = {}) -> String:
	var tags_v: Variant = weapon_row.get("tags", [])
	var tags: Array = tags_v if tags_v is Array else []
	var mats_v: Variant = weapon_row.get("materials", [])
	var mats: Array = mats_v if mats_v is Array else []
	var val := float(weapon_row.get("value", 1.0))
	if "focus" in tags or weapon_id == "wpn.blunt.staff":
		return "masterwork_gilt"
	if "noble" in tags and val >= 2.0:
		return "masterwork_gilt"
	if "gear.noble" in mats and "duelling" in tags:
		return "silvered"
	if "gear.ferrous_fine" in mats and val >= 1.2:
		return "steel"
	if "gear.alloy_soft" in mats and not ("gear.ferrous_fine" in mats):
		return "bronze"
	if val <= 0.45:
		return "iron"
	return "steel"


## Maps any `data/combat/shields.json` id onto one of the 3 handcrafted PBR shields.
static func map_shield_id_to_kind(shield_id: String, _shield_row: Dictionary = {}) -> String:
	var id := shield_id.strip_edges().to_lower()
	if id in SHIELD_KINDS:
		return id
	match id:
		"shd.buckler", "shd.round", "shd.barrel_lid":
			return "buckler"
		"shd.tower", "shd.door", "shd.kite":
			return "kite_shield"
		"shd.heater":
			return "heater_shield"
		_:
			return "heater_shield"


## The VoxelGear item a weapon id is drawn with: its own model, else its archetype's.
static func model_of(weapon_id: String, archetype: String) -> String:
	var m := String(MODEL_OF.get(weapon_id, ""))
	return m if m != "" and VoxelGear.has_item(m) else archetype


## A weapon to hold: `model`'s mesh with `archetype`'s family, hands and hold, so stances and grips read it as they do the
## twelve. "" or an unknown model builds the archetype's own.
static func build_item(model: String, archetype: String, material_tier: String = "steel") -> Node3D:
	if model == "" or model == archetype or not VoxelGear.has_item(model):
		return build_weapon(archetype, material_tier)
	var n := ItemModels.build(model, normalize_material_tier(material_tier))
	n.set_meta(&"model", model)
	n.set_meta(&"archetype", archetype)
	n.set_meta(&"family", ARCHETYPE_FAMILY.get(archetype, &"blade"))
	n.set_meta(&"hands", int(ARCHETYPE_HANDS.get(archetype, 1)))
	return n


static func build_shield_item(shield_id: String, shield_kind: String, material_tier: String = "steel") -> Node3D:
	var m := String(SHIELD_MODEL_OF.get(shield_id, ""))
	if m == "" or not VoxelGear.has_item(m):
		var plain := build_shield(shield_kind, material_tier)
		if plain != null and shield_id != "":
			plain.set_meta(&"shield_id", shield_id)
		return plain
	var n := VoxelGear.build_shield(m, normalize_material_tier(material_tier))
	n.set_meta(&"model", m)
	n.set_meta(&"shield_id", shield_id)
	n.set_meta(&"shield_kind", shield_kind)
	return n


## Builds any of the 12 weapon archetypes in the requested material tier: voxels (VoxelGear).
static func build_weapon(archetype: String, material_tier: String = "steel") -> Node3D:
	var arch := archetype.strip_edges().to_lower()
	if not is_valid_archetype(arch):
		arch = map_weapon_id_to_archetype(arch)
	return VoxelGear.build_weapon(arch, normalize_material_tier(material_tier))


## Builds any of the 3 off-hand shields ("buckler", "kite_shield", "heater_shield"): voxels (VoxelGear).
## The heraldry colours are kept for callers that pass them; a shield's device now comes from its grid
## (VoxelGear.build_shield takes a heraldry seed for the tincture pair).
static func build_shield(
	shield_kind: String,
	material_tier: String = "steel",
	_heraldry_primary: Color = Color(0.62, 0.14, 0.15),
	_heraldry_secondary: Color = Color(0.86, 0.69, 0.28)
) -> Node3D:
	var kind := shield_kind.strip_edges().to_lower()
	if not is_valid_shield(kind):
		kind = map_shield_id_to_kind(kind)
	return VoxelGear.build_shield(kind, normalize_material_tier(material_tier))


## Utility: counts total triangles across all MeshInstance3D descendants of a Node3D rig.
static func count_node_triangles(node: Node) -> int:
	if node == null:
		return 0
	var total := 0
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			total += count_mesh_triangles(mi.mesh)
	for ch in node.get_children():
		total += count_node_triangles(ch)
	return total


## Utility: counts total surfaces across all MeshInstance3D descendants of a Node3D rig.
static func count_node_surfaces(node: Node) -> int:
	if node == null:
		return 0
	var total := 0
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			total += mi.mesh.get_surface_count()
	for ch in node.get_children():
		total += count_node_surfaces(ch)
	return total


static func count_mesh_triangles(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		if arrays.is_empty():
			continue
		var idx: Variant = arrays[Mesh.ARRAY_INDEX]
		if idx is PackedInt32Array and (idx as PackedInt32Array).size() > 0:
			total += (idx as PackedInt32Array).size() / 3
		else:
			var verts: Variant = arrays[Mesh.ARRAY_VERTEX]
			if verts is PackedVector3Array:
				total += (verts as PackedVector3Array).size() / 3
	return total


static func _build_nocked_arrow_node(tier: String = "steel") -> Node3D:
	var arrow := VoxelGear.build_arrow(normalize_material_tier(tier))
	arrow.name = "NockedArrow"
	return arrow

