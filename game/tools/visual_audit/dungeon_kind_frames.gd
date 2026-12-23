extends SceneTree
## Lane dungeons: every site dungeon kind photographed where the player meets it, in the living valley (region on,
## seed 1, 1920x1080, High). The kind's plan stands in slot 1 through ValleySiteDungeons' own mount, so the mesh,
## materials, lights, mood, water and occupants are the game's.
##   godot --path game --script res://tools/visual_audit/dungeon_kind_frames.gd -- out=<dir> [kinds=barrow,cave]
##       [seed=4242] [tier=3] [biome=<id>] [level=-1 (each level that has something to show)] [shots=entry,hall,...]
##       [hud] [rows (every room of the level)] [perf]
##       a dungeon laid out by hand by its id: kinds=borrowed_supper,widows_light (docs/cloud/db/HANDMADE.md)
##   walk=<s>  instead: the hero walks the level by the move and attack actions (no teleports after the entry), room by
##       room toward the deepest, fighting what comes within reach; a frame at each new room, fight and trap.
##       kinds=home walks the barrow of slot 0 itself.
##   kinds=all: every kind of the theme's own table, each in the biome its family table loves best.
##   shots=bossface: the boss met face to face from the hero's lens, HUD on: a film of its wind-ups, then the same with
##       two thirds and one third of its health (its phases, the room taking part). The hero's health is kept up.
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
	if kinds == ["all"]:
		kinds = (SiteDungeonPlanner.theme_kinds().get("kinds", {}) as Dictionary).keys()
	for k: String in kinds:
		if k == "home":
			SettlementEntrances.of(_lv)
			_lv.world.teleport_player(_lv.player_actor, _lv.world.dungeon_entry(0).origin)
			_lv.apply_site_mood()
			await _frames(30)
			var dr := _lv.world.get("_dungeon_root") as Node3D        # what stands there: a barrow with no walls has been photographed
			var parts := dr.find_children("BatchedStaticMesh*", "MeshInstance3D", true, false)
			var shown := parts.filter(func(m: Node) -> bool: return (m as MeshInstance3D).is_visible_in_tree())
			print("HOME barrow: %d pieces, %d shown, root at %s, lens cull %d" % [parts.size(), shown.size(), dr.global_position, _lv.player_ctrl.cam.cull_mask])
			for m: MeshInstance3D in parts.slice(0, 3):
				print("  ", m.name, " layers ", m.layers, " box ", m.global_transform * m.get_aabb(), " range ", m.visibility_range_begin, "..", m.visibility_range_end, " mat ", m.get_surface_override_material(0))
			if _args.has("shots") and String(_args.shots).contains("third"):
				var bl: Dictionary = _lv.world.dungeon_built
				var way := {}
				for c: Dictionary in (bl.plan as Object).get("corridors"):
					if not bool(c.is_stair):
						var mz := Vector3((c.lo.x + c.hi.x) / 2, c.floor_y, (c.lo.z + c.hi.z) / 2)
						way = {a = Vector3(c.lo.x, c.floor_y, mz.z), b = Vector3(c.hi.x, c.floor_y, mz.z)} if int(c.axis) == 0 else {a = Vector3(mz.x, c.floor_y, c.lo.z), b = Vector3(mz.x, c.floor_y, c.hi.z)}
				await _thirds(_lv.world.dungeon_bestiary, bl.volume, "hero_room", way, "home")
				continue
			await _walk(_lv.world.dungeon_built, 0, "home", float(_args.get("walk", "120")))
			continue
		await _kind(k)
	print("dungeon_frames: done")
	OS.kill(OS.get_process_id())


func _sid() -> String:
	return String(_lv.world.site_dungeons.site_for_slot(SLOT).get("site_id", ""))


func _kind(kind: String) -> void:
	var sd := _lv.world.site_dungeons
	var sid := _sid()
	var seed := int(_args.get("seed", "4242"))
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = seed, kind = kind,
		tier = int(_args.get("tier", "3")), biome = String(_args.get("biome", HOME.get(kind, _home_of(kind))))})
	if SitePreset.ids().has(kind):                    # kinds=borrowed_supper: a dungeon laid out by hand (docs/cloud/db/HANDMADE.md)
		rec["preset"] = kind
	var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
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
		if _args.has("walk"):
			await _walk(sd.state(SLOT).built, SLOT, "%s_L%d" % [kind, lv], float(_args.walk))
			continue
		await _level(kind, lv, nl, want, seen)


## Kinds newer than HOME: a biome of the family that bears them most.
static func _home_of(kind: String) -> String:
	const BY_FAMILY := {volcanic = "ashlands", wetland = "fen", tropical = "jungle", cold = "taiga", highland = "alpine", dark = "witchwood",
		arcane = "witchwood", arid = "badlands", hot = "savanna", subterranean = "karst", coastal = "river_delta", temperate = "temperate_meadow"}
	var bias: Dictionary = SiteDungeonPlanner.theme_kinds().get("family_kind_bias", {})
	var best := "temperate"
	var bw := 0.0
	for f: String in bias:
		var w := float((bias[f] as Dictionary).get(kind, 0.0))
		if w > bw and BY_FAMILY.has(f):
			bw = w
			best = f
	return String(BY_FAMILY[best])


## The boss from the hero's own lens, 4.5 m off: wind-ups at full health, then in each later phase.
func _boss_face(b: Dictionary, st: Dictionary, tag: String) -> void:
	var bl := st.get("boss") as DbBossLive
	if bl == null or bl.boss_rec().is_empty():
		print("dungeon_frames: NO BOSS in ", tag)
		return
	var rec := bl.boss_rec()
	var a := _lv.player_actor
	var ai: MonsterAI = rec.ai
	print("BOSS %s: %s, body %s, hp %.0f, room %s" % [tag, rec.display_name, rec.species, ai.max_hp, bl.card.get("room", "")])
	_lv.world.teleport_player(a, _open_near(b, _rec_pos(rec), 4.5))
	_lv.player_ctrl.set_view(&"fp" if String(_args.get("view", "tp")) == "fp" else &"tp")
	for part: Array in [["full", 1.0], ["phase2", 0.6], ["phase3", 0.28]]:
		if float(part[1]) < 1.0:
			ai.hp = ai.max_hp * float(part[1])
			bl.on_hit({"target_id": bl.boss_id, "slot": _lv.local_slot})
		for i in int(_args.get("film", "7")):
			a.vitals.hp = a.vitals.max_hp
			var p := _rec_pos(rec)
			a.face_yaw = atan2(p.x - a.global_position.x, p.z - a.global_position.z)
			_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
			await _hero_shot("%s_bossface_%s_%d" % [tag, part[0], i], 10)
			await create_timer(0.35).timeout
	_lv.player_ctrl.set_view(&"tp")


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
	if want.has("third") and st.bestiary != null:
		var way := {}
		for e: Dictionary in st.plan.levels[lv].edges:
			if bool(e.get("main", false)) and String(e.kind) == "open" and (e.path[0] as Vector3i).y == (e.path[1] as Vector3i).y:
				way = {a = Vector3(e.path[0]), b = Vector3(e.path[1])}
				break
		await _thirds(st.bestiary, b.volume, boss_id, way, tag)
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
	if want.has("bossface") and boss_id != "":
		await _boss_face(b, st, tag)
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
	if eye != Vector3.INF:                       # a level look with a little floor: the room, its roof and its galleries
		look = Vector3(look.x, fy + 27.0, look.z)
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


## Fights from the lens behind him (third person): in the passage `way` {a, b} (volume cells), in the first pack's room
## and in the boss's. Where the lens comes to rest is written out: 4.0 m behind him when nothing pulls it in.
func _thirds(best: DungeonBestiary, vol: VoxelVolume, boss_id: String, way: Dictionary, tag: String) -> void:
	var picks := {}
	for rec: Dictionary in best.occupants:
		if not bool(rec.alive) or bool(rec.get("lurk", false)):
			continue
		var k := "boss" if boss_id != "" and String(rec.get("room_id", "")) == boss_id else "hall"
		if not picks.has(k):
			picks[k] = rec
	if not way.is_empty() and picks.has("hall"):
		var a: Vector3 = way.a
		var z: Vector3 = way.b
		var d := (z - a).normalized()
		var m := (a + z) * 0.5
		await _duel(best, picks.hall, m - d * 16.0, m + d * 18.0, tag + "_third_way")
	for k: String in ["hall", "boss"]:
		if not picks.has(k):
			continue
		var c := Vector3(best.occupants[best.occupants.find(picks[k])].home if k == "hall" else picks[k].cell)
		var from := c + Vector3(38, 0, 0)
		for n in 16:                                     # where a man can stand 2.4 m off it
			var ang := TAU * n / 16.0
			var q := c + Vector3(sin(ang), 0.0, cos(ang)) * 38.0
			if vol.get_voxel(int(q.x), int(q.y) + 8, int(q.z)) == 0 and vol.get_voxel(int(q.x), int(q.y) + 24, int(q.z)) == 0 and vol.get_voxel(int(q.x), int(q.y) - 1, int(q.z)) != 0:
				from = q
				break
		await _duel(best, picks[k], from, c, "%s_third_%s" % [tag, k])


func _duel(best: DungeonBestiary, rec: Dictionary, hero: Vector3, foe: Vector3, nm: String) -> void:
	rec.cell = foe
	(rec.ai as MonsterAI).cell_pos = foe
	var a := _lv.player_actor
	_lv.world.teleport_player(a, best.cell_to_world(hero + Vector3(0.5, 0.4, 0.5)))
	await _frames(4)
	var to := best.cell_to_world(foe) - a.global_position
	a.face_yaw = atan2(to.x, to.z)
	a.rotation.y = a.face_yaw
	_lv.player_ctrl.set_view(&"tp")
	_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
	await _hero_shot(nm, 24)
	if _args.has("blows"):                       # three strokes from behind him and three from his own eyes, as they land
		for v: StringName in [&"tp", &"fp"]:
			_lv.player_ctrl.set_view(v)
			await _frames(20)
			for n in 3:
				var at := best.cell_to_world(rec.cell) - a.global_position
				a.face_yaw = atan2(at.x, at.z)
				_lv.player_ctrl.set("cam_yaw", wrapf(a.face_yaw + PI, -PI, PI))
				Input.action_press(&"attack")
				await _frames(3)
				Input.action_release(&"attack")
				await create_timer(0.17).timeout
				await _save("%s_blow_%s%d" % [nm, v, n])
				await create_timer(0.55).timeout
			print("BLOWS %s %s: foe alive %s hp %s" % [nm, v, rec.alive, (rec.ai as MonsterAI).hp])
		_lv.player_ctrl.set_view(&"tp")
	print("LENS %s: %.2f m from his shoulders, foe %s %.1f m off" % [nm, _lv.player_ctrl.cam.global_position.distance_to(a.global_position + Vector3.UP * 1.4),
		String(rec.species), best.cell_to_world(rec.cell).distance_to(a.global_position)])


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


func _to_vox(b: Dictionary, slot: int, w: Vector3) -> Vector3:
	var off: Vector3 = b.get("local_off", Vector3.ZERO) if slot == 0 else _lv.world.site_dungeons.state(slot).local_off
	return (w - ValleyWorld.dungeon_origin(slot)) * 16.0 - off


func _to_world(b: Dictionary, slot: int, v: Vector3) -> Vector3:
	var off: Vector3 = b.get("local_off", Vector3.ZERO) if slot == 0 else _lv.world.site_dungeons.state(slot).local_off
	return ValleyWorld.dungeon_origin(slot) + (v + off) / 16.0


## Every place a body can walk to from `from` on a 4-voxel grid: {cell: [parent cell, floor height]}.
func _flood(b: Dictionary, from: Vector3) -> Dictionary:
	var vol: VoxelVolume = b.volume
	var sz := vol.get_size()
	var floor_of := func(x: int, z: int, y0: int) -> int:
		if x < 4 or z < 4 or x >= sz.x - 4 or z >= sz.z - 4:
			return -1
		for y in range(mini(y0 + 5, sz.y - 30), maxi(y0 - 7, 1), -1):
			if vol.get_voxel(x, y, z) == 0 and vol.get_voxel(x, y - 1, z) != 0:
				for q: Vector2i in [Vector2i(5, 0), Vector2i(-5, 0), Vector2i(0, 5), Vector2i(0, -5), Vector2i.ZERO]:
					if vol.get_voxel(clampi(x + q.x, 0, sz.x - 1), y + 9, clampi(z + q.y, 0, sz.z - 1)) != 0 or vol.get_voxel(clampi(x + q.x, 0, sz.x - 1), y + 24, clampi(z + q.y, 0, sz.z - 1)) != 0:
						return -1
				return y
		return -1
	var start := Vector2i(int(from.x) / 4, int(from.z) / 4)
	var out := {start: [start, int(from.y)]}
	var q: Array[Vector2i] = [start]
	var i := 0
	while i < q.size():
		var c := q[i]
		i += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if out.has(n):
				continue
			var y: int = floor_of.call(n.x * 4 + 2, n.y * 4 + 2, int(out[c][1]))
			if y < 0:
				continue
			out[n] = [c, y]
			q.append(n)
	return out


func _walk(b: Dictionary, slot: int, tag: String, seconds: float) -> void:
	var a := _lv.player_actor
	var pc := _lv.player_ctrl
	var org := Vector3(b.get("origin", Vector3i.ZERO))
	for cl: Node in _lv.find_children("*", "CanvasLayer", true, false):
		pass
	pc.enter_interior(_lv.world.dungeon_view)
	pc.call(&"set_view", &"tp")
	_lv.action_select_weapon_slot(1)
	var rooms := {}
	if slot == 0:
		for id: Variant in (b["plan"] as DungeonGrammar.Plan).rooms:
			var r: Dictionary = b["plan"].rooms[id]
			rooms[String(id)] = Vector3((r.lo.x + r.hi.x) * 0.5, r.lo.y, (r.lo.z + r.hi.z) * 0.5)
	else:
		for id: String in b.rooms:
			rooms[id] = Vector3(b.rooms[id].centre as Vector3i) - org
	var t_end := Time.get_ticks_msec() + int(seconds * 1000.0)
	var been := {}
	var n := 0
	var fights := 0
	var last_fight_shot := 0
	while Time.get_ticks_msec() < t_end:
		var here := _to_vox(b, slot, a.global_position)
		var fl := _flood(b, here)
		# the nearest room not yet seen
		var goal := ""
		var gd := INF
		for id: String in rooms:
			if been.has(id):
				continue
			var c := Vector2i(int(rooms[id].x) / 4, int(rooms[id].z) / 4)
			if not fl.has(c):
				continue
			var steps := 0
			var p := c
			while fl[p][0] != p:
				p = fl[p][0]
				steps += 1
			if steps < gd:
				gd = steps
				goal = id
		if goal == "":
			print("dungeon_walk: %s nothing more to reach (%d of %d rooms)" % [tag, been.size(), rooms.size()])
			break
		var path: Array[Vector2i] = []
		var at := Vector2i(int(rooms[goal].x) / 4, int(rooms[goal].z) / 4)
		while fl[at][0] != at:
			path.push_front(at)
			at = fl[at][0]
		var ok := true
		var pi := 0
		var stuck_t := Time.get_ticks_msec()
		var stuck_p := a.global_position
		while pi < path.size() and Time.get_ticks_msec() < t_end:
			var tgt := _to_world(b, slot, Vector3(path[pi].x * 4 + 2, float(fl[path[pi]][1]), path[pi].y * 4 + 2))
			var foe := Vector3.INF
			var best: DungeonBestiary = _lv._dungeon_foes()
			if best != null:
				for r_v: Variant in best.get_lock_on_candidates(_lv.local_slot, false):
					var f: Vector3 = (r_v as Dictionary).get("feet", (r_v as Dictionary).get("point", Vector3.INF))
					if bool((r_v as Dictionary).get("valid", false)) and f.distance_to(a.global_position) < 2.6 and f.distance_to(a.global_position) < foe.distance_to(a.global_position):
						foe = f
			if foe != Vector3.INF:
				var df := foe - a.global_position
				pc.set("cam_yaw", wrapf(atan2(df.x, df.z) + PI, -PI, PI))
				a.face_yaw = atan2(df.x, df.z)
				Input.action_release(&"move_forward")
				if Vector2(df.x, df.z).length() > 1.4:
					Input.action_press(&"move_forward")
				Input.action_press(&"attack")
				await _frames(4)
				Input.action_release(&"attack")
				await create_timer(0.3).timeout
				fights += 1
				stuck_t = Time.get_ticks_msec()
				if Time.get_ticks_msec() - last_fight_shot > 5000:
					last_fight_shot = Time.get_ticks_msec()
					n += 1
					await _save("%s_walk_%02d_fight" % [tag, n])
				continue
			var d := tgt - a.global_position
			d.y = 0.0
			if d.length() < 0.35:
				pi += 1
				continue
			var ahead := path[mini(pi + 5, path.size() - 1)]
			var look := _to_world(b, slot, Vector3(ahead.x * 4 + 2, 0, ahead.y * 4 + 2)) - a.global_position
			var yaw := atan2(d.x, d.z)
			pc.set("cam_yaw", wrapf(lerp_angle(float(pc.get("cam_yaw")), yaw + PI, 0.25), -PI, PI))
			if absf(angle_difference(float(pc.get("cam_yaw")), yaw + PI)) < 0.5:
				Input.action_press(&"move_forward")
			else:
				Input.action_release(&"move_forward")
			await process_frame
			if Time.get_ticks_msec() - stuck_t > 2500:
				if a.global_position.distance_to(stuck_p) < 0.4:
					pi = mini(pi + 3, path.size())
					var act := &"move_right" if n % 2 == 0 else &"move_left"
					Input.action_press(act)
					await create_timer(0.4).timeout
					Input.action_release(act)
					ok = false
				stuck_t = Time.get_ticks_msec()
				stuck_p = a.global_position
			if look == Vector3.INF:
				break
		Input.action_release(&"move_forward")
		been[goal] = true
		await create_timer(0.35).timeout
		n += 1
		await _save("%s_walk_%02d_%s" % [tag, n, goal])
		print("dungeon_walk: %s room %s clean=%s hp=%.0f" % [tag, goal, ok, a.vitals.hp])
	Input.action_release(&"move_forward")
	print("dungeon_walk: %s rooms %d of %d, %d swings, hp %.0f" % [tag, been.size(), rooms.size(), fights, a.vitals.hp])


func _save(nm: String) -> void:
	if DisplayServer.get_name() == "headless":              # a dry run: every place found and stood at, no picture
		print("dungeon_frames: DRY %s" % nm)
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_jpg("%s/%s.jpg" % [_out, nm], 0.92)
	if _args.has("perf"):
		var ms: Array[float] = []                    # 120 frames as they stand, no vsync: what a frame costs here
		for i in 120:
			var t0 := Time.get_ticks_usec()
			await process_frame
			ms.append((Time.get_ticks_usec() - t0) / 1000.0)
		ms.sort()
		print("dungeon_frames: frame %s p50 %.1f ms p95 %.1f ms worst %.1f ms at %s" % [nm, ms[60], ms[114], ms[119], root.size])
		print("dungeon_frames: perf %s draws %d prims %d" % [nm, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
