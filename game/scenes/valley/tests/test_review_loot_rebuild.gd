extends SceneTree
## Bandit loot after the encounters are built again (quick load, hamlet travel): drop ids restart at 1, and what lies on a
## body belongs to that body (LootBody on the loot record), so a new body under an old id is a new find, and a body gone
## through once is empty.
##   godot --headless --path game --script res://scenes/valley/tests/test_review_loot_rebuild.gd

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
	_run.call_deferred()


func _run() -> void:
	print("=== review: bandit loot after an encounter rebuild ===")
	await process_frame
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 0})
	var led := s.m9_world.item_ledger
	var ce := ValleyCombatEncounters.new()
	root.add_child(ce)
	ce.build_encounters(null, 7, false)
	var sizes: Array[int] = []
	var ids: Array[String] = []
	for round in 2:
		var bandit: Dictionary = ce._targets_by_id.get("bandit_skirmisher", {}) as Dictionary
		var did := String(ce._spawn_loot_drop(bandit).get("id", ""))
		ids.append(did)
		var rec := ce.loot_record(did)
		var body := LootBody.of_drop(s, rec)
		var n0 := led.list_items(0).size()
		var got := body.take_all(0)
		ce.pickup_loot_drop(did)
		sizes.append(led.list_items(0).size() - n0)
		_ok(int(got["count"]) >= 1 and sizes[-1] == int(got["count"]), "body %d: his things are in the pack once" % (round + 1), str(got["names"]))
		_ok(ce.loot_record(did).is_empty() and not bool(ce.pickup_loot_drop(did).get("ok", true)) and int(body.take_all(0)["count"]) == 0, "and there is nothing more on him")
		ce.build_encounters(null, 7, false)
	_ok(ids[0] == ids[1], "the rebuilt encounters reuse the drop id (the case under test)", str(ids))
	ce.prepare_for_teardown()
	ce.queue_free()
	s.release()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok(orphans <= 0, "no orphan nodes", "delta=%d" % orphans)
	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
