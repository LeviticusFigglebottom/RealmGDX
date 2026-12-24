extends SceneTree
## Cloud W (spec A112): careful work at the loom and the wheel earns an honest hour, rough work loses some of its stuff. The
## station's own making and its buyer's own prices for a day's three pieces, in three worlds, every recipe, material and
## process; the player's keys are test_w_crafts_two_live's.
##   CP1  a practised careful hand: 9 to 14 coppers an hour at everything, whether he sells one a day or three      CP2  a careful beginner earns, and less than that
##   CP3  one press (simple, standard) at least does not lose                   CP4  rough work loses at everything
##   CP5  the more it is made of the more it is worth: the dyed, the glazed and the heavier
##   CP6  PLANTED: stuff alone paid for is caught by CP1's check
##   godot --headless --path game --script res://tests/w_travel/test_w_crafts_two_pays.gd   (exit 0 = all pass)

const BAND := Vector2(9.0, 14.0)
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	_failed += int(not good)
	print("  [%s] [%s] %s  -- %s" % ["PASS" if good else "FAIL", id, what, str(detail).left(900)])


## Every piece the two stations make in every world: {what: coppers an hour}, `n` of a kind sold in the day.
func _all(ss: Array, hand: int, mode: String, hands: Dictionary, worth := {}, n := 3) -> Dictionary:
	var out := {}
	for i in ss.size():
		var s: ValleySession = ss[i]
		var sc := StationCraft.of(s)
		for st: String in ["loom", "wheel"]:
			for r: Dictionary in StationCraft.RECIPES[st]:
				for m: Dictionary in StationCraft.MATERIALS[st]:
					for pr: Dictionary in StationCraft.PROCESS_CHOICES[st]:
						var cost := sc.town_cost(s, StationCraft.needs(st, r["id"], m["id"], pr["id"]))
						var got := 0
						var fair := 0
						for k in n:
							sc.skill_by_slot[0] = {st: hand}
							var made := sc._make(s, 0, st, r["id"], m["id"], pr["id"], mode, hands)
							if not bool(made.get("ok", false)):
								_ok("CP0", false, "%s/%s/%s cannot be made" % [r["id"], m["id"], pr["id"]], made)
								return {}
							var fin := sc._finish_made(s, 0, st, made, cost, mode, r["id"], m["id"])
							fair += int(fin["fair_cp"])
							sc.buyers = {str(StationCraft._settlement(s, 0)): {st: {"glut": k, "spent_cp": 0, "day": StationCraft._day(s)}}}
							got += int(sc.quote(s, 0, st, s.m9_world.item_ledger.get_item(0, int(fin["item_id"])))["price"])
						var key := "%d %s/%s/%s" % [i, r["id"], m["id"], pr["id"]]
						out[key] = snappedf(float(got - n * cost) / (float(n) * StationCraft.minutes_of(st, r["id"], pr["id"]) / 60.0), 0.1)
						worth[key] = fair / n
	return out


static func _span(v: Dictionary) -> String:
	var a := v.values()
	return "%.1f to %.1f in %d" % [a.min(), a.max(), a.size()] if not a.is_empty() else "nothing"


## The entries on the wrong side of nothing: below it (`side` -1) or above it (1).
static func _odd(v: Dictionary, side: float) -> Array:
	return v.keys().filter(func(k: String) -> bool: return float(v[k]) * side >= 0.0).map(func(k: String) -> String: return "%s %s" % [k, v[k]])


static func _in_band(v: Dictionary) -> bool:
	return not v.is_empty() and v.values().all(func(x: float) -> bool: return x >= BAND.x and x <= BAND.y)


func _run() -> void:
	var ss: Array = []
	for w: Array in [["old_empire", 11], ["dark_age", 3], ["shattered_provinces", 5]]:
		var s := ValleySession.new()
		s.boot({"preset": w[0], "seed": w[1], "jump_in_year": 5, "player_slots": [0]})
		ss.append(s)
		print("  %s: cloth %d timber %d stone %d; purses %d %d" % [w[0], s.surfaces.buy_price(&"cloth"), s.surfaces.buy_price(&"timber"), s.surfaces.buy_price(&"stone"), StationCraft.of(s).buyer_purse(s, "loom"), StationCraft.of(s).buyer_purse(s, "wheel")])
	var worth := {}
	var best := {"skill_override": 0.4 * StationCraft.SKILL_MAX + 60.0}
	var fine := _all(ss, StationCraft.SKILL_MAX, "deep", best, worth)
	var one := _all(ss, StationCraft.SKILL_MAX, "deep", best, {}, 1)
	_ok("CP1", _in_band(fine) and _in_band(one), "a practised careful hand earns %.0f to %.0f an hour, three a day or one" % [BAND.x, BAND.y], [_span(fine), _span(one)])
	var green := _all(ss, StationCraft.SKILL_START, "deep", {"skill_override": 0.4 * StationCraft.SKILL_START + 60.0})
	_ok("CP2", not green.is_empty() and green.values().all(func(x: float) -> bool: return x > 3.0 and x <= BAND.y), "a careful beginner earns something near it", _span(green))
	var press := _all(ss, StationCraft.SKILL_START, "simple", {"timing": 0.75})
	_ok("CP3", not press.is_empty() and press.values().all(func(x: float) -> bool: return x > 0.0), "one press, his first day, does not lose", [_span(press), _odd(press, -1.0)])
	var rough := _all(ss, StationCraft.SKILL_START, "deep", {"skill_override": 0.4 * StationCraft.SKILL_START})
	_ok("CP4", not rough.is_empty() and rough.values().all(func(x: float) -> bool: return x < 0.0), "rough work loses", [_span(rough), _odd(rough, 1.0)])
	var dearer := true
	for k: String in worth:
		if not k.ends_with("/plain"):
			dearer = dearer and int(worth[k]) > int(worth[k.get_base_dir() + "/plain"])
		for heavy: Array in [["/wool/", "/flax/"], ["/stony/", "/red/"]]:
			if k.contains(heavy[0]):
				dearer = dearer and int(worth[k]) > int(worth[k.replace(heavy[0], heavy[1])])
	_ok("CP5", dearer, "dye, glaze and heavier stuff are worth more", worth)
	var pay: Dictionary = StationCraft.town_doc()["pay"]
	var hour: float = pay["hour_cp"]
	pay["hour_cp"] = 0.0
	var unpaid := _all(ss, StationCraft.SKILL_MAX, "deep", best)
	pay["hour_cp"] = hour
	_ok("CP6", not _in_band(unpaid), "PLANTED: hours nobody pays for are caught", _span(unpaid))
	print("W_CRAFTS_TWO_PAYS: %d failed" % _failed)
	quit(_failed)
