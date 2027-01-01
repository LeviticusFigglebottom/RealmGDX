extends SceneTree
## A town of country number 5 (RegionSwitch.TOWNED) has its people's own walls and hall (quarter_ground.json "town_cultures"): every name in the table
## is one a builder raises, a village has none of them, and the rules of older countries know nothing of it.
##   godot --headless --path game --script res://world/settlement/tests/test_town_forms.gd

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


## Names in a people's swaps that no builder raises: walls by PeopleWalls or CultureForms, houses by whoever has a lot for them.
func _unknown(cr: Dictionary, sizes: Dictionary) -> Array:
	var out: Array = []
	for t: String in (cr.get("wall_swap", {}) as Dictionary).values():
		if not PeopleWalls.has(StringName(t)) and not CultureForms.has_type(StringName(t)):
			out.append(t)
	for t: String in (cr.get("swap", {}) as Dictionary).values():
		if SettlementPlanner.plan_footprint(t).is_empty() and not sizes.has(t):
			out.append(t)
	return out


func _run() -> void:
	var now := SettlementPlanner.towned_rules()
	var sizes: Dictionary = now["footprints"]             # the farmstead is raised from several houses: its lot is the rules'
	var walls := {}
	for people: String in (now["quarters"]["peoples"] as Dictionary):
		var town := SettlementCity.culture_rules(now, people, "town")
		var own: Dictionary = town.get("wall_swap", {})
		_ok(own.has("curtain_wall") and own.has("gatehouse") and own.has("wall_tower"), "%s: a town has its people's wall, gate and tower" % people)
		_ok(_unknown(town, sizes).is_empty(), "%s: a builder raises each of them %s" % [people, _unknown(town, sizes)])
		_ok(SettlementCity.culture_rules(now, people, "city").get("wall_swap", {}) == own, "%s: a city has the same" % people)
		_ok(SettlementCity.culture_rules(now, people, "village").get("wall_swap", {}) == SettlementCity.culture_rules(SettlementPlanner.shaped_rules(), people, "village").get("wall_swap", {}),
			"%s: its villages have none of it" % people)
		walls[String(own.get("curtain_wall", ""))] = true
	_ok(walls.size() == (now["quarters"]["peoples"] as Dictionary).size(), "no two peoples share a wall: %d" % walls.size())
	var bad := SettlementCity.culture_rules(now, "clanfolk", "town")
	bad["wall_swap"]["gatehouse"] = "gate_of_air"
	(bad["swap"] as Dictionary)["council_hall"] = "hall_of_air"
	_ok(_unknown(bad, sizes) == ["gate_of_air", "hall_of_air"], "planted: a gate and a hall no builder raises are seen")
	for old: Dictionary in [SettlementPlanner.first_rules(), SettlementPlanner.rules(), SettlementPlanner.shaped_rules(), SettlementPlanner.quartered_rules()]:
		var knows := (old["town_cultures"] as Dictionary).values().filter(func(c: Variant) -> bool: return c is Dictionary and (c as Dictionary).has("wall_swap_from"))
		_ok(knows.is_empty() and not old.has("plan_words"), "an older country's rules know nothing of it")
	var d := RegionDesign.new()
	for rev in range(RegionSwitch.NEAR, RegionSwitch.TOWNED + 1):
		d.country_rev = rev
		_ok(SettlementPlanner.rules_of(d).has("plan_words") == (rev >= RegionSwitch.TOWNED), "number %d %s them" % [rev, "has" if rev >= RegionSwitch.TOWNED else "is without"])
	print("TOWN_FORMS: ", "PASS" if fails == 0 else "FAIL %d" % fails)
	quit(1 if fails > 0 else 0)
