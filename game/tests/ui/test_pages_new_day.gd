extends SceneTree
## A new day reaches the closed pages when they are opened, not all at once behind the player's back.
##   PN1  the day turns with every page closed: map, chronicle and market are not made again, nor any page dressed again
##   PN2  each of the three, opened then, shows what it showed when the turning day filled it on the spot
##   PN3  a page he is looking at is filled at once
##   PN4  a script that asks the host for a page finds it filled
##   PN5  other colours than at the last dressing: the pages are dressed again
## The planted fault (`-- --planted`): closed pages filled on the spot, as before. PN1 must fail.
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
	launcher.queue_free()
	await _frames(4)
	quit(u.finish())
