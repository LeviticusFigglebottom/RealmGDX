extends SceneTree
## Cloud PR: how often the named people of a world marry, die and take a seat, by the year, and on which days a town's people are
## born and die. A tool, NOT a CI test (docs/cloud/pr/YEAR_TO_DAYS.md). A player is joined, as in play: politics is decided oftener then.
##   godot --headless --path game --script res://tests/pr/pr_year_probe.gd [-- --years=5 --preset=dark_age]

const F := preload("res://tests/pr/pr_first_seeds.gd")
const PRESETS := ["daggerfall_classic", "old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "dark_age"]
const KINDS := ["Married", "MarriagePact", "Birth", "Death", "Succession", "SuccessionCrisis", "Election", "Inheritance", "WarDeclared", "Peace", "Battle", "SiegeLaid", "PlotRevealed", "Annexed"]
const YEAR := 518400


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var opt := {"years": "5", "preset": ""}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			opt[kv[0]] = kv[1]
	var menu := await F.menu_of(self, "year_probe")
	for p: String in PRESETS:
		if String(opt.preset) != "" and p != String(opt.preset):
			continue
		F.morning(menu, p, maxi(1, FirstSeeds.seed_for(p)))
		_world(p, menu.watch_mode.ch, int((menu._start_roster()[0] as Dictionary)["id"]), int(opt.years))
		await process_frame
	quit(0)


func _people(ch: Object, home: int) -> int:
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t["id"]) == home:
			return int(t["population"])
	return 0


func _world(p: String, ch: Object, home: int, years: int) -> void:
	var t0 := int(ch.call(&"get_tick"))
	var n0 := int(ch.call(&"event_count"))
	var joined: Variant = ch.call(&"player_join", 0, home, 0)
	var all: Array = ch.call(&"get_notables", 0)
	var here := all.filter(func(n: Dictionary) -> bool: return int(n["residence"]) == home).size()
	print("YEARS %s: joined %s; %d named people in the world, %d in his town of %d" % [p, str(joined).left(80), all.size(), here, _people(ch, home)])
	var moved: Array = []                    # days of the first year on which the town's number changed, and by how much
	var was := _people(ch, home)
	for d in range(1, 361):
		ch.call(&"run_to_tick", t0 + d * 1440)
		var now := _people(ch, home)
		if now != was:
			moved.append([d, now - was])
		was = now
	print("  the town's number changed on %d days of 360; the largest: %s" % [moved.size(), str(_largest(moved))])
	ch.call(&"run_to_tick", t0 + years * YEAR)
	var evs: Array = ch.call(&"events_since", n0, 0.0, false)
	for k: String in KINDS:
		var kn := PeopleEnums.EVENT_KINDS.find(StringName(k))
		var of: Array = evs.filter(func(e: Dictionary) -> bool: return int(e["kind"]) == kn and not bool(e.get("secret", false)))
		var at_home: Array = of.filter(func(e: Dictionary) -> bool: return int(e.get("place", 0)) == home)
		var first60 := of.filter(func(e: Dictionary) -> bool: return int(e["tick"]) - t0 < 60 * 1440).size()
		var days := {}
		for e: Dictionary in of:
			days[(int(e["tick"]) % YEAR) / 1440] = true
		print("  %-18s %5d in %d years, on %d different days of the year; %d in his town; %d in the first sixty days" % [k, of.size(), years, days.size(), at_home.size(), first60])


func _largest(moved: Array) -> Array:
	var m := moved.duplicate()
	m.sort_custom(func(a: Array, b: Array) -> bool: return absi(int(a[1])) > absi(int(b[1])))
	return m.slice(0, 4)
