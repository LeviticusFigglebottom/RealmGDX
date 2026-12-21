extends SceneTree
## Lane dungeons: every site dungeon kind photographed where the player meets it, in the living valley (region on,
## seed 1, 1920x1080, High). The kind's plan stands in slot 1 through ValleySiteDungeons' own mount, so the mesh,
## materials, lights, mood, water and occupants are the game's.
##   godot --path game --script res://tools/visual_audit/dungeon_kind_frames.gd -- out=<dir> [kinds=barrow,cave]
##       [seed=4242] [tier=3] [biome=<id>] [level=-1 (each level that has something to show)] [shots=entry,hall,...]
##       [hud] [rows (every room of the level)] [perf]
## Shots per kind: entry (the hero's own lens, HUD on), hall (the largest room that is not the boss's), fight (the
## hero's lens on the nearest pack), trap, loot, pool, boss (the deepest room), out (the way back, or up).

const KINDS := ["barrow", "catacomb", "cave", "mine", "ruin_hideout", "sunken_temple", "delve_hold", "spire", "sewer",
	"warren", "flooded_depth", "lava_depth", "lair"]
## A biome each kind is at home in, so the rock tint is one the world would really give it.
const HOME := {barrow = "highland_moor", catacomb = "temperate_meadow", cave = "karst", mine = "pine_upland",
	ruin_hideout = "mixed_forest", sunken_temple = "jungle", delve_hold = "alpine", spire = "witchwood",
	sewer = "river_delta", warren = "deepwood", flooded_depth = "lakeland", lava_depth = "ashlands", lair = "badlands"}
const SLOT := 1

var _args := {}
var _out := ""
var _lv: LivingValley
var _cam: Camera3D


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	_out = String(_args.get("out", "user://dungeon_kinds"))
	DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	create_timer(float(_args.get("watchdog", "1500"))).timeout.connect(func() -> void:
		print("dungeon_frames: watchdog")
		OS.kill(OS.get_process_id()))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	root.size = Vector2i(int(_args.get("w", "1920")), int(_args.get("h", "1080")))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.enable_autosave = false
	var tmp := OS.get_user_data_dir().path_join("dungeon_frames")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	_lv.quick_save_base = tmp.path_join("quick.rlmsav")
	root.add_child(_lv)
	current_scene = _lv
	await _frames(10)
	var t0 := Time.get_ticks_msec()
	while _lv.world.is_held(_lv.player_actor) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	await _frames(5)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.05
	root.add_child(_cam)
	var vw := _lv.world
	vw.ensure_dungeon(0)
	vw.ensure_dungeon(SLOT, vw.roster_spec(SLOT))
	var e_pick: Dictionary = {}
	for e: Dictionary in vw.region.design.entrances:
		if int(e.slot) == SLOT:
			e_pick = e
	print("dungeon_frames: region slots ", (vw.region.design.entrances as Array).map(func(e: Dictionary) -> String: return "%d:%s" % [int(e.slot), String(e.get("poi", ""))]))
	SettlementEntrances.of(_lv).enter(e_pick)
	await _frames(10)
	var kinds: Array = Array(String(_args.kinds).split(",")) if _args.has("kinds") else KINDS
	for k: String in kinds:
		await _kind(k)
	print("dungeon_frames: done")
	OS.kill(OS.get_process_id())


func _sid() -> String:
	return String(_lv.world.site_dungeons.site_for_slot(SLOT).get("site_id", ""))


func _kind(kind: String) -> void:
	var sd := _lv.world.site_dungeons
	var sid := _sid()
	var seed := int(_args.get("seed", "4242"))
	var plan := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = sid, seed = seed, kind = kind,
		tier = int(_args.get("tier", "3")), biome = String(_args.get("biome", HOME.get(kind, "mixed_forest")))}),
		DungeonRoster.resolve_knobs({}))
	(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = plan
	var nl := (plan.levels as Array).size()
	print("dungeon_frames: %s seed %d levels %d faction %s built by %s eras %d" % [kind, seed, nl, plan.get("faction", ""),
		((plan.get("era_layers", [{}]) as Array)[0] as Dictionary).get("culture", ""), (plan.get("era_layers", []) as Array).size()])
	var want: Array = Array(String(_args.shots).split(",")) if _args.has("shots") else ["entry", "hall", "fight", "trap", "loot", "pool", "boss", "out"]
	var only := int(_args.get("level", "-1"))
	var seen := {}
	for lv in nl:
		if only >= 0 and lv != only:
			continue
		if only < 0 and lv > 0 and lv < nl - 1 and not (want.has("pool") and not seen.has("pool")):
			continue
		sd.unmount(SLOT)
		var root3: Node3D = _lv.world.get(&"_dungeon_root")
		var ms := Time.get_ticks_msec()
		if sd.mount(SLOT, root3, ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), lv) == null:
			print("dungeon_frames: no level ", kind, lv)
			continue
		print("dungeon_frames: %s L%d mounted in %d ms, variant %s" % [kind, lv, Time.get_ticks_msec() - ms, (plan.levels[lv] as Dictionary).get("variant", "")])
		_lv.world.teleport_player(_lv.player_actor, sd.entry_world(SLOT))
		if _lv.has_method(&"apply_site_mood"):
			_lv.call(&"apply_site_mood")
		await _frames(20)
		await _level(kind, lv, nl, want, seen)


func _level(kind: String, lv: int, nl: int, want: Array, seen: Dictionary) -> void:
	var sd := _lv.world.site_dungeons
	var st := sd.state(SLOT)
	var b: Dictionary = st.built
	var tag := "%s_L%d" % [kind, lv]
	if lv == 0 and want.has("entry"):
		_face_open(b, b.entrance_pos)
		await _hero_shot(tag + "_entry")
	if _args.has("rows"):
		var ids: Array = (b.rooms as Dictionary).keys()
		ids.sort()
		for id: String in ids:
			await _room_shot(b, id, "%s_room_%s" % [tag, id])
		return
	var boss_id := ""
	for r: Dictionary in (st.plan.levels[lv] as Dictionary).rooms.values():
		if String(r.role) == "boss":
			boss_id = String(r.id)
	if want.has("hall"):
		var sizes: Array = []
		for id: String in (b.rooms as Dictionary).keys():
			var rm: Dictionary = b.rooms[id]
			var d := (rm.hi as Vector3i) - (rm.lo as Vector3i)
			if id != boss_id:
				sizes.append([-(d.x * d.z), id])
		sizes.sort()
		for i in mini(int(_args.get("halls", "2")), sizes.size()):
			await _room_shot(b, String(sizes[i][1]), "%s_hall%d" % [tag, i])
	if want.has("fight") and lv == 0:
		var best: DungeonBestiary = st.bestiary
		if best != null:
			var near: Dictionary = {}
			for rec: Dictionary in best.occupants:
				if bool(rec.alive) and (near.is_empty()):
					near = rec
			if not near.is_empty():
				var p := _rec_pos(near)
				_lv.world.teleport_player(_lv.player_actor, _open_near(b, p, 2.6))
				await _frames(4)
				var a := _lv.player_actor
				a.face_yaw = atan2(p.x - a.global_position.x, p.z - a.global_position.z)
				a.rotation.y = a.face_yaw
				_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
				await _hero_shot(tag + "_fight", 26)
	if want.has("trap") and not seen.has("trap"):
		await _point_shot(b, "trap", tag + "_trap", seen, "trap")
	if want.has("loot") and not seen.has("loot"):
		await _point_shot(b, "reward", tag + "_loot", seen, "loot")
	if want.has("pool") and not seen.has("pool") and not (b.get("water_pools", []) as Array).is_empty():
		var pl: Dictionary = b.water_pools[0]
		seen["pool"] = true
		var c: Vector3 = Vector3(pl.get("centre", pl.get("center", Vector3i.ZERO)))
		for id: String in (b.rooms as Dictionary).keys():
			var rm: Dictionary = b.rooms[id]
			if c.x >= rm.lo.x and c.x < rm.hi.x and c.z >= rm.lo.z and c.z < rm.hi.z:
				await _room_shot(b, id, tag + "_pool")
				break
	if want.has("boss") and boss_id != "":
		await _room_shot(b, boss_id, tag + "_boss")
	if want.has("out") and lv == nl - 1:
		for id: String in (b.link_points as Dictionary).keys():
			await _at_point(b, b.link_points[id], tag + "_out")
			break


func _rec_pos(rec: Dictionary) -> Vector3:
	for k: String in ["pos", "world_pos", "position"]:
		if rec.has(k) and rec[k] is Vector3:
			return rec[k]
	var n: Variant = rec.get("node", rec.get("body", null))
	return (n as Node3D).global_position if n is Node3D else _lv.player_actor.global_position


func _w(b: Dictionary, v: Vector3) -> Vector3:
	return _lv.world.site_dungeons.cell_world(SLOT, v - Vector3(b.get("origin", Vector3i.ZERO)))


func _open(b: Dictionary, v: Vector3) -> bool:
	var vol: VoxelVolume = b.volume
	var sz := vol.get_size()
	var p := Vector3i(v.floor())
	return p.x > 0 and p.y > 0 and p.z > 0 and p.x < sz.x and p.y < sz.y and p.z < sz.z and vol.get_voxel(p.x, p.y, p.z) == 0


func _sight(b: Dictionary, a: Vector3, c: Vector3) -> bool:
	var n := int(a.distance_to(c))
	for i in range(1, n):
		if not _open(b, a.lerp(c, float(i) / n)):
			return false
	return true


## Where the lens stands in the box to see most of the place with `look` in view: of the open spots a stride clear of any
## stone, the one from which nine sight lines toward `look` run longest.
func _eye_for(b: Dictionary, lo: Vector3i, hi: Vector3i, look: Vector3, y: float, maxd: float) -> Vector3:
	var best := Vector3.INF
	var bs := -1.0
	var st := maxi(4, (hi.x - lo.x) / 16)
	for z in range(lo.z + 4, hi.z - 3, st):
		for x in range(lo.x + 4, hi.x - 3, st):
			var e := Vector3(x + 0.5, y, z + 0.5)
			var d := Vector2(e.x - look.x, e.z - look.z).length()
			if d > maxd or d < 14.0:
				continue
			var ok := true
			for q: Vector3 in [Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 0, 6), Vector3(0, 0, -6), Vector3(0, -3, 0), Vector3(0, 3, 0), Vector3.ZERO]:
				if not _open(b, e + q):
					ok = false
					break
			if not ok or not _sight(b, e, look):
				continue
			var f := (look - e)
			f.y = 0.0
			f = f.normalized()
			var side := Vector3(-f.z, 0, f.x)
			var score := 0.0
			for k in range(-4, 5):
				var dir := (f + side * (k * 0.24)).normalized()
				var r := 4.0
				while r < 150.0 and _open(b, e + dir * r):
					r += 3.0
				score += minf(r, 90.0) if r > 16.0 else -60.0
			if score > bs:
				bs = score
				best = e
	return best


func _room_shot(b: Dictionary, id: String, nm: String) -> void:
	var rm: Dictionary = b.rooms[id]
	var c := Vector3(rm.centre as Vector3i)
	var fy := float((rm.lo as Vector3i).y)
	var look := Vector3(c.x, fy + 14.0, c.z)
	var eye := _eye_for(b, rm.lo, rm.hi, look, fy + 30.0, 400.0)
	if eye == Vector3.INF:
		eye = Vector3(c.x, fy + 30.0, c.z)
	_lv.world.teleport_player(_lv.player_actor, _w(b, Vector3(c.x, fy + 1.0, c.z)))
	await _shoot(_w(b, eye), _w(b, look), "%s (%s)" % [nm, id])


func _point_shot(b: Dictionary, pre: String, nm: String, seen: Dictionary, key: String) -> void:
	for id: String in (b.mission_points as Dictionary).keys():
		if id.begins_with(pre + ":"):
			seen[key] = true
			await _at_point(b, (b.mission_points[id] as Dictionary).pos, nm)
			return


func _at_point(b: Dictionary, p: Vector3i, nm: String) -> void:
	var look := Vector3(p) + Vector3(0.5, 8.0, 0.5)
	var eye := _eye_for(b, p - Vector3i(56, 0, 56), p + Vector3i(56, 0, 56), look, p.y + 28.0, 52.0)
	if eye == Vector3.INF:
		eye = look + Vector3(8, 18, 8)
	await _shoot(_w(b, eye), _w(b, look), nm)


func _shoot(eye: Vector3, look: Vector3, nm: String) -> void:
	if _lv.hud != null:
		_lv.hud.visible = false
	for cl: Node in _lv.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	_lv.player_actor.visible = _args.has("hero")
	if _lv.world.dungeon_view != null:
		_lv.player_ctrl.enter_interior(null)
		_lv.world.dungeon_view.follow(eye, false, 0.0)
	_cam.global_position = eye
	if eye.distance_to(look) > 0.05:
		_cam.look_at(look, Vector3.UP)
	for i in 8:
		_cam.make_current()
		await process_frame
	await _save(nm.split(" ")[0])
	if nm.contains(" "):
		print("dungeon_frames: ", nm)


func _face_open(b: Dictionary, at: Vector3i) -> void:
	# he looks the way the longest sight runs
	var best := 0.0
	var yaw := 0.0
	for i in 24:
		var a := TAU * i / 24.0
		var d := 4.0
		while d < 200.0 and _open(b, Vector3(at) + Vector3(sin(a) * d, 22.0, cos(a) * d)):
			d += 2.0
		if d > best:
			best = d
			yaw = a
	var act := _lv.player_actor
	act.face_yaw = yaw
	act.rotation.y = yaw
	_lv.player_ctrl.set("cam_yaw", wrapf(yaw + PI, -PI, PI))


func _open_near(b: Dictionary, p: Vector3, d: float) -> Vector3:
	var org := Vector3(b.get("origin", Vector3i.ZERO))
	for i in 16:
		var a := TAU * i / 16.0
		var q := p + Vector3(sin(a) * d, 0.3, cos(a) * d)
		var v := _lv.world.site_dungeons.world_cell(SLOT, q) + org
		var pv := _lv.world.site_dungeons.world_cell(SLOT, p) + org
		if _open(b, v + Vector3(0, 6, 0)) and _open(b, v + Vector3(0, 24, 0)) and not _open(b, v - Vector3(0, 7, 0)) and _sight(b, v + Vector3(0, 16, 0), pv + Vector3(0, 16, 0)):
			return q
	return p + Vector3(d, 0.3, 0)


func _hero_shot(nm: String, wait := 40) -> void:
	for cl: Node in _lv.find_children("*", "CanvasLayer", true, false):
		if not cl.has_meta(&"was"):
			cl.set_meta(&"was", true)
	if _lv.hud != null:
		_lv.hud.visible = true
	for cl: Node in _lv.hud.find_children("*", "CanvasLayer", true, false) if _lv.hud != null else []:
		(cl as CanvasLayer).visible = true
	_lv.player_actor.visible = true
	_lv.player_ctrl.enter_interior(_lv.world.dungeon_view)
	for i in wait:
		_lv.player_ctrl.cam.make_current()
		await process_frame
	await _save(nm)


func _save(nm: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_jpg("%s/%s.jpg" % [_out, nm], 0.92)
	if _args.has("perf"):
		print("dungeon_frames: perf %s draws %d prims %d" % [nm, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
