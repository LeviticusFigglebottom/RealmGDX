class_name SitePlansAhead
extends RefCounted
## The plans of a country's dungeons, made on a worker while the ground is being laid (ValleyWorld, after the region's own
## plan is known), so the first who asks for them finds them made: most take tens of milliseconds, a rare one over a second.
## The answer is the same as SiteDungeonRoster.from_region_plan would give on the spot; asked for something else, or before
## anything was begun, it is made there and then.

static var _task := -1
static var _key := ""
static var _got: Dictionary = {}
static var slow_ms := 0                # tests: the worker takes this much longer


static func key_of(region_plan: Dictionary, knobs: Dictionary, overrides: Dictionary) -> String:
	return str([region_plan.get("seed", 0), region_plan.get("sites", []), region_plan.get("hamlets", []), knobs, overrides, ThemeData.active_id(), region_plan.get("country_rev", RegionSwitch.number())]).md5_text()


static func start(region_plan: Dictionary, overrides: Dictionary) -> void:
	drop()
	if region_plan.is_empty():
		return
	var knobs := DungeonRoster.resolve_knobs(overrides)
	var part := {"seed": region_plan.get("seed", 0), "sites": (region_plan.get("sites", []) as Array).duplicate(true),
		"hamlets": (region_plan.get("hamlets", []) as Array).duplicate(true), "country_rev": region_plan.get("country_rev", RegionSwitch.number())}
	var ov := overrides.duplicate(true)
	_key = key_of(region_plan, knobs, overrides)
	var box := {}
	_got = box
	var slow := slow_ms
	FigureModel.settle_at_the_end(drop)      # the game may close before anybody takes them
	_task = WorkerThreadPool.add_task(func() -> void:
		if slow > 0:
			OS.delay_msec(slow)
		box["out"] = SiteDungeonRoster.from_region_plan(part, knobs, {}, ov), false, "the dungeons of the country")


## The roster of `region_plan`: what was begun for it, else made now.
static func take(region_plan: Dictionary, knobs: Dictionary, overrides: Dictionary) -> Dictionary:
	var same := _task >= 0 and _key == key_of(region_plan, knobs, overrides)
	var t0 := Time.get_ticks_usec()
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	var out: Dictionary = _got.get("out", {}) if same else {}
	_got = {}
	LoadTrace.add("site_plans.waited", t0)
	return out if not out.is_empty() else SiteDungeonRoster.from_region_plan(region_plan, knobs, {}, overrides)


static func drop() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_got = {}
