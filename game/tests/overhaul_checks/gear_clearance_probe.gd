extends SceneTree
## Overhaul gear clipping probe (tools/overhaul_checks/gear_clearance.py evaluates its JSON).
## Spawns the default player body exactly as the game does (RigWorld.spawn_actor, so RigActor.setup's
## Craft_* overlays are included), puts every weapon archetype in weapon_r (and every shield in weapon_l with
## the arming sword in the right hand), drives RigAnimator + ActionFSM through the scenarios below, and for
## every sampled frame measures the signed distance from each item vertex to each body part's box (the bone
## mesh's local AABB). Negative = inside. Read-only: builds into a scratch scene and quits.
## Run: godot --headless --path game --script res://tests/overhaul_checks/gear_clearance_probe.gd -- out=<file.json> [frames=10]

const S := 1.0 / 16.0
const DT := 1.0 / 60.0
const MAX_VERTS := 3000
const SCENARIOS := ["idle", "walk", "sprint", "block", "parry", "bow_draw", "staff_cast", "light_swing", "heavy_swing"]

var _out := "user://overhaul_checks/gear_clearance.json"
var _frames := 10
var _rows: Array = []
var _items: Array = []
var _seen_items := {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("frames="):
			_frames = maxi(1, int(a.substr(7)))
	call_deferred("_run")


func _run() -> void:
	var stage := Node3D.new()
	stage.name = "GearProbe"
	root.add_child(stage)
	var mat := StandardMaterial3D.new()
	var glow := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, glow)
	actor.standalone = false
	var craft := _count_craft(actor.rig)

	for arch: String in WeaponKit.list_archetypes():
		var hands := int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1))
		var spec: Dictionary = WeaponLoadoutController._archetype_spec(arch)
		var item := WeaponKit.make_archetype(arch)
		_hold(actor, &"weapon_r", item, &"heavy" if hands >= 2 else &"blade", StringName(String(spec.get("stance_id", "blade_1h"))))
		actor.rig.hold(&"weapon_l", null)
		_note_item(arch, "weapon", item)
		for sc: String in SCENARIOS:
			_sample(actor, sc, arch, "weapon", &"weapon_r", item, false)

	for kind: String in WeaponKit.list_shields():
		var sword := WeaponKit.make_archetype("arming_sword")
		_hold(actor, &"weapon_r", sword, &"blade", &"shield_guard")
		var sh := WeaponKit.make_shield(kind)
		actor.rig.hold(&"weapon_l", sh)
		_note_item(kind, "shield", sh)
		for sc: String in SCENARIOS:
			_sample(actor, sc, kind, "shield", &"weapon_l", sh, true)

	var doc := {
		"probe": "gear_clearance_probe.gd",
		"voxel_m": S,
		"frames_per_scenario": _frames,
		"scenarios": SCENARIOS,
		"rig_scale": [actor.rig.scale.x, actor.rig.scale.y, actor.rig.scale.z],
		"craft_meshes": craft,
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
	for i in 30:
		fsm.tick(DT)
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
		"light_swing":
			fsm.begin_attack(&"right", false, false)
		"heavy_swing":
			fsm.begin_attack(&"overhead", true, true)
	# A parry is the opening of a block; a swing is sampled across its whole clip; the rest settle first.
	var settle := 4 if sc == "parry" else (2 if sc.ends_with("_swing") else 20)
	var spread := 2 if sc.ends_with("_swing") else 3
	var worst := {}
	var worst_frame := {}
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
		f += 1
	for bone in worst:
		_rows.append({
			"item": item_name, "item_kind": kind, "socket": String(socket), "scenario": sc, "bone": String(bone),
			"min_clearance_vox": snappedf(float(worst[bone]) / S, 0.01), "worst_frame": worst_frame[bone],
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


## Smallest signed distance (metres) from any point to the mesh's local AABB; negative = inside.
func _min_clearance(pts: PackedVector3Array, mi: MeshInstance3D) -> float:
	var box := mi.mesh.get_aabb()
	var inv := mi.global_transform.affine_inverse()
	var sc := mi.global_transform.basis.get_scale()
	var unit := (absf(sc.x) + absf(sc.y) + absf(sc.z)) / 3.0
	var c := box.get_center()
	var h := box.size * 0.5
	var best := INF
	for p in pts:
		var q := (inv * p - c).abs() - h
		var outside := Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length()
		var inside := minf(maxf(q.x, maxf(q.y, q.z)), 0.0)
		best = minf(best, (outside + inside) * unit)
	return best


func _note_item(item_name: String, kind: String, item: Node3D) -> void:
	if _seen_items.has(item_name):
		return
	_seen_items[item_name] = true
	var tris := 0
	var smooth := 0
	for mi: MeshInstance3D in _meshes_under(item):
		var r := _face_stats(mi.mesh)
		tris += r[0]
		smooth += r[1]
	_items.append({"item": item_name, "item_kind": kind, "triangles": tris,
		"smooth_share": snappedf(float(smooth) / float(maxi(tris, 1)), 0.001)})


## [triangles, triangles whose face normal is not axis-aligned in the mesh's own frame]
func _face_stats(mesh: Mesh) -> Array:
	var tris := 0
	var smooth := 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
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
			k += 3
	return [tris, smooth]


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
