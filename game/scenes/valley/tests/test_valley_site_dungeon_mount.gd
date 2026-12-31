extends SceneTree
## Site dungeons mounted in the valley world (docs/slice/site-dungeons/WIRING.md items 5 and 6), headless.
##   SM1  region on (seed 1): every mouth's roster slot has a site plan; the slot stands as that site's own level
##        (DungeonSlot_<n> with site meta, collision chunks, a clean walk lint with reach, occupants and lights planned),
##        at the slot's origin, not the barrow's copy
##   SM2  the entry: dungeon_entry(slot) is the level's entry room and there is floor under it (a ray down hits
##        collision); the mouth's key takes the player there (in_dungeon, slot n)
##   SM3  item 5: the room banner names the entry room with the site's title and the level's era line, as
##        SiteDungeonModel.room_banner does
##   SM4  item 6 play over the CommandBus: a lock without its key refuses, the key then the lock opens it; each step is
##        a site_dungeon_progress command; the lock's blocker voxels are cleared and the save holds it open
##   SM5  parity: using every point of the level (twice through) leaves the same shared site state as
##        SiteDungeonPlay.use on a twin save
##   SM6  stairs: a link takes the slot to the link's other level and sets the body at the link there; back again
##   SM7  the Hollowbone Barrow (slot 0) is untouched: same root, same built dict, no site meta
##   SM8  unmounting leaves no orphan nodes
##   SM9  region off: no site levels, ensure_dungeon(1) null, nothing prefetched
##   SM10 the site's own occupants: fielded as a bestiary in its slot, the player's foes there (not the barrow's), loot
##        wired to the valley economy; putting down a whole pack submits a slay and the pack is not fielded again
##   SM11 a site level's pools have a water field of their own, wet edge to edge (centre row too); past the rim is dry
##   SM15 a level built ahead from a plan the place no longer has is dropped and built again
## [NEEDS PC GPU REVIEW] the look of a site level (mesh, materials, lights) is not judged here.
## godot --headless --path game --script res://scenes/valley/tests/test_valley_site_dungeon_mount.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 300000
const ROWS := 22                 # so many checks a whole run makes: fewer means a script error cut it short

var fails := 0
var passes := 0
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


func _run() -> void:
	await _region_on()
	await _region_off()
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	if passes + fails < ROWS:
		print("  FAIL  only %d of %d rows ran: a script error stopped it" % [passes + fails, ROWS])
		fails += 1
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## The level's own foes come for whoever stands there while a row is tried, and a hero who falls is carried out of it: they are held.
var _in_peace: LivingValley = null


func _peace() -> void:
	if not is_instance_valid(_in_peace) or _in_peace.player_actor == null:
		return
	var foes := _in_peace._dungeon_foes()
	for rec: Dictionary in foes.occupants if foes != null else []:
		rec.hold_t = 1e9


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("site_mount_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _boot(tag: String) -> LivingValley:
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp(tag + "_saves")
	lv.prefs_dir = _tmp(tag + "_prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp(tag + "_quick").path_join("quick.rlmsav")
	root.add_child(lv)
	for _i in 6:
		await physics_frame
	return lv


func _held_out(lv: LivingValley) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and lv.world.is_held(lv.player_actor):
		await physics_frame
	return not lv.world.is_held(lv.player_actor)


func _drop(lv: LivingValley) -> void:
	if lv != null and is_instance_valid(lv):
		root.remove_child(lv)
		lv.free()
	await process_frame


func _floor_under(vw: ValleyWorld, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0.0, 1.0, 0.0), p - Vector3(0.0, 3.0, 0.0), 1)
	var hit := vw.get_world_3d().direct_space_state.intersect_ray(q)
	return (p.y - (hit.position as Vector3).y) if not hit.is_empty() else INF


func _region_on() -> void:
	print("--- region on, seed 1")
	OS.set_environment("REALM_REGION", "1")
	var lv := await _boot("on")
	_in_peace = lv
	physics_frame.connect(_peace)
	var vw: ValleyWorld = lv.world
	_ok(vw != null and vw.region != null, "SM1 the valley is up with the region on")
	if vw == null or vw.region == null:
		await _drop(lv)
		return
	vw.arrival_timeout_s = 280.0
	var barrow_root: Node3D = vw.ensure_dungeon(0)
	var barrow_built := vw.dungeon_built
	var barrow_kids := barrow_root.get_child_count() if barrow_root != null else -1

	# SM1: every mouth's slot has a plan and stands as its own level
	var ents: Array = vw.region.design.entrances
	var with_plan := 0
	var e_pick: Dictionary = {}
	var slot := -1
	for e: Dictionary in ents:
		vw.prefetch_site_dungeon(int(e["slot"]))
	for e: Dictionary in ents:
		var s := int(e["slot"])
		var n := vw.ensure_dungeon(s, vw.roster_spec(s))
		var st := vw.site_dungeons.state(s) if vw.site_dungeons != null else {}
		var good := n != null and n.name == "%s%d" % [ValleySiteDungeons.NODE_PREFIX, s] and String(n.get_meta(&"site_id", "")) != "" \
			and n.position.is_equal_approx(ValleyWorld.dungeon_origin(s) - ValleyWorld.dungeon_origin(0)) \
			and (n.get_node_or_null(^"DungeonCollision") as StaticBody3D) != null and n.get_node(^"DungeonCollision").get_child_count() > 0 \
			and bool(st.get("walk_ok", false)) and int(st.get("reach_n", 0)) > 0
		print("     slot %d %s: site %s level %d of %d, %d chunks, reach %d, walk_ok %s, %d occupants, %d lights" % [s, String(e["id"]),
			String(st.get("site_id", "")), int(st.get("level", -1)), ((st.get("plan", {}) as Dictionary).get("levels", []) as Array).size(), n.get_node(^"DungeonCollision").get_child_count() if n != null and n.has_node(^"DungeonCollision") else 0,
			int(st.get("reach_n", 0)), st.get("walk_ok", false), (st.get("occupants", []) as Array).size(), (st.get("lights", []) as Array).size()])
		if good:
			with_plan += 1
			if e_pick.is_empty():
				e_pick = e
				slot = s
	# the place the rows below are tried in: one with a plain key lock on its first level (SM4), not whichever is slot 1
	for e: Dictionary in ents:
		if _key_lock(vw.site_dungeons.state(int(e["slot"]))) != "":
			e_pick = e
			slot = int(e["slot"])
			break
	_ok(ents.size() > 0 and with_plan == ents.size(), "SM1 every mouth's slot stands as its site's own level (%d of %d)" % [with_plan, ents.size()])
	if slot < 0:
		await _drop(lv)
		return
	var sd: ValleySiteDungeons = vw.site_dungeons

	# SM2: the entry and the mouth
	var entry := vw.dungeon_entry(slot).origin
	await _frames(3)
	var gap := _floor_under(vw, entry)
	_ok(entry.is_equal_approx(sd.entry_world(slot)) and ValleyWorld.dungeon_slot_at(entry) == slot and gap < 1.0,
		"SM2 the entry is the entry room's centre in slot %d, with floor %.2f m under it" % [slot, gap])
	var m: Vector2 = e_pick["mouth"]
	var to_arch := ((e_pick["pos"] as Vector2) - m).normalized()
	vw.teleport_player(lv.player_actor, Vector3(m.x - to_arch.x * 0.5, vw.ground_y_at(m.x, m.y) + 0.4, m.y - to_arch.y * 0.5))
	var rel := await _held_out(lv)
	await _frames(20)
	lv.player_actor.face_yaw = atan2(to_arch.x, to_arch.y)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	lv.player_actor.rotation.y = lv.player_actor.face_yaw
	var kind := String(lv.interact_target().get("kind", ""))
	lv.action_context_interact()
	await _through_door(lv)
	await _frames(20)
	var inside := lv.player_actor.global_position
	_ok(rel and kind == "dungeon_mouth" and lv._in_dungeon and ValleyWorld.dungeon_slot_at(inside) == slot and inside.distance_to(entry) < 2.0,
		"SM2 the mouth's key takes the player into slot %d's level (%s, %.2f m from the entry)" % [slot, kind, inside.distance_to(entry)])

	# SM3: the room banner
	lv.site_dungeon_room_tick(1.0)
	var st0 := sd.state(slot)
	var entry_room := String((st0.built as Dictionary).get("entry", ""))
	var want := SiteDungeonModel.new(lv.session, lv.local_slot).room_banner(String(st0.site_id), entry_room, int(st0.level))
	var got := sd.banner(slot, entry_room, lv.local_slot)
	_ok(sd.room_at(slot, inside) == entry_room and lv._site_room == entry_room and not want.is_empty()
			and String(got.title) == String(want.title) and String(got.room_label) == String(want.room_label) and String(got.room_label) != ""
			and String(got.era_line) == String(want.era_line),
		"SM3 the banner names '%s: %s' (%s)" % [String(got.get("title", "")), String(got.get("room_label", "")), String(got.get("era_line", ""))])
	var save := SiteDungeonSave.of(lv.session)
	print("     slot state on entry: %s" % str(save.slot_state(lv.local_slot, String(st0.site_id))))

	# SM10: the site's own occupants stand in its level, fight in the player's combat frame, drop loot into the
	# valley's economy, and a whole pack put down is a slay over the bus that is not fielded again
	var best: Variant = st0.get("bestiary", null)
	var bst := best as DungeonBestiary if best is DungeonBestiary else null
	var fielded := int(bst.alive_count()) if bst != null else 0
	var rows_n := (st0.get("occupants", []) as Array).size()
	_ok(bst != null and bst.get_parent() == st0.node and fielded > 0 and lv._dungeon_foes() == bst and vw.all_bestiaries().has(bst)
			and vw.bestiary_at(vw.dungeon_entry(0).origin) == vw.dungeon_bestiary and bst.loot_rolled.get_connections().size() > 0,
		"SM10 slot %d fields %d of its %d occupants as the player's foes, with loot wired" % [slot, fielded, rows_n])
	var pb: Dictionary = st0.get("pack_bodies", {})
	var kill_sp := ""
	var kill_key := ""
	var kill_n := 0
	if bst != null:
		for sp: String in pb.keys():
			var first: Array = (pb[sp] as Array)[0]
			var standing := 0
			for rec: Dictionary in bst.occupants:
				if String(rec.species) == sp and bool(rec.alive):
					standing += 1
			if standing >= int(first[1]):
				kill_sp = sp
				kill_key = String(first[0])
				kill_n = int(first[1])
				break
	if kill_sp == "":
		_ok(bst == null, "SM10 (no pack with all its bodies standing to put down)")
	else:
		var slain0 := (save.site_state(String(st0.site_id)).get("packs_slain", []) as Array).size()
		var downed := 0
		for rec: Dictionary in bst.occupants:
			if downed >= kill_n:
				break
			if String(rec.species) == kill_sp and bool(rec.alive):
				var h := bst._damage_occupant(rec, 1.0e6, "slash", lv.local_slot, Vector3.FORWARD, 0, "test")
				if bool(h.get("defeated", false)):
					downed += 1
		await _frames(2)
		var slain1: Array = save.site_state(String(st0.site_id)).get("packs_slain", [])
		var refield := ValleySiteDungeons.field_roster(st0.get("occupants", []), slain1)
		var back := false
		for pl_v: Variant in (refield.pack_bodies as Dictionary).values():
			for p_v: Variant in pl_v:
				back = back or String((p_v as Array)[0]) == kill_key
		_ok(downed == kill_n and slain1.size() == slain0 + 1 and slain1.has(kill_key) and not back,
			"SM10 putting down all %d of pack %s (%s) is a slay over the bus, and the pack is not fielded again" % [kill_n, kill_key, kill_sp])

	# SM4: a key lock over the bus
	var built: Dictionary = st0.built
	var plan: Dictionary = st0.plan
	var lock_id := _key_lock(st0)
	if lock_id == "":
		print("     no key lock with both ends on level %d of %s" % [int(st0.level), String(st0.site_id)])
		_ok(true, "SM4 (no key lock on this level to try)")
	else:
		var r0 := sd.use_point(slot, "lock:" + lock_id, lv.local_slot)
		var r1 := sd.use_point(slot, "key:" + lock_id, lv.local_slot)
		var r2 := sd.use_point(slot, "lock:" + lock_id, lv.local_slot)
		var bus_ok := not (r1.results as Array).is_empty() and String((r1.results[0] as Dictionary).get("op", "")) == "site_dungeon_progress" \
			and not (r2.results as Array).is_empty() and String((r2.results[0] as Dictionary).get("op", "")) == "site_dungeon_progress"
		var box_clear := true
		var had_box := false
		for b: Dictionary in built.blockers:
			if String(b.id) == "lock:" + lock_id:
				had_box = true
				var lo: Vector3i = (b.lo as Vector3i) - (built.origin as Vector3i)
				box_clear = box_clear and (built.volume as VoxelVolume).get_voxel(lo.x, lo.y, lo.z) == 0
		_ok(not bool(r0.ok) and String(r0.why) == "no_key" and bool(r1.ok) and bool(r2.ok) and bus_ok and save.is_lock_open(String(st0.site_id), lock_id)
				and (not had_box or ((r2.opened as Array).has("lock:" + lock_id) and box_clear)),
			"SM4 lock %s: refused without its key (%s), key then lock open it over the bus, blocker cleared %s" % [lock_id, String(r0.why), r2.opened])

	# SM5: parity with SiteDungeonPlay.use
	var twin := SiteDungeonSave.new()
	# replay from a clean twin: the live save already holds SM4's key and lock, so seed the twin with them
	if lock_id != "":
		twin.take_key(lv.local_slot, String(st0.site_id), lock_id)
		twin.open_lock(lv.local_slot, String(st0.site_id), lock_id)
	var pids: Array = (built.mission_points as Dictionary).keys()
	pids.sort()
	var mismatched: Array = []
	for _pass in 2:
		for pid: Variant in pids:
			if not ValleySiteDungeons.USABLE.has(String(pid).split(":", true, 1)[0]):
				continue
			var from := String(((built.mission_points as Dictionary)[pid] as Dictionary).get("from_room", ""))
			var a := SiteDungeonPlay.use(twin, plan, built, lv.local_slot, String(pid), from)
			var b := sd.use_point(slot, String(pid), lv.local_slot, from)
			if bool(a.ok) != bool(b.ok):
				mismatched.append("%s %s/%s %s/%s" % [pid, a.ok, b.ok, a.why, b.why])
	var same := true
	for k: String in ["locks_opened", "secrets_opened", "oneways_opened", "traps_sprung", "rewards_looted"]:
		var x: Array = (twin.site_state(String(st0.site_id)).get(k, []) as Array).duplicate()
		var y: Array = (save.site_state(String(st0.site_id)).get(k, []) as Array).duplicate()
		x.sort()
		y.sort()
		if x != y:
			same = false
			mismatched.append("%s twin %s live %s" % [k, str(x), str(y)])
	_ok(same and mismatched.is_empty(), "SM5 every point used twice leaves the same site state as SiteDungeonPlay.use (%s)" % str(mismatched))
	var still_shut: Array = []
	for id: Variant in SiteDungeonPlay.open_blockers(save, String(st0.site_id), built):
		if not (sd.state(slot).cleared as Dictionary).has(String(id)):
			still_shut.append(String(id))
	_ok(still_shut.is_empty(), "SM5 every blocker the save holds open stands open in the voxels (%s)" % str(still_shut))

	# SM6: stairs, in the first slot whose site has more than one level
	var lslot := -1
	var link_id := ""
	for e: Dictionary in ents:
		var s6 := int(e["slot"])
		if s6 != slot:
			vw.ensure_dungeon(s6)              # (those far from him have been put away: let_go)
		var st6 := sd.state(s6)
		if st6.is_empty() or ((st6.plan as Dictionary).get("levels", []) as Array).size() < 2:
			continue
		for lk: Variant in ((st6.built as Dictionary).get("link_points", {}) as Dictionary).keys():
			if not sd.link_target(s6, String(lk)).is_empty():
				lslot = s6
				link_id = String(lk)
				break
		if lslot > 0:
			break
	if lslot < 0:
		_ok(true, "SM6 (no site of this region has a second level: no stair to take)")
	else:
		var lv0 := int(sd.state(lslot).level)
		var to := sd.link_target(lslot, link_id)
		var r := sd.take_link(lslot, link_id)
		await _frames(3)
		var gap2 := _floor_under(vw, r.at as Vector3) if bool(r.ok) else INF
		var lv1 := int(sd.state(lslot).level)
		var back := sd.take_link(lslot, link_id)
		await _frames(3)
		var gap3 := _floor_under(vw, back.at as Vector3) if bool(back.ok) else INF
		_ok(bool(r.ok) and lv1 == int(to.level) and lv1 != lv0 and gap2 < 1.5 and bool(back.ok) and int(sd.state(lslot).level) == lv0 and gap3 < 1.5
				and vw.ensure_dungeon(lslot) == sd.state(lslot).node and ValleyWorld.dungeon_slot_at(r.at as Vector3) == lslot,
			"SM6 slot %d link %s: level %d -> %d (floor %.2f m under the stand point) and back (%.2f m)" % [lslot, link_id, lv0, lv1, gap2, gap3])

	# SM12: a stair taken before its level is built: the call comes straight back, the level is built on a worker and
	# assembled in steps while the hold waits, and the player stands on it afterwards. Nothing is built in the call.
	if lslot > 0:
		sd._drain(lslot)
		var was := int(sd.state(lslot).level)
		var stood := lv.player_actor.global_position
		var was_in := lv._in_dungeon
		var tgt := sd.link_target(lslot, link_id)
		vw.teleport_player(lv.player_actor, sd._stand_world(lslot, ((sd.state(lslot).built as Dictionary).link_points as Dictionary)[link_id] as Vector3i))
		lv._in_dungeon = true
		await _frames(2)
		sd._drain(lslot)
		sd.step_ms.clear()
		var used := sd.nearest_use(lslot, lv.player_actor.global_position)
		var spots: Dictionary = (sd.state(lslot).built as Dictionary).get("mission_points", {})
		var quiet := 0
		var offered := 0
		for pid: String in spots:
			var pw := sd._stand_world(lslot, (spots[pid] as Dictionary).pos as Vector3i)
			offered += int(String(sd.nearest_use(lslot, pw).get("kind", "")) == "point")
			var in_fight := sd.nearest_use(lslot, pw, 0, true)
			quiet += int(String(in_fight.get("kind", "")) in ["", "b", "link"] or ValleyKeyGate.fight_keeps_point(String(in_fight.id), spots.get(String(in_fight.id), {})))
		_ok(quiet == spots.size() and offered > 0 and String(sd.nearest_use(lslot, lv.player_actor.global_position, 0, true).get("kind", "")) == "link",
			"SM12 in a fight the level offers only doors, gates and ways (%d places, %d offer something in peace), and the stair" % [quiet, offered])
		var tc := Time.get_ticks_usec()
		var took := lv.site_dungeon_interact()
		var call_ms := (Time.get_ticks_usec() - tc) / 1000.0
		var waiting := SiteDescent.is_waiting(lv)
		var worst := 0.0
		var t12 := Time.get_ticks_msec()
		while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t12 < 60000:
			await process_frame
		for sk: String in sd.step_ms:
			worst = maxf(worst, float(sd.step_ms[sk][2]))
		await _frames(3)
		print("     stair %s: the call %.1f ms, held %d ms, steps %s" % [str(used), call_ms, Time.get_ticks_msec() - t12, str(sd.step_ms)])
		_ok(took and waiting and int(sd.state(lslot).level) == int(tgt.level) and was != int(tgt.level) and _floor_under(vw, lv.player_actor.global_position) < 1.5,
			"SM12 a stair taken before its level is built waits for it and arrives (level %d -> %d, worst step %.1f ms)" % [was, int(sd.state(lslot).level), worst])
		sd.take_link(lslot, link_id)
		sd._drain(lslot)
		lv._in_dungeon = was_in
		vw.teleport_player(lv.player_actor, stood)

	# SM11: a site level's pools hold water (swim, drown, wet feet), edge to edge; a dry floor reads dry
	var wet_slot := -1
	var pool: Dictionary = {}
	for s: Variant in sd.slots.keys():
		var pls: Array = ((sd.state(int(s)).get("built", {}) as Dictionary).get("water_pools", []) as Array)   # a level still being built ahead has none yet
		if not pls.is_empty():
			wet_slot = int(s)
			pool = pls[0]
			break
	if wet_slot < 0:
		# Seed 1 cuts no pool into a mounted level: lay one (a made-up basin over slot 1's entry room) through the same
		# water_of -> build_water_field -> query_water_y path the mount uses.
		wet_slot = slot
		vw.ensure_dungeon(slot)            # (put away while he stood in another site: keep_only)
		for s2: Variant in sd.slots.keys():      # (the slot he stood in may have been given up while the stair was tried)
			if not (sd.state(int(s2)).get("built", {}) as Dictionary).is_empty():
				wet_slot = int(s2)
				break
		var wb: Dictionary = sd.state(wet_slot).built
		var bo0: Vector3i = wb.get("origin", Vector3i.ZERO)
		var ec := sd.world_cell(wet_slot, vw.dungeon_entry(wet_slot).origin)
		var c := Vector3i(int(floor(ec.x)), int(floor(ec.y)), int(floor(ec.z))) + bo0
		pool = {lo = c - Vector3i(6, 3, 6), hi = c + Vector3i(7, 0, 7), surface_y = c.y - 3, cx = c.x, cz = c.z, exits = [],
			dais_half = 0, bridge_half = 0, along_x = true, room = "made-up basin"}
		var fake := (wb as Dictionary).duplicate()
		fake.water_pools = [pool]
		var wf2 := DungeonGrammar.build_water_field(ValleySiteDungeons.water_of(fake), ValleySiteDungeons.S)
		wf2.set(&"offset", sd.state(wet_slot).local_off)
		sd.state(wet_slot).water_field = wf2
	if true:
		var bo: Vector3i = (sd.state(wet_slot).built as Dictionary).get("origin", Vector3i.ZERO)
		var at_c := sd.cell_world(wet_slot, Vector3(int(pool.cx) - bo.x, 0, int(pool.cz) - bo.z) + Vector3(0.5, 0.0, 0.5))
		var want_y := ValleyWorld.dungeon_origin(wet_slot).y + (float(int(pool.surface_y) - bo.y) + 0.8 + (sd.state(wet_slot).local_off as Vector3).y) * ValleySiteDungeons.S
		var got_y := vw.query_water_y(at_c)
		var dry_y := vw.query_water_y(sd.cell_world(wet_slot, Vector3((int((pool.hi as Vector3i).x) if pool.get("hi") is Vector3i else int(pool.cx)) - bo.x + 6, 0, int(pool.cz) - bo.z) + Vector3(0.5, 0.0, 0.5)))
		_ok(sd.state(wet_slot).get("water_field", null) != null and is_finite(got_y) and absf(got_y - want_y) < 0.01 and not is_finite(dry_y),
			"SM11 slot %d's pool in %s holds water at its centre (y %.3f, want %.3f); a stride past its rim reads dry" % [wet_slot, String(pool.get("room", "")), got_y, want_y])

	# SM14: nobody waits at a door: the levels behind the ways out of this one are built on workers while he is in it
	if lslot > 0:
		var sts: Dictionary = sd.state(lslot)
		var here := int(sts.level)
		sd.prefetch_links(lslot, vw.dungeon_entry(lslot).origin, 1000.0)
		var next := -1
		var by := ""
		for id: String in (sts.built as Dictionary).get("link_points", {}):
			var t := sd.link_target(lslot, id)
			if not t.is_empty():
				next = int(t.level)
				by = id
		var t_wait := Time.get_ticks_msec()          # by the clock: 1,800 frames are 30 s in play and two on a bare server
		while not sd.is_ready(lslot, next) and Time.get_ticks_msec() - t_wait < 60000:
			await process_frame
		var waited := Time.get_ticks_msec() - t_wait
		var ready := next >= 0 and sd.is_ready(lslot, next) and int(sd.state(lslot).level) == here
		var t0 := Time.get_ticks_msec()
		var r := sd.take_link(lslot, by)
		var took := Time.get_ticks_msec() - t0
		_ok(ready and bool(r.ok) and int(r.level) == next, "SM14 the level behind the stair was built ahead of him; going down took %d ms on the main thread (waited %d ms for it; level %d by %s, ready %s, %s)" % [took, waited, next, by, ready, r])
		sd.take_link(lslot, by)
		# SM15: whoever was carried out from a lower level finds the first one behind the mouth again
		vw.site_dungeon_slot(lslot, 1)
		var deep := int(sd.state(lslot).level)
		vw.ensure_dungeon(lslot)
		var stays := int(sd.state(lslot).level)          # planted: with nobody told that he left, it is the deep one still
		sd.left(lslot)
		vw.ensure_dungeon(lslot)
		_ok(deep > 0 and stays == deep and int(sd.state(lslot).level) == 0, "SM15 left on level %d, the mouth leads to level %d (planted, not told: %d)" % [deep, int(sd.state(lslot).level), stays])

		# SM15: a place that is given another plan meanwhile (SiteAfterLive, a load) is not entered as it was before; one
		# whose plan is the same keeps the level that waits
		var sid15 := String(sts.site_id)
		var plans15: Dictionary = sd.roster().plans_by_site_id
		var was15: Dictionary = plans15[sid15]
		var lv15 := 1 if int(sd.state(lslot).level) == 0 else 0      # (a level he does not stand on)
		sd._drain(lslot)
		sd.prefetch(lslot, lv15)
		var one: Dictionary = (sd._pending[lslot] as Dictionary)[lv15]
		sd.prefetch(lslot, lv15)
		var same_kept := is_same((sd._pending[lslot] as Dictionary)[lv15], one)
		var other15 := was15.duplicate(true)
		plans15[sid15] = other15
		sd.prefetch(lslot, lv15)
		var now15: Dictionary = (sd._pending[lslot] as Dictionary)[lv15]
		_ok(same_kept and not is_same(now15, one) and is_same(now15.plan, other15), "SM15 a level that waits is the one of the plan the place has now (same plan: kept %s)" % same_kept)
		plans15[sid15] = was15
		sd._drain(lslot)

	# SM13: a save from before a level changed its shape: where he stood there is rock now, so he stands at its entrance;
	# where there is still floor he stays (the barrow's slot and a site's)
	var kept := true
	var moved := true
	for s13: int in [0, wet_slot]:
		var door13: Vector3 = vw.dungeon_entry(s13).origin
		var bad13 := ValleyWorld.dungeon_origin(s13) + Vector3(0.0, 0.2, 0.0)          # bedrock under every level
		kept = kept and vw.dungeon_stand_ok(door13)
		moved = moved and not vw.dungeon_stand_ok(bad13)
		var r13 := vw.restore_place({"pos": [bad13.x, bad13.y, bad13.z], "x": bad13.x, "y": bad13.y, "z": bad13.z, "pos_mm": [roundi(bad13.x * 1000), roundi(bad13.y * 1000), roundi(bad13.z * 1000)]}, 0)
		moved = moved and bool(r13.ok) and (r13.pos as Vector3).distance_to(door13) < 0.01
	_ok(kept and moved, "SM13 a player saved where the level has rock now stands at its entrance; on a floor he stays (kept %s, moved %s)" % [kept, moved])

	# SM7: the barrow
	_ok(vw.ensure_dungeon(0) == barrow_root and vw.dungeon_built == barrow_built and not barrow_root.has_meta(&"site_id")
			and barrow_root.get_child_count() - _site_kids(barrow_root) == barrow_kids,
		"SM7 slot 0 is still the Hollowbone Barrow (same root and built dict, no site meta)")

	# SM8: orphans
	var foes2 := lv._dungeon_foes()
	lv.player_actor.get_up(1.0)
	lv._downed_t = -1.0
	lv.player_actor._down()
	await _frames(3)
	var lies := lv.player_actor.is_down()
	lv.action_context_interact()
	await _frames(3)
	# (whether anybody else lives there is told, not asked: this level's one pack was put down in SM10)
	_ok(lies and lv._in_dungeon and lv.hud.prompt_text() == "", "SM2 while he lies there the key does nothing, and the HUD shows no words (down %s, in the dungeon %s, foes %s, words '%s')" % [lies, lv._in_dungeon, foes2 != null, lv.hud.prompt_text()])
	lv.player_actor.get_up(1.0)
	lv._downed_t = -1.0
	await _frames(3)
	var prompt_at_entry := lv.interact_prompt()
	lv.action_context_interact()        # at level 0's entry the key is the way out, before any stair or point in reach
	await _frames(5)
	await _held_out(lv)
	await _frames(5)
	_ok(prompt_at_entry == UiPanelModel.shared_strings().tr_marked(LivingValley.WAY_OUT_WORDS) and not lv._in_dungeon and not ValleyWorld.in_dungeon(lv.player_actor.global_position),
		"SM2 at the entry the key is the way out (prompt '%s', out at %s)" % [prompt_at_entry, lv.player_actor.global_position])
	var had := _loose(vw)
	sd.clear()
	await process_frame
	# a block the pager's workers are making just now is nobody's yet; it is somebody's a moment later. A leak stays.
	var left := _new_loose(vw, had)
	var t_loose := Time.get_ticks_msec()
	# (Since a level nobody wants is let be, no frame waits below any more, and the open country's workers come to their blocks
	# later: 14 s measured beside another game on four cores, and then nothing is left.)
	while not left.is_empty() and Time.get_ticks_msec() - t_loose < 60000:
		await process_frame
		left = _new_loose(vw, had)
	_ok(sd.slots.is_empty() and left.is_empty() and _site_kids(barrow_root) == 0,
		"SM8 unmounting every level leaves no site node and no orphan %s" % ", ".join(left))
	# ... and the count still sees one: a level's node let go without its free, and a stray that only bears the name of the
	# country's bodies
	var stray := Node3D.new()
	stray.name = "DungeonSlot_1"
	var alike := StaticBody3D.new()
	alike.name = "Flora_9_0"
	left = _new_loose(vw, had)
	t_loose = Time.get_ticks_msec()
	while left.size() > 2 and Time.get_ticks_msec() - t_loose < 60000:      # what the workers are making just now, as above
		await process_frame
		left = _new_loose(vw, had)
	_ok(left.size() == 2 and left.has("DungeonSlot_1 (Node3D)") and left.has("Flora_9_0 (StaticBody3D)"), "SM8 two planted orphans are both counted (%s)" % ", ".join(left))
	stray.free()
	alike.free()
	await _drop(lv)


## The nodes in no tree that nobody holds: {instance id: true}. The country's pager makes a block's bodies out of the tree
## and hangs them a few a frame, or frees them itself (RegionPager._plan_commit): those are its own, by identity.
func _loose(vw: ValleyWorld) -> Dictionary:
	var held := {}
	if vw.region != null:
		for b: Variant in vw.region.get("_all_blocks"):
			for n: Variant in (b.out as Dictionary).get("new_bodies", []) + (b.out as Dictionary).get("kids", []) + b.bodies + [(b.out as Dictionary).get("root"), b.root, b.fence]:
				if is_instance_valid(n):
					held[(n as Node).get_instance_id()] = true
		for n: Variant in vw.region.get("_unhung"):
			if is_instance_valid(n):
				held[(n as Node).get_instance_id()] = true
	# (he stands at a mouth: the level behind it is being made ready again, and is the dungeons' own until it is wanted)
	for jobs: Variant in vw.site_dungeons._pending.values() if vw.site_dungeons != null else []:
		for job: Dictionary in (jobs as Dictionary).values():
			var n: Variant = (job.ctx as Dictionary).get("node", null)
			if is_instance_valid(n):
				held[(n as Node).get_instance_id()] = true
	var out := {}
	for oid: int in Node.get_orphan_node_ids():
		var n := instance_from_id(oid) as Node
		if n == null:
			continue
		var top := n
		while top.get_parent() != null:
			top = top.get_parent()
		if not held.has(top.get_instance_id()):
			out[oid] = true
	return out


## What is loose now and was not in `had`, by name, for the one who has to find it.
func _new_loose(vw: ValleyWorld, had: Dictionary) -> Array[String]:
	var left: Array[String] = []
	for oid: int in _loose(vw):
		if had.has(oid):
			continue
		var n := instance_from_id(oid) as Node
		if n == null:                    # a worker was done with it while this was being counted
			continue
		var sc := n.get_script() as Script
		left.append("%s (%s%s)" % [n.name, n.get_class(), " " + sc.resource_path.get_file() if sc != null else ""])
	return left


func _site_kids(r: Node3D) -> int:
	var n := 0
	if r == null:
		return 0
	for c: Node in r.get_children():
		if c.has_meta(&"site_id"):
			n += 1
	return n


func _region_off() -> void:
	print("--- region off, seed 1")
	OS.set_environment("REALM_REGION", "0")
	var lv := await _boot("off")
	var vw: ValleyWorld = lv.world
	_ok(vw != null and vw.region == null, "SM9 the valley is up with the region off")
	if vw != null:
		_ok(vw.ensure_dungeon(1) == null and vw.site_dungeon_slot(1) == null and not vw.prefetch_site_dungeon(1) and vw.site_dungeons == null
				and vw.ensure_dungeon(0) != null,
			"SM9 no site levels with the region off; the barrow stands")
	await _drop(lv)
	OS.set_environment("REALM_REGION", "")


## The door's hold (SiteDescent): a level still building when the key is pressed is gone into when it stands.
func _through_door(lv: Node) -> void:
	var t0 := Time.get_ticks_msec()
	while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t0 < 60000:
		await process_frame


## A lock of the level `st` with its key on it too, and no riddle over the key; "" when it has none.
static func _key_lock(st: Dictionary) -> String:
	if st.is_empty():
		return ""
	var pts: Dictionary = (st.built as Dictionary).get("mission_points", {})
	for l: Dictionary in ((st.plan as Dictionary).get("mission", {}) as Dictionary).get("locks", []):
		var lid := String(l.get("id", ""))
		if String(l.get("kind", "key")) == "key" and pts.has("lock:" + lid) and pts.has("key:" + lid) and SiteLive.guard_of(st.plan, "key", lid) == "":
			return lid
	return ""
