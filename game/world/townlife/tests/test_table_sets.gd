extends SceneTree
## Cloud CT: what stands on an inn's tables (TableSets, towns/table.json). No world: a table is drawn on paper, 2.5 by 0.8 m, benches both sides.
##   TS1  every thing a people may be served has its body, and every people of the game has its row
##   TS2  before each who sits at the table there is a mug, and to the hand: within 0.7 m of him, on the board whole
##   TS3  nothing stands in another thing, on air or over the edge (planted: a table half as wide is found out)
##   TS4  a bench with no table before it gets nothing, a table with nobody at it neither
##   TS5  by the hour: food at noon, bones as the meal ends, late more empty mugs than full, a light when it is dark and none at noon
##   TS6  no two peoples' tables are laid alike, a poor inn's not as a rich one's, and the same evening is laid the same again
##   TS7  a house whose benches have no table gets its people's small ones: before each bench place or its neighbour's, a mug on it, never where the
##        way past would be shut (planted: a wall 1.2 m before the bench) nor before a bench that has its table; as high as its body is drawn
##   TS8  the bench place that is left for the player (the last) has its table first, and that one has no body: he comes and goes freely
##   TS9  nobody eats today what he ate yesterday, and four at one table do not all eat the same; between a mug and the edge is a hand's breadth
##   godot --headless --path game --script res://world/townlife/tests/test_table_sets.gd

const Y := 0.875
const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]

var fails := 0
var wide := 0.4                    # half the table's width


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _initialize() -> void:
	_run.call_deferred()


func top(p: Vector2) -> float:
	return Y if absf(p.x) <= 1.25 and absf(p.y) <= wide else NAN


static func four() -> Array:
	return [{"key": "a", "pos": Vector3(-0.62, 0, -0.81), "yaw": 0.0}, {"key": "b", "pos": Vector3(0.62, 0, -0.81), "yaw": 0.0},
		{"key": "c", "pos": Vector3(-0.62, 0, 0.81), "yaw": PI}, {"key": "d", "pos": Vector3(0.62, 0, 0.81), "yaw": PI}]


func astray(things: Array) -> Array:
	var out: Array = []
	for i in things.size():
		var p := Vector2(things[i]["pos"].x, things[i]["pos"].z)
		var r := TableSets.half_of(things[i]["model"])
		for c: Vector2 in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r)]:
			if absf((p + c * 0.85).x) > 1.25 or absf((p + c * 0.85).y) > 0.4:
				out.append("%s over the edge" % things[i]["model"])
				break
		for k in i:
			if Vector2(things[k]["pos"].x, things[k]["pos"].z).distance_to(p) < r + TableSets.half_of(things[k]["model"]) - 0.001:
				out.append("%s in %s" % [things[i]["model"], things[k]["model"]])
	return out


func _run() -> void:
	var bodies: Array = []
	for p: String in (TableSets.doc()["peoples"] as Dictionary):
		var f := TableSets.fare(p)
		var names: Array = [f["jug"]] + (f["shared"] as Array) + (f["games"] as Array)
		for m: String in f["mugs"]:
			names.append_array(["mug_" + m, "mug_" + m + "_e"])
		for d: String in (f["day"] as Array) + (f["morning"] as Array):
			names.append("dish_" + d)
		bodies.append_array(names.filter(func(n: String) -> bool: return not AiVoxelModels.has_model(n)))
	_ok("TS1", bodies.is_empty() and PEOPLES.all(func(p2: String) -> bool: return (TableSets.doc()["peoples"] as Dictionary).has(p2)) and AiVoxelModels.has_model("candle_lit") and AiVoxelModels.has_model("dish_done"),
		"every people has its table, and every thing on it a body", str(bodies))
	var no_mug: Array = []
	var bad: Array = []
	var n := 0
	for p3: String in PEOPLES:
		for w in 4:
			for h: float in [7.0, 12.5, 16.0, 19.0, 20.8, 22.5]:
				var things := TableSets.plan(four(), top, h, p3, w, 7)
				n += things.size()
				for s: Dictionary in four():
					var mine := things.filter(func(x: Dictionary) -> bool: return x["key"] == s["key"] and String(x["model"]).begins_with("mug_"))
					if mine.size() != 1 or Vector2(mine[0]["pos"].x, mine[0]["pos"].z).distance_to(Vector2(s["pos"].x, s["pos"].z)) > 0.75:
						no_mug.append("%s %d %.0f" % [p3, w, h])
				for b: String in astray(things):
					bad.append("%s %d %.1f: %s" % [p3, w, h, b])
	_ok("TS2", no_mug.is_empty(), "a mug to everybody's hand", str(no_mug.slice(0, 6)))
	wide = 0.8                          # the plan believes in a wider table than there is
	var fault := astray(TableSets.plan(four().map(func(s2: Dictionary) -> Dictionary: return s2.merged({"pos": s2["pos"] * Vector3(1.0, 1.0, 0.5)}, true)), top, 19.0, "hearthfolk", 2, 7))
	fault.append_array(astray(TableSets.plan([{"key": "a", "pos": Vector3(0, 0, -1.2), "yaw": 0.0}], top, 19.0, "hearthfolk", 2, 7)))
	wide = 0.4
	_ok("TS3", bad.is_empty() and not fault.is_empty(), "%d things in %d rooms, each whole on the board and in no other (planted: %d found)" % [n, PEOPLES.size() * 24, fault.size()], str(bad.slice(0, 6)))
	var full: Array = TableSets.plan(four(), top, 19.0, "hearthfolk", 1, 7, 0, [], true)
	var feasts := func(xs: Array) -> int: return xs.filter(func(x: Dictionary) -> bool: return x["model"] == "dish_feast").size()
	_ok("TS11", int(feasts.call(full)) >= 1 and int(feasts.call(TableSets.plan(four(), top, 19.0, "hearthfolk", 1, 7))) == 0 and astray(full).is_empty(),
		"a house that heaps its tables has a full board on each, whole and in nothing else; others have none", str(astray(full)))
	_ok("TS4", TableSets.plan([{"key": "a", "pos": Vector3(6, 0, 0), "yaw": 0.0}], top, 19.0, "hearthfolk", 1, 7).is_empty() and TableSets.plan([], top, 19.0, "hearthfolk", 1, 7).is_empty(),
		"no table, nothing; nobody, nothing")
	var count := func(h2: float, what: String) -> int:
		var c := 0
		for s3 in 30:
			c += TableSets.plan(four(), top, h2, "hearthfolk", 1, s3).filter(func(x: Dictionary) -> bool: return String(x["model"]).match(what)).size()
		return c
	var by := {"noon": count.call(11.2, "dish_*") - count.call(11.2, "dish_done"), "noon_done": count.call(11.2, "dish_done"), "end_done": count.call(14.8, "dish_done"), "end": count.call(14.8, "dish_*") - count.call(14.8, "dish_done"),
		"late_empty": count.call(23.0, "mug_*_e"), "late": count.call(23.0, "mug_*") - count.call(23.0, "mug_*_e"), "late_food": count.call(23.0, "dish_*"), "light": count.call(19.0, "candle_lit"), "noon_light": count.call(12.0, "candle_lit"),
		"games": count.call(23.0, "dice_*") + count.call(23.0, "card_*")}
	_ok("TS5", by["noon"] > 60 and by["noon_done"] == 0 and by["end_done"] > by["end"] and by["late_empty"] > 2 * by["late"] and by["late_food"] == 0 and by["light"] >= 25 and by["noon_light"] == 0 and by["games"] > 10,
		"by the hour", str(by))
	var laid := func(p4: String, w2: int) -> String:
		var a: Array = TableSets.plan(four(), top, 19.0, p4, w2, 7).map(func(x: Dictionary) -> String: return x["model"])
		a.sort()
		return ",".join(PackedStringArray(a))
	var seen := {}
	for p5: String in PEOPLES:
		seen[laid.call(p5, 1)] = p5
	_ok("TS6", seen.size() >= 9 and laid.call("hearthfolk", 0) != laid.call("hearthfolk", 3) and str(TableSets.plan(four(), top, 19.0, "imperial", 2, 7)) == str(TableSets.plan(four(), top, 19.0, "imperial", 2, 7)),
		"%d different tables of ten peoples" % seen.size())
	var bench: Array = range(4).map(func(i: int) -> Dictionary: return {"key": "b%d" % i, "pos": Vector3(0.75 * i, 0, 0), "yaw": 0.0})
	var hall := func(p: Vector2) -> float: return 0.0
	var narrow := func(p: Vector2) -> float: return 0.0 if p.y < 1.2 else 2.0
	var said: Array = []
	for p6: String in PEOPLES:
		var all := TableSets.plan(bench, hall, 19.0, p6, 1, 7, 0, TableSets.stands(bench, hall, p6))
		var small := all.filter(func(x: Dictionary) -> bool: return String(x["model"]).begins_with("stand_"))
		var cups := all.filter(func(x: Dictionary) -> bool: return String(x["model"]).begins_with("mug_"))
		if small.size() < 2 or cups.size() < small.size():
			said.append("%s: %d tables, %d mugs" % [p6, small.size(), cups.size()])
		for t: Dictionary in small:
			var tall := AiVoxelModels.size_m(t["model"]).y
			if cups.any(func(x: Dictionary) -> bool: return absf(x["pos"].y - tall) > 0.001):
				said.append("%s: a mug at %s, the %s is %.3f high" % [p6, cups[0]["pos"].y, t["model"], tall])
	_ok("TS7", said.is_empty() and TableSets.stands(bench, narrow, "hearthfolk").is_empty() and TableSets.stands(four(), top, "hearthfolk").is_empty(), "small tables where there are none", str(said))
	var his := TableSets.stands(bench, hall, "clanfolk")
	var nodes := TownTables.lay(root, TableSets.plan(bench, hall, 19.0, "clanfolk", 1, 7, 0, his))
	var solid := nodes.find_children("*", "StaticBody3D", false, false).size()
	_ok("TS8", bool(his[0]["his"]) and absf(his[0]["pos"].x - bench[3]["pos"].x) < 0.01 and his.size() == solid + 1 and not bool(his[1]["his"]), "the place left for him has its table before the others, and it alone is no wall", "%d tables, %d solid" % [his.size(), solid])
	var same: Array = []
	var near_edge: Array = []
	for p7: String in PEOPLES:
		for w3 in 4:
			var was := {}
			for day in 6:
				var things2 := TableSets.plan(four(), top, 17.5, p7, w3, 7, day)
				var had := {}
				for x: Dictionary in things2:
					if String(x["model"]).begins_with("dish_"):
						had[x["key"]] = x["model"]
						if was.get(x["key"], "") == x["model"]:
							same.append("%s %d: %s on day %d again" % [p7, w3, x["model"], day])
					elif String(x["model"]).begins_with("mug_") and (0.4 - absf(x["pos"].z) - 0.051 < 0.079 or 1.25 - absf(x["pos"].x) - 0.051 < 0.079):
						near_edge.append("%s: %s" % [p7, x["pos"]])
				var kinds := {}
				for k3: String in had:
					kinds[had[k3]] = true
				if had.size() >= 3 and kinds.size() < 2:
					same.append("%s %d: all eat %s" % [p7, w3, kinds.keys()])
				was = had
	_ok("TS9", same.is_empty() and near_edge.is_empty(), "another dish each day and beside each other, no mug at the brink", str(same.slice(0, 4)) + str(near_edge.slice(0, 4)))
	print("RESULT table_sets %s" % ("ALL_PASS" if fails == 0 else "%d FAILED" % fails))
	quit(int(fails > 0))
