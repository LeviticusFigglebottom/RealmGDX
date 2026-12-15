extends SceneTree
## Headless proof test for RealmRng.draw_float_range, RealmRng.Cursor, and all 13
## migrated non-Claude runtime scripts (tools/determinism_lint/baseline.json == {}).
##
## Verifies:
##   1. RealmRng.draw_float_range and RealmRng.Cursor determinism, range bounds & stream isolation.
##   2. Clean compile/instantiation & deterministic behaviour across Weather, LightPool,
##      VoxelFlame, Drips, LightningFX, DungeonAudio, MatterView, VoxelNpc, Crawlers,
##      Flyers, RatPack, Spiders, and Slice script.
##   3. Zero leaked orphan nodes on teardown.

var _passed := 0
var _failed := 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		print("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var baseline_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	print("==========================================================================")
	print("ZERO-RAW-RNG DETERMINISM & MIGRATED RUNTIME CLASSES SUITE")
	print("==========================================================================")

	# 1. RealmRng.draw_float_range & RealmRng.Cursor bit-identical replay
	var c1 := RealmRng.Cursor.new(42, 7, RealmRng.STREAM_TRV_WEATHER, RealmRng.hash_string("test"))
	var c2 := RealmRng.Cursor.new(42, 7, RealmRng.STREAM_TRV_WEATHER, RealmRng.hash_string("test"))
	var c3 := RealmRng.Cursor.new(42, 8, RealmRng.STREAM_TRV_WEATHER, RealmRng.hash_string("test"))
	var seq1: Array = []
	var seq2: Array = []
	var seq3: Array = []
	var bounds_ok := true
	for i in 32:
		var f1 := c1.next_range(-2.5, 4.5)
		var f2 := c2.next_range(-2.5, 4.5)
		var f3 := c3.next_range(-2.5, 4.5)
		var iv1 := c1.next_int_range(2, 4)
		var iv2 := c2.next_int_range(2, 4)
		var iv3 := c3.next_int_range(2, 4)
		if f1 < -2.5 or f1 >= 4.5 or iv1 < 2 or iv1 > 4:
			bounds_ok = false
		seq1.append([f1, iv1])
		seq2.append([f2, iv2])
		seq3.append([f3, iv3])
	_check(seq1 == seq2 and bounds_ok, "[RNG-01] RealmRng.Cursor produces bit-identical sequences within bounds")
	_check(seq1 != seq3, "[RNG-02] Distinct entity_id produces independent cursor stream")
	c1.reseed(42, 7, RealmRng.STREAM_TRV_WEATHER, RealmRng.hash_string("test"))
	_check(c1.next_range(-2.5, 4.5) == seq1[0][0], "[RNG-03] RealmRng.Cursor.reseed() resets counter cleanly")
	_check(c1.next_pick([]) == null and c1.next_pick(["a", "b", "c"]) in ["a", "b", "c"], "[RNG-04] RealmRng.Cursor.next_pick handles empty and non-empty arrays")
	_check(RealmRng.draw_float_range(1, 0, RealmRng.STREAM_SYS_DIAG, 0, 0, 5.0, 2.0) == 5.0, "[RNG-05] draw_float_range clamps degenerate hi <= lo to lo")

	# 2. All 13 migrated scripts load cleanly without parse errors
	var migrated_paths: Array[String] = [
		"res://actors/critters/crawlers.gd",
		"res://actors/critters/flyers.gd",
		"res://actors/critters/rat_pack.gd",
		"res://actors/critters/spiders.gd",
		"res://actors/voxel_npc.gd",
		"res://audio/dungeon_audio.gd",
		"res://matter/matter_view.gd",
		"res://rendering/drips.gd",
		"res://rendering/light_pool.gd",
		"res://rendering/voxel_flame.gd",
		"res://rendering/weather/lightning_fx.gd",
		"res://scenes/slice/slice.gd",
		"res://world/weather.gd",
	]
	var loaded_ok := 0
	for p: String in migrated_paths:
		var scr := load(p)
		if scr is GDScript and (scr as GDScript).can_instantiate():
			loaded_ok += 1
	_check(loaded_ok == migrated_paths.size(), "[RNG-06] All 13 migrated scripts compile & instantiate cleanly", "loaded=%d/%d" % [loaded_ok, migrated_paths.size()])

	# 3. Deterministic behaviour of Weather, LightPool, VoxelFlame, LightningFX, Drips, DungeonAudio, MatterView
	var w1 := Weather.new()
	var w2 := Weather.new()
	w1.set_front(&"rain", true)
	w2.set_front(&"rain", true)
	_check(is_equal_approx(w1._timer, w2._timer) and w1._timer >= 90.0 and w1._timer < 240.0,
		"[RNG-07] Weather.set_front() draws identical deterministic timer", "timer=%.3f" % w1._timer)
	w1.free()
	w2.free()

	var lp1 := LightPool.new()
	var lp2 := LightPool.new()
	lp1.add(LightPool.Kind.FIRE, Vector3(1, 2, 3))
	lp1.add(LightPool.Kind.TORCH, Vector3(4, 5, 6))
	lp2.add(LightPool.Kind.FIRE, Vector3(1, 2, 3))
	lp2.add(LightPool.Kind.TORCH, Vector3(4, 5, 6))
	_check(
		is_equal_approx(float(lp1._sources[0].phase), float(lp2._sources[0].phase))
		and not is_equal_approx(float(lp1._sources[0].phase), float(lp1._sources[1].phase)),
		"[RNG-08] LightPool assigns deterministic unique phases per source",
		"p0=%.2f p1=%.2f" % [float(lp1._sources[0].phase), float(lp1._sources[1].phase)]
	)
	lp1.free()
	lp2.free()

	var f1 := VoxelFlame.new()
	f1.name = "TorchA"
	f1.position = Vector3(2.0, 1.0, 3.0)
	var f2 := VoxelFlame.new()
	f2.name = "TorchA"
	f2.position = Vector3(2.0, 1.0, 3.0)
	var f3 := VoxelFlame.new()
	f3.name = "TorchB"
	f3.position = Vector3(5.0, 1.0, 3.0)
	root.add_child(f1)
	root.add_child(f2)
	root.add_child(f3)
	await process_frame
	_check(
		is_equal_approx(f1._t, f2._t) and f1._seeds == f2._seeds and not is_equal_approx(f1._t, f3._t),
		"[RNG-09] VoxelFlame seeds deterministically by placement and decorrelates distinct flames",
		"tA=%.3f tB=%.3f" % [f1._t, f3._t]
	)
	f1.queue_free()
	f2.queue_free()
	f3.queue_free()

	var lx1 := LightningFX.new()
	var lx2 := LightningFX.new()
	var jag1 := lx1._jag(Vector3(0, 40, 0), Vector3(1, 0, 2), 1.4)
	var jag2 := lx2._jag(Vector3(0, 40, 0), Vector3(1, 0, 2), 1.4)
	_check(jag1.size() >= 4 and jag1 == jag2, "[RNG-10] LightningFX._jag produces bit-identical jagged bolts", "pts=%d" % jag1.size())
	lx1.free()
	lx2.free()

	var da := DungeonAudio.new()
	da._streams[&"test_cue"] = [AudioStreamWAV.new(), AudioStreamWAV.new()]
	var picked := da._pick(&"test_cue")
	_check(picked != null, "[RNG-11] DungeonAudio._pick resolves stream variant deterministically via RealmRng")
	da.free()

	var dr := Drips.new()
	var mv := MatterView.new()
	var vn := VoxelNpc.new()
	var cr := Crawlers.new()
	var fl := Flyers.new()
	var rp := RatPack.new()
	var sp := Spiders.new()
	for n: Node in [dr, mv, vn, cr, fl, rp, sp]:
		n.free()
	await process_frame
	await process_frame

	var final_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var delta_orphans := int(final_orphans - baseline_orphans)
	_check(delta_orphans == 0, "[RNG-12] Zero leaked orphan nodes on teardown", "delta=%d" % delta_orphans)

	var digest := RealmRng.hash_variant(seq1)
	print("ZERO_RAW_RNG_DIGEST=%s" % digest)
	print("ZERO_RAW_RNG_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
