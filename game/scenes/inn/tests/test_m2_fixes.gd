extends SceneTree
## Gates for the M2 verifier's findings (2026-12-10 recheck) in "One Evening at the Inn", with the window's own
## PlayerController (Input actions and the mouse, the real path) for slot 0 and a second slot driven by commands.
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_m2_fixes.gd -- [only=a,b]
## Parts (each prints "ok" or "[FAIL]" lines; the exit code is the number of failed checks):
##   stair    M1  walk up the inn stair and back down at every lateral offset -11..+11 of its 26-voxel width, and
##               sprinting / backwards at the edges (the newel caps stopped offsets +8, +-9, +-10: 36 of 55)
##   twoshot  M2  the dialogue camera round every regular (8 bearings at 1.6 m and 1.1 m): 0.9 m from both heads,
##               both heads in frame, the speaker not hidden behind the player's head, no wall between (8 of 64 failed);
##               since the 12-11 recheck also the player's head box (hat and hair) under 20% of the frame and at most
##               10% of the speaker's head box behind it (capture 06: the player's hair filled the right of the frame)
##   heads    M3  nobody stays standing on another body's head: a slot dropped dead centre on a standing, a walking
##               and a crouched slot, and a player dropped on a seated regular (the 12-10 slot-on-slot drop was 0.03 m
##               off centre and slid off with `noheadslide` too; dead centre the control stays up 1.0-1.4 m)
##   doors    M4  the guest doors on the balcony, open, walked through at the middle and both edges of their CLEAR span
##               (the verifier's +6.4 edge of guest door 1 ran into a timber post standing 4 voxels into the 22-wide
##               opening: reference content, 18 clear; the gate used the nominal width). The Gilded Room's secret
##               wardrobe door is printed as KNOWN: a voxel bar inside the wardrobe blocks it (world/inn_rooms.gd)
##   files    M5  game/project.godot has one kind of line ending (a few turned ones make a whole-file diff)
##   wake         a save whose place has since been furnished: restored where a table or a bench now stands, a body comes
##               to stand free of it, and one that has room stays exactly where it was
## Controls (each must FAIL its part): `noguides` (no newel guides: M1), `oldshot` (the two-shot without the head-size
## and face checks: M2), `noheadslide` (bodies stay on heads: M3).

const S := 1.0 / 16.0
var sc
var b
var pc: PlayerController
var a0: RigActor
var a1: RigActor
var fails := 0
var only: Array = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	print(("    ok " if ok else "    [FAIL] ") + msg)
	if not ok:
		fails += 1


func vox(w: Vector3) -> Vector3:
	return (w / S - Vector3(sc.OFF)).snapped(Vector3.ONE * 0.1)


func V(x: float, y: float, z: float) -> Vector3:
	return sc.vpos(Vector3(x, y, z))


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func release_all() -> void:
	for act in [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint", &"crouch", &"jump"]:
		Input.action_release(act)


## Face world direction (sin y, 0, cos y): the controller's camera yaw (the mouse's state).
func face(y: float) -> void:
	pc.cam_yaw = wrapf(y + PI, -PI, PI)
	pc.cam_pitch = 0.0


func place(a: RigActor, w: Vector3, yaw := 0.0) -> void:
	a.global_position = w + Vector3(0, 0.03, 0)
	a.velocity = Vector3.ZERO
	a.knock = Vector3.ZERO
	a.rotation.y = yaw
	a.face_yaw = yaw
	a.reset_physics_interpolation()
	b.teleported(a)
	if a == a0:
		face(yaw)


## A standing spot (26 clear over a floor) at or near a voxel column, within 8 of the height asked.
func stand_near(v: Vector3) -> Vector3:
	for r in [0, 1, 2, 3, 4, 6, 8]:
		for d: Vector2i in [Vector2i(0, 0), Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			var x := int(v.x) + d.x
			var z := int(v.z) + d.y
			for y in range(int(v.y) + 8, int(v.y) - 9, -1):
				if sc.solid_v(Vector3i(x, y - 1, z)) and not sc.solid_v(Vector3i(x, y, z)):
					var clear := true
					for yy in range(y, y + 26):
						if sc.solid_v(Vector3i(x, yy, z)):
							clear = false
							break
					if clear:
						return V(x + 0.5, y, z + 0.5)
	return Vector3.INF


func _run() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("only="):
			only = Array(x.substr(5).split(","))
	AudioServer.set_bus_mute(0, true)
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	root.add_child(sc)
	b = sc.bubble
	pc = sc.pc
	a0 = pc.actor
	var p1: Dictionary = b.join_player(1, "Gate B", "a green hood", sc._mat_voxel, sc._mat_glow)
	a1 = p1.actor
	await frames(60)
	while not sc.mview.stream.complete():
		await frames(10)
	var t0 := Time.get_ticks_msec()
	if _want("files"):
		_files()
	if _want("stair"):
		await _stair()
	if _want("twoshot"):
		await _twoshot()
	if _want("heads"):
		await _heads()
	if _want("doors"):
		await _doors()
	if _want("wake"):
		await _wake()
	print("M2 FIXES: %s (%d failed) in %.0f s; safety-net respawns %d" % ["PASS" if fails == 0 else "FAIL", fails, (Time.get_ticks_msec() - t0) / 1000.0, b.net.respawns])
	quit(fails)


func _want(p: String) -> bool:
	return only.is_empty() or p in only


func _park1() -> void:
	place(a1, stand_near(Vector3(200, 48, 420)), 0.0)
	b.source_of(1).send(&"move", {"dir": Vector3.ZERO, "sprint": false})


# ------------------------------------------------------------------ M1 the stair at every offset

func _stair() -> void:
	print("M1 stair: the real controller up and down the inn stair across its width")
	var sx := DungeonInn.STAIR_X
	var top_y: float = V(0, DungeonInn.DECK_Y, 0).y
	var bad := []
	var n := 0
	var runs := []
	for off in range(-11, 12):
		runs.append(["walk", off])
	for off in [-11, -9, -8, 0, 8, 9, 11]:
		runs.append(["sprint", off])
		runs.append(["back", off])
	for r: Array in runs:
		var mode: String = r[0]
		var off: int = r[1]
		var st := stand_near(Vector3(sx + 13 + off, 48, 456))
		if st == Vector3.INF:
			bad.append("%s%+d:nostand" % [mode, off])
			continue
		_park1()
		place(a0, st, PI if mode == "back" else 0.0)
		await frames(3)
		Input.action_press(&"move_back" if mode == "back" else &"move_forward")
		if mode == "sprint":
			Input.action_press(&"sprint")
		var up := false
		for f in 600:
			await physics_frame
			if a0.global_position.y > top_y - 0.1 and vox(a0.global_position).z > DungeonInn.BALC_Z - 2:
				up = true
				break
		release_all()
		var down := false
		if up:
			face(0.0 if mode == "back" else PI)
			await frames(2)
			Input.action_press(&"move_back" if mode == "back" else &"move_forward")
			for f in 600:
				await physics_frame
				if vox(a0.global_position).z < DungeonInn.BALC_Z - 74 and a0.global_position.y < V(0, 49, 0).y:
					down = true
					break
			release_all()
		n += 1
		if not (up and down):
			bad.append("%s%+d:%s at %s" % [mode, off, "down stuck" if up else "up stuck", vox(a0.global_position)])
	check(bad.is_empty(), "%d of %d runs up and back down the stair (walk at -11..+11, sprint and backwards at the edges); failed %s" % [n - bad.size(), n, bad])
	check(sc.stair_guides.size() == 2, "two newel guides in place")


# ------------------------------------------------------------------ M2 the dialogue two-shot

func _twoshot() -> void:
	print("M2 two-shot: the dialogue camera round every regular")
	var res := []
	var n := 0
	var worst := 99.0
	var worst_head := 0.0
	var worst_face := 0.0
	var through_wall := 0
	for id: int in b.npcs:
		var npc: RigActor = b.npcs[id]
		if not npc.is_present():
			continue
		var nm: String = b.store.first_name(id)
		for dist in [1.6, 1.1]:
			for k in 8:
				var ang := k * TAU / 8.0
				var w: Vector3 = npc.global_position + Vector3(sin(ang), 0, cos(ang)) * float(dist)
				var st := stand_near(vox(w))
				if st == Vector3.INF or absf(st.y - npc.global_position.y) > 0.6:
					continue
				a0.global_position = st
				a0.reset_physics_interpolation()
				await physics_frame
				var t: Transform3D = sc.two_shot(a0, npc)
				var ph := a0.global_position + Vector3(0, 1.45, 0)
				var nh := npc.global_position + Vector3(0, 1.45 if npc.sitting == &"" else 1.0, 0)
				# a spot in or behind a wall (the body was pushed out on the far side): nobody talks through a wall
				var see := PhysicsRayQueryParameters3D.create(ph, nh, 1)
				see.exclude = [a0.get_rid(), npc.get_rid()]
				if not sc.get_world_3d().direct_space_state.intersect_ray(see).is_empty():
					through_wall += 1
					continue
				var q: Dictionary = sc.shot_quality(t.origin, ph, nh, a0, npc)
				n += 1
				worst = minf(worst, float(q.d_player))
				worst_head = maxf(worst_head, float(q.head_frac))
				worst_face = maxf(worst_face, float(q.face_hidden))
				var good: bool = q.ok and float(q.head_frac) < 0.2 and float(q.face_hidden) <= 0.1
				if not good and res.size() < 10:
					res.append("%s@%s d %.2f/%.2f frame %s past %.2f wall %s head %.0f%% face hidden %.0f%%" % [nm, vox(st), q.d_player, q.d_npc, q.in_frame, q.sees_past, q.wall, 100.0 * float(q.head_frac), 100.0 * float(q.face_hidden)])
					print("      bad spot: player head %s, %s's head %s (sitting %s), off face %.0f deg, hidden %s, shoulders %s, bystander %s, crown %.2f, shoulders %.2f, clear %s, near %.2f, speaker's head %.2f of the frame" % [ph, nm, nh, npc.sitting, q.off_face, q.hidden, q.shoulders, q.bystander_ray, q.crown_y, q.shoulders_y, q.wall_clear, q.bystander_near, q.npc_head_frac])
					var sp: PhysicsDirectSpaceState3D = sc.get_world_3d().direct_space_state
					for from: Vector3 in [ph, nh]:
						var hits := []
						for d: Vector3 in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3(1, 1, 0).normalized(), Vector3(-1, 1, 0).normalized(), Vector3(0, 1, 1).normalized(), Vector3(0, 1, -1).normalized()]:
							var rq := PhysicsRayQueryParameters3D.create(from, from + d * 3.0, 1)
							rq.exclude = [a0.get_rid(), npc.get_rid()]
							var h: Dictionary = sp.intersect_ray(rq)
							hits.append("%s:%s" % [d.snapped(Vector3.ONE * 0.1), "-" if h.is_empty() else "%.2f %s" % [from.distance_to(h.position), h.collider.name]])
						print("        rays from %s: %s" % [vox(from), hits])
				elif not good:
					res.append("+")
	check(n >= 60 and res.is_empty(), "%d of %d spots round the regulars give a good two-shot (closest to the player's head %.2f m; the player's head at most %.1f%% of the frame (limit 20%%), at most %.0f%% of the speaker's head behind it (limit 10%%); %d spots behind a wall from the speaker left out); bad %s" % [n - res.size(), n, worst, 100.0 * worst_head, 100.0 * worst_face, through_wall, res])
	place(a0, stand_near(Vector3(200, 48, 366)), 0.0)
	await frames(5)


# ------------------------------------------------------------------ M3 heads

func _heads() -> void:
	print("M3 heads: nobody stays standing on another body's head")
	_park1()
	# a slot in the open tunnel, the other dropped DEAD CENTRE onto its head: standing, walking on under it, and
	# crouched. (The 2026-12-10 gate dropped it 0.03 m off centre onto a standing slot, and two round capsule tops
	# roll apart by themselves: it passed with `noheadslide` too, so it gated nothing. Dead centre, the control
	# leaves the top body on the other's head for the whole 150 frames, 1.0-1.6 m up.)
	var st := stand_near(Vector3(200, 48, 372))
	for how in ["standing", "walking on under it", "crouched"]:
		_park1()
		place(a1, st, 0.0)
		await frames(30)
		if how == "crouched":
			b.source_of(1).send(&"crouch", {"on": true})
			await frames(20)
		place(a0, a1.global_position + Vector3(0.0, 1.75, 0.0), 0.0)
		var on_body := 0
		for f in 150:
			if how == "walking on under it" and f > 20:
				b.source_of(1).send(&"move", {"dir": Vector3(0, 0, 1), "sprint": false})
			await physics_frame
			if _on_actor(a0):
				on_body += 1
		b.source_of(1).send(&"move", {"dir": Vector3.ZERO, "sprint": false})
		b.source_of(1).send(&"crouch", {"on": false})
		var under := []
		for i in a0.get_slide_collision_count():
			var k := a0.get_slide_collision(i)
			under.append("%s n%s" % [(k.get_collider() as Node).name if k.get_collider() is Node else str(k.get_collider()), k.get_normal().snapped(Vector3.ONE * 0.01)])
		if not (a0.is_on_floor() and not _on_actor(a0) and _over_floor(a0) <= 1):
			print("      top body at %s, on the floor %s, velocity %s, touching %s; the other at %s, held %s" % [vox(a0.global_position), a0.is_on_floor(), a0.velocity, under, vox(a1.global_position), b.held.get(0, "?")])
		check(a0.is_on_floor() and not _on_actor(a0) and _over_floor(a0) <= 1, "a slot dropped dead centre on another's head (%s) slid off to the floor (feet %.2f m over the other's, %d voxels over the floor under it; %d of 150 frames on a body; head slides %d)" % [
			how, a0.global_position.y - a1.global_position.y, _over_floor(a0), on_body, b.head_slides])
		await frames(10)
	# a seated regular
	var sat: RigActor = null
	for id: int in b.npcs:
		var n: RigActor = b.npcs[id]
		if n.is_present() and n.sitting != &"" and n.mode == &"seat":
			sat = n
			break
	if sat == null:
		check(false, "a seated regular to test with")
		return
	var worst := 0
	var on_head := 0
	for k in 4:
		var off := Vector3(sin(k * TAU / 4.0), 0, cos(k * TAU / 4.0)) * 0.05
		place(a0, sat.global_position + Vector3(0.0, 1.7, 0.0) + off, 0.0)
		await frames(150)
		if _on_actor(a0) or not a0.is_on_floor() or not _on_world(a0):
			on_head += 1
			print("      drop %d ended at %s: on a body %s, on the floor %s, over a world surface %s, %d over the floor; seat at %s" % [
				k, vox(a0.global_position), _on_actor(a0), a0.is_on_floor(), _on_world(a0), _over_floor(a0), vox(sat.global_position)])
		worst = maxi(worst, _over_floor(a0))
	check(on_head == 0, "a player dropped 4 times on seated %s's head slid off onto the world every time (still on a body, in the air or not over a world surface: %d; highest over the floor under its centre %d voxels: a bench, a table)" % [
		b.store.first_name(sat.actor_id), on_head, worst])
	place(a0, stand_near(Vector3(200, 48, 366)), 0.0)
	await frames(5)


## The body's floor this frame is another actor.
func _on_actor(a: RigActor) -> bool:
	for i in a.get_slide_collision_count():
		var k := a.get_slide_collision(i)
		if k.get_normal().y > 0.5 and k.get_collider() is RigActor:
			return true
	return false


## A world surface (not a body) under the feet: a short ray down at the centre or round the capsule's rim.
func _on_world(a: RigActor) -> bool:
	var space: PhysicsDirectSpaceState3D = sc.get_world_3d().direct_space_state
	var pts := [Vector3.ZERO]
	for k in 8:
		pts.append(Vector3(sin(k * TAU / 8.0), 0, cos(k * TAU / 8.0)) * 0.27)
	for d: Vector3 in pts:
		var p := a.global_position + d + Vector3(0, 0.1, 0)
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p - Vector3(0, 0.25, 0), 1)).is_empty():
			return true
	return false


## Voxels between the feet and the top of the solid under the body's centre column.
func _over_floor(a: RigActor) -> int:
	var v := vox(a.global_position)
	for y in range(int(floorf(v.y + 0.05)), int(v.y) - 40, -1):
		if sc.solid_v(Vector3i(floori(v.x), y - 1, floori(v.z))):
			return int(floorf(v.y + 0.05)) - y
	return 99


# ------------------------------------------------------------------ M4 doors upstairs

func _doors() -> void:
	print("M4 doors: the guest doors on the balcony, open, walked through at the middle and both edges of their clear span")
	var tried := 0
	var bad := []
	var known := []
	for i in sc._doors.size():
		var d: DungeonDoor = sc._doors[i]
		var spot: Dictionary = {}
		for s: Dictionary in sc.builder.anchors.doors:
			if sc.vpos(s.hinge).distance_to(d.global_position - Vector3(0, S, 0)) < 0.2:
				spot = s
		if spot.is_empty() or int((spot.hinge as Vector3).y) < DungeonInn.DECK_Y - 2 or d.locked:
			continue
		if not d.is_open:
			d.toggle()
			await frames(90)
		var along := Vector3(spot.along)
		var outv := Vector3(spot.out)
		var w: int = spot.w
		# the clear span: columns across the opening with 26 of air over the deck for 3 either side of the wall
		# (guest door 1 has a timber post 4 voxels into its 22-wide opening: reference content, 18 clear)
		var span := _clear_span(spot)
		var c0: float = span.x
		var c1: float = span.y
		var mid: Vector3 = spot.hinge + along * ((c0 + c1) * 0.5)
		var half := (c1 - c0) * 0.5
		var res := []
		for off in [-(half - 4.6), 0.0, (half - 4.6)]:
			for dirn in [1.0, -1.0]:
				var st := stand_near(mid + along * off - outv * dirn * 20.0)
				if st == Vector3.INF:
					continue
				var yaw := atan2(outv.x * dirn, outv.z * dirn)
				_park1()
				place(a0, st, yaw)
				await frames(2)
				Input.action_press(&"move_forward")
				var ok := false
				for f in 240:
					await physics_frame
					if (vox(a0.global_position) - mid).dot(outv * dirn) > 12:
						ok = true
						break
				release_all()
				if not ok:
					res.append("door %d %s no %d (w %d, clear %.0f..%.0f, h %d at %s) off %+.1f dir %+d stopped at %s: %s" % [i, spot.get("style", ""), int(spot.get("number", 0)), w, c0, c1, int(spot.h), vox(sc.vpos(mid)), off, int(dirn), vox(a0.global_position), _blocker(a0, yaw)])
				if spot.get("style", &"") == &"guest":
					tried += 1
		if spot.get("style", &"") == &"guest":
			bad.append_array(res)
		else:
			known.append_array(res)
	check(tried >= 12 and bad.is_empty(), "%d of %d walks through the open guest doors on the balcony; blocked %s" % [tried - bad.size(), tried, bad])
	if not known.is_empty():
		print("    KNOWN (not fixed, reference content in world/inn_rooms.gd): %d walks blocked at the Gilded Room's secret wardrobe door: %s" % [known.size(), known.slice(0, 2)])


## The span (along the door from its hinge, voxels) of columns with 26 of air over the floor within 3 of the wall.
func _clear_span(spot: Dictionary) -> Vector2:
	var along := Vector3(spot.along)
	var outv := Vector3(spot.out)
	var h: Vector3 = spot.hinge
	var best := Vector2(0, spot.w)
	var best_n := -1
	var run_start := -1
	for t in range(0, int(spot.w) + 1):
		var clear := t < int(spot.w)
		if clear:
			for k in range(-3, 4):
				var p: Vector3 = h + along * (t + 0.5) + outv * (k + 0.5)
				for y in range(int(h.y) + 2, int(h.y) + 26):
					if sc.solid_v(Vector3i(floori(p.x), y, floori(p.z))):
						clear = false
						break
				if not clear:
					break
		if clear and run_start < 0:
			run_start = t
		elif not clear and run_start >= 0:
			if t - run_start > best_n:
				best_n = t - run_start
				best = Vector2(run_start, t)
			run_start = -1
	return best


## What the standing capsule meets 2 voxels ahead (diagnostics).
func _blocker(a: RigActor, yaw: float) -> String:
	var space: PhysicsDirectSpaceState3D = sc.get_world_3d().direct_space_state
	var sq := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = RigActor.RADIUS
	cap.height = RigActor.HEIGHT
	sq.shape = cap
	sq.collision_mask = 1 | RigActor.ACTOR_LAYER
	sq.exclude = [a.get_rid()]
	sq.transform = Transform3D(Basis(), a.global_position + Vector3(0, RigActor.HEIGHT * 0.5 + 0.02, 0) + Vector3(sin(yaw), 0, cos(yaw)) * 2 * S)
	var info := space.get_rest_info(sq)
	if info.is_empty():
		return "nothing"
	var o := instance_from_id(info.collider_id) as Node
	return "%s (%s) at %s" % [o.name, o.get_parent().name if o.get_parent() else "", vox(info.point)]


# ------------------------------------------------------------------ waking where the furniture is new

func _wake() -> void:
	print("a save from before the room was furnished anew")
	var snap: Dictionary = sc._serialize_inn_state()
	var back := a0.global_position
	var spots: Array[Vector3] = []
	var walled := {}
	for t: TableThings in get_nodes_in_group(TableThings.GROUP):
		for th: Dictionary in t.things:
			var v := vox(th.at)
			for d: Vector2 in [Vector2.ZERO, Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]:
				var y := floori(v.y) - DungeonKit.TABLE_H
				var c := Vector3i(floori(v.x + d.x), y, floori(v.z + d.y))
				var within := false                 # the board of a table or a bench over the floor here
				for up in range(5, DungeonKit.TABLE_H):
					within = within or sc.solid_v(c + Vector3i(0, up, 0))
				if within and sc.solid_v(c + Vector3i(0, -1, 0)):
					if y in [DungeonInn.FY, DungeonInn.DECK_Y]:
						spots.append(Vector3(c) + Vector3(0.5, 0, 0.5))
					else:                       # the mugs on the shelf behind the bar: under them is the house wall; and the bar itself
						walled[Vector3i(c.x, y, 0)] = int(walled.get(Vector3i(c.x, y, 0), 0)) + 1
						if c.x > DungeonInn.HI.x + 20:
							var col := ""
							for up in range(-6, 24):
								col += "#" if sc.solid_v(c + Vector3i(0, up, 0)) else "."
							print("    odd one: %s, the thing %s at %s, solid from 6 under it: %s" % [c, th.model, v, col])
	if spots.is_empty():
		for t: TableThings in get_nodes_in_group(TableThings.GROUP):
			for th: Dictionary in t.things.slice(0, 3):
				var v := vox(th.at)
				var col := ""
				for y in range(floori(v.y) - DungeonKit.TABLE_H - 3, floori(v.y) + 3):
					col += "#" if sc.solid_v(Vector3i(floori(v.x), y, floori(v.z))) else "."
				print("    %s at %s, solid from %d under it: %s" % [th.model, v, DungeonKit.TABLE_H + 3, col])
		print("    %d groups of things" % get_nodes_in_group(TableThings.GROUP).size())
	print("    not counted, on no floor of the inn (x, height: how many): ", walled)
	var stuck := 0
	var free := 0
	var low := 0
	var far := 0.0
	var away := 0.0
	var on_floor := 0
	for v: Vector3 in spots:
		snap["player_pos"] = [V(v.x, v.y, v.z).x, V(v.x, v.y, v.z).y, V(v.x, v.y, v.z).z]
		stuck += int(not sc._has_room(v, false))
		sc._restore_inn_state(snap)
		var at := a0.global_position
		free += int(sc._has_room(at / S - Vector3(sc.OFF), false))
		away = maxf(away, at.distance_to(V(v.x, v.y, v.z)))
		on_floor += int(absf(at.y - V(v.x, v.y, v.z).y) < 0.3)
		if v.x > DungeonInn.HI.x or v.z < DungeonInn.LO.z:      # the rooms beyond the inn have their boards too (a cloud run's odd one stood there)
			print("    beyond the inn: saved at %s, woke at %s, %s" % [v, vox(at), "free" if sc._has_room(at / S - Vector3(sc.OFF), false) else "STUCK"])
		await frames(30)
		low += int(a0.global_position.y < at.y - 0.3 and Vector2(a0.global_position.x - at.x, a0.global_position.z - at.z).length() < 0.2)
		far = maxf(far, a0.global_position.distance_to(at))
		if a0.global_position.distance_to(at) >= 1.0:
			print("    thrown aside: saved at %s, woke at %s, then %s" % [v, vox(at), vox(a0.global_position)])
	check(spots.size() >= 10 and stuck == spots.size(), "%d places inside tables and benches, %d of them found to hold a body fast" % [spots.size(), stuck])
	check(free == spots.size(), "restored there, %d of %d stand free" % [free, spots.size()])
	check(away < 1.7 and on_floor >= spots.size() * 9 / 10, "that is beside the furniture, a step and a half away at most (%.2f m), %d of them on the floor" % [away, on_floor])
	check(low == 0 and far < 1.0, "half a second later nobody has sunk back into it (%d), nor been thrown aside (%.2f m at most)" % [low, far])
	var moved := 0
	var tried := 0
	for v: Vector3 in [Vector3(sc.STAIR_FOOT_V), Vector3(sc.STAIR_TOP_V), Vector3(sc.SPAWN_V)]:
		var w := V(v.x, v.y, v.z)
		snap["player_pos"] = [w.x, w.y, w.z]
		sc._restore_inn_state(snap)
		tried += 1
		moved += int(a0.global_position.distance_to(w) > 0.001)
	for k in 14:                                     # and on every tread of the stair
		var w := stand_near(Vector3(227.5, lerpf(sc.STAIR_FOOT_V.y, sc.STAIR_TOP_V.y, k / 13.0), lerpf(sc.STAIR_FOOT_V.z, sc.STAIR_TOP_V.z, k / 13.0)))
		if w == Vector3.INF:
			continue
		place(a0, w)
		await frames(20)
		w = a0.global_position
		snap["player_pos"] = [w.x, w.y, w.z]
		sc._restore_inn_state(snap)
		tried += 1
		moved += int(a0.global_position.distance_to(w) > 0.001)
	check(tried >= 12 and moved == 0, "who has room stays where they were: %d of %d moved" % [moved, tried])
	place(a0, back)
	await frames(5)


# ------------------------------------------------------------------ M5 files

func _files() -> void:
	print("M5 files")
	var f := FileAccess.open("res://project.godot", FileAccess.READ)
	var raw := f.get_buffer(f.get_length()).get_string_from_utf8()
	var lf := raw.count("\n")
	var crlf := raw.count("\r\n")
	check(lf > 0 and (crlf == 0 or crlf == lf), "game/project.godot has one kind of line ending (%d lines, %d with a carriage return): an editor that turns some of them makes a whole-file diff" % [lf, crlf])
