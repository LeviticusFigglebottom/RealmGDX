extends "res://tests/qa/pt10/pu_saves.gd"
## QA AUDIT_11, row 1 (N, motion): drowned in the country's river he is had out and wakes in a village. While the ground there is still being laid
## (ValleyWorld.is_held) his swim is the old one: no breath, the head under; ValleyWater._tick_swim goes on choking him, 14 health a second.
##   WD1  drowned far from Wade he goes down, and comes to himself on dry land
##   WD2  from his waking until ten seconds after he is let go he loses no health (red: 50 at waking, about 1 three seconds later)
##   WD3  the same with a longer hold than his health lasts: he does not fall a second time (hold=1: HARNESS holds him six seconds more)
## Run: godot --headless --path game --script res://tests/qa/pt12/test_q12_wakes_dry.gd -- seed=1
var bad := 0


func ok(id: String, good: bool, t: String) -> void:
	bad += 0 if good else 1
	print("  [%s] %s %s" % ["PASS" if good else "FAIL", id, t])


func deep() -> Vector3:
	var best := Vector3.INF
	var from := Vector2(road_out()[0])
	for x in range(-960, 961, 12):
		for z in range(-960, 961, 12):
			if Rect2(-300, -300, 600, 600).has_point(Vector2(x, z)):
				continue
			var wy := w.water_level_at(x, z)
			var gy := w.ground_y_at(x, z)
			if is_finite(wy) and wy - gy > 2.2 and wy - gy < 12.0 and (best == Vector3.INF or Vector2(x, z).distance_to(from) < Vector2(best.x, best.z).distance_to(from)):
				best = Vector3(x, wy - 1.0, z)
	return best


func _run() -> void:
	p = PT.new(self, "wakesdry")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(2.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	w = p.v.world
	await down(deep())
	var a := p.v.player_actor
	Input.action_press(&"crouch")
	var f0 := Engine.get_physics_frames()
	while not a.is_down() and Engine.get_physics_frames() - f0 < 40 * 60:
		await physics_frame
	Input.action_release(&"crouch")
	var fell := a.is_down()
	f0 = Engine.get_physics_frames()
	while a.is_down() and Engine.get_physics_frames() - f0 < 60 * 60:
		await physics_frame
	var woke := a.vitals.hp
	var low := woke
	var held := 0
	var again := false
	f0 = Engine.get_physics_frames()
	var free_for := 0
	while free_for < 600 and Engine.get_physics_frames() - f0 < 120 * 60:
		await physics_frame
		var h: bool = w.is_held(a)
		held += int(h)
		free_for = 0 if h else free_for + 1
		low = minf(low, a.vitals.hp)
		again = again or a.is_down()
	ok("WD1", fell and not a.is_down() and not a.in_water, "down %s, then at %s, in water %s: %s" % [fell, str(a.global_position.snappedf(0.1)), a.in_water, str(p.v.last_defeat.get("text", ""))])
	ok("WD2", low > woke - 1.0, "woke with %.0f health, the lowest after it %.0f, held for %.1f s of the game's time" % [woke, low, held / 60.0])
	ok("WD3", not again, "he fell a second time on the way: %s" % again)
	print("WAKES_DRY_SUMMARY failed=%d errors %d %s" % [bad, p.trap.count, str(p.trap.lines).left(500)])
	quit(bad)
