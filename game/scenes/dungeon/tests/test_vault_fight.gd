extends SceneTree
## Lane scenes: the Sunken Vault's skeletons (VaultFight), first part (headless, about a minute).
##   godot --headless --path game --script res://scenes/dungeon/tests/test_vault_fight.gd -- --player-session
## - before the seal: 2 or 3 skeletons lie as bones, none up, all 3 to 7.5 m from the altar;
## - the same vault seed gives the same bones (layout hash), a second mount on the same scene changes nothing;
## - the first seal at the altar: the bones stir (one `stirring` each) and none is up before STIR_S;
## - after the stir they stand, at full health, none within 3 m of the hero;
## - their numbers are the barrow's (EncounterTuning for the skeleton), none of the vault's own.

const LAUNCHER_SCRIPT := preload("res://scenes/launcher.gd")

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		printerr("  [FAIL] " + msg)
		print("  [FAIL] " + msg)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _seconds(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame


func _run() -> void:
	var launcher: RealmLauncher = LAUNCHER_SCRIPT.new()
	launcher.prefs_dir = "user://vault_fight_tmp/prefs"
	launcher.saves_root = "user://vault_fight_tmp/saves"
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	root.add_child(launcher)
	await _frames(3)
	var d_res := launcher.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_DUNGEON,
		"theme_id": "fantasy", "slot": 0, "use_disk_cache": false})
	await _seconds(2.0)
	var dung: Node3D = launcher.active_world as Node3D
	_ok(bool(d_res.get("ok", false)) and dung != null and dung.get("vault_hero") != null, "the vault opens with its hero (player session)")
	if dung == null or dung.get("vault_hero") == null:
		_finish(launcher)
		return
	var t0 := Time.get_ticks_msec()
	var summ: Dictionary = dung.call("mount_vault_fight", false)
	var mount_ms := Time.get_ticks_msec() - t0
	var vf: VaultFight = dung.get("vault_fight")
	var best := vf.bestiary
	var n := best.occupants.size()
	_ok(bool(summ.get("ok", false)) and n >= 2 and n <= 3, "2 or 3 skeletons (n=%d, mounted in %d ms, %d stand cells)" % [n, mount_ms, int(summ.get("reach_cells", 0))])
	var all_skel := true
	for rec: Dictionary in best.occupants:
		all_skel = all_skel and String(rec.species) == "skeleton"
	_ok(all_skel, "the vault's roster is skeletons only")
	var st := vf.state()
	_ok(int(st.up) == 0 and int(st.dormant) == n, "before the seal they lie as bones, none up (%s)" % str(st))
	var ap: Vector3 = dung.call("get_reliquary_altar_position")
	var ring_ok := true
	for rec: Dictionary in best.occupants:
		var d := Vector2(best.cell_to_world(rec.cell as Vector3).x - ap.x, best.cell_to_world(rec.cell as Vector3).z - ap.z).length()
		ring_ok = ring_ok and d >= 2.9 and d <= 7.6 * sqrt(2.0)
	_ok(ring_ok, "the bones lie around the altar, 3 m out and no farther than the hall's ring")

	# The same seed, planned again: the same bones.
	var h1 := String(best.layout.get("layout_hash", ""))
	var vf2 := VaultFight.new()
	dung.add_child(vf2)
	vf2.setup(dung, DungeonReliquaryBridge.DEFAULT_SEED, false)
	_ok(h1 != "" and h1 == String(vf2.bestiary.layout.get("layout_hash", "")), "the same vault seed lays the same bones (%s)" % h1.left(12))
	vf2.queue_free()
	_ok(dung.call("mount_vault_fight", false) == summ, "mounting again changes nothing")

	# Their numbers are the barrow's.
	var tune := EncounterTuning.species("skeleton")
	var hp_ok := true
	for rec: Dictionary in best.occupants:
		hp_ok = hp_ok and (not tune.has("hp") or is_equal_approx((rec.ai as MonsterAI).max_hp, float(tune.hp)))
	_ok(hp_ok, "their health is EncounterTuning's skeleton (%s)" % str(tune.get("hp", "-")))

	# The first seal.
	var hero: RigActor = dung.get("vault_hero")
	hero.global_position = ap + Vector3(1.0, 0.1, 0.9)
	var stirred: Array = []
	best.stirring.connect(func(id: String, _at: Vector3) -> void: stirred.append(id))
	var rb: DungeonReliquaryBridge = dung.get("reliquary_bridge")
	rb.action_inspect_rune_obelisk(0)
	rb.action_turn_rune_ring(0, 0, 1)
	rb.action_align_rune_obelisk(0)
	_ok(int(rb.get_puzzle_progress().get("locks_engaged", 0)) == 1 and vf.seal_set and vf.woken, "the first seal is set and wakes them")
	var clear := true
	for rec: Dictionary in best.occupants:
		var w := best.cell_to_world(rec.cell as Vector3)
		clear = clear and Vector2(w.x - hero.global_position.x, w.z - hero.global_position.z).length() >= VaultFight.HERO_CLEAR_M
	_ok(clear, "where they will rise, none is within 3 m of the hero")
	await _seconds(DungeonBestiary.STIR_S * 0.6)
	st = vf.state()
	_ok(int(st.up) == 0 and stirred.size() == n, "they stir first (%d rattles), none up yet: the warning" % stirred.size())
	await _seconds(DungeonBestiary.STIR_S * 0.4 + 0.5)
	st = vf.state()
	_ok(int(st.up) == n, "after the stir they stand (%s)" % str(st))
	var full := true
	for rec: Dictionary in best.occupants:
		full = full and (rec.ai as MonsterAI).hp >= (rec.ai as MonsterAI).max_hp - 0.01 and not bool(rec.risen)
	_ok(full, "they rise at full health, their one reassembly kept for later")
	_finish(launcher)


func _finish(launcher: Node) -> void:
	launcher.queue_free()
	await _frames(4)
	print("test_vault_fight: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
