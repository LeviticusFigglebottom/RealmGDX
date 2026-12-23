extends SceneTree
## Can the lord of a dungeon laid out by hand be shot dead from another room? A hero stands still at the nearest place of
## each other room from which an arrow has a clear way to the boss's place, and shoots him by the game's own arrows, one
## each EVERY_S; everything else is the living valley's own step. Printed for each place: how it ends.
##   godot --headless --fixed-fps 60 --path game --script res://world/dungeons/tools/boss_bow_bot.gd -- [--only=last_shift] [--cap=240]
## Plant (`--plant=pinned`): the boss cannot leave his place: he must fall.
## Not a player's: he is set down there, does not move, draws without tiring and is kept whole (what strikes him is counted).

const EVERY_S := 1.6
const SPEED := 42.0
const DAMAGE := 22.0
const IDS := ["borrowed_supper", "last_shift", "drowned_choir", "widows_light"]

var lv: LivingValley
var vw: ValleyWorld
var sd: ValleySiteDungeons
var slot := -1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	create_timer(6000.0, true, false, true).timeout.connect(func() -> void:
		print("BOW watchdog")
		quit(2))
	_run.call_deferred()


func _arg(n: String, d: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % n):
			return a.substr(n.length() + 3)
	return d


func _phys(n: int) -> void:
	for _i in n:
		await physics_frame


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("bow_bot")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	lv.quick_save_base = tmp.path_join("quick.rlmsav")
	root.add_child(lv)
	await _phys(10)
	vw = lv.world
	vw.arrival_timeout_s = 280.0
	slot = int((vw.region.design.entrances as Array)[0]["slot"])
	vw.ensure_dungeon(slot, vw.roster_spec(slot))
	sd = vw.site_dungeons
	var only := Array(_arg("only", "").split(",", false))
	var rows := 0
	for id: String in IDS:
		if only.is_empty() or only.has(id):
			rows += await _place(id)
	print("BOW done rows=%d" % rows)
	quit(0 if rows > 0 else 1)


func _mount(id: String) -> Dictionary:
	var roster: Dictionary = lv.session.ensure_site_dungeon_roster(vw.region.design.plan)
	var sid := ""
	for k: Variant in (roster.slots_by_site_id as Dictionary):
		if int(roster.slots_by_site_id[k]) == slot:
			sid = String(k)
	var plan := SitePresetProof.plan_for(id)
	plan["site_id"] = sid
	var kept := SiteDungeonSave.of(lv.session)      # the one before was slain in this very save, and his house has its own life after
	(kept.after.get("sites", {}) as Dictionary).erase(sid)
	# (into the roster the session keeps: ensure_* may hand out a copy laid over it)
	for holder: Dictionary in [roster, lv.session.site_dungeon_roster]:
		(holder.plans_by_site_id as Dictionary)[sid] = plan
		holder.erase("after_base")
	sd._drain(slot)
	sd.unmount(slot)
	((kept.shared.get(sid, {}) as Dictionary).get("packs_slain", []) as Array).clear()
	var stands: Dictionary = sd.site_for_slot(slot).get("plan", {})
	print("BOW     asked for %s, the slot gives %s" % [id, String(stands.get("preset", stands.get("kind", "?")))])
	var level := int(DbBossBook.boss_pack(plan).get("level", 0))
	sd.prefetch(slot, level)
	sd._drain(slot)
	var n: Node3D = sd.mount(slot, vw._dungeon_root, ValleyWorld.dungeon_origin(slot) - ValleyWorld.dungeon_origin(0), level)
	return sd.state(slot) if n != null else {}


func _sees(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return vw.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _place(id: String) -> int:
	var st := _mount(id)
	await _phys(6)
	if st.is_empty() or not (st.get("boss", null) is DbBossLive):
		print("BOW %s: no level or no boss" % id)
		return 0
	var room := String((st.boss as DbBossLive).card.room)
	var best := st.bestiary as DungeonBestiary
	var him := best.cell_to_world(Vector3((st.boss as DbBossLive).boss_rec().cell))
	var by_room := {}
	for i: int in best.paths.graph.get_point_ids():
		var w := best.cell_to_world(best.paths.graph.get_point_position(i))
		var d := w.distance_to(him)
		if d > 40.0 or not _sees(w + Vector3(0.0, 1.34, 0.0), him + Vector3(0.0, 1.1, 0.0)):
			continue
		var r := sd.room_at(slot, w)
		if r == "" or r == room:
			continue
		if not by_room.has(r) or d < float(by_room[r][1]):
			by_room[r] = [w, d]
	print("BOW %s: %s in %s, seen from %s" % [id, String((st.boss as DbBossLive).card.name), room, by_room])
	var n := 0
	var from := Array(_arg("from", "").split(",", false))       # (after a death the next mount finds no boss: one place a run)
	for r2: String in by_room:
		if not from.is_empty() and not from.has(r2):
			continue
		st = _mount(id)                         # each time a whole level and a whole boss
		await _phys(6)
		await _shoot(id, r2, st, by_room[r2][0])
		n += 1
	return n


func _shoot(id: String, from_room: String, st: Dictionary, at: Vector3) -> void:
	var live := st.boss as DbBossLive
	var best := st.bestiary as DungeonBestiary
	var rec := live.boss_rec()
	var a := lv.player_actor
	lv._in_dungeon = true
	vw.teleport_player(a, at + Vector3(0.0, 0.1, 0.0))
	await _phys(30)
	var home := Vector3(rec.cell)
	var ai: MonsterAI = rec.ai
	var cap := float(_arg("cap", "240"))
	var t := 0.0
	var next := 0.0
	var shots := 0
	var in_sight := 0
	var looks := 0
	var nearest := INF
	var came := -1.0
	var struck := 0
	var farthest := 0.0
	var last_hp := ai.hp
	var hits := 0
	var last_hit_t := 0.0
	var ends := {}
	while t < cap and bool(rec.alive):
		await physics_frame
		t += 1.0 / 60.0
		if _arg("plant", "") == "pinned":
			rec.cell = home
		if a.vitals.hp < a.vitals.max_hp:
			struck += 1
		a.vitals.hp = a.vitals.max_hp
		var bw := best.cell_to_world(Vector3(rec.cell))
		var d := bw.distance_to(a.global_position)
		nearest = minf(nearest, d)
		farthest = maxf(farthest, Vector3(rec.cell).distance_to(home) / 16.0)
		if came < 0.0 and d < 3.0:
			came = t
		if ai.hp < last_hp:
			hits += 1
			last_hit_t = t
		last_hp = ai.hp
		if t < next:
			continue
		next = t + EVERY_S
		if _arg("why", "") != "":
			_why(best, rec, a.global_position, t)
		looks += 1
		var eye := a.global_position + Vector3(0.0, 1.3, 0.0)
		var chest := bw + Vector3(0.0, 1.1, 0.0)
		if not _sees(eye, chest):
			continue
		in_sight += 1
		shots += 1
		var v := AimSolver.launch_velocity(eye, chest, SPEED, RangedArrowProjectile.GRAVITY)
		var arrow := RangedArrowProjectile.create_launched(eye, v, "arrow", "steel", DAMAGE, -1.0, a.actor_id)
		for rid: RID in lv._player_shot_exclude():
			arrow.exclude_rids.append(rid)
		arrow.impacted.connect(func(h: Dictionary) -> void:
			var k := "%.0f m from the archer" % (h.get("position", eye) as Vector3).distance_to(eye) if String(h.get("target_id", "")) != live.boss_id else "HIM"
			ends[k] = int(ends.get(k, 0)) + 1)
		lv.add_child(arrow)
	print("BOW ROW %s from %s (%.1f m): %s after %.0f s, health %.0f %%, %d shots, %d told (last at %.0f s), in sight %d of %d looks, engaged %s, he went %.1f m from his place, came within 3 m at %.0f s, nearest %.1f m, struck the archer %d times, arrows ended %s" % [
		id, from_room, at.distance_to(best.cell_to_world(home)), "DEAD" if not bool(rec.alive) else "alive", t, 100.0 * ai.hp / maxf(ai.max_hp, 1.0), shots, hits, last_hit_t, in_sight, looks, live.engaged, farthest, came, nearest, struck, ends])


## What holds him where he stands: the way to the archer as the level's bodies know it, and the doors shut on it.
func _why(best: DungeonBestiary, rec: Dictionary, hero_w: Vector3, t: float) -> void:
	var me := Vector3(rec.cell)
	var hero := best.world_to_cell(hero_w)
	var pts := best.paths.way(me, hero, DungeonBestiary._wide(rec))
	var end := pts[-1] if not pts.is_empty() else me
	var free := PackedVector3Array()
	var held := best.paths.shut.duplicate(true)
	if not held.is_empty():
		for k: Variant in held:                  # the same way with every door open, and shut again
			best.paths.open_door(String(k))
		free = best.paths.way(me, hero, DungeonBestiary._wide(rec))
		for k: Variant in held:
			var b: Array = held[k]
			best.paths.shut_door(String(k), b[0], b[1])
	print("BOW WHY %.0f s: he is in %s at %s (floor %.1f m; the archer's %.1f m), state %s awake %s, wall between %s, way %d points %.1f m long ends %.1f m from the archer in %s; with all doors open %.1f m long, ends %.1f m from him; shut: %s" % [
		t, sd.room_at(slot, best.cell_to_world(me)), me.round(), me.y / 16.0, hero.y / 16.0, String((rec.ai as MonsterAI).state), bool(rec.awake),
		best.wall_between(me, hero), pts.size(), DungeonPaths.length_of(pts) / 16.0, end.distance_to(hero) / 16.0, sd.room_at(slot, best.cell_to_world(end)),
		DungeonPaths.length_of(free) / 16.0, (free[-1] if not free.is_empty() else me).distance_to(hero) / 16.0, held.keys()])
