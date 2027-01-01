extends SceneTree
## The program, or a world, left while workers are still at it: it ends by itself, with 0, and no worker's group is left in the pool.
##   LE1  the card is still up: the valley stands, and behind it the inn's tiles are being meshed on workers; the program is told to end
##   LE2  the same moment, but the launcher is freed and the program goes on: each host waits for its own (the net of the end is off)
##   LE3  a pool full of plain work begun by nobody in particular: short and long, high and low, one that waits for another
##   LE4  a worker that waits for the main thread, which is at the end: nobody waits for it long, and nothing falls
##   LE5  a quick save is being written: the file is whole, can be read, and holds the moment of the save
##   LE6  what is waited for is soon over: the program is gone at most ten seconds after it was told
##   LE7  every file of the game that starts workers waits for them when it is left, or stands in BY_ANOTHER with who does it;
##        and nobody drops a task's number. A lambda that uses its object, done but never waited for (wait_for_task_completion), stays in
##        the engine's pool, and the program falls at its end when the pool lets go of it after the scripts are gone
## plant=unwaited: nobody waits (LE1 to LE3 red). plant=forgotten: such a lambda in LE3's pool (LE3 red). plant=patient: the worker of LE4 is waited for as long as it likes (LE4, LE6 red).
## plant=torn: the save is not waited for (LE5 red). plant=host: a file in BY_ANOTHER is not ended by the one named (LE7 red).
## godot --headless --path game --script res://tests/perf/test_leaving_early.gd -- --saves-root=<dir> --prefs-dir=<dir> [only=LE4]

const LEFT := ["Pages in use exist at exit", "Cannot get path of node", "SCRIPT ERROR"]
const ROWS := [["LE1", "card", "left while the inn is built behind the card"], ["LE2", "freed", "the launcher freed at that moment"],
	["LE3", "pool", "left with the pool full"], ["LE4", "stuck", "left with a worker that waits for the main thread"], ["LE5", "save", "left while the quick save is written"]]
## Starts workers and has no way of its own of being left: who ends them (that file must hold these words).
const BY_ANOTHER := {
	"actors/player/collision_stream.gd": ["scenes/valley/valley_world.gd", "stream_col.call(&\"finish\")"],
	"ai/models/ai_voxel_models.gd": ["ai/ai_director.gd", "AiProps.clear_cache()"],
	"core/autosave_manager.gd": ["scenes/launcher.gd", "AutosaveManager.settle_all()"],
	"creatures/creature_library.gd": ["creatures/creature_library.gd", "return WorkerThreadPool.add_task"],      # whoever asks for it gets the task
	"scenes/menu/journey_forecast.gd": ["scenes/menu/journey_forecast.gd", "if cancelled:"],                      # stops at the year it is in; the net waits
	"scenes/valley/valley_site_dungeons.gd": ["scenes/valley/valley_world.gd", "site_dungeons.clear()"],
	"world/clock/soundscape_prewarm.gd": ["world/clock/living_clock.gd", "_prewarm.call(&\"finish\")"],
	"world/foliage/biome_flora_set.gd": ["world/region/region_pager.gd", "overworld.bank.region.call(&\"let_go\")"],
	"world/foliage/voxel_flora_bank.gd": ["world/grammar/voxel_overworld.gd", "bank.finish("],                    # in the same build
	"world/grammar/craft_cell_patch.gd": ["world/grammar/voxel_overworld.gd", "CraftCellPatch.cancel_all(self)"],
	"world/grammar/voxel_overworld.gd": ["world/grammar/voxel_overworld.gd", "_finish_terrain_write()"],          # in the same build
}
var _red := 0
var _slowest := 0
var _args: PackedStringArray


func _initialize() -> void:
	_run.call_deferred()


func _say(id: String, ok: bool, what: String) -> void:
	_red += 0 if ok else 1
	print("%s %s: %s" % ["ok  " if ok else "FAIL", id, what])


func _run() -> void:
	_args = OS.get_cmdline_user_args()
	if "plant=unwaited" in _args:
		WorkersEnd.off = true
	for a in _args:
		if a.begins_with("pid="):
			var f := FileAccess.open(a.trim_prefix("pid="), FileAccess.WRITE)
			f.store_string(str(OS.get_process_id()))
			f.close()
	for a in _args:
		if a.begins_with("child="):
			call("_" + a.trim_prefix("child="))
			return
	var only := ""
	for a in _args:
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	for row: Array in ROWS:
		if only == "" or only == row[0]:
			for turn in 2 if row[0] in ["LE1", "LE3"] else 1:
				_leave(row[0], row[1], row[2])
	if only == "":
		_say("LE6", _slowest < 10000, "the slowest was gone after %d ms" % _slowest)
	if only in ["", "LE7"]:
		_hosts()
	print("LEAVING EARLY: %s" % ("PASS" if _red == 0 else "%d red" % _red))
	quit(1 if _red > 0 else 0)


func _leave(id: String, child: String, words: String) -> void:
	var out := []
	var pid_at := ProjectSettings.globalize_path("user://leaving_early.pid")
	DirAccess.remove_absolute(pid_at)
	var end := [-1]
	var th := Thread.new()                                     # one that never ends is ended here, and is red
	th.start(func() -> void:
		end[0] = OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/perf/test_leaving_early.gd", "--", "child=" + child, "pid=" + pid_at] + Array(_args), out, true))
	var until := Time.get_ticks_msec() + 300000
	var hung := false
	while th.is_alive():
		OS.delay_msec(20)
		if Time.get_ticks_msec() > until and not hung and FileAccess.file_exists(pid_at):
			hung = true
			OS.kill(FileAccess.get_file_as_string(pid_at).to_int())
	th.wait_to_finish()
	var code := int(end[0])
	var gone := int(Time.get_unix_time_from_system() * 1000.0)
	var said := "".join(out)
	var at := said.find("TOLD ")
	var ms := gone - said.substr(at + 5, 13).to_int() if at >= 0 else -1
	_slowest = maxi(_slowest, ms)
	var left := LEFT.filter(func(w: String) -> bool: return said.contains(w))
	var ok := at >= 0 and left.is_empty() and code == 0 and not hung
	var more := ""
	if child == "stuck":                                       # its worker cannot be let out, and the program is ended where it stands
		ok = at >= 0 and code in [0, 9, 137] and ms < 6000
	elif child == "save" and at >= 0:
		var line := said.substr(said.find("SAVED ") + 6).get_slice("\n", 0).strip_edges()
		var path := line.get_slice("|", 0)
		var vr := SaveGame.validate_or_backup(path)
		var when := FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0
		var tmp := Array(DirAccess.get_files_at(path.get_base_dir())).filter(func(f: String) -> bool: return f.contains(SaveGame.TMP_SUFFIX))
		ok = ok and bool(vr.get("ok", false)) and not bool(vr.get("recovered_from_backup", false)) and when >= line.get_slice("|", 1).to_int() and tmp.is_empty() and not (vr.get("envelope", {}) as Dictionary).is_empty()
		more = "; the save reads %s, written %d s after the press, half files %s" % ["whole" if bool(vr.get("ok", false)) else str(vr.get("error", "not at all")), when - line.get_slice("|", 1).to_int(), tmp]
	_say(id, ok, "%s: %s, %d ms after it was told%s%s%s" % [words, "HUNG, ended by force" if hung else "exit code %d" % code, ms, more, ", left behind: %s" % [left] if not left.is_empty() else "", "" if at >= 0 else ", never came so far: " + said.right(600)])


func _told(what: String) -> void:
	print("TOLD %d %s" % [int(Time.get_unix_time_from_system() * 1000.0), what])


## A journey begun from the title, up to the moment the inn's tiles are on the workers. Null: it never came.
func _begin(inn := true) -> RealmLauncher:
	var l: RealmLauncher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate()
	l.inn_ahead = inn
	root.add_child(l)
	for i in 5:
		await process_frame
	l.menu_node.start_new_game_flow(1)
	await process_frame
	l.menu_node.launch_new_world()
	var until := Time.get_ticks_msec() + 240000
	while Time.get_ticks_msec() < until:
		var b: Node = l._inn_build
		if inn and b != null and is_instance_valid(b):
			var pre: Dictionary = b.get(&"_tiles_pre")
			if not pre.is_empty() and not WorkerThreadPool.is_group_task_completed(int(pre["grp"])):
				return l
		elif not inn and l.active_world != null and not l._transitioning:
			return l
		await process_frame
	quit(9)
	return null


func _card() -> void:
	if await _begin() != null:
		_told("tiles meshing")
		quit(0)


func _freed() -> void:
	var l := await _begin()
	if l != null:
		WorkersEnd.off = "plant=unwaited" in _args
		_told("tiles meshing")
		l.free()
		root.tree_exiting.disconnect(WorkersEnd.wait_for_all)
		for i in 3:
			await process_frame
		quit(0)


func _save() -> void:
	var l := await _begin(false)
	if l == null:
		return
	var v := l.active_world as LivingValley
	v.autosave_behind_play = true                            # (without a window it writes at once)
	for i in 30:
		await process_frame
	print("SAVED %s|%d" % [v.quick_save_path(), int(Time.get_unix_time_from_system())])
	var res := v.action_quick_save_behind()
	if not v.autosave_manager.is_saving_quick():
		print("not written behind: ", res)
		quit(9)
		return
	if "plant=torn" in _args:
		AutosaveManager._at_work.clear()
		WorkersEnd.off = true
		_told("the save is at work, nobody waits")
		OS.kill(OS.get_process_id())
		return
	_told("the save is at work")
	quit(0)


func _pool() -> void:
	WorkersEnd.watch(self)
	await process_frame
	for k in 60:
		WorkerThreadPool.add_task(_work.bind(40 + k), k % 3 == 0, "plain")
	WorkerThreadPool.add_task(_outer, false, "one that waits")
	if "plant=forgotten" in _args:
		WorkerThreadPool.add_task(func() -> void: _work(1), true, "a lambda nobody waits for")
	_told("pool full")
	quit(0)


func _outer() -> void:
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_work, 60, -1, true, "inner"))
	_work(300)


static var _never := false
static var _going := false


func _stuck() -> void:
	WorkersEnd.watch(self)
	WorkersEnd.may_end = true
	await process_frame
	root.tree_exiting.disconnect(WorkersEnd.wait_for_all)
	root.tree_exiting.connect(func() -> void: _going = true)
	root.tree_exiting.connect(WorkersEnd.wait_for_all)
	WorkerThreadPool.add_task(func() -> void:
		while not _going:
			OS.delay_msec(1)
		(func() -> void: _never = true).call_deferred()            # the main thread comes to no such call any more
		var until := Time.get_ticks_msec() + (20000 if "plant=patient" in OS.get_cmdline_user_args() else 600000)
		while not _never and Time.get_ticks_msec() < until:
			OS.delay_msec(1), false, "waits for the main thread")
	_told("one waits for the main thread")
	if "plant=patient" in _args:
		root.tree_exiting.disconnect(WorkersEnd.wait_for_all)
		root.tree_exiting.connect(func() -> void: OS.delay_msec(20000))
	quit(0)


func _work(ms: int) -> void:
	var t := Time.get_ticks_msec() + ms
	var s := ""
	while Time.get_ticks_msec() < t:
		s = str(s.length(), t).md5_text()


# --- LE7 ---

func _hosts() -> void:
	var starts := RegEx.create_from_string("WorkerThreadPool\\.add_(group_)?task|= Thread\\.new\\(")
	var waits := RegEx.create_from_string("wait_for_(group_)?task_completion|wait_(task|group)\\(|wait_to_finish")
	var heads := RegEx.create_from_string("^(?:static )?func (\\w+)")
	var calls := RegEx.create_from_string("\\b(\\w+)\\(")
	var ends := RegEx.create_from_string("settle_at_the_end\\((\\w+)\\)")
	var alone: Array[String] = []
	var n := 0
	for path in _scripts("res://"):
		var code := FileAccess.get_file_as_string(path)
		if starts.search(code) == null:
			continue
		n += 1
		for l: String in code.split("\n"):
			if l.strip_edges().begins_with("WorkerThreadPool.add_"):
				alone.append("%s (a task's number dropped: %s)" % [path, l.strip_edges().left(60)])
		var bodies := {}
		var fn := ""
		for l: String in code.split("\n"):
			var h := heads.search(l)
			if h != null:
				fn = h.get_string(1)
				bodies[fn] = ""
			elif fn != "":
				bodies[fn] += (l if l.contains("\"") else l.get_slice("#", 0)) + "\n"
		var loose := false                                     # starts work that it does not wait for on the spot
		var todo: Array[String] = ["_exit_tree", "_notification"]
		for f: String in bodies:
			loose = loose or (starts.search(bodies[f]) != null and waits.search(bodies[f]) == null)
			for m in ends.search_all(bodies[f]):
				todo.append(m.get_string(1))
		if not loose:
			continue
		var seen := {}
		var waited := false
		while not todo.is_empty() and not waited:
			var f: String = todo.pop_back()
			if seen.has(f) or not bodies.has(f):
				continue
			seen[f] = true
			waited = waits.search(bodies[f]) != null
			for m in calls.search_all(bodies[f]):
				todo.append(m.get_string(1))
		if waited:
			continue
		var short := path.trim_prefix("res://")
		var by: Array = BY_ANOTHER.get(short, [])
		if by.is_empty():
			alone.append(short)
		elif not FileAccess.get_file_as_string("res://" + String(by[0])).contains(String(by[1]) + ("X" if "plant=host" in _args else "")):
			alone.append("%s (not ended by %s any more)" % [short, by[0]])
	_say("LE7", n > 40 and alone.is_empty(), "%d files start workers; left without waiting: %s" % [n, alone])


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for d in DirAccess.get_directories_at(dir):
		if not (d in ["tests", "tools", "addons", ".godot", "test"]):
			out.append_array(_scripts(dir.path_join(d)))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	return out
