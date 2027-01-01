extends SceneTree
## M2 follow-ups from the recheck (docs/BACKLOG.md "M2 follow-ups"), each as a gate, in the real scene with the
## window's own player (headless):
##   F1 dialogue camera  a conversation shows who speaks: the camera stands >= 1.9 m from the speaker's head (the
##                       first-person view was ~1.3 m: the head filled the screen), at eye level, with the whole face
##                       and both shoulders in clear sight above the talk panel (until 2026-12-17 it asked for both
##                       heads in frame, and passed a shot of the top of Marta's hat over the bar)
##   F2 gibbet gore      the full-gore leavings lie where the inn-door view (capture 04) sees them: every one in the
##                       frame and in clear sight, so off / low / full read differently from the door
##   F3 paused prompts   the world prompt ("Lift Marta's purse") is hidden while the pause menu is up, and while a
##                       conversation is open
##   F4 arrival view     Tobble's back is not the centre of the first frame: he sits >= 10 degrees off the view axis,
##                       and (M2 recheck 12-11: at 10.5 degrees his back still covered 36% of the frame's middle) no
##                       body within 5 m of the eye covers more than 5% of the frame or 15% of its middle 30% x 30%
##                       (each body's box: its head and hat, and its feet; the camera's own lens). Control `oldspawn`.
##   godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/test_followups.gd   (exit code = fails)

const InnT := preload("res://scenes/inn/inn_evening.gd")
var fails := 0
var checks := 0
var sc: Node


func _initialize() -> void:
	_go.call_deferred()


func ok(c: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	if not c:
		fails += 1
	print("  [%s] %s %s" % ["PASS" if c else "FAIL", what, str(detail)])


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _go() -> void:
	AudioServer.set_bus_mute(0, true)
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	root.add_child(sc)
	await frames(30)
	var b = sc.bubble
	var pc: PlayerController = sc.pc
	var a: RigActor = pc.actor
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state

	# F4: the arrival view (first frame) and Tobble
	var tob: RigActor = b.npcs[b.store.person_by_key(&"tobble")]
	var eye := pc.cam.global_position
	var fwd := -pc.cam.global_basis.z
	var to_t := tob.global_position + Vector3(0, 1.0, 0) - eye
	var ang := rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(to_t.x, to_t.z)))
	ok(absf(ang) >= 10.0, "F4 Tobble sits off the arrival view's axis (the room reads first)", "%.1f deg" % ang)
	var xf: Transform3D = pc.cam.global_transform
	var centre := Rect2(-0.3, -0.3, 0.6, 0.6)
	var near := []
	var bad := []
	for id: int in b.npcs:
		var n: RigActor = b.npcs[id]
		if not n.is_present():
			continue
		var l: Vector3 = xf.affine_inverse() * n.global_position
		if l.z > -0.05 or -l.z > 5.0:
			continue
		var pts: Array = InnT.head_corners(n)
		for d: Vector3 in [Vector3(0.3, 0, 0.3), Vector3(-0.3, 0, 0.3), Vector3(0.3, 0, -0.3), Vector3(-0.3, 0, -0.3)]:
			pts.append(n.global_position + d)
		var r: Rect2 = InnT.screen_box(xf, pts, pc.cam.fov)
		var area := r.get_area() / 4.0
		var cov := r.intersection(centre).get_area() / centre.get_area()
		var line := "%s %.1f m: %.1f%% of the frame, %.0f%% of its middle" % [b.store.first_name(id), -l.z, 100.0 * area, 100.0 * cov]
		near.append(line)
		if area > 0.05 or cov > 0.15:
			bad.append(line)
	ok(bad.is_empty(), "F4 no body near the arrival view fills it (within 5 m: <= 5% of the frame, <= 15% of its middle)", "near %s; too big %s" % [near, bad])

	print("    view %s boom %.2f fov %.1f lens %s hero %s" % [pc.view, pc.tp_distance, pc.cam.fov, xf.origin / 0.0625, a.global_position / 0.0625])
	# F5: from the doorway the bar and the mouth of the hearth are both in the picture, and nothing solid stands before them
	var sees := func(v: Vector3) -> bool:
		var w: Vector3 = sc.vpos(v)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(xf.origin, w, 1, [a.get_rid()]))
		var l: Vector3 = xf.affine_inverse() * w           # a 16:9 picture: the headless window is square
		var half := tan(deg_to_rad(pc.cam.fov * 0.5))
		if l.z > -0.1 or absf(l.x / l.z) > half * 16.0 / 9.0 * 0.97 or absf(l.y / l.z) > half * 0.97:
			return false
		return (hit.is_empty() or (hit.position as Vector3).distance_to(w) < 0.3)
	var bar_seen := 0
	for z in range(470, 506, 6):
		bar_seen += int(sees.call(Vector3(295.0, InnT.SPAWN_V.y + 14.0, z)))
	var hearth_seen := 0
	for z in range(470, 490, 3):
		hearth_seen += int(sees.call(Vector3(133.0, InnT.SPAWN_V.y + 20.0, z)))
	ok(bar_seen >= 3 and hearth_seen >= 3, "F5 the bar and the hearth's mouth are both seen from the doorway", "bar %d/6, hearth %d/7" % [bar_seen, hearth_seen])

	# F6: live flame is seen from the door: the hearth's fire in its firebox (round nine), from the arrival lens and from a head in the doorway
	# (its lower tongues, under the boar on the spit: 4 voxels up, where the basket's was 8)
	var flame_w: Vector3 = sc.vpos(InnT.HEARTH_FIRE_V + Vector3(0.0, 4.0, 0.0))
	var flame_eye: Vector3 = sc.vpos(InnT.DOORWAY_V) + Vector3(0.0, 1.6, 0.0)
	var from_door := space.intersect_ray(PhysicsRayQueryParameters3D.create(flame_eye, flame_w, 1, [a.get_rid()]))
	var from_lens := space.intersect_ray(PhysicsRayQueryParameters3D.create(xf.origin, flame_w, 1, [a.get_rid()]))
	var lens_l: Vector3 = xf.affine_inverse() * flame_w
	var flames := sc.find_children("*", "VoxelFlame", true, false).filter(func(f: Node) -> bool: return (f as Node3D).global_position.distance_to(sc.vpos(InnT.HEARTH_FIRE_V)) < 0.05)
	# Round nine: from the arrival lens Marta and the fire are 98 degrees apart, the whole width of the 15-degree view; the
	# lens holds the hearth's mouth (F5) and the flame is seen by a head in the doorway (the chair moved north for it).
	ok(flames.size() == 1 and (from_door.is_empty() or (from_door.position as Vector3).distance_to(flame_w) < 0.3),
		"F6 the hearth's flame is seen from the doorway", "flames there %d, lens %s, doorway ray %s" % [flames.size(), sees.call(InnT.HEARTH_FIRE_V + Vector3(0.0, 4.0, 0.0)), from_door.get("position", "clear")]
		+ " (lens: in frame at %.2f, %.2f of the half-width; ray %s)" % [lens_l.x / -lens_l.z / (tan(deg_to_rad(pc.cam.fov * 0.5)) * 16.0 / 9.0), lens_l.y / -lens_l.z / tan(deg_to_rad(pc.cam.fov * 0.5)),
			"clear" if from_lens.is_empty() else str(((from_lens.position as Vector3) / 0.0625).round() + Vector3(320, 0, 350))])

	# F2: the gibbet leavings from the inn door (capture 04's camera: at the spawn, looking back down tunnel C)
	var cam := Camera3D.new()
	cam.fov = 75.0
	root.add_child(cam)
	var door_eye: Vector3 = sc.vpos(InnT.SPAWN_V) + Vector3(0, 1.4, 0)
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(0.1, 0.0, 0)), door_eye)    # yaw 0 looks -z
	await frames(2)
	var seen := 0
	var pts: Array = InnT.leavings_points()
	for v: Vector3 in pts:
		var w: Vector3 = sc.vpos(v + Vector3(0, 0.5, 0))
		var q := PhysicsRayQueryParameters3D.create(door_eye, w, 1)
		var clear := space.intersect_ray(q).is_empty()
		if clear and cam.is_position_in_frustum(w):
			seen += 1
		else:
			print("    leaving at voxel %s: clear %s, in frame %s" % [v, clear, cam.is_position_in_frustum(w)])
	var old: Vector3 = sc.vpos(Vector3(InnT.GIBBET.x + 22 * InnT.GIBBET_ARM, InnT.GIBBET.y + 0.6, InnT.GIBBET.z))
	var old_seen := space.intersect_ray(PhysicsRayQueryParameters3D.create(door_eye, old, 1)).is_empty() and cam.is_position_in_frustum(old)
	ok(seen == pts.size(), "F2 every full-gore leaving is in the door view and in clear sight", "%d/%d (the old pool under the cage: %s)" % [seen, pts.size(), "seen" if old_seen else "hidden"])
	sc.set_gibbet_gore("full")
	var full_on: bool = sc.gibbet_remains.get_node("full").visible
	sc.set_gibbet_gore("off")
	var off_shows_door: bool = sc.gibbet_remains.get_node("off").visible and not sc.gibbet_remains.get_node("bones").visible
	sc.set_gibbet_gore(sc.prefs.gore)
	ok(full_on and off_shows_door, "F2 the variants switch: full shows the leavings, off the empty cage and its fallen door")
	cam.queue_free()

	# F3: prompts while paused and in a conversation
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	a.global_position = marta.global_position + Vector3(-2.0, 0.1, -0.2)     # in front of the bar counter
	a.velocity = Vector3.ZERO
	b.teleported(a)
	# Harl's post is this very spot before the bar, and the prompt would be his: he steps aside.
	var harl: RigActor = b.npcs[b.store.person_by_key(&"harl")]
	harl.call(&"place_at_seat", marta.global_position + Vector3(-4.5, 0.0, -2.5), 0.0, &"", true)
	await frames(4)
	var to_m := marta.global_position + Vector3(0, 1.3, 0) - (a.global_position + Vector3(0, 1.55, 0))
	pc.cam_yaw = atan2(-to_m.x, -to_m.z)
	pc.cam_pitch = atan2(to_m.y, Vector2(to_m.x, to_m.z).length())
	await frames(6)
	for i in 4:                                        # the lens, then the prompt that reads it, then the label
		await process_frame
	var prompt: Label = sc.hud.get("_prompt")
	# Harl stands at the bar beside this spot (about 0.4 m away), so the prompt can name him for a few frames
	# before it settles on Marta. Wait for Marta's prompt (up to a second) rather than reading the first frame.
	for _w in 60:
		if prompt.text.contains("Marta"):
			break
		await process_frame
	var before := prompt.text
	var bark: Label3D = BarkLabel.spawn(b, marta.global_position + Vector3(0, 1.7, 0), "Gods' teeth, *hums a little tune*", 8.0, 20, marta.actor_id)
	await process_frame
	var bark_before := bark.visible
	sc.menu.open()
	await process_frame
	var paused_hidden := not prompt.visible or prompt.text == ""
	var bark_paused_hidden := not bark.visible
	sc.menu.close()
	await frames(3)
	await process_frame
	var bark_after := bark.visible
	if is_instance_valid(bark):
		bark.queue_free()
	ok(before.contains("Marta") and paused_hidden and prompt.visible, "F3 the world prompt hides while paused and comes back after", "'%s' %s" % [before, sc.interaction()])
	ok(bark_before and bark_paused_hidden and bark_after, "F3 floating 3D barks hide while paused and come back after", "before %s paused_hidden %s after %s" % [bark_before, bark_paused_hidden, bark_after])

	# F1: the dialogue two-shot
	var fp_dist := pc.cam.global_position.distance_to(marta.global_position + Vector3(0, 1.45, 0))
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	await frames(4)
	await process_frame
	await process_frame
	var dc: Camera3D = sc.dialogue_cam
	var cur := root.get_viewport().get_camera_3d()
	var mh := marta.global_position + Vector3(0, 1.45, 0)
	var d := dc.global_position.distance_to(mh) if dc != null else 0.0
	var q: Dictionary = sc.shot_quality(dc.global_position, Vector3.ZERO, Vector3.ZERO, a, marta) if dc != null else {}
	var level := absf(dc.global_position.y - sc.face_point(marta).y) if dc != null else 99.0
	ok(dc != null and cur == dc and d >= 1.9 and dc.is_position_in_frustum(mh) and q.in_frame and int(q.hidden) == 0 and int(q.shoulders) == 2 and q.front_facing and level < 0.45,
		"F1 a conversation shows the speaker: whole face and shoulders over the panel, at eye level, the camera back from her",
		"%.2f m (first person was %.2f m), %.2f m off eye level, %.0f deg off her face, hidden %s shoulders %s in_frame %s head %s shoulders at %.2f" % [d, fp_dist, level, q.off_face, q.hidden, q.shoulders, q.in_frame, q.head_box, q.shoulders_y])
	var drawn := 0
	for g: Node in a.rig.find_children("*", "GeometryInstance3D", true, false):
		drawn += 1 if (g as GeometryInstance3D).is_visible_in_tree() and ((g as GeometryInstance3D).layers & dc.cull_mask) != 0 else 0
	ok(drawn == 0 and dc.cull_mask & ViewModel.VM_LAYER == 0 and not pc.vm.enabled, "F1 the listener's own figure, weapon and hands are not in the picture", "%d parts drawn" % drawn)
	ok(prompt.text == "", "F3 no world prompt over a conversation", "'%s'" % prompt.text)
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
	await frames(3)
	await process_frame
	sc.panel.visible = false
	await frames(3)
	await process_frame
	var back := 0
	for g2: Node in a.rig.find_children("*", "GeometryInstance3D", true, false):
		back += 1 if (g2 as GeometryInstance3D).layers != 0 else 0
	ok(back > 0, "F1 and the figure is drawn again afterwards", "%d parts" % back)
	ok(root.get_viewport().get_camera_3d() == pc.cam, "F1 the player's own view comes back when the conversation closes", "%s panel %s" % [root.get_viewport().get_camera_3d(), sc.panel.visible])

	# F8: somebody on his way stops for a talk, is sent nowhere during it, and goes on after it
	var way := Vector3.ZERO
	var free_m := 0.0
	for i in 16:                                       # the way with the most room from where he stands
		var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		var feet := harl.global_position + Vector3(0.0, 0.4, 0.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(feet, feet + dir * 6.0, 1))
		var m := 6.0 if hit.is_empty() else feet.distance_to(hit["position"])
		if m > free_m:
			free_m = m
			way = dir
	var start := harl.global_position
	var walked := []
	var goes_on := 0.0
	for planted: bool in [true, false]:
		harl.get_script().planted_walks_on = planted
		harl.global_position = start
		harl.call(&"_stand_off_bench")
		harl.set(&"walk_to", start + way * (free_m - 0.5))
		harl.set(&"walk_then", &"stand")
		a.global_position = start - way * 1.6 + Vector3.UP * 0.1
		a.velocity = Vector3.ZERO
		b.teleported(a)
		harl.set(&"talk_to", a)
		harl.set(&"mode", &"walk")
		await frames(45)
		b.refresh_schedule(false)
		await frames(15)
		walked.append(snappedf(harl.global_position.distance_to(start), 0.01))
		if not planted:
			var stood := harl.global_position
			harl.set(&"talk_to", null)
			await frames(60)
			goes_on = harl.global_position.distance_to(stood)
	harl.get_script().planted_walks_on = false
	ok(float(walked[1]) < 0.3 and goes_on > 0.4, "F8 spoken to on his way he stops, and goes on when the talk is over", "%s then %.2f m of %.1f free, mode %s" % [walked, goes_on, free_m, harl.get(&"mode")])
	ok(float(walked[0]) > 0.75, "F8 planted: without it he walks out of the picture", str(walked))

	# F9: blows or a fire end a talk in the room, and she says so; planted: the window stands open over nobody
	var ends := []
	for row: Array in [[&"fire", false], [&"flee", false], [&"flee", true]]:
		ResidentTalk.planted_mute = row[1]
		marta.call(&"place_at_seat", marta.get(&"seat_pos"), marta.get(&"seat_yaw"), marta.get(&"seat_action"), true)
		a.global_position = marta.global_position + Vector3(-2.0, 0.1, -0.2)
		a.velocity = Vector3.ZERO
		b.teleported(a)
		BarkLabel._by_speaker.erase(marta.actor_id)
		await frames(6)
		sc.call(&"talk_to", marta.actor_id)
		await frames(6)
		await process_frame
		var opened: bool = sc.panel.visible and sc.get(&"talk_npc") == marta.actor_id
		if row[0] == &"fire":
			marta.set(&"fire_intent", {"kind": &"fetch", "target": marta.global_position + Vector3(0.0, 0.0, 6.0)})
			marta.set(&"mode", &"fire")
		else:
			marta.call(&"provoked", a)
		await process_frame
		await process_frame
		var label: Variant = BarkLabel._by_speaker.get(marta.actor_id, null)
		ends.append([opened, sc.panel.visible, (label as Label3D).text if is_instance_valid(label) else "", marta.get(&"talk_to") == null])
		marta.set(&"fire_intent", {})
		sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
		await frames(4)
		sc.panel.close()
		marta.set(&"foe", null)
		marta.set(&"mode", &"stand")
		await frames(4)
	ResidentTalk.planted_mute = false
	var words: Dictionary = TalkMenu.doc()["called_away"]
	ok(ends[0][0] and not ends[0][1] and ends[0][2] in words["fire"] and ends[0][3] and ends[1][0] and not ends[1][1] and ends[1][2] in words["fight"], "F9 a fire or blows end the talk in the Flagon, and she says so", str(ends))
	ok(ends[2][0] and ends[2][1] and not ends[2][2] in words["fight"], "F9 planted: without the rule the window stays open", str(ends[2]))
	print("FOLLOW-UPS %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)
