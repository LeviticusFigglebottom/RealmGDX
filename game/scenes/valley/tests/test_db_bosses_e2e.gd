extends SceneTree
## Cloud DB item 2 live (docs/cloud/db/BOSSES.md, REACH.md "## Bosses"): in the living valley with the region on
## (seed 1, a New Journey), by player commands only (the S lane's way: set down at a stand, the interact key
## (action_context_interact), the melee swing (action_perform_melee_swing) and the valley's own combat frame):
##   BE1  the mouth's key takes the player into a site whose plan has a boss; the stairs take him to its level
##   BE2  its weakness is learnt where it lies (the book beside the boss room, or the survivor by the way in): the
##        interact key prompts, the line is read out and the save holds it for this player
##   BE3  walking into the boss room wakes it: its name and intro are said (and what he learnt)
##   BE4  the fight runs through every phase by his blows: each phase says its line and cue and starts its room action
##        (the escort out of the walls, dark, stones, flood, fire, a ward broken at its anchors); a signature wind-up
##        is told with the answer he learnt; the boss's health and blows are the boss's, not the body's
##   BE5  it falls: slain in the save for everyone, its name in the deed history (a named boss), the slain line said
##   BE6  another site, another way out: its ending point prompts and, taken, is saved (boss_end), the boss leaves the
##        fight, the deed history keeps it; rebuilt, the level fields no boss
##   BE10 the world's books (codex, roll of slain lords) are opened behind the card of the stair to him, not when he falls
## The hero is kept on his feet between blows (the fight's numbers are BU's; this is the path). [NEEDS PC GPU REVIEW]
## godot --headless --path game --script res://scenes/valley/tests/test_db_bosses_e2e.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const WAIT_MS := 300000

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []
var lv: LivingValley = null
var vw: ValleyWorld = null


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1700.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1700 s")
		quit(2))
	_run.call_deferred()


## The other way out is tried in peace: a troll that reaches the pillar first carries the row's answer off with the hero.
var _peace := false


func _hold_foes() -> void:
	var foes := lv._dungeon_foes() if is_instance_valid(lv) and lv.player_actor != null else null
	for rec: Dictionary in foes.occupants if foes != null else []:
		rec.hold_t = 1e9
	_heal()


func _frames(n: int) -> void:
	for _i in n:
		if _peace:
			_hold_foes()
		elif lv != null and lv.player_actor != null and lv.player_actor.vitals != null:
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp      # (these tests prove what the key does, not that he lives)
		await physics_frame


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("db_boss_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	lv = ps.instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	vw = lv.world
	if vw == null or vw.region == null:
		_ok(false, "BE1 the valley is up with the region on")
		_end()
		return
	vw.arrival_timeout_s = 280.0
	# every mouth's boss (no state is changed by looking)
	var ents: Array = vw.region.design.entrances
	var fight_e := {}
	var end_e := {}
	var coin := DbBossEnd.purse(lv.session, lv.local_slot)
	for e: Dictionary in ents:
		var s := int(e["slot"])
		var site := vw.site_dungeons.site_for_slot(s) if vw.site_dungeons != null else {}
		if site.is_empty():
			vw.ensure_dungeon(s, vw.roster_spec(s))
			site = vw.site_dungeons.site_for_slot(s)
		if site.is_empty():
			continue
		var c := DbBossBook.card(site.plan, site.near)
		if c.is_empty():
			continue
		var from: Array = (c.def.weakness as Dictionary).get("from", [])
		print("     slot %d: %s (%s) %s level %d/%d, learnt from %s, endings %s" % [s, String(c.name), String(c.id), String(site.plan.kind), int(c.level),
			(site.plan.levels as Array).size(), str(from), str((c.def.endings as Array).map(func(x: Dictionary) -> String: return String(x.id)))])
		var learn_here := from.has("record") or from.has("survivor")
		var score := (10 if learn_here else 0) + (4 if (c.def.phases as Array).size() == 3 else 0) - int(c.level) * 3
		if learn_here and (fight_e.is_empty() or score > int(fight_e._score)):
			fight_e = e.duplicate()
			fight_e["_score"] = score
			fight_e["_card"] = c
	for e: Dictionary in ents:
		if int(e["slot"]) == int(fight_e.get("slot", -1)):
			continue
		var site2 := vw.site_dungeons.site_for_slot(int(e["slot"]))
		if site2.is_empty():
			continue
		var c2 := DbBossBook.card(site2.plan, site2.near)
		if c2.is_empty():
			continue
		for en: Dictionary in c2.def.endings:
			var fine := String(en.result) != "sealed" and String(en.kind) not in ["spare", "leave"] and int(en.get("cost_cp", 0)) <= maxi(0, coin)
			var from2: Array = (c2.def.weakness as Dictionary).get("from", [])
			if bool(en.get("needs_known", false)) and not (from2.has("record") or from2.has("survivor")):
				fine = false
			if fine and (end_e.is_empty() or int(c2.level) < int((end_e._card as Dictionary).level)):
				end_e = e.duplicate()
				end_e["_card"] = c2
				end_e["_ending"] = en
	_ok(not fight_e.is_empty(), "BE0 a mouth whose boss can be learnt on the way (slot %s: %s), and one for another way out (slot %s: %s), purse %d" % [
		str(fight_e.get("slot", -1)), String((fight_e.get("_card", {}) as Dictionary).get("name", "")), str(end_e.get("slot", -1)),
		String((end_e.get("_ending", {}) as Dictionary).get("id", "")), coin])
	if fight_e.is_empty():
		_end()
		return
	await _hear_rumour()
	await _fight_site(fight_e)
	if not end_e.is_empty():
		await _leave_dungeon()
		await _end_site(end_e)
	else:
		print("     no second site offers another way out at this seed: BE6 skipped")
	_end()


# ------------------------------------------------------------------ the town's talk

## BE7: walk up to a resident of the town, the interact key, "Rumours?": a boss's weakness is told and learnt.
func _hear_rumour() -> void:
	var save := SiteDungeonSave.of(lv.session)
	var heard := ""
	var said := ""
	var tried := 0
	var stalk := SettlementTalk.of(lv)
	var vtalk := ValleyTalk.of(lv)
	var agents: Array = []           # [pos, talk] of who may be talked to: the region's drawn residents, the valley's
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		for a: Dictionary in stalk._candidates():
			agents.append([a.pos, stalk])
		var res: Variant = lv.ai_director.residents if lv.ai_director != null else null
		if res != null:
			for a2: Variant in (res as Object).get(&"agents"):
				agents.append([(a2 as Object).get(&"pos"), vtalk])
		if not agents.is_empty():
			break
		await _frames(10)
	var me := lv.player_actor.global_position
	agents.sort_custom(func(a: Array, b: Array) -> bool: return (a[0] as Vector3).distance_to(me) < (b[0] as Vector3).distance_to(me))
	for a: Array in agents.slice(0, 6):
		tried += 1
		var ap: Vector3 = a[0]
		var talk: ResidentTalk = a[1]
		vw.teleport_player(lv.player_actor, ap + Vector3(1.0, 0.3, 0.0))
		await _frames(4)
		var to := ap - lv.player_actor.global_position
		lv.player_actor.face_yaw = atan2(to.x, to.z)
		lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		lv.player_actor.rotation.y = lv.player_actor.face_yaw
		lv.action_context_interact()
		await _frames(3)
		if not talk.is_open():
			continue
		if not _talk_button(talk, "topic:rumours"):
			talk.choose("topic:rumours")
		await _frames(3)
		for l: Dictionary in talk.last_response.get("lines", []):
			if String(l.get("boss_site", "")) != "":
				heard = String(l.boss_site)
				said = String(l.text)
		var bye := _talk_button(talk, "farewell")
		await _frames(30)
		if talk.is_open():                      # whoever has another word after the farewell keeps the key to himself: a player reads it and closes
			print("     still in talk after the farewell (button %s): %s" % [str(bye), str(talk.last_response.get("lines", [])).left(300)])
			talk.close()
		await _frames(2)
		await _frames(3)
		if heard != "":
			break
	print("     %d to talk to; \"%s\"" % [agents.size(), said])
	_ok(heard != "" and save.boss_known(lv.local_slot, heard).has("rumour"),
		"BE7 a resident asked \"Rumours?\" (%d tried) tells of a boss's weakness, and it is learnt (site %s)" % [tried, heard])


func _talk_button(talk: ResidentTalk, id: String) -> bool:
	if talk.panel == null:
		return false
	for b: Button in talk.panel.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			return true
	return false


# ------------------------------------------------------------------ the fight

func _enter(e: Dictionary) -> bool:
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
	await _descended()
	await _frames(20)
	return lv._in_dungeon and ValleyWorld.dungeon_slot_at(lv.player_actor.global_position) == slot


## Down the stairs (each a link point and the interact key) until the level `want` stands.
func _go_to_level(slot: int, want: int) -> bool:
	var sd := vw.site_dungeons
	for _hop in 8:
		var st := sd.state(slot)
		if int(st.level) == want:
			return true
		var pick := ""
		for id: String in (st.built as Dictionary).get("link_points", {}):
			var t := sd.link_target(slot, id)
			if not t.is_empty() and int(t.level) > int(st.level) and int(t.level) <= want:
				pick = id
				break
		if pick == "":
			return false
		vw.teleport_player(lv.player_actor, sd._stand_world(slot, st.built.link_points[pick] as Vector3i))
		await _frames(3)
		lv.action_context_interact()
		var t0 := Time.get_ticks_msec()
		await _descended()
		while Time.get_ticks_msec() - t0 < WAIT_MS and vw.is_held(lv.player_actor):
			if _peace:
				_hold_foes()
			await physics_frame
		await _frames(6)
	return int(sd.state(slot).level) == want


## The stepped builder may hold him at a door or a stair while the level is finished (SiteDescent).
func _descended() -> void:
	var t0 := Time.get_ticks_msec()
	while SiteDescent.is_waiting(lv) and Time.get_ticks_msec() - t0 < 180000:
		await _frames(1)


## True when one of the lines shown says what the hoard was (SiteLoot's own words for a find).
static func _answers(live: DbBossLive, sg: String, l: String) -> bool:
	var ans := DbBossBook.line(live.card, "answer/%s" % sg)
	return ans != "" and l.contains(ans)


## Of `alive`, what is said after line `k` of `told`.
static func said_after(told: Array, k: int, alive: Array) -> Array:
	return told.slice(k + 1).filter(func(l: String) -> bool: return alive.has(l))


static func hoard_told(lines: Array) -> bool:
	var took := SiteLootCatalog.get_default().text("took").get_slice("{list}", 0).strip_edges()
	return took != "" and lines.any(func(l: String) -> bool: return l.contains(took) and not l.contains(took + ":"))      # (with a colon it is what somebody had on him, DungeonBestiary._loot_text)


func _live(slot: int) -> DbBossLive:
	var b: Variant = vw.site_dungeons.state(slot).get("boss", null)
	return b as DbBossLive if b is DbBossLive and is_instance_valid(b) else null


func _learn(slot: int, live: DbBossLive) -> String:
	for pid: String in ["record", "survivor"]:
		var at: Dictionary = live.use_points()
		if not at.has(pid):
			continue
		vw.teleport_player(lv.player_actor, at[pid] as Vector3)
		await _frames(3)
		var prompt := lv.hud.prompt_text() if lv.hud.is_prompt_visible() else ""      # what the player reads, not what the scene knows
		lv.action_context_interact()
		await _frames(2)
		print("     %s: \"%s\"" % [prompt, live.lines.back() if not live.lines.is_empty() else ""])
		if live.known(lv.local_slot):
			return pid + "|" + prompt
	return ""


func _fight_site(e: Dictionary) -> void:
	var slot := int(e["slot"])
	var c: Dictionary = e._card
	var entered := await _enter(e)
	var survivor_first := ""
	var sd := vw.site_dungeons
	var live0 := _live(slot)
	if entered and live0 != null and live0.use_points().has("survivor"):
		survivor_first = await _learn(slot, live0)
	var down := entered and await _go_to_level(slot, int(c.level))
	_ok(entered and down, "BE1 into slot %d by the mouth's key and down to the boss's level %d (%s, %s)" % [slot, int(c.level), String(c.name), String(sd.state(slot).plan.kind) if entered else ""])
	if not down:
		return
	# BE10: the codex and the roll of slain lords are made behind the stair's card, not in the frame of his fall (a second and more)
	var books: Array = [lv.session.codex, lv.session.boss_sim]
	lv.session.codex = null
	var asked := not SiteDescent._books_open(lv, sd, slot, int(c.level))
	SiteDescent.planted_books_late = true
	var late := SiteDescent._books_open(lv, sd, slot, int(c.level))
	SiteDescent.planted_books_late = false
	lv.session.codex = books[0]
	_ok(books[0] != null and books[1] != null and asked and late, "BE10 the world's books lie open before he meets a lord (without them the stair asks for them: %s; planted, it does not: %s)" % [asked, late])
	var live := _live(slot)
	var how := survivor_first if survivor_first != "" else (await _learn(slot, live) if live != null else "")
	var save := SiteDungeonSave.of(lv.session)
	var sid := String(sd.state(slot).site_id)
	_ok(live != null and how != "" and save.boss_known(lv.local_slot, sid).size() > 0 and String(how).split("|")[1].begins_with("[@interact]"),
		"BE2 the weakness learnt from the %s by the interact key; the save holds %s" % [how.split("|")[0], str(save.boss_known(lv.local_slot, sid))])
	if live == null or live.fight == null:
		_ok(false, "BE3 the boss's fight stands on its level")
		return
	# BE3: into the room
	var centre := live._centre_world()
	vw.teleport_player(lv.player_actor, centre + Vector3(1.0, 0.1, 0.0))
	for _i in 30:
		await process_frame
		_tick(0.05)
		if live.engaged:
			break
	var intro := live.lines.filter(func(l: String) -> bool: return l.contains(String(c.name).split(" ")[0]) or l.contains(String(live.card.body))).size() > 0
	_ok(live.engaged and intro and (live.lines as Array).any(func(l: String) -> bool: return l.contains(DbBossBook.line(live.card, "weakness/known"))),
		"BE3 into the boss room: %s wakes; intro said with what was learnt: \"%s\"" % [String(live.card.name), live.lines[0] if not live.lines.is_empty() else ""])
	# (the screen is listened to from the first blow on: what he kept is said in the frame he falls in, and four frames later is too late)
	var told: Array[String] = []
	var hook: Callable = lv.hud.shown_hook
	lv.hud.shown_hook = func(t: String) -> void: told.append(t)
	var taken_back: Array[String] = []
	live.best.notice_back.connect(func(t: String, _waiting: bool) -> void: taken_back.append(t))
	# BE4: the fight
	var rec := live.boss_rec()
	var ai: MonsterAI = rec.ai
	var body_hp := live.body_hp
	var phases_seen := {0: true}
	var rooms_seen := {}
	var tells := 0
	var swings := 0
	var hits := 0
	var known_answers := 0
	var arcs := {true: [], false: []}
	var waited := 0
	for _round in 400:
		if not bool(rec.alive):
			break
		# break a ward first: its anchors, by the interact key
		if live.fight.warded:
			for pid: String in live.use_points().keys():
				if pid.begins_with("anchor:"):
					vw.teleport_player(lv.player_actor, live.use_points()[pid] as Vector3)
					await _frames(2)
					lv.action_context_interact()
					rooms_seen["ward_broken"] = true
		var bw := live.best.cell_to_world(rec.cell)
		var away := (lv.player_actor.global_position - bw)
		away.y = 0.0
		var stand := bw + (away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)) * (float(rec.radius) + 0.9)
		# (0.6 m of leave let him stand 1.85 m off, out of his blade's reach, for 396 blows, whenever the boss had given ground so far)
		if lv.player_actor.global_position.distance_to(stand) > 0.25:
			vw.teleport_player(lv.player_actor, Vector3(stand.x, bw.y + 0.1, stand.z))
			await _frames(1)
		var to := bw - lv.player_actor.global_position
		lv.player_actor.face_yaw = atan2(to.x, to.z)
		lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		lv.player_actor.rotation.y = lv.player_actor.face_yaw
		_heal()
		lv._hitstop_t = 0.0
		if lv.player_actor.fsm != null:
			lv.player_actor.fsm.hitstop = 0.0
		# In the last phase, hold the blows until a signature wind-up has been seen (at most 60 rounds): the check
		# is that its tell is told, not that it happens to come before the last of about a dozen blows. The learnt answer is
		# told when that blow has fallen (BossLessons), so he is not cut out of it either.
		var hold := (tells == 0 or not live.lines.any(func(l: String) -> bool: return ["heavy", "sweep", "gaze"].any(func(sg: String) -> bool: return _answers(live, sg, l)))) and int(live.fight.phase) == (c.def.phases as Array).size() - 1 and waited < 60
		if hold:
			waited += 1
		else:
			var r := lv.action_perform_melee_swing(true)
			swings += 1
			if bool(r.get("hit", false)) and String(r.get("target_id", "")) == live.boss_id:
				hits += 1
		# the boss's answer: a few frames of the valley's combat frame
		for _k in 6:
			_tick(0.05)
			for row: Dictionary in live.best.get_lock_on_candidates(slot, false):      # BE9: his own switch for the arc, one wind-up on, one off
				if String(row.id) == live.boss_id and DungeonBestiary.mark_shown(row):
					var on := int(live.swing_n) % 2 == 0
					lv.prefs_store.set_pref(lv.local_slot, "gameplay.blow_marks", on)
					lv.combat_feedback_vfx.clear_telegraph(live.boss_id)
					lv._tick_combat_feedback(0.0)
					arcs[on].append(lv.combat_feedback_vfx.has_telegraph(live.boss_id))
			await process_frame
		if OS.get_environment("REALM_BE_SAY") == "1":
			var ha := lv.player_actor
			print("     r%d hits %d/%d hp %.0f down %s fsm %d stam %.0f at %s boss %s d %.2f bhp %.0f alive %s dungeon %s" % [_round, hits, swings, ha.hp, ha.is_down(), ha.fsm.state, ha.vitals.stamina, ha.global_position.snappedf(0.1), bw.snappedf(0.1), ha.global_position.distance_to(bw), ai.hp, rec.alive, lv._in_dungeon])
		phases_seen[live.fight.phase] = true
		for cu: Array in live.cues:
			if String(cu[0]).begins_with("tell_"):
				tells += 1
			elif String(cu[0]) != "phase":
				rooms_seen[String(cu[0])] = true
		live.cues.clear()
	for l: String in live.lines:
		for sg: String in ["heavy", "sweep", "gaze"]:
			if _answers(live, sg, l):
				known_answers += 1
	for ph: Variant in c.def.phases:
		for a: Variant in (ph as Dictionary).get("room", []):
			if String(a) == "adds":
				rooms_seen["adds"] = live.add_ids.all(func(id: String) -> bool: return not bool(live.best.find(id).get("db_held", false)))
			if String(a) == "ward" and live.fight.phase >= 1:
				rooms_seen["ward"] = true
	lv.prefs_store.set_pref(lv.local_slot, "gameplay.blow_marks", true)
	_ok((arcs[true] as Array).has(true) and not (arcs[true] as Array).has(false) and not (arcs[false] as Array).is_empty() and not (arcs[false] as Array).has(true),
		"BE9 the arc over him is drawn with \"Blow Marks over Foes\" on and never with it off -- on %d, off %d wind-up frames" % [(arcs[true] as Array).size(), (arcs[false] as Array).size()])
	var all_phases := phases_seen.size() == (c.def.phases as Array).size()
	var want_hp := float(DbBossBook.body_band(body_hp * float(c.def.hp_k), 1.0, int(vw.site_dungeons.state(slot).plan.tier)).health) * float(c.def.get("band_k", 1.0))   # the body x hp_k, in the tier's band
	print("     %d swings, %d on the boss; phases %s; room %s; tells %d (%d with the answer)" % [swings, hits, str(phases_seen.keys()), str(rooms_seen.keys()), tells, known_answers])
	print("     lines: %s" % str(live.lines.slice(0, 12)))
	_ok(all_phases and tells > 0 and known_answers > 0 and not rooms_seen.is_empty() and is_equal_approx(ai.max_hp, want_hp),
		"BE4 through %d phases by %d blows; %d signature tells (%d with the learnt answer); the room: %s; health %.0f (body x%.1f)" % [phases_seen.size(), hits, tells, known_answers, str(rooms_seen.keys()), ai.max_hp, float(c.def.hp_k)])
	await _frames(4)
	var st := save.site_state(sid)
	var named_ok := not bool(c.named) or lv.session.deed_history.any(func(h: Dictionary) -> bool: return String(h.get("deed_kind", "")) == "site_dungeon_boss_named_slain" and String(h.get("boss_name", "")) == String(c.name))
	_ok(not bool(rec.alive) and int(st.boss_slain) == 1 and named_ok and live.finished and live.lines.has(DbBossBook.line(live.card, "slain")),
		"BE5 %s falls: slain in the save, %s, \"%s\"" % [String(c.name), "named in the deed history" if bool(c.named) else "unnamed", DbBossBook.line(live.card, "slain")])
	# BE5b: what he kept goes into the pack with his fall, and the player is told
	var t_tell := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_tell < 30000 and not hoard_told(told):
		await process_frame
	lv.hud.shown_hook = hook
	_ok(hoard_told(told), "BE5 what he kept is told on the screen: \"%s\"" % (told.filter(func(l: String) -> bool: return hoard_told([l])).front() if hoard_told(told) else str(told.slice(-12))))
	# BE5d: what his fight sounds like is known to the ear of the real scene
	var mute := live.heard.filter(func(h: Array) -> bool: return lv.sound_bank.variants_of(StringName(String(h[1]))).is_empty())
	_ok(not live.heard.is_empty() and mute.is_empty(), "BE5 his phases, signs and fall are heard: %s%s" % [str(live.heard.slice(-4)), "" if mute.is_empty() else ", unknown to the bank: " + str(mute)])
	# BE5c: how he fell is one thing to read, at once and alone, with what became of his people; what else there is to tell comes after it
	var fell_line := DbBossBook.line(live.card, "slain")
	var k := -1
	for i in told.size():
		if k < 0 and told[i].contains(fell_line):
			k = i
	var early := told.slice(0, maxi(k, 0)).filter(func(l: String) -> bool: return hoard_told([l]) or l.contains("by hand"))
	_ok(k >= 0 and early.is_empty() and told.slice(k + 1).any(func(l: String) -> bool: return hoard_told([l])), "BE5 his fall is told on the screen before what he kept: \"%s\"" % (told[k] if k >= 0 else str(told.slice(-12))))
	var town := String((vw.site_dungeons.state(slot).get("near", {}) as Dictionary).get("name", (vw.site_dungeons.site_for_slot(slot).near as Dictionary).get("name", "")))
	var word := DbBossBook.line(live.card, "fallen/town")
	_ok(town == "" or String(SiteAfterLive.news(lv.session, lv.local_slot, town).get("text", "")) == word, "BE5 and in %s the first greeting speaks of him: \"%s\"" % [town if town != "" else "no town near", word])
	var page := DbBossBook.line(live.card, "fallen/page")
	var again := told.slice(k + 1).filter(func(l: String) -> bool: return l.contains(String(c.name) + " falls") or l.contains(fell_line) or page != "" and l.contains(page))
	var after_him := said_after(told, k, live._alive)
	_ok(not live._alive.is_empty() and after_him.is_empty() and live._alive.all(func(l: String) -> bool: return taken_back.has(l.strip_edges())),
		"BE5 what he said alive (%d lines) is taken back with his fall and not said after it%s" % [live._alive.size(), "" if after_him.is_empty() else ": " + str(after_him)])
	_ok(said_after(["He falls.", String(live._alive[0])], 0, live._alive).size() == 1, "BE5 planted: his first line after his fall is noticed")
	_ok(k >= 0 and again.is_empty(), "BE5 and his fall is told once on the screen, %d lines after it speak of other things%s" % [told.size() - k - 1, "" if again.is_empty() else ": " + str(again)])
	_ok(not hoard_told(["The bandit falls. You take: Old Weapon."]), "planted: a dweller's pockets are not taken for the hoard")
	# the one boss engine (BossEncounterSim) has it: defeated under its own name, its deed, its relic in the ledger
	var sim: BossEncounterSim = lv.session.boss_sim
	var simb := {}
	if sim != null:
		for b: Dictionary in sim.list_bosses():
			if String(b.get("live_key", "")) == "site:" + sid:
				simb = b
	_ok(simb.is_empty() or not (str(simb) + str(sim.deed_log)).contains("Traveller 0"), "BE5 the news of his fall names the hero, not his seat at the table")
	var relic := lv.session.deed_history.filter(func(h: Dictionary) -> bool: return String(h.get("deed_kind", "")) == "site_dungeon_boss_relic" and String(h.get("site_id", "")) == sid)
	var led: ItemLedger = lv.session.m9_world.item_ledger if lv.session.m9_world != null else null
	var item: ItemModel = led.get_item(lv.local_slot, int(relic[0].relic_item_id)) if led != null and not relic.is_empty() else null
	_ok(not bool(c.named) or (bool(simb.get("defeated", false)) and String(simb.get("name", "")) == String(c.name) and item != null and sim.deed_log.size() > 0),
		"BE5 BossEncounterSim records %s defeated (deed %d) and its relic is in the ledger: %s" % [String(simb.get("name", "")), sim.deed_log.size() if sim != null else 0, item.display_name if item != null else "none"])


func _tick(dt: float) -> void:
	lv._hitstop_t = 0.0
	if lv.player_actor.fsm != null:
		lv.player_actor.fsm.hitstop = 0.0
	lv._tick_live_combat(dt)
	var slot := lv.site_dungeon_slot_here()
	var live := _live(slot) if slot >= 0 else null
	if live != null:
		live.step()


func _heal() -> void:
	if lv.player_actor.vitals != null:
		lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
		lv.player_actor.vitals.stamina = lv.player_actor.vitals.max_stamina
	lv._downed_t = -1.0


func _leave_dungeon() -> void:
	var slot := lv.site_dungeon_slot_here()
	if slot < 0:
		return
	# back up to level 0's way in and out by the key
	for _hop in 8:
		var st := vw.site_dungeons.state(slot)
		if int(st.level) == 0:
			break
		var pick := ""
		for id: String in (st.built as Dictionary).get("link_points", {}):
			var t := vw.site_dungeons.link_target(slot, id)
			if not t.is_empty() and int(t.level) < int(st.level):
				pick = id
				break
		if pick == "":
			break
		vw.teleport_player(lv.player_actor, vw.site_dungeons._stand_world(slot, st.built.link_points[pick] as Vector3i))
		await _frames(3)
		lv.action_context_interact()
		await _descended()
		await _frames(6)
	vw.teleport_player(lv.player_actor, vw.site_dungeons.entry_world(slot))
	await _frames(3)
	lv.action_context_interact()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS and (vw.is_held(lv.player_actor) or lv._in_dungeon):
		await _frames(1)
	await _frames(10)


# ------------------------------------------------------------------ another way out

func _end_site(e: Dictionary) -> void:
	var slot := int(e["slot"])
	var c: Dictionary = e._card
	var en: Dictionary = e._ending
	_peace = true
	var entered := await _enter(e)
	var live0 := _live(slot)
	if entered and bool(en.get("needs_known", false)) and live0 != null and live0.use_points().has("survivor"):
		await _learn(slot, live0)
	var down := entered and await _go_to_level(slot, int(c.level))
	var live := _live(slot)
	if down and live != null and bool(en.get("needs_known", false)) and not live.known(lv.local_slot):
		await _learn(slot, live)
	var pid := "end:" + String(en.id)
	var pts: Dictionary = live.use_points() if live != null else {}
	if not (down and pts.has(pid)):
		_ok(false, "BE6 the ending point %s stands in slot %d (entered %s, down %s)" % [pid, slot, entered, down])
		return
	var coin0 := DbBossEnd.purse(lv.session, lv.local_slot)
	vw.teleport_player(lv.player_actor, pts[pid] as Vector3)
	await _frames(3)
	var prompt := lv.hud.prompt_text() if lv.hud.is_prompt_visible() else ""      # what the player reads, not what the scene knows
	if prompt == "":
		var h := lv.player_actor.global_position
		print("     no prompt: he is at %s, %.2f m from the point (slot %d, hp %.0f, held %s, finished %s, points %s), boss at %s, last beaten: %s" % [h, h.distance_to(pts[pid] as Vector3), lv.site_dungeon_slot_here(),
			lv.player_actor.vitals.hp, vw.is_held(lv.player_actor), live.finished, str(live.use_points()), str(live.best.cell_to_world(live.boss_rec().cell)) if not live.boss_rec().is_empty() else "none", str(lv.last_defeat).left(300)])
	lv.action_context_interact()
	await _frames(3)
	var save := SiteDungeonSave.of(lv.session)
	var sid := String(vw.site_dungeons.state(slot).site_id)
	var rec := live.boss_rec()
	var hist := lv.session.deed_history.filter(func(h: Dictionary) -> bool: return String(h.get("deed_kind", "")) == "site_dungeon_boss_ending" and String(h.get("site_id", "")) == sid)
	var coin1 := DbBossEnd.purse(lv.session, lv.local_slot)
	# a trick that kills him pays the town's bounty for a boss slain, as the sword does (the deed history says how much)
	var bounty := 0
	for h: Dictionary in lv.session.deed_history:
		if String(h.get("site_id", "")) == sid and bool(h.get("boss_slain", false)) and String(en.get("result", "")) == "slain":
			bounty = int(h.get("bounty_cp", 0))
	print("     %s -> \"%s\"; purse %d -> %d" % [prompt, live.lines.back() if not live.lines.is_empty() else "", coin0, coin1])
	_ok(prompt.begins_with("[@interact]") and save.boss_end_tags(sid).has(String(en.id)) and (rec.is_empty() or not bool(rec.alive)) and hist.size() == 1
			and coin1 == coin0 - int(en.get("cost_cp", 0)) + bounty,
		"BE6 %s at %s: saved %s, the boss leaves the fight, the deed history keeps \"%s\"" % [String(en.id), String(c.name), str(save.boss_end_tags(sid)), String(hist[0].text) if not hist.is_empty() else ""])
	# rebuilt from the save, the level fields no boss
	var lvl := int(vw.site_dungeons.state(slot).level)
	var slain: Array = save.site_state(sid).get("packs_slain", [])
	var prep := ValleySiteDungeons.prepare(vw.site_dungeons.state(slot).plan, lvl, [], false, slain)
	var fielded := (prep.occupants as Array).filter(func(o: Dictionary) -> bool: return String(o.pack_key) == String(c.pack_key) and not slain.has(String(o.pack_key)))
	var roster_has := (prep.pack_bodies as Dictionary).values().any(func(pl: Array) -> bool: return pl.any(func(p: Array) -> bool: return String(p[0]) == String(c.pack_key)))
	_ok(slain.has(String(c.pack_key)) and fielded.is_empty() and not roster_has, "BE6 rebuilt from the save, the level fields no boss")


func _end() -> void:
	if lv != null and is_instance_valid(lv):
		root.remove_child(lv)
		lv.free()
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
