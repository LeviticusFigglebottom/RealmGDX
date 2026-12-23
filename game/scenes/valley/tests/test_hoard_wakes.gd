extends SceneTree
## Whoever opens a hoard wakes the one who keeps it (DungeonBestiary.rouse_keeper; ValleySiteDungeons calls it).
## In the barrow, on the rules alone:
##   HW1  the leader sleeps with the hero near by behind a wall, out of his hearing, and goes on sleeping while nothing is opened
##   HW2  the hoard is opened: one `stirring` at once, from him; then he turns to the robber; no blow for ROUSE_S; then he is awake
##   HW3  a second call while he rises, or when he is up, does nothing; a dead keeper and one too far off do not wake
##   HW4  a save made while he rises holds him awake; loaded, nothing stirs a second time
##   HW5  a blow in the pause ends it: he is awake at once
## In the living valley (region on, seed 1), a site level's own reward, by the player's use of it:
##   HW6  the first opening rouses the first body of the pack that lives in that room; the second opening rouses nobody
## Plant (`-- plant=asleep`): nobody is called when the hoard is opened; HW2 and HW6 must go red.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_hoard_wakes.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const DT := 1.0 / 30.0

var _passed := 0
var _failed := 0
var _plant := ""
var _cries: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			_plant = a.substr(6)
	create_timer(1200.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1200 s")
		quit(2))
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String) -> void:
	_passed += 1 if cond else 0
	_failed += 0 if cond else 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", gid, what])


func _run() -> void:
	_barrow()
	await _site()
	print("SUMMARY: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


# ------------------------------------------------------------------ the barrow's rules

func _new_barrow(holder: Node3D, main: Dictionary) -> DungeonBestiary:
	var best := Rig.bestiary(holder, main, false)
	best.stirring.connect(func(id: String, _at: Vector3) -> void: _cries.append(id))
	return best


func _leader(best: DungeonBestiary) -> Dictionary:
	for rec: Dictionary in best.occupants:
		if bool(rec.leads):
			return rec
	return {}


## A place behind a wall where `rec` has no way of knowing of the hero: 5 to 9 m off and the way round longer than it
## listens (DungeonBestiary._knows_of), else a little beyond its hearing, still within the reach of its hoard.
func _behind_wall(best: DungeonBestiary, rec: Dictionary, reach: Dictionary) -> Vector3:
	var me := Vector3(rec.cell)
	var pick := Vector3.INF
	var err := INF
	for c: Vector3i in reach:
		if posmod(c.x, 4) != 0 or posmod(c.z, 4) != 0 or absf(c.y - me.y) > 8.0:
			continue
		var d := Vector2(c.x - me.x, c.z - me.z).length() / 16.0
		var near := d <= DungeonBestiary.WAKE_M + 0.5
		if d < 5.0 or d > DungeonBestiary.KEEPS_M - 0.5:
			continue
		var e := absf(d - 6.7) + (100.0 if near and d > DungeonBestiary.WAKE_M else (10.0 if not near else 0.0))
		if e >= err or not best.wall_between(me, Vector3(c)):
			continue
		if near and DungeonPaths.length_of(best.paths.way(me, Vector3(c))) / 16.0 <= DungeonBestiary.WAKE_M * DungeonBestiary.WAY_ROUND + 1.0:
			continue
		err = e
		pick = Vector3(c)
	return best.cell_to_world(pick) if pick.is_finite() else pick


## Runs `secs`; returns {woke: seconds until awake (-1 never), blow: true when he began a blow before that, turned: his
## yaw is on the hero at the end}.
func _watch(best: DungeonBestiary, rec: Dictionary, hero: RigActor, secs: float) -> Dictionary:
	var out := {woke = -1.0, blow = false, hurt = 0.0, turned_s = -1.0}
	var t := 0.0
	while t < secs:
		var r := best.tick_combat(DT, Rig.rows(hero))
		t += DT
		out.hurt = float(out.hurt) + float(r.get("player_damage_applied", 0.0))
		var to := best.world_to_cell(hero.global_position) - Vector3(rec.cell)
		if float(out.turned_s) < 0.0 and absf(angle_difference(float(rec.yaw), atan2(to.x, to.z))) < 0.1:
			out.turned_s = t
		if bool(rec.awake) and float(out.woke) < 0.0:
			out.woke = t
		if float(out.woke) < 0.0 and (float(rec.hold_t) > 0.0 or float(rec.attack_t) >= 0.0):
			out.blow = true
	return out


func _barrow() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var main := Rig.build()
	var best := _new_barrow(holder, main)
	var rec := _leader(best)
	if rec.is_empty():
		_ok("HW1", false, "the barrow has no leader")
		return
	Rig.freeze_others(best, [String(rec.id)])
	var hero := Rig.hero(holder, 0, 7001)
	var at := _behind_wall(best, rec, main.reach)
	if not at.is_finite():
		_ok("HW1", false, "no place behind a wall near the leader that he does not hear")
		return
	hero.global_position = at
	rec.yaw = float(rec.yaw) + PI if absf(angle_difference(float(rec.yaw), atan2(at.x - best.cell_to_world(rec.cell).x, at.z - best.cell_to_world(rec.cell).z))) < 1.0 else float(rec.yaw)
	var off := at.distance_to(best.cell_to_world(rec.cell))
	var w0 := _watch(best, rec, hero, 3.0)
	_ok("HW1", float(w0.woke) < 0.0 and _cries.is_empty(), "%s sleeps, the hero %.1f m off behind a wall (3 s)" % [rec.id, off])

	var who := best.rouse_keeper(0, at) if _plant != "asleep" else ""
	var said := _cries.duplicate()
	var again := best.rouse_keeper(0, at) if _plant != "asleep" else ""
	var mid := _watch(best, rec, hero, 1.0)
	var saved := best.capture_state()
	var w1 := _watch(best, rec, hero, 3.0)
	var woke := 1.0 + float(w1.woke) if float(w1.woke) >= 0.0 else -1.0
	_ok("HW2", who == String(rec.id) and said == [who] and float(mid.woke) < 0.0 and not bool(mid.blow) and not bool(w1.blow) and float(mid.turned_s) >= DungeonBestiary.ROUSE_TURN_S - 0.1
			and woke >= DungeonBestiary.ROUSE_S - 0.1 and woke <= DungeonBestiary.ROUSE_S + 0.4,
		"opened: heard %s at once, he turned after %.2f s, was up after %.2f s, a blow before that: %s" % [str(said), float(mid.turned_s), woke, bool(mid.blow) or bool(w1.blow)])
	var late := best.rouse_keeper(0, at)
	var was_alive := bool(rec.alive)
	rec.alive = false
	var dead := best.rouse_keeper(0, at)
	rec.alive = was_alive
	rec.awake = false
	rec.hurt_by_slot = -1
	var far := best.rouse_keeper(0, best.cell_to_world(rec.cell) + Vector3(DungeonBestiary.KEEPS_M + 1.0, 0.0, 0.0))
	_ok("HW3", again == "" and late == "" and dead == "" and far == "" and _cries.size() == (0 if _plant == "asleep" else 1), "not twice (%s, %s), not the dead (%s), not from too far (%s)" % [again, late, dead, far])

	_cries.clear()
	var best2 := _new_barrow(holder, main)
	var err := best2.restore_state(saved)
	var rec2 := best2.find(String(rec.id))
	Rig.freeze_others(best2, [String(rec.id)])
	var w2 := _watch(best2, rec2, hero, 0.5)
	_ok("HW4", err == "" and float(w2.woke) >= 0.0 and _cries.is_empty(), "loaded as he rose: %s up after %.2f s, %d new sounds %s" % [rec2.get("id", "-"), float(w2.woke), _cries.size(), err])

	var best3 := _new_barrow(holder, main)
	var rec3 := best3.find(String(rec.id))
	Rig.freeze_others(best3, [String(rec.id)])
	best3.rouse_keeper(0, at)
	best3._damage_occupant(rec3, 1.0, "slash", 0, Vector3.FORWARD, 0, "test")
	best3.tick_combat(DT, Rig.rows(hero))
	_ok("HW5", bool(rec3.awake) and float(rec3.rouse_t) < 0.0, "struck in the pause he is up at once")
	root.remove_child(holder)
	holder.free()


# ------------------------------------------------------------------ a site level

func _site() -> void:
	OS.set_environment("REALM_REGION", "1")
	var base := OS.get_user_data_dir().path_join("test_hoard_wakes")
	DirAccess.make_dir_recursive_absolute(base)
	var lv := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	var vw: ValleyWorld = lv.world
	if vw == null or vw.region == null:
		_ok("HW6", false, "the valley is up with the region on")
		return
	var tried := 0
	for e: Dictionary in vw.region.design.entrances:
		var slot := int(e["slot"])
		if vw.ensure_dungeon(slot, vw.roster_spec(slot)) == null or vw.site_dungeons == null:
			continue
		# every level of the place: in the made ones the hoards lie below the first
		for lvl in ((vw.site_dungeons.state(slot).plan as Dictionary).levels as Array).size():
			if vw.site_dungeon_slot(slot, lvl) == null:
				continue
			tried += 1
			if _reward_of(vw.site_dungeons, slot, lv.local_slot):
				await _down(lv)
				return
	# none of this country's own sites keeps a pack by its hoard: one that does is laid in the first of them
	var at := int((vw.region.design.entrances[0] as Dictionary)["slot"])
	var sid := String(vw.site_dungeons.site_for_slot(at).get("site_id", "")) if vw.site_dungeons != null else ""
	var plans: Dictionary = lv.session.site_dungeon_roster.get("plans_by_site_id", {})
	for n in 24 if plans.has(sid) else 0:
		var kind: String = ["barrow", "warren", "mine", "crypt"][n % 4]
		var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = 4242 + n, kind = kind, tier = 2})
		plans[sid] = SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
		vw.site_dungeons.unmount(at)
		if vw.site_dungeons.mount(at, vw.get(&"_dungeon_root") as Node3D, ValleyWorld.dungeon_origin(at) - ValleyWorld.dungeon_origin(0), 0) == null:
			continue
		tried += 1
		if _reward_of(vw.site_dungeons, at, lv.local_slot):
			await _down(lv)
			return
	_ok("HW6", false, "no reward with a pack in its room on the first level of %d sites" % tried)


func _down(lv: LivingValley) -> void:
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await process_frame


## The first reward of the level in `slot` with a pack in its room, used; false when it has none.
func _reward_of(sd: ValleySiteDungeons, slot: int, player_slot: int) -> bool:
	var st := sd.state(slot)
	var best: Variant = st.get("bestiary", null)
	if not (best is DungeonBestiary):
		return false
	var mps: Dictionary = (st.built as Dictionary).get("mission_points", {})
	var ids := mps.keys()
	ids.sort()
	for id: String in ids:
		if not id.begins_with("reward:"):
			continue
		var room := String((mps[id] as Dictionary).get("room", ""))
		for rec: Dictionary in (best as DungeonBestiary).occupants:
			if String(rec.room_id) == room and String(rec.id).ends_with("#0") and bool(rec.alive) and not bool(rec.lurk) and not rec.has("db_boss"):
				_use(sd, slot, id, best as DungeonBestiary, rec, player_slot)
				return true
	return false


func _use(sd: ValleySiteDungeons, slot: int, id: String, best: DungeonBestiary, rec: Dictionary, player_slot: int) -> void:
	var heard: Array[String] = []
	best.stirring.connect(func(who: String, _at: Vector3) -> void: heard.append(who))
	if _plant == "asleep":
		best.occupants.erase(rec)
	var r1 := sd.use_point(slot, id, player_slot)
	var first := heard.duplicate()
	rec["rouse_t"] = -1.0           # (as if he had been left in peace since: the second opening is the one asked about)
	var r2 := sd.use_point(slot, id, player_slot)
	_ok("HW6", bool(r1.ok) and first == [String(rec.id)] and heard.size() == 1, "%s in slot %d (%s): opened %s, woke %s; opened again %s, %d more" % [id, slot, String(rec.room_id), bool(r1.ok), str(first), bool(r2.ok), heard.size() - first.size()])
