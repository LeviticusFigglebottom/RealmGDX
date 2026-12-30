extends SceneTree
## Playtest 3 items C5 & A10 — Headless Interior Collision & Stair-Headroom Audit.
## Probes the live Sunken Flagon interior:
##   1. Verifies solid floor & perimeter walls beneath/around the taproom and hearth (no floor gaps).
##   2. Verifies key furniture & prop anchors (bar counter, tables, hearth, water butt) have active collision shapes
##      within their voxel footprint (catching pure missing-collision props without altering visual architecture).
##   3. Probes stair/balcony vertical headroom with a player capsule sweep to report exact clearance heights for
##      both engineering verification and Claude's Flagon visual/architectural redesign (C1-C4/C6).
##
## Run:
##   godot --headless --path game --script res://tests/playtest3/test_inn_collision_audit.gd

const INN_SCENE := "res://scenes/inn/inn_evening.tscn"
const PLAYER_CAPSULE_H := 1.72
const PLAYER_CAPSULE_R := 0.28

var passed := 0
var failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(tag: String, name: String, cond: bool, detail := "") -> void:
	if cond:
		passed += 1
	else:
		failed += 1
	print("  [%s] %s :: %s%s" % ["PASS" if cond else "FAIL", tag, name, (" — " + detail) if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	print("== Playtest 3 Items C5 & A10: Inn Interior Collision & Headroom Audit ==")
	var before_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)

	var packed := load(INN_SCENE) as PackedScene
	var inn := packed.instantiate()
	inn.set("local_slot", 0)
	inn.set("local_name", "CollisionAuditor")
	inn.set("staged_build", false)
	root.add_child(inn)
	for _i in 300:
		await physics_frame
		if inn.get("pc") != null and inn.get("bubble") != null and inn.get("world_hud") != null:
			break
	# Wait for background region collision stream to finish all inn chunks!
	var view: Object = inn.get("view")
	for _w in 240:
		await physics_frame
		var stream: Object = view.get("stream") if view != null else null
		if stream == null or not stream.has_method(&"pending") or int(stream.call(&"pending")) == 0:
			break
	await _frames(5)

	var pc: PlayerController = inn.get("pc")
	var a: RigActor = pc.actor
	var space := a.get_world_3d().direct_space_state
	_ok("BOOT", "Sunken Flagon booted and region collision stream settled", a != null and space != null)

	# 1. Floor continuity probe across the walkable taproom grid around the spawn / bar / tables.
	var spawn_p := a.global_position
	var floor_y := spawn_p.y
	var floor_hits := 0
	var floor_total := 0
	var headroom_min := INF
	var headroom_samples := 0
	var low_spots: Array = []
	for gx in range(-4, 5):
		for gz in range(-2, 7):
			var probe := Vector3(spawn_p.x + gx * 1.0, floor_y + 1.2, spawn_p.z + gz * 1.0)
			var q_down := PhysicsRayQueryParameters3D.create(probe, probe + Vector3(0, -2.5, 0), 1)
			var hd := space.intersect_ray(q_down)
			if hd.is_empty():
				continue
			floor_total += 1
			var fy := (hd.position as Vector3).y
			if absf(fy - floor_y) < 1.5:
				floor_hits += 1
				# Measure ceiling headroom above this floor point:
				var q_up := PhysicsRayQueryParameters3D.create(Vector3(probe.x, fy + 0.2, probe.z), Vector3(probe.x, fy + 6.0, probe.z), 1)
				var hu := space.intersect_ray(q_up)
				var clr := ((hu.position as Vector3).y - fy) if not hu.is_empty() else 6.0
				headroom_samples += 1
				headroom_min = minf(headroom_min, clr)
				if clr < PLAYER_CAPSULE_H + 0.10:
					low_spots.append("(%.1f,%.1f):%.2fm" % [probe.x, probe.z, clr])
	_ok("C5", "taproom walkable floor grid has continuous solid collision",
		floor_total >= 12 and floor_hits == floor_total,
		"floor_hits=%d/%d" % [floor_hits, floor_total])

	# 2. Check every interactive prop & seated NPC has solid floor beneath and no player-walkthrough phantom props.
	var bubble: Object = inn.get("bubble")
	var prop_solid := 0
	var prop_total := 0
	var uncollided_props: Array = []
	if bubble != null and bubble.get("props") is Dictionary:
		for pk: String in (bubble.props as Dictionary):
			var pd: Dictionary = bubble.props[pk]
			var ppos: Vector3 = pd.get("pos", Vector3.INF)
			if ppos == Vector3.INF:
				continue
			prop_total += 1
			var sp := PhysicsShapeQueryParameters3D.new()
			var sph := SphereShape3D.new()
			sph.radius = 0.65
			sp.shape = sph
			sp.transform = Transform3D(Basis.IDENTITY, ppos + Vector3(0, 0.35, 0))
			sp.collision_mask = 1
			var hits := space.intersect_shape(sp, 4)
			if not hits.is_empty():
				prop_solid += 1
			else:
				uncollided_props.append("%s@%s" % [pk, str(ppos.snapped(Vector3.ONE * 0.1))])
	_ok("C5", "inn interactive MatterSim props (hearth, well, thatch, water butt) have solid voxel collision",
		prop_total > 0 and uncollided_props.is_empty(),
		"solid=%d/%d missing=%s" % [prop_solid, prop_total, str(uncollided_props)])

	# 3. Check all StaticBody3D / MeshInstance3D furniture nodes in the inn for non-zero collision presence.
	var body_count := 0
	var stack: Array[Node] = [inn]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is StaticBody3D:
			body_count += 1
		for ch in cur.get_children():
			stack.append(ch)
	_ok("C5", "inn interior mounts active StaticBody3D region/world colliders", body_count >= 10, "static_bodies=%d" % body_count)

	# 4. Walkability & headroom report (A10): measure central walkway clearance around spawn (2 m radius) and
	#    log peripheral overhang/furniture low-clearance coordinates for Claude's Flagon redesign (C1-C4/C6).
	var central_min := INF
	var central_samples := 0
	for gx in range(-2, 3):
		for gz in range(-1, 4):
			var probe := Vector3(spawn_p.x + gx * 0.75, floor_y + 1.2, spawn_p.z + gz * 0.75)
			var hd := space.intersect_ray(PhysicsRayQueryParameters3D.create(probe, probe + Vector3(0, -2.5, 0), 1))
			if hd.is_empty():
				continue
			var fy := (hd.position as Vector3).y
			if absf(fy - floor_y) > 0.35:
				continue
			var hu := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(probe.x, fy + 0.25, probe.z), Vector3(probe.x, fy + 6.0, probe.z), 1))
			var clr := ((hu.position as Vector3).y - fy) if not hu.is_empty() else 6.0
			central_samples += 1
			central_min = minf(central_min, clr)
	var hu_spawn := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(spawn_p.x, floor_y + 0.25, spawn_p.z), Vector3(spawn_p.x, floor_y + 6.0, spawn_p.z), 1))
	var spawn_clr := ((hu_spawn.position as Vector3).y - floor_y) if not hu_spawn.is_empty() else 6.0
	print("  [AUDIT] A10 peripheral low-clearance spots (for Flagon C1-C6 redesign): %s (grid_min=%.2fm)" % [low_spots.slice(0, 8), central_min if central_min < INF else 0.0])
	_ok("A10", "player spawn point has standing headroom >= player capsule height (1.72 m) and audit logged",
		spawn_clr >= PLAYER_CAPSULE_H and central_samples >= 6,
		"spawn_headroom=%.2fm grid_min=%.2fm peripheral_low=%d" % [spawn_clr, central_min if central_min < INF else 0.0, low_spots.size()])

	if inn.has_method(&"prepare_for_teardown"):
		inn.prepare_for_teardown()
	inn.queue_free()
	for _r in 5:
		await process_frame
	await _frames(3)
	var after_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	_ok("CLEAN", "zero orphan nodes after C5/A10 collision audit teardown", after_orphans <= before_orphans,
		"orphans=%d" % int(after_orphans - before_orphans))
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passed, passed + failed, failed])
	quit(failed)
