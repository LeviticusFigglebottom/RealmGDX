extends SceneTree
## A new day reaches the closed pages when they are opened, not all at once behind the player's back.
##   PN1  the day turns with every page closed: map, chronicle and market are not made again, nor any page dressed again
##   PN2  each of the three, opened then, shows what it showed when the turning day filled it on the spot
##   PN3  a page he is looking at is filled at once
##   PN4  a script that asks the host for a page finds it filled
##   PN5  other colours than at the last dressing: the pages are dressed again
##   PN6  a door into the dark: closed pages (but the journal, whose skin the window wears) take their new dress as they are
##        opened, and look as they do when all are dressed at the door
##   PN7  the same for the almanac over the HUD, which is hidden till its key is pressed
## The planted fault (`-- --planted`): closed pages filled and dressed on the spot, as before. PN1, PN6 and PN7 must fail.
##   godot --headless --path game --script res://tests/ui/test_pages_new_day.gd [-- --planted]   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const THREE: Array[StringName] = [&"map", &"chronicle", &"market"]

var u: Object
var _planted := false


func _initialize() -> void:
	_planted = OS.get_cmdline_user_args().has("--planted")
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


## Every word on the page, in order.
func _words(page: Control) -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in page.find_children("*", "Control", true, false):
		if n.is_queued_for_deletion():
			continue
		for prop: StringName in [&"text", &"tooltip_text"]:
			if prop in n and String(n.get(prop)) != "":
				out.append(String(n.get(prop)))
	return out


func _open_words(host: PlayerScreensHost, sid: StringName) -> PackedStringArray:
	var t := Time.get_ticks_usec()
	host.open_screen(sid)
	print("      %s opens in %.1f ms" % [sid, (Time.get_ticks_usec() - t) / 1000.0])
	await _frames(3)
	var out := _words((host.get(&"_screens") as Dictionary)[sid])
	host.close()
	await _frames(2)
	return out


static func _first_apart(a: PackedStringArray, b: PackedStringArray) -> String:
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			return "%d: %s / %s" % [i, a[i], b[i]]
	return "sizes %d %d" % [a.size(), b.size()] if a.size() != b.size() else ""


## What the page looks like: each piece with its words, letter size, letter colour and ground.
func _look(host: PlayerScreensHost, sid: StringName) -> PackedStringArray:
	host.open_screen(sid)
	await _frames(3)
	var out := PackedStringArray([str([host.active_skin_id, host.active_rot_ground])])
	out.append_array(_seen((host.get(&"_screens") as Dictionary)[sid] as Control))
	host.close()
	await _frames(2)
	return out


## The almanac as the key opens it, and shut again.
func _almanac(o: WorldHudOrchestrator) -> PackedStringArray:
	o.toggle_season_almanac(true)
	await _frames(3)
	var h := o.calendar_season_hud
	var out := PackedStringArray([str([h.is_visible_in_tree(), h.active_skin_id, h.culture_id, h.text_scale, h.ui_scale])])
	out.append_array(_seen(h))
	o.toggle_season_almanac(false)
	await _frames(2)
	return out


func _seen(page: Control) -> PackedStringArray:
	var out := PackedStringArray()
	for n: Node in page.find_children("*", "Control", true, false):
		if n.is_queued_for_deletion():
			continue
		var c := n as Control
		var box: StyleBox = null
		for sn: StringName in [&"panel", &"normal"]:
			box = c.get_theme_stylebox(sn) if box == null and c.has_theme_stylebox(sn) else box
		var ground := "-"
		if box is StyleBoxFlat:
			ground = str([(box as StyleBoxFlat).bg_color, (box as StyleBoxFlat).border_color])
		elif box is StyleBoxTexture:
			ground = str([(box as StyleBoxTexture).modulate_color, box.content_margin_left])
		out.append(str([c.get_class(), String(c.get(&"text")) if &"text" in c else "", c.get_theme_font_size(&"font_size"), c.get_theme_color(&"font_color"), ground, c.modulate, c.visible]))
	return out


func _day(v: LivingValley, at_once: bool) -> float:
	v.session.chronicle.call(&"advance_days", 1)
	PlayerScreensHost.planted_fill_at_once = at_once
	var t := Time.get_ticks_usec()
	v.call(&"_turn_orchestrator_day")
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	PlayerScreensHost.planted_fill_at_once = false
	return ms


func _go() -> void:
	u = U.new("pages_new_day")
	var tmp := OS.get_user_data_dir().path_join("pages_new_day")
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(tmp.path_join(d))
	var launcher := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp.path_join("saves")
	launcher.prefs_dir = tmp.path_join("prefs")
	root.add_child(launcher)
	await _frames(3)
	var menu := launcher.menu_node
	menu.ensure_initialized()
	menu.set_world_seed(9)
	menu.select_experience("guided")
	menu.prepare_spawn_picker()
	menu.launch_new_world()
	await _frames(20)
	var v := launcher.active_world as LivingValley
	u.check(v != null, "PN0: a guided journey stands in the valley")
	if v == null:
		quit(u.finish())
		return
	v.set_process(false)                  # its own midnight stays out of this
	var host: PlayerScreensHost = v.hud_orchestrator.screens_host
	for _i in 60:
		if bool(host.call(&"prebuild_step")):
			break
	for s: StringName in THREE:
		host.call(&"_scr", s)
	await _frames(3)

	# PN1
	var chron: ChronicleViewerScreen = (host.get(&"_screens") as Dictionary)[&"chronicle"]
	var t := Time.get_ticks_usec()
	v.call(&"_refresh_orchestrator_context")
	print("      a refill with the dressing, as a door does it: %.1f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var before := chron.refreshed
	var dressed: Theme = (host.get(&"_page_themes") as Dictionary)[&"map"]
	var ms := _day(v, _planted)
	var held := (host.get(&"_held") as Dictionary).keys()
	u.check(chron.refreshed == before and THREE.all(func(s: StringName) -> bool: return s in held), "PN1: closed, the three wait to be filled", held)
	u.check(is_same((host.get(&"_page_themes") as Dictionary)[&"map"], dressed), "PN1: nothing is dressed again for a new day")

	# PN2: the same day, once opened out of the wait and once filled on the spot.
	var waited := {}
	var made := chron.refreshed
	for s: StringName in THREE:
		waited[s] = await _open_words(host, s)
	u.check(chron.refreshed == made + 1, "PN2: a page that waited is made once as it opens, no dearer than on any other day", chron.refreshed - made)
	u.check((host.get(&"_held") as Dictionary).is_empty(), "PN2: opened, nothing waits any more")
	PlayerScreensHost.planted_fill_at_once = true
	t = Time.get_ticks_usec()
	v.call(&"_fill_orchestrator_pages")
	print("      the new day's part of the frame: %.1f ms, filled on the spot %.1f ms" % [ms, (Time.get_ticks_usec() - t) / 1000.0])
	PlayerScreensHost.planted_fill_at_once = false
	for s: StringName in THREE:
		var now: PackedStringArray = await _open_words(host, s)
		u.check(now == waited[s] and now.size() > 5, "PN2: the %s page reads the same either way" % s, [now.size(), (waited[s] as PackedStringArray).size()])

	# PN3
	host.open_screen(&"chronicle")
	await _frames(2)
	before = chron.refreshed
	_day(v, false)
	u.check(chron.refreshed > before and not (host.get(&"_held") as Dictionary).has(&"chronicle"), "PN3: the page before his eyes is filled at once")
	host.close()

	# PN4
	_day(v, false)
	before = chron.refreshed
	u.check(host.chronicle_screen == chron and chron.refreshed == before + 1, "PN4: whoever asks for the page finds it filled")

	# PN5
	(v.get(&"_dressed") as Array)[0] = ["another land", false, 1.0]
	host.origin_culture = "another land"
	_day(v, false)
	u.check(host.origin_culture != "another land", "PN5: in other colours the pages are dressed again", host.origin_culture)

	# PN6: a door into the dark. The same dress, laid on when the page is opened and laid on at the door.
	var all := PlayerScreensHost.PREBUILD_ORDER
	var light := {}
	for s: StringName in all:
		light[s] = await _look(host, s)
	PlayerScreensHost.planted_dress_at_once = _planted
	t = Time.get_ticks_usec()
	host.set_culture_context("northmen", "northmen", true, false)
	ms = (Time.get_ticks_usec() - t) / 1000.0
	PlayerScreensHost.planted_dress_at_once = false
	var waits := (host.get(&"_undressed") as Dictionary).keys()
	u.check(all.all(func(s: StringName) -> bool: return (s in waits) != (s == &"journal")), "PN6: closed, all but the journal wait for their dress", waits)
	var late := {}
	for s: StringName in all:
		late[s] = await _look(host, s)
	u.check((host.get(&"_undressed") as Dictionary).is_empty(), "PN6: opened, each has it")
	host.set_culture_context("hearthfolk", "hearthfolk", false, false)
	PlayerScreensHost.planted_dress_at_once = true
	host.set_culture_context("hearthfolk", "hearthfolk", false, false)
	t = Time.get_ticks_usec()
	host.set_culture_context("northmen", "northmen", true, false)
	print("      the dress of a door: %.1f ms, on the spot %.1f ms" % [ms, (Time.get_ticks_usec() - t) / 1000.0])
	PlayerScreensHost.planted_dress_at_once = false
	for s: StringName in all:
		var now: PackedStringArray = await _look(host, s)
		u.check(now == late[s] and now != light[s], "PN6: the %s page looks the same either way, and not as in the light" % s, [now.size(), _first_apart(now, late[s])])
	host.open_screen(&"map")
	host.set_culture_context("hearthfolk", "hearthfolk", false, false)
	u.check(not (host.get(&"_undressed") as Dictionary).has(&"map"), "PN6: the page before his eyes is dressed at once")
	host.close()

	# PN7: the almanac over the HUD, hidden till its key is pressed.
	var o := v.hud_orchestrator
	var alm := o.calendar_season_hud
	var day_look := await _almanac(o)
	CalendarSeasonHud.planted_dress_at_once = _planted
	o.dress_hud("northmen", "northmen", true, false)
	CalendarSeasonHud.planted_dress_at_once = false
	u.check(not alm.visible and alm.active_skin_id != "dark", "PN7: hidden, the almanac waits for its dress", alm.active_skin_id)
	var late_look := await _almanac(o)
	o.dress_hud("hearthfolk", "hearthfolk", false, false)
	var back := await _almanac(o)
	CalendarSeasonHud.planted_dress_at_once = true
	o.dress_hud("northmen", "northmen", true, false)
	CalendarSeasonHud.planted_dress_at_once = false
	var now_look := await _almanac(o)
	u.check(now_look == late_look and late_look != day_look and now_look.size() > 20, "PN7: opened, it looks the same either way, and not as in the light", [now_look.size(), _first_apart(now_look, late_look)])
	u.check(back == day_look, "PN7: and back in the light as before", _first_apart(back, day_look))
	o.dress_hud("northmen", "northmen", true, false)
	alm.call(&"_on_viewport_resized")
	u.check(alm.active_skin_id == "dark", "PN7: a window made larger meanwhile loses nothing of it", alm.active_skin_id)
	launcher.queue_free()
	await _frames(4)
	quit(u.finish())
