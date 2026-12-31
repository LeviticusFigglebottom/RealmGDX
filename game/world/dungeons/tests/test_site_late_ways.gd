extends SceneTree
## The barrow's road for one who falls (SiteLateWays, SiteHungLoad, the fire on the near bank), in the valley, headless.
##   LW1  before the bridge is turned: a grate over the ladder at both ends, no way through, nothing offered
##   LW2  the hung stones kill who stands under them when they land, and only him; it is kept, and they fall once
##   LW3  planted: nobody under them, nobody hurt
##   LW4  the fire mends him as often as a fire burns, and nobody comes to it
##   LW5  the bridge is turned: the grate opens while he stands there, the ladder goes up beside the mouth and down again
##   LW6  from the mouth to the bank by the ladder is a short walk
##   LW7  come back to: open from the start, the stones lie below
##   LW8  no other place laid out by hand has any of it
## godot --headless --path game --script res://world/dungeons/tests/test_site_late_ways.gd

const SLOT := 1
const ROWS := 11
const WALK := 2.8               # m/s (RigActor.WALK)

var _bad := 0
var _good := 0
var _lv: LivingValley = null
var _sd: ValleySiteDungeons = null
var _plan: Dictionary = {}


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	_good += int(c)
	_bad += int(not c)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 900 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _level(lv: int) -> bool:
	_sd.unmount(SLOT)
	_sd._drain(SLOT)
	var ok := _sd.mount(SLOT, _lv.world.get(&"_dungeon_root") as Node3D, ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), lv) != null
	var best: DungeonBestiary = _sd.state(SLOT).get("bestiary")
	if best != null:
		best.set_physics_process(false)
		best.set_process(false)
	return ok


func _posts() -> SitePostsLive:
	return SitePostsLive.here(_sd.state(SLOT))


## Lets the bodies' clock run on without them, and looks as each frame does.
func _pass(s: float) -> void:
	(_sd.state(SLOT).bestiary as DungeonBestiary).sim_time += s
	_posts().step()


func _way_m(a: Vector3, b: Vector3) -> float:
	var best: DungeonBestiary = _sd.state(SLOT).bestiary
	var way := best.paths.way(best.world_to_cell(a), best.world_to_cell(b), DungeonPaths.TIGHT)
	var m := 0.0
	for i in range(1, way.size()):
		m += way[i].distance_to(way[i - 1]) * 0.0625
	return m if way.size() > 1 else INF


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var dir := OS.get_user_data_dir().path_join("site_late")
	DirAccess.make_dir_recursive_absolute(dir)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.autosave_root = dir.path_join("saves")
	_lv.prefs_dir = dir.path_join("prefs")
	_lv.enable_autosave = false
	root.add_child(_lv)
	await _frames(6)
	await _rows()
	root.remove_child(_lv)
	_lv.free()
	OS.move_to_trash(dir)
	if _good + _bad < ROWS:
		print("  [FAIL] only %d of %d rows ran" % [_good + _bad, ROWS])
		_bad += 1
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)


func _rows() -> void:
	var vw := _lv.world
	vw.ensure_dungeon(0)
	vw.ensure_dungeon(SLOT, vw.roster_spec(SLOT))
	_sd = vw.site_dungeons
	var sid := String(_sd.site_for_slot(SLOT).get("site_id", ""))
	_plan = SitePresetProof.plan_for("last_procession").duplicate(true)
	_plan["site_id"] = sid
	(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = _plan
	ValleySiteDungeons.on_trial = {sid: _plan}
	var save := SiteDungeonSave.of(_lv.session)
	(save.shared as Dictionary).erase(sid)
	var names := SitePreset.names(_plan)
	var W: Dictionary = SiteLateWays.of(_plan)[0]
	var id := String(W.id)

	if not _level(1):
		_ok(false, "LW1 the grave deeps are not mounted")
		return
	var st: Dictionary = _sd.state(SLOT)
	var lines := func() -> int: return (_sd.state(SLOT).lines as Array).filter(func(l: Array) -> bool: return String(l[1]) == id).size()
	var ways := (st.node as Node).find_child("LateWays", true, false) as SiteLateWays
	_ok(bool(st.walk_ok) and ways != null and ways.shut.size() == 1 and int(lines.call()) == 0 and _sd.link_target(SLOT, id).is_empty(),
		"LW1 below: a grate, no ladder to climb, nothing to use (walk %s, ladders %s)" % [str(st.walk_ok), str((st.built.get("ladders", []) as Array).map(func(l: Dictionary) -> String: return String(l.link)))])

	# the stones
	var posts := _posts()
	var best: DungeonBestiary = st.bestiary
	if posts == null or not posts.points.has("load:bale") or not posts.points.has("rest"):
		_ok(false, "LW2 the rope or the fire is not there: %s" % str(posts.points.keys() if posts != null else []))
		return
	var p: Dictionary = posts.points["load:bale"]
	var here: Array = best.occupants.filter(func(r: Dictionary) -> bool: return String(r.pack_key).begins_with("1/%s/" % names.far) if r.has("pack_key") else String(r.id).contains(String(names.far)))
	var spot := best.world_to_cell(posts._hung_at(p.load))
	var hp := here.map(func(r: Dictionary) -> float: return (r.ai as MonsterAI).hp)
	_ok(here.size() == 2 and posts.beneath(p).is_empty() and posts.prompt("load:bale") == String(p.load.words.far), "LW3 two on the far bank, nobody under the stones yet, and the words say so")
	posts._falls.append({id = "load:bale", at = best.sim_time + 0.1, slot = 0})          # planted: they fall while nobody is there
	_pass(0.2)
	_ok(here.map(func(r: Dictionary) -> float: return (r.ai as MonsterAI).hp) == hp and posts.lines.back() == String(p.load.words.miss), "LW3 on bare floor they hurt nobody")
	here[0].cell = Vector3(spot.x, (here[0].cell as Vector3).y, spot.z)
	var under := posts.prompt("load:bale")
	var r1 := posts.use("load:bale", 0)
	var before := bool(here[0].alive)
	_pass(SiteHungLoad.fall_s(p.load) + 0.05)
	_ok(under == String(p.load.words.under) and bool(r1.ok) and before and not bool(here[0].alive) and bool(here[1].alive) and SitePostsSave.has(save, sid, "load:bale"),
		"LW2 who stands under them is dead when they land, the other is not, and it is kept (%s, %s, %s)" % [str(r1.why), str(before), str(here[0].alive)])
	_ok(not bool(posts.use("load:bale", 0).ok) and posts._falls.is_empty(), "LW2 they fall once")

	# the fire
	var v := _lv.player_actor.vitals
	v.hp = v.max_hp * 0.2
	var r2 := posts.use("rest", 0)
	var said := posts.rested(1, 0, _lv.player_actor)
	var after := v.hp
	var more := 0
	while more < 9 and bool(posts.use("rest", 0).ok):
		more += 1
	_ok(bool(r2.ok) and (r2.act as Dictionary).has("rest") and after >= v.max_hp * 0.85 and (posts.laid.watches as Array).is_empty() and more + 1 == int(SitePosts.rules("rest").get("times", 1)),
		"LW4 the fire mends him, %d times and no more, and calls nobody (%d of %d; \"%s\")" % [more + 1, int(after), int(v.max_hp), said])

	# the ladder
	save.solve_puzzle(sid, String(W.after))
	var n := ways.look()
	var t := _sd.link_target(SLOT, id)
	_ok(n == 1 and int(lines.call()) == 1 and int(t.get("level", -1)) == 0 and String(t.get("room", "")) == String(names.forecourt), "LW5 the bridge is turned: the grate falls open and the ladder goes up (%s)" % str(t))
	var foot := _sd._stand_world(SLOT, (st.built.link_points as Dictionary)[id] as Vector3i)
	var far: Vector3 = _sd.cell_world(SLOT, Vector3(((st.built.rooms as Dictionary)[names.near] as Dictionary).hi as Vector3i))
	var low_m := Vector2(foot.x - far.x, foot.z - far.z).length()
	var up := _sd.take_link(SLOT, id)
	var mouth := _sd.entry_world(SLOT)
	var top_m := _way_m(mouth, up.at as Vector3)
	_ok(bool(up.ok) and int(up.level) == 0 and _sd.room_at(SLOT, up.at as Vector3) == String(names.forecourt), "LW5 he stands in the forecourt (%s)" % _sd.room_at(SLOT, up.at as Vector3))
	_ok(top_m / WALK < 6.0, "LW6 from the mouth to the ladder %.1f m, %.1f s at a walk; below at most %.1f m more to the bank's far corner" % [top_m, top_m / WALK, low_m])
	var down := _sd.take_link(SLOT, id)
	var ways2 := (_sd.state(SLOT).node as Node).find_child("LateWays", true, false) as SiteLateWays
	_ok(bool(down.ok) and int(down.level) == 1 and _sd.room_at(SLOT, down.at as Vector3) == String(names.near) and ways2 != null and ways2.shut.is_empty() and int(lines.call()) == 1
		and _posts().prompt("load:bale") == String(p.load.words.done), "LW7 and down again: open from the start, the stones are down")

	var other: Array = []
	for o: String in SitePreset.ids():
		var q := SitePresetProof.plan_for(o)
		if q.has("late_links") or q.has("posts"):
			other.append(o)
	_ok(other.is_empty(), "LW8 no other place laid out by hand has any of it %s" % str(other))
