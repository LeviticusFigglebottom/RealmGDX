extends SceneTree
## The puzzles under ground worked by the hero's own keys in the living valley (region on, seed 1, High), sound off.
##   godot --path game --script res://world/dungeons/tools/puzzle_film.gd -- out=<dir> play=house_that_counts:tones [fps=8] [fp]
##       he walks from thing to thing by his own legs and presses the key, first one wrong thing, then the way through
##   ... -- out=<dir> look=tones,plates,...|all : two pictures of each model, from the room and before a thing, its words on screen
## Frames <out>/<name>_<n>.jpg; prints PUZZLE lines.

const SLOT := 1
const HAND := ["borrowed_supper", "drowned_choir", "house_that_counts", "last_shift", "tower_downward", "widows_light"]
const MODELS := ["pools", "flip_ring", "balance", "beam", "rings", "tones", "lineage", "seal", "lock", "plates", "levers", "pipes", "push"]

var _args := {}
var _out := ""
var _lv: LivingValley
var _n := 0
var _name := ""
var _next := 0.0
var _clock := 0.0
var _filming := false


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	_out = String(_args.get("out", "user://puzzles"))
	DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(float(_args.get("watchdog", "285"))).timeout.connect(func() -> void:
		print("PUZZLE watchdog")
		OS.kill(OS.get_process_id()))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await _frame()


func _frame() -> void:
	var t := Time.get_ticks_usec()
	await process_frame
	_clock += minf((Time.get_ticks_usec() - t) / 1.0e6, 0.1)
	if _filming and _clock >= _next:
		_next = _clock + 1.0 / float(_args.get("fps", "8"))
		_shot("%s_%03d" % [_name, _n])
		_n += 1


func _shot(n: String) -> void:
	root.get_texture().get_image().save_jpg(_out.path_join(n + ".jpg"), 0.88)
	if n.begins_with("look_"):                   # where the lens stands: in the room's air, or in its rock
		var sd := _lv.world.site_dungeons
		var cam := root.get_camera_3d()
		var st := sd.puzzle_stage(SLOT)
		if cam != null and st != null:
			var c := Vector3i(sd.world_cell(SLOT, cam.global_position))
			var vol: VoxelVolume = st.built.volume
			print("PUZZLE lens %s: voxel %s of %s, in rock %s, %.1f m from him, room '%s'" % [n, str(c), str(vol.get_size()), vol.get_voxel(c.x, c.y, c.z) != 0,
				cam.global_position.distance_to(_lv.player_actor.global_position + Vector3(0, 1.4, 0)), sd.room_at(SLOT, cam.global_position)])


func _run() -> void:
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.enable_autosave = false
	var tmp := OS.get_user_data_dir().path_join("puzzle_film")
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
	_lv.player_actor.vitals.max_hp = 1.0e5
	_lv.player_actor.vitals.hp = 1.0e5
	if _args.has("play"):
		var pm := String(_args.play).split(":")
		await _play(pm[0], pm[1])
	if _args.has("look"):
		for m: String in (MODELS if String(_args.look) == "all" else Array(String(_args.look).split(","))):
			await _look(m)
	print("PUZZLE done")
	OS.kill(OS.get_process_id())


func _of(plan: Dictionary, model: String) -> Dictionary:
	for pz: Dictionary in (SiteLive.site(plan).puzzles as Dictionary).get("puzzles", []):
		if String(pz.model) == model:
			return pz
	return {}


func _find(model: String) -> Dictionary:
	for id: String in HAND:
		var p := SitePresetProof.plan_for(id)
		if not _of(p, model).is_empty():
			return p
	for s in 200:
		var kinds := DelveBotRun.kinds()
		var p2 := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "pf", seed = 7000 + s, kind = String(kinds[posmod(s, kinds.size())]), tier = 1}), DungeonRoster.resolve_knobs({}))
		if not _of(p2, model).is_empty():
			return p2
	return {}


func _enter(plan_in: Dictionary, model: String) -> SitePuzzleStage:
	var sd := _lv.world.site_dungeons
	var sid := String(sd.site_for_slot(SLOT).get("site_id", ""))
	var plan := plan_in.duplicate(true)
	plan["site_id"] = sid
	(plan.occupants as Dictionary)["packs"] = []
	(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = plan
	(SiteDungeonSave.of(_lv.session).shared as Dictionary).erase(sid)
	sd.unmount(SLOT)
	sd._drain(SLOT)                             # a level built ahead for the place before this one is not this one's
	if sd.mount(SLOT, _lv.world.get(&"_dungeon_root") as Node3D, ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), int(_of(plan, model).level)) == null:
		print("PUZZLE %s not mounted" % model)
		return null
	_lv.call(&"apply_site_mood")
	return sd.puzzle_stage(SLOT)


func _turn(to: Vector3) -> void:
	var a := _lv.player_actor
	var d := to - a.global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	a.face_yaw = atan2(d.x, d.z)
	a.rotation.y = a.face_yaw
	_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))


func _before(st: SitePuzzleStage, pid: String, id: String, m: float) -> Vector3:
	for p: Dictionary in (st._by_id[pid] as Dictionary).pieces:
		if String(p.id) == id:
			var out := Vector3((p.out as Vector2i).x, 0.0, (p.out as Vector2i).y)
			return st.thing_at(pid, id) + (out if out != Vector3.ZERO else Vector3(0.7, 0.0, 0.7)) * m
	return Vector3.INF


## By his own legs to `to`, then his face to `look`.
func _go(to: Vector3, look: Vector3) -> void:
	var a := _lv.player_actor
	var t := _clock
	Input.action_press(&"move_forward")
	while Vector2(a.global_position.x - to.x, a.global_position.z - to.z).length() > 0.25 and _clock - t < 7.0:
		_turn(to)
		await _frame()
	Input.action_release(&"move_forward")
	_turn(look)
	await _frames(8)
	_turn(look)


func _press() -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = &"interact"
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(3)


func _play(id: String, model: String) -> void:
	var plan := SitePresetProof.plan_for(id)
	var st := _enter(plan, model)
	if st == null:
		return
	var pz := _of(plan, model)
	var pid := String(pz.id)
	_lv.world.teleport_player(_lv.player_actor, _before(st, pid, "sign", 2.6) + Vector3(0.0, 0.06, 0.0))
	_turn(st.thing_at(pid, "sign"))
	if _args.has("fp"):
		_lv.player_ctrl.call(&"set_view", &"fp")
	st.happened.connect(func(what: String, which: String) -> void: print("PUZZLE %.1f s: %s %s" % [_clock, what, which]))
	await _frames(30)
	_name = "%s_%s%s" % [id, model, "_fp" if _args.has("fp") else ""]
	_filming = true
	_clock = 0.0
	await _work(st, pid, "sign")
	for i in 20:
		await _frame()
	var way := SitePuzzleHands.way_from(pz, SitePuzzleHands.fresh(pz))
	if model == "tones":
		var want := int((pz.params.melody as Array)[0])
		for i in (pz.params.pitch as Array).size():
			if int((pz.params.pitch as Array)[i]) != want:
				await _work(st, pid, "bell%d" % i)
				break
	for step: Array in way:
		await _work(st, pid, String(step[0]))
	var t := _clock
	while _clock - t < 2.5:
		await _frame()
	_filming = false
	print("PUZZLE %s solved %s, %d frames, %.0f s" % [_name, str(st.state_of(pid).solved), _n, _clock])


func _work(st: SitePuzzleStage, pid: String, id: String) -> void:
	var at := st.thing_at(pid, id)
	await _go(_before(st, pid, id, 0.95), at)
	var u := _lv.world.site_dungeons.nearest_use(SLOT, _lv.player_actor.global_position)
	print("PUZZLE %.1f s: before %s the key says \"%s\" (%s)" % [_clock, id, _lv.world.site_dungeons.use_prompt(SLOT, u), str(u.get("id", ""))])
	await _press()
	var t := _clock
	while _clock - t < 0.7:
		await _frame()


func _look(model: String) -> void:
	var plan := _find(model)
	if plan.is_empty():
		print("PUZZLE no place has %s" % model)
		return
	var st := _enter(plan, model)
	if st == null:
		return
	var pz := _of(plan, model)
	var pid := String(pz.id)
	var things := SitePuzzleHands.pieces(pz)
	var a := _lv.player_actor
	var mid := Vector3.ZERO
	for p: Dictionary in things:
		mid += st.thing_at(pid, String(p.id)) / float(things.size())
	# a place in the room to see them all from: the farthest floor from their middle
	var sd := _lv.world.site_dungeons
	var reach: Dictionary = SiteDungeonWalk.lint(st.built, plan, int(pz.level), {keep_reach = true}).get("reach", {})
	var far := Vector3.INF
	var most := 0.0
	for c: Vector3i in reach:
		var w := sd.cell_world(SLOT, Vector3(c) + Vector3(0.5, 0.3, 0.5))
		if sd.room_at(SLOT, w + Vector3(0, 0.1, 0)) == String(pz.room) and w.distance_to(mid) > most and w.distance_to(mid) < 6.0:
			most = w.distance_to(mid)
			far = w
	_lv.world.teleport_player(a, far + Vector3(0.0, 0.05, 0.0))
	_turn(mid)
	await _frames(50)
	_turn(mid)
	await _frames(20)
	_shot("look_%s_room" % model)
	if model == "levers":                        # all of them in one picture, from his own eyes
		var row: Array = ((st._by_id[pid] as Dictionary).pieces as Array).filter(func(p: Dictionary) -> bool: return String(p.kind) == "lever")
		mid = Vector3.ZERO
		for p: Dictionary in row:
			mid += st.thing_at(pid, String(p.id)) / float(row.size())
		var from := far
		var best := INF
		for c: Vector3i in reach:                 # the place from which he sees each of them most nearly from the front
			var w := sd.cell_world(SLOT, Vector3(c) + Vector3(0.5, 0.3, 0.5))
			if (c.x & 3) != 0 or (c.z & 3) != 0 or w.distance_to(mid) > 5.5 or w.distance_to(mid) < 3.0 or sd.room_at(SLOT, w + Vector3(0, 0.1, 0)) != String(pz.room):
				continue
			var worst := 0.0
			for p: Dictionary in row:
				var to := w - st.thing_at(pid, String(p.id))
				worst = maxf(worst, absf(Vector2(to.x, to.z).angle_to(Vector2(p.out as Vector2i))))
			if worst < best:
				best = worst
				from = w
		_lv.world.teleport_player(a, from + Vector3(0.0, 0.05, 0.0))
		_lv.player_ctrl.call(&"set_view", &"fp")
		_turn(mid)
		await _frames(50)
		_shot("look_%s_row" % model)
		_lv.player_ctrl.call(&"set_view", &"tp")
	var id := String((things[mini(1, things.size() - 1)] as Dictionary).id)
	_lv.world.teleport_player(a, _before(st, pid, id, 1.1) + Vector3(0.0, 0.05, 0.0))
	_turn(st.thing_at(pid, id))
	await _frames(40)
	if model != "plates":
		await _press()
	else:
		st.tread(st.thing_at(pid, "plate%d" % int((pz.start as Array)[0])), _lv.local_slot)
	await _frames(25)
	_shot("look_%s_near" % model)
	for l: Array in (_lv.world.dungeon_view.blocks.values() if _lv.world.dungeon_view != null else []):
		for b: Dictionary in l:
			if float(b.gone) > 0.0:
				print("PUZZLE gone %.2f: %s" % [float(b.gone), str(b.box)])
	print("PUZZLE look %s: %s, room %s, prompt \"%s\"" % [model, String(plan.get("preset", plan.get("kind", ""))), String(pz.room), sd.use_prompt(SLOT, sd.nearest_use(SLOT, a.global_position))])
