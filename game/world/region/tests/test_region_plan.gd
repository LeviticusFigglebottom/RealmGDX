extends SceneTree
## Region plan: format, validity, determinism, knobs (docs/slice/region/PLAN_FORMAT.md).

const RegionPlan := preload("res://world/region/region_plan.gd")
const RegionPlanner := preload("res://world/region/region_planner.gd")
const RegionPlanInputs := preload("res://world/region/region_plan_inputs.gd")
const RegionPlanValidator := preload("res://world/region/region_plan_validator.gd")

var _passed := 0
var _failed := 0


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		print("  [FAIL] %s%s" % [label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var inputs := RegionPlanInputs.build(1, [], 0, {})
	_check(not inputs.has("error"), "[RGN-01] inputs build from data/", String(inputs.get("error", "")))
	var plan := RegionPlanner.plan(inputs)
	_check(not plan.has("error"), "[RGN-02] planner returns a plan", String(plan.get("error", "")))
	print("  plan ms: %d  digest %s  stats %s" % [Time.get_ticks_msec() - t0, String(plan.get("digest", "")), str(plan.get("stats", {}))])
	var res := RegionPlanValidator.validate(plan, inputs, {"minimal": true})
	_check(bool(res["ok"]), "[RGN-03] skeleton plan is valid (minimal)", str(res["errors"]))
	var again := RegionPlanner.plan(RegionPlanInputs.build(1, [], 0, {}))
	_check(String(again.get("digest", "x")) == String(plan.get("digest", "y")), "[RGN-04] same inputs, same digest")
	var back := RegionPlan.from_json_text(RegionPlan.to_json_text(plan))
	_check(RegionPlan.compute_digest(back) == String(plan.get("digest", "")), "[RGN-05] JSON round trip keeps the digest")

	print("REGION_PLAN: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
