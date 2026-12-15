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
## The loft and bevel helpers at the bottom are kept only for the arrow's flight effects
## (ranged_arrow_projectile.gd: the ember and the tracer), which are effects, not gear.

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


## A loose arrow (origin at the nock, flying along +z): voxels (VoxelGear.build_arrow).
static func _build_nocked_arrow_node(tier: String = "steel") -> Node3D:
	var arrow := VoxelGear.build_arrow(normalize_material_tier(tier))
	arrow.name = "NockedArrow"
	return arrow

