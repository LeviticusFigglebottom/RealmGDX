extends SceneTree
## The rules a village's and a town's common ground is laid by (CommonRules, SquarePaving; docs/cloud/dg/COMMON_GROUND.md).
##   TABLE   every thing it names is made, has its size and a reason, stands by something the table explains; nothing made is without a rule
##   WANTS   a place is offered what it has cause for, and not what it lacks
##   LAID    a village's green and a town's market laid by the rules break none; each rule, broken on purpose, is told
##   PAVED   stone in one piece under the wheels, a kerb beside it, a gutter that falls to its mouth
## godot --headless --path game --script res://world/structures/tests/test_common_rules.gd [-- dump=<dir>]

const V := {"size": "village", "wealth": 2, "trade": "grain", "water_m": 32.0, "has": ["chapel", "moot_hall", "inn"], "law": true, "paved": true}
const T := {"size": "town", "wealth": 2, "trade": "trade", "water_m": 200.0, "has": ["market_hall", "guildhall", "gatehouse", "inn"], "law": true, "paved": true, "bank_m": 1.5}

var _good := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(what: String, good: bool, bad: bool, detail := "") -> void:
	if good and not bad:
		_good += 1
		print("  [PASS] %s; fault caught%s" % [what, (" -- " + detail) if detail != "" else ""])
	else:
		_bad += 1
		printerr("  [FAIL] %s (holds %s, with the fault %s) %s" % [what, good, bad, detail])


func _run() -> void:
	print("== test_common_rules ==")
	var r := CommonRules.table()
	var things: Dictionary = r["things"]
	var bare := r.duplicate(true)
	bare["things"]["well_house"]["for"] = ""
	_ok("every thing is made and has its reason", _whole(r) == "", _whole(bare) == "", _whole(r))
	var made := CommonThings.new()
	var ruled := func(t2: Dictionary) -> bool:
		return CultureForms.THING_SIZES.keys().all(func(k: StringName) -> bool: return not made.has_method("_" + String(k)) or QuarterThings.new().has_method("_" + String(k)) or t2.has(String(k)))
	var less := things.duplicate()
	less.erase("arcade")
	_ok("nothing that is made is without its rule", ruled.call(things), ruled.call(less))
	# WANTS
	var v := _names(CommonRules.wants(V))
	var poor := _names(CommonRules.wants({"size": "village", "wealth": 0, "trade": "timber", "water_m": 400.0, "has": ["bakery"]}))
	_ok("a corn village with a bank has its cross, its well and its wash place, and no second heart", v.has("village_cross") and v.has("well_house") and v.has("wash_stage") and not v.has("bench_tree"), poor.has("village_cross") or poor.has("wash_stage"), ", ".join(v))
	_ok("a wood village without a judge has its tree, no stocks, and no oven beside the baker's", poor.has("bench_tree") and not poor.has("village_stocks") and not poor.has("common_oven"), v.has("bench_tree"), ", ".join(poor))
	var t := _names(CommonRules.wants(T))
	var bad := T.duplicate()
	bad["bank_m"] = 4.0
	bad["wealth"] = 0
	var tp := _names(CommonRules.wants(bad))
	_ok("a town has its conduit, its arcade, its steps where the bank is right", t.has("conduit_house") and t.has("arcade") and t.has("old_steps") and not t.has("well_house"), tp.has("arcade") or tp.has("old_steps"), ", ".join(t))
	# LAID
	for lay: Array in [["a village's green", V, _village(), _village_breaks()], ["a town's market", T, _town(), _town_breaks()]]:
		var g: Dictionary = lay[2]["ground"]
		var laid: Array = lay[2]["laid"]
		var f := CommonRules.faults(lay[1], g, laid)
		_ok("%s, %d things, breaks no rule" % [lay[0], laid.size()], f.is_empty(), CommonRules.faults(lay[1], g, laid + [laid[0]]).is_empty(),
			("%.0f of 100 free" % (CommonRules.free_share(g, laid) * 100.0)) if f.is_empty() else "; ".join(PackedStringArray(f)))
		for br: Array in lay[3]:                                      # [what, type, change, the word it is told by]
			var other: Array = laid.duplicate(true)
			if br[2] is Dictionary and (br[2] as Dictionary).has("add"):
				other.append(br[2]["add"])
			else:
				for o: Dictionary in other:
					if o["type"] == br[1]:
						o.merge(br[2], true)
						break
			var told := CommonRules.faults(lay[1], g, other)
			_ok("told: %s" % br[0], told.any(func(l: String) -> bool: return l.contains(String(br[3]))), f.any(func(l: String) -> bool: return l.contains(String(br[3]))), "; ".join(PackedStringArray(told)))
	_paved()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("dump="):
			_dump(a.trim_prefix("dump="))
	print("COMMON_RULES_SUMMARY: passed=%d failed=%d" % [_good, _bad])
	quit(0 if _bad == 0 else 1)


func _whole(r: Dictionary) -> String:
	var bodies: Dictionary = SettlementPlanner.rules()["bodies"]
	for n: String in r["things"]:
		var t: Dictionary = r["things"][n]
		if not CultureForms.has_type(StringName(n)) or not bodies.has(n):
			return "%s is not made, or has no size" % n
		if String(t["for"]).length() < 12 or String(t["label"]) == "":
			return "%s has no reason" % n
		if (t["beside"] as Array).is_empty() or (t["most"] as Dictionary).is_empty():
			return "%s stands by nothing" % n
		for a: String in t["beside"]:
			if not (r["anchors"] as Dictionary).has(a) and not (r["things"] as Dictionary).has(a):
				return "%s stands by %s, which nobody knows" % [n, a]
		for o: String in t.get("instead_of", []) + t.get("not_with", []):
			if o == n:
				return "%s stands against itself" % n
		for s: String in t["most"]:
			if not (t["sizes"] as Array).has(s):
				return "%s: how many in a %s, where it does not belong" % [n, s]
	return ""


func _names(w: Array) -> Array:
	return w.map(func(o: Dictionary) -> String: return o["type"])


static func _line(a: Vector2, b := Vector2.INF) -> PackedVector2Array:
	return PackedVector2Array([a]) if b == Vector2.INF else PackedVector2Array([a, b])


static func _house(x: float, z: float, dir: Vector2, half := Vector2(4.2, 4.0)) -> Dictionary:
	return {"pos": Vector2(x, z), "dir": dir, "half": half, "door": Vector2(x, z) + dir * half.y}


static func _thing(type: String, x: float, z: float, dir: Vector2) -> Dictionary:
	return {"type": type, "pos": Vector2(x, z), "dir": dir}


const S := Vector2(0, 1)
const N := Vector2(0, -1)
const E := Vector2(1, 0)
const W := Vector2(-1, 0)


## A green north of the road, a lane to the water at its south.
static func _village() -> Dictionary:
	var poly := PackedVector2Array([Vector2(-20, -14), Vector2(19, -14), Vector2(21, 9), Vector2(-21, 9)])
	return {"ground": {"poly": poly, "middle": Vector2(0, -4), "flow": W,
		"anchors": {"ways_meet": [_line(Vector2(0, 7))], "way": [_line(Vector2(-60, 5), Vector2(60, 5)), _line(Vector2(-60, 9), Vector2(60, 9))], "way_in": [_line(Vector2(-21, 7)), _line(Vector2(21, 7))],
			"edge": [_line(Vector2(-20, -14), Vector2(19, -14)), _line(Vector2(19, -14), Vector2(21, 9)), _line(Vector2(-20, -14), Vector2(-21, 9))], "hall": [_line(Vector2(-9, -14.6))], "inn": [_line(Vector2(9, 11.2))],
			"shrine": [_line(Vector2(24, -13), Vector2(24, -3))], "water": [_line(Vector2(-40, 39), Vector2(40, 39))], "house_corner": [_line(Vector2(3.4, 11.4))]},
		"ways": [{"points": PackedVector2Array([Vector2(-60, 7), Vector2(60, 7)]), "half_width": 2.0}, {"points": PackedVector2Array([Vector2(0, 7), Vector2(0, 38)]), "half_width": 1.4}],
		"houses": [_house(-9, -18.6, S), _house(1, -18.6, S), _house(11, -18.6, S), _house(28, -8, W, Vector2(5.0, 4.0)), _house(7.6, 15.4, N), _house(-7, 15.4, N), _house(16.5, 15.4, N)]},
		"laid": [_thing("village_cross", 0, -1.6, S), _thing("well_house", 9.5, 1.4, S), _thing("notice_post", -5.2, -13.2, S), _thing("village_stocks", -14.8, -8.6, E),
			_thing("common_oven", 15.0, -9.2, W), _thing("stray_pound", -27.2, 0.2, S), _thing("bier_house", 26.0, 0.5, W), _thing("wash_stage", -8.0, 36.0, N), _thing("corner_stone", 2.4, 11.6, W)]}


static func _village_breaks() -> Array:
	return [["a second well", "", {"add": _thing("well_house", -12, 1.4, S)}, "too many"], ["the tree beside the cross", "", {"add": _thing("bench_tree", 0, -9, S)}, "on one ground"],
		["the old cross beside the new", "", {"add": _thing("market_cross", 0, -9, S)}, "both"], ["the well in the road", "well_house", {"pos": Vector2(9.5, 5.5)}, "well_house: stands in a way"],
		["the pound in the middle", "stray_pound", {"pos": Vector2(8, -5)}, "stands in the middle"], ["the wash place above the well", "wash_stage", {"pos": Vector2(22, 36)}, "above the well_house"],
		["the board before the hall's door", "notice_post", {"pos": Vector2(-9, -12.8)}, "before a door"], ["a bier house by no shrine", "bier_house", {"pos": Vector2(-32, -20)}, "m from shrine"],
		["the stocks in the well's front", "village_stocks", {"pos": Vector2(9.5, -3.0), "dir": S}, "no room beside"], ["a stone where no wheel passes", "corner_stone", {"pos": Vector2(1.5, -14.2)}, "no way passes"]]


## A market with its stalls in the middle, shops along the north, the gate far to the east.
static func _town() -> Dictionary:
	var poly := PackedVector2Array([Vector2(-22, -17), Vector2(24, -17), Vector2(24, 15), Vector2(-22, 15)])
	var laid: Array = [_thing("conduit_house", -5.4, 4.0, S), _thing("arcade", 1.0, -15.0, S), _thing("arcade", 10.6, -15.0, S), _thing("weigh_beam", 20.4, -3.0, W), _thing("guild_boards", 16.2, 7.6, S),
		_thing("wall_lamp", 20.6, 15.9, N), _thing("wall_lamp", -17.0, -16.2, S), _thing("corner_stone", -10.95, 16.6, W), _thing("toll_court", 51.0, 12.0, E), _thing("old_steps", -42.0, 6.0, E), _thing("terrace_garden", -42.0, -2.6, E)]
	for k in 4:
		laid.append(_thing("market_stall", 3.0 + k * 3.6, -4.6, S))
	return {"ground": {"poly": poly, "middle": Vector2(2, -3),
		"anchors": {"ways_meet": [_line(Vector2(-14, 12))], "way": [_line(Vector2(-60, 9.5), Vector2(60, 9.5))], "way_in": [_line(Vector2(24, 12)), _line(Vector2(-14, -17)), _line(Vector2(-22, 12))],
			"hall": [_line(Vector2(-18, 0))], "guild": [_line(Vector2(6, 16))], "shop_fronts": [_line(Vector2(-4, -17), Vector2(16, -17))], "stalls": [_line(Vector2(1.5, -4.6), Vector2(15.5, -4.6))],
			"gate": [_line(Vector2(58, 12))], "bank": [_line(Vector2(-46.3, -14), Vector2(-46.3, 30))], "house_corner": [_line(Vector2(-10.0, 16.6))], "corner": [_line(Vector2(24, 15))], "low_point": []},
		"ways": [{"points": PackedVector2Array([Vector2(-36, 12), Vector2(60, 12)]), "half_width": 2.5}, {"points": PackedVector2Array([Vector2(-14, 12), Vector2(-14, -60)]), "half_width": 2.0}],
		"houses": [_house(1.0, -21.0, S), _house(10.6, -21.0, S), _house(20.0, -21.0, S), _house(-5.8, 20.6, N), _house(3.4, 20.6, N), _house(12.6, 20.6, N), _house(21.6, 20.9, N)]},
		"laid": laid}


static func _town_breaks() -> Array:
	return [["the conduit in the way", "conduit_house", {"pos": Vector2(-13, 4)}, "stands in a way"], ["the old fountain beside the conduit", "", {"add": _thing("market_fountain", 4, 3, S)}, "both"],
		["the beam far from the stalls", "weigh_beam", {"pos": Vector2(-17, -12)}, "m from "], ["the arcade off its fronts", "arcade", {"pos": Vector2(1, -11)}, "m from shop_fronts"],
		["the beam before the stalls", "weigh_beam", {"pos": Vector2(8, 0.0), "dir": S}, "before a stall"], ["lamps in a row", "", {"add": _thing("wall_lamp", 17.0, 15.9, N)}, "two within"],
		["steps on level ground", "old_steps", {"pos": Vector2(-34, 6)}, "m from bank"], ["a village's well in a town", "", {"add": _thing("well_house", 5, 3, S)}, "no place of this size"],
		["clutter", "", {"add": {"type": "market_fountain", "pos": Vector2(8, 2), "dir": S, "half": Vector2(16, 11)}}, "of the ground is free"]]


# ------------------------------------------------------------------ paving

func _paved() -> void:
	var tg: Dictionary = _town()["ground"]
	tg["stalls"] = (_town()["laid"] as Array).filter(func(o: Dictionary) -> bool: return o["type"] == "market_stall").map(func(o2: Dictionary) -> Dictionary:
		return {"pos": o2["pos"], "dir": o2["dir"], "half": CommonRules.half("market_stall")})
	var falls := func(p: Vector2) -> float: return -0.02 * p.x - 0.01 * p.y
	var dips := func(p: Vector2) -> float: return 0.012 * absf(p.x - 3.0)
	var t0 := Time.get_ticks_usec()
	var a := SquarePaving.lay(tg, "town", 1, falls)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var scrap := a.duplicate(true)
	for q: Array in scrap["rects"]:
		if q[1] == "DIRT" or q[1] == "GRAVEL" and q[2] == "the land's own" and (q[0] as Rect2).get_area() > 30.0:
			q[1] = "GRAVEL"
	(scrap["rects"] as Array).append([Rect2(100, 100, 0.5, 0.5), "COBBLE", "nobody knows"])
	_ok("a town's paving is whole: %d pieces, %.0f m2 under wheels, %.0f m of kerb" % [(a["rects"] as Array).size(), a["wheel_m2"], a["kerb_m"]], SquarePaving.faults(a, "town").is_empty(), SquarePaving.faults(scrap, "town").is_empty(),
		"%.1f ms; %s" % [ms, "; ".join(PackedStringArray(SquarePaving.faults(a, "town") + SquarePaving.faults(scrap, "town")))])
	var twice := a.duplicate(true)
	(twice["rects"] as Array).append((a["rects"] as Array)[0])
	_ok("no ground is laid twice, all of it is laid", _area(a) > 0.98 and _area(a) < 1.02 and SquarePaving.faults(a, "town").is_empty(), SquarePaving.faults(twice, "town").is_empty(), "%.3f of the square" % _area(a))
	var b := SquarePaving.lay(tg, "town", 1, dips)
	_ok("the gutter falls to its mouth, by the ground: at the low end, or in the dip", _mouth(a, falls) and _mouth(b, dips), _mouth(a, dips), "%s; %s" % [a["mouths"], b["mouths"]])
	var vg: Dictionary = _village()["ground"]
	var c := SquarePaving.lay(vg, "village", 1, falls)
	var d := SquarePaving.lay(vg, "village", 3, falls)
	_ok("a village pays for a kerb only when it is rich, and its green stays green", float(c["kerb_m"]) == 0.0 and float(d["kerb_m"]) > 20.0 and _share(c, "") > 0.5, float(a["kerb_m"]) == 0.0, "%.0f of 100 grass" % (_share(c, "") * 100.0))
	# a lane that only cuts the ground's corner lays no scrap of stone there
	var cut := vg.duplicate(true)
	(cut["ways"] as Array).append({"points": PackedVector2Array([Vector2(-26, -10), Vector2(-14, -20)]), "half_width": 1.0})
	var e := SquarePaving.lay(cut, "village", 3, falls)
	_ok("a way that cuts a corner leaves no scrap", SquarePaving.faults(e, "village").is_empty(), SquarePaving.faults({"rects": [[Rect2(0, 0, 3, 3), "COBBLE", "wheels"]], "gutter": PackedVector2Array(), "mouths": []}, "village").is_empty())


func _area(p: Dictionary) -> float:
	var s := 0.0
	for q: Array in p["rects"]:
		s += (q[0] as Rect2).get_area()
	return s / (46.0 * 32.0)


func _share(p: Dictionary, mat: String) -> float:
	var s := 0.0
	var all := 0.0
	for q: Array in p["rects"]:
		all += (q[0] as Rect2).get_area()
		s += (q[0] as Rect2).get_area() if q[1] == mat else 0.0
	return s / all


## Every mouth lies lower than the gutter within 3 m on both hands, and the lowest place of all has one.
func _mouth(p: Dictionary, height: Callable) -> bool:
	var g: PackedVector2Array = p["gutter"]
	if g.size() < 10 or (p["mouths"] as Array).is_empty():
		return false
	var low := INF
	for q in g:
		low = minf(low, float(height.call(q)))
	var got := INF
	for m: Array in p["mouths"]:
		var near := g[0]
		for q2 in g:
			if q2.distance_to(m[0]) < near.distance_to(m[0]):
				near = q2
		got = minf(got, float(height.call(near)))
		for q3 in g:
			if q3.distance_to(near) < 3.0 and float(height.call(q3)) < float(height.call(near)) - 0.001:
				return false
	return got <= low + 0.02


# ------------------------------------------------------------------ for the picture (tools/common_plan.py)

func _dump(dir: String) -> void:
	for n: String in ["village", "town"]:
		var ex := _village() if n == "village" else _town()
		var g: Dictionary = ex["ground"]
		g["stalls"] = (ex["laid"] as Array).filter(func(o: Dictionary) -> bool: return o["type"] == "market_stall").map(func(o2: Dictionary) -> Dictionary:
			return {"pos": o2["pos"], "dir": o2["dir"], "half": CommonRules.half("market_stall")})
		var pv := SquarePaving.lay(g, n, 2, func(p: Vector2) -> float: return -0.02 * p.x - 0.01 * p.y)
		var xy := func(p: Vector2) -> Array: return [p.x, p.y]
		var doc := {"rects": (pv["rects"] as Array).map(func(q: Array) -> Array: return [q[0].position.x, q[0].position.y, q[0].size.x, q[0].size.y, q[1], q[2]]), "gutter": Array(pv["gutter"]).map(xy),
			"mouths": (pv["mouths"] as Array).map(func(m: Array) -> Array: return [m[0].x, m[0].y, m[1].x, m[1].y]),
			"ways": (g["ways"] as Array).map(func(w: Dictionary) -> Dictionary: return {"points": Array(w["points"]).map(xy), "half": w["half_width"]}),
			"houses": (g["houses"] as Array).map(func(h: Dictionary) -> Array: return [h["pos"].x, h["pos"].y, h["dir"].x, h["dir"].y, h["half"].x, h["half"].y]),
			"laid": (ex["laid"] as Array).map(func(o: Dictionary) -> Array:
				var hf := CommonRules.half(o["type"], CommonRules.table())
				return [o["type"], o["pos"].x, o["pos"].y, o["dir"].x, o["dir"].y, hf.x, hf.y])}
		FileAccess.open("%s/%s.plan.json" % [dir, n], FileAccess.WRITE).store_string(JSON.stringify(doc))
