extends SceneTree
## The way through a town (TownNav.find_path), pure:
##   TN1  once every pair of corners has been asked, a search visits only the corners in sight and finds the very same way, point by
##        point, as one that asks every corner; a prop put up afterwards is walked round by both; planted: a corner lost from sight
## Run: godot --headless --path game --script res://ai/tests/test_town_nav.gd


func _initialize() -> void:
	var apart := 0
	var ways := 0
	var bent := 0
	var us := [0, 0]
	var caught := 0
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
	print("RESULT town_nav %s" % ("ALL_PASS" if ok else "FAILED"))
	quit(0 if ok else 1)
