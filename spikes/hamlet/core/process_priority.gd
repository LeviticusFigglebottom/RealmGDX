extends RefCounted
## Raises the game's own process to "above normal" CPU priority on Windows (M2 recheck 12-11: with another busy
## program on the machine, Windows took the main thread away for 15-70 ms at a time; a 20000-step float loop that
## takes 0.2 ms had p99 2.8 ms and worst 72.6 ms beside a 4-thread CPU hog, and 0.5 / 0.9 ms with the game above
## normal. Every frame's work hitched, not only the debris settle). Asynchronous: a PowerShell process sets it and
## exits. Not in the editor, not on other systems, and not with the `normalprio` control.

static var _done := false


static func raise(args: PackedStringArray) -> int:
	if _done or "normalprio" in args or OS.get_name() != "Windows" or Engine.is_editor_hint():
		return -1
	_done = true
	var pid := OS.get_process_id()
	return OS.create_process("powershell", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command",
		"(Get-Process -Id %d).PriorityClass = 'AboveNormal'" % pid])
