extends SceneTree
## WildlifeHerds: an animal too far to be drawn lives on five times a second, not in every frame (UNSEEN_S). Pure: no world, no window.
## Two herds of one seed, one of them moved on in every frame as it once was, and one rider at a gallop through both:
##   SEEN   whoever is within the reach they are drawn in is drawn, at most UNSEEN_S after coming into it, and nobody beyond it is;
##   STEP   none that is drawn goes further in a frame than its own pace allows: nothing jumps before one's eyes;
##   BOLT   none is nearer than its own flight distance and still grazing;
##   SHOT   an arrow that falls by one nobody sees sends it off in that very frame;
##   LIFE   out of sight they graze and amble on: mouthfuls and metres as in the other herd, to a tenth;
##   PART   and of those out of sight a few are moved on in a frame, never all of them at once.
## Run: godot --headless --path game --script res://ai/tests/test_herds_unseen.gd

const DT := 1.0 / 60.0

var _passed := 0
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s - %s" % [gate, label, detail])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s - %s" % [gate, label, detail])


func _herds(every: bool) -> WildlifeHerds:
	var w := WildlifeHerds.new()
	root.add_child(w)
	w.setup(null, {"world_seed": 5, "visuals": true})
	w.every_frame = every
	return w


func _cost(w: WildlifeHerds, at: Vector3) -> int:
	var us: Array[int] = []
	for i in 300:
		var t := Time.get_ticks_usec()
		w.tick(DT, [{"pos": at, "gait": "walk"}])
		us.append(Time.get_ticks_usec() - t)
	us.sort()
	return us[150]


func _run() -> void:
	var w := _herds(false)
	var o := _herds(true)
	_ok("LIFE", "two herds alike", w.animals.size() == o.animals.size() and w.animals.size() > 20, "%d animals" % w.animals.size())
	var late := 0.0
	var beyond := 0
	var jump := 0.0
	var who := ""
	var grazing_near := 0
	var since := {}            # animal -> seconds within reach and not drawn
	var most := 0
	var unseen_most := 0
	for f in 3600:                                     # a minute: a gallop to and fro across the wilds
		var x := 200.0 - absf(fposmod(f * DT * 14.0, 800.0) - 400.0)
		var at := Vector3(x, 0.0, 60.0 * sin(f * 0.004))
		var was := {}
		var owed := {}
		for a: WildlifeHerds.Animal in w.animals:
			if a.drawn_at != Vector2.INF:
				was[a] = a.pos
			else:
				owed[a] = a.owed
		w.tick(DT, [{"pos": at, "gait": "sprint"}])
		o.tick(DT, [{"pos": at, "gait": "sprint"}])
		var moved_on := 0
		for a: WildlifeHerds.Animal in w.animals:
			var d := a.pos.distance_to(Vector2(at.x, at.z))
			var reach := float(WildlifeHerds.DRAW_RADIUS_M[a.species])
			var drawn := a.drawn_at != Vector2.INF
			if d <= reach - 0.5 and not drawn:
				since[a] = float(since.get(a, 0.0)) + DT
				late = maxf(late, float(since[a]))
			else:
				since.erase(a)
			if drawn and d > reach + 0.5:
				beyond += 1
			if drawn and was.has(a):
				var go := a.pos.distance_to(was[a])
				var pace := maxf(float((WildlifeHerds.AMBLE.get(a.species, [0.0]) as Array)[0]), a.flee_speed if a.state == WildlifeHerds.FLEE else 0.0)
				if a.species != "birds" and go > pace * DT + 0.002 and go > jump:
					jump = go
					who = "%s, state %d" % [a.species, a.state]
			if a.state == WildlifeHerds.GRAZE and d < w.flee_radius(a.species, "sprint") - 0.5 and drawn and a.t > 0.1:
				grazing_near += 1
			if f > 0 and owed.has(a) and a.owed == 0.0:              # in the first frame all of them are asked, none knows yet how far off it is
				moved_on += 1
		most = maxi(most, moved_on)
		unseen_most = maxi(unseen_most, owed.size())
	_ok("SEEN", "drawn at most UNSEEN_S after coming into reach, and nobody beyond it", late <= WildlifeHerds.UNSEEN_S + 2.0 * DT and beyond == 0,
		"%.3f s late at most, %d drawn beyond" % [late, beyond])
	_ok("STEP", "nobody seen goes further in a frame than their pace", jump == 0.0, "%.3f m %s" % [jump, who])
	_ok("BOLT", "none grazes on inside its flight distance", grazing_near == 0, str(grazing_near))
	_ok("LIFE", "both herds were put to flight about as often", w.flee_events > 0 and absi(w.flee_events - o.flee_events) <= maxi(3, o.flee_events / 10), "%d and %d" % [w.flee_events, o.flee_events])
	_ok("PART", "of those out of sight a part is moved on in a frame", most > 0 and most < unseen_most / 2, "%d of %d at most" % [most, unseen_most])

	# Out of sight altogether, five minutes.
	var far := Vector3(5000.0, 0.0, 5000.0)
	for h: WildlifeHerds in [w, o]:
		for i in 1200:                                # those still running come to rest
			h.tick(DT, [{"pos": far, "gait": "walk"}])
	var before := [0, 0.0, 0, 0.0]
	var after := [0, 0.0, 0, 0.0]
	for side in 2:
		for a: WildlifeHerds.Animal in [w, o][side].animals:
			before[side * 2] += a.n
			before[side * 2 + 1] += a.walked
	for i in 18000:
		w.tick(DT, [{"pos": far, "gait": "walk"}])
		o.tick(DT, [{"pos": far, "gait": "walk"}])
	for side in 2:
		for a: WildlifeHerds.Animal in [w, o][side].animals:
			after[side * 2] += a.n
			after[side * 2 + 1] += a.walked
	var n1: int = after[0] - before[0]
	var n2: int = after[2] - before[2]
	var m1: float = after[1] - before[1]
	var m2: float = after[3] - before[3]
	_ok("LIFE", "five minutes unseen: mouthfuls and metres ambled as in the other herd", n2 > 100 and absf(n1 - n2) < 0.1 * n2 and m2 > 10.0 and absf(m1 - m2) < 0.1 * m2,
		"%d and %d changes, %.0f and %.0f m" % [n1, n2, m1, m2])

	var deer: WildlifeHerds.Animal = null
	for a: WildlifeHerds.Animal in w.animals:
		if a.species == "deer" and a.state == WildlifeHerds.GRAZE and a.owed > 0.0 and a.drawn_at == Vector2.INF:
			deer = a
			break
	if deer != null:
		w.notify_arrow_impact(Vector3(deer.pos.x + 2.0, 0.0, deer.pos.y))
		w.tick(DT, [{"pos": far, "gait": "walk"}])
	_ok("SHOT", "an arrow beside one nobody sees sends it off in that frame", deer != null and deer.state == WildlifeHerds.FLEE)
	print("  a frame with nobody near: %d us, moved on in every frame %d us (a hint: this PC is shared)" % [_cost(w, far), _cost(o, far)])
	w.free()
	o.free()
	print("HERDS UNSEEN: %s (%d/%d)" % ["PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
