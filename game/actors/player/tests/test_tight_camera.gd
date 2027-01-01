extends SceneTree
## The third-person lens in a place too tight for its arm: a shaft, eight directions, three pitches, outdoors and with an
## interior's view, him standing with his back or his face to the lens, down, and asking for quarter.
##   TC1  with his head drawn, the lens is never nearer to it than CLEAR_M: never a face over half the view, never its inside
##   TC2  the camera standing still, his body does not come and go
##   TC4  while the view is his own no wall is cut: he does not look through stone into the next hall (and planted); or RoomLens has him in the picture
##   TC3  planted: with everything drawn whatever the arm, TC1 sees it
## Run: godot --headless --path game --script res://actors/player/tests/test_tight_camera.gd   (exit = failed checks)

const DT := 1.0 / 60.0
const CLEAR_M := 0.5
const ROOF_M := 2.3

var _fails := 0
var _n := 0


func _ok(id: String, good: bool, what: String) -> void:
	_n += 1
	if not good:
		_fails += 1
	print("  [%s] %s :: %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	_run.call_deferred()


func _wall(at: Vector3, size: Vector3, into: Node3D) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	into.add_child(b)
	b.global_position = at


## Every look from inside the shaft; the nearest the lens came to a drawn head, and the most often he came and went in one.
func _look_round(pc: PlayerController, facing: float, all_drawn := false) -> Dictionary:
	var p := pc.actor
	var head := p.rig.bones[&"head"] as Node3D
	var out := {near = INF, where = "", flips = 0, hidden = 0, looks = 0}
	for pitch: float in [-0.9, -0.3, 0.3]:
		for k in 8:
			var yaw := TAU * float(k) / 8.0
			pc.cam_yaw = yaw
			pc.cam_pitch = pitch
			if not p.is_down():
				p.face_yaw = yaw + PI + facing
				p.rotation.y = p.face_yaw
			var was := -1
			var flips := 0
			for i in 90:
				if i % 15 == 0:
					await physics_frame
				pc.cam_yaw = yaw
				pc.cam_pitch = pitch
				pc.update_camera(DT)
				var drawn := all_drawn or (pc.cam.cull_mask & (p.rig.meshes[&"head"] as MeshInstance3D).layers) != 0 and p.rig.fade < 0.97
				var d := pc.cam.global_position.distance_to(head.global_transform * Vector3(0.0, 0.18, 0.0))
				if drawn and d < float(out.near):
					out.near = d
					out.where = "yaw %.0f pitch %.1f arm %.2f his own view %.2f" % [rad_to_deg(yaw), pitch, pc.cam_hit_distance, pc.own_view_t]
				if i > 45:
					flips += 1 if was >= 0 and was != int(drawn) else 0
					was = int(drawn)
			out.looks += 1
			out.hidden += 1 if was == 0 else 0
			out.flips = maxi(int(out.flips), flips)
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var x := 40.0
	for half: float in [0.45, 0.75]:
		for inside: bool in [false, true]:
			for state: String in ["his back", "his face", "down", "quarter"]:
				x += 6.0
				if x > 150.0:
					x = 40.0
				var at: Vector3 = arena.ground(int(x), 100, 0.5)
				var shaft := Node3D.new()
				arena.add_child(shaft)
				for w: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
					_wall(at + w * (half + 0.2) + Vector3(0, 1.5, 0), Vector3(0.4, 4.0, 2.4) if w.x != 0.0 else Vector3(2.4, 4.0, 0.4), shaft)
				_wall(at + Vector3(0, ROOF_M + 0.2, 0), Vector3(2.4, 0.4, 2.4), shaft)
				var pc: PlayerController = RigWorld.spawn_player(arena, at, 0.0, arena.mat, arena.glow)
				for i in 10:
					await physics_frame
				pc.set_view(&"tp")
				if inside:
					pc.enter_interior(InteriorView.new())
				if state == "down":
					pc.actor._down()
				elif state == "quarter":
					pc.actor.yield_to(0)
				for i in 70:
					await physics_frame
				var r: Dictionary = await _look_round(pc, PI if state == "his face" else 0.0)
				var name := "%.1f m shaft, %s, %s" % [half * 2.0, "indoors" if inside else "open", state]
				_ok("TC1", float(r.near) >= CLEAR_M, "%s: nearest drawn head %.2f m (%s), not drawn in %d of %d looks" % [name, r.near, r.where, r.hidden, r.looks])
				_ok("TC2", int(r.flips) == 0, "%s: he came or went %d times under a still camera" % [name, r.flips])
				if state == "his back" and half < 0.5 and not inside:
					PlayerController.RoomLens.on = false
					var bad: Dictionary = await _look_round(pc, 0.0, true)
					PlayerController.RoomLens.on = true
					_ok("TC3", float(bad.near) < CLEAR_M, "planted, always drawn: %.2f m" % bad.near)
				if inside and state == "his back":
					var iv := pc.interior
					var held := pc.own_view_t <= 0.0 and not pc.room_lens.out and pc.room_lens.room_m >= PlayerController.RoomLens.LEAST_M
					_ok("TC4", pc.own_view_t >= 1.0 and iv.cut == 0.0 or held, "%s: his own view %.2f, the walls cut %.2f" % [name, pc.own_view_t, iv.cut])
					iv.set(&"_own", 0.0)
					iv.follow(pc.actor.global_position, true, 0.05)
					_ok("TC4", iv.cut > 0.0, "planted, a lens behind him: cut %.2f" % iv.cut)
				if inside:
					pc.enter_interior(null)
				pc.actor.queue_free()
				pc.queue_free()
				shaft.queue_free()
				await physics_frame
	print("TIGHT CAMERA: %d checks, %d failed" % [_n, _fails])
	quit(_fails)
