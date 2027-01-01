extends SceneTree
## WS8 gate: the Sunken Vault scene (scenes/dungeon/dungeon.gd) carries the shared HUD and orchestrator.
##   H1  dungeon.gd mounts a WorldHudOrchestrator bound to a per-slot session, quest log and ledger.
##   H2  A hub screen opened over the vault stops the walker; closing it lets him walk on.
##   H3  Teardown leaves no orphan nodes.
##
## Run headless (generates the vault, about 30 s):
##   godot --headless --path game --script res://scenes/dungeon/tests/test_ws8_vault_hud.gd

const DungeonSceneT := preload("res://scenes/dungeon/dungeon.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8 SUNKEN VAULT HUD GATES ===")
	await process_frame
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var d = DungeonSceneT.new()
	d.use_disk_cache = false
	root.add_child(d)
	for _i in 3:
		await process_frame

	var hud: WorldHudOrchestrator = d.vault_hud
	var ctx: Dictionary = d.vault_hud_ctx
	var ql: PlayerQuestLog = ctx.get("quest_log", null)
	var quests_n := 0
	if ql != null:
		quests_n = (ql.ensure_slot(d.local_slot).get("accepted", {}) as Dictionary).size()
	_gate("H1", hud != null and hud.get_parent() == d and ctx.get("session", null) is GameSession
			and ctx.get("ledger", null) != null and ql != null and quests_n > 0,
		"The Sunken Vault mounts the shared WorldHudOrchestrator, bound to a per-slot session, quest log and ledger",
		"hud=%s quests=%d" % [str(hud != null), quests_n])

	# Walk, then open the journal over the vault.
	d._toggle_walk()
	var walking_before: bool = d._walking
	var old := hud.onboarding_overlay.get_current_beat(d.local_slot) if hud != null else {"title": "no HUD"}
	_gate("H1b", old.is_empty(), "no arrival card down here", str(old.get("title", "")))
	var opened := hud.open_screen(&"journal") if hud != null else false
	await process_frame
	var stopped: bool = not d._walking
	if hud != null:
		hud.close_screens()
	await process_frame
	var resumed: bool = d._walking
	_gate("H2", walking_before and opened and stopped and resumed,
		"A hub screen over the vault stops the walker, and closing it lets him walk on",
		"walking=%s opened=%s stopped=%s resumed=%s" % [str(walking_before), str(opened), str(stopped), str(resumed)])

	d.prepare_for_teardown()
	root.remove_child(d)
	d.free()
	for _i in 4:
		await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("H3", orphans <= 0, "Teardown leaves no orphan nodes", "orphans=%d" % orphans)

	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)
