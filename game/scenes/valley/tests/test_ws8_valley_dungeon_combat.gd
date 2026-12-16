extends SceneTree
## WS8 gate in the live valley: combat ticks inside the Hollowbone Barrow (living_valley.gd hooks).
##   V1  The valley builds the barrow with its occupant faction (>= 3 species).
##   V2  Through the portal (action_toggle_dungeon) the hero's lock-on sees the occupants.
##   V3  The hero's own melee swing (action_perform_melee_swing) damages an occupant.
##   V4  The valley's combat frame (_tick_live_combat) ticks the occupants, and one's blow lands on the hero
##       through RigActor.receive_hit.
##   V5  Killing it rolls loot; leaving and tearing down leaves no orphans.
##
## Run headless (boots the whole valley, about a minute):
##   godot --headless --path game --script res://scenes/valley/tests/test_ws8_valley_dungeon_combat.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _digest: PackedStringArray = []
var _tmp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(gid: String, cond: bool, title: String, detail := "", token := "") -> void:
	_digest.append("%s|%s|%s" % [gid, "1" if cond else "0", token])
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _settle(phys_n := 3, ren_n := 2) -> void:
	for _i in phys_n:
		await physics_frame
	for _i in ren_n:
		await process_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("ws8_valley_dungeon_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8 VALLEY DUNGEON COMBAT GATES ===")
	if root != null:
		root.size = Vector2i(1600, 900)
	await _settle(2, 2)
	var base_orphans := _orphans()

	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(4, 3)
	var boot_ms := Time.get_ticks_msec() - t0

	# V1 ------------------------------------------------------------------
	var best: DungeonBestiary = lv.world.dungeon_bestiary if lv.world != null else null
	var summ: Dictionary = best.summary() if best != null else {}
	_gate("V1", best != null and int(summ.get("occupants", 0)) > 0 and (summ.get("species", PackedStringArray()) as PackedStringArray).size() >= 3
			and bool(lv.world.dungeon_walk_report.get("ok", false)),
		"The valley builds the Hollowbone Barrow with its occupant faction on a lint-clean dungeon",
		"occupants=%d species=%s walk_ok=%s boot=%d ms" % [int(summ.get("occupants", 0)),
			",".join(summ.get("species", PackedStringArray())), str(lv.world.dungeon_walk_report.get("ok", false)), boot_ms],
		"%d|%s" % [int(summ.get("occupants", 0)), String(summ.get("layout_hash", ""))])
	if best == null:
		_finish(lv, base_orphans, t0)
		return

	# V2 ------------------------------------------------------------------
	lv.action_toggle_dungeon()
	await _settle(2, 2)
	var skel: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if String(rec.species) == "skeleton":
			skel = rec
			break
	for rec: Dictionary in best.occupants:
		rec.hold_t = 0.0 if String(rec.id) == String(skel.id) else 1e9      # one fight at a time
	var sk_w := best.cell_to_world(skel.cell)
	var stand := _stand_near(best, Vector3i(skel.cell), 15)
	lv.world.teleport_player(lv.player_actor, best.cell_to_world(Vector3(stand)) + Vector3(0.0, 0.05, 0.0))
	await _settle(4, 2)
	var to_sk := sk_w - lv.player_actor.global_position
	lv.player_actor.face_yaw = atan2(to_sk.x, to_sk.z)
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	var cands: Array = lv._lock_on_candidates(lv.local_slot)
	var sees := false
	for c: Dictionary in cands:
		if String(c.get("id", "")) == String(skel.id) and bool(c.get("valid", false)):
			sees = true
	_gate("V2", lv._in_dungeon and sees and cands.size() == best.occupants.size(),
		"Through the portal, the hero's lock-on sees the barrow's occupants",
		"in_dungeon=%s candidates=%d" % [str(lv._in_dungeon), cands.size()], "%d" % cands.size())

	# V3 ------------------------------------------------------------------
	var sk_ai: MonsterAI = skel.ai
	var hp0 := sk_ai.hp
	var swing := lv.action_perform_melee_swing(false)
	var hp1 := sk_ai.hp
	_gate("V3", bool(swing.get("hit", false)) and String(swing.get("target_id", "")) == String(skel.id) and hp1 < hp0,
		"The hero's own melee swing lands on a barrow occupant",
		"%s hp %.1f -> %.1f (dist %.2f m)" % [String(skel.display_name), hp0, hp1, to_sk.length()],
		"%.1f" % (hp0 - hp1))

	# V4 ------------------------------------------------------------------
	var hero_hp0 := lv.player_actor.hp
	var got_blow := false
	for _i in 120:
		lv._hitstop_t = 0.0
		if lv.player_actor.fsm != null:
			lv.player_actor.fsm.hitstop = 0.0
		lv._tick_live_combat(0.05)
		if lv.player_actor.hp < hero_hp0:
			got_blow = true
			break
	var hero_hp1 := lv.player_actor.hp
	var res_ev := String(lv.last_enemy_attack_event.get("result", ""))
	_gate("V4", got_blow and String(lv.player_actor.last_hit.get("attack_id", "")) == "skeleton_strike",
		"The valley's combat frame ticks the barrow, and an occupant's blow lands through RigActor.receive_hit",
		"hero hp %.1f -> %.1f, result=%s" % [hero_hp0, hero_hp1, res_ev], "%s" % res_ev)

	# V5 ------------------------------------------------------------------
	var killed := false
	for _i in 30:
		lv._hitstop_t = 0.0
		if lv.player_actor.fsm != null:
			lv.player_actor.fsm.hitstop = 0.0
		var r := lv.action_perform_melee_swing(true)
		if bool(r.get("defeated", false)):
			killed = true
			break
	var loot: Array = best.loot_by_slot.get(lv.local_slot, [])
	lv.action_toggle_dungeon()
	await _settle(2, 2)
	_gate("V5", killed and loot.size() == 1 and bool((loot[0] as Dictionary).get("ok", false)) and not lv._in_dungeon,
		"Killing it rolls the crypt's hoard for the hero's slot; the portal brings him back out",
		"killed=%s loot=%s" % [str(killed), str(loot.map(func(l: Dictionary) -> String: return "%s x%d" % [String(l.hoard_id), int(l.roll_count)]))],
		"%d" % loot.size())
	_finish(lv, base_orphans, t0)


func _finish(lv: LivingValley, base_orphans: int, t0: int) -> void:
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(2, 3)
	WeaponMeshFactory.clear_cache()
	await _settle(2, 3)
	var orphan_delta := _orphans() - base_orphans
	_gate("V6", orphan_delta <= 0, "LivingValley teardown with the barrow's occupants leaves no orphan nodes",
		"orphans_delta=%d" % orphan_delta, "%d" % orphan_delta)
	print("==========================================")
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	print("WS8_VALLEY_DIGEST=%s" % RealmRng.hash_variant(_digest))
	quit(0 if _failed == 0 else 1)


static func _stand_near(best: DungeonBestiary, c: Vector3i, dist: int) -> Vector3i:
	for r: int in [dist, dist - 3, dist + 3, dist - 6]:
		for d: Vector3i in [Vector3i(r, 0, 0), Vector3i(-r, 0, 0), Vector3i(0, 0, r), Vector3i(0, 0, -r)]:
			var s := best._stand_at(Vector3(c + d))
			if s.x >= 0 and best._stand_at(Vector3(s) + Vector3(5, 0, 0)).x >= 0 and best._stand_at(Vector3(s) - Vector3(5, 0, 0)).x >= 0 \
					and best._stand_at(Vector3(s) + Vector3(0, 0, 5)).x >= 0 and best._stand_at(Vector3(s) - Vector3(0, 0, 5)).x >= 0:
				return s
	return c
