extends SceneTree
## QA row 14: a data pack as a player installs it. Three runs over one user folder (three starts of the game):
##   phase=title [pack=<id>] [keys=1]   the title's Mods page, read; the pack turned on (by mouse signals, or by arrows and Enter)
##   phase=play                         New Journey by clicks; which of the pack's six things does he meet?
##   phase=boot                         the title and New Journey only: does the game still start?
## The pack's folder is put into user://mods by the shell before the first start, as docs/MODDING.md says.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const WORDS := ["heath", "peat", "ember", "hearth charm", "smoulder"]
var p: PT
var phase := "title"
var pack := "heathland_kit"
var by_keys := false
var way := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func arg(k: String, d := "") -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


func fr(n: int) -> void:
	for _i in n:
		await process_frame


func texts(n: Node, out: Array) -> void:
	if (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible) or (n is Node3D and not (n as Node3D).visible):
		return
	var t := ""
	if n is Label or n is Label3D:
		t = String(n.get("text"))
	elif n is Button:
		t = "[%s%s]" % [String(n.get("text")), " (shut)" if (n as Button).disabled else ""]
	elif n is RichTextLabel:
		t = (n as RichTextLabel).get_parsed_text()
	t = t.strip_edges().replace("\n", " ")
	if t.length() > 2:
		out.append(t)
	for c: Node in n.get_children():
		texts(c, out)


func read(n: Node) -> String:
	var out: Array = []
	texts(n, out)
	return " | ".join(out)


## Which lines on the screen name something of the pack's.
func hits() -> Array:
	var out: Array = []
	var all: Array = []
	texts(root, all)
	for t: String in all:
		if WORDS.any(func(w: String) -> bool: return t.containsn(w)):
			out.append(t.left(260))
	return out


func tap(k: Key) -> void:
	for d: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = d
		Input.parse_input_event(e)
		await fr(2)


func click(owner: Node, words: Array) -> String:
	for b: Button in owner.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and words.any(func(w: String) -> bool: return b.text.containsn(w)):
			var t := b.text
			b.pressed.emit()
			await fr(4)
			return t
	return ""


func launcher_up() -> RealmLauncher:
	var tmp := OS.get_user_data_dir().path_join("qa_mods")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, "mods")
	await fr(6)
	return la


func _run() -> void:
	phase = arg("phase", "title")
	pack = arg("pack", pack)
	by_keys = arg("keys") == "1"
	way = arg("way")
	p = PT.new(self, "mods")
	print("[m] === %s; user mods %s; layers %s; report errors %s" % [phase, str(DirAccess.get_directories_at("user://mods")), str(DataPacks.layers().map(func(l: Dictionary) -> String: return String(l.get("id", "")))), str(DataPacks.report().get("errors", "?"))])
	var la := await launcher_up()
	var menu := la.menu_node
	print("[m] title: %s" % read(menu).left(700))
	if phase == "title":
		await mods_page(menu)
	elif phase == "play" or phase == "boot":
		await play(la, menu)
	print("[m] errors %d %s" % [p.trap.count, str(p.trap.lines).left(2500)])
	quit(0)


func mods_page(menu: Node) -> void:
	var link := menu.find_child("ModsLinkButton", true, false) as Button
	link.pressed.emit()
	await fr(8)
	var mm: Node = menu.get("mod_manager")
	print("[m] Mods page: %s" % read(mm).left(3500))
	if by_keys:
		var trail: Array = []
		for i in 24:
			var f := root.gui_get_focus_owner()
			trail.append("%s '%s'" % [f.name, String(f.get("text")) if f is Button else ""] if f != null else "nothing")
			if f is Button and (f as Button).text.containsn("turn on") and (pack == "" or true):
				await tap(KEY_ENTER)
				break
			await tap(KEY_DOWN if i % 3 != 2 else KEY_RIGHT)
		print("[m] by arrows, the focus went: %s" % str(trail))
		print("[m] after Enter: %s" % read(mm).left(1800))
	else:
		print("[m] click: '%s'" % await click(mm, ["turn on"]))
		print("[m] after it: %s" % read(mm).left(2500))
		print("[m] click: '%s'" % await click(mm, ["keep"]))
		print("[m] after it: %s" % read(mm).left(2500))
	print("[m] enabled.json: %s" % FileAccess.get_file_as_string("user://mods/enabled.json").replace("\n", " "))


func play(la: RealmLauncher, menu: Node) -> void:
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await fr(4)
	print("[m] New Journey, words of the pack on its first page: %s" % str(hits()))
	(menu.find_child("SeedSpin", true, false) as SpinBox).value = 11
	if way != "":
		(menu.find_child("Experience_" + way, true, false) as Button).pressed.emit()
		await fr(4)
	if phase == "play" and arg("rules") != "":
		# the world's rules page (Advanced), read for the biome
		var adv := menu.find_child("AdvancedWorldRulesButton", true, false) as Button
		if adv != null and adv.is_visible_in_tree():
			adv.pressed.emit()
			await fr(6)
			for ob: OptionButton in root.find_children("*", "OptionButton", true, false):
				for i in ob.item_count:
					if ob.is_visible_in_tree() and ob.get_item_text(i).containsn("biome"):
						ob.select(i)
						ob.item_selected.emit(i)
						await fr(8)
						print("[m] Advanced, subject '%s': pack's words %s; the page %s" % [ob.get_item_text(i), str(hits()), read(menu.find_child("AdvancedWorldRulesPanel", true, false)).left(1800)])
						break
			var done := ""
			for b2: Button in root.find_children("*", "Button", true, false):
				if b2.is_visible_in_tree() and b2.text == "Done":
					done = b2.text
					b2.pressed.emit()
					break
			await fr(6)
			print("[m] Advanced shut by '%s'" % done)
		var nx := menu.find_child("WizardNextButton", true, false) as Button
		if nx != null and nx.is_visible_in_tree() and not nx.disabled:
			nx.pressed.emit()
			await fr(60)
			print("[m] the next page (who you are, where): words %s; %s" % [str(hits()), read(menu).left(1500)])
			(menu.find_child("WizardBackButton", true, false) as Button).pressed.emit()
			await fr(10)
	var qb := menu.find_child("WizardQuickBeginButton", true, false) as Button
	print("[m] begin button there: %s" % str(qb != null and qb.is_visible_in_tree()))
	qb.pressed.emit()
	await fr(40)
	p.v = la.active_world as LivingValley
	print("[m] in the valley: %s" % str(p.v != null and p.v.session != null))
	if p.v == null or phase == "boot":
		return
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": ""}
	p.t0_tick = p.tick()
	await p.frames(90)
	p._prev = p.state()
	await p.idle(2.0)
	print("[m] arrival %s purse %d goal '%s' words %s" % [p.clock_str(), p.purse(), p.goal(), str(hits())])
	# the board, by walking and E
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.4)
	print("[m] at the board HUD '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(1.0)
	print("[m] the board: %s" % read(p.v.hud_orchestrator).left(3000))
	print("[m] words of the pack on it: %s" % str(hits()))
	var got := ""
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.containsn("peat") or b.text.containsn("hearth")):
			got = b.text
			b.pressed.emit()
			await fr(10)
			break
	print("[m] clicked the notice '%s': %s" % [got, str(hits())])
	print("[m] then clicked '%s'" % await click(root, ["accept", "take it", "take the", "take this"]))
	await p.idle(1.0)
	print("[m] %s" % str(hits()))
	await p.close_all()
	print("[m] journal has: %s" % str(p.quests()))
	# buy two timber at a stall
	await buy_timber()
	await p.go(ValleyDeeds.NOTICE_BOARD_POS, 1.4)
	await p.key("E")
	await p.idle(1.0)
	for b: Button in root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.containsn("peat") or b.text.containsn("hearth")):
			b.pressed.emit()
			await fr(10)
			break
	print("[m] back at the board: %s" % str(hits()))
	var c0 := p.purse()
	print("[m] hand in: '%s'; purse %d -> %d; %s" % [await click(root, ["hand in", "hand over", "turn in", "give", "deliver"]), c0, p.purse(), str(hits())])
	await p.idle(2.0)
	await p.close_all()
	print("[m] toasts %s" % str(p.toasts.slice(-8)))
	print("[m] items %s" % JSON.stringify(p.items()))
	await p.key("I")
	await p.idle(1.0)
	print("[m] the pack page's words: %s; it shows: %s" % [str(hits()), read(p.v.hud_orchestrator).left(2200)])
	await p.close_all()
	# the spell key's cycle
	var n0 := p.toasts.size()
	for i in 9:
		await p.key("TAB")
		await p.idle(0.8)
		if not hits().is_empty():
			print("[m] Tab press %d: %s" % [i + 1, str(hits())])
			break
	print("[m] Tab said: %s" % str(p.toasts.slice(n0).map(func(x: Dictionary) -> String: return String(x.text))))
	n0 = p.toasts.size()
	await p.key("G")
	await p.idle(2.0)
	print("[m] the cast (G): %s" % str(p.toasts.slice(n0)))
	print("[m] F5 %s F9 %s" % [await p.save_key(), await p.load_key()])
	print("[m] after F9: journal %s items %s" % [str(p.quests()), JSON.stringify(p.items())])
	for k: String in ["M", "L", "K", "O", "F11"]:
		await p.key(k)
		await p.idle(0.8)
		print("[m] page %s [%s]: words of the pack %s" % [k, p.panel(), str(hits())])
		await p.close_all()


## Two timber, as the errand asks: every manned stall, that afternoon; then the next morning (HARNESS: the night) and on through
## the day, standing about. Prints who stands where and what each sells.
func buy_timber() -> void:
	var n := 0
	for round_n in 7:
		for i in 5:
			var fr_at: Vector3 = p.v._deeds_presenter().stall_front_at(i, 0.0)
			if fr_at == Vector3.ZERO:
				continue
			await p.go(fr_at, 0.6)
			var near := {}
			for o: Dictionary in p.v._deeds_presenter().observers():
				if near.is_empty() or fr_at.distance_to(o.pos) < fr_at.distance_to(near.pos):
					near = o
			if not near.is_empty():
				p.look_at(near.pos)
			await p.idle(0.3)
			var hud := p.hud_prompt()
			await p.key("E")
			await p.idle(0.6)
			print("[m] %s in front of stall %d (%d,%d), HUD '%s': %s; %s" % [p.clock_str(), i, roundi(fr_at.x), roundi(fr_at.z), hud, str(p.card_ids()), p.card_text().left(160)])
			for _i in 3:
				if n < 2 and p.card_ids().has("buy:timber"):
					var ok := await p.press_card("buy:timber")
					n += int(ok)
					print("[m] bought timber: %s; purse %d; %s" % [str(ok), p.purse(), p.card_text().left(200)])
					await p.idle(0.6)
					if p.card_ids().is_empty():
						await p.key("E")
						await p.idle(0.6)
			await p.close_all()
			if n >= 2:
				return
		if round_n == 0:
			ValleyOrientation.sleep_until_morning(p.v)      # HARNESS
			await p.idle(3.0)
			while p.v.atmosphere_rig.get_hour() < 8.6:
				await p.idle(1.5)
		else:
			await p.idle(100.0)                             # eighty minutes of the game's day
	print("[m] nobody sold him timber until %s" % p.clock_str())
