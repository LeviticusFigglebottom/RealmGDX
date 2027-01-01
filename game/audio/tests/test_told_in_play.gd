extends SceneTree
## What stood in docs/cloud/au/SILENT.md as "by reading only": each done once in the living valley with the world's sound on,
## through the game's own function, and the sound counted where it is played (the bridge's log, the people layer's `said`).
##   TP1  a thing set down and taken up again; water from the well and from the river
##   TP2  the Flagon's stew and ale
##   TP3  his own door, a knock at another's, a door that stays shut
##   TP4  a foe's arrow that misses strikes the ground, shot from afar and from near by
##   TP5  under ground: the wire's bell, the molten floor, a bow loosed from a held post
##   TP9  planted: with its row gone from the table the same deed is counted as silent
##   godot --headless --path game --script res://audio/tests/test_told_in_play.gd

const SLOT := 1

var _lv: LivingValley
var _good := 0
var _bad := 0
var _dir := ""


func _ok(id: String, cond: bool, what: String, detail := "") -> void:
	_good += int(cond)
	_bad += int(not cond)
	print("  [%s] %s %s%s" % ["PASS" if cond else "FAIL", id, what, "" if cond or detail == "" else ": " + detail])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_WORLD_SOUND", "1")
	create_timer(600.0).timeout.connect(_late)
	_run.call_deferred()


func _late() -> void:
	print("  [FAIL] watchdog: past 600 s")
	quit(2)


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _people() -> Node:
	return WorldSound.of(_lv).layer(&"people")


func _clear() -> void:
	_lv.audio_bridge.clear_event_log()
	(_people().get(&"said") as Array).clear()


## What the bridge played of `cue`, from a file and by a player of the pool.
func _told(cue: String) -> int:
	return _lv.audio_bridge.event_log().filter(func(r: Dictionary) -> bool:
		return String(r.get("cue", "")) == cue and String(r.get("source", "")) == "disk" and int(r.get("player_index", -1)) >= 0).size()


func _said(cls: String) -> Array:
	return (_people().get(&"said") as Array).filter(func(r: Dictionary) -> bool: return String(r["cls"]) == cls).map(func(r: Dictionary) -> String: return String(r["base"]))


func _log() -> String:
	return "%s | %s | %s" % [_people().get(&"refused"), _lv.audio_bridge.event_log().map(func(r: Dictionary) -> String: return "%s:%s:%s" % [r.get("cue", ""), r.get("source", ""), r.get("player_index", "")]),
		(_people().get(&"said") as Array).map(func(r: Dictionary) -> String: return "%s:%s" % [r["cls"], r["base"]])]


func _run() -> void:
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.enable_autosave = false
	_dir = OS.get_user_data_dir().path_join("told_in_play")
	DirAccess.make_dir_recursive_absolute(_dir)
	_lv.autosave_root = _dir
	_lv.prefs_dir = _dir
	root.add_child(_lv)
	current_scene = _lv
	await _frames(10)
	var t0 := Time.get_ticks_msec()
	while _lv.world.is_held(_lv.player_actor) and Time.get_ticks_msec() - t0 < 280000:
		await process_frame
	await _frames(30)
	if WorldSound.of(_lv) == null or _people() == null or _lv.audio_bridge == null:
		_ok("TP0", false, "the valley stands with its sound on")
	else:
		t0 = Time.get_ticks_msec()                       # (its files are read a few at a time on the loader's threads)
		while not ((_people().get(&"_ask") as Array).is_empty() and (_people().get(&"_asked") as Dictionary).is_empty()) and Time.get_ticks_msec() - t0 < 120000:
			await process_frame
		_ok("TP0", (_people().get(&"_ask") as Array).is_empty(), "the people's sounds are read", "%d left" % (_people().get(&"_ask") as Array).size())
		await _hands()
		await _hall()
		await _doors()
		await _arrow()
		await _under()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	_lv.queue_free()
	await _frames(4)
	for f: String in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir.path_join(f))
	DirAccess.remove_absolute(_dir)
	quit(0 if _bad == 0 else 1)


func _hands() -> void:
	var vg := _lv.valley_gear
	var iid := 0
	for it: ItemModel in vg.gear.ledger.list_items(vg.slot):
		iid = it.item_id
		break
	_ok("TP1", iid > 0, "he has something to set down")
	_clear()
	var d := vg.drop(iid)
	_ok("TP1", bool(d.get("ok", false)) and _told("hand_lift") == 1, "set down", "%s %s" % [d, _log()])
	await _frames(20)
	_clear()
	var heap := ""
	for h: Dictionary in vg.gear.heaps():
		heap = String(h["id"])
	_ok("TP1", vg.take_heap(heap) > 0 and _told("hand_lift") == 1, "taken up again", _log())
	var needs := ValleyNeeds.of(_lv)
	_lv.session.player_needs_mode = FullNeedsDiseaseSim.MODE_FULL      # (staged: a journey with needs)
	for row: Array in [[true, "sip", "from the well"], [false, "splash", "scooped from the river"]]:
		await _frames(20)
		_clear()
		needs.drink(_lv.local_slot, bool(row[0]))
		_ok("TP1", _told(String(row[1])) == 1, String(row[2]), _log())

	var deeds: Dictionary = _lv.audio_bridge.get(&"_deeds")
	var row_: Array = deeds["hand.drinks"]
	deeds.erase("hand.drinks")
	await _frames(20)
	_clear()
	needs.drink(_lv.local_slot, true)
	_ok("TP9", _told("sip") == 0, "planted: without its row the draught is silent, and is counted so")
	deeds["hand.drinks"] = row_


func _hall() -> void:
	var hall := FlagonHall.of(_lv)
	_lv.session.surfaces.credit_coin(_lv.local_slot, 500)
	for row: Array in [["stew", "mug_set"], ["ale", "sip"]]:
		await _frames(20)
		_clear()
		var r: Dictionary = hall.choose(String(row[0]))
		_ok("TP2", _told(String(row[1])) == 1, "the hall's %s" % row[0], "%s %s" % [r, _log()])


func _doors() -> void:
	var homes := ValleyHomes.of(_lv.session)
	var life := ValleyLife.of(_lv).provider("property") as ValleyHomesLife
	homes.ensure_houses(_lv.world)
	var book := homes.deeds_book()
	var slot := _lv.local_slot
	var found := {}
	for site: String in homes.site_ids():
		var bid := int((homes.house(site) as Dictionary)["bid"])
		if not book.properties.has(bid):
			continue
		var door := homes.standing_at_door(slot, bid)
		if door == "sale" and not found.has("mine") and not life.room.frame(_lv, site).is_empty():
			found["mine"] = bid
		elif door in ["held", "sale"] and not found.has(door):
			found[door] = bid
	_ok("TP3", found.has("mine") and found.has("held"), "a house to buy and one that is lived in", str(found))
	if not (found.has("mine") and found.has("held")):
		return
	await _frames(20)
	_clear()
	life.use_interact_target(_lv, {"bid": found["held"]})
	_ok("TP3", _said("door").any(func(b: String) -> bool: return b.contains("knock")), "a knock at a door that is another's", _log())
	life.close_card()
	var p: Dictionary = book.properties[found["mine"]]
	p["available_for_sale"] = false                      # (staged: nobody's, and shut)
	await _frames(20)
	_clear()
	life.use_interact_target(_lv, {"bid": found["mine"]})
	_ok("TP3", _said("door").any(func(b: String) -> bool: return b.contains("lock")), "a door that stays shut", _log())
	p["owner_slot"] = slot                               # (staged: bought)
	await _frames(20)
	_clear()
	life.use_interact_target(_lv, {"bid": found["mine"]})
	_ok("TP3", _said("door").any(func(b: String) -> bool: return b.contains("open")), "through his own", "%s %s" % [_log(), life.last_result])


func _arrow() -> void:
	var foes := _lv.combat_encounters as ValleyCombatEncounters
	var hero := _lv.player_actor.global_position
	var way := Vector3(7.0, 0.0, 4.0).normalized()
	# From farther off, and from so near that it is in the ground within a few frames: eight each, at eight moments of the
	# layer's slower look round (it once looked for arrows five times a second and missed the near ones).
	for shot: Array in [["far", -16.0, 14.0], ["near", 3.0, 1.5]]:
		var heard := 0
		for k in 8:
			await _frames(9 + k)
			_clear()
			var from := hero + way * float(shot[1])
			foes._fire_marksman_arrow({"id": "tp_archer", "pos": from, "attack_damage": 16.0}, from + way * float(shot[2]) + Vector3(0.0, -2.6, 0.0))
			for _i in 60:
				await _frames(1)
				if not _said("blow").is_empty() or not _said("hit").is_empty() or not _said("strike").is_empty():
					break
			heard += int(not (_people().get(&"said") as Array).filter(func(r: Dictionary) -> bool: return String(r["base"]).begins_with("pe_arrow_")).is_empty())
		_ok("TP4", heard == 8, "a foe's arrow into the ground, %s: 8 of 8" % shot[0], "%d, last: %s %s" % [heard, foes._enemy_arrows.map(func(r: Dictionary) -> String: var p := foes._live_arrow(r); return "%s %s %s linked %s" % [p.state, p.global_position, p.flight_time, p.impacted.get_connections().size()] if p != null else "gone"), _log()])


func _under() -> void:
	var vw := _lv.world
	vw.ensure_dungeon(SLOT, vw.roster_spec(SLOT))
	for e: Dictionary in vw.region.design.entrances:
		if int(e.slot) == SLOT:
			SettlementEntrances.of(_lv).enter(e)
	var t0 := Time.get_ticks_msec()                     # the card holds the door until the level is built (1394 frames with a second game beside it, GT6)
	while _lv.site_dungeon_slot_here() != SLOT and Time.get_ticks_msec() - t0 < 180000:
		await _frames(1)
	await _frames(30)
	var sd := vw.site_dungeons
	if _lv.site_dungeon_slot_here() != SLOT:
		_ok("TP5", false, "he stands under ground", str(_lv.site_dungeon_slot_here()))
		return
	_lv.set_physics_process(false)                      # (the ticks below are the test's own)
	_lv.set_process(false)
	var a := _lv.player_actor
	var built: Dictionary = sd.slots[SLOT].built
	var c := Vector3i(sd.world_cell(SLOT, a.global_position - Vector3(0.0, 0.03, 0.0)).floor())
	(built.mission_points as Dictionary)["trap:tp"] = {"pos": c + Vector3i.UP, "trap": "alarm_bell"}       # (staged: a wire at his feet)
	var plate := sd._stand_world(SLOT, c + Vector3i.UP)
	vw.teleport_player(a, plate + Vector3(0.0, 0.05, 0.0))
	await _frames(20)
	_clear()
	var t := sd.trap_underfoot(SLOT, a.global_position)
	var kind := _lv.site_dungeon_trap_tick() if not vw.is_held(a) else "held"
	_ok("TP5", _told("hand_bell") == 1, "the wire's bell rings", "%s %s %s" % [t, kind, _log()])

	var hot := SiteDungeonBuilder.hazard_ids(built.pal)
	c = Vector3i(sd.world_cell(SLOT, a.global_position - Vector3(0.0, 0.03, 0.0)).floor())
	if hot.is_empty():
		_ok("TP5", false, "this place's palette has embers")
	else:
		(built.volume as VoxelVolume).set_voxel(c.x, c.y, c.z, int(hot[0]))      # (staged: molten rock under his foot)
		_clear()
		_lv._site_burn_t = 0.0
		_lv._site_burn_tick(SLOT)
		_ok("TP5", _told("matter_ignite") == 1, "the molten floor hisses", _log())

	var posts := SitePostsLive.new()
	posts.sd = sd
	posts.slot = SLOT
	var best := vw.bestiary_at(a.global_position)
	posts.best = best
	vw.add_child(posts)
	posts.set_process(false)
	posts.set_physics_process(false)
	var was := best.visuals_built if best != null else false
	if best != null:
		best.visuals_built = true
	_clear()
	posts._loose(a.global_position + Vector3(4.0, 1.3, 0.0), a.global_position)
	_ok("TP5", _told("wpn_ranged_release") == 1, "a bow is loosed from a held post", _log())
	if best != null:
		best.visuals_built = was
	posts.queue_free()
