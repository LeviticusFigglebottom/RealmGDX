extends SceneTree
## Who wants a dungeon place ended, in the walked valley (PlaceAskerTalk): a new journey that goes its own way, by code and headless.
##   PL1  the villages and the places are known to the book: within two days somebody has asked, by a notice or by word, and every one of them has a place
##   PL2  somebody of the town: their talk has the line and the rows, in the talk's own panel; taken, the journal and the mark lead to the way down
##   PL3  it ends below: the mark leads back to them, their row stands first, it closes the page; what the screen shows of the sum is paid once
##   PL4  somebody of a village: where they stand or will stand is known, and their hours are told to the crowd
##   godot --headless --path game --script res://tests/errands/test_place_askers_live.gd

const Goal := preload("res://quests/quest_goal.gd")

var checks := 0
var fails := 0
var v: LivingValley


func _ok(id: String, ok: bool, what: String, more: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(more).left(900)])


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _boot() -> void:
	var tmp := OS.get_user_data_dir().path_join("place_askers_live")
	for d: String in ["saves", "prefs"]:
		DirAccess.make_dir_recursive_absolute(tmp.path_join(d))
	var la := (load("res://scenes/launcher.tscn") as PackedScene).instantiate() as RealmLauncher
	la.parse_cli_on_ready = false
	la.auto_quit_on_exit = false
	la.enable_menu_backdrop = false
	la.saves_root = tmp.path_join("saves")
	la.prefs_dir = tmp.path_join("prefs")
	root.add_child(la)
	await _frames(3)
	la.menu_node.ensure_initialized()
	la.menu_node.set_world_seed(11)
	la.menu_node.select_experience("sandbox")
	la.menu_node.prepare_spawn_picker()
	la.menu_node.launch_new_world()
	await _frames(50)
	v = la.active_world as LivingValley
	if v != null:
		ValleyOrientation.of(v).choose("skip")


func _at(qid: String) -> Dictionary:
	return Goal.place(v, 0, v.session.quest_log.get_entry(0, qid))


func _go() -> void:
	await _boot()
	if v == null:
		_ok("PL1", false, "New Journey boots")
		quit(1)
		return
	var b := PlaceAskers.of(v.session)
	for _d in 2:
		ValleyLawLife.pass_minutes(v, 1440)
		await _frames(240)
	var all: Array = b.matters(0).values()
	_ok("PL1", not all.is_empty() and all.all(func(m: Dictionary) -> bool: return String(m["name"]) != "" and PlaceAskerTalk.mouth(v, String(m["site"])).is_finite()), "somebody has asked, of a place the country has", all.map(func(m: Dictionary) -> Array: return [m["name"], m["town"], m["place"], m["state"]]))
	_ok("PL1", not v.session.site_dungeon_roster.is_empty() and String(v.session.site_dungeon_roster["source"]) == "region_plan", "the roster is the country's own")

	# PL2: somebody of the town, asked for: the first place by home, else one said to be there.
	var who := {}
	for site: String in b._ids():
		if who.is_empty() and SiteDungeonStory._near_id(b._near(site)) == b.home_sid() and not PlaceAskers._lord_packs(v.session, site).is_empty():
			who = b.matter(0, site) if not b.matter(0, site).is_empty() else b._make(0, site, {})
	if who.is_empty():
		var site := String(b._ids().filter(func(id: String) -> bool: return b.matter(0, id).is_empty() and not PlaceAskers._lord_packs(v.session, id).is_empty())[0])
		b._near(site).merge({"settlement_id": b.home_sid(), "settlement": str(b.home_sid())}, true)
		who = b._make(0, site, {})
	who.merge({"state": "wants", "told": -1, "door": "talk", "day": b.today()}, true)
	for m: Dictionary in b.matters(0).values():
		if m != who:
			m["day"] = b.today() - 1
	b.state(0)["mouth"] = -1
	var qid := PlaceAskers.quest_id(who)
	for r: Dictionary in v.session.quest_board.errand_book().asked_rows():      # (his own small errand is behind him: one thing at a time, and it would go first)
		v.session.quest_board.asked_state["0:" + String(r["id"])] = {"taken": 0, "step": true, "told": true, "done": 0, "way": ""}
	var talk := ValleyTalk.of(v)
	var person := int(v.session.deeds.person_by_key(String(who["key"])))
	talk.talking_key = String(who["key"])
	var open := talk.talk_to(person)
	var ids := func(r: Dictionary) -> Array: return (r.get("menu", []) as Array).map(func(x: Dictionary) -> String: return String(x["id"]))
	var hook := (open.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "errand")
	if hook.is_empty():                                # one thing at a time (TalkMenu): who has something more pressing to say keeps this for the next talk
		print("  not in the first talk: ", open.get("lines", []))
		talk.close()
		talk.talking_key = String(who["key"])
		open = talk.talk_to(person)
		hook = (open.get("lines", []) as Array).filter(func(l: Dictionary) -> bool: return String(l.get("kind", "")) == "errand")
	_ok("PL2", hook.size() == 1 and PlaceAskerTalk.PREFIX + "ask:" + String(who["site"]) in ids.call(open), "they say so as the talk opens, the second one at the latest, and may be asked", [who["name"], hook, ids.call(open)])
	var told := talk.choose(PlaceAskerTalk.PREFIX + "ask:" + String(who["site"]))
	_ok("PL2", (told["lines"] as Array).size() >= 1 and PlaceAskerTalk.PREFIX + "take:" + String(who["site"]) in ids.call(told) and PlaceAskerTalk.PREFIX + "no:" + String(who["site"]) in ids.call(told), "the whole of it, to be taken or not", told["lines"])
	talk.choose(PlaceAskerTalk.PREFIX + "take:" + String(who["site"]))
	var mouth := PlaceAskerTalk.mouth(v, String(who["site"]))
	var p: Vector3 = _at(qid).get("pos", Vector3.INF)
	var aim := ""
	for t: Dictionary in v.session.quest_log.tasks(0, b.today()):
		if String(t["quest_id"]) == qid:
			aim = String(t["aim"])
	_ok("PL2", String(who["state"]) == "taken" and p.is_finite() and Vector2(p.x - mouth.x, p.z - mouth.z).length() < 1.0 and aim != "" and not aim.contains("{"), "taken: the mark is at the way down, the aim says where", [aim, p])
	talk.close()
	await _frames(5)

	# PL3
	PlaceAskers.pays_in_town = true
	var site_id := String(who["site"])
	SiteDungeonSave.of(v.session).slay(0, site_id, String(PlaceAskers._lord_packs(v.session, site_id)[0]), b._plan(site_id))
	await _frames(240)
	var q := Goal.place(v, 0, v.session.quest_log.get_entry(0, qid))
	var ag := (v.ai_director.residents as ValleyResidents).agent(String(who["key"]))
	_ok("PL3", String(who["state"]) == "ended" and (q.is_empty() or (ag != null and (q["pos"] as Vector3).distance_to(ag.pos) < 1.0)) and (not q.is_empty() or Goal.Where.why_none(v, 0, v.session.quest_log.get_entry(0, qid)) != ""), "ended: the mark is where they are, or the journal knows why there is none", [who["state"], q])
	v.session.quest_log.pin_quest(0, qid)
	talk.talking_key = String(who["key"])
	open = talk.talk_to(person)
	var had := int(v.session.surfaces.coin_of(0))
	var own: Array = (ids.call(open) as Array).filter(func(i: String) -> bool: return not i.begins_with(TalkScenes.PREFIX))      # (a row a scene has kept is put above every other, whoever he came for)
	_ok("PL3", String(own[0]) == PlaceAskerTalk.PREFIX + "done:" + site_id, "what he came for stands first", ids.call(open))
	var paid := talk.choose(PlaceAskerTalk.PREFIX + "done:" + site_id)
	var sum := int(v.session.surfaces.coin_of(0)) - had
	var twice := talk.choose(PlaceAskerTalk.PREFIX + "done:" + site_id)
	_ok("PL3", sum == SiteLoot.bounty_cp(b._plan(site_id), true, true) and int(v.session.surfaces.coin_of(0)) == had + sum and String(v.session.quest_log.get_entry(0, qid)["status"]) == "completed" and not (ids.call(twice) as Array).any(func(i: String) -> bool: return i.begins_with(PlaceAskerTalk.PREFIX + "done")), "told, paid once, the page closed", [sum, paid["lines"]])
	PlaceAskers.pays_in_town = false
	talk.close()
	await _frames(5)

	# PL4
	var far := {}
	for site: String in b._ids():
		var sid := SiteDungeonStory._near_id(b._near(site))
		if far.is_empty() and sid != b.home_sid() and not b.folk(sid).is_empty():
			far = b.matter(0, site) if not b.matter(0, site).is_empty() else b._make(0, site, {})
	_ok("PL4", not far.is_empty(), "a village has people, and a place near it", far)
	if not far.is_empty():
		far["state"] = "posted"
		far["day"] = b.today()
		var took := v.session.quest_board.accept(0, PlaceAskers.quest_id(far))
		var tw := ValleyHamlets.town(v, String(far["key"]).get_slice("_p", 0))      # (by its record: the crowd knows a resident only where he is near)
		var until := Time.get_ticks_msec() + 15000             # (the villages are looked at once a second of play, and frames without a screen are short)
		while Time.get_ticks_msec() < until and not tw.called.has(String(far["key"])):
			await process_frame
		var where := _at(PlaceAskers.quest_id(far))
		var near_town: bool = where.has("pos") and tw != null and Vector2(where["pos"].x, where["pos"].z).distance_to(tw.rec["pos"]) < float(tw.rec["radius"]) + 60.0
		_ok("PL4", bool(took["ok"]) and near_town and tw.called.has(String(far["key"])), "the notice read: the mark is in their village, and they are told to be out", [took, where, tw.called.keys() if tw != null else []])
		var resp := PlaceAskerTalk.decorate(v.session, 0, String(far["key"]), {"npc": 5, "lines": [], "menu": [{"id": "topic:smalltalk", "label": "x"}, {"id": "farewell", "label": "y"}]}, true, "deed", v)
		var ans := PlaceAskerTalk.answer(v.session, 0, String(far["key"]), PlaceAskerTalk.PREFIX + "ask:" + String(far["site"]), resp, v)
		_ok("PL4", (ans.get("lines", []) as Array).size() == 1 and (ids.call(ans) as Array).size() == 4, "asked there, they tell it; he may take it, refuse, go back or leave", [ids.call(resp), ids.call(ans)])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)
