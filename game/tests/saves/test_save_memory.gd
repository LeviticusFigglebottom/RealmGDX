extends SceneTree
## What ten saves leave in memory: New Journey by the title's buttons (home valley, country off), then ten saves of all
## kinds: by the clock, a journey, a night's rest, F5 (docs/SAVES.md "What a save leaves in memory").
##   M1  New Journey reaches the valley; what the title read last is let go
##   M2  ten saves are written, all whole; the autosaves add no more than LIMIT_MB, all ten no more than LIMIT_QUICK_MB
##   M3  nothing decoded is held: the last result and the check of the ring know the header, not the contents
##   M4  check_file says of a whole, a cut, a bent and an empty file just what validate_file says
##   M5  planted: whoever keeps the last save decoded, as the last result and the read memo did, breaks M2's bar
##   M6  F9: the world before the load is gone after it (its Chronicle, its sims); planted: one call that keeps it is caught
##   godot --headless --path game --script res://tests/saves/test_save_memory.gd   (exit = failures)
const LIB := preload("res://tests/saves/save_memory_lib.gd")
const LIMIT_MB := 8.0              # seven autosaves (measured: 2 to 4 MB)
const LIMIT_QUICK_MB := 40.0       # with three F5: the first ones add 13 to 36 MB, then it stays (measured over ten)
const KINDS: Array[String] = ["interval", "travel", "rest", "interval", "travel", "interval", "rest", "quick", "quick", "quick"]

var checks := 0
var failures := 0
var _held: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	failures += int(not cond)
	print("%s %s" % ["ok  " if cond else "FAIL", what])


func _saves(root_dir: String) -> Array[String]:
	var out: Array[String] = []
	for w: String in DirAccess.get_directories_at(root_dir):
		out.append_array(SaveGame.list_saves(root_dir.path_join(w)))
	return out


func _run() -> void:
	var p := LIB.new(self)
	var dir := OS.get_user_data_dir().path_join("save_memory_%d" % OS.get_process_id())
	var up := await p.boot(dir, 11, true)
	_ok(up and SaveGame._memo.is_empty(), "M1 New Journey reaches the valley, and no file read before it is still held")
	if not up:
		quit(1)
		return
	await create_timer(3.0).timeout
	# In the open country the land round him goes on growing in the background for a while; that is not what a save leaves. Until it is still.
	var was := LIB.static_mb()
	var still := 0
	for _s in 180:
		await create_timer(1.0).timeout
		still = still + 1 if absf(LIB.static_mb() - was) < 1.0 else 0
		was = LIB.static_mb()
		if still >= 8:
			break
	print("    memory before the saves: %.1f MB, still for %d s" % [was, still])
	var good := 0
	var before := LIB.static_mb()
	var steps: Array = []
	var autos := 0.0
	for k: String in KINDS:
		var r := await p.save_once(k)
		good += int(bool(r["ok"]))
		steps.append("%s %+.1f" % [k, LIB.static_mb() - before])
		if k != "quick":
			autos = LIB.static_mb() - before
	var added := LIB.static_mb() - before
	var files := _saves(dir.path_join("saves"))
	var whole := files.filter(func(f: String) -> bool: return bool(SaveGame.check_file(f)["ok"])).size()
	_ok(good == KINDS.size() and whole == files.size() and files.size() == 4 and autos <= LIMIT_MB and added <= LIMIT_QUICK_MB,
		"M2 ten saves (%d written, %d of %d files whole): the autosaves add %.1f MB (at most %.0f), all together %.1f (at most %.0f): %s" % [good, whole, files.size(), autos, LIMIT_MB, added, LIMIT_QUICK_MB, ", ".join(steps)])
	var last: Dictionary = p.v.last_autosave_result.get("envelope", {})
	var light := not (last.get("header", {}) as Dictionary).is_empty() and not (last.get("chunks", []) as Array).is_empty()
	for c: Dictionary in last.get("chunks", []):
		light = light and not c.has("payload") and not c.has("json") and not c.has("decoded_sections")
	_ok(light and SaveGame._memo.is_empty() and var_to_bytes(SaveGame._checked).size() < 2 * 1048576,
		"M3 the last result knows the header and the parts, not the contents; %d files checked are remembered in %d KB" % [SaveGame._checked.size(), var_to_bytes(SaveGame._checked).size() / 1024])
	# --- the same answers as the reader that keeps everything
	var bytes := FileAccess.get_file_as_bytes(files[0])
	var bent := bytes.duplicate()
	bent[bytes.size() >> 1] = bent[bytes.size() >> 1] ^ 0x55
	var same := 0
	var tries := {"whole": bytes, "cut": bytes.slice(0, bytes.size() - 900), "bent": bent, "zeros": PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])}
	for t: String in tries:
		var f := dir.path_join(t + ".rlmsav")
		FileAccess.open(f, FileAccess.WRITE).store_buffer(tries[t])
		var a := SaveGame.check_file(f)
		var b := SaveGame.validate_file(f)
		same += int(a["ok"] == b["ok"] and a["code"] == b["code"] and a["error"] == b["error"] and a["serial"] == b["serial"]
			and (a["envelope"] as Dictionary).get("header", {}) == (b["envelope"] as Dictionary).get("header", {}) and bool(a["ok"]) == (t == "whole"))
	SaveGame.forget_read()
	_ok(same == tries.size(), "M4 a whole, a cut, a bent and an empty file: the light check says what the full one says (%d of %d)" % [same, tries.size()])
	# --- planted: the last save kept decoded, twice, as it was
	before = LIB.static_mb()
	_held.append(SaveGame.validate_file(files[0]))
	var kept := LIB.static_mb() - before
	_ok(kept > LIMIT_QUICK_MB, "M5 planted: one save kept decoded by its reader and its memo is %.1f MB, which M2 would not pass" % kept)
	_held.clear()
	SaveGame.forget_read()
	# --- the old world after a load
	var gone: Array = []
	for planted: bool in [false, true]:
		var old: Array = [weakref(p.v.session.chronicle), weakref(p.v.session.hub_cc), weakref(p.v.session.hub_m8.travel), weakref(p.v.session.hub_notables)]
		var had := old.all(func(w: WeakRef) -> bool: return w.get_ref() != null)
		if planted:
			var chron: Object = p.v.session.chronicle
			_held.append(func() -> Object: return chron)
			chron = null
		var r2 := await p.save_once("quickload")
		await create_timer(1.0).timeout
		if not planted:
			for i in old.size():
				if (old[i] as WeakRef).get_ref() != null:
					print("  still there: %s refs %d" % [["chronicle", "hub_cc", "travel", "hub_notables"][i], ((old[i] as WeakRef).get_ref() as RefCounted).get_reference_count() - 1])
		gone.append([had and bool(r2["ok"]), old.filter(func(w: WeakRef) -> bool: return w.get_ref() != null).size()])
	_ok(gone == [[true, 0], [true, 1]], "M6 after F9 nothing of the world before it is left; planted, a call that keeps its Chronicle is seen %s" % str(gone))
	print("SAVE MEMORY: %s (%d/%d)" % ["PASS" if failures == 0 else "FAIL", checks - failures, checks])
	quit(failures)
