extends SceneTree
## WS8c gates, items 2 and 3: the barrow's fire and its occupants' awareness in the save, and a load of a save
## without the barrow (docs/slice/ws8c/README.md).
##   F1  A calm barrow saves calm: no flame, no fuel alight, no cell off ambient, every body unaware; Continue
##       gives the same calm state, byte for byte.
##   F2  A fight with fire burning (slot 1's Flame on the goblins' straw; skeletons alerted to slot 1, one of them
##       struck by it), then the valley save: the DUNG chunk carries the fire (flame cells, fuel alight, heat) and
##       the alerted bodies.
##   F3  Continue (a new ValleySession reads the save, the barrow is mounted as ValleyWorld mounts it): the same
##       burning cells, flame cells and temperatures (byte-exact), the alerted occupants alert to the same slot,
##       with their quarry, grudge and last sight of it; the whole faction is byte-exact.
##   F4  After Continue the fire burns on (the saved fuel catches again on the first step) and an alerted body
##       keeps its quarry at 12 m (inside its leash, beyond its waking range), where a calm one sleeps on.
##   F5  A save of the older schema (1: no fire, no awareness) still loads: calm and cold.
##   F6  Quick-loading, in the running session, a save without the barrow (no DUNG chunk, as before WS8b) resets
##       the barrow to the fresh journey's faction, whether the old barrow leaves before or after the new one
##       mounts; a quick-load of a save with it restores it; travel still keeps the faction; no orphans.
## Run: godot --headless --path game --script res://world/dungeons/tests/test_ws8c_barrow_fire_save.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")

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
	var plan := BarrowHalls.plan_for(d_seed, &"lakeland", d_theme)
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


static func _drop(holder: Node3D, best: DungeonBestiary) -> void:
	holder.remove_child(best)
	best.prepare_for_teardown()
	best.free()


static func _canon(best: DungeonBestiary) -> String:
	return RealmRng.canonical_json(best.capture_state())


static func _first(best: DungeonBestiary, species: String, skip := 0) -> Dictionary:
	return Rig.first(best, species, skip)


## Per arena: [flame cells, fuel cells alight, cells off ambient].
static func _fire_counts(st: Dictionary) -> Dictionary:
	var out := {}
	for rid: Variant in (st.arenas as Dictionary).keys():
		var a: Dictionary = st.arenas[rid]
		var fl := 0
		for v: Variant in (a.get("flame", {}) as Dictionary).values():
			fl += (v as Array).size()
		out[String(rid)] = [fl, (a.get("burning", []) as Array).size(), (a.get("temps", []) as Array).size() / 2]
	return out


## Canonical JSON of each arena's fire part only (flame, burning, temps, focus).
static func _fire_json(st: Dictionary) -> String:
	var d := {}
	for rid: Variant in (st.arenas as Dictionary).keys():
		var a: Dictionary = st.arenas[rid]
		d[String(rid)] = {"flame": a.get("flame", {}), "burning": a.get("burning", []), "temps": a.get("temps", []), "focus": a.get("focus", [])}
	return RealmRng.canonical_json(d)


static func _calm(st: Dictionary) -> bool:
	for c: Variant in _fire_counts(st).values():
		if int(c[0]) != 0 or int(c[1]) != 0 or int(c[2]) != 0:
			return false
	for o: Dictionary in st.occupants:
		if bool(o.get("awake", true)) or int(o.get("target_slot", 0)) != -1 or int(o.get("hurt_by_slot", 0)) != -1 \
				or String(o.get("ai_state", "")) != "idle" or not (o.get("aggro_milli", [1]) as Array).is_empty() \
				or not (o.get("seen", [1]) as Array).is_empty():
			return false
	return true


static func _whole(best: DungeonBestiary) -> bool:
	for rec: Dictionary in best.occupants:
		var ai: MonsterAI = rec.ai
		if not bool(rec.alive) or ai.hp != ai.max_hp or bool(rec.loot_rolled):
			return false
	return best.loot_by_slot.is_empty() and best.kills_by_slot.is_empty() and not best.occupants.is_empty()


static func _hit(best: DungeonBestiary, rec: Dictionary, family: String, dmg: float, slot: int) -> Dictionary:
	var at := best.cell_to_world(rec.cell) + Vector3(1.0, 0.0, 0.0)
	return best.apply_player_melee_hit(at + Vector3(0, 1.1, 0), best.cell_to_world(rec.cell) - at, {
		"base_damage": dmg, "dmg_mult": 1.0, "audio_family": family, "target_id": String(rec.id),
		"reach_total_m": 3.0, "arc_deg": 360.0}, at, slot)


## Burning fuel cells of `room_id` among `idx_list` (MatterSim's own flag, read by probe).
static func _alight(best: DungeonBestiary, room_id: String, idx_list: Array) -> int:
	var a: Dictionary = best.arenas.get(room_id, {})
	if a.is_empty():
		return 0
	var n := 0
	for idx_v: Variant in idx_list:
		if bool((a.reactor as SimReactor).sim.probe(DungeonBestiary._idx_cell(int(idx_v))).get("burning", false)):
			n += 1
	return n


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8c BARROW FIRE AND AWARENESS SAVE ===")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var dir := OS.get_user_data_dir().path_join("test_ws8c_barrow_fire_save")
	DirAccess.make_dir_recursive_absolute(dir)
	var p_calm := dir.path_join("ws8c_calm.rlmsav")
	var p_fire := dir.path_join("ws8c_fire.rlmsav")
	var p_old := dir.path_join("ws8c_no_barrow.rlmsav")
	var p_with := dir.path_join("ws8c_with_barrow.rlmsav")
	var holder := Node3D.new()
	holder.name = "WS8cSave"
	root.add_child(holder)
	var hero := Rig.hero(holder, 1, 9201)

	# ---------------------------------------------------------------- F1 calm
	var s0 := ValleySession.new()
	s0.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0, 1]})
	var b0 := _mount(holder, s0)
	var fresh_json := _canon(b0)
	var st0: Dictionary = b0.capture_state()
	var cap_t0 := Time.get_ticks_usec()
	b0.capture_state()
	var cap_calm_us := Time.get_ticks_usec() - cap_t0
	var sv0 := s0.save_valley(p_calm, {}, {keep_backup = false})
	_drop(holder, b0)
	var s0b := ValleySession.new()
	var ld0 := s0b.load_valley(p_calm)
	var b0b := _mount(holder, s0b)
	_ok("F1", bool(sv0.get("ok", false)) and bool(ld0.get("ok", false)) and int(st0.schema_version) == 3 and _calm(st0)
			and _canon(b0b) == fresh_json and _whole(b0b),
		"A calm barrow saves calm, and Continue gives it back calm, byte for byte",
		"%d bodies, fire per arena %s, capture %d us" % [st0.occupants.size(), str(_fire_counts(st0)), cap_calm_us])
	_drop(holder, b0b)

	# ---------------------------------------------------------------- F2 a fight with fire burning
	var sess := ValleySession.new()
	sess.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0, 1]})
	var best := _mount(holder, sess)
	var gob := _first(best, "goblin_tribe")
	var sk := _first(best, "skeleton")
	var sk_b := _first(best, "skeleton", 1)
	# The hero (slot 1) walks into the crypt: the skeletons near him wake and take him as their quarry.
	hero.global_position = best.cell_to_world(sk.cell) + Vector3(2.5, 0.0, 0.0)
	for _i in 6:
		best.tick_combat(0.1, Rig.rows(hero))
		hero.fsm.hitstop = 0.0
	_hit(best, sk, "blade", 12.0, 1)
	# Slot 1's Flame on the goblins' straw; the fire is still burning when the game is saved.
	var warren: Dictionary = best.arenas.get(String(gob.room_id), {})
	var box: Array = (warren.boxes as Array)[0]
	var c := (Vector3(box[0] as Vector3i) + Vector3(box[1] as Vector3i)) * 0.5 + Vector3(warren.origin as Vector3i)
	best.register_projectile_hit({"position": best.cell_to_world(c) + Vector3(0, 0.07, 0), "normal": Vector3.UP,
		"variant": "spell_bolt", "element": "fire", "damage": 24.0, "shooter_id": hero.actor_id, "dir": Vector3(1, -0.2, 0)})
	for _i in 15:
		best.tick_combat(0.1, Rig.rows(hero))
		hero.fsm.hitstop = 0.0
	var alerted: Array[String] = []
	for rec: Dictionary in best.occupants:
		if bool(rec.alive) and bool(rec.awake) and (rec.ai as MonsterAI).target_slot == 1:
			alerted.append(String(rec.id))
	var cap_t1 := Time.get_ticks_usec()
	var st1: Dictionary = best.capture_state()
	var cap_fire_us := Time.get_ticks_usec() - cap_t1
	var before := _canon(best)
	var fire_before := _fire_json(st1)
	var counts := _fire_counts(st1)
	var wc: Array = counts.get(String(gob.room_id), [0, 0, 0])
	var sv := sess.save_valley(p_fire, {}, {keep_backup = false})
	var sk_o: Dictionary = {}
	for o: Dictionary in st1.occupants:
		if String(o.id) == String(sk.id):
			sk_o = o
	_ok("F2", bool(sv.get("ok", false)) and (sv.get("chunks", []) as Array).has("DUNG") and int(wc[0]) + int(wc[1]) > 0
			and int(wc[2]) > 0 and alerted.has(String(sk.id)) and bool(sk_o.get("awake", false)) and int(sk_o.get("target_slot", -1)) == 1
			and int(sk_o.get("hurt_by_slot", -1)) == 1 and not (sk_o.get("aggro_milli", []) as Array).is_empty()
			and not (sk_o.get("seen", []) as Array).is_empty(),
		"A fight with fire burning is saved: the lair's fire and heat, and the bodies alerted to slot 1",
		"warren: %d flame cells, %d fuel cells alight, %d cells off ambient; alerted to slot 1: %s; capture %d us, %d chars" % [
			int(wc[0]), int(wc[1]), int(wc[2]), str(alerted), cap_fire_us, before.length()])

	# ---------------------------------------------------------------- F3 Continue
	_drop(holder, best)
	var s2 := ValleySession.new()
	var ld := s2.load_valley(p_fire)
	var best2 := _mount(holder, s2)
	var st2: Dictionary = best2.capture_state()
	_ok("F3", bool(ld.get("ok", false)) and _fire_json(st2) == fire_before,
		"Continue mid-fire: the same flame cells, fuel cells alight and temperatures, byte for byte",
		"%d vs %d chars of fire" % [fire_before.length(), _fire_json(st2).length()])
	var same_alert := not alerted.is_empty()
	for id: String in alerted:
		var r2 := best2.find(id)
		if not bool(r2.awake) or (r2.ai as MonsterAI).target_slot != 1:
			same_alert = false
	var sk2 := best2.find(String(sk.id))
	var ai2: MonsterAI = sk2.ai
	_ok("F3", same_alert and int(sk2.hurt_by_slot) == 1 and float(ai2.aggro_by_slot.get(1, 0.0)) > 0.0 and ai2.actors_by_slot.has(1),
		"Continue: the alerted occupants are still alert to the same slot (quarry, grudge, last sight)",
		"%d alerted, skeleton aggro %.1f, state %s" % [alerted.size(), float(ai2.aggro_by_slot.get(1, 0.0)), String(ai2.state)])
	_ok("F3", _canon(best2) == before, "Continue: the whole faction is byte-exact", "%d chars" % before.length())

	# ---------------------------------------------------------------- F4 it goes on
	var burning_saved: Array = ((st1.arenas as Dictionary)[String(gob.room_id)] as Dictionary).get("burning", [])
	hero.global_position = best2.cell_to_world(sk2.cell) + Vector3(12.0, 0.0, 0.0)
	best2.tick_combat(0.1, Rig.rows(hero))
	hero.fsm.hitstop = 0.0
	var relit := _alight(best2, String(gob.room_id), burning_saved)
	var fire_after := best2.count_matter(String(gob.room_id), "fire")
	_ok("F4", (burning_saved.is_empty() or relit * 2 >= burning_saved.size()) and (relit + fire_after) > 0,
		"After Continue the fire burns on: the saved fuel catches again on the first step",
		"%d of %d saved fuel cells alight again, %d flame cells" % [relit, burning_saved.size(), fire_after])
	for _i in 3:
		best2.tick_combat(0.1, Rig.rows(hero))
	var still := bool(sk2.awake) and ai2.target_slot == 1
	# The same 12 m on a fresh barrow: the skeleton sleeps on.
	var s3 := ValleySession.new()
	s3.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0, 1]})
	var b3 := _mount(holder, s3)
	var sk3 := b3.find(String(sk.id))
	sk3.cell = Vector3(sk2.cell)
	(sk3.ai as MonsterAI).cell_pos = Vector3(sk2.cell)
	for _i in 4:
		b3.tick_combat(0.1, Rig.rows(hero))
	_ok("F4", still and not bool(sk3.awake),
		"An alerted body keeps its quarry at 12 m (inside its leash); a calm one sleeps on there",
		"restored awake=%s target=%d; fresh awake=%s" % [str(sk2.awake), ai2.target_slot, str(sk3.awake)])
	_drop(holder, b3)
	_drop(holder, best2)

	# ---------------------------------------------------------------- F5 schema 1
	var s5 := ValleySession.new()
	s5.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0, 1]})
	var v1: Dictionary = JSON.parse_string(before) as Dictionary
	v1["schema_version"] = 1
	v1["layout_hash"] = "the narrow barrow"              # saved before the halls were widened
	for o: Variant in v1.occupants:
		(o as Dictionary)["cell"] = [1, 1, 1]
		for k: String in ["awake", "target_slot", "hurt_by_slot", "ai_state", "aggro_milli", "seen"]:
			(o as Dictionary).erase(k)
	for a: Variant in (v1.arenas as Dictionary).values():
		for k2: String in ["flame", "burning", "temps", "focus"]:
			(a as Dictionary).erase(k2)
	var ad5 := DungeonBarrowSave.of(s5)
	var r5 := ad5.load_shared_dict(v1)
	var b5 := _mount(holder, s5)
	var st5: Dictionary = b5.capture_state()
	var gob5 := b5.find(String(gob.id))
	var homes := true
	for rec5: Dictionary in b5.occupants:
		homes = homes and Vector3(rec5.cell) == Vector3(rec5.home)
	_ok("F5", homes and bool(r5.get("ok", false)) and ad5.last_apply_error == "" and _calm(st5) and _canon(b5) != fresh_json
			and bool(gob5.loot_rolled) == bool((st1.occupants as Array).filter(func(o: Dictionary) -> bool: return String(o.id) == String(gob.id))[0].loot_rolled),
		"A schema-1 (WS8b) state, from the narrow barrow, still loads: the faction as saved, at its new places, calm and cold",
		"apply error '%s', calm=%s" % [ad5.last_apply_error, str(_calm(st5))])
	_drop(holder, b5)

	# ---------------------------------------------------------------- F6 a save without the barrow
	var s6 := ValleySession.new()
	s6.boot({preset = "old_empire", seed = 42, jump_in_year = 2, player_slots = [0, 1]})
	var b6 := _mount(holder, s6)
	var gs6 := s6.game_session
	var ad6: Object = gs6.get_subsystem(DungeonBarrowSave.SUB_NAME)
	gs6.unregister_subsystem(DungeonBarrowSave.SUB_NAME)   # a save as made before WS8b: no barrow in it
	# ...and no site dungeons either (SiteDungeonSave shares the DUNG chunk since 2026-12-19, aa6f820a).
	var sd6: Object = gs6.get_subsystem(SiteDungeonSave.SUB_NAME)
	if sd6 != null:
		gs6.unregister_subsystem(SiteDungeonSave.SUB_NAME)
	var sv6 := s6.save_valley(p_old, {}, {keep_backup = false})
	gs6.register_subsystem(DungeonBarrowSave.SUB_NAME, ad6)
	if sd6 != null:
		gs6.register_subsystem(SiteDungeonSave.SUB_NAME, sd6)
	var no_dung := bool(sv6.get("ok", false)) and not (sv6.get("chunks", []) as Array).has("DUNG")
	# A fight, then travel: the faction is carried.
	var g6 := _first(b6, "goblin_tribe")
	for _i in 10:
		if bool(_hit(b6, g6, "blade", 30.0, 0).get("defeated", false)):
			break
	var fought := _canon(b6)
	_drop(holder, b6)
	var b6t := _mount(holder, s6)
	var travel_ok := _canon(b6t) == fought and not _whole(b6t)
	# Quick-load the old save in the running session (the old barrow leaves, then the new one mounts).
	var ld6 := s6.load_valley(p_old)
	_drop(holder, b6t)
	var b6l := _mount(holder, s6)
	var reset_a := bool(ld6.get("ok", false)) and _whole(b6l) and _canon(b6l) == fresh_json
	# Fight again; quick-load again, this time the new barrow mounts before the old one leaves.
	for _i in 10:
		if bool(_hit(b6l, _first(b6l, "goblin_tribe"), "blade", 30.0, 0).get("defeated", false)):
			break
	var ld6b := s6.load_valley(p_old)
	var b6m := _mount(holder, s6)
	_drop(holder, b6l)
	var reset_b := bool(ld6b.get("ok", false)) and _whole(b6m) and _canon(b6m) == fresh_json
	_ok("F6", no_dung and travel_ok and reset_a and reset_b,
		"Quick-loading a save without the barrow resets it to the fresh journey's faction (either mount order); travel still carries it",
		"save without DUNG=%s, travel kept=%s, reset (leave, mount)=%s, reset (mount, leave)=%s" % [str(no_dung), str(travel_ok), str(reset_a), str(reset_b)])
	# A quick-load of a save with the barrow restores it, in the same running session.
	for _i in 10:
		if bool(_hit(b6m, _first(b6m, "goblin_tribe"), "blade", 30.0, 1).get("defeated", false)):
			break
	var with_json := _canon(b6m)
	var sv6w := s6.save_valley(p_with, {}, {keep_backup = false})
	_hit(b6m, _first(b6m, "skeleton"), "blade", 20.0, 0)
	var ld6w := s6.load_valley(p_with)
	_drop(holder, b6m)
	var b6w := _mount(holder, s6)
	_ok("F6", bool(sv6w.get("ok", false)) and bool(ld6w.get("ok", false)) and _canon(b6w) == with_json and with_json != fresh_json,
		"Quick-loading a save with the barrow in the running session restores the saved faction", "%d chars" % with_json.length())
	_drop(holder, b6w)

	for p: String in [p_calm, p_fire, p_old, p_with]:
		DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(dir)
	holder.get_parent().remove_child(holder)
	holder.free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("F6", orphans <= 0, "No orphan nodes", "orphans=%d" % orphans)
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)
