extends SceneTree
## Headless verification of the exported-EXE flow probe (res://scenes/release_flow_probe.gd).
##
## Run headless (core list, tools/ci/run_godot_headless_ci.ps1):
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/release_smoke/test_release_flow_probe.gd
##
## Section 1 (pure): argument parsing, the output line format, and that the probe never prints a word the
##   exported-EXE log gate counts.
## Section 2 (inert in normal play): a launcher started without `--flow-probe` gets no probe node.
## Section 3 (live): the probe walks title -> New Journey -> Living Valley -> save -> title -> Continue ->
##   Living Valley -> title through the real launcher with throwaway saves and prefs folders; every step passes,
##   and teardown leaves 0 orphan nodes.
## Exit code 0 when every gate passes.

const SCENE_LAUNCHER := "res://scenes/launcher.tscn"
const ProbeT := preload("res://scenes/release_flow_probe.gd")

var _passed := 0
var _failed := 0
var _temp_root := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(tag: String, ok: bool, msg: String, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("  [PASS][%s] %s %s" % [tag, msg, detail])
	else:
		_failed += 1
		print("  [FAIL][%s] %s %s" % [tag, msg, detail])
		printerr("  [FAIL][%s] %s %s" % [tag, msg, detail])


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _make_temp_dir(tag: String) -> String:
	var p := _temp_root.path_join(tag)
	DirAccess.make_dir_recursive_absolute(p)
	return p


func _new_launcher(saves: String, prefs: String) -> Node:
	var packed := ResourceLoader.load(SCENE_LAUNCHER) as PackedScene
	if packed == null:
		return null
	var l: Node = packed.instantiate()
	l.set("parse_cli_on_ready", false)
	l.set("auto_quit_on_exit", false)
	l.set("enable_menu_backdrop", false)
	l.set("saves_root", saves)
	l.set("prefs_dir", prefs)
	l.set("slot", 0)
	return l


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- EXPORTED-EXE FLOW PROBE (headless)")
	print("==========================================================================")
	# One folder per process: user:// is shared by every checkout of the project, so two runs at once must not
	# delete each other's saves.
	_temp_root = ProjectSettings.globalize_path("user://flow_probe_test_tmp_%d" % OS.get_process_id())
	_rm_tree(_temp_root)
	DirAccess.make_dir_recursive_absolute(_temp_root)
	await _frames(2)
	var base_orphans := _orphans()

	_section_1_pure()
	await _section_2_inert()
	await _section_3_live()

	_rm_tree(_temp_root)
	await _frames(4)
	var end_orphans := _orphans() - base_orphans
	_gate("FP12", end_orphans == 0, "the whole test leaves 0 orphan nodes", "orphans=%d" % end_orphans)

	print("==========================================================================")
	print("FLOW_PROBE_TEST_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


func _section_1_pure() -> void:
	print("\n== 1. Arguments and output format")
	var off: Dictionary = ProbeT.parse_args(PackedStringArray(["--scene", "valley", "--continue"]))
	var on: Dictionary = ProbeT.parse_args(PackedStringArray(["--flow-probe", "--flow-probe-settle=2.5", "--flow-probe-timeout=90"]))
	var bad: Dictionary = ProbeT.parse_args(PackedStringArray(["--flow-probe", "--flow-probe-settle=abc", "--flow-probe-timeout=-4"]))
	_gate("FP01", not bool(off["enabled"]) and is_equal_approx(float(off["settle_s"]), ProbeT.DEFAULT_SETTLE_S),
		"without --flow-probe the probe is off and keeps its defaults")
	_gate("FP02", bool(on["enabled"]) and is_equal_approx(float(on["settle_s"]), 2.5) and is_equal_approx(float(on["step_timeout_s"]), 90.0),
		"--flow-probe, --flow-probe-settle and --flow-probe-timeout are read", str(on))
	_gate("FP03", bool(bad["enabled"]) and is_equal_approx(float(bad["settle_s"]), ProbeT.DEFAULT_SETTLE_S) and float(bad["step_timeout_s"]) >= 5.0,
		"malformed values fall back to the default or the floor", str(bad))

	var step_line: String = ProbeT.format_step_line("save", false, 1.5, "SCRIPT ERROR: x\nFATAL crash; Cannot load y; ERROR: z")
	var counted := RegEx.new()
	counted.compile("(?i)(SCRIPT ERROR|Parse Error|FATAL|CRASH|Assertion failed|Failed to load resource|Cannot load|ERROR)")
	_gate("FP04", step_line.begins_with("REALM_FLOW_PROBE step=save status=FAIL seconds=1.5") and counted.search(step_line) == null and step_line.find("\n") == -1,
		"a step line is one line and never carries a word the log gate counts", step_line)
	var pass_line: String = ProbeT.format_result_line(8, 8, "")
	var fail_line: String = ProbeT.format_result_line(3, 8, "save")
	_gate("FP05", pass_line == "REALM_FLOW_PROBE_RESULT PASS steps=8/8 failed_step=none" and fail_line == "REALM_FLOW_PROBE_RESULT FAIL steps=3/8 failed_step=save",
		"the result line reads PASS only when every step passed", "%s | %s" % [pass_line, fail_line])
	var steps: Array[String] = ProbeT.STEPS
	_gate("FP06", steps == ["title", "new_journey", "valley_ready", "player_keys", "save", "return_to_title", "continue", "valley_restored", "final_title"],
		"the walk is title -> New Journey -> valley -> save -> title -> Continue -> valley -> title")


func _section_2_inert() -> void:
	print("\n== 2. Inert in normal play")
	var l := _new_launcher(_make_temp_dir("inert_saves"), _make_temp_dir("inert_prefs"))
	if l == null:
		_gate("FP07", false, "launcher.tscn instantiates")
		return
	root.add_child(l)
	await _frames(6)
	var none_attached := l.get_node_or_null("ReleaseFlowProbe") == null
	var direct: Node = ProbeT.attach_if_requested(l, PackedStringArray(["--scene", "valley"]))
	_gate("FP07", none_attached and direct == null and l.get_node_or_null("ReleaseFlowProbe") == null,
		"a launcher started without --flow-probe has no probe, and attach_if_requested() adds none")
	l.queue_free()
	await _frames(6)


func _section_3_live() -> void:
	print("\n== 3. Live walk through the real launcher")
	var before := _orphans()
	var l := _new_launcher(_make_temp_dir("live_saves"), _make_temp_dir("live_prefs"))
	if l == null:
		_gate("FP08", false, "launcher.tscn instantiates")
		return
	root.add_child(l)
	await _frames(6)
	var probe: Node = ProbeT.attach_if_requested(l, PackedStringArray(["--flow-probe", "--flow-probe-settle=1", "--flow-probe-timeout=300"]))
	_gate("FP08", probe != null and probe.get_parent() == l, "with --flow-probe the launcher gets one probe node")
	if probe == null:
		l.queue_free()
		await _frames(6)
		return
	probe.set("quit_on_finish", false)
	var report: Dictionary = await probe.finished
	var steps: Array = report.get("steps", [])
	var summary: Array[String] = []
	for s: Dictionary in steps:
		summary.append("%s=%s" % [String(s["step"]), "ok" if bool(s["ok"]) else "FAIL(%s)" % String(s["detail"])])
	_gate("FP09", bool(report.get("ok", false)) and int(report.get("passed", 0)) == ProbeT.STEPS.size(),
		"every step of the walk passes", ", ".join(summary))
	var saves_dir := String(l.get("saves_root"))
	var found_save := false
	for f: String in DirAccess.get_files_at(saves_dir):
		if f.ends_with(".rlmsav"):
			found_save = true
	if not found_save:
		for sub: String in DirAccess.get_directories_at(saves_dir):
			for f2: String in DirAccess.get_files_at(saves_dir.path_join(sub)):
				if f2.ends_with(".rlmsav"):
					found_save = true
	_gate("FP10", found_save, "the save went to the throwaway saves folder, never the player's own", saves_dir)
	var back_on_title := String(l.get("active_scene_id")) == "menu" and l.get("active_world") == null
	_gate("FP11", back_on_title, "the walk ends on the title with no world loaded")
	l.queue_free()
	await _frames(8)
	var leaked := _orphans() - before
	if leaked != 0:
		print("  (info) orphans right after the live walk: %d" % leaked)
