extends SceneTree
## The second theme's small world, played from the Title by real key events only (themes/tests/camp_drive.gd: every step
## a player takes is an InputEventKey through Input.parse_input_event; the test reads state and never moves it).
##   C1  Title -> New Journey -> the Setting row -> Quick Begin: the valley opens under the theme, with its own first
##       words and goal; no coin, no default kit
##   C2  what stands is the theme's: no site of the plan, no person and no offer is the default town's
##   C3  the day: a meal at the long hearth, the clan's work taken from its keeper into the journal, three baskets
##       gathered with their hours, whole goods bartered for goods, a talk with a clansman and his own answer
##   C4  the work's choice: the baskets are hung for the clan; the full racks stand where the bare ones did
##   C5  the night by the fire; in the morning the outcasts' fire is cold, the next work is another, and people bring up
##       what the player did
##   C6  the second day: after the tracks with two hides, and home with them; a tent stands that was not there, its man
##       is there to talk to and trades at the ring
##   C6b the theme's own world operation (cave_paint, its code module) made what stands by the totems, and makes it anew by
##       the player's deed: a clansman may leave a hand on the stone, and it is there afterwards
##   C7  quick save, quick load, and Continue from the Title bring all of it back
##   C8  the sweep: every text drawn since Begin (prompts, cards, toasts, goal lines, signs, captions, pages) holds no word
##       of the default theme (the list is read from the default theme's data), no goal line is cut short; and how many
##       different texts needed the names-and-nouns overlay (the debt, ThemeWording.overlaid)
##   Planted: the default town's own prompt is caught by the sweep; with the consequence forgotten nobody mentions it;
##   with the key gate open a page of the default's opens; the old whole town is told apart from the camp
##   godot --headless --path game --script res://themes/tests/test_camp_e2e.gd   (exit = failures)

const U := preload("res://people/tests/t_util.gd")
const Drive := preload("res://themes/tests/camp_drive.gd")
const Words := preload("res://themes/tests/default_words.gd")

var u: Object
var d: Drive


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _flag(f: String) -> bool:
	return ThemeLife.has(d.v.session, 0, f)


func _carried(good: String) -> float:
	return ThemeSitesLedger.of(d.v.session).carried(0, good)


func _tick() -> int:
	return ThemeLife.now(d.v.session)


## Does `ids` at a site and says how it went.
func _do(gid: String, what: String, site: String, ids: Array) -> bool:
	var r := await d.at_site(site, ids)
	u.check(bool(r.ok), "%s: %s" % [gid, what], [r, d.prompt(), d.at()])
	return bool(r.ok)


## Walks up to a resident who is out and about and opens a talk with E. The key talked to, "" when nobody was reached.
func _talk_to(keys: Array) -> String:
	for k: String in keys:
		var a: ValleyResidents.Agent = d.v.ai_director.residents.agent(k)
		if a == null or a.phase != ValleyResidents.PH_AT:
			continue
		for _t in 3:
			await d.walk(a.pos, 1.7, 40.0)
			await d.turn_to(a.pos)
			await d.tap(KEY_W, 2)
			if String(d.v.interact_target().get("key", "")) == k:
				await d.tap(KEY_E)
				if await d.until(func() -> bool: return ValleyTalk.of(d.v).is_open(), 5.0):
					return k
	return ""


func _go() -> void:
	u = U.new("camp_e2e")
	d = Drive.new(self)
	var theme_id := ""
	for id: String in ThemeRegistry.data_theme_ids():
		if DataRoot.load_json("themes/%s/structures/town.json" % id) is Dictionary:
			theme_id = id
	var default_words := Words.new(theme_id)
	u.check(default_words.terms.size() > 150, "the default theme's data gives %d words and names to look for" % default_words.terms.size())

	# C1
	var r := await d.new_journey(theme_id, "camp", "9")
	u.check(bool(r.ok), "C1: by arrows and Enter from the Title into the walked world", r)
	if not bool(r.ok):
		quit(u.finish())
		return
	var page := "\n".join(d.page_seen.keys())
	var worlds: Array = ["The Old Empire", "Free Cities", "lords", "guild", "town", "notices", "settlements", "toll-taker", "carter"].filter(func(w: String) -> bool: return page.containsn(w))
	u.check(d.page_seen.size() > 12 and worlds.is_empty() and page.contains("How hard a fight is"), "C1: New Journey's page under the theme offers no world and no rule of the default's (%d texts)" % d.page_seen.size(), [worlds, d.page_seen.keys()])
	d.seen.clear()
	d.read_card()
	ThemeWording.overlaid.clear()
	u.check(d.launcher.last_card.size() == 3 and String(d.launcher.last_card[1]) == ThemeData.word("card.begin", "?"), "C1: the loading card says the theme's line: %s" % str(d.launcher.last_card[1]))
	var v := d.v
	u.check(v.session.theme_id == theme_id and ThemeTown.on() and DataPacks.active_theme() == theme_id, "C1: session, town and data layers follow the chosen theme")
	var arrival := ValleyOrientation.of(v).way_words()
	u.check(not arrival.is_empty() and default_words.found_in(str(arrival)).is_empty(), "C1: the journey opens with the theme's own words: %s" % String(arrival.get("title", "")))
	await d.until(func() -> bool: return d.v.hud.goal_text() != "", 5.0)
	u.check(v.hud.goal_text() == String((ThemeLife.doc().goals as Array).filter(func(g: Dictionary) -> bool: return String(g.id) == "find_mara")[0].text), "C1: the first goal is the theme's: %s" % v.hud.goal_text())
	var hero := String((v.session.journey.get("background", {}) as Dictionary).get("character_name", ""))
	u.check(hero == "" or ThemeWording.over(hero) != hero, "C1: the hero the game named is one of this theme's people: %s" % ThemeWording.over(hero), hero)
	u.check(v.session.surfaces.coin_of(0) == 0 and v.session.purse.coin(0) == 0 and _carried("mammoth_hide") == 4.0, "C1: no coin; the newcomer's hides are in the pack")

	# C2
	var plan: Array = v.world.landscape.site_plan.sites
	var foreign := plan.filter(func(s: Dictionary) -> bool: return not ThemeTown.is_theme_type(String(s.type)) and not bool(ThemeTown.row_for(s).get("keep", false)))
	u.check(foreign.is_empty() and plan.size() > 20, "C2: %d sites stand, none of the default town's own" % plan.size(), foreign.map(func(s: Dictionary) -> String: return String(s.id)))
	u.check(v.get_node_or_null("ValleyMounts") == null or (v.get_node("ValleyMounts") as Node).get_child_count() == 0, "C2: no stable of the default town")
	var names: Array = v.ai_director.residents.agents.map(func(a: ValleyResidents.Agent) -> String: return a.speaker)
	var bad_names := names.filter(func(n: String) -> bool: return not default_words.found_in(n).is_empty())
	u.check(names.size() >= 20 and bad_names.is_empty(), "C2: %d people live here under the theme's names" % names.size(), bad_names)

	# C3
	var hides0 := _carried("mammoth_hide")
	await _do("C3", "a meal at the long hearth", "long_hearth", ["eat"])
	u.check(_flag("ate") and _carried("smoked_meat") == 2.0, "C3: the meat went into the pot")
	await _do("C3", "the keeper's work is taken", "bone_lodge", ["take:bare_racks"])
	var entries: Array = v.session.quest_log.get_entries(0, "active")
	u.check(entries.size() == 1 and String(entries[0].title) == String(ThemeLife.work("bare_racks").title), "C3: it stands in the journal: %s" % (String(entries[0].title) if not entries.is_empty() else "-"))
	var who := await _talk_to(["ser_aldric", "rowan_ash", "odile_vane", "maelis_coin", "dain_copper"])
	var before: Array = ValleyTalk.of(v).last_response.get("menu", [])
	await d.tap(KEY_1)
	await d.frames(4)
	var said: Dictionary = ValleyTalk.of(v).last_response
	u.check(who != "" and not before.is_empty() and String(before[0].id).begins_with(ThemeLife.TALK_PREFIX) and (said.get("lines", []) as Array).size() > 0,
		"C3: %s is asked \"%s\" and answers: %s" % [who, String(before[0].get("label", "")) if not before.is_empty() else "", str((said.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.text)))])
	for _i in 3:
		if ValleyTalk.of(v).is_open():
			await d.tap(KEY_ESCAPE)
	var t0 := _tick()
	await _do("C3", "three baskets from the weir", "fish_weir", ["gather", "gather", "gather"])
	u.check(_carried("river_fish") == 3.0 and ValleyOrientation.visible_minute(v) - t0 >= 120, "C3: three baskets, and the hours they took")

	# C4
	await _do("C4", "the outcasts' fire is on the way, and offers the other end", "outcast_fire", [])
	u.check(ThemeLife.ends_at(v.session, 0, "outcast_fire").size() == 1 and ThemeLife.ends_at(v.session, 0, "racks_bare").size() == 1, "C4: the work has two ends, at two places")
	await _do("C4", "the baskets are hung for the clan", "racks_bare", ["end:hang"])
	u.check(_flag("racks_full") and v.session.quest_log.get_entries(0, "active").is_empty() and _carried("river_fish") == 0.0 and _carried("mammoth_hide") == hides0 + 1.0,
		"C4: the fish are gone, a hide is given, the journal closes it")
	await d.until(func() -> bool: return bool(d.site("racks_hung").get("on", false)), 5.0)
	u.check(bool(d.site("racks_hung").on) and not bool(d.site("racks_bare").on), "C4: full racks stand where the bare ones did")
	var carried0: Array = ThemeSitesLedger.of(v.session).carried_list(0)
	await _do("C3", "goods for goods at the ring", "barter_ring", ["barter:1"])
	var res: Dictionary = (v.get_node(ThemeSites.NODE_NAME) as ThemeSites).last_result
	u.check(bool(res.get("ok", false)) and fmod(float(res.received.qty), 1.0) == 0.0 and float(res.currency_exchanged) == 0.0 and v.session.surfaces.coin_of(0) == 0,
		"C3: %s for %s, whole goods, no coin" % [str(res.get("given")), str(res.get("received"))], carried0)

	# C5
	if not ValleyOrientation.may_sleep(v):
		await _do("C5", "sitting by the fire until dusk", "long_hearth", ["dusk"])
	await _do("C5", "the night on the guest furs", "long_hearth", ["sleep"])
	await d.until(func() -> bool: return bool(d.site("cold_fire").get("on", false)), 5.0)
	u.check(_flag("slept") and posmod(ValleyOrientation.visible_minute(v), 1440) / 60 == ValleyOrientation.WAKE_HOUR, "C5: it is morning")
	u.check(bool(d.site("cold_fire").get("on", false)) and not bool(d.site("outcast_fire").on), "C5: the outcasts' fire is dead this morning")
	var asker := String(ThemeLife.asked_at(v.session, 0, "racks_hung").get("id", ""))
	u.check(asker == "small_tracks", "C5: the second day asks for something else: %s" % asker)
	var told := await _talk_to(["ser_aldric", "torwald_reed", "odile_vane", "tessa_road", "rowan_ash", "garren_pike"])
	var lines: Array = (ValleyTalk.of(v).last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l.text))
	var known: Array = []
	for m: Dictionary in ThemeLife.doc().mentions:
		for t: Variant in [m.text] + (m.get("own", {}) as Dictionary).values():
			known.append_array(t if t is Array else [t])
	u.check(told != "" and lines.any(func(l: String) -> bool: return known.has(l)), "C5: %s brings up what was done: %s" % [told, str(lines)])
	for _i in 3:
		if ValleyTalk.of(v).is_open():
			await d.tap(KEY_ESCAPE)
	ThemeLife.planted_forget = true
	u.check(ThemeLife.mention(v.session, 0, "vela_loom", true) == "", "planted: a town that forgets has nothing to bring up")
	ThemeLife.planted_forget = false
	u.check(ThemeLife.mention(v.session, 0, "vela_loom", true) != "", "C5: another has not told it yet")

	# C6
	await _do("C6", "the rack-keeper's work is taken", "racks_hung", ["take:small_tracks"])
	await d.until(func() -> bool: return bool(d.site("snow_shelter").get("on", false)), 5.0)
	await _do("C6", "the tracks end at a tent in the north; they come home", "snow_shelter", ["end:bring_home"])
	await d.until(func() -> bool: return bool(d.site("ketu_tent").get("on", false)), 5.0)
	u.check(_flag("outcasts_home") and bool(d.site("ketu_tent").on) and not bool(d.site("cold_fire").on), "C6: a tent stands in the camp that was not there")
	await _do("C6", "its man is there to sit down with", "ketu_tent", [])
	var stone := d.site("hand_stone")
	u.check((stone.get("ops_run", []) as Array).has("cave_paint") and (d.site("bone_lodge").get("ops_run", []) as Array).has("bone_lodge"), "C6b: the theme's own operations built what stands here", stone.get("ops_run"))
	await _do("C6b", "a hand is laid on the stone", "hand_stone", ["act:press_hand"])
	await d.until(func() -> bool: return bool(d.site("hand_stone_yours").get("on", false)), 5.0)
	u.check(_flag("hand_on_stone") and bool(d.site("hand_stone_yours").on) and not bool(d.site("hand_stone").on)
		and String(stone.build.voxel_hash) != String(d.site("hand_stone_yours").build.voxel_hash), "C6b: and stays there: the painted stone is another than before")
	var bare := ThemeOpRegistry.new()
	bare.register_pack_data_ops(ThemeTown.pack())
	var plan1 := ThemePlannerCore.plan_building(ThemeTown.pack(), "hand_stone", 1, Vector3i(0, 0, 1), "t")
	u.check(not bool(ThemePlannerCore.build_structure_in_volume(null, plan1, ThemeTown.pack(), bare, Vector3i.ZERO).get("ok", false)), "planted: without the theme's own module nothing can paint it")
	await d.go_to("barter_ring")
	await d.open_here()
	var ids: Array = d.choice_ids().map(func(i: String) -> String: return i.get_slice(" ", 0))
	var own_offer := -1
	for i in (ThemeSitesLedger.exchange_rule().offers as Array).size():
		if String(ThemeSitesLedger.exchange_rule().offers[i].id) == "ketu_blades":
			own_offer = i
	u.check(own_offer >= 0 and ids.has("barter:%d" % own_offer), "C6: and what he makes is on the stone at the ring", ids)
	await d.shut()

	# the pages the theme keeps, and the ones it does not have
	await d.tap(KEY_J)
	await d.until(func() -> bool: return d.v.hud_orchestrator.is_screens_open(), 5.0)
	await d.frames(6)
	d.look()
	u.check(v.hud_orchestrator.is_screens_open() and v.hud_orchestrator.screens_host.get_tab_order().size() == 2, "C7: the journal opens, with the two pages this world has")
	await d.shut()
	await d.tap(KEY_I)
	await d.frames(10)
	d.look()
	await d.shut()
	await d.tap(KEY_F1)
	await d.frames(6)
	d.look()
	u.check(v.hud.is_help_visible(), "C7: F1 shows the keys")
	await d.tap(KEY_F1)
	u.check(not v._is_any_modal_open(), "C7: every page shuts with Esc")
	var gate := v.get_node(ThemeKeyGate.NODE_NAME) as ThemeKeyGate
	var stops := gate.stopped.size()
	for k: Key in [KEY_M, KEY_L, KEY_F11, KEY_F8]:
		await d.tap(k)
	u.check(gate.stopped.size() > stops and not v._is_any_modal_open(), "C7: keys of pages it does not have do nothing", gate.stopped)

	# C7
	var keep := {"goods": ThemeSitesLedger.of(v.session).carried_list(0), "flags": (ThemeLife.state(v.session, 0).flags as Dictionary).keys(), "done": v.session.quest_log.get_entries(0, "completed").size()}
	await d.tap(KEY_F5)
	await d.frames(30)
	u.check(FileAccess.file_exists(v.quick_save_path()), "C7: F5 saves")
	ThemeLife.state(v.session, 0).flags.clear()
	await d.tap(KEY_F9)
	await d.until(func() -> bool: return _flag("outcasts_home"), 60.0)
	await d.frames(20)
	u.check(_same(keep), "C7: F9 brings back goods, what was done and the journal", [keep, _now()])
	u.check(bool(d.site("ketu_tent").get("on", false)) and bool(d.site("racks_hung").get("on", false)), "C7: and what stands because of it")
	u.check(bool(d.site("hand_stone_yours").get("on", false)), "C7: the hand too")
	await d.tap(KEY_F5)
	await d.frames(30)
	await d.tap(KEY_ESCAPE)
	await d.until(func() -> bool: return d.v.pause_menu.visible, 5.0)
	d.look()
	var out := await d.press_named(v.pause_menu, "MainMenuButton")
	await d.until(func() -> bool: return d.launcher.active_world == null or not (d.launcher.active_world is LivingValley), 60.0)
	var back := out and await d.continue_journey()
	u.check(back and _same(keep) and ThemeData.active_id() == theme_id, "C7: out to the Title and in again by Continue: the same life", _now() if back else "")
	if back:
		u.check(bool(d.site("ketu_tent").get("on", false)) and d.v.hud.goal_text() != "", "C7: the tent stands, the goal is there: %s" % d.v.hud.goal_text())
		await _do("C7", "and the day goes on: the hearth", "long_hearth", ["eat"])

	# C8
	var bad := {}
	var cut: Array = []
	for t: String in d.seen:
		var f := default_words.found_in(t)
		if not f.is_empty():
			bad[t.left(140)] = [f, String(d.seen[t]).left(90)]
		if String(d.seen[t]).begins_with("GoalLine") and t.ends_with("…"):
			cut.append(t)
	u.check(bad.is_empty(), "C8: %d different texts drawn, none speaks of the default town" % d.seen.size(), bad)
	u.check(cut.is_empty(), "C8: no goal line is cut short", cut)
	if OS.get_environment("CAMP_DUMP") != "":
		for t: String in d.seen:
			print("SEEN ", t.replace("\n", " / "), "   <", String(d.seen[t]).replace("\n", " / ").left(120), ">")
	var may := _may_say()
	var slips := may.keys().filter(func(t: String) -> bool: return not default_words.found_in(t).is_empty())
	u.check(may.size() > 100 and slips.is_empty(), "C8: of %d lines the camp's people may greet, part or mutter with, none speaks of the default town" % may.size(), slips)
	var wishes: Array = d.v.session.deeds.dialogue.grammar.get(&"symbols")["farewell.wish"]
	wishes.append({"t": "Mind your coppers, and Belorgard's wolves.", "when": []})
	u.check(_may_say().keys().any(func(t: String) -> bool: return default_words.found_in(t).size() >= 2), "planted: a line of the default's put among them is found, drawn or not")
	wishes.pop_back()
	print("DEBT: %d different texts needed the overlay:" % ThemeWording.overlaid.size())
	for s: String in ThemeWording.overlaid:
		print("    '%s' -> '%s'" % [s.left(110).replace("\n", " / "), String(ThemeWording.overlaid[s]).left(110).replace("\n", " / ")])
	d.v.hud.show_toast("Marta Quillfeather nods. The Sunken Flagon has a room for eight coppers.")
	ThemeWording.forget()
	await d.frames(4)
	d.seen.clear()
	d.look()
	var caught := d.seen.keys().filter(func(t: String) -> bool: return default_words.found_in(t).size() >= 2)
	u.check(not caught.is_empty(), "planted: a line of the default town is caught by the sweep", d.seen.keys())
	ThemeKeyGate.planted_open = true
	await d.tap(KEY_F11)
	await d.frames(4)
	u.check(d.v._is_any_modal_open(), "planted: with the key gate open a page of the default's opens")
	ThemeKeyGate.planted_open = false
	print("%d key presses" % d.keys)
	quit(u.finish())


## Every line the grammar can reach from what the camp's people are heard to say ({text: symbol}), drawn this time or not.
func _may_say() -> Dictionary:
	var gr: Object = d.v.session.deeds.dialogue.grammar
	var roots: Array = ["greet.open", "farewell.line", "quirk.tic"]
	for s: Variant in (gr.get(&"symbols") as Dictionary):
		if String(s).begins_with("address."):
			roots.append(String(s))
	var out := {}
	var done := {}
	var refs := RegEx.create_from_string("#([a-z_.]+)")
	while not roots.is_empty():
		var s := String(roots.pop_back())
		if done.has(s) or not (gr.get(&"symbols") as Dictionary).has(s):
			continue
		done[s] = true
		for f: Dictionary in gr.get(&"symbols")[s]:
			out[String(f.t)] = s
			for m: RegExMatch in refs.search_all(String(f.t)):
				roots.append(m.get_string(1))
	return out


func _now() -> Dictionary:
	return {"goods": ThemeSitesLedger.of(d.v.session).carried_list(0), "flags": (ThemeLife.state(d.v.session, 0).flags as Dictionary).keys(), "done": d.v.session.quest_log.get_entries(0, "completed").size()}


func _same(keep: Dictionary) -> bool:
	var n := _now()
	var a: Array = keep.flags.duplicate()
	var b: Array = n.flags.duplicate()
	a.sort()
	b.sort()
	return str(n.goods) == str(keep.goods) and a == b and int(n.done) == int(keep.done)
