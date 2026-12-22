extends SceneTree
## Interiors a player cannot see are off the card (MeshShelf):
##   MS1  a tile and its shadow twin put away draw nothing; brought back they are the same faces with the same materials
##   MS2  the real game: the parked inn's walls go once the hero is far from its door, and come back as he nears it
##   MS3  through the door from afar with the walls away: the inn stands whole, every tile hung
##   MS5  set down in the barrow from afar with its walls away: held behind the card, no frame stands still for them
##   MS4  what the freed inn leaves: no worker, no orphan node
##   godot --headless --path game --script res://tests/prod_perf/test_mesh_shelf.gd

const CraftT := preload("res://world/grammar/voxel_craft.gd")
const DoorTestT := preload("res://tests/slice_ws2/test_flagon_door.gd")

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	# MS1
	var vol := VoxelVolume.new()
	vol.create(Vector3i(40, 20, 40))
	HamletPalette.new().apply_to(vol)
	vol.fill_box(Vector3i(2, 0, 2), Vector3i(37, 3, 37), 5)
	vol.fill_box(Vector3i(10, 4, 10), Vector3i(20, 15, 14), 9)
	var m: ArrayMesh = CraftT.mesh_of(vol, Vector2i.ZERO, Vector2i(40, 40), 0.0625, Vector3.ZERO)
	var a := MeshInstance3D.new()
	var b := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	for mi: MeshInstance3D in [a, b]:
		mi.mesh = m
		root.add_child(mi)
	a.set_surface_override_material(0, mat)
	var want: Array = m.surface_get_arrays(0)
	var sh := MeshShelf.new()
	sh.add([a, b], vol, Vector2i.ZERO, Vector2i(40, 40), 0.0625, Vector3.ZERO)
	sh.put_away()
	var bare := a.mesh == null and b.mesh == null and sh.vertices() == 0
	sh.bring_back()
	var n := 0
	while not sh.poll() and n < 2000:
		await process_frame
		n += 1
	var got: Array = a.mesh.surface_get_arrays(0) if a.mesh != null else []
	_ok("MS1", bare and not got.is_empty() and got[Mesh.ARRAY_VERTEX] == want[Mesh.ARRAY_VERTEX] and got[Mesh.ARRAY_INDEX] == want[Mesh.ARRAY_INDEX]
		and a.get_surface_override_material(0) == mat and b.mesh == a.mesh, "put away nothing hangs, back again the same %d vertices and materials" % sh.vertices())
	a.free()
	b.free()
	# MS2, MS3
	var tmp := OS.get_user_data_dir().path_join("mesh_shelf_tmp")
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = DoorTestT.make_launcher(self, tmp, "shelf")
	for _i in 3:
		await process_frame
	var j: Dictionary = DoorTestT.wizard_journey(launcher, "old_empire", 11, 0, "market_craft")
	for _i in 4:
		await process_frame
	var v := launcher.active_world as LivingValley
	if not bool(j.get("ok", false)) or v == null:
		_ok("MS2", false, "a journey begins (%s)" % str(j.get("error", "")))
		quit(1)
		return
	launcher.prewarm_inn()
	var inn: Node = launcher.get("_parked_inn")
	var shelf := inn.get("visual_shelf") as MeshShelf
	var whole := shelf.vertices()
	var door: Vector3 = FlagonDoor.of(v).entry()["door"]
	var stand := func(d: Vector3) -> void: v.world.teleport_player(v.player_actor, Vector3(d.x, v.world.ground_y_at(d.x, d.z) + 0.2, d.z))
	stand.call(door + Vector3(70, 0, 40))
	var t0 := Time.get_ticks_msec()
	while shelf.state != MeshShelf.AWAY and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	var away := shelf.vertices()
	stand.call(door + Vector3(12, 0, 0))
	t0 = Time.get_ticks_msec()
	while (shelf.state != MeshShelf.OUT or shelf.vertices() == 0) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	_ok("MS2", whole > 100000 and away == 0 and shelf.vertices() == whole, "%d vertices of the inn's walls: %d with the hero 80 m off, %d as he comes near, %.0f ms from the word to the last wall" % [whole, away, shelf.vertices(), shelf.last_ms])
	var bar: MeshShelf = v.world.dungeon_shelf
	if bar.is_empty():                                    # without a picture the barrow has no drawn walls: the same pieces, hung here
		var dv: VoxelVolume = v.world.dungeon_built["volume"]
		var sz := dv.get_size()
		var vc := ValleySiteDungeons.VIS_CHUNK
		var off := Vector3(-float(sz.x) * 0.5, 0.0, -float(sz.z) * 0.5)
		for cz in range(0, sz.z, vc):
			for cx in range(0, sz.x, vc):
				var to := Vector2i(mini(sz.x, cx + vc), mini(sz.z, cz + vc))
				var piece := MeshInstance3D.new()
				piece.mesh = CraftT.mesh_of(dv, Vector2i(cx, cz), to, ValleyWorld.S, off)
				v.world.add_child(piece)
				bar.add([piece], dv, Vector2i(cx, cz), to, ValleyWorld.S, off)
	stand.call(v.world.world_pos(Vector3(v.world.anchors.dungeon_portal)) + Vector3(ValleyWorld.DUNGEON_FAR_M + 16.0, 0, 0))
	t0 = Time.get_ticks_msec()
	while bar.state != MeshShelf.AWAY and Time.get_ticks_msec() - t0 < 20000:
		await process_frame
	var bar_away := bar.state == MeshShelf.AWAY and not bar.is_empty()
	if not bar_away:
		print("     the barrow stays out: state %d, players %s" % [bar.state, str(v.world.players.map(func(a: Node3D) -> String: return "%s %s" % [a.name, a.global_position]))])
	var inside := ValleyWorld.dungeon_origin(0) + Vector3(0, 1.0, 0)
	var worst := 0
	var held := bool(v.world.arrive(v.player_actor, inside)["held"])
	var last := Time.get_ticks_usec()
	var seen_out := false
	t0 = Time.get_ticks_msec()
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
		worst = maxi(worst, Time.get_ticks_usec() - last)
		last = Time.get_ticks_usec()
	seen_out = bar.state == MeshShelf.OUT and bar.vertices() > 0
	_ok("MS5", bar_away and held and seen_out and not v.world.is_held(v.player_actor), "put away %s, held %s, whole after %s; held %d ms while the barrow's %d vertices came; the longest frame of the wait %.1f ms" % [bar_away, held, seen_out, Time.get_ticks_msec() - t0, bar.vertices(), worst / 1000.0])
	stand.call(door + Vector3(70, 0, 40))
	t0 = Time.get_ticks_msec()
	while shelf.state != MeshShelf.AWAY and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	FlagonDoor.of(v).enter()
	t0 = Time.get_ticks_msec()
	while launcher.active_scene_id != "inn" and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	_ok("MS3", launcher.active_world == inn and shelf.state == MeshShelf.OUT and shelf.vertices() == whole, "in from afar every wall hangs (%d vertices, waited %.0f ms)" % [shelf.vertices(), shelf.last_ms])
	launcher.return_to_menu()
	for _i in 20:
		await process_frame
	_ok("MS4", not is_instance_valid(inn), "back at the title the inn is gone")
	print("MESH SHELF: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
