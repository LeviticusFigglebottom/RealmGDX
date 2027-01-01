extends SceneTree
## What is cut in stone below ground can be read in peace and found again (owner, 29 December). The real valley with the country, a real
## place of it, the reading sent by the game's own command.
##   RP1  what he read stands beside the map under the place's name, by riddle, open or solved; what he has not read does not, another
##        player's journal has none of it, an unknown reference makes no empty line; it is there again from the save alone
##   RP2  a long text is cut into pages between sentences and nothing is lost; planted: one page too long for the card
##   RP3  a page opens under its title, turns, and stays until he closes it, by the key as by the button
##   RP4  a hurt shuts it; planted: it stays open
##   RP6  on that leaf each text stands under the room it was read in; a solved riddle is paler
##   RP7  a page alone has one button, more pages have three
##   RP5  with a foe on him no page opens; the same words without the foe do
##   godot --headless --path game --script res://tests/ui/test_site_readings.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const LONG := "First comes the bearer of the bowl. Then comes she who carried the horn, and the third walks alone. "

var u: Object
var lv: LivingValley


func _initialize() -> void:
	OS.set_environment("REALM_REGION", "1")
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _run() -> void:
	u = U.new("site_readings")
	_pages()
	var tmp := OS.get_user_data_dir().path_join("site_readings")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while lv.world == null or lv.player_actor == null or not bool(lv.get(&"_ready_done")):
		await process_frame
	await _settle(60)
	await _journal()
	await _page()
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	quit(u.finish())


func _pages() -> void:
	var text := LONG.repeat(12).strip_edges()
	var cut := SiteReadings.pages(text)
	var too_long := Array(cut).filter(func(p: String) -> bool: return p.length() > SiteReadings.PAGE_CHARS)
	u.check(cut.size() > 1 and too_long.is_empty() and " ".join(cut) == text, "RP2 a long text in %d pages, nothing lost" % cut.size(), too_long)
	u.check(SiteReadings.pages("Two bowls.") == PackedStringArray(["Two bowls."]) and SiteReadings.pages("").is_empty(), "RP2 a short text is one page, none is none")
	SiteReadings.planted_one_page = true
	u.check(SiteReadings.pages(text)[0].length() > SiteReadings.PAGE_CHARS, "RP2 planted: one page, too long")
	SiteReadings.planted_one_page = false


func _journal() -> void:
	var roster: Dictionary = lv.session.ensure_site_dungeon_roster()
	var plans: Dictionary = roster["plans_by_site_id"]
	var ids: Array = plans.keys()
	ids.sort()
	var sid := ""
	var pz := {}
	for id: String in ids:
		for q: Dictionary in (SiteLive.site(plans[id]).puzzles as Dictionary).get("puzzles", []):
			var cuts := (q.clues as Array).filter(func(c: Dictionary) -> bool: return not String(c.key).ends_with(".key"))
			if pz.is_empty() and cuts.size() >= 2 and cuts.size() == (q.clues as Array).size():
				sid = id
				pz = q
	u.check(sid != "", "RP1 a place with a riddle of two texts or more", ids.size())
	if sid == "":
		return
	var pid := String(pz.id)
	var plan: Dictionary = plans[sid]
	var one := SitePuzzles.clue_line(plan, pz.clues[0])
	var two := SitePuzzles.clue_line(plan, pz.clues[1])
	u.check(SiteReadings.places(lv.session, 0).is_empty(), "RP1 nothing read, nothing kept")
	for ref: String in ["%s/clue0" % pid, "nobody:knows:this"]:
		lv.session.submit_sim_command(0, &"site_dungeon_progress", {"site_id": sid, "action": "read_clue", "arg": ref})
	var rows := SiteReadings.places(lv.session, 0)
	var texts: Array = rows[0].texts if rows.size() == 1 else []
	u.check(texts.size() == 1 and String(texts[0].text) == one and not bool(texts[0].solved) and String(rows[0].title) != "" and (one == two or not String(texts[0].text).contains(two)),
		"RP1 the text he read, and no other, under the place's name", rows)
	u.check(SiteReadings.places(lv.session, 1).is_empty(), "RP1 another player's journal has none of it")
	lv.session.submit_sim_command(0, &"site_dungeon_progress", {"site_id": sid, "action": "read_clue", "arg": "%s/clue1" % pid})
	lv.session.submit_sim_command(0, &"site_dungeon_progress", {"site_id": sid, "action": "solve_puzzle", "arg": pid})
	rows = SiteReadings.places(lv.session, 0)
	texts = rows[0].texts
	u.check(texts.size() == 1 and String(texts[0].text).contains(one) and String(texts[0].text).contains(two) and bool(texts[0].solved), "RP1 both, together, and solved", texts)
	var rooms := {}
	for c: Dictionary in [pz.clues[0], pz.clues[1]]:
		var label := SiteDungeonStory.room_label(plan, String(c.room))
		rooms[String(c.room)] = label.left(1).to_upper() + label.substr(1)
	u.check((texts[0].parts as Array).map(func(p: Dictionary) -> String: return p.at) == rooms.values() and not rooms.values().has(""), "RP6 each text under the name of the room it was read in", texts[0].parts)
	var kept: Array = JSON.parse_string(JSON.stringify(SiteDungeonSave.of(lv.session).slot_state(0, sid)["clues_read"]))
	u.check(SiteReadings.texts(plan, kept, [pid])[0].text == texts[0].text, "RP1 the same words from what the save holds")
	await _in_the_window(String(rows[0].title), one)


## Beside the map: the place is a line of the list, and pressed it shows its texts; a line over them leads back.
func _in_the_window(title: String, words: String) -> void:
	lv.hud_orchestrator.screens_host.open_screen(&"map")
	await _settle(20)
	var js: MapScreen = lv.hud_orchestrator.screens_host.map_screen
	js.refresh()
	var rows := js.find_children("Read_*", "Button", true, false)
	var there: bool = rows.size() == 1 and (rows[0] as Button).is_visible_in_tree() and (rows[0] as Button).text == title
	if there:
		(rows[0] as Button).pressed.emit()
	await _settle(3)
	var shown: Array = js.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text)
	u.check(shown.has(SiteReadings.places(lv.session, 0)[0].texts[0].parts[0].at), "RP6 the room's name stands over it on the page", shown)
	var solved: Array = js.find_children("Reading", "VBoxContainer", true, false)
	u.check(solved.size() == 1 and is_equal_approx((solved[0] as Control).modulate.a, JournalScreen.SOLVED_ALPHA), "RP6 solved, it is paler", solved.size())
	u.check(there and title in shown and shown.any(func(t: String) -> bool: return t.contains(words)), "RP1 beside the map stands the place and what he read there", shown)
	var back := js.find_child("BackToMap", true, false) as Button
	var led := back != null                       # (pressed, it is freed with the leaf)
	if led:
		back.pressed.emit()
	await _settle(3)
	u.check(led and js.find_children("Read_*", "Button", true, false).size() == 1 and js.find_child("BackToMap", true, false) == null, "RP1 and the way back to the map's own words", [led, js._inspector_box.get_children().map(func(c: Node) -> String: return String(c.name))])
	lv.hud_orchestrator.screens_host.close()
	await _settle(5)


func _page() -> void:
	var r := lv.readings
	var text := LONG.repeat(6).strip_edges()
	u.check(r.open(lv, "The Hollow Stair", text) and r.is_open(), "RP3 the page opens")
	var pages := SiteReadings.pages(text)
	await _settle(200)
	var card: Control = lv.hud_orchestrator.interaction_card
	var said := func() -> String: return "\n".join(card.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return l.is_visible_in_tree()).map(func(l: Label) -> String: return l.text))
	u.check(r.is_open() and (said.call() as String).contains("The Hollow Stair") and (said.call() as String).contains(pages[0]), "RP3 it stays open by itself, under its title", said.call())
	var ways := func() -> int: return card.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree()).size()
	u.check(ways.call() == 3, "RP7 more pages: turn, done, leave", ways.call())
	(card.call(&"choice_button", "turn") as Button).pressed.emit()
	await _settle(3)
	u.check(r.is_open() and (said.call() as String).contains(pages[1]), "RP3 turned", said.call())
	(card.call(&"choice_button", "close") as Button).pressed.emit()
	await _settle(3)
	u.check(not r.is_open() and not lv.hud_orchestrator.is_interaction_card_open(), "RP3 closed by its button")
	r.open(lv, "The Hollow Stair", "Two bowls.")
	await _settle(3)
	u.check(ways.call() == 1, "RP7 one page: one way to close it on the card", ways.call())
	lv.hud_orchestrator.close_interaction_card()          # what the key and the pad's B do (CLOSE_ACTIONS)
	await _settle(3)
	u.check(not r.is_open() and r.open(lv, "The Hollow Stair", "Two bowls."), "RP3 closed by the key, and it opens again")
	r.tick(lv)
	var hp: float = lv.player_actor.vitals.hp
	SiteReadings.planted_deaf = true
	lv.player_actor.vitals.hp = hp - 5.0
	r.tick(lv)
	u.check(r.is_open(), "RP4 planted: a hurt leaves it open")
	SiteReadings.planted_deaf = false
	r.tick(lv)
	u.check(r.is_open(), "RP4 no new hurt: it stays")
	lv.player_actor.vitals.hp = hp - 9.0
	r.tick(lv)
	u.check(not r.is_open(), "RP4 a hurt shuts it")
	lv.player_actor.vitals.hp = hp
	var foe := {"alive": true, "aggro": true, "target_slot": 0}
	lv.combat_encounters._fighters.append(foe)
	var held := r.open(lv, "The Hollow Stair", "Two bowls.")
	lv.combat_encounters._fighters.erase(foe)
	u.check(not held and not r.is_open() and r.open(lv, "The Hollow Stair", "Two bowls."), "RP5 not with a foe on him; without one it opens")
	r.close()
