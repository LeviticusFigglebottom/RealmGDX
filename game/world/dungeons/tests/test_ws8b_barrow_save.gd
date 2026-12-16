extends SceneTree
## WS8b gates, item 2: the barrow's occupants are saved with the valley (docs/slice/ws8b/README.md).
##   B1  The "barrow" adapter is a ValleySession subsystem (chunk DUNG, mixed scope), registered with the session.
##   B2  A fresh journey's barrow has the full faction (every body alive, at full health, nothing taken).
##   B3  After a fight (one goblin killed by slot 1, the spider wounded and a skeleton cut down by slot 0, the straw
##       burned by slot 1's Flame) the valley save carries a DUNG chunk.
##   B4  Continue (a new ValleySession reads the save, then the barrow is mounted as ValleyWorld mounts it): the
##       faction (shared section) and each slot's kills and hoards are byte-exact; the dead stay dead, the wounded
##       stay wounded, the skeleton's rise timer carries on.
##   B5  A world rebuilt without a load (travel) keeps the faction as it stood.
##   B6  A save of another barrow, or a malformed one, is refused and the barrow starts whole.
## Run: godot --headless --path game --script res://world/dungeons/tests/test_ws8b_barrow_save.gd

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


## The barrow as ValleyWorld._build_embedded_dungeon mounts it (same seed, theme, offsets and the same bind line).
static func _mount(holder: Node3D, sess: ValleySession) -> DungeonBestiary:
	var dz := sess.valley_map.dungeon_zone()
	var d_seed := int(dz.get("dungeon_seed", 4001))
	var d_theme: StringName = dz.get("dungeon_theme", &"reliquary")
	var plan := DungeonGrammar.generate(d_seed, &"lakeland", d_theme, &"low")
	var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
	var walk := DungeonWalkability.lint(built, {keep_reach = true})
	var vol: VoxelVolume = built.volume
	var dsz := vol.get_size()
	var d_off := Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5)
	var best := DungeonBestiary.new()
	holder.add_child(best)
	best.setup(built, walk.get("reach", {}), d_seed, ValleyWorld.DUNGEON_WORLD_OFFSET, d_off, false)
	DungeonBarrowSave.bind(sess, best)
	return best


static func _whole(best: DungeonBestiary) -> bool:
	for rec: Dictionary in best.occupants:
		var ai: MonsterAI = rec.ai
		if not bool(rec.alive) or ai.hp != ai.max_hp or bool(rec.loot_rolled):
			return false
	return best.loot_by_slot.is_empty() and best.kills_by_slot.is_empty() and not best.occupants.is_empty()


static func _snap(best: DungeonBestiary) -> Dictionary:
	return {
		"shared": RealmRng.canonical_json(best.capture_state()),
		"s0": RealmRng.canonical_json(best.capture_slot(0)),
		"s1": RealmRng.canonical_json(best.capture_slot(1)),
	}


static func _first(best: DungeonBestiary, species: String) -> Dictionary:
	for rec: Dictionary in best.occupants:
		if String(rec.species) == species:
			return rec
	return {}


static func _hit(best: DungeonBestiary, rec: Dictionary, family: String, dmg: float, slot: int) -> Dictionary:
	var at := best.cell_to_world(rec.cell) + Vector3(1.0, 0.0, 0.0)
	return best.apply_player_melee_hit(at + Vector3(0, 1.1, 0), best.cell_to_world(rec.cell) - at, {
		"base_damage": dmg, "dmg_mult": 1.0, "audio_family": family, "target_id": String(rec.id),
		"reach_total_m": 3.0, "arc_deg": 360.0}, at, slot)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8b BARROW SAVE ===")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var dir := OS.get_user_data_dir().path_join("test_ws8b_barrow_save")
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("ws8b_continue.rlmsav")
	var holder := Node3D.new()
	holder.name = "WS8bSave"
	root.add_child(holder)

	var sess := ValleySession.new()
	var boot: Dictionary = sess.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0, 1]})
	var adapter: Object = sess.game_session.get_subsystem(DungeonBarrowSave.SUB_NAME)
	_ok("B1", bool(boot.get("ok", false)) and adapter is DungeonBarrowSave and (adapter as DungeonBarrowSave).save_chunk_tag() == "DUNG"
			and (adapter as DungeonBarrowSave).save_chunk_scope() == "mixed" and SaveGame.spec_of("DUNG").get("scope", "") == "mixed",
		"The barrow adapter is a session subsystem on the DUNG chunk (mixed: the faction in 255, each slot's spoils)",
		"boot=%s" % str(boot.get("error", "ok")))

	var best := _mount(holder, sess)
	_ok("B2", _whole(best), "A fresh journey's barrow has the full faction", "%d bodies, %s" % [best.occupants.size(), ",".join(best.summary().species)])

	# ---------------------------------------------------------------- the fight
	var gob := _first(best, "goblin_tribe")
	var killed := false
	for _i in 10:
		if bool(_hit(best, gob, "blade", 30.0, 1).get("defeated", false)):
			killed = true
			break
	var spider := _first(best, "giant_spider")
	_hit(best, spider, "blunt", 20.0, 0)
	var skel := _first(best, "skeleton")
	for _i in 10:
		if bool(_hit(best, skel, "blade", 30.0, 0).get("defeated", false)):
			break
	var warren: Dictionary = best.arenas.get(String(gob.room_id), {})
	if not warren.is_empty() and not (warren.boxes as Array).is_empty():
		var box: Array = (warren.boxes as Array)[0]
		var c := (Vector3(box[0] as Vector3i) + Vector3(box[1] as Vector3i)) * 0.5 + Vector3(warren.origin as Vector3i)
		best._slot_by_actor[9101] = 1
		var fr := best.register_projectile_hit({"position": best.cell_to_world(c) + Vector3(0, 0.07, 0), "normal": Vector3.UP,
			"variant": "spell_bolt", "element": "fire", "damage": 24.0, "shooter_id": 9101, "dir": Vector3(1, -0.2, 0)})
		print("    flame on the straw: ", fr.get("matter", {}), " straw=", best.count_matter(String(gob.room_id), "thatch"))
	for _i in 120:
		best.tick_combat(0.1, [])
	print("    after 12 s: straw=%d fire=%d ash=%d" % [best.count_matter(String(gob.room_id), "thatch"), best.count_matter(String(gob.room_id), "fire"), best.count_matter(String(gob.room_id), "ash")])
	var hollow: Dictionary = best.arenas.get(String(spider.room_id), {})
	if not hollow.is_empty():
		var wc := DungeonBestiary.ARENA_SIZE / 2 + Vector3i(6, 0, 3)
		wc.y = 2
		(hollow.reactor as SimReactor).spin_spider_web(wc, 6, 5, (spider.ai as MonsterAI).blame_slot)
		(hollow.boxes as Array).append([wc - Vector3i(6, 0, 1), wc + Vector3i(6, 5, 1)])
	var before := _snap(best)
	var n_bodies := best.occupants.size()
	var st: Dictionary = best.capture_state()
	var ash := 0
	var web := 0
	for a: Variant in (st.arenas as Dictionary).values():
		ash += ((a as Dictionary).cells.ash as Array).size() + ((a as Dictionary).cells.char as Array).size()
		web += ((a as Dictionary).cells.mon_web as Array).size()
	var rise_ms := -1
	for o: Dictionary in st.occupants:
		if String(o.id) == String(skel.id):
			rise_ms = int(o.rise_ms)

	var sv := sess.save_valley(path, {}, {keep_backup = false})
	var tags: Array = sv.get("chunks", [])
	_ok("B3", killed and bool(sv.get("ok", false)) and tags.has("DUNG") and (spider.ai as MonsterAI).hp < (spider.ai as MonsterAI).max_hp
			and rise_ms > 0 and ash > 0 and web > 0,
		"After the fight the valley save carries the barrow (DUNG)",
		"goblin killed=%s, spider hp %.1f, skeleton rises in %d ms, ash/char %d cells, silk %d cells, chunks=%s" % [str(killed),
			(spider.ai as MonsterAI).hp, rise_ms, ash, web, str(tags)])

	# ---------------------------------------------------------------- B5 travel (before Continue: same session)
	holder.remove_child(best)
	best.prepare_for_teardown()
	best.free()
	var best_t := _mount(holder, sess)
	var after_t := _snap(best_t)
	_ok("B5", after_t.shared == before.shared and after_t.s0 == before.s0 and after_t.s1 == before.s1,
		"A world rebuilt without a load (travel) keeps the faction as it stood", "%d chars" % String(after_t.shared).length())
	holder.remove_child(best_t)
	best_t.prepare_for_teardown()
	best_t.free()

	# ---------------------------------------------------------------- B4 Continue
	var s2 := ValleySession.new()
	var ld := s2.load_valley(path)
	var ad2 := DungeonBarrowSave.of(s2)
	var staged := ad2 != null and not ad2.staged_shared.is_empty()
	var best2 := _mount(holder, s2)
	var after := _snap(best2)
	_ok("B4", bool(ld.get("ok", false)) and staged and String(after.shared) == String(before.shared),
		"Continue: the faction is byte-exact (alive/dead, hp, positions, rise timer, lair cells)",
		"%d vs %d chars, load=%s" % [String(before.shared).length(), String(after.shared).length(), str(ld.get("error", "ok"))])
	_ok("B4", String(after.s0) == String(before.s0) and String(after.s1) == String(before.s1) and String(after.s1) != "{}",
		"Continue: each slot's kills and hoards are byte-exact", "slot 1: %s" % String(after.s1).substr(0, 140))
	var gob2 := best2.find(String(gob.id))
	var sp2 := best2.find(String(spider.id))
	var sk2 := best2.find(String(skel.id))
	_ok("B4", not bool(gob2.alive) and bool(gob2.loot_rolled) and absf((sp2.ai as MonsterAI).hp - (spider.ai as MonsterAI).hp) < 0.001
			and not bool(sk2.alive) and float(sk2.rise_at) > 0.0 and best2.alive_count() == n_bodies - 2,
		"Continue: the dead stay dead (no second hoard), the wounded stay wounded, the fallen skeleton will still rise",
		"alive %d of %d, spider hp %.1f, skeleton rises at %.2f s" % [best2.alive_count(), best2.occupants.size(), (sp2.ai as MonsterAI).hp, float(sk2.rise_at)])
	for _i in 220:
		best2.tick_combat(0.1, [])
	_ok("B4", bool(sk2.alive) and bool(sk2.risen), "After Continue the fallen skeleton rises on time", "alive=%s" % str(sk2.alive))
	holder.remove_child(best2)
	best2.prepare_for_teardown()
	best2.free()

	# ---------------------------------------------------------------- B6 refused states; a new journey
	var s3 := ValleySession.new()
	var ad3 := DungeonBarrowSave.of(s3)
	var bad := ad3.load_shared_dict({"schema_version": 7, "occupants": []})
	var other := (DungeonBarrowSave.of(s3).load_shared_dict(JSON.parse_string(String(before.shared)) as Dictionary))
	var doc: Dictionary = (ad3.staged_shared as Dictionary)
	doc["layout_hash"] = "0000"
	var best3 := _mount(holder, s3)
	_ok("B6", not bool(bad.get("ok", true)) and bool(other.get("ok", false)) and ad3.last_apply_error != "" and _whole(best3),
		"A malformed save or one of another barrow is refused, and the barrow starts whole",
		"malformed: %s; other: %s" % [str(bad.get("error", "")), ad3.last_apply_error])
	holder.remove_child(best3)
	best3.prepare_for_teardown()
	best3.free()
	var s4 := ValleySession.new()
	var boot4: Dictionary = s4.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0]})
	var best4 := _mount(holder, s4)
	_ok("B2", bool(boot4.get("ok", false)) and _whole(best4) and best4.occupants.size() == n_bodies,
		"A new journey after that one still meets the full faction", "%d bodies" % best4.occupants.size())
	holder.remove_child(best4)
	best4.prepare_for_teardown()
	best4.free()

	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(dir)
	holder.get_parent().remove_child(holder)
	holder.free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("B6", orphans <= 0, "No orphan nodes", "orphans=%d" % orphans)
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)
