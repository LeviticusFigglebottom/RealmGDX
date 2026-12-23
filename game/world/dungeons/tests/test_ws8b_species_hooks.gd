extends SceneTree
## WS8b gates, item 3: the M5 bestiary hooks the WS8 faction lacked (data/monsters/species.json, archetypes.json).
##   S1  A skeleton cut down rises again after its `reassembles` seconds (20 s), once, at half health; not before.
##   S2  Slain by a crushing blow it does not rise (its bones are smashed).
##   S3  Its fallen bones smashed with a mace, or burned by Flame, before the 20 s are up: it does not rise.
##   S4  A giant spider lurks on the ceiling and drops on a quarry within its `drop` reach (6 m): it lands at the
##       hero's side and its blow lands through RigActor.receive_hit.
##   S4d He leaves while she comes: her shadow goes with the place, and is there again at the next visit
##   S5  An awake spider spits silk (`web_shot`) at a quarry beyond biting range: the quarry is snared (MonsterAI's
##       +35 %), after the spit's readable wind-up.
##   S5b A bite he stepped away from leaves no venom and costs nothing; one that lands leaves its venom.
##   S7  Two spiders of one room do not drop together: each stirs, seen and heard, DROP_WARN_S before it may let go, and
##       the second waits DROP_NEXT_S or for the death of the first. Plant (`-- plant=together`): the first is forgotten.
##   S6  The faction draws in no more than 6 calls; no orphans.
## Run: godot --headless --path game --script res://world/dungeons/tests/test_ws8b_species_hooks.gd

const Rig := preload("res://world/dungeons/tests/ws8b_barrow_rig.gd")
const SLOT := 0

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


static func _swing(best: DungeonBestiary, hero: RigActor, rec: Dictionary, family: String, dmg: float) -> Dictionary:
	return best.apply_player_melee_hit(hero.global_position + Vector3(0, 1.1, 0), best.cell_to_world(rec.cell) - hero.global_position, {
		"base_damage": dmg, "dmg_mult": 1.0, "audio_family": family, "target_id": String(rec.id),
		"reach_total_m": 60.0, "arc_deg": 360.0, "hit_stop_ms": 60,
	}, hero.global_position, SLOT)


## A place to stand about a metre from it with a clear line to it. (He used to be put a metre east whatever was there: the
## first skeleton of this seed lies 0.9 m from a wall, so he stood in the stone and struck out of it.)
func _beside(best: DungeonBestiary, main: Dictionary, rec: Dictionary) -> Vector3:
	var at := Vector3(rec.cell)
	var out := at + Vector3(16, 0, 0)
	var bd := INF
	for c_v: Variant in main.reach:
		var c := Vector3(c_v as Vector3i)
		var d := absf(Vector2(c.x - at.x, c.z - at.z).length() - 16.0)
		if d < bd and absf(c.y - at.y) <= 3.0 and not best.wall_between(at, c):
			bd = d
			out = c
	return best.cell_to_world(out)


static func _kill(best: DungeonBestiary, hero: RigActor, rec: Dictionary, family: String) -> bool:
	for _i in 30:
		if bool(_swing(best, hero, rec, family, 30.0).get("defeated", false)):
			return true
	return false


static func _wait(best: DungeonBestiary, seconds: float) -> void:
	var n := roundi(seconds / 0.1)
	for _i in n:
		best.tick_combat(0.1, [])


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== WS8b SPECIES HOOKS ===")
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var main := Rig.build()
	var holder := Node3D.new()
	holder.name = "WS8bHooks"
	root.add_child(holder)
	var hero := Rig.hero(holder, SLOT, 2301)
	var notices: Array[String] = []
	var draws: Array[int] = []

	# ---------------------------------------------------------------- S1 reassembling
	var b1 := Rig.bestiary(holder, main)
	b1.notice.connect(func(t: String) -> void: notices.append(t))
	var sk: Dictionary = Rig.first(b1, "skeleton")
	Rig.freeze_others(b1, [String(sk.id)])
	hero.global_position = _beside(b1, main, sk)
	var killed := _kill(b1, hero, sk, "blade")
	var rise_s := float(sk.rise_s)
	var pending := float(sk.rise_at) >= 0.0
	_wait(b1, rise_s - 0.5)
	var early := bool(sk.alive)
	_wait(b1, 1.0)
	var rose := bool(sk.alive) and bool(sk.risen)
	var hp_r := (sk.ai as MonsterAI).hp
	_wait(b1, 2.0)
	var stood := float(sk.rise_anim_t) < 0.0
	var re_killed := _kill(b1, hero, sk, "blade")
	_wait(b1, rise_s + 5.0)
	_ok("S1", killed and pending and rise_s == 20.0 and not early and rose and absf(hp_r - (sk.ai as MonsterAI).max_hp * 0.5) < 0.01 and stood,
		"A skeleton cut down rises again after its 20 s, at half health; not before",
		"rise_s=%.0f alive at %.1f s: %s, at %.1f s: %s, hp %.1f" % [rise_s, rise_s - 0.5, str(early), rise_s + 0.5, str(rose), hp_r])
	_ok("S1", re_killed and not bool(sk.alive) and float(sk.rise_at) < 0.0,
		"It rises once: cut down again, it stays down", "alive=%s rise_at=%.1f" % [str(sk.alive), float(sk.rise_at)])
	_ok("S1", notices.any(func(t: String) -> bool: return t.contains("rises again")),
		"The player is told the bones knit and it rises", str(notices.filter(func(t: String) -> bool: return t.contains("bones"))))
	draws.append(b1.get_draw_call_estimate())
	b1.prepare_for_teardown()
	holder.remove_child(b1)
	b1.free()

	# ---------------------------------------------------------------- S2 crushed
	var b2 := Rig.bestiary(holder, main)
	var sk2: Dictionary = Rig.first(b2, "skeleton")
	Rig.freeze_others(b2, [String(sk2.id)])
	hero.global_position = _beside(b2, main, sk2)
	var k2 := _kill(b2, hero, sk2, "blunt")
	_wait(b2, 25.0)
	_ok("S2", k2 and not bool(sk2.alive) and bool(sk2.bones_broken),
		"Slain by a crushing blow, a skeleton does not rise", "alive after 25 s: %s" % str(sk2.alive))

	# ---------------------------------------------------------------- S3 bones smashed / burned
	var sk3: Dictionary = Rig.first(b2, "skeleton", 1)
	var smashed := {}
	var burned := {}
	if not sk3.is_empty():
		Rig.freeze_others(b2, [String(sk3.id)])
		hero.global_position = _beside(b2, main, sk3)
		_kill(b2, hero, sk3, "blade")
		_wait(b2, 5.0)
		smashed = _swing(b2, hero, sk3, "blunt", 20.0)
		_wait(b2, 20.0)
	_ok("S3", not sk3.is_empty() and String(smashed.get("bones", "")) == "scattered" and not bool(sk3.alive),
		"A mace on the fallen bones scatters them: it does not rise", "result=%s alive after 25 s: %s" % [str(smashed.get("bones", "")), str(sk3.get("alive", "?"))])
	var b3 := Rig.bestiary(holder, main)
	var sk4: Dictionary = Rig.first(b3, "skeleton")
	Rig.freeze_others(b3, [String(sk4.id)])
	hero.global_position = _beside(b3, main, sk4)
	b3.tick_combat(0.05, Rig.rows(hero))
	_kill(b3, hero, sk4, "blade")
	_wait(b3, 3.0)
	burned = b3.register_projectile_hit({"position": b3.cell_to_world(sk4.cell) + Vector3(0.2, 0.1, 0.0), "normal": Vector3.UP,
		"variant": "spell_bolt", "element": "fire", "damage": 24.0, "shooter_id": hero.actor_id})
	_wait(b3, 22.0)
	_ok("S3", String((burned.get("bones", {}) as Dictionary).get("bones", "")) == "burned" and not bool(sk4.alive),
		"Flame on the fallen bones burns them: it does not rise", "alive after 25 s: %s" % str(sk4.alive))
	draws.append(b2.get_draw_call_estimate())
	draws.append(b3.get_draw_call_estimate())
	for b: DungeonBestiary in [b2, b3]:
		b.prepare_for_teardown()
		holder.remove_child(b)
		b.free()

	# ---------------------------------------------------------------- S4 the spider's drop
	var b4 := Rig.bestiary(holder, main)
	var sp: Dictionary = Rig.first(b4, "giant_spider")
	Rig.freeze_others(b4, [String(sp.id)])
	var lurk0 := bool(sp.lurk)
	# (Headless MultiMesh keeps no instance transforms: the drawn position is read from the bestiary.)
	var on_ceiling := b4._visual_pos(sp).y > b4.cell_to_world(sp.cell).y + 1.5
	var spot := Rig.stand_at_range(main.reach, Vector3i(sp.cell), 3.0, 5.5, 4.0)
	hero.global_position = b4.cell_to_world(Vector3(spot))
	hero.hp = hero.vitals.max_hp if hero.vitals != null else hero.hp
	var hp0 := hero.hp
	var d0 := hero.global_position.distance_to(b4.cell_to_world(sp.cell))
	var saw_windup := false
	var ticks := 0
	for _i in 30:
		ticks += 1
		b4.tick_combat(0.1, Rig.rows(hero))
		hero.fsm.hitstop = 0.0
		if String(sp.special) == "drop":
			saw_windup = true
		if hero.hp < hp0:
			break
	var d1 := hero.global_position.distance_to(b4.cell_to_world(sp.cell))
	var atk := String(hero.last_hit.get("attack_id", "")) if hero.last_hit is Dictionary else ""
	_ok("S4", lurk0 and on_ceiling and saw_windup and not bool(sp.lurk) and hero.hp < hp0 and atk == "giant_spider_strike" and d1 < 1.4,
		"The spider drops from the ceiling onto a quarry within 6 m, and its blow lands through receive_hit",
		"lurking=%s on_ceiling=%s %.1f m -> %.1f m, hero hp %.1f -> %.1f via %s in %d ticks" % [str(lurk0), str(on_ceiling), d0, d1, hp0, hero.hp, atk, ticks])
	draws.append(b4.get_draw_call_estimate())
	b4.prepare_for_teardown()
	holder.remove_child(b4)
	b4.free()

	# ---------------------------------------------------------------- S4b she lands where he stood when she let go
	var fell: Array[String] = []
	var fair := true
	var shows := 0
	var left := 0
	for off: float in [0.4, 1.6]:              # still within her blow, and out of it
		var b4b := Rig.bestiary(holder, main)
		var sq: Dictionary = Rig.first(b4b, "giant_spider")
		Rig.freeze_others(b4b, [String(sq.id)])
		var stood4 := b4b.cell_to_world(Vector3(Rig.stand_at_range(main.reach, Vector3i(sq.cell), 3.0, 5.5, 4.0)))
		hero.global_position = stood4
		hero.hp = hero.vitals.max_hp if hero.vitals != null else hero.hp
		var hq := hero.hp
		var moved := false
		for _i in 40:
			b4b.tick_combat(0.1, Rig.rows(hero))
			hero.fsm.hitstop = 0.0
			if String(sq.special) == "drop" and not moved:
				moved = true
				var away := (stood4 - b4b.cell_to_world(sq.cell)) * Vector3(1, 0, 1)
				hero.global_position = stood4 + away.normalized() * off
			shows = maxi(shows, b4b.get_children().filter(func(n: Node) -> bool: return n is DropWarning).size())
			if moved and String(sq.special) == "":
				break
		b4b.tick_combat(0.1, Rig.rows(hero))
		left += b4b.get_children().filter(func(n: Node) -> bool: return n is DropWarning and not n.is_queued_for_deletion()).size()
		var landed := Vector2(b4b.cell_to_world(sq.cell).x - stood4.x, b4b.cell_to_world(sq.cell).z - stood4.z).length()
		fair = fair and moved and not bool(sq.lurk) and landed < 1.6 and (hero.hp < hq) == (off < 1.0)
		fell.append("he %.1f m from the place: she lands %.2f m from it, health %.0f to %.0f" % [off, landed, hq, hero.hp])
		b4b.prepare_for_teardown()
		holder.remove_child(b4b)
		b4b.free()
	_ok("S4b", fair, "She lands where he stood when she let go: one step away saves him, half a step does not", "; ".join(fell))
	_ok("S4c", shows == 1 and left == 0, "Her shadow is there while she comes, and gone when she has landed", "at most %d at once, %d left over" % [shows, left])

	# ---------------------------------------------------------------- S4d he leaves while she comes, twice
	var kept: Array[WeakRef] = []
	var orphans: Array[int] = []
	var again := true
	for visit in 3:                             # (the first fills what is kept for good; the next two must add nothing)
		var bv := Rig.bestiary(holder, main)
		var sv: Dictionary = Rig.first(bv, "giant_spider")
		Rig.freeze_others(bv, [String(sv.id)])
		hero.global_position = bv.cell_to_world(Vector3(Rig.stand_at_range(main.reach, Vector3i(sv.cell), 3.0, 5.5, 4.0)))
		hero.hp = hero.vitals.max_hp if hero.vitals != null else hero.hp
		var up: Array = []
		for _i in 40:
			bv.tick_combat(0.1, Rig.rows(hero))
			hero.fsm.hitstop = 0.0
			up = bv.get_children().filter(func(n: Node) -> bool: return n is DropWarning)
			if not up.is_empty():
				break
		again = again and up.size() == 1
		for n: Node in up:
			kept.append(weakref(n))
		up.clear()
		bv.prepare_for_teardown()
		holder.remove_child(bv)
		bv.free()
		await process_frame
		orphans.append(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	var alive := kept.filter(func(w: WeakRef) -> bool: return w.get_ref() != null).size()
	_ok("S4d", again and alive == 0 and orphans[1] == orphans[0] and orphans[2] == orphans[1], "Her shadow goes with the place when he leaves while she comes, and is there anew at the next visit",
		"%d of 3 visits showed it, %d still alive, orphans %s" % [kept.size(), alive, str(orphans)])

	# ---------------------------------------------------------------- S5b a bite that misses leaves no venom, one that lands does
	for lands: bool in [false, true]:
		var bm := Rig.bestiary(holder, main)
		var sm: Dictionary = Rig.first(bm, "giant_spider")
		Rig.freeze_others(bm, [String(sm.id)])
		sm.lurk = false
		sm.web_cool_t = 1e9
		var by := bm.cell_to_world(Vector3(Rig.stand_at_range(main.reach, Vector3i(sm.cell), 0.9, 1.8, 1.3)))
		hero.global_position = by
		hero.vitals.reset()
		hero.hp = hero.vitals.max_hp
		var hm := hero.hp
		var tried := false
		var results: Array[String] = []
		var note := func(ev: Dictionary) -> void: results.append("%s %.1f" % [ev.get("result", "?"), float(ev.get("hp_lost", 0.0))])
		bm.enemy_attack_resolved.connect(note)
		var poisoned := 0
		for _i in 90:
			bm.tick_combat(0.1, Rig.rows(hero))
			hero.fsm.hitstop = 0.0
			if (sm.ai as MonsterAI).state == &"telegraph" and not tried:
				tried = true
				if not lands:
					hero.global_position = by + ((by - bm.cell_to_world(sm.cell)) * Vector3(1, 0, 1)).normalized() * 2.5
			for deb: Dictionary in (sm.ai as MonsterAI).debuffs_by_slot.values():
				poisoned = maxi(poisoned, int(deb.get("venom", 0)))
			if not results.is_empty():
				break
		var after := hero.hp
		sm.hold_t = 1e9
		for _i in 8:
			bm.tick_combat(0.1, Rig.rows(hero))
			hero.fsm.hitstop = 0.0
		_ok("S5b", results.size() == 1 and (poisoned > 0) == lands and (hero.hp < hm) == lands and results[0].begins_with("hit") == lands,
			"A bite that %s" % ("lands leaves venom" if lands else "misses leaves none and costs nothing"),
			"%s; venom %d steps, health %.1f to %.1f, a while later %.1f" % [results, poisoned, hm, after, hero.hp])
		bm.prepare_for_teardown()
		holder.remove_child(bm)
		bm.free()

	# ---------------------------------------------------------------- S5c silk he stepped aside from
	for aside: bool in [false, true]:
		var bs := Rig.bestiary(holder, main)
		var ss: Dictionary = Rig.first(bs, "giant_spider")
		Rig.freeze_others(bs, [String(ss.id)])
		ss.lurk = false
		ss.web_cool_t = 0.0
		var stood5 := bs.cell_to_world(Vector3(Rig.stand_at_range(main.reach, Vector3i(ss.cell), 4.0, 8.0, 5.0)))
		hero.global_position = stood5
		var aimed := false
		var snare := 0
		for _i in 60:
			bs.tick_combat(0.1, Rig.rows(hero))
			hero.fsm.hitstop = 0.0
			var on := String(ss.special) == "web_shot"
			if on and not aimed:
				aimed = true
				if aside:
					hero.global_position = stood5 + ((stood5 - bs.cell_to_world(ss.cell)) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, PI / 2.0) * 1.5
			elif aimed and not on:
				break
		for deb: Dictionary in (ss.ai as MonsterAI).debuffs_by_slot.values():
			snare = maxi(snare, int(deb.get("snared", 0)))
		_ok("S5c", aimed and (snare == 0) == aside, "Silk %s" % ("he stepped aside from does not catch him" if aside else "he stood still for catches him"), "aimed %s, %d steps of snare" % [aimed, snare])
		bs.prepare_for_teardown()
		holder.remove_child(bs)
		bs.free()

	# ---------------------------------------------------------------- S5 the spider's web-spit
	var b5 := Rig.bestiary(holder, main)
	var sp5: Dictionary = Rig.first(b5, "giant_spider")
	Rig.freeze_others(b5, [String(sp5.id)])
	sp5.lurk = false
	var spot5 := Rig.stand_at_range(main.reach, Vector3i(sp5.cell), 4.0, 8.0, 5.0)
	hero.global_position = b5.cell_to_world(Vector3(spot5))
	var shot: Dictionary = {}
	var snared := 0
	var windup_seen := false
	for _i in 40:
		b5.tick_combat(0.1, Rig.rows(hero))
		hero.fsm.hitstop = 0.0
		for c: Dictionary in b5.get_lock_on_candidates(SLOT):
			if String(c.id) == String(sp5.id) and String(c.state) == "windup":
				windup_seen = true
		for me: Dictionary in b5.matter_events:
			if String(me.kind) == "web_shot":
				shot = me
		if not shot.is_empty():
			snared = int(((sp5.ai as MonsterAI).debuffs_by_slot.get(SLOT, {}) as Dictionary).get("snared", 0))
			break
	var d5 := hero.global_position.distance_to(b5.cell_to_world(sp5.cell))
	_ok("S5", not shot.is_empty() and int(shot.slot) == SLOT and snared > 0 and windup_seen,
		"An awake spider spits silk at a quarry beyond biting range, after a readable wind-up: the quarry is snared",
		"%.1f m, event=%s snared=%d silk cells=%d" % [d5, str(not shot.is_empty()), snared, int(shot.get("placed", 0))])
	draws.append(b5.get_draw_call_estimate())
	b5.prepare_for_teardown()

	# ---------------------------------------------------------------- S7 one at a time
	var pair: Array = []
	var b7: DungeonBestiary = null
	for more in 40:                          # this barrow has one spider or two: the first number that gives it two
		if b7 != null:
			b7.prepare_for_teardown()
			holder.remove_child(b7)
			b7.free()
		b7 = Rig.bestiary(holder, {built = main.built, reach = main.reach, seed = int(main.seed) + more})
		if b7.occupants.filter(func(r: Dictionary) -> bool: return String(r.species) == "giant_spider").size() >= 2:
			break
	for rec: Dictionary in b7.occupants:
		if String(rec.species) == "giant_spider" and (pair.is_empty() or String((pair[0] as Dictionary).room_id) == String(rec.room_id)):
			pair.append(rec)
	var ids := pair.map(func(r: Dictionary) -> String: return String(r.id))
	Rig.freeze_others(b7, ids)
	var stirred := {}
	var let_go := {}
	b7.stirring.connect(func(id: String, _at: Vector3) -> void: stirred[id] = b7.sim_time)
	var together := OS.get_cmdline_user_args().has("plant=together")
	if pair.size() >= 2:
		var mid := (Vector3((pair[0] as Dictionary).cell) + Vector3((pair[1] as Dictionary).cell)) * 0.5
		hero.global_position = b7.cell_to_world(Vector3(Rig.stand_at_range(main.reach, Vector3i(mid), 0.0, 5.0, 0.5)))
	for _i in 140:
		if together:
			b7._dropped.clear()
		b7.tick_combat(0.1, Rig.rows(hero))
		hero.fsm.hitstop = 0.0
		hero.hp = hero.vitals.max_hp if hero.vitals != null else 100.0
		for r: Dictionary in pair:
			if not bool(r.lurk) and not let_go.has(String(r.id)):
				let_go[String(r.id)] = b7.sim_time
	var warned := let_go.size() >= 2 and let_go.keys().all(func(id: String) -> bool: return stirred.has(id) and float(let_go[id]) - float(stirred[id]) >= DungeonBestiary.DROP_WARN_S - 0.01 and float(let_go[id]) - float(stirred[id]) < 3.0)
	var times := let_go.values()
	times.sort()
	_ok("S7", warned and float(times[1]) - float(times[0]) >= DungeonBestiary.DROP_NEXT_S - 0.5, "Two spiders of one room come down one after the other, each after its warning",
		"%d in the room; stirred %s, came down %s" % [pair.size(), str(stirred), str(let_go)])
	b7.prepare_for_teardown()

	# ---------------------------------------------------------------- S6
	_ok("S6", draws.all(func(n: int) -> bool: return n > 0 and n <= 6), "The faction draws in no more than 6 calls", str(draws))
	holder.get_parent().remove_child(holder)
	holder.free()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	_ok("S6", orphans <= 0, "Teardown leaves no orphan nodes", "orphans=%d" % orphans)
	print("SUMMARY: %d/%d PASS, %d FAIL (%d ms)" % [_passed, _passed + _failed, _failed, Time.get_ticks_msec() - t0])
	quit(0 if _failed == 0 else 1)
