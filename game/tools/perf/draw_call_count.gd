extends RefCounted
## Draw calls of a view, calculated from the scene (no GPU needed). docs/slice/b1/DRAW_CALLS.md has the model, the
## calibration against the PC and what it leaves out.
##
##   var dc := preload("res://tools/perf/draw_call_count.gd").new()
##   dc.collect(root)                      # once, and again whenever nodes come or go (a block goes live)
##   var r := dc.count(dc.camera(pos, basis, 52.0, 16.0 / 9.0, 0.05, 400.0))
##   r.total, r.by_cat {ground, flora_near, far_trees, undergrowth, cover, water, far_ring, buildings, actors, other}
##
## The rules are Godot 4.8 Forward+'s (renderer_scene_cull.cpp, render_forward_clustered.cpp at 4.8-beta5):
## - an instance is drawn when it is visible in the tree, its layers meet the camera's cull mask, its world AABB
##   (custom AABB if set, grown by extra_cull_margin; a MultiMesh's box of all its instances) meets the frustum, and
##   the distance from the camera to the AABB's centre passes visibility_range_begin/end, with the margins when the
##   fade mode is not "disabled";
## - each such instance adds one element per surface (MeshInstance3D: its mesh's surfaces; MultiMeshInstance3D: its
##   mesh's surfaces, nothing when instance_count or visible_instance_count is 0), plus one per next_pass material
##   and one per surface for material_overlay;
## - the renderer's counter (RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME) counts a draw per run of consecutive
##   equal elements after sorting: plain meshes that share a surface and material are drawn instanced as one, a
##   MultiMesh or skinned mesh never merges. The depth prepass reuses the opaque list and is not counted again;
##   shadow passes and the 2D canvas are (shadows are estimated separately here, the canvas is not modelled).

const CATS: Array[String] = ["ground", "flora_near", "far_trees", "undergrowth", "cover", "water", "far_ring", "buildings", "actors", "other"]
const CAT_SHADOW_ONLY := 10           # shadow-only instances (the tree shadow set): never in the colour pass

const F_MULTIMESH := 1
const F_REGION := 2                   # under the RegionPager
const F_TRANSPARENT := 4              # every surface's material draws in the alpha pass
const F_CAST := 8                     # cast_shadow on (or shadows only)
const F_SHADOW_ONLY := 16
const F_NO_MERGE := 32                # skinned / blend shapes: never drawn instanced
const F_PROXY := 64                   # a pager block's stand-in (shown while the block is not live)
const F_FADE := 128                   # visibility range fade mode is not "disabled"

## Region sites (docs/slice/b1/PADS.md section 9), also counted in by_cat: a live site's meshes (under a block's
## "Site_<id>") as buildings, a page's stand-ins ("FarSites_<px>_<pz>") as far ring, its chimney smoke
## ("SiteSmoke_<px>_<pz>") as buildings. count() returns their draws apart too, in `sites`.
const SITE_NONE := 0
const SITE_LIVE := 1
const SITE_FAR := 2
const SITE_SMOKE := 3
const SITE_KEYS: Array[String] = ["", "live", "far", "smoke"]

## Sources, as the perf lane's settlement census splits a frame (tools/perf/settlement_census.gd): everything that is
## not the pager's ("valley": Belorgard's overworld and whatever else the scene holds), the pager's far trees (a quad's
## and a block's `_far` MultiMeshes), its terrain (a block's ground, relief tiles and water, and a page's ground mesh
## past the near ring), the flora a live block stands up (near trees, undergrowth, cover), the far country (far
## ground, the far stand-ins of sites), the settlements' own sites (meshes and smoke), and the rest of the pager's
## (bridges). count() returns by_source, and shadow_by_source for the sun's cascades.
const SOURCES: Array[String] = ["valley", "far_trees", "region_terrain", "region_flora", "far_country", "settlement", "region_other"]

# One row per GeometryInstance3D, in packed columns (the search runs thousands of views over them).
var names: Array[String] = []
var paths: Array[NodePath] = []
var nodes: Array = []                 # weak references for the shadow rules that read a node's live state
var cat := PackedInt32Array()
var flags := PackedInt32Array()
var layers := PackedInt32Array()
var draws := PackedInt32Array()       # elements this instance adds per pass (surfaces, next passes, overlay)
var box_lo := PackedVector3Array()
var box_hi := PackedVector3Array()
var centre := PackedVector3Array()
var reach := PackedFloat32Array()     # half the box's diagonal: a quick distance cull
var vr := PackedVector4Array()        # visibility range: begin, end, begin margin, end margin
var vparent := PackedInt32Array()     # the row of its visibility_parent (-1: none): drawn only while that one is nearer
                                      # than its begin (the engine's HLOD rule; the pager's middle far trees)
var block := PackedInt32Array()       # index in `blocks` for a pager block's nodes, else -1
var species := PackedInt32Array()     # index in `species_names` for trees, else -1
var shown := PackedByteArray()        # visible in the tree when collected
var key_from := PackedInt32Array()    # merge keys of the instance's elements: keys[key_from[i] .. key_from[i] + draws[i]]
var keys := PackedInt32Array()        # -1: an element that cannot merge (or shares its key with nothing)
var shadow_reach := PackedFloat32Array()   # > 0: casts only while a camera is this near its box (relief tiles, craft cells)
var shadow_box := PackedVector4Array()     # x, z centre and half size of that box
var site := PackedInt32Array()        # SITE_*: a region site's own meshes, its page's stand-ins, its page's smoke

var blocks: Array[String] = []        # "Block_px_pz_bx_bz"
var block_rects: Array[Rect2] = []
var species_names: Array[String] = []
var unknown_aabb: Array[String] = []  # MultiMeshes whose box could not be found (counted as always in the frustum)
var _hints := {}
var hinted := 0                       # MultiMeshes boxed from the overworld's own records (headless builds)
var tree_shadow := {}                 # species -> {pos: PackedVector3Array, lo, hi (mesh box, scaled), draws}
var sun_basis := Basis.IDENTITY
var has_sun := false
var shadow_max_distance := 150.0      # the High preset (polish/graphics_quality.gd)
var shadow_splits := PackedFloat32Array([0.1, 0.2, 0.5])
var shadow_cascades := 4

const TREE_SHADOW_REACH := 50.0       # VoxelOverworld.TREE_SHADOW_M + SHADOW_REFRESH_M
const TREE_SHADOW_CAP := 640


## A camera description. `basis`: the camera's global basis (looks down -Z). `fov`: vertical, degrees.
static func camera(pos: Vector3, basis: Basis, fov: float, aspect: float, near: float, far: float, cull_mask: int = 0xFFFFF) -> Dictionary:
	return {"pos": pos, "basis": basis.orthonormalized(), "fov": fov, "aspect": aspect, "near": near, "far": far, "cull_mask": cull_mask}


## A camera at `pos` looking along the horizontal heading `yaw` (radians, 0 = -Z, PI/2 = -X) pitched by `pitch`.
static func camera_heading(pos: Vector3, yaw: float, pitch: float, fov: float, aspect: float = 16.0 / 9.0, near: float = 0.05, far: float = 400.0) -> Dictionary:
	return camera(pos, Basis.from_euler(Vector3(pitch, yaw, 0.0)), fov, aspect, near, far)


# ------------------------------------------------------------------ collecting

## Collects every GeometryInstance3D under `root` that is visible in the tree, and the pager's proxies whether
## shown or not (count(live_m) decides them). Pager blocks' nodes, proxies and Belorgard's MultiMeshes are
## recognised by the names voxel_overworld.gd and region_pager.gd give them. Visibility is read here: collect
## again after anything is shown, hidden, added or freed. `include_hidden`: rows for every hidden node too
## (count() still skips them unless live_m decides).
func collect(root: Node, include_hidden := false, keep_hints := false) -> void:
	names.clear(); paths.clear(); nodes.clear(); blocks.clear(); block_rects.clear(); species_names.clear()
	unknown_aabb.clear(); tree_shadow.clear()
	hinted = 0
	cat = PackedInt32Array(); flags = PackedInt32Array(); layers = PackedInt32Array(); draws = PackedInt32Array()
	block = PackedInt32Array(); species = PackedInt32Array(); key_from = PackedInt32Array(); keys = PackedInt32Array()
	shown = PackedByteArray()
	site = PackedInt32Array()
	box_lo.clear(); box_hi.clear(); centre.clear(); reach.clear(); vr.clear(); shadow_reach.clear(); shadow_box.clear()
	vparent = PackedInt32Array()
	var parent_of: Array = []         # per row: the visibility parent's node instance id, or 0
	var row_of := {}                  # node instance id -> row
	# `keep_hints`: the boxes of Belorgard's own MultiMeshes are taken from the last collect (they never change; reading
	# them again walks every tree), for a caller that collects at many places of one valley.
	if not keep_hints:
		_hints = {}
	var hints := _hints
	var dyn := {}                     # node instance id -> [reach, centre, half]
	for ow: Node in _find_all(root, func(n: Node) -> bool: return n.get_script() != null and n.has_method(&"scatter_flora") and n.get(&"_tree_hash") != null):
		if hints.is_empty():
			hints.merge(overworld_hints(ow))
		for pair: Array in [[ow.get(&"_relief_tiles"), 48.0], [ow.get(&"_craft_cells"), 60.0]]:
			for rec: Dictionary in (pair[0] as Array):
				var mi: Node = rec.get("mi")
				if is_instance_valid(mi):
					dyn[mi.get_instance_id()] = [pair[1], rec["centre"], float(rec["half"])]
		_collect_tree_shadow(ow)
	# The pager's far_shadows casters (bridges, sites): shadows within its CASTER_M of a player.
	for pg: Node in _find_all(root, func(n: Node) -> bool: return n.get_script() != null and n.get(&"_casters") != null and n.has_method(&"_caster_shadows")):
		for rec2: Dictionary in (pg.get(&"_casters") as Array):
			var mi2: Node = rec2.get("mi")
			if is_instance_valid(mi2):
				dyn[mi2.get_instance_id()] = [float(pg.get(&"CASTER_M")), rec2["centre"], float(rec2["half"])]
	var sun := _find_sun(root)
	has_sun = sun != null
	if sun != null:
		sun_basis = sun.global_transform.basis.orthonormalized()
		shadow_max_distance = sun.directional_shadow_max_distance
		shadow_cascades = [1, 2, 4][int(sun.directional_shadow_mode)]
		shadow_splits = PackedFloat32Array([sun.directional_shadow_split_1, sun.directional_shadow_split_2, sun.directional_shadow_split_3])
	var key_ids := {}
	var key_uses := {}
	var raw_keys: Array = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is GeometryInstance3D):
			continue
		var gi := n as GeometryInstance3D
		var vis := gi.is_visible_in_tree()
		if not vis and not include_hidden and not _where(gi)["proxy"]:
			continue
		var row := _row(gi, hints)
		if row.is_empty():
			continue
		var i := names.size()
		names.append(String(gi.name))
		paths.append(root.get_path_to(gi))
		nodes.append(weakref(gi))
		var where := _where(gi)
		var fl := int(row["flags"])
		if where["region"]:
			fl |= F_REGION
		if where["proxy"]:
			fl |= F_PROXY
		var bi := -1
		var bname: String = where["block"]
		if bname != "":
			bi = blocks.find(bname)
			if bi < 0:
				bi = blocks.size()
				blocks.append(bname)
				block_rects.append(_block_rect(bname))
		if fl & F_PROXY:
			bi = _proxy_block((row["lo"] as Vector3 + row["hi"] as Vector3) * 0.5)
		shown.append(1 if vis else 0)
		var c := category_of(gi, where)
		cat.append(c)
		site.append(site_of(gi, where))
		flags.append(fl)
		layers.append(gi.layers)
		draws.append(int(row["draws"]))
		box_lo.append(row["lo"])
		box_hi.append(row["hi"])
		centre.append((row["lo"] as Vector3 + row["hi"] as Vector3) * 0.5)
		reach.append(((row["hi"] as Vector3) - (row["lo"] as Vector3)).length() * 0.5)
		vr.append(Vector4(gi.visibility_range_begin, gi.visibility_range_end, gi.visibility_range_begin_margin, gi.visibility_range_end_margin))
		row_of[gi.get_instance_id()] = i
		var vpn: Node = gi.get_node_or_null(gi.visibility_parent) if not gi.visibility_parent.is_empty() else null
		parent_of.append(vpn.get_instance_id() if vpn is GeometryInstance3D else 0)
		block.append(bi)
		var sp := -1
		if c == 1 or c == 2 or c == CAT_SHADOW_ONLY:
			var sn := species_of(String(gi.name), bname != "" or bool(where["quad"]))
			sp = species_names.find(sn)
			if sp < 0:
				sp = species_names.size()
				species_names.append(sn)
		species.append(sp)
		key_from.append(keys.size())
		for k: String in (row["keys"] as Array):
			raw_keys.append(k)
			key_uses[k] = int(key_uses.get(k, 0)) + 1
		keys.resize(keys.size() + (row["keys"] as Array).size())
		var d: Array = dyn.get(gi.get_instance_id(), [])
		shadow_reach.append(float(d[0]) if not d.is_empty() else 0.0)
		shadow_box.append(Vector4((d[1] as Vector3).x, (d[1] as Vector3).z, float(d[2]), 0.0) if not d.is_empty() else Vector4())
	vparent.resize(names.size())
	for j0 in names.size():
		vparent[j0] = int(row_of.get(parent_of[j0], -1)) if int(parent_of[j0]) != 0 else -1
	# Keys used by one element only can never merge: mark them -1 so count() skips the bookkeeping.
	for j in raw_keys.size():
		var k2: String = raw_keys[j]
		if k2 == "" or int(key_uses[k2]) < 2:
			keys[j] = -1
		else:
			if not key_ids.has(k2):
				key_ids[k2] = key_ids.size()
			keys[j] = int(key_ids[k2])


## Overrides the shadowed sun read by collect() (the live game lights the valley with AtmosphereRig's sun, not the
## static one ValleyWorld builds; the graphics preset sets its distance and splits).
func set_sun(basis: Basis, max_distance: float, cascades: int, splits := PackedFloat32Array([0.1, 0.2, 0.5])) -> void:
	has_sun = true
	sun_basis = basis.orthonormalized()
	shadow_max_distance = max_distance
	shadow_cascades = cascades
	shadow_splits = splits


func size() -> int:
	return names.size()


static func _find_all(root: Node, pred: Callable) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if pred.call(n):
			out.append(n)
		for c in n.get_children():
			stack.append(c)
	return out


static func _find_sun(root: Node) -> DirectionalLight3D:
	for n: Node in _find_all(root, func(q: Node) -> bool: return q is DirectionalLight3D and (q as DirectionalLight3D).shadow_enabled and (q as DirectionalLight3D).is_visible_in_tree()):
		return n as DirectionalLight3D
	return null


## {region: bool, block: "Block_.." or "", proxy: bool, quad: bool} from the node's ancestors. A proxy is a mesh the
## pager holds directly that is not a page's far ground ("FarGround_px_pz"): the per-block stand-ins of the first
## pager (their siblings share the name "Proxy", so most are auto-named). quad: under a "FarTrees_.." quad of the pager.
static func _where(n: Node) -> Dictionary:
	var out := {"region": false, "block": "", "proxy": false, "quad": false}
	var p := n.get_parent()
	if n is MeshInstance3D and _is_pager(p) and not String(n.name).begins_with("FarGround") and not String(n.name).begins_with("FarSites"):
		out["proxy"] = true
	while p != null:
		if String(p.name).begins_with("Block_") and _is_pager(p.get_parent()):
			out["block"] = String(p.name)
		if String(p.name).begins_with("FarTrees_") and _is_pager(p.get_parent()):
			out["quad"] = true
		if _is_pager(p):
			out["region"] = true
			break
		p = p.get_parent()
	return out


static func _is_pager(p: Node) -> bool:
	return p != null and p.get_script() != null and p.has_method(&"ground_live") and p.has_method(&"page_field")


## "Block_px_pz_bx_bz" -> its 128 m rectangle (RegionGrid: page (px, pz) centred on 512 px, 512 pz).
static func _block_rect(bname: String) -> Rect2:
	var p := bname.split("_")
	var px := int(p[1])
	var pz := int(p[2])
	return Rect2(512.0 * px - 256.0 + 128.0 * int(p[3]), 512.0 * pz - 256.0 + 128.0 * int(p[4]), 128.0, 128.0)


## A proxy stands in for the block under its box's centre (registers the block if no live node named it yet).
func _proxy_block(c: Vector3) -> int:
	var bx := int(floor((c.x + 256.0) / 128.0))
	var bz := int(floor((c.z + 256.0) / 128.0))
	var px := int(floor(float(bx) / 4.0))
	var pz := int(floor(float(bz) / 4.0))
	var bname := "Block_%d_%d_%d_%d" % [px, pz, bx - px * 4, bz - pz * 4]
	var bi := blocks.find(bname)
	if bi < 0:
		bi = blocks.size()
		blocks.append(bname)
		block_rects.append(_block_rect(bname))
	return bi


## SITE_* of a node: under a pager block's "Site_<id>", a page's "FarSites_..", a page's "SiteSmoke_..".
static func site_of(n: Node, where: Dictionary = {}) -> int:
	if where.is_empty():
		where = _where(n)
	if not where["region"]:
		return SITE_NONE
	var nm := String(n.name)
	if nm.begins_with("FarSites_"):
		return SITE_FAR
	if nm.begins_with("SiteSmoke_"):
		return SITE_SMOKE
	if where["block"] != "":
		var p := n.get_parent()
		while p != null and not String(p.name).begins_with("Block_"):
			if String(p.name).begins_with("Site_"):
				return SITE_LIVE
			p = p.get_parent()
	return SITE_NONE


## Index into SOURCES of a row from its category, flags and site kind.
static func source_index(c: int, fl: int, st: int) -> int:
	if not (fl & F_REGION):
		return 0
	if st == SITE_LIVE or st == SITE_SMOKE:
		return 5
	if c == 2:
		return 1
	if c == 0 or c == 5:
		return 2
	if c == 1 or c == 3 or c == 4 or c == CAT_SHADOW_ONLY:
		return 3
	if c == 6:
		return 4
	return 6


## Category index (into CATS; CAT_SHADOW_ONLY for the shadow-only tree set) from the names the builders give.
static func category_of(n: Node, where: Dictionary = {}) -> int:
	if where.is_empty():
		where = _where(n)
	var nm := String(n.name)
	var pn := String(n.get_parent().name) if n.get_parent() != null else ""
	var in_block: bool = where["block"] != ""
	if nm == "MountainHorizonVista2km" or where["proxy"] or ((nm.begins_with("FarGround") or nm.begins_with("FarSites")) and where["region"]):
		return 6
	var ss := site_of(n, where)
	if ss == SITE_LIVE or ss == SITE_SMOKE:
		return 7
	if pn == "VoxelTerrain" or (in_block and (nm == "Ground" or nm.begins_with("Tile_"))):
		return 0
	if nm == "VoxelWater" or (in_block and nm == "Water"):
		return 5
	if pn == "VoxelFlora" or in_block or where.get("quad", false):
		if nm.ends_with("_shadow"):
			return CAT_SHADOW_ONLY
		if nm.contains("_far"):
			return 2
		if nm.begins_with("under") or nm.begins_with("Under"):
			return 3
		if _is_cover(nm):
			return 4
		if n is MultiMeshInstance3D:
			return 1
		return 9
	var p := n.get_parent()
	while p != null:
		var pnm := String(p.name)
		if pnm == "VoxelDressing" or pnm == "ValleyTerrain" and nm.begins_with("Craft"):
			return 7
		if p is CharacterBody3D or p.has_method(&"get_rig") or pnm.contains("Actor") or pnm.contains("Npc") or pnm.contains("NPC"):
			return 8
		p = p.get_parent()
	if nm.begins_with("Craft") or nm.begins_with("Boundary") or nm == "MillWheel" or nm == "ChimneySmoke":
		return 7
	return 9


static func _is_cover(nm: String) -> bool:
	var at := nm.rfind("_c")
	return at > 0 and at + 2 < nm.length() and nm.substr(at + 2).is_valid_int()


## Tree species from a flora node's name: Belorgard "oak_a_1_2" / "oak_a_far_1_2", a block's "oak_a" / "oak_a_far".
static func species_of(nm: String, in_block: bool) -> String:
	if nm.ends_with("_shadow"):
		return nm.trim_suffix("_shadow")
	var f := nm.find("_far")
	if f > 0:
		return nm.substr(0, f)
	if in_block:
		return nm
	var p := nm.split("_")
	return "_".join(p.slice(0, p.size() - 2)) if p.size() > 2 else nm


## The row of one instance: {lo, hi (world box), draws, flags, keys}; {} when it draws nothing.
func _row(gi: GeometryInstance3D, hints: Dictionary) -> Dictionary:
	var mesh: Mesh = null
	var local := AABB()
	var fl := 0
	var mm_ok := true
	if gi is MeshInstance3D:
		mesh = (gi as MeshInstance3D).mesh
		if mesh == null:
			return {}
		local = mesh.get_aabb()
		if (gi as MeshInstance3D).skeleton != NodePath() and (gi as MeshInstance3D).skin != null:
			fl |= F_NO_MERGE
		if mesh is ArrayMesh and (mesh as ArrayMesh).get_blend_shape_count() > 0:
			fl |= F_NO_MERGE
	elif gi is MultiMeshInstance3D:
		var mm := (gi as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null or mm.instance_count == 0 or mm.visible_instance_count == 0:
			return {}
		mesh = mm.mesh
		fl |= F_MULTIMESH
		local = _multimesh_aabb(mm, hints)
		mm_ok = local.size != Vector3.ZERO or local.position != Vector3.ZERO
	elif gi is GPUParticles3D:
		var gp := gi as GPUParticles3D
		var n := 0
		for k in gp.draw_passes:
			var m: Mesh = gp.get_draw_pass_mesh(k)
			if m != null:
				n += m.get_surface_count()
		if n == 0:
			return {}
		local = gp.visibility_aabb
		var wb := gi.global_transform * local
		return {"lo": wb.position, "hi": wb.end, "draws": n, "flags": fl | F_NO_MERGE | (F_CAST if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0), "keys": _blank(n)}
	elif gi is CPUParticles3D:
		var cm := (gi as CPUParticles3D).mesh
		if cm == null:
			return {}
		mesh = cm
		fl |= F_MULTIMESH
		local = gi.get_aabb()
	else:
		# Sprite3D, Label3D, CSG and the like: one element, their own box.
		local = gi.get_aabb()
		var wb2 := gi.global_transform * local
		return {"lo": wb2.position, "hi": wb2.end, "draws": 1, "flags": fl | F_NO_MERGE, "keys": [""]}
	if gi.custom_aabb.size != Vector3.ZERO:
		local = gi.custom_aabb
		mm_ok = true
	elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh.custom_aabb.size != Vector3.ZERO:
		local = (gi as MultiMeshInstance3D).multimesh.custom_aabb       # set by who filled it (world/nature/flora_field.gd)
		mm_ok = true
	if not mm_ok and gi.is_visible_in_tree():
		unknown_aabb.append(String(gi.get_path()))
	local = local.grow(gi.extra_cull_margin)
	var wb3 := gi.global_transform * local
	if not mm_ok:
		wb3 = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	var surf := mesh.get_surface_count()
	var ks: Array = []
	var all_alpha := true
	var mirror := gi.global_transform.basis.determinant() < 0.0
	var mi := gi as MeshInstance3D
	for s in surf:
		var mat: Material = null
		if gi.material_override != null:
			mat = gi.material_override
		elif mi != null and mi.get_surface_override_material(s) != null:
			mat = mi.get_surface_override_material(s)
		else:
			mat = mesh.surface_get_material(s)
		if not _is_transparent(mat):
			all_alpha = false
		var base := "" if (fl & (F_MULTIMESH | F_NO_MERGE)) else "%d:%d:%d:%d" % [mesh.get_rid().get_id(), s, mat.get_rid().get_id() if mat != null else 0, int(mirror)]
		ks.append(base)
		var np: Material = mat.next_pass if mat != null else null
		var depth := 0
		while np != null and depth < 8:
			ks.append("" if base == "" else base + "|np%d" % np.get_rid().get_id())
			np = np.next_pass
			depth += 1
		if gi.material_overlay != null:
			ks.append("" if base == "" else base + "|ov%d" % gi.material_overlay.get_rid().get_id())
	if surf == 0:
		return {}
	if all_alpha:
		fl |= F_TRANSPARENT
	if gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		fl |= F_CAST
	if gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		fl |= F_SHADOW_ONLY
	if gi.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED:
		fl |= F_FADE
	return {"lo": wb3.position, "hi": wb3.end, "draws": ks.size(), "flags": fl, "keys": ks}


static func _blank(n: int) -> Array:
	var a: Array = []
	a.resize(n)
	a.fill("")
	return a


static func _is_transparent(mat: Material) -> bool:
	if mat == null:
		return false
	if mat is BaseMaterial3D:
		return (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader != null:
		var code := (mat as ShaderMaterial).shader.code
		var rx := RegEx.create_from_string("\\bALPHA\\s*=[^=]")
		return rx.search(code) != null and not code.contains("ALPHA_SCISSOR_THRESHOLD") and not code.contains("depth_prepass_alpha")
	return false


## The MultiMesh's box in its node's space: from its buffer when the server keeps one (it does headless only for
## buffers written whole), else from `hints` (MultiMesh instance id -> AABB), else an empty AABB.
func _multimesh_aabb(mm: MultiMesh, hints: Dictionary) -> AABB:
	if mm.custom_aabb.size != Vector3.ZERO:
		return mm.custom_aabb
	var mb := mm.mesh.get_aabb()
	var stride := 12 if mm.transform_format == MultiMesh.TRANSFORM_3D else 8
	if mm.use_colors:
		stride += 4
	if mm.use_custom_data:
		stride += 4
	var buf := mm.buffer
	if buf.size() >= mm.instance_count * stride and mm.transform_format == MultiMesh.TRANSFORM_3D:
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		var mc := mb.get_center()
		var me := mb.size * 0.5
		for i in mm.instance_count:
			var o := i * stride
			var bx := Vector3(buf[o], buf[o + 4], buf[o + 8])
			var by := Vector3(buf[o + 1], buf[o + 5], buf[o + 9])
			var bz := Vector3(buf[o + 2], buf[o + 6], buf[o + 10])
			var org := Vector3(buf[o + 3], buf[o + 7], buf[o + 11])
			var c := org + bx * mc.x + by * mc.y + bz * mc.z
			var e := Vector3(absf(bx.x) * me.x + absf(by.x) * me.y + absf(bz.x) * me.z,
				absf(bx.y) * me.x + absf(by.y) * me.y + absf(bz.y) * me.z,
				absf(bx.z) * me.x + absf(by.z) * me.y + absf(bz.z) * me.z)
			lo = lo.min(c - e)
			hi = hi.max(c + e)
		return AABB(lo, hi - lo)
	var h: Variant = hints.get(mm.get_instance_id())
	if h is AABB:
		hinted += 1
		return h
	return AABB()


static func _xf_box(mb: AABB, xf: Transform3D, lo: Vector3, hi: Vector3) -> Array:
	var w := xf * mb
	return [lo.min(w.position), hi.max(w.end)]


## Boxes of a VoxelOverworld's MultiMeshes that were filled one instance at a time (a headless server keeps no
## per-instance data): trees from `_tree_hash` (by 128 m region and species), cover from `ground_layer` (per
## variant, in the order the MultiMeshes were made), the falls' rocks from the overworld's table. A hint is used only when it holds as many instances as the MultiMesh.
static func overworld_hints(ow: Node) -> Dictionary:
	var out := {}
	var flora: Node = ow.get_node_or_null("VoxelFlora")
	if flora == null:
		return out
	var tree_hash: Dictionary = ow.get(&"_tree_hash")
	var ground_layer: Array = ow.get(&"ground_layer")
	var fld: Object = ow.get(&"field")
	# Trees: region (rx, rz) of a world position as voxel_overworld.gd buckets them.
	var by_region := {}               # "species|rx|rz" -> Array[Transform3D] (world)
	for sp: String in tree_hash:
		var cells: Dictionary = tree_hash[sp]
		for ck: Vector2i in cells:
			for tx: Transform3D in (cells[ck] as Array):
				if absf(tx.origin.x) > 256.0 or absf(tx.origin.z) > 256.0:
					continue      # a pager block's trees
				var k := "%s|%d|%d" % [sp, int((tx.origin.x + 256.0) / 128.0), int((tx.origin.z + 256.0) / 128.0)]
				if not by_region.has(k):
					by_region[k] = []
				(by_region[k] as Array).append(tx)
	# Cover: `ground_layer` lists every cover instance in the order the MultiMeshes were made (tile by tile, variant
	# by variant), so each cover MultiMesh takes the next run of its variant's records. Not by position: grass along a
	# kerb belongs to the tile that sowed it and can stand a step inside the next one.
	var by_variant := {}              # variant -> Array[Transform3D], in order
	var taken := {}                   # variant -> records already handed out
	for rec: Array in ground_layer:
		var vn := String(rec[0])
		if not by_variant.has(vn):
			by_variant[vn] = []
			taken[vn] = 0
		(by_variant[vn] as Array).append(rec[1])
	for n: Node in flora.get_children():
		if not (n is MultiMeshInstance3D) or (n as MultiMeshInstance3D).multimesh == null:
			continue
		var mm := (n as MultiMeshInstance3D).multimesh
		var nm := String(n.name)
		var list: Array = []
		var origin := (n as Node3D).position
		if _is_cover(nm):
			var vn2 := nm.substr(0, nm.rfind("_c"))
			var from := int(taken.get(vn2, 0))
			var src: Array = by_variant.get(vn2, [])
			if from + mm.instance_count <= src.size():
				list = src.slice(from, from + mm.instance_count)
				taken[vn2] = from + mm.instance_count
		elif not nm.ends_with("_shadow"):
			var p := nm.split("_")
			if p.size() < 3:
				continue
			list = by_region.get("%s|%s|%s" % [species_of(nm, false), p[p.size() - 2], p[p.size() - 1]], [])
		if list.size() != mm.instance_count or mm.mesh == null:
			continue
		var mb := mm.mesh.get_aabb()
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for tx3: Transform3D in list:
			var r := _xf_box(mb, Transform3D(tx3.basis, tx3.origin - origin), lo, hi)
			lo = r[0]
			hi = r[1]
		out[mm.get_instance_id()] = AABB(lo, hi - lo)
	_falls_rocks_hint(ow, fld, out)
	return out


## The rocks in the falls' pool (VoxelOverworld._build_falls_rocks: one MultiMesh, filled an instance at a time, so a
## headless server keeps no box): the same transforms from the overworld's own table and field.
static func _falls_rocks_hint(ow: Node, fld: Object, out: Dictionary) -> void:
	var mmi := ow.get_node_or_null("FallsRocks") as MultiMeshInstance3D
	if mmi == null or mmi.multimesh == null or mmi.multimesh.mesh == null or fld == null or ow.get_script() == null:
		return
	var table: Variant = (ow.get_script() as Script).get_script_constant_map().get("FALLS_ROCKS")
	if not (table is Array) or (table as Array).size() != mmi.multimesh.instance_count:
		return
	var mb := mmi.multimesh.mesh.get_aabb()
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for r: Array in (table as Array):
		var bed := float(fld.call(&"cell_h", int(floor((float(r[0]) + 256.0) * 4.0)), int(floor((float(r[1]) + 256.0) * 4.0)))) * 0.25
		var y := maxf(minf(bed, 8.0), float(fld.get(&"water_level")) - 0.9)
		var box := _xf_box(mb, Transform3D(Basis(Vector3.UP, float(r[3]) * PI * 0.5).scaled(Vector3.ONE * float(r[2])), Vector3(r[0], y - 0.15, r[1])), lo, hi)
		lo = box[0]
		hi = box[1]
	out[mmi.multimesh.get_instance_id()] = AABB(lo, hi - lo)


## The shadow-only tree set (one MultiMesh per species, refilled with the trees near the cameras): positions of
## every tree by species, so a view can fill it as VoxelOverworld._refresh_tree_shadows would.
func _collect_tree_shadow(ow: Node) -> void:
	var th: Dictionary = ow.get(&"_tree_hash")
	var ts: Dictionary = ow.get(&"_tree_shadow")
	for sp: String in ts:
		var smi: MultiMeshInstance3D = ts[sp]
		if smi == null or smi.multimesh == null or smi.multimesh.mesh == null:
			continue
		var pos := PackedVector3Array()
		var cells: Dictionary = th.get(sp, {})
		for ck: Vector2i in cells:
			for tx: Transform3D in (cells[ck] as Array):
				pos.append(tx.origin)
		var mb := smi.multimesh.mesh.get_aabb()
		# Trees are scaled (Bank.TREE_SCALE) in their transforms: take the scale of the first one.
		var sc := 1.0
		for ck2: Vector2i in cells:
			sc = ((cells[ck2] as Array)[0] as Transform3D).basis.get_scale().x
			break
		var grid := {}                # 32 m cell -> PackedVector3Array, as the game's own hash
		for p in pos:
			var ck3 := Vector2i(int(floor(p.x / 32.0)), int(floor(p.z / 32.0)))
			if not grid.has(ck3):
				grid[ck3] = PackedVector3Array()
			var arr: PackedVector3Array = grid[ck3]
			arr.append(p)
			grid[ck3] = arr
		tree_shadow[sp] = {"grid": grid, "lo": mb.position * sc, "hi": mb.end * sc, "draws": smi.multimesh.mesh.get_surface_count()}


# ------------------------------------------------------------------ counting

## Planes of a perspective frustum, inward normals: inside when n.dot(p) + d >= 0 for all. Also its 8 corners.
static func frustum(cam: Dictionary, near_override := -1.0, far_override := -1.0) -> Dictionary:
	var b: Basis = cam["basis"]
	var pos: Vector3 = cam["pos"]
	var fwd := -b.z.normalized()
	var right := b.x.normalized()
	var up := b.y.normalized()
	var ty := tan(deg_to_rad(float(cam["fov"])) * 0.5)
	var tx := ty * float(cam["aspect"])
	var zn := float(cam["near"]) if near_override < 0.0 else near_override
	var zf := float(cam["far"]) if far_override < 0.0 else far_override
	var ns: Array[Vector3] = [fwd, -fwd, (right + fwd * tx).normalized(), (-right + fwd * tx).normalized(), (up + fwd * ty).normalized(), (-up + fwd * ty).normalized()]
	var ds := PackedFloat32Array([-fwd.dot(pos + fwd * zn), fwd.dot(pos + fwd * zf), 0, 0, 0, 0])
	for k in range(2, 6):
		ds[k] = -ns[k].dot(pos)
	var pts := PackedVector3Array()
	for z: float in [zn, zf]:
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				pts.append(pos + fwd * z + right * (sx * z * tx) + up * (sy * z * ty))
	return {"n": ns, "d": ds, "pts": pts}


static func box_in(fr: Dictionary, lo: Vector3, hi: Vector3) -> bool:
	var ns: Array[Vector3] = fr["n"]
	var ds: PackedFloat32Array = fr["d"]
	for k in ns.size():
		var n := ns[k]
		var p := Vector3(hi.x if n.x >= 0.0 else lo.x, hi.y if n.y >= 0.0 else lo.y, hi.z if n.z >= 0.0 else lo.z)
		if n.dot(p) + ds[k] < 0.0:
			return false
	# The frustum's corners against the box's own axes (AABB.intersects_convex_shape does the same).
	var pts: PackedVector3Array = fr["pts"]
	for ax in 3:
		var all_lo := true
		var all_hi := true
		for p2 in pts:
			if p2[ax] >= lo[ax]:
				all_lo = false
			if p2[ax] <= hi[ax]:
				all_hi = false
		if all_lo or all_hi:
			return false
	return true


## Whether row i passes its visibility range for a camera at `cp` (state-free: margins widen fading ranges only), and
## its visibility parent's: drawn only while the parent is hidden for being nearer than its begin.
func _in_range(i: int, cp: Vector3) -> bool:
	var p := vparent[i] if i < vparent.size() else -1
	if p >= 0:
		var rp := vr[p]
		if not (rp.x > 0.0 and cp.distance_to(centre[p]) < rp.x):
			return false
	var r := vr[i]
	if r.x <= 0.0 and r.y <= 0.0:
		return true
	var dist := cp.distance_to(centre[i])
	var fade := (flags[i] & F_FADE) != 0
	var end_off := r.w if fade else 0.0
	var begin_off := -r.z if fade else 0.0
	if r.y > 0.0 and dist > r.y + end_off:
		return false
	if r.x > 0.0 and dist < r.x + begin_off:
		return false
	return true


## The draws of one view. `opts`:
##   hide_region (bool)   the pager hidden, as the PC's "without the page" column;
##   live_m (float)       > 0: pager blocks count as live within this distance of the camera (their proxies hidden)
##                        and as not live beyond it (their nodes hidden, proxies shown), whatever the tree holds now;
##   detail (bool)        also return rows: [[path, cat, draws, block, species]] of what was drawn;
##   shadows (bool)       also estimate the directional shadow passes (default true).
## Returns {total, opaque, by_cat {name: n}, by_block {name: n}, by_block_cat {block: {cat: n}}, by_species_far {sp: n},
##          merged (elements saved by instancing), sites {live, far, smoke}, shadow [per cascade], shadow_total, rows?}.
func count(cam: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var hide_region := bool(opts.get("hide_region", false))
	var live_m := float(opts.get("live_m", 0.0))
	var detail := bool(opts.get("detail", false))
	var cp: Vector3 = cam["pos"]
	# The far plane is a plane: its corners lie this far from the eye (a quick reject before the frustum test).
	var ty := tan(deg_to_rad(float(cam["fov"])) * 0.5)
	var far := float(cam["far"]) * sqrt(1.0 + ty * ty + ty * ty * float(cam["aspect"]) * float(cam["aspect"]))
	var mask := int(cam.get("cull_mask", 0xFFFFF))
	var fr := frustum(cam)
	var by_cat := PackedInt32Array()
	by_cat.resize(CATS.size())
	var by_block := {}
	var by_block_cat := {}
	var by_sp_far := {}
	var seen := {}
	var merged := 0
	var rows: Array = []
	var by_site := {"live": 0, "far": 0, "smoke": 0}
	var by_src := PackedInt32Array()
	by_src.resize(SOURCES.size())
	var by_src_cat := {}
	var live := _block_live(cp, live_m)
	var n := names.size()
	for i in n:
		var c := cat[i]
		var fl := flags[i]
		if c == CAT_SHADOW_ONLY or (fl & F_SHADOW_ONLY):
			continue
		if not _shown(i, fl, hide_region, live, live_m):
			continue
		if (layers[i] & mask) == 0:
			continue
		if cp.distance_to(centre[i]) - reach[i] > far:
			continue
		if not _in_range(i, cp):
			continue
		if not box_in(fr, box_lo[i], box_hi[i]):
			continue
		var d := 0
		var k0 := key_from[i]
		for e in draws[i]:
			var k := keys[k0 + e]
			if k >= 0 and not (fl & F_TRANSPARENT):
				if seen.has(k):
					merged += 1
					continue
				seen[k] = true
			d += 1
		by_cat[c] += d
		var si := source_index(c, fl, site[i])
		by_src[si] += d
		if d > 0:
			if not by_src_cat.has(SOURCES[si]):
				by_src_cat[SOURCES[si]] = {}
			by_src_cat[SOURCES[si]][CATS[c]] = int(by_src_cat[SOURCES[si]].get(CATS[c], 0)) + d
		if site[i] != SITE_NONE:
			by_site[SITE_KEYS[site[i]]] = int(by_site[SITE_KEYS[site[i]]]) + d
		var bi := block[i]
		if bi >= 0:
			var bn := blocks[bi]
			by_block[bn] = int(by_block.get(bn, 0)) + d
			if not by_block_cat.has(bn):
				by_block_cat[bn] = {}
			by_block_cat[bn][CATS[c]] = int(by_block_cat[bn].get(CATS[c], 0)) + d
			if c == 2:
				var spk := species_names[species[i]]
				by_sp_far[spk] = int(by_sp_far.get(spk, 0)) + d
		if detail:
			rows.append([String(paths[i]), CATS[c], d, blocks[bi] if bi >= 0 else "", species_names[species[i]] if species[i] >= 0 else ""])
	var total := 0
	var bc := {}
	for k2 in CATS.size():
		total += by_cat[k2]
		bc[CATS[k2]] = by_cat[k2]
	var bs := {}
	for k3 in SOURCES.size():
		bs[SOURCES[k3]] = by_src[k3]
	var out := {"total": total, "opaque": total, "by_cat": bc, "by_block": by_block, "by_block_cat": by_block_cat,
		"by_species_far": by_sp_far, "merged": merged, "sites": by_site, "by_source": bs,
		"by_source_cat": by_src_cat}
	if bool(opts.get("shadows", true)):
		var sh_src := {}
		var sh := shadow_draws(cam, opts, sh_src)
		out["shadow"] = sh
		out["shadow_by_source"] = sh_src
		var st := 0
		for v: int in sh:
			st += v
		out["shadow_total"] = st
	if detail:
		out["rows"] = rows
	return out


## Block index -> live, for `live_m` > 0 (else empty: the tree's own state is used).
func _block_live(cp: Vector3, live_m: float) -> PackedByteArray:
	var live := PackedByteArray()
	if live_m <= 0.0:
		return live
	live.resize(blocks.size())
	for b in blocks.size():
		var r := block_rects[b]
		var dx := maxf(maxf(r.position.x - cp.x, cp.x - r.end.x), 0.0)
		var dz := maxf(maxf(r.position.y - cp.z, cp.z - r.end.y), 0.0)
		live[b] = 1 if dx * dx + dz * dz < live_m * live_m else 0
	return live


func _shown(i: int, fl: int, hide_region: bool, live: PackedByteArray, live_m: float) -> bool:
	if hide_region and (fl & F_REGION):
		return false
	if live_m > 0.0 and block[i] >= 0:
		var is_live := live[block[i]] == 1
		return not is_live if (fl & F_PROXY) else is_live
	return shown[i] == 1


## Directional shadow draws per cascade for the view: casters (cast_shadow on, or the relief tiles and craft
## cells while a camera is within their reach, and the tree shadow set filled round the camera) whose box meets
## the cascade's light-space box, which reaches without limit towards the sun. Visibility ranges apply as in the
## colour pass. The tree shadow set belongs to the overworld, not the pager: hide_region leaves it as it is (as
## hiding the pager node does in the game). tighter_shadow_caster_culling is off in project.godot, so the engine culls no further.
## `by_source` (optional): filled with the draws of all cascades by SOURCES name (the overworld's tree shadow set,
## which holds the trees near the camera whoever planted them, counts as "valley" in Belorgard's square and as
## "region_flora" outside it).
func shadow_draws(cam: Dictionary, opts: Dictionary = {}, by_source: Variant = null) -> Array:
	if not has_sun:
		return []
	var hide_region := bool(opts.get("hide_region", false))
	var live_m := float(opts.get("live_m", 0.0))
	var cp: Vector3 = cam["pos"]
	var live := _block_live(cp, live_m)
	var zn := float(cam["near"])
	var max_d := minf(shadow_max_distance, float(cam["far"])) if shadow_max_distance > 0.0 else float(cam["far"])
	var dist := PackedFloat32Array([zn])
	for k in shadow_cascades:
		dist.append(zn + (shadow_splits[k] if k < shadow_cascades - 1 else 1.0) * (max_d - zn))
	dist[shadow_cascades] = max_d
	var xv := sun_basis.x
	var yv := sun_basis.y
	var zv := sun_basis.z
	# Casters for this view, once.
	var casters: Array = []          # [lo, hi, draws, keys from, flags]
	for i in names.size():
		var fl := flags[i]
		var sr := shadow_reach[i]
		var casts := (fl & F_CAST) != 0
		if sr > 0.0:
			var sb := shadow_box[i]
			var dx := maxf(absf(cp.x - sb.x) - sb.z, 0.0)
			var dz := maxf(absf(cp.z - sb.y) - sb.z, 0.0)
			casts = dx * dx + dz * dz < sr * sr
		if not casts or cat[i] == CAT_SHADOW_ONLY or (fl & F_TRANSPARENT):
			continue
		if not _shown(i, fl, hide_region, live, live_m) or not _in_range(i, cp):
			continue
		casters.append([box_lo[i], box_hi[i], draws[i], key_from[i], source_index(cat[i], fl, site[i])])
	for sp: String in tree_shadow:
		var ts: Dictionary = tree_shadow[sp]
		var lo := cp
		var hi := cp
		var m := 0
		var grid: Dictionary = ts["grid"]
		var c0 := Vector2i(int(floor((cp.x - TREE_SHADOW_REACH) / 32.0)), int(floor((cp.z - TREE_SHADOW_REACH) / 32.0)))
		var c1 := Vector2i(int(floor((cp.x + TREE_SHADOW_REACH) / 32.0)), int(floor((cp.z + TREE_SHADOW_REACH) / 32.0)))
		for cj in range(c0.y, c1.y + 1):
			for ci in range(c0.x, c1.x + 1):
				var cell: Variant = grid.get(Vector2i(ci, cj))
				if cell == null:
					continue
				for p: Vector3 in (cell as PackedVector3Array):
					if m >= TREE_SHADOW_CAP or Vector2(p.x - cp.x, p.z - cp.z).length() > TREE_SHADOW_REACH:
						continue
					if live_m > 0.0 and (absf(p.x) > 256.0 or absf(p.z) > 256.0) and not _point_live(p, cp, live_m):
						continue
					lo = lo.min(p + (ts["lo"] as Vector3))
					hi = hi.max(p + (ts["hi"] as Vector3))
					m += 1
		if m > 0:
			casters.append([lo, hi, int(ts["draws"]), -1, 0 if maxf(absf(cp.x), absf(cp.z)) < 256.0 else 3])
	var out: Array = []
	for k2 in shadow_cascades:
		var sub := frustum(cam, dist[k2], dist[k2 + 1])
		var pts: PackedVector3Array = sub["pts"]
		var xmn := INF; var xmx := -INF; var ymn := INF; var ymx := -INF; var zmn := INF
		for p2 in pts:
			xmn = minf(xmn, xv.dot(p2)); xmx = maxf(xmx, xv.dot(p2))
			ymn = minf(ymn, yv.dot(p2)); ymx = maxf(ymx, yv.dot(p2))
			zmn = minf(zmn, zv.dot(p2))
		var seen := {}
		var nd := 0
		for c: Array in casters:
			var lo2: Vector3 = c[0]
			var hi2: Vector3 = c[1]
			if not _box_in_slab(lo2, hi2, xv, xmn, xmx) or not _box_in_slab(lo2, hi2, yv, ymn, ymx) or not _box_in_slab(lo2, hi2, zv, zmn, INF):
				continue
			var k0: int = c[3]
			for e in int(c[2]):
				var key := keys[k0 + e] if k0 >= 0 else -1
				if key >= 0:
					if seen.has(key):
						continue
					seen[key] = true
				nd += 1
				if by_source != null:
					var sk: String = SOURCES[int(c[4])]
					by_source[sk] = int((by_source as Dictionary).get(sk, 0)) + 1
		out.append(nd)
	return out


## Whether the pager block under world point `p` counts as live for a camera at `cp` (live_m rule).
func _point_live(p: Vector3, cp: Vector3, live_m: float) -> bool:
	var bx := floorf((p.x + 256.0) / 128.0) * 128.0 - 256.0
	var bz := floorf((p.z + 256.0) / 128.0) * 128.0 - 256.0
	var dx := maxf(maxf(bx - cp.x, cp.x - bx - 128.0), 0.0)
	var dz := maxf(maxf(bz - cp.z, cp.z - bz - 128.0), 0.0)
	return dx * dx + dz * dz < live_m * live_m


## Whether the box's extent along `axis` meets [a, b].
static func _box_in_slab(lo: Vector3, hi: Vector3, axis: Vector3, a: float, b: float) -> bool:
	var c := (lo + hi) * 0.5
	var e := (hi - lo) * 0.5
	var m := axis.dot(c)
	var r := absf(axis.x) * e.x + absf(axis.y) * e.y + absf(axis.z) * e.z
	return m + r >= a and m - r <= b
