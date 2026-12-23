extends SceneTree
## A ladder between two levels is climbed in the game itself: the live valley with its own guard under the levels, by the W
## key. (test_site_ladders has no such guard: there he climbed, and in play he was set back at the head after 25 cm.)
##   LP1 he walks over the edge, goes down to the foot, and nobody puts him back; there the key leads to the level below
##   LP2 from the foot W takes him up and out again onto the floor, and nobody puts him back
##   LP3 he lets go half way down: he falls out of the level and is caught, once
## Planted (`-- --plant=guard`): the guard takes a climber for one who fell. LP1 red.
## godot --headless --path game --script res://scenes/valley/tests/test_ladder_in_play.gd

const SLOT := 1
var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


## W held with the lens along `way` until `until` answers; false when it does not within `secs`.
func _w(way: Vector3, secs: float, until: Callable) -> bool:
	Input.action_press(&"move_forward")
	var got := false
	for i in int(secs * 60.0):
		lv.player_ctrl.cam_yaw = atan2(-way.x, -way.z)
		await physics_frame
		if bool(until.call()):
			got = true
			break
	Input.action_release(&"move_forward")
	return got


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	ValleyWorld.planted_guard = OS.get_cmdline_user_args().has("--plant=guard")
	var base := OS.get_user_data_dir().path_join("test_ladder_in_play")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(6)
	var t0 := Time.get_ticks_msec()
	while lv.world.is_held(lv.player_actor) and Time.get_ticks_msec() - t0 < 240000:
		await physics_frame
	a = lv.player_actor
	var w := lv.world
	w.ensure_dungeon(0)
	w.ensure_dungeon(SLOT, w.roster_spec(SLOT))
	var mouth := {}
	for e: Dictionary in w.region.design.entrances:
		if int(e.slot) == SLOT:
			mouth = e
	SettlementEntrances.of(lv).enter(mouth)
	await _phys(20)
	var sd := w.site_dungeons
	var sid := String(sd.site_for_slot(SLOT).get("site_id", ""))
	var rec := SiteDungeonRecord.from_dict({site_id = sid, seed = 7000, kind = "sewer", tier = 3, size = "delve"})
	rec["size"] = "delve"
	var plan := SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))
	(plan.occupants as Dictionary)["packs"] = []      # nobody strikes him off it: this is about the ladder
	(lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = plan
	sd.unmount(SLOT)
	sd.mount(SLOT, w.get(&"_dungeon_root") as Node3D, ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), 0)
	w.teleport_player(a, sd.entry_world(SLOT))
	await _phys(20)
	var c: ClimbLine = null
	for l: Array in sd.state(SLOT).get("lines", []):
		if (l[0] as ClimbLine).top_out:
			c = l[0]
	_ok("LP0", c != null and lv._in_dungeon, "a level with a ladder down stands, %.2f m of it" % (c.high if c != null else 0.0))
	if c != null:
		var out := c.global_basis.z
		var head := c.at(c.high, -0.9)
		var n0 := await _at(head)
		var on: bool = await _w(out, 5.0, func() -> bool: return a.on_line != null)
		var foot: bool = await _w(out, 15.0, func() -> bool: return sd.climbed_to(SLOT, a.global_position) != "")
		var low := head.y - a.global_position.y
		await _phys(2)
		var use := sd.nearest_use(SLOT, a.global_position)
		var leads := int(sd.link_target(SLOT, String(use.get("id", ""))).get("level", -1)) if String(use.get("kind", "")) == "link" else -1
		_ok("LP1", on and foot and leads == 1 and w.level_rescues == n0, "takes it %s, at the foot %s (%.2f m down), the key leads to level %d, put back %d times" % [on, foot, low, leads, w.level_rescues - n0])
		var up: bool = await _w(-out, 16.0, func() -> bool: return a.on_line == null and a.is_on_floor() and a.global_position.y > head.y - 0.2)
		_ok("LP2", foot and up and w.level_rescues == n0, "up and out again %s, put back %d times" % [up, w.level_rescues - n0])
		n0 = await _at(head)
		await _w(out, 5.0, func() -> bool: return a.on_line != null)
		await _w(out, 8.0, func() -> bool: return head.y - a.global_position.y > c.high * 0.5)
		a.on_line = null
		c.remove_from_group(ClimbLine.GROUP)          # (or he takes hold again at once)
		await _phys(240)
		c.add_to_group(ClimbLine.GROUP)
		_ok("LP3", w.level_rescues == n0 + 1 and a.is_on_floor() and w.level_out_reason(a.global_position) == "", "let go half way: caught %d times, on firm ground %s" % [w.level_rescues - n0, a.is_on_floor()])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


## Set down a step before the head; how often anyone has been put back so far.
func _at(head: Vector3) -> int:
	lv.world.teleport_player(a, head + Vector3(0.0, 0.1, 0.0))
	await _phys(30)
	return lv.world.level_rescues
