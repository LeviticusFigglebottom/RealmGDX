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
	var t0 := Time.get_ticks_msec()
	while not rig._full and Time.get_ticks_msec() - t0 < 8000:
		rig._use_full(true)
		await process_frame
	rig._face_step()
	check(rig.figure.face != null and (rig.figure.face.rig.balls as Array).size() == 2, "the near mesh has a face that moves")
	# every corner of the face hangs on the head or on one of its twelve bones, and at rest none of them moves it
	var calm := FacePlay.new()
	calm.setup(rig.figure.sculpt.spec.face, rig.figure.face.rig, 0.67, 1)
	calm.rest = {}
	calm.freeze(&"rest")
	var still := true
	for x: Transform3D in calm.bones():
		still = still and x.is_equal_approx(Transform3D.IDENTITY)
	check(calm.bones().size() == FigureOps.FACE_BONES and still, "a face at rest is as it was built")
	var settle := func(mood: StringName, secs := 0.0) -> void:
		rig.set_mood(mood, secs)
		for i in 24:
			rig._face_step()
			OS.delay_msec(12)
	settle.call(&"angry")
	check(rig.face.now_of(&"brow_in") < -0.5, "an angry face draws its brows down (%.2f)" % rig.face.now_of(&"brow_in"))
	settle.call(&"joy")
	check(rig.face.now_of(&"smile") > 0.7 and rig.face.now_of(&"brow_in") > -0.3, "joy takes its place, by degrees")
	settle.call(&"hurt", 0.4)
	check(rig.face.now_of(&"lid") < -0.6, "a blow shuts the eyes (%.2f)" % rig.face.now_of(&"lid"))
	OS.delay_msec(300)                     # the clock, not the tree's time: the frame before was a long one
	for i in 24:
		rig._face_step()
		OS.delay_msec(12)
	check(rig.face.now_of(&"smile") > 0.6, "and the old mood comes back")
	rig.set_mood(&"rest")
	rig.talk(1.0)
	var lo := 9.0
	var hi := -9.0
	for i in 40:
		rig._face_step()
		lo = minf(lo, rig.face._mouth.x)
		hi = maxf(hi, rig.face._mouth.x)
		await create_timer(0.02).timeout
	check(hi - lo > 0.2, "a talking mouth opens and shuts (%.2f to %.2f)" % [lo, hi])
	rig.glance(rig.eye_global() + Vector3(1.0, 0.0, 2.0), 1.0)
	for i in 20:
		rig._face_step()
		OS.delay_msec(12)
	check(rig.face.gaze.x > 0.15, "eyes go to what they glance at (%.2f)" % rig.face.gaze.x)
	# whole faces: no two of the table alike, nobody rests in a frown, kin mostly share one
	var kinds2 := {}
	var glum := 0
	for sd in 400:
		var fc := {sex = "m" if sd % 2 == 0 else "f", age = ["adult", "adult", "elder", "child"][sd % 4], seed = sd * 13 + 1, stout = 0.0}
		kinds2[FigureFaces.type_of(fc)] = true
		if float(FigureFaces.numbers(fc).corner) < -0.031 or float(FigureFaces.temper(fc).get("smile", 0.0)) < 0.0:
			glum += 1
	check(FigureFaces.TYPES.size() >= 24 and kinds2.size() == FigureFaces.TYPES.size() and glum == 0, "%d whole faces, all of them met, none glum at rest" % kinds2.size())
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
