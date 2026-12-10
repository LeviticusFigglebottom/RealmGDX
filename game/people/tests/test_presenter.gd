extends SceneTree
## The inn presenter: schedules become reference patrons with VoxelNpc actions (no new art).
##   godot --headless --path game --script res://people/tests/test_presenter.gd

const Seed := preload("res://people/inn_seed.gd")
const P := preload("res://people/inn_presenter.gd")
const U := preload("res://people/tests/t_util.gd")

const ACTIONS := [&"drink", &"talk", &"dice", &"strum", &"sleep", &"wipe", &"watch"]


func _init() -> void:
	var u = U.new("presenter")
	var s = Seed.build()
	s.advance_to(s.tick + 60)
	var eve: Array = P.patrons(s)
	print("19:00: ", eve.map(func(e): return "%s=%s" % [s.first_name(int(e.person)), e.action]))
	u.check(eve.size() >= 6, "at least 6 regulars on show at 19:00", eve.size())
	var ok := true
	for e in eve:
		ok = ok and (e.action in ACTIONS) and (e.recipe.is_empty() or e.recipe.has("held"))
	u.check(ok, "every patron has a known VoxelNpc action and a held prop")
	var acts := {}
	for e in eve:
		acts[e.action] = true
	u.check(acts.size() >= 3, "the room is varied (>= 3 different actions)", acts.keys())
	s.advance_to(s.day_of(s.tick) * 1440 + 1440 + 2 * 60)
	var late: Array = P.patrons(s)
	print("02:00: ", late.map(func(e): return "%s=%s" % [s.first_name(int(e.person)), e.action]))
	var shut := true
	var n_sleep := 0
	for e in late:
		if e.action == &"sleep" and not e.recipe.is_empty():
			n_sleep += 1
			shut = shut and e.recipe.get("eyes", &"") == &"shut" and e.recipe.held == &"none"
	u.check(n_sleep >= 1 and shut, "late sleepers are drawn eyes shut, nothing held", n_sleep)
	u.check(P.changed(eve, late).size() >= 1, "changed() reports who to re-setup")
	quit(u.finish())
