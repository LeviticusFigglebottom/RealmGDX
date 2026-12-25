extends SceneTree
## The game's main thread runs above other programs, its workers and the process do not (core/process_priority.gd).
## godot --headless --path game --script res://tests/prod_perf/test_main_thread_priority.gd

const P := preload("res://core/process_priority.gd")
const ASK := "$p = Get-Process -Id %d; $t = $p.Threads | Sort-Object StartTime; 'class={0} main={1} most={2} threads={3}' -f $p.PriorityClass, $t[0].BasePriority, ($t | Select-Object -Skip 1 | Measure-Object -Property BasePriority -Maximum).Maximum, $t.Count"


func _ask() -> Dictionary:
	var out := []
	OS.execute("powershell", ["-NoProfile", "-NonInteractive", "-Command", ASK % OS.get_process_id()], out)
	var d := {}
	for w: String in String(out[0]).strip_edges().split(" "):
		d[w.get_slice("=", 0)] = w.get_slice("=", 1)
	return d


func _initialize() -> void:
	if OS.get_name() != "Windows":
		print("PASS: nothing to raise on %s" % OS.get_name())
		quit(0)
		return
	var before := _ask()
	var none := P.raise(PackedStringArray(["normalprio"]))
	P.raise(PackedStringArray())
	var now := before
	for _k in 30:
		now = _ask()
		if now["main"] != before["main"]:
			break
		OS.delay_msec(500)
	var good: bool = none == -1 and int(now["main"]) == int(before["main"]) + 2 and now["class"] == before["class"] and now["most"] == before["most"] and int(now["threads"]) > 4
	print("%s the main thread alone is raised: %s, before %s" % ["PASS:" if good else "FAIL:", now, before])
	quit(0 if good else 1)
