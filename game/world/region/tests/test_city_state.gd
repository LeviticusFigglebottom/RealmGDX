extends SceneTree
## What the Chronicle says of the far city is what a rider finds there: as many of its homes in ruins as the Chronicle counts (CS1 to CS4),
## and when a host lies before it, the camp, the lines and the breach stand round the city and not round Belorgard (CS5 to CS7).
## Planted: a town with nothing ruined, a camp set out round the notice board at home.
##   godot --headless --path game --script res://world/region/tests/test_city_state.gd

const Cost := preload("res://world/region/tools/wide_cost.gd")

var passed := 0
var failed := 0


class Host extends Node:
	var world: ValleyWorld
	var session: ValleySession


## A Chronicle in which one town has lost `n` houses.
class Ruined extends RefCounted:
	var rows: Array = []
	func get_settlements() -> Array:
		return rows


func _ok(c: bool, what: String, detail := "") -> void:
	passed += 1 if c else 0
	failed += 0 if c else 1
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


static func burnt(rec: Dictionary) -> Array:
	return (rec["buildings"] as Array).filter(func(b: Dictionary) -> bool: return String(b.get("mark", "")) == "burnt").map(func(b: Dictionary) -> String: return String(b["id"]))


func _run() -> void:
	var got: Dictionary = Cost.lay("old_empire", 1, 1)
	var d: RegionDesign = got["design"]
	var plan: Dictionary = got["plan"]
	var city := {}
	for h: Dictionary in plan["hamlets"]:
		if String(h.get("part", "")) == "city":
			city = h
	var sid := int(city["settlement_id"])
	var rec := {}
	for r: Dictionary in d.settlement_recs:
		if int(r["settlement_id"]) == sid:
			rec = r
	# ---- ruins
	var ch := Ruined.new()
	for h2: Dictionary in plan["hamlets"]:
		ch.rows.append({"id": int(h2["settlement_id"]), "population": int(h2["population"]), "ruined": 0})
	_ok(SettlementPlanner.ruined_of(ch, plan).is_empty() and SettlementPlanner.ruin_marks(rec, 0.0, 1).is_empty() and burnt(rec).is_empty(), "CS1 a whole city stands whole")
	var homes := SettlementPlanner.homes_of(d, sid).size()
	for row: Dictionary in ch.rows:
		if int(row["id"]) == sid:
			row["ruined"] = int(float(row["population"]) / SettlementPlanner.SOULS_A_HOUSE * 0.25)
	var share: Dictionary = SettlementPlanner.ruined_of(ch, plan)
	var marks := SettlementPlanner.ruin_marks(rec, float(share.get(sid, 0.0)), 1)
	_ok(share.size() == 1 and absf(float(marks.size()) / homes - 0.2) < 0.02, "CS2 a fifth of its houses ruined in the Chronicle, a fifth of its homes here", "%d of %d" % [marks.size(), homes])
	var fewer := SettlementPlanner.ruin_marks(rec, 0.1, 1)
	_ok(fewer.keys().all(func(k: String) -> bool: return marks.has(k)) and fewer.size() < marks.size() and SettlementPlanner.ruin_marks(rec, float(share[sid]), 1) == marks, "CS3 the same houses whenever he comes, and as they are mended, fewer of them")
	var changed := SettlementPlanner.apply_marks(d, rec, func(_s: int, id: String) -> String: return String(marks.get(id, "")))
	_ok(changed.size() == marks.size() and burnt(rec).size() == marks.size() and SettlementPlanner.homes_of(d, sid).size() == homes, "CS4 they stand burnt, and are still on the list of its homes", "%d" % changed.size())
	# ---- a siege
	var s := ValleySession.new()
	s.boot({"preset": "old_empire", "seed": 1, "jump_in_year": 2, "player_slots": [0], "country_rev": RegionSwitch.WIDE})
	var host := Host.new()
	root.add_child(host)
	host.session = s
	host.world = ValleyWorld.new()
	host.world.region = RegionPager.new()
	host.world.region.design = d
	host.world.region.bel = d.bel
	host.world.landscape = d.bel
	var vs := ValleySiege.of(host)
	vs.auto_tick = false
	var c: Vector2 = rec["pos"]
	var bad := PackedStringArray()
	for k in 8:
		var way := Vector2.from_angle(TAU * k / 8.0)
		vs.begin(s, sid, 0, 2, 1, way, true)
		var ground: PackedVector2Array = rec["own_ground"]
		for spot: Array in [["camp", vs.camp_pos(), 20.0, 110.0], ["lines", vs.lines_pos(), 5.0, 70.0], ["breach", vs.wall_pos(), -8.0, 40.0]]:
			var p := Vector2((spot[1] as Vector3).x, (spot[1] as Vector3).z)
			var out := INF
			for i in ground.size():
				out = minf(out, Geometry2D.get_closest_point_to_segment(p, ground[i], ground[(i + 1) % ground.size()]).distance_to(p))
			if Geometry2D.is_point_in_polygon(p, ground):
				out = -out
			if out < float(spot[2]) or out > float(spot[3]) or (p - c).normalized().dot(way) < 0.9:
				bad.append("%s %.0f m outside its ground, from %s" % [spot[0], out, str(way.snappedf(0.1))])
	_ok(bad.is_empty(), "CS5 a host from any side lies before the city, its lines nearer, the breach at the wall", "; ".join(bad))
	var there := vs.camp_pos()
	vs.begin(s, s.active_settlement_id, 0, 2, 1, Vector2(1, 0), true)
	var home := vs.camp_pos()
	_ok(absf(Vector2(home.x - ValleySiege.TOWN_ANCHOR.x, home.z - ValleySiege.TOWN_ANCHOR.z).length() - 70.0) < 0.1, "CS6 before Belorgard it lies where it always did", "%.1f m from the notice board" % Vector2(home.x - ValleySiege.TOWN_ANCHOR.x, home.z - ValleySiege.TOWN_ANCHOR.z).length())
	_ok(Vector2(there.x, there.z).distance_to(Vector2(ValleySiege.TOWN_ANCHOR.x, ValleySiege.TOWN_ANCHOR.z)) > 2000.0, "CS7 planted: set out from the notice board, as it was, the camp would stand kilometres from the city", "%.0f m" % Vector2(there.x, there.z).distance_to(Vector2(ValleySiege.TOWN_ANCHOR.x, ValleySiege.TOWN_ANCHOR.z)))
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
