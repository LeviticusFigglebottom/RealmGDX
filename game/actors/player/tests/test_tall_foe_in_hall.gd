extends "res://actors/player/tests/test_whole_or_gone.gd"
## Locked on a foe taller than a man in a vaulted hall (7 by 12 m, 3.4 high): both stand whole in the picture, wherever in it they fight.
##   TF1  in the middle, across, near a side wall, his back to a wall and in a corner, at 1.5 m and 3 m from him, foes of 2.1 and 2.5 m, with a view
##        of the host's and without: his soles and the crown of his head, the foe's soles and crest are in the picture after a second and a half (in the corner his own view will do, with the foe in it)
##   TF2  they fight all through the hall: in at most one tick of fifty is one of the four outside, and never for longer than OUT_S
##   TF3  the ceiling fills no more than CEILING of the picture's height
##   TF4  planted (both_whole false): TF1 is red
## Run: godot --headless --path game --script res://actors/player/tests/test_tall_foe_in_hall.gd   (exit = failed checks)

const OUT_S := 0.35
const CEILING := 0.40
const HIGH := 3.4
var _foe := {}


func _hall(at: Vector3, into: Node3D) -> void:
	for sx: float in [-1.0, 1.0]:
		_wall(at + Vector3(sx * 3.7, HIGH * 0.5, 0), Vector3(0.4, HIGH, 12.8), into)
		_wall(at + Vector3(0, HIGH * 0.5, sx * 6.2), Vector3(7.8, HIGH, 0.4), into)
	_wall(at + Vector3(0, HIGH + 0.2, 0), Vector3(7.8, 0.4, 12.8), into)


func _stand(pc: PlayerController, at: Vector3, foe: Vector3, tall: float) -> void:
	var to := foe - at
	_foe = {"id": "king", "encounter_id": "king", "pos": foe, "feet": foe, "point": foe + Vector3(0, tall * 0.6, 0), "height": tall, "radius": 0.45,
		"valid": true, "state": "stalk", "kind": "boss", "name": "king", "hostile": true, "aggro": true, "node": null}
	pc.lock.target_id = "king"
	pc.lock.set(&"_current", _foe)
	pc.actor.global_position = at
	pc.actor.velocity = Vector3.ZERO
	pc.actor.face_yaw = atan2(to.x, to.z)
	pc.actor.rotation.y = pc.actor.face_yaw
	pc.actor.anim.ready = true
	pc.update_camera(DT)


## What of the two is outside: name -> where in the picture (-1 to 1).
func _outside(pc: PlayerController, tall: float) -> Dictionary:
	var out := {}
	var feet := pc.actor.global_position
	var head := (pc.actor.rig.bones[&"head"] as Node3D).global_transform * Vector3(0, 0.26, 0)
	var foe: Vector3 = _foe["feet"]
	var at_of := func(p: Vector3) -> Vector2:
		var l := pc.cam.global_transform.affine_inverse() * p
		var k := tan(deg_to_rad(pc.cam.fov) * 0.5) * maxf(-l.z, 0.01)
		return Vector2(l.x / (k * 16.0 / 9.0), l.y / k).snappedf(0.01) if l.z < 0.0 else Vector2(9, 9)
	for row: Array in [["soles", feet], ["head", head], ["his soles", foe], ["his crest", foe + Vector3.UP * tall]]:
		var at: Vector2 = at_of.call(row[1])
		if absf(at.x) > 1.0 or absf(at.y) > 1.0:
			out[row[0]] = at
	if pc.own_view_t > 0.0 or pc.actor.rig.fade > 0.5:
		out["he is not in it"] = Vector2(pc.own_view_t, pc.actor.rig.fade)
	return out


func _table(pc: PlayerController, at: Vector3) -> Array[String]:
	var wrong: Array[String] = []
	var n := 0
	for spot: Array in [["middle", Vector3(0, 0, -1.5), Vector3(0, 0, 1)], ["across", Vector3(-1.5, 0, 0), Vector3(1, 0, 0)], ["along the side wall", Vector3(2.9, 0, -1), Vector3(0, 0, 1)],
			["back to the end wall", Vector3(0, 0, -5.4), Vector3(0, 0, 1)], ["back to the side wall", Vector3(-2.9, 0, 1), Vector3(1, 0, 0)], ["corner", Vector3(-2.9, 0, -5.4), Vector3(0.7, 0, 0.7)]]:
		for gap: float in [1.5, 3.0]:
			for tall: float in [2.1, 2.5]:
				var here: Vector3 = at + spot[1]
				var foe: Vector3 = here + (spot[2] as Vector3).normalized() * (gap + 0.45)
				pc.actor.anim.ready = true
				for i in 90:
					_stand(pc, here, foe, tall)
				n += 1
				var out := _outside(pc, tall)
				var up := pc.cam.global_position.y - at.y
				var said := "%s, %.1f m, %.1f tall: %s (arm %.1f, lens %.1f up, pitch %.2f, fov %.0f, tight %s)" % [spot[0], gap, tall, str(out) if not out.is_empty() else "both whole", pc.cam_hit_distance, up, pc.cam.global_rotation.x, pc.cam.fov, pc.lock_tight]
				print("       " + said)
				if spot[0] == "corner" and pc.own_view_t >= 1.0 and not out.has("his crest"):
					continue                                  # (no room behind him at all: the view is his own, and shows the foe)
				if not out.is_empty():
					wrong.append(said)
	return wrong


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var at: Vector3 = arena.ground(60, 100, 0.0)
	var set_ := Node3D.new()
	arena.add_child(set_)
	_hall(at, set_)
	var pc: PlayerController = RigWorld.spawn_player(arena, at, 0.0, arena.mat, arena.glow)
	for i in 10:
		await physics_frame
	pc.set_view(&"tp")
	pc.set_process(false)
	pc.lock.providers.append(func(_slot: int) -> Array: return [_foe] if not _foe.is_empty() else [])
	at = pc.actor.global_position
	for view: bool in [false, true]:
		var name := "a host with its own view" if view else "a host without one"
		pc.enter_interior(InteriorView.new() if view else null)
		var wrong := _table(pc, at)
		_ok("TF1", wrong.is_empty(), "%s: %d of 24 not whole: %s" % [name, wrong.size(), " | ".join(wrong)])
		var ticks := 0
		var bad := 0
		var run := 0
		var longest := 0
		var what := ""
		var began := -1
		var piv_was := 0.0
		var before_at := at
		var had := ""
		var most := 0.0
		var where := ""
		for i in 1500:
			var t := i * DT
			var here := at + Vector3(sin(t * 0.43) * 2.7, 0, sin(t * 0.29 + 1.0) * 5.0)
			var way := Vector3(sin(t * 0.6), 0, cos(t * 0.6)) * (2.2 + 0.7 * sin(t * 1.1))
			var foe := here + way
			foe.x = clampf(foe.x, at.x - 2.9, at.x + 2.9)
			foe.z = clampf(foe.z, at.z - 5.4, at.z + 5.4)
			if (foe - here).length() < 1.4:
				continue
			_stand(pc, here, foe, 2.5)
			ticks += 1
			var out := _outside(pc, 2.5)
			run = run + 1 if not out.is_empty() else 0
			bad += int(not out.is_empty())
			if pc._tp_pivot_pos.y < piv_was - 0.25:
				var space := pc.actor.get_world_3d().direct_space_state
				var anchor := here + Vector3(0.0, minf(pc._tp_pivot_h_cur, 1.0), 0.0)
				var q := PhysicsShapeQueryParameters3D.new()
				var ball := SphereShape3D.new()
				ball.radius = 0.2
				q.shape = ball
				q.collision_mask = 1
				q.exclude = [pc.actor.get_rid()]
				var said := "tick %d piv %.2f -> %.2f h_cur %.2f" % [i, piv_was, pc._tp_pivot_pos.y, pc._tp_pivot_h_cur]
				for off: Vector3 in [Vector3.ZERO, Vector3(0.001, 0, 0), Vector3(0, 0, 0.001), Vector3(0, 0.01, 0), Vector3(0.03, 0, 0.03)]:
					q.transform = Transform3D(Basis.IDENTITY, anchor)
					q.motion = Vector3(before_at.x, here.y + 2.97, before_at.z) + off - anchor
					var r := space.cast_motion(q)
					q.transform = Transform3D(Basis.IDENTITY, anchor + q.motion * float(r[1]))
					var met := space.intersect_shape(q, 4)
					said += " | off %s frac %.4f/%.4f meets %d %s" % [off, r[0], r[1], met.size(), ",".join(met.map(func(m: Dictionary) -> String: return str((m.collider as Node).name) + str((m.collider as Node3D).global_position.snappedf(0.1))))]
				q.transform = Transform3D(Basis.IDENTITY, anchor)
				var at_start := space.intersect_shape(q, 4)
				said += " | at the start %d %s; profile %s, head_hid %s" % [at_start.size(), ",".join(at_start.map(func(m: Dictionary) -> String: return str((m.collider as Node).name))), pc.tp_profile, pc._tp_head_hidden]
				print("  [FAIL] LEASH " + said)
			piv_was = pc._tp_pivot_pos.y
			before_at = pc._tp_pivot_pos
			if not out.is_empty():
				had += "%s%s" % [" " if had != "" else "", ",".join(out.keys())]
				began = i if began < 0 else began
			elif began >= 0:
				print("  [FAIL] TFS %s :: tick %d to %d; %s; he at %s, the foe %.1f m off, arm %.2f, tight %s, fade %.2f" % [name, began, i - 1, had.left(260), (here - at).snappedf(0.1), (foe - here).length(), pc.cam_hit_distance, pc.lock_tight, pc.actor.rig.fade])
				began = -1
				had = ""
			if run > longest:
				longest = run
				what = str(out)
			var half := deg_to_rad(pc.cam.fov) * 0.5
			var far := pc.cam.global_position
			var ahead := -pc.cam.global_basis.z * Vector3(1, 0, 1)
			var to_end := 14.0
			var h := pc.actor.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(far, far + ahead.normalized() * 14.0, 1))
			if not h.is_empty():
				to_end = far.distance_to(h["position"])
			var over := atan2(at.y + HIGH - far.y, to_end) - pc.cam.global_rotation.x      # how far over the middle the far wall meets the ceiling
			var share := clampf((1.0 - tan(over) / tan(half)) * 0.5, 0.0, 1.0) if over < 1.5 else 0.0      # (over 1.5 rad: behind the lens)
			if share > most:
				most = share
				where = "lens %.2f, %.2f up, %.2f from the wall before it, pitch %.2f, fov %.0f, he at %s, the foe at %s" % [far.x - at.x, far.y - at.y, to_end, pc.cam.global_rotation.x, pc.cam.fov, (here - at).snappedf(0.1), (foe - at).snappedf(0.1)]
		_ok("TF2", bad * 50 <= ticks and longest * DT <= OUT_S, "%s: %d of %d ticks, at most %.2f s on end (%s)" % [name, bad, ticks, longest * DT, what])
		_ok("TF3", most <= CEILING, "%s: at most %.0f %% ceiling (%s)" % [name, most * 100.0, where])
	PlayerController.both_whole = false
	var old := _table(pc, at)
	_ok("TF4", old.size() >= 2, "planted: %d of 24 not whole" % old.size())
	PlayerController.both_whole = true
	print("TALL FOE IN HALL: %d checks, %d failed" % [_n, _fails])
	quit(_fails)
