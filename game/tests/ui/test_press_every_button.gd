extends SceneTree
## Every button a player can see is pressed once, in a real valley (INBOX CT, 2026-12-22 15:55 ET). The map's travel
## button did nothing for weeks: its handler took one value where the signal sent three, Godot says so only when somebody
## presses it, and every test called the handler directly. So: Title, New Journey, Begin Journey by the buttons, then each
## window a player can open is opened, and every visible, enabled button in it is pressed; any error line the engine
## writes while a press is worked off fails the test, with the window, the button and the line.
##
##   PB0  the title's buttons boot the valley
##   PB1  a planted button wired to a handler with the wrong number of arguments is caught (the trap works)
##   PB2  every page of the hub (PlayerScreensHost.SCREEN_ORDER, held against SCREEN_TYPES), every page of the ledger
##        (LedgerSpecs.page_ids), every screen the valley names for the layout probe (overhaul_probe_screens), the pause
##        menu with its settings, and the valley's own windows were opened
##   PB3  no engine error at any press, but for the KNOWN ones below; a KNOWN one that no longer fails is said (and fails
##        the test, so that the row is taken out)
##   PB5  no line on any of these windows names money but in its one word (VoiceWords): "96 coppers", never "96 cp"
##   PB4  no window ran into its limit of presses or seconds with buttons left
##
## What a press is: Button.pressed as a click sends it (a toggle is switched first; a drop-down takes each of its entries
## in turn). After each press three frames pass, the tree is looked at again (screens rebuild), and a window that the press
## closed is opened again. A button is the same one when its place in the tree (rows without a name of their own count by
## type), its words (numbers aside) and its ids are the same: each is pressed once in the whole run.
## Not covered: things that are not buttons (sliders, lists, text fields, plaques drawn by hand), buttons that show only in
## a state the run does not meet, and pages behind a second player.
##
##   godot --headless --path game --script res://tests/ui/test_press_every_button.gd [-- only=<part of a window's name>]

const Specs := preload("res://ui/ledger/ledger_specs.gd")
const SEED := 11
const MAX_PRESSES := 600          # a window's limit
const MAX_SECONDS := 240.0        # a window's limit
const FRAMES_AFTER := 3

## Faults with an owner: what the button is called, the words of its error line, why it stands here.
const KNOWN: Array[Dictionary] = []      # {button, line, why}: a fault somebody else repairs
## Pressed last of all, in this order, because the valley is gone afterwards.
const LAST := {
	"MainMenuButton": "goes back to the title",
	"QuitDesktopButton": "ends the program",
}


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var _m := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		var at := ""
		for bt: ScriptBacktrace in script_backtraces:
			if bt.get_frame_count() > 0:
				at = " at %s:%d %s" % [bt.get_frame_file(0), bt.get_frame_line(0), bt.get_frame_function(0)]
				break
		_m.lock()
		if lines.size() < 4000:
			lines.append("%s:%d %s: %s %s%s" % [file.get_file(), line, function, code.left(400), rationale.left(400), at])
		_m.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func take() -> Array[String]:
		_m.lock()
		var out := lines.duplicate()
		lines.clear()
		_m.unlock()
		return out


var trap := ErrorTrap.new()
var launcher: RealmLauncher = null
var v: LivingValley = null
var only := ""
var done := {}                    # signature -> true
var opened := {}                  # window -> buttons pressed in it
var faults: Array = []            # {window, button, text, line}
var known_hit := {}               # KNOWN index -> true
var known_pressed := {}
var stray := {}                   # error lines of no press (opening, frames between) -> window
var limits: Array[String] = []
var left_world: Array[String] = []
var money: Dictionary = {}        # a line that names money otherwise -> window
var total := 0
var checks := 0
var fails := 0
var _boots := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.get_slice("=", 1)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


# ------------------------------------------------------------------ the journey

func _boot() -> bool:
	_boots += 1
	if launcher != null and is_instance_valid(launcher):
		launcher.queue_free()
		await _frames(6)
	paused = false
	var dir := OS.get_user_data_dir().path_join("press_every_button_%d" % _boots)
	for sub: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(dir.path_join(sub))
	launcher = (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = dir.path_join("saves")
	launcher.prefs_dir = dir.path_join("prefs")
	launcher.slot = 0
	root.add_child(launcher)
	await _frames(6)
	var menu: Node = launcher.menu_node
	for step: String in ["NewGameButton", "", "WizardQuickBeginButton"]:
		if step == "":
			var spin := menu.find_child("SeedSpin", true, false) as SpinBox
			if spin != null:
				spin.value = SEED
		else:
			var b := menu.find_child(step, true, false) as Button
			if b == null:
				return false
			b.pressed.emit()
		await _frames(6)
	var t0 := Time.get_ticks_msec()
	while not (launcher.active_world is LivingValley) and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
	v = launcher.active_world as LivingValley
	await _frames(60)
	return v != null and v.session != null


## Everything closed, as a player who presses Esc until only the world is left.
func _close_all() -> void:
	if v == null or not is_instance_valid(v):
		return
	if v.pause_menu.visible:
		v.pause_menu.close(true)
	var o := v.hud_orchestrator
	if o.is_photo_mode_open():
		o.exit_photo_mode()
	o.close_screens()
	for s: String in v.overhaul_probe_screens():
		v.overhaul_probe_close(s)
	if v.hud.is_any_overlay_open():
		v.hud.close_all_overlays()
	v.action_toggle_season_almanac(false)
	paused = false
	Engine.time_scale = 1.0
	Engine.max_fps = 0              # a settings page may have capped them: the test need not wait
	await _frames(2)


# ------------------------------------------------------------------ the windows

## [{name, open: Callable() -> bool, up: Callable() -> bool}]
func _windows() -> Array:
	var out: Array = []
	for sid: StringName in PlayerScreensHost.SCREEN_ORDER:
		out.append({"name": "hub:" + String(sid), "open": func() -> bool: return v.action_open_realm_hub(sid),
			"up": func() -> bool: return v.hud_orchestrator.is_screens_open() and v.hud_orchestrator.screens_host.active_screen_id() == sid})
	for pid: StringName in Specs.page_ids():
		out.append({"name": "ledger:" + String(pid), "open": func() -> bool:
				v.action_toggle_realm_ledger(pid)
				return v.hud.is_any_overlay_open(),
			"up": func() -> bool: return v.hud._realm_host != null and v.hud._realm_host.is_open() and v.hud._realm_host.active_page_id() == pid})
	for s: String in v.overhaul_probe_screens():
		var rows: Array = _cards_of(s)
		if rows.is_empty():
			out.append({"name": "screen:" + s, "open": func() -> bool: return v.overhaul_probe_open(s), "up": func() -> bool: return _anything_up()})
		for id: String in rows:          # each of its kind has a card of its own
			out.append({"name": "screen:%s:%s" % [s, id], "open": func() -> bool: return _open_card(s, id), "up": func() -> bool: return _anything_up()})
	out.append({"name": "window:chronicle_book", "open": func() -> bool:
			v.action_toggle_book()
			return v.hud.is_any_overlay_open(), "up": func() -> bool: return v.hud.is_any_overlay_open()})
	out.append({"name": "window:worldline", "open": func() -> bool:
			v.action_toggle_worldline_ledger()
			return v.hud.is_any_overlay_open(), "up": func() -> bool: return v.hud.is_any_overlay_open()})
	out.append({"name": "window:local_map", "open": func() -> bool:
			v.action_toggle_map()
			return v.hud.is_any_overlay_open(), "up": func() -> bool: return v.hud.is_any_overlay_open()})
	out.append({"name": "window:almanac", "open": func() -> bool: return bool(v.action_toggle_season_almanac(true).get("ok", true)), "up": func() -> bool: return true})
	out.append({"name": "window:photo_mode", "open": func() -> bool: return bool(v.action_toggle_photo_mode(true).get("ok", false)),
		"up": func() -> bool: return v.hud_orchestrator.is_photo_mode_open()})
	out.append({"name": "pause", "open": func() -> bool:
			v.pause_menu.open()
			return v.pause_menu.visible, "up": func() -> bool: return v.pause_menu.visible})
	out.append({"name": "pause:settings", "open": func() -> bool:
			v.pause_menu.open()
			v.pause_menu.settings_window()
			if not v.pause_menu.is_settings_open():
				v.pause_menu._show_settings_view(true, false)
			return v.pause_menu.is_settings_open(), "up": func() -> bool: return v.pause_menu.is_settings_open()})
	return out


## The stations, road encounters, wilderness sites and waystones of the valley, by the screen that shows them.
func _cards_of(screen: String) -> Array:
	var rows: Array = []
	match screen:
		"station": rows = v.activity_stations.list_stations() if v.activity_stations != null else []
		"road_encounter": rows = v.road_encounters.list_encounters() if v.road_encounters != null else []
		"wilderness_site": rows = v.wilderness_sites.list_sites() if v.wilderness_sites != null else []
		"waystone": rows = v.pillar_hub.list_waystones() if v.pillar_hub != null else []
	return rows.map(func(r: Dictionary) -> String: return String(r.get("id", "")))


func _open_card(screen: String, id: String) -> bool:
	match screen:
		"station": return bool(v.action_open_activity_station(id).get("ok", false))
		"road_encounter": return bool(v.action_open_road_encounter(id).get("ok", false))
		"wilderness_site": return bool(v.action_open_wilderness_site(id).get("ok", false))
		"waystone": return bool(v.action_interact_waystone(id, false).get("ok", false))
	return false


func _anything_up() -> bool:
	return v.hud_orchestrator.is_any_modal_open() or v.hud.is_any_overlay_open()


# ------------------------------------------------------------------ the buttons

func _buttons() -> Array[BaseButton]:
	var out: Array[BaseButton] = []
	_collect(root, out)
	return out


func _collect(n: Node, out: Array[BaseButton]) -> void:
	if n is CanvasItem and not (n as CanvasItem).visible:
		return
	if n is CanvasLayer and not (n as CanvasLayer).visible:
		return
	if n is Window and n != root and not (n as Window).visible:
		return
	if n is BaseButton and not (n as BaseButton).disabled and not n.is_queued_for_deletion():
		out.append(n as BaseButton)
	for c: Node in n.get_children():
		_collect(c, out)


## Every shown line of labels and buttons that names money in another way than its one word.
func _money_words(window: String, n: Node = root) -> void:
	if (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible) or (n is Window and n != root and not (n as Window).visible):
		return
	if n is Label or n is Button or n is RichTextLabel:
		var t := String(n.get("text")).strip_edges()
		if VoiceWords.say(t) != t and not money.has(t):
			money[t] = window
			print("  MONEY at %s: %s   (%s)" % [window, t.left(160).replace("\n", " / "), String(n.get_path()).right(120)])
	for c: Node in n.get_children():
		_money_words(window, c)


static func _words(b: BaseButton) -> String:
	var t := ""
	if b is Button:
		t = (b as Button).text
	if t.strip_edges() == "":
		for l: Node in b.find_children("*", "Label", true, false):
			t += (l as Label).text + " "
	if t.strip_edges() == "":
		t = b.tooltip_text
	return t.strip_edges().replace("\n", " ")


## The button's name for the run: its place, its words without their numbers, its ids.
func _sig(b: BaseButton) -> String:
	var parts: PackedStringArray = []
	var n: Node = b
	while n != null and n != launcher and n != root:
		var nm := String(n.name)
		parts.insert(0, "~" + n.get_class() if nm.begins_with("@") else _no_digits(nm))
		n = n.get_parent()
	var ids: PackedStringArray = []
	for m: StringName in b.get_meta_list():
		var mv: Variant = b.get_meta(m)
		if mv is String or mv is StringName or mv is int:
			ids.append("%s=%s" % [m, str(mv)])
	return "%s|%s|%s" % ["/".join(parts), _no_digits(_words(b)), ",".join(ids)]


static func _no_digits(t: String) -> String:
	var out := ""
	for ch: String in t:
		if ch >= "0" and ch <= "9":
			if not out.ends_with("#"):
				out += "#"
		else:
			out += ch
	return out


func _click(b: BaseButton) -> void:
	if b is OptionButton:
		var ob := b as OptionButton
		for i in ob.item_count:
			if is_instance_valid(ob) and i < ob.item_count and not ob.is_item_disabled(i) and not ob.is_item_separator(i):
				ob.select(i)
				ob.item_selected.emit(i)
				await _frames(1)
		return
	b.button_down.emit()
	if not is_instance_valid(b):
		return
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed      # emits toggled
	if is_instance_valid(b):
		b.pressed.emit()
	if is_instance_valid(b):
		b.button_up.emit()


func _record(window: String, bname: String, words: String, lines: Array[String]) -> void:
	for i in KNOWN.size():
		if bname == String(KNOWN[i]["button"]):
			known_pressed[i] = true
	for line: String in lines:
		var known := false
		for i in KNOWN.size():
			if bname == String(KNOWN[i]["button"]) and line.contains(String(KNOWN[i]["line"])):
				known_hit[i] = true
				known = true
		if not known:
			faults.append({"window": window, "button": bname, "text": words, "line": line})
			print("  ERROR at %s / %s '%s': %s" % [window, bname, words, line])


## Opens the window, presses everything new in it, opens it again when a press closed it or led away, until a freshly
## opened window shows nothing new.
func _press_all(w: Dictionary) -> void:
	var name := String(w["name"])
	var t0 := Time.get_ticks_msec()
	var n := 0
	var since_open := -1
	while true:
		if since_open != 0:
			await _close_all()
			var ok := bool((w["open"] as Callable).call())
			await _frames(4)
			_stray(name)
			_money_words(name)
			if not ok or not bool((w["up"] as Callable).call()):
				if not opened.has(name):
					print("  NOT OPENED: %s" % name)
				break
			if not opened.has(name):
				opened[name] = 0
			since_open = 0
		else:
			break                                     # opened afresh and nothing new was there
		while true:
			var pick: BaseButton = null
			var sig := ""
			for b: BaseButton in _buttons():
				if LAST.has(String(b.name)):
					continue
				var s := _sig(b)
				if not done.has(s):
					pick = b
					sig = s
					break
			if pick == null:
				break
			done[sig] = true
			n += 1
			since_open += 1
			total += 1
			var bname := String(pick.name)
			var words := _words(pick).left(60)
			await _click(pick)
			await _frames(FRAMES_AFTER)
			_record(name, bname, words, trap.take())
			_money_words(name)
			if launcher.active_world != v or not is_instance_valid(v):
				left_world.append("%s / %s '%s'" % [name, bname, words])
				print("  LEFT THE VALLEY by %s" % left_world[-1])
				if not await _boot():
					limits.append(name + ": no valley after leaving it")
					return
				trap.take()
				break
			if n >= MAX_PRESSES or float(Time.get_ticks_msec() - t0) / 1000.0 > MAX_SECONDS:
				limits.append("%s: stopped after %d presses, %.0f s" % [name, n, float(Time.get_ticks_msec() - t0) / 1000.0])
				opened[name] = n
				return
		opened[name] = n
	print("  %-26s %4d buttons  %5.1f s" % [name, n, float(Time.get_ticks_msec() - t0) / 1000.0])


func _stray(window: String) -> void:
	for l: String in trap.take():
		if not stray.has(l):
			stray[l] = window
			print("  ERROR on opening %s: %s" % [window, l])


# ------------------------------------------------------------------ the run

func _planted_handler(_one: int) -> void:
	pass


func _run() -> void:
	var ok := await _boot()
	_gate("PB0", ok, "Title -> New Journey -> Begin Journey by the buttons boots the valley")
	if not ok:
		quit(1)
		return
	for l: String in trap.take():
		print("  (while booting: %s)" % l)
	# ---- the trap: a button with a handler that does not fit
	var pb := Button.new()
	pb.name = "PlantedButton"
	pb.text = "planted"
	pb.pressed.connect(_planted_handler)   # signal_fit: ok the planted fault of this test
	root.add_child(pb)
	var seen := _buttons().has(pb)
	pb.text = "Buy Cloth for 96 cp"
	_money_words("planted")
	_gate("PB5", money.size() == 1 and money.has(pb.text), "a planted button that names money otherwise is caught", str(money))
	money.erase(pb.text)
	pb.text = "planted"
	await _click(pb)
	await _frames(2)
	var caught := trap.take()
	_gate("PB1", seen and caught.size() > 0 and "\n".join(PackedStringArray(caught)).contains("_planted_handler"),
		"planted: a button whose handler wants one value more than the click sends is caught", str(caught).left(220))
	pb.queue_free()
	await _frames(1)
	# ---- every window
	var ws := _windows()
	var names: Array = []
	for w: Dictionary in ws:
		if only == "" or String(w["name"]).contains(only):
			names.append(String(w["name"]))
			await _press_all(w)
	var missing: Array = names.filter(func(x: String) -> bool: return not opened.has(x))
	var reg := PlayerScreensHost.SCREEN_TYPES.keys()
	var unlisted: Array = reg.filter(func(k: StringName) -> bool: return not PlayerScreensHost.SCREEN_ORDER.has(k))
	_gate("PB2", missing.is_empty() and unlisted.is_empty(), "%d windows opened of %d" % [opened.size(), names.size()], "not opened: %s; pages with no place in the order: %s" % [str(missing), str(unlisted)])
	# ---- the ways out, last
	var outs := 0
	if only == "":
		await _close_all()
		v.pause_menu.open()
		await _frames(2)
		var mb := v.pause_menu.find_child("MainMenuButton", true, false) as Button
		if mb != null:
			trap.take()
			await _click(mb)
			await _frames(30)
			_record("pause", "MainMenuButton", _words(mb) if is_instance_valid(mb) else "Return to Title", trap.take())
			outs += 1
			total += 1
	var by_place := {}                 # one fault often shows at many buttons: said once each, with where
	for f: Dictionary in faults:
		(by_place.get_or_add(String(f["line"]), []) as Array).append("%s '%s'" % [f["window"], f["text"]])
	for l: String in by_place.keys():
		print("  FAULT (%d presses) %s\n      at %s" % [(by_place[l] as Array).size(), l, ", ".join(PackedStringArray((by_place[l] as Array).slice(0, 6)))])
	var stale: Array = []
	for i in KNOWN.size():
		if known_pressed.has(i) and not known_hit.has(i):
			stale.append(String(KNOWN[i]["button"]) + " no longer fails: take its row out of KNOWN")
		elif known_hit.has(i):
			print("  KNOWN: %s: %s" % [KNOWN[i]["button"], KNOWN[i]["why"]])
		elif only == "":
			print("  KNOWN, but never met in this run: %s" % KNOWN[i]["button"])
	_gate("PB3", faults.is_empty() and stray.is_empty() and stale.is_empty(), "%d buttons pressed in %d windows without an engine error" % [total, opened.size()],
		"%d faults at presses, %d on opening; %s" % [faults.size(), stray.size(), str(stale)])
	_gate("PB5", money.is_empty(), "money has one name on every window", "%d lines" % money.size())
	_gate("PB4", limits.is_empty(), "no window ran into its limit", str(limits))
	if not left_world.is_empty():
		print("  buttons that led out of the valley (a new journey was begun after each): %s" % str(left_world))
	print("SUMMARY %d/%d  buttons %d  windows %d  faults %d" % [checks - fails, checks, total, opened.size(), faults.size()])
	# ---- the very last: the button that ends the program (its handler quits with 0; the verdict is set after it)
	if only == "" and await _boot():
		v.pause_menu.open()
		await _frames(2)
		trap.take()
		var qb := v.pause_menu.find_child("QuitDesktopButton", true, false) as Button
		if qb != null:
			qb.pressed.emit()
			var ql := trap.take()
			if not ql.is_empty():
				fails += 1
			print("%s the button that ends the program, pressed last  %s" % ["PASS" if ql.is_empty() else "FAIL", str(ql)])
	OS.remove_logger(trap)
	quit(1 if fails > 0 else 0)
