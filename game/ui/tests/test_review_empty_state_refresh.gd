extends SceneTree
## Review (b-review, finding F6, lead INBOX_B 08:30): a live refresh of the Companions page logged 16 "Lambda
## capture ... was freed" errors. HubPage.empty_state deferred a settle lambda that captured the empty state's nodes;
## a refresh freed them before the deferred call ran. The settle now holds the box by WeakRef. Headless:
##   godot --headless --path game --script res://ui/tests/test_review_empty_state_refresh.gd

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
	_run.call_deferred()


func _run() -> void:
	print("=== review: hub page empty states survive a live refresh ===")
	var logger := _Log.new()
	OS.add_logger(logger)
	await process_frame
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var prog := ProgressionWorld.new(7)
	prog.on_join_slot(0, 1001, 0)
	var scr := CompanionsPropertyScreen.new()
	root.add_child(scr)
	scr.bind(0, prog)
	await process_frame
	await process_frame
	var empties := scr.find_children("EmptyState", "", true, false).size()
	_ok(empties > 0, "the empty Companions page shows empty states", "empty states=%d" % empties)
	# Live refreshes, as the hub does while the page is open: each re-renders the panes in the same frame.
	for i in 4:
		scr.refresh()
		await process_frame
	await process_frame
	var lambda_errs := 0
	for e: String in logger.errors:
		if e.contains("Lambda capture") or e.contains("was freed"):
			lambda_errs += 1
	_ok(lambda_errs == 0, "a live refresh logs no freed-lambda-capture errors", "%d: %s" % [lambda_errs, logger.first_errors(2)])
	_ok(logger.error_count() == 0, "and no other error", logger.first_errors(3))
	# A refresh and, in the same frame, the page freed (the hub closing it, the valley torn down): the settle each
	# new empty state deferred must not run on freed nodes.
	scr.refresh()
	scr.free()
	await process_frame
	await process_frame
	lambda_errs = 0
	for e: String in logger.errors:
		if e.contains("Lambda capture") or e.contains("was freed"):
			lambda_errs += 1
	_ok(lambda_errs == 0, "a refresh right before the page is freed logs no freed-lambda-capture errors",
		"%d: %s" % [lambda_errs, logger.first_errors(2)])
	OS.remove_logger(logger)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok(orphans <= 0, "no orphan nodes", "delta=%d" % orphans)
	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
