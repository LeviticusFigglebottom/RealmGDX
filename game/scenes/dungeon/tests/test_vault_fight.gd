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


const DUNGEON_SCRIPT := preload("res://scenes/dungeon/dungeon.gd")


func _run() -> void:
	var launcher: RealmLauncher = LAUNCHER_SCRIPT.new()
	launcher.prefs_dir = "user://vault_fight_tmp/prefs"
	launcher.saves_root = "user://vault_fight_tmp/saves"
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	# The vault mounts its hero only in a player's session. The test asks for one itself, on the vault node as it
	# enters the tree (before its _ready reads it), instead of relying on `-- --player-session` on the command line.
	root.get_tree().node_added.connect(func(n: Node) -> void:
		if n.get_script() == DUNGEON_SCRIPT and int(n.get(&"player_session_override")) < 0:
			n.set(&"player_session_override", 1))
	root.add_child(launcher)
	await _frames(3)
	var d_res := launcher.start_world_from_config({"mode": "new_game", "scene": RealmLauncher.SCENE_DUNGEON,
		"theme_id": "fantasy", "slot": 0, "use_disk_cache": false})
	# The vault generates and meshes before its hero stands in it (6-10 s without the disk cache on a loaded PC):
	# wait on that, not on a clock, up to a generous cap.
	var t_wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_wait < 90000:
		var w0: Node = launcher.active_world
		if w0 != null and is_instance_valid(w0) and w0.get("vault_hero") != null:
			break
		await process_frame
	await _frames(5)
	print("vault ready after %d ms" % (Time.get_ticks_msec() - t_wait))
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
	# Round seven: three heaps (or two) on open floor, apart, clear of fire and of the walk from the door to the altar.
	var heaps: Array = summ.get("heaps", [])
	var cfg: DungeonSceneConfig = dung.call("_ensure_scene_config")
	var fires: Array[Vector2] = vf._fire_points(cfg)
	var av := VaultFight._to_voxel(ap, cfg)
	var heap_ok := heaps.size() == n
	for c_v: Variant in heaps:
		var c: Vector3i = c_v
		var q := Vector2(c.x, c.z)
		for f: Vector2 in fires:
			heap_ok = heap_ok and q.distance_to(f) * cfg.voxel_scale >= VaultFight.FIRE_CLEAR_M - 0.01
		heap_ok = heap_ok and VaultFight._seg_dist(q, VaultFight.HALL_DOOR_VOX, Vector2(av.x, av.z)) * cfg.voxel_scale >= VaultFight.DOOR_LINE_CLEAR_M
		for o_v: Variant in heaps:
			if o_v != c_v:
				heap_ok = heap_ok and q.distance_to(Vector2((o_v as Vector3i).x, (o_v as Vector3i).z)) * cfg.voxel_scale >= VaultFight.HEAP_APART_M - 0.01
	_ok(heap_ok, "each heap on its own cell, 2 m apart, %.1f m from fire (%d fires), off the door-altar walk (%s)" % [VaultFight.FIRE_CLEAR_M, fires.size(), str(heaps)])
	var traps: Array[Vector2] = vf.trap_points(cfg)
	var trap_ok := true
	for c_v: Variant in heaps:
		for t: Vector2 in traps:
			trap_ok = trap_ok and Vector2((c_v as Vector3i).x, (c_v as Vector3i).z).distance_to(t) * cfg.voxel_scale >= VaultFight.TRAP_CLEAR_M - 0.01
	_ok(trap_ok, "no heap within %.1f m of a pressure plate (%d plates)" % [VaultFight.TRAP_CLEAR_M, traps.size()])

	# The same seed, planned again: the same bones.
	var h1 := String(best.layout.get("layout_hash", ""))
	var vf2 := VaultFight.new()
	dung.add_child(vf2)
	vf2.setup(dung, DungeonReliquaryBridge.DEFAULT_SEED, false)
	_ok(h1 != "" and h1 == String(vf2.bestiary.layout.get("layout_hash", "")), "the same vault seed lays the same bones (%s)" % h1.left(12))
	# A fight that leaves takes from the hero what it gave him: nothing asks a freed one for its foes, his parry or his strike.
	var pc := dung.get("vault_hero_pc") as PlayerController
	await _frames(2)
	var with_two := pc.lock.providers.size()
	vf2.queue_free()
	await _frames(3)
	var owners: Array = pc.lock.providers.map(func(p: Callable) -> Object: return p.get_object())
	var struck := (dung.get("vault_hero") as RigActor).strike_host
	_ok(with_two == 2 and owners == [vf] and struck.is_valid() and struck.get_object() == vf, "a second fight that leaves takes its foes and its strike off the hero (%d lists of foes with it, %d after)" % [with_two, owners.size()])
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
	_ok(vf.dust_puffs == n and vf.captions_shown >= 1, "the warning is seen too: %d heaps shed dust, the rattle's caption on the player's strip (%d)" % [vf.dust_puffs, vf.captions_shown])
	await _seconds(DungeonBestiary.STIR_S * 0.4 + 0.5)
	st = vf.state()
	_ok(int(st.up) == n, "after the stir they stand (%s)" % str(st))
	var full := true
	for rec: Dictionary in best.occupants:
		full = full and (rec.ai as MonsterAI).hp >= (rec.ai as MonsterAI).max_hp - 0.01 and not bool(rec.risen)
	_ok(full, "they rise at full health, their one reassembly kept for later")
	# The hero's blow reaches them through DungeonFight (the valley's swing, unchanged).
	await _frames(2)
	_ok(hero.strike_host.is_valid() and vf.fight != null, "the hero's strike is bound to DungeonFight")
	# The hero steps up to a skeleton, a metre off on a side with no stone between (rays from his chest).
	var sp3 := hero.get_world_3d().direct_space_state
	var row: Dictionary = {}
	var stand := Vector3.INF
	for r_v: Variant in best.get_lock_on_candidates(int(dung.get("local_slot")), false):
		var r: Dictionary = r_v
		if not stand.is_finite() and bool(r.get("valid", false)):
			var f: Vector3 = r.get("feet", r["point"])
			for k in 8:
				var c := f + Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, TAU * float(k) / 8.0) + Vector3(0, 0.05, 0)
				var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.1, 0), r["point"], HitSweeper.WORLD_LAYER, vf.fight_shot_exclude(0))
				var down := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.0, 0), c + Vector3(0, -0.5, 0), HitSweeper.WORLD_LAYER, vf.fight_shot_exclude(0))
				if sp3.intersect_ray(q).is_empty() and not sp3.intersect_ray(down).is_empty():
					stand = c
					row = r
					break
	var target: Dictionary = best.occupants[0]
	for rec: Dictionary in best.occupants:
		if String(rec.id) == String(row.get("id", "")):
			target = rec
	var tw: Vector3 = row.get("feet", Vector3.ZERO)
	hero.global_position = stand if stand.is_finite() else hero.global_position
	var to := Vector3(tw.x - hero.global_position.x, 0.0, tw.z - hero.global_position.z)
	hero.face_yaw = atan2(to.x, to.z)
	hero.rotation.y = hero.face_yaw
	var hpc: PlayerController = dung.get("vault_hero_pc")
	if hpc != null:
		hpc.cam_yaw = atan2(-to.x, -to.z)      # (in first person the blade goes where the player looks)
		hpc.cam_pitch = 0.0
	var hp0 := (target.ai as MonsterAI).hp
	var res: Dictionary = vf.fight.perform_swing(int(dung.get("local_slot")), false)
	_ok(bool(res.get("hit", false)) and (target.ai as MonsterAI).hp < hp0, "a swing in reach lands on a skeleton (%s, hp %.0f -> %.0f) %s row=%s" % [String(res.get("target_id", "")), hp0, (target.ai as MonsterAI).hp, str(vf.fight.last_of(int(dung.get("local_slot")))), str(row).left(200)])
	await _bow(dung, vf, hero, hpc)
	_finish(launcher)


## The bow: drawn by the hero's own command it looses, one arrow less in the quiver, and the bones feel it.
func _bow(dung: Node3D, vf: VaultFight, hero: RigActor, hpc: PlayerController) -> void:
	var g := dung.get("vault_gear") as PlayerGear
	g.take_new(GearMaker.make(g.ledger.data, "wpn.ranged.longbow", GearMaker.context(null, 0, "middling", 3)), true)
	g.take_new(GearMaker.make(g.ledger.data, "arrow_quiver", GearMaker.context(null, 0, "middling", 5)), false)
	for it: ItemModel in g.ledger.list_items(g.slot):
		if it.base_id.trim_prefix("kit.") == "wpn.ranged.longbow":
			g.equip(it.item_id)
	g.sync_loadout(vf.fight_loadout(0))
	dung.call(&"_vault_equip_active")
	await _frames(10)
	var arch := vf.fight_archetype(0)
	var n0 := ArrowStock.left(g)
	_ok(arch == "recurve_bow" and n0 > 0, "a bow in hand (%s) and %d arrows" % [arch, n0])
	# one who stands, 5 m off with nothing between
	var space := hero.get_world_3d().direct_space_state
	var foe := {}
	for rec: Dictionary in vf.bestiary.occupants:
		if not bool(rec.alive) or not foe.is_empty():
			continue
		var f := vf.bestiary.cell_to_world(rec.cell as Vector3)
		for k in 16:
			var c := f + Vector3(5.0, 0.05, 0.0).rotated(Vector3.UP, TAU * float(k) / 16.0)
			var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.3, 0), f + Vector3(0, 0.9, 0), HitSweeper.WORLD_LAYER, vf.fight_shot_exclude(0))
			var down := PhysicsRayQueryParameters3D.create(c + Vector3(0, 1.0, 0), c + Vector3(0, -0.5, 0), HitSweeper.WORLD_LAYER, vf.fight_shot_exclude(0))
			if space.intersect_ray(q).is_empty() and not space.intersect_ray(down).is_empty():
				hero.global_position = c
				foe = rec
				break
	_ok(not foe.is_empty(), "a place 5 m from one who stands")
	if foe.is_empty() or hpc == null:
		return
	hpc.input_enabled = false
	hero.vitals.reset()
	var ai := foe.ai as MonsterAI
	var hp0 := ai.hp
	hero.command(&"attack_press", {"dir": &"auto"})
	var t := 0.0
	var tight := 0.0
	while t < 1.5:
		var at := vf.bestiary.cell_to_world(foe.cell as Vector3) + Vector3(0, 0.9, 0) - (hero.global_position + Vector3(0, 1.5, 0))
		hpc.cam_yaw = atan2(-at.x, -at.z)
		hpc.cam_pitch = atan2(at.y, Vector2(at.x, at.z).length())
		tight = maxf(tight, hpc.ranged_draw)
		await physics_frame
		t += 1.0 / 60.0
	hero.command(&"attack_release", {})
	for i in 60:
		await physics_frame
		await process_frame
	_ok(vf.bow.loosed == 1 and ArrowStock.left(g) == n0 - 1 and tight > 0.8, "one drawn shot flies and is counted (loosed %d, %d of %d left, drawn to %.2f)" % [vf.bow.loosed, ArrowStock.left(g), n0, tight])
	_ok(ai.hp < hp0, "and the skeleton feels it (hp %.0f -> %.0f)" % [hp0, ai.hp])
	for it: ItemModel in ArrowStock.carried(g, "arrow_quiver"):
		g._do(&"count_shots", {"item_id": it.item_id, "left": 0})
	hero.command(&"attack_press", {"dir": &"auto"})
	await _frames(40)
	hero.command(&"attack_release", {})
	await _frames(40)
	_ok(vf.bow.loosed == 1, "with an empty quiver nothing flies")


func _finish(launcher: Node) -> void:
	launcher.queue_free()
	await _frames(4)
	print("test_vault_fight: %d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)
