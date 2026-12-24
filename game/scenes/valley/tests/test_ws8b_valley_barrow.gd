extends SceneTree
## WS8b gates on the live Living Valley (full profile: two valley boots, about four minutes on Linux).
##   L1  In the barrow, a bow arrow loosed the way action_fire_recurve_bow looses it (the player's projectile root,
##       the valley's impact handler, the dungeon's colliders, real physics frames) wounds a skeleton, for the
##       player's slot.
##   L2  After a fight (a goblin killed, the spider wounded) the quick save carries the barrow (DUNG).
##   L3  Continue (a new LivingValley from that save; ValleyWorld mounts the barrow and the bind line applies it):
##       the player wakes inside where he saved; the faction (before its first tick) and the slot's spoils are
##       byte-exact; then the barrow runs on.
##   L4  Both valleys tear down with no orphan nodes.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_ws8b_valley_barrow.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gid: String, cond: bool, title: String, detail := "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


func _settle(phys_n := 3, ren_n := 2) -> void:
	for _i in phys_n:
		await physics_frame
	for _i in ren_n:
		await process_frame


func _spawn(saves: String, prefs: String, cfg: Dictionary = {}) -> LivingValley:
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = saves
	lv.prefs_dir = prefs
	lv.enable_autosave = false
	if not cfg.is_empty():
		lv.apply_session_config(cfg)
	root.add_child(lv)
	return lv


func _free(lv: LivingValley) -> void:
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(2, 3)


static func _snap(best: DungeonBestiary, slot: int) -> Dictionary:
	return {"shared": RealmRng.canonical_json(best.capture_state()), "slot": RealmRng.canonical_json(best.capture_slot(slot))}


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8b LIVE VALLEY BARROW ===")
	await _settle(2, 2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var base := OS.get_user_data_dir().path_join("test_ws8b_valley_barrow")
	DirAccess.make_dir_recursive_absolute(base.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(base.path_join("prefs"))
	var saves := base.path_join("saves")
	var prefs := base.path_join("prefs")

	var lv := _spawn(saves, prefs)
	await _settle(4, 3)
	var best: DungeonBestiary = lv.world.dungeon_bestiary if lv.world != null else null
	if best == null:
		_ok("L1", false, "The valley builds the barrow")
		await _free(lv)
		quit(1)
		return
	var slot := lv.local_slot
	# L0 (combat-feel round six find): a prompt the HUD showed for something beside him above ground must not follow
	# him below. Since QA playtest 2 row 4 the HUD names what the key does there (at the last, the way out), so what
	# stands after going down is those words, never the ones from above.
	lv.hud._apply_prompt("[E] Enter the barrow")
	lv.action_toggle_dungeon()
	await _settle(3, 2)
	lv.hud._sync_compass_and_prompt_from_parent()
	_ok("L0", lv._in_dungeon and lv.hud.prompt_text() == UiPanelModel.shared_strings().tr_marked(LivingValley.WAY_OUT_WORDS), "A prompt from above ground does not follow him into the barrow: at its foot the word is the way out",
		"prompt '%s'" % lv.hud.prompt_text())
	lv.hud.show_prompt("[E] Open the chest")
	lv.hud._sync_compass_and_prompt_from_parent()
	_ok("L0b", lv.hud.prompt_text() == "[E] Open the chest", "A prompt set below ground on purpose stays", "prompt '%s'" % lv.hud.prompt_text())
	lv.hud.clear_prompt()

	# ---------------------------------------------------------------- L1 a live arrow in the crypt
	var skel: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if String(rec.species) == "skeleton" and skel.is_empty():
			skel = rec
	for rec: Dictionary in best.occupants:
		rec.hold_t = 1e9                       # the barrow holds still while the shot flies
	var stand := Vector3i(skel.cell)
	for r: int in [40, 48, 32, 56]:
		for d: Vector3i in [Vector3i(r, 0, 0), Vector3i(-r, 0, 0), Vector3i(0, 0, r), Vector3i(0, 0, -r)]:
			var s := best._stand_at(Vector3(Vector3i(skel.cell) + d))
			if s.x >= 0 and stand == Vector3i(skel.cell):
				stand = s
	lv.world.teleport_player(lv.player_actor, best.cell_to_world(Vector3(stand)) + Vector3(0.0, 0.05, 0.0))
	await _settle(4, 2)
	var hp_before := {}
	for rec: Dictionary in best.occupants:
		hp_before[String(rec.id)] = (rec.ai as MonsterAI).hp
	var muzzle := lv.player_actor.global_position + Vector3(0.0, 1.45, 0.0)
	var aim := best.cell_to_world(skel.cell) + Vector3(0.0, 0.7, 0.0)
	var sol := RangedArrowProjectile.solve_launch(muzzle, aim, 58.0)
	var proj := RangedArrowProjectile.create_launched(muzzle, sol.velocity as Vector3, "arrow", "steel", 30.0, 0.25, lv.player_actor.actor_id)
	for rid: RID in lv._player_shot_exclude():
		proj.exclude_rids.append(rid)
	proj.impacted.connect(lv._on_player_projectile_impacted)
	lv.player_projectiles_root.add_child(proj)
	for _i in 90:
		await physics_frame
		if not proj.is_flying():
			break
	var tid := String(proj.last_hit_info.get("target_id", ""))
	var struck := best.find(tid)
	var dealt := 0.0
	if not struck.is_empty():
		dealt = float(hp_before.get(tid, 0.0)) - (struck.ai as MonsterAI).hp
	_ok("L1", not struck.is_empty() and String(struck.species) == "skeleton" and dealt > 0.0
			and float((struck.ai as MonsterAI).damage_taken_from_slot.get(slot, 0.0)) > 0.0,
		"A loosed arrow strikes a skeleton in the crypt and wounds it, for the player's slot",
		"target=%s dealt %.1f, impact at %s" % [tid, dealt, str(proj.last_hit_info.get("position", Vector3.ZERO))])

	# ---------------------------------------------------------------- L2 the fight, the quick save
	var gob: Dictionary = {}
	var spider: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if String(rec.species) == "goblin_tribe" and gob.is_empty():
			gob = rec
		if String(rec.species) == "giant_spider" and spider.is_empty():
			spider = rec
	var killed := false
	for _i in 10:
		var at := best.cell_to_world(gob.cell) + Vector3(1, 0, 0)
		if bool(best.apply_player_melee_hit(at, best.cell_to_world(gob.cell) - at, {"base_damage": 30.0, "audio_family": "blade",
				"target_id": String(gob.id), "reach_total_m": 3.0, "arc_deg": 360.0}, at, slot).get("defeated", false)):
			killed = true
			break
	var at2 := best.cell_to_world(spider.cell) + Vector3(1, 0, 0)
	best.apply_player_melee_hit(at2, best.cell_to_world(spider.cell) - at2, {"base_damage": 20.0, "audio_family": "blunt",
		"target_id": String(spider.id), "reach_total_m": 3.0, "arc_deg": 360.0}, at2, slot)
	var path := saves.path_join("ws8b_continue.rlmsav")
	lv.quick_save_base = path
	var before := _snap(best, slot)
	var saved_at := lv.player_actor.global_position
	var qs := lv.action_quick_save(true)
	var env := SaveGame.validate_file(path)
	var tags: Array = []
	for ch: Variant in (env.get("envelope", {}) as Dictionary).get("chunks", []):
		tags.append(String((ch as Dictionary).get("tag", "")))
	_ok("L2", killed and bool(qs.get("ok", false)) and tags.has("DUNG"),
		"After a fight in the barrow, the quick save carries it (DUNG)", "chunks=%s" % str(tags))
	await _free(lv)

	# ---------------------------------------------------------------- L3 Continue
	# The save was made inside, so the player wakes inside (ValleyEconomyBinding.restore_into_dungeon). The faction is
	# compared as Continue restored it, before its first step: from then on it is running with a player in its halls
	# (in L1-L2 the test froze it, hold_t, which is not saved), and its AI senses him on its first 10 Hz step. Before
	# b1 safety2 the player woke at the hamlet, the barrow never ticked, and the same comparison was made after settling.
	var lv2 := _spawn(saves, prefs, {"save_path": path, "enable_autosave": false})
	var best2: DungeonBestiary = lv2.world.dungeon_bestiary if lv2.world != null else null
	var after := _snap(best2, slot) if best2 != null else {}
	var t_first := best2.sim_time if best2 != null else -1.0
	_ok("L3", best2 != null and t_first == 0.0 and String(after.get("shared", "")) == String(before.shared),
		"Continue: the barrow's faction is byte-exact as restored, before its first tick", "%d vs %d chars, sim_time %.3f" % [String(before.shared).length(), String(after.get("shared", "")).length(), t_first])
	_ok("L3", best2 != null and String(after.get("slot", "")) == String(before.slot) and String(before.slot) != "{}",
		"Continue: the slot's kills and hoards are byte-exact", String(after.get("slot", "")).substr(0, 140))
	_ok("L3", lv2._in_dungeon and lv2.player_actor.global_position.distance_to(saved_at) < 0.01 and not lv2.world.is_held(lv2.player_actor),
		"Continue: the player wakes inside the barrow where he saved", "%s vs %s" % [lv2.player_actor.global_position, saved_at])
	await _settle(4, 3)
	var later := _snap(best2, slot) if best2 != null else {}
	_ok("L3", best2 != null and best2.sim_time > 0.0 and String(later.get("slot", "")) == String(before.slot) and best2.alive_count() > 0,
		"Continue: the barrow then runs on, the slot's record unchanged", "sim_time %.3f" % (best2.sim_time if best2 != null else -1.0))
	await _free(lv2)

	WeaponMeshFactory.clear_cache()
	await _settle(2, 3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("L4", orphans <= 0, "Both valleys tear down with no orphan nodes", "orphans=%d" % orphans)
	DirAccess.remove_absolute(path)
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)
