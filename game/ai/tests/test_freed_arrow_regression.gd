extends SceneTree
## Regression: an enemy arrow frees itself when its lodge time ends, while ValleyCombatEncounters still holds a record
## of it. The old code cast the record's node before checking it ("Trying to cast a freed object", every tick: 8,177
## times in the Phase 0 capture run, plus prepare_for_teardown). Headless:
##   godot --headless --path game --script res://ai/tests/test_freed_arrow_regression.gd

const _Log := preload("res://ai/tests/ai_test_log.gd")

var _passed := 0
var _failed := 0


func _ok(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("=== AI: freed enemy arrow regression ===")
	var logger := _Log.new()
	OS.add_logger(logger)
	await process_frame
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var ce := ValleyCombatEncounters.new()
	root.add_child(ce)
	ce.build_encounters(null, 7, false)
	var marksman: Dictionary = ce._targets_by_id.get("bandit_marksman", {}) as Dictionary
	_ok(not marksman.is_empty(), "the marksman exists without a world or visuals")

	var player_pos: Vector3 = (marksman["pos"] as Vector3) + Vector3(0.0, 0.0, 14.0)
	for i in 3:
		ce._fire_marksman_arrow(marksman, player_pos)
	_ok(ce._enemy_arrows.size() == 3, "three arrows are tracked", "tracked=%d" % ce._enemy_arrows.size())

	# 1. An arrow freed at once (free), one queued (queue_free), one left alive.
	var a0: Node = ce._enemy_arrows[0]["node"]
	var a1: Node = ce._enemy_arrows[1]["node"]
	a0.get_parent().remove_child(a0)
	a0.free()
	a1.queue_free()
	var res: Variant = ce.tick_encounters(0.016, player_pos + Vector3(40.0, 0.0, 0.0), false, false)
	_ok(res is Dictionary and (res as Dictionary).has("active_ai"), "tick_encounters returns after an arrow was freed")
	_ok(ce._enemy_arrows.size() == 1, "dead arrow records are dropped", "tracked=%d" % ce._enemy_arrows.size())
	await process_frame

	# 2. Many ticks with only dead records: nothing may be raised.
	ce._enemy_arrows.append({"node": a1, "attacker_id": "bandit_marksman"})   # a1 is freed by now
	for i in 240:
		ce.tick_encounters(0.016, player_pos + Vector3(40.0, 0.0, 0.0), false, false)
	_ok(logger.error_count() == 0, "240 ticks raise no engine or script error", logger.first_errors())

	# 3. The arrow that expires by its own timer (the case the game hits).
	ce._fire_marksman_arrow(marksman, player_pos)
	var live: RangedArrowProjectile = ce._enemy_arrows[ce._enemy_arrows.size() - 1]["node"]
	live.lodge_at(live.position, Vector3.UP, null, "wood", false)
	live.lodge_timer = 0.01
	for i in 30:
		await physics_frame
		ce.tick_encounters(0.016, player_pos + Vector3(40.0, 0.0, 0.0), false, false)
	_ok(not is_instance_valid(live), "a lodged arrow frees itself when its time ends")
	_ok(logger.error_count() == 0, "ticking past a self-freed arrow raises nothing", logger.first_errors())

	# 4. Teardown with a dead record still in the list.
	ce._enemy_arrows.append({"node": a1, "attacker_id": "bandit_marksman"})
	ce.prepare_for_teardown()
	_ok(logger.error_count() == 0, "prepare_for_teardown with a dead record raises nothing", logger.first_errors())
	ce.queue_free()
	RangedArrowProjectile.clear_lodged_pool(true)
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok(orphans == 0, "no orphan nodes", "delta=%d" % orphans)

	OS.remove_logger(logger)
	print("AI_FREED_ARROW_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
