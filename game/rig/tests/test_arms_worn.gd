extends SceneTree
## Arms worn are the arms fought with (ArmsWorn): what is stowed hangs on the body as its own model, clear of the ground and of
## the trunk; a blade is inside the scabbard cut for it; a drawn sword leaves its scabbard; nothing piles up; and a fighter
## has no second shield on his back, no dirk he does not fight with, and an archer has his arrows.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_arms_worn.gd

const STOW := ["arming_sword", "falchion", "great_sword", "rondel_dagger", "battle_axe", "flanged_mace", "great_dane_axe", "halberd", "ash_spear", "recurve_bow", "javelin", "throwing_axe", "crossbow"]

var _n := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, ok: bool, more := "") -> void:
	_n += 1
	if not ok:
		_bad += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if more == "" else " -- " + more])


static func _points(n: Node3D, skip := &"") -> PackedVector3Array:
	var out := PackedVector3Array()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if skip != &"" and m.get_parent().name == skip:
			continue
		for k in m.mesh.get_surface_count():
			for v: Vector3 in (m.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				out.append(m.global_transform * v)
	return out


func _run() -> void:
	FigureModel.enabled = true
	var mat := StandardMaterial3D.new()
	var a: RigActor = RigWorld.spawn_actor(root, Vector3.ZERO, 0.0, mat, mat, GearLayers.hero_desc(&"soldier"))
	a.standalone = false
	for i in 30:
		a._pose(a.anim.evaluate(1.0 / 60.0))
	await process_frame
	for name: String in STOW:
		var w: Node3D = GearHolds.make(name)
		if w == null:
			_ok("%s is made" % name, false)
			continue
		var back := ArmsWorn.on_back(w)
		var sheath := ArmsWorn.sheathed(w)
		var hung := ArmsWorn.hang(a.rig, [w])
		var at := a.rig.sockets.get(&"arms_back" if back else &"arms_hip") as Node3D
		_ok("%s hangs %s" % [name, "on the back" if back else "at the hip"], hung.size() == 1 and at != null and w.get_parent() == at)
		_ok("%s %s a scabbard" % [name, "has" if sheath else "has not"], w.has_node("Scabbard") == sheath)
		var low := INF
		var deep := 0.0
		var bone := a.rig.bones[&"torso" if back else &"hips"] as Node3D
		var box := (a.rig.meshes[&"torso" if back else &"hips"] as MeshInstance3D).mesh.get_aabb().grow(-0.02)
		var inv := bone.global_transform.affine_inverse()
		for p: Vector3 in _points(w):
			low = minf(low, p.y)
			var q := inv * p
			if box.has_point(q):
				deep = maxf(deep, (q.z - box.position.z) if back else (box.end.x - q.x))
		_ok("%s is clear of the ground" % name, low > 0.06, "%.2f m" % low)
		_ok("%s is not sunk into him" % name, deep < 0.06, "%.3f m" % deep)
		if sheath:
			var sc := w.get_node("Scabbard/Mesh") as MeshInstance3D
			var steel := w.get_node("Mesh") as MeshInstance3D
			var sb: AABB = sc.mesh.get_meta(&"box")
			_ok("%s: scabbard and frog are one mesh in everybody's material" % name, w.get_node("Scabbard").find_children("*", "MeshInstance3D", true, false).size() == 1 and sc.mesh.get_surface_count() == 1 and sc.mesh.surface_get_material(0) == RigBake.material())
			var arr := sc.mesh.surface_get_arrays(0)
			var inward := 0
			for k in int(sc.mesh.get_meta(&"own")):      # fronts only are drawn: every plane of the leather looks out
				var q: Vector3 = arr[Mesh.ARRAY_VERTEX][k]
				var c := sb.get_center()
				if ((arr[Mesh.ARRAY_NORMAL][k] as Vector3) * Vector3(1, 0, 1)).dot(Vector3(q.x, 0, q.z - c.z)) < -0.004:
					inward += 1
			_ok("%s: and it is seen from outside" % name, inward == 0, "%d corners look in" % inward)
			var out := 0.0
			var widest := 0.0
			var blade_w := 0.0
			for k in 60:                                    # cut through both, all the way down
				var y := lerpf(sb.position.y + 0.004, sb.end.y - 0.004, k / 59.0)
				var a_cut := ArmsWorn.section(steel, y)
				var s_cut := ArmsWorn.section(sc, y)
				widest = maxf(widest, s_cut.size.y)
				blade_w = maxf(blade_w, a_cut.size.y)
				if a_cut.size.y > 0.0:
					out = maxf(out, maxf(s_cut.position.y - a_cut.position.y, a_cut.end.y - s_cut.end.y))
			_ok("the blade of %s is inside its scabbard, all the way down" % name, out < 0.001, "%.3f m out" % out)
			_ok("and the scabbard is no wider than it needs (%s)" % name, widest < blade_w + 0.03 and widest < 0.13, "%.3f m, the blade %.3f" % [widest, blade_w])
			var bare := sb.position.y - (w.get_node("Base") as Node3D).position.y
			_ok("which begins at the guard (%s)" % name, bare < (0.40 if name == "great_sword" else 0.09), "%.3f m bare" % bare)
	# the sword drawn, and a pair put away; asked twice, hung once
	var sword: Node3D = GearHolds.make("arming_sword")
	a.rig.hold(&"weapon_r", sword)
	a.weapon = sword
	for i in 2:
		var hung := ArmsWorn.hang(a.rig, [GearHolds.make("great_dane_axe")], sword)
		_ok("a drawn sword leaves its scabbard at the hip, the axe is on the back (%d)" % i, hung.size() == 2 and (a.rig.sockets[&"arms_hip"] as Node3D).get_child_count() == 1 and (a.rig.sockets[&"arms_back"] as Node3D).get_child_count() == 1)
	for name: String in ["arming_sword", "falchion", "great_sword"]:
		var drawn: Node3D = GearHolds.make(name)
		var shell := ArmsWorn.hang(a.rig, [], drawn)[0]
		var at := ArmsWorn.rest(a.rig, drawn)
		_ok("%s put away goes into its empty scabbard" % name, at.size() == 2 and shell.get_parent() == at[0] and shell.transform.is_equal_approx(at[1]))
		drawn.free()
	ArmsWorn.hang(a.rig, [])
	_ok("nothing put away: nothing hangs", (a.rig.sockets[&"arms_hip"] as Node3D).get_child_count() == 0 and (a.rig.sockets[&"arms_back"] as Node3D).get_child_count() == 0)
	# the fighters' sculpted props
	for row: Array in [["arming_sword", "buckler", &"guard", ""], ["great_dane_axe", "", &"bandit", ""], ["recurve_bow", "", &"hunter", "bow_case"]]:
		for sd in 6:
			var look := NpcAssembler.look_for({person_seed = 41 + sd, role = row[2], wealth = &"common", sex = &"m", age_band = &"adult"}, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
			var desc := NpcAssembler.build_rig_desc(look)
			ArmsWorn.strip(desc, row[0], row[1])
			var acc: Dictionary = (desc["look"] as NpcLook).accessories
			var bk := String(acc.get(&"back", &""))
			var wrong: bool = (bk in ["shield", "bow_case", "axe"] and bk != row[3]) or (row[3] != "" and bk != row[3]) or (acc.get(&"belt_items", []) as Array).any(func(k: Variant) -> bool: return String(k) == "dirk")
			if wrong or sd == 5:
				_ok("%s with a %s wears nothing he does not fight with" % [row[2], row[0]], not wrong, "back '%s', belt %s" % [bk, acc.get(&"belt_items", [])])
	a.queue_free()
	await process_frame
	print("ARMS WORN: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad > 0 else 0)
