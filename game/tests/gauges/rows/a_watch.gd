extends SceneTree
## SP rows A (G018 G019 G020 G021 P87 P91 P92 P94 V14): the title, New Journey, its history watched with the mouse, one speed after
## the other; stopped; "Begin Here"; another village than the first chosen; the pages where one makes a hero looked at; the journey
## begun; the loading card read while it stands; and whether the valley's day and place are the chosen ones.
## CONTROL: with the clock stopped nothing may move for three seconds (CT1), and a headline of my own making must not be found in
## the log (CT2). HARNESS: LineEdit, SpinBox and lists are set by their own signals; every button by a mouse press (a_menu_lib.gd).
const M := preload("res://tests/gauges/rows/a_menu_lib.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
var m: M
var bad := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func row(id: String, ok: bool, what: String) -> void:
	if not ok:
		bad += 1
	print("[watch] %s %s %s" % ["PASS" if ok else "FAIL", id, what])


func snap(h: Dictionary, wm: M6WatchMode) -> Dictionary:
	var c: Dictionary = h["draw_cache"]
	var pa := {}
	for p: Dictionary in c["parties"]:
		pa[int(p["id"]) if p.has("id") else pa.size()] = Vector2(p["x"], p["z"])
	var own := {}
	for s: Dictionary in c["settlements"]:
		own[int(s["id"])] = [int(s["owner"]), int(s["population"])]
	var tex := (h["map_rect"] as TextureRect).texture as ImageTexture
	return {"tick": int(wm.ch.get_tick()), "head": (h["year_label"] as Label).text, "map": hash(tex.get_image().get_data()) if tex != null else 0, "img": tex.get_image() if tex != null else null, "parties": pa, "own": own}


func moved(a: Dictionary, b: Dictionary) -> String:
	var n := 0
	for k: int in a.parties:
		if b.parties.has(k) and (a.parties[k] as Vector2).distance_to(b.parties[k]) > 1.0:
			n += 1
	var o := 0
	for k: int in a.own:
		if b.own.has(k) and a.own[k][0] != b.own[k][0]:
			o += 1
	var px := 0
	if a.img != null and b.img != null and a.map != b.map:
		var ia: Image = a.img
		var ib: Image = b.img
		for y in range(0, ia.get_height(), 2):
			for x in range(0, ia.get_width(), 2):
				if ia.get_pixel(x, y) != ib.get_pixel(x, y):
					px += 1
	return "%d days; '%s' to '%s'; %d of %d parties moved; %d towns changed hands; %d of %d map points changed" % [(b.tick - a.tick) / 1440, a.head, b.head, n, a.parties.size(), o, px, (a.img as Image).get_width() * (a.img as Image).get_height() / 4 if a.img != null else 0]


func _run() -> void:
	var preset := "shattered_provinces"
	var sd := 3
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("preset="):
			preset = s.trim_prefix("preset=")
		elif s.begins_with("seed="):
			sd = int(s.trim_prefix("seed="))
	m = M.new(self)
	var tmp := OS.get_user_data_dir().path_join("a_watch")
	DirAccess.make_dir_recursive_absolute(tmp)
	FD.rooms = RoomsSwitch.NEW_JOURNEYS
	m.la = FD.make_launcher(self, tmp, "watch")
	FlagonDoor.one_verb = true
	await m.frames(30)
	m.menu = m.la.menu_node
	print("[watch] title: %s" % m.texts(m.menu, 500))
	await m.click(m.find("NewGameButton"), "New Journey")
	await m.frames(10)
	await m.click(m.menu._preset_cards_buttons[preset], "the world's card")
	await m.frames(6)
	(m.find("SeedSpin") as SpinBox).value = sd
	await m.frames(6)
	print("[watch] the realm cards: %s" % m.texts(m.find("RealmCards"), 1500))
	var pics := {}
	for pid: String in m.menu._preset_cards_buttons:
		var pc := m.find("RealmCard_" + pid)
		if pc != null:
			pics[pid] = hash(((pc.find_child("Picture", true, false) as TextureRect).texture).get_image().get_data())
	print("[watch] P87 pictures on the cards %s" % str(pics))
	await m.click(m.find("AdvancedWorldRulesButton"), "Advanced")
	await m.frames(6)
	var hb := m.by_text("History")
	await m.click(hb, "the History tab")
	var t0 := Time.get_ticks_msec()
	while m.menu.watch_ui_handle.is_empty() and Time.get_ticks_msec() - t0 < 60000:
		await process_frame
	var h: Dictionary = m.menu.watch_ui_handle
	if h.is_empty():
		row("W0", false, "no history page: %s" % m.texts(m.menu, 800))
		quit(1)
		return
	var wm: M6WatchMode = m.menu.watch_mode
	print("[watch] the page: %s" % m.texts(h["root"], 2500))
	var a := snap(h, wm)
	await m.sec(3.0)
	var b := snap(h, wm)
	row("CT1", a.tick == b.tick and a.map == b.map, "stopped, nothing moves: " + moved(a, b))
	var begun := int(wm.ch.get_tick())
	await m.click(h["pause_btn"], "Let time pass")
	for _k in 5:
		a = snap(h, wm)
		var lab := (h["speed_btn"] as Button).text
		var t := Time.get_ticks_msec()
		await m.sec(6.0)
		b = snap(h, wm)
		row("G019", b.tick > a.tick, "'%s': %.1f days a second. %s" % [lab, (b.tick - a.tick) / 1440.0 / ((Time.get_ticks_msec() - t) / 1000.0), moved(a, b)])
		await m.click(h["speed_btn"], "speed")
	await m.sec(1.0)
	await m.click(h["pause_btn"], "stop")
	var cards: Array = wm.collect_event_cards(0.45, true, 4)
	for c: Dictionary in cards:
		print("[watch] G020 card: %s | %s | at %s (%s, tier %d) | why %s" % [c.date, c.headline, c.place_name, c.biome, c.tier, str(c.why_prose).left(300)])
	print("[watch] the cards as read: %s" % m.texts(h["cards_vb"], 1500))
	var a2 := snap(h, wm)
	await m.click((h["step_btns"] as Dictionary)[10], "ten years")
	var b2 := snap(h, wm)
	row("G018", b2.tick - a2.tick > 3000 * 1440, "ten years by one press: " + moved(a2, b2))
	var stopped := int(wm.ch.get_tick())
	print("[watch] watched %d days in all, date %s" % [(stopped - begun) / 1440, ChronicleFormat.format_calendar_tick(stopped)])
	await m.click(h["jump_btn"], "Begin Here")
	await m.frames(12)
	print("[watch] where he begins: %s" % m.texts(m.menu, 3500))
	var tw := Time.get_ticks_msec()
	while m.find("SettlementList") == null and Time.get_ticks_msec() - tw < 90000:       # the country is planned by a worker; the page says so by itself
		await process_frame
	print("[watch] the other places stood on the page after %d ms" % (Time.get_ticks_msec() - tw))
	var pages: Array = []
	for _k in 4:                                                   # V15: the pages of the town's people by the mouse
		var tx := m.texts(m.menu, 9000)
		pages.append(tx.substr(tx.find("grown people live here"), 110))
		await m.click(m.by_text("Next page"), "Next page")
		await m.frames(8)
	row("V15", pages[0] != pages[1] and pages[1] != pages[2] and pages[2] != pages[3], "four pages of the town's people by the mouse: %s" % str(pages))
	var lst := m.find("SettlementList")
	var pick := ""
	if lst != null:
		var ps := lst.get_children()
		print("[watch] G021 places offered: %s" % str(ps.map(func(x: Node) -> String: return m.texts(x, 80))))
		pick = String(ps[ps.size() - 1].name).trim_prefix("Place_")
		await m.click(ps[ps.size() - 1].find_child("Choose", true, false), "the last place")
		await m.frames(12)
		print("[watch] its page: %s" % m.texts(m.menu, 2500))
	row("G021", pick != "" and m.menu.start_place() == pick, "chosen place %s, the menu holds %s" % [pick, m.menu.start_place()])
	await m.click(m.find("WizardNextButton"), "next")
	await m.frames(20)
	print("[watch] screen %s: %s" % [m.menu.current_screen, m.texts(m.menu, 2500)])
	if m.menu.current_screen == "creator":
		var cb: Array = m.menu.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.is_visible_in_tree()).map(func(x: Button) -> String: return "%s='%s'" % [x.name, x.text.left(40)])
		print("[watch] P94 the hero's page has: %s" % str(cb).left(2500))
	# to the end of the hero's pages, whatever the last button is called
	var heads := {}
	process_frame.connect(_heads.bind(heads))
	for _k in 12:
		if m.la.active_world is LivingValley or m.menu.current_screen != "creator":
			break
		var nx: Button = null
		for w: String in ["Begin the Journey", "Begin Journey", "Begin", "Next", "Quick start"]:
			if nx == null:
				for x: Node in m.menu.find_children("*", "Button", true, false):
					if nx == null and (x as Button).is_visible_in_tree() and not (x as Button).disabled and (x as Button).text.containsn(w):
						nx = x
		if nx == null:
			break
		var tx := nx.text
		_heads(heads)
		await m.click(nx, tx)
		print("[watch] pressed '%s'" % tx)
		await _wait_heads(heads, 1.0)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 300000:
		await process_frame
		_heads(heads)
		if m.la.active_world is LivingValley and (m.la.active_world as LivingValley)._ready_done and not m.la.is_veiled() and not m.la.loading_veil().visible:
			break
	var v := m.la.active_world as LivingValley
	if v == null:
		row("W9", false, "no valley: %s" % m.texts(root, 900))
		print("[watch] missed %s" % str(m.missed))
		quit(1)
		return
	process_frame.disconnect(_heads.bind(heads))
	print("[watch] P91 the loading card said in %d s: %s" % [(Time.get_ticks_msec() - t0) / 1000, str(heads.keys())])
	var told: PackedStringArray = (load("res://scenes/menu/history_headlines.gd") as GDScript).call(&"lines", v.session.chronicle if "chronicle" in v.session else wm.ch)
	var n := 0
	for x: String in heads:
		if told.has(x):
			n += 1
	row("P91", heads.size() >= 1 and n == heads.size(), "%d of %d headlines read stand in this world's log" % [n, heads.size()])
	row("CT2", not told.has("Year 3. The moon falls on Belorgard."), "a headline of my own is not in the log")
	var now := int(v.session._current_chronicle_tick())
	row("P92", absi(now - stopped) < 2 * 1440, "stopped on %s, begins on %s" % [ChronicleFormat.format_calendar_tick(stopped), ChronicleFormat.format_calendar_tick(now)])
	await m.sec(4.0)
	var hero := v.player_actor.global_position
	var near := ""
	for hp: Dictionary in v.world.hamlet_places:
		near += " %d at %s, %.0f m;" % [hp["idx"], str((hp["pos"] as Vector2).round()), (hp["pos"] as Vector2).distance_to(Vector2(hero.x, hero.z))]
	print("[watch] he stands at %s, in hamlet %d; the country's places:%s" % [str(hero.round()), v.world.hamlet_containing(hero), near])
	var least := INF
	for hp2: Dictionary in v.world.hamlet_places:
		if "hamlet_%d" % int(hp2["idx"]) == pick:
			least = (hp2["pos"] as Vector2).distance_to(Vector2(hero.x, hero.z))
	row("G021b", pick != "" and pick != "hub" and least < 160.0, "he arrives %.0f m from the middle of the place he chose, %s" % [least, pick])
	print("[watch] he reads: %s" % m.texts(root, 2500))
	print("[watch] mouse presses %d, not answered to the mouse %s" % [m.clicks, str(m.missed)])
	print("[watch] %d FAIL" % bad)
	quit(bad)


func _heads(d: Dictionary) -> void:
	var lv := m.la.loading_veil()
	if lv != null and lv.visible and lv.has_method(&"headline_now"):
		var s := String(lv.call(&"headline_now"))
		if s != "" and not d.has(s):
			d[s] = Time.get_ticks_msec()


func _wait_heads(d: Dictionary, s: float) -> void:
	var e := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < e:
		await process_frame
		_heads(d)
