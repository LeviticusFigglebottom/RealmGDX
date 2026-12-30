extends SceneTree
## A new journey does not wait for its wide country: the menu plans it on a worker while the player chooses where to begin and makes his
## character, and the journey reads that very plan. CA1 the origin page has it made; CA2 the journey reads it and plans nothing, and it is
## the plan the journey would have made; CA3 begun at once, while the menu's is still in work, the journey waits for the rest of it and
## does not make it twice. CA4 while he waits behind a loading card, the card goes on moving, through the plan and the design. Planted: another seed than the menu planned is planned anew.
##   REALM_REGION=1 godot --headless --path game --script res://world/region/tests/test_country_ahead.gd

const Shelf := preload("res://world/region/region_plan_shelf.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlan := preload("res://world/region/region_plan.gd")

var passed := 0
var failed := 0


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


func _plans() -> int:
	var n := 0
	for f: String in DirAccess.get_files_at(Shelf.DIR):
		n += 1 if f.begins_with(Shelf.PREFIX) and f.ends_with(".bin") else 0
	return n


func _clear() -> void:
	for f: String in DirAccess.get_files_at(Shelf.DIR):
		if f.begins_with(Shelf.PREFIX):
			DirAccess.remove_absolute(Shelf.DIR.path_join(f))


func _menu(seed_v: int) -> MainMenu:
	var menu := MainMenu.new()
	root.add_child(menu)
	await process_frame
	menu.start_new_game_flow(1)
	menu.set_world_seed(seed_v)
	menu.set_wizard_step(MainMenu.STEP_ORIGIN)
	await process_frame
	return menu


## Begins the journey the menu has ready, as LivingValley boots it, and asks for its country: [the plan, ms].
func _begin(menu: MainMenu) -> Array:
	var cfg := menu.launch_new_world()
	var s := ValleySession.new()
	var got := s.boot({"preset": String(cfg.get("preset", "old_empire")), "seed": int(cfg.get("seed", 1)), "jump_in_year": 2, "player_slots": [0],
		"config_overrides": cfg.get("overrides", {}), "settlement_id": int(cfg.get("settlement_id", 0)), "background": cfg.get("background", {}),
		"chronicle": cfg.get("chronicle"), "chronicle_state_hash": String(cfg.get("state_hash", "")), "opening_start": true, "journey_mode": "new_game", "country_rows": cfg.get("country_rows")})
	if not bool(got.get("ok", false)):
		return [{}, 0, str(got)]
	var t0 := Time.get_ticks_msec()
	var plan := RegionDesign.plan_for(s, s.active_settlement_id, s.world_seed, {})
	return [plan, Time.get_ticks_msec() - t0, ""]


## The longest the loading card would stand still while a country is planned from nothing and designed. Planted: the plan made on the
## main thread, as it was.
func _card(plan: Dictionary) -> void:
	var saw := [0, 0]                      # when the card was last asked to draw, the longest between two
	var asked := func() -> void:
		var now := Time.get_ticks_msec()
		saw[1] = maxi(saw[1], now - int(saw[0]))
		saw[0] = now
	var inputs := RegionPlanInputs.build(5, RegionPlanInputs.demo_settlements(), 0, {}, "", 1)
	_clear()
	saw[0] = Time.get_ticks_msec()
	LoadTrace.pump = asked
	var made := Shelf.plan(inputs)
	asked.call()
	var still_plan: int = saw[1]
	var t0 := Time.get_ticks_msec()
	RegionPlanner.plan(inputs)
	var alone := Time.get_ticks_msec() - t0
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(4)
	saw[0] = Time.get_ticks_msec()
	saw[1] = 0
	var d := RegionDesign.new()
	d.setup(bel, 4, plan)
	asked.call()
	LoadTrace.pump = Callable()
	_ok(not made.has("error") and still_plan < 500 and alone > 1000, "CA4 the card moves while the country is planned", "never still for more than %d ms; planted, on the main thread: %d ms" % [still_plan, alone])
	print("    the design: %d ms, the card still for %d ms at most; %s" % [d.setup_ms, saw[1], str(d.setup_split)])


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	OS.set_environment("REALM_COUNTRY", "wide")
	_clear()
	var menu: MainMenu = await _menu(3)
	var t0 := Time.get_ticks_msec()
	while _plans() == 0 and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	_ok(_plans() == 1, "CA1 the page where he chooses his place has the country made", "%d ms on a worker" % (Time.get_ticks_msec() - t0))
	var hits: int = Shelf.hits
	var got: Array = await _begin(menu)
	var plan: Dictionary = got[0]
	_ok(Shelf.hits == hits + 1 and _plans() == 1 and plan.has("wide") and RegionPlan.compute_digest(plan) == String(plan.get("digest", "")), "CA2 the journey reads that very plan", "%d ms, %s" % [got[1], got[2]])
	menu.queue_free()
	await process_frame
	_clear()
	var quick: MainMenu = await _menu(4)
	hits = Shelf.hits
	var got2: Array = await _begin(quick)
	_ok((got2[0] as Dictionary).has("wide") and int(got2[0]["seed"]) == 4 and _plans() == 1, "CA3 begun at once, it is made once", "%d ms, read %d times" % [got2[1], Shelf.hits - hits])
	_ok(String(got2[0]["digest"]) != String(plan["digest"]) and Shelf.hits - hits <= 1, "planted: another world's plan is not taken for this one's")
	quick.queue_free()
	await process_frame
	await _card(got2[0])
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
