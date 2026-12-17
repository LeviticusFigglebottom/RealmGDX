extends SceneTree
## Hands and grips (the owner, 2026-12-17: "hands look awful, weapon grips aren't aligned"). Third person, and the
## hand meshes themselves.
##   mirror  left and right hands are the same to the last digit, every shape, size and kind
##   inside  the handle's axis, where the built weapon has it, runs through the closed fist: within AXIS_CM of the middle
##   gap     the pads of the fingers lie on the handle: no pad deeper than SINK_CM in it, and of each finger at least one
##           within GAP_CM of its surface, measured on the built weapon's own mesh
##   wrist   over every tick no hand bends more than WRIST_STAND_DEG (carry, stance, walk, guard, draw) or WRIST_DEG (blows)
##           from its forearm
##   close   standing, walking and on guard the fists of a two-hander are both on the haft and APART_CM apart or more
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_hand_grip.gd [-- only=<item> all=1 table=<csv>: every tick]

const DT := 1.0 / 60.0
const WRIST_DEG := 80.0             # in a blow: a blade that runs on along the forearm bends a rigid fist by 75
const WRIST_STAND_DEG := 75.0       # standing, walking, on guard, drawing
const AXIS_CM := 1.0
const GAP_CM := 0.45
const SINK_CM := 0.25
const APART_CM := 11.0              # a longsword's fists touch; hafts are held wider
const HOLD_CM := 2.0
const SIZES: Array[float] = [0.75, 1.0, 1.1]

var _n := 0
var _bad := 0
var _only := ""
var _all := false
var _table: FileAccess
var _label := ""


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_bad += 1
		print("  FAILED ", what)
	elif _all:
		print("  ok     ", what)


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5)
		elif a == "all=1":
			_all = true
		elif a.begins_with("table="):
			_table = FileAccess.open(a.substr(6), FileAccess.WRITE)
			_table.store_line("what,tick,state,clip_t,right_deg,left_deg")
	if _only == "":
		_mirror()
	_handles()
	var stage := Node3D.new()
	root.add_child(stage)
	_wrists(stage)
	stage.queue_free()
	await process_frame
	print("HAND GRIP: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad > 0 else 0)


func _mirror() -> void:
	for shape: StringName in HandMesh.SHAPES.keys() + [&"cuff"]:
		for kind: StringName in [&"skin", &"glove", &"plate"]:
			for coarse: bool in [false, true]:
				var same := true
				for size: float in SIZES:
					var r := HandMesh.build(shape, true, size, kind, coarse)
					var l := HandMesh.build(shape, false, size, kind, coarse)
					same = same and r.verts.size() == l.verts.size() and r.tones == l.tones and r.verts.size() > 0
					for i in (r.verts.size() if same else 0):
						var v := l.verts[i]
						var n := l.norms[i]
						if r.verts[i] != Vector3(-v.x, v.y, v.z) or r.norms[i] != Vector3(-n.x, n.y, n.z):
							same = false
							break
				_check(same, "mirror %s %s%s" % [shape, kind, " coarse" if coarse else ""])


# ---------- the handle in the fist ----------

## The handle's outline round the weapon's axis between two heights (m).
func _section(item: Node3D, y0: float, y1: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var mi := item.get_node("Mesh") as MeshInstance3D
	var rel := item.global_transform.affine_inverse() * mi.global_transform if item.is_inside_tree() else mi.transform
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = rel * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		for t in range(0, ix.size(), 3):
			for e in 3:                           # where each edge crosses the planes, so that long facets count
				var a := v[ix[t + e]]
				var b := v[ix[t + (e + 1) % 3]]
				for h: float in [lerpf(y0, y1, 0.1), (y0 + y1) * 0.5, lerpf(y0, y1, 0.9)]:
					if (a.y - h) * (b.y - h) < 0.0:
						var p := a.lerp(b, (h - a.y) / (b.y - a.y))
						if Vector2(p.x, p.z).length() < 0.05:        # not the bowstring
							out.append(Vector2(p.x, p.z))
	return Geometry2D.convex_hull(out)


func _handles() -> void:
	for arch: String in WeaponKit.list_archetypes():
		if _only != "" and _only != arch:
			continue
		var item := WeaponKit.make_archetype(arch)
		var shape := HandMesh.shape_for(item)
		var at: Array[float] = [0.0]
		var gl := item.get_node_or_null("GripL") as Node3D
		if gl != null and int(item.get_meta(&"hands", 1)) == 2:
			at.append(gl.position.y)
		for y: float in at:
			_fist(arch, shape, item, y)
		item.free()


func _fist(arch: String, shape: StringName, item: Node3D, at: float) -> void:
	var label := "%s at %.0f cm (%s)" % [arch, at * 100.0, shape]
	var h := HandMesh.build(shape, true, 1.0, &"skin")
	var hand_to_item := (Transform3D(VoxelGear.GRIP_FRAME, Vector3(0, -HandMesh.FIST, 0))).affine_inverse()
	var near := {}
	var deep := 0.0
	for i in h.pads.size():
		var p: Vector3 = hand_to_item * h.pads[i]
		var hull := _section(item, at + p.y - 0.004, at + p.y + 0.004)
		if hull.size() < 4:
			_check(false, "gap %s: no handle under finger %d" % [label, i / 3 + 1])
			return
		var q := Vector2(p.x, p.z)
		var d := 1e9
		for k in hull.size() - 1:
			d = minf(d, q.distance_to(Geometry2D.get_closest_point_to_segment(q, hull[k], hull[k + 1])))
		if Geometry2D.is_point_in_polygon(q, hull):
			deep = maxf(deep, d)
			d = 0.0
		near[i / 3] = minf(float(near.get(i / 3, 1e9)), d)
	var widest := 0.0
	for k in near:
		widest = maxf(widest, near[k])
	_check(widest * 100.0 <= GAP_CM and deep * 100.0 <= SINK_CM, "gap %s: the loosest finger %.2f cm off the handle (limit %.2f), the deepest pad %.2f cm in it (limit %.2f)" % [label, widest * 100.0, GAP_CM, deep * 100.0, SINK_CM])
	var hull := _section(item, at - 0.01, at + 0.01)
	var mid := Vector2.ZERO
	for p in hull:
		mid += p / hull.size()
	_check(mid.length() * 100.0 <= AXIS_CM, "inside %s: handle's middle %.2f cm from the fist's (limit %.1f)" % [label, mid.length() * 100.0, AXIS_CM])


# ---------- the wrist ----------

func _wrists(stage: Node3D) -> void:
	var mat := StandardMaterial3D.new()
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	actor.standalone = false
	var kits: Array = []
	for arch: String in WeaponKit.list_archetypes():
		kits.append([arch, ""])
	kits.append(["arming_sword", "heater_shield"])
	for e: Array in kits:
		var arch: String = e[0]
		if _only != "" and _only != arch:
			continue
		var mv := WeaponLoadoutController.get_moveset_profile(arch, "", e[1] != "", "steel")
		var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		actor.fsm.set_block(false)
		actor.family = fam
		actor.fsm.family = fam
		actor.anim.family = fam
		actor.anim.bow_draw_weight = 0.0
		actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var item := WeaponKit.make_archetype(arch)
		actor.rig.hold(&"weapon_r", item)
		actor.weapon = item
		actor.rig.hold(&"weapon_l", WeaponKit.make_shield(e[1]) if e[1] != "" else null)
		actor.anim.ready = true
		actor.anim.spell_gesture = &"flame" if arch == "spell_staff" else &""
		var name: String = arch + (" + " + String(e[1]) if e[1] != "" else "")
		_tick(actor, 90, {})
		for pose: String in ["carry", "idle", "walk", "guard"]:
			actor.anim.ready = pose != "carry"
			actor.anim.speed = 1.6 if pose == "walk" else 0.0
			actor.fsm.set_block(pose == "guard" and arch != "recurve_bow")
			_tick(actor, 40, {})
			var m := {}
			_label = name + " " + pose
			_tick(actor, 60, m)
			_report(name + " " + pose, m, WRIST_STAND_DEG)
			if pose != "carry" and int(item.get_meta(&"hands", 1)) == 2 and item.get_node_or_null("GripL") != null and arch != "spell_staff":
				_both(name + " " + pose, actor, item)
		actor.fsm.set_block(false)
		actor.anim.speed = 0.0
		if arch == "recurve_bow":
			var m := {}
			_label = name + " draw"
			for i in 60:
				actor.anim.bow_draw_weight = minf(i / 30.0, 1.0)
				_tick(actor, 1, m)
			_report(name + " draw", m, WRIST_STAND_DEG)
			continue
		for heavy: bool in [false, true]:
			for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
				_tick(actor, 60, {})
				actor.vitals.stamina = actor.vitals.max_stamina
				actor.fsm.begin_attack(dir, heavy, false)
				var by := {}
				_label = "%s %s %s" % [name, "heavy" if heavy else "light", dir]
				for i in 240:
					_tick(actor, 1, by)
					if actor.fsm.state == ActionFSM.State.IDLE:
						break
				_report(_label, by, WRIST_DEG)
	actor.queue_free()


func _tick(actor: RigActor, n: int, m: Dictionary) -> void:
	for i in n:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
		var both: Array[float] = []
		for side: String in ["r", "l"]:
			var lo := (actor.rig.bones[StringName("lower_arm_" + side)] as Node3D).global_basis.y
			var hand := actor.rig.bones[StringName("hand_" + side)] as Node3D
			var b := rad_to_deg(lo.angle_to(hand.global_basis.y))
			both.append(b)
			if b > float(m.get(side, -1.0)):
				m[side] = b
				m[side + "_at"] = "%s %.2f" % [ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t]
		if m.is_empty():
			continue
		m.n = int(m.get("n", 0)) + 1
		if _table != null and _label != "":
			_table.store_line("%s,%d,%s,%.3f,%.0f,%.0f" % [_label, m.n, ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t, both[0], both[1]])


func _both(label: String, actor: RigActor, item: Node3D) -> void:
	var at: Array[Vector3] = []
	for side: String in ["r", "l"]:
		at.append(item.global_transform.affine_inverse() * ((actor.rig.bones[StringName("hand_" + side)] as Node3D).global_transform * Vector3(0, -HandMesh.FIST, 0)) * 100.0)
	var off := Vector2(at[1].x, at[1].z).length()
	_check(off <= HOLD_CM and at[0].distance_to(at[1]) >= APART_CM, "close %s: the left fist %.1f cm off the haft (limit %.1f), %.0f cm from the right (at least %.0f)" % [label, off, HOLD_CM, at[0].distance_to(at[1]), APART_CM])


func _report(label: String, m: Dictionary, limit: float) -> void:
	_label = ""
	for side: String in ["r", "l"]:
		_check(float(m[side]) <= limit, "wrist %s %s: %.0f deg at %s (limit %.0f)" % [label, side, m[side], m[side + "_at"], limit])
