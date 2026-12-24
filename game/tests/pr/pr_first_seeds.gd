extends SceneTree
## Cloud PR: finds the first seeds of data/config/first_seeds.json. A tool, NOT a CI test. For each world the menu itself grows the
## history on seed after seed and the day of arrival is asked whether the card is true (FirstSeeds.broken); the lowest seeds that
## pass are printed with their facts. About a second a seed, no valley.
##   godot --headless --path game --script res://tests/pr/pr_first_seeds.gd -- --preset=dark_age --from=1 --to=60 --want=3

const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const JK := preload("res://core/journey_knobs.gd")
const JS := preload("res://scenes/valley/journey_start.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## The facts of the first morning of `preset` on `sd` (0: the seed New Journey offers by itself), by the menu's own hands.
static func morning(menu: MainMenu, preset: String, sd: int) -> Dictionary:
	menu.select_preset(preset)
	if sd > 0:
		menu.set_world_seed(sd)
	menu._grow_prologue()
	var ch: Object = menu.watch_mode.ch
	var home := int((menu._start_roster()[0] as Dictionary)["id"])
	var near := menu._opening_near if menu._opening_near >= 0 else JS.DEFAULT_NEAR_HOLIDAY_DAYS
	ch.call(&"run_to_tick", int(JS.opening_start(int(ch.call(&"get_tick")), JK._culture_of(ch, home), near)["tick"]))
	return FirstSeeds.facts(ch, home, JK.world_rules(preset, {}))


static func menu_of(tree: SceneTree, tag: String) -> MainMenu:
	var tmp := OS.get_user_data_dir().path_join("pr_" + tag)
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(tree, tmp, tag)
	for _i in 3:
		await tree.process_frame
	return la.menu_node


func _go() -> void:
	var opt := {"preset": "", "from": "1", "to": "60", "want": "3"}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var menu := await menu_of(self, "first_seeds")
	for p: String in ([String(opt.preset)] if String(opt.preset) != "" else (FirstSeeds.doc()["worlds"] as Dictionary).keys()):
		var found := 0
		var why := {}
		for sd in range(int(opt.from), int(opt.to) + 1):
			var f := morning(menu, p, sd)
			var no := FirstSeeds.broken(p, f)
			for r: Array in no:
				why[r[0]] = int(why.get(r[0], 0)) + 1
			if no.is_empty():
				print("SEED %s %d %s" % [p, sd, f])
				found += 1
			elif sd <= 3:
				print("  no %s %d: %s" % [p, sd, no])
			if found >= int(opt.want):
				break
			await process_frame
		print("FOUND %s: %d; what the others broke: %s" % [p, found, why])
	quit(0)
