extends SceneTree
## The past he chose in the creator: one person, one sum, and no errand of the first evening (EYES, 31 December: the creator said he
## owed the Flagon, the card a merchant, the sum was 24 or 170, and paying it brought a knight). For every reason the creator has:
##   OP1  the creator, the opening card's line, the journal and the talk name the same person, and where money is owed the same sum
##   OP2  while the first line is his nobody comes to him about it, and the first aim is the line's
##   OP3  he may speak of it himself from the first day; walking off in the middle (Escape) changes nothing
##   OP4  he pays, or does what is asked, and it is over: the row is gone, the coppers are gone or given
##   OP5  money owed is recorded as Trade, never as a Gift, and no companion's terms are met by it
##   OP6  once the line is let go they speak of it first
##        and nobody else of the five speaks to him of a past with them; planted: they all do
##   OP7  saved and read again it stands where it stood
##   P    planted: the same payment recorded as a Gift does meet Ser Alden's terms (so OP5 can fail)
##   OP8  begun without the creator, his debt has one creditor too
##   godot --headless --path game --script res://tests/prod_quest/test_own_past.gd [-- only=drive.debt]

const START := preload("res://scenes/valley/journey_start.gd")
const DRIVES := {
	"drive.debt": ["marta_quillfeather", "Marta Quillfeather", "a hundred and twenty coppers", "past_slate"],
	"drive.kin": ["wendel_marsh", "Wendel Marsh", "", "past_kin"],
	"drive.vow": ["odile_vane", "Odile Vane", "", "past_teacher"],
	"drive.rival": ["dain_copper", "Dain Holloway", "", "past_rival"],
	"drive.heirloom": ["maelis_coin", "Maelis Pryor", "eighteen coppers", "past_compass"],
}

const LJ := preload("res://tests/life/life_journey.gd")

var _bad := 0
var v: LivingValley
var s := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, c: bool, what: String, more: Variant = "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + id + " " + what + ("" if c else " -- " + str(more).left(900)))
	_bad += int(not c)


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _boot(drive: String) -> void:
	var path: Dictionary = {"raised": "raised.farmstead", "youth": "youth.drover", "became": "became.hunter", "drive": drive}
	var c := CreatorRules.default_creator()
	c["name"] = "Hale Corrow"
	c["lifepath"] = path
	c = CreatorRules.finalize(c)
	_ok("OP0", CreatorRules.validate(c).is_empty(), "the creator takes " + drive, CreatorRules.validate(c))
	v = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	v.apply_session_config({"mode": "new_game", "orientation": "offer", "seed": 11, "creator": c,
		"background": CreatorJourney.background_with_creator({"id": "bg", "title": "", "archetype": "history_forged"}, c)})
	var tmp := OS.get_user_data_dir().path_join("own_past")
	DirAccess.make_dir_recursive_absolute(tmp)
	v.autosave_root = tmp
	v.prefs_dir = tmp
	v.enable_autosave = false
	root.add_child(v)
	await _frames(8)
	s = v.local_slot
	ValleyOrientation.of(v).choose("begin")
	await _frames(60)


func _down() -> void:
	v.prepare_for_teardown()
	root.remove_child(v)
	v.free()
	await _frames(4)


func _rec() -> Dictionary:
	return TownKin.record(v)


func _ids(t: ValleyTalk) -> Array:
	return (t.last_response.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m["id"]))


func _said(t: ValleyTalk) -> String:
	return " ".join((t.last_response.get("lines", []) as Array).map(func(l: Dictionary) -> String: return String(l["text"])))


func _open(key: String) -> ValleyTalk:
	var t := ValleyTalk.of(v)
	t.talking_key = key
	t.talk_to(v.session.deeds.person_by_key(key))
	await _frames(2)
	return t


func _run() -> void:
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	for drive: String in DRIVES:
		if only == "" or only == drive:
			await _one(drive)
	if only in ["", "wizard"]:
		await _one_creditor()
	print("== own past: %s ==" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(_bad)


## A journey begun without the creator owes one of the Chronicle's people, as before; then nobody else of the town claims a debt of him.
func _one_creditor() -> void:
	print("-- without the creator")
	LJ.FD.rooms = RoomsSwitch.NEW_JOURNEYS		# (as a player gets it: the Flagon as the town's own hall, one word at its door)
	var j: Dictionary = await LJ.begin(self, "own_past")
	FlagonDoor.one_verb = true
	v = j.get("v") as LivingValley
	_ok("OP8", bool(j.get("ok", false)), "a journey begins", j.get("error", ""))
	if not bool(j.get("ok", false)):
		return
	await _frames(60)
	s = v.local_slot
	var op: Dictionary = v.session.journey["opening"]
	_ok("OP8", String(op["kind"]) == "debt_owed" and String(op["partner_name"]) != "" and String(TownKin.caller_of(v.session, v).get("name", "")) == String(op["partner_name"]), "he owes one person, and that one comes", op)
	var claims: Array = []
	var st: Object = v.session.deeds.ensure()
	for id: int in (st.get(&"persons") as Dictionary).keys():
		var r := ValleyOpening.of(v).enrich(s, {"npc": id, "lines": [{"who": id, "text": "Hm.", "kind": "greet"}], "menu": []})
		if String(((r["lines"] as Array)[0] as Dictionary)["kind"]) == "personal_tie":
			claims.append(String(((r["lines"] as Array)[0] as Dictionary)["text"]))
	_ok("OP8", claims.is_empty() and ValleyOpening.of(v).partner_key(s) in ["", String(op.get("partner_key", ""))], "and nobody else of the walked town says he owes them too", [claims, ValleyOpening.of(v).partner_key(s), op])
	await LJ.finish(self, j)


## Planted: without the rule the others speak to him of it as well.
func _down_planted(others: Callable) -> void:
	TownKin.planted_everybody = true
	TownKin.record(v)["state"] = "due"
	var all: Array = others.call()
	TownKin.planted_everybody = false
	_ok("P", all.size() >= 3, "without the rule the others claim him too", all)


func _one(drive: String) -> void:
	print("-- " + drive)
	await _boot(drive)
	var who: Array = DRIVES[drive]
	var key := String(who[0])
	var sum := String(who[2])
	var op: Dictionary = v.session.journey["opening"]
	var hook := String(op.get("hook", ""))
	var made := String(CreatorRules.option(drive)["text"])
	var l := OrientationLine.of(v.session)
	var journal := l.bed_words(s)
	var names := func(t: String) -> bool: return t.contains(String(who[1]))
	_ok("OP1", names.call(made) and names.call(hook) and names.call(journal), "creator, card and journal name " + String(who[1]), [made, hook, journal])
	_ok("OP1", String(_rec().get("key", "")) == key and ValleyOpening.of(v).partner_key(s) == key, "and so do the town's people", [_rec(), ValleyOpening.of(v).partner_key(s)])
	if drive == "drive.debt":
		_ok("OP1", made.contains(sum) and hook.contains(sum) and journal.contains(sum) and int(_rec()["sum"]) == 120, "one sum", [made, hook, _rec()])

	ValleyLawLife.pass_minutes(v, posmod(roundi((17.6 - TownLife.hour_of(v)) * 60.0), 1440))
	await _frames(120)
	var body := v.get_node_or_null(KinCaller.NODE_NAME) as KinCaller
	_ok("OP2", OneVoice.held(v) and String(_rec()["state"]) == "due" and (body == null or body.state == ""), "nobody calls him in the street", [_rec(), body.state if body != null else ""])
	var far := {"entry_key": "event.Married", "text": "Two people he has never heard of are wed, in a town he has never seen.", "seq": 900001, "importance": 0.4}
	_ok("OP2", ValleyFirstHour.of(v).feed_gate(far) == NoticeToastBar.GATE_DROP, "nor does the news of strangers")
	_ok("OP2", TownKin.goal(v) == "" and l.is_open(s), "the first aim is the line's own", TownKin.goal(v))

	if key == "marta_quillfeather":              # the boy first: her page is his line's till he has answered
		var t0 := await _open(key)
		_ok("OP3", not _ids(t0).has(TalkScenes.KEPT + TownKin.OWNER), "with the boy in the hill she speaks of no slate", _ids(t0))
		for row: String in ["who", "look", "go_late" if WilkinLine.is_late(ValleyOrientation.visible_minute(v)) else "go"]:
			t0.choose(TalkScenes.ROW + row)
			await _frames(2)
		t0.close()
		_ok("OP3", l.fact(s, "yes") > 0, "he has said that he goes", l.facts(s))
		await _frames(60)
	var t := await _open(key)
	_ok("OP3", _ids(t).has(TalkScenes.KEPT + TownKin.OWNER) and String(t.last_response.get("scene", "")) == "", "the row is on the page, and they do not begin with it", [_ids(t), _said(t)])
	_ok("OP3", not _said(t).contains("slate") and not _said(t).contains("still owe"), "no other words of the same thing", _said(t))
	t.choose(TalkScenes.KEPT + TownKin.OWNER)
	await _frames(2)
	_ok("OP1", sum == "" or _said(t).contains(sum), "the talk has the same sum", _said(t))
	_ok("OP3", _ids(t).size() <= 7 and _ids(t).any(func(i: String) -> bool: return i.begins_with(TalkScenes.ROW)), "the matter's own page", _ids(t))
	var was := _rec().duplicate()
	var coin := v.session.purse.coin(s)
	t.close()
	await _frames(40)
	_ok("OP3", _rec() == was and v.session.purse.coin(s) == coin, "walked off: nothing is settled", [was, _rec()])
	t = await _open(key)
	_ok("OP3", String(t.last_response.get("scene", "")) == "" and _ids(t).has(TalkScenes.KEPT + TownKin.OWNER), "and their own page is there again", _ids(t))

	var deeds: Array = []
	v.session.deeds.deed_recorded.connect(func(r: Dictionary) -> void: deeds.append(r))
	var owes := drive in ["drive.debt", "drive.heirloom"]
	t.choose(TalkScenes.KEPT + TownKin.OWNER)
	await _frames(2)
	if drive == "drive.debt":
		_ok("OP4", not _ids(t).has(TalkScenes.ROW + "pay") or coin >= 120, "no row to pay with coppers he has not got", [coin, _ids(t)])
		var regard := func() -> int: return int((v.session.deeds.ensure().call(&"rel", v.session.deeds.person_by_key(key), v.session.deeds.join_slot(s)) as Dictionary).get("opinion", 0))
		v.session.deeds.ensure().call(&"set_rel", v.session.deeds.person_by_key(key), v.session.deeds.join_slot(s), 200, 150, 0)     # (she thinks well of him: what would be lost can be seen)
		var before: int = regard.call()
		t.choose(TalkScenes.ROW + "later")
		_ok("OP4", regard.call() == before, "putting it off costs nothing", [before, regard.call()])
		t.close()
		TownKin.planted_reset = true
		((ValleyLife.of(v).provider("townlife") as TownLife).handlers["kin"] as TownKin)._met(v, _rec())
		_ok("P", regard.call() != before, "as it was, hearing her out cost him her regard", [before, regard.call()])
		TownKin.planted_reset = false
		v.session.deeds.ensure().call(&"set_rel", v.session.deeds.person_by_key(key), v.session.deeds.join_slot(s), before, 150, 0)
		t = await _open(key)
		_ok("OP4", String(t.last_response.get("scene", "")) == "" and _ids(t).has(TalkScenes.KEPT + TownKin.OWNER), "put off, she gives him the usual page with the slate as one row", _ids(t))
		t.close()
		v.session.surfaces.credit_coin(s, 200)
		v.session.purse.adopt(s)
		await _frames(40)
		coin = v.session.purse.coin(s)
		t = await _open(key)
		t.choose(TalkScenes.KEPT + TownKin.OWNER)
	if owes:
		t.choose(TalkScenes.ROW + "pay")
	else:
		t.choose(TalkScenes.ROW + "accept")
		t.close()
		await _frames(20)
		_ok("OP4", String(_rec()["state"]) == "taken" and TownKin.goal(v) != "" and not TownKin.goal(v).contains("{"), "taken up, with a goal of its own", [_rec(), TownKin.goal(v)])
		v.action_quick_save(true)
		await _frames(10)
		v.action_quick_load(true)
		await _frames(60)
		_ok("OP7", String(_rec()["state"]) == "taken" and bool(_rec().get("own", false)), "saved and read again", _rec())
		var part := (ValleyLife.of(v).provider("townlife") as TownLife).handlers["kin"] as TownKin
		part._step_done(v, _rec())
		await _frames(20)
		coin = v.session.purse.coin(s)
		deeds.clear()
		if not v.session.deeds.deed_recorded.get_connections().any(func(c: Dictionary) -> bool: return (c["callable"] as Callable).get_object() == self):
			v.session.deeds.deed_recorded.connect(func(r: Dictionary) -> void: deeds.append(r))
		t = await _open(key)
		t.choose(TalkScenes.KEPT + TownKin.OWNER)
		await _frames(2)
		t.choose(TalkScenes.ROW + "report")
	await _frames(4)
	t.close()
	await _frames(40)
	var now := v.session.purse.coin(s)
	var k: Dictionary = (TownKin.doc()["kinds"] as Dictionary)[String(op["kind"])]
	var want := -TownKin.sum_of(_rec()) if owes else int(k.get("gift", 0))
	_ok("OP4", String(_rec()["state"]) == "done" and now - coin == want, "it is over, and %d coppers changed hands" % want, [_rec(), coin, now])
	t = await _open(key)
	_ok("OP4", not _ids(t).has(TalkScenes.KEPT + TownKin.OWNER), "the row is gone", _ids(t))
	t.close()

	var kinds: Array = deeds.map(func(r: Dictionary) -> String: return String(r["kind"]))
	var terms: Variant = ["Kill:bandit", "Gift", "Rescue", "Spared", "Heal", "Extinguish"]
	if owes:
		_ok("OP5", kinds.has("Trade") and not kinds.has("Gift"), "what was owed is paid, not given", kinds)
		_ok("OP5", not ValleyCompanionHeart.deed_fits(terms, "Trade", "town_kin"), "and no knight comes for it")
		_ok("P", ValleyCompanionHeart.deed_fits(terms, "Gift", "town_kin"), "as a gift it would have brought him")
	else:
		_ok("OP5", kinds.has("Gift"), "an errand is a kindness", kinds)
	await _down()

	await _boot(drive)
	l = OrientationLine.of(v.session)
	ValleyOrientation.of(v).choose("skip")
	await _frames(60)
	var fam := ValleyFamily.of(v)                        # (by code: the same person, and he is wed to them)
	fam._live_state(s)["spouse"] = {"key": key}
	t = await _open(key)
	var kin := (ValleyLife.of(v).provider("townlife") as TownLife).handlers["kin"] as TownKin
	var wed := [kin.talk_fact(s, &"raised", key), String(t.last_response.get("scene", "")), _ids(t).has(TalkScenes.KEPT + TownKin.OWNER)]
	TownKin.planted_to_a_spouse = true
	wed.append(kin.talk_fact(s, &"raised", key))
	TownKin.planted_to_a_spouse = false
	t.close()
	fam._live_state(s)["spouse"] = {}
	await _frames(10)
	_ok("OP6", wed == [false, "", true, true], "his wife or husband does not greet him with it: their usual page, and the matter a row of it; planted: it takes the page", wed)
	t = await _open(key)
	_ok("OP6", not OneVoice.held(v) and String(t.last_response.get("scene", "")) == String(who[3]), "with the line let go they speak of it first", [t.last_response.get("scene", ""), _said(t)])
	t.close()
	var others := func() -> Array: return DRIVES.values().map(func(r: Array) -> String: return String(r[0])).filter(func(k: String) -> bool: return k != key and TalkScenes.of(v.session).speaks(s, k))
	_ok("OP6", others.call().is_empty(), "and nobody else of the five claims a past with him", others.call())
	_down_planted(others)
	_ok("OP6", ValleyFirstHour.of(v).feed_gate({"entry_key": "event.Married", "text": "A wedding.", "seq": 900002, "importance": 0.4}) != NoticeToastBar.GATE_DROP, "and the news of the country is let in again")
	await _down()
