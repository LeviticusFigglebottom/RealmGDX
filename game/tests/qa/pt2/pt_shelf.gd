extends SceneTree
## QA playtest 2: the shelf of journeys, one part a run, all with the same XDG_DATA_HOME (a real quit between them):
##   part=new [iron] [seed=N]   New Journey by clicks (the seed as offered unless told; iron: "Ironman saves" ticked under
##                              the world's rules), a mark of his own (coin from the harness), F5, Esc, Save and leave
##   part=cont                  Continue; who he is; F5
##   part=load pick=N           the Load page read; card N pressed, Load; who he is; F5
##   part=die pick=N            as load, then he stands among the outlaws of the crag until he is beaten; what then
##   part=inn                   Continue; into the Sunken Flagon by keys, out again; who he is; F5; to the title; Continue
##   part=title                 the title read: Continue lit or not, the line under it, after pressing it too
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
var p: PT
var la: RealmLauncher
var args: PackedStringArray


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	args = OS.get_cmdline_user_args()
	_run.call_deferred()


func arg(k: String, d := "") -> String:
	for s: String in args:
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


func raw(n: int) -> void:
	for _i in n:
		await process_frame


func words(n: Node) -> String:
	var out: Array = []
	for c: Node in n.find_children("*", "Control", true, false):
		if (c as Control).is_visible_in_tree() and (c is Label or c is Button) and String(c.get("text")).strip_edges() != "":
			out.append(String(c.get("text")).strip_edges().replace("\n", " "))
	return " | ".join(PackedStringArray(out))


func files() -> void:
	var root_d := OS.get_user_data_dir().path_join("shelf")
	var todo: Array = [root_d]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for s: String in DirAccess.get_directories_at(d):
			todo.append(d.path_join(s))
		for f: String in DirAccess.get_files_at(d):
			if f.contains("rlm"):
				print("[shelf] file %s %s" % [d.path_join(f).trim_prefix(root_d), FileAccess.get_md5(d.path_join(f)).left(8)])


func who(label: String) -> void:
	var gs: Object = p.v.session.game_session
	print("[shelf] %s: grain %s, world '%s', ironman %s, step '%s', %s, said %s" % [label, str((p.items() as Dictionary).get("goods:grain", 0)), str(gs.world_id), str(gs.ironman), str(ValleyOrientation.of(p.v).current_step_id()), JSON.stringify(p.body_state()),
		str(p.toasts.slice(-3).map(func(x: Dictionary) -> String: return String(x.text)))])


func arrived() -> bool:
	for _i in 4000:
		await process_frame
		if la.active_world is LivingValley and bool((la.active_world as LivingValley).get(&"_ready_done")):
			break
	p.v = la.active_world as LivingValley
	if p.v == null:
		print("[shelf] NO VALLEY: scene '%s', the screen says: %s" % [la.active_scene_id, words(root).left(900)])
		return false
	p.j = {"ok": true, "launcher": la, "v": p.v}
	await p.idle(2.0)
	return true


func leave() -> void:
	await p.close_all()
	await p.key("ESC")
	await p.idle(0.5)
	print("[shelf] pause: %s" % words(p.v.pause_menu).left(400))
	(p.v.pause_menu.find_child("MainMenuButton", true, false) as Button).pressed.emit()
	await raw(20)
	if is_instance_valid(p.v) and la.active_world == p.v:
		print("[shelf] asked: %s" % words(p.v.pause_menu).left(300))
		for b: Node in p.v.pause_menu.find_children("*", "Button", true, false):
			if (b as Button).is_visible_in_tree() and (b as Button).text.containsn("save and leave"):
				(b as Button).pressed.emit()
				break
		await raw(240)
	print("[shelf] at the title %s: %s" % [str(la.active_world == null or not (la.active_world is LivingValley)), words(la.menu_node).left(400) if la.menu_node != null else "no menu"])


func f5() -> void:
	print("[shelf] F5: %s" % await p.save_key())
	await p.idle(2.0)


func _run() -> void:
	var part := arg("part", "title")
	p = PT.new(self, "shelf")
	var tmp := OS.get_user_data_dir().path_join("shelf")
	DirAccess.make_dir_recursive_absolute(tmp)
	la = FD.make_launcher(self, tmp, "s")
	await raw(20)
	var menu := la.menu_node
	var cont := menu.find_child("ContinueButton", true, false) as Button
	print("[shelf] === %s === title: Continue %s | %s" % [" ".join(args), "missing" if cont == null else ("greyed" if cont.disabled else "lit"), words(menu).left(500)])
	match part:
		"new":
			(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
			await raw(8)
			var spin := menu.find_child("SeedSpin", true, false) as SpinBox
			print("[shelf] seed offered %d" % int(spin.value))
			if arg("seed") != "":
				spin.value = int(arg("seed"))
				await raw(3)
			if args.has("iron"):
				(menu.find_child("AdvancedWorldRulesButton", true, false) as Button).pressed.emit()
				await raw(10)
				var row := root.find_child("KnobRow_combat_permadeath", true, false)
				var cb := row.find_children("*", "CheckBox", true, false)[0] as CheckBox if row != null else null
				print("[shelf] the row 'Ironman saves': %s, seen %s: %s" % [str(cb != null), str(cb != null and cb.is_visible_in_tree()), words(row) if row != null else ""])
				if cb != null:
					cb.button_pressed = true
				await raw(5)
			(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
			if not await arrived():
				quit(0)
				return
			var mark := int(arg("mark", "0"))
			if mark > 0:
				p.v.session.surfaces.credit_goods(0, &"grain", mark)      # HARNESS: a sack of his own to know him by
			await p.walk_keys(p.v.player_actor.global_position + Vector3(6, 0, 0), 1.0, 5.0)
			who("began")
			await f5()
			files()
			await leave()
		"cont", "title", "inn":
			if cont == null or cont.disabled:
				print("[shelf] nothing to continue")
				files()
				quit(0)
				return
			cont.pressed.emit()
			if not await arrived():
				await raw(120)
				print("[shelf] the title then: %s" % (words(la.menu_node).left(700) if la.menu_node != null else "no menu"))
				files()
				quit(0)
				return
			who("continued")
			if part == "inn":
				await inn()
			await f5()
			files()
			await leave()
			if part == "inn":
				cont = la.menu_node.find_child("ContinueButton", true, false) as Button
				cont.pressed.emit()
				if await arrived():
					who("continued after the inn")
		"load", "die":
			for b: Node in menu.find_children("*", "Button", true, false):
				if (b as Button).is_visible_in_tree() and (b as Button).text.containsn("load"):
					(b as Button).pressed.emit()
					break
			await raw(90)
			print("[shelf] the Load page: %s" % words(menu).left(1600))
			var cards: Array = (menu.find_child("SaveCards", true, false) as Node).get_children().filter(func(c: Node) -> bool: return c is PanelContainer)
			var n := int(arg("pick", "0"))
			if n >= cards.size():
				print("[shelf] only %d cards" % cards.size())
				files()
				quit(0)
				return
			print("[shelf] picks card %d: %s" % [n, words(cards[n])])
			var cbn: Array = (cards[n] as Node).find_children("*", "Button", true, false)
			if not cbn.is_empty():
				(cbn[0] as Button).pressed.emit()
			await raw(20)
			(menu.find_child("LoadSelectedButton", true, false) as Button).pressed.emit()
			if not await arrived():
				quit(0)
				return
			who("loaded")
			if part == "die":
				await die()
			else:
				await f5()
			files()
	print("[shelf] errors %d %s" % [p.trap.count, str(p.trap.lines).left(400)])
	quit(0)


func inn() -> void:
	var e := FlagonDoor.of(p.v).entry()
	var dr: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await p.go(dr + od * 6.0, 0.8, false)
	await p.walk_keys(dr - od * 1.0, 0.2, 9.0)
	var t := Time.get_ticks_msec()
	while la.active_scene_id != "inn" and Time.get_ticks_msec() - t < 40000:
		await process_frame
	print("[shelf] by keys to the door: scene '%s'" % la.active_scene_id)
	await raw(400)
	files()
	if la.active_scene_id == "inn":
		la.leave_interior_veiled({})                       # HARNESS: out by the door
	await arrived()
	who("out of the inn")


func die() -> void:
	var how := arg("how", "crag")
	if how == "crag":
		var crag: Vector3 = p.v.world.watchtower_pos
		await p.teleport(Vector3(crag.x, 0, crag.z))             # HARNESS: set down there
	elif how == "fall":
		p.v.player_actor.global_position.y += 60.0             # HARNESS: let go sixty metres up
		p.v.player_actor.velocity = Vector3.ZERO
	else:
		await p.go(p.v.world.world_pos(Vector3(p.v.world.anchors.get("barrow_mouth", p.v.world.anchors.dungeon_portal))), 2.0)
		await p.key("E")
		await p.idle(2.0)
		var hero: Vector3 = p.v.world.dungeon_hero_world()
		print("[shelf] below %s" % str(p.v._in_dungeon))
		var b: DungeonBestiary = p.v.world.dungeon_bestiary
		for _k in 80:                                           # along the level's own way, no blow struck, till they have him
			if p.v.player_actor.is_down() or p.v.player_actor.hp <= 0.0:
				break
			var w := b.paths.way(b.world_to_cell(p.v.player_actor.global_position), b.world_to_cell(hero))
			if w.size() < 4:
				break
			await p.walk_keys(b.cell_to_world(Vector3(w[mini(7, w.size() - 1)])), 0.8, 2.0)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 200000 and is_instance_valid(p.v) and not p.v.player_actor.is_down() and p.v.player_actor.hp > 0.0:
		await p.idle(0.2)
	who("beaten after %.0f s" % ((Time.get_ticks_msec() - t) / 1000.0))
	files()
	for k in int(arg("wait", "5")):
		await create_timer(5.0).timeout
		if not is_instance_valid(p.v) or la.active_world != p.v:
			print("[shelf] %d s later: no valley, scene '%s': %s" % [(k + 1) * 5, la.active_scene_id, words(root).left(500)])
			break
		print("[shelf] %d s later: hp %.0f down %s, panel '%s' %s %s" % [(k + 1) * 5, p.v.player_actor.hp, str(p.v.player_actor.is_down()), p.panel(), p.card_text().left(500), str(p.card_ids())])
		await p.close_all()
	if is_instance_valid(p.v):
		who("after his defeat")
