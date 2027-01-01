extends SceneTree
## Cloud DB life after, end to end from the title (docs/cloud/db/AFTER.md, docs/cloud/db/REACH.md "Life after"). The
## real launcher with the region on (REALM_REGION=1): Title -> New Journey (MainMenu.launch_new_world) -> the Living
## Valley. From there player commands only: stand at a dungeon's mouth (teleport, as the reach tests do), the
## interact key's action (action_context_interact) to go down and to come back up, the CommandBus progress command the
## combat-hit handler sends when a pack falls (submit_sim_command site_dungeon_progress slay), the Flagon's rest for
## the nights (action_rest_tavern), and talk to a resident (ValleyTalk.talk_to, the interact key's call).
##   AR1  New Journey reaches the valley with the region and its dungeon mouths
##   AR2  the mouth's prompt before: no note; the key takes the player down
##   AR3  every guard, lair and boss pack slain over the CommandBus: the site is cleared and has a "cleared" row;
##        the player comes back up by the mouth, leaving the reward where it lies
##   AR4  nights at the Flagon: the clock's midnights move the site on (a change, within the caps)
##   AR5  a resident of Belorgard tells of it in talk, naming the place
##   AR6  back at the mouth the prompt says what changed; going down, the first room's banner says it too; a site that
##        changed hands has the newcomers' pack plan standing (their packs alive, the plan's key the row's)
##   AR7  the save keeps the row (DUNG[255].after) and a reload gives the same state
##   AR8  the other mouths' sites (up to three) cleared the same way; more days until one of them is taken by others (retaken, haunted
##        or reinforced): its mouth says so, below its new occupants stand with their own pack plan; slain again over
##        the CommandBus the site is cleared again, secured, and the town says it was emptied a second time
## [NEEDS PC GPU REVIEW] nothing here is a look.
## REALM_REGION=1 godot --headless --path game --script res://world/dungeons/db/tests/test_db_after_reach.gd

const SCENE_LAUNCHER := "res://scenes/launcher.tscn"
const WAIT_MS := 300000
const MAX_NIGHTS := 12
const TAKEN_DAYS := 60            # days of the world, not rests: a rest by day lasts 8 hours, three of them make one day (40 rests came to 13 days at most)
const TAKEN_RESTS := 220

var _passed := 0
var _failed := 0
var _l: Node = null
var _root_dir := ""


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1700.0).timeout.connect(func() -> void:
		printerr("FAIL watchdog: the test ran past 1700 s")
		quit(2))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _until(cond: Callable, timeout_s: float) -> bool:
	var end := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


func _menu() -> Node:
	var m: Variant = _l.get("menu_node") if _l != null else null
	return m as Node if (m is Node and is_instance_valid(m)) else null


func _lv() -> LivingValley:
	var w: Variant = _l.get("active_world") if _l != null else null
	return w as LivingValley if (w is LivingValley and is_instance_valid(w) and (w as Node).is_inside_tree()) else null


func _valley_ready() -> bool:
	var lv := _lv()
	return lv != null and String(_l.get("active_scene_id")) == "valley" and bool(lv.get("_ready_done"))


func _run() -> void:
	print("== cloud DB life after: from New Journey to the town's talk and back to the mouth ==")
	OS.set_environment("REALM_REGION", "1")
	_root_dir = ProjectSettings.globalize_path("user://db_after_reach_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("saves"))
	DirAccess.make_dir_recursive_absolute(_root_dir.path_join("prefs"))
	_l = (ResourceLoader.load(SCENE_LAUNCHER) as PackedScene).instantiate()
	_l.set("parse_cli_on_ready", false)
	_l.set("auto_quit_on_exit", false)
	_l.set("enable_menu_backdrop", false)
	_l.set("saves_root", _root_dir.path_join("saves"))
	_l.set("prefs_dir", _root_dir.path_join("prefs"))
	_l.set("slot", 0)
	root.add_child(_l)
	await _frames(6)
	var nj: Dictionary = _menu().call(&"launch_new_world")
	var ready := await _until(_valley_ready, 600.0)
	var lv := _lv()
	_ok("AR1", "New Journey reaches the Living Valley with the region on", bool(nj.get("ok", false)) and ready and lv != null and lv.world != null and lv.world.region != null,
		str(nj.get("error", "")))
	if ready and lv != null and lv.world != null and lv.world.region != null:
		await _frames(10)
		await _play(lv)
	if _lv() != null:
		_lv().request_return_to_menu()
		await _until(func() -> bool: return _lv() == null, 120.0)
	_l.queue_free()
	_l = null
	await _frames(4)
	print("DB_AFTER_REACH_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)


## Stands the player at mouth `e`, facing its arch, and waits for the ground.
func _to_mouth(lv: LivingValley, e: Dictionary) -> void:
	var vw: ValleyWorld = lv.world
	var m: Vector2 = e["mouth"]
	var to_arch := ((e["pos"] as Vector2) - m).normalized()
	vw.teleport_player(lv.player_actor, Vector3(m.x - to_arch.x * 0.5, vw.ground_y_at(m.x, m.y) + 0.4, m.y - to_arch.y * 0.5))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and vw.is_held(lv.player_actor):
		await physics_frame
	await _frames(20)
	lv.player_actor.face_yaw = atan2(to_arch.x, to_arch.y)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	lv.player_actor.rotation.y = lv.player_actor.face_yaw


func _go_down(lv: LivingValley, slot: int) -> bool:
	lv.action_context_interact()
	var t_hold := Time.get_ticks_msec()   # the stepped builder may hold him at the door while the level is finished (SiteDescent)
	while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t_hold < 240000:   # wall time: 30 to 130 s on a shared 4-core box
		await physics_frame
	await _frames(20)
	return lv._in_dungeon and ValleyWorld.dungeon_slot_at(lv.player_actor.global_position) == slot


func _come_up(lv: LivingValley) -> bool:
	var slot := lv.site_dungeon_slot_here()
	if slot > 0:
		lv.world.teleport_player(lv.player_actor, lv.world.site_dungeons.entry_world(slot))
		await _frames(6)
	lv.action_context_interact()
	await _frames(20)
	return not lv._in_dungeon


func _play(lv: LivingValley) -> void:
	var vw: ValleyWorld = lv.world
	var s: ValleySession = lv.session
	var me := lv.local_slot
	# AR2: a mouth whose site has packs to fight
	var e_pick: Dictionary = {}
	var slot := -1
	var site := {}
	for e: Dictionary in vw.region.design.entrances:
		var sl := int(e["slot"])
		if sl <= 0:
			continue
		var st := vw.site_dungeons.site_for_slot(sl) if vw.site_dungeons != null else {}
		if st.is_empty():
			vw.prefetch_site_dungeon(sl)
			st = vw.site_dungeons.site_for_slot(sl) if vw.site_dungeons != null else {}
		if st.is_empty():
			continue
		var fighters := 0
		for pk: Variant in ((st.plan as Dictionary).get("occupants", {}) as Dictionary).get("packs", []):
			if String((pk as Dictionary).get("role", "")) != "wander":
				fighters += 1
		if fighters > 0 and not ((st.plan as Dictionary).get("mission", {}) as Dictionary).get("rewards", []).is_empty():
			e_pick = e
			slot = sl
			site = st
			break
	_ok("AR2", "a dungeon mouth whose site has packs and a reward (slot %d, %s)" % [slot, String(site.get("site_id", ""))], slot > 0)
	if slot <= 0:
		return
	var sid := String(site.site_id)
	await _to_mouth(lv, e_pick)
	var p0 := lv.interact_prompt()
	print("     prompt before: %s" % p0)
	_ok("AR2", "the mouth's prompt has no note before anything happened", p0.begins_with("[@interact] Go down") and not p0.contains("("), p0)
	_ok("AR2", "the mouth's key takes the player down", await _go_down(lv, slot))
	# AR3: clear it over the CommandBus, as the combat-hit handler does for each pack that falls
	var plan: Dictionary = vw.site_dungeons.site_for_slot(slot).plan
	var cleared_ev := false
	for pk: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if String((pk as Dictionary).get("role", "")) == "wander":
			continue
		var r: Dictionary = s.submit_sim_command(me, &"site_dungeon_progress", {site_id = sid, action = "slay", arg = SiteDungeonSave.pack_key(pk)})
		cleared_ev = cleared_ev or JSON.stringify(r).contains("\"cleared\"")
	var save := SiteDungeonSave.of(s)
	var row0 := SiteAfterLive.row(s, sid)
	_ok("AR3", "every guard, lair and boss pack slain: the site is cleared and has a 'cleared' row", int(save.site_state(sid).cleared) == 1 and String(row0.get("state", "")) == "cleared",
		"event=%s row=%s" % [str(cleared_ev), str(row0)])
	_ok("AR3", "the player comes back up by the mouth", await _come_up(lv))
	# AR4: nights at the Flagon
	var nights := 0
	var day0 := SiteAfterLive.today(s)
	while nights < MAX_NIGHTS and int(SiteAfterLive.row(s, sid).get("gen", 0)) == 0:
		var rr: Dictionary = lv.action_rest_tavern()
		nights += 1
		await _frames(4)
		if not bool(rr.get("ok", true)) and String(rr.get("error", "")) == "no_room":
			break
	var row1 := SiteAfterLive.row(s, sid)
	print("     after %d nights (day %d -> %d): %s" % [nights, day0, SiteAfterLive.today(s), str(row1)])
	_ok("AR4", "the nights move the cleared site on: %s -> %s%s" % [String(row1.get("prev", "")), String(row1.get("state", "")), (" (" + String(row1.who) + ")") if String(row1.get("who", "")) != "" else ""],
		int(row1.get("gen", 0)) >= 1 and SiteAfterLive.today(s) > day0)
	if int(row1.get("gen", 0)) == 0:
		return
	# AR5: talk in Belorgard
	var t := ValleyTalk.of(lv)
	var heard := ""
	var title := SiteDungeonStory.title_name(SiteAfterLive.base_plan(s.site_dungeon_roster, sid), (s.site_dungeon_roster.near_by_site_id as Dictionary).get(sid, {}))
	heard = await _hears(lv, sid, title)
	print("     heard: %s" % heard)
	_ok("AR5", "a resident tells of the change, naming the place", heard != "" and heard.to_lower().contains(title.to_lower()), "title=%s" % title)
	# AR9: a word that had to give way to a more pressing one is not told: the next asks for it gets it again; planted, it is used up
	var gave: Array = []
	for lost: bool in [false, true]:
		SiteAfterLive.planted_lost = lost
		s.remove_meta(SiteAfterLive.TALK_META)
		var heard_n := 0
		for _i in 6:
			var nw := SiteAfterLive.news(s, lv.local_slot, "")
			if nw.is_empty():
				break
			heard_n += 1
			SiteAfterLive.put_back(s, [{kind = "site_after", site_id = nw.site_id, text = nw.text}], [])
		gave.append(heard_n)
	SiteAfterLive.planted_lost = false
	s.remove_meta(SiteAfterLive.TALK_META)
	_ok("AR9", "a word of the town that had to give way is offered again (planted: after %d times it is used up, and nobody has said it)" % int(gave[1]), int(gave[0]) == 6 and int(gave[1]) < 6, str(gave))
	# AR6: back at the mouth
	await _to_mouth(lv, e_pick)
	var p1 := lv.interact_prompt()
	print("     prompt after: %s" % p1)
	var note := SiteAfterLive.mouth_note(s, sid)
	_ok("AR6", "the mouth's prompt says what changed", note != "" and p1.contains("(" + note + ")"), p1)
	_ok("AR6", "the key takes the player down again", await _go_down(lv, slot))
	var st1 := vw.site_dungeons.state(slot)
	var b := vw.site_dungeons.banner(slot, String((st1.built as Dictionary).get("entry", "")), me)
	print("     banner: %s | %s" % [b.get("title", ""), b.get("after_line", "")])
	_ok("AR6", "the first room's banner says what the place has become", String(b.get("after_line", "")) != "" and String(b.after_line) == SiteAfterLive.banner_line(s, sid))
	var key := SiteAfter.key_of(SiteAfterLive.row(s, sid))
	_ok("AR6", "the level standing was built from the plan as it stands now (key %s)" % key, String((st1.plan as Dictionary).get("after_key", "")) == key)
	if SiteAfter.is_hostile(String(row1.state)):
		var alive := 0
		for o: Variant in st1.get("occupants", []):
			alive += 1
		var want_fac := String(row1.faction) if String(row1.faction) != "" else String(plan.get("faction", ""))
		_ok("AR6", "%s: %d occupants stand again, held by %s, and the site is no longer cleared" % [row1.state, alive, want_fac],
			alive > 0 and String((st1.plan as Dictionary).faction) == want_fac and int(save.site_state(sid).cleared) == 0)
	else:
		_ok("AR6", "%s: nobody hostile stands in it (the packs stay slain)" % row1.state, int(save.site_state(sid).cleared) == 1)
	await _come_up(lv)
	# AR7: the save keeps it
	var sh := save.save_shared_dict()
	var twin := SiteDungeonSave.new()
	var lr := twin.load_shared_dict(JSON.parse_string(JSON.stringify(sh)))
	_ok("AR7", "the save holds the row (DUNG[255].after) and reads back the same", sh.has("after") and bool(lr.ok) and JSON.stringify(twin.save_shared_dict()) == JSON.stringify(sh))
	await _taken_again(lv, slot)


## The live plan of the site in `slot` (as the roster has it now).
func _plan(lv: LivingValley, slot: int) -> Dictionary:
	return lv.world.site_dungeons.site_for_slot(slot).get("plan", {})


## Down by the mouth, every guard, lair and boss pack of the plan as it stands slain over the CommandBus, up again.
## Returns the progress answers' events.
func _clear(lv: LivingValley, e: Dictionary, slot: int) -> Array:
	await _to_mouth(lv, e)
	if not await _go_down(lv, slot):
		return []
	var ev: Array = []
	var sid := String(lv.world.site_dungeons.site_for_slot(slot).site_id)
	for pk: Variant in (_plan(lv, slot).get("occupants", {}) as Dictionary).get("packs", []):
		if String((pk as Dictionary).get("role", "")) == "wander":
			continue
		var r: Dictionary = lv.session.submit_sim_command(lv.local_slot, &"site_dungeon_progress", {site_id = sid, action = "slay", arg = SiteDungeonSave.pack_key(pk)})
		var inner: Variant = r.get("result", r)
		ev.append_array((inner as Dictionary).get("events", []) if inner is Dictionary else [])
	await _come_up(lv)
	return ev


## What Belorgard says of `sid`. A greeting carries one thing more, the most pressing, and the rest waits for the next talk with the same one
## (TalkMenu, 31 December): so each is greeted up to three times. A line that waited has lost its site_id; it is known by the place's name.
func _hears(lv: LivingValley, sid: String, title: String) -> String:
	var t := ValleyTalk.of(lv)
	for key: String in ["rowan_ash", "torwald_reed", "ser_aldric"]:
		var npc: int = lv.session.deeds.person_by_key(key)
		for nth in 3 if npc != 0 else 0:
			var resp: Dictionary = t.talk_to(npc)
			t.close()
			await _frames(2)
			for l: Dictionary in resp.get("lines", []):
				if String(l.get("kind", "")) == "site_after" and (String(l.get("site_id", "")) == sid or String(l.text).to_lower().contains(title.to_lower())):
					print("     %s says it at greeting %d" % [key, nth + 1])
					return String(l.text)
	return ""


func _taken_again(lv: LivingValley, first_slot: int) -> void:
	var vw: ValleyWorld = lv.world
	var s: ValleySession = lv.session
	var by_slot := {}
	for e: Dictionary in vw.region.design.entrances:
		var sl := int(e["slot"])
		if sl <= 0 or sl == first_slot or by_slot.size() >= 3:
			continue
		var st := vw.site_dungeons.site_for_slot(sl)
		if st.is_empty():
			continue
		var n := 0
		for pk: Variant in ((st.plan as Dictionary).get("occupants", {}) as Dictionary).get("packs", []):
			n += 0 if String((pk as Dictionary).get("role", "")) == "wander" else 1
		if n == 0:
			continue
		await _clear(lv, e, sl)
		if int(SiteDungeonSave.of(s).site_state(String(st.site_id)).cleared) == 1:
			by_slot[sl] = e
	_ok("AR8", "the other mouths' sites cleared by the mouth's key and the CommandBus (%d, at most 3)" % by_slot.size(), by_slot.size() >= 1)
	var taken := -1
	var rests := 0
	var refused := 0
	var from := SiteAfterLive.today(s)
	while taken < 0 and SiteAfterLive.today(s) - from < TAKEN_DAYS and rests < TAKEN_RESTS:
		if int(s.surfaces.coin_of(lv.local_slot)) < 500:      # (whoever cannot pay gets no room, and no night passes)
			s.surfaces.credit_coin(lv.local_slot, 500)
			s.purse.reconcile(lv.local_slot)
			if s.deeds != null:
				s.deeds.reconcile_purse(lv.local_slot)
		refused += int(not bool((lv.action_rest_tavern() as Dictionary).get("ok", true)))
		rests += 1
		await _frames(4)
		for sl: int in by_slot:
			var r := SiteAfterLive.row(s, String(vw.site_dungeons.site_for_slot(sl).site_id))
			if SiteAfter.is_hostile(String(r.get("state", ""))):
				taken = sl
				break
	var states := []
	for sl: int in by_slot:
		var r2 := SiteAfterLive.row(s, String(vw.site_dungeons.site_for_slot(sl).site_id))
		states.append("%s%s" % [r2.get("state", ""), ("/" + String(r2.faction)) if String(r2.get("faction", "")) != "" else ""])
	var days := SiteAfterLive.today(s) - from
	print("     after %d more days (%d rests, %d refused): %s" % [days, rests, refused, str(states)])
	_ok("AR8", "within %d days one of them is taken by others" % days, taken > 0, str(states))
	if taken < 0:
		return
	var sid := String(vw.site_dungeons.site_for_slot(taken).site_id)
	var row := SiteAfterLive.row(s, sid)
	await _to_mouth(lv, by_slot[taken])
	var p := lv.interact_prompt()
	print("     prompt: %s" % p)
	_ok("AR8", "its mouth says who holds it now", p.contains("(" + SiteAfterLive.mouth_note(s, sid) + ")") and SiteAfterLive.mouth_note(s, sid) != "", p)
	_ok("AR8", "down again", await _go_down(lv, taken))
	var st := vw.site_dungeons.state(taken)
	var occ: Array = st.get("occupants", [])
	var fac := String(row.faction) if String(row.get("faction", "")) != "" else String((SiteAfterLive.base_plan(s.site_dungeon_roster, sid)).get("faction", ""))
	var TH := SiteDungeonPlanner.theme_kinds()
	var known := {}
	var fd: Dictionary = (TH.factions as Dictionary).get(fac, {})
	for role: String in ["guard", "lair", "boss"]:
		for sp: Variant in fd.get(role, []):
			known[String(sp)] = true
		for sw: Variant in (fd.get("biome_swap", {}) as Dictionary).values():
			for sp2: Variant in (sw as Dictionary).get(role, []):
				known[String(sp2)] = true
	var theirs := 0
	var alive := 0
	var on_l0 := 0
	var slain: Array = SiteDungeonSave.of(s).site_state(sid).get("packs_slain", [])
	for pk: Variant in ((st.plan as Dictionary).get("occupants", {}) as Dictionary).get("packs", []):
		theirs += 1 if known.has(String((pk as Dictionary).get("species", ""))) else 0
		alive += 0 if slain.has(SiteDungeonSave.pack_key(pk)) else 1
		on_l0 += 1 if int((pk as Dictionary).get("level", -1)) == 0 else 0
	var b := vw.site_dungeons.banner(taken, String((st.built as Dictionary).get("entry", "")), lv.local_slot)
	print("     %s: %d occupants on level 0, plan held by %s; banner: %s" % [row.state, occ.size(), (st.plan as Dictionary).get("faction", ""), b.get("after_line", "")])
	_ok("AR8", "%s: %s hold it, %d packs planned (%d of them their own), all alive; level 0 fields %d bodies for its %d packs" % [row.state, fac, alive, theirs, occ.size(), on_l0],
		String((st.plan as Dictionary).get("faction", "")) == fac and theirs > 0 and alive == theirs and (on_l0 == 0 or occ.size() > 0)
		and String(b.get("after_line", "")) != "" and int(SiteDungeonSave.of(s).site_state(sid).cleared) == 0)
	await _come_up(lv)
	var purse_before := int(s.surfaces.coin_of(lv.local_slot))
	await _clear(lv, by_slot[taken], taken)
	var row2 := SiteAfterLive.row(s, sid)
	var paid := int(s.surfaces.coin_of(lv.local_slot)) - purse_before
	var thanks := int(SiteAfter.cap("reclear_thanks_cp"))
	_ok("AR8", "clearing it again puts nothing in his purse down there (%d): the thanks (%d cp) are handed over in the town" % [paid, thanks], thanks > 0 and paid == 0 if PlaceAskers.pays_in_town else thanks > 0 and paid <= thanks, str(paid))
	_ok("AR8", "slain again over the CommandBus: cleared again and secured", String(row2.get("state", "")) == "cleared" and int(row2.get("secured", 0)) == 1 and int(row2.get("clears", 0)) == 2, str(row2))
	var t := ValleyTalk.of(lv)
	var heard := ""
	heard = await _hears(lv, sid, SiteDungeonStory.title_name(SiteAfterLive.base_plan(s.site_dungeon_roster, sid), (s.site_dungeon_roster.near_by_site_id as Dictionary).get(sid, {})))
	print("     heard: %s" % heard)
	_ok("AR8", "the town says it was emptied again", heard != "")
