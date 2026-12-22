extends SceneTree
## Poses without a window: writes the triangles of a fighter (or of the first-person view) at chosen moments of a blow, for
## tools/combat_anim/pose_view.py to draw flat-shaded. For drawing keys while the one window is taken; what it shows must
## still be judged on real frames (no figure sculpt, textures or light here).
##   godot --headless --fixed-fps 60 --path game --script res://tools/combat_anim/pose_dump.gd -- out=<file> kits=great_dane_axe,arming_sword+heater_shield
##       [view=tp|fp] blows=ready,guard,h:overhead,l:left [moments=wind,hit,end] [strip=N: every Nth tick instead]

const DT := 1.0 / 60.0
const FOE := Vector3(0, 0, 2.0)
var _f: FileAccess
var _n := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "user://pose_dump.bin"
	var kits: PackedStringArray = []
	var blows: PackedStringArray = ["ready", "guard", "h:overhead"]
	var moments: PackedStringArray = ["wind", "hit", "end"]
	var fp := false
	var strip := 0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("kits="):
			kits = a.substr(5).split(",")
		elif a.begins_with("blows="):
			blows = a.substr(6).split(",")
		elif a.begins_with("moments="):
			moments = a.substr(8).split(",")
		elif a == "view=fp":
			fp = true
		elif a.begins_with("strip="):
			strip = int(a.substr(6))
	FigureModel.enabled = true
	_f = FileAccess.open(out, FileAccess.WRITE)
	var mat := StandardMaterial3D.new()
	var foe: RigActor = RigWorld.spawn_actor(root, FOE, PI, mat, mat, GearLayers.hero_desc(&"knight"))
	foe.standalone = false
	foe.anim.ready = true
	var blade := WeaponKit.make_archetype("arming_sword")
	foe.rig.hold(&"weapon_r", blade)
	foe.weapon = blade
	for i in 40:
		foe._pose(foe.anim.evaluate(DT))
	var cam := Camera3D.new()
	cam.fov = 62.0
	root.add_child(cam)
	cam.make_current()
	for kit: String in kits:
		var arch := kit.get_slice("+", 0)
		var board := kit.get_slice("+", 1) if kit.contains("+") else ""
		var actor: RigActor = RigWorld.spawn_actor(root, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
		actor.standalone = false
		var mv := WeaponLoadoutController.get_moveset_profile(GearHolds.archetype(arch), "", board != "", "steel")
		var bare := arch == "unarmed"
		var fam: StringName = &"" if bare else &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		actor.family = fam
		actor.fsm.family = fam if not bare else &"blade"
		actor.anim.family = fam
		actor.anim.buckler = board == "buckler"
		actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var item: Node3D = GearHolds.make(arch) if not bare else null
		actor.rig.hold(&"weapon_r", item)
		actor.weapon = item
		if board != "":
			actor.rig.hold(&"weapon_l", WeaponKit.make_shield(board))
		actor.anim.ready = true
		var vm: ViewModel = null
		if fp:
			cam.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.55, 0))
			vm = ViewModel.new(actor, actor.rig.desc, null, null)
			root.add_child(vm)
			vm.attach_to_camera(cam, true)
			var w: Node3D = GearHolds.make(arch) if not bare else null
			vm.set_weapon(w, w.get_meta(&"family", &"blade") if w != null else &"")
			if board != "":
				vm.set_shield(WeaponKit.make_shield(board))
			for i in 600:
				if vm.arm_r.has_node("Hand") and vm.arm_l.has_node("Hand"):
					break
				await process_frame
				OS.delay_msec(10)
		var step := func() -> void:
			actor.fsm.tick(DT)
			actor._pose(actor.anim.evaluate(DT))
			if vm != null:
				vm.update_pose(DT)
		for b: String in blows:
			actor.fsm.set_block(b == "guard")
			for i in 90:
				step.call()
			if b in ["drawn", "loosed", "wind", "wound", "relaxed"]:
				actor.anim.ready = b != "relaxed"
				actor.anim.wind_w = {"wind": 0.25, "wound": 0.82}.get(b, 0.0)
				if b in ["drawn", "loosed"]:
					actor.fsm.begin_attack(&"right", true)
					for i in 40:
						actor.anim.bow_draw_weight = minf(i / 24.0, 1.0)
						step.call()
				if b == "loosed":
					actor.fsm.release_attack()
					for i in 6:
						step.call()
						if actor.fsm.state != ActionFSM.State.WINDUP:
							actor.anim.bow_draw_weight = 0.0
				if b in ["wind", "wound", "relaxed"]:
					for i in 30:
						step.call()
				_dump("%s %s" % [kit, b], actor, foe, vm, cam)
				actor.anim.wind_w = 0.0
				actor.anim.bow_draw_weight = 0.0
				actor.anim.ready = true
				for i in 60:
					step.call()
				continue
			if not b.contains(":"):
				_dump("%s %s" % [kit, b], actor, foe, vm, cam)
				continue
			actor.vitals.stamina = actor.vitals.max_stamina
			actor.anim.throwing = Throwing.row(Throwing.model(actor.weapon)).get("pose", &"") if b.ends_with(":throw") else &""
			if b.ends_with(":throw"):
				b = b.get_slice(":", 0) + ":overhead"
			actor.fsm.begin_attack(StringName(b.get_slice(":", 1)), b.begins_with("h"), false)
			var done := {}
			for i in 260:
				step.call()
				if not actor.fsm.is_attack():
					break
				var c := actor.style.clip(actor.fsm.clip)
				var t := actor.fsm.clip_t
				var a0 := float(c.active[0])
				var a1 := float(c.active[1])
				var len := float(c.length)
				var m := "coil" if t >= a0 * 0.45 and t < a0 * 0.85 else "wind" if t >= a0 * 0.88 and t < a0 else "hit" if t >= lerpf(a0, a1, 0.45) and t < a1 \
						else "end" if t >= a1 and t < lerpf(a1, len, 0.3) else "home" if t >= lerpf(a1, len, 0.55) else ""
				if (strip > 0 and i % strip == 0) or (strip == 0 and m in moments and not done.has(m)):
					done[m] = true
					_dump("%s %s %s" % [kit, b, m if strip == 0 else "%d %s" % [i, ActionFSM.State.keys()[actor.fsm.state]]], actor, foe, vm, cam)
			for i in 40:
				step.call()
		if vm != null:
			vm.queue_free()
		actor.queue_free()
		await process_frame
	_f.close()
	print("POSE_DUMP %d frames -> %s" % [_n, out])
	quit()


func _dump(label: String, actor: RigActor, foe: RigActor, vm: ViewModel, cam: Camera3D) -> void:
	_n += 1
	var tris := PackedVector3Array()
	var cols := PackedColorArray()
	_body(foe, tris, cols)
	if vm != null:
		_node(vm.anchor, tris, cols)
	else:
		_body(actor, tris, cols)
	_f.store_pascal_string(label)
	_f.store_8(1 if vm != null else 0)
	for v: Vector3 in [cam.global_basis.x, cam.global_basis.y, cam.global_basis.z, cam.global_position]:
		for k in 3:
			_f.store_float(v[k])
	_f.store_32(cols.size())
	_f.store_buffer(tris.to_byte_array())
	_f.store_buffer(cols.to_byte_array())


func _body(a: RigActor, tris: PackedVector3Array, cols: PackedColorArray) -> void:
	for b: StringName in a.rig.meshes:
		_mesh(a.rig.meshes[b] as MeshInstance3D, tris, cols)
	for s: StringName in a.rig.sockets:
		_node(a.rig.sockets[s] as Node3D, tris, cols)


func _node(n: Node, tris: PackedVector3Array, cols: PackedColorArray) -> void:
	for c in n.get_children():
		if c is Node3D and (c as Node3D).visible:
			if c is MeshInstance3D:
				_mesh(c, tris, cols)
			_node(c, tris, cols)


func _mesh(mi: MeshInstance3D, tris: PackedVector3Array, cols: PackedColorArray) -> void:
	if mi == null or mi.mesh == null:
		return
	var xf := mi.global_transform
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = xf * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var col: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for t in range(0, ix.size() - 2, 3):
			for e in 3:
				tris.append(v[ix[t + e]])
			cols.append(col[ix[t]] if col.size() > 0 else Color(0.7, 0.7, 0.72))
