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
	var order := ["01_arrival_fp", "02_overview", "03_bar", "04_gibbet_from_door", "05_third_person", "06_dialogue",
		"07_pause_menu", "08_soak_shock", "09_door_burning", "10_door_open", "12_firefighting", "11_gibbet_close",
		"13_gibbet_gore_full", "14_gibbet_gore_off"]
	for n in order:
		if want.is_empty() or n in want or n.substr(3) in want:
			await call("shot_" + n.substr(3))
	quit()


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
	sc.menu.open()
	await frames(8)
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
	await frames(90)


func shot_door_burning() -> void:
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


func shot_door_open() -> void:
	var lo: Vector3i = sc.strong_door.cells_lo
	var hi: Vector3i = sc.strong_door.cells_hi
	var mx := (lo.x + hi.x) * 0.5
	var k := 0
	while not b.watch.openings[&"strongroom_door"].open and k < 30 * 90:
		await frames(30)
		k += 30
	print("door open: ", b.watch.openings[&"strongroom_door"].open, " after ", k / 30.0, " s more")
	await frames(30 * 6)
	await free_shot("10_door_open", V(mx - 6, DungeonInn.DECK_Y + 26, lo.z - 30), V(mx, DungeonInn.DECK_Y + 14, hi.z + 20), 6)


## The regulars' bucket line at the burning strongroom door (owner decision 8): wait for the first throws.
func shot_firefighting() -> void:
	var k := 0
	while b.fire.throws < 2 and k < 30 * 60:
		await frames(15)
		k += 15
	print("firefighting: throws ", b.fire.throws, " after ", k / 30.0, " s; intents ", b.fire.intents.values().map(func(i): return String(i.kind)))
	var thrower := 0
	for r: Dictionary in b.fire.throw_log:
		thrower = int(r.actor)
	var lo: Vector3i = sc.strong_door.cells_lo
	var hi: Vector3i = sc.strong_door.cells_hi
	var mx := (lo.x + hi.x) * 0.5
	var at: Vector3 = (b.npcs[thrower] as RigActor).global_position if b.npcs.has(thrower) else V(mx, DungeonInn.DECK_Y, lo.z - 30)
	await free_shot("12_firefighting", V(mx - 70, DungeonInn.DECK_Y + 40, lo.z - 60), at + Vector3(0, 0.8, 0), 4)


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
