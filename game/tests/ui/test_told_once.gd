extends "res://scenes/valley/tests/test_db_bosses_e2e.gd"
## One event, one telling (cloud T, the lead's order of 1 January: the king's fall was told three times). In the living valley with the
## country on, seed 1: what he does is done by the systems' own ways, and the screen is read as he reads it (ToldLog: every line that
## comes up, on whichever surface, also one that somebody adds tomorrow).
##   TO1  the reader sees a line on each surface, and knows the same news in other words (planted)
##   TO2  a task ended by his word in a talk: what was said in the talk no notice says again; its card stands once
##   TO3  a task handed in to whoever gave it: the same
##   TO4  a thing taken up is told once
##   TO5  the weather turns: it is told once, and not again while it is the same weather
##   TO6  a lord falls: his fall is told once, and what he kept is told once
##   TO3b planted: the card says the giver's words again, as it did
##   TO8  once he lies there, no line comes up that was said of him while he stood
##   TO7  planted: a notice of his own fall after it, and a second word of the weather, are caught
## godot --headless --path game --script res://tests/ui/test_told_once.gd [-- only=lord|talk|taken|weather]

const ToldLog := preload("res://tests/ui/told_log.gd")
const LISTEN_S := 20.0
const NOTICES := ["notice line", "notice card", "news on arrival", "place banner", "foe's bar"]

const FELL := "fall|fell|dead|slain|dies|died|killed|stays there|no more"

var told: ToldLog = null


func _frames(n: int) -> void:
	for _i in n:
		if lv != null and lv.player_actor != null and lv.player_actor.vitals != null:
			lv.player_actor.vitals.hp = lv.player_actor.vitals.max_hp
		await physics_frame
		if told != null:
			told.look(1.0 / 60.0)


func _listen(s := LISTEN_S) -> void:
	await _frames(int(s * 60.0))


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	lv = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _frames(6)
	vw = lv.world
	if vw == null or vw.region == null:
		_ok(false, "TO0 the valley is up with the country on")
		_end()
		return
	vw.arrival_timeout_s = 280.0
	told = ToldLog.new(lv)
	lv.set_live_weather("clear")
	await _clear_desk()
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		only = a.trim_prefix("only=") if a.begins_with("only=") else only
	await _reader()
	if only in ["", "talk"]:
		await _by_word()
		await _handed_in()
		await _handed_in(true)
	if only in ["", "taken"]:
		await _taken()
	if only in ["", "weather"]:
		await _weather()
	if only in ["", "lord"]:
		await _lord()
	_ok(_whole.size() == (6 if only == "" else (3 if only == "talk" else 1)), "TO0 every scene was played to its end: %s" % str(_whole))
	_end()


var _whole: Array[String] = []            # the scenes that came to their end (a script error ends one without a red row)


func _clear_desk() -> void:
	ValleyTalk.of(lv).close()
	lv.hud_orchestrator.close_interaction_card()
	lv.hud_orchestrator.close_screens()
	lv.sync_modal_input_state(true)
	await _listen(8.0)


func _quiet() -> void:
	lv.hud.forget_toasts()
	if "task_card" in lv.hud_orchestrator:
		lv.hud_orchestrator.get(&"task_card").call(&"forget")
	await _listen(6.0)
	told.mark()


## At most `most` tellings name all of `names`, and no two lines since the mark say the same.
func _once(id: String, what: String, names: Array, least := 1, most := 1) -> void:
	var got := told.of(names)
	_ok(got.size() >= least and got.size() <= most, "%s %s: told %d times -- %s" % [id, what, got.size(), told.told(got)])
	var twice := told.echoes()
	_ok(twice.is_empty(), "%s no two lines say the same in the same words -- %s" % [id, "; ".join(PackedStringArray(twice.map(func(p: Array) -> String: return "[" + told.told(p) + "]")))])


func _reader() -> void:
	_ok(ToldLog.same_words("The king of the barrow lies among the hearth-men", "Among the hearth-men lies the barrow king, dead") >= 0.6
		and ToldLog.same_words("You take up the lantern.", "The storm is over the hills") == 0.0, "TO1 the same news in other words is known, other news is not")
	await _quiet()
	lv.hud.show_toast("Zanthor has fallen by your hand.")
	await _frames(40)
	lv.hud.show_combat_target("Zanthor", 0.0, "Down", 2.0)
	await _frames(40)
	var got := told.of(["Zanthor"])
	_ok(got.map(func(r: Dictionary) -> String: return r["surface"]) == ["notice line", "foe's bar"], "TO1 planted: one fall on two surfaces is two tellings -- %s" % told.told(got))


# ------------------------------------------------------------------ tasks

func _person(key: String) -> int:
	return lv.session.deeds.person_by_key(key)


func _by_word() -> void:
	var book := (lv.session.quest_board as ValleyQuestBoard).errand_book()
	var r := book.row("wendels_count")
	var at := String(r["ways"][0]["at"])
	var took := book.take_asked(lv.local_slot, String(r["id"]))
	await _frames(10)                              # (the card of its beginning is another event)
	await _quiet()
	var t := ValleyTalk.of(lv)
	t.talk_to(_person(at))
	await _frames(30)
	t.choose("%ssay:%s:%s" % [ValleyErrandTalk.PREFIX, r["id"], r["ways"][0]["id"]])
	await _listen(4.0)
	t.close()
	await _listen()
	var done := String(lv.session.quest_log.get_entry(lv.local_slot, ValleyErrands.quest_id_of(String(r["id"]))).get("status", "")) == "completed"
	_ok(took and done, "TO2 a task is taken and ended by his word in a talk")
	_ended("TO2", String(r["title"]))
	_whole.append("by word")


## Its card once at most, and nothing else that says a word of it.
func _ended(id: String, title: String) -> void:
	var outside := told.of([title]).filter(func(x: Dictionary) -> bool: return x["surface"] != "talk")
	_ok(outside.size() <= 1 and outside.all(func(x: Dictionary) -> bool: return not x["surface"] in NOTICES), "%s \"%s\" ended: no notice beside its card -- %s" % [id, title, told.told(outside)])
	var twice := told.echoes()
	_ok(twice.is_empty(), "%s nothing the talk has said comes again -- %s" % [id, "; ".join(PackedStringArray(twice.map(func(p: Array) -> String: return "[" + told.told(p) + "]")))])


func _handed_in(planted := false) -> void:
	var book := (lv.session.quest_board as ValleyQuestBoard).errand_book()
	var pick := {}
	for r: Dictionary in book.rows():
		var g: Dictionary = r.get("goal", {})
		if pick.is_empty() and lv.session.quest_log.get_entry(lv.local_slot, ValleyErrands.quest_id_of(String(r["id"]))).is_empty() and ValleyErrands.kind_of(r) == ValleyErrands.BRING and String(g.get("good", "")) != "" and _person(String(r.get("giver", ""))) != 0:
			pick = r
	if pick.is_empty():
		_ok(false, "TO3 somebody here wants goods brought")
		return
	book.accept(lv.local_slot, String(pick["id"]))
	lv.session.surfaces.credit_goods(lv.local_slot, StringName(String(pick["goal"]["good"])), int(pick["goal"]["count"]))
	LivingValley.planted_said_again = planted
	await _quiet()
	var t := ValleyTalk.of(lv)
	var resp := t.talk_to(_person(String(pick["giver"])))
	await _frames(30)
	var row := ""
	for m: Dictionary in resp.get("menu", []):
		if String(m.get("id", "")).contains("turn_in"):
			row = String(m["id"])
	if row != "":
		t.choose(row)
	await _listen(4.0)
	t.close()
	await _listen()
	var done := String(lv.session.quest_log.get_entry(lv.local_slot, ValleyErrands.quest_id_of(String(pick["id"]))).get("status", "")) == "completed"
	_ok(done, "TO3 \"%s\" is handed in to %s by the row %s of %s" % [pick["title"], pick["giver"], row, str((resp.get("menu", []) as Array).map(func(m: Dictionary) -> String: return String(m.get("id", ""))))])
	LivingValley.planted_said_again = false
	if planted:
		_ok(not told.echoes().is_empty(), "TO3b planted: the giver's words on the card again are caught")
	else:
		_ended("TO3", String(pick["title"]))
	_whole.append("handed in")


# ------------------------------------------------------------------ things taken

func _taken() -> void:
	var g := lv.valley_gear
	var it: ItemModel = g.gear.in_hand()
	if it == null:
		_ok(false, "TO4 he has something in his hand to lay down")
		return
	var what := GearCatalog.plain(it)
	g.drop(it.item_id)
	await _quiet()
	var c := g.candidate(lv.player_actor.global_position, lv.interact_forward())
	g.take_heap(String(c.get("ref", "")))
	await _listen()
	_once("TO4", "%s taken up" % what, [what])
	_whole.append("taken")


# ------------------------------------------------------------------ the weather

func _weather() -> void:
	# out on the open ground beside the town, where the sky speaks
	var p := lv.player_actor.global_position
	vw.teleport_player(lv.player_actor, Vector3(p.x + 160.0, vw.ground_y_at(p.x + 160.0, p.z) + 0.3, p.z))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and vw.is_held(lv.player_actor):
		await _frames(1)
	for state: Array in [["storm", "storm|thunder|lightning"], ["fog", "fog|mist"]]:
		lv.set_live_weather("clear")
		await _quiet()
		lv.set_live_weather(state[0])
		await _listen(45.0)
		_once("TO5", "the %s comes" % state[0], [state[1]], 0)
	lv.set_live_weather("clear")
	_whole.append("weather")


# ------------------------------------------------------------------ a lord

func _lord() -> void:
	var best := {}
	for e: Dictionary in vw.region.design.entrances:
		var s := int(e["slot"])
		if vw.site_dungeons == null or vw.site_dungeons.site_for_slot(s).is_empty():
			vw.ensure_dungeon(s, vw.roster_spec(s))
		if vw.site_dungeons == null:
			continue
		var site := vw.site_dungeons.site_for_slot(s)
		var c := DbBossBook.card(site.plan, site.near) if not site.is_empty() else {}
		if not c.is_empty() and bool(c.named) and (best.is_empty() or int(c.level) < int((best._card as Dictionary).level)):
			best = e.duplicate()
			best["_card"] = c
	if best.is_empty() or not await _enter(best) or not await _go_to_level(int(best["slot"]), int(best._card.level)):
		_ok(false, "TO6 before a lord with a name")
		return
	var live := _live(int(best["slot"]))
	vw.teleport_player(lv.player_actor, live._centre_world() + Vector3(1.0, 0.1, 0.0))
	for _i in 300:
		await _frames(1)
		if live.engaged:
			break
	var rec := live.boss_rec()
	var given := String(best._card.given if best._card.has("given") else best._card.name).strip_edges()
	print("     %s, \"%s\"" % [best._card.name, given])
	for _k in 60:
		if not bool(rec.alive):
			break
		if float((rec.ai as MonsterAI).hp) <= (rec.ai as MonsterAI).max_hp * 0.2:
			await _listen(8.0)                         # (what his last phase says is read before he falls)
			told.mark()
		live.best._damage_occupant(rec, (rec.ai as MonsterAI).max_hp * 0.15, "crush", 0, Vector3.FORWARD, lv.local_slot, "melee")
		await _frames(60)
	_ok(not bool(rec.alive) and live.finished, "TO6 %s falls" % best._card.name)
	await _listen(40.0)
	for r: Dictionary in told.rows.slice(told._since):
		print("     ", told.told([r]))
	# (What is left on his body to be taken names him too, and is another thing.)
	_once("TO6", "the fall of %s" % best._card.name, [given + "|" + String(best._card.name), FELL])
	var before := told.rows.slice(0, told._since).map(func(r: Dictionary) -> String: return r["text"]) + live.lines.slice(0, live.lines.find(DbBossBook.line(live.card, "slain")))
	var late := told.rows.slice(told._since).filter(func(r: Dictionary) -> bool: return String(r["text"]).contains(given) and before.any(func(b: String) -> bool: return b.contains(String(r["text"]))))
	_ok(late.is_empty(), "TO8 nothing comes up now that was said of him while he stood -- %s" % told.told(late))
	# TO7
	lv.hud.show_toast("%s has been slain by your hand." % best._card.name)
	await _frames(60)
	_ok(told.of([given, FELL]).any(func(r: Dictionary) -> bool: return String(r["text"]).contains("slain by your hand")), "TO7 planted: one more notice of his fall is caught")
	_whole.append("lord")
