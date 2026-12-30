extends SceneTree
## Hands and grips (the owner, 2026-12-17: "hands look awful, weapon grips aren't aligned"). Third person, and the
## hand meshes themselves.
##   mirror  left and right hands are the same to the last digit, every shape, size and kind
##   inside  the handle's axis, where the built weapon has it, runs through the closed fist: within AXIS_CM of the middle
##   gap     the pads of the fingers lie on the handle: no pad deeper than SINK_CM in it, and of each finger at least one
##           within GAP_CM of its surface, measured on the built weapon's own mesh
##   wrist   over every tick no hand bends more than WRIST_STAND_DEG (carry, stance, walk, guard, draw) or WRIST_DEG (blows)
##           from its forearm
##   eyes    the same limits for the first-person arms: the sleeve as it is drawn against the hand as it is drawn, every tick
##   planted every measure is shown a fault made on purpose and must see it
##   held    through every tick of every two-handed blow, wind-up to recovery, the left fist is on the haft (it may slide along it)
##   close   standing, walking and on guard the fists of a two-hander are both on the haft and APART_CM apart or more
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_hand_grip.gd [-- only=<item> models=1 (the other weapons of the armoury) all=1 table=<csv>: every tick]

const DT := 1.0 / 60.0
const WRIST_DEG := 80.0             # in a blow: a blade that runs on along the forearm bends a rigid fist by 75
const WRIST_STAND_DEG := 75.0       # standing, walking, on guard, drawing
const AXIS_CM := 1.0
const GAP_CM := 0.45
const SINK_CM := 0.25
const APART_CM := 11.0              # a longsword's fists touch; hafts are held wider
const HOLD_CM := 2.0
const HELD_CM := 3.0                # in a blow the fist may ride this far off the haft's middle before it reads as let go
const SIZES: Array[float] = [0.75, 1.0, 1.1]

var _n := 0
var _bad := 0
var _only := ""
var _models := false
var _bare := false
var _all := false
var _table: FileAccess
var _label := ""
var _planting := false        # a fault stands on purpose: _check only notes that it was seen
var _seen := 0
const THRUST_WAITS := false   # true: list thrust-grip ticks as waiting (before the hand side existed)
var _waiting := 0             # blows whose thrust-grip ticks are past the limit until the hand can hold a thrust grip


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if _planting:
		_seen += 0 if ok else 1
		return
	_n += 1
	if not ok:
		_bad += 1
		print("  FAILED ", what)
	elif _all:
		print("  ok     ", what)


func _run() -> void:
	FigureModel.enabled = true                  # headless runs switch them off; the player sees the sculpted hands
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5)
		elif a == "models=1":
			_models = true
		elif a == "keyed=1":                         # the planted fault: the wrist as the keys have it, the longsword's cut from the left bends it to 118 degrees
			RigActor.eased = false
		elif a == "bare=1":                          # no edge roll at all: what the keys do by themselves
			_bare = true
		elif a == "all=1":
			_all = true
		elif a.begins_with("table="):
			_table = FileAccess.open(a.substr(6), FileAccess.WRITE)
			_table.store_line("what,tick,state,clip_t,right_deg,left_deg,right_turn,left_turn")
	if _only == "":
		_mirror()
	_handles()
	var stage := Node3D.new()
	root.add_child(stage)
	_wrists(stage)
	await _eyes(stage)
	_planted()
	stage.queue_free()
	await process_frame
	print("HAND GRIP: %d checks, %d failed, %d blows waiting for the thrust grip" % [_n, _bad, _waiting])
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


## Archetypes, or with models=1 every other weapon that is swung or drawn.
func _all_arms() -> Array[String]:
	if not _models:
		return WeaponKit.list_archetypes()
	var out: Array[String] = []
	for e: Array in GearHolds.every_weapon():
		if e[0] != e[1] and not (e[0] in preload("res://rig/tests/test_weapon_fit.gd").NOT_SWUNG):
			out.append(e[0])
	return out


func _handles() -> void:
	for arch: String in _all_arms():
		if _only != "" and _only != arch:
			continue
		var item := GearHolds.make(arch)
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
	for arch: String in _all_arms():
		kits.append([arch, ""])
	if not _models:
		kits.append(["arming_sword", "heater_shield"])
	for e: Array in kits:
		var arch: String = e[0]
		if _only != "" and _only != arch:
			continue
		var mv := WeaponLoadoutController.get_moveset_profile(GearHolds.archetype(arch), "", e[1] != "", "steel")
		var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		actor.fsm.set_block(false)
		actor.family = fam
		actor.fsm.family = fam
		actor.anim.family = fam
		actor.anim.bow_draw_weight = 0.0
		actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var item := GearHolds.make(arch)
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
			actor.fsm.set_block(pose == "guard" and GearHolds.archetype(arch) != "recurve_bow")
			_tick(actor, 40, {})
			var m := {}
			_label = name + " " + pose
			_tick(actor, 60, m)
			_report(name + " " + pose, m, WRIST_STAND_DEG)
			if pose != "carry" and int(item.get_meta(&"hands", 1)) == 2 and item.get_node_or_null("GripL") != null and arch != "spell_staff":
				_both(name + " " + pose, actor, item)
		actor.fsm.set_block(false)
		actor.anim.speed = 0.0
		if GearHolds.archetype(arch) == "recurve_bow":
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
				var blow := _label
				_report(_label, by, WRIST_DEG)
				if _two(item, arch):
					_held(blow, by)
	if _only in ["", "great_dane_axe"]:
		_plant_let_go(actor)
	actor.queue_free()


static func _two(item: Node3D, arch: String) -> bool:
	return int(item.get_meta(&"hands", 1)) == 2 and item.get_node_or_null("GripL") != null and arch != "spell_staff"


func _held(label: String, m: Dictionary) -> void:
	_check(m.has("off") and float(m.off) <= HELD_CM, "held %s: the left fist %.1f cm off the haft at %s (limit %.1f)" % [label, float(m.get("off", INF)), m.get("off_at", "no tick"), HELD_CM])


## The fault this gate was made for: a wind-up that lets the haft go and takes it again as the blow falls.
func _plant_let_go(actor: RigActor) -> void:
	var item := WeaponKit.make_archetype("great_dane_axe")
	actor.set_weapon_stance(&"heavy_2h")
	actor.rig.hold(&"weapon_r", item)
	actor.weapon = item
	actor.anim.ready = true
	RigStances.let_go[&"heavy_overhead_wind"] = 1.0
	_tick(actor, 60, {})
	actor.vitals.stamina = actor.vitals.max_stamina
	actor.fsm.begin_attack(&"overhead", true, false)
	var by := {}
	for i in 240:
		_tick(actor, 1, by)
		if actor.fsm.state == ActionFSM.State.IDLE:
			break
	RigStances.let_go.clear()
	_fault("a left hand that lets the axe go at the top", func() -> void: _held("planted", by))


var _rel := {}                   # side -> how the hand lay to its forearm a tick ago

func _tick(actor: RigActor, n: int, m: Dictionary) -> void:
	actor._edge_planning = _bare
	for i in n:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
		var both: Array[float] = []
		for side: String in ["r", "l"]:
			var lo := (actor.rig.bones[StringName("lower_arm_" + side)] as Node3D).global_basis.y
			var hand := actor.rig.bones[StringName("hand_" + side)] as Node3D
			var b := rad_to_deg(lo.angle_to(hand.global_basis.y))
			both.append(b)
			var rel := (actor.rig.bones[StringName("lower_arm_" + side)] as Node3D).global_basis.orthonormalized().inverse() * hand.global_basis.orthonormalized()
			var turned := rad_to_deg((_rel[side] as Basis).get_rotation_quaternion().angle_to(rel.get_rotation_quaternion())) if _rel.has(side) and not m.is_empty() else 0.0
			_rel[side] = rel
			both.append(turned)
			if turned > float(m.get("turn_" + side, -1.0)):
				m["turn_" + side] = turned
				m["turn_%s_at" % side] = "%s %.2f" % [ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t]
			# 12-18 (the lead): the thrust grip is built (weapons 4aa299b4, wired by combat-anim): its ticks count again.
			if THRUST_WAITS and side == "r" and actor.anim.thrust_grip > 0.01:
				# A thrust key (RigStances `grip = "thrust"`, the lead's ruling 12-17): the hammer grip cannot make it; the
				# thrust grip is the weapons lane's to build. Until then these ticks are listed as waiting, not failed.
				if b > float(m.get("wait", -1.0)):
					m["wait"] = b
					m["wait_at"] = "%s %.2f" % [ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t]
				m[side] = maxf(float(m.get(side, -1.0)), 0.0)
				continue
			if b > float(m.get(side, -1.0)):
				m[side] = b
				m[side + "_at"] = "%s %.2f" % [ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t]
		if m.is_empty():
			continue
		var main := actor.rig.held(&"weapon_r")
		if main != null and int(main.get_meta(&"hands", 1)) == 2:
			var lf := main.global_transform.affine_inverse() * ((actor.rig.bones[&"hand_l"] as Node3D).global_transform * Vector3(0, -HandMesh.FIST, 0))
			var off := Vector2(lf.x, lf.z).length() * 100.0
			if off > float(m.get("off", -1.0)):
				m["off"] = off
				m["off_at"] = "%s %.2f" % [ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t]
		m.n = int(m.get("n", 0)) + 1
		if _table != null and _label != "":
			_table.store_line("%s,%d,%s,%.3f,%.0f,%.0f,%.0f,%.0f,%s" % [_label, m.n, ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t, both[0], both[2], both[1], both[3], _parts(actor)])


var _lay := {}                   # bone -> how it lay a tick ago

## How far upper arm, forearm, hand (right, then left) and the weapon turned in the world in this tick, and by how much of it about their own length.
func _parts(actor: RigActor) -> String:
	var out := PackedStringArray()
	for b: String in ["upper_arm_r", "lower_arm_r", "hand_r", "upper_arm_l", "lower_arm_l", "hand_l", "weapon"]:
		var n := actor.weapon if b == "weapon" else actor.rig.bones[StringName(b)] as Node3D
		var now := n.global_basis.orthonormalized()
		var was: Basis = _lay.get(b, now)
		var q := (was.inverse() * now).get_rotation_quaternion()
		out.append("%.0f/%.0f" % [rad_to_deg(q.get_angle()), rad_to_deg(wrapf(2.0 * atan2(q.y, q.w), -PI, PI))])
		_lay[b] = now
	return " ".join(out)


func _both(label: String, actor: RigActor, item: Node3D) -> void:
	var at: Array[Vector3] = []
	for side: String in ["r", "l"]:
		at.append(item.global_transform.affine_inverse() * ((actor.rig.bones[StringName("hand_" + side)] as Node3D).global_transform * Vector3(0, -HandMesh.FIST, 0)) * 100.0)
	var off := Vector2(at[1].x, at[1].z).length()
	_check(off <= HOLD_CM and at[0].distance_to(at[1]) >= APART_CM, "close %s: the left fist %.1f cm off the haft (limit %.1f), %.0f cm from the right (at least %.0f)" % [label, off, HOLD_CM, at[0].distance_to(at[1]), APART_CM])


func _report(label: String, m: Dictionary, limit: float) -> void:
	_label = ""
	if float(m.get("wait", 0.0)) > limit and not _planting:
		_waiting += 1
		print("  WAITING wrist %s r: %.0f deg at %s in the thrust grip (limit %.0f; weapons lane, requests/weapons.md)" % [label, m.wait, m.wait_at, limit])
	for side: String in ["r", "l"]:
		_check(float(m[side]) <= limit, "wrist %s %s: %.0f deg at %s (limit %.0f)" % [label, side, m[side], m[side + "_at"], limit])


# ---------- through his own eyes ----------

## Degrees between the hand and the forearm as they are drawn (arm_r/arm_l: Hand's and Fore's +y, up the arm).
func _eye_bend(arm: Node3D) -> float:
	var hand := arm.get_node_or_null("Hand") as Node3D
	var fore := arm.get_node_or_null("Fore") as Node3D
	if hand == null or fore == null:
		return INF
	return rad_to_deg(hand.global_basis.y.angle_to(fore.global_basis.y))


func _eyes(stage: Node3D) -> void:
	var cam := Camera3D.new()
	cam.fov = 62.0
	stage.add_child(cam)
	cam.make_current()
	var mat := StandardMaterial3D.new()
	var desc := GearLayers.hero_desc(&"soldier")
	var actor: RigActor = RigWorld.spawn_actor(stage, Vector3(0, 0, 40), 0.0, mat, mat, desc)
	actor.standalone = false
	var kits: Array = []
	for arch: String in _all_arms():
		kits.append([arch, ""])
	for kind: String in (WeaponKit.list_shields() if not _models else []):
		kits.append(["arming_sword", kind])
	var planted := false
	for e: Array in kits:
		var arch: String = e[0]
		if _only != "" and _only != arch:
			continue
		var mv := WeaponLoadoutController.get_moveset_profile(GearHolds.archetype(arch), "", e[1] != "", "steel")
		var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
		actor.fsm.set_block(false)
		actor.family = fam
		actor.fsm.family = fam
		actor.anim.family = fam
		actor.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
		var vm := ViewModel.new(actor, actor.rig.desc, null, null)
		stage.add_child(vm)
		vm.attach_to_camera(cam, true)
		var item := GearHolds.make(arch)
		vm.set_weapon(item, item.get_meta(&"family", &"blade"))
		if e[1] != "":
			vm.set_shield(WeaponKit.make_shield(e[1]))
		var there: bool = await _hands_in(vm)
		_check(there, "eyes %s: the sculpted hands are in" % arch)
		var name: String = "eyes " + arch + (" + " + String(e[1]) if e[1] != "" else "")
		for pose: String in ["carry", "idle", "walk", "guard"]:
			actor.anim.ready = pose != "carry"
			actor.anim.speed = 1.6 if pose == "walk" else 0.0
			actor.fsm.set_block(pose == "guard" and GearHolds.archetype(arch) != "recurve_bow")
			var m := {}
			_eye_tick(actor, vm, 90, m)
			_report(name + " " + pose, m, WRIST_STAND_DEG)
		actor.fsm.set_block(false)
		actor.anim.speed = 0.0
		if GearHolds.archetype(arch) == "recurve_bow":
			var m := {}
			for i in 60:
				item.call(&"set_draw_amount", minf(i / 30.0, 1.0))
				_eye_tick(actor, vm, 1, m)
			_report(name + " draw", m, WRIST_STAND_DEG)
		else:
			for heavy: bool in [false, true]:
				for dir: StringName in [&"right", &"left", &"overhead", &"thrust"]:
					_eye_tick(actor, vm, 60, {})
					actor.vitals.stamina = actor.vitals.max_stamina
					actor.fsm.begin_attack(dir, heavy, false)
					var m := {}
					for i in 240:
						_eye_tick(actor, vm, 1, m)
						if actor.fsm.state == ActionFSM.State.IDLE:
							break
					_report("%s %s %s" % [name, "heavy" if heavy else "light", dir], m, WRIST_DEG)
		if not planted:
			planted = true
			for arm: Node3D in [vm.arm_r, vm.arm_l]:
				arm.visible = true
				var fore := arm.get_node("Fore") as Node3D
				var was := fore.transform
				fore.transform = Transform3D(((arm.get_node("Hand") as Node3D).transform.basis if arm.has_node("Hand") else Basis.IDENTITY) * Basis(Vector3.RIGHT, deg_to_rad(100.0)), was.origin)
				_fault("a first-person forearm 100 degrees off its hand", func() -> void:
					var m := {}
					_eye_note(actor, vm, m)
					_report("planted", m, WRIST_DEG))
				fore.transform = was
		vm.queue_free()
		await process_frame
	cam.queue_free()
	actor.queue_free()


## The sculpted hands are made on another thread; what is judged must be what the player sees.
func _hands_in(vm: ViewModel) -> bool:
	for i in 600:
		if vm.arm_r.has_node("Hand") and vm.arm_l.has_node("Hand"):
			return true
		await process_frame
		OS.delay_msec(10)
	return false


func _eye_tick(actor: RigActor, vm: ViewModel, n: int, m: Dictionary) -> void:
	for i in n:
		actor.fsm.tick(DT)
		actor._pose(actor.anim.evaluate(DT))
		vm.update_pose(DT)
		_eye_note(actor, vm, m)


func _eye_note(actor: RigActor, vm: ViewModel, m: Dictionary) -> void:
	for side: String in ["r", "l"]:
		var arm: Node3D = vm.arm_r if side == "r" else vm.arm_l
		if not m.has(side):
			m[side] = 0.0
			m[side + "_at"] = "never drawn"
		if not arm.visible:
			continue
		var b := _eye_bend(arm)
		if b > float(m[side]):
			m[side] = b
			m[side + "_at"] = "%s %.2f" % [ActionFSM.State.keys()[actor.fsm.state], actor.fsm.clip_t]


# ---------- does it fail when it should? ----------

func _fault(what: String, fault: Callable) -> void:
	_planting = true
	_seen = 0
	fault.call()
	_planting = false
	_check(_seen > 0, "planted fault not seen: " + what)


func _planted() -> void:
	var item := WeaponKit.make_archetype("arming_sword")
	var shape := HandMesh.shape_for(item)
	var mesh := item.get_node("Mesh") as MeshInstance3D
	var was := mesh.transform
	for off: Vector3 in [Vector3(0.012, 0, 0), Vector3(0, 0, 0.012)]:
		mesh.transform = Transform3D(Basis.IDENTITY, off) * was
		_fault("a handle 1.2 cm beside the fist's middle", func() -> void: _fist("planted", shape, item, 0.0))
	mesh.transform = Transform3D(Basis.from_scale(Vector3(0.6, 1.0, 0.6)), Vector3.ZERO) * was
	_fault("a handle too thin for the fingers", func() -> void: _fist("planted", shape, item, 0.0))
	mesh.transform = Transform3D(Basis.from_scale(Vector3(1.4, 1.0, 1.4)), Vector3.ZERO) * was
	_fault("a handle the fingers sink into", func() -> void: _fist("planted", shape, item, 0.0))
	item.free()
	_fault("a wrist bent 100 degrees", func() -> void: _report("planted", {r = 100.0, r_at = "-", l = 0.0, l_at = "-"}, WRIST_DEG))
