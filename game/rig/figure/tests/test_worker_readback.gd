extends SceneTree
## Nobody's body is made with a question to the renderer: a mesh read back on a worker (surface_get_arrays and the like) is
## answered by the main thread only, so a main thread that waits for that worker waits for ever (test_person_foe, 22 December).
## Here the main thread stands still on purpose, without a wait that could hang, and every worker must end all the same.
##   WR0 the check bites: a worker that does read a mesh back does not end while the main thread stands still
##   WR1 PersonFoe._describe, WR2 CrowdRigFactory._describe (towns, roads), WR3 a rig's own job, WR4 the first-person arms
##   WR5 the box the worker finds is the box of the part mesh, for every one of them
## godot --headless --path game --script res://rig/figure/tests/test_worker_readback.gd

const STILL_MS := 30000             # far past the slowest body; only a worker that is stuck gets there
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, more := "") -> void:
	print("%s: %s  (%s)" % ["PASS" if good else "FAIL", what, more])
	_bad += int(not good)


## Runs `work` on a worker while the main thread does nothing at all; false when it is still at it after `ms`.
func _ends(work: Callable, ms := STILL_MS) -> bool:
	var t := WorkerThreadPool.add_task(work)
	var t0 := Time.get_ticks_msec()
	while not WorkerThreadPool.is_task_completed(t) and Time.get_ticks_msec() - t0 < ms:
		OS.delay_msec(2)
	var good := WorkerThreadPool.is_task_completed(t)
	while not WorkerThreadPool.is_task_completed(t):
		await process_frame            # the main thread goes on: the renderer answers and the worker ends
	WorkerThreadPool.wait_for_task_completion(t)
	return good


func _run() -> void:
	FigureModel.enabled = true
	await process_frame
	if not FigureModel.usable():
		_ok("WR the sculptor is here", false, "no realm_figure extension")
		quit(1)
		return
	RigBake.material()
	CrowdRigFactory.new(false)
	var box := BoxMesh.new()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, box.get_mesh_arrays())
	_ok("WR0 the check sees a read-back", not await _ends(func() -> void: m.surface_get_arrays(0), 1500), "a worker reading a mesh")
	var descs: Array = []
	var stuck: Array = []
	var n := 0
	for sp: String in PersonFoe.rows():
		for l: String in PersonFoe.rows()[sp]:
			var r: Dictionary = PersonFoe.rows()[sp][l]
			var got: Array = [null]
			n += 1
			if n % 4 == 1 and not await _ends(func() -> void: got[0] = PersonFoe._describe(r, 3 + n * 7)):
				stuck.append("%s:%s" % [sp, l])
			if got[0] != null:
				descs.append((got[0] as Dictionary)["desc"])
	_ok("WR1 a foe's body asks the renderer nothing", stuck.is_empty() and descs.size() >= 10, "%d bodies, stuck %s" % [descs.size(), stuck])
	stuck.clear()
	n = 0
	for role: String in ["farmer", "smith", "priest", "soldier", "merchant", "beggar"]:
		for age: String in ["child", "adult", "elder"]:
			n += 1
			var got: Array = [null]
			var who := {person_seed = 40 + n, lineage_seed = n, culture = &"hearthfolk", role = StringName(role), wealth = &"common",
				sex = &"f" if n % 2 == 0 else &"m", age_band = StringName(age)}
			if not await _ends(func() -> void: got[0] = CrowdRigFactory._describe(who, {culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "low"})):
				stuck.append("%s %s" % [age, role])
			if got[0] != null:
				descs.append((got[0] as Dictionary)["desc"])
	_ok("WR2 a townsman's body asks the renderer nothing", stuck.is_empty(), "%d bodies, stuck %s" % [n, stuck])
	var j := FigureModel.Job.new()
	j.rd = descs[-1]
	j.groups = [PackedInt32Array(range(RigParts.BONES.size()))]
	j.want_full = true
	var whole := await _ends(j.run)
	_ok("WR3 a rig's own job asks the renderer nothing", whole and j.model.ok and not j.model.base.is_empty(), "")
	var a := FigureModel.ArmJob.new()
	a.rd = descs[-1]
	whole = await _ends(a.run)
	_ok("WR4 the first-person arms ask the renderer nothing", whole and a.meshes.has(&"lower_arm_r") and a.meshes.has(&"hand_r_grip"), "%d meshes" % a.meshes.size())
	var off := 0.0
	var scaled := 0
	for d: Dictionary in descs:
		for b: StringName in [&"torso", &"hips"]:
			var have: AABB = d["coarse"][b]
			var want := RigPhysique.part_mesh(d.parts[b]).get_aabb()
			scaled += int((d.parts[b].get("scale", Vector3.ONE) as Vector3) != Vector3.ONE)
			off = maxf(off, maxf((have.position - want.position).abs()[(have.position - want.position).abs().max_axis_index()], (have.end - want.end).abs()[(have.end - want.end).abs().max_axis_index()]))
	_ok("WR5 the box is the part mesh's", off < 0.0001 and scaled > 0, "%d bodies, %d scaled parts, at most %.6f m off" % [descs.size(), scaled, off])
	print("SUMMARY: %d FAIL" % _bad)
	quit(0 if _bad == 0 else 1)
