extends SceneTree
## Whoever closes the game while the country still comes in leaves it whole: ten programs of the open country, each closed at another moment
## of its loading (the first houses grow, pages and blocks are built, silhouettes are looked up and drawn), end by themselves with 0.
##   QL1  every one of them told its moment and ended with 0
##   QL2  most of them were closed with work under way, or the row says nothing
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
	if _arg("after", "") != "":
		await _closed(_arg("after", "0").to_float(), _arg("land", "1").to_int())
		return
	var ended := 0
	var at_work := 0
	var rows: Array[String] = []
	var moments: Array = Array(_arg("moments", ",".join(MOMENTS.map(func(f: float) -> String: return str(f)))).split(","))
	for k in moments.size():
		var land := 1 + k % 3
		var out: Array = []
		var rc := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script",
			"res://world/region/tests/test_quit_while_loading.gd", "--", "after=" + String(moments[k]), "land=%d" % land], out, true)
		var said := ""
		for line: String in String(out[0]).split("\n"):
			if line.begins_with("CLOSED "):
				said = line.strip_edges()
		ended += int(rc == 0 and said != "")
		at_work += int(said != "" and not said.contains(" 0 at work"))
		rows.append("after %s s on land %d: rc %d, %s" % [moments[k], land, rc, said])
		print("     " + rows.back())
	print("%s QL1 closed while the country comes in, %d of %d end with 0" % ["ok  " if ended == moments.size() else "FAIL", ended, moments.size()])
	print("%s QL2 %d of them had work under way" % ["ok  " if at_work * 2 >= moments.size() else "FAIL", at_work])
	print("QUIT WHILE LOADING: %s" % ("PASS" if ended == moments.size() and at_work * 2 >= moments.size() else "FAIL"))
	quit(0 if ended == moments.size() and at_work * 2 >= moments.size() else 1)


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
