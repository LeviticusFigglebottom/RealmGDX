extends SceneTree
## The light in his hand, in pictures: in a level of each kind he stands where it is darkest, with nothing, with a torch and
## with a lantern, through the player's own lens in third and first person (region on, seed 1, High; sound off).
##   godot --path game --script res://world/light/tools/light_film.gd -- out=<dir> kinds=catacomb,mine [seed=7000]

const SLOT := 1

var _args := {}
var _out := ""
var _lv: LivingValley


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	_out = String(_args.get("out", "user://light"))
	DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(float(_args.get("watchdog", "280"))).timeout.connect(func() -> void:
		print("light_film: watchdog")
		OS.kill(OS.get_process_id()))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.enable_autosave = false
	var tmp := OS.get_user_data_dir().path_join("light_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	root.add_child(_lv)
	current_scene = _lv
	await _frames(10)
	var t0 := Time.get_ticks_msec()
	while _lv.world.is_held(_lv.player_actor) and Time.get_ticks_msec() - t0 < 200000:
		await process_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	var vw := _lv.world
	vw.ensure_dungeon(0)
	vw.ensure_dungeon(SLOT, vw.roster_spec(SLOT))
	for e: Dictionary in vw.region.design.entrances:
		if int(e.slot) == SLOT:
			SettlementEntrances.of(_lv).enter(e)
	await _frames(10)
	for k: String in String(_args.get("kinds", "mine")).split(","):
		await _kind(k)
	print("light_film: done")
	OS.kill(OS.get_process_id())


func _kind(kind: String) -> void:
	var sd := _lv.world.site_dungeons
	var sid := String(sd.site_for_slot(SLOT).get("site_id", ""))
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = int(_args.get("seed", "7000")), kind = kind, tier = 1, size = "hold"})
	rec["size"] = "hold"
	var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
	(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = plan
	(SiteDungeonSave.of(_lv.session).shared as Dictionary).erase(sid)
	sd.unmount(SLOT)
	if sd.mount(SLOT, _lv.world.get(&"_dungeon_root") as Node3D, ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), 0) == null:
		print("LIGHT %s not mounted" % kind)
		return
	_lv.call(&"apply_site_mood")
	var st := sd.state(SLOT)
	(st.bestiary as DungeonBestiary).hold_still = true
	var L := _lv.world.light_here
	var at := Vector3.INF
	var room := {}
	var least := 9.0
	for c: Vector3i in SiteDungeonWalk.lint(st.built, plan, 0, {keep_reach = true}).get("reach", {}):       # where it is darkest
		if posmod(c.x, 8) != 0 or posmod(c.z, 8) != 0:
			continue
		var w := sd._stand_world(SLOT, c)
		var k := L.light_at(w + Vector3(0.0, 1.2, 0.0))
		var r := sd.room_at(SLOT, w + Vector3(0.0, 0.1, 0.0))
		if k < least and r != "":
			least = k
			at = w
			room = (st.built.rooms as Dictionary)[r]
	var a := _lv.player_actor
	var look := sd.cell_world(SLOT, (Vector3(room.lo as Vector3i) + Vector3(room.hi as Vector3i)) * 0.5)
	look.y = at.y
	at += (look - at).limit_length(3.2)         # room behind him, or the lens is his own eye in both pictures
	_lv.world.teleport_player(a, at + Vector3(0.0, 0.05, 0.0))
	_turn(look)
	var g := _lv.valley_gear.gear
	for what: String in ["none", "torch", "lantern"]:
		g.unequip("off_hand")
		if what != "none":
			var it := GearMaker.make(g.ledger.data, what, {"seed": 5, "salt": 7, "person": 1}, {})
			g.equip(int(g.ledger.add_item(_lv.local_slot, it).get("item_id", 0)), "off_hand")
		for view: String in ["third", "first"]:
			_lv.player_ctrl.set_view(&"fp" if view == "first" else &"tp")
			_turn(look)
			await _frames(45)
			var img := root.get_texture().get_image()
			img.save_jpg(_out.path_join("%s_%s_%s.jpg" % [kind, what, view]), 0.9)
			print("LIGHT %s %s %s: %.2f where he stands" % [kind, what, view, L.light_at(a.global_position + Vector3(0.0, 1.2, 0.0))])


func _turn(to: Vector3) -> void:
	var a := _lv.player_actor
	var d := to - a.global_position
	if Vector2(d.x, d.z).length() < 0.2:
		return
	a.face_yaw = atan2(d.x, d.z)
	a.rotation.y = a.face_yaw
	_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
