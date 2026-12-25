extends SceneTree
## One mod changes the second theme's small world, and the other way through its first choice (camp_drive.gd: key events
## only once the game runs). The pack is tools/mod_lint/examples/shore_traders: data only.
##   K1  the pack folder lies in the mods folder; on the Title the player goes to Mods by keys, turns it on, and it is
##       written; as the page says, it counts from the next start (the test makes the start: the caches are dropped)
##   K2  New Journey under the theme with the pack on: its shelter stands in the camp, its woman lives there, and the
##       pack says so itself (nothing of it stands without the pack)
##   K3  the other end of the first work: the baskets go to the outcasts; the racks stay bare, the keeper says so
##   K4  the pack's work is asked, done and ended; its offer is at the ring with its good told anew; people have its lines
##   K5  the second day of this other life: the keeper asks for a roof, and it is raised out by the path
##   K6  with the pack turned off nothing of it is left in the data; under the default theme it is skipped
##   godot --headless --path game --script res://themes/tests/test_camp_mod_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const Words := preload("res://themes/tests/default_words.gd")
const PACK := "shore_traders"
const PLACE := "shell_shelter"

var u: Object
var d: Drive
var _mods := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _copy_tree(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f: String in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(src.path_join(f), dst.path_join(f))
	for s: String in DirAccess.get_directories_at(src):
		_copy_tree(src.path_join(s), dst.path_join(s))


## What a start of the game does to the data: packs and everything read from data are read again.
func _next_start() -> void:
	DataPacks.reset()
	DataRoot.clear_cache()
	ThemeData.clear_cache()
	ThemeTown.forget()
	ThemeWording.forget()
	AiData.clear_cache()


func _flag(f: String) -> bool:
	return ThemeLife.has(d.v.session, 0, f)


func _do(gid: String, what: String, site: String, ids: Array) -> bool:
	var r := await d.at_site(site, ids)
	u.check(bool(r.ok), "%s: %s" % [gid, what], [r, d.prompt(), d.at()])
	return bool(r.ok)


## The market sets what the shore's string costs, so the hero trades until he has the blades: hides for blades, flint
## for hides, and when both are gone a bundle of poles from the birches for a hide. Only what the stone offers him.
func _blades(v: Node, want: int) -> bool:
	var led := ThemeSitesLedger.of(v.session)
	for _i in 12:
		if led.carried(0, "obsidian") >= float(want):
			return true
		await d.go_to("barter_ring")
		await d.open_here()
		var ids := d.choice_ids()
		await d.shut()
		var pick := ""
		for id: String in ["barter:0", "barter:1", "barter:4"]:
			if ids.has(id) and pick == "":
				pick = id
		if pick != "":
			if not bool((await d.at_site("barter_ring", [pick])).ok):
				return false
		elif not bool((await d.at_site("birch_stand", ["gather", "gather"])).ok):
			return false
	return led.carried(0, "obsidian") >= float(want)


func _verb(page: Node, key: String) -> Button:
	for b: Node in page.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text == UiPanelModel.shared_strings().tr_key(key):
			return b as Button
	return null


func _go() -> void:
	u = U.new("camp_mod_e2e")
	d = Drive.new(self)
	_mods = OS.get_user_data_dir().path_join("camp_mod_e2e_mods")
	DirAccess.make_dir_recursive_absolute(_mods)
	DirAccess.remove_absolute(_mods.path_join("enabled.json"))
	_copy_tree(ProjectSettings.globalize_path("res://").path_join("../tools/mod_lint/examples").path_join(PACK).simplify_path(), _mods.path_join(PACK))
	OS.set_environment("REALM_MODS_DIR", _mods)
	OS.set_environment("REALM_NO_MODS", "")
	_next_start()
	var theme_id := String((DataRoot.load_json(_mods.path_join(PACK).path_join("pack.json")) as Dictionary).themes[0])

	# K1
	d.launcher = Drive.FD.make_launcher(self, OS.get_user_data_dir().path_join("camp_drive"), "campmod")
	await d.frames(6)
	var menu := d.launcher.menu_node
	u.check(not FileAccess.file_exists(_mods.path_join("enabled.json")), "K1: the pack lies in the mods folder and is off")
	var opened := await d.press_named(menu, "ModsLinkButton")
	await d.until(func() -> bool: return menu.mod_manager != null and menu.mod_manager.is_visible_in_tree() if menu.mod_manager is Control else menu.mod_manager != null, 10.0)
	await d.frames(6)
	var reached := true
	for verb: String in ["turn_on", "write_mod_list"]:      # "Turn on", then "Keep these for next start"
		var on := _verb(menu.mod_manager, "ledger.verb." + verb)
		reached = await d.arrow_to(on) and reached
		await d.tap(KEY_ENTER)
		await d.frames(6)
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(_mods.path_join("enabled.json"))) if FileAccess.file_exists(_mods.path_join("enabled.json")) else null
	u.check(opened and reached and kept is Dictionary and (kept.get("enabled", []) as Array).has(PACK), "K1: turned on in the game's own Mods page, by keys", kept)
	d.launcher.queue_free()
	await d.frames(4)
	_next_start()

	# K2
	var r := await d.new_journey(theme_id, "campmod2", "9")
	u.check(bool(r.ok), "K2: New Journey under the theme with the pack on", r)
	if not bool(r.ok):
		quit(u.finish())
		return
	d.seen.clear()
	d.read_card()
	var v := d.v
	u.check(DataPacks.layers().any(func(l: Dictionary) -> bool: return String(l.id) == "pack:" + PACK), "K2: the pack is a layer of this world")
	var s := d.site(PLACE)
	u.check(not s.is_empty() and int(s.build.voxels_written) > 200 and (s.ops_run as Array).has("shell_shelter"), "K2: its shelter stands in the camp, raised by its own building op", s.get("build", {}).get("voxels_written", 0) if not s.is_empty() else "")
	u.check(v.ai_director.residents.agent("suri_shore") != null, "K2: and its woman lives there")

	# K3
	await _do("K3", "the clan's work is taken", "bone_lodge", ["take:bare_racks"])
	await _do("K3", "three baskets and one to spare", "fish_weir", ["gather", "gather", "gather", "gather"])
	await _do("K3", "the baskets are set down in front of the child", "outcast_fire", ["end:feed"])
	await d.frames(30)
	u.check(_flag("fed_outcasts") and not _flag("racks_full") and bool(d.site("racks_bare").on) and ThemeSitesLedger.of(v.session).carried(0, "obsidian") == 2.0, "K3: the racks stay bare; two black blades are in the pack")
	var ts := v.get_node(ThemeSites.NODE_NAME) as ThemeSites
	u.check(String(ts.card_spec("bone_lodge").body).contains("smell the weir"), "K3: the keeper says what she thinks of it")

	# K4
	await _do("K4", "the pack's keeper asks for something, and is given it", PLACE, ["take:shell_string", "end:wear"])
	u.check(_flag("shells_worn"), "K4: the string is worn")
	var offers: Array = ThemeSitesLedger.exchange_rule().offers
	var i := offers.size() - 1
	u.check(String(offers[i].id) == "shells_for_blades", "K4: the pack's offer is among the ring's")
	await d.go_to("barter_ring")
	await d.open_here()
	u.check(d.choice_text("barter:%d" % i).contains("From the shore"), "K4: it is on the stone: %s" % d.choice_text("barter:%d" % i), d.choice_ids())
	await d.shut()
	u.check(ThemeLife.mention(v.session, 0, "vela_loom", true) != "" and (ThemeLife.doc().mentions as Array).any(func(m: Dictionary) -> bool: return String(m.id) == "shells_worn"), "K4: people have the pack's lines about it")
	var asks := int(ThemeSitesLedger.of(v.session).quote_offer(v.session.active_settlement_id, i).get("give_qty", 0.0))
	u.check(asks > 0 and await _blades(v, asks), "K4: hides, flint and poles bring the %d blades the shore asks today" % asks, [ThemeSitesLedger.of(v.session).carried(0, "obsidian"), d.choice_ids()])
	await _do("K4", "blades for a string of shells", "barter_ring", ["barter:%d" % i])
	u.check(ThemeSitesLedger.of(v.session).carried(0, "amber") == 1.0, "K4: the pack's good is in the player's hands")
	u.check(ThemeSitesLedger.of(v.session).good_name(7) == "strung shell beads", "K4: its good is told anew")

	# K5
	if not ValleyOrientation.may_sleep(v):
		await _do("K5", "sitting until dusk", "long_hearth", ["dusk"])
	await _do("K5", "the night", "long_hearth", ["sleep"])
	u.check(String(ThemeLife.asked_at(v.session, 0, "bone_lodge").get("id", "")) == "raise_roof" and bool(d.site("outcast_fire").on), "K5: this life's second day asks for a roof, and the fire beside the path still burns")
	await _do("K5", "it is taken", "bone_lodge", ["take:raise_roof"])
	await _do("K5", "three bundles of poles", "birch_stand", ["gather", "gather", "gather"])
	await _do("K5", "the roof is raised out by the path", "outcast_fire", ["end:raise_out"])
	await d.until(func() -> bool: return bool(d.site("outcast_home").get("on", false)), 5.0)
	u.check(bool(d.site("outcast_home").on) and not bool(d.site("ketu_tent").on) and not bool(d.site("outcast_fire").on), "K5: a mended tent stands by the path, not in the camp")
	var default_words := Words.new(theme_id)
	var bad := {}
	for t: String in d.seen:
		if not default_words.found_in(t).is_empty():
			bad[t.left(140)] = default_words.found_in(t)
	u.check(bad.is_empty(), "K5: %d texts drawn on this way, none speaks of the default town" % d.seen.size(), bad)

	# K6
	ThemeData.set_active("")
	u.check(not DataPacks.layers().any(func(l: Dictionary) -> bool: return String(l.id) == "pack:" + PACK), "K6: under the default theme the pack is not a layer")
	DirAccess.remove_absolute(_mods.path_join("enabled.json"))
	_next_start()
	ThemeData.set_active(theme_id)
	u.check(not ThemeSites.site_specs().any(func(x: Dictionary) -> bool: return String(x.id) == PLACE) and ThemeLife.work("shell_string").is_empty(), "K6: turned off, nothing of it is left")
	ThemeData.set_active("")
	print("%d key presses" % d.keys)
	quit(u.finish())
