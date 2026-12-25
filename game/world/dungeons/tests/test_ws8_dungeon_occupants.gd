extends SceneTree
## WS8 gates: a dungeon worth entering (docs/slice/ws8-dungeon/README.md).
##   W1  Reachability lint (M5 exit) passes on the generated barrow dungeons.
##   W2  The occupant faction spawns: > 0 bodies, >= 3 species, every one on a reachable stand cell.
##   W3  A MatterSim exploiter changes matter cells: the spider spins mon_web (blamed on it) at its quarry.
##   W4  Combat: a scripted player blow damages a monster; a monster blow damages the player through
##       RigActor.receive_hit.
##   W5  A kill rolls loot through LootRoller (the lair's hoard).
##   W6  Determinism: same seed -> same occupant layout hash (and a different seed -> a different one).
##   W7  Draw calls: the whole faction is a handful of MultiMesh draws.
##   W8  Teardown leaves no orphan nodes.
##
## Run headless:
##   godot --headless --path game --script res://world/dungeons/tests/test_ws8_dungeon_occupants.gd

const VALLEY_DUNGEON_SEED := 4001      # valley_world.gd _build_embedded_dungeon fallback seed (the live seed comes from
                                       # ValleyMap.dungeon_zone(); test_ws8_valley_dungeon_combat covers that one)
const EXTRA_SEEDS: Array[int] = [4002, 4017]

var _passed := 0
var _failed := 0
var _digest: PackedStringArray = []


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


static func _build(seed_v: int) -> Dictionary:
	var plan := BarrowHalls.plan_for(seed_v, &"lakeland", &"reliquary")      # as ValleyWorld builds it
	var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
	var walk := DungeonWalkability.lint(built, {keep_reach = true})
	return {built = built, walk = walk}


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8 DUNGEON OCCUPANTS GATES ===")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ---------------------------------------------------------------- W1 reachability lint
	var main := _build(VALLEY_DUNGEON_SEED)
	var walk: Dictionary = main.walk
	var reach: Dictionary = walk.get("reach", {})
	_gate("W1", bool(walk.ok) and reach.size() > 0,
		"Reachability lint passes on the valley's Hollowbone Barrow (seed %d)" % VALLEY_DUNGEON_SEED,
		"violations=%s reached=%d rooms=%d" % [str(walk.violations), int(walk.reached_cells), (walk.reached_rooms as Dictionary).size()],
		"%d" % int(walk.reached_cells))
	var extra_plans: Array = []
	for sd: int in EXTRA_SEEDS:
		var b := _build(sd)
		var w: Dictionary = b.walk
		var md0 := MonsterData.new()
		md0.load_all()
		var pl := DungeonOccupants.plan(b.built, w.get("reach", {}), sd, md0)
		var all_reach := true
		for o: Dictionary in pl.occupants:
			if not DungeonOccupants.is_reachable(w.get("reach", {}), o.cell):
				all_reach = false
		extra_plans.append(pl)
		_gate("W1", bool(w.ok) and bool(pl.ok) and all_reach,
			"Reachability lint passes and occupants stand on reachable cells (seed %d)" % sd,
			"violations=%s occupants=%d" % [str(w.violations), (pl.occupants as Array).size()],
			"%d|%d" % [int(w.reached_cells), (pl.occupants as Array).size()])

	# ---------------------------------------------------------------- W2 spawn
	var holder := Node3D.new()
	holder.name = "WS8Holder"
	root.add_child(holder)
	var best := DungeonBestiary.new()
	holder.add_child(best)
	var vol: VoxelVolume = (main.built as Dictionary).volume
	var dsz := vol.get_size()
	var d_off := Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5)
	var t_setup := Time.get_ticks_msec()
	var summ := best.setup(main.built, reach, VALLEY_DUNGEON_SEED, Vector3.ZERO, d_off, true)
	t_setup = Time.get_ticks_msec() - t_setup
	var species: PackedStringArray = summ.species
	var unreachable := 0
	for rec: Dictionary in best.occupants:
		if not DungeonOccupants.is_reachable(reach, Vector3i(rec.cell)):
			unreachable += 1
	_gate("W2", int(summ.occupants) > 0 and species.size() >= 3 and unreachable == 0,
		"The barrow's occupant faction spawns on reachable cells (>= 3 M5 species)",
		"occupants=%d species=%s unreachable=%d arenas=%d errors=%s setup=%d ms" % [int(summ.occupants), ",".join(species), unreachable, int(summ.arenas), str(summ.errors), t_setup],
		"%d|%s" % [int(summ.occupants), ",".join(species)])

	# A player body (the valley's hero is the same RigActor).
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	var hero := RigWorld.spawn_actor(holder, Vector3(0.0, 0.0, 0.0), 0.0, mat, mat, {}, &"blade", 1001)
	hero.slot = 0
	hero.set_physics_process(false)

	# ---------------------------------------------------------------- W3 MatterSim exploiter
	var spider: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if String(rec.species) == "giant_spider":
			spider = rec
			break
	var web_before := 0
	var web_after := 0
	var blamed := 0
	var web_events := 0
	var ticks_run := 0
	var tick_us := 0.0
	if not spider.is_empty():
		_freeze_others(best, String(spider.id))
		var ar: Dictionary = best.arenas.get(String(spider.room_id), {})
		var centre := (ar.origin as Vector3i) + DungeonBestiary.ARENA_SIZE / 2 if not ar.is_empty() else Vector3i(spider.cell)
		var spot := _stand_near(best, reach, Vector3i(spider.cell), 22, centre)
		hero.global_position = best.cell_to_world(Vector3(spot))
		web_before = best.count_matter(String(spider.room_id), "mon_web")
		var t_tick := Time.get_ticks_usec()
		# four seconds from when it is down: it hangs over the place first and warns before it lets go (DROP_WARN_S), which this
		# row, older than the warning, had counted in (its silk came after 5.0 s of the 4.0 allowed)
		var down := 0
		while down < 40 and ticks_run < 80:
			ticks_run += 1
			down += int(not bool(spider.lurk))
			best.tick_combat(0.1, [{"slot": 0, "actor": hero, "untouchable": false}])
			hero.fsm.hitstop = 0.0
			for me: Dictionary in best.matter_events:
				if String(me.kind) == "exploit_matter_web":
					web_events += 1
			if web_events > 0:
				break
		tick_us = float(Time.get_ticks_usec() - t_tick) / float(maxi(1, ticks_run))
		web_after = best.count_matter(String(spider.room_id), "mon_web")
		blamed = best.blame_cells(String(spider.room_id), (spider.ai as MonsterAI).blame_slot)
	_gate("W3", not spider.is_empty() and web_events > 0 and web_after > web_before and blamed > 0,
		"The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it)",
		"web %d -> %d, blame_slot=%d cells=%d, events=%d, tick %.2f ms over %d frames" % [web_before, web_after,
			(spider.ai as MonsterAI).blame_slot if not spider.is_empty() else -1, blamed, web_events, tick_us / 1000.0, ticks_run],
		"%d|%d" % [web_after - web_before, blamed])

	# ---------------------------------------------------------------- W4 combat both ways
	var skel: Dictionary = {}
	for rec: Dictionary in best.occupants:
		if String(rec.species) == "skeleton":
			skel = rec
			break
	var mon_hp0 := 0.0
	var mon_hp1 := 0.0
	var hit_res: Dictionary = {}
	var hero_hp0 := hero.hp
	var hero_hp1 := hero.hp
	var blow_result := ""
	if not skel.is_empty():
		_freeze_others(best, String(skel.id))
		var spot2 := _stand_near(best, reach, Vector3i(skel.cell), 14, Vector3i(skel.cell))
		hero.global_position = best.cell_to_world(Vector3(spot2))
		var sk_ai: MonsterAI = skel.ai
		mon_hp0 = sk_ai.hp
		var to_m := best.cell_to_world(skel.cell) - hero.global_position
		hit_res = best.apply_player_melee_hit(hero.global_position + Vector3(0, 1.1, 0), to_m, {
			"base_damage": 18.0, "dmg_mult": 1.0, "audio_family": "blunt", "target_id": String(skel.id),
			"reach_total_m": 2.0, "arc_deg": 120.0, "hit_stop_ms": 60,
		}, hero.global_position, 0)
		mon_hp1 = sk_ai.hp
		hero_hp0 = hero.hp
		for _i in 80:
			best.tick_combat(0.1, [{"slot": 0, "actor": hero, "untouchable": false}])
			hero.fsm.hitstop = 0.0
			if hero.hp < hero_hp0:
				break
		hero_hp1 = hero.hp
		blow_result = String(hero.last_hit.get("attack_id", "")) if hero.last_hit is Dictionary else ""
	_gate("W4", bool(hit_res.get("hit", false)) and mon_hp1 < mon_hp0,
		"A scripted player blow damages a barrow occupant",
		"skeleton hp %.1f -> %.1f (crush %.1f dealt)" % [mon_hp0, mon_hp1, float(hit_res.get("damage", 0.0))],
		"%.1f" % (mon_hp0 - mon_hp1))
	_gate("W4", hero_hp1 < hero_hp0 and blow_result.ends_with("_strike"),
		"A monster's blow damages the player through RigActor.receive_hit",
		"hero hp %.1f -> %.1f via %s" % [hero_hp0, hero_hp1, blow_result],
		"%.1f" % (hero_hp0 - hero_hp1))

	# ---------------------------------------------------------------- W5 kill -> loot
	var loot_seen: Array = []
	best.loot_rolled.connect(func(d: Dictionary) -> void: loot_seen.append(d))
	var killed := false
	if not skel.is_empty():
		for _i in 20:
			var r := best.apply_player_melee_hit(hero.global_position + Vector3(0, 1.1, 0), best.cell_to_world(skel.cell) - hero.global_position, {
				"base_damage": 30.0, "dmg_mult": 1.0, "audio_family": "blunt", "target_id": String(skel.id),
				"reach_total_m": 3.0, "arc_deg": 120.0,
			}, hero.global_position, 0)
			if bool(r.get("defeated", false)):
				killed = true
				break
	var loot: Dictionary = loot_seen[0] if not loot_seen.is_empty() else {}
	var slot_loot: Array = best.loot_by_slot.get(0, [])
	_gate("W5", killed and bool(loot.get("ok", false)) and int(loot.get("roll_count", 0)) >= 1 and slot_loot.size() == 1,
		"Killing an occupant rolls its lair hoard through LootRoller (kept for the player's slot)",
		"hoard=%s rolls=%d commodities=%d items=%d" % [String(loot.get("hoard_id", "")), int(loot.get("roll_count", 0)),
			(loot.get("commodities", []) as Array).size(), (loot.get("items", []) as Array).size()],
		"%s|%d" % [String(loot.get("hoard_id", "")), int(loot.get("roll_count", 0))])

	# ---------------------------------------------------------------- W6 determinism
	var md := MonsterData.new()
	md.load_all()
	var p1 := DungeonOccupants.plan(main.built, reach, VALLEY_DUNGEON_SEED, md)
	var p2 := DungeonOccupants.plan(main.built, reach, VALLEY_DUNGEON_SEED, md)
	var other := _build(VALLEY_DUNGEON_SEED)
	var p3 := DungeonOccupants.plan(other.built, (other.walk as Dictionary).get("reach", {}), VALLEY_DUNGEON_SEED, md)
	var p4 := DungeonOccupants.plan(main.built, reach, VALLEY_DUNGEON_SEED + 1, md)
	_gate("W6", String(p1.layout_hash) == String(p2.layout_hash) and String(p1.layout_hash) == String(p3.layout_hash)
			and String(p1.layout_hash) == String(summ.layout_hash) and String(p4.layout_hash) != String(p1.layout_hash),
		"Same seed -> same occupant layout hash (fresh build too); another seed -> another layout",
		"hash=%s other_seed=%s" % [String(p1.layout_hash).substr(0, 16), String(p4.layout_hash).substr(0, 16)],
		String(p1.layout_hash))

	# ---------------------------------------------------------------- W7 draw calls
	var dc := best.get_draw_call_estimate()
	_gate("W7", dc > 0 and dc <= 10,
		"The faction draws as shared MultiMesh rigs (<= 10 draws for every body and lair cell)",
		"draws=%d" % dc, "%d" % dc)

	# ---------------------------------------------------------------- W8 teardown
	best.prepare_for_teardown()
	holder.get_parent().remove_child(holder)
	holder.free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_gate("W8", orphans <= 0, "Teardown leaves no orphan nodes", "orphans=%d" % orphans, "%d" % orphans)

	var digest := RealmRng.hash_variant(_digest)
	print("==========================================")
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	print("WS8_DIGEST=%s" % digest)
	quit(0 if _failed == 0 else 1)


## Puts every other occupant to sleep (far, unprovoked) so one gate watches one body.
static func _freeze_others(best: DungeonBestiary, keep_id: String) -> void:
	for rec: Dictionary in best.occupants:
		if String(rec.id) != keep_id:
			rec.hold_t = 1e9
		else:
			rec.hold_t = 0.0


## A reachable stand cell about `dist` voxels from `c` (the gates' stand-in for walking up to it), the one
## nearest `prefer` among the candidates.
static func _stand_near(_best: DungeonBestiary, reach: Dictionary, c: Vector3i, dist: int, prefer: Vector3i) -> Vector3i:
	var best_p := c
	var best_d := INF
	for r: int in [dist, dist - 4, dist + 4, dist - 8, dist + 8]:
		for d: Vector3i in [Vector3i(r, 0, 0), Vector3i(-r, 0, 0), Vector3i(0, 0, r), Vector3i(0, 0, -r),
				Vector3i(r * 7 / 10, 0, r * 7 / 10), Vector3i(-r * 7 / 10, 0, r * 7 / 10),
				Vector3i(r * 7 / 10, 0, -r * 7 / 10), Vector3i(-r * 7 / 10, 0, -r * 7 / 10)]:
			for dy in range(-3, 4):
				var p := c + d + Vector3i(0, dy, 0)
				if reach.has(p):
					var dd := Vector2(p.x - prefer.x, p.z - prefer.z).length()
					if dd < best_d:
						best_d = dd
						best_p = p
					break
		if best_d < INF:
			return best_p
	return best_p
