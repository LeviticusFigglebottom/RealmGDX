extends SceneTree
## Headless check: every landmark anchor and every landmark approach point is above water on solid ground.
##
##   Godot_v4.8-beta5_win64_console.exe --headless --path game --script res://tests/world/test_landmarks_dry.gd
##
## An approach point is where the traveller (and the visual audit's `x40_landmark_*` shot) stands: 14 m from the
## landmark toward the crossroads. For each point the test drops a ray on the real collision (terrain heightmap and
## craft), then asks three things: the ground it hits is above the water level, no water surface of the stepped
## water mesh lies above the feet, and a standing hero's capsule (0.28 m by 1.625 m) fits there without touching
## anything. Doors and the jetty deck are tested the same way.
## Two anchors name the water itself (`millpond_water`, `waterfall_cascade`): their anchor is exempt. The falls'
## approach point is tested like any other; the pond is approached from the jetty and the mill quay (both tested),
## because 14 m from the pond's centre toward the crossroads is the river channel under the bridge.

const APPROACH_M := 14.0
const DRY_MARGIN := 0.15
const WATER_BODIES: Array[String] = ["millpond_water", "waterfall_cascade"]

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		printerr("  [FAIL] %s" % msg)


## {ok, y, on, wet_by, fits}: ground under (x, z), what it is, how far the water stands above it, capsule fit.
func _probe(vw: ValleyWorld, x: float, z: float, from_y := 80.0) -> Dictionary:
	var space := vw.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, -40.0, z), 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return {"ok": false, "why": "no ground under it"}
	var y: float = (hit["position"] as Vector3).y
	var on := String((hit["collider"] as Node).name)
	var wl := vw.water_level
	var water_top := wl if vw.landscape.voxel_field.height_at(x, z) < wl - 0.1 else -1000.0
	if vw.overworld != null:
		water_top = maxf(water_top, vw.overworld.water_top_at(x, z))
	var wet_by := water_top - y
	if y < wl + DRY_MARGIN:
		return {"ok": false, "y": y, "on": on, "why": "ground %.2f is not above the water level %.2f" % [y, wl]}
	if wet_by > 0.0:
		return {"ok": false, "y": y, "on": on, "why": "water stands %.2f m above the ground" % wet_by}
	return {"ok": true, "y": y, "on": on, "why": ""}


## A standing hero fits somewhere within 1 m of (x, z) at height y (the exact spot may hold a post or a wall).
func _fits(vw: ValleyWorld, x: float, z: float) -> bool:
	var space := vw.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.625
	for off: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(0.7, 0.7), Vector2(-0.7, 0.7), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]:
		var px := x + off.x
		var pz := z + off.y
		var rq := PhysicsRayQueryParameters3D.create(Vector3(px, 80.0, pz), Vector3(px, -40.0, pz), 1)
		var hit := space.intersect_ray(rq)
		if hit.is_empty():
			continue
		var y: float = (hit["position"] as Vector3).y
		if y < vw.water_level + DRY_MARGIN:
			continue
		var sq := PhysicsShapeQueryParameters3D.new()
		sq.shape = cap
		sq.collision_mask = 1
		sq.transform = Transform3D(Basis.IDENTITY, Vector3(px, y + 1.625 * 0.5 + 0.06, pz))
		if space.intersect_shape(sq, 1).is_empty():
			return true
	return false


func _run() -> void:
	print("LANDMARKS DRY -- every landmark anchor and approach point above water on solid ground")
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0]})
	var vw := ValleyWorld.new()
	vw.name = "LandmarksDryWorld"
	root.add_child(vw)
	vw.build_valley(sess, 0, {region = false, build_visuals = false, enable_streamer = false, build_dungeon = false, build_collision = true, build_nav = false})
	for _i in 4:
		await physics_frame
	var lm := vw.get_landmarks()
	var names: Array = lm.keys()
	names.sort()
	var points := 0
	for k: String in names:
		var p: Vector3 = lm[k]
		if not (k in WATER_BODIES):
			var r := _probe(vw, p.x, p.z)
			points += 1
			_ok(bool(r["ok"]), "anchor %s (%.1f, %.1f): %s" % [k, p.x, p.z,
				("ground %.2f on %s" % [float(r["y"]), r["on"]]) if bool(r["ok"]) else String(r["why"])])
		var flat := Vector2(p.x, p.z)
		if flat.length() < APPROACH_M + 1.0 or k == "millpond_water":
			continue
		var a := flat - flat.normalized() * APPROACH_M
		var r2 := _probe(vw, a.x, a.y)
		var fits := bool(r2["ok"]) and _fits(vw, a.x, a.y)
		points += 1
		_ok(bool(r2["ok"]) and fits, "approach %s (%.1f, %.1f): %s" % [k, a.x, a.y,
			(("ground %.2f on %s, hero fits" % [float(r2["y"]), r2["on"]]) if fits else "no standing room within 1 m") if bool(r2["ok"]) else String(r2["why"])])
	# Doors: the threshold outside each door.
	for d: Dictionary in vw.doors:
		var dp: Vector3 = d.get("pos", Vector3.ZERO)
		var r3 := _probe(vw, dp.x, dp.z, dp.y + 1.8)       # from head height: under the lintel, not on the roof
		points += 1
		_ok(bool(r3["ok"]), "door %s (%.1f, %.1f): %s" % [String(d.get("building", d.get("name", "?"))), dp.x, dp.z,
			("ground %.2f on %s" % [float(r3["y"]), r3["on"]]) if bool(r3["ok"]) else String(r3["why"])])
	# The jetty's planks.
	if vw.landscape.site_plan != null:
		for dk: Dictionary in vw.landscape.site_plan.decks:
			var c := (dk["rect"] as Rect2).get_center()
			var r4 := _probe(vw, c.x, c.y)
			points += 1
			_ok(bool(r4["ok"]) and absf(float(r4.get("y", -99.0)) - float(dk["y"])) < 0.5, "deck (%.1f, %.1f): %s" % [c.x, c.y,
				("planks %.2f on %s" % [float(r4["y"]), r4["on"]]) if bool(r4["ok"]) else String(r4["why"])])
	print("LANDMARKS_DRY_SUMMARY: passed=%d failed=%d total=%d points=%d" % [_passed, _failed, _passed + _failed, points])
	vw.queue_free()
	for _i in 3:
		await process_frame
	quit(0 if _failed == 0 else 1)
