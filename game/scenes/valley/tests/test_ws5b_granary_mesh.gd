extends SceneTree
## WS5b (a): the burnt granary in the live valley's town chunk (docs/slice/ws5b/README.md).
##   - The valley is built with its visuals (headless keeps mesh arrays): the town chunk's merged mesh, its collision
##     and the granary prefab.
##   - CONTROL: with no deed (apply_deed_voxel_update("none"), a day passing) the town chunk is unchanged.
##   - ARSON: the granary card's deed, then apply_deed_voxel_update: over the next frames the town chunk's mesh and
##     collision change, the granary prefab's voxels equal the WS5 recipe (ValleyDeeds.granary_voxels) for "burnt",
##     and no main-thread slice of the patch is over 33 ms.
##   - RELIEF: grain given the next morning: the granary is redrawn with the "scorched" recipe.
##   - HIDE: the API ws6b uses (a town building drawn by MatterSim) hides a cottage and puts it back exactly.
##   - LET GO: a patch in flight when its town goes away leaves no body behind; PLANTED: without cancel_all it does.
##   - LOAD: a new ValleyWorld built on the same session (as Continue builds it) draws the damaged granary at once.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/tests/test_ws5b_granary_mesh.gd

const SEED := 1
const FRAME_BUDGET_MS := 33.0

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, cond: bool, detail: Variant = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + str(detail)) if str(detail) != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" — " + str(detail)) if str(detail) != "" else ""])


const TOWN := 64


func _town(w: ValleyWorld) -> Dictionary:
	var m := CraftCellPatch.cell_digest(w.overworld, TOWN)
	var c := CraftCellPatch.cell_collision(w.overworld, TOWN)
	return {"mesh": m.hash, "degenerate": m.degenerate, "sites": m.sites, "col": c.hash, "tris": c.tris}


## The granary's index range as the index records it equals the chunk mesh's own indices there (the merge order).
func _range_matches(w: ValleyWorld) -> Dictionary:
	var d: Dictionary = w.overworld.dress
	var si := CraftCellPatch.site_index(w.overworld, "granary")
	var r: Array = (d["ranges"] as Dictionary).get(si, [])
	var mi := (d["root"] as Node3D).get_node_or_null("Craft_%02d" % TOWN) as MeshInstance3D
	if r.is_empty() or mi == null:
		return {"ok": false}
	var ix: PackedInt32Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	var want := CraftCellPatch.original_indices(d, si, false)
	return {"ok": want.size() == int(r[1]) and want.size() > 0 and ix.slice(int(r[0]), int(r[0]) + int(r[1])) == want, "n": want.size(), "at": int(r[0])}


func _frames_after(n: int) -> float:
	var worst := 0.0
	var t := Time.get_ticks_usec()
	for _i in n:
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, float(now - t) / 1000.0)
		t = now
	return worst


## Frames until the granary patch lands; the longest main-thread frame and patch slice.
func _settle(w: ValleyWorld) -> Dictionary:
	var worst := 0.0
	var frames := 0
	var t := Time.get_ticks_usec()
	var slow: Array = []
	while w.granary_mesh != null and w.granary_mesh.patch != null and frames < 4000:
		var stg := w.granary_mesh.patch.stage
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - t) / 1000.0
		worst = maxf(worst, ms)
		if ms > FRAME_BUDGET_MS:
			slow.append("%.0fms@stage%d" % [ms, stg])
		t = now
		frames += 1
	if not slow.is_empty():
		print("  slow frames while patching (whole frame, shared 4-core box): %s" % str(slow.slice(0, 12)))
	return {"frames": frames, "worst_frame_ms": worst}


func _run() -> void:
	print("== WS5b granary in the live town chunk ==")
	var sess := ValleySession.new()
	var boot := sess.boot({"seed": SEED, "player_slots": [0]})
	_ok("the valley session boots", bool(boot.get("ok", false)), boot.get("error", ""))
	var dl: ValleyDeeds = sess.deeds
	dl.join_slot(0, "Aaron Wayfarer", "a red hood and muddy boots")
	dl.advance_to_hour(11)
	var w := ValleyWorld.new()
	root.add_child(w)
	var t0 := Time.get_ticks_msec()
	w.build_valley(sess, 0, {build_visuals = true, enable_streamer = false, build_dungeon = false})
	print("  built the valley with visuals in %d ms" % (Time.get_ticks_msec() - t0))
	_ok("the town chunk keeps its dressing index and the granary site", CraftCellPatch.site_index(w.overworld, "granary") >= 0,
		"cells=%s" % str((w.overworld.dress.get("cells", {}) as Dictionary).keys()))
	var before := _town(w)
	_ok("the town chunk has a mesh and collision", String(before.mesh) != "" and int(before.tris) > 0, before)
	var rm := _range_matches(w)
	_ok("the granary's index range in the town mesh is where the merge put it", bool(rm.ok), rm)

	# CONTROL: no deed.
	var upd0 := w.apply_deed_voxel_update("none")
	var base := await _frames_after(90)
	print("  control: worst whole frame over the 90 frames after a deed update with no deed: %.1f ms (this box's noise)" % base)
	dl.advance_minutes(24 * 60)
	w.apply_deed_voxel_update("none")
	await _settle(w)
	var ctl := _town(w)
	_ok("CONTROL: no deed, a day on: no chunk rebuilt and the town chunk is unchanged",
		int(upd0.chunks_rebuilt) == 0 and ctl.mesh == before.mesh and ctl.col == before.col and CraftCellPatch.site_state(w.overworld, "granary") == "prefab")

	# ARSON.
	var places := BelorgardPlaces.new()
	places.setup(null)
	var table := ResidentScheduleTable.new(SEED, true)
	var obs := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
	var burn := dl.burn_granary(0, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), obs)
	_ok("the arson deed is taken", bool(burn.get("ok", false)), burn.get("error", ""))
	var tu := Time.get_ticks_usec()
	var upd := w.apply_deed_voxel_update("burn_granary")
	var call_ms := float(Time.get_ticks_usec() - tu) / 1000.0
	var tg := Time.get_ticks_usec()
	w.granary_mesh.update(w)            # the granary's share of that call, alone (already started: returns at once)
	var own_ms := float(Time.get_ticks_usec() - tg) / 1000.0
	var st := await _settle(w)
	var last: Dictionary = w.granary_mesh.last
	var after := _town(w)
	var recipe := dl.granary_voxels()
	print("  patch: %s; frames %d, worst frame %.1f ms; apply_deed_voxel_update %.1f ms" % [str(last.get("timings", {})), int(st.frames), float(st.worst_frame_ms), call_ms])
	_ok("ARSON: a chunk rebuild started", int(upd.chunks_rebuilt) == 1)
	_ok("ARSON: the town chunk's mesh differs from before (the old granary's triangles gone, the burnt one drawn)", after.mesh != before.mesh and after.mesh != ""
		and int(after.degenerate) == int(rm.get("n", -1)) and int(after.sites) == 1, "%d indices degenerate, %d site mesh(es)" % [int(after.degenerate), int(after.sites)])
	_ok("ARSON: the town chunk's collision differs from before", after.col != before.col, "%d -> %d tris" % [int(before.tris), int(after.tris)])
	_ok("ARSON: the granary's voxels are the WS5 recipe's burnt state", String(recipe.state) == "burnt" and String((last.get("result", {}) as Dictionary).get("voxel_hash", "")) == String(recipe.hash),
		"%s vs %s" % [String((last.get("result", {}) as Dictionary).get("voxel_hash", "")).left(12), String(recipe.hash).left(12)])
	_ok("ARSON: the town chunk now draws the granary replaced", CraftCellPatch.site_state(w.overworld, "granary") == "replaced" and String(last.get("state", "")) == "burnt")
	var main_max := float((last.get("timings", {}) as Dictionary).get("main_max_ms", 999.0))
	_ok("ARSON: no main-thread slice of the patch is over %d ms" % int(FRAME_BUDGET_MS), main_max <= FRAME_BUDGET_MS, "longest slice %.2f ms" % main_max)
	_ok("ARSON: starting the patch costs the deed frame under %d ms" % int(FRAME_BUDGET_MS), own_ms <= FRAME_BUDGET_MS, "%.2f ms" % own_ms)
	_ok("ARSON: no whole frame while patching is slower than %d ms or than this box's own noise (the control's worst frame)" % int(FRAME_BUDGET_MS),
		float(st.worst_frame_ms) <= maxf(FRAME_BUDGET_MS, base), "worst %.1f ms over %d frames; control %.1f ms" % [float(st.worst_frame_ms), int(st.frames), base])

	# A day on, nothing new: unchanged.
	dl.advance_minutes(24 * 60)
	w.apply_deed_voxel_update("none")
	await _settle(w)
	var day2 := _town(w)
	_ok("NEXT DAY: the burnt granary stays burnt (no rebuild)", day2.mesh == after.mesh and day2.col == after.col)

	# RELIEF.
	dl.advance_to_hour(9)
	var obs2 := ValleyPeople.observers_from_schedule(dl.store, table, places, dl.chronicle_tick() % 1440, false)
	var rel := dl.deliver_grain(0, ValleyDeeds.GRANARY_POS + Vector3(-4.0, 0.0, 1.0), obs2, 10, true)
	w.apply_deed_voxel_update("deliver_grain")
	await _settle(w)
	var last2: Dictionary = w.granary_mesh.last
	var recipe2 := dl.granary_voxels()
	var scorched := _town(w)
	_ok("RELIEF: grain given, the granary is redrawn with the scorched recipe",
		bool(rel.get("ok", false)) and String(recipe2.state) == "scorched" and String((last2.get("result", {}) as Dictionary).get("voxel_hash", "")) == String(recipe2.hash)
		and scorched.mesh != after.mesh and scorched.mesh != before.mesh, String(recipe2.state))
	_ok("RELIEF: no main-thread slice over %d ms" % int(FRAME_BUDGET_MS), float((last2.get("timings", {}) as Dictionary).get("main_max_ms", 999.0)) <= FRAME_BUDGET_MS,
		"%.2f ms" % float((last2.get("timings", {}) as Dictionary).get("main_max_ms", 999.0)))

	# Hide and restore (the API ws6b uses for a building on MatterSim).
	var hp := CraftCellPatch.hide_site(w.overworld, "cottage_nw", true).finish()
	var hid := _town(w)
	var rp := CraftCellPatch.restore_site(w.overworld, "cottage_nw").finish()
	var back := _town(w)
	_ok("HIDE: a town building can be left out of the chunk and put back", hp.error == "" and rp.error == "" and hid.mesh != scorched.mesh and int(hid.degenerate) > int(scorched.degenerate)
		and hid.col != scorched.col and back.mesh == scorched.mesh and back.col == scorched.col, "%d -> %d -> %d degenerate indices" % [int(scorched.degenerate), int(hid.degenerate), int(back.degenerate)])

	# LOAD: a new world on the same session (Continue rebuilds the world from the loaded structure state).
	w.queue_free()
	await process_frame
	await process_frame
	var w2 := ValleyWorld.new()
	root.add_child(w2)
	# Collision-only build (as headless sessions build it; the visual chunk was checked above): the same patch path.
	w2.build_valley(sess, 0, {build_visuals = false, enable_streamer = false, build_dungeon = false})
	var loaded := CraftCellPatch.cell_collision(w2.overworld, ValleyWorld._VoxelOverworldT.TOWN_KEY)
	var lres: Dictionary = (w2.granary_mesh.last if w2.granary_mesh != null else {}).get("result", {})
	_ok("LOAD: a valley built on a session whose granary was scorched has it scorched at once (voxels and collision)",
		String(loaded.hash) == String(scorched.col) and CraftCellPatch.site_state(w2.overworld, "granary") == "replaced"
		and String(lres.get("voxel_hash", "")) == String(recipe2.hash), "%d tris" % int(loaded.tris))
	# LET GO: started, its body built off the tree, not yet swapped in, and the town goes.
	var lost := {}
	for planted: bool in [false, true]:
		var town: ValleyWorld = w2
		if planted:
			town = ValleyWorld.new()
			root.add_child(town)
			town.build_valley(sess, 0, {build_visuals = false, enable_streamer = false, build_dungeon = false})
		var was := Node.get_orphan_node_ids()
		var going := CraftCellPatch.restore_site(town.overworld, "cottage_nw")
		while going.stage < 3:
			going.poll()
			OS.delay_msec(1)
		CraftCellPatch.planted_let_go = planted
		town.queue_free()
		await process_frame
		await process_frame
		CraftCellPatch.planted_let_go = false
		lost[planted] = Node.get_orphan_node_ids().filter(func(id: int) -> bool: return not was.has(id) and instance_from_id(id) is StaticBody3D).size()
		going.cancel()
	_ok("LET GO: a patch in flight leaves no body behind when its town goes; planted, it does", int(lost[false]) == 0 and int(lost[true]) == 1, str(lost))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)
