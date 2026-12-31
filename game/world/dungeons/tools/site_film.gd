extends SceneTree
## A dungeon laid out by hand, seen and played in the living valley (region on, seed 1, High), sound off.
##   godot --path game --script res://world/dungeons/tools/site_film.gd -- out=<dir> id=last_procession rooms [fp]
##       one frame of each room from the door he comes in by (<out>/room_<nn>_<name>.jpg), with the frame time there
##       only=a,b: these rooms and no others, each from the door and from the far corner (_b)
##   ... -- out=<dir> id=made_bearers_fire_1 lord
##       how he comes and what breaks: the hero walks up his hall, a frame every 0.4 s until he fights; then his last phase, the bowls lit
##       one after another, and what follows (lord_<nn>.jpg, the clock and the event's state in the FILM lines)
##       dark: instead of the last phase, what a frame costs before, in and after his dark, with nobody but the game at work (also --headless)
##       blows=3: instead of the last phase, how he stands, goes round him and strikes, as far as his third blow (blow_<nnn>.jpg)
##   ... -- out=<dir> id=last_procession play [god]
##       he walks it from mouth to way out by keys alone: move_forward, interact, the attack key; a frame every two seconds,
##       the riddles by their friezes, foes met on the way fought with the attack key. Prints FILM lines: when he came into each
##       room, what he pressed and what it said, his health, who noticed him and from how far.

const SLOT := 1
const Film := preload("res://world/dungeons/tools/puzzle_film.gd")

var _args := {}
var _out := ""
var _lv: LivingValley
var _sd: ValleySiteDungeons
var _plan: Dictionary
var _clock := 0.0
var _shots := 0
var _next := 0.0
var _filming := false
var _was := ""
var _noticed := {}
var _names := {}
var _down := false
var _slow := 0
var _falls := 0
var _drunk := 0
var _sneaks := false
var _past := false                      # he runs past them to what he wants


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	_out = String(_args.get("out", "user://site_film"))
	DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(float(_args.get("watchdog", "840")), true, false, true).timeout.connect(func() -> void:
		_dear()
		print("FILM watchdog")
		OS.kill(OS.get_process_id()))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await _frame()


func _frame() -> void:
	var t := Time.get_ticks_usec()
	await process_frame
	if _sneaks and not Input.is_action_pressed(&"crouch"):          # (whoever opens a card or leaves a level lets go of every key)
		Input.action_press(&"crouch")
	_clock += minf((Time.get_ticks_usec() - t) / 1.0e6, 0.1)
	if Time.get_ticks_usec() - t > 400000 and _slow < 12:
		_slow += 1
		print("FILM %6.1f s: SLOW frame %d ms (process %d ms, physics %d ms, draw calls %d, orphans %d, objects %d)" % [_clock, (Time.get_ticks_usec() - t) / 1000,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
	if _filming:
		_watch()
		if _clock >= _next:
			_next = _clock + float(_args.get("every", "2.0"))
			_shot("play_%04d" % _shots)
			_shots += 1


func _shot(n: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_jpg(_out.path_join(n + ".jpg"), 0.88)


func _run() -> void:
	root.size = Vector2i(1600, 900)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.enable_autosave = false
	var tmp := OS.get_user_data_dir().path_join("site_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	root.add_child(_lv)
	current_scene = _lv
	await _frames(10)
	var t0 := Time.get_ticks_msec()
	while _lv.world.is_held(_lv.player_actor) and Time.get_ticks_msec() - t0 < 200000:
		await process_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", String(_args.get("quality", "High")), _lv, root)
	var vw := _lv.world
	vw.ensure_dungeon(0)
	vw.ensure_dungeon(SLOT, vw.roster_spec(SLOT))
	_sd = vw.site_dungeons
	var sid := String(_sd.site_for_slot(SLOT).get("site_id", ""))
	_plan = SitePresetProof.plan_for(String(_args.get("id", "last_procession"))).duplicate(true)
	_plan["site_id"] = sid
	(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = _plan
	ValleySiteDungeons.on_trial = {sid: _plan}
	(SiteDungeonSave.of(_lv.session).shared as Dictionary).erase(sid)
	_sd.unmount(SLOT)
	_sd._drain(SLOT)
	for e: Dictionary in vw.region.design.entrances:
		if int(e.slot) == SLOT:
			SettlementEntrances.of(_lv).enter(e)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 400000:
		await _frames(1)
		if _sd.state(SLOT).has("built") and _sd.room_at(SLOT, _lv.player_actor.global_position) != "":
			break
	print("FILM he is in \"%s\" at %s" % [_sd.room_at(SLOT, _lv.player_actor.global_position), str(_lv.player_actor.global_position)])
	_names = SitePreset.names(_plan)
	if _args.has("fp"):
		_lv.player_ctrl.call(&"set_view", &"fp")
	if _args.has("rooms"):
		await _rooms()
	if _args.has("lord"):
		await _his_coming()
	if _args.has("riddle"):
		await _riddle(String(_args.riddle))
	if _args.has("play"):
		await _play()
	if _args.has("saves"):
		await _saves()
		quit(0 if _bad == 0 else 1)
		return
	print("FILM done")
	OS.kill(OS.get_process_id())


func _level(lv: int) -> void:
	_sd.unmount(SLOT)
	_sd._drain(SLOT)
	var n := _sd.mount(SLOT, _lv.world.get(&"_dungeon_root") as Node3D, ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), lv)
	if n == null:
		print("FILM level %d not mounted" % lv)
	_lv.call(&"apply_site_mood")


func _turn(to: Vector3) -> void:
	var a := _lv.player_actor
	var d := to - a.global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	a.face_yaw = atan2(d.x, d.z)
	a.rotation.y = a.face_yaw
	_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))


## Each room from the door he comes in by, the way he goes.
func _rooms() -> void:
	var a := _lv.player_actor
	a.vitals.max_hp = 1.0e6
	a.vitals.hp = 1.0e6
	var k := 0
	for lv in (_plan.levels as Array).size():
		for _try in 5:                         # (the world puts a level away when nobody stands in it)
			_level(lv)
			var b0: Dictionary = _sd.state(SLOT).get("built", {})
			if not b0.is_empty():
				_lv.world.teleport_player(a, _sd.cell_world(SLOT, Vector3(((b0.rooms as Dictionary)[String(_plan.levels[lv].entry)] as Dictionary).centre as Vector3i) + Vector3(0.5, 0.4, 0.5)))
			await _frames(20)
			if _sd.state(SLOT).has("built"):
				break
			print("FILM level %d was put away again" % lv)
		var best: DungeonBestiary = _sd.state(SLOT).get("bestiary")
		if best != null:
			best.set_physics_process(false)
			best.set_process(false)
		await _frames(30)
		var L: Dictionary = _plan.levels[lv]
		var reach: Dictionary = SiteDungeonWalk.lint(_sd.state(SLOT).built, _plan, lv, {keep_reach = true}).get("reach", {})
		var off := _sd.state(SLOT).built.get("origin", Vector3i.ZERO) as Vector3i
		var ids: Array = (L.rooms as Dictionary).keys()
		for id: String in ids:
			var r: Dictionary = L.rooms[id]
			k += 1
			if _args.has("only") and not String(_args.only).split(",").has(String(r.get("name", id))):
				continue
			var door := Vector3((r.lo as Vector3i).x + 10, r.floor_y, ((r.lo as Vector3i).z + (r.hi as Vector3i).z) * 0.5)
			var from := _way_in(L, id)
			for e: Dictionary in L.edges:
				if from != "" and (String(e.a) == from and String(e.b) == id or String(e.b) == from and String(e.a) == id):
					door = Vector3((e.path as Array)[-1 if String(e.b) == id else 0] as Vector3i)
					break
			var mid := (Vector3(r.lo as Vector3i) + Vector3(r.hi as Vector3i)) * 0.5
			mid.y = door.y
			var want := door + (mid - door).normalized() * 14.0
			var at := Vector3.INF
			var least := 60.0
			for c: Vector3i in reach:
				var d := (Vector3(c) - want).length()
				if d < least:
					least = d
					at = Vector3(c)
			if not at.is_finite():
				print("FILM no stand in ", r.get("name", id))
				continue
			_lv.world.teleport_player(a, _sd.cell_world(SLOT, at + Vector3(0.5, 0.4, 0.5)))
			_turn(_sd.cell_world(SLOT, mid))
			await _frames(45)
			_turn(_sd.cell_world(SLOT, mid))
			await _frames(15)
			var t := Time.get_ticks_usec()
			await _frames(40)
			var ms := (Time.get_ticks_usec() - t) / 40000.0
			_count(k)
			print("FILM room %02d %s: %.1f ms a frame, lights %d, tris %d, draws %d" % [k, String(r.get("name", id)), ms, (_sd.state(SLOT).lights as Array).size(),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
			_shot("room_%02d_%s" % [k, String(r.get("name", id))])
			if _args.has("only"):                              # and once across it, from the corner he has not seen it from
				var lo := Vector3(r.lo as Vector3i)
				var hi := Vector3(r.hi as Vector3i)
				var far := Vector3(lerpf(hi.x, lo.x, 0.12) if at.x < mid.x else lerpf(lo.x, hi.x, 0.12), door.y, lerpf(hi.z, lo.z, 0.12) if at.z < mid.z else lerpf(lo.z, hi.z, 0.12))
				var two := Vector3.INF
				least = 60.0
				for c: Vector3i in reach:
					var d := (Vector3(c) - far).length()
					if d < least:
						least = d
						two = Vector3(c)
				if two.is_finite():
					_lv.world.teleport_player(a, _sd.cell_world(SLOT, two + Vector3(0.5, 0.4, 0.5)))
					_turn(_sd.cell_world(SLOT, mid))
					await _frames(45)
					_turn(_sd.cell_world(SLOT, mid))
					await _frames(15)
					_shot("room_%02d_%s_b" % [k, String(r.get("name", id))])
		if not _args.has("only"):
			await _road(lv, best)


func _his_coming() -> void:
	var a := _lv.player_actor
	a.vitals.max_hp = 1.0e6
	a.vitals.hp = 1.0e6
	var id := String((_plan.occupants.packs as Array).filter(func(p: Dictionary) -> bool: return String(p.role) == "boss")[0].room)
	var lv := 0
	while not ((_plan.levels[lv] as Dictionary).rooms as Dictionary).has(id):
		lv += 1
	_level(lv)
	await _frames(20)
	var r: Dictionary = _plan.levels[lv].rooms[id]
	var mid := (Vector3(r.lo as Vector3i) + Vector3(r.hi as Vector3i)) * 0.5
	mid.y = float(r.floor_y)
	var b := _sd.state(SLOT).get("boss") as DbBossLive
	if b == null:
		print("FILM no lord on level %d" % lv)
		return
	var ship: Dictionary = LordBowls.of(_plan).get("ship", {})
	var bed := _sd.cell_world(SLOT, Vector3(float(ship.bed[0]), mid.y, float(ship.bed[1]))) if not ship.is_empty() else _sd.cell_world(SLOT, mid)
	var way := Vector3(float(ship.way[0]), 0.0, float(ship.way[1])) if not ship.is_empty() else Vector3.BACK
	var side := way.cross(Vector3.UP)
	# up the hall, and where he can be seen to rise
	for q: Array in [[14.0, 0.0, 3], [10.5, 1.2, 1]]:
		_lv.world.teleport_player(a, bed + way * float(q[0]) + side * float(q[1]) + Vector3(0, 0.1, 0))
		_turn(bed)
		for i in int(q[2]) * 20:
			await _frame()
	var n := 0
	var began := _clock
	while _clock - began < 11.0 and n < 28:
		_shot("lord_%02d" % n)
		var rec := b.boss_rec()
		print("FILM lord %02d %.1f s: %s, at %s, engaged %s, hold %.1f" % [n, _clock - began, String(b.event.arriving) if b.event != null else "no event", str(rec.get("cell")), str(b.engaged), float(rec.get("hold_t", 0.0))])
		n += 1
		var till := _clock + 0.4
		while _clock < till:
			await _frame()
	if _args.has("blows"):
		await _his_blows(b, int(_args.blows))
		return
	if _args.has("dark"):
		await _dark_cost(b)
		return
	# his last phase, seen from the side
	_lv.world.teleport_player(a, bed + way * 9.0 + side * 6.5 + Vector3(0, 0.1, 0))
	_turn(bed + way * 3.0)
	var ai := b.boss_rec().ai as MonsterAI
	for share: float in [0.6, 0.3]:
		ai.hp = ai.max_hp * share
		b._phases(b.fight.on_hp(share), SLOT * 0)
		await _frames(40)
		_shot("lord_%02d" % n)
		n += 1
	for i2 in 4:
		b.use("bowl:%d" % i2, 0)
		await _frames(10)
	began = _clock
	while _clock - began < 6.0:
		_turn(bed + way * 3.0)
		_shot("lord_%02d" % n)
		print("FILM lord %02d %.1f s: mast %s, dark %s" % [n, _clock - began, str(b.event.get("mast")) if b.event != null else "-", str(b.fight.dark)])
		n += 1
		var till2 := _clock + 0.5
		while _clock < till2:
			await _frame()
	_lv.world.teleport_player(a, bed + way * 16.0 + Vector3(0, 0.1, 0))
	_turn(bed)
	await _frames(30)
	_shot("lord_%02d" % n)


## What a frame costs before and in his dark, by nobody but the game: the hero stands, then struggles on by himself (no bot thinks here).
func _dark_cost(b: DbBossLive) -> void:
	var ai := b.boss_rec().ai as MonsterAI
	for part: Array in [["light", 1.0], ["called", 0.6], ["dark", 0.3], ["dark_blows", 0.3], ["dark_ended", 0.3]]:
		ai.hp = ai.max_hp * float(part[1])
		b._phases(b.fight.on_hp(float(part[1])), 0)
		await _frames(30)
		var proc: Array[float] = []
		var phys := 0.0
		var whole: Array[float] = []
		var began := _clock
		while _clock - began < 8.0:
			_turn(b.best.cell_to_world(b.boss_rec().cell as Vector3))
			if String(part[0]) == "dark_blows" and proc.size() % 40 == 0:       # a blade that slides off him
				b.best._damage_occupant(b.boss_rec(), 5.0, "cut", 0, Vector3.FORWARD, 0, "melee")
			if String(part[0]) == "dark_ended" and proc.is_empty():
				for i in 4:
					b.use("bowl:%d" % i, 0)
			var t := Time.get_ticks_usec()
			await _frame()
			whole.append((Time.get_ticks_usec() - t) / 1000.0)
			proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
			phys = maxf(phys, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		whole.sort()
		proc.sort()
		print("FILM DARK %s: dark %s, %d frames, middle %.1f ms, 99th %.1f, worst %.1f; script middle %.1f, worst %.1f; physics worst %.1f; foes awake %d" % [String(part[0]), str(b.fight.dark), whole.size(),
			whole[whole.size() / 2], whole[int(whole.size() * 0.99)], whole[-1], proc[proc.size() / 2], proc[-1], phys, b.best.occupants.filter(func(o: Dictionary) -> bool: return bool(o.alive) and bool(o.awake)).size()])
		_shot("dark_%s" % String(part[0]))


## How he stands, goes round him and strikes, through `want` blows: a frame every 0.12 s, the hero on his feet before him.
func _his_blows(b: DbBossLive, want: int) -> void:
	var a := _lv.player_actor
	var rec := b.boss_rec()
	var till := _clock + 20.0
	while _clock < till and b.event != null and b.event.arriving != "":
		await _frame()
	var n := 0
	var had := 0
	var up := false
	var since := -1.0
	till = _clock + 45.0
	while _clock < till and n < 220:
		var at := b.best.cell_to_world(rec.cell as Vector3)
		_turn(at)
		var now_up := float(rec.hold_t) > 0.0
		if up and not now_up:
			had += 1
			if had >= want:
				since = _clock
		up = now_up
		if since > 0.0 and _clock > since + 2.0:
			break
		_shot("blow_%03d" % n)
		print("FILM blow %03d %.2f s: %.2f m off, hold %.2f, blow %d, clip %s, yaw %.2f" % [n, _clock, at.distance_to(a.global_position), float(rec.hold_t), had, str((rec.play as CreatureCrowd.Play).clip if rec.get("play") != null else -1), float(rec.yaw)])
		n += 1
		var next := _clock + 0.12
		while _clock < next:
			await _frame()


## What helps him on his way, on level `lv`: the ladder and its grate, the fire, and what hangs over the far bank from where its rope ends.
func _road(lv: int, best: DungeonBestiary) -> void:
	var built: Dictionary = _sd.state(SLOT).built
	var see: Array = []                    # [name, from (world), at (world)]
	for lk: Dictionary in SiteLateWays.of(_plan):
		if (built.link_points as Dictionary).has(String(lk.id)):
			var at := _sd._stand_world(SLOT, (built.link_points as Dictionary)[String(lk.id)] as Vector3i)
			var want := at + Vector3(0, 1.0, 0)
			for l: Dictionary in built.get("ladders", []):       # its rungs, not the spot he stands on
				if String(l.link) == String(lk.id):
					want = _sd._stand_world(SLOT, Vector3i((l.top if bool(l.down) else l.foot) as Vector3) + (built.get("origin", Vector3i.ZERO) as Vector3i))
					want.y += 0.0 if bool(l.down) else 1.6
			see.append(["ladder", _aside(best, at, 3.5, want), want])
	var posts := SitePostsLive.here(_sd.state(SLOT))
	for id: String in posts.points if posts != null else {}:
		var at2 := posts._at(id)
		if String(posts.points[id].kind) == "load":
			var bale := posts._hung_at(posts.points[id].load) + Vector3(0, 2.0, 0)
			see.append(["hung", _aside(best, at2, 1.6, bale), bale])
			see.append(["rope", _aside(best, at2, 3.0), at2 + Vector3(0, 1.0, 0)])
		elif String(posts.points[id].kind) == "rest":
			see.append(["fire", _aside(best, at2, 3.2), at2 + Vector3(0, 0.4, 0)])
	for s: Array in see:
		await _still("road_%d_%s" % [lv, String(s[0])], s[1], s[2])
	if lv == 0 or SiteLateWays.of(_plan).is_empty():
		return
	var save := ValleySiteDungeons.save_of(_lv.world.get(&"session"))         # the last level: the riddle solved, the grate down, and once more
	var after := String((SiteLateWays.of(_plan)[0] as Dictionary).get("after", ""))
	save.solve_puzzle(String(_sd.state(SLOT).site_id), after)
	await _frames(90)
	for s2: Array in see:
		if String(s2[0]) == "ladder":
			await _still("road_%d_ladder_open" % lv, s2[1], s2[2])


## A picture by an eye of its own at a man's height at `from`, looking at `at`; the hero stands behind it, out of the way.
func _still(n: String, from: Vector3, at: Vector3) -> void:
	_lv.world.teleport_player(_lv.player_actor, from + Vector3(0, 0.1, 0))
	_turn(at)
	await _frames(30)
	var own := root.get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = own.fov
	cam.near = own.near
	cam.far = own.far
	cam.environment = own.environment
	cam.attributes = own.attributes
	cam.cull_mask = own.cull_mask
	_lv.add_child(cam)
	cam.global_position = from + Vector3(0, 1.7, 0)
	cam.look_at(at)
	_lv.player_actor.visible = false
	cam.make_current()
	await _frames(8)
	cam.make_current()
	await _frame()
	_shot(n)
	_lv.player_actor.visible = true
	own.make_current()
	cam.queue_free()


## A place to stand `off` metres from `at`, on the floor and with nothing between.
func _aside(best: DungeonBestiary, at: Vector3, off: float, want := Vector3.INF) -> Vector3:
	var got := at
	var most := 0.0
	for i in 12:
		var q := at + Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * off
		var c := best.world_to_cell(q)
		if best.paths.stand(c) >= 0 and not best.parted(best.world_to_cell(at), c):
			var eye := q + Vector3(0, 1.7, 0)
			var goal := want if want.is_finite() else at + Vector3(0, 0.5, 0)
			var hit := _lv.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye.lerp(goal, 0.95), 1))
			var d := (1.0 if hit.is_empty() else 0.2 * (hit.position as Vector3).distance_to(eye) / maxf(0.1, goal.distance_to(eye))) + (0.5 if best.paths.stand(best.world_to_cell(at.lerp(q, 1.6))) >= 0 else 0.0)
			if d > most:
				most = d
				got = q
	return got


## The room before `id` on the way from the level's entries (a one-way door is not a way in).
func _way_in(L: Dictionary, id: String) -> String:
	var starts: Array = [String(L.entry)] + (L.entries as Array)
	var q: Array = []
	var from := {}
	while not q.is_empty() or not starts.is_empty():
		if q.is_empty():
			var s := String(starts.pop_front())
			if not from.has(s):
				from[s] = ""
				q.append(s)
			continue
		var at := String(q.pop_front())
		for e: Dictionary in L.edges:
			var to := String(e.b) if String(e.a) == at else (String(e.a) if String(e.b) == at else "")
			if to != "" and not from.has(to) and String(e.kind) != "oneway":
				from[to] = at
				q.append(to)
	return String(from.get(id, ""))


# ------------------------------------------------------------------ played by keys

func _press(action: StringName, held := 3) -> void:
	for down: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		Input.parse_input_event(ev)
		await _frames(held)


## What happens round him: the room he is in, and who has noticed him from how far.
func _watch() -> void:
	var a := _lv.player_actor
	var rid := _sd.room_at(SLOT, a.global_position)
	if rid != _was:
		_was = rid
		print("FILM %6.1f s: in %s, health %d" % [_clock, _name_of(rid), int(a.vitals.hp)])
	var best: Variant = _sd.state(SLOT).get("bestiary", null)
	if not (best is DungeonBestiary) or not is_instance_valid(best):
		return
	if a.is_down() and not _down:
		_falls += 1
		print("FILM %6.1f s: HE FALLS (%d) in %s" % [_clock, _falls, _name_of(rid)])
	if _down and not a.is_down():
		print("FILM %6.1f s: he comes to at %s, in the place: %s, health %d" % [_clock, str(a.global_position), str(_lv.site_dungeon_slot_here() == SLOT), int(a.vitals.hp)])
		if _lv.site_dungeon_slot_here() != SLOT and _args.has("play"):
			print("FILM done")
			OS.kill(OS.get_process_id())
	_down = a.is_down()
	for rec: Dictionary in (best as DungeonBestiary).occupants:
		var key := "%d/%s" % [int(_sd.state(SLOT).level), String(rec.id)]
		var kind := "dead" if not bool(rec.alive) else ("awake" if bool(rec.awake) else "")
		if kind != "" and String(_noticed.get(key, "")) != kind:
			_noticed[key] = kind
			print("FILM %6.1f s: %s in %s is %s%s, %.1f m from him" % [_clock, String(rec.display_name), _name_of(String(rec.room_id)), kind, " (called)" if kind == "awake" and int(rec.get("called_slot", -1)) >= 0 else "",
				(best as DungeonBestiary).cell_to_world(rec.cell as Vector3).distance_to(a.global_position)])


func _name_of(rid: String) -> String:
	for n: String in _names:
		if String(_names[n]) == rid:
			return n
	return rid if rid != "" else "a passage"


## The nearest foe that knows of him, and stands within `m`.
func _foe(m: float) -> Dictionary:
	var best: Variant = _sd.state(SLOT).get("bestiary", null)
	var out := {}
	if best is DungeonBestiary and is_instance_valid(best):
		for rec: Dictionary in (best as DungeonBestiary).occupants:
			if bool(rec.alive) and bool(rec.awake) and not bool(rec.get("db_held", false)):
				var w := (best as DungeonBestiary).cell_to_world(rec.cell as Vector3)
				if w.distance_to(_lv.player_actor.global_position) < m and absf(w.y - _lv.player_actor.global_position.y) < 1.5:
					m = w.distance_to(_lv.player_actor.global_position)
					out = {rec = rec, at = w}
	return out


## He fights whoever has come for him: guard up on a sign, else a step nearer and the attack key.
func _his_dark() -> bool:
	var boss: Variant = _sd.state(SLOT).get("boss", null)
	return boss is DbBossLive and not (boss as DbBossLive).finished and (boss as DbBossLive).bowls != null and (boss as DbBossLive).bowls.until >= 0.0


## What he has on his quick bar for it: a draught in a fight, a dressing or a bite after it. God needs none.
func _mend(kind: String) -> void:
	var a := _lv.player_actor
	var gear: PlayerGear = _lv.valley_gear.gear
	for c in range(1, ItemLedger.QUICK_CELLS + 1):
		var it := gear.item(int(gear.quick(c).get("item_id", 0)))
		if it != null and GearCatalog.use_of(it) == kind:
			var was := a.vitals.hp
			_lv.action_press_quick(c)
			await _frames(90)
			_drunk += 1
			print("FILM %6.1f s: he uses %s (%d): health %d, then %d" % [_clock, GearCatalog.title(it), _drunk, int(was), int(a.vitals.hp)])
			return


func _hurt_below(share: float) -> bool:
	var v := _lv.player_actor.vitals
	return not _args.has("god") and not _args.has("saves") and v.hp < v.max_hp * share and not _lv.player_actor.is_down()


func _fight(limit := 90.0) -> void:
	var t := _clock
	var hurt_at := _clock
	var heart := -1.0
	while _clock - t < limit:
		if _lv.player_actor.is_down():
			return
		if _hurt_below(0.35):
			await _mend("drink")
		var f := _foe(6.0)
		if f.is_empty() or (_his_dark() and not _past and limit > 10.0):
			break
		_turn(f.at)
		var hp := ((f.rec as Dictionary).ai as MonsterAI).hp
		if hp != heart:
			heart = hp
			hurt_at = _clock
		elif _clock - hurt_at > 5.0:                 # his blade does not reach it from here: a step back and round
			var b0: DungeonBestiary = _sd.state(SLOT).get("bestiary")
			var me := _lv.player_actor.global_position
			print("FILM %6.1f s: his blows do not reach it from here (in %s): %.1f m off, %.1f m up, wall %s, breath %d of %d, it is %s" % [_clock, _name_of(_sd.room_at(SLOT, me)),
				(f.at as Vector3).distance_to(me), (f.at as Vector3).y - me.y, str(b0.parted(b0.world_to_cell(me), Vector3((f.rec as Dictionary).cell))), int(_lv.player_actor.vitals.stamina), int(_lv.player_actor.vitals.max_stamina), String(((f.rec as Dictionary).ai as MonsterAI).state)])
			for k: StringName in [&"move_back", &"move_left"]:
				Input.action_press(k)
				await _frames(35)
				Input.action_release(k)
			hurt_at = _clock
			continue
		var d := (f.at as Vector3).distance_to(_lv.player_actor.global_position)
		if float((f.rec as Dictionary).hold_t) > 0.0 and d < 3.0:
			Input.action_press(&"block")
			await _frames(6)
			continue
		Input.action_release(&"block")
		if d > 1.7:
			Input.action_press(&"move_forward")
			await _frames(3)
			Input.action_release(&"move_forward")
		elif _lv.player_actor.vitals.stamina < _lv.player_actor.vitals.max_stamina * 0.3:      # out of breath: guard up, a step back, till it comes again
			Input.action_press(&"block")
			Input.action_press(&"move_back")
			await _frames(25)
			Input.action_release(&"move_back")
			var rest := _clock
			while _clock - rest < 2.5 and _lv.player_actor.vitals.stamina < _lv.player_actor.vitals.max_stamina * 0.7 and not _lv.player_actor.is_down():
				_turn(f.at)
				await _frames(4)
			Input.action_release(&"block")
			hurt_at = _clock
		else:
			await _press(&"attack", 2)
			await _frames(10)
	Input.action_release(&"block")


## The lord to his end: the blade, and in his dark the bowls, the smallest bearer's first.
func _lord(limit: float) -> void:
	var t := _clock
	while _clock - t < limit and not _lv.player_actor.is_down():
		var boss: Variant = _sd.state(SLOT).get("boss", null)
		if not (boss is DbBossLive) or (boss as DbBossLive).finished:
			return
		var live: DbBossLive = boss
		if live.bowls != null and live.bowls.until >= 0.0:
			var n := live.bowls.lit
			print("FILM %6.1f s: his dark, %.1f s of it left; bowl %d" % [_clock, live.bowls.until - live.best.sim_time, n])
			if n == 0:
				await _fight(4.0)                    # a few blows that slide off him
			_past = true
			var c := _sd._stand_world(SLOT, live.bowls.cells[n])
			var mid := live._centre_world()
			await _go(c + Vector3(mid.x - c.x, 0, mid.z - c.z).normalized() * 0.9)
			_past = false
			_turn(c)
			await _frames(3)
			await _use("the king's bowl %d" % n)
			continue
		await _fight(6.0)
		if _foe(6.0).is_empty():
			var rec := live.boss_rec()
			if rec.is_empty() or not bool(rec.alive):
				await _frames(30)
				continue
			var at := live.best.cell_to_world(rec.cell as Vector3)
			await _go(at + (_lv.player_actor.global_position - at).normalized() * 1.6)
			await _press(&"attack", 2)
			await _frames(10)


## By his own legs along the open floor to `to` (world), fighting whoever comes.
func _go(to: Vector3, near := 0.35) -> bool:
	var a := _lv.player_actor
	var tries := 0
	while tries < 14:
		tries += 1
		var best: DungeonBestiary = _sd.state(SLOT).get("bestiary")
		var way: PackedVector3Array = best.paths.way(best.world_to_cell(a.global_position), best.world_to_cell(to), DungeonPaths.TIGHT)
		var pts: Array = []
		for c: Vector3 in way:
			pts.append(best.cell_to_world(c))
		pts.append(to)
		var stuck := 0.0
		var i := 0
		while i < pts.size() and stuck < 1.2:
			if a.is_down():
				Input.action_release(&"move_forward")
				return false
			if _hurt_below(0.6) and _foe(9.0).is_empty():
				Input.action_release(&"move_forward")
				await _mend("bind")
				await _mend("eat")
			if not _past and not _foe(3.6).is_empty():
				Input.action_release(&"move_forward")
				await _fight()
				break
			var p: Vector3 = pts[i]
			if Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length() < (near if i == pts.size() - 1 else 0.45):
				i += 1
				continue
			_turn(p)
			Input.action_press(&"move_forward")
			var was := a.global_position
			var c0 := _clock
			await _frame()
			stuck = stuck + (_clock - c0) if a.global_position.distance_to(was) < 0.004 else 0.0
		Input.action_release(&"move_forward")
		if Vector2(a.global_position.x - to.x, a.global_position.z - to.z).length() < near + 0.25:
			return true
	print("FILM %6.1f s: could not get to %s (in %s, %.1f m short)" % [_clock, str(to), _name_of(_sd.room_at(SLOT, a.global_position)), a.global_position.distance_to(to)])
	return false


func _use(what: String) -> void:
	var u := _sd.nearest_use(SLOT, _lv.player_actor.global_position)
	print("FILM %6.1f s: at %s the key says \"%s\"" % [_clock, what, _sd.use_prompt(SLOT, u)])
	await _press(&"interact")
	await _frames(20)


func _work(room: String, wrong_first := false) -> void:
	var st := _sd.puzzle_stage(SLOT)
	for pz: Dictionary in (SiteLive.site(_plan).puzzles as Dictionary).puzzles:
		if String(pz.room) != String(_names[room]):
			continue
		var pid := String(pz.id)
		if bool(st.state_of(pid).solved):
			continue
		var steps: Array = SitePuzzleHands.way_from(pz, SitePuzzleHands.fresh(pz))
		if wrong_first and String(pz.model) == "train":
			steps.push_front(["fire%d" % int((pz.params.order as Array).back()), Vector2.ZERO])
		for step: Array in steps:
			if _lv.player_actor.is_down():
				return
			var id := String(step[0])
			for p: Dictionary in (st._by_id[pid] as Dictionary).pieces:
				if String(p.id) == id:
					var o := Vector3((p.out as Vector2i).x, 0.0, (p.out as Vector2i).y)
					await _go(st.thing_at(pid, id) + o * 0.95)
					_turn(st.thing_at(pid, id))
					await _frames(4)
					var till := _clock + 40.0                      # the key works nothing while something hunts him (ValleyKeyGate)
					while ValleyKeyGate.fight_on(_lv) != &"" and _clock < till:
						await _fight()
						await _frames(10)
					await _go(st.thing_at(pid, id) + o * 0.95)
					_turn(st.thing_at(pid, id))
					await _frames(4)
					var was := str(st.state_of(pid))
					await _use("%s of %s" % [id, room])
					for _again in 3:
						if str(st.state_of(pid)) != was or id == String(steps[0][0]) and wrong_first:
							break
						print("FILM %6.1f s: the key did nothing at %s; he stands %.2f m from it" % [_clock, id, _lv.player_actor.global_position.distance_to(st.thing_at(pid, id))])
						await _frames(20)
						await _use("%s of %s" % [id, room])
		print("FILM %6.1f s: riddle of %s solved %s" % [_clock, room, str(st.state_of(pid).solved)])


func _to_room(nm: String) -> bool:
	var rid := String(_names[nm])
	return await _go(_sd.cell_world(SLOT, Vector3(((_sd.state(SLOT).built as Dictionary).rooms[rid] as Dictionary).centre as Vector3i) + Vector3(0.5, 0.2, 0.5)), 1.6)


func _link(from: String, late := false) -> void:
	for lk: Dictionary in SiteLateWays.of(_plan) if late else _plan.links as Array:
		if String(_names[from]) in [String(lk.from_room), String(lk.to_room)]:
			var at := _sd._stand_world(SLOT, ((_sd.state(SLOT).built as Dictionary).link_points as Dictionary)[String(lk.id)] as Vector3i)
			await _go(at)
			var lv := int(_sd.state(SLOT).get("level", -1))
			await _use("the way on from %s" % from)
			var t := Time.get_ticks_msec()
			while from != "king" and int(_sd.state(SLOT).get("level", -1)) == lv and Time.get_ticks_msec() - t < 30000:
				await _frames(5)
			await _frames(60)


## The hung stones, let go when one walks under them (or after a while, whoever is there).
func _stones() -> void:
	var posts := SitePostsLive.here(_sd.state(SLOT))
	if posts == null or not posts.points.has("load:bale") or SitePostsSave.has(posts._save(), posts.site_id, "load:bale"):
		return
	await _go(posts._at("load:bale"))
	var t := _clock
	while _clock - t < 60.0 and posts.beneath(posts.points["load:bale"]).is_empty():
		_turn(posts._hung_at(posts.points["load:bale"].load))
		await _frames(1)
	print("FILM %6.1f s: \"%s\" after %.1f s of waiting" % [_clock, posts.prompt("load:bale"), _clock - t])
	await _use("the rope")
	await _frames(90)
	print("FILM %6.1f s: said \"%s\"" % [_clock, str(posts.lines.back() if not posts.lines.is_empty() else "")])


func _rest() -> void:
	var posts := SitePostsLive.here(_sd.state(SLOT))
	if posts == null or not posts.points.has("rest") or not _hurt_below(0.75):
		return
	await _go(posts._at("rest"))
	var was := _lv.player_actor.vitals.hp
	await _use("the fire")
	await _frames(240)
	print("FILM %6.1f s: rested: health %d, before %d; \"%s\"" % [_clock, int(_lv.player_actor.vitals.hp), int(was), str(posts.lines.back() if not posts.lines.is_empty() else "")])


## By the stairs to level `to`, as long as he is on his feet.
func _to_level(to: int) -> bool:
	for _i in 4:
		var lv := int(_sd.state(SLOT).get("level", -1))
		if lv == to or lv < 0 or _lv.player_actor.is_down():
			return lv == to
		var by := "last_stair" if lv == 0 else ("work_stair" if to > lv else "")
		var short := SiteLateWays.of(_plan).filter(func(lk: Dictionary) -> bool: return int(lk.from_level) == lv and int(lk.to_level) == to and not _sd.link_target(SLOT, String(lk.id)).is_empty())
		if not short.is_empty():                       # the ladder he opened
			var nm := String(_names.find_key(String(short[0].from_room)))
			await _to_room(nm)
			await _link(nm, true)
			continue
		if by == "":
			print("FILM he is on level %d and wants to level %d: no stair known to him" % [lv, to])
			return false
		await _to_room(by)
		if not _lv.player_actor.is_down():
			await _link(by)
	return false


## Beaten down: he comes to where the game carries him, goes in at the mouth again and walks back. Tells how long that took.
func _come_back(room: String) -> void:
	var from := _clock
	Input.action_release(&"move_forward")
	Input.action_release(&"block")
	while _lv.player_actor.is_down() and _clock - from < 120.0:
		await _frames(5)
	await _frames(60)
	_sd = _lv.world.site_dungeons
	print("FILM %6.1f s: he comes to, %.0f s after; below %s, health %d" % [_clock, _clock - from, str(_lv.site_dungeon_slot_here()), int(_lv.player_actor.vitals.hp)])
	if not (_sd.state(SLOT).has("built") and _sd.room_at(SLOT, _lv.player_actor.global_position) != ""):
		for e: Dictionary in _lv.world.region.design.entrances:
			if int(e.slot) == SLOT:
				SettlementEntrances.of(_lv).enter(e)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 400000:
			await _frames(1)
			_sd = _lv.world.site_dungeons
			if _sd.state(SLOT).has("built") and _sd.room_at(SLOT, _lv.player_actor.global_position) != "":
				break
	var t := _clock
	if await _to_level(SiteMission._lvl(String(_names[room]))) and await _to_room(room):
		print("FILM %6.1f s: back in %s after %.0f s of walking" % [_clock, room, _clock - t])


## The dearest steps of putting levels up on the main thread.
func _dear() -> void:
	if _sd == null:
		return
	var by: Array = _sd.step_ms.keys()
	by.sort_custom(func(x: String, y: String) -> bool: return float(_sd.step_ms[x][2]) > float(_sd.step_ms[y][2]))
	for k: String in by.slice(0, 8):
		print("FILM step on the main thread: %-28s %d times, %.0f ms in all, longest %.0f ms" % [k, int(_sd.step_ms[k][0]), float(_sd.step_ms[k][1]), float(_sd.step_ms[k][2])])


## A riddle as he meets it, from the door: before, a wrong bowl, the right ones, what opens.
func _riddle(room: String) -> void:
	var a := _lv.player_actor
	a.vitals.max_hp = 1.0e6
	a.vitals.hp = 1.0e6
	_level(SiteMission._lvl(String(_names[room])))
	var st := _sd.puzzle_stage(SLOT)
	for pz: Dictionary in (SiteLive.site(_plan).puzzles as Dictionary).puzzles:
		if String(pz.room) != String(_names[room]):
			continue
		var pid := String(pz.id)
		var sign := st.thing_at(pid, "sign")
		var out := Vector3.ZERO
		for p: Dictionary in (st._by_id[pid] as Dictionary).pieces:
			if String(p.id) == "sign":
				out = Vector3((p.out as Vector2i).x, 0.0, (p.out as Vector2i).y)
		var stand := sign + out * float(_args.get("back", "6.2"))
		stand.y = _sd.cell_world(SLOT, Vector3(((_sd.state(SLOT).built as Dictionary).rooms[String(_names[room])] as Dictionary).centre as Vector3i)).y + 0.1
		_lv.world.teleport_player(a, stand)
		await _frames(60)
		var steps: Array = [["", 0]]
		var order: Array = pz.params.order
		steps.append(["fire%d" % int(order[0]), 1])
		steps.append(["fire%d" % int(order.back()), 2] if order.size() > 2 else ["", 3])
		if order.size() <= 2:
			steps = [["", 0], ["fire%d" % int(order.back()), 2]]
		for w: Array in SitePuzzleHands.way_from(pz, SitePuzzleHands.fresh(pz)):
			steps.append([w[0], 3])
		var k := 0
		for s: Array in steps:
			if String(s[0]) != "":
				await _go(st.thing_at(pid, String(s[0])) + out * 0.95)
				_turn(st.thing_at(pid, String(s[0])))
				await _frames(4)
				await _press(&"interact")
				await _frames(12)
				_shot("riddle_%s_%d_at_%s" % [room, k, String(s[0])])
				await _go(stand, 0.5)
			_turn(sign)
			await _frames(40)
			_shot("riddle_%s_%d_%s" % [room, k, ["before", "first", "wrong", "right"][int(s[1])]])
			k += 1
		for lock: Dictionary in _plan.mission.locks:
			if String(lock.key_room) == String(_names[room]):
				_turn(_sd._stand_world(SLOT, ((_sd.state(SLOT).built as Dictionary).mission_points["lock:" + String(lock.id)] as Dictionary).pos as Vector3i))
				await _frames(60)
				_shot("riddle_%s_%d_opens" % [room, k])


var _bad := 0


func _ok(ok: bool, id: String, what: String, got := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	_bad += 0 if ok else 1


## The journey is saved and gone back to; he and the place stand again.
func _back() -> bool:
	var saved := _lv.action_quick_save(true)
	await _frames(3)
	var loaded := _lv.action_quick_load(true)
	_sd = _lv.world.site_dungeons
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000:
		await _frames(5)
		if _sd.state(SLOT).has("built") and not _lv.world.is_held(_lv.player_actor) and _sd.room_at(SLOT, _lv.player_actor.global_position) != "":
			break
	await _frames(30)
	return bool(saved.get("ok", false)) and bool(loaded.get("ok", false))


func _pz(room: String) -> Dictionary:
	for pz: Dictionary in (SiteLive.site(_plan).puzzles as Dictionary).puzzles:
		if String(pz.room) == String(_names[room]):
			return pz
	return {}


func _bowl_key(room: String, id: String) -> void:
	var st := _sd.puzzle_stage(SLOT)
	var pid := String(_pz(room).id)
	for p: Dictionary in (st._by_id[pid] as Dictionary).pieces:
		if String(p.id) == id:
			await _go(st.thing_at(pid, id) + Vector3((p.out as Vector2i).x, 0.0, (p.out as Vector2i).y) * 0.95)
			_turn(st.thing_at(pid, id))
			await _frames(4)
			await _use("%s of %s" % [id, room])


## Save and go back in the middle of a beat, and fall and come back.
##   V1 half a riddle   V2 the gate it opened   V3 in the lord's dark, a bowl lit   V4 beaten down in his hall
func _saves() -> void:
	var a := _lv.player_actor
	a.vitals.max_hp = 1.0e5
	a.vitals.hp = 1.0e5
	_lv.action_equip_weapon_in_slot(1, "arming_sword", "iron")
	var pid := String(_pz("chapel").id)
	_lv.world.teleport_player(a, _sd.cell_world(SLOT, Vector3(((_sd.state(SLOT).built as Dictionary).rooms[String(_names["chapel"])] as Dictionary).centre as Vector3i) + Vector3(0.5, 0.4, 0.5)))
	await _frames(30)
	await _bowl_key("chapel", "fire1")
	var half := str(_sd.puzzle_stage(SLOT).state_of(pid))
	var stood := a.global_position
	_ok(await _back(), "V1", "saved and gone back with one bowl of two lit")
	a = _lv.player_actor
	_ok(half.contains("1") and str(_sd.puzzle_stage(SLOT).state_of(pid)) == half, "V1", "the riddle stands as he left it", "%s, was %s" % [str(_sd.puzzle_stage(SLOT).state_of(pid)), half])
	_ok(((_sd.puzzle_stage(SLOT)._by_id[pid] as Dictionary).nodes["fire1"] as Node3D).visible, "V1", "and its flame is seen to burn")
	_ok(a.global_position.distance_to(stood) < 1.5, "V1", "he stands where he stood", "%.2f m off" % a.global_position.distance_to(stood))
	await _bowl_key("chapel", "fire0")
	_ok(bool(_sd.puzzle_stage(SLOT).state_of(pid).solved), "V2", "the second bowl solves it after the load")
	await _back()
	_ok(bool(_sd.puzzle_stage(SLOT).state_of(pid).solved) and await _to_room("last_stair"), "V2", "gone back again, the gate is open and he walks through it")
	# --- the lord
	a = _lv.player_actor
	a.vitals.max_hp = 1.0e5
	a.vitals.hp = 1.0e5
	_lv.world.teleport_player(a, _sd.cell_world(SLOT, Vector3(((_sd.state(SLOT).built as Dictionary).rooms[String(_names["king"])] as Dictionary).centre as Vector3i) + Vector3(-60.5, 0.4, 0.5)))
	await _into_his_dark()
	_ok(_his_dark(), "V3", "his dark has begun")
	if not _his_dark():
		return
	var live: DbBossLive = _sd.state(SLOT).boss
	_past = true
	await _go(_bowl_at(live, 0))
	await _use("the king's bowl 0")
	_past = false
	_ok(live.bowls.lit == 1, "V3", "one bowl of four burns", str(live.bowls.lit))
	_ok(await _back(), "V3", "saved and gone back in his dark")
	a = _lv.player_actor
	a.vitals.max_hp = 1.0e5
	a.vitals.hp = 1.0e5
	await _into_his_dark()
	live = _sd.state(SLOT).boss
	_ok(_his_dark(), "V3", "the dark is there again", "phase %d" % live.fight.phase)
	_past = true
	for _i in 6:
		if _his_dark():
			await _go(_bowl_at(live, live.bowls.lit))
			await _use("the king's bowl %d" % live.bowls.lit)
	_past = false
	_ok(not _his_dark() and live.bowls.lit == 4 and not live.fight.warded, "V3", "and the bowls end it", "lit %d" % live.bowls.lit)
	# --- beaten
	var where := a.global_position
	a.vitals.max_hp = 100.0
	var t := Time.get_ticks_msec()
	while not a.is_down() and Time.get_ticks_msec() - t < 20000:
		a.vitals.hp = minf(a.vitals.hp, 0.5)
		await _frames(2)
	_ok(a.is_down(), "V4", "he is beaten down in the king's hall")
	while a.is_down() and Time.get_ticks_msec() - t < 120000:
		await _frames(5)
	await _frames(60)
	_sd = _lv.world.site_dungeons
	print("FILM he wakes at %s, %.1f m from where he fell, below: %s, room %s, plan %s" % [str(a.global_position), a.global_position.distance_to(where), str(_lv.site_dungeon_slot_here()), _name_of(_sd.room_at(SLOT, a.global_position)), str(_lv.last_defeat).left(400)])
	_ok(not a.is_down(), "V4", "he comes to")
	var save := ValleySiteDungeons.save_of(_lv.session)
	_ok(save.is_puzzle_solved(String(_plan.site_id), pid), "V4", "what he opened stays open")
	print("RESULT: %s (%d wrong)" % ["PASS" if _bad == 0 else "FAIL", _bad])


func _bowl_at(live: DbBossLive, n: int) -> Vector3:
	var c := _sd._stand_world(SLOT, live.bowls.cells[mini(n, 3)])
	var mid := live._centre_world()
	return c + Vector3(mid.x - c.x, 0.0, mid.z - c.z).normalized() * 0.9


## He is struck down to where his dark begins; a blow or two brings it.
func _into_his_dark() -> void:
	var till := _clock + 60.0
	while not _his_dark() and _clock < till:
		var boss: Variant = _sd.state(SLOT).get("boss", null)
		if boss is DbBossLive and (boss as DbBossLive).engaged and not (boss as DbBossLive).boss_rec().is_empty():
			var ai: MonsterAI = (boss as DbBossLive).boss_rec().ai
			ai.hp = minf(ai.hp, ai.max_hp * 0.45)
		await _fight(6.0)
		await _frames(5)


func _play() -> void:
	var a := _lv.player_actor
	if _args.has("god"):
		a.vitals.max_hp = 1.0e5
		a.vitals.hp = 1.0e5
	if _args.has("god") or _args.has("weapon"):          # else he goes in as he comes to his first place: his own things, his own health
		_lv.action_equip_weapon_in_slot(1, String(_args.get("weapon", "arming_sword")), "iron")
	if _args.has("sneak"):
		_sneaks = true
		Input.action_press(&"crouch")
		await _frames(40)
		print("FILM crouch: key down %s, toggled %s, asked of the body %s, swimming %s, keys on %s, muted %s" % [Input.is_action_pressed(&"crouch"), _lv.player_ctrl.input_binder != null and _lv.player_ctrl.input_binder.is_toggle_mode(0, "crouch"),
			a.want_crouch, a.is_swimming, _lv.player_ctrl.input_enabled, str(_lv.player_ctrl.muted_actions)])
	print("FILM he goes in with %s in hand, %d health, %s" % [String(_lv.valley_gear.gear.in_hand().base_id) if _lv.valley_gear.gear.in_hand() != null else "nothing", int(a.vitals.max_hp), "crouched" if a.crouched else "upright"])
	_filming = true
	_clock = 0.0
	var beats: Array = [["to", "nave"], ["to", "chapel"], ["work", "chapel"], ["to", "last_stair"], ["to", "low"], ["to", "near"], ["stones", "near"], ["rest", "near"], ["work", "near"], ["to", "far"],
		["to", "well"], ["to", "burial"], ["to", "hoard"], ["work", "hoard"], ["to", "work"], ["to", "work_stair"], ["to", "draughts"], ["work", "draughts"], ["to", "king"], ["lord", "king"]]
	var i := 0
	var fell := 0
	while i < beats.size() and fell < 9:
		var room := String(beats[i][1])
		if await _to_level(SiteMission._lvl(String(_names[room]))):
			match String(beats[i][0]):
				"to": await _to_room(room)
				"work": await _work(room, room != "hoard" and fell == 0)
				"lord": await _lord(400.0)
				"stones": await _stones()
				"rest": await _rest()
		if _lv.player_actor.is_down():
			fell += 1
			await _come_back(room)
		else:
			i += 1
	a = _lv.player_actor
	print("FILM %6.1f s: he fell %d times and drank %d" % [_clock, fell, _drunk])
	_dear()
	print("FILM %6.1f s: lord dead %s, he is down %s, health %d" % [_clock, str((_sd.state(SLOT).get("boss") as DbBossLive).finished if _sd.state(SLOT).get("boss") != null else null), str(a.is_down()), int(a.vitals.hp)])
	await _link("king")
	await _frames(60)
	_filming = false


## Where the triangles come from: what the eye sees, what the shadows draw again, and the ten heaviest meshes that stand in the level.
func _count(k: int) -> void:
	if k != 1 and k != 2:
		return
	var vp := root.get_viewport_rid()
	var line := "FILM count %02d:" % k
	for q: Array in [["seen", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE], ["shadow", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]]:
		line += " %s %d tris in %d draws;" % [q[0], RenderingServer.viewport_get_render_info(vp, q[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			RenderingServer.viewport_get_render_info(vp, q[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]
	print(line)
	var rows: Array = []
	for n: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		var times := 1
		if n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			m = (n as MultiMeshInstance3D).multimesh.mesh
			times = (n as MultiMeshInstance3D).multimesh.instance_count
		if not m is ArrayMesh or not (n as Node3D).is_visible_in_tree():
			continue
		var tris := 0
		for s in m.get_surface_count():
			var ix := (m as ArrayMesh).surface_get_array_index_len(s)
			tris += (ix if ix > 0 else (m as ArrayMesh).surface_get_array_len(s)) / 3
		rows.append([tris * times, String(n.get_path()).right(90)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	for r: Array in rows.slice(0, 14):
		print("FILM mesh %9d %s" % [r[0], r[1]])
	print("FILM meshes %d, %d tris in all" % [rows.size(), rows.reduce(func(a: int, r2: Array) -> int: return a + int(r2[0]), 0)])
