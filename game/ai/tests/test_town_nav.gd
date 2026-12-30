extends SceneTree
## The way through a town (TownNav.find_path), pure:
##   TN1  once every pair of corners has been asked, a search visits only the corners in sight and finds the very same way, point by
##        point, as one that asks every corner; a prop put up afterwards is walked round by both; planted: a corner lost from sight
##   TN2  a first search asks only for the legs its way may take, not for every pair of corners: of all pairs of a town not a twentieth
##   TN3  a tent put up a mile off leaves the town's answers as they are and its ways the same; one in the town is taken in at once; whoever
##        walks by the far one goes round it. Planted: asked as if he stood in the town, he goes through it
## Run: godot --headless --path game --script res://ai/tests/test_town_nav.gd


func _initialize() -> void:
	_run.call_deferred()        # (what stands in the tree is asked for its place)


func _run() -> void:
	var apart := 0
	var ways := 0
	var bent := 0
	var us := [0, 0]
	var caught := 0
	var legs := 0
	var pairs := 0
	for town in 4:
		var warm := TownNav.new()
		var cold := TownNav.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + town
		for i in 26 + 8 * town:
			var c := Vector2(rng.randf_range(-60.0, 60.0), rng.randf_range(-60.0, 60.0))
			var yaw := rng.randf_range(0.0, PI)
			var half := Vector2(rng.randf_range(1.5, 6.0), rng.randf_range(1.5, 5.0))
			for nav: TownNav in [warm, cold]:
				nav.add_box(c, half.x, half.y, Vector2(cos(yaw), sin(yaw)), Vector2(-sin(yaw), cos(yaw)))
		for part in 2:
			if part == 1:
				var stall := Vector2(rng.randf_range(-20.0, 20.0), rng.randf_range(-20.0, 20.0))
				for nav: TownNav in [warm, cold]:
					nav.add_circle(stall, 2.0)
			while warm.warm(1000000):
				pass
			for i in 60:
				var a := Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-70.0, 70.0))
				var b := Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-70.0, 70.0))
				var t0 := Time.get_ticks_usec()
				var w := warm.find_path(a, b)
				var t1 := Time.get_ticks_usec()
				var k := cold.find_path(a, b)
				us[0] += t1 - t0
				us[1] += Time.get_ticks_usec() - t1
				legs += cold._vis.size() - cold._vis.count(0)
				pairs += cold._vis.size()
				cold._vis.fill(0)
				ways += 1
				bent += int(w.size() > 1)
				apart += int(w != k)
			if cold.is_warm() or not warm.is_warm():
				apart += 1000                       # then the two did not ask in two ways
		for i: int in warm._seen_from:
			warm._seen_from[i] = PackedInt32Array([0, 1])
		for i in 60:
			var a := Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-70.0, 70.0))
			var b := Vector2(rng.randf_range(-70.0, 70.0), rng.randf_range(-70.0, 70.0))
			caught += int(warm.find_path(a, b) != cold.find_path(a, b))
	var ok := apart == 0 and bent > 100 and caught > 0
	print("%s TN1 the same way by the corners in sight as by all: %d ways, %d of them bent, %d apart; planted, %d differ; %d us a way against %d" % [
		"PASS" if ok else "FAIL", ways, bent, apart, caught, us[0] / ways, us[1] / ways])
	var few := legs * 20 < pairs
	print("%s TN2 a first search asks few legs: %d a way, of %d pairs" % ["PASS" if few else "FAIL", legs / ways, pairs / ways])
	ok = _far_props() and ok and few
	print("RESULT town_nav %s" % ("ALL_PASS" if ok else "FAILED"))
	quit(0 if ok else 1)


func _far_props() -> bool:
	var town := TownNav.new()
	for i in 12:
		town.add_box(Vector2(float(i % 4) * 18.0, float(i / 4) * 16.0), 4.0, 3.0, Vector2(1, 0), Vector2(0, 1))
	WalkRound.town(town)
	WalkRound.sync(town)
	while town.warm(1000000):
		pass
	var way := town.find_path(Vector2(-8, -8), Vector2(62, 40))
	var tent := Node3D.new()
	root.add_child(tent)
	tent.global_position = Vector3(1500.0, 0.0, 200.0)
	WalkRound.stand(tent, Rect2(-3, -3, 6, 6))
	var told := WalkRound.sync(town)
	var kept := not told and town.is_warm() and town.find_path(Vector2(-8, -8), Vector2(62, 40)) == way
	var a := Vector2(1490.0, 200.0)
	var b := Vector2(1510.0, 200.0)
	var round_it := WalkRound.nav(a).find_path(a, b).size() > 1
	var planted := WalkRound.nav().find_path(a, b).size() > 1
	var stall := Node3D.new()
	root.add_child(stall)
	stall.global_position = Vector3(27.0, 0.0, 8.0)
	WalkRound.stand(stall, Rect2(-2, -2, 4, 4))
	var near := WalkRound.sync(town) and not town.is_warm() and town.box_index_at(Vector2(27, 8)) >= 0
	WalkRound.gone(tent.get_instance_id())
	WalkRound.gone(stall.get_instance_id())
	WalkRound.sync(town)
	var bare := town.box_index_at(Vector2(27, 8)) < 0
	tent.free()
	stall.free()
	var ok := kept and round_it and not planted and near and bare
	print("%s TN3 a tent far off: the town keeps its answers %s, it is walked round %s (planted %s); a stall in the town is taken in %s, and out %s" % [
		"PASS" if ok else "FAIL", kept, round_it, planted, near, bare])
	return ok
