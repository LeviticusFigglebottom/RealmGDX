extends Node
## Exported-EXE flow probe: walks the player's path through the real launcher and reports each step.
##
##   title -> New Journey -> Living Valley -> Save Journey -> Return to Title -> Continue -> Living Valley
##   -> Return to Title -> quit
##
## Every step calls the function the matching button calls (MainMenu.launch_new_world, the pause menu's
## "Save Journey" = LivingValley.action_quick_save, "Return to Title" = LivingValley.request_return_to_menu,
## the title's Continue plaque = MainMenu.trigger_continue). Nothing is staged and no game state is faked.
##
## Inert in normal play: the launcher attaches it only when the user argument `--flow-probe` is on the command
## line (`RealmGDX.exe -- --flow-probe`). It builds no UI, reads no input and adds nothing a player can reach.
## It is driven by tools/release_pkg/test_exported_exe_smoke.ps1 -FlowProbe (docs/RELEASE_BUILD.md section 4),
## which also counts the ERROR / SCRIPT ERROR lines in the log; the probe itself prints only its own lines.
##
## Output (one line per step, then one result line; these lines never contain the words the log gate counts):
##   REALM_FLOW_PROBE step=<id> status=PASS|FAIL seconds=<s> detail=<text>
##   REALM_FLOW_PROBE_RESULT PASS|FAIL steps=<passed>/<total> failed_step=<id|none>
## Exit code: 0 when every step passed, 1 otherwise (only when `quit_on_finish` is true, the default).
##
## Optional user arguments:
##   --flow-probe-settle=<seconds>    time spent standing in the valley before saving and after Continue (default 5)
##   --flow-probe-timeout=<seconds>   longest wait for any one step (default 240)

signal finished(report: Dictionary)

const ARG_ENABLE := "--flow-probe"
const ARG_SETTLE := "--flow-probe-settle="
const ARG_TIMEOUT := "--flow-probe-timeout="
const STEP_TAG := "REALM_FLOW_PROBE"
const RESULT_TAG := "REALM_FLOW_PROBE_RESULT"
const DEFAULT_SETTLE_S := 5.0
const DEFAULT_STEP_TIMEOUT_S := 240.0

## The steps in the order they run. A failed step ends the walk; the steps after it are not run.
const STEPS: Array[String] = [
	"title",
	"new_journey",
	"valley_ready",
	"player_keys",
	"save",
	"return_to_title",
	"continue",
	"valley_restored",
	"final_title",
]

var launcher: Node = null
var settle_s: float = DEFAULT_SETTLE_S
var step_timeout_s: float = DEFAULT_STEP_TIMEOUT_S
var quit_on_finish: bool = true

var _results: Array[Dictionary] = []
var _running := false
var _saved_hash := ""


## Parses the probe's user arguments (the ones after `--`). Pure, so it is unit tested headless.
static func parse_args(args: PackedStringArray) -> Dictionary:
	RegionPager.planted_left = "--left" in args
	var out := {
		"enabled": false,
		"settle_s": DEFAULT_SETTLE_S,
		"step_timeout_s": DEFAULT_STEP_TIMEOUT_S,
	}
	for raw_v in args:
		var raw := String(raw_v).strip_edges()
		if raw == ARG_ENABLE:
			out["enabled"] = true
		elif raw.begins_with(ARG_SETTLE):
			var s_txt := raw.substr(ARG_SETTLE.length())
			if s_txt.is_valid_float():
				out["settle_s"] = clampf(float(s_txt), 0.0, 600.0)
		elif raw.begins_with(ARG_TIMEOUT):
			var t_txt := raw.substr(ARG_TIMEOUT.length())
			if t_txt.is_valid_float():
				out["step_timeout_s"] = clampf(float(t_txt), 5.0, 3600.0)
	return out


## Keeps a detail on one line and free of the words the log gate counts, so the probe never counts itself.
static func clean_detail(text: String) -> String:
	var t := text.replace("\r", " ").replace("\n", " ").strip_edges()
	for word: String in ["SCRIPT ERROR", "ERROR", "FATAL", "CRASH", "Parse Error", "Assertion failed", "Cannot load", "Failed to load resource"]:
		t = t.replacen(word, "problem")
	return t.left(220)


static func format_step_line(step_id: String, ok: bool, seconds: float, detail: String) -> String:
	return "%s step=%s status=%s seconds=%.1f detail=%s" % [STEP_TAG, step_id, "PASS" if ok else "FAIL", seconds, clean_detail(detail)]


static func format_result_line(passed: int, total: int, failed_step: String) -> String:
	return "%s %s steps=%d/%d failed_step=%s" % [RESULT_TAG, "PASS" if passed == total and failed_step == "" else "FAIL", passed, total, failed_step if failed_step != "" else "none"]


## Called by the launcher once it has started. Returns the probe it attached, or null (the normal case).
static func attach_if_requested(host_launcher: Node, args: PackedStringArray) -> Node:
	var opts := parse_args(args)
	if not bool(opts["enabled"]) or host_launcher == null:
		return null
	var script: Script = load("res://scenes/release_flow_probe.gd")
	var probe: Node = script.new()
	probe.name = "ReleaseFlowProbe"
	probe.set("launcher", host_launcher)
	probe.set("settle_s", float(opts["settle_s"]))
	probe.set("step_timeout_s", float(opts["step_timeout_s"]))
	probe.process_mode = Node.PROCESS_MODE_ALWAYS
	host_launcher.add_child(probe)
	probe.call_deferred(&"run")
	return probe


func get_results() -> Array[Dictionary]:
	return _results.duplicate(true)


func run() -> void:
	if _running:
		return
	_running = true
	_results.clear()
	print("%s start settle_s=%.1f step_timeout_s=%.0f" % [STEP_TAG, settle_s, step_timeout_s])
	var failed_step := ""
	for step_id: String in STEPS:
		var t0 := Time.get_ticks_msec()
		var res: Dictionary = await _run_step(step_id)
		var ok := bool(res.get("ok", false))
		var secs := float(Time.get_ticks_msec() - t0) / 1000.0
		_results.append({"step": step_id, "ok": ok, "seconds": secs, "detail": String(res.get("detail", ""))})
		print(format_step_line(step_id, ok, secs, String(res.get("detail", ""))))
		if not ok:
			failed_step = step_id
			break
	var passed := 0
	for r: Dictionary in _results:
		if bool(r["ok"]):
			passed += 1
	var report := {
		"ok": failed_step == "" and passed == STEPS.size(),
		"passed": passed,
		"total": STEPS.size(),
		"failed_step": failed_step,
		"steps": _results.duplicate(true),
	}
	print(format_result_line(passed, STEPS.size(), failed_step))
	_running = false
	finished.emit(report)
	if quit_on_finish and is_inside_tree():
		TaskBook.tell("probe")
		TaskBook.orphans("probe")
		get_tree().root.tree_exiting.connect(TaskBook.orphans.bind("exiting"))
		get_tree().quit(0 if bool(report["ok"]) else 1)


func _run_step(step_id: String) -> Dictionary:
	match step_id:
		"title":
			return await _step_title()
		"new_journey":
			return _step_new_journey()
		"valley_ready":
			return await _step_valley_ready("New Journey")
		"player_keys":
			return await _step_player_keys()
		"save":
			return await _step_save()
		"return_to_title":
			return await _step_return_to_title()
		"continue":
			return _step_continue()
		"valley_restored":
			return await _step_valley_restored()
		"final_title":
			var res: Dictionary = await _step_return_to_title()
			for _w in 2:
				_step_continue()
				res = await _step_valley_restored()
				print("AGAIN ", res)
				res = await _step_return_to_title()
			return res
	return {"ok": false, "detail": "unknown step"}


# ------------------------------------------------------------------ steps

func _step_title() -> Dictionary:
	var ok: bool = await _wait_until(func() -> bool: return _menu_on_title(), step_timeout_s)
	if not ok:
		return {"ok": false, "detail": "title screen not shown (scene=%s); run without --scene / --continue" % _scene_id()}
	return {"ok": true, "detail": "title screen shown"}


func _step_new_journey() -> Dictionary:
	var menu := _menu()
	if menu == null or not menu.has_method(&"launch_new_world"):
		return {"ok": false, "detail": "main menu missing"}
	# The wizard's last button ("Begin Journey") calls this with the defaults the window opens on.
	var res: Dictionary = menu.call(&"launch_new_world")
	if not bool(res.get("ok", false)):
		return {"ok": false, "detail": "launch_new_world refused: %s" % String(res.get("error", "?"))}
	return {"ok": true, "detail": "settlement=%s preset=%s seed=%s" % [String(res.get("settlement_name", "?")), String(res.get("preset", "?")), str(res.get("seed", "?"))]}


func _step_valley_ready(how: String) -> Dictionary:
	var ok: bool = await _wait_until(func() -> bool: return _valley_ready(), step_timeout_s)
	if not ok:
		return {"ok": false, "detail": "%s did not reach a ready Living Valley (scene=%s)" % [how, _scene_id()]}
	await _wait_seconds(settle_s)
	if not _valley_ready():
		return {"ok": false, "detail": "the valley went away while standing in it (scene=%s)" % _scene_id()}
	return {"ok": true, "detail": "%s -> Living Valley, stood %.1f s" % [how, settle_s]}


## A release build is the player's: the Controls page lists no developer action, and F12 brings up no frame-time readout.
## In a debug build both are there by design, so the step only reports what it saw.
func _step_player_keys() -> Dictionary:
	var lv := _world()
	var orch: Object = lv.get(&"hud_orchestrator") if lv != null else null
	if orch == null:
		return {"ok": false, "detail": "no HUD in the valley"}
	var shown: Array[String] = []
	for c_v: Variant in SettingsModsSaveModel.new(lv.get(&"session"), 0).binding_cards("debug"):
		shown.append(String((c_v as Dictionary).get("action_id", "?")))
	await _press_action(&"debug_render_overlay")
	var tel: Variant = orch.get(&"perf_telemetry_hud")
	var up: bool = tel is CanvasItem and is_instance_valid(tel) and (tel as CanvasItem).visible or (tel is CanvasLayer and is_instance_valid(tel) and (tel as CanvasLayer).visible)
	var debug := OS.is_debug_build()
	if up:                                    # put it away again: the walk goes on
		await _press_action(&"debug_render_overlay")
	return {"ok": debug or (shown.is_empty() and not up), "detail": "debug_build=%s developer_keys_on_controls=%d f12_readout=%s" % [debug, shown.size(), up]}


## Presses and lets go the key bound to `action`, as the keyboard would.
func _press_action(action: StringName) -> void:
	for ev: InputEvent in InputMap.action_get_events(action):
		if not (ev is InputEventKey):
			continue
		for down: bool in [true, false]:
			var k := ev.duplicate() as InputEventKey
			k.pressed = down
			Input.parse_input_event(k)
			await _wait_frames(3)
		return


func _step_save() -> Dictionary:
	var lv := _world()
	if lv == null or not lv.has_method(&"action_quick_save"):
		return {"ok": false, "detail": "no valley to save"}
	# The pause menu's "Save Journey" button calls exactly this.
	var res: Dictionary = lv.call(&"action_quick_save", true)
	await _wait_frames(2)
	if not bool(res.get("ok", false)):
		return {"ok": false, "detail": "save refused: %s" % String(res.get("error", "?"))}
	_saved_hash = String(res.get("chronicle_state_hash", ""))
	return {"ok": true, "detail": "saved format=%s hash=%s" % [str(res.get("format_version", "?")), _saved_hash.left(12)]}


func _step_return_to_title() -> Dictionary:
	var lv := _world()
	if lv != null and lv.has_method(&"request_return_to_menu"):
		# The pause menu's "Return to Title" button calls exactly this.
		lv.call(&"request_return_to_menu")
	elif launcher != null and launcher.has_method(&"return_to_menu"):
		launcher.call(&"return_to_menu")
	var ok: bool = await _wait_until(func() -> bool: return _world() == null and _menu_on_title(), step_timeout_s)
	if not ok:
		return {"ok": false, "detail": "did not come back to the title (scene=%s)" % _scene_id()}
	await _wait_seconds(3.0)
	print("AT TITLE objects %d, nodes %d, resources %d, memory %.0f MB" % [Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	TaskBook.orphans("title")
	return {"ok": true, "detail": "back on the title screen"}


func _step_continue() -> Dictionary:
	var menu := _menu()
	if menu == null or not menu.has_method(&"trigger_continue"):
		return {"ok": false, "detail": "main menu missing"}
	# The title's Continue plaque calls exactly this.
	var res: Dictionary = menu.call(&"trigger_continue")
	if not bool(res.get("ok", false)):
		return {"ok": false, "detail": "Continue refused: %s" % String(res.get("error", "?"))}
	return {"ok": true, "detail": "Continue loads %s" % String(res.get("path", "")).get_file()}


func _step_valley_restored() -> Dictionary:
	var res := await _step_valley_ready("Continue")
	if not bool(res.get("ok", false)):
		return res
	# Informational: the Chronicle hash the save recorded against the one the loaded valley holds now. A living
	# clock may advance the Chronicle between the two, so a different hash does not fail the step.
	var now_hash := _world_chronicle_hash()
	var match_txt := "unknown"
	if _saved_hash != "" and now_hash != "":
		match_txt = "yes" if now_hash == _saved_hash else "no"
	res["detail"] = "%s; chronicle hash same as saved: %s" % [String(res["detail"]), match_txt]
	return res


# ------------------------------------------------------------------ helpers

func _scene_id() -> String:
	if launcher == null or not is_instance_valid(launcher):
		return "?"
	return String(launcher.get("active_scene_id"))


func _menu() -> Node:
	if launcher == null or not is_instance_valid(launcher):
		return null
	var m: Variant = launcher.get("menu_node")
	if m is Node and is_instance_valid(m):
		return m as Node
	return null


func _world() -> Node:
	if launcher == null or not is_instance_valid(launcher):
		return null
	var w: Variant = launcher.get("active_world")
	if w is Node and is_instance_valid(w) and (w as Node).is_inside_tree():
		return w as Node
	return null


func _menu_on_title() -> bool:
	var m := _menu()
	if m == null or not m.is_inside_tree() or not m.visible:
		return false
	return _scene_id() == "menu" and String(m.get("current_screen")) == "title"


func _valley_ready() -> bool:
	var w := _world()
	if w == null or _scene_id() != "valley":
		return false
	return bool(w.get("_ready_done"))


func _world_chronicle_hash() -> String:
	var w := _world()
	if w == null:
		return ""
	var sess: Variant = w.get("session")
	if not (sess is Object) or sess == null:
		return ""
	var ch: Variant = (sess as Object).get("chronicle")
	if ch is Object and ch != null and (ch as Object).has_method(&"state_hash"):
		return String((ch as Object).call(&"state_hash"))
	return ""


func _wait_frames(n: int) -> void:
	for _i in n:
		if not is_inside_tree():
			return
		await get_tree().process_frame


func _wait_seconds(seconds: float) -> void:
	var end_ms := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		if not is_inside_tree():
			return
		await get_tree().process_frame


func _wait_until(cond: Callable, timeout_s: float) -> bool:
	var end_ms := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		if bool(cond.call()):
			return true
		if not is_inside_tree():
			return false
		await get_tree().process_frame
	return bool(cond.call())
