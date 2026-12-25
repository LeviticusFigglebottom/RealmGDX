extends SceneTree
## Cloud PR gate: New Journey settings that did nothing in the world New Journey makes.
##   DS01 time.days_per_season turns the weather's year and the people's word for the season; 90 is as before, day by day
##   DS02 rivers and lakes act only on the second map: offered beside it, not beside the first
##   DS05 how often colonies are founded acts only in a world that begins without realms, and is offered there alone
##   DS04 the rules that wait for the wide country are said to wait, with the chosen world's value; none with it open
##   DS03 planted fault: a length the year does not divide by, or a misspelt rule, changes nothing
##
##   godot --headless --path game --script res://tests/pr/test_settings_dead_no_more.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## The season on each tenth day of a year.
func _year(ov: Dictionary) -> Array:
	var w := WeatherClimateSim.new(11, "temperate_meadow", 720, true)
	w.apply_knobs(ov)
	var out: Array = []
	for d in range(0, 360, 10):
		w.advance_to_tick(d * 1440 + 720)
		out.append(w.season_index)
	return out


func _go() -> void:
	await process_frame
	var u = U.new("settings_dead_no_more")
	var plain := _year({})
	var said := _year({"time.days_per_season": 90})
	var short := _year({"time.days_per_season": 30})
	var turns := func(y: Array) -> int:
		var n := 0
		for i in range(1, y.size()):
			n += 1 if y[i] != y[i - 1] else 0
		return n
	print("plain %s\nshort %s" % [str(plain), str(short)])
	u.check(plain == said and turns.call(plain) == 3 and turns.call(short) == 11 and Ctx.season_word(45) == "spring" and Ctx.season_word(45, 30) == "summer",
		"DS01 the length of a season is lived by", [turns.call(plain), turns.call(short)])
	var sc := M6SchemaConfig.new()
	sc.load_all()
	sc.region_view = 0
	var before := [sc.needs_met("world.river_density"), sc.needs_met("world.lake_density"), sc.needs_met("world.rainfall")]   # OutOfPlay's knob_needs: the row waits
	var set_r: Variant = sc.call(&"set_knob", "world.generator", "v2")
	var after := [sc.needs_met("world.river_density"), sc.needs_met("world.lake_density"), sc.needs_met("world.rainfall")]   # OutOfPlay's knob_needs: the row waits
	u.check(before == [false, false, true] and after == [true, true, true], "DS02 rivers and lakes are offered with the map that has them", [before, after, set_r])
	# Colonies are founded by free towns alone, and a world with realms has none: a history moved by it only in Frontier.
	sc.apply_preset("old_empire")
	var founding := [sc.is_offered("politics.colony_founding")]
	sc.apply_preset("frontier_colonies")
	founding.append(sc.is_offered("politics.colony_founding"))
	u.check(founding == [false, true], "DS05 the founding of colonies is offered in a world without realms, and in no other", founding)
	sc.call(&"set_knob", "politics.realm_count", [0, 1])
	u.check(not sc.is_offered("politics.colony_founding"), "DS05 planted fault: one realm may be there, so it is not offered")
	sc.apply_preset("dark_age")
	var host := Control.new()
	root.add_child(host)
	var ui: Dictionary = sc.build_ui(host, {"default_tier": "all"})
	sc.refresh_ui(ui)
	var dark: Dictionary = {}
	for k: String in ui.get("waiting_labels", {}):
		dark[k] = (ui["waiting_labels"][k] as Label).text
	print("waiting: %s" % str(dark))
	sc.apply_preset("old_empire")
	sc.refresh_ui(ui)
	var plain_said: String = (ui["waiting_labels"]["biomes.overlay_rate"] as Label).text
	sc.region_view = 1
	var open_said := sc.waiting_keys()
	sc.region_view = 0
	u.check(dark.size() == 5 and String(dark["biomes.overlay_rate"]).contains("more than usual") and String(dark["biomes.weights"]).contains("witchwood")
		and plain_said.contains("as usual") and open_said.is_empty() and not sc.is_offered("world.size"), "DS04 a waiting rule says that it waits", [dark, plain_said, open_said])
	host.queue_free()
	u.check(_year({"time.days_per_season": 77}) == plain and _year({"time.days_in_season": 30}) == plain, "DS03 planted fault: a wrong length or name changes nothing")
	quit(u.finish())
