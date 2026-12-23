extends SceneTree
## WS8c gates, item 1: lock-on and a lurking spider (docs/slice/ws8c/README.md).
##   K1  While the giant spider lurks on the ceiling, its lock-on row is not valid: lock-on (acquire, the
##       camera aimed straight at it), the soft-lock and the melee pick never take it, so no lock marker is drawn
##       on the ceiling. A lock forced onto it is dropped on the next update.
##   K1b During its drop wind-up (still on the ceiling) the telegraph ring shows, on the ground under it
##       (DungeonBestiary.telegraph_shown, the rule LivingValley's ring pass uses, into a CombatFeedbackVfx), while
##       lock-on still takes no lock and draws no marker on it.
##   K2  When it drops, lock-on takes it, and the lock marker (the lock's target point, which the valley's AimHud
##       draws) is on the spider's body: within its radius of its cell, between its feet and its height, not up
##       on the ceiling.
##   K3  As the spider moves, the marker follows it; 6 draws; no orphans.
## Run: godot --headless --path game --script res://world/dungeons/tests/test_ws8c_lurk_lock.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const SLOT := 0

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, title: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


static func _row(best: DungeonBestiary, id: String) -> Dictionary:
	for r: Dictionary in best.get_lock_on_candidates(SLOT, false):
		if String(r.id) == id:
			return r
	return {}


## The camera as the valley's third-person rig holds it: 3 m behind and 1.6 m above the hero, aimed at `at`.
static func _cam(hero: Vector3, at: Vector3) -> Dictionary:
	var fwd := Vector3(at.x - hero.x, 0.0, at.z - hero.z).normalized()
	var pos := hero + Vector3(0.0, 1.6, 0.0) - fwd * 3.0
	return {"pos": pos, "fwd": (at - pos).normalized()}


## True when `p` lies on the body of `rec` (its drawn position): within its radius (plus a hand) of its centre
## line, between its feet and the top of its rig.
static func _on_body(best: DungeonBestiary, rec: Dictionary, p: Vector3) -> bool:
	var feet := best._visual_pos(rec)
	var h := float(best._rig_height.get(rec.species, 1.2))
	var flat := Vector2(p.x - feet.x, p.z - feet.z).length()
	return flat <= float(rec.radius) + 0.05 and p.y >= feet.y - 0.01 and p.y <= feet.y + h + 0.01


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8c LURKING SPIDER AND LOCK-ON ===")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var main := Rig.build()
	var holder := Node3D.new()
	holder.name = "WS8cLurk"
	root.add_child(holder)
	var hero := Rig.hero(holder, SLOT, 2401)
	var best := Rig.bestiary(holder, main)
	var sp: Dictionary = Rig.first(best, "giant_spider")
	var sid := String(sp.id)
	Rig.freeze_others(best, [sid])
	var lock := LockOnTargeter.new(SLOT)
	lock.add_provider(Callable(best, &"get_lock_on_candidates"))

	# ---------------------------------------------------------------- K1 lurking: no lock, no marker
	var spot := Rig.stand_at_range(main.reach, Vector3i(sp.cell), 3.0, 5.5, 4.0)
	hero.global_position = best.cell_to_world(Vector3(spot))
	var floor_p := best.cell_to_world(sp.cell)
	var ceil_p := best._visual_pos(sp)
	var cam := _cam(hero.global_position, ceil_p)
	var r0 := _row(best, sid)
	var lurking := bool(sp.lurk) and ceil_p.y > floor_p.y + 1.5
	var got := lock.acquire(null, hero.global_position, cam.pos, cam.fwd, null, [])
	var acquired_spider := lock.target_id == sid
	var soft := lock.soft_lock(null, cam.pos, cam.fwd, null, [], 10.0)
	var soft_spider := String(soft.get("id", "")) == sid
	# The melee pick (LivingValley._pick_melee_target) reads the same rows and skips invalid ones.
	var melee_pick := false
	for r: Dictionary in best.get_lock_on_candidates(SLOT, false):
		if String(r.id) == sid and bool(r.get("valid", false)):
			melee_pick = true
	_ok("K1", lurking and not r0.is_empty() and not bool(r0.valid) and bool(r0.get("lurking", false)) and not acquired_spider
			and not soft_spider and not melee_pick,
		"A lurking spider cannot be locked: acquire, soft-lock and the melee pick skip it",
		"on the ceiling %.2f m up; row valid=%s lurking=%s; acquire -> %s (%s); soft-lock -> '%s'" % [ceil_p.y - floor_p.y,
			str(r0.get("valid", "?")), str(r0.get("lurking", "?")), str(got), lock.target_id, String(soft.get("id", ""))])
	lock.clear()
	lock._set_target(r0)
	lock.update(0.016, null, hero.global_position, cam.pos, null, [])
	_ok("K1", lock.target_id != sid, "A lock forced onto the lurking spider is dropped on the next update: no marker on the ceiling",
		"target after update: '%s'" % lock.target_id)
	lock.clear()

	# ---------------------------------------------------------------- K2 the drop: the marker on its body
	var hp0 := hero.hp
	var dropped := false
	var vfx := CombatFeedbackVfx.new()
	holder.add_child(vfx)
	var wind_row: Dictionary = {}
	var ring_on := false
	var ring_at := Vector3.INF
	var lock_in_windup := "?"
	for _i in 40:
		best.tick_combat(0.1, Rig.rows(hero))
		hero.fsm.hitstop = 0.0
		if wind_row.is_empty() and bool(sp.lurk) and String(sp.special) == "drop" and float(sp.hold_t) > 0.0:
			wind_row = _row(best, sid)
			# LivingValley._tick_combat_feedback's ring pass, on the same rule.
			for r: Dictionary in best.get_lock_on_candidates(SLOT, false):
				if DungeonBestiary.telegraph_shown(r):
					vfx.set_telegraph(String(r.id), r.get("feet", r.point) as Vector3, float(r.get("windup_frac", 0.0)),
						bool(r.get("heavy", false)), float(r.get("height", 1.7)), null)
			ring_on = vfx.has_telegraph(sid)
			ring_at = (vfx._telegraphs.get(sid, {}) as Dictionary).get("at", Vector3.INF)
			var camw := _cam(hero.global_position, best._visual_pos(sp))
			lock.clear()
			lock.acquire(null, hero.global_position, camw.pos, camw.fwd, null, [])
			lock_in_windup = lock.target_id
			lock.clear()
		if not bool(sp.lurk) and String(sp.special) == "":
			dropped = true
			break
	_ok("K1b", not wind_row.is_empty() and not bool(wind_row.valid) and bool(wind_row.get("telegraph_valid", false))
			and String(wind_row.state) == "windup" and ring_on and ring_at.is_finite() and absf(ring_at.y - hero.global_position.y) < 0.15
			and Vector2(ring_at.x - hero.global_position.x, ring_at.z - hero.global_position.z).length() < 0.05 and lock_in_windup != sid,
		"During the drop wind-up the telegraph ring shows on the ground where it will land, at his feet, and no lock or marker takes it",
		"row valid=%s telegraph_valid=%s state=%s; ring=%s at %s (he at %s); lock during wind-up: '%s'" % [
			str(wind_row.get("valid", "?")), str(wind_row.get("telegraph_valid", "?")), String(wind_row.get("state", "?")),
			str(ring_on), str(ring_at.snapped(Vector3.ONE * 0.01)) if ring_at.is_finite() else "none",
			str(hero.global_position.snapped(Vector3.ONE * 0.01)), lock_in_windup])
	vfx.clear_all()
	holder.remove_child(vfx)
	vfx.free()
	var body_p := best._visual_pos(sp)
	cam = _cam(hero.global_position, body_p + Vector3(0.0, 0.5, 0.0))
	var got2 := lock.acquire(null, hero.global_position, cam.pos, cam.fwd, null, [])
	var marker := lock.target_point()
	var on_body := _on_body(best, sp, marker)
	_ok("K2", dropped and got2 and lock.target_id == sid and on_body and marker.y < ceil_p.y,
		"After the drop the spider is locked, and the marker is on its body",
		"dropped=%s (hero hp %.1f -> %.1f); target '%s'; marker %s, body feet %s, %.2f m off its centre line, ceiling was %.2f" % [
			str(dropped), hp0, hero.hp, lock.target_id, str(marker.snapped(Vector3.ONE * 0.01)), str(body_p.snapped(Vector3.ONE * 0.01)),
			Vector2(marker.x - body_p.x, marker.z - body_p.z).length(), ceil_p.y])

	# ---------------------------------------------------------------- K3 the marker follows it
	var c0 := Vector3(sp.cell)
	var away := Rig.stand_at_range(main.reach, Vector3i(sp.cell), 5.0, 8.0, 6.0)
	hero.global_position = best.cell_to_world(Vector3(away))
	var moved := false
	var follows := true
	for _i in 30:
		best.tick_combat(0.1, Rig.rows(hero))
		hero.fsm.hitstop = 0.0
		var cam3 := _cam(hero.global_position, best._visual_pos(sp))
		lock.update(0.1, null, hero.global_position, cam3.pos, null, [])
		if lock.target_id != sid or not _on_body(best, sp, lock.target_point()):
			follows = false
		if Vector3(sp.cell).distance_to(c0) > 4.0:
			moved = true
	var orphans_draws := best.get_draw_call_estimate()
	_ok("K3", moved and follows, "As the spider moves, the lock and its marker stay on its body",
		"moved %.1f cells, followed every frame: %s" % [Vector3(sp.cell).distance_to(c0), str(follows)])
	best.prepare_for_teardown()
	holder.remove_child(best)
	best.free()
	holder.get_parent().remove_child(holder)
	holder.free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("K3", orphans <= 0 and orphans_draws > 0 and orphans_draws <= 6, "The faction draws in no more than 6 calls; no orphan nodes", "draws=%d orphans=%d" % [orphans_draws, orphans])
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)
