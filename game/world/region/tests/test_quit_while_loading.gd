extends SceneTree
## Whoever closes the game while the country still comes in leaves it whole: ten programs of the open country, each closed at another moment
## of its loading (the first houses grow, pages and blocks are built, silhouettes are looked up and drawn), end by themselves with 0.
##   QL1  every one of them told its moment and ended with 0
##   QL2  most of them were closed with work under way, or the row says nothing
##   QL3  the whole valley scene on land 2, closed twice while the houses of its places grow (three grown, and six): both end with 0
##   QL4  a slow worker still at the plans of the country's dungeons, which nobody took yet: the closing game waits for it. Planted:
##        without that wait it is still at work when the scripts go
## Run: godot --headless --path game --script res://world/region/tests/test_quit_while_loading.gd [-- lands=1,2 moments=0.2,3] ; after=<s> land=<n>: the program closed

const MOMENTS := [0.0, 0.3, 0.8, 1.5, 3.0, 5.0, 8.0, 12.0, 18.0, 26.0]


func _initialize() -> void:
	_run.call_deferred()


func _arg(k: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			return a.trim_prefix(k + "=")
	return d


func _run() -> void:
	if _arg("plans", "") != "":
		_plans(_arg("plans", "") == "waited")
		return
	if _arg("grown", "") != "":
		await _valley_closed(_arg("grown", "3").to_int())
		return
	if _arg("after", "") != "":
		await _closed(_arg("after", "0").to_float(), _arg("land", "1").to_int())
		return
	var ended := 0
	var at_work := 0
	var rows: Array[String] = []
	var moments: Array = Array(_arg("moments", ",".join(MOMENTS.map(func(f: float) -> String: return str(f)))).split(","))
	for k in moments.size():
		var land := 1 + k % 3
		var ran := _program(["after=" + String(moments[k]), "land=%d" % land])
		var rc: int = ran[0]
		var said: String = ran[1]
		ended += int(rc == 0 and said != "")
		at_work += int(said != "" and not said.contains(" 0 at work"))
		rows.append("after %s s on land %d: rc %d, %s" % [moments[k], land, rc, said])
		print("     " + rows.back())
	print("%s QL1 closed while the country comes in, %d of %d end with 0" % ["ok  " if ended == moments.size() else "FAIL", ended, moments.size()])
	print("%s QL2 %d of them had work under way" % ["ok  " if at_work * 2 >= moments.size() else "FAIL", at_work])
	var grows := 0
	for g: int in [3, 6]:
		var ran := _program(["grown=%d" % g])
		print("     the valley with %d prefabs grown: rc %d, %s" % [g, ran[0], ran[1]])
		grows += int(ran[0] == 0 and String(ran[1]).contains(" growing") and not String(ran[1]).contains(" 0 growing"))
	print("%s QL3 the valley of land 2 closed while its houses grow, %d of 2 end with 0" % ["ok  " if grows == 2 else "FAIL", grows])
	var waited := _program(["plans=waited"])
	var left := _program(["plans=left"])
	var held: bool = waited[0] == 0 and String(waited[1]).contains("nobody at work") and not String(left[1]).contains("nobody at work")
	print("%s QL4 the slow worker: rc %d, %s; planted, nobody waits: rc %d, %s" % ["ok  " if held else "FAIL", waited[0], waited[1], left[0], left[1]])
	var good := ended == moments.size() and at_work * 2 >= moments.size() and grows == 2 and held
	print("QUIT WHILE LOADING: %s" % ("PASS" if good else "FAIL"))
	quit(0 if good else 1)


## Runs this file as a program of its own -> [exit code, its last CLOSED line].
func _program(args: Array[String]) -> Array:
	var out: Array = []
	var all: Array[String] = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://world/region/tests/test_quit_while_loading.gd", "--"]
	var rc := OS.execute(OS.get_executable_path(), all + args, out, true)
	var said := ""
	for line: String in String(out[0]).split("\n"):
		if line.begins_with("CLOSED "):
			said = line.strip_edges()
	return [rc, said]


## The plans are begun with a worker that takes two seconds, and the game closes in the same frame.
func _plans(waited: bool) -> void:
	SitePlansAhead.slow_ms = 2000
	SitePlansAhead.start({"seed": 2, "sites": [], "hamlets": []}, {})
	if not waited:
		root.tree_exiting.disconnect(SitePlansAhead.drop)
	root.tree_exiting.connect(func() -> void: print("CLOSED with %s" % ("nobody at work" if SitePlansAhead._task < 0 else "a worker left at work")))
	quit(0)


## The whole scene as a journey opens it, closed when `n` prefabs of the country's places have grown and others still grow.
func _valley_closed(n: int) -> void:
	OS.set_environment("REALM_REGION", "1")
	var sc: LivingValley = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var dir := OS.get_user_data_dir().path_join("quit_while_loading")
	sc.autosave_root = dir
	sc.prefs_dir = dir
	sc.enable_autosave = false
	sc.apply_session_config({"seed": 2})
	root.add_child(sc)
	var rg := sc.world.region
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000:
		var grown := rg._key_state.values().filter(func(v: int) -> bool: return v >= 2).size()
		if grown >= n and not rg._grow.is_empty():
			print("CLOSED with %d grown, %d growing" % [grown, rg._grow.size()])
			quit(0)
			return
		await process_frame
	print("CLOSED too late: 0 growing")
	quit(1)


func _closed(after: float, land: int) -> void:
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false, "seed": land})
	var rg := vw.region
	var home := Vector3(0, 5, 0)
	rg.focus_fn = func() -> Array[Vector3]: return [home] as Array[Vector3]
	await create_timer(after).timeout
	var working := rg._grow.size() + rg.site_runs.filter(func(r: RegionPager.SiteRun) -> bool: return r.task >= 0).size() + rg._far_jobs.size() + rg._site_far_jobs.size() \
		+ rg._all_blocks.filter(func(b: RegionPager.Block) -> bool: return b.task >= 0).size() + rg.pages.values().filter(func(p: RegionPager.Page) -> bool: return p.task >= 0).size() + int(rg._far_look_task >= 0)
	print("CLOSED after %.1f s: %d at work (%d growing, %d of %d pages)" % [after, working, rg._grow.size(), rg.pages.values().filter(func(p: RegionPager.Page) -> bool: return p.ready).size(), rg.pages.size()])
	quit(0)
