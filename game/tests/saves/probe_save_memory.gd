extends SceneTree
## Measures, does not judge: memory before and after each of N saves of one kind, then while standing still, then as the
## suspected holders are let go one by one.
##   godot --headless --path game --script res://tests/saves/probe_save_memory.gd -- kind=interval n=10 still=60 behind=1
##   kind=sitting: six rests and three loads in one sitting; exp=war: the largest world (its save is 57 MB)
const LIB := preload("res://tests/saves/save_memory_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	var o := {"kind": "interval", "n": "10", "still": "0", "behind": "1", "seed": "11", "exp": ""}
	for a: String in OS.get_cmdline_user_args():
		if a.contains("="):
			o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var p := LIB.new(self)
	var dir := OS.get_user_data_dir().path_join("probe_mem_%d" % OS.get_process_id())
	if not await p.boot(dir, int(o["seed"]), o["behind"] == "1", String(o["exp"])):
		print("no valley")
		quit(1)
		return
	print(LIB.line("start"))
	await create_timer(5.0).timeout
	print(LIB.line("after 5 s"))
	var kinds: Array = []
	kinds.resize(int(o["n"]))
	kinds.fill(String(o["kind"]))
	if String(o["kind"]) == "sitting":              # one evening: six nights' rests, then F5 and F9 three times
		kinds = ["rest", "rest", "rest", "rest", "rest", "rest", "quickload", "quickload", "quickload"]
	for i in kinds.size():
		var r := await p.save_once(String(kinds[i]))
		print("%.0f s " % (Time.get_ticks_msec() / 1000.0), LIB.line("%s %d ok=%s %.0f ms" % [kinds[i], i + 1, r["ok"], r["ms"]]))
	var left := float(o["still"])
	while left > 0.0:
		await create_timer(minf(left, 30.0)).timeout
		left -= 30.0
		print(LIB.line("still"))
	var held: Dictionary = p.v.last_autosave_result
	print("last_autosave_result keys %s" % str(held.keys()))
	held = {}
	p.v.last_autosave_result = {}
	print(LIB.line("last_autosave_result gone"))
	SaveGame._memo = {}
	SaveGame._memo_key = ""
	print(LIB.line("SaveGame._memo gone"))
	p.v.session.last_voxel_state_summary = {}
	print(LIB.line("last_voxel_state_summary gone"))
	for sn: String in p.v.session.game_session._subsystems.keys():
		var sub: Object = p.v.session.game_session._subsystems[sn]
		for f: StringName in [&"_slots", &"staged"]:
			if f in sub and sub.get(f) is Dictionary:
				var was := LIB.static_mb()
				sub.set(f, {})
				if was - LIB.static_mb() > 0.5:
					print("  %s.%s held %.1f MB" % [sn, f, was - LIB.static_mb()])
	await create_timer(1.0).timeout
	print(LIB.line("1 s later"))
	quit(0)
