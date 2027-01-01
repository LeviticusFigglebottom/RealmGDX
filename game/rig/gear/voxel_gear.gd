class_name VoxelGear
extends RefCounted
## Voxel weapons, shields and arrows built from data/combat/voxel_gear_volumes.json, which
## tools/gear_grids/gear_grids.py cuts from the parametric forms in data/combat/voxel_gear_forms.json
## (VOXEL_GEAR_SPEC 4). Detail follows importance (STYLE_RULES 1): held weapons are cut at 1/96 m and shields at
## 1/64 m, finer than the 1/16 m world they are carried through.
##
## Every item is ONE mesh with ONE material (RigBake / rig_voxel.gdshader). The exporter has already merged the
## voxel faces and baked the crease shading, so building an item is reading its quads into arrays; meshes are
## cached per (item, tier, frame, heraldry).
##
## A built item is a Node3D with:
##   - "Mesh" (MeshInstance3D), markers "Base" / "Tip" (the hitting segment), "BaseSocket" / "TipSocket"
##     (aliases), "GripL" on two-handed items, "ShieldCenter" on shields, "StringNock" on the bow;
##   - meta gear_voxel = true, archetype / shield_kind, material_tier, family, hands, triangle_count,
##     surface_count, and gear_mount: the rig socket that carries it (VoxelRig.hold reads it):
##       weapon_r  the right fist (every weapon but the bow)
##       weapon_l  the left fist (the bow; the buckler)
##       shield_l  the left forearm (heater, kite)
##
## ITEM SPACE, the one convention for everything a hand holds (docs/prod/weapons/README.md has the picture):
##   origin  the centre of the grip (a strapped shield: the strap point on its back)
##   +Y      from pommel to tip; a shield's top edge; a bow's upper limb; a staff's head
##   +Z      where it strikes: the leading edge; a shield's outward face; the way a bow shoots (arrows fly +Z)
##   +X      = Y x Z, the thickness (the flat of the blade)
## SOCKET FRAMES, one per hand, set on the rig's socket nodes (VoxelRig, ViewModel), so an item is added with no
## rotation of its own and no pose or scene turns it:
##   GRIP_FRAME     weapon_r and weapon_l, in the hand bone's axes: item +Y to the thumb side (bone +z), item +Z out
##                  over the knuckles (bone -y, the forearm's own direction), so the edge leads and a buckler faces
##                  what the fist punches at
##   FOREARM_FRAME  shield_l, in the forearm bone's axes: item +Y to the thumb side (bone +z), the face out from the
##                  arm's outer side (bone +x)
## The forms (voxel_gear_forms.json) are drawn lying down, z along the weapon and -y the edge; FORM_TO_ITEM stands
## them up, here and nowhere else. Shield forms are drawn in item space already.

const S := 1.0 / 16.0
const DATA_FILE := "combat/voxel_gear_volumes.json"
const DEFAULT_TIER := "steel"
const SURFACES := {"MATTE": 0, "LEAF": 1, "STONE": 2, "WOOD": 3, "METAL": 4, "GLASS": 5, "SOIL": 6, "CLOTH": 7, "SKIN": 8}
const FORM_TO_ITEM := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## A handle lies slanted across the palm (HandMesh): GRIP_FRAME turned by this about the bone's x, blade end away from
## the forearm. RigPoseKit and ViewModel turn the hand back by it, so a pose still says where the weapon points.
const GRIP_SLANT := 0.26
const GRIP_FRAME := Basis(Vector3(1, 0, 0), Vector3(0, -0.25708055, 0.96638998), Vector3(0, -0.96638998, -0.25708055))
## The thrust grip (lead's ruling 12-17): for a thrust the handle lies this much further across the palm (radians, the
## same way as GRIP_SLANT), so a straight-arm thrust can bring blade and forearm 150 to 170 degrees apart with the wrist
## inside its limits. The fist's place and the weapon's line do not change: the hand turns, the weapon does not.
## `thrust` 0..1 is RigAnimator.thrust_grip; the socket takes grip_frame(), the pose takes unslant() in place of
## RigPoseKit.UNSLANT, and the hand shows HandMesh's *_thrust shape past one half.
const THRUST_SLANT := 0.36
## How far to roll a weapon about its haft (degrees, about item +Y) when it is carried and not striking, so the head
## shows its face and reads as what it is (lead, 12-17: the great Dane axe at rest was edge on and read as a spear).
## Measured on the current carry (rig/tests/tools/probe_rest_roll.gd, re-run 12-18 on combat-anim's shoulder carry):
## `relaxed`, haft on the right shoulder and head behind it, stands the edge up, away from the neck, so the face shows
## from either side (-90 had laid the face to the sky); `ready`, the level hold, turns it down, so the face looks at
## the chase camera. The carry pose (combat-anim) applies it and lets it go before a cut's live frames.
## On every built weapon as meta `rest_roll` {relaxed, ready}.
const REST_ROLL := {"great_dane_axe": {relaxed = -7.0, ready = 90.0}}


static func grip_frame(thrust := 0.0) -> Basis:
	return GRIP_FRAME if thrust <= 0.0 else Basis(Vector3.RIGHT, THRUST_SLANT * clampf(thrust, 0.0, 1.0)) * GRIP_FRAME


static func unslant(thrust := 0.0) -> Basis:
	return RigPoseKit.UNSLANT if thrust <= 0.0 else RigPoseKit.UNSLANT * Basis(Vector3.RIGHT, -THRUST_SLANT * clampf(thrust, 0.0, 1.0))


const FOREARM_FRAME := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0))
## Crease shading by how many of a corner's three neighbours are solid (3 = open). Softer than the world's
## 0.5 / 0.68 / 0.84: at a centimetre a voxel the world's values draw a black line round every ring and rivet.
const AO_LEVEL: Array[float] = [0.62, 0.76, 0.88, 1.0]
## Per exported face (+x -x +y -y +z -z): normal, and whether base -> +u -> +u+v -> +v runs clockwise seen from
## outside (Godot's front) or has to be turned round.
const FACE_N: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
const FACE_CW: Array[bool] = [false, true, true, false, false, true]
const FACE_U: Array[Vector3] = [Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0)]
const FACE_V: Array[Vector3] = [Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 0)]
## Heraldry: field / charge tincture pairs (sRGB hex), picked by seed. Two tinctures, readable at 30 m.
const HERALDRY := [
	["#8a2a22", "#d8b048"], ["#24407a", "#d8d4c4"], ["#2f5a34", "#d8b048"], ["#1c1c22", "#b8bcc0"],
	["#6a2a5a", "#d8d4c4"], ["#c8a040", "#8a2a22"], ["#d8d4c4", "#24407a"], ["#7a4a1e", "#d8d4c4"],
]

## Another export to read instead of the shipped one ("" = the shipped one): the voxel-size comparison of
## tools/visual_audit/weapon_frames.gd, or a data pack's.
static var data_path := ""
static var _data := {}
static var _data_lock := Mutex.new()      # a figure's worker reads the gear too
static var _mesh_cache := {}


## Interactive bow: the limbs bend through the exported draw steps (rest to full; a step's mesh is built the
## first time it is shown), while the nock marker and the nocked arrow slide smoothly between them.
class BowRig extends Node3D:
	const ARROW_SIDE := 0.0205      # from the riser's middle to the shaft
	var draw_amount := 0.0
	var empty := false              # first person: the arrow has gone, only the string moves
	var laid := 0.0                 # first person: an arrow lies ready on the undrawn bow (0 none .. 1 on the string)
	var mesh_inst: MeshInstance3D
	var nock: Marker3D
	var arrow_node: Node3D
	var frames: Array = []          # [{mesh: ArrayMesh or null, nock: Vector3}] rest .. full
	var tier := DEFAULT_TIER
	var _frame := -1

	func set_draw_amount(t: float) -> void:
		draw_amount = clampf(t, 0.0, 1.0)
		if frames.is_empty():
			return
		var k := draw_amount * float(frames.size() - 1)
		var f := roundi(k)
		if f != _frame:
			_frame = f
			if frames[f].mesh == null:
				frames[f].mesh = VoxelGear._mesh("recurve_bow", tier, f)
			mesh_inst.mesh = frames[f].mesh
		# The hand follows the string smoothly even though the limbs step between frames.
		var i := mini(int(floor(k)), maxi(frames.size() - 2, 0))
		var a: Vector3 = frames[i].nock
		var b: Vector3 = frames[mini(i + 1, frames.size() - 1)].nock
		nock.position = a.lerp(b, k - float(i))
		if arrow_node != null:
			var on := 1.0 if draw_amount > 0.02 and not empty else laid
			arrow_node.visible = on > 0.02
			# It lies against the bow's left side, on top of the hand, and slides on from behind.
			var along := (Vector3(ARROW_SIDE, nock.position.y, 0.0) - nock.position).normalized()
			arrow_node.basis = Basis(Vector3.UP.cross(along).normalized(), Vector3.UP, along)
			arrow_node.position = nock.position - along * 0.6 * (1.0 - on)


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
	_data_lock.lock()
	var d := _data_locked()
	_data_lock.unlock()
	return d


static func _data_locked() -> Dictionary:
	if _data.is_empty():
		var path := data_path if data_path != "" else CombatData.data_dir().path_join(DATA_FILE)
		# Data packs (lane c-packs): "" unless a pack or theme layer touches this file under the data root.
		var layered := DataPacks.overlaid_rel(path)
		var txt := FileAccess.get_file_as_string(path) if layered == "" else ""
		var parsed = JSON.parse_string(txt) if layered == "" else DataPacks.load_json(layered)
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
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _mesh(arch, tier)
	mi.transform = Transform3D(FORM_TO_ITEM, Vector3.ZERO)
	root.add_child(mi)
	# A bow has no blade; its "segment" is the stave, for trails and tools that expect the markers.
	var base := _stand(mk.get("Base", [0, 0, -0.3]))
	var tip := _stand(mk.get("Tip", [0, 0, 0.3]))
	for pair: Array in [["BaseSocket", base], ["TipSocket", tip], ["Base", base], ["Tip", tip]]:
		_marker(root, pair[0], pair[1])
	if mk.has("GripL"):
		# The right hand is always the REAR hand, the left the forward one: with arms this short only that grip
		# lets both fists reach in every guard (VOXEL_GEAR_SPEC 5.7, PR5).
		var gl := _marker(root, "GripL", _stand(mk["GripL"]))
		root.set_meta(&"grip_l_y", gl.position.y)
	if mk.has("Fore"):
		_marker(root, "Fore", _stand(mk["Fore"]))       # where the other hand bears a crossbow
	if is_bow:
		var bow := root as BowRig
		bow.tier = tier
		bow.mesh_inst = mi
		var nocks: Array = it.get("nocks", [])
		for k in nocks.size():
			bow.frames.append({mesh = mi.mesh if k == 0 else null, nock = _stand(nocks[k])})
		bow.nock = _marker(root, "StringNock", bow.frames[0].nock if not bow.frames.is_empty() else Vector3.ZERO)
		if has_item("arrow"):
			var arrow := build_arrow(tier)
			arrow.name = "NockedArrow"
			arrow.visible = false
			root.add_child(arrow)
			bow.arrow_node = arrow
		bow.set_draw_amount(0.0)
	elif root is StaffRig:
		(root as StaffRig).mesh_inst = mi
	root.set_meta(&"gear_voxel", true)
	if arch in ["spell_staff", "ash_spear", "halberd", "great_dane_axe", "lucerne_warhammer"]:
		# A walking staff (and a polearm carried at rest, combat-anim 12-17) is held as far above its grip as puts its butt on the ground (VoxelRig gear_ik.z).
		root.set_meta(&"butt_m", -mi.mesh.get_aabb().position.z if mi.mesh != null else 0.0)
	root.set_meta(&"gear_mount", StringName(String(it.get("socket", "weapon_r"))))
	root.set_meta(&"archetype", arch)
	if REST_ROLL.has(arch):
		root.set_meta(&"rest_roll", (REST_ROLL[arch] as Dictionary).duplicate())
	root.set_meta(&"material_tier", tier)
	root.set_meta(&"family", WeaponMeshFactory.ARCHETYPE_FAMILY.get(arch, &"blade"))
	root.set_meta(&"hands", int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1)))
	root.set_meta(&"triangle_count", int(mi.mesh.get_meta(&"triangles", 0)) if mi.mesh != null else 0)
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
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _mesh(kind, tier, 0, heraldry_seed)
	root.add_child(mi)
	# Origin: the strap point on the back for strapped shields, the grip bar for the buckler.
	var box := mi.mesh.get_aabb() if mi.mesh != null else AABB()
	var c := _v3((it.get("markers", {}) as Dictionary).get("ShieldCenter", [0, 0, 0]))
	var half_h := Vector3(0, box.size.y * 0.5, 0)
	for pair: Array in [["BaseSocket", c - half_h], ["TipSocket", c + half_h], ["Base", c - half_h], ["Tip", c + half_h], ["ShieldCenter", c]]:
		_marker(root, pair[0], pair[1])
	root.set_meta(&"gear_voxel", true)
	root.set_meta(&"gear_mount", StringName(String(it.get("socket", "shield_l"))))
	root.set_meta(&"shield_kind", kind)
	root.set_meta(&"material_tier", tier)
	root.set_meta(&"family", &"shield")
	root.set_meta(&"hands", 1)
	root.set_meta(&"triangle_count", int(mi.mesh.get_meta(&"triangles", 0)) if mi.mesh != null else 0)
	root.set_meta(&"surface_count", 1)
	return root


## A loose arrow: origin at the nock, flying along +Z (the way a bow shoots).
static func build_arrow(tier: String = DEFAULT_TIER) -> Node3D:
	var root := Node3D.new()
	root.name = "Arrow"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _mesh("arrow", tier)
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


## The archer's quiver, for the rig's hips (VoxelRig.hold hangs it there with a bow). Origin: its mouth, +Y up.
static func build_quiver(tier: String = DEFAULT_TIER) -> Node3D:
	var root := Node3D.new()
	root.name = "Quiver"
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _mesh("quiver", tier)
	mi.basis = FORM_TO_ITEM
	root.add_child(mi)
	root.set_meta(&"gear_voxel", true)
	return root


## Gear on show (racks, stalls, a wall): `entries` are [item name, tier, Transform3D]; all of it comes back as
## one mesh with the shared material, one draw call. Every transform takes item space (the header): +Y the tip, +Z the edge.
static func display_mesh(entries: Array) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for e: Array in entries:
		var m := _mesh(String(e[0]), String(e[1]))
		if m == null:
			continue
		var xf: Transform3D = e[2]
		if String(item(String(e[0])).get("kind", "weapon")) != "shield":
			xf = xf * Transform3D(FORM_TO_ITEM, Vector3.ZERO)
		var a := m.surface_get_arrays(0)
		var first := verts.size()
		verts.append_array(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		for n: Vector3 in a[Mesh.ARRAY_NORMAL] as PackedVector3Array:
			normals.append((xf.basis * n).normalized())
		colors.append_array(a[Mesh.ARRAY_COLOR] as PackedColorArray)
		uvs.append_array(a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
		for i: int in a[Mesh.ARRAY_INDEX] as PackedInt32Array:
			idx.append(first + i)
	var out := ArrayMesh.new()
	if verts.is_empty():
		return out
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_name(0, "voxel")
	out.surface_set_material(0, RigBake.material())
	return out


## A marker of a form, in item space.
static func _stand(a: Array) -> Vector3:
	return FORM_TO_ITEM * _v3(a)


static func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## One frame of an item at a tier: the exported quads as arrays, one surface, the shared material.
static func _mesh(name: String, tier: String, frame := 0, heraldry_seed := 0) -> ArrayMesh:
	var key := "%s|%s|%d|%d" % [name, tier, frame, posmod(heraldry_seed, HERALDRY.size()) if heraldry_seed != 0 else -1]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var arr := arrays(name, tier, frame, heraldry_seed)
	if arr.is_empty():
		return null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_name(0, "voxel")
	mesh.surface_set_material(0, RigBake.material())
	mesh.set_meta(&"triangles", (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
	var mk: Dictionary = item(name).get("markers", {})
	if mk.has("Base") and mk.has("Tip"):
		mesh.set_meta(&"steel", _steel(arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_TEX_UV], _v3(mk["Base"]).z, _v3(mk["Tip"]).z))
	_mesh_cache[key] = mesh
	return mesh


## An item's faces alone ([] when it has none), in the form's own axes (FORM_TO_ITEM stands them up). No mesh and no cache,
## so a worker may ask: a rack in a yard is drawn with the yard (VoxelCraft.Pen.arm).
static func arrays(name: String, tier: String, frame := 0, heraldry_seed := 0) -> Array:
	var it := item(name)
	var tiers: Dictionary = it.get("tiers", {})
	var keys: Array = tiers.get(tier, tiers.get(DEFAULT_TIER, []))
	if keys.is_empty():
		return []
	frame = clampi(frame, 0, keys.size() - 1)
	var src: Dictionary = (it.get("meshes", {}) as Dictionary).get(keys[frame], {})
	var cell := float(it.get("cell_m", S))
	var origin := _v3(src.get("origin", [0, 0, 0]))
	var mats := _materials(it, tier, heraldry_seed)
	var cols: PackedColorArray = mats[0]
	var uvs_of: PackedVector2Array = mats[1]
	var q := Marshalls.base64_to_raw(String(src.get("quads", "")))
	var rods: Array = (it["strings"] as Array)[frame] if it.has("strings") else []
	var n := q.size() / 8
	var fq := Marshalls.base64_to_raw(String(src.get("facets", "")))
	var nf := fq.size() / 26
	var total := n + nf + rods.size() * 4
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	verts.resize(total * 4)
	normals.resize(total * 4)
	colors.resize(total * 4)
	uvs.resize(total * 4)
	idx.resize(total * 6)
	var v := 0
	var t := 0
	for i in n:
		var b := i * 8
		var f := q[b + 5]
		var p := Vector3(q[b], q[b + 1], q[b + 2])
		var nrm := FACE_N[f]
		if f & 1 == 0:
			p += nrm
		var eu := FACE_U[f] * float(q[b + 3])
		var ev := FACE_V[f] * float(q[b + 4])
		var col := cols[q[b + 6]]
		var uv := uvs_of[q[b + 6]]
		var ao := q[b + 7]
		verts[v] = origin + p * cell
		verts[v + 1] = origin + (p + eu) * cell
		verts[v + 2] = origin + (p + eu + ev) * cell
		verts[v + 3] = origin + (p + ev) * cell
		var a0 := ao & 3
		var a1 := (ao >> 2) & 3
		var a2 := (ao >> 4) & 3
		var a3 := ao >> 6
		if uv.x > 0.5 or ao == 255:
			colors[v] = col
			colors[v + 1] = col
			colors[v + 2] = col
			colors[v + 3] = col
		else:
			colors[v] = _dim(col, AO_LEVEL[a0])
			colors[v + 1] = _dim(col, AO_LEVEL[a1])
			colors[v + 2] = _dim(col, AO_LEVEL[a2])
			colors[v + 3] = _dim(col, AO_LEVEL[a3])
		for k in 4:
			normals[v + k] = nrm
			uvs[v + k] = uv
		# The diagonal joins the two brighter corners, so a crease bends round a corner instead of cutting it.
		var s := 1 if a1 + a3 > a0 + a2 else 0
		if FACE_CW[f]:
			idx[t] = v + s
			idx[t + 1] = v + 1 + s
			idx[t + 2] = v + 2 + s
			idx[t + 3] = v + s
			idx[t + 4] = v + 2 + s
			idx[t + 5] = v + (3 + s) % 4
		else:
			idx[t] = v + s
			idx[t + 1] = v + 2 + s
			idx[t + 2] = v + 1 + s
			idx[t + 3] = v + s
			idx[t + 4] = v + (3 + s) % 4
			idx[t + 5] = v + 2 + s
		v += 4
		t += 6
	# The ground, bent and turned parts (gear_facets.py): flat faces at any angle, a triangle repeats its last point.
	for i in nf:
		var o := i * 26
		for k in 4:
			verts[v + k] = Vector3(fq.decode_s16(o + k * 6), fq.decode_s16(o + k * 6 + 2), fq.decode_s16(o + k * 6 + 4)) * 0.0001
		var m := fq.decode_u16(o + 24)
		var tri := verts[v + 3] == verts[v + 2]
		var fn := ((verts[v + 1] - verts[v]).cross(verts[v + 2] - verts[v]) if tri
				else (verts[v + 2] - verts[v]).cross(verts[v + 3] - verts[v + 1])).normalized()
		for k in 4:
			normals[v + k] = fn
			colors[v + k] = cols[m]
			uvs[v + k] = uvs_of[m]
		idx[t] = v
		idx[t + 1] = v + 2
		idx[t + 2] = v + 1
		t += 3
		if not tri:
			idx[t] = v
			idx[t + 1] = v + 3
			idx[t + 2] = v + 2
			t += 3
		v += 4
	# The bowstring: straight rods, drawn as rods (a staircase of voxels would crawl as the string comes back).
	for rod: Array in rods:
		var a := _v3(rod[0])
		var b := _v3(rod[1])
		var h := float(rod[2])
		var dir := (b - a).normalized()
		var side := Vector3(1, 0, 0)
		var up := dir.cross(side).normalized()
		var ring := [side * h + up * h, side * h - up * h, -side * h - up * h, -side * h + up * h]
		var scol := cols[int(it.get("string_material", 0))]
		var suv := uvs_of[int(it.get("string_material", 0))]
		for k in 4:
			var r0: Vector3 = ring[k]
			var r1: Vector3 = ring[(k + 1) % 4]
			verts[v] = a + r0
			verts[v + 1] = a + r1
			verts[v + 2] = b + r1
			verts[v + 3] = b + r0
			var nn := (r0 + r1).normalized()
			var cw := (verts[v + 1] - verts[v]).cross(verts[v + 2] - verts[v]).dot(nn) < 0.0
			for j in 4:
				normals[v + j] = nn
				colors[v + j] = scol
				uvs[v + j] = suv
			var turn: Array[int] = [0, 2, 1, 0, 3, 2]
			if cw:
				turn = [0, 1, 2, 0, 2, 3]
			for j in 6:
				idx[t + j] = v + turn[j]
			v += 4
			t += 6
	idx.resize(t)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


## Where its blade is, in the mesh's own axes (z along it, -y the edge), for the blood on it (blood.gdshaderinc): how far
## the edge lies before the middle, how far the back or the other edge behind it, and from where to where along it.
static func _steel(verts: PackedVector3Array, uvs: PackedVector2Array, z0: float, z1: float) -> Vector4:
	var fore := 0.0
	var aft := 0.0
	var from := lerpf(minf(z0, z1), maxf(z0, z1), 0.12)
	for i in verts.size():
		if int(uvs[i].y) == int(SURFACES["METAL"]) and verts[i].z >= from:
			fore = maxf(fore, -verts[i].y)
			aft = maxf(aft, verts[i].y)
	return Vector4(fore, aft, minf(z0, z1), maxf(z0, z1))


static func _dim(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, 1.0)


## [linear colour per material, UV per material (x = glow flag, y = surface kind)] at a tier.
static func _materials(it: Dictionary, tier: String, heraldry_seed: int) -> Array:
	var her: Array = HERALDRY[posmod(heraldry_seed, HERALDRY.size())] if heraldry_seed != 0 else []
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	for m: Dictionary in it.get("materials", []):
		var by_tier: Dictionary = m.get("colors", {})
		var hex := String(by_tier.get(tier, by_tier.get(DEFAULT_TIER, "")))
		var role := String(m.get("role", ""))
		if not her.is_empty() and (role == "field" or role == "charge"):
			hex = String(her[0] if role == "field" else her[1])
		var c := Color.html(hex).srgb_to_linear() if Color.html_is_valid(hex) else Color(0.5, 0.5, 0.5)
		if not her.is_empty() and (role == "field" or role == "charge") and float(m.get("shade", 1)) > 1.0:
			c = _dim(c, 0.72)            # the painted border and shadow lines stay a step darker
		cols.append(c)
		uvs.append(Vector2(1.0 if bool(m.get("glow", false)) else 0.0, float(SURFACES.get(String(m.get("surface", "MATTE")), 0))))
	return [cols, uvs]


## (Monster and beast models, game/ai/models.) One VoxelVolume meshed at `scale`, origin (volume coords) moved to the mesh origin. Cells are padded by one
## empty layer below (the mesher drops faces whose neighbour is under y = 0) and one on every other side is
## not needed (faces at the volume's edge are kept).
## Its arrays, one record a surface, [arrays, it glows], and no mesh (RigBake.merge_arrays): workers make models too.
static func _volume_surfaces(cells: Array, size: Vector3i, colors: Array[Color], glows: Array[bool], surfs: Array[int], scale: float, origin: Vector3) -> Array:
	if cells.is_empty():
		return []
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
	return v.mesh_surfaces(Vector2i.ZERO, Vector2i(size.x, size.z), scale, -origin - Vector3(0, 1, 0), false)
