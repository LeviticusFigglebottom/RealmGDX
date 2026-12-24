extends RefCounted
## Raises the game's main thread above other programs' on Windows (M2 recheck 12-11: with another busy program on the
## machine, Windows took the main thread away for 15-70 ms at a time; a 20000-step float loop that takes 0.2 ms had p99
## 2.8 ms and worst 72.6 ms beside a 4-thread CPU hog, and 0.5 / 0.9 ms with the game above normal. Every frame's work
## hitched, not only the debris settle). The main thread alone, never the process: raised with it, the pool's workers took
## every core while a world loaded, and whatever else ran on the machine stood still for up to 4 s (2026-12-23).
## Asynchronous: a PowerShell process sets it and exits. Not in the editor, not on other systems, and not with the
## `normalprio` control.

## The first thread of a process is its main thread; Highest is two steps above normal, where "above normal" put it.
const SET := "((Get-Process -Id %d).Threads | Sort-Object StartTime | Select-Object -First 1).PriorityLevel = 'Highest'"

static var _done := false


static func raise(args: PackedStringArray) -> int:
	if _done or "normalprio" in args or OS.get_name() != "Windows" or Engine.is_editor_hint():
		return -1
	_done = true
	return OS.create_process("powershell", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", SET % OS.get_process_id()])
