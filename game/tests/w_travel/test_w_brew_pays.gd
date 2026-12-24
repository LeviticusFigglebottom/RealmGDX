extends SceneTree
## Cloud W (spec P80): careful brewing earns between half and twice an honest hour, rough brewing nothing. The station's own
## making and the wise-woman's own offers for a day's three brews, in three worlds; the keys are test_w_craft_live's.
##   BP1  careful: each of the four brews, sold three in a day, is in the band          BP2  rough: none earns
##   BP3  the herbs bought from her instead of gathered still leave the careful brewer something
##   BP4  planted: herbs alone paid for, as before, is caught by BP1's check
##   godot --headless --path game --script res://tests/w_travel/test_w_brew_pays.gd   (exit 0 = all pass)

## An honest hour: seventy-five coppers a day (test_w_fix_luxury_live HONEST_DAY_CP) over eight hours.
const HOUR_CP := 75.0 / 8.0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(600)])


## Coppers an hour for three of `recipe` made with `timing` and sold the same day; `herbs_cp`: what a unit of herbs cost him.
func _hour(s: ValleySession, recipe: String, mat: String, timing: float, herbs_cp: float) -> float:
	var sc := StationCraft.of(s)
	var cost: int = sc.town_cost(s, StationCraft.needs("bench", recipe, mat))
	var got := 0
	for k in 3:
		var made := sc._make(s, 0, "bench", recipe, mat, "gentle", "standard", {"timing": timing})
		if not bool(made.get("ok", false)):
			return -999.0
		var fin := sc._finish_made(s, 0, "bench", made, cost, "standard", recipe, mat)
		got += maxi(1, roundi(float(fin.fair_cp) * StationCraft.glut_factor(k)))
	return (got - 3.0 * cost * herbs_cp) / (3.0 * float(StationCraft.WORK_MINUTES["bench"]) / 60.0)


func _all(sessions: Array, timing: float, herbs_cp := 1.0) -> Array:
	var out: Array = []
	for s: ValleySession in sessions:
		for r: String in ["draught", "decoction"]:
			for m: String in ["herbs", "mushroom"]:
				StationCraft.of(s).skill_by_slot.clear()
				out.append(snappedf(_hour(s, r, m, timing, herbs_cp), 0.1))
	return out


func _in_band(v: Array) -> bool:
	return v.all(func(x: float) -> bool: return x >= HOUR_CP * 0.5 and x <= HOUR_CP * 2.0)


func _run() -> void:
	var ss: Array = []
	for w: Array in [["old_empire", 11], ["dark_age", 3], ["shattered_provinces", 5]]:
		var s := ValleySession.new()
		s.boot({"preset": w[0], "seed": w[1], "jump_in_year": 5, "player_slots": [0]})
		ss.append(s)
	var fine := _all(ss, 1.0)
	_ok("BP1", _in_band(fine), "careful work earns %.1f to %.1f coppers an hour" % [HOUR_CP * 0.5, HOUR_CP * 2.0], fine)
	var rough := _all(ss, 0.1)
	_ok("BP2", rough.all(func(x: float) -> bool: return x <= 0.0), "rough work earns nothing", rough)
	var dear := _all(ss, 1.0, StationCraft.SUPPLY_MARKUP)
	_ok("BP3", dear.all(func(x: float) -> bool: return x > 0.0), "with her own herbs it still pays", dear)
	StationCraft.planted_unpaid = true
	var before := _all(ss, 1.0)
	StationCraft.planted_unpaid = false
	_ok("BP4", not _in_band(before), "PLANTED FAULT: work that is not paid is caught", before)
	print("W_BREW_PAYS: %d failed" % _failed)
	quit(_failed)
