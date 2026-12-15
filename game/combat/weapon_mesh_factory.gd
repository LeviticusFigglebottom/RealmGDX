class_name WeaponMeshFactory
extends RefCounted
## High-Detail Multi-Material PBR Medieval Weapon & Shield Smithy for RealmGDX.
##
## Procedurally forges all 12 playable weapon archetypes + 3 off-hand shields as indexed,
## multi-surface ArrayMeshes built via SurfaceTool with crisp beveled/smooth normals,
## baked AO vertex colors, ViewModel PBR UV surface-kind tags, and cached OrganicPropMaterials
## (`pbr_surface_triplanar.gdshader` with genuine metallic 0.85-0.95 specular on steel/iron/
## bronze/brass/silver, woodgrain ash/yew hafts, and ribbed leather grips).
##
## Coordinate Convention (100% compatible with WeaponKit, RigActor & ViewModel):
##   - Origin (0, 0, 0): primary right-hand grip center.
##   - +Z: blade / haft length axis (or forward shooting axis for recurve_bow).
##   - -Y: primary striking edge / axe beard / hammer face.
##   - Every built weapon Node3D includes named Marker3D children:
##       - "BaseSocket" & "TipSocket" (blade/head sweep segment for WeaponTrailVfx & melee hitboxes)
##       - "Base" & "Tip" (exact aliases for legacy HitSweeper / RigActor / ViewModel callers)
##       - "GripL" (off-hand grip marker on 1.5H / 2H weapons)
##       - "Mesh" (primary MeshInstance3D)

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

## UV.y surface-kind tags understood by `viewmodel_depth.gdshader` (`use_voxel_surface_pbr`).
const UV_KIND_LEATHER := 0.0
const UV_KIND_WOOD := 3.0
const UV_KIND_METAL := 4.0
const UV_KIND_CRYSTAL := 5.0

static var _material_cache: Dictionary = {}


# ==============================================================================
# Interactive Sub-Rig Node3D Classes (Bow Draw Flex & Arcane Staff Charge)
# ==============================================================================

## Interactive Recurve Bow root exposing `set_draw_amount(t: float)` for live limb flex,
## taut bowstring pullback, and nocked broadhead arrow draw.
class RecurveBowRig extends Node3D:
	var draw_amount: float = 0.0
	var brace_z: float = -0.16
	var max_draw_z: float = -0.56
	var tip_y: float = 0.66
	var tip_z_rest: float = -0.15
	var string_mesh_inst: MeshInstance3D = null
	var arrow_node: Node3D = null
	var upper_limb_node: Node3D = null
	var lower_limb_node: Node3D = null
	var _string_mat: StandardMaterial3D = null

	func set_draw_amount(t: float) -> void:
		draw_amount = clampf(t, 0.0, 1.0)
		var flex := draw_amount * draw_amount * 0.14
		if upper_limb_node != null:
			upper_limb_node.rotation.x = flex
		if lower_limb_node != null:
			lower_limb_node.rotation.x = -flex
		var cur_tip_y := tip_y - draw_amount * 0.032
		var cur_tip_z := tip_z_rest - draw_amount * 0.085
		var nock_z := lerpf(brace_z, max_draw_z, draw_amount)
		if arrow_node != null:
			arrow_node.position = Vector3(0.0, 0.012, nock_z)
		_rebuild_string(Vector3(0.0, cur_tip_y, cur_tip_z), Vector3(0.0, 0.012, nock_z), Vector3(0.0, -cur_tip_y, cur_tip_z))

	func _rebuild_string(p_top: Vector3, p_mid: Vector3, p_bot: Vector3) -> void:
		if string_mesh_inst == null:
			return
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r := 0.0028
		var col := Color(0.86, 0.80, 0.68, 1.0)
		WeaponMeshFactory._add_tube_segment(st, p_top, p_mid, r, r, 6, col, col, UV_KIND_LEATHER)
		WeaponMeshFactory._add_tube_segment(st, p_mid, p_bot, r, r, 6, col, col, UV_KIND_LEATHER)
		st.index()
		var arr_mesh := st.commit()
		if _string_mat != null and arr_mesh.get_surface_count() > 0:
			arr_mesh.surface_set_material(0, _string_mat)
			arr_mesh.surface_set_name(0, "bowstring")
		string_mesh_inst.mesh = arr_mesh


## Interactive Spell Staff root exposing `set_charge_amount(t: float)` for arcane focus crystal
## emissive intensity pulse & gentle scale swell.
class SpellStaffRig extends Node3D:
	var charge_amount: float = 0.0
	var crystal_mesh_inst: MeshInstance3D = null
	var crystal_material: StandardMaterial3D = null
	var base_emission: Color = Color(1.0, 0.64, 0.16)
	var charged_emission: Color = Color(1.0, 0.90, 0.48)

	func set_charge_amount(t: float) -> void:
		charge_amount = clampf(t, 0.0, 1.0)
		if crystal_material != null:
			crystal_material.emission = base_emission.lerp(charged_emission, charge_amount)
			crystal_material.emission_energy_multiplier = lerpf(1.35, 5.6, charge_amount)
			crystal_material.albedo_color = Color(0.95, 0.70, 0.25).lerp(Color(1.0, 0.95, 0.72), charge_amount)
		if crystal_mesh_inst != null:
			var s := lerpf(1.0, 1.18, charge_amount)
			crystal_mesh_inst.scale = Vector3(s, s, s)


# ==============================================================================
# Public API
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
	_material_cache.clear()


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
		"wpn.blunt.warhammer", "wpn.blunt.maul":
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
		"wpn.thrown.javelin", "wpn.thrown.net":
			return "ash_spear"
		"wpn.thrown.axe":
			return "battle_axe"
		"wpn.thrown.rock":
			return "flanged_mace"
		"wpn.thrown.flask":
			return "spell_staff"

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
	elif hands_v is Array and (2 in hands_v) and not (1 in hands_v):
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
			return "ash_spear" if id.contains("javelin") else "rondel_dagger"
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


## Builds any of the 12 handcrafted PBR weapon archetypes with the requested material finish tier.
static func build_weapon(archetype: String, material_tier: String = "steel") -> Node3D:
	var arch := archetype.strip_edges().to_lower()
	if not is_valid_archetype(arch):
		arch = map_weapon_id_to_archetype(arch)
	var tier := normalize_material_tier(material_tier)
	if not VoxelRig.legacy_gear:
		return VoxelGear.build_weapon(arch, tier)

	if arch == "recurve_bow":
		return _build_recurve_bow(tier)
	if arch == "spell_staff":
		return _build_spell_staff(tier)

	var root := Node3D.new()
	root.name = "Weapon_" + arch
	var buckets := _make_buckets()
	var sockets := {}

	match arch:
		"arming_sword":
			sockets = _forge_arming_sword(buckets, tier)
		"bastard_longsword":
			sockets = _forge_bastard_longsword(buckets, tier)
		"falchion":
			sockets = _forge_falchion(buckets, tier)
		"battle_axe":
			sockets = _forge_battle_axe(buckets, tier)
		"great_dane_axe":
			sockets = _forge_great_dane_axe(buckets, tier)
		"flanged_mace":
			sockets = _forge_flanged_mace(buckets, tier)
		"lucerne_warhammer":
			sockets = _forge_lucerne_warhammer(buckets, tier)
		"ash_spear":
			sockets = _forge_ash_spear(buckets, tier)
		"halberd":
			sockets = _forge_halberd(buckets, tier)
		"rondel_dagger":
			sockets = _forge_rondel_dagger(buckets, tier)
		_:
			sockets = _forge_arming_sword(buckets, tier)

	var mesh := _commit_buckets(buckets, tier)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	root.add_child(mi)

	var base_pos: Vector3 = sockets.get("base", Vector3(0.0, 0.0, 0.25))
	var tip_pos: Vector3 = sockets.get("tip", Vector3(0.0, 0.0, 1.0))
	_attach_weapon_sockets(root, base_pos, tip_pos, sockets.get("grip_l", null))
	_stamp_weapon_meta(root, arch, tier, mesh)
	return root


## Builds any of the 3 handcrafted off-hand PBR shields ("buckler", "kite_shield", "heater_shield").
static func build_shield(
	shield_kind: String,
	material_tier: String = "steel",
	heraldry_primary: Color = Color(0.62, 0.14, 0.15),
	heraldry_secondary: Color = Color(0.86, 0.69, 0.28)
) -> Node3D:
	var kind := shield_kind.strip_edges().to_lower()
	if not is_valid_shield(kind):
		kind = map_shield_id_to_kind(kind)
	var tier := normalize_material_tier(material_tier)
	if not VoxelRig.legacy_gear:
		return VoxelGear.build_shield(kind, tier)

	var root := Node3D.new()
	root.name = "Shield_" + kind
	var buckets := _make_buckets()
	var sockets := {}

	match kind:
		"buckler":
			sockets = _forge_buckler(buckets, tier)
		"kite_shield":
			sockets = _forge_kite_shield(buckets, tier, heraldry_primary, heraldry_secondary)
		"heater_shield":
			sockets = _forge_heater_shield(buckets, tier, Color(0.16, 0.29, 0.58), heraldry_secondary)
		_:
			sockets = _forge_heater_shield(buckets, tier, heraldry_primary, heraldry_secondary)

	var mesh := _commit_buckets(buckets, tier)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	root.add_child(mi)

	var base_pos: Vector3 = sockets.get("base", Vector3(0.0, -0.22, 0.08))
	var tip_pos: Vector3 = sockets.get("tip", Vector3(0.0, 0.22, 0.08))
	_attach_weapon_sockets(root, base_pos, tip_pos, null)
	var center := Marker3D.new()
	center.name = "ShieldCenter"
	center.position = sockets.get("center", Vector3(0.0, 0.0, 0.10))
	root.add_child(center)

	root.set_meta(&"shield_kind", kind)
	root.set_meta(&"material_tier", tier)
	root.set_meta(&"family", &"shield")
	root.set_meta(&"hands", 1)
	root.set_meta(&"triangle_count", count_mesh_triangles(mesh))
	root.set_meta(&"surface_count", mesh.get_surface_count())
	return root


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


# ==============================================================================
# Cached PBR Material Pool (Built on OrganicPropMaterials triplanar PBR shader)
# ==============================================================================

static func get_weapon_material(material_tier: String, role: String) -> Material:
	var tier := normalize_material_tier(material_tier)
	var key := tier + "::" + role
	if _material_cache.has(key):
		return _material_cache[key] as Material

	var mat: Material = null
	if role == "glow":
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(1.0, 0.80, 0.34)
		sm.roughness = 0.16
		sm.metallic = 0.25
		sm.emission_enabled = true
		sm.emission = Color(1.0, 0.68, 0.18)
		sm.emission_energy_multiplier = 2.4
		sm.vertex_color_use_as_albedo = true
		mat = sm
	elif role == "bowstring":
		var bm := StandardMaterial3D.new()
		bm.albedo_color = Color(0.84, 0.78, 0.66)
		bm.roughness = 0.78
		bm.metallic = 0.0
		bm.vertex_color_use_as_albedo = true
		mat = bm
	else:
		mat = _create_triplanar_weapon_material(tier, role)

	_material_cache[key] = mat
	return mat


static func _create_triplanar_weapon_material(tier: String, role: String) -> ShaderMaterial:
	# Reuses RealmGDX's cached OrganicPropMaterials triplanar PBR shader (`pbr_surface_triplanar.gdshader`).
	var kind := OrganicPropMaterials.KIND_METAL
	var albedo := Color(0.75, 0.78, 0.82)
	var roughness := 0.24
	var metallic := 0.92
	var specular := 0.74
	var detail_scale := 4.5
	var bump := 0.36
	var wear := 0.18
	var vcolor_blend := 0.85

	match role:
		"blade":
			kind = OrganicPropMaterials.KIND_METAL
			detail_scale = 5.0
			match tier:
				"iron":
					albedo = Color(0.42, 0.44, 0.47)
					roughness = 0.37
					metallic = 0.87
					specular = 0.65
					bump = 0.56
					wear = 0.38
				"steel":
					albedo = Color(0.78, 0.81, 0.86)
					roughness = 0.22
					metallic = 0.93
					specular = 0.78
					bump = 0.34
					wear = 0.16
				"bronze":
					albedo = Color(0.76, 0.57, 0.31)
					roughness = 0.30
					metallic = 0.88
					specular = 0.70
					bump = 0.44
					wear = 0.30
				"silvered":
					albedo = Color(0.90, 0.93, 0.98)
					roughness = 0.16
					metallic = 0.95
					specular = 0.84
					bump = 0.24
					wear = 0.08
				"masterwork_gilt":
					albedo = Color(0.84, 0.87, 0.91)
					roughness = 0.17
					metallic = 0.95
					specular = 0.86
					bump = 0.28
					wear = 0.08
		"fittings":
			kind = OrganicPropMaterials.KIND_METAL
			detail_scale = 5.5
			match tier:
				"iron":
					albedo = Color(0.28, 0.29, 0.32)
					roughness = 0.42
					metallic = 0.86
					specular = 0.60
					bump = 0.58
					wear = 0.40
				"steel":
					albedo = Color(0.82, 0.65, 0.28)
					roughness = 0.26
					metallic = 0.91
					specular = 0.74
					bump = 0.36
					wear = 0.18
				"bronze":
					albedo = Color(0.56, 0.41, 0.22)
					roughness = 0.36
					metallic = 0.86
					specular = 0.64
					bump = 0.50
					wear = 0.36
				"silvered":
					albedo = Color(0.87, 0.89, 0.94)
					roughness = 0.19
					metallic = 0.94
					specular = 0.80
					bump = 0.28
					wear = 0.10
				"masterwork_gilt":
					albedo = Color(0.96, 0.77, 0.27)
					roughness = 0.18
					metallic = 0.95
					specular = 0.86
					bump = 0.26
					wear = 0.08
		"haft":
			kind = OrganicPropMaterials.KIND_CARVED_WOOD
			albedo = Color(0.50, 0.35, 0.21) if tier != "masterwork_gilt" else Color(0.42, 0.26, 0.15)
			roughness = 0.64
			metallic = 0.0
			specular = 0.34
			detail_scale = 4.2
			bump = 0.68
			wear = 0.24
		"grip":
			kind = OrganicPropMaterials.KIND_CLOTH
			albedo = Color(0.35, 0.20, 0.12) if tier != "masterwork_gilt" else Color(0.42, 0.14, 0.12)
			roughness = 0.68
			metallic = 0.0
			specular = 0.28
			detail_scale = 6.0
			bump = 0.52
			wear = 0.26
		"heraldry":
			kind = OrganicPropMaterials.KIND_CLOTH
			albedo = Color(1.0, 1.0, 1.0)
			roughness = 0.72
			metallic = 0.05
			specular = 0.32
			detail_scale = 4.0
			bump = 0.44
			wear = 0.20
			vcolor_blend = 1.0

	var mat := OrganicPropMaterials.create_vertex_tinted_material(kind, roughness, metallic)
	mat.set_shader_parameter(&"albedo_color", albedo)
	mat.set_shader_parameter(&"vertex_color_blend", vcolor_blend)
	mat.set_shader_parameter(&"specular_base", specular)
	mat.set_shader_parameter(&"detail_scale", detail_scale)
	mat.set_shader_parameter(&"bump_strength", bump)
	mat.set_shader_parameter(&"wear_strength", wear)
	mat.set_shader_parameter(&"moss_strength", 0.0)
	mat.set_shader_parameter(&"ao_strength", 0.36)
	mat.set_shader_parameter(&"water_level", -100.0)
	return mat


# ==============================================================================
# Surface Buckets & Core Procedural Geometry Primitives
# ==============================================================================

static func _make_buckets() -> Dictionary:
	var out := {}
	for role: String in ["blade", "fittings", "haft", "grip", "heraldry", "glow"]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		out[role] = {"st": st, "count": 0}
	return out


static func _commit_buckets(buckets: Dictionary, tier: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for role: String in ["blade", "fittings", "haft", "grip", "heraldry", "glow"]:
		var entry: Dictionary = buckets[role]
		if int(entry["count"]) <= 0:
			continue
		var st := entry["st"] as SurfaceTool
		st.index()
		var surf_idx := mesh.get_surface_count()
		st.commit(mesh)
		mesh.surface_set_name(surf_idx, role)
		mesh.surface_set_material(surf_idx, get_weapon_material(tier, role))
	return mesh


static func _emit_tri(
	bucket: Dictionary,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	desired_out: Vector3,
	ca: Color,
	cb: Color,
	cc: Color,
	uv_a: Vector2,
	uv_b: Vector2,
	uv_c: Vector2,
	na: Vector3 = Vector3.ZERO,
	nb: Vector3 = Vector3.ZERO,
	nc: Vector3 = Vector3.ZERO
) -> void:
	var st := bucket["st"] as SurfaceTool
	var fn := (c - a).cross(b - a)
	if fn.length_squared() < 1e-12:
		return
	var v1 := b
	var v2 := c
	var c1 := cb
	var c2 := cc
	var u1 := uv_b
	var u2 := uv_c
	var n1 := nb
	var n2 := nc
	if desired_out.length_squared() > 1e-10 and fn.dot(desired_out) < 0.0:
		v1 = c; v2 = b
		c1 = cc; c2 = cb
		u1 = uv_c; u2 = uv_b
		n1 = nc; n2 = nb
		fn = -fn
	var unit_fn := fn.normalized()
	var rn0 := na.normalized() if na.length_squared() > 1e-8 else unit_fn
	var rn1 := n1.normalized() if n1.length_squared() > 1e-8 else unit_fn
	var rn2 := n2.normalized() if n2.length_squared() > 1e-8 else unit_fn
	st.set_normal(rn0); st.set_color(ca); st.set_uv(uv_a); st.add_vertex(a)
	st.set_normal(rn1); st.set_color(c1); st.set_uv(u1); st.add_vertex(v1)
	st.set_normal(rn2); st.set_color(c2); st.set_uv(u2); st.add_vertex(v2)
	bucket["count"] = int(bucket["count"]) + 1


static func _emit_quad(
	bucket: Dictionary,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	desired_out: Vector3,
	ca: Color,
	cb: Color,
	cc: Color,
	cd: Color,
	uv_v: float,
	na: Vector3 = Vector3.ZERO,
	nb: Vector3 = Vector3.ZERO,
	nc: Vector3 = Vector3.ZERO,
	nd: Vector3 = Vector3.ZERO
) -> void:
	_emit_tri(bucket, a, b, c, desired_out, ca, cb, cc, Vector2(0.0, uv_v), Vector2(1.0, uv_v), Vector2(1.0, uv_v), na, nb, nc)
	_emit_tri(bucket, a, c, d, desired_out, ca, cc, cd, Vector2(0.0, uv_v), Vector2(1.0, uv_v), Vector2(0.0, uv_v), na, nc, nd)


## Lofts an ordered list of cross-section rings `{pts: Array[Vector3], colors: Array[Color]}`
## into a watertight manifold with guaranteed outward-facing CW triangles and optional crisp bevels.
static func _add_loft(
	bucket: Dictionary,
	rings: Array,
	close_start: bool,
	close_end: bool,
	uv_v: float,
	flat_faces: bool = false
) -> void:
	if rings.size() < 2:
		return
	var n: int = (rings[0]["pts"] as Array).size()
	if n < 3:
		return
	var centers: Array[Vector3] = []
	for r_dict: Dictionary in rings:
		var pts: Array = r_dict["pts"]
		var ctr := Vector3.ZERO
		for p: Vector3 in pts:
			ctr += p
		centers.append(ctr / float(pts.size()))

	for ri in range(rings.size() - 1):
		var r0: Dictionary = rings[ri]
		var r1: Dictionary = rings[ri + 1]
		var p0: Array = r0["pts"]
		var p1: Array = r1["pts"]
		var c0: Array = r0["colors"]
		var c1: Array = r1["colors"]
		var ctr0 := centers[ri]
		var ctr1 := centers[ri + 1]
		for i in n:
			var j := (i + 1) % n
			var a: Vector3 = p0[i]
			var b: Vector3 = p0[j]
			var c: Vector3 = p1[j]
			var d: Vector3 = p1[i]
			var mid_quad := (a + b + c + d) * 0.25
			var mid_ctr := (ctr0 + ctr1) * 0.5
			var out_dir := mid_quad - mid_ctr
			if out_dir.length_squared() < 1e-10:
				out_dir = Vector3.UP
			if flat_faces:
				_emit_quad(bucket, a, b, c, d, out_dir, c0[i], c0[j], c1[j], c1[i], uv_v)
			else:
				var na := (a - ctr0).normalized() if (a - ctr0).length_squared() > 1e-9 else out_dir.normalized()
				var nb := (b - ctr0).normalized() if (b - ctr0).length_squared() > 1e-9 else out_dir.normalized()
				var nc := (c - ctr1).normalized() if (c - ctr1).length_squared() > 1e-9 else out_dir.normalized()
				var nd := (d - ctr1).normalized() if (d - ctr1).length_squared() > 1e-9 else out_dir.normalized()
				_emit_quad(bucket, a, b, c, d, out_dir, c0[i], c0[j], c1[j], c1[i], uv_v, na, nb, nc, nd)

	if close_start:
		var r_start: Dictionary = rings[0]
		var ps: Array = r_start["pts"]
		var cs: Array = r_start["colors"]
		var cap_out := (centers[0] - centers[1]).normalized()
		if cap_out.length_squared() < 1e-8:
			cap_out = Vector3(0.0, 0.0, -1.0)
		var c_avg := _avg_color(cs)
		for i in n:
			var j := (i + 1) % n
			_emit_tri(bucket, centers[0], ps[j], ps[i], cap_out, c_avg, cs[j], cs[i], Vector2(0.5, uv_v), Vector2(1.0, uv_v), Vector2(0.0, uv_v))

	if close_end:
		var r_end: Dictionary = rings[rings.size() - 1]
		var pe: Array = r_end["pts"]
		var ce: Array = r_end["colors"]
		var cap_out := (centers[centers.size() - 1] - centers[centers.size() - 2]).normalized()
		if cap_out.length_squared() < 1e-8:
			cap_out = Vector3(0.0, 0.0, 1.0)
		var c_avg := _avg_color(ce)
		for i in n:
			var j := (i + 1) % n
			_emit_tri(bucket, centers[centers.size() - 1], pe[i], pe[j], cap_out, c_avg, ce[i], ce[j], Vector2(0.5, uv_v), Vector2(0.0, uv_v), Vector2(1.0, uv_v))


static func _avg_color(cols: Array) -> Color:
	var r := 0.0; var g := 0.0; var b := 0.0; var a := 0.0
	for c: Color in cols:
		r += c.r; g += c.g; b += c.b; a += c.a
	var inv := 1.0 / maxf(float(cols.size()), 1.0)
	return Color(r * inv, g * inv, b * inv, a * inv)


static func _ellipse_ring(center: Vector3, rx: float, ry: float, segs: int, col: Color, basis: Basis = Basis.IDENTITY) -> Dictionary:
	var pts: Array = []
	var cols: Array = []
	for i in segs:
		var ang := float(i) / float(segs) * TAU
		var local := Vector3(cos(ang) * rx, sin(ang) * ry, 0.0)
		pts.append(center + basis * local)
		var shade := 0.92 + 0.12 * sin(ang)
		cols.append(Color(col.r * shade, col.g * shade, col.b * shade, col.a))
	return {"pts": pts, "colors": cols}


## Builds an 8-point double-edged diamond sword blade cross-section with a recessed central fuller!
## Width is along Y (-half_w .. +half_w, keen cutting edges); thickness is along X.
static func _fullered_blade_ring(
	z: float,
	half_w: float,
	half_t: float,
	fuller_w: float,
	fuller_t: float,
	edge_col: Color,
	ridge_col: Color,
	fuller_col: Color,
	y_offset: float = 0.0
) -> Dictionary:
	var hw := maxf(half_w, 0.001)
	var ht := maxf(half_t, 0.0008)
	var fw := clampf(fuller_w, 0.0005, hw * 0.65)
	var ft := clampf(fuller_t, 0.0004, ht)
	var pts: Array = [
		Vector3(0.0, y_offset - hw, z),        # 0: primary cutting edge (-Y)
		Vector3(ht, y_offset - fw, z),         # 1: +X lower fuller ridge
		Vector3(ft, y_offset, z),              # 2: +X fuller trough center
		Vector3(ht, y_offset + fw, z),         # 3: +X upper fuller ridge
		Vector3(0.0, y_offset + hw, z),        # 4: back cutting edge (+Y)
		Vector3(-ht, y_offset + fw, z),        # 5: -X upper fuller ridge
		Vector3(-ft, y_offset, z),             # 6: -X fuller trough center
		Vector3(-ht, y_offset - fw, z),        # 7: -X lower fuller ridge
	]
	var cols: Array = [
		edge_col, ridge_col, fuller_col, ridge_col,
		edge_col, ridge_col, fuller_col, ridge_col,
	]
	return {"pts": pts, "colors": cols}


## Builds a 4-point diamond-section blade / spearhead / dagger ring.
static func _diamond_ring(z: float, half_t: float, half_w_neg_y: float, half_w_pos_y: float, edge_col: Color, ridge_col: Color, y_center: float = 0.0) -> Dictionary:
	var pts: Array = [
		Vector3(0.0, y_center - half_w_neg_y, z),
		Vector3(half_t, y_center, z),
		Vector3(0.0, y_center + half_w_pos_y, z),
		Vector3(-half_t, y_center, z),
	]
	var cols: Array = [edge_col, ridge_col, edge_col, ridge_col]
	return {"pts": pts, "colors": cols}


## Adds a closed, beveled octagonal / multi-sided cylinder or tapered frustum along an arbitrary segment.
static func _add_cylinder(
	bucket: Dictionary,
	p0: Vector3,
	p1: Vector3,
	r0x: float,
	r0y: float,
	r1x: float,
	r1y: float,
	segs: int,
	col0: Color,
	col1: Color,
	uv_v: float,
	close_caps: bool = true,
	flat_faces: bool = false
) -> void:
	var dir := p1 - p0
	if dir.length_squared() < 1e-10:
		return
	var z_ax := dir.normalized()
	var up := Vector3.UP if absf(z_ax.y) < 0.96 else Vector3.RIGHT
	var x_ax := up.cross(z_ax).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	var bas := Basis(x_ax, y_ax, z_ax)
	var rings := [
		_ellipse_ring(p0, r0x, r0y, segs, col0, bas),
		_ellipse_ring(p1, r1x, r1y, segs, col1, bas),
	]
	_add_loft(bucket, rings, close_caps, close_caps, uv_v, flat_faces)


## Adds a ribbed wrapped leather grip between z0 and z1 along +Z.
static func _add_leather_grip(
	bucket: Dictionary,
	z0: float,
	z1: float,
	rx: float,
	ry: float,
	ribs: int,
	col: Color,
	segs: int = 10
) -> void:
	var rings: Array = []
	var steps := maxi(ribs * 2, 4)
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var z := lerpf(z0, z1, t)
		var waist := 1.0 - 0.12 * sin(t * PI)
		var rib_bump := 1.0 + (0.08 if (i % 2 == 1 and i > 0 and i < steps) else -0.02)
		var shade := 1.08 if (i % 2 == 1) else 0.84
		var c := Color(col.r * shade, col.g * shade, col.b * shade, 1.0)
		rings.append(_ellipse_ring(Vector3(0.0, 0.0, z), rx * waist * rib_bump, ry * waist * rib_bump, segs, c))
	_add_loft(bucket, rings, true, true, UV_KIND_LEATHER, false)


## Adds a beveled rectangular bar / block (aligned with local axes, centered at `center`).
static func _add_bevel_box(
	bucket: Dictionary,
	center: Vector3,
	half_ext: Vector3,
	col: Color,
	uv_v: float,
	bevel: float = 0.22
) -> void:
	var bx := half_ext.x * clampf(1.0 - bevel, 0.5, 0.98)
	var by := half_ext.y * clampf(1.0 - bevel, 0.5, 0.98)
	var bz := half_ext.z * clampf(1.0 - bevel, 0.5, 0.98)
	var rings: Array = []
	var z_levels := [
		[-half_ext.z, bx, by, 0.86],
		[-bz, half_ext.x, half_ext.y, 1.0],
		[bz, half_ext.x, half_ext.y, 1.02],
		[half_ext.z, bx, by, 0.90],
	]
	for zl: Array in z_levels:
		var zz := center.z + float(zl[0])
		var rx := float(zl[1])
		var ry := float(zl[2])
		var sh := float(zl[3])
		var c := Color(col.r * sh, col.g * sh, col.b * sh, 1.0)
		var pts: Array = [
			Vector3(center.x - rx, center.y - ry, zz),
			Vector3(center.x + rx, center.y - ry, zz),
			Vector3(center.x + rx, center.y + ry, zz),
			Vector3(center.x - rx, center.y + ry, zz),
		]
		rings.append({"pts": pts, "colors": [c, c, c, c]})
	_add_loft(bucket, rings, true, true, uv_v, true)


## Adds a forged circular rivet stud protruding along `normal`.
static func _add_rivet(bucket: Dictionary, pos: Vector3, normal: Vector3, radius: float, height: float, col: Color) -> void:
	var n := normal.normalized()
	_add_cylinder(bucket, pos - n * (height * 0.25), pos + n * height, radius, radius, radius * 0.45, radius * 0.45, 6, col * 0.85, col * 1.12, UV_KIND_METAL, true, true)


## Adds a curved tube along an array of 3D polyline points with per-point (rx, ry) radii.
static func _add_polyline_tube(
	bucket: Dictionary,
	points: Array,
	radii: Array,
	segs: int,
	col: Color,
	uv_v: float,
	close_caps: bool = true,
	flat_faces: bool = false
) -> void:
	if points.size() < 2:
		return
	var rings: Array = []
	for i in points.size():
		var p: Vector3 = points[i]
		var tan_v: Vector3
		if i == 0:
			tan_v = (points[1] as Vector3) - p
		elif i == points.size() - 1:
			tan_v = p - (points[i - 1] as Vector3)
		else:
			tan_v = (points[i + 1] as Vector3) - (points[i - 1] as Vector3)
		var z_ax := tan_v.normalized() if tan_v.length_squared() > 1e-10 else Vector3.FORWARD
		var ref_up := Vector3.RIGHT if absf(z_ax.x) < 0.90 else Vector3.UP
		var y_ax := z_ax.cross(ref_up).normalized()
		var x_ax := y_ax.cross(z_ax).normalized()
		var bas := Basis(x_ax, y_ax, z_ax)
		var rv: Vector2 = radii[i]
		rings.append(_ellipse_ring(p, rv.x, rv.y, segs, col, bas))
	_add_loft(bucket, rings, close_caps, close_caps, uv_v, flat_faces)


## Direct SurfaceTool tube helper used by dynamic bowstring rebuilding.
static func _add_tube_segment(st: SurfaceTool, p0: Vector3, p1: Vector3, r0: float, r1: float, segs: int, c0: Color, c1: Color, uv_v: float) -> void:
	var dir := p1 - p0
	if dir.length_squared() < 1e-10:
		return
	var z_ax := dir.normalized()
	var up := Vector3.UP if absf(z_ax.y) < 0.95 else Vector3.RIGHT
	var x_ax := up.cross(z_ax).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	var b := {"st": st, "count": 0}
	var bas := Basis(x_ax, y_ax, z_ax)
	_add_loft(b, [_ellipse_ring(p0, r0, r0, segs, c0, bas), _ellipse_ring(p1, r1, r1, segs, c1, bas)], false, false, uv_v, false)


## Adds an extruded forged axe / halberd blade profile in the Y-Z plane with beveled sharp outer edge!
## `profile_back` and `profile_edge` are matching arrays of Vector2(y, z) points along the socket & cutting arc.
static func _add_forged_axe_blade(
	bucket: Dictionary,
	profile_back: Array,
	profile_edge: Array,
	cheek_half_t: float,
	bevel_half_t: float,
	cheek_col: Color,
	edge_col: Color
) -> void:
	var m := mini(profile_back.size(), profile_edge.size())
	if m < 2:
		return
	var rings: Array = []
	for i in m:
		var pb: Vector2 = profile_back[i]
		var pe: Vector2 = profile_edge[i]
		var pm := pb.lerp(pe, 0.72)  # bevel shoulder near the honed cutting edge
		var pts: Array = [
			Vector3(0.0, pe.x, pe.y),                  # keen edge
			Vector3(bevel_half_t, pm.x, pm.y),         # +X bevel shoulder
			Vector3(cheek_half_t, pb.x, pb.y),         # +X socket cheek
			Vector3(-cheek_half_t, pb.x, pb.y),        # -X socket cheek
			Vector3(-bevel_half_t, pm.x, pm.y),        # -X bevel shoulder
		]
		var cols: Array = [edge_col, cheek_col * 1.05, cheek_col * 0.86, cheek_col * 0.86, cheek_col * 1.05]
		rings.append({"pts": pts, "colors": cols})
	_add_loft(bucket, rings, true, true, UV_KIND_METAL, true)


static func _blade_palette(tier: String) -> Dictionary:
	match tier:
		"iron":
			return {"edge": Color(0.84, 0.86, 0.88), "ridge": Color(0.68, 0.70, 0.74), "fuller": Color(0.46, 0.48, 0.52), "fit": Color(0.66, 0.68, 0.72)}
		"bronze":
			return {"edge": Color(1.0, 0.90, 0.72), "ridge": Color(0.92, 0.78, 0.56), "fuller": Color(0.66, 0.52, 0.34), "fit": Color(0.86, 0.72, 0.48)}
		"silvered":
			return {"edge": Color(1.0, 1.0, 1.0), "ridge": Color(0.94, 0.96, 1.0), "fuller": Color(0.76, 0.80, 0.88), "fit": Color(0.94, 0.96, 1.0)}
		"masterwork_gilt":
			return {"edge": Color(1.0, 0.99, 0.94), "ridge": Color(0.86, 0.88, 0.94), "fuller": Color(0.56, 0.60, 0.70), "fit": Color(1.0, 0.88, 0.52)}
		_:
			return {"edge": Color(1.0, 1.0, 1.0), "ridge": Color(0.88, 0.90, 0.94), "fuller": Color(0.62, 0.65, 0.71), "fit": Color(0.96, 0.86, 0.58)}


static func _add_masterwork_rune_inlay(buckets: Dictionary, z0: float, z1: float, x_offset: float, y_offset: float = 0.0) -> void:
	var glow_col := Color(1.0, 0.78, 0.32, 1.0)
	var steps := 4
	for i in steps:
		var t0 := lerpf(z0, z1, float(i) / float(steps) + 0.05)
		var t1 := lerpf(z0, z1, float(i + 1) / float(steps) - 0.06)
		var mid := (t0 + t1) * 0.5
		_add_bevel_box(buckets["glow"], Vector3(x_offset, y_offset, mid), Vector3(0.0022, 0.0042, (t1 - t0) * 0.5), glow_col, UV_KIND_CRYSTAL, 0.15)
		_add_bevel_box(buckets["glow"], Vector3(-x_offset, y_offset, mid), Vector3(0.0022, 0.0042, (t1 - t0) * 0.5), glow_col, UV_KIND_CRYSTAL, 0.15)


static func _attach_weapon_sockets(root: Node3D, base_pos: Vector3, tip_pos: Vector3, grip_l_pos: Variant) -> void:
	for pair: Array in [["BaseSocket", base_pos], ["TipSocket", tip_pos], ["Base", base_pos], ["Tip", tip_pos]]:
		var m := Marker3D.new()
		m.name = String(pair[0])
		m.position = pair[1] as Vector3
		root.add_child(m)
	if grip_l_pos is Vector3:
		var gl := Marker3D.new()
		gl.name = "GripL"
		gl.position = grip_l_pos as Vector3
		root.add_child(gl)


static func _stamp_weapon_meta(root: Node3D, arch: String, tier: String, primary_mesh: Mesh) -> void:
	root.set_meta(&"archetype", arch)
	root.set_meta(&"material_tier", tier)
	root.set_meta(&"family", ARCHETYPE_FAMILY.get(arch, &"blade"))
	root.set_meta(&"hands", int(ARCHETYPE_HANDS.get(arch, 1)))
	root.set_meta(&"triangle_count", count_node_triangles(root) if root.get_child_count() > 0 else count_mesh_triangles(primary_mesh))
	root.set_meta(&"surface_count", count_node_surfaces(root) if root.get_child_count() > 0 else (primary_mesh.get_surface_count() if primary_mesh != null else 0))


# ==============================================================================
# 12 Handcrafted Medieval Weapon Archetype Forges
# ==============================================================================

## 1. Arming Sword (1H blade): tapered fullered diamond blade, curved crossguard, ribbed leather grip, wheel pommel.
static func _forge_arming_sword(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var grip_col := Color(0.88, 0.72, 0.58)

	# Wheel pommel (octagonal chamfered disc + central raised boss + peen nut)
	var pom_rings: Array = [
		_ellipse_ring(Vector3(0.0, 0.0, -0.172), 0.008, 0.010, 8, fit_col * 0.90),
		_ellipse_ring(Vector3(0.0, 0.0, -0.158), 0.018, 0.032, 8, fit_col * 0.95),
		_ellipse_ring(Vector3(0.0, 0.0, -0.142), 0.022, 0.035, 8, fit_col * 1.08),
		_ellipse_ring(Vector3(0.0, 0.0, -0.125), 0.018, 0.030, 8, fit_col * 0.96),
		_ellipse_ring(Vector3(0.0, 0.0, -0.112), 0.012, 0.016, 8, fit_col * 0.85),
	]
	_add_loft(buckets["fittings"], pom_rings, true, true, UV_KIND_METAL, true)

	# Ribbed leather grip + brass riser collars
	_add_leather_grip(buckets["grip"], -0.112, 0.104, 0.013, 0.018, 6, grip_col, 10)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, -0.114), Vector3(0, 0, -0.098), 0.015, 0.020, 0.014, 0.019, 10, fit_col, fit_col, UV_KIND_METAL)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, 0.094), Vector3(0, 0, 0.112), 0.015, 0.021, 0.017, 0.024, 10, fit_col, fit_col, UV_KIND_METAL)

	# Gently forward-curved flared crossguard (lies in blade plane ±Y) + central ecusson plate
	var guard_pts: Array = [
		Vector3(0.0, -0.115, 0.142),
		Vector3(0.0, -0.068, 0.126),
		Vector3(0.0, 0.0, 0.118),
		Vector3(0.0, 0.068, 0.126),
		Vector3(0.0, 0.115, 0.142),
	]
	var guard_rad: Array = [
		Vector2(0.012, 0.013),
		Vector2(0.010, 0.010),
		Vector2(0.017, 0.015),
		Vector2(0.010, 0.010),
		Vector2(0.012, 0.013),
	]
	_add_polyline_tube(buckets["fittings"], guard_pts, guard_rad, 6, fit_col, UV_KIND_METAL, true, true)
	_add_bevel_box(buckets["fittings"], Vector3(0.0, 0.0, 0.130), Vector3(0.016, 0.036, 0.018), fit_col * 1.04, UV_KIND_METAL, 0.25)

	# Tapered double-edged 8-point diamond blade with central fuller (z = 0.13 .. 1.125)
	var blade_rings: Array = [
		_fullered_blade_ring(0.130, 0.030, 0.0085, 0.011, 0.0046, pal["edge"], pal["ridge"], pal["fuller"]),
		_fullered_blade_ring(0.280, 0.028, 0.0078, 0.010, 0.0042, pal["edge"], pal["ridge"], pal["fuller"]),
		_fullered_blade_ring(0.560, 0.024, 0.0068, 0.008, 0.0038, pal["edge"], pal["ridge"], pal["fuller"]),
		_fullered_blade_ring(0.800, 0.020, 0.0058, 0.005, 0.0045, pal["edge"], pal["ridge"], pal["ridge"]),
		_fullered_blade_ring(0.980, 0.015, 0.0045, 0.003, 0.0042, pal["edge"], pal["ridge"], pal["ridge"]),
		_fullered_blade_ring(1.075, 0.008, 0.0028, 0.002, 0.0026, pal["edge"], pal["edge"], pal["edge"]),
		_fullered_blade_ring(1.125, 0.0012, 0.0010, 0.0006, 0.0009, pal["edge"], pal["edge"], pal["edge"]),
	]
	_add_loft(buckets["blade"], blade_rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 0.22, 0.68, 0.0052)

	return {"base": Vector3(0.0, 0.0, 0.25), "tip": Vector3(0.0, 0.0, 1.125)}


## 2. Bastard Longsword (1.5H/2H blade): long tapered blade, wide swept quillions, wire-bound two-hand grip, scent-stopper pommel.
static func _forge_bastard_longsword(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var grip_col := Color(0.82, 0.68, 0.56)

	# Faceted octagonal scent-stopper pommel (z = -0.31 .. -0.23)
	var pom_rings: Array = [
		_ellipse_ring(Vector3(0.0, 0.0, -0.315), 0.006, 0.006, 8, fit_col * 0.90),
		_ellipse_ring(Vector3(0.0, 0.0, -0.296), 0.020, 0.024, 8, fit_col * 1.06),
		_ellipse_ring(Vector3(0.0, 0.0, -0.272), 0.022, 0.026, 8, fit_col * 1.10),
		_ellipse_ring(Vector3(0.0, 0.0, -0.246), 0.014, 0.017, 8, fit_col * 0.92),
		_ellipse_ring(Vector3(0.0, 0.0, -0.230), 0.011, 0.014, 8, fit_col * 0.85),
	]
	_add_loft(buckets["fittings"], pom_rings, true, true, UV_KIND_METAL, true)

	# Extended two-hand waisted grip with central riser ring & wire-bound lower grip
	_add_leather_grip(buckets["grip"], -0.230, -0.070, 0.012, 0.016, 5, grip_col * 0.92, 10)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, -0.074), Vector3(0, 0, -0.056), 0.016, 0.022, 0.016, 0.022, 10, fit_col * 1.08, fit_col, UV_KIND_METAL)
	_add_leather_grip(buckets["grip"], -0.058, 0.110, 0.0135, 0.019, 5, grip_col, 10)

	# Wide swept cruciform quillions (±0.155 m) + side-ring finger guards
	var guard_pts: Array = [
		Vector3(0.0, -0.155, 0.152),
		Vector3(0.0, -0.095, 0.130),
		Vector3(0.0, 0.0, 0.122),
		Vector3(0.0, 0.095, 0.130),
		Vector3(0.0, 0.155, 0.152),
	]
	var guard_rad: Array = [
		Vector2(0.011, 0.012),
		Vector2(0.009, 0.010),
		Vector2(0.018, 0.016),
		Vector2(0.009, 0.010),
		Vector2(0.011, 0.012),
	]
	_add_polyline_tube(buckets["fittings"], guard_pts, guard_rad, 6, fit_col, UV_KIND_METAL, true, true)
	# Twin side-rings (annelets) projecting along ±X
	for sx: float in [-1.0, 1.0]:
		var ring_pts: Array = [
			Vector3(0.0, -0.032, 0.126),
			Vector3(sx * 0.026, -0.022, 0.132),
			Vector3(sx * 0.034, 0.0, 0.136),
			Vector3(sx * 0.026, 0.022, 0.132),
			Vector3(0.0, 0.032, 0.126),
		]
		var rrad: Array = [Vector2(0.005, 0.005), Vector2(0.005, 0.005), Vector2(0.006, 0.006), Vector2(0.005, 0.005), Vector2(0.005, 0.005)]
		_add_polyline_tube(buckets["fittings"], ring_pts, rrad, 6, fit_col * 0.96, UV_KIND_METAL, false, true)

	# Long slender tapered blade (z = 0.13 .. 1.24)
	var blade_rings: Array = [
		_fullered_blade_ring(0.132, 0.033, 0.0090, 0.012, 0.0046, pal["edge"], pal["ridge"], pal["fuller"]),
		_fullered_blade_ring(0.320, 0.030, 0.0082, 0.010, 0.0044, pal["edge"], pal["ridge"], pal["fuller"]),
		_fullered_blade_ring(0.640, 0.025, 0.0072, 0.008, 0.0040, pal["edge"], pal["ridge"], pal["fuller"]),
		_fullered_blade_ring(0.920, 0.019, 0.0058, 0.004, 0.0050, pal["edge"], pal["ridge"], pal["ridge"]),
		_fullered_blade_ring(1.120, 0.012, 0.0040, 0.002, 0.0038, pal["edge"], pal["edge"], pal["ridge"]),
		_fullered_blade_ring(1.240, 0.0012, 0.0010, 0.0006, 0.0009, pal["edge"], pal["edge"], pal["edge"]),
	]
	_add_loft(buckets["blade"], blade_rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 0.24, 0.80, 0.0054)

	return {"base": Vector3(0.0, 0.0, 0.28), "tip": Vector3(0.0, 0.0, 1.24), "grip_l": Vector3(0.0, 0.0, -0.15)}


## 3. Falchion (1H curved cleaver): single-edged curved blade widening near clipped tip, S-guard & knuckle bow.
static func _forge_falchion(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]

	# Beaked pommel cap
	_add_bevel_box(buckets["fittings"], Vector3(0.0, -0.008, -0.132), Vector3(0.016, 0.028, 0.022), fit_col, UV_KIND_METAL, 0.28)
	_add_leather_grip(buckets["grip"], -0.112, 0.095, 0.013, 0.018, 5, Color(0.84, 0.68, 0.52), 10)

	# S-curved guard + sweeping brass knuckle bow over -Y fingers
	var s_guard_pts: Array = [
		Vector3(0.0, -0.098, 0.135),
		Vector3(0.0, -0.045, 0.114),
		Vector3(0.0, 0.0, 0.106),
		Vector3(0.0, 0.055, 0.094),
		Vector3(0.0, 0.092, 0.072),
	]
	var s_rad: Array = [Vector2(0.009, 0.010), Vector2(0.010, 0.010), Vector2(0.016, 0.014), Vector2(0.009, 0.010), Vector2(0.009, 0.009)]
	_add_polyline_tube(buckets["fittings"], s_guard_pts, s_rad, 6, fit_col, UV_KIND_METAL, true, true)

	var bow_pts: Array = [
		Vector3(0.0, -0.092, 0.128),
		Vector3(0.0, -0.095, 0.055),
		Vector3(0.0, -0.088, -0.025),
		Vector3(0.0, -0.064, -0.098),
		Vector3(0.0, -0.022, -0.128),
	]
	var bow_rad: Array = [Vector2(0.007, 0.008), Vector2(0.006, 0.007), Vector2(0.006, 0.007), Vector2(0.006, 0.007), Vector2(0.007, 0.008)]
	_add_polyline_tube(buckets["fittings"], bow_pts, bow_rad, 6, fit_col * 1.04, UV_KIND_METAL, true, true)

	# Single-edged curved cleaving blade widening toward clipped reverse-cusp tip (z = 0.11 .. 0.93)
	# Cross-section: flat spine at +Y, beveled single keen belly edge curving down toward -Y!
	var stations: Array = [
		# [z, spine_y, edge_y, half_t]
		[0.110, 0.018, -0.024, 0.0072],
		[0.260, 0.016, -0.032, 0.0068],
		[0.440, 0.011, -0.044, 0.0064],
		[0.620, 0.004, -0.062, 0.0062],
		[0.770, -0.005, -0.078, 0.0060],  # broadest cleaving belly
		[0.855, -0.026, -0.072, 0.0050],  # clipped dorsal drop
		[0.930, -0.056, -0.059, 0.0014],  # sharp clipped point
	]
	var rings: Array = []
	for s: Array in stations:
		var z := float(s[0])
		var sy := float(s[1])
		var ey := float(s[2])
		var ht := float(s[3])
		var bevel_y := lerpf(ey, sy, 0.24)
		var spine_t := ht * 0.78
		var pts: Array = [
			Vector3(0.0, ey, z),                  # keen single edge (-Y)
			Vector3(ht, bevel_y, z),              # +X bevel ridge
			Vector3(spine_t, sy, z),              # +X spine corner
			Vector3(-spine_t, sy, z),             # -X spine corner
			Vector3(-ht, bevel_y, z),             # -X bevel ridge
		]
		var cols: Array = [pal["edge"], pal["ridge"], pal["fuller"], pal["fuller"], pal["ridge"]]
		rings.append({"pts": pts, "colors": cols})
	_add_loft(buckets["blade"], rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 0.20, 0.68, 0.0068, -0.018)

	return {"base": Vector3(0.0, -0.02, 0.20), "tip": Vector3(0.0, -0.06, 0.93)}


## 4. Battle Axe (1H heavy): curved forged bearded axe head with socket collars, steel back-spike, ash wood haft & leather grip.
static func _forge_battle_axe(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.92, 0.80, 0.68)

	# Ash haft (z = -0.15 .. +0.76) with subtle oval cross-section
	_add_cylinder(buckets["haft"], Vector3(0, 0, -0.15), Vector3(0, 0, 0.76), 0.014, 0.018, 0.015, 0.022, 10, wood_col * 0.90, wood_col * 1.04, UV_KIND_WOOD)
	# Iron butt cap & collar rings
	_add_cylinder(buckets["fittings"], Vector3(0, 0, -0.172), Vector3(0, 0, -0.135), 0.011, 0.014, 0.016, 0.020, 10, fit_col * 0.85, fit_col, UV_KIND_METAL)
	_add_leather_grip(buckets["grip"], -0.105, 0.145, 0.016, 0.021, 7, Color(0.84, 0.68, 0.56), 10)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, 0.142), Vector3(0, 0, 0.160), 0.017, 0.022, 0.017, 0.022, 10, fit_col, fit_col, UV_KIND_METAL)

	# Forged steel socket collar + top poll cap
	_add_bevel_box(buckets["fittings"], Vector3(0.0, 0.0, 0.650), Vector3(0.024, 0.032, 0.088), fit_col * 0.92, UV_KIND_METAL, 0.22)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, 0.735), Vector3(0, 0, 0.785), 0.018, 0.022, 0.008, 0.010, 8, fit_col, fit_col * 1.1, UV_KIND_METAL, true, true)
	for rz: float in [0.58, 0.65, 0.72]:
		_add_rivet(buckets["fittings"], Vector3(0.022, 0.0, rz), Vector3.RIGHT, 0.0045, 0.005, fit_col * 1.15)
		_add_rivet(buckets["fittings"], Vector3(-0.022, 0.0, rz), Vector3.LEFT, 0.0045, 0.005, fit_col * 1.15)

	# Curved bearded axe blade sweeping downward along -Y (to -0.21 m)
	var back_prof: Array = [
		Vector2(-0.024, 0.725),
		Vector2(-0.026, 0.680),
		Vector2(-0.026, 0.625),
		Vector2(-0.022, 0.575),
		Vector2(-0.055, 0.550),  # bearded throat recess
	]
	var edge_prof: Array = [
		Vector2(-0.145, 0.775),  # upper horn
		Vector2(-0.195, 0.725),
		Vector2(-0.212, 0.650),  # deepest curved edge
		Vector2(-0.190, 0.565),
		Vector2(-0.145, 0.495),  # bearded lower hook
	]
	_add_forged_axe_blade(buckets["blade"], back_prof, edge_prof, 0.015, 0.0055, pal["ridge"], pal["edge"])

	# Wicked curved diamond steel back-spike (+Y)
	var spike_rings: Array = [
		_ellipse_ring(Vector3(0.0, 0.026, 0.650), 0.011, 0.014, 4, pal["fuller"], Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)),
		_ellipse_ring(Vector3(0.0, 0.072, 0.654), 0.007, 0.010, 4, pal["ridge"], Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)),
		_ellipse_ring(Vector3(0.0, 0.118, 0.635), 0.0018, 0.0022, 4, pal["edge"], Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)),
	]
	_add_loft(buckets["blade"], spike_rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 0.60, 0.71, 0.016, -0.09)

	return {"base": Vector3(0.0, 0.0, 0.52), "tip": Vector3(0.0, -0.21, 0.74)}


## 5. Great Dane Axe (2H heavy): broad crescent Viking/Dane blade, reinforced riveted langets, 1.45+ m ash shaft, banded grip.
## Preserves exact legacy heavy hitting segment Base=(0,0,0.9375), Tip=(0,-0.3125,1.375), GripL=(0,0,0.25)!
static func _forge_great_dane_axe(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.90, 0.78, 0.65)

	# Tall 1.62 m tapered oval ash haft (z = -0.22 .. +1.40)
	_add_cylinder(buckets["haft"], Vector3(0, 0, -0.22), Vector3(0, 0, 1.40), 0.016, 0.020, 0.018, 0.025, 10, wood_col * 0.88, wood_col * 1.04, UV_KIND_WOOD)
	# Iron butt ferrule & finial
	_add_cylinder(buckets["fittings"], Vector3(0, 0, -0.255), Vector3(0, 0, -0.205), 0.011, 0.014, 0.018, 0.022, 10, fit_col * 0.84, fit_col, UV_KIND_METAL)

	# Dual banded leather grip wraps (right hand around 0.0, left hand around +0.25)
	_add_leather_grip(buckets["grip"], -0.10, 0.11, 0.018, 0.023, 5, Color(0.84, 0.68, 0.54), 10)
	_add_leather_grip(buckets["grip"], 0.17, 0.36, 0.018, 0.023, 5, Color(0.84, 0.68, 0.54), 10)
	for gz: float in [-0.105, 0.112, 0.168, 0.362]:
		_add_cylinder(buckets["fittings"], Vector3(0, 0, gz - 0.008), Vector3(0, 0, gz + 0.008), 0.020, 0.025, 0.020, 0.025, 10, fit_col, fit_col, UV_KIND_METAL)

	# Long steel langet reinforcement straps bolted along both shaft cheeks (z = 0.76 .. 1.32)
	for sx: float in [-1.0, 1.0]:
		_add_bevel_box(buckets["fittings"], Vector3(sx * 0.019, 0.0, 1.04), Vector3(0.0035, 0.011, 0.28), fit_col * 0.90, UV_KIND_METAL, 0.20)
		for rz: float in [0.80, 0.92, 1.04, 1.16, 1.28]:
			_add_rivet(buckets["fittings"], Vector3(sx * 0.022, 0.0, rz), Vector3(sx, 0.0, 0.0), 0.0045, 0.005, fit_col * 1.15)

	# Heavy forged eye socket + top steel thrust-cap
	_add_bevel_box(buckets["fittings"], Vector3(0.0, 0.0, 1.24), Vector3(0.026, 0.036, 0.125), fit_col * 0.92, UV_KIND_METAL, 0.22)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, 1.36), Vector3(0, 0, 1.44), 0.018, 0.024, 0.004, 0.005, 8, fit_col, fit_col * 1.12, UV_KIND_METAL, true, true)

	# Broad sweeping crescent Dane blade (extending down to -0.3125 m with pinched neck & horned crescent edge)
	var back_prof: Array = [
		Vector2(-0.028, 1.340),
		Vector2(-0.032, 1.290),
		Vector2(-0.032, 1.225),
		Vector2(-0.030, 1.160),
		Vector2(-0.026, 1.115),
	]
	var edge_prof: Array = [
		Vector2(-0.225, 1.425),   # swept upper horn
		Vector2(-0.295, 1.365),
		Vector2(-0.315, 1.255),   # broad central sweeping arc
		Vector2(-0.285, 1.125),
		Vector2(-0.215, 1.015),   # bearded lower heel
	]
	_add_forged_axe_blade(buckets["blade"], back_prof, edge_prof, 0.014, 0.0052, pal["ridge"], pal["edge"])

	# Forged rear hammer poll lug (+Y)
	_add_bevel_box(buckets["fittings"], Vector3(0.0, 0.048, 1.24), Vector3(0.016, 0.024, 0.036), fit_col * 0.96, UV_KIND_METAL, 0.25)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 1.16, 1.32, 0.015, -0.14)

	return {"base": Vector3(0.0, 0.0, 0.9375), "tip": Vector3(0.0, -0.3125, 1.375), "grip_l": Vector3(0.0, 0.0, 0.25)}


## 6. Flanged Mace (1H blunt): 6 radially arranged flared gothic steel flanges around spiked finial on steel-banded shaft.
static func _forge_flanged_mace(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.86, 0.74, 0.62)

	# Hexagonal pommel & lanyard ring
	_add_cylinder(buckets["fittings"], Vector3(0, 0, -0.145), Vector3(0, 0, -0.108), 0.012, 0.012, 0.021, 0.021, 6, fit_col * 0.88, fit_col * 1.06, UV_KIND_METAL, true, true)
	_add_leather_grip(buckets["grip"], -0.108, 0.125, 0.015, 0.015, 6, Color(0.82, 0.66, 0.54), 10)

	# Octagonal steel-banded shaft (z = 0.125 .. 0.51)
	_add_cylinder(buckets["haft"], Vector3(0, 0, 0.125), Vector3(0, 0, 0.510), 0.014, 0.014, 0.016, 0.016, 8, wood_col * 0.90, wood_col, UV_KIND_WOOD, true, true)
	for bz: float in [0.135, 0.255, 0.375, 0.485]:
		_add_cylinder(buckets["fittings"], Vector3(0, 0, bz - 0.012), Vector3(0, 0, bz + 0.012), 0.018, 0.018, 0.018, 0.018, 8, fit_col, fit_col * 1.08, UV_KIND_METAL, true, true)

	# Central forged mace core & spiked crown finial (z = 0.49 .. 0.72)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, 0.495), Vector3(0, 0, 0.655), 0.022, 0.022, 0.020, 0.020, 12, pal["fuller"], pal["ridge"], UV_KIND_METAL)
	_add_cylinder(buckets["blade"], Vector3(0, 0, 0.650), Vector3(0, 0, 0.725), 0.018, 0.018, 0.0015, 0.0015, 6, pal["ridge"], pal["edge"], UV_KIND_METAL, true, true)

	# 6 radially arranged flared gothic steel flanges
	for k in 6:
		var ang := float(k) * TAU / 6.0
		var rad_dir := Vector3(cos(ang), sin(ang), 0.0)
		var tang := Vector3(-sin(ang), cos(ang), 0.0)
		var f_rings: Array = []
		var prof: Array = [
			[0.495, 0.020, 0.024, 0.005],
			[0.530, 0.020, 0.056, 0.0055],
			[0.578, 0.020, 0.072, 0.006],   # flared gothic tooth peak
			[0.625, 0.020, 0.054, 0.005],
			[0.658, 0.018, 0.024, 0.004],
		]
		for p: Array in prof:
			var zz := float(p[0])
			var r_in := float(p[1])
			var r_out := float(p[2])
			var ht := float(p[3])
			var r_mid := lerpf(r_in, r_out, 0.68)
			var pts: Array = [
				rad_dir * r_out + Vector3(0, 0, zz),
				rad_dir * r_mid + tang * ht + Vector3(0, 0, zz),
				rad_dir * r_in + tang * (ht * 1.15) + Vector3(0, 0, zz),
				rad_dir * r_in - tang * (ht * 1.15) + Vector3(0, 0, zz),
				rad_dir * r_mid - tang * ht + Vector3(0, 0, zz),
			]
			f_rings.append({"pts": pts, "colors": [pal["edge"], pal["ridge"], pal["fuller"], pal["fuller"], pal["ridge"]]})
		_add_loft(buckets["blade"], f_rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_bevel_box(buckets["glow"], Vector3(0, 0, 0.665), Vector3(0.010, 0.010, 0.010), Color(1.0, 0.78, 0.32), UV_KIND_CRYSTAL, 0.25)

	return {"base": Vector3(0.0, 0.0, 0.48), "tip": Vector3(0.0, 0.0, 0.725)}


## 7. Lucerne Warhammer (2H blunt): 4-prong striking hammer face, curved crow's-beak back-spike, top spear-prong & langet pole.
static func _forge_lucerne_warhammer(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.88, 0.76, 0.64)

	# Long polearm shaft (z = -0.24 .. +1.28) + conical iron butt-spike
	_add_cylinder(buckets["haft"], Vector3(0, 0, -0.24), Vector3(0, 0, 1.28), 0.015, 0.018, 0.016, 0.020, 8, wood_col * 0.88, wood_col * 1.04, UV_KIND_WOOD, true, true)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, -0.32), Vector3(0, 0, -0.22), 0.002, 0.002, 0.017, 0.020, 8, fit_col * 1.1, fit_col * 0.88, UV_KIND_METAL, true, true)

	# Dual leather grip wraps
	_add_leather_grip(buckets["grip"], -0.10, 0.12, 0.018, 0.021, 5, Color(0.82, 0.68, 0.56), 10)
	_add_leather_grip(buckets["grip"], 0.22, 0.42, 0.018, 0.021, 5, Color(0.82, 0.68, 0.56), 10)

	# Steel langets with rivets
	for sx: float in [-1.0, 1.0]:
		_add_bevel_box(buckets["fittings"], Vector3(sx * 0.017, 0.0, 1.02), Vector3(0.0035, 0.010, 0.24), fit_col * 0.90, UV_KIND_METAL, 0.20)
		for rz: float in [0.84, 0.96, 1.08, 1.18]:
			_add_rivet(buckets["fittings"], Vector3(sx * 0.020, 0.0, rz), Vector3(sx, 0.0, 0.0), 0.004, 0.0045, fit_col * 1.15)

	# Heavy forged hammer socket block (z = 1.18 .. 1.28)
	_add_bevel_box(buckets["fittings"], Vector3(0.0, 0.0, 1.23), Vector3(0.026, 0.032, 0.052), fit_col * 0.92, UV_KIND_METAL, 0.20)

	# 4-prong Lucerne striking hammer face (-Y)
	_add_bevel_box(buckets["blade"], Vector3(0.0, -0.070, 1.23), Vector3(0.020, 0.044, 0.026), pal["ridge"], UV_KIND_METAL, 0.20)
	for px: float in [-0.012, 0.012]:
		for pz: float in [-0.014, 0.014]:
			_add_cylinder(
				buckets["blade"],
				Vector3(px, -0.105, 1.23 + pz),
				Vector3(px * 1.15, -0.140, 1.23 + pz * 1.15),
				0.0085, 0.0085, 0.0022, 0.0022, 4, pal["ridge"], pal["edge"], UV_KIND_METAL, true, true
			)

	# Curved armor-piercing crow's-beak back-spike (+Y)
	var beak_pts: Array = [
		Vector3(0.0, 0.028, 1.232),
		Vector3(0.0, 0.088, 1.238),
		Vector3(0.0, 0.148, 1.224),
		Vector3(0.0, 0.195, 1.188),
	]
	var beak_rad: Array = [
		Vector2(0.014, 0.016),
		Vector2(0.010, 0.013),
		Vector2(0.006, 0.008),
		Vector2(0.0018, 0.0022),
	]
	_add_polyline_tube(buckets["blade"], beak_pts, beak_rad, 4, pal["edge"], UV_KIND_METAL, true, true)

	# Tall square-section top spear-prong (z = 1.28 .. 1.50)
	var prong_rings: Array = [
		_diamond_ring(1.275, 0.014, 0.014, 0.014, pal["ridge"], pal["fuller"]),
		_diamond_ring(1.380, 0.009, 0.009, 0.009, pal["ridge"], pal["ridge"]),
		_diamond_ring(1.500, 0.0014, 0.0014, 0.0014, pal["edge"], pal["edge"]),
	]
	_add_loft(buckets["blade"], prong_rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 1.18, 1.28, 0.027, 0.0)

	return {"base": Vector3(0.0, 0.0, 1.05), "tip": Vector3(0.0, -0.14, 1.50), "grip_l": Vector3(0.0, 0.0, 0.30)}


## 8. Ash Spear (2H polearm): leaf-shaped winged steel spearhead with socket lugs, 2.1 m tapered ash shaft & iron butt-spike.
static func _forge_ash_spear(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.92, 0.80, 0.66)

	# Long 2.12 m overall spear: iron butt-spike (-0.58..-0.46), ash shaft (-0.46..+1.16), steel head (+1.16..+1.54)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, -0.58), Vector3(0, 0, -0.45), 0.002, 0.002, 0.015, 0.015, 8, pal["edge"], fit_col * 0.90, UV_KIND_METAL, true, true)
	_add_cylinder(buckets["haft"], Vector3(0, 0, -0.46), Vector3(0, 0, 1.16), 0.014, 0.014, 0.016, 0.016, 10, wood_col * 0.88, wood_col * 1.04, UV_KIND_WOOD)

	# Leather grip wraps (at origin & +0.42)
	_add_leather_grip(buckets["grip"], -0.11, 0.11, 0.017, 0.017, 5, Color(0.84, 0.68, 0.56), 10)
	_add_leather_grip(buckets["grip"], 0.32, 0.52, 0.017, 0.017, 5, Color(0.84, 0.68, 0.56), 10)

	# Socket collar + winged boar-spear crossbar lugs (±Y)
	_add_cylinder(buckets["fittings"], Vector3(0, 0, 1.08), Vector3(0, 0, 1.22), 0.019, 0.019, 0.014, 0.015, 10, fit_col * 0.90, fit_col * 1.04, UV_KIND_METAL)
	_add_cylinder(buckets["fittings"], Vector3(0, -0.078, 1.19), Vector3(0, 0.078, 1.19), 0.007, 0.007, 0.007, 0.007, 6, fit_col * 1.05, fit_col * 1.05, UV_KIND_METAL, true, true)
	_add_rivet(buckets["fittings"], Vector3(0.018, 0.0, 1.12), Vector3.RIGHT, 0.004, 0.004, fit_col * 1.15)
	_add_rivet(buckets["fittings"], Vector3(-0.018, 0.0, 1.12), Vector3.LEFT, 0.004, 0.004, fit_col * 1.15)

	# Leaf-shaped ridged steel spearhead (z = 1.21 .. 1.54)
	var head_rings: Array = [
		_diamond_ring(1.210, 0.012, 0.014, 0.014, pal["ridge"], pal["fuller"]),
		_diamond_ring(1.275, 0.011, 0.034, 0.034, pal["edge"], pal["ridge"]),
		_diamond_ring(1.345, 0.010, 0.036, 0.036, pal["edge"], pal["ridge"]),
		_diamond_ring(1.445, 0.006, 0.020, 0.020, pal["edge"], pal["ridge"]),
		_diamond_ring(1.540, 0.0012, 0.0014, 0.0014, pal["edge"], pal["edge"]),
	]
	_add_loft(buckets["blade"], head_rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 1.24, 1.40, 0.011)

	return {"base": Vector3(0.0, 0.0, 1.15), "tip": Vector3(0.0, 0.0, 1.54), "grip_l": Vector3(0.0, 0.0, 0.42)}


## 9. Halberd (2H polearm): tall polearm combining broad sloping axe blade, rear armor hook & long diamond thrusting spike.
static func _forge_halberd(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.88, 0.76, 0.62)

	# Tall 2.18 m octagonal ash shaft (z = -0.50 .. +1.36) + butt ferrule
	_add_cylinder(buckets["fittings"], Vector3(0, 0, -0.54), Vector3(0, 0, -0.47), 0.011, 0.013, 0.016, 0.019, 8, fit_col * 0.85, fit_col, UV_KIND_METAL, true, true)
	_add_cylinder(buckets["haft"], Vector3(0, 0, -0.48), Vector3(0, 0, 1.36), 0.015, 0.018, 0.016, 0.021, 8, wood_col * 0.88, wood_col * 1.02, UV_KIND_WOOD, true, true)

	# Dual leather grip wraps
	_add_leather_grip(buckets["grip"], -0.10, 0.12, 0.018, 0.021, 5, Color(0.84, 0.68, 0.56), 10)
	_add_leather_grip(buckets["grip"], 0.28, 0.48, 0.018, 0.021, 5, Color(0.84, 0.68, 0.56), 10)

	# Heavy riveted langets & central socket sleeve
	for sx: float in [-1.0, 1.0]:
		_add_bevel_box(buckets["fittings"], Vector3(sx * 0.018, 0.0, 1.10), Vector3(0.0035, 0.012, 0.24), fit_col * 0.90, UV_KIND_METAL, 0.20)
		for rz: float in [0.92, 1.04, 1.16, 1.28]:
			_add_rivet(buckets["fittings"], Vector3(sx * 0.021, 0.0, rz), Vector3(sx, 0.0, 0.0), 0.0042, 0.0045, fit_col * 1.15)
	_add_bevel_box(buckets["fittings"], Vector3(0.0, 0.0, 1.22), Vector3(0.024, 0.032, 0.145), fit_col * 0.92, UV_KIND_METAL, 0.20)

	# Broad sloping gothic axe blade (-Y)
	var back_prof: Array = [
		Vector2(-0.025, 1.335),
		Vector2(-0.028, 1.265),
		Vector2(-0.028, 1.185),
		Vector2(-0.024, 1.110),
	]
	var edge_prof: Array = [
		Vector2(-0.205, 1.365),   # forward-sloping upper edge
		Vector2(-0.248, 1.265),
		Vector2(-0.228, 1.155),
		Vector2(-0.155, 1.075),   # swept lower heel
	]
	_add_forged_axe_blade(buckets["blade"], back_prof, edge_prof, 0.013, 0.005, pal["ridge"], pal["edge"])

	# Rear curved armor-piercing hook (+Y)
	var hook_pts: Array = [
		Vector3(0.0, 0.028, 1.235),
		Vector3(0.0, 0.095, 1.245),
		Vector3(0.0, 0.155, 1.215),
		Vector3(0.0, 0.175, 1.155),
	]
	var hook_rad: Array = [Vector2(0.012, 0.015), Vector2(0.009, 0.011), Vector2(0.0055, 0.007), Vector2(0.0018, 0.0022)]
	_add_polyline_tube(buckets["blade"], hook_pts, hook_rad, 4, pal["edge"], UV_KIND_METAL, true, true)

	# Long diamond thrusting pike spike (z = 1.34 .. 1.66)
	var pike_rings: Array = [
		_diamond_ring(1.340, 0.013, 0.016, 0.016, pal["ridge"], pal["fuller"]),
		_diamond_ring(1.480, 0.009, 0.011, 0.011, pal["edge"], pal["ridge"]),
		_diamond_ring(1.660, 0.0014, 0.0016, 0.0016, pal["edge"], pal["edge"]),
	]
	_add_loft(buckets["blade"], pike_rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 1.15, 1.30, 0.014, -0.11)

	return {"base": Vector3(0.0, 0.0, 1.04), "tip": Vector3(0.0, -0.22, 1.66), "grip_l": Vector3(0.0, 0.0, 0.38)}


## 10. Rondel Dagger (1H short): needle-tapered diamond dirk blade with twin circular rondel guard discs & pommel cap.
static func _forge_rondel_dagger(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]

	# Pommel rondel disc (z = -0.118 .. -0.094) + central peen finial
	var pom_disc: Array = [
		_ellipse_ring(Vector3(0, 0, -0.128), 0.004, 0.004, 12, fit_col * 1.12),
		_ellipse_ring(Vector3(0, 0, -0.114), 0.028, 0.028, 12, fit_col * 0.94),
		_ellipse_ring(Vector3(0, 0, -0.104), 0.032, 0.032, 12, fit_col * 1.08),
		_ellipse_ring(Vector3(0, 0, -0.092), 0.026, 0.026, 12, fit_col * 0.90),
	]
	_add_loft(buckets["fittings"], pom_disc, true, true, UV_KIND_METAL, true)

	# Slender ribbed grip (z = -0.094 .. +0.082)
	_add_leather_grip(buckets["grip"], -0.094, 0.082, 0.011, 0.013, 5, Color(0.80, 0.64, 0.52), 10)

	# Forward guard rondel disc (larger protective circle, z = 0.082 .. 0.106)
	var guard_disc: Array = [
		_ellipse_ring(Vector3(0, 0, 0.080), 0.034, 0.034, 14, fit_col * 0.92),
		_ellipse_ring(Vector3(0, 0, 0.092), 0.041, 0.041, 14, fit_col * 1.10),
		_ellipse_ring(Vector3(0, 0, 0.106), 0.036, 0.036, 14, fit_col * 0.94),
	]
	_add_loft(buckets["fittings"], guard_disc, true, true, UV_KIND_METAL, true)

	# Needle-tapered stiff mail-piercing diamond dirk blade (z = 0.106 .. 0.385)
	var dirk_rings: Array = [
		_diamond_ring(0.106, 0.0090, 0.017, 0.017, pal["edge"], pal["ridge"]),
		_diamond_ring(0.200, 0.0072, 0.013, 0.013, pal["edge"], pal["ridge"]),
		_diamond_ring(0.300, 0.0046, 0.0075, 0.0075, pal["edge"], pal["ridge"]),
		_diamond_ring(0.385, 0.0010, 0.0012, 0.0012, pal["edge"], pal["edge"]),
	]
	_add_loft(buckets["blade"], dirk_rings, true, true, UV_KIND_METAL, true)

	if tier == "masterwork_gilt":
		_add_masterwork_rune_inlay(buckets, 0.13, 0.28, 0.0076)

	return {"base": Vector3(0.0, 0.0, 0.12), "tip": Vector3(0.0, 0.0, 0.385)}


## 11. Recurve Bow (2H ranged): laminated recurved yew bowstave with horn tips, leather riser, dynamic taut bowstring & nocked arrow!
static func _build_recurve_bow(tier: String) -> RecurveBowRig:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var yew_col := Color(0.94, 0.72, 0.48)
	var horn_col := Color(0.45, 0.40, 0.36)

	var rig := RecurveBowRig.new()
	rig.name = "Weapon_recurve_bow"

	# Central sculpted riser & wrapped leather grip (static primary Mesh node)
	var riser_buckets := _make_buckets()
	var riser_pts: Array = [
		Vector3(0.0, -0.13, -0.015),
		Vector3(0.0, -0.06, 0.012),
		Vector3(0.0, 0.0, 0.018),
		Vector3(0.0, 0.06, 0.012),
		Vector3(0.0, 0.13, -0.015),
	]
	var riser_rad: Array = [Vector2(0.013, 0.017), Vector2(0.015, 0.020), Vector2(0.016, 0.022), Vector2(0.015, 0.020), Vector2(0.013, 0.017)]
	_add_polyline_tube(riser_buckets["haft"], riser_pts, riser_rad, 8, yew_col * 0.90, UV_KIND_WOOD)
	# Leather riser wrap + arrow shelf rest
	var wrap_pts: Array = [
		Vector3(0.0, -0.075, 0.010),
		Vector3(0.0, 0.0, 0.019),
		Vector3(0.0, 0.075, 0.010),
	]
	var wrap_rad: Array = [Vector2(0.017, 0.022), Vector2(0.018, 0.024), Vector2(0.017, 0.022)]
	_add_polyline_tube(riser_buckets["grip"], wrap_pts, wrap_rad, 8, Color(0.84, 0.66, 0.52), UV_KIND_LEATHER)
	_add_bevel_box(riser_buckets["fittings"], Vector3(0.016, 0.012, 0.018), Vector3(0.010, 0.005, 0.018), fit_col, UV_KIND_METAL, 0.25)

	# Upper and lower gracefully S-curved recurve limbs + carved horn siyah tips
	# Also include limb geometry inside animated child pivots so set_draw_amount() flexes them visibly!
	for sign_y: float in [1.0, -1.0]:
		var limb_pivot := Node3D.new()
		limb_pivot.name = "UpperLimb" if sign_y > 0.0 else "LowerLimb"
		limb_pivot.position = Vector3(0.0, sign_y * 0.11, -0.008)
		rig.add_child(limb_pivot)

		var lb := _make_buckets()
		var l_pts: Array = [
			Vector3(0.0, 0.0, 0.0),
			Vector3(0.0, sign_y * 0.14, -0.055),
			Vector3(0.0, sign_y * 0.30, -0.115),
			Vector3(0.0, sign_y * 0.44, -0.158),
			Vector3(0.0, sign_y * 0.52, -0.155),
			Vector3(0.0, sign_y * 0.57, -0.120),   # classic forward recurve siyah tip!
		]
		var l_rad: Array = [
			Vector2(0.014, 0.016),
			Vector2(0.013, 0.013),
			Vector2(0.011, 0.010),
			Vector2(0.009, 0.008),
			Vector2(0.007, 0.007),
			Vector2(0.0045, 0.005),
		]
		_add_polyline_tube(lb["haft"], l_pts.slice(0, 5), l_rad.slice(0, 5), 8, yew_col, UV_KIND_WOOD)
		# Horn tip siyah & brass ferrule band
		_add_polyline_tube(lb["fittings"], l_pts.slice(4, 6), l_rad.slice(4, 6), 8, horn_col if tier != "masterwork_gilt" else fit_col, UV_KIND_METAL)
		_add_cylinder(lb["fittings"], Vector3(0, sign_y * 0.42, -0.152), Vector3(0, sign_y * 0.45, -0.158), 0.010, 0.010, 0.009, 0.009, 8, fit_col, fit_col, UV_KIND_METAL)
		if tier == "masterwork_gilt":
			_add_bevel_box(lb["glow"], Vector3(0.0, sign_y * 0.24, -0.095), Vector3(0.006, 0.025, 0.006), Color(1.0, 0.80, 0.32), UV_KIND_CRYSTAL, 0.20)

		var l_mi := MeshInstance3D.new()
		l_mi.name = "LimbMesh"
		l_mi.mesh = _commit_buckets(lb, tier)
		limb_pivot.add_child(l_mi)
		if sign_y > 0.0:
			rig.upper_limb_node = limb_pivot
		else:
			rig.lower_limb_node = limb_pivot

	var riser_mesh := _commit_buckets(riser_buckets, tier)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = riser_mesh
	rig.add_child(mi)

	# Taut bowstring MeshInstance3D
	var str_mi := MeshInstance3D.new()
	str_mi.name = "BowString"
	rig.add_child(str_mi)
	rig.string_mesh_inst = str_mi
	rig._string_mat = get_weapon_material(tier, "bowstring") as StandardMaterial3D

	# Nocked broadhead feathered arrow riding on the string
	var arrow := _build_nocked_arrow_node(tier)
	arrow.name = "NockedArrow"
	rig.add_child(arrow)
	rig.arrow_node = arrow

	rig.set_draw_amount(0.0)
	_attach_weapon_sockets(rig, Vector3(0.0, 0.0, 0.05), Vector3(0.0, 0.0, 0.62), Vector3(0.0, 0.0, -0.16))
	_stamp_weapon_meta(rig, "recurve_bow", tier, riser_mesh)
	return rig


## Builds a detailed steel-broadhead feathered arrow Node3D (shared with RecurveBowRig & RangedArrowProjectile).
static func _build_nocked_arrow_node(tier: String = "steel") -> Node3D:
	var pal := _blade_palette(tier)
	var b := _make_buckets()
	# Tapered cedar shaft (z = 0.0 nock .. 0.68 head socket)
	_add_cylinder(b["haft"], Vector3(0, 0, 0.0), Vector3(0, 0, 0.68), 0.0042, 0.0042, 0.0045, 0.0045, 6, Color(0.88, 0.72, 0.52), Color(0.92, 0.78, 0.58), UV_KIND_WOOD)
	# Brass nock collar
	_add_cylinder(b["fittings"], Vector3(0, 0, -0.012), Vector3(0, 0, 0.014), 0.005, 0.005, 0.0052, 0.0052, 6, pal["fit"], pal["fit"], UV_KIND_METAL)
	# Forged steel broadhead tip (z = 0.67 .. 0.77)
	var head_rings: Array = [
		_diamond_ring(0.670, 0.006, 0.006, 0.006, pal["ridge"], pal["fuller"]),
		_diamond_ring(0.700, 0.005, 0.016, 0.016, pal["edge"], pal["ridge"]),
		_diamond_ring(0.770, 0.001, 0.0012, 0.0012, pal["edge"], pal["edge"]),
	]
	_add_loft(b["blade"], head_rings, true, true, UV_KIND_METAL, true)
	# 3 angled fletching feather vanes (crimson/cream medieval goose feathers)
	var vane_cols := [Color(0.82, 0.22, 0.20), Color(0.94, 0.90, 0.80), Color(0.94, 0.90, 0.80)]
	for k in 3:
		var ang := float(k) * TAU / 3.0 + PI * 0.5
		var rdir := Vector3(cos(ang), sin(ang), 0.0)
		var tang := Vector3(-sin(ang), cos(ang), 0.0)
		var vc: Color = vane_cols[k]
		var f_rings: Array = []
		var fprof := [[0.030, 0.0045, 0.007], [0.065, 0.0045, 0.022], [0.130, 0.0045, 0.018], [0.155, 0.0045, 0.005]]
		for fp: Array in fprof:
			var zz := float(fp[0])
			var ri := float(fp[1])
			var ro := float(fp[2])
			var pts: Array = [
				rdir * ro + Vector3(0, 0, zz),
				rdir * ri + tang * 0.0016 + Vector3(0, 0, zz),
				rdir * ri - tang * 0.0016 + Vector3(0, 0, zz),
			]
			f_rings.append({"pts": pts, "colors": [vc * 1.08, vc * 0.88, vc * 0.88]})
		_add_loft(b["heraldry"], f_rings, true, true, UV_KIND_LEATHER, true)

	var node := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.name = "ArrowMesh"
	mi.mesh = _commit_buckets(b, tier)
	node.add_child(mi)
	return node


## 12. Spell Staff (2H magic): gnarled carved ash staff crowned with wrought-iron prongs cradling a pulsing faceted arcane crystal!
static func _build_spell_staff(tier: String) -> SpellStaffRig:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.74, 0.56, 0.40)

	var rig := SpellStaffRig.new()
	rig.name = "Weapon_spell_staff"
	var b := _make_buckets()

	# Organically gnarled carved ash staff polyline (z = -0.42 .. +1.18)
	var staff_pts: Array = [
		Vector3(0.0, 0.0, -0.42),
		Vector3(0.004, -0.005, -0.10),
		Vector3(0.0, 0.0, 0.22),
		Vector3(-0.006, 0.008, 0.56),
		Vector3(0.005, -0.006, 0.88),
		Vector3(0.0, 0.0, 1.16),
	]
	var staff_rad: Array = [
		Vector2(0.014, 0.014),
		Vector2(0.016, 0.017),
		Vector2(0.017, 0.017),
		Vector2(0.018, 0.019),
		Vector2(0.020, 0.021),
		Vector2(0.024, 0.024),
	]
	_add_polyline_tube(b["haft"], staff_pts, staff_rad, 9, wood_col, UV_KIND_WOOD)

	# Shod iron butt-cap & dual leather/cloth grip bindings
	_add_cylinder(b["fittings"], Vector3(0, 0, -0.46), Vector3(0, 0, -0.40), 0.010, 0.010, 0.016, 0.016, 8, fit_col * 0.88, fit_col, UV_KIND_METAL)
	_add_leather_grip(b["grip"], -0.10, 0.11, 0.019, 0.019, 5, Color(0.76, 0.58, 0.48), 10)
	_add_leather_grip(b["grip"], 0.25, 0.44, 0.019, 0.019, 5, Color(0.76, 0.58, 0.48), 10)

	# Brass/iron runic collar crown at z = 1.12 .. 1.18
	_add_cylinder(b["fittings"], Vector3(0, 0, 1.11), Vector3(0, 0, 1.18), 0.024, 0.024, 0.032, 0.032, 10, fit_col * 0.92, fit_col * 1.10, UV_KIND_METAL, true, true)

	# 4 curved wrought-iron claw prongs cradling the floating focus crystal (z = 1.16 .. 1.38)
	for k in 4:
		var ang := float(k) * TAU / 4.0 + PI * 0.25
		var rdir := Vector3(cos(ang), sin(ang), 0.0)
		var p_pts: Array = [
			rdir * 0.026 + Vector3(0, 0, 1.16),
			rdir * 0.068 + Vector3(0, 0, 1.24),
			rdir * 0.056 + Vector3(0, 0, 1.33),
			rdir * 0.024 + Vector3(0, 0, 1.385),
		]
		var p_rad: Array = [Vector2(0.007, 0.007), Vector2(0.006, 0.006), Vector2(0.005, 0.005), Vector2(0.0022, 0.0022)]
		_add_polyline_tube(b["fittings"], p_pts, p_rad, 6, fit_col * 0.94, UV_KIND_METAL, true, true)

	# Delicate brass astrolabe halo ring encircling the focus
	var halo_pts: Array = []
	var halo_rad: Array = []
	for i in 17:
		var a := float(i) / 16.0 * TAU
		halo_pts.append(Vector3(cos(a) * 0.074, sin(a) * 0.074, 1.275 + cos(a) * 0.022))
		halo_rad.append(Vector2(0.004, 0.004))
	_add_polyline_tube(b["fittings"], halo_pts, halo_rad, 6, fit_col * 1.12, UV_KIND_METAL, false, true)

	var staff_mesh := _commit_buckets(b, tier)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = staff_mesh
	rig.add_child(mi)

	# Luminous faceted hexagonal bipyramid arcane focus crystal (dedicated instance material for set_charge_amount!)
	var cb := _make_buckets()
	var c_col := Color(1.0, 0.85, 0.45)
	var c_rings: Array = [
		_ellipse_ring(Vector3(0, 0, -0.072), 0.002, 0.002, 6, c_col * 0.85),
		_ellipse_ring(Vector3(0, 0, -0.022), 0.032, 0.032, 6, c_col * 0.96),
		_ellipse_ring(Vector3(0, 0, 0.022), 0.034, 0.034, 6, c_col * 1.12),
		_ellipse_ring(Vector3(0, 0, 0.082), 0.002, 0.002, 6, c_col * 1.15),
	]
	_add_loft(cb["glow"], c_rings, true, true, UV_KIND_CRYSTAL, true)
	var crystal_mat := StandardMaterial3D.new()
	crystal_mat.albedo_color = Color(0.95, 0.70, 0.25)
	crystal_mat.roughness = 0.14
	crystal_mat.metallic = 0.12
	crystal_mat.emission_enabled = true
	crystal_mat.emission = rig.base_emission
	crystal_mat.emission_energy_multiplier = 1.35
	crystal_mat.vertex_color_use_as_albedo = true

	var crystal_st := cb["glow"]["st"] as SurfaceTool
	crystal_st.index()
	var crystal_mesh := crystal_st.commit()
	if crystal_mesh.get_surface_count() > 0:
		crystal_mesh.surface_set_name(0, "glow")
		crystal_mesh.surface_set_material(0, crystal_mat)

	var c_mi := MeshInstance3D.new()
	c_mi.name = "FocusCrystal"
	c_mi.position = Vector3(0.0, 0.0, 1.275)
	c_mi.mesh = crystal_mesh
	rig.add_child(c_mi)

	rig.crystal_mesh_inst = c_mi
	rig.crystal_material = crystal_mat
	rig.set_charge_amount(0.0)
	_attach_weapon_sockets(rig, Vector3(0.0, 0.0, 1.05), Vector3(0.0, 0.0, 1.385), Vector3(0.0, 0.0, 0.34))
	_stamp_weapon_meta(rig, "spell_staff", tier, staff_mesh)
	return rig


# ==============================================================================
# 3 Handcrafted Off-Hand Medieval Shields
# ==============================================================================

## 1. Buckler: compact bossed timber-and-iron-rim round buckler with central steel umbo.
static func _forge_buckler(buckets: Dictionary, tier: String) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.90, 0.78, 0.64)
	var segs := 16
	var r := 0.185

	# Gently convex laminated timber body (z = 0.025 .. 0.068)
	var body_rings: Array = [
		_ellipse_ring(Vector3(0, 0, 0.024), r * 0.96, r * 0.96, segs, wood_col * 0.80),
		_ellipse_ring(Vector3(0, 0, 0.044), r, r, segs, wood_col * 0.98),
		_ellipse_ring(Vector3(0, 0, 0.062), r * 0.56, r * 0.56, segs, wood_col * 1.06),
		_ellipse_ring(Vector3(0, 0, 0.068), 0.022, 0.022, segs, wood_col),
	]
	_add_loft(buckets["haft"], body_rings, true, true, UV_KIND_WOOD)

	# Beveled iron rim hoop + 8 rivets
	var rim_pts: Array = []
	var rim_rad: Array = []
	for i in range(segs + 1):
		var a := float(i) / float(segs) * TAU
		rim_pts.append(Vector3(cos(a) * r, sin(a) * r, 0.040))
		rim_rad.append(Vector2(0.011, 0.014))
	_add_polyline_tube(buckets["fittings"], rim_pts, rim_rad, 6, fit_col * 0.92, UV_KIND_METAL, false, true)
	for k in 8:
		var a := float(k) * TAU / 8.0
		_add_rivet(buckets["fittings"], Vector3(cos(a) * (r - 0.012), sin(a) * (r - 0.012), 0.052), Vector3.BACK, 0.0055, 0.006, fit_col * 1.15)

	# Prominent hemispherical central steel umbo (boss)
	var boss_rings: Array = [
		_ellipse_ring(Vector3(0, 0, 0.058), 0.072, 0.072, 14, pal["fuller"]),
		_ellipse_ring(Vector3(0, 0, 0.088), 0.060, 0.060, 14, pal["ridge"]),
		_ellipse_ring(Vector3(0, 0, 0.118), 0.036, 0.036, 14, pal["edge"]),
		_ellipse_ring(Vector3(0, 0, 0.132), 0.008, 0.008, 14, pal["edge"]),
	]
	_add_loft(buckets["blade"], boss_rings, false, true, UV_KIND_METAL)

	# Rear grip bar (centered at origin)
	_add_cylinder(buckets["grip"], Vector3(0, -0.075, 0.0), Vector3(0, 0.075, 0.0), 0.012, 0.012, 0.012, 0.012, 8, Color(0.82, 0.66, 0.54), Color(0.82, 0.66, 0.54), UV_KIND_LEATHER)
	_add_bevel_box(buckets["fittings"], Vector3(0, -0.082, 0.014), Vector3(0.012, 0.012, 0.016), fit_col, UV_KIND_METAL, 0.2)
	_add_bevel_box(buckets["fittings"], Vector3(0, 0.082, 0.014), Vector3(0.012, 0.012, 0.016), fit_col, UV_KIND_METAL, 0.2)

	return {"base": Vector3(0, -r, 0.06), "tip": Vector3(0, r, 0.06), "center": Vector3(0, 0, 0.09)}


## Helper: builds a curved medieval shield hull from an ordered 2D perimeter contour `Array[Vector2(x, y)]`
## wrapped cylindrically with curvature `curve_depth`, painted heraldic front face, timber backing, iron/brass rim & rear straps.
static func _forge_curved_shield(
	buckets: Dictionary,
	perimeter: Array,
	curve_depth: float,
	thickness: float,
	tier: String,
	primary_col: Color,
	accent_col: Color,
	heraldry_style: String
) -> Dictionary:
	var pal := _blade_palette(tier)
	var fit_col: Color = pal["fit"]
	var wood_col := Color(0.86, 0.72, 0.56)
	var n := perimeter.size()
	var max_x := 0.01
	var min_y := 99.0
	var max_y := -99.0
	for p: Vector2 in perimeter:
		max_x = maxf(max_x, absf(p.x))
		min_y = minf(min_y, p.y)
		max_y = maxf(max_y, p.y)

	var z_front := func(px: float) -> float:
		var u := clampf(px / max_x, -1.0, 1.0)
		return 0.065 + curve_depth * (1.0 - u * u)

	var center_y := (min_y + max_y) * 0.5
	var center_front := Vector3(0.0, center_y, z_front.call(0.0))
	var center_back := Vector3(0.0, center_y, z_front.call(0.0) - thickness)

	# Build front heraldic face + back oak plank face + perimeter edge wall
	for i in n:
		var j := (i + 1) % n
		var p0: Vector2 = perimeter[i]
		var p1: Vector2 = perimeter[j]
		var f0 := Vector3(p0.x, p0.y, z_front.call(p0.x))
		var f1 := Vector3(p1.x, p1.y, z_front.call(p1.x))
		var b0 := Vector3(p0.x, p0.y, f0.z - thickness)
		var b1 := Vector3(p1.x, p1.y, f1.z - thickness)

		var c_mid := _heraldic_color(Vector2(0.0, center_y), min_y, max_y, max_x, primary_col, accent_col, heraldry_style)
		var c_p0 := _heraldic_color(p0, min_y, max_y, max_x, primary_col, accent_col, heraldry_style)
		var c_p1 := _heraldic_color(p1, min_y, max_y, max_x, primary_col, accent_col, heraldry_style)

		# Subdivide radially into 2 bands for crisp curvature and sharper heraldic chevron/emblem color transition
		var m0 := center_front.lerp(f0, 0.52)
		m0.z = z_front.call(m0.x)
		var m1 := center_front.lerp(f1, 0.52)
		m1.z = z_front.call(m1.x)
		var c_m0 := _heraldic_color(Vector2(m0.x, m0.y), min_y, max_y, max_x, primary_col, accent_col, heraldry_style)
		var c_m1 := _heraldic_color(Vector2(m1.x, m1.y), min_y, max_y, max_x, primary_col, accent_col, heraldry_style)

		_emit_tri(buckets["heraldry"], center_front, m0, m1, Vector3.BACK, c_mid, c_m0, c_m1, Vector2(0.5, UV_KIND_LEATHER), Vector2(0.25, UV_KIND_LEATHER), Vector2(0.75, UV_KIND_LEATHER))
		_emit_quad(buckets["heraldry"], m0, f0, f1, m1, Vector3.BACK, c_m0, c_p0, c_p1, c_m1, UV_KIND_LEATHER)

		# Back timber planking
		_emit_tri(buckets["haft"], center_back, b1, b0, Vector3.FORWARD, wood_col, wood_col * 0.90, wood_col * 0.90, Vector2(0.5, UV_KIND_WOOD), Vector2(0.0, UV_KIND_WOOD), Vector2(1.0, UV_KIND_WOOD))

	# Metallic perimeter rim + forged border rivets
	var rim_pts: Array = []
	var rim_rad: Array = []
	for i in range(n + 1):
		var p: Vector2 = perimeter[i % n]
		var zf: float = z_front.call(p.x) - thickness * 0.45
		rim_pts.append(Vector3(p.x, p.y, zf))
		rim_rad.append(Vector2(0.011, 0.015))
		if i < n:
			var inset := p.lerp(Vector2(0.0, center_y), 0.10)
			_add_rivet(buckets["fittings"], Vector3(inset.x, inset.y, z_front.call(inset.x) + 0.002), Vector3.BACK, 0.0055, 0.0055, fit_col * 1.15)
	_add_polyline_tube(buckets["fittings"], rim_pts, rim_rad, 6, fit_col * 0.96, UV_KIND_METAL, false, true)

	# Raised metallic heraldic emblem on front face
	if heraldry_style == "chevron":
		var chev_pts: Array = [
			Vector3(-max_x * 0.72, center_y - 0.08, z_front.call(-max_x * 0.72) + 0.008),
			Vector3(0.0, center_y + 0.14, z_front.call(0.0) + 0.012),
			Vector3(max_x * 0.72, center_y - 0.08, z_front.call(max_x * 0.72) + 0.008),
		]
		var chev_rad: Array = [Vector2(0.010, 0.016), Vector2(0.012, 0.020), Vector2(0.010, 0.016)]
		_add_polyline_tube(buckets["fittings"], chev_pts, chev_rad, 6, accent_col, UV_KIND_METAL, true, true)
	else:
		# Raised knightly heraldic cross / lozenge boss
		_add_bevel_box(buckets["fittings"], Vector3(0.0, center_y + 0.02, z_front.call(0.0) + 0.009), Vector3(0.024, 0.165, 0.008), accent_col, UV_KIND_METAL, 0.20)
		_add_bevel_box(buckets["fittings"], Vector3(0.0, center_y + 0.06, z_front.call(0.0) + 0.009), Vector3(0.135, 0.024, 0.008), accent_col, UV_KIND_METAL, 0.20)
		_add_cylinder(buckets["blade"], Vector3(0.0, center_y + 0.06, z_front.call(0.0) + 0.010), Vector3(0.0, center_y + 0.06, z_front.call(0.0) + 0.036), 0.038, 0.038, 0.012, 0.012, 8, pal["ridge"], pal["edge"], UV_KIND_METAL, true, true)

	# Twin rear leather enarmes (grip handle at origin + forearm strap)
	for sy: float in [-0.08, 0.10]:
		var strap_pts: Array = [
			Vector3(-0.08, sy, center_back.z),
			Vector3(-0.05, sy, 0.0),
			Vector3(0.05, sy, 0.0),
			Vector3(0.08, sy, center_back.z),
		]
		var srad: Array = [Vector2(0.008, 0.014), Vector2(0.008, 0.014), Vector2(0.008, 0.014), Vector2(0.008, 0.014)]
		_add_polyline_tube(buckets["grip"], strap_pts, srad, 6, Color(0.82, 0.66, 0.54), UV_KIND_LEATHER)

	return {
		"base": Vector3(0.0, min_y, center_front.z),
		"tip": Vector3(0.0, max_y, center_front.z),
		"center": center_front,
	}


static func _heraldic_color(p: Vector2, min_y: float, max_y: float, max_x: float, primary: Color, accent: Color, style: String) -> Color:
	var cy := (min_y + max_y) * 0.5
	if style == "chevron":
		var chevron_y := cy + 0.12 - absf(p.x) * 0.85
		if absf(p.y - chevron_y) < 0.095:
			return accent
		return primary
	else:
		# Classic quartered / chief heraldic heater field
		if absf(p.x) < max_x * 0.18 or absf(p.y - (cy + 0.06)) < 0.048:
			return accent
		return primary


## 2. Kite Shield: elongated almond-shaped painted Norman kite shield with iron rim rivets & heraldic chevron band.
static func _forge_kite_shield(buckets: Dictionary, tier: String, primary: Color, accent: Color) -> Dictionary:
	var perimeter: Array = [
		Vector2(0.0, 0.34),
		Vector2(0.14, 0.32),
		Vector2(0.24, 0.24),
		Vector2(0.25, 0.11),
		Vector2(0.21, -0.08),
		Vector2(0.14, -0.29),
		Vector2(0.065, -0.48),
		Vector2(0.0, -0.60),     # elongated Norman kite point
		Vector2(-0.065, -0.48),
		Vector2(-0.14, -0.29),
		Vector2(-0.21, -0.08),
		Vector2(-0.25, 0.11),
		Vector2(-0.24, 0.24),
		Vector2(-0.14, 0.32),
	]
	return _forge_curved_shield(buckets, perimeter, 0.085, 0.024, tier, primary, accent, "chevron")


## 3. Heater Shield: classic curved-top triangular knightly heater shield with brass trim & heraldic emblem.
static func _forge_heater_shield(buckets: Dictionary, tier: String, primary: Color, accent: Color) -> Dictionary:
	var perimeter: Array = [
		Vector2(0.0, 0.31),
		Vector2(0.16, 0.305),
		Vector2(0.26, 0.28),
		Vector2(0.265, 0.14),
		Vector2(0.23, -0.02),
		Vector2(0.15, -0.18),
		Vector2(0.0, -0.34),     # crisp triangular heater point
		Vector2(-0.15, -0.18),
		Vector2(-0.23, -0.02),
		Vector2(-0.265, 0.14),
		Vector2(-0.26, 0.28),
		Vector2(-0.16, 0.305),
	]
	return _forge_curved_shield(buckets, perimeter, 0.075, 0.024, tier, primary, accent, "cross")
