extends "res://tests/qa/pt10/pu_across.gd"
## SP, grader F, 30 December: every page of the game by keys and by pad, at 16:9 and at 21:9; each closed, then he walks; then the journey kept
## (F5, F9, the way out, Continue) with three deeds done at the work stations. Every press is a key or pad event through the root window.
## HARNESS (what no player does): the game stands in a SubViewport, since a headless window has no size; the seed is set to 1; he is set
## down before each station; a card's row is pressed by its button's signal; the title of a second start is the same process.
## CONTROLS: W with the pack open must not move him; a label made too narrow must be found by the text measure.
##   part=title | world      seed=1
const Fit := preload("res://polish/text_fit_audit.gd")
const Reach := preload("res://polish/pad_reach_audit.gd")
const KIT := "heathland_kit"
const PAGES := [["pack", KEY_I, [4]], ["journal", KEY_J, [4, 12]], ["map", KEY_M, [4, 11]], ["character", KEY_K, [4, 13]], ["notices", KEY_L, [4, 0]],
	["companions", KEY_P, [4, 14]], ["council", KEY_O, [4, 104]], ["standing", KEY_U, [4, 105]], ["market", KEY_SEMICOLON, [4, 9]],
	["crafting", KEY_APOSTROPHE, [4, 10]], ["travel", KEY_F7, [4, 7]], ["book", KEY_F11, [4, 2]], ["worldline", KEY_F8, [4, 3]],
	["ledger", KEY_BACKSLASH, [4, 8]], ["help", KEY_F1, [4, 1]], ["pause", KEY_ESCAPE, [6]], ["wait", KEY_N, [10, 7]], ["photo", KEY_MINUS, [10, 6]]]
var sv: SubViewport
var la: RealmLauncher
var bad: Array = []
var good := 0


func gate(id: String, ok: bool, what: String, more: Variant = "") -> void:
	if ok:
		good += 1
	else:
		bad.append(id + " " + what)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, "" if str(more) == "" else "  [%s]" % str(more).left(700)])


func screen(w_: int, h_: int) -> void:
	sv.size = Vector2i(w_, h_)
	await steps(6)


func steps(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame
		if p != null:
			p.observe()


func press(code: Key, hold := 2) -> void:
	for on: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = on
		Input.parse_input_event(e)
		await steps(hold)
	await steps(3)


func pad_ev(b: int, on: bool) -> void:
	if b >= 100:
		var m := InputEventJoypadMotion.new()
		m.axis = (b - 100) as JoyAxis
		m.axis_value = 1.0 if on else 0.0
		Input.parse_input_event(m)
	else:
		var e := InputEventJoypadButton.new()
		e.button_index = b as JoyButton
		e.pressed = on
		e.pressure = 1.0 if on else 0.0
		Input.parse_input_event(e)


## One button, or the first held and the second pressed, as two thumbs do it.
func pad(btns: Array) -> void:
	for b: int in btns:
		pad_ev(b, true)
		await steps(3)
	btns = btns.duplicate()
	btns.reverse()
	for b: int in btns:
		pad_ev(b, false)
		await steps(2)
	await steps(4)


func fo() -> Control:
	return sv.gui_get_focus_owner()


func fname() -> String:
	return "nothing" if fo() == null else "%s '%s'" % [fo().name, String(fo().get(&"text")) if fo().get(&"text") != null else ""]


## Arrow keys (and Tab last) until the control named so has the focus.
func arrow_to(want: String, pads := false) -> bool:
	for k: Array in [[KEY_DOWN, 12, 14], [KEY_RIGHT, 14, 8], [KEY_UP, 11, 14], [KEY_LEFT, 13, 8], [KEY_DOWN, 12, 14], [KEY_RIGHT, 14, 8]]:
		for _i in int(k[2]):
			if fo() != null and String(fo().name) == want:
				return true
			var was := fo()
			if pads:
				await pad([int(k[1])])
			else:
				await press(k[0] as Key)
			if fo() == was:
				break
	return fo() != null and String(fo().name) == want


func words(limit := 700) -> String:
	var out: Array = []
	if p == null:
		_texts(sv, out)
	else:
		p._collect_text(sv, out)
	return " | ".join(out).left(limit)


func _texts(n: Node, out: Array) -> void:
	if out.size() > 400 or (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible):
		return
	if n is Label and (n as Label).text.strip_edges() != "":
		out.append((n as Label).text.strip_edges().replace("\n", " "))
	elif n is RichTextLabel and (n as RichTextLabel).get_parsed_text().strip_edges() != "":
		out.append((n as RichTextLabel).get_parsed_text().strip_edges().replace("\n", " "))
	elif n is Button and (n as Button).text.strip_edges() != "":
		out.append("[" + (n as Button).text.strip_edges() + "]")
	for c: Node in n.get_children():
		_texts(c, out)


## Every topmost Control on the screen, measured: words cut, off the screen, a button on a button.
func measure() -> Array:
	var tops: Array = []
	_tops(sv, tops)
	var found: Array = []
	var r := Rect2(Vector2.ZERO, Vector2(sv.size))
	for c: Control in tops:
		for f: Dictionary in Fit.scan(c, r):
			found.append("%s %s '%s' need %.0f have %.0f" % [f["kind"], String(f["path"]).get_slice("/", String(f["path"]).get_slice_count("/") - 1), String(f["text"]).left(40).replace("\n", " "), float(f["need"]), float(f["have"])])
	return found


func _tops(n: Node, out: Array) -> void:
	if n is Control:
		if (n as Control).is_visible_in_tree():
			out.append(n)
		return
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	for c: Node in n.get_children():
		_tops(c, out)


func on_buttons() -> Array:
	var bs := sv.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree() and b.text.strip_edges() != "" and b.modulate.a > 0.05)
	var out: Array = []
	for i in bs.size():
		for k in range(i + 1, bs.size()):
			var a := bs[i] as Button
			var b := bs[k] as Button
			if a.is_ancestor_of(b) or b.is_ancestor_of(a) or a.get_canvas_layer_node() != b.get_canvas_layer_node():
				continue
			var x := seen_rect(a).intersection(seen_rect(b))
			if x.size.x > 4.0 and x.size.y > 4.0:
				out.append("'%s' on '%s' %s" % [a.text.left(30), b.text.left(30), str(x)])
	return out


func seen_rect(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var n := c.get_parent()
	while n is Control:
		if (n as Control).clip_contents or n is ScrollContainer:
			r = r.intersection((n as Control).get_global_rect())
		n = n.get_parent()
	return r


func open_now() -> String:
	var s := p.panel()
	if p.v.pause_menu != null and p.v.pause_menu.visible and not s.contains("pause"):
		s += ",pause"
	if p.v.hud_orchestrator.is_photo_mode_open() and not s.contains("photo"):
		s += ",photo"
	return s.trim_prefix(",")


func walked(pads := false) -> float:
	var a := p.v.player_actor
	var best := 0.0
	for deg: float in [0.0, 90.0, 180.0, 270.0]:
		p.v.player_ctrl.cam_yaw += deg_to_rad(deg)
		var from := a.global_position
		if pads:
			var m := InputEventJoypadMotion.new()
			m.axis = JOY_AXIS_LEFT_Y
			m.axis_value = -1.0
			Input.parse_input_event(m)
		else:
			p.raw_key(KEY_W, true)
		await steps(35)
		if pads:
			var m2 := InputEventJoypadMotion.new()
			m2.axis = JOY_AXIS_LEFT_Y
			m2.axis_value = 0.0
			Input.parse_input_event(m2)
		else:
			p.raw_key(KEY_W, false)
		await steps(6)
		best = maxf(best, Vector2(a.global_position.x - from.x, a.global_position.z - from.z).length())
		if best > 0.5:
			break
	return best


func _run() -> void:
	var part := "title"
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("part="):
			part = s.trim_prefix("part=")
	var home := OS.get_user_data_dir().path_join("f_pages")
	DirAccess.make_dir_recursive_absolute(home)
	if part == "title":
		var mods := home.path_join("mods")
		copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples/" + KIT).simplify_path(), mods.path_join(KIT))
		OS.set_environment("REALM_MODS_DIR", mods)
		OS.set_environment("REALM_NO_MODS", "")
		DataPacks.reset()
		DataRoot.clear_cache()
	var frame := SubViewportContainer.new()
	frame.process_mode = Node.PROCESS_MODE_ALWAYS
	sv = SubViewport.new()
	sv.size = Vector2i(1600, 900)
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.handle_input_locally = true
	sv.audio_listener_enable_3d = true
	frame.add_child(sv)
	root.add_child(frame)
	la = FD.make_launcher(self, home, "pages")
	RoomsSwitch.new_journeys = RoomsSwitch.NEW_JOURNEYS
	FlagonDoor.one_verb = true
	(preload("res://ui/kit/modal_card.gd") as GDScript).set(&"force", true)
	la.reparent(sv)
	await steps(12)
	if part == "title" and Array(OS.get_cmdline_user_args()).has("only=mods"):
		gate("T-mods", await arrow_to("ModsLinkButton"), "the arrows reach Mods")
		await press(KEY_ENTER)
		await steps(10)
		await mods_by_enter()
	elif part == "title":
		await title_pages()
	else:
		await world_pages()
	print("F_PAGES %s: %d passed, %d failed %s" % [part, good, bad.size(), str(bad)])
	quit(bad.size())


func copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for d: String in DirAccess.get_directories_at(src):
		copy_tree(src.path_join(d), dst.path_join(d))


func title_pages() -> void:
	var menu := la.menu_node
	for shape: Array in [["16:9", 1600, 900], ["21:9", 2100, 900]]:
		await screen(shape[1], shape[2])
		print("--- %s title: %s" % [shape[0], words(500)])
		print("    measured: %s" % str(measure().slice(0, 6)))
		for pads: bool in [false, true]:
			for b: Button in buttons(menu.get("_title_view") as Node).duplicate():
				var nm := String(b.name)
				if nm.contains("Quit") or nm.contains("Exit") or b.text.to_lower().contains("quit") or b.disabled or b.text.to_lower().contains("leave"):
					continue
				var got: bool = await arrow_to(nm, pads)
				var id := "T-%s-%s-%s" % [shape[0], "pad" if pads else "key", b.text.left(20)]
				if not got:
					gate(id, false, "the arrows never reach it", fname())
					continue
				var before := words(3000)
				if pads:
					await pad([0])
				else:
					await press(KEY_ENTER)
				await steps(10)
				var now := words(6000)
				var m := measure()
				var o := on_buttons()
				gate(id, now != before and m.is_empty() and o.is_empty(), "opens; words cut %d, buttons on buttons %d" % [m.size(), o.size()], str(m.slice(0, 5)) + str(o.slice(0, 3)) if not (m.is_empty() and o.is_empty()) else "")
				if not pads and shape[0] == "16:9":
					print("    reads: %s" % now.left(1800))
				if (b.text.containsn("credit")):
					gate(id + "-CREDITS", now.containsn("original") , "the credits' first lines", now.left(500))
				if nm == "ModsLinkButton" and not pads and shape[0] == "16:9":
					await mods_by_enter()
				for _k in 4:
					if menu.get("_title_view") != null and (menu.get("_title_view") as Control).is_visible_in_tree() and words(3000) == before:
						break
					if pads:
						await pad([1])
					else:
						await press(KEY_ESCAPE)
					await steps(6)
				gate(id + "-back", (menu.get("_title_view") as Control).is_visible_in_tree(), "back to the title", fname())
	# the planted fault: one line too narrow
	var l := Label.new()
	l.text = "A line that has no room at all"
	l.clip_text = true
	l.custom_minimum_size = Vector2(20, 20)
	l.size = Vector2(20, 20)
	(menu.get("_title_view") as Control).add_child(l)
	await steps(3)
	var pl := measure().filter(func(x: String) -> bool: return x.contains("no room"))
	gate("CONTROL-cut", not pl.is_empty(), "a line made too narrow is found by the measure", pl)


## The kit's row on the mods page: arrows to "Turn on", Enter; the page and the file on the disk say it is on; Enter again, off.
func mods_by_enter() -> void:
	var file := OS.get_environment("REALM_MODS_DIR").path_join("enabled.json")
	for round_: String in ["Turn on", "Turn off"]:
		var way: Array = []
		var there := false
		for k: Key in [KEY_DOWN, KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_DOWN, KEY_DOWN, KEY_RIGHT, KEY_DOWN, KEY_UP, KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_DOWN]:
			way.append(fname())
			there = fo() is Button and (fo() as Button).text.contains(round_)
			if there:
				break
			await press(k)
		var had := FileAccess.get_file_as_string(file).contains(KIT) if FileAccess.file_exists(file) else false
		if there:
			await press(KEY_ENTER)
			await steps(10)
		var has := FileAccess.get_file_as_string(file).contains(KIT) if FileAccess.file_exists(file) else false
		gate("MODS-enter " + round_, there and (has if round_ == "Turn on" else not has) and has != had, "arrows and Enter: %s -> in the list of mods that are on: %s" % [had, has], str(way) + " " + words(1700).get_slice("Packs |", 1))


func world_pages() -> void:
	var menu := la.menu_node
	var t := Time.get_ticks_msec()
	gate("W0-new", await arrow_to("NewGameButton"), "arrows reach New Journey", fname())
	await press(KEY_ENTER)
	await steps(6)
	var spin := menu.find_child("SeedSpin", true, false) as SpinBox
	spin.value = 1                       # HARNESS
	await steps(4)
	gate("W0-begin", await arrow_to("WizardQuickBeginButton"), "arrows reach Begin Journey", fname())
	if fo() == null or String(fo().name) != "WizardQuickBeginButton":
		(menu.find_child("WizardQuickBeginButton", true, false) as Button).grab_focus()     # HARNESS, told above
	await press(KEY_ENTER)
	while Time.get_ticks_msec() - t < 400000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
		await process_frame
	p = PT.new(self, "f_pages")
	p.v = la.active_world as LivingValley
	if p.v == null:
		gate("W0", false, "New Journey brought no world", words())
		return
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": ""}
	p.t0_tick = p.tick()
	w = p.v.world
	await let_go("at arrival")
	print("[pages] New Journey in %d ms, view %s, on the screen: %s" % [Time.get_ticks_msec() - t, str(p.v.player_ctrl.view), words(900)])
	await p.idle(3.0)
	await press(KEY_ENTER)
	await p.close_all()
	gate("W1", await walked() > 0.5, "he walks after the arrival")
	for shape: Array in [["16:9", 1600, 900], ["21:9", 2100, 900]]:
		await screen(shape[1], shape[2])
		await p.close_all()
		var idle_m := measure()
		print("--- %s, no page open: measured %d %s" % [shape[0], idle_m.size(), str(idle_m.slice(0, 5))])
		for pads: bool in [false, true]:
			for pg: Array in PAGES:
				await one_page(pg, shape[0], pads, idle_m)
	# CONTROL: W with the pack open must not move him
	await press(KEY_I)
	var held := await walked()
	gate("CONTROL-held", held < 0.3, "with the pack open W does not move him: the walk after a page is a real check", "%.2f m" % held)
	await p.close_all()
	await screen(1600, 900)
	await kept()


func one_page(pg: Array, shape: String, pads: bool, idle_m: Array) -> void:
	var id := "P-%s-%s-%s" % [shape, "pad" if pads else "key", pg[0]]
	if pads:
		await pad(pg[2])
	else:
		await press(pg[1] as Key)
	await steps(10)
	var o := open_now()
	if o == "" or o == "talk":
		gate(id, false, "it does not open", "panel '%s', screen %s" % [o, words(300)])
		await p.close_all()
		return
	var m := measure().filter(func(x: String) -> bool: return not idle_m.has(x))
	var ov := on_buttons()
	var f0 := fname()
	if pads:
		for b: int in [12, 12, 14, 11]:
			await pad([b])
	if shape == "16:9" and not pads:
		print("    %s reads: %s" % [pg[0], words(1500)])
	if pg[0] == "book" and shape == "16:9" and not pads:
		await rules_leaf()
	var n := 0
	while open_now() != "" and n < 6:
		n += 1
		if pads:
			await pad([1])
		else:
			await press(KEY_ESCAPE)
	if open_now() == "" and p.v.pause_menu.visible:
		n = 9
	var far := await walked(pads) if open_now() == "" else -1.0
	gate(id, open_now() == "" and n <= 2 and far > 0.5 and m.is_empty() and ov.is_empty(),
		"%s; focus %s -> %s; closed by %d; then walks %.1f m; cut %d; button on button %d" % [o, f0, "", n, far, m.size(), ov.size()], (str(m.slice(0, 5)) + str(ov.slice(0, 3))) if not (m.is_empty() and ov.is_empty()) else "")
	await p.close_all()


## The book's last chapter: the journey's rules (P106).
func rules_leaf() -> void:
	var book: ChronicleBook = p.v.hud._book_ctrl
	for _i in ChronicleBook.CHAPTER_KEYS.size():
		if String(ChronicleBook.CHAPTER_KEYS[book.current_chapter]).contains("rule"):
			break
		await press(KEY_E)
	var out: Array = []
	_texts(p.v.hud._book_modal, out)
	gate("BOOK-rules", String(ChronicleBook.CHAPTER_KEYS[book.current_chapter]).contains("rule") and out.size() > 8, "E steps to the chapter of the journey's rules", " | ".join(out).left(900))


func station(id: String, act: int) -> Dictionary:
	var st := p.v.activity_stations
	var rec: Dictionary = (st.get(&"_by_id") as Dictionary).get(id, {})
	var q: Vector3 = rec.get("world_pos", Vector3.INF)
	var out := {}
	for off: Vector3 in [Vector3(1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(-1.6, 0, 0), Vector3(0, 0, -1.6)]:
		await down(Vector3(q.x + off.x, w.ground_y_at(q.x + off.x, q.z + off.z) + 0.1, q.z + off.z))
		p.look_at(q)
		await p.idle(0.8)
		out["prompt"] = p.hud_prompt()
		await press(KEY_E)
		await steps(8)
		if st.is_modal_open() or p.card_ids().size() > 0:
			break
		await p.close_all()
	out["ids"] = str(p.card_ids())
	out["card"] = p.card_text()
	if act > 0 and p.card_ids().size() >= act:
		await p.press_card(p.card_ids()[act - 1])
		await steps(20)
	var tx: Array = []
	p._collect_text(p.v.hud_orchestrator.interaction_card, tx)
	out["after"] = " | ".join(tx).left(900)
	await p.close_all()
	return out


func kept() -> void:
	await press(KEY_V)                                   # his view is his own choice: does it stay?
	var before := {}
	for s: Array in [["sparring_ring", 3], ["royal_stables", 1], ["hunters_trailhead", 1], ["guild_strongbox", 1]]:
		var r := await station(s[0], s[1])
		print("[kept] %s: %s" % [s[0], JSON.stringify(r).left(1100)])
	for s2: String in ["sparring_ring", "royal_stables", "hunters_trailhead", "guild_strongbox"]:
		before[s2] = await station(s2, 0)
	var dg := p.v.activity_stations.state_digest()
	var a := facts()
	print("[kept] F5: %s" % (await p.save_key()))
	await station("sparring_ring", 3)                    # one more deed, which F9 must take back
	gate("KEPT-control", p.v.activity_stations.state_digest() != dg, "one more deed changes the station's state, so the comparison can fail")
	print("[kept] F9: %s" % (await load_key_()))
	await let_go("after F9")
	gate("KEPT-F9", p.v.activity_stations.state_digest() == dg, "F9 brings the stations back as saved")
	print("[kept] F9 CHANGED:\n   %s" % "\n   ".join(long_differ(a, facts())))
	await out_and_back("after the stations", facts())
	w = p.v.world
	await let_go("after Continue")
	gate("KEPT-continue", p.v.activity_stations.state_digest() == dg, "after the way out and Continue the stations are as saved")
	var same := 0
	for s3: String in before:
		var n := await station(s3, 0)
		if str(n.after) == str((before[s3] as Dictionary).after):
			same += 1
		else:
			print("[kept] %s reads otherwise:\n   was %s\n   is  %s" % [s3, (before[s3] as Dictionary).after, n.after])
	gate("KEPT-cards", same == before.size(), "the four stations' cards read as before the way out", same)
	print("[kept] CHANGED at the end (he stands elsewhere now):\n   %s" % "\n   ".join(long_differ(a, facts())))
	gate("W9", await walked() > 0.5, "he walks after Continue")
	print("[pages] errors %d %s" % [p.trap.count, str(p.trap.lines).left(1500)])
