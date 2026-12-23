extends SceneTree
## The moment of a kind, filmed from the hero's own eyes in the living valley (region on, seed 1, High), with sound off:
## he is put inside the door of its room, walks in by his own legs toward it, and the stage does the rest.
##   godot --path game --script res://world/dungeons/tools/moment_film.gd -- out=<dir> kinds=mine,barrow [seed=7000] [size=hold]
##       [secs=12] [fps=10] [side (a lens of our own from the side as well)]
## Frames <out>/<kind>_<n>.jpg, prints MOMENT <kind> <what> at <s> and the longest frame round each happening.

const SLOT := 1

var _args := {}
var _out := ""
var _lv: LivingValley
var _cam: Camera3D
var _said: Array = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	_out = String(_args.get("out", "user://moments"))
	DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(float(_args.get("watchdog", "280"))).timeout.connect(func() -> void:
		print("moment_film: watchdog")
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
	var tmp := OS.get_user_data_dir().path_join("moment_film")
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
	print("moment_film: done")
	OS.kill(OS.get_process_id())


func _kind(kind: String) -> void:
	var sd := _lv.world.site_dungeons
	var sid := String(sd.site_for_slot(SLOT).get("site_id", ""))
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = int(_args.get("seed", "7000")), kind = kind, tier = 1, size = String(_args.get("size", "hold"))})
	rec["size"] = String(_args.get("size", "hold"))
	var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
	(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = plan
	var save := SiteDungeonSave.of(_lv.session)
	(save.shared as Dictionary).erase(sid)
	var lv := int((plan.mission.moment as Dictionary).level)
	sd.unmount(SLOT)
	if sd.mount(SLOT, _lv.world.get(&"_dungeon_root") as Node3D, ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), lv) == null:
		print("MOMENT %s not mounted" % kind)
		return
	var st := sd.state(SLOT)
	var stage: SiteStage = st.get("stage", null)
	if stage == null:
		print("MOMENT %s has no stage at this seed" % kind)
		return
	_lv.call(&"apply_site_mood")
	var rm: Dictionary = (st.built.rooms as Dictionary)[String(stage.m.room)]
	var a := _lv.player_actor
	var mid := sd.cell_world(SLOT, (Vector3(rm.lo as Vector3i) + Vector3(rm.hi as Vector3i)) * 0.5)
	var reach: Dictionary = SiteDungeonWalk.lint(st.built, plan, lv, {keep_reach = true}).get("reach", {})
	var from: Vector3 = sd.cell_world(SLOT, Vector3((rm.exits as Array)[0] as Vector3i))
	from = stage._way_at(0) if String(stage.m.stage) == "collapse" else from
	var at := Vector3.INF
	for c: Vector3i in reach:                          # just inside the door
		var w := sd._stand_world(SLOT, c)
		if sd.room_at(SLOT, w + Vector3(0, 0.1, 0)) == String(stage.m.room) and absf(w.distance_to(from) - 0.8) < absf(at.distance_to(from) - 0.8):
			at = w
	_lv.world.teleport_player(a, at + Vector3(0, 0.05, 0))
	var look := mid
	look.y = at.y
	_turn(look)
	a.vitals.max_hp = 1.0e5
	a.vitals.hp = 1.0e5
	_said = []
	var clock := [0.0]
	stage.happened.connect(func(what: String) -> void:
		_said.append([what, snappedf(clock[0], 0.01)])
		print("MOMENT %s %s at %.2f s" % [kind, what, clock[0]]))
	await _frames(20)
	if _args.has("side"):
		_cam = Camera3D.new()
		_cam.fov = 68.0
		root.add_child(_cam)
	var secs := float(_args.get("secs", "12"))
	var every := 1.0 / float(_args.get("fps", "10"))
	var n := 0
	var next := 0.0
	var worst := 0.0
	var last := Time.get_ticks_usec()
	while float(clock[0]) < secs:
		var w_hit := _said.size()
		var into := a.global_position.distance_to(Vector3(look.x, a.global_position.y, look.z)) > (2.2 if String(stage.m.stage) == "collapse" else 5.0) and stage.phase == "wait"
		if into:
			Input.action_press(&"move_forward")
		else:
			Input.action_release(&"move_forward")
		if String(stage.m.stage) == "collapse" and stage.phase != "wait":
			_turn(stage._way_at(stage.way))              # he looks round
		await process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1.0e6
		last = now
		clock[0] = float(clock[0]) + minf(dt, 0.1)
		if _said.size() > w_hit:
			print("MOMENT %s frame of %s: %.0f ms" % [kind, _said[_said.size() - 1][0], dt * 1000.0])
		worst = maxf(worst, dt)
		if float(clock[0]) >= next:
			next += every
			var img := root.get_texture().get_image()
			img.save_jpg(_out.path_join("%s_%03d.jpg" % [kind, n]), 0.88)
			n += 1
			last = Time.get_ticks_usec()
	Input.action_release(&"move_forward")
	print("MOMENT %s filmed: %d frames, %s, longest frame %.0f ms, sounds %s" % [kind, n, str(_said), worst * 1000.0, str(stage.sounds_made.map(func(s: Array) -> String: return "%s:%s" % [s[0], s[1]]))])


func _turn(to: Vector3) -> void:
	var a := _lv.player_actor
	var d := to - a.global_position
	if Vector2(d.x, d.z).length() < 0.2:
		return
	a.face_yaw = atan2(d.x, d.z)
	a.rotation.y = a.face_yaw
	_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
