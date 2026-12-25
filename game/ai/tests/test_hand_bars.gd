extends SceneTree
## Lane DG alive: the register of what hands put in the way of walkers (HandBars), without a world. Every rule is asked
## again with a fault planted. Run: godot --headless --path game --script res://ai/tests/test_hand_bars.gd

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(label: String, good: bool, bad: bool, detail := "") -> void:
	if good and not bad:
		_passed += 1
		print("  [PASS] %s; fault caught%s" % [label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s (holds %s, with the fault %s) %s" % [label, good, bad, detail])


## A room of 4 x 4 m at `o` with a door in its south wall.
func _house(o: Vector2, key: String) -> void:
	HandBars.stand(key + "n", [[Rect2(o.x, o.y - 0.1, 4.0, 0.2), false]])
	HandBars.stand(key + "w", [[Rect2(o.x - 0.1, o.y, 0.2, 4.0), false]])
	HandBars.stand(key + "e", [[Rect2(o.x + 3.9, o.y, 0.2, 4.0), false]])
	HandBars.stand(key + "s", [[Rect2(o.x + 2.0, o.y + 3.9, 2.0, 0.2), false]])
	HandBars.stand(key + "d", [[Rect2(o.x, o.y + 3.9, 0.125, 0.2), false], [Rect2(o.x + 0.875, o.y + 3.9, 1.125, 0.2), false]],
		Rect2(o.x + 0.125, o.y + 3.15, 0.75, 1.7))
	HandBars.set_shut(key + "d", true)


## Four walk to the far side of the house together: [the most searches in one frame after the first, who came there, whether a grid was made and searched in one frame].
func _band(turns: bool) -> Array[int]:
	WalkRound.turns = turns
	var at: Array[Vector3] = []
	var who: Array[WalkRound] = []
	for i in 4:
		at.append(Vector3(1.0 + 0.6 * float(i), 0.0, -4.0))
		who.append(WalkRound.new())
	HandBars._find_clusters()[0]["grids"].clear()          # they come to walls nobody has walked round yet
	var most := 0
	var both := false
	for f in 400:
		WalkRound.own_frame = f
		var before := int(HandBars.stats["ways"])
		var grids := int(HandBars.stats["grids"])
		for i in 4:
			var goal := Vector3(1.0 + 0.6 * float(i), 0.0, 8.0)
			at[i] = who[i].next(at[i], at[i].move_toward(goal, 0.05), 0.05, goal)
		both = both or int(HandBars.stats["grids"]) > grids and int(HandBars.stats["ways"]) > before
		if f > 0:
			most = maxi(most, int(HandBars.stats["ways"]) - before)
	WalkRound.turns = true
	WalkRound.own_frame = -1
	var there := 0
	for p: Vector3 in at:
		there += 1 if p.z > 7.5 else 0
	return [most, there, 1 if both else 0]


func _wrong(hands: bool) -> int:
	var cl: Dictionary = HandBars._find_clusters()[0]
	var g := HandBars._grid(cl, cl["r"], hands)
	var n := 0
	for x in range(g.region.position.x, g.region.end.x):
		for z in range(g.region.position.y, g.region.end.y):
			var k := Vector2i(x, z)
			var s := HandBars.state(k, hands)
			if g.is_point_solid(k) != (s == HandBars.WALL):
				n += 1
			elif s != HandBars.WALL and absf(g.get_point_weight_scale(k) - float([1.0, HandBars.COST_WIDE, HandBars.COST_CLIMB][s])) > 0.01:
				n += 1
	return n


static func _end(p: PackedVector2Array) -> Vector2:
	return p[p.size() - 1]


func _run() -> void:
	print("== test_hand_bars ==")
	var to := PackedVector2Array([Vector2(2.0, -4.0)])
	var from := Vector2(2.0, 9.0)
	_ok("with nothing built a way is handed back as it came", HandBars.bend(to, from) == to, HandBars.bend(PackedVector2Array([Vector2.ONE]), from) == to)
	_house(Vector2.ZERO, "a:")
	HandBars.stand("a:fence", [[Rect2(8.0, -3.0, 0.25, 6.0), true]])
	HandBars.set_edges({Vector2i(20, 30): true, Vector2i(21, 30): true})
	var said := [_wrong(true), _wrong(false)]
	var cl0: Dictionary = HandBars._find_clusters()[0]
	var g0 := HandBars._grid(cl0, cl0["r"], true)
	g0.set_point_solid(Vector2i(60, 40))
	var lie := _wrong(true)
	g0.set_point_solid(Vector2i(60, 40), false)
	_ok("the grid that ways are found on says what the squares say, for a man and for a beast", said == [0, 0], lie == 0, "%s wrong squares" % str(said))
	HandBars.stand("a:more", [[Rect2(5.0, 1.0, 0.2, 2.0), false]])
	var patched := _wrong(true)
	HandBars.gone("a:more")
	_ok("and still does when a wall is added to it and taken away", patched == 0 and _wrong(true) == 0, HandBars.has("a:more"))
	var way := HandBars.bend(to, from)
	var p := from
	var clear := true
	for q: Vector2 in way:
		clear = clear and HandBars._worst(p, q, true) < HandBars.CLIMB
		p = q
	_ok("a way through the house goes round it and ends where it should", clear and way.size() > 1 and _end(way).distance_to(to[0]) < 0.01, HandBars._worst(from, to[0], true) < HandBars.CLIMB)
	var goal := PackedVector2Array([Vector2(3.0, 1.0)])
	var man := HandBars.bend(goal, from)
	var wolf := HandBars.bend(goal, from, false)
	_ok("a man goes in at a shut door, a beast stays outside", _end(man).distance_to(goal[0]) < 0.01 and not Rect2(0, 0, 4, 4).has_point(_end(wolf)), _end(wolf).distance_to(goal[0]) < 0.01, "the beast ends at %s" % _end(wolf))
	HandBars.set_shut("a:d", false)
	_ok("and goes in while it stands open", _end(HandBars.bend(goal, from, false)).distance_to(goal[0]) < 0.01, _end(wolf).distance_to(goal[0]) < 0.01)
	HandBars.set_shut("a:d", true)
	var mid := false
	for i in range(1, man.size()):
		mid = mid or absf(man[i].x - 0.5) < 0.01 and absf(man[i - 1].x - 0.5) < 0.01 and man[i - 1].y > 4.0 and man[i].y < 4.0
	_ok("the way through the door runs straight through its middle", mid, absf(from.x - 0.5) < 0.01)
	var pen := Vector2(8.6, 0.0)
	_ok("a fence stops a beast, and a man climbs it only where there is no way round", HandBars.barred(Vector2(8.1, 0.0), false) and HandBars.at(Vector2(8.1, 0.0)) == HandBars.CLIMB
		and HandBars._worst(Vector2(7.0, 0.0), pen, true) == HandBars.CLIMB and HandBars.bend(PackedVector2Array([Vector2(9.5, 0.0)]), Vector2(6.8, 0.0)).size() > 1, HandBars.at(pen) == HandBars.CLIMB)
	# a walk under way, a wall across it, and the wall gone
	var w := PathWalk.new()
	w.start(PackedVector2Array([Vector2(-6.0, 12.0)]), Vector2(-6.0, -12.0))
	var straight := w.length
	w.step(0.1, 1.4)
	HandBars.stand("a:across", [[Rect2(-9.0, 0.0, 6.0, 0.2), false]])
	OS.delay_msec(60)
	w.step(0.1, 1.4)
	var round_it := w.length + 0.3
	HandBars.gone("a:across")
	OS.delay_msec(60)
	w.step(0.1, 1.4)
	_ok("a wall across a walk under way bends it, and the wall gone straightens it", round_it > straight + 1.0 and w.length < straight + 0.1, round_it <= straight + 0.1, "%.1f m, %.1f m, %.1f m" % [straight, round_it, w.length])
	var some := _band(true)
	var all := _band(false)
	_ok("a band before a house takes turns to look for its way, and each of them gets there", int(some[0]) == 1 and some[1] == 4, int(all[0]) == 1, "%d searches in the dearest frame but the first, %d of 4 there; without turns %d" % [some[0], some[1], all[0]])
	_ok("a grid made anew and a way looked for on it are two frames' work", int(some[2]) == 0, int(all[2]) == 0)
	# two worlds: the one that is left goes late
	_house(Vector2(40.0, 0.0), "b:")
	HandBars.clear("a:")
	_ok("a valley that is left takes only its own walls with it", HandBars.barred(Vector2(42.0, 0.0)) and not HandBars.barred(Vector2(2.0, 0.0)), HandBars.has("a:n"))
	HandBars.clear("b:")
	HandBars.clear("earth")
	_ok("nothing is left when all is gone", HandBars.nothing() and HandBars._mark.is_empty() and HandBars._wide.is_empty(), HandBars.barred(Vector2(42.0, 0.0)))
	print("== test_hand_bars: %d passed, %d failed ==" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
