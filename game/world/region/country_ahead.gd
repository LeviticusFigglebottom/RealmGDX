class_name CountryAhead
extends Node
## The country's houses grown while the player makes his character. On an empty disk (a first journey, or the first after an update) the
## hamlets round home cost some eighty seconds of one core's work, and until then their places are bare from afar. By the time he opens the
## character maker the world, the settlement and the seed are settled. So the game starts itself once more, without a window, at a lower
## priority: it begins the same journey, lays the same country, grows the bodies and silhouettes nearest home first and leaves
## them in the player's cache (user://cache), where the country looks before it grows anything (RegionSites, VoxelCraftJob).
##
## A second program and not a thread: the design reads rule tables the menu reads as well, and it can be stopped at once, in the middle
## of anything, when he goes back and chooses another world. Nothing depends on it: what it did not get done is grown in the game.
##
## begin(spec), drop()   the menu, the launcher, the country itself (RegionPager, once it grows for itself)
## asked(args)           the second program: the launcher puts a CountryAhead in the tree instead of the menu
##
## It never outlives the game: it holds a line to it (a socket on this machine alone, nothing is ever said on it). The system closes the line
## with the game, however it ended, a crash and the task manager too, and a thread that watches it ends the program at once. It reads his cache and adds to it (each file written aside and renamed) and touches nothing else of
## his: no preferences, no bindings, no saves.

const ARG := "--country-ahead="
const PORT := "--country-ahead-line="
const LONGEST_S := 900                    # whatever happens, it ends then
const FREE_BYTES := 6 << 30               # less memory free than this: he needs it for the game
const _CraftJobT := preload("res://world/grammar/voxel_craft_job.gd")

static var _pid := -1
static var _key := ""
static var _line: TCPServer = null        # the game's end of the line, held while it shall live

var spec_path := ""
var port := 0
var most := clampi(OS.get_processor_count() / 3, 1, 6)
var in_process := false                   # tests run it in their own program: it ends with done, not with the program
var done := false
var told := {"bodies": 0, "sites": 0, "had": 0}      # grown, silhouettes made, silhouettes found on the disk

var _watch: Thread = null
var _t0 := 0
var _session: ValleySession = null
var _pager: RegionPager = null
var _todo: Array[Dictionary] = []         # {st, keys: {key: part}}: the sites still without a silhouette, nearest home first
var _state := {}                          # body key -> 1 in work, 2 there
var _users := {}                          # body key -> how many sites of _todo still want it
var _jobs: Array[Array] = []              # [task, body key] or [task, "", site row]


# ------------------------------------------------------------------ the game's side

## `spec`: preset, seed, sets, tick, overrides, settlement_id, theme_id (MainMenu.ahead_spec). Asked for the same again it goes on.
static func begin(spec: Dictionary) -> bool:
	if spec.is_empty() or not DataRoot.country_on() or DisplayServer.get_name() == "headless" or OS.get_environment("REALM_NO_FIELD_CACHE") != "":
		return false
	var txt := JSON.stringify(spec, "", true, true)
	if txt == _key:
		return _pid > 0
	drop()
	var mem := OS.get_memory_info()
	if int(mem.get("available", mem.get("free", 0))) < FREE_BYTES:
		return false
	_key = txt
	return launch(txt)


## Starts it, whatever begin() asks (tests).
static func launch(txt: String) -> bool:
	_line = TCPServer.new()
	if _line.listen(0, "127.0.0.1") != OK:
		_line = null
		return false
	DirAccess.make_dir_recursive_absolute(_CraftJobT.CACHE_DIR)
	var path := "%s/ahead_%d.json" % [_CraftJobT.CACHE_DIR, OS.get_process_id()]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not is_instance_valid(f):
		return false
	f.store_string(txt)
	f.close()
	var args: PackedStringArray = ["--headless", "--log-file", ProjectSettings.globalize_path("user://logs/country_ahead.log")]
	if not OS.has_feature("template"):
		args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", ARG + ProjectSettings.globalize_path(path), PORT + str(_line.get_local_port())])
	_pid = OS.create_process(OS.get_executable_path(), args)
	if _pid > 0:
		_below(_pid)
	return _pid > 0


## He chose another world, plays already, or leaves. A file it was writing stays a .tmp and is swept with the others.
static func drop() -> void:
	if _pid > 0 and OS.is_process_running(_pid):
		OS.kill(_pid)
	_pid = -1
	_key = ""
	_line = null


## Whether it is still at work.
static func running() -> bool:
	return _pid > 0 and OS.is_process_running(_pid)


static func _below(pid: int) -> void:
	if OS.get_name() == "Windows":
		OS.create_process("powershell", ["-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", "(Get-Process -Id %d).PriorityClass = 'BelowNormal'" % pid])
	else:
		OS.create_process("renice", ["-n", "19", "-p", str(pid)])


# ------------------------------------------------------------------ the second program

static func asked(args: PackedStringArray) -> CountryAhead:
	for a: String in args:
		if a.begins_with(ARG):
			var n := CountryAhead.new()
			n.spec_path = a.trim_prefix(ARG)
			for b: String in args:
				if b.begins_with(PORT):
					n.port = int(b.trim_prefix(PORT))
			return n
	return null


func _ready() -> void:
	_t0 = Time.get_ticks_msec()
	Engine.max_fps = 30
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(spec_path)) if FileAccess.file_exists(spec_path) else null
	if FileAccess.file_exists(spec_path):
		DirAccess.remove_absolute(spec_path)
	if not in_process:
		_watch = Thread.new()
		_watch.start(_guard.bind(port))
	if not doc is Dictionary or not _lay(doc):
		_end()


## Its own thread, so that nothing it does holds it up: with the line gone, or never there, the program ends where it stands.
static func _guard(at: int) -> void:
	var line := StreamPeerTCP.new()
	line.connect_to_host("127.0.0.1", at)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < LONGEST_S * 1000:
		OS.delay_msec(500)
		line.poll()
		var s := line.get_status()
		if s != StreamPeerTCP.STATUS_CONNECTED and (s != StreamPeerTCP.STATUS_CONNECTING or Time.get_ticks_msec() - t0 > 10000):
			break
	OS.kill(OS.get_process_id())


func _exit_tree() -> void:
	for j: Array in _jobs:
		WorkerThreadPool.wait_for_task_completion(j[0])
	_jobs.clear()
	if is_instance_valid(_pager):
		_pager.look.wait()
		_pager.free()
	_pager = null
	if _session != null:
		_session.release()
	_session = null


func _say(what: String) -> void:
	print("country ahead, %.1f s: %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, what])


func _end() -> void:
	done = true
	set_process(false)
	_say("done, %s" % str(told))
	if not in_process:
		OS.kill(OS.get_process_id())       # nothing of his is open, and the watcher watches on


## The journey as it will begin, its home ground and its country, as ValleyWorld.build_valley lays them.
func _lay(doc: Dictionary) -> bool:
	var themes := MainMenu.build_default_theme_registry()
	var theme := String(doc.get("theme_id", ""))
	if themes != null and themes.has_pack(theme):
		themes.switch_theme(theme)
	var seed_v := String(doc.get("seed", "1")).to_int()
	var wm := M6WatchMode.new()
	var made := wm.start_world(String(doc.get("preset", "")), seed_v, doc.get("sets", {}))
	if not bool(made.get("ok", false)):
		_say("no world: %s" % made.get("error", ""))
		return false
	wm.ch.call(&"run_to_tick", String(doc.get("tick", "0")).to_int())
	_say("the world stands")
	_session = ValleySession.new()
	var res := _session.boot({"preset": String(doc.get("preset", "")), "seed": seed_v, "theme_id": theme,
		"config_overrides": doc.get("overrides", {}), "player_slots": [0], "chronicle": wm.ch, "settlement_id": String(doc.get("settlement_id", "0")).to_int(),
		"opening_start": true, "start_hour_by_clock": true, "journey_mode": "new_game"})
	if not bool(res.get("ok", false)) or _session.valley_map == null or _session.valley_map.hamlets.is_empty():
		_say("no journey: %s" % res.get("error", ""))
		return false
	var h: Dictionary = _session.valley_map.hamlets[0]
	var home := int(h["settlement_id"])
	var land := ValleyLandscapeBuilder.new()
	land.prepare(_session.home_land_seed, StringName(String(h["biome"])), false, _session.home_land_rev)
	_say("home's ground")
	_pager = RegionPager.new()
	var ins := RegionPager.inputs_of(_session, home, int(_session.world_seed), String(h["culture"]), {})
	_pager.prepare(land, int(_session.world_seed), ins[0], ins[1])
	_pager.look.wait()
	for hx in VoxelOverworld.RING_COLS:
		_pager._ring_cols.append(Color(hx).srgb_to_linear())
	_pager.sites_kit.turf_of = _pager._site_turf
	_pager.sites_kit.drop_meshes = true
	var sites: Array = _pager.design.sites.duplicate()
	sites.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).length() < (b["pos"] as Vector2).length())
	for st: Dictionary in sites:
		var keys := {}
		for p: Dictionary in st["parts"]:
			keys[RegionSites.part_key(p)] = p.duplicate(true)
		for k: String in keys:
			_users[k] = int(_users.get(k, 0)) + 1
		_todo.append({"st": st, "keys": keys, "at_work": false})
	_say("%d places, %d bodies" % [_todo.size(), _users.size()])
	return true


func _process(_dt: float) -> void:
	if done:
		return
	for k in range(_jobs.size() - 1, -1, -1):
		var j := _jobs[k]
		if not WorkerThreadPool.is_task_completed(j[0]):
			continue
		WorkerThreadPool.wait_for_task_completion(j[0])
		_jobs.remove_at(k)
		if String(j[1]) != "":
			_state[j[1]] = 2
			told["bodies"] += 1
		else:
			_site_done(j[2])
	for row: Dictionary in _todo:
		if _jobs.size() >= most:
			return
		if bool(row["at_work"]):
			continue
		var whole := true
		for key: String in row["keys"]:
			var s := int(_state.get(key, 0))
			whole = whole and s == 2
			if s == 0 and _jobs.size() < most:
				_state[key] = 1
				_jobs.append([WorkerThreadPool.add_task(_body.bind(row["keys"][key] as Dictionary), false, "country ahead body"), key])
		if whole:
			row["at_work"] = true
			_jobs.append([WorkerThreadPool.add_task(_silhouette.bind(row["st"] as Dictionary), false, "country ahead silhouette"), "", row])
	if _todo.is_empty() and _jobs.is_empty():
		_end()


func _site_done(row: Dictionary) -> void:
	_todo.erase(row)
	for key: String in row["keys"]:
		_users[key] = int(_users[key]) - 1
		if int(_users[key]) == 0:
			_pager.sites_kit.forget(key)
	told["sites"] += 1
	if (row["keys"] as Dictionary).size() > 3 or _todo.is_empty():
		_say("%s, %.0f m from home; %d to come" % [(row["st"] as Dictionary)["id"], ((row["st"] as Dictionary)["pos"] as Vector2).length(), _todo.size()])


func _body(part: Dictionary) -> void:
	_pager.sites_kit.prefab(part)
	_pager.sites_kit.store_finished(part)


func _silhouette(st: Dictionary) -> void:
	if _pager.sites_kit.far_find(st).has("arrays"):
		return
	var f := RegionSites.FarSite.new(st)
	for key: String in f.todo.duplicate():
		_pager.sites_kit.far_add(f, key)
	_pager.sites_kit.far_store(st, _pager.sites_kit.far_end(f))
