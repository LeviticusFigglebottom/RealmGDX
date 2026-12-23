extends SceneTree
## Cloud PR gate: New Journey settings that did nothing in the world New Journey makes.
##   DS01 time.days_per_season turns the weather's year and the people's word for the season; 90 is as before, day by day
##   DS02 rivers and lakes act only on the second map: offered beside it, not beside the first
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
	var before := [sc.is_offered("world.river_density"), sc.is_offered("world.lake_density"), sc.is_offered("world.rainfall")]
	var set_r: Variant = sc.call(&"set_knob", "world.generator", "v2")
	var after := [sc.is_offered("world.river_density"), sc.is_offered("world.lake_density"), sc.is_offered("world.rainfall")]
	u.check(before == [false, false, true] and after == [true, true, true], "DS02 rivers and lakes are offered with the map that has them", [before, after, set_r])
	u.check(_year({"time.days_per_season": 77}) == plain and _year({"time.days_in_season": 30}) == plain, "DS03 planted fault: a wrong length or name changes nothing")
	quit(u.finish())
