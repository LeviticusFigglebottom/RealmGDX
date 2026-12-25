extends SceneTree
## TM09 side fix: RealmLauncher.ensure_core_initialized() checks the input actions against the input registry's own
## count (data/input/actions.json), not a hardcoded number (it said 122 while the registry had 124).
##   CI01  registry_action_count() is the number of actions in actions.json (read here independently), > 0
##   CI02  ensure_core_initialized() is ok, and its action_count equals the registry's count
##   CI03  every registry action is registered in the InputMap
##   CI04  control: a binder that lost one action no longer passes the check
##
##   godot --headless --path game --script res://scenes/tests/test_core_init_counts.gd

const LauncherT := preload("res://scenes/launcher.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] [%s] %s%s" % ["PASS" if cond else "FAIL", gid, title, ("" if detail == "" else " -- " + detail)])


func _run() -> void:
	print("REALMGDX -- TM09 CORE INIT COUNTS")
	var f := FileAccess.open(DataRoot.path(InputBinder.ACTIONS_REL_PATH), FileAccess.READ)
	var raw: Variant = JSON.parse_string(f.get_as_text()) if f != null else null
	var file_n: int = ((raw as Dictionary).get("actions", []) as Array).size() if raw is Dictionary else -1
	var reg_n := LauncherT.registry_action_count()
	_gate("CI01", reg_n > 0 and reg_n == file_n, "registry_action_count() is the registry's own count",
		"registry=%d actions.json=%d" % [reg_n, file_n])

	var tmp := OS.get_user_data_dir().path_join("tm09_core_init_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(tmp)
	var l: RealmLauncher = LauncherT.new()
	l.prefs_dir = tmp
	l.slot = 0
	var r: Dictionary = l.ensure_core_initialized()
	_gate("CI02", bool(r.get("ok", false)) and int(r.get("action_count", 0)) == reg_n,
		"ensure_core_initialized() is ok with the registry's count", "ok=%s actions=%d prefs=%d" % [
			str(r.get("ok", false)), int(r.get("action_count", 0)), int(r.get("pref_count", 0))])
	var mapped := 0
	for rec: Dictionary in l.input_binder.actions_ordered:
		if InputMap.has_action(StringName(String(rec["id"]))):
			mapped += 1
	_gate("CI03", mapped == reg_n, "every registry action is in the InputMap", "%d/%d" % [mapped, reg_n])

	l.input_binder.actions_ordered.pop_back()
	var r2: Dictionary = l.ensure_core_initialized()
	_gate("CI04", not bool(r2.get("ok", true)), "control: one action short fails the check",
		"ok=%s actions=%d" % [str(r2.get("ok", true)), int(r2.get("action_count", 0))])
	l.free()
	for fn in DirAccess.get_files_at(tmp):
		DirAccess.remove_absolute(tmp.path_join(fn))
	DirAccess.remove_absolute(tmp)
	print("TM09_CORE_INIT_COUNTS_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
