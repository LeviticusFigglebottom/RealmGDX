extends SceneTree
## Cloud DB part 3 live reach (docs/cloud/db/LOOT.md, docs/cloud/db/REACH.md "Loot"): in the living valley with the
## region on (seed 1, a new journey), by player commands only (teleport to stand, the mouth's interact key, the
## interact key on reward points and stairs, the talk's choice):
##   DL1 the mouth's key takes the player into a site level whose level 0 holds reward rooms
##   DL2 opening each reward room with the interact key puts the manifest's meant things into the ItemLedger (each with
##       its db row, a maker and a past) and its coin into the one purse (ValleySurfaces), the ledger's coin equal to
##       it; nothing else (the old random chest and the ripple's weapon stay shut): the ledger grew by the finds only
##   DL3 the boss room's hoard is the kind's boss hoard, once: a unique of the kind, marked taken in the world
##   DL4 a second press on an emptied room gives nothing
##   DL5 out by the mouth, into a second site, down its stair: the room there gives a keepsake; its owner (a named
##       person of the town) is promised in the save
##   DL6 talking to the owner offers it back; the choice gives it home: out of the ledger, the reward into the purse,
##       the promise "returned" in the save (round-trips), a Gift deed in the town's people
## [NEEDS PC GPU REVIEW] nothing here is a look (the toast's words are printed).
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_loot_reach.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 300000

var fails := 0
var passes := 0
var hero: RigActor = null
var _tmp_dirs: Array[String] = []


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	_run.call_deferred()


## He does not fight back here and the levels' foes are awake: on a slow machine they had him down (and out at the mouth)
## before he stood at the point. These tests prove what the key does there, not that he lives: he is kept whole.
func _frames(n: int) -> void:
	for _i in n:
		if hero != null and hero.vitals != null:
			hero.vitals.hp = hero.vitals.max_hp
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("db_loot_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


## Walks up to `slot`'s mouth and presses the interact key (as the S reach test does).
func _enter(lv: LivingValley, vw: ValleyWorld, e: Dictionary) -> bool:
	var slot := int(e["slot"])
	var m: Vector2 = e["mouth"]
	var to_arch := ((e["pos"] as Vector2) - m).normalized()
	vw.teleport_player(lv.player_actor, Vector3(m.x - to_arch.x * 0.5, vw.ground_y_at(m.x, m.y) + 0.4, m.y - to_arch.y * 0.5))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and vw.is_held(lv.player_actor):
		await _frames(1)
	await _frames(20)
	lv.player_actor.face_yaw = atan2(to_arch.x, to_arch.y)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	lv.action_context_interact()
	var t_hold := Time.get_ticks_msec()   # the stepped builder may hold him at the door or stair while the level is finished (SiteDescent)
	while (SiteDescent.is_waiting(lv) or vw.is_held(lv.player_actor)) and Time.get_ticks_msec() - t_hold < 180000:
		_on_his_feet(lv)
		await physics_frame
	await _frames(20)
	return lv._in_dungeon and ValleyWorld.dungeon_slot_at(lv.player_actor.global_position) == slot


## The foes come for him while he waits at a stair, and a full machine makes the wait long: beaten, he woke outside and the
## chest's key did nothing (DL5, now and then). How he fares in a fight is other suites' matter.
func _on_his_feet(lv: LivingValley) -> void:
	if lv.player_actor != null and lv.player_actor.vitals != null:
		lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp


## Stands at mission point `pid` of the slot's current level and presses the interact key. The site_dungeon_interact
## answer and the loot the DB loot said ({} when none).
func _use(lv: LivingValley, vw: ValleyWorld, slot: int, pid: String) -> Dictionary:
	var sd := vw.site_dungeons
	var mp: Dictionary = (sd.state(slot).built.mission_points as Dictionary).get(pid, {})
	vw.teleport_player(lv.player_actor, sd._stand_world(slot, mp.pos as Vector3i))
	await _frames(3)
	var t_ground := Time.get_ticks_msec()      # he is held until the ground there is live: seconds on a full machine
	while vw.is_held(lv.player_actor) and Time.get_ticks_msec() - t_ground < 60000:
		_on_his_feet(lv)
		await physics_frame
	if lv.has_meta(&"db_loot_last"):
		lv.remove_meta(&"db_loot_last")
	# (nobody at him: with a foe at his side the key opens no chest, ValleyKeyGate; that is test_bout_and_guard's matter)
	var foes := lv.player_ctrl.lock.providers.duplicate()
	lv.player_ctrl.lock.providers.clear()
	await process_frame
	var near := sd.nearest_use(slot, lv.player_actor.global_position)
	var used := lv.site_dungeon_interact()
	if not used:
		print("     the key does nothing: slot here %d, at the mouth %s, prompt '%s', held %s, in the dungeon %s, he at %s, last defeat %s" % [lv.site_dungeon_slot_here(), sd.at_mouth(slot, lv.player_actor.global_position), sd.use_prompt(slot, near), vw.is_held(lv.player_actor), lv._in_dungeon, str(lv.player_actor.global_position), str(lv.last_defeat).left(300)])
	lv.player_ctrl.lock.providers.assign(foes)
	await _frames(2)
	return {used = used, nearest = String(near.get("id", "")), loot = lv.get_meta(&"db_loot_last", {})}


func _priced(vw: ValleyWorld, slot: int, room: String) -> bool:
	var plan: Dictionary = vw.site_dungeons.site_for_slot(slot).plan
	return SitePosts.rewards(plan).any(func(r: Dictionary) -> bool: return String(r.room) == room and bool(r.get("priced", false)))


func _open_handed(vw: ValleyWorld, slot: int, plan: Dictionary, room: String) -> bool:
	return not _priced(vw, slot, room) and SiteLive.guard_of(plan, "reward", room) == ""


func _db_items(led: ItemLedger, slot: int) -> Dictionary:
	var out := {}
	for it: ItemModel in led.list_items(slot):
		var m := SiteLootGrant.meta(it)
		if not m.is_empty():
			out[it.item_id] = it
	return out


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	var vw: ValleyWorld = lv.world
	if vw == null or vw.region == null:
		_ok(false, "DL0 the valley is up with the region on")
		_end()
		return
	vw.arrival_timeout_s = 280.0
	var sess: ValleySession = lv.session
	hero = lv.player_actor
	var ps_slot := lv.local_slot
	var led: ItemLedger = sess.m9_world.item_ledger
	var save := SiteDungeonSave.of(sess)
	# the sites: the first whose level 0 holds reward rooms with finds; the first with a keepsake one stair down
	var pick := {}
	var keep := {}
	var keeps: Array = []                 # every keepsake the region's sites hold; the one taken is one below a stair when there is one
	for e: Dictionary in vw.region.design.entrances:
		var s := int(e["slot"])
		vw.ensure_dungeon(s, vw.roster_spec(s))
		var st: Dictionary = vw.site_dungeons.state(s) if vw.site_dungeons != null else {}
		if st.is_empty():
			continue
		var m := SiteLoot.manifest_of(sess, st.plan)
		for rw: Dictionary in st.plan.mission.rewards:
			var sl := SiteLootRoller.slice_for(m, String(rw.room))
			for f: Dictionary in sl.get("finds", []):
				if String(f.cls) == "keepsake":
					keeps.append({e = e, room = String(rw.room), level = int(rw.level)})
		var has0 := false
		for id: String in (st.built.mission_points as Dictionary).keys():
			has0 = has0 or id.begins_with("reward:")
		# the site with most chests on level 0 that open at one press (no price, no riddle over them)
		var free := (st.plan.mission.rewards as Array).filter(func(rw: Dictionary) -> bool: return int(rw.level) == 0 and _open_handed(vw, s, st.plan, String(rw.room))).size()
		if has0 and (pick.is_empty() or free > int(pick.free)):
			pick = {e = e, plan = st.plan, free = free}
	# (a chest that asks a price takes more than one press: test_db_posts_e2e has those; one a riddle holds is opened below by its solving)
	keeps = keeps.filter(func(k: Dictionary) -> bool: return not _priced(vw, int(k.e.slot), String(k.room)))
	for k: Dictionary in keeps:
		print("     keepsake: slot %d level %d room %s" % [int(k.e.slot), int(k.level), k.room])
		if keep.is_empty() or (int(keep.level) == 0 and int(k.level) > 0):
			keep = k
	_ok(not pick.is_empty(), "DL0 a site whose level 0 holds reward rooms (slot %d)" % int(pick.get("e", {}).get("slot", -1)))
	if pick.is_empty():
		_end(lv)
		return
	var slot := int(pick.e.slot)
	_ok(await _enter(lv, vw, pick.e), "DL1 the mouth's key takes the player into slot %d (%s, tier %d, %s)" % [slot, pick.plan.kind, int(pick.plan.tier), pick.plan.faction])
	var sd := vw.site_dungeons
	var site_id := String(sd.state(slot).site_id)
	var cat := SiteLootCatalog.get_default()
	var purse0 := sess.surfaces.coin_of(ps_slot)
	var items0 := led.list_items(ps_slot).size()
	var db0 := _db_items(led, ps_slot).size()
	var cp_sum := 0
	var finds_sum := 0
	var good_rows := true
	var boss_seen := false
	var boss_unique := ""
	var lines: Array[String] = []
	var pids: Array = (sd.state(slot).built.mission_points as Dictionary).keys()
	pids.sort()
	var reward_pids: Array = []
	for pid: String in pids:
		var room := String((sd.state(slot).built.mission_points[pid] as Dictionary).get("room", ""))
		if pid.begins_with("reward:") and _open_handed(vw, slot, pick.plan, room):
			# the lord's first: once a book has taught him another way to end it, the key by the living lord speaks of that
			if room == String(SiteLoot.manifest_of(sess, pick.plan).get("boss_room", "")):
				reward_pids.push_front(pid)
			else:
				reward_pids.append(pid)
	for pid: String in reward_pids:
		var r := await _use(lv, vw, slot, pid)
		var loot: Dictionary = r.loot
		if loot.is_empty():
			print("     %s: no DB loot answered (nearest %s, used %s)" % [pid, r.nearest, r.used])
			good_rows = false
			continue
		lines.append(" ".join(PackedStringArray(loot.get("lines", []))))
		cp_sum += int(loot.get("cp", 0))
		finds_sum += (loot.get("finds", []) as Array).size()
		for f: Dictionary in loot.get("finds", []):
			var it := led.get_item(ps_slot, int(f.item_id))
			var mt := SiteLootGrant.meta(it)
			var has_past := false
			if it != null:
				for ev: Dictionary in it.history:
					has_past = has_past or String(ev.kind) == "looted"
			good_rows = good_rows and it != null and String(mt.get("id", "")) == String(f.id) and has_past
			if bool(loot.get("boss", false)) and String(f.cls) == "unique":
				boss_unique = String(f.id)
		boss_seen = boss_seen or bool(loot.get("boss", false))
	for l: String in lines:
		print("     toast: " + l)
	var purse1 := sess.surfaces.coin_of(ps_slot)
	var items1 := led.list_items(ps_slot).size()
	var reads: Dictionary = sess.purse.readings(ps_slot)
	_ok(good_rows and finds_sum > 0 and items1 - items0 == finds_sum and _db_items(led, ps_slot).size() - db0 == finds_sum,
		"DL2 %d reward rooms gave %d meant things into the ledger, each with its row and past; the ledger grew by exactly those" % [reward_pids.size(), finds_sum])
	_ok(purse1 - purse0 == cp_sum and cp_sum > 0 and int(reads.get("ledger", -1)) == purse1,
		"DL2 %d cp went into the one purse (%d -> %d); the ledger's coin reads the same (%d)" % [cp_sum, purse0, purse1, int(reads.get("ledger", -1))])
	var boss_room := String(SiteLoot.manifest_of(sess, pick.plan).get("boss_room", ""))
	if boss_room != "":
		_ok(boss_seen and boss_unique != "" and SiteLootBook.boss_taken(save, site_id) and SiteLootBook.is_taken(save, boss_unique),
			"DL3 the boss room gave the %s boss hoard, with %s, taken from the world" % [pick.plan.kind, cat.row("uniques", boss_unique).get("name", boss_unique)])
	else:
		print("     no boss room on this site: DL3 skipped")
	var again := await _use(lv, vw, slot, String(reward_pids[0]))
	_ok((again.loot as Dictionary).is_empty() and sess.surfaces.coin_of(ps_slot) == purse1 and led.list_items(ps_slot).size() == items1,
		"DL4 a second press on an emptied room gives nothing")
	# DL5: a keepsake one stair down in another site
	if keep.is_empty():
		_ok(false, "DL5 a site with a keepsake")
		_end(lv)
		return
	vw.teleport_player(lv.player_actor, vw.dungeon_entry(slot).origin)
	await _frames(10)
	lv.action_context_interact()
	await _frames(20)
	var out_ok := not lv._in_dungeon
	var kslot := int(keep.e.slot)
	var in2 := await _enter(lv, vw, keep.e)
	# down its stairs to the keepsake's level (none when it lies on the first)
	# (not every place goes straight down: a hold of three levels may climb again before its last stair)
	for want: int in _levels_to(sd.state(kslot).plan, int(keep.level)):
		var link := ""
		for lid: Variant in (sd.state(kslot).built.get("link_points", {}) as Dictionary).keys():
			if int(sd.link_target(kslot, String(lid)).get("level", -1)) == want:
				link = String(lid)
				break
		if link == "":
			break
		vw.teleport_player(lv.player_actor, sd._stand_world(kslot, (sd.state(kslot).built.link_points as Dictionary)[link] as Vector3i))
		await _frames(3)
		lv.site_dungeon_interact()
		var t_hold := Time.get_ticks_msec()   # the stepped builder may hold him at the door or stair while the level is finished (SiteDescent)
		while (SiteDescent.is_waiting(lv) or vw.is_held(lv.player_actor)) and Time.get_ticks_msec() - t_hold < 180000:
			_on_his_feet(lv)
			await physics_frame
		await _frames(20)
	var on1 := int(sd.state(kslot).level) == int(keep.level)
	var kpid := ""
	for pid: String in (sd.state(kslot).built.mission_points as Dictionary).keys():
		if pid.begins_with("reward:") and String((sd.state(kslot).built.mission_points as Dictionary)[pid].get("room", "")) == String(keep.room):
			kpid = pid
	var riddle := SiteLive.guard_of(sd.state(kslot).plan, "reward", String(keep.room))
	if riddle != "":                      # worked by the player's own command, as SiteLive sends it when the last move is made
		sess.submit_sim_command(ps_slot, &"site_dungeon_progress", {site_id = String(sd.state(kslot).site_id), action = "solve_puzzle", arg = riddle})
	var kl := await _use(lv, vw, kslot, kpid) if kpid != "" else {loot = {}}
	var kid := ""
	var kitem := 0
	for f: Dictionary in (kl.loot as Dictionary).get("finds", []):
		if String(f.cls) == "keepsake":
			kid = String(f.id)
			kitem = int(f.item_id)
	var pr := SiteLootBook.promises(save, ps_slot)
	var prom: Dictionary = pr.get(kid, {})
	print("     out %s in %s level %d want level %d room %s point '%s' nearest '%s' used %s" % [out_ok, in2, int(sd.state(kslot).level), int(keep.level), keep.room, kpid, kl.get("nearest", "?"), kl.get("used", "?")])
	if not bool(kl.get("used", false)):
		print("     not used: he is at %s, hp %.0f, in a dungeon %s, last beaten: %s" % [lv.player_actor.global_position, lv.player_actor.vitals.hp, lv._in_dungeon, str(lv.last_defeat).left(300)])
	print("     toast: " + " ".join(PackedStringArray((kl.loot as Dictionary).get("lines", []))))
	_ok(out_ok and in2 and on1 and kid != "" and led.get_item(ps_slot, kitem) != null and String(prom.get("state", "")) == "open" and String(prom.get("name", "")) != "",
		"DL5 out by the mouth, into slot %d, down its stair: %s found; %s is promised it in the save" % [kslot, cat.row("keepsakes", kid).get("name", kid), prom.get("name", "?")])
	# DL6: the owner asks for it back
	var talk := ValleyTalk.of(lv)
	var owner_id := int(sess.deeds.person_by_key(String(prom.get("owner", ""))))
	var resp := talk.talk_to(owner_id)
	var offered := false
	for row: Dictionary in resp.get("menu", []):
		offered = offered or String(row.get("id", "")) == SiteLoot.MENU_PREFIX + kid
	var asked := false
	for l: Dictionary in resp.get("lines", []):
		asked = asked or String(l.get("kind", "")) == "keepsake"
	var p_before := sess.surfaces.coin_of(ps_slot)
	var deeds_before: int = sess.deeds.log.size()
	var back := talk.choose(SiteLoot.MENU_PREFIX + kid)
	var p_after := sess.surfaces.coin_of(ps_slot)
	var reward := int(cat.row("keepsakes", kid).get("reward_cp", 0))
	var last_deed: Dictionary = sess.deeds.log.back() if sess.deeds.log.size() > deeds_before else {}
	for l: Dictionary in back.get("lines", []):
		print("     %s says: %s" % [prom.get("name", "?"), l.get("text", "")])
	talk.close()
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(save.save_shared_dict())
	twin.from_dict(ps_slot, save.to_dict(ps_slot))
	_ok(offered and asked and String(back.get("outcome", "")) == "keepsake_returned" and led.get_item(ps_slot, kitem) == null
		and p_after - p_before == reward and String(SiteLootBook.promises(save, ps_slot)[kid].state) == "returned"
		and String(SiteLootBook.promises(twin, ps_slot)[kid].state) == "returned" and String(last_deed.get("kind", "")) == "Gift",
		"DL6 %s asks for it and takes it home: out of the ledger, +%d cp in the purse, \"returned\" in the save (round-trips), a Gift deed" % [prom.get("name", "?"), p_after - p_before])
	_end(lv)


func _end(lv: LivingValley = null) -> void:
	if lv != null and is_instance_valid(lv):
		root.remove_child(lv)
		lv.free()
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## The levels one goes through from the first to level `goal`, by the ways that are gone both ways: [1, 0, 2].
func _levels_to(plan: Dictionary, goal: int) -> Array:
	var from := {0: -1}
	var q: Array = [0]
	while not q.is_empty():
		var at: int = q.pop_front()
		for l: Dictionary in plan.get("links", []):
			if int(l.from_level) < 0 or bool(l.oneway):
				continue
			for way: Array in [[int(l.from_level), int(l.to_level)], [int(l.to_level), int(l.from_level)]]:
				if way[0] == at and not from.has(way[1]):
					from[way[1]] = at
					q.append(way[1])
	var out: Array = []
	var k := goal
	while k > 0 and from.has(k):
		out.push_front(k)
		k = from[k]
	return out
