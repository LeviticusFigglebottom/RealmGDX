extends "res://tests/life/test_fix_defeat.gd"
## Cloud X, V85: beaten below ground is ONE defeat at ONE price, waking clear of the foes, also for one who only stands
## still. New Journey, the W key to the barrow, E down the stair, and he lets them come.
##   LD0  New Journey boots; he goes down by E
##   LD1  standing still among them he goes down once
##   LD2  one price (one row in journey.defeats, the purse paid what the row says), told in words
##   LD3  he wakes up the stair, out of the barrow, on his feet; every living foe is at its post and knows nothing of him,
##        also the one he had struck (it used to hunt him for good); whoever was dead is dead
##   LD4  40 s of standing where he woke: no second defeat
##   LD5  F5 and F9 there: the same purse, the same dead, no defeat more
##   LD6  E again at once: 10 s at the foot of the stair nobody fights him; the way back out is his
##   LD7  a second descent, standing still: one more defeat, one more price. Downs and prices are the same number
##   LD8  F5 while he lies there: the file holds the whole defeat, and F9 finds him up the stair and paid
##   LV1  the Sunken Vault: struck down among the bones he wakes by the way in, not at the altar, at no full health, hours gone
##   LV2  30 s there standing still: no second fall; the bones are back in their places
##   LV3  home: the fall is in the journey's record, and its hours are on the clock
##   PLANTED (self-tests, must be refused): the spot where he fell; a foe that still hunts him; the altar in the Vault
## Staged by code, and said so in the log: one barrow foe killed and one struck before the first fall (so that there is
## progress to keep), the living struck before the second (left alone they do not always find him in time); a down when the foes do not reach him within 120 s; the Vault's down (its bones woken by code).
##   godot --headless --path game --script res://tests/life/test_life_dungeon_defeat.gd

const S := 1.0 / 16.0
var downs := 0


func kept_rows() -> Array:
	return (v.session.journey.get("defeats", []) as Array)


func dead_below() -> int:
	var b: DungeonBestiary = v.world.bestiary_at(v.world.dungeon_entrance_world())
	return b.occupants.size() - b.alive_count()


## Every living foe of the barrow at home and ignorant of the slot.
func at_posts() -> Dictionary:
	var b: DungeonBestiary = v.world.bestiary_at(v.world.dungeon_entrance_world())
	for rec: Dictionary in b.occupants:
		if bool(rec.alive) and (bool(rec.awake) or int(rec.hurt_by_slot) == v.local_slot or Vector3(rec.cell).distance_to(Vector3(rec.home)) * S > 1.0):
			return {"ok": false, "who": "%s awake %s hurt by %d, %.1f m from its post" % [String(rec.id), str(rec.awake), int(rec.hurt_by_slot), Vector3(rec.cell).distance_to(Vector3(rec.home)) * S]}
	return {"ok": true, "who": "all at their posts"}


func go_down() -> bool:
	for _t in 4:
		if v._in_dungeon:
			break
		await go(barrow_at(), 1.0)
		await key(KEY_E)
		await _frames(40)
	return v._in_dungeon


func stand_below(max_s := 120.0) -> String:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0) and not downed() and v._in_dungeon:
		var near := {}
		var bd := 80.0
		for r: Dictionary in foes():
			var d := v.player_actor.global_position.distance_to(r["pos"])
			if d < bd:
				bd = d
				near = r
		if not near.is_empty() and bd > 2.5:
			await walk_keys(near["pos"], 2.0, 8.0, false)
		else:
			await _idle(1.0)
	if downed():
		downs += 1
		return "by their blows after %.0f s" % (float(Time.get_ticks_msec() - t0) / 1000.0)
	v.player_actor._down()
	await _frames(2)
	downs += 1
	return "by code (they did not reach him in %.0f s)" % max_s


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await ZJ.begin(self, "life_dungeon_defeat")
	v = j.get("v")
	if not _gate("LD0", bool(j.get("ok", false)), "New Journey boots the valley", String(j.get("error", ""))):
		await _end(j, base_orphans)
		return
	await _frames(60)
	if not _gate("LD0", await go_down(), "E at the barrow's mouth takes him down"):
		await _end(j, base_orphans)
		return
	var b: DungeonBestiary = v.world.bestiary_at(v.player_actor.global_position)
	b._damage_occupant(b.occupants[0], 9999.0, "crush", v.local_slot, Vector3.FORWARD, 0, "staged")
	b._damage_occupant(b.occupants[b.occupants.size() - 1], 3.0, "cut", v.local_slot, Vector3.FORWARD, 0, "staged")
	var struck: Dictionary = b.occupants[b.occupants.size() - 1]
	var dead0 := dead_below()
	print("    staged: %s killed, %s struck (hurt_by %d)" % [String(b.occupants[0].id), String(struck.id), int(struck.hurt_by_slot)])
	var how1 := await stand_below()
	_gate("LD1", downed() and downs == 1, "standing still below he goes down", how1)
	var w := await fall_and_wake("barrow")
	var plan: Dictionary = w.get("plan", {})
	_gate("LD2", not w.is_empty() and kept_rows().size() == 1 and int(w.fell.purse) - int(w.purse) == int((kept_rows()[0] as Dictionary)["coin_taken"]) and promised(w)
		and int(plan.get("hours", 0)) > 0, "one price, told", "%s; purse %d -> %d; '%s'" % [str(kept_rows()), int(w.get("fell", {}).get("purse", -1)), int(w.get("purse", -1)), String(w.get("toast", ""))])
	if w.is_empty():
		await _end(j, base_orphans)
		return
	_gate("LD2", String(plan.get("victor", "")) in ["undead", "beast", "monster_intelligent"] or how1.begins_with("by code"), "what fell upon him has its own name (goblins rob, bones do not)", String(plan.get("victor", "")))
	var posts := at_posts()
	_gate("LD3", not bool(w.dungeon) and String(plan.get("woke", "")) == "barrow_stair" and not bool(w.downed) and float(w.hp_frac) >= 0.74
		and bool(posts.ok) and dead_below() == dead0, "up the stair, on his feet, three quarters whole; the living at their posts, the dead dead",
		"woke %s, hp %.0f%%, %s, dead %d (%d)" % [String(plan.get("woke", "")), float(w.hp_frac) * 100.0, String(posts.who), dead_below(), dead0])
	struck.awake = true
	struck.hurt_by_slot = v.local_slot
	_gate("LDp", not bool(at_posts().ok) and flat(w.fell.pos, w.pos) > SAFE_M, "PLANTED: a foe that still hunts him is caught by LD3's check, and the spot where he fell is not where he woke", String(at_posts().who))
	b.stand_down(v.local_slot)
	var ns := await no_second_defeat(w, 40.0)
	_gate("LD4", bool(ns.ok), "40 s of standing where he woke: no second defeat", "defeats +%d, lowest hp %.0f" % [int(ns.seq), float(ns.lowest)])
	var kept := purse()
	await key(KEY_F5)
	await _frames(20)
	await key(KEY_F9)
	await _frames(60)
	_gate("LD5", purse() == kept and kept_rows().size() == 1 and dead_below() == dead0 and not downed(), "F5 and F9: the same purse, the same dead, no defeat more",
		"purse %d (%d), rows %d, dead %d (%d)" % [purse(), kept, kept_rows().size(), dead_below(), dead0])
	b = v.world.bestiary_at(v.world.dungeon_entrance_world())
	var again := await go_down()
	var fought := false
	var end := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < end:
		await process_frame
		fought = fought or b.is_player_in_combat(v.local_slot)
	await key(KEY_E)
	await _frames(40)
	var out := not v._in_dungeon
	_gate("LD6", again and not fought and out, "down again at once: nobody waits for him at the stair, and it takes him up", "down %s, fought %s, out %s" % [str(again), str(fought), str(out)])
	await go_down()
	for rec: Dictionary in b.occupants:          # staged, as before the first fall: one is struck, and comes for him
		if bool(rec.alive):
			b._damage_occupant(rec, 3.0, "cut", v.local_slot, Vector3.FORWARD, 0, "staged")
	var how2 := await stand_below()
	w = await fall_and_wake("barrow, second")
	_gate("LD7", not w.is_empty() and kept_rows().size() == 2 and downs == 2 and seq() == downs, "a second descent: one more defeat, one more price",
		"%s; downs %d, prices %d" % [how2, downs, kept_rows().size()])
	await no_second_defeat(w, 9.0)               # past the grace: the next down is a new one
	await go_down()
	v.player_actor._down()                        # by code: the key has to fall into the 2.5 s he lies there
	await _frames(6)
	var lay := downed()
	await key(KEY_F5)
	await _frames(20)
	var paid := purse()
	var n_rows := kept_rows().size()
	v.session.surfaces.credit_coin(v.local_slot, 7)
	await key(KEY_F9)
	await _frames(60)
	_gate("LD8", lay and n_rows == 3 and kept_rows().size() == 3 and purse() == paid and not v._in_dungeon and not downed(), "F5 while he lies there: the file holds the whole defeat",
		"lay %s, rows %d after F5, %d after F9, purse %d (%d), below %s" % [str(lay), n_rows, kept_rows().size(), purse(), paid, str(v._in_dungeon)])
	await _vault(j)
	await _end(j, base_orphans)


func _vault(j: Dictionary) -> void:
	var launcher: RealmLauncher = j["launcher"]
	(launcher.get("_world_host") as Node).child_entered_tree.connect(func(n: Node) -> void:
		if "player_session_override" in n:
			n.set("player_session_override", 1))
	var before := kept_rows().size()
	var clock0 := ValleyOrientation.visible_minute(v)
	launcher.travel_to_realm("dungeon")
	await _frames(40)
	var d := launcher.active_world
	var fight: VaultFight = d.get("vault_fight")
	for _i in 600:
		if fight != null:
			break
		await _frames(1)
		fight = d.get("vault_fight")
	if not _gate("LV0", fight != null and d.get("vault_journey") != null, "the Vault with its bones, the journey with him"):
		return
	await _frames(10)
	var hero: RigActor = d.get("vault_hero")
	var way_in := hero.global_position
	var altar: Vector3 = d.call("get_reliquary_altar_position")
	hero.global_position = altar + Vector3(0.0, 0.05, 1.2)
	fight.bestiary.wake_dormant(0.1)              # staged: the first seal's waking
	await _idle(3.0)
	hero._down()                                   # staged: the last blow
	for _i in 900:
		await _frames(1)
		if not hero.is_down():
			break
	var at := hero.global_position
	var fell: Dictionary = fight.last_fall
	_gate("LV1", not fell.is_empty() and flat(at, way_in) < 1.5 and hero.hp / hero.max_hp <= 0.55 and int(fell.get("hours", 0)) > 0, "struck down in the Vault he wakes by the way in, hurt, hours later",
		"%.1f m from the way in, %.1f m from the altar, hp %.0f of %.0f, %s" % [flat(at, way_in), flat(at, altar), hero.hp, hero.max_hp, str(fell)])
	_gate("LVp", flat(altar + Vector3(0.0, 0.05, 1.2), way_in) >= 1.5, "PLANTED: the altar, where he used to stand up, is refused by LV1's check")
	var again := 0
	var end := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end:
		await process_frame
		again += int(hero.is_down())
	_gate("LV2", again == 0 and not fight.bestiary.is_player_in_combat(0), "30 s of standing there: nobody comes for him")
	launcher.travel_to_realm("valley")
	await _frames(60)
	v = launcher.active_world as LivingValley
	var gone := ValleyOrientation.visible_minute(v) - clock0
	_gate("LV3", kept_rows().size() == before + 1 and gone >= int(fell.get("hours", 0)) * 60, "home: the fall is in the journey's record and its hours are gone",
		"%d rows (%d before), %d minutes" % [kept_rows().size(), before, gone])
