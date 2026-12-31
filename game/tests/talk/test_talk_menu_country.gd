extends SceneTree
## Cloud U, 31 December: the everyday talk menu in a town of the country (SettlementTalk), a newcomer's first visit by day: a dozen people
## who stand about are spoken to, and the page that is drawn is counted.
##   TC1  nobody's first page has more than seven rows with its goodbye; planted, the menus as they were: longer
##   TC2  no row is lost behind the doors
##   TC3  no row names somebody of that town he has neither met nor heard of
##   godot --headless --fixed-fps 60 --path game --script res://tests/talk/test_talk_menu_country.gd     (MENU_PROBE=1 prints every page)

const LJ := preload("res://tests/life/life_journey.gd")
const Menu := preload("res://tests/talk/test_talk_menu.gd")
const MOST := 7
const PEOPLE := 12

var fails := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	fails += 0 if ok else 1
	print("%s %s %s | %s" % ["PASS" if ok else "FAIL", id, what, str(detail)])


func _run() -> void:
	var j: Dictionary = await LJ.begin(self, "talk_menu_country")
	var v: LivingValley = j.get("v")
	if not bool(j.get("ok", false)):
		_gate("TC0", false, "New Journey boots the valley", String(j.get("error", "")))
		quit(1)
		return
	v._mount_ai_stack(true)
	for _i in 10:
		await physics_frame
	ValleyLawLife.pass_minutes(v, posmod(11 * 60 - FlagonDoor.valley_minute_of_day(v), 1440))
	var sc: SettlementCrowd = v.ai_director.settlements
	var tw: SettlementCrowd.Town = null
	for t: SettlementCrowd.Town in sc.towns if sc != null else []:
		if tw == null or (t.rec["pos"] as Vector2).length() < (tw.rec["pos"] as Vector2).length():
			tw = t
	if tw == null:
		_gate("TC0", false, "the country has a town")
		quit(1)
		return
	var mid: Vector2 = tw.rec["pos"]
	LJ.stand(v, Vector3(mid.x, 0.0, mid.y))
	for _i in 600:
		await physics_frame
		if _i > 120 and tw.agents.filter(func(a: SettlementCrowd.Agent) -> bool: return a.drawn).size() >= PEOPLE:
			break
	var talk := SettlementTalk.of(v)
	var probe := OS.get_environment("MENU_PROBE") != ""
	var long: Array = []
	var lost: Array = []
	var strange: Array = []
	var sizes: Array = []
	var was: Array = []
	for a: SettlementCrowd.Agent in tw.agents:
		if sizes.size() >= PEOPLE:
			break
		if not a.drawn:
			continue
		var r := talk.talk_to_key(a.key)
		if (r.get("menu", []) as Array).is_empty():
			talk.close()
			continue
		var npc := int(r["npc"])
		var st: Object = talk._store()
		var pid := talk._player_person()
		var mem: Object = talk._service().call(&"memory", pid)
		var full: Array = (r["menu"] as Array).map(func(m: Dictionary) -> String: return String(m["id"]))
		var words: Array = Menu._words(talk.panel)
		sizes.append(words.size())
		was.append(full.size())
		if words.size() > MOST:
			long.append([a.key, words])
		if probe:
			print("  %s, %d of %d\n      \"%s\"\n      %s\n      behind: %s" % [r.get("speaker", ""), words.size(), full.size(), "\" \"".join((r["lines"] as Array).map(func(l: Dictionary) -> String: return String(l["text"]))), "\n      ".join(words),
				(r["menu"] as Array).filter(func(m: Dictionary) -> bool: return not Menu._ids(talk.panel).has(String(m["id"]))).map(func(m: Dictionary) -> String: return String(m["label"]))])
		for m: Dictionary in r["menu"]:
			for other: int in (st.get(&"persons") as Dictionary):
				var nm: String = st.call(&"first_name", other)
				if other != npc and not st.call(&"is_player", other) and nm.length() > 2 and Array(String(m["label"]).replace("'", " ").replace("?", " ").replace(".", " ").replace(",", " ").split(" ")).has(nm) \
						and not TalkMenu.knows_of(st, mem, pid, other):
					strange.append([a.key, m["label"]])
		var pages: Array = Menu._all_pages(talk.panel)
		full.sort()
		if pages != full:
			lost.append([a.key, full, pages])
		talk.close()
		await process_frame
	sizes.sort()
	was.sort()
	print("MEASURE %s, people=%d  rows on the first page: %s  | as it was: %s" % [tw.rec.get("name", ""), sizes.size(), sizes, was])
	_gate("TC1", sizes.size() >= 6 and long.is_empty(), "nobody's first page is longer than %d rows" % MOST, long)
	_gate("TC1", not was.is_empty() and int(was[was.size() / 2]) > MOST, "planted: the menus as they were are caught", was)
	_gate("TC2", lost.is_empty(), "no row is lost", lost.slice(0, 2))
	_gate("TC3", strange.is_empty(), "no row names a stranger", strange)
	await LJ.finish(self, j)
	quit(1 if fails > 0 else 0)
