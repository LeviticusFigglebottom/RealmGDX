extends SceneTree
## WS8b gates, item 1: arrows and spells hit the barrow's occupants (docs/slice/ws8b/README.md).
##   R1  A bow arrow (RangedArrowProjectile, flying) strikes a skeleton through DungeonBestiary.projectile_sweep and
##       damages it through the melee path (MonsterAI weakness: pierce x0.4), with the shooter's player slot as cause.
##   R2  Arrows kill it: the kill and the crypt hoard go to that slot.
##   R3  A Flame staff bolt hurts a goblin as heat, for that slot.
##   R4  Flame landing on the goblins' straw (the bolt lodges on the floor) sets the bedding alight through MatterSim:
##       the cells are blamed on the caster's slot, and a goblin standing in the fire burns, for that slot.
##   R5  Flame on the spider's silk burns the web away.
##   R6  An impact outside the barrow is not the barrow's; the faction draws in no more than 6 calls; no orphans.
## Run: godot --headless --path game --script res://world/dungeons/tests/test_ws8b_ranged_spells.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const SLOT := 1                       # not slot 0, so a default could not pass for the cause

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


func _fire(holder: Node3D, from: Vector3, at: Vector3, variant: String, element: String, dmg: float, shooter: int) -> RangedArrowProjectile:
	var speed := 58.0 if variant != "spell_bolt" else 34.0
	var grav := RangedArrowProjectile.GRAVITY if variant != "spell_bolt" else 1.2
	var sol := RangedArrowProjectile.solve_launch(from, at, speed, grav)
	var proj := RangedArrowProjectile.create_launched(from, sol.velocity as Vector3, variant, "steel", dmg, 0.25, shooter, element)
	proj.gravity = grav
	proj.collision_mask = 1               # world only: the hero's own hurtboxes stand at the muzzle
	proj.set_physics_process(false)
	holder.add_child(proj)
	var space := holder.get_world_3d().direct_space_state
	for _i in 240:
		if proj.step_ballistic(1.0 / 60.0, space) or not proj.is_flying():
			break
	return proj


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8b RANGED & SPELLS ===")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var main := Rig.build()
	var holder := Node3D.new()
	holder.name = "WS8bHolder"
	root.add_child(holder)
	var best := Rig.bestiary(holder, main)
	var hero := Rig.hero(holder, SLOT, 2201)
	var hits: Array = []
	best.combat_hit.connect(func(d: Dictionary) -> void: hits.append(d))
	var reach: Dictionary = main.reach

	# ---------------------------------------------------------------- R1/R2 arrows on a skeleton
	var skel := Rig.first(best, "skeleton")
	Rig.freeze_others(best, [])
	var spot := Rig.stand_at_range(reach, Vector3i(skel.cell), 3.0, 6.0, 4.0)
	hero.global_position = best.cell_to_world(Vector3(spot))
	best.tick_combat(0.05, Rig.rows(hero))           # the barrow learns which body is which slot's
	var hp_before := {}
	for r0: Dictionary in best.occupants:
		hp_before[String(r0.id)] = (r0.ai as MonsterAI).hp
	var aim := best.cell_to_world(skel.cell) + Vector3(0.0, 0.6, 0.0)
	var muzzle := hero.global_position + Vector3(0.0, 1.45, 0.0)
	var arrow := _fire(holder, muzzle, aim, "arrow", "arcane", 30.0, hero.actor_id)
	var info := arrow.last_hit_info
	var tres: Dictionary = info.get("target_result", {})
	# The crypt's dead stand close: the arrow takes whichever skeleton stands first on its path.
	if not best.find(String(info.get("target_id", ""))).is_empty():
		skel = best.find(String(info.get("target_id", "")))
	var sk_ai: MonsterAI = skel.ai
	var hp0 := float(hp_before.get(String(skel.id), sk_ai.max_hp))
	_ok("R1", arrow.is_lodged() and String(skel.species) == "skeleton" and String(info.get("target_id", "")) == String(skel.id) and sk_ai.hp < hp0
			and String(tres.get("source", "")) == "arrow" and float(sk_ai.damage_taken_from_slot.get(SLOT, 0.0)) > 0.0
			and absf((hp0 - sk_ai.hp) - float(info.get("damage", 0.0)) * 0.4) < 0.05,
		"A flying arrow strikes the skeleton and wounds it through the melee path, for the shooter's slot",
		"hp %.1f -> %.1f (arrow %.1f%s, pierce x0.4), target=%s source=%s slot %d took %.1f" % [hp0, sk_ai.hp,
			float(info.get("damage", 0.0)), " headshot" if bool(info.get("is_headshot", false)) else "", String(info.get("target_id", "")),
			String(tres.get("source", "")), SLOT, float(sk_ai.damage_taken_from_slot.get(SLOT, 0.0))])
	var killed := false
	for _i in 20:
		var a2 := _fire(holder, muzzle, best.cell_to_world(skel.cell) + Vector3(0.0, 0.6, 0.0), "arrow", "arcane", 30.0, hero.actor_id)
		if bool((a2.last_hit_info.get("target_result", {}) as Dictionary).get("defeated", false)):
			killed = true
			break
	var loot: Array = best.loot_by_slot.get(SLOT, [])
	_ok("R2", killed and not bool(skel.alive) and int(best.kills_by_slot.get(SLOT, 0)) == 1 and loot.size() == 1
			and String((loot[0] as Dictionary).get("hoard_id", "")) == "crypt_hoard",
		"Arrows kill it in the crypt: the kill and the crypt hoard are the shooter's slot's",
		"kills[%d]=%d loot=%s" % [SLOT, int(best.kills_by_slot.get(SLOT, 0)), str(loot.map(func(e: Dictionary) -> String: return String(e.hoard_id)))])

	# ---------------------------------------------------------------- R3 a Flame bolt on a goblin
	var gob := Rig.first(best, "goblin_tribe")
	var g_ai: MonsterAI = gob.ai
	var gspot := Rig.stand_at_range(reach, Vector3i(gob.cell), 2.5, 5.0, 3.0)
	hero.global_position = best.cell_to_world(Vector3(gspot))
	best.tick_combat(0.05, Rig.rows(hero))
	var ghp0 := g_ai.hp
	var bolt := _fire(holder, hero.global_position + Vector3(0.0, 1.45, 0.0), best.cell_to_world(gob.cell) + Vector3(0.0, 0.5, 0.0),
		"spell_bolt", "fire", 24.0, hero.actor_id)
	var bres: Dictionary = bolt.last_hit_info.get("target_result", {})
	_ok("R3", String(bolt.last_hit_info.get("target_id", "")) == String(gob.id) and g_ai.hp < ghp0
			and String(bres.get("damage_type", "")) == "heat" and float(g_ai.damage_taken_from_slot.get(SLOT, 0.0)) > 0.0,
		"A Flame bolt burns a goblin (heat), for the caster's slot",
		"hp %.1f -> %.1f type=%s source=%s" % [ghp0, g_ai.hp, String(bres.get("damage_type", "")), String(bres.get("source", ""))])

	# ---------------------------------------------------------------- R4 Flame on the goblins' straw
	var warren: Dictionary = best.arenas.get(String(gob.room_id), {})
	var straw_before := best.count_matter(String(gob.room_id), "thatch")
	var lit := false
	var blamed := 0
	var fire_seen := 0
	var straw_after := straw_before
	var burn_hp0 := 0.0
	var burn_hp1 := 0.0
	var burnt_for_slot := 0.0
	var victim: Dictionary = Rig.first(best, "goblin_tribe", 1) if not Rig.first(best, "goblin_tribe", 1).is_empty() else gob
	if not warren.is_empty() and not (warren.boxes as Array).is_empty():
		var box: Array = (warren.boxes as Array)[0]
		var a_org := Vector3(warren.origin as Vector3i)
		var straw_c := (Vector3(box[0] as Vector3i) + Vector3(box[1] as Vector3i)) * 0.5 + a_org
		# The goblin sleeps on that pallet; the hero stands off and casts at the straw beside it.
		victim.cell = Vector3(straw_c.x + 3.0, straw_c.y - 0.0, straw_c.z)
		(victim.ai as MonsterAI).cell_pos = Vector3(victim.cell)
		burn_hp0 = (victim.ai as MonsterAI).hp
		var floor := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(6.0, 0.1, 6.0)
		cs.shape = bs
		floor.add_child(cs)
		holder.add_child(floor)
		floor.global_position = best.cell_to_world(straw_c) + Vector3(0.0, 0.0625 - 0.05, 0.0)   # the straw's top face
		hero.global_position = best.cell_to_world(straw_c) + Vector3(-3.5, 0.0, 0.5)
		best.tick_combat(0.05, Rig.rows(hero))
		Rig.freeze_others(best, [])
		var fb := _fire(holder, hero.global_position + Vector3(0.0, 1.45, 0.0), best.cell_to_world(straw_c) + Vector3(0.0, 0.07, 0.0),
			"spell_bolt", "fire", 24.0, hero.actor_id)
		lit = fb.is_lodged() and int(warren.get("lit_by_slot", -1)) == SLOT
		var far := [{"slot": SLOT, "actor": hero, "untouchable": true}]
		for _i in 160:
			best.tick_combat(0.05, far)
			fire_seen = maxi(fire_seen, best.count_matter(String(gob.room_id), "fire"))
		straw_after = best.count_matter(String(gob.room_id), "thatch")
		blamed = best.blame_cells(String(gob.room_id), DungeonBestiary.PLAYER_BLAME_BASE + SLOT)
		burn_hp1 = (victim.ai as MonsterAI).hp
		burnt_for_slot = float((victim.ai as MonsterAI).damage_taken_from_slot.get(SLOT, 0.0))
		holder.remove_child(floor)
		floor.free()
	_ok("R4", lit and fire_seen > 0 and straw_after < straw_before and blamed > 0,
		"Flame on the goblins' straw sets it alight through MatterSim, blamed on the caster's slot",
		"lit_by_slot=%d fire peak %d cells, straw %d -> %d, cells blamed on blame slot %d: %d" % [int(warren.get("lit_by_slot", -1)),
			fire_seen, straw_before, straw_after, DungeonBestiary.PLAYER_BLAME_BASE + SLOT, blamed])
	_ok("R4", burn_hp1 < burn_hp0 and burnt_for_slot > 0.0,
		"A goblin sleeping in the burning straw burns, the harm the caster's slot's",
		"%s hp %.1f -> %.1f (slot %d: %.1f)" % [String(victim.id), burn_hp0, burn_hp1, SLOT, burnt_for_slot])

	# ---------------------------------------------------------------- R5 Flame on the spider's silk
	var spider := Rig.first(best, "giant_spider")
	var hollow: Dictionary = best.arenas.get(String(spider.room_id), {})
	var web0 := 0
	var web1 := 0
	var web_peak := 0
	if not hollow.is_empty():
		var centre := (hollow.origin as Vector3i) + DungeonBestiary.ARENA_SIZE / 2
		var wc := DungeonBestiary.ARENA_SIZE / 2 + Vector3i(8, 0, 0)
		wc.y = 2
		(hollow.reactor as SimReactor).spin_spider_web(wc, 6, 5, (spider.ai as MonsterAI).blame_slot)
		(hollow.boxes as Array).append([wc - Vector3i(6, 0, 1), wc + Vector3i(6, 5, 1)])
		best.heat_arena(String(spider.room_id))
		web0 = best.count_matter(String(spider.room_id), "mon_web")
		web_peak = web0
		var hit_at := best.cell_to_world(Vector3(Vector3i(centre.x + 8, (hollow.origin as Vector3i).y + 3, centre.z)))
		var r5 := best.register_projectile_hit({"position": hit_at, "normal": Vector3.UP, "variant": "spell_bolt", "element": "fire",
			"damage": 24.0, "shooter_id": hero.actor_id, "dir": Vector3(1, 0, 0)})
		var far2 := [{"slot": SLOT, "actor": hero, "untouchable": true}]
		for _i in 200:
			best.tick_combat(0.05, far2)
		web1 = best.count_matter(String(spider.room_id), "mon_web")
		_ok("R5", not (r5.get("matter", {}) as Dictionary).is_empty() and web1 < web0,
			"Flame on the spider's silk burns the web away",
			"web %d -> %d, ops=%s" % [web0, web1, str((r5.get("matter", {}) as Dictionary).get("ops", []))])
	else:
		_ok("R5", false, "Flame on the spider's silk burns the web away", "no web hollow")

	# ---------------------------------------------------------------- R6 bounds, draws, teardown
	var outside := best.register_projectile_hit({"position": Vector3(5000, 0, 5000), "variant": "arrow", "damage": 30.0,
		"shooter_id": hero.actor_id, "target_id": String(gob.id)})
	_ok("R6", not bool(outside.get("hit", true)) and best.get_draw_call_estimate() in range(1, 7),
		"An impact outside the barrow is not the barrow's; the faction draws in no more than 6 calls",
		"draws=%d" % best.get_draw_call_estimate())
	best.prepare_for_teardown()
	RangedArrowProjectile.clear_lodged_pool(true)
	holder.get_parent().remove_child(holder)
	holder.free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("R6", orphans <= 0, "Teardown leaves no orphan nodes", "orphans=%d" % orphans)
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)
