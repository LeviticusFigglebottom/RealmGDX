extends SceneTree
## Windowed captures of the M2 inn to captures/m2/ (run with --fixed-fps 30, windowed). Args after --: shot names.
##   godot --fixed-fps 30 --resolution 1600x900 --path game --script res://scenes/inn/tests/capture.gd
##   (add --rendering-driver d3d12 when Vulkan cannot get a window surface: VkResult -13)
const OUT := "res://../captures/m2/"
const InnT := preload("res://scenes/inn/inn_evening.gd")
var sc: Node
var b
var pc: PlayerController
var a: RigActor
var _balcony_thrower: RigActor = null
var _before_isl := {}
var _before_stubs := {}
var _checks_failed := 0


func _initialize() -> void:
	_go.call_deferred()


func V(x: float, y: float, z: float) -> Vector3:
	return sc.vpos(Vector3(x, y, z))


func _go() -> void:
	var want := OS.get_cmdline_user_args()
	AudioServer.set_bus_mute(0, true)
	sc = load("res://scenes/inn/inn_evening.tscn").instantiate()
	root.add_child(sc)
	for i in 45:
		await process_frame
	b = sc.bubble
	pc = sc.pc
	a = pc.actor
	b.fire.water_thrown.connect(func(id: int, _at: Vector3, _cells: int) -> void:
		var n: RigActor = b.npcs.get(id)
		if n != null and n.global_position.y >= b.deck_y - 0.5:
			_balcony_thrower = n)
	var order := ["01_arrival_fp", "02_overview", "03_bar", "04_gibbet_from_door", "05_third_person", "06_dialogue",
		"07_pause_menu", "08_soak_shock", "09_door_burning", "12_firefighting", "10_door_open", "11_gibbet_close",
		"13_gibbet_gore_full", "14_gibbet_gore_off"]
	if "seats" in want:
		await shot_seats()
	if "tells" in want:
		order = ["00_tells"]
	for n in order:
		if want.is_empty() or n in want or n.substr(3) in want:
			await call("shot_" + n.substr(3))
	print("CAPTURE CHECKS: %s (%d failed)" % ["PASS" if _checks_failed == 0 else "FAIL", _checks_failed])
	quit(_checks_failed)


func frames(n: int) -> void:
	for i in n:
		await process_frame


func put(at: Vector3, yaw: float) -> void:
	a.global_position = at
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	pc.cam_yaw = yaw
	pc.cam_pitch = 0.0


## Turns the player's camera toward a world point (PlayerController: the camera looks along -z turned by cam_yaw,
## so yaw 0 looks -z and PI looks +z, into the inn from the spawn).
func look_at_point(p: Vector3) -> void:
	var eye := a.global_position + Vector3(0, 1.55, 0)
	var to := p - eye
	pc.cam_yaw = atan2(-to.x, -to.z)
	pc.cam_pitch = atan2(to.y, Vector2(to.x, to.z).length())


## Every regular who sits, from his side and from three quarters before him, at his seat's height: one sheet, seats.png.
func shot_seats() -> void:
	sc.hud.visible = false
	pc.set_view(&"tp")
	var cam := Camera3D.new()
	cam.fov = 45
	cam.near = 0.03
	root.add_child(cam)
	cam.make_current()
	var cells: Array[Image] = []
	for id: int in b.npcs:
		var n: RigActor = b.npcs[id]
		if not n.is_present() or n.sitting == &"":
			continue
		for turn: float in [-1.45, 1.45, 0.7]:
			var mid := n.global_position + Vector3(0, 0.65, 0)
			var way := Vector3(sin(n.rotation.y + turn), 0.22, cos(n.rotation.y + turn))
			await physics_frame
			var q := PhysicsRayQueryParameters3D.create(mid + way * 0.7, mid + way * 2.5, 1)
			var wall: Dictionary = n.get_world_3d().direct_space_state.intersect_ray(q)
			cam.global_position = mid + way * (2.3 if wall.is_empty() else maxf(0.8, mid.distance_to(wall.position) / way.length() - 0.2))
			cam.look_at(mid)
			for k in 20:
				await process_frame
			var im := root.get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var side := im.get_height()
			im = im.get_region(Rect2i((im.get_width() - side) / 2, 0, side, side))
			im.resize(480, 480, Image.INTERPOLATE_LANCZOS)
			cells.append(im)
	var all := Image.create(480 * 3, 480 * maxi(1, ceili(cells.size() / 3.0)), false, Image.FORMAT_RGB8)
	for i in cells.size():
		all.blit_rect(cells[i], Rect2i(0, 0, 480, 480), Vector2i(i % 3, i / 3) * 480)
	all.save_png(ProjectSettings.globalize_path(OUT) + "seats.png")
	cam.queue_free()
	pc.cam.make_current()


## Regulars doing what the log says of them (SaidGestures.TELLS), each at two moments, 1.9 m away: one sheet, tells.png.
func shot_tells() -> void:
	sc.hud.visible = false
	pc.set_view(&"tp")
	var cam := Camera3D.new()
	cam.fov = 50
	cam.near = 0.03
	root.add_child(cam)
	cam.make_current()
	var lines: Array = []
	b.caption.connect(func(t: String, k: String) -> void: lines.append([t, k]))
	var cues := ["whittle", "sip", "dice_rattle", "nibble", "count_coins", "preen", "flinch", "grip_hilt"]
	var cells: Array[Image] = []
	for id: int in b.npcs:
		var n: RigActor = b.npcs[id]
		if not n.is_present() or cues.is_empty():
			continue
		var cue: String = cues.pop_front()
		lines.clear()
		n.rig.stop_talking()
		b.barks.tell.emit(id, cue)
		var does: Array = lines.filter(func(l: Array) -> bool: return l[1] == "tell")
		print("tell %s %s, at %s: %s  %s" % [b.store.first_name(id), cue, n.anim.action, SaidGestures.at_table(SaidGestures.TELLS[cue], n), does])
		for wait: float in [0.9, 1.6]:
			var eye: Vector3 = n.rig.eye_global()
			var out := Vector3(sin(n.rotation.y - 0.5), 0.1, cos(n.rotation.y - 0.5))
			cam.global_position = eye + out * 1.9
			cam.look_at(eye - Vector3(0, 0.3, 0))
			var until := Time.get_ticks_msec() + int(wait * 1000.0)      # a gesture runs by the clock on the wall, not by --fixed-fps
			while Time.get_ticks_msec() < until:
				await process_frame
			print("    %s, right hand %s, left %s" % [n.rig.said_now(), n.rig.held(&"weapon_r"), n.rig.held(&"weapon_l")])
			var im := root.get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var side := im.get_height()
			im = im.get_region(Rect2i((im.get_width() - side) / 2, 0, side, side))
			im.resize(480, 480, Image.INTERPOLATE_LANCZOS)
			cells.append(im)
	if not cells.is_empty():
		var all := Image.create(480 * 4, 480 * ceili(cells.size() / 4.0), false, Image.FORMAT_RGB8)
		for i in cells.size():
			all.blit_rect(cells[i], Rect2i(0, 0, 480, 480), Vector2i(i % 4, i / 4) * 480)
		all.save_png(ProjectSettings.globalize_path(OUT) + "tells.png")
	cam.queue_free()
	pc.cam.make_current()


func save(n: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	var p := ProjectSettings.globalize_path(OUT) + n + ".png"
	img.save_png(p)
	print("shot ", n, " -> ", p)


## A free camera (HUD hidden, the player's body shown) from -> to, voxel or world coordinates.
func free_shot(n: String, from: Vector3, to: Vector3, wait := 12) -> void:
	sc.hud.visible = false
	pc.set_view(&"tp")
	var cam := Camera3D.new()
	cam.fov = 70
	cam.near = 0.03
	root.add_child(cam)
	cam.global_position = from
	cam.look_at(to)
	cam.make_current()
	await frames(wait)
	save(n)
	cam.queue_free()
	pc.cam.make_current()
	pc.set_view(&"fp")
	sc.hud.visible = true


func shot_arrival_fp() -> void:
	await frames(10)
	save("01_arrival_fp")


func shot_overview() -> void:
	await free_shot("02_overview", V(132, 112, 398), V(300, 54, 520))


func shot_bar() -> void:
	# from the floor in front of the bar, over Harl's shoulder line, at Marta behind it
	await free_shot("03_bar", V(292, 82, 424), V(318, 70, 452))


## Playtest step 1: at the spawn, turn around (180 degrees): the gibbet hangs in the hall down tunnel C.
func shot_gibbet_from_door() -> void:
	put(sc.vpos(InnT.SPAWN_V) + Vector3(0, 0.05, 0), 0.0)        # yaw 0 looks -z: back down tunnel C
	pc.cam_pitch = 0.1
	await frames(20)
	save("04_gibbet_from_door")


func shot_third_person() -> void:
	put(V(240, 48.5, 452), 0.0)
	pc.cam_yaw = PI * 0.75
	pc.set_view(&"tp")
	await frames(25)
	save("05_third_person")
	pc.set_view(&"fp")


func shot_dialogue() -> void:
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	var to := marta.global_position
	put(to + Vector3(-2.0, 0.1, -0.2), 0.0)     # in front of the bar counter (-1.3 stood in it)
	await frames(4)
	look_at_point(marta.global_position + Vector3(0, 1.3, 0))
	await frames(10)
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "open"})
	await frames(20)
	save("06_dialogue")
	sc.send(&"dialogue_choice", {"npc": marta.actor_id, "choice": "farewell"})
	await frames(5)
	sc.panel.visible = false


func shot_pause_menu() -> void:
	var marta: RigActor = b.npcs[b.store.person_by_key(&"marta")]
	put(marta.global_position + Vector3(-1.8, 0.1, -1.0), 0.0)
	b.teleported(a)
	await frames(4)
	look_at_point(marta.global_position + Vector3(0, 1.3, 0))
	await frames(8)
	sc.menu.open()
	await frames(8)
	var vis_barks := 0
	for l in BarkLabel._active:
		if is_instance_valid(l) and (l as Label3D).visible:
			vis_barks += 1
	var prompt: Label = sc.hud.get("_prompt")
	var cross: Control = sc.hud.get("_cross")
	var help: Control = sc.hud.get("_help")
	if vis_barks > 0:
		_checks_failed += 1
		push_error("capture 07_pause_menu: %d floating 3D barks still visible behind pause menu" % vis_barks)
	if prompt.visible or prompt.text != "" or cross.visible or help.visible:
		_checks_failed += 1
		push_error("capture 07_pause_menu: world prompt/reticle/help leaked behind pause menu (prompt=%s '%s' cross=%s help=%s)" % [
			prompt.visible, prompt.text, cross.visible, help.visible])
	print("pause_menu: visible 3D barks = %d, prompt.vis = %s, cross.vis = %s, help.vis = %s" % [
		vis_barks, prompt.visible, cross.visible, help.visible])
	save("07_pause_menu")
	sc.menu.close()


func shot_soak_shock() -> void:
	var t: RigActor = b.npcs[b.store.person_by_key(&"tobble")]
	put(t.global_position + Vector3(0.5, 0.2, -2.6), 0.0)      # the gate run's line of fire (G2), a little aside
	sc.hud._help.visible = false
	await frames(4)
	look_at_point(t.global_position + Vector3(0, 0.9, 0))
	await frames(10)
	for k in 2:
		sc.send(&"cast", {"spell": "water_jet", "target": t.actor_id})
		await frames(45)
	b.magic.will_of(a.actor_id).cur = 74.0
	sc.send(&"cast", {"spell": "lightning", "target": t.actor_id})
	var hp0: float = t.vitals.hp
	var k := 0
	while k < 40 and t.vitals.hp >= hp0 - 4.0:     # the strike's arc and the first of the shock
		await frames(1)
		k += 1
	await frames(3)
	save("08_soak_shock")
	await frames(30)
	# Calm the room after the soak-shock brawl before the burning-door chapter (in playtest step 6 ends before step 7).
	for id: int in b.npcs:
		var n = b.npcs[id]
		if n.is_present() and not n.dead:
			n.foe = null
			n._provoke_in = -1.0
			n._provoke_by = null
			n.place_at_seat(n.seat_pos, n.seat_yaw, n.seat_action, n.standing_post)


func _fire_in(from: Vector3i, to: Vector3i) -> int:
	var n := 0
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1, 2):
			for z in range(from.z, to.z + 1):
				var m: int = b.region.sim.get_cell(Vector3i(x, y, z))
				if m != 0 and b.region.sim.get_material_name(m) == "fire":
					n += 1
	return n


func _lowest_door_wood(o: Dictionary) -> Vector3:
	var mx := int((o.from.x + o.to.x) / 2)
	for y in range(o.from.y, o.to.y + 1):
		for dx in [0, -3, 3, -6, 6, -9, 9]:
			for z in range(o.from.z, o.to.z + 1):
				var c := Vector3i(mx + dx, y, z)
				var m: int = b.region.sim.get_cell(c)
				if m != 0 and b.region.sim.get_material_name(m) == "wood":
					return b.region.cell_to_world(Vector3(c) + Vector3(0.5, 0.5, -0.5))
	return Vector3.INF


func _record_door_baseline() -> void:
	if not _before_isl.is_empty() or not _before_stubs.is_empty():
		return
	var o: Dictionary = b.watch.openings[&"strongroom_door"]
	_before_isl = b.region.unsupported_islands(o.from - Vector3i(24, 2, 12), o.to + Vector3i(24, 30, 12), 4096, true).list
	for c: Vector3i in b.region.hanging_stubs(o.from - Vector3i(30, 2, 16), o.to + Vector3i(30, 40, 16)):
		_before_stubs[c] = true


func shot_door_burning() -> void:
	_record_door_baseline()
	var lo: Vector3i = sc.strong_door.cells_lo
	var hi: Vector3i = sc.strong_door.cells_hi
	var mx := (lo.x + hi.x) * 0.5
	put(V(mx, DungeonInn.DECK_Y + 0.5, lo.z - 14), PI)
	await frames(10)
	for yoff: int in [2, 6, 12]:
		b.magic.will_of(a.actor_id).cur = 74.0
		sc.send(&"cast", {"spell": "kindle", "point": V(mx + (yoff % 5) - 2, lo.y + yoff, lo.z)})
		await frames(20)
	put(V(mx - 30, DungeonInn.DECK_Y + 0.5, lo.z - 20), PI)
	await frames(30 * 14)
	await free_shot("09_door_burning", V(mx - 22, DungeonInn.DECK_Y + 30, lo.z - 34), V(mx, DungeonInn.DECK_Y + 16, lo.z), 4)


## The regulars' bucket line at the burning strongroom door (owner decision 8): capture right as a firefighter
## throws water from the balcony (so living firefighters, water splash, and the burning doorway are all in frame).
func shot_firefighting() -> void:
	var lo: Vector3i = sc.strong_door.cells_lo
	var hi: Vector3i = sc.strong_door.cells_hi
	var mx := (lo.x + hi.x) * 0.5
	# Step downstairs so the player's body does not photobomb the balcony bucket-line shot.
	put(V(200.5, DungeonBuilder.FY + 0.5, 420.0), PI)
	var k := 0
	var prev_throws: int = b.fire.throws
	while k < 30 * 75:
		if _balcony_thrower != null and _balcony_thrower.global_position.y >= b.deck_y - 0.5 and b.fire.throws > prev_throws:
			break
		if _balcony_thrower != null and _balcony_thrower.global_position.y >= b.deck_y - 0.5 and k >= 30 * 5:
			break
		await frames(1)
		k += 1
	var on_balcony: Array = []
	for id: int in b.npcs:
		var n: RigActor = b.npcs[id]
		if n.is_present() and n.global_position.y >= b.deck_y - 0.5:
			on_balcony.append(n)
	var subject: RigActor = _balcony_thrower if (_balcony_thrower != null and _balcony_thrower.global_position.y >= b.deck_y - 0.5) else (on_balcony[0] if not on_balcony.is_empty() else null)
	print("firefighting: throws %d after %.1f s; balcony NPCs %s; subject %s; intents %s" % [
		b.fire.throws, k / 30.0,
		on_balcony.map(func(n: RigActor) -> String: return "%s@%s" % [b.store.first_name(n.actor_id), n.global_position.snapped(Vector3.ONE * 0.1)]),
		b.store.first_name(subject.actor_id) if subject != null else "NONE",
		b.fire.intents.values().map(func(i): return String(i.kind))])
	var door_mid := V(mx, DungeonInn.DECK_Y + 14, lo.z)
	var at: Vector3 = subject.global_position if subject != null else V(mx, DungeonInn.DECK_Y, lo.z - 26)
	var cam_from := V(mx - 64, DungeonInn.DECK_Y + 32, lo.z - 54)
	var cam_to := at.lerp(door_mid, 0.35) + Vector3(0, 0.7, 0)
	sc.hud.visible = false
	pc.set_view(&"tp")
	var cam := Camera3D.new()
	cam.fov = 70
	cam.near = 0.03
	root.add_child(cam)
	cam.global_position = cam_from
	cam.look_at(cam_to)
	cam.make_current()
	await frames(2)
	var in_frustum := subject != null and cam.is_position_in_frustum(subject.global_position + Vector3(0, 1.0, 0))
	if b.fire.throws < 1 or subject == null or not in_frustum:
		_checks_failed += 1
		push_error("capture 12_firefighting: throws=%d subject=%s in_frustum=%s" % [b.fire.throws, subject != null, in_frustum])
	save("12_firefighting")
	cam.queue_free()
	pc.cam.make_current()
	pc.set_view(&"fp")
	sc.hud.visible = true


func shot_door_open() -> void:
	_record_door_baseline()
	var lo: Vector3i = sc.strong_door.cells_lo
	var hi: Vector3i = sc.strong_door.cells_hi
	var mx := (lo.x + hi.x) * 0.5
	var o: Dictionary = b.watch.openings[&"strongroom_door"]
	var k := 0
	var stand := V(mx, DungeonInn.DECK_Y + 0.5, lo.z - 14)
	var back := V(mx - 50, DungeonInn.DECK_Y + 0.5, lo.z - 20)
	while not o.open and k < 30 * 120:
		if k % (30 * 4) == 0 and _fire_in(o.from - Vector3i(2, 2, 2), o.to + Vector3i(2, 2, 2)) == 0:
			var pt := _lowest_door_wood(o)
			if pt != Vector3.INF:
				put(stand, PI)
				await frames(2)
				b.magic.will_of(a.actor_id).cur = 74.0
				sc.send(&"cast", {"spell": "kindle", "point": pt})
				await frames(25)
				put(back, PI)
				k += 27
				continue
		await frames(15)
		k += 15
	print("door open: ", o.open, " after ", k / 30.0, " s more")
	# Wait for doorway & upper-frame flames to die down (M2_PLAYTEST step 7) and debris settle queue to finish.
	var m := Vector3i(12, 4, 6)
	var m_hi := Vector3i(12, 16, 6)
	var k2 := 0
	while _fire_in(o.from - m, o.to + m_hi) > 0 and k2 < 30 * 120:
		await frames(15)
		k2 += 15
	await frames(30 * 5)
	var isl_then: Dictionary = b.region.unsupported_islands(o.from - Vector3i(24, 2, 12), o.to + Vector3i(24, 30, 12), 4096, true).list
	var stubs_then := {}
	for c: Vector3i in b.region.hanging_stubs(o.from - Vector3i(30, 2, 16), o.to + Vector3i(30, 40, 16)):
		stubs_then[c] = true
	await frames(30 * 10)
	var isl_now: Dictionary = b.region.unsupported_islands(o.from - Vector3i(24, 2, 12), o.to + Vector3i(24, 30, 12), 4096, true).list
	var new_isl := 0
	for c: Vector3i in isl_then:
		if not _before_isl.has(c) and isl_now.has(c):
			new_isl += 1
	var new_stubs := 0
	for c: Vector3i in b.region.hanging_stubs(o.from - Vector3i(30, 2, 16), o.to + Vector3i(30, 40, 16)):
		if not _before_stubs.has(c) and stubs_then.has(c) and not _by_fire(c):
			new_stubs += 1
	var fire_left := _fire_in(o.from - Vector3i(6, 4, 3), o.to + Vector3i(6, 4, 3))
	print("door settled: flames_out_s=%.1f fire_left=%d new_floating=%d new_stubs=%d" % [k2 / 30.0, fire_left, new_isl, new_stubs])
	if not o.open or fire_left > 0 or new_isl > 0 or new_stubs > 0:
		_checks_failed += 1
		push_error("capture 10_door_open: open=%s fire_left=%d new_floating=%d new_stubs=%d" % [o.open, fire_left, new_isl, new_stubs])
	await free_shot("10_door_open", V(mx - 6, DungeonInn.DECK_Y + 26, lo.z - 30), V(mx, DungeonInn.DECK_Y + 14, hi.z + 20), 6)


func _by_fire(c: Vector3i) -> bool:
	for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var m: int = b.region.sim.get_cell(c + d)
		if m != 0 and b.region.sim.get_material_name(m) == "fire":
			return true
	return false


func shot_gibbet_close() -> void:
	var cg: Vector3 = InnT.gibbet_cage()
	sc.set_gibbet_gore("low")
	await free_shot("11_gibbet_close", V(cg.x + 10, 80, 300), V(cg.x, cg.y, cg.z))


func shot_gibbet_gore_full() -> void:
	var cg: Vector3 = InnT.gibbet_cage()
	sc.set_gibbet_gore("full")
	await free_shot("13_gibbet_gore_full", V(cg.x + 10, 80, 300), V(cg.x, cg.y - 14, cg.z))


func shot_gibbet_gore_off() -> void:
	var cg: Vector3 = InnT.gibbet_cage()
	sc.set_gibbet_gore("off")
	await free_shot("14_gibbet_gore_off", V(cg.x + 10, 80, 300), V(cg.x, cg.y - 14, cg.z))
	sc.set_gibbet_gore(sc.prefs.gore)
