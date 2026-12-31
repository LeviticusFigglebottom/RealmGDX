extends SceneTree
## Cloud U, 31 December: the everyday talk menu in the real valley, with every lane's rows in it (TalkMenu), one in the afternoon of
## a newcomer's day: everybody is spoken to once, and the page that is drawn is counted.
##   TL1  nobody's first page has more than seven rows with its goodbye; planted, the menus as they were: longer
##   TL2  no row is lost behind the doors
##   TL3  no row names somebody of the town he has neither met nor heard of; planted, everybody known to him: such rows stand there
##   TL4  who wants the realm's chair: no row before he has heard of them; whoever is asked for news tells him, and the next can be asked
##   TL5  asked for news, nobody says more in one breath than the page holds
##   godot --headless --fixed-fps 60 --path game --script res://tests/talk/test_talk_menu_live.gd     (MENU_PROBE=1 prints every page)

const LJ := preload("res://tests/life/life_journey.gd")
const Menu := preload("res://tests/talk/test_talk_menu.gd")
const MOST := 7

var fails := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	fails += 0 if ok else 1
	print("%s %s %s | %s" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "talk_menu")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("TL0", false, "New Journey boots the valley", String(j.get("error", "")))
		quit(1)
		return
	for _i in 30:
		await process_frame
	ValleyLawLife.pass_minutes(v, posmod(13 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	await process_frame
	var talk := ValleyTalk.of(v)
	var st: Object = v.session.deeds.store
	var pid := talk._player_person()
	var probe := OS.get_environment("MENU_PROBE") != ""
	var long: Array = []
	var lost: Array = []
	var strange: Array = []
	var sizes: Array = []
	var was: Array = []
	for a: ValleyResidents.Agent in (v.ai_director.residents as ValleyResidents).agents:
		var id := talk._person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age})
		if id == 0:
			continue
		var r := talk.talk_to(id)
		var mem: Object = v.session.deeds.dialogue.memory(pid)
		var full: Array = (r.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
		var words: Array = Menu._words(talk.panel)
		sizes.append(words.size())
		was.append(full.size())
		if words.size() > MOST:
			long.append([a.key, words])
		if probe:
			print("  %s (%s), %d of %d\n      %s\n      behind: %s" % [r.get("speaker", ""), a.person.get("role", ""), words.size(), full.size(), "\n      ".join(words),
				(r["menu"] as Array).filter(func(m: Dictionary) -> bool: return not Menu._ids(talk.panel).has(String(m["id"]))).map(func(m: Dictionary) -> String: return String(m["label"]))])
		for m: Dictionary in r.get("menu", []):
			if String(m["id"]).begins_with("rumours:"):      # the title of a book, and whose it is
				continue
			for other: int in (st.get(&"persons") as Dictionary):
				var nm: String = st.call(&"first_name", other)
				if other != id and not st.call(&"is_player", other) and nm.length() > 2 and Array(String(m["label"]).replace("'", " ").replace("?", " ").replace(".", " ").replace(",", " ").split(" ")).has(nm) \
						and not TalkMenu.knows_of(st, mem, pid, other):
					strange.append([a.key, m["label"]])
		var pages: Array = Menu._all_pages(talk.panel)
		full.sort()
		if pages != full and not full.is_empty():
			lost.append([a.key, full, pages])
		talk.close()
		await process_frame
	var claim := ValleyMatters.claimant(v.session)
	if claim.is_empty():
		_gate("TL4", false, "this world has somebody who wants the chair", "none: another seed, please")
	else:
		var orin := talk._person_for({"key": "orin_forge"})
		var berta := talk._person_for({"key": "wendel_marsh"})
		var ask := func(id: int) -> bool: return (talk.talk_to(id)["menu"] as Array).any(func(m: Dictionary) -> bool: return String(m["id"]) == "matters:claim")
		var before: bool = ask.call(orin)
		var news := ""
		for _i in 3:                          # no more to an answer than the page holds: he may have to ask again
			news += " ".join((talk.choose("topic:rumours")["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"]))) + " "
		var after: bool = ask.call(berta)
		_gate("TL4", not before and news.contains(String(claim["who"])) and after, "told when he asks for news, asked about after that", [before, after, news])
	# TL5: asked for news three times each, by one who has heard nothing yet.
	var most := func(who: Array) -> int:
		(v.session.deeds.dialogue.get(&"memories") as Dictionary).erase(pid)
		var n := 0
		for key: String in who:
			st.call(&"set_rel", talk._person_for({"key": key}), pid, 500, 100, 0)      # HARNESS: they like him, and so have more to tell
			talk.talk_to(talk._person_for({"key": key}))
			for _i in 3:
				n = maxi(n, (talk.choose("topic:rumours")["lines"] as Array).filter(func(l: Dictionary) -> bool: return String(l["text"]) != "").size())
		return n
	var said: int = most.call(["marta_quillfeather", "maelis_coin", "rowan_ash", "berta_lowe"])
	_gate("TL5", said >= 2 and said <= DialoguePanel.MAX_LINES, "an answer to \"any rumours?\" fits the page: nothing told is lost", said)
	ValleyRumours.planted_all_at_once = true
	var flood: int = most.call(["harl_tenpenny", "tessa_road", "dain_copper", "vela_loom"])
	ValleyRumours.planted_all_at_once = false
	_gate("TL5", flood > DialoguePanel.MAX_LINES, "planted: all of it in one breath runs off the page", flood)
	ValleyMatters.planted_all_known = true
	var known := 0
	for a: ValleyResidents.Agent in (v.ai_director.residents as ValleyResidents).agents:
		for m: Dictionary in talk.talk_to(talk._person_for({"key": a.key, "name": a.speaker, "role": String(a.person.get("role", "")), "age": a.age})).get("menu", []):
			known += 1 if String(m["id"]) in ["matters:claim", "matters:folk", "matters:about"] else 0
	ValleyMatters.planted_all_known = false
	_gate("TL3", known >= 10, "planted: everybody can be asked about people he has never heard of", known)
	talk.close()
	sizes.sort()
	was.sort()
	print("MEASURE people=%d  rows on the first page: middle %d, most %d  | as it was: middle %d, most %d" % [sizes.size(), sizes[sizes.size() / 2], sizes.back(), was[was.size() / 2], was.back()])
	_gate("TL1", sizes.size() >= 15 and long.is_empty(), "nobody's first page is longer than %d rows" % MOST, long)
	_gate("TL1", was[was.size() / 2] > MOST, "planted: the menus as they were are caught", was)
	_gate("TL2", lost.is_empty(), "no row is lost", lost.slice(0, 2))
	_gate("TL3", strange.is_empty(), "no row names a stranger", strange)
	await LJ.finish(self, j)
	quit(1 if fails > 0 else 0)
