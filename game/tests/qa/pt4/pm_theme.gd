extends SceneTree
## QA row 14: New Journey under a setting, by its button (theme=fantasy|prehistoric|steampunk), then an afternoon, a night and a
## morning by keys. Every text drawn is kept with where it was seen, so the same walk under two settings can be laid side by side.
## HARNESS: the seed typed by value, buttons pressed by their signal, the night by ValleyOrientation.sleep_until_morning.
## Prints [t] lines; the whole list goes to user://theme_<theme>.json and to out=<path>.
const PT := preload("res://tests/qa/pt2/pt_lib.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
var p: PT
var seen := {}
var theme := "prehistoric"
var way := ""
var out_path := ""
var seed_v := 11


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func texts(n: Node, out: Array) -> void:
	if (n is CanvasItem and not (n as CanvasItem).visible) or (n is CanvasLayer and not (n as CanvasLayer).visible) or (n is Node3D and not (n as Node3D).visible):
		return
	var t := ""
	if n is Label or n is Button or n is Label3D:
		t = n.atr(String(n.get("text"))) if n.can_auto_translate() else String(n.get("text"))
	elif n is RichTextLabel:
		t = (n as RichTextLabel).get_parsed_text()
	t = t.strip_edges().replace("\n", " ")
	if t.length() > 2:
		out.append(t)
	for c: Node in n.get_children():
		texts(c, out)


func look(what: String, cap := 1200) -> void:
	var all: Array = []
	texts(root, all)
	var fresh: Array = []
	for t: String in all:
		if not seen.has(t):
			seen[t] = what
			fresh.append(t)
	print("[t] %s | %s | %s" % [p.clock_str() if p.v != null else "title", what, " | ".join(fresh).left(cap)])


func boot() -> bool:
	var tmp := OS.get_user_data_dir().path_join("qa_theme")
	DirAccess.make_dir_recursive_absolute(tmp)
	var la: RealmLauncher = FD.make_launcher(self, tmp, theme)
	await p_frames(4)
	var menu := la.menu_node
	look("title")
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await p_frames(4)
	look("New Journey", 2500)
	var spin := menu.find_child("SeedSpin", true, false) as SpinBox
	spin.value = seed_v
	await p_frames(2)
	var row := menu.find_child("SettingRow", true, false)
	print("[t] settings offered: %s" % str((row.find_children("*", "Button", true, false) if row != null else []).map(func(b: Node) -> String: return "%s (%s)" % [(b as Button).text, (b as Button).tooltip_text])))
	var tb := menu.find_child("ThemeSelectButton_" + theme, true, false) as Button
	if tb == null:
		print("[t] no button for %s" % theme)
		if theme != "fantasy":
			return false
	else:
		tb.pressed.emit()
	await p_frames(4)
	look("after the click on the setting", 2500)
	if way != "":
		(menu.find_child("Experience_" + way, true, false) as Button).pressed.emit()
		await p_frames(3)
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	await p_frames(40)
	var t0 := Time.get_ticks_msec()
	while not (la.active_world is LivingValley) and Time.get_ticks_msec() - t0 < 200000:
		await process_frame
	p.v = la.active_world as LivingValley
	if p.v == null or p.v.session == null:
		print("[t] did not reach the valley")
		return false
	p.j = {"ok": true, "launcher": la, "v": p.v, "tmp": tmp}
	p.t0_tick = p.tick()
	await p.frames(90)
	p._prev = p.state()
	return true


func p_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("theme="):
			theme = s.trim_prefix("theme=")
		if s.begins_with("way="):
			way = s.trim_prefix("way=")
		if s.begins_with("out="):
			out_path = s.trim_prefix("out=")
		if s.begins_with("seed="):
			seed_v = int(s.trim_prefix("seed="))
	p = PT.new(self, "theme_" + theme)
	if not await boot():
		quit(1)
		return
	print("[t] === %s, seed %d: session.theme_id=%s data layer=%s" % [theme, seed_v, str(p.v.session.get("theme_id")), DataPacks.active_theme()])
	await p.idle(3.0)
	look("on arrival", 2500)
	print("[t] items %s | purse %d | goal %s" % [JSON.stringify(p.items()), p.purse(), p.goal()])
	for k: String in ["J", "K", "I", "O", "U", "P", "L", "M", "H", "BACKSLASH", "SEMICOLON", "F11", "F8"]:
		await p.key(k)
		await p.idle(0.7)
		look("page %s [%s]" % [k, p.panel()], 1000)
		await p.close_all()
	var landmarks: Array = []
	for m: Dictionary in p.v._map_world_pins():
		landmarks.append("%s@%s" % [String(m.get("label", "")), str(m.get("pos", m.get("x", "")))])
	print("[t] map pins %s" % str(landmarks).left(1500))
	await folk(5)
	for at: Array in [["the notice board", ValleyDeeds.NOTICE_BOARD_POS], ["the map table", Vector3(-31.5, 0, -23.7)]]:
		await p.go(at[1], 1.4)
		await p.key("E")
		await p.idle(0.8)
		look("E at %s" % at[0], 1500)
		await p.close_all()
	await theme_places()
	ValleyOrientation.sleep_until_morning(p.v)            # HARNESS: the night
	await p.idle(3.0)
	look("the morning after")
	while p.v.atmosphere_rig.get_hour() < 8.6:
		await p.idle(1.5)
	await folk(5)
	for o: Dictionary in p.v._deeds_presenter().observers():
		if ValleyPeople.stall_keeper_near(p.v.session.deeds.ensure(), [o], o.pos, 1.0) == 0:
			continue
		await p.go(o.pos, 1.8)
		if p.hud_prompt().containsn("trade"):
			await p.key("E")
			await p.idle(0.6)
			look("the stall")
			await p.press_card("wares")
			await p.idle(1.0)
			look("the stall's wares", 1500)
			await p.close_all()
			break
	print("[t] F5 %s F9 %s" % [await p.save_key(), await p.load_key()])
	await p.idle(2.0)
	look("after F9")
	print("[t] texts %d; errors %d %s" % [seen.size(), p.trap.count, str(p.trap.lines).left(1500)])
	if out_path != "":
		FileAccess.open(out_path, FileAccess.WRITE).store_string(JSON.stringify(seen, " "))
	quit(0)


## The setting's own places (ThemeSites or whatever stands near): every prompt within the town, by walking to the map's pins.
func theme_places() -> void:
	var n := 0
	for m: Dictionary in p.v._map_world_pins():
		var at := Vector3.ZERO
		if m.get("pos") is Vector3:
			at = m["pos"]
		elif m.get("pos") is Vector2:
			at = Vector3(m["pos"].x, 0, m["pos"].y)
		elif m.has("x"):
			at = Vector3(float(m["x"]), 0, float(m["z"]))
		if at == Vector3.ZERO or at.distance_to(p.v.player_actor.global_position) > 130.0 or n >= 8:
			continue
		n += 1
		await p.go(at, 1.6)
		var hud := p.hud_prompt()
		if hud == "":
			continue
		await p.key("E")
		await p.idle(0.8)
		look("pin '%s', HUD '%s'" % [String(m.get("label", "")), hud], 900)
		await p.close_all()


func folk(n: int) -> void:
	var done := {}
	for _k in n:
		var best := {}
		var bd := 90.0
		for o: Dictionary in p.v._deeds_presenter().observers():
			var d := p.v.player_actor.global_position.distance_to(o.pos)
			if not done.has(int(o.id)) and d < bd:
				bd = d
				best = o
		if best.is_empty():
			return
		done[int(best.id)] = true
		await p.go(best.pos, 1.6)
		p.look_at(best.pos)
		await p.idle(0.3)
		var hud := p.hud_prompt()
		if not hud.containsn("talk"):
			continue
		await p.key("E")
		await p.idle(1.2)
		look("'%s'" % hud, 700)
		for _s in 3:
			for b: Button in root.find_children("*", "Button", true, false):
				var t := b.text.strip_edges()
				if b.is_visible_in_tree() and not b.disabled and t != "" and not seen.has("said:" + t) and not ["farewell", "leave", "close", "threat", "attack"].any(func(w: String) -> bool: return t.containsn(w)):
					seen["said:" + t] = "his own words"
					b.pressed.emit()
					await p.idle(0.9)
					look("   he says '%s'" % t.left(70), 600)
					break
		await p.close_all()
