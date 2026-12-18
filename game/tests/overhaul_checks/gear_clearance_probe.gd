extends SceneTree
## Overhaul gear clipping probe (tools/overhaul_checks/gear_clearance.py evaluates its JSON).
## Spawns the default player body exactly as the game does (RigWorld.spawn_actor, so RigActor.setup's
## Craft_* overlays are included), puts every weapon archetype in weapon_r (and every shield in weapon_l with
## the arming sword in the right hand), drives RigAnimator + ActionFSM through the scenarios below, and for
## every sampled frame measures the signed distance from each item vertex to each body part: to the part's
## box (the bone mesh's local AABB) from outside it, and into the part's own solid voxels once inside the box
## (see _min_clearance). Negative = inside. Read-only: builds into a scratch scene and quits.
## kit=<soldier|knight|traveller> dresses the body in one of the hero's kits (GearLayers.hero_desc), the way
## the valley spawns him; the part boxes then include the kit's plates and cloth. Without it: the bare body.
## Run: godot --headless --path game --script res://tests/overhaul_checks/gear_clearance_probe.gd -- out=<file.json> [frames=10] [kit=soldier]

const S := 1.0 / 16.0
const DT := 1.0 / 60.0
const MAX_VERTS := 3000
const SCENARIOS := ["idle", "walk", "sprint", "block", "parry", "bow_draw", "staff_cast", "light_swing", "heavy_swing"]
## Shields only: the shield slung on the back (VoxelRig.SLING_STANCES, lead 12-18) while he runs with the bow, the
## arms at their widest swing. Sampled and limited like the rest; not in config required_scenarios.
const SHIELD_ONLY := ["sling_sprint"]

var _out := "user://overhaul_checks/gear_clearance.json"
var _frames := 10
var _kit := ""
var _only := ""        # only=<item>: probe one weapon or shield (a partial run; do not gate on it)
var _trace := ""       # trace=<bone>: print that bone's clearance on every sampled frame
var _rows: Array = []
var _items: Array = []
var _seen_items := {}
var _last_local := Vector3.ZERO
var _last_world := Vector3.ZERO
var _cell_cache := {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("frames="):
			_frames = maxi(1, int(a.substr(7)))
		elif a.begins_with("only="):
			_only = a.substr(5)
		elif a.begins_with("trace="):
			_trace = a.substr(6)
		elif a.begins_with("kit="):
			_kit = a.substr(4)
	call_deferred("_run")


func _run() -> void:
	var stage := Node3D.new()
	stage.name = "GearProbe"
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var desc := {}
	if _kit != "":
		if not StringName(_kit) in GearLayers.KITS:
			push_error("gear_clearance_probe: unknown kit %s" % _kit)
			quit(2)
			return
		desc = GearLayers.hero_desc(StringName(_kit))
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, glow, desc)
	actor.standalone = false
	var craft := _count_craft(actor.rig)

	for arch: String in WeaponKit.list_archetypes():
		if _only != "" and arch != _only:
			continue
		var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
		var spec: Dictionary = WeaponLoadoutController._archetype_spec(arch)
		var item := WeaponKit.make_archetype(arch)
		_hold(actor, &"weapon_r", item, &"heavy" if hands >= 2 else &"blade", StringName(String(spec.get("stance_id", "blade_1h"))))
		actor.rig.hold(&"weapon_l", null)
		_note_item(arch, "weapon", item)
		for sc: String in SCENARIOS:
			_sample(actor, sc, arch, "weapon", &"weapon_r", item, false)

	for kind: String in WeaponKit.list_shields():
		if _only != "" and kind != _only:
			continue
		var sword := WeaponKit.make_archetype("arming_sword")
		_hold(actor, &"weapon_r", sword, &"blade", &"shield_guard")
		var sh := WeaponKit.make_shield(kind)
		actor.rig.hold(&"weapon_l", sh)
		_note_item(kind, "shield", sh)
		for sc: String in SCENARIOS + SHIELD_ONLY:
			_sample(actor, sc, kind, "shield", &"weapon_l", sh, true)

	var doc := {
		"probe": "gear_clearance_probe.gd",
		"voxel_m": S,
		"kit": _kit,
		"frames_per_scenario": _frames,
		"scenarios": SCENARIOS,
		"rig_scale": [actor.rig.scale.x, actor.rig.scale.y, actor.rig.scale.z],
		"craft_meshes": craft,
		"part_cells": _part_cells(actor.rig),
		"items": _items,
		"rows": _rows,
	}
	_write(doc)
	quit()


func _hold(actor: RigActor, socket: StringName, item: Node3D, fam: StringName, st: StringName) -> void:
	actor.family = fam
	actor.fsm.family = fam
	actor.anim.family = fam
	actor.anim.set_weapon_stance(st)
	actor.rig.hold(socket, item)
	actor.weapon = item if socket == &"weapon_r" else actor.weapon


## Resets the body, drives one scenario for `_frames` sampled frames (after a short settle) and records the
## smallest clearance per body part.
func _sample(actor: RigActor, sc: String, item_name: String, kind: String, socket: StringName, item: Node3D, shield: bool) -> void:
	var fsm: ActionFSM = actor.fsm
	var anim: RigAnimator = actor.anim
	fsm.set_block(false)
	anim.speed = 0.0
	anim.sprint_blend = 0.0
	anim.bow_draw_weight = 0.0
	# Let the last scenario (and the last item's stance cross-fade) die out: a scenario measures itself,
	# not the tail of the heavy swing before it.
	for i in 45:
		fsm.tick(DT)
		actor._pose(anim.evaluate(DT))
	anim.speed = 0.0
	anim.sprint_blend = 0.0
	anim.bow_draw_weight = 0.0
	anim.shield_raised = shield
	anim.ready = true
	var base_stance := anim.weapon_stance
	match sc:
		"walk":
			anim.speed = 1.6
		"sprint":
			anim.speed = 5.5
			anim.sprint_blend = 1.0
		"block", "parry":
			fsm.set_block(true)
			anim.shield_raised = shield
		"bow_draw":
			anim.set_weapon_stance(&"bow_draw")
			anim.bow_draw_weight = 1.0
		"staff_cast":
			anim.set_weapon_stance(&"staff_channel")
		"sling_sprint":
			anim.set_weapon_stance(&"bow_draw")
			anim.speed = 5.5
			anim.sprint_blend = 1.0
		"light_swing":
			fsm.begin_attack(&"right", false, false)
		"heavy_swing":
			fsm.begin_attack(&"overhead", true, true)
	# A parry is the opening of a block; a swing is sampled across its whole clip; the rest settle first.
	var settle := 4 if sc == "parry" else (2 if sc.ends_with("_swing") else 20)
	var spread := 2 if sc.ends_with("_swing") else 3
	var worst := {}
	var worst_frame := {}
	var worst_at := {}
	var worst_box := {}
	var f := 0
	var step := 0
	while f < _frames:
		fsm.tick(DT)
		actor._pose(anim.evaluate(DT))
		step += 1
		if step <= settle or (step - settle) % spread != 0:
			continue
		var pts := _world_points(item)
		for bone in actor.rig.meshes:
			var mi: MeshInstance3D = actor.rig.meshes[bone]
			if mi == null or mi.mesh == null:
				continue
			var d := _min_clearance(pts, mi)
			if not worst.has(bone) or d < float(worst[bone]):
				worst[bone] = d
				worst_frame[bone] = f
				worst_at[bone] = _last_local
				worst_box[bone] = mi.mesh.get_aabb()
			if _trace != "" and String(bone) == _trace:
				# ... and where the nearest point is on the item (its own frame, voxels; +z runs up the blade or haft)
				print("trace %s %s f%d step %d state %s: %.2f vox, item point %s" % [item_name, sc, f, step, str(fsm.state), d / S, str((item.global_transform.affine_inverse() * _last_world / S).snappedf(0.1))])
		f += 1
	for bone in worst:
		_rows.append({
			"item": item_name, "item_kind": kind, "socket": String(socket), "scenario": sc, "bone": String(bone),
			"min_clearance_vox": snappedf(float(worst[bone]) / S, 0.01), "worst_frame": worst_frame[bone],
			# where the deepest point is, in the part's own frame (voxels), and the part's box [min, max]
			"worst_at_vox": _v3((worst_at[bone] as Vector3) / S),
			"box_vox": [_v3((worst_box[bone] as AABB).position / S), _v3((worst_box[bone] as AABB).end / S)],
		})
	fsm.set_block(false)
	anim.set_weapon_stance(base_stance)


func _world_points(item: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for mi: MeshInstance3D in _meshes_under(item):
		var xf := mi.global_transform
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var stride := maxi(1, int(verts.size() / float(MAX_VERTS)))
			var i := 0
			while i < verts.size():
				out.append(xf * verts[i])
				i += stride
	return out


## Smallest signed distance (metres) from any point to the body part; negative = inside.
## Outside the part's box: the distance to the box. Inside the box: the part's own voxels decide (_cells), so
## a pauldron that widens the box at the shoulder does not make the bare arm under it read as "deeper": a
## point in an empty cell scores 0, a point in a filled cell scores minus the shortest way out along an axis.
func _min_clearance(pts: PackedVector3Array, mi: MeshInstance3D) -> float:
	var box := mi.mesh.get_aabb()
	var inv := mi.global_transform.affine_inverse()
	var sc := mi.global_transform.basis.get_scale()
	var unit := (absf(sc.x) + absf(sc.y) + absf(sc.z)) / 3.0
	var c := box.get_center()
	var h := box.size * 0.5
	var occ := _cells(mi.mesh)
	var best := INF
	for p in pts:
		var lp := inv * p
		var q := (lp - c).abs() - h
		var d := 0.0
		if q.x > 0.0 or q.y > 0.0 or q.z > 0.0:
			d = Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() * unit
		else:
			d = -_depth_in(occ, lp) * unit
		if d < best:
			best = d
			_last_local = lp
			_last_world = p
	return best


## Which 1-voxel cells of a part's box are solid: {origin, dims: Vector3i, solid: PackedByteArray}. Read off
## the mesh's own faces (a cell is solid when an odd number of x-facing faces lie beyond its centre), cached
## per mesh.
func _cells(mesh: Mesh) -> Dictionary:
	if _cell_cache.has(mesh):
		return _cell_cache[mesh]
	var box := mesh.get_aabb()
	var dims := Vector3i(maxi(1, roundi(box.size.x / S)), maxi(1, roundi(box.size.y / S)), maxi(1, roundi(box.size.z / S)))
	var planes := {}        # j * dims.z + k -> [x of each x-facing face over that cell centre]
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var n := idx.size() if not idx.is_empty() else v.size()
		for t in range(0, n - 2, 3):
			var p0 := v[idx[t]] if not idx.is_empty() else v[t]
			var p1 := v[idx[t + 1]] if not idx.is_empty() else v[t + 1]
			var p2 := v[idx[t + 2]] if not idx.is_empty() else v[t + 2]
			if absf(p0.x - p1.x) > 0.001 * S or absf(p0.x - p2.x) > 0.001 * S:
				continue
			var a2 := Vector2(p0.y, p0.z)
			var b2 := Vector2(p1.y, p1.z)
			var c2 := Vector2(p2.y, p2.z)
			var j0 := clampi(floori((minf(a2.x, minf(b2.x, c2.x)) - box.position.y) / S), 0, dims.y - 1)
			var j1 := clampi(ceili((maxf(a2.x, maxf(b2.x, c2.x)) - box.position.y) / S), 0, dims.y)
			var k0 := clampi(floori((minf(a2.y, minf(b2.y, c2.y)) - box.position.z) / S), 0, dims.z - 1)
			var k1 := clampi(ceili((maxf(a2.y, maxf(b2.y, c2.y)) - box.position.z) / S), 0, dims.z)
			for j in range(j0, j1):
				for k in range(k0, k1):
					# Not the cell's centre: that lies on the diagonal a one-voxel quad is split along.
					var centre := Vector2(box.position.y + (float(j) + 0.37) * S, box.position.z + (float(k) + 0.61) * S)
					if Geometry2D.point_is_inside_triangle(centre, a2, b2, c2):
						var key := j * dims.z + k
						if not planes.has(key):
							planes[key] = []
						(planes[key] as Array).append(p0.x)
	var solid := PackedByteArray()
	solid.resize(dims.x * dims.y * dims.z)
	var filled := 0
	for key: int in planes:
		var xs: Array = planes[key]
		var j := key / dims.z
		var k := key % dims.z
		for i in dims.x:
			var cx := box.position.x + (float(i) + 0.5) * S
			var beyond := 0
			for x: float in xs:
				if x > cx:
					beyond += 1
			if beyond % 2 == 1:
				solid[(i * dims.y + j) * dims.z + k] = 1
				filled += 1
	var out := {"origin": box.position, "dims": dims, "solid": solid, "filled": filled}
	_cell_cache[mesh] = out
	return out


## How deep a point inside a part's box is in the part's solid voxels (metres; 0 in an empty cell): the
## shortest distance to leave the run of solid cells it is in, along any of the six axis directions.
func _depth_in(occ: Dictionary, lp: Vector3) -> float:
	var dims: Vector3i = occ["dims"]
	var solid: PackedByteArray = occ["solid"]
	var rel := (lp - (occ["origin"] as Vector3)) / S
	var cell := Vector3i(clampi(floori(rel.x), 0, dims.x - 1), clampi(floori(rel.y), 0, dims.y - 1), clampi(floori(rel.z), 0, dims.z - 1))
	if solid[(cell.x * dims.y + cell.y) * dims.z + cell.z] == 0:
		return 0.0
	var best := INF
	for axis in 3:
		for dir: int in [-1, 1]:
			var at := cell
			while true:
				var nxt := at
				nxt[axis] += dir
				if nxt[axis] < 0 or nxt[axis] >= dims[axis] or solid[(nxt.x * dims.y + nxt.y) * dims.z + nxt.z] == 0:
					break
				at = nxt
			var edge := float(at[axis] + (1 if dir > 0 else 0))
			best = minf(best, absf(edge - rel[axis]))
	return best * S


func _v3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


## {bone: [solid cells, cells in its box]}: a part whose mesh is one box has every cell solid.
func _part_cells(rig: VoxelRig) -> Dictionary:
	var out := {}
	for bone in rig.meshes:
		var mi: MeshInstance3D = rig.meshes[bone]
		if mi != null and mi.mesh != null:
			var occ := _cells(mi.mesh)
			var d: Vector3i = occ["dims"]
			out[String(bone)] = [int(occ["filled"]), d.x * d.y * d.z]
	return out


func _note_item(item_name: String, kind: String, item: Node3D) -> void:
	if _seen_items.has(item_name):
		return
	_seen_items[item_name] = true
	var tris := 0
	var smooth := 0
	var soft := 0
	for mi: MeshInstance3D in _meshes_under(item):
		var r := _face_stats(mi.mesh)
		tris += r[0]
		smooth += r[1]
		soft += r[2]
	_items.append({"item": item_name, "item_kind": kind, "triangles": tris,
		"smooth_share": snappedf(float(smooth) / float(maxi(tris, 1)), 0.001),
		"soft_share": snappedf(float(soft) / float(maxi(tris, 1)), 0.001)})


## [triangles, triangles whose face normal is not axis-aligned in the mesh's own frame, soft triangles: a vertex
## normal more than 15 degrees off the face, so the facet is shaded round instead of crisp]
func _face_stats(mesh: Mesh) -> Array:
	var tris := 0
	var smooth := 0
	var soft := 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var n := idx.size() if idx.size() > 0 else v.size()
		var k := 0
		while k + 2 < n:
			var a: Vector3 = v[idx[k]] if idx.size() > 0 else v[k]
			var b: Vector3 = v[idx[k + 1]] if idx.size() > 0 else v[k + 1]
			var cc: Vector3 = v[idx[k + 2]] if idx.size() > 0 else v[k + 2]
			var nn := (b - a).cross(cc - a)
			if nn.length_squared() > 1e-12:
				nn = nn.normalized()
				tris += 1
				if maxf(absf(nn.x), maxf(absf(nn.y), absf(nn.z))) < 0.999:
					smooth += 1
				for j in 3:
					if absf(nn.dot(nrm[idx[k + j] if idx.size() > 0 else k + j])) < 0.966:
						soft += 1
						break
			k += 3
	return [tris, smooth, soft]


func _meshes_under(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n == null:
		return out
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n as MeshInstance3D)
	for ch in n.get_children():
		out.append_array(_meshes_under(ch))
	return out


func _count_craft(n: Node) -> int:
	var c := 1 if (n is MeshInstance3D and String(n.name).begins_with(RigParts.CRAFT_PREFIX)) else 0
	for ch in n.get_children():
		c += _count_craft(ch)
	return c


func _write(doc: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(_out.get_base_dir())
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f == null:
		push_error("gear_clearance_probe: cannot write %s" % _out)
		return
	f.store_string(JSON.stringify(doc, "  "))
	f.close()
	print("gear_clearance_probe: %d rows, %d items -> %s" % [_rows.size(), _items.size(), _out])
