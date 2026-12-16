extends SceneTree
## Review (b-review, finding F1): ValleyEconomyBinding keyed awarded bandit loot by the drop id, but
## ValleyCombatEncounters numbers its drops from 1 again on every build_encounters (quick load, hamlet travel).
## The first drop after a rebuild reused an awarded id and its loot was never put in the ledger.
## Headless:
##   godot --headless --path game --script res://scenes/valley/tests/test_review_loot_rebuild.gd

var _passed := 0
var _failed := 0


class CountingBinding extends ValleyEconomyBinding:
	var awards: Array = []

	func award_bandit_loot(slot: int, drop: Dictionary) -> Dictionary:
		awards.append([slot, String(drop.get("id", ""))])
		return {"ok": false}


class Host extends Node:
	var combat_encounters: ValleyCombatEncounters = null
	var local_slot := 0
	var session = null


func _ok(cond: bool, label: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func _kill_and_pick(ce: ValleyCombatEncounters, lo: WeaponLoadoutController) -> String:
	var bandit: Dictionary = ce._targets_by_id.get("bandit_skirmisher", {}) as Dictionary
	var info: Dictionary = ce._spawn_loot_drop(bandit)
	var did := String(info.get("id", ""))
	ce.pickup_loot_drop(did, lo)
	return did


func _run() -> void:
	print("=== review: bandit loot after an encounter rebuild ===")
	await process_frame
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var host := Host.new()
	root.add_child(host)
	var ce := ValleyCombatEncounters.new()
	host.add_child(ce)
	host.combat_encounters = ce
	ce.build_encounters(null, 7, false)
	var b := CountingBinding.new()
	b.host = host
	host.add_child(b)
	ce.loot_dropped.connect(b._on_loot_dropped)
	var lo := WeaponLoadoutController.new(0)

	var id1 := _kill_and_pick(ce, lo)
	b._poll_loot()
	_ok(b.awards.size() == 1, "the first picked-up drop is awarded once", str(b.awards))
	b._poll_loot()
	_ok(b.awards.size() == 1, "polling again does not award it twice", str(b.awards))

	# Quick load / hamlet travel: the same encounters node is built again and its drop ids restart.
	ce.build_encounters(null, 7, false)
	var id2 := _kill_and_pick(ce, lo)
	_ok(id1 == id2, "the rebuilt encounters reuse the drop id (the case under test)", "%s / %s" % [id1, id2])
	b._poll_loot()
	_ok(b.awards.size() == 2, "the first drop after a rebuild is awarded too", str(b.awards))
	b._poll_loot()
	_ok(b.awards.size() == 2, "and only once", str(b.awards))

	ce.prepare_for_teardown()
	host.queue_free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok(orphans <= 0, "no orphan nodes", "delta=%d" % orphans)
	print("RESULT: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
