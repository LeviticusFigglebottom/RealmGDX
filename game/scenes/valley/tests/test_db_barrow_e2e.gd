extends SceneTree
## Cloud DB (docs/cloud/db/HOME_SITE.md): the great boss of the default game, from New Journey, by keys. The Title's own
## buttons; then W with the camera turned, the mouse for the blow and the guard, the dodge key, the quick item, and the
## interact key where the HUD shows words. The country is there, as a player finds the game; the road to the mouth is
## another test's (it lies beyond the first village): he is set down before the mouth and walks in under it.
##   BE1  E at the barrow's mouth by its words, and down
##   BE2  W through the halls to the room before his; the words name the bundle, E reads it: his weakness is learnt
##   BE3  the king keeps his seat until the hero is in his hall; then he rises, and the HUD has his name and his words
##   BE4  he is fought and beaten by keys (--style=parry|dodge|guard, parry when not said); the HUD tells the hoard
##   BE5  E takes his ring where he lies
##   BN0-BN6  --style=name: who has read his name says it to him when he stands open, and he lies down
##   BF1  planted: the same words asked for out of reach of the bundle are not there
##   BE6  the quick save holds it: Continue finds the hall without him, his ring gone, the hoard given once
## The lodgers of the side halls are held still (they have their own tests), and so is nobody of his.
## godot --headless --path game --script res://scenes/valley/tests/test_db_barrow_e2e.gd [-- --style=dodge] (--fixed-fps 60: sooner)

const QP := preload("res://tests/qa/qa_play_lib.gd")
const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var p: QP
var lv: LivingValley
var style := "parry"
var wall := false                    # (a film: he holds his guard up against what no guard holds)
var dodges := 0
var no_dodge: Array[String] = []      # the key was pressed and he did not roll: when, and what he was at
var journey := 11                    # --journey=N: the seed of the journey he begins
var how := {}
var fell := 0
var swings := 0
var hits := 0
var verbose := OS.get_environment("REALM_PLAY_BLOWS") == "1"


func _ok(cond: bool, label: String, detail: String = "") -> void:
	_passed += int(cond)
	_failed += int(not cond)
	print("  [%s] %s%s" % ["PASS" if cond else "FAIL", label, (" -- " + detail) if detail != "" else ""])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(1500.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 1500 s")
		quit(2))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--style="):
			style = a.trim_prefix("--style=")
		if a.begins_with("--journey="):
			journey = int(a.trim_prefix("--journey="))
	_run.call_deferred()


func _end() -> void:
	for a: StringName in [&"move_forward", &"block", &"dodge"]:
		Input.action_release(a)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	quit(0 if _failed == 0 else 1)


func _me() -> Vector3:
	return lv.player_actor.global_position


func _best() -> DungeonBestiary:
	return lv.world.dungeon_bestiary


func _toasted(has: String, since := 0) -> bool:
	for i in range(since, p.toasts.size()):
		if String((p.toasts[i] as Dictionary).text).contains(has):
			return true
	return false


## By W to the world place `to`, along the way the dwellers themselves know (DungeonPaths). `until` ends it early.
## He has been told of the webs (DbBarrowTraps). He takes a way round those that still hang, unless it leads through the hall
## of one who still sits there; then he cuts the web by its words, and the threads behind it.
func _walk(to: Vector3, stop := 0.6, until := Callable()) -> bool:
	var ways := _best().paths
	var here := lv.world.barrow
	var kept: Array[String] = []
	for w: Dictionary in (here.traps.webs if here.traps != null else []):
		if not bool(w.spent):
			var side := Vector3i(absi((w.into as Vector3i).z), 0, absi((w.into as Vector3i).x)) * int(w.half)
			var along := (w.into as Vector3i).abs() * 6
			ways.shut_door("walk:" + String(w.id), (w.at as Vector3i) - side - along, (w.at as Vector3i) + side + along + Vector3i(0, 40, 0))
			kept.append("walk:" + String(w.id))
	var round := ways.way(_best().world_to_cell(_me()), _best().world_to_cell(to))
	var good := not round.is_empty() and _best().cell_to_world(round[-1]).distance_to(to) < 2.0
	var bl := here.boss_live()
	if good and bl != null and bool(bl.boss_rec().get("db_seated", false)) and here.room_at(0, to) != String(here.found.hall):
		good = not Array(round).any(func(c: Vector3) -> bool: return here.room_at(0, _best().cell_to_world(c)) == String(here.found.hall))
	var there := await _walk_there(to, stop, until) if good else false
	for id: String in kept:
		ways.open_door(id)
	if good:
		return there
	await _cut_through(to)
	return await _walk_there(to, stop, until)


## E at the first web on the way to `to`, and at the end of every thread behind it.
func _cut_through(to: Vector3) -> void:
	var t := lv.world.barrow.traps
	if t == null:
		return
	for c: Vector3 in _best().paths.way(_best().world_to_cell(_me()), _best().world_to_cell(to)):
		for w: Dictionary in t.webs:
			if bool(w.spent) or not t._in_web(w, _best().cell_to_world(c), 0.4):
				continue
			var from := signf(t._by_web(w, _me()).x)               # the side of it he comes from
			var at: Vector3 = lv.world.barrow._stand_world(0, w.at)
			await _walk_there(at + Vector3(w.into as Vector3i) * from * 1.1, 0.35, Callable())
			p.look_at(at + Vector3(0.0, 1.2, 0.0))
			await p.frames(12)
			if p.hud_prompt().contains("Cut the web"):
				await p.key("E")
				await p.frames(12)
			for d: Dictionary in t.drops:
				await _walk_there(lv.world.barrow._stand_world(0, d.foot), 0.5, Callable())
				await p.frames(12)
				if p.hud_prompt().contains("Cut the thread"):
					await p.key("E")
					await p.frames(12)
			return


func _walk_there(to: Vector3, stop: float, until: Callable) -> bool:
	for _try in 6:
		var way := _best().paths.way(_best().world_to_cell(_me()), _best().world_to_cell(to))
		var pts: Array[Vector3] = []
		for i in range(2, way.size(), 3):
			pts.append(_best().cell_to_world(way[i]))
		pts.append(to)
		var good := true
		for i in pts.size():
			var last := i == pts.size() - 1
			var near := INF
			var since := 0
			Input.action_press(&"move_forward")
			while true:
				if until.is_valid() and bool(until.call()):
					Input.action_release(&"move_forward")
					return true
				var d := Vector2(pts[i].x - _me().x, pts[i].z - _me().z).length()
				if d <= (stop if last else 0.7):
					break
				since = 0 if d < near - 0.03 else since + 1
				near = minf(near, d)
				if since > 90:
					good = false
					print("    stood still at %s, %.1f m from %s (try %d, piece %d of %d); W held %s, window in front %s, %s, room %s" % [_me(), d, pts[i], _try, i, pts.size(), Input.is_action_pressed(&"move_forward"), root.has_focus(), str(lv.player_actor.fsm.state), lv.world.barrow.room_at(0, _me())])
					break
				p.look_at(pts[i])
				await p.frames(1)
			if not good:
				break
		Input.action_release(&"move_forward")
		if good:
			await p.frames(4)
			return true
	return false


## The first question of a new journey ("The Road In") stands open until it is answered, and no key moves him meanwhile: he knows
## these roads. It comes some moments after he can walk; how many differs from one machine to the next.
func _answer_the_road() -> void:
	if DisplayServer.get_name() == "headless":         # only a game with a window asks of itself (ValleyArrival)
		ValleyOrientation.of(lv).ask_road_choice()
	for _i in 600:
		if ValleyOrientation.is_asking(lv):
			break
		await p.frames(1)
	print("    the road's question stood open: %s, after %d frames" % [ValleyOrientation.is_asking(lv), Engine.get_process_frames()])
	for _i in 3:
		if ValleyOrientation.is_asking(lv):
			await p.key("2")
			await p.frames(20)
	_ok(not ValleyOrientation.is_asking(lv), "BE0 the road's first question is answered by its key, and he can go")


## Across the green to the barrow's arch and in under it, looking down its stair.
func _to_the_mouth() -> String:
	var w := lv.world
	var out := w.barrow_out()
	var on := func(along: float) -> Vector3:
		var at := w.barrow_pos + out * along
		return Vector3(at.x, w.ground_y_at(at.x, at.z), at.z)
	lv.player_actor.global_position = on.call(13.0) + Vector3(0.0, 0.1, 0.0)
	await p.frames(90)
	var by := await p.go(on.call(11.0), 1.2)
	by += ", " + await p.go(on.call(4.0), 0.7, false)
	p.look_at(on.call(0.0))
	await p.frames(10)
	return by


func _run() -> void:
	OS.set_environment("REALM_REGION", "")
	p = QP.new(self, "db_barrow")
	if not await p.boot(false, "old_empire", journey):
		_ok(false, "BE0 New Journey")
		_end()
		return
	lv = p.v
	await _answer_the_road()
	var by := await _to_the_mouth()
	var words := p.hud_prompt()
	_ok(words.contains("Hollowbone Barrow"), "BE1 at the barrow's mouth the HUD says what the key does", "%s, by %s" % [words, by])
	await p.key("E")
	await p.frames(30)
	var here := lv.world.barrow
	if not lv._in_dungeon or here == null or here.boss_live() == null or here.boss_live().boss_rec().is_empty():
		_ok(false, "BE1 down in the barrow, and somebody sits in its hall")
		_end()
		return
	var bl := here.boss_live()
	var king := bl.boss_rec()
	var hall := String(here.found.hall)
	for rec: Dictionary in _best().occupants:
		if String(rec.room_id) != hall:
			rec.hold_t = 1.0e9
			rec["wake_m"] = 0.0
	_ok(true, "BE1 down in the barrow; %s sits in its hall" % String(bl.card.name))
	var bare := _undressed()
	if _drawn == 0 and DisplayServer.get_name() == "headless":
		print("  [SKIP] BE1 the colours of what hangs in the barrow: nothing is drawn without a window")
	else:
		_ok(bare.is_empty() and _drawn > 0, "BE1 whatever hangs in the barrow is drawn in its own colours, not as bare white boards", "%d pieces, bare: %s" % [_drawn, bare])
	if _drawn > 0:
		var mats: Array = range(_one.get_surface_override_material_count()).map(func(i: int) -> Material: return _one.get_surface_override_material(i))
		var whole := _one.mesh
		var blank := whole.duplicate() as ArrayMesh      # (its own materials hang on the mesh, or on the piece)
		for i in blank.get_surface_count():
			blank.surface_set_material(i, null)
		_one.mesh = blank
		_ok(not _undressed().is_empty(), "BF0 planted: one piece hung before there was a material for it is found")
		_one.mesh = whole
		for i in mats.size():
			_one.set_surface_override_material(i, mats[i])

	_ok(not bl.use_points().has("end:rest"), "BN0 who has not read his name cannot speak it")
	var got_there := await _walk(bl.use_points()["record"], 0.8)
	await p.frames(10)
	words = p.hud_prompt()
	await p.key("E")
	await p.frames(20)
	for _i in 60:                                  # what stands there is read first (ValleyHud._toast_waits)
		if _toasted("Learnt:"):
			break
		await p.frames(5)
	_ok(got_there and words.contains("tally") and bl.known(lv.local_slot) and _toasted("Learnt:"), "BE2 in the room before his hall E reads what lies there", "%s (%.1f m from it, learnt %s)" % [words, _me().distance_to(bl.use_points()["record"]), bl.known(lv.local_slot)])
	_ok(not here.words_at(bl.use_points()["record"] + Vector3(4.0, 0.0, 0.0)).contains("tally"), "BF1 planted: four metres from it there are no such words, and BE2 would fail")

	var at0 := Vector3(king.cell)
	var t0 := p.toasts.size()
	var kept := true
	var in_hall := func() -> bool: return here.room_at(0, _me()) == hall
	var went := await _walk(_best().cell_to_world(king.cell), 2.5, func() -> bool:
		if in_hall.call():
			return true
		kept = kept and bool(king.get("db_seated", false)) and Vector3(king.cell) == at0
		return false)
	await p.frames(30)
	_ok(went and kept and bl.engaged and not bool(king.get("db_seated", false)), "BE3 he keeps his seat until the hero stands in his hall, and then he rises")
	_ok(_toasted(String(bl.card.name), t0), "BE3 the HUD has his name and his words", String((p.toasts.back() as Dictionary).text).left(120) if not p.toasts.is_empty() else "")

	t0 = p.toasts.size()
	_best().enemy_attack_resolved.connect(func(ev: Dictionary) -> void:
		if String(ev.attacker_id) == bl.boss_id:
			how[String(ev.result)] = int(how.get(String(ev.result), 0)) + 1)
	_best().combat_hit.connect(func(h: Dictionary) -> void:
		hits += int(String(h.target_id) == bl.boss_id))
	if style == "name":
		await _speak_his_name(bl, king)
		_end()
		return
	var secs := await _fight(bl)
	await p.frames(240)
	for _i in 40:                    # (the screen says one thing after the other, and a kill has several)
		if bool((lv.get_meta(&"db_loot_last", {}) as Dictionary).get("boss", false)) and _toasted("You take", t0):
			break
		await p.frames(30)
	_ok(bl.finished and not bool(king.alive) and fell == 0, "BE4 he is beaten by keys, by one whose answer is the %s, in %.0f s" % [style, secs],
		"health %.0f of %.0f, his blows %s, he has %.0f left" % [lv.player_actor.hp, lv.player_actor.max_hp, str(how), (king.ai as MonsterAI).hp])
	var hoard: Dictionary = lv.get_meta(&"db_loot_last", {})
	var said := bl.fallen_card.split("\n")
	var slot_names := RegEx.create_from_string("Traveller \\d|historical relic|Sovereign|Runeblade|Grave-Censer")
	var news := JSON.stringify(lv.session.notice_feed.to_dict(lv.local_slot))
	_ok(said.size() in [2, 3] and Array(said).all(func(q: String) -> bool: return q.length() <= LONGEST) and slot_names.search(bl.fallen_card) == null and not bl.fallen_card.contains("[") and slot_names.search(news) == null and slot_names.search("slain by Traveller 0!") != null,
		"BE4 one card when he falls: he is down, what you hold, where to go now; nobody is called Traveller 0", "%s; in the news: %s" % [str(said), slot_names.search(news).get_string() if slot_names.search(news) != null else "nothing"])
	_ok(bool(hoard.get("boss", false)) and not (hoard.get("item_ids", []) as Array).is_empty() and _toasted("You take", t0), "BE4 the hoard is his, and the HUD says what is in it", " / ".join(PackedStringArray(hoard.get("lines", []))).left(200))
	if not bl.finished:
		_end()
		return

	var tp: Vector3 = bl.use_points().get("trophy", Vector3.INF)
	var there := tp.is_finite() and await _walk(tp, 0.8)
	await p.frames(10)
	words = p.hud_prompt()
	await p.key("E")
	await p.frames(10)
	var sid := DbBarrow.site_id_of()
	_ok(there and words.contains("oath-ring") and String(SiteTrophy.state(lv.session, sid, bl.plan, bl.near).state) == "taken", "BE5 E takes the ring from where he lies", words)

	var saves := OS.get_user_data_dir().path_join("db_barrow_continue")
	DirAccess.make_dir_recursive_absolute(saves)
	lv.quick_save_base = saves.path_join("q.rlmsav")
	var sv: Dictionary = lv.action_quick_save(true)
	var items := p.items()
	var lch: Node = p.j.launcher
	lv.prepare_for_teardown()
	lch.get_parent().remove_child(lch)
	lch.free()
	await process_frame
	var lv2 := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv2.autosave_root = saves
	lv2.prefs_dir = saves
	lv2.enable_autosave = false
	lv2.apply_session_config({"save_path": saves.path_join("q.rlmsav"), "enable_autosave": false})
	root.add_child(lv2)
	for _i in 30:
		await physics_frame
	p.v = lv2
	lv = lv2
	var bl2 := lv2.world.barrow.boss_live()
	_ok(bool(sv.get("ok", false)) and lv2._in_dungeon and bl2 != null and bl2.boss_rec().is_empty() and not bl2.use_points().has("trophy"),
		"BE6 Continue: the hall is without him and his ring is gone from it", str(bl2.use_points().keys()) if bl2 != null else "no fight node")
	_ok(str(p.items()) == str(items) and SiteLootBook.boss_taken(SiteDungeonSave.of(lv2.session), sid), "BE6 Continue: the hero has what he took, once", str(p.items().keys()).left(200))
	lv2.prepare_for_teardown()
	root.remove_child(lv2)
	lv2.free()
	await process_frame
	_end()


## A person sees sixty pictures a second; a busy machine draws ten. The clock of the fight goes by the pictures, so that one
## who answers by what he sees is asked no more of here than there.
var _seen_ms := 0
var _pace_ms := 17.0


func _steady() -> void:
	var now := Time.get_ticks_msec()
	if _seen_ms > 0 and now > _seen_ms:
		var n := maxi(1, Engine.get_process_frames() - _seen_at)
		_pace_ms = lerpf(_pace_ms, float(now - _seen_ms) / n, 0.2)
	_seen_ms = now
	_seen_at = Engine.get_process_frames()
	if not OS.get_cmdline_args().has("--fixed-fps"):
		Engine.time_scale = clampf(16.7 / _pace_ms, 0.08, 1.0)


var _seen_at := 0


## The king fought by keys: one answer of his own (style) to what a guard or a parry holds, the dodge to what they do not.
## Seconds it took.
func _fight(bl: DbBossLive, until := Callable()) -> float:
	var a := lv.player_actor
	var king := bl.boss_rec()
	var t0 := _best().sim_time
	var guard := false
	var answered := -1.0
	var drinks := 0
	while not bl.finished and _best().sim_time - t0 < 200.0:
		_steady()
		if until.is_valid() and bool(until.call()):
			break
		if a.downed_t >= 0.0 or not lv._in_dungeon:
			fell += 1
			break
		if verbose and Engine.get_process_frames() % 90 == 0:
			print("    %.0f s: he %.0f at %.1f m %s hold %.2f reel %.2f %s awake %s cell %s; hero %.0f, wind %.0f, %s, swings %d hits %d, %s" % [_best().sim_time - t0, (king.ai as MonsterAI).hp, _best().cell_to_world(king.cell).distance_to(_me()),
				String((king.ai as MonsterAI).state), float(king.hold_t), float(king.reel_t), String(king.reel_kind), str(king.awake), str(king.cell), a.hp, a.vitals.stamina, str(a.fsm.state), swings, hits, str(how)])
		var row := {}
		for f: Dictionary in _best().get_lock_on_candidates(0):
			if bool(f.valid) and (String(f.id) == bl.boss_id or (bool(f.aggro) and not bool(_best().find(String(f.id)).get("db_held", false)))) and (row.is_empty() or (f.feet as Vector3).distance_to(_me()) < (row.feet as Vector3).distance_to(_me())):
				row = f
		# whoever is winding up, he looks at; else the king, unless one of the others is on him
		var tell := {}
		for f: Dictionary in _best().get_lock_on_candidates(0):
			if bool(f.valid) and bool(f.telegraph_valid) and (f.feet as Vector3).distance_to(_me()) < 4.5:
				var l := float(f.windup_sec) * (1.0 - float(f.windup_frac))
				if l > (0.85 if bool(f.heavy) else (0.75 if style == "guard" else 0.55)):
					continue                       # there is time yet: he goes on with what he does
				if tell.is_empty() or l < float(tell.left):
					tell = f.duplicate()
					tell["left"] = l
		if not tell.is_empty():
			var left := float(tell.left)
			p.look_at(tell.feet as Vector3)
			var dodge := not wall and (bool(tell.heavy) or style in ["dodge", "name"])
			if not dodge and style == "guard" and not guard:
				Input.action_press(&"block")
				guard = true
			elif not dodge and style == "parry" and left < 0.10 and not guard:
				Input.action_press(&"block")
				guard = true
			elif dodge and guard:
				Input.action_release(&"block")
				guard = false
			if dodge and left < 0.22 and _best().sim_time - answered > 0.6:
				Input.action_release(&"move_forward")
				answered = _best().sim_time
				Input.action_press(&"dodge")
				await p.frames(2)
				Input.action_release(&"dodge")
				dodges += 1
				if a.fsm.state != ActionFSM.State.DODGE:
					no_dodge.append("%.1f s: %s, breath %.0f" % [_best().sim_time - t0, ActionFSM.State.keys()[a.fsm.state], a.vitals.stamina])
			await p.frames(1)
			continue
		if guard:
			await p.frames(8)
			Input.action_release(&"block")
			guard = false
			await p.frames(2)
			continue
		if a.hp < a.max_hp * 0.6 and drinks < 6:
			drinks += 1
			for down: bool in [true, false]:
				var ev := InputEventAction.new()
				ev.action = &"use_quick_item"
				ev.pressed = down
				Input.parse_input_event(ev)
				await p.frames(2)
			await p.frames(20)
			continue
		if row.is_empty():
			await p.frames(1)
			continue
		p.look_at(row.feet as Vector3)
		var d := (row.feet as Vector3).distance_to(_me())
		if d > 1.7:
			Input.action_press(&"move_forward")
			await p.frames(1)
		else:
			Input.action_release(&"move_forward")
			var open := String(row.state) in ["recover", "staggered"]
			if open or a.vitals.stamina > 45.0:
				await p.click_left(3)
				swings += 1
				await p.frames(8)
			else:
				await p.frames(1)
	print("    the dodge key pressed %d times, no roll came of %d: %s" % [dodges, no_dodge.size(), no_dodge])
	Engine.time_scale = 1.0
	for x: StringName in [&"move_forward", &"block", &"dodge"]:
		Input.action_release(x)
	return _best().sim_time - t0


## Drawn pieces of the barrow's own that no material was given to (they show as pale blanks).
var _drawn := 0
var _one: MeshInstance3D = null

func _undressed() -> Array:
	var out: Array = []
	_drawn = 0
	var db := lv.world.barrow
	for part: Variant in [db.refuge, db.secret, db.traps]:
		if not part is Node:
			continue
		for mi: MeshInstance3D in (part as Node).find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is ArrayMesh and mi.material_override == null:
				_drawn += 1
				_one = mi
				for i in mi.mesh.get_surface_count():
					if mi.get_active_material(i) == null:
						out.append(str((part as Node).get_path_to(mi)))
						break
	return out


## --style=name: he has read whose hall it is. He fights till the king stands open, and says it to his face.
const LONGEST := 60              # letters of a line that is said while somebody swings at him

func _speak_his_name(bl: DbBossLive, king: Dictionary) -> void:
	var t0 := p.toasts.size()
	var purse := DbBossEnd.purse(lv.session, lv.local_slot)
	var hold: DbNameHold = lv.world.barrow.name_hold
	var seen := {shut = 0, open = 0, runs = 0}
	var was := [false]
	var look := func() -> bool:
		var shown := p.hud_prompt().contains("Speak his name")
		seen.open += int(shown and bl.stands_open())
		seen.shut += int(shown and not bl.stands_open() and was[0] == false)
		was[0] = shown
		return shown and bl.stands_open() and _best().cell_to_world(bl.boss_rec().cell).distance_to(_me()) <= DbNameHold.HEAR_M
	await _fight(bl, look)
	var words := p.hud_prompt()
	var hp0 := (king.ai as MonsterAI).hp
	await p.key("E", 2)
	await p.frames(50)
	_ok(words.contains("Speak his name and lay him to rest (his hoard stays his)") and not bl.finished and (king.ai as MonsterAI).hp >= hp0 - 0.01,
		"BN1 when he stands open the HUD offers it and says what it costs, and a tap of E does nothing", "%s, he has %.0f" % [words, (king.ai as MonsterAI).hp])
	var said := false
	var filled := 0.0
	var ring := false
	var tries := 0
	while not said and tries < 8 and fell == 0:
		tries += 1
		await _fight(bl, look)
		if not p.hud_prompt().contains("Speak his name"):
			break
		if tries == 1:                               # beside the chest of all places, whose words would have the key
			var end: BarrowEnd = lv.world.barrow_end
			var away := (_me() - end.chest_at) * Vector3(1, 0, 1)
			var by := end.chest_at + away.normalized() * 1.3
			lv.player_actor.global_position = Vector3(by.x, _me().y, by.z)
			king.cell = _best().world_to_cell(lv.player_actor.global_position + away.normalized() * 1.4)
			await p.frames(8)
			p.look_at(_best().cell_to_world(king.cell))
			var here_now := p.hud_prompt()
			bl.finished = true
			var else_ := end.use_at(_me())
			bl.finished = false
			_ok(here_now.contains("Speak his name") and else_ == "chest", "BN7 beside the chest the name stands alone while he is up (planted: with no fight it would be the chest)", "%s, else %s" % [here_now, else_])
		var e := InputEventAction.new()
		e.action = &"interact"
		e.pressed = true
		Input.parse_input_event(e)
		var from := _best().sim_time
		while not bl.finished and _best().sim_time - from < 1.0:
			await p.frames(1)
			filled = maxf(filled, hold.held_s)
			ring = ring or hold._ring != null and is_instance_valid(hold._ring) and hold._ring.is_visible_in_tree() and hold._ring.size.x > 12.0 and hold._ring.size.is_equal_approx((hold._ring.get_parent() as Control).size)
			if not hold.held and _best().sim_time - from > 0.1:
				break
		said = bl.finished
		e = InputEventAction.new()
		e.action = &"interact"
		e.pressed = false
		Input.parse_input_event(e)
		await p.frames(3)
	var hp := lv.player_actor.hp
	await p.frames(240)
	_ok(said and ring and filled > DbNameHold.HOLD_S * 0.7, "BN2 E held while he stands open says it, and a ring fills round the key", "try %d, held %.2f s, ring %s, health %.0f, he had %.0f" % [tries, filled, ring, hp, (king.ai as MonsterAI).hp])
	_ok(seen.shut == 0 and seen.open > 0, "BN5 the words never came up while he was on his guard", str(seen))
	var long := bl.lines.filter(func(q: String) -> bool: return q.length() > LONGEST and not q.begins_with("You speak his name"))
	_ok(not bl.lines.is_empty() and long.is_empty(), "BN6 nothing said over the fight is longer than one line of %d letters" % LONGEST, str(long if not long.is_empty() else bl.lines))
	_ok(String((DbBossBook.text().bosses.barrow_king.phases as Array)[1]).length() > LONGEST, "BF6 planted: the words the other barrow kings have would be too long here")
	var state := SiteDungeonSave.of(lv.session).site_state(DbBarrow.site_id_of())
	var told := " / ".join(PackedStringArray(p.toasts.slice(t0).map(func(q: Dictionary) -> String: return String(q.text))))
	_ok(int(state.get("boss_slain", 0)) == 0 and (state.get("boss_end", []) as Array).has("rest"), "BN3 he is laid to rest, and that is what the save knows", String(str(state)).left(400))
	_ok(not bool((lv.get_meta(&"db_loot_last", {}) as Dictionary).get("boss", false)) and DbBossEnd.purse(lv.session, lv.local_slot) == purse, "BN4 what was his stays with him")
	print("    what the screen said: ", told)
