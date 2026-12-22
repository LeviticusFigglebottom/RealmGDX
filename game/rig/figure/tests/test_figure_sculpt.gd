extends SceneTree
## The sculpted people (game/rig/figure): the same look gives the same voxels on any thread, the bones keep their
## contract, a figure is one draw, faces differ, named people are themselves, faces and hands change.
## Run: godot --headless --path game --script res://rig/figure/tests/test_figure_sculpt.gd   (exit = failed checks)

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	_run.call_deferred()


static func look(sd: int, role := &"commoner", more := {}) -> Dictionary:
	var p := {person_seed = sd, role = role, age_band = &"adult"}
	p.merge(more, true)
	return NpcAssembler.build_rig_desc(NpcAssembler.look_for(p))


static func sculpted(rd: Dictionary) -> FigureSculpt:
	var f := FigureSculpt.new()
	if not f.plan(rd):
		return null
	f.sculpt()
	return f


## What is wrong with this person's closed hand ("" = nothing). HandMesh draws the hands, the sculptor's grip bone is
## empty, so the drawn hand is what is looked at: skin or glove on every side of the grip's centre, across the palm
## and along it, within a hand's thickness, and nothing of it inside the handle.
static func grip_fault(f: FigureSculpt, right: bool, shape := &"grip") -> String:
	var m := FigureModel.new()
	m.sculpt = f
	var arr := m.hand_arrays(shape, right)
	if arr.is_empty():
		return "is not there"
	var fist := Vector3(0, -VoxelRig.FIST_DROP / 16.0, 0)
	var sides := {}
	var h: Dictionary = (HandMesh.SHAPES[&"grip"] as Dictionary).handle
	for v: Vector3 in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		var d := v - fist
		if absf(d.z) > 0.05:
			continue
		if Vector2(d.x, d.y).length() < minf(h.hx, h.hy) * 0.6 and absf(d.z) < 0.01:
			return "stands in its own handle"
		if absf(d.x) < 0.06 and absf(d.y) < 0.02:
			sides["back" if d.x > 0.0 else "front"] = true
		if absf(d.y) < 0.06 and absf(d.x) < 0.03:
			sides["over" if d.y > 0.0 else "under"] = true
	return "" if sides.size() == 4 else "does not close round the grip (only %s)" % [sides.keys()]


func _run() -> void:
	check(FigureSculpt.available(), "the FigureSculptor extension is loaded")
	if not FigureSculpt.available():
		quit(fails)
		return
	FigureModel.enabled = true
	RigBake.material()
	# ---------- determinism ----------
	var same := true
	var digests := {}
	for sd in 24:
		var a := sculpted(look(100 + sd))
		var b := sculpted(look(100 + sd))
		same = same and a.sculptor.call(&"digest") == b.sculptor.call(&"digest")
		digests[a.sculptor.call(&"digest")] = true
	check(same, "24 people sculpted twice give the same voxels")
	check(digests.size() == 24, "24 seeds give %d different figures" % digests.size())
	var box := [0]
	var t := WorkerThreadPool.add_task(func() -> void: box[0] = sculpted(look(100)).sculptor.call(&"digest"))
	WorkerThreadPool.wait_for_task_completion(t)
	check(box[0] == sculpted(look(100)).sculptor.call(&"digest"), "a worker thread sculpts the same voxels as the main thread")
	# ---------- every kind of person is planned, and holds the contract ----------
	var kinds: Array = []
	for p: Dictionary in HeroLook.presets():
		kinds.append(["hero " + String(p.get("id", "")), HeroLook.rig_desc(p.appearance, HeroLook.DRESSES[kinds.size() % 5])])
	for k: StringName in GearLayers.KITS:
		kinds.append(["kit " + String(k), GearLayers.hero_desc(k)])
	for ag: StringName in [&"child", &"youth", &"adult", &"elder"]:
		kinds.append([String(ag), look(31, &"commoner", {age_band = ag})])
	var bad: Array[String] = []
	for k: Array in kinds:
		var rd: Dictionary = k[1]
		var f := sculpted(rd)
		if f == null:
			bad.append(String(k[0]) + ": not planned")
			continue
		for b in RigParts.BONES.size():
			if (f.sculptor.call(&"bone_box", b) as AABB).size == Vector3.ZERO and not RigParts.BONES[b] in [&"hand_r", &"hand_l"]:
				bad.append("%s: %s is empty" % [k[0], RigParts.BONES[b]])
		for right: bool in [true, false]:
			var why := grip_fault(f, right)
			if why != "":
				bad.append("%s: %s hand %s" % [k[0], "right" if right else "left", why])
	check(bad.is_empty(), "%d kinds of person: every bone filled, both fists on their grip %s" % [kinds.size(), bad.slice(0, 6)])
	var plant := sculpted(look(31))
	check(grip_fault(plant, true, &"open") != "", "a planted open hand is not taken for a fist")
	plant.spec.wounds["lost_hand"] = true
	check(grip_fault(plant, true) != "", "a planted missing hand is not taken for a fist")
	# ---------- one draw, and the far mesh ----------
	var rig := VoxelRig.new()
	var rd0 := look(7)
	rd0["figure_model"] = FigureModel.make(rd0, true)
	rig.build(rd0, null, null)
	root.add_child(rig)
	await process_frame
	await process_frame
	check(rig.figure != null and rig.skins.size() == 1 and rig.skins[0].mesh.get_surface_count() == 1
		and rig.skins[0].mesh.surface_get_material(0) == RigBake.material(), "a sculpted figure is one mesh, one surface, the rig material")
	check(rig.meshes.size() == 15, "the 15 coarse part meshes are still there for hurt boxes and clearance")
	# ---------- faces and hands ----------
	rig._mood = &"rest"
	rig.set_mood(&"angry")
	rig._face_step()
	check(rig._shown[&"brow"] == &"brow_angry" and rig._shown[&"mouth"] == &"mouth_grim", "an angry face lowers its brows")
	rig.set_mood(&"hurt", 0.05)
	rig._face_step()
	check(rig._shown[&"eyes"] == &"eyes_shut", "a blow shuts the eyes")
	OS.delay_msec(80)                     # the clock, not the tree's time: the frame before was a long one
	rig._face_step()
	check(rig._shown[&"brow"] == &"brow_angry", "and the old mood comes back")
	rig.set_mood(&"rest")
	rig.talk(1.0)
	var mouths := {}
	for i in 40:
		rig._face_step()
		mouths[rig._shown[&"mouth"]] = true
		await create_timer(0.02).timeout
	check(mouths.size() >= 2, "a talking mouth moves (%s)" % [mouths.keys()])
	check(rig._shown[&"hand_r"] == &"hand_r_open", "an empty hand is open")
	rig.hold(&"weapon_r", Node3D.new())
	rig._hands_step()
	check(rig._shown[&"hand_r"] == &"hand_r_grip", "a hand with something in it is closed")
	rig.queue_free()
	# ---------- the named cast ----------
	var faces := {}
	for key: String in NamedFaces.keys():
		var f := sculpted(look(5, &"commoner", {named = key}))
		faces[f.sculptor.call(&"digest")] = key
	check(faces.size() == NamedFaces.keys().size() and faces.size() >= 18, "%d named people, %d faces, from one seed" % [NamedFaces.keys().size(), faces.size()])
	FigureModel.settle()
	print("test_figure_sculpt: %d checks, %d failed" % [checks, fails])
	quit(fails)
