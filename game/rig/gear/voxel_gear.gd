class_name VoxelGear
extends RefCounted
## Voxel weapons, shields and arrows built from data/combat/voxel_gear_volumes.json (generated from the
## hand-drawn grids in data/combat/voxel_gear_grids.json by tools/gear_grids/gear_grids.py; VOXEL_GEAR_SPEC 4).
##
## Every item is ONE mesh with ONE material (RigBake / rig_voxel.gdshader): the same 1/16 m voxels, palette
## shading and shader as the body that holds it, 1/32 m trim (bowstring, dagger point) merged into the same
## surface, glow voxels flagged in the vertex data. Meshes are cached per (item, tier, frame, heraldry).
##
## A built item is a Node3D with:
##   - "Mesh" (MeshInstance3D), markers "Base" / "Tip" (the hitting segment), "BaseSocket" / "TipSocket"
##     (aliases), "GripL" on two-handed items, "ShieldCenter" on shields, "StringNock" on the bow;
##   - meta gear_voxel = true, archetype / shield_kind, material_tier, family, hands, triangle_count,
##     surface_count, and gear_mount: the rig socket that carries it (VoxelRig.hold reads it):
##       weapon_r  the right fist (every weapon but the bow)
##       weapon_l  the left fist (the bow; the buckler)
##       shield_l  the left forearm (heater, kite)
## Weapon frame: origin = the centre of the gripping fist, +z along the weapon, -y the striking edge.
## Shield frame once mounted: face normal = the arm bone's +x (away from the body), shield "up" = the bone's
## +z (the thumb side), so a forearm held level carries the shield upright.

const S := 1.0 / 16.0
const DATA_FILE := "combat/voxel_gear_volumes.json"
const DEFAULT_TIER := "steel"
const SURFACES := {"MATTE": 0, "LEAF": 1, "STONE": 2, "WOOD": 3, "METAL": 4, "GLASS": 5, "SOIL": 6, "CLOTH": 7, "SKIN": 8}
## Shield (x across, y up, z front) -> arm bone (y, z, x): see the header.
const SHIELD_BASIS := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
## The bow is gripped on the inner side of the fist so the string runs beside the forearm, not through it.
const BOW_OFFSET := Vector3(-1.5, 0.0, 0.0)
## Heraldry: field / charge tincture pairs (sRGB hex), picked by seed. Two tinctures, readable at 30 m.
const HERALDRY := [
	["#8a2a22", "#d8b048"], ["#24407a", "#d8d4c4"], ["#2f5a34", "#d8b048"], ["#1c1c22", "#b8bcc0"],
	["#6a2a5a", "#d8d4c4"], ["#c8a040", "#8a2a22"], ["#d8d4c4", "#24407a"], ["#7a4a1e", "#d8d4c4"],
]

static var _data := {}
static var _mesh_cache := {}


## Interactive bow: three authored frames (rest, half, full) swapped by draw amount; the nock marker and
## the nocked arrow slide between them.
class BowRig extends Node3D:
	var draw_amount := 0.0
	var mesh_inst: MeshInstance3D
	var nock: Marker3D
	var arrow_node: Node3D
	var frames: Array = []          # [{mesh, nock: Vector3}] rest, half, full
	var _frame := -1

	func set_draw_amount(t: float) -> void:
		draw_amount = clampf(t, 0.0, 1.0)
		if frames.is_empty():
			return
		var f := 0 if draw_amount < 0.25 else (1 if draw_amount < 0.75 else 2)
		f = mini(f, frames.size() - 1)
		if f != _frame:
			_frame = f
			mesh_inst.mesh = frames[f].mesh
		# The hand follows the string smoothly even though the limbs step between frames.
		var k := draw_amount * float(frames.size() - 1)
		var i := mini(int(floor(k)), frames.size() - 2) if frames.size() > 1 else 0
		var a: Vector3 = frames[i].nock
		var b: Vector3 = frames[mini(i + 1, frames.size() - 1)].nock
		nock.position = a.lerp(b, k - float(i))
		if arrow_node != null:
			arrow_node.visible = draw_amount > 0.02
			arrow_node.position = nock.position


## Interactive staff: the crystal's glow voxels brighten with charge (an instance parameter on the shared
## material, so it stays one draw).
class StaffRig extends Node3D:
	var charge_amount := 0.0
	var mesh_inst: MeshInstance3D

	func set_charge_amount(t: float) -> void:
		charge_amount = clampf(t, 0.0, 1.0)
		if mesh_inst != null:
			mesh_inst.set_instance_shader_parameter(&"glow_boost", lerpf(1.0, 3.2, charge_amount))


static func data() -> Dictionary:
	if _data.is_empty():
		var path := CombatData.data_dir().path_join(DATA_FILE)
		var txt := FileAccess.get_file_as_string(path)
		var parsed = JSON.parse_string(txt)
		if parsed is Dictionary:
			_data = parsed
		else:
			push_error("VoxelGear: cannot read %s" % path)
			_data = {"items": {}}
	return _data


static func item(name: String) -> Dictionary:
	return (data().get("items", {}) as Dictionary).get(name, {})


static func has_item(name: String) -> bool:
	return (data().get("items", {}) as Dictionary).has(name)


static func clear_cache() -> void:
	_mesh_cache.clear()
	_data = {}


# ---------- builders ----------

static func build_weapon(arch: String, tier: String = DEFAULT_TIER) -> Node3D:
	var it := item(arch)
	if it.is_empty():
		push_error("VoxelGear: no weapon %s" % arch)
		it = item("arming_sword")
		arch = "arming_sword"
	var is_bow := String(it.get("kind", "weapon")) == "bow"
	var root: Node3D
	if is_bow:
		root = BowRig.new()
	elif arch == "spell_staff":
		root = StaffRig.new()
	else:
		root = Node3D.new()
	root.name = "Weapon_" + arch
	var mk: Dictionary = it.get("markers", {})
	var pivot := _weapon_pivot(it)
	var grip_l: Array = mk.get("GripL", [])
	if not grip_l.is_empty() and float(grip_l[1]) < pivot.z:
		# The right hand is always the REAR hand, the left the forward one (GripL ahead of the pivot): with
		# arms this short only that grip lets both fists reach in every guard (VOXEL_GEAR_SPEC 5.7, PR5). A
		# grid drawn the other way round (the longsword's pommel-side GripL) is held swapped.
		var z0 := pivot.z
		pivot.z = float(grip_l[1])
		grip_l = [grip_l[0], z0]
	var shift := BOW_OFFSET if is_bow else Vector3.ZERO
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _mesh(arch, tier, "", it, pivot - shift)
	root.add_child(mi)
	var base := _weapon_marker(mk.get("Base", mk.get("pivot", [0, 0])), pivot) + shift * S
	var tip := _weapon_marker(mk.get("Tip", mk.get("pivot", [0, 0])), pivot) + shift * S
	if is_bow:
		# A bow has no blade; its "segment" is the stave, for trails and tools that expect the markers.
		base = Vector3(0, 0, -0.3) + shift * S
		tip = Vector3(0, 0, 0.3) + shift * S
	for pair: Array in [["BaseSocket", base], ["TipSocket", tip], ["Base", base], ["Tip", tip]]:
		_marker(root, pair[0], pair[1])
	if not grip_l.is_empty():
		var gl := _marker(root, "GripL", _weapon_marker(grip_l, pivot))
		root.set_meta(&"grip_l_z", gl.position.z)
	if is_bow:
		var bow := root as BowRig
		bow.mesh_inst = mi
		bow.nock = _marker(root, "StringNock", _weapon_marker(mk.get("StringNock", [5, 9.0]), pivot) + shift * S)
		bow.frames = [{mesh = mi.mesh, nock = bow.nock.position}]
		var fr: Dictionary = it.get("frames", {})
		for fname: String in ["half", "full"]:
			if fr.has(fname):
				var f: Dictionary = fr[fname]
				var fm: Dictionary = f.get("markers", mk)
				bow.frames.append({mesh = _mesh(arch, tier, fname, _frame_item(it, f), pivot - shift),
					nock = _weapon_marker(fm.get("StringNock", mk.get("StringNock", [5, 9.0])), pivot) + shift * S})
		if has_item("arrow"):
			var arrow := build_arrow(tier)
			arrow.name = "NockedArrow"
			# The arrow flies along the archer's aim: from the string (bow +y) out past the grip (bow -y).
			arrow.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
			arrow.visible = false
			root.add_child(arrow)
			bow.arrow_node = arrow
		bow.set_draw_amount(0.0)
	elif root is StaffRig:
		(root as StaffRig).mesh_inst = mi
	root.set_meta(&"gear_voxel", true)
	if arch == "spell_staff":
		# A walking staff may be held this many voxels above its grip (VoxelRig gear_ik.z), butt on the ground.
		root.set_meta(&"grip_slide_vox", 2.5)
	root.set_meta(&"gear_mount", StringName(String(it.get("socket", "weapon_r"))))
	root.set_meta(&"archetype", arch)
	root.set_meta(&"material_tier", tier)
	root.set_meta(&"family", WeaponMeshFactory.ARCHETYPE_FAMILY.get(arch, &"blade"))
	root.set_meta(&"hands", int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1)))
	root.set_meta(&"triangle_count", RigBake.triangle_count(mi.mesh))
	root.set_meta(&"surface_count", 1)
	return root


static func build_shield(kind: String, tier: String = DEFAULT_TIER, heraldry_seed := 0) -> Node3D:
	var it := item(kind)
	if it.is_empty():
		push_error("VoxelGear: no shield %s" % kind)
		kind = "heater_shield"
		it = item(kind)
	var root := Node3D.new()
	root.name = "Shield_" + kind
	var mk: Dictionary = it.get("markers", {})
	var mount := StringName(String(it.get("socket", "shield_l")))
	# Origin: the strap point on the back for strapped shields, the grip bar for the buckler.
	var o: Array = mk.get("pivot", mk.get("StrapCenter", mk.get("ShieldCenter", [0, 0])))
	var origin := Vector3(float(o[0]) + 0.5, float(o[1]) + 0.5, 0.0)
	if mk.has("pivot") and (mk.pivot as Array).size() > 2:
		origin.z = float(mk.pivot[2]) + 1.5          # depth d -> volume layer d + 1, its centre
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _mesh(kind, tier, "h%d" % heraldry_seed if heraldry_seed != 0 else "", it, origin, heraldry_seed)
	mi.basis = SHIELD_BASIS
	root.add_child(mi)
	var c: Array = mk.get("ShieldCenter", o)
	var sz: Array = it.get("size", [1, 1, 1])
	var centre := SHIELD_BASIS * (Vector3(float(c[0]) + 0.5, float(c[1]), float(sz[2])) - origin) * S
	var half_h := SHIELD_BASIS * Vector3(0, float(sz[1]) * 0.5, 0) * S
	for pair: Array in [["BaseSocket", centre - half_h], ["TipSocket", centre + half_h], ["Base", centre - half_h], ["Tip", centre + half_h],
			["ShieldCenter", centre]]:
		_marker(root, pair[0], pair[1])
	root.set_meta(&"gear_voxel", true)
	root.set_meta(&"gear_mount", mount)
	root.set_meta(&"shield_kind", kind)
	root.set_meta(&"material_tier", tier)
	root.set_meta(&"family", &"shield")
	root.set_meta(&"hands", 1)
	root.set_meta(&"triangle_count", RigBake.triangle_count(mi.mesh))
	root.set_meta(&"surface_count", 1)
	return root


## A loose arrow: origin at the nock, flying along +z.
static func build_arrow(tier: String = DEFAULT_TIER) -> Node3D:
	var root := Node3D.new()
	root.name = "Arrow"
	var it := item("arrow")
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	if not it.is_empty():
		mi.mesh = _mesh("arrow", tier, "", it, _weapon_pivot(it))
	root.add_child(mi)
	root.set_meta(&"gear_voxel", true)
	return root


# ---------- internals ----------

static func _marker(root: Node3D, mname: String, pos: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.name = mname
	m.position = pos
	root.add_child(m)
	return m


## Volume coordinates of the grip centre. Marker = [y column, z along]: the column's centre is y + 0.5.
static func _weapon_pivot(it: Dictionary) -> Vector3:
	var sz: Array = it.get("size", [1, 1, 1])
	var p: Array = (it.get("markers", {}) as Dictionary).get("pivot", [0, 0])
	return Vector3(float(sz[0]) * 0.5, float(p[0]) + 0.5, float(p[1]))


static func _weapon_marker(m: Array, pivot: Vector3) -> Vector3:
	return Vector3(0.0, float(m[0]) + 0.5 - pivot.y, float(m[1]) - pivot.z) * S


static func _frame_item(it: Dictionary, frame: Dictionary) -> Dictionary:
	var f := it.duplicate()
	f["voxels"] = frame.get("voxels", [])
	f["trim"] = frame.get("trim", [])
	if frame.has("size"):
		f["size"] = frame.size
	return f


static func _mesh(name: String, tier: String, variant: String, it: Dictionary, origin: Vector3, heraldry_seed := 0) -> ArrayMesh:
	var key := "%s|%s|%s" % [name, tier, variant]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mats: Array = it.get("materials", [])
	var colors: Array[Color] = []
	var glows: Array[bool] = []
	var surfs: Array[int] = []
	var her: Array = HERALDRY[posmod(heraldry_seed, HERALDRY.size())] if heraldry_seed != 0 else []
	for m: Dictionary in mats:
		var hex := String((m.get("colors", {}) as Dictionary).get(tier, (m.get("colors", {}) as Dictionary).get(DEFAULT_TIER, "")))
		var role := String(m.get("role", ""))
		if not her.is_empty() and (role == "field" or role == "charge"):
			hex = String(her[0] if role == "field" else her[1])
		colors.append(Color.html(hex).srgb_to_linear() if Color.html_is_valid(hex) else Color(0.5, 0.5, 0.5))
		glows.append(bool(m.get("glow", false)))
		surfs.append(int(SURFACES.get(String(m.get("surface", "MATTE")), 0)))
	var parts := []
	var sz: Array = it.get("size", [1, 1, 1])
	var size := Vector3i(int(sz[0]), int(sz[1]), int(sz[2]))
	var full: ArrayMesh = _volume_mesh(it.get("voxels", []), size, colors, glows, surfs, S, origin)
	if full != null:
		parts.append({mesh = full})
	var trim: Array = it.get("trim", [])
	if not trim.is_empty():
		# Half-voxel cells sit with their low corner on a voxel's centre line; the file's offset centres them.
		var to: Array = data().get("trim_offset_vox", [0, 0, 0])
		var toff := Vector3(float(to[0]), float(to[1]), float(to[2]))
		var tm := _volume_mesh(trim, size * 2, colors, glows, surfs, S * 0.5, (origin - toff) * 2.0)
		if tm != null:
			parts.append({mesh = tm})
	var mesh := RigBake.merge(parts)
	_mesh_cache[key] = mesh
	return mesh


## One VoxelVolume meshed at `scale`, origin (volume coords) moved to the mesh origin. Cells are padded by one
## empty layer below (the mesher drops faces whose neighbour is under y = 0) and one on every other side is
## not needed (faces at the volume's edge are kept).
static func _volume_mesh(cells: Array, size: Vector3i, colors: Array[Color], glows: Array[bool], surfs: Array[int], scale: float, origin: Vector3) -> ArrayMesh:
	if cells.is_empty():
		return null
	var v := VoxelVolume.new()
	v.create(size + Vector3i(0, 1, 0))
	for i in colors.size():
		v.set_palette_entry(i + 1, colors[i], 0.0, glows[i])
		v.set_palette_surface(i + 1, surfs[i])
	for c: Array in cells:
		var x := int(c[0])
		var y := int(c[1])
		var z := int(c[2])
		if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
			continue
		v.set_voxel(x, y + 1, z, int(c[3]) + 1)
	return v.build_mesh(Vector2i.ZERO, Vector2i(size.x, size.z), scale, -origin - Vector3(0, 1, 0))
